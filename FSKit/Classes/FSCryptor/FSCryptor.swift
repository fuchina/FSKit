//
//  FSCryptor.swift
//  FSCryptor
//
//  Created by FudonFuchina on 2017/6/1.
//  Translated to Swift
//

import Foundation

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
}
