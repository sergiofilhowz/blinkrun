// UISplitViewController on a phone, where its columns are one stack: what is in the first one, and over it the others. Beside each other,
// as on an iPad, they aren't made.

@MainActor @preconcurrency public protocol UISplitViewControllerDelegate: NSObjectProtocol {
    func splitViewController(_ s: UISplitViewController, willChangeTo m: UISplitViewController.DisplayMode)
    func splitViewController(_ s: UISplitViewController, willShow c: UISplitViewController.Column)
    func splitViewController(_ s: UISplitViewController, willHide c: UISplitViewController.Column)
    func splitViewController(_ s: UISplitViewController, didShow c: UISplitViewController.Column)
    func splitViewController(_ s: UISplitViewController, didHide c: UISplitViewController.Column)
    /// Which of them is on top once they are one
    func splitViewController(_ s: UISplitViewController, topColumnForCollapsingToProposedTopColumn c: UISplitViewController.Column) -> UISplitViewController.Column
    func splitViewController(_ s: UISplitViewController, displayModeForExpandingToProposedDisplayMode m: UISplitViewController.DisplayMode) -> UISplitViewController.DisplayMode
    func splitViewControllerDidCollapse(_ s: UISplitViewController)
    func splitViewControllerDidExpand(_ s: UISplitViewController)
    func splitViewControllerInteractivePresentationGestureWillBegin(_ s: UISplitViewController)
    func splitViewControllerInteractivePresentationGestureDidEnd(_ s: UISplitViewController)
    func splitViewControllerSupportedInterfaceOrientations(_ s: UISplitViewController) -> UIInterfaceOrientationMask
    func splitViewControllerPreferredInterfaceOrientationForPresentation(_ s: UISplitViewController) -> UIInterfaceOrientation
    // Of one that has no style
    func primaryViewController(forCollapsing s: UISplitViewController) -> UIViewController?
    func primaryViewController(forExpanding s: UISplitViewController) -> UIViewController?
    func splitViewController(_ s: UISplitViewController, collapseSecondary b: UIViewController, onto a: UIViewController) -> Bool
    func splitViewController(_ s: UISplitViewController, separateSecondaryFrom a: UIViewController) -> UIViewController?
    func splitViewController(_ s: UISplitViewController, show c: UIViewController, sender: Any?) -> Bool
    func splitViewController(_ s: UISplitViewController, showDetail c: UIViewController, sender: Any?) -> Bool
    func targetDisplayModeForAction(in s: UISplitViewController) -> UISplitViewController.DisplayMode
}
extension UISplitViewControllerDelegate {
    public func splitViewController(_ s: UISplitViewController, willChangeTo m: UISplitViewController.DisplayMode) {}
    public func splitViewController(_ s: UISplitViewController, willShow c: UISplitViewController.Column) {}
    public func splitViewController(_ s: UISplitViewController, willHide c: UISplitViewController.Column) {}
    public func splitViewController(_ s: UISplitViewController, didShow c: UISplitViewController.Column) {}
    public func splitViewController(_ s: UISplitViewController, didHide c: UISplitViewController.Column) {}
    public func splitViewController(_ s: UISplitViewController, topColumnForCollapsingToProposedTopColumn c: UISplitViewController.Column) -> UISplitViewController.Column { c }
    public func splitViewController(_ s: UISplitViewController, displayModeForExpandingToProposedDisplayMode m: UISplitViewController.DisplayMode) -> UISplitViewController.DisplayMode { m }
    public func splitViewControllerDidCollapse(_ s: UISplitViewController) {}
    public func splitViewControllerDidExpand(_ s: UISplitViewController) {}
    public func splitViewControllerInteractivePresentationGestureWillBegin(_ s: UISplitViewController) {}
    public func splitViewControllerInteractivePresentationGestureDidEnd(_ s: UISplitViewController) {}
    public func splitViewControllerSupportedInterfaceOrientations(_ s: UISplitViewController) -> UIInterfaceOrientationMask { .allButUpsideDown }
    public func splitViewControllerPreferredInterfaceOrientationForPresentation(_ s: UISplitViewController) -> UIInterfaceOrientation { .portrait }
    public func primaryViewController(forCollapsing s: UISplitViewController) -> UIViewController? { nil }
    public func primaryViewController(forExpanding s: UISplitViewController) -> UIViewController? { nil }
    public func splitViewController(_ s: UISplitViewController, collapseSecondary b: UIViewController, onto a: UIViewController) -> Bool { false }
    public func splitViewController(_ s: UISplitViewController, separateSecondaryFrom a: UIViewController) -> UIViewController? { nil }
    public func splitViewController(_ s: UISplitViewController, show c: UIViewController, sender: Any?) -> Bool { false }
    public func splitViewController(_ s: UISplitViewController, showDetail c: UIViewController, sender: Any?) -> Bool { false }
    public func targetDisplayModeForAction(in s: UISplitViewController) -> UISplitViewController.DisplayMode { .automatic }
}

