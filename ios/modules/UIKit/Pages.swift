import CoreGraphics

// UIPageViewController: screens beside each other that a finger turns. It has the one before and the one after, never more.

@MainActor @preconcurrency public protocol UIPageViewControllerDataSource: NSObjectProtocol {
    func pageViewController(_ p: UIPageViewController, viewControllerBefore c: UIViewController) -> UIViewController?
    func pageViewController(_ p: UIPageViewController, viewControllerAfter c: UIViewController) -> UIViewController?
    /// Both said, it has dots under its pages.
    func presentationCount(for p: UIPageViewController) -> Int
    func presentationIndex(for p: UIPageViewController) -> Int
}
extension UIPageViewControllerDataSource {
    public func presentationCount(for p: UIPageViewController) -> Int { -1 }
    public func presentationIndex(for p: UIPageViewController) -> Int { -1 }
}
@MainActor @preconcurrency public protocol UIPageViewControllerDelegate: NSObjectProtocol {
    func pageViewController(_ p: UIPageViewController, willTransitionTo c: [UIViewController])
    func pageViewController(_ p: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers was: [UIViewController], transitionCompleted done: Bool)
    func pageViewController(_ p: UIPageViewController, spineLocationFor o: UIInterfaceOrientation) -> UIPageViewController.SpineLocation
    func pageViewControllerSupportedInterfaceOrientations(_ p: UIPageViewController) -> UIInterfaceOrientationMask
    func pageViewControllerPreferredInterfaceOrientationForPresentation(_ p: UIPageViewController) -> UIInterfaceOrientation
}
extension UIPageViewControllerDelegate {
    public func pageViewController(_ p: UIPageViewController, willTransitionTo c: [UIViewController]) {}
    public func pageViewController(_ p: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers was: [UIViewController], transitionCompleted done: Bool) {}
    public func pageViewController(_ p: UIPageViewController, spineLocationFor o: UIInterfaceOrientation) -> UIPageViewController.SpineLocation { .min }
    public func pageViewControllerSupportedInterfaceOrientations(_ p: UIPageViewController) -> UIInterfaceOrientationMask { .allButUpsideDown }
    public func pageViewControllerPreferredInterfaceOrientationForPresentation(_ p: UIPageViewController) -> UIInterfaceOrientation { .portrait }
}

