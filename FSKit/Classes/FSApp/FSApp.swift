//
//  FSApp.swift
//  FSApp
//
//  Created by FudonFuchina on 2019/12/1.
//

import UIKit

public nonisolated var WIDTHFC: Double {
    FSApp.shared.width
}

public nonisolated var HEIGHTFC: Double {
    FSApp.shared.height
}

public nonisolated final class FSApp: @unchecked Sendable {

    // 2026-10-17：Pod 与主 App 统一为默认主隔离后，nonisolated(unsafe) 反而报错，故移除。
    public static let shared = FSApp()

    public var width:  Double = 0
    public var height: Double = 0

    /// 屏幕方向，如：.portrait
    public var orientation: UIInterfaceOrientationMask = .portrait

    private init() {}
}