@MainActor @preconcurrency open class UISplitViewController: UIViewController {
    @_foreign public nonisolated enum Style: Int, Sendable { case unspecified, doubleColumn, tripleColumn }
    @_foreign public nonisolated enum Column: Int, Sendable { case primary, supplementary, secondary, compact, inspector }
    @_foreign public nonisolated enum SplitBehavior: Int, Sendable { case automatic, tile, overlay, displace }
    @_foreign public nonisolated enum PrimaryEdge: Int, Sendable { case leading, trailing }
    @_foreign public nonisolated enum BackgroundStyle: Int, Sendable { case none, sidebar }
    @_foreign public nonisolated enum DisplayModeButtonVisibility: Int, Sendable { case automatic, never, always }
    @_foreign public nonisolated enum LayoutEnvironment: Int, Sendable { case none, expanded, collapsed }
    @_foreign public nonisolated enum DisplayMode: Int, Sendable {
        case automatic, secondaryOnly, oneBesideSecondary, oneOverSecondary, twoBesideSecondary, twoOverSecondary, twoDisplaceSecondary
        public static let primaryHidden = Self.secondaryOnly, allVisible = Self.oneBesideSecondary, primaryOverlay = Self.oneOverSecondary
    }
    public nonisolated class var automaticDimension: CGFloat { -CGFloat(Float.greatestFiniteMagnitude) }

    public let style: Style
    public init(style s: Style) { style = s; super.init(nibName: nil, bundle: nil) }
    public override init(nibName: String?, bundle: Bundle?) { style = .unspecified; super.init(nibName: nibName, bundle: bundle) }
    public required init?(coder: NSCoder) { style = coder.nib?.columns ?? .unspecified; super.init(coder: coder); coder.nib?.read(self) }

    open weak var delegate: (any UISplitViewControllerDelegate)?
    open private(set) var isCollapsed = false { didSet { if isCollapsed != oldValue { NotificationCenter.default.post(name: UIViewController.showDetailTargetDidChangeNotification, object: self) } } }
    open private(set) var displayMode = DisplayMode.secondaryOnly
    open var preferredDisplayMode = DisplayMode.automatic, preferredSplitBehavior = SplitBehavior.automatic, primaryEdge = PrimaryEdge.leading, primaryBackgroundStyle = BackgroundStyle.sidebar
    open var splitBehavior: SplitBehavior { preferredSplitBehavior == .automatic ? .tile : preferredSplitBehavior }
    open var presentsWithGesture = true, showsSecondaryOnlyButton = false, displayModeButtonVisibility = DisplayModeButtonVisibility.automatic
    open var preferredPrimaryColumnWidthFraction = automaticDimension, preferredPrimaryColumnWidth = automaticDimension, minimumPrimaryColumnWidth = automaticDimension, maximumPrimaryColumnWidth = automaticDimension
    open var preferredSecondaryColumnWidthFraction = automaticDimension, preferredInspectorColumnWidthFraction = automaticDimension
    open var preferredSupplementaryColumnWidthFraction = automaticDimension, preferredSupplementaryColumnWidth = automaticDimension, minimumSupplementaryColumnWidth = automaticDimension, maximumSupplementaryColumnWidth = automaticDimension
    open var minimumSecondaryColumnWidth = automaticDimension, preferredSecondaryColumnWidth = automaticDimension, preferredInspectorColumnWidth = automaticDimension, minimumInspectorColumnWidth = automaticDimension, maximumInspectorColumnWidth = automaticDimension
    open var primaryColumnWidth: CGFloat { style == .tripleColumn ? 280 : 320 }
    open var supplementaryColumnWidth: CGFloat { style == .tripleColumn ? 340 : 0 }
    /// It changes nothing where there is one column.
    open private(set) lazy var displayModeButtonItem = UIBarButtonItem(image: UIImage(systemName: "sidebar.leading"), style: .plain, target: nil, action: nil)

    // MARK: Who is in which

