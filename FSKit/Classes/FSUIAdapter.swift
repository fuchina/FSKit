//
//  FSUIAdapterCore.swift
//  FSKit
//
//  Translated from Objective-C to Swift
//

import UIKit
import SwiftUI

// MARK: - Convenience Accessors
public var UIScreenLong: Double { FSUIAdapter.shared.screenBiggerValue }
public var UIScreenShort: Double { FSUIAdapter.shared.screenSmallerValue }
public var UIScreenHeight: Double {
    return HEIGHTFC
}
public var UIScreenWidth: Double {
    return WIDTHFC
}

// MARK: - FSUIAdapterModel
public final class FSUIAdapterModel {

    public let value0p5: Double
    public let value1: Double
    public let value2: Double
    public let value3: Double
    public let value4: Double
    public let value5: Double
    public let value6: Double
    public let value7: Double
    public let value7p5: Double
    public let value8: Double
    public let value9: Double
    public let value10: Double
    public let value11: Double
    public let value12: Double
    public let value13: Double
    public let value14: Double
    public let value15: Double
    public let value16: Double
    public let value17: Double
    public let value18: Double
    public let value19: Double
    public let value20: Double
    public let value22: Double
    public let value25: Double
    public let value26: Double
    public let value30: Double
    public let value36: Double
    public let value38: Double
    public let value40: Double
    public let value45: Double
    public let value46: Double
    public let value47: Double
    public let value50: Double
    public let value55: Double
    public let value60: Double
    public let value65: Double
    public let value70: Double
    public let value75: Double
    public let value80: Double
    public let value85: Double
    public let value90: Double
    public let value95: Double
    public let value100: Double
    public let value105: Double
    public let value110: Double
    public let value120: Double
    public let value125: Double
    public let value130: Double
    public let value135: Double
    public let value140: Double
    public let value145: Double
    public let value150: Double
    public let value160: Double
    public let value165: Double
    public let value170: Double
    public let value180: Double
    public let value190: Double
    public let value200: Double
    public let value210: Double
    public let value230: Double
    public let value250: Double
    public let value260: Double
    public let value270: Double
    public let value280: Double
    public let value290: Double
    public let value300: Double
    public let value310: Double
    public let value320: Double
    public let value330: Double
    public let value340: Double
    public let value350: Double
    public let value375: Double
    public let value400: Double
    public let value500: Double
    public let value650: Double

    public init(ratio: Double) {
        value0p5 = 0.5 * ratio
        value1 = 1 * ratio
        value2 = 2 * ratio
        value3 = 3 * ratio
        value4 = 4 * ratio
        value5 = 5 * ratio
        value6 = 6 * ratio
        value7 = 7 * ratio
        value7p5 = 7.5 * ratio
        value8 = 8 * ratio
        value9 = 9 * ratio
        value10 = ceil(10 * ratio)
        value11 = ceil(11 * ratio)
        value12 = ceil(12 * ratio)
        value13 = ceil(13 * ratio)
        value14 = ceil(14 * ratio)
        value15 = ceil(15 * ratio)
        value16 = ceil(16 * ratio)
        value17 = ceil(17 * ratio)
        value18 = ceil(18 * ratio)
        value19 = ceil(19 * ratio)
        value20 = ceil(20 * ratio)
        value22 = ceil(22 * ratio)
        value25 = ceil(25 * ratio)
        value26 = ceil(26 * ratio)
        value30 = ceil(30 * ratio)
        value36 = ceil(36 * ratio)
        value38 = ceil(38 * ratio)
        value40 = ceil(40 * ratio)
        value45 = ceil(45 * ratio)
        value46 = ceil(46 * ratio)
        value47 = ceil(47 * ratio)
        value50 = ceil(50 * ratio)
        value55 = ceil(55 * ratio)
        value60 = ceil(60 * ratio)
        value65 = ceil(65 * ratio)
        value70 = ceil(70 * ratio)
        value75 = ceil(75 * ratio)
        value80 = ceil(80 * ratio)
        value85 = ceil(85 * ratio)
        value90 = ceil(90 * ratio)
        value95 = ceil(95 * ratio)
        value100 = ceil(100 * ratio)
        value105 = ceil(105 * ratio)
        value110 = ceil(110 * ratio)
        value120 = ceil(120 * ratio)
        value125 = ceil(125 * ratio)
        value130 = ceil(130 * ratio)
        value135 = ceil(135 * ratio)
        value140 = ceil(140 * ratio)
        value145 = ceil(145 * ratio)
        value150 = ceil(150 * ratio)
        value160 = ceil(160 * ratio)
        value165 = ceil(165 * ratio)
        value170 = ceil(170 * ratio)
        value180 = ceil(180 * ratio)
        value190 = ceil(190 * ratio)
        value200 = ceil(200 * ratio)
        value210 = ceil(210 * ratio)
        value230 = ceil(230 * ratio)
        value250 = ceil(250 * ratio)
        value260 = ceil(260 * ratio)
        value270 = ceil(270 * ratio)
        value280 = ceil(280 * ratio)
        value290 = ceil(290 * ratio)
        value300 = ceil(300 * ratio)
        value310 = ceil(310 * ratio)
        value320 = ceil(320 * ratio)
        value330 = ceil(330 * ratio)
        value340 = ceil(340 * ratio)
        value350 = ceil(350 * ratio)
        value375 = ceil(375 * ratio)
        value400 = ceil(400 * ratio)
        value500 = ceil(500 * ratio)
        value650 = ceil(650 * ratio)
    }
}


