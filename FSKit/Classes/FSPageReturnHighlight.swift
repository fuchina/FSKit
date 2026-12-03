//
//  FSPageReturnHighlight.swift
//  FSKit
//
//  页面跳转型 cell 高亮（与 FSCellHighlight 解耦，互不影响）：
//  - 点击 cell 时点亮（变灰），随后 push 进编辑/详情页；
//    在 push 转场过程中原 cell 仍可见，灰底被「保留」下来
//  - 编辑页 pop 回来时，自动监听 UINavigationController 的 will/didShow 通知
//    （用字符串字面量取通知名，避免 UIKit 在部分 Swift 版本未桥出类型化成员而报错）：
//    以「点击时刻」做去抖——点击后极短时间内的 willShow 视为 push 转场而忽略，
//    超过阈值的 willShow 才视为返回，灰底延后一帧淡出，与 pop 动画并行；
//    完全不依赖 VC 实例比较、不依赖网络请求，也无需调用方挂任何生命周期
//
//  ★★ 真·无痕插拔（推荐用法）：用 FSPageReturnList 容器包住你的 List/ForEach，
//     容器内部用 `@State` 托管共享 store 并经 `.environment(_:)` 自动下发给每个 row。
//     调用方 **零属性、零传参、零生命周期 override**，row 内部自检测返回并淡出：
//  ```
//  FSPageReturnList {                       // ← 容器托管 store，自动注入
//      List {
//          ForEach(items, id: \.id) { model in
//              FSPageReturnRow(id: model.aid, onTap: { pushEdit(model) }) {
//                  MyRow(model: model)      // ← row 从环境里拿 store，无需传
//              }
//          }
//      }
//  }
//  ```
//  ⚠️ 前提：承载这棵 SwiftUI 树的 UIHostingController **只建一次、靠数据驱动刷新**
//     （数据用 `@Observable` 驱动 List）。若宿主每次 reload 都销毁重建
//     整棵树，容器的 `@State` 会随树一起新建 → store 被重置 → 灰底丢失、看不到淡出。
//     UIKit 宿主请务必「hosting 建一次 + 数据驱动」，不要在每次刷新里重建 rootView。
//
//  ⚠️ FSPageReturnRow 用 `@Environment(FSPageReturnHighlight.self)` 取共享 store，
//     **必须**包在 FSPageReturnList 之内使用；脱离容器单独使用会因环境值缺失而崩溃。
//
//  ★ content 铺满整行的注意事项：
//     FSPageReturnRow 的 content 需使用「主动撑满」的布局（如 HStack{...Spacer()}），
//     不要只用 frame(maxWidth: .infinity)——Button 在 List 里是紧凑布局，被动等约束撑不开。
//     参照 FSBirthRow 的写法：HStack{ content; Spacer() }。
//

import Observation
import SwiftUI
import UIKit

/// 高亮状态容器（由 FSPageReturnList 用 `@State` 托管，经 environment 共享给所有 row）：
/// 点击点亮某个 id（变灰）；当页面从下一级（编辑/详情）pop 回来、导航重新显示本页时
/// 自动熄灭并触发淡出。用「点击时刻」做去抖：点击后立即发生的 push 转场对应的
/// will/didShow 被忽略，仅处理稍后（用户返回）的通知，避免依赖 VC 实例比较、更稳健。
@Observable
public final class FSPageReturnHighlight {
    public var highlightedId: AnyHashable?
    /// 最近一次点击（点亮）的时间戳，用于区分「push 转场」与「pop 返回」
    @ObservationIgnored private var tapTime: TimeInterval = 0
    // 2026-10-17：deinit 是 nonisolated，读被主隔离化的属性会报错；本属性仅在
    // init 里写入、deinit 里遍历移除，改 nonisolated(unsafe) 不改变任何逻辑。
    @ObservationIgnored nonisolated(unsafe) private var tokens: [NSObjectProtocol] = []

    public init() {
        let names = [
            "UINavigationControllerWillShowViewControllerNotification",
            "UINavigationControllerDidShowViewControllerNotification"
        ]
        for name in names {
            let t = NotificationCenter.default.addObserver(
                forName: Notification.Name(name),
                object: nil, queue: .main
            ) { [weak self] _ in
                // 2026-10-17：观察者挂在 queue: .main 上，必定在主隔离域执行。
                MainActor.assumeIsolated { self?.resetIfReturning() }
            }
            tokens.append(t)
        }
    }