    private var given: [Column: UIViewController] = [:], stacks: [Column: UINavigationController] = [:]
    private var root: UINavigationController? { stacks[.primary] }
    open func viewController(for c: Column) -> UIViewController? { given[c] }
    open func setViewController(_ c: UIViewController?, for k: Column) {
        guard given[k] !== c else { return }
        let was = stacks[k]
        (given[k], stacks[k]) = (c, c.map { c in c as? UINavigationController ?? UINavigationController(rootViewController: c) })
        guard isCollapsed else { return }
        if k == .primary || k == .compact || only { return gather(top: shown ?? .secondary) }
        if !(c is UINavigationController) { c?.loadViewIfNeeded() }
        // Who was there is followed by the new one where it stands.
        if let root, let was, let i = root.viewControllers.firstIndex(of: was) { quietly { root.viewControllers = Array(root.viewControllers.prefix(i)) + (stacks[k].map { [$0] } ?? []) + root.viewControllers.dropFirst(i + 1) } }
    }
    /// A phone has a screen of its own instead of the columns.
    private var only: Bool { given[.compact] != nil }
    /// As they were once given; while all are one, only the first.
    open var viewControllers: [UIViewController] {
        get { if style == .unspecified { return isCollapsed ? Array(old.prefix(1)) : old }; return (isCollapsed ? [.primary] : [.primary, .supplementary, .secondary]).compactMap { given[$0] } }
        set {
            if style == .unspecified { old = newValue; if isCollapsed { gather(top: .secondary) } } else { for (k, c) in zip([Column.primary, style == .tripleColumn ? .supplementary : .secondary, .secondary], newValue) { setViewController(c, for: k) } }
        }
    }
    private var old: [UIViewController] = []

    // MARK: One stack of them