// MARK: - FSUIAdapterManager
public final class FSUIAdapter {

    // 2026-10-17：Pod 与主 App 统一为默认主隔离后，nonisolated(unsafe) 反而报错，故移除。
    public static let shared = FSUIAdapter()

    public let isIPad: Bool
    public let isIPhone: Bool
    public let screenSmallerValue: Double
    public let screenBiggerValue: Double

    private let originRatioForIPhone: Double
    private let originRatioForIPad: Double

    public private(set) lazy var model: FSUIAdapterModel = modelForRatio(2.16)
    public private(set) lazy var model1p88: FSUIAdapterModel = modelForRatio(1.88)
    public private(set) lazy var model1p75: FSUIAdapterModel = modelForRatio(1.75)
    public private(set) lazy var model1p6: FSUIAdapterModel = modelForRatio(1.6)
    public private(set) lazy var model1p3: FSUIAdapterModel = modelForRatio(1.3)
    public private(set) lazy var model1p1: FSUIAdapterModel = modelForRatio(1.135)

    public var iPadValue: FSUIAdapterModel? {
        return isIPad ? model1p6 : nil
    }

    // Screen Height Ratios
    public private(set) var height05: Double = 0
    public private(set) var height10: Double = 0
    public private(set) var height15: Double = 0
    public private(set) var height20: Double = 0
    public private(set) var height25: Double = 0
    public private(set) var height30: Double = 0
    public private(set) var height35: Double = 0
    public private(set) var height40: Double = 0
    public private(set) var height45: Double = 0
    public private(set) var height50: Double = 0
    public private(set) var height55: Double = 0
    public private(set) var height60: Double = 0
    public private(set) var height65: Double = 0
    public private(set) var height70: Double = 0
    public private(set) var height75: Double = 0
    public private(set) var height80: Double = 0
    public private(set) var height85: Double = 0
    public private(set) var height90: Double = 0
    public private(set) var height95: Double = 0

    // Screen Width Ratios
    public private(set) var width05: Double = 0
    public private(set) var width10: Double = 0
    public private(set) var width15: Double = 0
    public private(set) var width20: Double = 0
    public private(set) var width25: Double = 0
    public private(set) var width30: Double = 0
    public private(set) var width35: Double = 0
    public private(set) var width40: Double = 0
    public private(set) var width45: Double = 0
    public private(set) var width50: Double = 0
    public private(set) var width55: Double = 0
    public private(set) var width60: Double = 0
    public private(set) var width65: Double = 0
    public private(set) var width70: Double = 0
    public private(set) var width75: Double = 0
    public private(set) var width80: Double = 0
    public private(set) var width85: Double = 0
    public private(set) var width90: Double = 0
    public private(set) var width95: Double = 0

    // Safe Area
    public var safeInsets: UIEdgeInsets = .zero {
        didSet {
            safeWidth = UIScreenWidth - safeInsets.left - safeInsets.right
            safeHeight = UIScreenHeight - safeInsets.top - safeInsets.bottom
        }
    }
    public private(set) var safeWidth: Double = 0
    public private(set) var safeHeight: Double = 0

    private init() {
        isIPad = UIDevice.current.userInterfaceIdiom == .pad
        isIPhone = UIDevice.current.userInterfaceIdiom == .phone

        if WIDTHFC > HEIGHTFC {
            screenSmallerValue = HEIGHTFC
            screenBiggerValue = WIDTHFC
        } else {
            screenSmallerValue = WIDTHFC
            screenBiggerValue = HEIGHTFC
        }

        originRatioForIPhone = screenSmallerValue / 375.0
        originRatioForIPad = screenSmallerValue / 810.0

        calculateScreenHeightRatios()
    }