    /// 幂等复位：距最近一次点击超过 0.6s（即「不是 push 转场，而是用户返回」）则清空高亮。
    /// 可被任意多个来源并发调用（UIKit 导航通知 / SwiftUI onAppear / 生命周期探针）；
    /// 重复调用、以及本就为 nil 时的调用都是**无副作用 no-op** ⇒ 多源冗余是安全的。
    public func resetIfReturning() {
        if Date().timeIntervalSince1970 - self.tapTime > 0.6 {
            DispatchQueue.main.async { [weak self] in
                self?.highlightedId = nil
            }
        }
    }

    deinit {
        for t in tokens {
            NotificationCenter.default.removeObserver(t)
        }
    }

    public func highlight(_ id: AnyHashable) {
        highlightedId = id
        tapTime = Date().timeIntervalSince1970
    }
}

/// 无痕容器：用 `@State` 托管一份共享的 FSPageReturnHighlight，
/// 并通过 `.environment(_:)` 自动下发给内部所有 FSPageReturnRow。
public struct FSPageReturnList<Content: View>: View {
    @State private var store = FSPageReturnHighlight()
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .environment(store)
            // 全 SwiftUI 化后 UINavigationController 通知不再可靠：
            // 多路冗余触发同一个**幂等**复位（谁先到都行，重复调用无副作用）
            .onAppear { store.resetIfReturning() }
            // 2026-10-31：原 `FSPageReturnLifecycleProbe`（UIViewControllerRepresentable +
            // viewWillAppear）已删除，改走纯 SwiftUI 的 `fsOnPageReturn`。
            // delay: 0 ⇒ 下一帧复位，灰底淡出与 pop 转场**并行**（与探针时的视觉效果一致）。
            .fsOnPageReturn(delay: 0) { store.resetIfReturning() }
    }
}

/// 点击高亮行：点击瞬间点亮灰底并触发 onTap（通常 push 下一页），
/// 灰底保持到「被盖住的页面 pop 回来」时由共享 store 自动复位淡出。
/// 长按（按住）期间也会变灰（ButtonStyle.isPressed 驱动），松手恢复，不导航。
/// store 由外层 FSPageReturnList 经 `@Environment(FSPageReturnHighlight.self)` 注入，无需调用方传入。
///
/// ⚠️ content 需用「主动撑满」的布局方式（HStack+Spacer），不要只用 frame(maxWidth: .infinity)——
/// Button 在 List 里是紧凑布局，被动等约束撑不开。参照 FSBirthRow：HStack{ content; Spacer() }。
public struct FSPageReturnRow<Content: View>: View {
    @Environment(FSPageReturnHighlight.self) private var store
    private let id: AnyHashable
    private let onTap: () -> Void
    private let content: Content
    private let fadeDuration: Double
    private let pressedColor: Color
    private let normalColor: Color

    public init(id: AnyHashable,
                fadeDuration: Double = 0.6,
                pressedColor: Color = FSColor.systemGray3,
                normalColor: Color = Color.white,
                onTap: @escaping () -> Void,
                @ViewBuilder content: () -> Content) {
        self.id = id
        self.fadeDuration = fadeDuration
        self.pressedColor = pressedColor
        self.normalColor = normalColor
        self.onTap = onTap
        self.content = content()
    }

    public var body: some View {
        let on = store.highlightedId.map { $0 == id } ?? false
        return Button {
            store.highlight(id)
            onTap()
        } label: {
            content
        }
        .buttonStyle(FSPageReturnPressStyle(
            pressedColor: pressedColor,
            normalColor: normalColor,
            isHighlighted: on,
            fadeDuration: fadeDuration
        ))
    }
}

/// FSPageReturnRow 专用按钮样式：合并「按压即时变灰（isPressed）」与「跨页保留灰底（isHighlighted）」。
///
/// - 长按：isPressed=true 变灰、松手恢复、不触发 action → 不导航。
/// - 点击：按下 isPressed 变灰 → 松手 action 触发 store.highlight(id) 置 on=true（灰底由 store 接管保留）+ onTap 导航；
///   返回时 store 置空 on=false → 淡出。
///
/// ★ 关键：ButtonStyle 的 background 加在 label 上，所以 label（content）必须撑满 Button 宽度，
///   灰底才能铺满整行。因此调用方的 content 需用「主动撑满」的布局（HStack+Spacer），
///   不要只用 frame(maxWidth: .infinity)——Button 紧凑布局下被动等约束撑不开。
private struct FSPageReturnPressStyle: ButtonStyle {
    private let pressedColor: Color
    private let normalColor: Color
    private let isHighlighted: Bool
    private let fadeDuration: Double

