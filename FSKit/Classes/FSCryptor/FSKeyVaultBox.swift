//
//  FSKeyVaultBox.swift
//  FSKit
//
//  主密钥（MK）的"存档盒"：把随机主密钥用口令派生的密钥包起来，存成一段 JSON。
//
//  ## 要解决的问题
//  现在"口令 → 字段密钥"是 `MD5(口令)` 一步到位，导致：
//  1. 猜一个口令只要一次哈希，GPU 每秒十亿次；
//  2. 校验值 D 和字段密文（GCM 标签）都能当"猜对了没有"的判据。
//  所以库文件一泄露，口令强度就是全部防线。
//
//  ## 改法
//      主密钥 MK   = 32 字节随机数（不再由口令派生）
//      包裹密钥 KEK = PBKDF2-SHA256(keyMaterial, salt, 60 万轮)
//      wrap        = AES-GCM(KEK, MK)
//
//  每次猜测口令都要跑 60 万轮 PBKDF2，成本提高约 6 个数量级。
//  口令的正确性由"能否解开 wrap"判断，**不再需要单独的校验值 D**。
//
//  ## keyMaterial 是 B（= MD5(口令) 的大写 hex），不是口令原文
//  这样在钥匙串已有 B 的设备上，可以**无需用户再次输入**就建立/解开存档；
//  而攻击者拿到数据库时并没有 B，仍需先猜口令、算 MD5、再跑 60 万轮 PBKDF2。
//
//  ## JSON 结构（存 `b_cfg` 一行）
//      {"v":3,"kdf":"pbkdf2-sha256","iter":600000,"salt":"<base64 16B>","wrap":"<FSAead 密文>"}
//  `iter`/`kdf` 存在数据里而不是写死，将来要换算法或加轮数可以按条升级。
//

import Foundation

public nonisolated struct FSKeyVaultBox: Sendable {

    public static let configKey = "coreKeyVault.v3"
    public static let version = 3
    public static let kdfName = "pbkdf2-sha256"
    public static let masterKeyBytes = 32

    public let iterations: UInt32
    /// 16 字节盐，base64
    public let salt: String
    /// `FSAead` 密文：包裹后的主密钥
    public let wrap: String

    public init(iterations: UInt32, salt: String, wrap: String) {
        self.iterations = iterations
        self.salt = salt
        self.wrap = wrap
    }

    // MARK: - 建立

    /// 新建一个存档盒：随机主密钥 + 用 `keyMaterial`（B）派生的密钥包裹。
    /// 返回的 `masterKey` 就是将来加密字段用的密钥。
    public static func make(keyMaterial: String,
                            iterations: UInt32 = FSKdf.defaultIterations) -> (box: FSKeyVaultBox, masterKey: Data)? {
        let masterKey = FSKdf.randomMasterKey()
        guard let box = make(masterKey: masterKey, keyMaterial: keyMaterial, iterations: iterations) else {
            return nil
        }
        return (box, masterKey)
    }

    /// 用**同一把**主密钥重建存档盒（只换包裹它的口令）。
    ///
    /// 改核心密码走这条路：主密钥不变 ⇒ **业务数据一个字节都不用重加密**，
    /// 也就不存在"漏掉某个字段导致它永久解不开"那类风险。
    public static func make(masterKey: Data,
                            keyMaterial: String,
                            iterations: UInt32 = FSKdf.defaultIterations) -> FSKeyVaultBox? {
        guard keyMaterial.isEmpty == false, masterKey.count == masterKeyBytes else { return nil }

        let saltData = FSKdf.randomSalt()
        guard let kek = FSKdf.deriveKey(password: keyMaterial, salt: saltData, iterations: iterations) else {
            return nil
        }

        let wrap = FSAead.seal(masterKey.base64EncodedString(), keyMaterial: FSKdf.hexString(kek))
        guard wrap.isEmpty == false else { return nil }

        return FSKeyVaultBox(iterations: iterations,
                             salt: saltData.base64EncodedString(),
                             wrap: wrap)
    }

    // MARK: - 解开

    /// 用 `keyMaterial`（B）尝试解出主密钥。口令不对 / 存档损坏都返回 nil。
    ///
    /// 这一步本身就是**口令校验**：解不开 = 口令错（或存档被改坏）。
    /// 所以切到主密钥之后不再需要校验值 D。
    public func unlock(keyMaterial: String) -> Data? {
        guard keyMaterial.isEmpty == false else { return nil }
        guard let saltData = Data(base64Encoded: salt), saltData.isEmpty == false else { return nil }
        guard let kek = FSKdf.deriveKey(password: keyMaterial, salt: saltData, iterations: iterations) else {
            return nil
        }
        guard let text = FSAead.open(wrap, keyMaterial: FSKdf.hexString(kek)) else { return nil }
        guard let masterKey = Data(base64Encoded: text), masterKey.count == Self.masterKeyBytes else {
            return nil
        }
        return masterKey
    }

    // MARK: - 序列化

    public var json: String? {
        let dict: [String: Any] = [
            "v": Self.version,
            "kdf": Self.kdfName,
            "iter": Int(iterations),
            "salt": salt,
            "wrap": wrap,
        ]
        guard JSONSerialization.isValidJSONObject(dict),
              let data = try? JSONSerialization.data(withJSONObject: dict) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    /// 解析存档。**版本或算法不认识就返回 nil**（宁可不认，也不要按错的参数去派生）。
    public static func parse(_ text: String?) -> FSKeyVaultBox? {
        guard let text, text.isEmpty == false, let data = text.data(using: .utf8) else { return nil }
        guard let object = try? JSONSerialization.jsonObject(with: data),
              let dict = object as? [String: Any] else {
            return nil
        }
        guard let v = dict["v"] as? Int, v == version else { return nil }
        guard let kdf = dict["kdf"] as? String, kdf == kdfName else { return nil }
        guard let iter = dict["iter"] as? Int, iter > 0 else { return nil }
        guard let salt = dict["salt"] as? String, salt.isEmpty == false else { return nil }
        guard let wrap = dict["wrap"] as? String, wrap.isEmpty == false else { return nil }

        return FSKeyVaultBox(iterations: UInt32(iter), salt: salt, wrap: wrap)
    }
}