    private func modelForRatio(_ iPadToIPhone: Double) -> FSUIAdapterModel {
        var ratio = originRatioForIPhone
        if isIPad {
            ratio = originRatioForIPad * iPadToIPhone
        }
        return FSUIAdapterModel(ratio: ratio)
    }

    private func calculateScreenHeightRatios() {
        height05 = ceil(screenSmallerValue * 0.05)
        height10 = ceil(screenSmallerValue * 0.10)
        height15 = ceil(screenSmallerValue * 0.15)
        height20 = ceil(screenSmallerValue * 0.20)
        height25 = ceil(screenSmallerValue * 0.25)
        height30 = ceil(screenSmallerValue * 0.30)
        height35 = ceil(screenSmallerValue * 0.35)
        height40 = ceil(screenSmallerValue * 0.40)
        height45 = ceil(screenSmallerValue * 0.45)
        height50 = ceil(screenSmallerValue * 0.50)
        height55 = ceil(screenSmallerValue * 0.55)
        height60 = ceil(screenSmallerValue * 0.60)
        height65 = ceil(screenSmallerValue * 0.65)
        height70 = ceil(screenSmallerValue * 0.70)
        height75 = ceil(screenSmallerValue * 0.75)
        height80 = ceil(screenSmallerValue * 0.80)
        height85 = ceil(screenSmallerValue * 0.85)
        height90 = ceil(screenSmallerValue * 0.90)
        height95 = ceil(screenSmallerValue * 0.95)

        width05 = ceil(screenBiggerValue * 0.05)
        width10 = ceil(screenBiggerValue * 0.10)
        width15 = ceil(screenBiggerValue * 0.15)
        width20 = ceil(screenBiggerValue * 0.20)
        width25 = ceil(screenBiggerValue * 0.25)
        width30 = ceil(screenBiggerValue * 0.30)
        width35 = ceil(screenBiggerValue * 0.35)
        width40 = ceil(screenBiggerValue * 0.40)
        width45 = ceil(screenBiggerValue * 0.45)
        width50 = ceil(screenBiggerValue * 0.50)
        width55 = ceil(screenBiggerValue * 0.55)
        width60 = ceil(screenBiggerValue * 0.60)
        width65 = ceil(screenBiggerValue * 0.65)
        width70 = ceil(screenBiggerValue * 0.70)
        width75 = ceil(screenBiggerValue * 0.75)
        width80 = ceil(screenBiggerValue * 0.80)
        width85 = ceil(screenBiggerValue * 0.85)
        width90 = ceil(screenBiggerValue * 0.90)
        width95 = ceil(screenBiggerValue * 0.95)
    }
}

// MARK: - Helper Function
public func differentValueForIPad(_ iPad: Double, _ iPhone: Double) -> Double {
    return FSUIAdapter.shared.isIPad ? iPad : iPhone
}

// MARK: - UIView Extension
public extension UIView {

    var fs_height: Double {
        get { frame.size.height }
        set {
            var newFrame = frame
            newFrame.size.height = newValue
            frame = newFrame
        }
    }

    var fs_width: Double {
        get { frame.size.width }
        set {
            var newFrame = frame
            newFrame.size.width = newValue
            frame = newFrame
        }
    }

    var fs_top: Double {
        get { frame.origin.y }
        set {
            var newFrame = frame
            newFrame.origin.y = newValue
            frame = newFrame
        }
    }

    var fs_left: Double {
        get { frame.origin.x }
        set {
            var newFrame = frame
            newFrame.origin.x = newValue
            frame = newFrame
        }
    }

    var fs_bottom: Double {
        get { frame.origin.y + frame.size.height }
        set {
            var newFrame = frame
            newFrame.origin.y = newValue - frame.size.height
            frame = newFrame
        }
    }

    var fs_right: Double {
        get { frame.origin.x + frame.size.width }
        set {
            let delta = newValue - (frame.origin.x + frame.size.width)
            var newFrame = frame
            newFrame.origin.x += delta
            frame = newFrame
        }
    }