    override var tellsFirst: Bool { true }
    override func coming(_ moves: Bool, enters: () -> Void = {}) -> () -> Void {
        // Where the app brings its own stacks it hears that they are one before the screen comes, and else after that.
        let isNew = !isCollapsed, brings = style == .unspecified ? old.first is UINavigationController : !given.values.contains { !($0 is UINavigationController) }
        collapse()
        if isNew, brings { delegate?.splitViewControllerDidCollapse(self) }
        let there = super.coming(moves, enters: enters)
        if isNew, !brings { delegate?.splitViewControllerDidCollapse(self) }
        return there
    }
    open override func viewWillLayoutSubviews() { super.viewWillLayoutSubviews(); if view.window != nil, !isCollapsed { collapse(); delegate?.splitViewControllerDidCollapse(self) } }
    open override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); children.first?.viewIfLoaded?.frame = view.bounds }
    private func collapse() {
        guard !isCollapsed else { return }
        if traitCollection.horizontalSizeClass == .regular { unready("the columns of a UISplitViewController beside each other, as an iPad has them") }
        isCollapsed = true
        gather(top: .secondary)
    }
    private func takes(_ c: UIViewController) {
        for one in children where one !== c { one.leaves() }
        guard c.parent !== self else { return }
        takesIn(c)
        c.view.frame = view.bounds
        c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(c.view)
        c.didMove(toParent: self)
    }
    private func gather(top: Column) {
        if style == .unspecified { return gatherOld() }
        for k in [Column.primary, .supplementary, .secondary, .compact] { if let c = given[k], !(c is UINavigationController) { c.loadViewIfNeeded() } }
        mode()
        if let c = given[.compact] { return takes(c) }
        guard let root else { return }
        let top = delegate?.splitViewController(self, topColumnForCollapsingToProposedTopColumn: given[top] == nil ? .primary : top) ?? top, order: [Column] = [.supplementary, .secondary]
        let over = top == .primary ? [] : order.prefix(top == .supplementary ? 1 : 2).filter { stacks[$0] != nil }
        comes(.primary)
        for k in over { stacks[k]!.viewControllers.first?.loadViewIfNeeded() }
        if let last = over.last { leaves(.primary); comes(last) }
        root.columns = self
        for k in over { stacks[k]!.columns = self }
        quietly { root.viewControllers = Array(root.viewControllers.prefix(1)) + over.map { stacks[$0]! } }
        takes(root)
    }
    private func gatherOld() {
        guard let first = old.first else { return mode() }
        for c in old.prefix(2) where !(c is UINavigationController) { c.loadViewIfNeeded() }
        mode()
        let all = delegate?.primaryViewController(forCollapsing: self) ?? first
        if old.count > 1 {
            let eaten = delegate?.splitViewController(self, collapseSecondary: old[1], onto: all) == true
            if !eaten { ((old[1] as? UINavigationController)?.viewControllers.first ?? old[1]).loadViewIfNeeded() }
            comes(.primary)
            if !eaten { all.collapseSecondaryViewController(old[1], for: self) }
        }
        takes(all)
    }
    func goes(_ second: UIViewController, onto n: UINavigationController) {
        (stacks[.primary], stacks[.secondary], n.columns) = (n, second as? UINavigationController, self)
        leaves(.primary)
        comes(.secondary)
        quietly { n.viewControllers += [second] }
    }
    private func mode() { if displayMode != .oneBesideSecondary { delegate?.splitViewController(self, willChangeTo: .oneBesideSecondary); displayMode = .oneBesideSecondary } }

    private func comes(_ c: Column) { delegate?.splitViewController(self, willShow: c); then { $0.delegate?.splitViewController($0, didShow: c) } }
    private func leaves(_ c: Column) { delegate?.splitViewController(self, willHide: c); then { $0.delegate?.splitViewController($0, didHide: c) } }
    /// Once what moves for it is there
    private func then(_ f: @escaping (UISplitViewController) -> Void) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if let t = root?.transitionCoordinator { t.animate(alongsideTransition: nil) { [weak self] _ in if let self { f(self) } } } else { f(self) }
        }
    }
    /// The column whose own screen is the one that is seen
    private var shown: Column? {
        guard let root, let last = root.viewControllers.last else { return nil }
        if root.viewControllers.count == 1 { return .primary }
        return stacks.first { $0.key != .primary && $0.value === last && $0.value.viewControllers.count == 1 }?.key
    }
    private var before: Column?, isQuiet = false
    private func quietly(_ f: () -> Void) { isQuiet = true; f(); isQuiet = false; before = shown }
    /// Somebody went on or back in one of the stacks.
    func turned(back: Bool) {
        let now = shown
        guard !isQuiet, now != before else { return }
        let was = before
        before = now
        if back, let now { comes(now) }
        if let was { leaves(was) }
        if !back, let now { comes(now) }
    }
    open func show(_ c: Column) {
        guard isCollapsed, !only, let root else { return }
        if c == .primary {
            guard root.viewControllers.count > 1 else { return }
            if let shown { leaves(shown) }
            return quietly { root.popToRootViewController(animated: true) }
        }
        guard let n = stacks[c] else { return }
        if root.viewControllers.contains(n) { return quietly { root.popToViewController(n, animated: true) } }
        n.columns = self
        // What is between them comes first, without a motion.
        if c == .secondary, let middle = stacks[.supplementary], !root.viewControllers.contains(middle) {
            middle.columns = self
            comes(.supplementary)
            if let shown { leaves(shown) }
            quietly { root.pushViewController(middle, animated: false) }
            root.view.layoutIfNeeded()
            leaves(.supplementary)
            comes(.secondary)
        } else if let shown { leaves(shown) }
        quietly { root.pushViewController(n, animated: true) }
    }
    open func hide(_ c: Column) {
        guard isCollapsed, !only, let root, c != .primary, let n = stacks[c], let i = root.viewControllers.firstIndex(of: n), i > 0 else { return }
        let to = root.viewControllers[i - 1]
        if let k = i == 1 ? .primary : stacks.first(where: { $0.value === to })?.key { comes(k) }
        quietly { root.popToViewController(to, animated: true) }
    }
    open func isShowing(_ c: Column) -> Bool { isCollapsed ? c == shown : false }

    open override func show(_ c: UIViewController, sender: Any?) {
        if style == .unspecified, delegate?.splitViewController(self, show: c, sender: sender) == true { return }
        if let n = children.first as? UINavigationController { n.pushViewController(c, animated: true) } else { present(c, animated: true) }
    }
    open override func showDetailViewController(_ c: UIViewController, sender: Any?) {
        if style == .unspecified {
            if delegate?.splitViewController(self, showDetail: c, sender: sender) == true { return }
            if isCollapsed { if let n = children.first as? UINavigationController { n.pushViewController(c, animated: true) } else { present(c, animated: true) } } else { old = Array(old.prefix(1)) + [c] }
            return
        }
        setViewController(c, for: .secondary)
        guard isCollapsed, !only, let root, let n = stacks[.secondary], !root.viewControllers.contains(n) else { return }
        n.columns = self
        root.pushViewController(n, animated: true)
    }
}
