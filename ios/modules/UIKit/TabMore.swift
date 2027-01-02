import CoreGraphics

// What a bar of tabs has besides them: something of the app's over it, a row that gets small as one scrolls, tabs in groups, and a sidebar, which a phone doesn't show.
// Where the small row is, and what is beside it, is as SwiftUI has it.

/// Something that stays over the tabs, whichever one shows
@MainActor @preconcurrency open class UITabAccessory: NSObject {
    @_foreign("UITabAccessoryEnvironment") public nonisolated enum Environment: Int, Sendable { case unspecified, none, regular, inline }
    public let contentView: UIView
    public init(contentView: UIView) { self.contentView = contentView; super.init() }
}
/// The glass under it. It is no larger than that.
final class TabAccessoryPlate: UIView {
    private let cut = UIView()
    /// The app's own
    let content: UIView
    var stands = UITabAccessory.Environment.regular { didSet { if stands != oldValue { has { $0.tabAccessoryEnvironment = self.stands } } } }
    init(_ v: UIView) {
        content = v
        super.init(frame: .zero)
        has { $0.tabAccessoryEnvironment = self.stands }
        cut.clipsToBounds = true
        addSubview(cut)
        cut.addSubview(v)
        (v.translatesAutoresizingMaskIntoConstraints, v.autoresizingMask) = (true, [.flexibleWidth, .flexibleHeight])
    }
    required init?(coder: NSCoder) { nil }
    override func layoutSubviews() {
        super.layoutSubviews()
        cut.frame = bounds
        cut.layer.cornerRadius = bounds.height / 2
        cut.subviews.first?.frame = cut.bounds
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { Looks.glass(into: list, Looks.capsule(bounds), dark: traitCollection.userInterfaceStyle == .dark) }
}
/// The row gets small as a finger takes what is in the tab some way on, and large again on the way back. How long the way is isn't measured.
@MainActor final class TabFold {
    private unowned let own: UITabBarController
    var how = UITabBarController.MinimizeBehavior.automatic
    private var run: (of: ObjectIdentifier, at: CGFloat, by: CGFloat)?
    /// Made large by a press, it stays so until a finger is there again.
    private var isDeaf = false
    init(_ c: UITabBarController) { own = c }
    var shrinks: Bool { how == .onScrollDown || how == .onScrollUp }
    var isSmall: Bool { own.tabBar.isSmall }
    static func hears(_ v: UIScrollView) {
        guard v.isTracking || v.isDecelerating, let c = sequence(first: v as UIResponder, next: \.next).lazy.compactMap({ $0 as? UITabBarController }).first, c.folds.shrinks else { return }
        c.folds.scrolled(v)
    }
    private func scrolled(_ v: UIScrollView) {
        if v.isTracking { isDeaf = false }
        guard !isDeaf, v.contentSize.height > 0 else { run = nil; return }
        let least = -v.adjustedContentInset.top, most = max(least, v.contentSize.height + v.adjustedContentInset.bottom - v.bounds.height), y = min(most, max(least, v.contentOffset.y))
        guard let was = run, was.of == ObjectIdentifier(v) else { run = (ObjectIdentifier(v), y, 0); return }
        let d = y - was.at, by = d * was.by < 0 ? d : was.by + d
        run = (was.of, y, by)
        guard abs(by) > 12 || y <= least && how == .onScrollDown else { return }
        small(how == .onScrollDown ? by > 0 && y > least : by < 0)
    }
    func pressed() { (run, isDeaf) = (nil, true); small(false) }
    func small(_ now: Bool) {
        guard now != own.tabBar.isSmall else { return }
        own.tabBar.isSmall = now
        guard let v = own.viewIfLoaded, v.window != nil else { return }
        v.setNeedsLayout()
        UIView.animate(springDuration: 0.35, options: .allowUserInteraction) { v.layoutIfNeeded(); self.own.tabBar.layoutIfNeeded() }
    }
}

// MARK: Tabs in groups

extension UITab {
    /// Whether it has a place in the bar: one that is hidden has it too on a phone, and one of a narrow screen's rest has none.
    public var hasVisiblePlacement: Bool { tabBarController?.tabBar.items?.contains { $0 === item } ?? false }
    @_foreign("UITabPlacement") public nonisolated enum Placement: Int, Sendable { case automatic, `default`, optional, movable, pinned, fixed, sidebarOnly }
    /// The one in it that shows, or itself
    var leaf: UITab { (self as? UITabGroup)?.selectedChild?.leaf ?? self }
    func named(_ n: String) -> UITab? { identifier == n ? self : (self as? UITabGroup)?.children.lazy.compactMap { $0.named(n) }.first }
    /// Each group on the way to one shows the next.
    func leads(to t: UITab) { for one in sequence(first: t, next: { $0.parent }) { if one === self { (self as? UITabGroup)?.selectedChild = t === self ? nil : (self as? UITabGroup)?.selectedChild; break }; one.parent?.selectedChild = one } }
    /// The bar that it is in, by itself or in a group
    var bar: UITabBarController? { sequence(first: self, next: { $0.parent }).lazy.compactMap(\.tabBarController).first }
}
/// Tabs that a sidebar shows under a name. A phone's bar has one place for all of them, and the group's own screen is there, or that of the one that was chosen in it.
@MainActor @preconcurrency open class UITabGroup: UITab {
    @_foreign("UITabGroupSidebarAppearance") public nonisolated enum SidebarAppearance: Int, Sendable { case automatic, inline, rootSection }
    public init(title: String, image: UIImage? = nil, identifier: String, children: [UITab] = [], viewControllerProvider: ((UITab) -> UIViewController)? = nil) {
        self.children = children
        super.init(title: title, image: image, identifier: identifier, viewControllerProvider: viewControllerProvider)
        for one in children { one.parent = self }
    }
    open var children: [UITab] { didSet { for one in oldValue where one.parent === self { one.parent = nil }; for one in children { one.parent = self }; if let s = selectedChild, !children.contains(where: { $0 === s }) { selectedChild = nil } } }
    open var selectedChild: UITab? { didSet { if let s = selectedChild, !children.contains(where: { $0 === s }) { selectedChild = nil } } }
    open var defaultChildIdentifier: String?, managingNavigationController: UINavigationController?
    open var sidebarAppearance = SidebarAppearance.automatic, sidebarActions: [UIAction] = [], allowsReordering = false, displayOrderIdentifiers: [String] = []
    open var displayOrder: [UITab] { let first = displayOrderIdentifiers.compactMap { n in children.first { $0.identifier == n } }; return first + children.filter { c in !first.contains { $0 === c } } }
    open func tab(forIdentifier n: String) -> UITab? { children.lazy.compactMap { $0.named(n) }.first }
    /// Without a screen of its own it has that of the one that it names, or its first.
    private var first: UITab? { defaultChildIdentifier.flatMap(tab(forIdentifier:)) ?? children.first }
    override var stands: UIViewController? {
        let mine = viewController, one = selectedChild ?? (mine == nil ? first : nil)
        guard let n = managingNavigationController else { return one?.stands ?? mine }
        let line = [mine, one?.stands].compactMap { $0 }, all = bar.flatMap { b in b.delegate?.tabBarController(b, displayedViewControllersFor: one ?? self, proposedViewControllers: line) } ?? line
        if n.viewControllers.isEmpty || !n.viewControllers.starts(with: all, by: { $0 === $1 }) { n.viewControllers = all }
        n.tabBarItem = item
        return n
    }
}

// MARK: The sidebar that a phone doesn't show

extension UITabBarController {
    @MainActor @preconcurrency public final class Sidebar: NSObject {
        @_foreign("UITabBarControllerLayout") public nonisolated enum Layout: Int, Sendable { case automatic, overlap, tile }
        private unowned let own: UITabBarController
        init(_ c: UITabBarController) { own = c; super.init() }
        public weak var delegate: (any SidebarDelegate)?
        /// An app may ask for it, and a phone stays as it is.
        public var isHidden: Bool { get { true } set {} }
        public var preferredLayout = Layout.automatic, navigationOverflowItems: UIDeferredMenuElement?
        public var headerContentConfiguration: (any UIContentConfiguration)?, footerContentConfiguration: (any UIContentConfiguration)?, bottomBarView: UIView?
        public func reconfigureItem(for t: UITab) {}
        public func animateAlongsideTransition(_ a: @escaping () -> Void, completion: (() -> Void)? = nil) { a(); completion?() }
    }
    @MainActor @preconcurrency public protocol SidebarDelegate: NSObjectProtocol {
        func tabBarController(_ c: UITabBarController, sidebarVisibilityWillChange s: Sidebar, animator: any UITabBarController.Sidebar.Animating)
        func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, itemFor r: UITabSidebarItem.Request) -> UITabSidebarItem
    }
}
extension UITabBarController.Sidebar {
    @MainActor @preconcurrency public protocol Animating: NSObjectProtocol { func addAnimations(_ a: @escaping () -> Void); func addCompletion(_ c: @escaping () -> Void) }
}
extension UITabBarController.SidebarDelegate {
    public func tabBarController(_ c: UITabBarController, sidebarVisibilityWillChange s: UITabBarController.Sidebar, animator: any UITabBarController.Sidebar.Animating) {}
    public func tabBarController(_ c: UITabBarController, sidebar s: UITabBarController.Sidebar, itemFor r: UITabSidebarItem.Request) -> UITabSidebarItem { UITabSidebarItem(from: r) }
}
/// A line of a sidebar
@MainActor @preconcurrency open class UITabSidebarItem: NSObject {
    public enum Content { case tab(UITab), action(UIAction) }
    @MainActor public struct Request { public let content: Content; public var tab: UITab? { if case .tab(let t) = content { return t }; return nil }; public var action: UIAction? { if case .action(let a) = content { return a }; return nil } }
    public let content: Content
    public init(from r: Request) { content = r.content; super.init() }
    open var contentConfiguration: any UIContentConfiguration = UIListContentConfiguration.sidebarCell(), backgroundConfiguration = UIBackgroundConfiguration.listCell(), accessories: [UICellAccessory] = []
    open func defaultContentConfiguration() -> UIListContentConfiguration { .sidebarCell() }
}
