//
//  FSCryptor.swift
//  FSCryptor
//
//  Created by FudonFuchina on 2017/6/1.
//  Translated to Swift
//

import Foundation
import CommonCrypto

public enum FSCryptor {

    // MARK: - AES256 加解密

    /// 加密字符串（**统一入口**）：新写入一律 v2（AES-GCM）。
    ///
    /// ★ 2026-10-25：`nonisolated` —— 纯计算（`CommonCrypto` / `CryptoKit` 无共享状态），
    /// 供后台执行器建模时解密字段（`FSABBirthModel.name` / `FSAlertModel.content` 等）。
    /// 只标这两个公开入口，其余 3DES 等仍留主隔离，改动面最小。
    ///
    /// ★ 2026-12-03：改走 `FSAead`（v2）。空明文照旧可以加密（GCM 允许空明文），
    /// **不能**在这里加「空串直接返回空」的短路 —— `FSCardAPI.updateCard` 会因为
    /// note 为空被判成"加密失败"而存不进卡号。
    public nonisolated static func aes256EncryptString(_ content: String?, password: String?) -> String {
        guard let content = content, let password = password else { return "" }
        return FSAead.seal(content, keyMaterial: password)
    }

    /// 解密字符串（**统一入口**）。解不开返回空串。
    ///
    /// ★ 2026-12-03：旧 ECB 回退已删除 —— 全库字段**已经全部**是新格式
    ///   （迁移工具逐字段校验零失败后才做的删除）。留着只会让每次读取多一条
    ///   永不生效的分支，还把 ECB 解密能力留在包里。
    /// ★ 2026-10-25：`nonisolated` —— 见加密那条的说明；后台建模要用。
    public nonisolated static func aes256DecryptString(_ str: String?, password: String?) -> String {
        guard let str = str, let password = password, str != "(null)" else { return "" }
        return FSAead.open(str, keyMaterial: password) ?? ""
    }

    // MARK: - 3DES 加解密

    /// 3DES 加密
    public static func encryptUseDES(_ plainText: String?, key: String?) -> String {

        guard let plainText = plainText, let key = key else { return "" }
        guard let textData = plainText.data(using: .utf8) else { return "" }

        var buffer = [UInt8](repeating: 0, count: 1024)
        let iv: [UInt8] = [1, 2, 3, 4, 5, 6, 7, 8]
        var numBytesEncrypted: size_t = 0

        let cryptStatus = textData.withUnsafeBytes { textBytes in
            key.withCString { keyBytes in
                CCCrypt(
                    CCOperation(kCCEncrypt),
                    CCAlgorithm(kCCAlgorithmDES),
                    CCOptions(kCCOptionPKCS7Padding),
                    keyBytes,
                    kCCKeySizeDES,
                    iv,
                    textBytes.baseAddress,
                    textData.count,
                    &buffer,
                    1024,
                    &numBytesEncrypted
                )
            }
        }

        if cryptStatus == kCCSuccess {
            let data = Data(bytes: buffer, count: numBytesEncrypted)
            if let encodedData = GTMBase64.encode(data) {
                return String(data: encodedData, encoding: .utf8) ?? ""
            }
        }

        return ""
    }

    /// 3DES 解密
    public static func decryptUseDES(_ cipherText: String?, key: String?) -> String {

        guard let cipherText = cipherText, let key = key else { return "" }
        guard let cipherData = GTMBase64.decode(cipherText) else { return "" }

        var buffer = [UInt8](repeating: 0, count: 1024)
        let iv: [UInt8] = [1, 2, 3, 4, 5, 6, 7, 8]
        var numBytesDecrypted: size_t = 0

        let cryptStatus = cipherData.withUnsafeBytes { cipherBytes in
            key.withCString { keyBytes in
                CCCrypt(
                    CCOperation(kCCDecrypt),
                    CCAlgorithm(kCCAlgorithmDES),
                    CCOptions(kCCOptionPKCS7Padding),
                    keyBytes,
                    kCCKeySizeDES,
                    iv,
                    cipherBytes.baseAddress,
                    cipherData.count,
                    &buffer,
                    1024,
                    &numBytesDecrypted
                )
            }
        }

        if cryptStatus == kCCSuccess {
            let data = Data(bytes: buffer, count: numBytesDecrypted)
            return String(data: data, encoding: .utf8) ?? ""
        }

        return ""
    }

    // MARK: - RSA 加解密

    /// RSA 公钥加密
    public static func encryptString(_ str: String?) -> String {

        guard let str = str else { return "" }
        guard let publicPath = Bundle.main.path(forResource: "rsa_public_key", ofType: "pem"),
              let data = try? Data(contentsOf: URL(fileURLWithPath: publicPath)),
              let publicKey = String(data: data, encoding: .utf8) else {
            return ""
        }

        return RSA.encryptString(str, publicKey: publicKey)
    }

    /// RSA 私钥解密
    public static func decryptString(_ str: String?) -> String {
        guard let str = str else { return "" }
        guard let privatePath = Bundle.main.path(forResource: "rsa_private_key", ofType: "pem"),
              let data = try? Data(contentsOf: URL(fileURLWithPath: privatePath)),
              let privateKey = String(data: data, encoding: .utf8) else {
            return ""
        }
        return RSA.decryptString(str, privateKey: privateKey)
    }
}