    init(pressedColor: Color, normalColor: Color, isHighlighted: Bool, fadeDuration: Double) {
        self.pressedColor = pressedColor
        self.normalColor = normalColor
        self.isHighlighted = isHighlighted
        self.fadeDuration = fadeDuration
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background((configuration.isPressed || isHighlighted) ? pressedColor : normalColor)
            .animation(FSCellFadeAnimation(response: fadeDuration), value: configuration.isPressed || isHighlighted)
    }
}

// MARK: - 全 SwiftUI 导航栈（替代 UINavigationController）

// MARK: - 路由通道
//
// path 里只有 `FSPageValue` 一种元素，元素身份是**页面类型本身**（`ObjectIdentifier`），
// 页面视图由该类型自己的 `fsMakeView(_:router:)` 解析 —— 栈里不再持有任何闭包，
// 也不再有任何手写页面名字面量 ⇒ path 可读、可打点、可做深链；
// 视图只在该页被真正渲染时构造一次。

/// 可入栈的页面标识。实现者是**值类型**，只带本页需要的参数。
///
/// ```
/// struct FSDemoPage: FSPageTarget {
///     let pwd: String
///     static func fsMakeView(_ page: Self, router: FSNavRouter) -> AnyView { AnyView(FSDemoView(pwd: page.pwd)) }
/// }
/// router.push(FSDemoPage(pwd: pwd))
/// router.popTo(FSDemoPage.self)
/// ```
nonisolated public protocol FSPageTarget: Hashable {

    /// 由值构造页面视图。放在本页文件里，避免 FSKit 反向依赖各业务 pod。
    static func fsMakeView(_ page: Self, router: FSNavRouter) -> AnyView
}

nonisolated public extension FSPageTarget {

    /// 页面身份 = **类型本身**。`popTo` / `removeSilently` / `contains` 全部比这个令牌，
    /// 路由值里不存、不读任何页面名字符串；页面改名或删除后调用点直接是**编译错误**。
    static var fsPageID: ObjectIdentifier { ObjectIdentifier(Self.self) }

    /// 仅供日志 / 泄漏打点展示，由运行时从类型名派生 —— 不手写，就不会写错、不会与类型脱节。
    static var fsPageLabel: String { String(describing: Self.self) }

    /// 同类型即相等：路由值的身份由 `FSPageValue.uid` 承担，**不参与视图 diff** ——
    /// 因此实现者不必让每个字段都 Hashable（store 类、回调闭包都能直接放进路由值）。
    static func == (lhs: Self, rhs: Self) -> Bool { true }

    func hash(into hasher: inout Hasher) { hasher.combine(Self.fsPageID) }
}

/// 数据通道的栈元素。`uid` 只为「同一参数连续 push 两次」保留独立身份，
/// 不参与语义 —— 页面语义完全由 `target` 的**类型**决定。
public struct FSPageValue: Hashable, Identifiable {

    public let uid: UUID
    /// 页面类型令牌（取代原先的 `name: String`）
    public let pageID: ObjectIdentifier
    public let target: AnyHashable

    public var id: UUID { uid }

    /// 日志 / 泄漏打点用的页面名：**用到时现算**（取动态类型名），路由值里不存字符串
    public var label: String { String(describing: type(of: target.base)) }

    public init<T: FSPageTarget>(_ target: T) {
        self.uid = UUID()
        self.pageID = T.fsPageID
        self.target = AnyHashable(target)
    }

    /// `router` 只在构造目标视图那一刻才拿得到（它就是本栈的路由器），
    /// 因此由 `navigationDestination` 传进来，而不是塞进路由值 ——
    /// 路由值持有 router 会和 `router.path` 形成引用环。
    public func makeView(router: FSNavRouter) -> AnyView {
        guard let anyTarget = target.base as? any FSPageTarget else {
            assertionFailure("FSPageValue: \(label) 不是 FSPageTarget")
            return AnyView(EmptyView())
        }
        return Self.open(anyTarget, router: router)
    }

    /// 打开存在类型：Swift 5.7+ 的隐式打开，静态派发到各自的 `fsMakeView`
    private static func open<T: FSPageTarget>(_ page: T, router: FSNavRouter) -> AnyView {
        T.fsMakeView(page, router: router)
    }
}

