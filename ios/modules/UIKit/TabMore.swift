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
    var stands = UITabAccessory.Environment.regular { didSet { if stands != oldValue { traitOverrides.tabAccessoryEnvironment = stands } } }
    init(_ v: UIView) {
        content = v
        super.init(frame: .zero)
        traitOverrides.tabAccessoryEnvironment = stands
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
    /// Measured on a phone: it goes by what it asks for, not by whether it is in the bar; where an app says which ones a narrow screen has, the rest have none.
    public var hasVisiblePlacement: Bool { tabBarController?.has(self) == true && preferredPlacement != .optional && preferredPlacement != .sidebarOnly }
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
    /// Of a sidebar's line for it, which a phone doesn't have
    open var isCollapsedByDefault = false, isSidebarDestination = false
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

extension UITab {
    /// The outermost of the groups that it is in that has a stack for the screens of its tabs
    public var managingTabGroup: UITabGroup? { sequence(first: self, next: { $0.parent }).dropFirst().compactMap { $0 as? UITabGroup }.last { $0.managingNavigationController != nil } }
}
extension UITabBarController {
    /// What neither the bar nor the sidebar covers
    public var contentLayoutGuide: UILayoutGuide {
        view.guide("UITabBarControllerContentLayoutGuide") { [weak self] v in
            guard let self, hasBar else { return .zero }
            return UIEdgeInsets(top: 0, left: 0, bottom: max(0, v.bounds.maxY - v.convert(tabBar.bounds, from: tabBar).minY), right: 0)
        }
    }
    public func performBatchUpdates(_ f: () -> Void) { f() }
    /// The one that stands out of the others. Who names none has the tab for searching stand by itself.
    public var prominentTabIdentifier: String? { get { nil } set { if let newValue, tab(forIdentifier: newValue) is UISearchTab == false { unready("a tab that stands out of the others: prominentTabIdentifier") } } }
    public func setProminentTabIdentifier(_ identifier: String?, animated: Bool) { prominentTabIdentifier = identifier }

    @MainActor @preconcurrency public final class Sidebar: NSObject {
        @_foreign("UITabBarControllerLayout") public nonisolated enum Layout: Int, Sendable { case automatic, overlap, tile }
        @_foreign("UITabBarControllerSidebarPlacement") public nonisolated enum Placement: Int, Sendable { case automatic, sidebar, tabBar }
        public enum ScrollTarget { case header, footer, tab(UITab) }
        private unowned let own: UITabBarController
        init(_ c: UITabBarController) { own = c; super.init() }
        public weak var delegate: (any Delegate)?
        public var isAvailable: Bool { false }
        /// An app may ask for it, and a phone stays as it is.
        public var isHidden: Bool { get { true } set {} }
        public var preferredLayout = Layout.automatic, preferredPlacement = Placement.automatic, navigationOverflowItems: UIDeferredMenuElement?
        public var headerContentConfiguration: (any UIContentConfiguration)?, footerContentConfiguration: (any UIContentConfiguration)?, bottomBarView: UIView?
        public func reconfigureItem(for t: UITab) {}
        public func scroll(to target: ScrollTarget, animated: Bool) {}
        public func animateAlongsideTransition(_ a: @escaping () -> Void, completion: (() -> Void)? = nil) { a(); completion?() }

        @MainActor @preconcurrency public protocol Animating: NSObjectProtocol { func addAnimations(_ a: @escaping () -> Void); func addCompletion(_ c: @escaping () -> Void) }
        /// None of it is asked of a phone.
        @MainActor @preconcurrency public protocol Delegate: NSObjectProtocol {
            func tabBarController(_ c: UITabBarController, sidebarVisibilityWillChange s: Sidebar, animator: any Animating)
            func tabBarController(_ c: UITabBarController, sidebarAvailabilityDidChange s: Sidebar)
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, itemFor r: UITabSidebarItem.Request) -> UITabSidebarItem
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, update item: UITabSidebarItem)
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, willBeginDisplaying tab: UITab)
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, didEndDisplaying tab: UITab)
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, leadingSwipeActionsConfigurationFor tab: UITab) -> UISwipeActionsConfiguration?
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, trailingSwipeActionsConfigurationFor tab: UITab) -> UISwipeActionsConfiguration?
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, contextMenuConfigurationFor tab: UITab) -> UIContextMenuConfiguration?
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, itemsForBeginning d: any UIDragSession, tab: UITab) -> [UIDragItem]
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, itemsForAddingTo d: any UIDragSession, tab: UITab) -> [UIDragItem]
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, sidebarAction a: UIAction, group: UITabGroup, operationForAcceptingItemsFrom d: any UIDropSession) -> UIDropOperation
            func tabBarController(_ c: UITabBarController, sidebar s: Sidebar, sidebarAction a: UIAction, group: UITabGroup, acceptItemsFrom d: any UIDropSession)
        }
    }
}
extension UITabBarController.Sidebar.Delegate {
    public typealias Bar = UITabBarController.Sidebar
    public func tabBarController(_ c: UITabBarController, sidebarVisibilityWillChange s: Bar, animator: any Bar.Animating) {}
    public func tabBarController(_ c: UITabBarController, sidebarAvailabilityDidChange s: Bar) {}
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, itemFor r: UITabSidebarItem.Request) -> UITabSidebarItem { UITabSidebarItem(request: r) }
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, update item: UITabSidebarItem) {}
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, willBeginDisplaying tab: UITab) {}
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, didEndDisplaying tab: UITab) {}
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, leadingSwipeActionsConfigurationFor tab: UITab) -> UISwipeActionsConfiguration? { nil }
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, trailingSwipeActionsConfigurationFor tab: UITab) -> UISwipeActionsConfiguration? { nil }
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, contextMenuConfigurationFor tab: UITab) -> UIContextMenuConfiguration? { nil }
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, itemsForBeginning d: any UIDragSession, tab: UITab) -> [UIDragItem] { [] }
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, itemsForAddingTo d: any UIDragSession, tab: UITab) -> [UIDragItem] { [] }
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, sidebarAction a: UIAction, group: UITabGroup, operationForAcceptingItemsFrom d: any UIDropSession) -> UIDropOperation { .cancel }
    public func tabBarController(_ c: UITabBarController, sidebar s: Bar, sidebarAction a: UIAction, group: UITabGroup, acceptItemsFrom d: any UIDropSession) {}
}
/// A line of a sidebar
@MainActor @preconcurrency open class UITabSidebarItem: NSObject {
    public enum Content { case tab(UITab), action(UIAction) }
    @MainActor @preconcurrency public final class Request: NSObject {
        public let content: Content
        init(_ c: Content) { content = c; super.init() }
        public var tab: UITab? { if case .tab(let t) = content { return t }; return nil }
        public var action: UIAction? { if case .action(let a) = content { return a }; return nil }
    }
    public let content: Content
    public init(request r: Request) { content = r.content; super.init() }
    open var contentConfiguration: any UIContentConfiguration = UIListContentConfiguration.sidebarCell(), backgroundConfiguration = UIBackgroundConfiguration.listCell(), accessories: [UICellAccessory] = []
    open var configurationState: UICellConfigurationState { UICellConfigurationState(traitCollection: .current) }
    open func defaultContentConfiguration() -> UIListContentConfiguration { .sidebarCell() }
    open func defaultBackgroundConfiguration() -> UIBackgroundConfiguration { .listCell() }
}
