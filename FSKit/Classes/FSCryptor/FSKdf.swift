//
//  FSKdf.swift
//  FSKit
//
//  口令 → 密钥 的**慢**派生。
//
//  ## 为什么必须有这个
//  现在"密码 → 字段密钥"是 `MD5(A)` 一步到位，猜一个密码只要一次哈希，
//  GPU 每秒能试十亿个。而校验值 D 和字段密文（GCM 认证标签）都能当"密码猜对了没有"的判据，
//  所以库文件一旦泄露，密码强度就是全部防线。
//
//  用 PBKDF2-SHA256 60 万轮后，每次猜测的成本从"一次哈希"变成"60 万次哈希"，
//  **同一份字典的攻击成本提高约 6 个数量级**。密码的作用也从"直接当密钥"
//  变成"只负责解开随机主密钥的包裹"。
//
//  ## 为什么是 PBKDF2 而不是 Argon2
//  - `CCKeyDerivationPBKDF` 系统自带，零第三方依赖；Argon2 要引入库。
//  - PBKDF2 不是内存硬（抗 GPU 弱于 Argon2），但 60 万轮足以把
//    "秒级" 推到 "月级"，对一个单人应用是合理的性价比。
//  - 参数写进 vault 的 JSON，将来要换算法/轮数可以按条升级，不用改代码。
//
//  60 万轮在 iPhone 上约 0.3~0.6 秒，**只在输密码解锁时跑一次**。
//

import Foundation
import CommonCrypto

public nonisolated enum FSKdf {

    /// 默认迭代轮数。写进 vault 存档，读取时以存档里的为准。
    public static let defaultIterations: UInt32 = 600_000

    /// 派生 32 字节密钥。失败返回 nil。
    public static func deriveKey(password: String,
                                 salt: Data,
                                 iterations: UInt32 = defaultIterations) -> Data? {
        guard password.isEmpty == false, salt.isEmpty == false, iterations > 0 else { return nil }
        guard let pwData = password.data(using: .utf8), pwData.isEmpty == false else { return nil }

        let saltData = salt
        var derived = Data(count: 32)

        let status = derived.withUnsafeMutableBytes { outBuf -> Int32 in
            saltData.withUnsafeBytes { saltBuf -> Int32 in
                pwData.withUnsafeBytes { pwBuf -> Int32 in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        pwBuf.baseAddress?.assumingMemoryBound(to: Int8.self), pwData.count,
                        saltBuf.baseAddress?.assumingMemoryBound(to: UInt8.self), saltData.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        iterations,
                        outBuf.baseAddress?.assumingMemoryBound(to: UInt8.self), 32
                    )
                }
            }
        }

        return status == kCCSuccess ? derived : nil
    }

    /// 随机盐（16 字节）。
    public static func randomSalt() -> Data {
        var data = Data(capacity: 16)
        for _ in 0..<16 {
            data.append(UInt8.random(in: 0...255))
        }
        return data
    }

    /// 随机主密钥（32 字节）。
    public static func randomMasterKey() -> Data {
        var data = Data(capacity: 32)
        for _ in 0..<32 {
            data.append(UInt8.random(in: 0...255))
        }
        return data
    }

    /// 把密钥字节转成十六进制串，用作 `FSAead` 的 keyMaterial。
    public static func hexString(_ data: Data) -> String {
        return data.map { String(format: "%02X", $0) }.joined()
    }
}