/// 导航路由器：**每个 NavigationStack 一个实例**（每个 tab 一个；模态里另开栈则另建）。
/// 对齐原 UINavigationController 的 push / pop / popTo / popToRoot 语义。
@Observable
public final class FSNavRouter {

    public var path: [FSPageValue] = []

    public init() {}

    public var depth: Int { path.count }
    public var isAtRoot: Bool { path.isEmpty }

    /// 压入一个页面值，视图由该类型自己的 `fsMakeView` 解析。
    public func push<T: FSPageTarget>(_ target: T) {
        path.append(FSPageValue(target))
    }

    /// 等价 `popViewController(animated:)`
    public func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// 等价 `popToViewController(_:animated:)`（回退到该**类型**的页，该页保留）。
    /// 传的是页面类型 —— `router.popTo(CostPage.self)`：页面改名 / 删除后这里是**编译错误**，
    /// 不会再有「字符串写错也编译通过、运行时静默不返回」。
    public func popTo<T: FSPageTarget>(_ type: T.Type) {
        let id = ObjectIdentifier(type)
        guard let idx = path.lastIndex(where: { $0.pageID == id }) else { return }
        path.removeLast(path.count - idx - 1)
    }

    /// 栈里是否存在该类型的页（不看参数）。用于「要不要再 push 一层」这类判断。
    public func contains<T: FSPageTarget>(_ type: T.Type) -> Bool {
        let id = ObjectIdentifier(type)
        return path.contains { $0.pageID == id }
    }

    /// 等价 `popToRootViewController(animated:)`
    public func popToRoot() { path.removeAll() }

    /// 连续弹掉 n 层
    public func pop(_ count: Int) {
        guard count > 0, !path.isEmpty else { return }
        path.removeLast(min(count, path.count))
    }

    /// 无声删除栈中**任意一层**（不动栈顶），对应「A → B → C 之后把 B 从历史里抹掉」的替换式跳转。
    /// 与 `pop(_:)` 的区别：pop 只动栈顶且带转场，本方法可删中间层并关掉动画。
    /// 该类型不存在、或它已经是栈顶时不做任何事（栈顶请用 `pop()`）。
    ///
    /// 2026-11-06 改名：原名 `removeHidden` 读起来像「隐藏」，实际是**无转场地从栈里摘掉**。
    public func removeSilently<T: FSPageTarget>(_ type: T.Type) {
        let id = ObjectIdentifier(type)
        guard let idx = path.lastIndex(where: { $0.pageID == id }), idx < path.count - 1 else { return }
        var txn = Transaction()
        txn.disablesAnimations = true
        withTransaction(txn) { _ = path.remove(at: idx) }
    }
}

// MARK: - 环境注入

private struct FSNavRouterKey: EnvironmentKey {
    // Swift 6 语言模式（2026-10-15）：EnvironmentKey 的默认值会被任意隔离域读取，
    // 而 FSNavRouter 的定义即在本文件内 —— 外部扩展补 `@unchecked Sendable`
    // 不足以通过该检查，故只能就地声明。
    // 仅此一行，不涉及分页返回高亮的任何逻辑。
    static let defaultValue = FSNavRouter()
}

public extension EnvironmentValues {
    /// 当前 NavigationStack 的路由器。未在 `FSPushStack` 内时为兜底空栈（push 无效但不崩）。
    var fsNavRouter: FSNavRouter {
        get { self[FSNavRouterKey.self] }
        set { self[FSNavRouterKey.self] = newValue }
    }
}

// MARK: - 栈容器

/// 一个 tab / 一个模态的根：NavigationStack + 路由器注入 + 目标页解析。
/// ```
/// FSPushStack {
///     MyRootScreen()          // 内部用 @Environment(\.fsNavRouter) 拿 router
/// }
/// ```
public struct FSPushStack<Content: View>: View {

    @State private var router = FSNavRouter()
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        // `@Observable` 下 `@State` 不产出 projectedValue ⇒ 用局部 @Bindable 取 `$router.path`
        @Bindable var router = router