    func fs_radius(radius: Double, corner: UIRectCorner) {
        if #available(iOS 11.0, *) {
            layer.cornerRadius = radius
            layer.maskedCorners = CACornerMask(rawValue: corner.rawValue)
        } else {
            let path = UIBezierPath(roundedRect: bounds, byRoundingCorners: corner, cornerRadii: CGSize(width: radius, height: radius))
            let maskLayer = CAShapeLayer()
            maskLayer.frame = bounds
            maskLayer.path = path.cgPath
            layer.mask = maskLayer
        }
    }


    func fs_corner(leftTop: Double, rightTop: Double, bottomLeft: Double, bottomRight: Double, frame: CGRect) {
        let width = frame.size.width
        let height = frame.size.height

        let maskPath = UIBezierPath()
        maskPath.lineWidth = 1.0
        maskPath.lineCapStyle = .round
        maskPath.lineJoinStyle = .round

        maskPath.move(to: CGPoint(x: bottomRight, y: height))
        maskPath.addLine(to: CGPoint(x: width - bottomRight, y: height))
        maskPath.addQuadCurve(to: CGPoint(x: width, y: height - bottomRight), controlPoint: CGPoint(x: width, y: height))
        maskPath.addLine(to: CGPoint(x: width, y: rightTop))
        maskPath.addQuadCurve(to: CGPoint(x: width - rightTop, y: 0), controlPoint: CGPoint(x: width, y: 0))
        maskPath.addLine(to: CGPoint(x: leftTop, y: 0))
        maskPath.addQuadCurve(to: CGPoint(x: 0, y: leftTop), controlPoint: .zero)
        maskPath.addLine(to: CGPoint(x: 0, y: height - bottomLeft))
        maskPath.addQuadCurve(to: CGPoint(x: bottomLeft, y: height), controlPoint: CGPoint(x: 0, y: height))

        let maskLayer = CAShapeLayer()
        maskLayer.frame = frame
        maskLayer.path = maskPath.cgPath
        layer.mask = maskLayer
    }

    @discardableResult
    static func fs_gradient(view: UIView, frame: CGRect, startPoint: CGPoint, endPoint: CGPoint, colors: [Any], locations: [NSNumber]) -> CAGradientLayer {
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = frame
        gradientLayer.startPoint = startPoint
        gradientLayer.endPoint = endPoint
        gradientLayer.colors = colors
        gradientLayer.locations = locations
        view.layer.insertSublayer(gradientLayer, at: 0)
        return gradientLayer
    }
}


// MARK: - 零尺寸 UIKit 探针（只做事件源，不承担任何导航 / 视图承载）
//
// 2026-10-31：原 `FSReturnProbe`（`viewWillAppear` → 返回回调）已删除 ——
// 「本页返回」统一改用纯 SwiftUI 的 `fsOnPageReturn` / `fsOnReturn`（见 FSPageReturnRefresh.swift），
// 只认 `router.path.count`，不再依赖 UIKit appearance（那条链在 NavigationStack pop 时不保证触发）。
//
// 本文件只剩「SwiftUI 至今没有对应 API」的平台能力缺口：摇一摇。

/// 摇一摇探针承载：`becomeFirstResponder` + `motionEnded`
private struct FSShakeProbe: UIViewControllerRepresentable {

    let onShake: () -> Void

    func makeUIViewController(context: Context) -> Probe { Probe(onShake: onShake) }

    func updateUIViewController(_ uiViewController: Probe, context: Context) {
        uiViewController.onShake = onShake
    }

    final class Probe: UIViewController {

        var onShake: () -> Void

        init(onShake: @escaping () -> Void) {
            self.onShake = onShake
            super.init(nibName: nil, bundle: nil)
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override var canBecomeFirstResponder: Bool { true }

        override func viewDidLoad() {
            super.viewDidLoad()
            UIApplication.shared.applicationSupportsShakeToEdit = true
        }

        // ⚠️ 必须在 viewDidAppear 而非 viewDidLoad 里 becomeFirstResponder：
        // viewDidLoad 时本 view 未必已进入 responder chain，摇一摇会收不到。
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            becomeFirstResponder()
        }

        override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            if event?.subtype == .motionShake {
                onShake()
            }
        }
    }
}

public extension View {

    /// 摇一摇回调（原 FSShakeBaseController 的 SwiftUI 等价物）
    ///
    /// 「本页返回 / 重新显示」请用 `fsOnPageReturn` / `fsOnReturn`（FSPageReturnRefresh.swift），
    /// 纯 SwiftUI 实现，不含本探针。
    func fsOnShake(_ action: @escaping () -> Void) -> some View {
        background(FSShakeProbe(onShake: action).frame(width: 0, height: 0))
    }
}
