//
//  FSAead.swift
//  FSKit
//
//  字段级加密（AES-GCM）。**密文不带任何前缀**。
//
//  ## 格式
//      base64( salt(16) || nonce(12) || ciphertext || tag(16) )
//  - salt：给 HKDF 派生字段密钥，同一把 B 在不同行也得到不同密钥
//  - nonce：随机，保证同一明文每次密文都不同（旧 ECB 是确定性的，同文同密文）
//  - tag：GCM 认证标签，改一个字节就解不开，而不会静默解出垃圾
//
//  ## 为什么能不带前缀
//  读取不再靠"看标记"，而是**先按本格式解**：GCM 有认证标签，拿旧 ECB 密文去解
//  一定失败（成功概率 2⁻¹²⁸），失败后回退旧路径即可。不需要额外的标记位。
//
//  代价：旧格式字段每次读会多一次失败的 GCM 尝试（微秒级）。等旧格式彻底清干净、
//  删掉回退分支，这层开销也一起消失。
//
//  ## 历史前缀
//  过渡期有的密文带过 `v2:` 前缀。`open` 会先剥掉再解析——它与不带前缀的密文
//  是**同一段 base64**，剥掉即可，不需要重新加密。`stripLegacyPrefix` 就是给
//  存量做这件事的纯字符串操作。
//

import Foundation
import CryptoKit

public nonisolated enum FSAead {

    /// 过渡期标记。**不再产生**，仅用于识别与剥离存量。
    public static let legacyPrefix = "v2:"

    private static let saltLength = 16
    private static let nonceLength = 12
    private static let tagLength = 16
    private static let minLength = saltLength + nonceLength + tagLength
    /// HKDF 的 info：把"字段加密"这个用途和别的密钥派生隔开。
    ///
    /// ⚠️⚠️ **这个字符串永久冻结，一个字符都不能改。**
    /// 它是密钥派生的输入（`HKDF(B, salt, info) → 字段密钥`），改了它，
    /// 同一份密文就会派生出**另一把密钥**，全库当场解不开 —— 2026-12-03 就因为
    /// "去前缀时顺手把 `.v2` 后缀去掉"，导致约两千条日记一次性读不出来。
    /// 它和前缀、格式版本**没有任何关系**，历史上写的是什么就永远是什么。
    private static let hkdfInfo = "FSJZ.field.v2"

    // MARK: - 过渡期前缀

    public static func hasLegacyPrefix(_ text: String) -> Bool {
        return text.hasPrefix(legacyPrefix)
    }

    /// 去掉历史前缀，返回纯 base64。没有前缀就原样返回。
    /// 纯字符串操作、**不解密** ⇒ 可以无口令、无风险地把存量统一成新格式。
    public static func stripLegacyPrefix(_ text: String) -> String {
        guard hasLegacyPrefix(text) else { return text }
        return String(text.dropFirst(legacyPrefix.count))
    }

    // MARK: - 加解密

    /// 加密。空明文也可以（GCM 允许空明文，密文段为空、只剩 tag）。
    /// 返回空串表示失败 —— 与旧实现一致，调用方据此判错。
    public static func seal(_ plaintext: String, keyMaterial: String) -> String {
        guard keyMaterial.isEmpty == false else { return "" }
        guard let plain = plaintext.data(using: .utf8) else { return "" }

        let salt = randomBytes(saltLength)
        let nonceData = randomBytes(nonceLength)

        do {
            let key = deriveKey(keyMaterial: keyMaterial, salt: salt)
            let nonce = try AES.GCM.Nonce(data: nonceData)
            let box = try AES.GCM.seal(plain, using: key, nonce: nonce)

            var combined = Data(capacity: minLength + box.ciphertext.count)
            combined.append(salt)
            combined.append(nonceData)
            combined.append(box.ciphertext)
            combined.append(box.tag)

            return combined.base64EncodedString()
        } catch {
            return ""
        }
    }

    /// 解密。返回 nil = 解不开（格式不对、口令不对、被篡改、或是旧格式密文）。
    ///
    /// 调用方把 nil 当作"不是本格式"，回退旧路径 —— 这是不带前缀方案成立的前提。
    public static func open(_ ciphertext: String, keyMaterial: String) -> String? {
        guard keyMaterial.isEmpty == false else { return nil }

        let body = stripLegacyPrefix(ciphertext)
        guard let combined = Data(base64Encoded: body, options: .ignoreUnknownCharacters) else { return nil }
        guard combined.count >= minLength else { return nil }

        let salt = Data(combined.prefix(saltLength))
        let nonceData = Data(combined.dropFirst(saltLength).prefix(nonceLength))
        let cipherBody = Data(combined.dropFirst(saltLength + nonceLength).dropLast(tagLength))
        let tag = Data(combined.suffix(tagLength))

        do {
            let key = deriveKey(keyMaterial: keyMaterial, salt: salt)
            let nonce = try AES.GCM.Nonce(data: nonceData)
            let box = try AES.GCM.SealedBox(nonce: nonce, ciphertext: cipherBody, tag: tag)
            let plain = try AES.GCM.open(box, using: key)
            return String(data: plain, encoding: .utf8)
        } catch {
            return nil
        }
    }

    // MARK: - 自检

    /// 加密层自检：固定密钥 + 固定明文，加密后必须能原样解回；
    /// 换一把密钥必须解不开（认证标签生效）。
    ///
    /// 为什么需要：这些参数（HKDF info、salt/nonce/tag 长度、布局、编码）**一个都不能改**，
    /// 改任何一处都会让全库密文解不开，而症状是"数据全空"、极难定位。
    /// 2026-12-03 就因为把 info 从 `"FSJZ.field.v2"` 改成 `"FSJZ.field"`，
    /// 两千条日记一次性读不出来。跑一次只要毫秒级。
    public static func selfCheck() -> Bool {
        let key = "FSJZ.selfcheck.key"
        let plain = "自检 abc 123 !@#"

        let sealed = seal(plain, keyMaterial: key)
        guard sealed.isEmpty == false else { return false }
        guard open(sealed, keyMaterial: key) == plain else { return false }

        // 换一把密钥必须失败：证明认证标签真的在起作用
        guard open(sealed, keyMaterial: key + "-x") == nil else { return false }

        return true
    }

    // MARK: - Private

    private static func deriveKey(keyMaterial: String, salt: Data) -> SymmetricKey {
        let ikm = SymmetricKey(data: Data(keyMaterial.utf8))
        return HKDF<SHA256>.deriveKey(inputKeyMaterial: ikm,
                                      salt: salt,
                                      info: Data(hkdfInfo.utf8),
                                      outputByteCount: 32)
    }

    private static func randomBytes(_ count: Int) -> Data {
        var data = Data(capacity: count)
        for _ in 0..<count {
            data.append(UInt8.random(in: 0...255))
        }
        return data
    }
}