        return NavigationStack(path: $router.path) {
            content
                .navigationDestination(for: FSPageValue.self) { value in
                    value.makeView(router: router)
                }
        }
        // 二级页隐藏 tab bar（对齐原 FSNavigationController 的 `hidesBottomBarWhenPushed` 行为）。
        //
        // 2026-10-15 修复：显隐原来写在 `navigationDestination` 的内容上，pop 回一级页要等目标页
        // 视图被移除后才恢复 tab bar ⇒ tab bar 在转场动画结束后才「跳」出来，很生硬。
        // 现改为**绑在 `router.path` 上、挂在 NavigationStack 外层**，push / pop 的同一帧内
        // tab bar 就随转场一起滑入滑出。
        .toolbar(router.path.isEmpty ? .visible : .hidden, for: .tabBar)
        .environment(\.fsNavRouter, router)
        // pop 时自动对「挂过 debugDealloc 的页面」启动泄漏检测（见 FSDeallocModifier.swift）
        .fsLeakCheckOnPop(router.path)
    }
}

// MARK: - 跨 tab 界面状态

/// 剪切板角标这类**跨 tab** 状态的宿主（原来挂 `UITabBarController` 上遍历取）。
///
/// ★ 2026-11-02：解锁门禁整体下线后，`anyPushed` / `popAllToRoot` 已无调用点，一并删除。
/// ★ 2026-11-06：`routers` / `register` 删除 —— 解锁门禁下线后已无任何读取方，
///   `FSPushStack` 不再登记；各 tab 的 router 只活在各自的 `@State` 里。
/// ★ 2026-11-06：改名 `FSStackRegistry` → `FSTabBadgeCenter`。栈早已不在这里登记，
///   当前唯一成员就是 tab 角标状态，旧名名不副实；也不并入 `FSApp`——它是**观察型状态**，
///   需要 `@Observable` 让根 TabView 的 `.badge` 跟着刷新。
@Observable
@MainActor
public final class FSTabBadgeCenter {

    public static let shared = FSTabBadgeCenter()

    /// 剪切板是否有内容（原 `tabBarItem.badgeValue = "1"`，清空时置 nil）——由根 TabView 的 `.badge` 呈现
    public var pasteboardHasContent = false

    public init() {}
}

public struct FSPageBackground: ViewModifier {
    public init() {}
    public func body(content: Content) -> some View {
        content.background(FSColor.backColor.ignoresSafeArea())
    }
}

public extension View {
    func fsPageBackground() -> some View { modifier(FSPageBackground()) }
}

// MARK: - 顶层视图 / 控制器（替代 tabBarController / navigationController 取宿主）

public extension UIApplication {
    /// 当前 key window 的最上层控制器（UIKit 弹窗 / toast 宿主；不再依赖 nav 栈）
    static var fs_topVC: UIViewController {
        guard let scene = shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first,
              let root = window.rootViewController else {
            return UIViewController()
        }
        return fs_topMost(from: root)
    }

    static var fs_topView: UIView { fs_topVC.view }

    /// 收起键盘：沿 responder 链发 `resignFirstResponder`。
    ///
    /// 与 `fs_topView.endEditing(true)` 等价，但不依赖任何视图层级 ——
    /// 取不到 key window 时 `fs_topVC` 会返回一个游离的 `UIViewController()`，
    /// 它的 `view` 不在窗口层级里，`endEditing` 会静默失效。
    ///
    /// 另外这些调用点全在 View body 之外（静态方法 / Store 闭包），
    /// 而 `@FocusState` 只作用于 View 私有状态，那些位置根本拿不到。
    static func fs_endEditing() {
        shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    /// 窗口高度（= 屏幕高度；本 App 单窗口全屏）。
    ///
    /// 键盘 `endFrame` 是屏幕坐标，算遮挡量只需要一个高度基准，
    /// 没必要为此去取 `fs_topVC.view.window` —— 那条路径会递归
    /// `presentedViewController`，SwiftUI 有弹层时拿到的可能不是本页窗口。
    static var fs_screenHeight: Double {
        // CGFloat? → Double 不做隐式转换（Optional 不参与隐式转换），故先解包再返回
        guard let scene = shared.connectedScenes.first as? UIWindowScene else { return 0 }
        return scene.screen.bounds.height
    }

    /// 沿 `presentedViewController` 链取到最上层。
    /// 2026-12-03：nav / tab 两条分支已删 —— 全库已无 `UINavigationController` / `UITabBarController`
    /// 构造点（原 Tutu 的两个 nav 模态已改 SwiftUI sheet），条件永不成立。
    private static func fs_topMost(from vc: UIViewController) -> UIViewController {
        var top = vc
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}