@MainActor @preconcurrency open class UIPageViewController: UIViewController, UIScrollViewDelegate {
    @_foreign public nonisolated enum NavigationOrientation: Int, Sendable { case horizontal, vertical }
    @_foreign public nonisolated enum SpineLocation: Int, Sendable { case none, min, mid, max }
    @_foreign public nonisolated enum NavigationDirection: Int, Sendable { case forward, reverse }
    @_foreign public nonisolated enum TransitionStyle: Int, Sendable { case pageCurl, scroll }
    public nonisolated struct OptionsKey: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue r: String) { rawValue = r }; public static let spineLocation = Self(rawValue: "UIPageViewControllerOptionSpineLocationKey"), interPageSpacing = Self(rawValue: "UIPageViewControllerOptionInterPageSpacingKey") }
    public let transitionStyle: TransitionStyle, navigationOrientation: NavigationOrientation
    private let gap: CGFloat
    public init(transitionStyle s: TransitionStyle, navigationOrientation o: NavigationOrientation, options: [OptionsKey: Any]? = nil) {
        if s == .pageCurl { unready("pages that curl (UIPageViewController's .pageCurl)") }
        (transitionStyle, navigationOrientation, gap) = (s, o, CGFloat(number(options?[.interPageSpacing]) ?? 0))
        super.init(nibName: nil, bundle: nil)
    }
    public required init?(coder: NSCoder) { (transitionStyle, navigationOrientation, gap) = coder.nib?.turns ?? (.scroll, .horizontal, 0); super.init(coder: coder) }
    open var spineLocation: SpineLocation { .none }
    open var isDoubleSided = false
    open weak var delegate: (any UIPageViewControllerDelegate)?
    open weak var dataSource: (any UIPageViewControllerDataSource)? { didSet { asked = (false, false); viewIfLoaded?.setNeedsLayout() } }
    open var gestureRecognizers: [UIGestureRecognizer] { [] }

    private let scroll = Turner()
    private var now: UIViewController?, before: UIViewController?, after: UIViewController?, asked = (before: false, after: false)
    /// The one that an app put there is its page from then on, also while it comes.
    open var viewControllers: [UIViewController]? { ((byApp ? coming : nil) ?? now).map { [$0] } ?? [] }
    /// The one that a finger or the app brings, and what is to be said then.
    private var coming: UIViewController?, there: (() -> Void)?, away: (() -> Void)?, done: ((Bool) -> Void)?, byApp = false

    open override func loadView() {
        let v = UIView(frame: UIScreen.main.bounds)
        scroll.pages = self
        scroll.delegate = self
        scroll.isPagingEnabled = true
        scroll.showsHorizontalScrollIndicator = false
        scroll.showsVerticalScrollIndicator = false
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.scrollsToTop = false
        v.addSubview(scroll)
        view = v
    }
    private var dots: UIPageControl?
    private var flat: Bool { navigationOrientation == .horizontal }
    private var turned: Bool { flat && (viewIfLoaded?.effectiveUserInterfaceLayoutDirection == .rightToLeft) }

    override var tellsFirst: Bool { true }
    override var tellsFirstAtOnce: Bool { true }
    /// Its page is in its place by then, and comes with it.
    override func coming(_ moves: Bool, enters: () -> Void = {}) -> () -> Void { _ = view; arrange(); return super.coming(moves, enters: enters) }

    open func setViewControllers(_ c: [UIViewController]?, direction: NavigationDirection, animated: Bool, completion: ((Bool) -> Void)? = nil) {
        guard let c = c?.first else { unready("a UIPageViewController without a page") }
        if coming != nil { rest(at: coming, told: false) }
        c.loadViewIfNeeded()
        guard animated, let was = now, was !== c, viewIfLoaded?.window != nil else {
            let was = now
            now = c
            forget()
            if c.parent !== self { takesIn(c); c.didMove(toParent: self) }
            let there = seen && was !== c ? c.coming(false) { place() } : nil
            if isViewLoaded, there == nil { place() }
            // (Where it would have moved and can't, the other isn't told that it goes.)
            if was !== c, let was { if animated { out(was) { was.viewIfLoaded?.removeFromSuperview(); was.quits() } } else { leaves(was) } }
            there?()
            if dots != nil { point() }
            // Before there is a view nobody hears that it is done.
            if isViewLoaded { completion?(true) }
            return
        }
        if direction == .forward { after = c } else { before = c }
        asked = (asked.before || direction == .reverse, asked.after || direction == .forward)
        for one in [before, after] where one !== c { one.map(leaves) }
        place()
        begins(c, from: was, later: true)
        (done, byApp) = (completion, true)
        scroll.setContentOffset(offset(direction == .forward ? 1 : -1), animated: true)
    }
    /// Who was beside it is asked for again.
    private func forget() { for one in [before, after] where one !== now { one.map(leaves) }; (before, after, asked) = (nil, nil, (false, false)) }
    private func leaves(_ c: UIViewController) { guard c.parent === self else { return }; out(c, c.leaves) }

    /// Each page lies in a place of its own, and has to keep off the same edges of the screen as all of them.
    private func seat(_ c: UIViewController) -> Panel {
        if let p = c.view.superview as? Panel, p.superview === scroll { return p }
        let p = Panel()
        p.addSubview(c.view)
        c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        return p
    }
    private func out(_ c: UIViewController, _ how: () -> Void) { let p = c.viewIfLoaded?.superview as? Panel; how(); p?.removeFromSuperview() }

    // MARK: Where
    private var step: CGFloat { (flat ? scroll.bounds.width : scroll.bounds.height) }
    private func offset(_ k: CGFloat) -> CGPoint { let d = step * (1 + (turned ? -k : k)); return flat ? CGPoint(x: d, y: 0) : CGPoint(x: 0, y: d) }
    private var count: Int { let n = transitionStyle == .scroll && flat ? dataSource?.presentationCount(for: self) ?? -1 : -1; return n }
    open override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); arrange() }
    private func arrange() {
        var room = view.bounds
        let n = count
        if n >= 0, dataSource?.presentationIndex(for: self) ?? -1 >= 0 {
            let d = dots ?? { let d = UIPageControl(); dots = d; d.addAction(UIAction { [weak self] _ in self?.turn() }, for: .valueChanged); view.addSubview(d); return d }()
            if d.numberOfPages != n { d.numberOfPages = n; point() }
            let s = d.intrinsicContentSize
            room.size.height -= s.height + view.safeAreaInsets.bottom
            d.frame = CGRect(x: ((room.width - s.width) / 2 * 3).rounded() / 3, y: room.maxY, width: s.width, height: s.height)
        } else { dots?.removeFromSuperview(); dots = nil }
        let r = flat ? CGRect(x: -gap / 2, y: 0, width: room.width + gap, height: room.height) : CGRect(x: 0, y: -gap / 2, width: room.width, height: room.height + gap)
        // A bar over them may come once they are there.
        for c in [before, now, after] { if let p = c?.viewIfLoaded?.superview as? Panel, p.superview === scroll { p.safe = view.safeAreaInsets } }
        guard scroll.frame != r || !scroll.isPlaced else { return }
        scroll.frame = r
        scroll.isPlaced = true
        place()
    }
    /// They are asked for once a finger wants to go there, and not before.
    private func ask(_ on: Bool, other: Bool) {
        guard let now, let source = dataSource else { return }
        func forward() { if !asked.after { asked.after = true; after = source.pageViewController(self, viewControllerAfter: now) } }
        func back() { if !asked.before { asked.before = true; before = source.pageViewController(self, viewControllerBefore: now) } }
        if on { forward() } else { back() }
        if other { if on { back() } else { forward() } }
    }
    /// Lays the pages beside each other, the one that shows in the middle.
    private func place() {
        guard scroll.isPlaced, step > 0 else { return }
        let size = scroll.bounds.size
        scroll.contentSize = flat ? CGSize(width: 3 * size.width, height: size.height) : CGSize(width: size.width, height: 3 * size.height)
        for (k, c) in [(-1, before), (0, now), (1, after)] as [(CGFloat, UIViewController?)] {
            guard let c else { continue }
            if c.parent !== self { takesIn(c); c.didMove(toParent: self) }
            let o = offset(k), there = c.viewIfLoaded?.superview?.superview === scroll
            guard there || k == 0 || c === coming else { continue }
            let p = seat(c)
            p.frame = CGRect(origin: o, size: size).insetBy(dx: flat ? gap / 2 : 0, dy: flat ? 0 : gap / 2)
            p.safe = view.safeAreaInsets
            c.view.frame = p.bounds
            if !there { scroll.addSubview(p) }
        }
        edges()
        if coming == nil { scroll.contentOffset = offset(0) }
    }
    /// There is nothing to go to where there is no page; where nobody asked yet there may be one.
    private func edges() {
        let some = (before: before != nil || !asked.before && dataSource != nil, after: after != nil || !asked.after && dataSource != nil)
        let a = (turned ? some.after : some.before) ? 0 : -step, b = (turned ? some.before : some.after) ? 0 : -step
        scroll.contentInset = flat ? UIEdgeInsets(top: 0, left: a, bottom: 0, right: b) : UIEdgeInsets(top: a, left: 0, bottom: b, right: 0)
    }

    // MARK: On its way
    /// `later`: both are told of it a turn later, as where an app turns the page.
    private func begins(_ c: UIViewController, from: UIViewController, later: Bool = false) {
        coming = c
        tells = { [weak self] in
            guard let self else { return }
            tells = nil
            there = c.coming(true) { self.place() }
            away = from.parts(true)
        }
        if later { DispatchQueue.main.async { [weak self] in if let self, coming === c { tells?() } } } else { tells?() }
    }
    private var tells: (() -> Void)?
    /// How far it is turned to the next one
    private func far(_ s: UIScrollView) -> CGFloat { ((flat ? s.contentOffset.x : s.contentOffset.y) - step) * (turned ? -1 : 1) }
    open func scrollViewWillBeginDragging(_ s: UIScrollView) {
        guard coming == nil else { return }
        let p = s.panGestureRecognizer.translation(in: s), on = (flat ? p.x : p.y) * (turned ? -1 : 1) <= 0
        ask(on, other: before == nil && after == nil)
        edges()
    }
    open func scrollViewDidScroll(_ s: UIScrollView) {
        guard coming == nil, s.isTracking || s.isDecelerating else { return }
        let far = far(s)
        guard abs(far) > 0.01 else { return }
        // The finger went back over where it began.
        if !(far > 0 ? asked.after : asked.before) { ask(far > 0, other: false); edges() }
        guard let now, let c = far > 0 ? after : before else { return }
        delegate?.pageViewController(self, willTransitionTo: [c])
        begins(c, from: now)
    }
    open func scrollViewDidEndDragging(_ s: UIScrollView, willDecelerate goes: Bool) { if !goes { ends() } }
    open func scrollViewDidEndDecelerating(_ s: UIScrollView) { ends() }
    open func scrollViewDidEndScrollingAnimation(_ s: UIScrollView) { ends() }
    private func ends() {
        guard let c = coming else { return }
        let far = far(scroll)
        rest(at: abs(far) > step / 2 ? (far > 0 ? after : before) ?? c : now, told: !byApp)
    }
    private func rest(at c: UIViewController?, told: Bool) {
        guard let was = now, let c, let came = coming else { return }
        tells?()
        coming = nil
        let turned = c !== was, left = turned ? was : came
        now = c
        // Nothing came of it: the one goes again, and the other is back.
        if !turned { away?(); there?(); away = came.parts(true); there = was.coming(true) }
        out(left) { left.viewIfLoaded?.removeFromSuperview() }
        let (here, gone) = (there, away)
        (there, away) = (nil, nil)
        here?()
        gone?()
        var wants = false, alone = false
        if turned {
            let forward = c === after
            // Where it began there was nothing on the other side, as somebody had said.
            wants = forward ? before == nil && asked.before : after == nil && asked.after
            leaves((forward ? before : after) ?? UIViewController())
            (before, after, asked) = forward ? (was, nil, (true, false)) : (nil, was, (false, true))
            // One that the app put there is the only one, as long as nobody is asked for more.
            if byApp, dataSource == nil { (before, after, asked, alone) = (nil, nil, (false, false), true) }
        }
        place()
        // It counts by itself, and only asks for a page that the app put there.
        if turned { if byApp { point() } else { shownDot += before === was ? 1 : -1; dots?.currentPage = shownDot } }
        byApp = false
        let then = done
        done = nil
        if told { delegate?.pageViewController(self, didFinishAnimating: true, previousViewControllers: [was], transitionCompleted: turned) }
        if wants, told { ask(before != nil, other: false); edges() }
        then?(true)
        if alone, was !== now, was !== coming { leaves(was) }
    }
    /// A dot is pressed.
    private func turn() {
        guard let d = dots, coming == nil, let now else { return }
        let on = d.currentPage > shownDot
        if on { (after, asked.after) = (dataSource?.pageViewController(self, viewControllerAfter: now), true) } else { (before, asked.before) = (dataSource?.pageViewController(self, viewControllerBefore: now), true) }
        guard let c = on ? after : before else { return }
        delegate?.pageViewController(self, willTransitionTo: [c])
        setViewControllers([c], direction: on ? .forward : .reverse, animated: true)
        byApp = false
    }
    private var shownDot = 0
    private func point() { shownDot = max(0, dataSource?.presentationIndex(for: self) ?? 0); dots?.currentPage = shownDot }
}
private final class Turner: UIScrollView {
    weak var pages: UIPageViewController?
    var isPlaced = false
}
