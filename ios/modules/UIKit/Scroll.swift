@_spi(Modules) import QuartzCore
import CoreGraphics
import os

@MainActor @preconcurrency public protocol UIScrollViewDelegate: NSObjectProtocol {
    func scrollViewDidScroll(_ v: UIScrollView)
    func scrollViewDidZoom(_ v: UIScrollView)
    func scrollViewWillBeginDragging(_ v: UIScrollView)
    func scrollViewWillEndDragging(_ v: UIScrollView, withVelocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>)
    func scrollViewDidEndDragging(_ v: UIScrollView, willDecelerate: Bool)
    func scrollViewWillBeginDecelerating(_ v: UIScrollView)
    func scrollViewDidEndDecelerating(_ v: UIScrollView)
    func scrollViewDidEndScrollingAnimation(_ v: UIScrollView)
    func viewForZooming(in v: UIScrollView) -> UIView?
    func scrollViewWillBeginZooming(_ v: UIScrollView, with: UIView?)
    func scrollViewDidEndZooming(_ v: UIScrollView, with: UIView?, atScale: CGFloat)
    func scrollViewShouldScrollToTop(_ v: UIScrollView) -> Bool
    func scrollViewDidScrollToTop(_ v: UIScrollView)
    func scrollViewDidChangeAdjustedContentInset(_ v: UIScrollView)
}
extension UIScrollViewDelegate {
    public func scrollViewDidScroll(_ v: UIScrollView) {}
    public func scrollViewDidZoom(_ v: UIScrollView) {}
    public func scrollViewWillBeginDragging(_ v: UIScrollView) {}
    public func scrollViewWillEndDragging(_ v: UIScrollView, withVelocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {}
    public func scrollViewDidEndDragging(_ v: UIScrollView, willDecelerate: Bool) {}
    public func scrollViewWillBeginDecelerating(_ v: UIScrollView) {}
    public func scrollViewDidEndDecelerating(_ v: UIScrollView) {}
    public func scrollViewDidEndScrollingAnimation(_ v: UIScrollView) {}
    public func viewForZooming(in v: UIScrollView) -> UIView? { nil }
    public func scrollViewWillBeginZooming(_ v: UIScrollView, with: UIView?) {}
    public func scrollViewDidEndZooming(_ v: UIScrollView, with: UIView?, atScale: CGFloat) {}
    public func scrollViewShouldScrollToTop(_ v: UIScrollView) -> Bool { true }
    public func scrollViewDidScrollToTop(_ v: UIScrollView) {}
    public func scrollViewDidChangeAdjustedContentInset(_ v: UIScrollView) {}
}

@MainActor @preconcurrency open class UIScrollView: UIView, UIGestureRecognizerDelegate {
    public override init(frame: CGRect) { super.init(frame: frame); clipsToBounds = true; layer.paintsOver = true }
    public required init?(coder: NSCoder) { super.init(coder: coder); clipsToBounds = true; layer.paintsOver = true; coder.nib?.read(self) }
    @_foreign public nonisolated enum KeyboardDismissMode: Int, Sendable { case none, onDrag, interactive, onDragWithAccessory, interactiveWithAccessory }
    @_foreign public nonisolated enum ContentInsetAdjustmentBehavior: Int, Sendable { case automatic, scrollableAxes, never, always }
    @_foreign public nonisolated enum IndicatorStyle: Int, Sendable { case `default`, black, white }
    @_foreign public nonisolated enum IndexDisplayMode: Int, Sendable { case automatic, alwaysHidden }
    @_foreign public nonisolated struct DecelerationRate: RawRepresentable, Hashable, Sendable { public let rawValue: CGFloat; public init(rawValue: CGFloat) { self.rawValue = rawValue }; public static let normal = Self(rawValue: 0.998), fast = Self(rawValue: 0.99) }

    open weak var delegate: (any UIScrollViewDelegate)?
    open var contentOffset: CGPoint {
        get { bounds.origin }
        set {
            // It goes by whole px. (No zero is less than nothing.)
            let k = max(1, traitCollection.displayScale), old = bounds.origin, newValue = CGPoint(x: (newValue.x * k).rounded() / k + 0, y: (newValue.y * k).rounded() / k + 0)
            let byFinger = byFinger
            self.byFinger = false
            if newValue != old { bounds.origin = newValue }
            // Put elsewhere under a finger, also while it hears that it scrolled: the finger goes on from there.
            if hand, !byFinger, newValue != old { rehold() }
            if newValue != old { bar?.scrolled(self); if let edges, edges.veils.count > 0 { edges.veils.allObjects.forEach { $0.goes() } }; if UITabBarController.someShrinks { TabFold.hears(self) }; bars?.place(); setNeedsLayout(); delegate?.scrollViewDidScroll(self) }
        }
    }
    /// What was said of its edges: EdgeEffects.swift
    final var edges: EdgeEffects?
    /// The number under which what lies behind it is put by
    final var behind: UInt32 = 0
    /// Whether that bar has a large title, folded away or not
    final var isUnderLarge = false { didSet { if isUnderLarge != oldValue { roomChanged() } } }
    func roomChanged() {}
    /// A bar over it that gets lower as it is scrolled, and higher again
    weak var bar: UINavigationBar?
    /// What is over it looks for what it goes with.
    open override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil, let c = sequence(first: self as UIResponder, next: \.next).lazy.compactMap({ $0 as? UIViewController }).first(where: { _ in true }) { c.navigationController?.outermost.viewIfLoaded?.setNeedsLayout() }
    }
    /// Where what is smaller than it stands in it: from 0, its start, to 1, its end, in both directions
    open var contentAlignmentPoint = CGPoint.zero { didSet { if contentAlignmentPoint != oldValue { aligns() } } }
    private var alignedFor = (size: CGSize.zero, inset: UIEdgeInsets.zero)
    /// Puts it there, as long as nobody moves it.
    private func aligns() {
        guard contentAlignmentPoint != .zero, going == .stands else { return }
        alignedFor = (bounds.size, restingInset)
        let e = ends
        let to = CGPoint(x: min(max(contentOffset.x, e.x.lowerBound), e.x.upperBound), y: min(max(contentOffset.y, e.y.lowerBound), e.y.upperBound))
        if contentOffset != to { contentOffset = to }
    }
    open var contentSize = CGSize.zero { didSet { if contentSize != oldValue { stays(contentOffset) }; bars?.place(); aligns() } }
    open var contentInset = UIEdgeInsets.zero { didSet { if contentInset != oldValue { let at = contentOffset; if Keyboard.place != nil { wasTouched = true }; insetsChanged(); stays(at); aligns() } } }
    /// Apple's sets where it is anew then, and who watches that hears of it.
    /// SwiftUI's own says so once who asked for the places of what is in there has heard of them.
    @_spi(Modules) public final var later: ((@escaping () -> Void) -> Void)?
    private func stays(_ at: CGPoint) {
        if let later { later { [weak self] in if let self { stays(contentOffset) } }; return }
        if contentOffset == at, _isWatched(self) { changed(\UIScrollView.contentOffset, from: at, to: at) }
    }
    open var contentInsetAdjustmentBehavior = ContentInsetAdjustmentBehavior.automatic { didSet { if contentInsetAdjustmentBehavior != oldValue { setNeedsLayout() } } }
    open var adjustedContentInset: UIEdgeInsets { var i = restingInset; if refreshControl?.isRefreshing == true { i.top += UIRefreshControl.room }; return i }
    /// What lies over its content now: a large title that has gone takes no room any more.
    @_spi(Modules) open var coveredInset: UIEdgeInsets { adjustedContentInset }
    /// Without the room that a refresh control takes for as long as it turns.
    /// The way that it is scrolled, however little is in it, where its content says so
    var mainWay: NSLayoutConstraint.Axis? { nil }
    private var restingInset: UIEdgeInsets {
        let safe = taken(of: safeAreaInsets)
        return UIEdgeInsets(top: contentInset.top + safe.top, left: contentInset.left + safe.left, bottom: contentInset.bottom + max(safe.bottom, covered), right: contentInset.right + safe.right)
    }
    /// What its content keeps clear of by itself: only the ways it goes, but for a screen with bars, which are over it in any case.
    private func taken(of safe: UIEdgeInsets) -> UIEdgeInsets {
        guard contentInsetAdjustmentBehavior != .never, safe != .zero else { return .zero }
        let always = contentInsetAdjustmentBehavior == .always, across = always || contentSize.width > bounds.width || mainWay == .horizontal
        let down = always || contentSize.height > bounds.height || alwaysBounceVertical || mainWay == .vertical || contentInsetAdjustmentBehavior == .automatic && underBars
        return UIEdgeInsets(top: down ? safe.top : 0, left: across ? safe.left : 0, bottom: down ? safe.bottom : 0, right: across ? safe.right : 0)
    }
    override func hands(_ own: UIEdgeInsets) -> UIEdgeInsets { let t = taken(of: own); return UIEdgeInsets(top: own.top - t.top, left: own.left - t.left, bottom: own.bottom - t.bottom, right: own.right - t.right) }
    /// What is in it lies elsewhere under what it has made no room for.
    private func handsOn() { if let down = handed(to: self), down != .zero || wasHanded != down { wasHanded = down; for v in subviews { v.clears(of: down) } } }
    private var wasHanded = UIEdgeInsets.zero
    /// What of it the keys are over, where it makes room for them by itself
    @_spi(Modules) public var covered: CGFloat = 0
    /// Who scrolls it sees to it that what has the focus is in sight.
    @_spi(Modules) open var revealsByItself: Bool { false }
    private var underBars: Bool { for r in sequence(first: self as UIResponder, next: \.next) { if let c = r as? UIViewController { return c.navigationController != nil && c.automaticallyAdjustsScrollViewInsets } }; return false }
    /// What of the room around it goes with the content, as a large title does.
    @_spi(Modules) public var loose = UIEdgeInsets.zero
    /// What its own bars keep clear of: the bars of the screen, and not what the app has put around the content.
    /// Its insets as the bars that say how far it has scrolled have them.
    @_spi(Modules) open var insetsOfBars: UIEdgeInsets { adjustedContentInset }
    @_spi(Modules) open var roomOfBars: UIEdgeInsets {
        // Also where what it holds goes on under them, if nobody says otherwise
        if contentInsetAdjustmentBehavior == .never { return automaticallyAdjustsScrollIndicatorInsets ? safeAreaInsets : .zero }
        let i = adjustedContentInset, c = contentInset
        return UIEdgeInsets(top: i.top - c.top - loose.top, left: i.left - c.left, bottom: i.bottom - c.bottom, right: i.right - c.right)
    }
    /// What fades out at its ends, with all that lies over it there; and how much of the room at its top a large title has.
    @_spi(Modules) open var roomUnderBars: UIEdgeInsets { roomOfBars }
    /// The bar over it has nothing in its row.
    /// How high what has nothing in it is: the row, and a field that is under a large title.
    @_spi(Modules) open var highOfFree: CGFloat { UINavigationBar.high }
    @_spi(Modules) open var isBarFree: Bool {
        for r in sequence(first: self as UIResponder, next: \.next) { if let c = r as? UIViewController { return c.navigationController.map { !$0.isNavigationBarHidden && $0.navigationBar.isFree } == true } }
        return false
    }
    /// Whether what is under that edge fades, where it doesn't go by how far it has scrolled
    @_spi(Modules) open func fading(at e: UIRectEdge) -> Bool? { said(e)?.isHidden == true ? false : nil }
    /// It goes only from side to side. Bars that are over it then count for nothing.
    @_spi(Modules) open var isAcross: Bool { mainWay == .horizontal || mainWay == nil && contentSize.width > bounds.width && contentSize.height <= bounds.height && !alwaysBounceVertical }
    /// Where its content begins, from its own top
    @_spi(Modules) open var contentTop: CGFloat { -contentOffset.y }
    /// Tabs lie over it at the bottom of the screen, which stay there when keys come over them.
    @_spi(Modules) open var isOverTabs: Bool { sequence(first: self as UIResponder, next: \.next).lazy.compactMap { $0 as? UIViewController }.first?.tabBarController?.tabBar.isHidden == false }
    /// A row of the system's does: tabs, or buttons.
    @_spi(Modules) open var isOverRow: Bool {
        for r in sequence(first: self as UIResponder, next: \.next) { if let c = r as? UIViewController { return c.tabBarController?.tabBar.isHidden == false || c.navigationController?.isToolbarHidden == false } }
        return false
    }
    open func adjustedContentInsetDidChange() {}
    private var toldInset = UIEdgeInsets.zero
    /// Each room is told of once.
    private func insetsChanged() {
        let i = adjustedContentInset
        guard i != toldInset else { return }
        toldInset = i
        adjustedContentInsetDidChange()
        delegate?.scrollViewDidChangeAdjustedContentInset(self)
    }
    private var wasInset = UIEdgeInsets.zero, wasBars: CGFloat = 0
    /// Nothing that fits stays pushed up as its room changes.
    final func sinks() { let i = restingInset; if going == .stands, contentSize.height + i.top + i.bottom <= bounds.height, contentOffset.y > -i.top { contentOffset.y = -i.top } }
    /// Nobody knows yet how high it is: a list says so once it has laid itself out, and what an app has scrolled it to before stays.
    var isUnmeasured: Bool { false }
    /// While a tap takes a bar away or brings it back: what is at the top goes up with it, and doesn't come down again. Measured
    static var isByHand = false
    /// What is at the top stays there when a bar comes or goes.
    open override func layoutSubviews() {
        super.layoutSubviews()
        handsOn()
        // Its room is another one: what the app has scrolled meanwhile stays.
        defer { if contentAlignmentPoint != .zero, alignedFor.size != bounds.size || alignedFor.inset != restingInset { aligns() } }
        if let edges, edges.veils.count > 0 { edges.veils.allObjects.forEach { $0.goes() } }
        let i = restingInset, was = wasInset
        refreshControl?.place(in: self, top: i.top - loose.top)
        guard i != was else { return }
        defer { if !isUnmeasured { sinks() } }
        // A side that was shut, as where a page has no other beside it, is no place to go along with.
        guard contentInsetAdjustmentBehavior != .never else { if was.left >= 0, abs(contentOffset.x + was.left) < 0.5 { contentOffset.x = -i.left }; wasInset = i; return insetsChanged() }
        if Self.isByHand, i.top > was.top || abs(contentOffset.y + was.top) > 0.5 { (wasInset, wasBars) = (i, i.top - contentInset.top); return insetsChanged() }
        let bars = i.top - contentInset.top, had = wasBars
        (wasInset, wasBars) = (i, bars)
        // More room that the app itself asks for is there to be scrolled to.
        if abs(contentOffset.y + contentInset.top + had) < 0.5 { contentOffset.y = -i.top } else if abs(contentOffset.y + was.top) < 0.5 { contentOffset.y = max(-i.top, contentOffset.y + had - bars); if had == 0 { bar?.begins() } }
        // All else goes up or down with the bar too, unless it is a finger that moves both.
        else if going == .stands, had > 0, bars > 0, bars != had { let to = contentOffset.y + had - bars; contentOffset.y = bars < had ? max(contentOffset.y, min(to, ends.y.upperBound)) : to }
        if was.left >= 0, abs(contentOffset.x + was.left) < 0.5 { contentOffset.x = -i.left }
        insetsChanged()
    }
    open func setContentOffset(_ p: CGPoint, animated: Bool) {
        guard animated, window != nil, UIView.areAnimationsEnabled else { stops(); contentOffset = p; if animated { DispatchQueue.main.async { self.delegate?.scrollViewDidEndScrollingAnimation(self) } }; return }
        glides { p }
    }
    /// As what scrolls by itself does, however far it is: slowly, faster, slowly, half a wave of 0.3 s. Measured.
    @_spi(Modules) public func glides(says: Bool = true, done: (() -> Void)? = nil, to: @escaping () -> CGPoint?) { glide(0.3, along: { (1 - cos(.pi * $0 / 0.3)) / 2 }, says: says, to: to, done: done) }
    private var tellsEnd = false
    private var gliding: Timer? { didSet { if gliding != nil { going = .glides } else if going == .glides { going = .stands } } }
    private var coasting: Timer? { didSet { if (coasting == nil) != (oldValue == nil) { marks("Scroll_Deceleration", coasting != nil); if coasting == nil, !hand { marks("Scroll_DraggingAndDeceleration", false) } } } }
    /// For a test that measures how long it moved
    func marks(_ what: String, _ goes: Bool) { _Signposts.own(goes ? .begin : .end, what, self) }
    private var bars: ScrollBars?
    /// Whether anybody has seen them yet.
    @_spi(Modules) public final var hasShownBars: Bool { bars != nil || wasTouched }
    /// A finger was on it, or the keys took some of its room: its bars know then how long it is.
    @_spi(Modules) public var wasTouched = false
    /// Where the content would be if it gave way to the finger altogether.
    var pulled = CGPoint.zero
    /// It is the finger that puts it where it is put next.
    final var byFinger = false
    /// Whether a finger has moved it since somebody last wanted to know.
    @_spi(Modules) public var wentByHand = false
    /// Somebody tells its delegate of a finger that isn't there, as tests do: where it goes meanwhile is as by hand.
    @_spi(Modules) public var isToldHeld = false { didSet { if isToldHeld { wentByHand = true } } }
    @_spi(Modules) public internal(set) var going = Going.stands {
        didSet {
            guard going != oldValue else { return }
            MainLoop.scrolls(self, going == .held || going == .coasts)
            if going == .held || going == .coasts { wentByHand = true }
            if going == .held || going == .coasts { if bars == nil { bars = ScrollBars(self) }; bars?.show() } else { bars?.rest() }
            went(from: oldValue, to: going)
        }
    }
    /// For a scroll view that somebody waits for.
    @_spi(Modules) open func went(from: Going, to: Going) {}
    /// Each thing in it is a row by itself.
    @_spi(Modules) open var isRows: Bool { false }
    /// Whether its screen has a field to search in at the bottom
    @_spi(Modules) open var isSearched: Bool { bar?.seeker.map { $0.searchBar.place == .low } == true }
    @_spi(Modules) open var isOfSwiftUI: Bool { false }
    /// Something to draw on: its bars are there with nothing in it.
    @_spi(Modules) open var isPaper: Bool { false }
    /// Where it comes to rest, for one that only rests at some places.
    @_spi(Modules) open func landing(_ to: CGPoint, from: CGPoint, _ speed: CGPoint) -> CGPoint { to }
    /// Goes on without a finger.
    func coasts(_ x: Coast, _ y: Coast) {
        var x = x, y = y, last = contentOffset
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] t in
            MainActor.assumeIsolated {
                guard let self, self.coasting === t else { return t.invalidate() }
                let now = self.contentOffset, ends = self.ends, k = max(1, self.traitCollection.displayScale)
                x.shift(now.x - last.x); y.shift(now.y - last.y)
                x.step(Frame.time, ends.x, bounces: self.bounces && self.bouncesHorizontally); y.step(Frame.time, ends.y, bounces: self.bounces && self.bouncesVertically)
                last = CGPoint(x: (x.at * k).rounded() / k, y: (y.at * k).rounded() / k)
                let over = x.stands && y.stands
                if over { self.coasting?.invalidate(); self.coasting = nil; self.going = .stands; self.setNeedsLayout() }
                if last != now { self.contentOffset = last }
                if over { self.delegate?.scrollViewDidEndDecelerating(self) }
            }
        }
        coasting = t
        going = .coasts
        RunLoop.main.add(t, forMode: .common)
    }
    /// Goes on for `seconds` to where `to` says, which may be another place at each step; `along`: how far it is, of 1. Whoever
    /// moves the content meanwhile moves the way that is left with it, but for a finger, which stops it.
    @_spi(Modules) public func glide(_ seconds: Double, along: @escaping (Double) -> Double, says: Bool = true, to: @escaping () -> CGPoint?, done: (() -> Void)? = nil) {
        // One that is on its way is over when another begins. To where it is already it doesn't go, and nobody hears of it.
        let ends = tellsEnd && gliding != nil
        stops()
        if ends { delegate?.scrollViewDidEndScrollingAnimation(self) }
        tellsEnd = says
        let began = CACurrentMediaTime()
        var from = contentOffset, last = from, goal = to() ?? from
        guard goal != from else { if let done { DispatchQueue.main.async(execute: done) }; return }
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] t in
            MainActor.assumeIsolated {
                guard let self, self.gliding === t else { return t.invalidate() }
                let past = CACurrentMediaTime() - began, now = self.contentOffset
                from.x += now.x - last.x; from.y += now.y - last.y
                goal = to() ?? goal
                let k = past >= seconds ? 1 : along(past), px = max(1, self.traitCollection.displayScale)
                last = k == 1 ? goal : CGPoint(x: ((from.x + (goal.x - from.x) * k) * px).rounded() / px, y: ((from.y + (goal.y - from.y) * k) * px).rounded() / px)
                if past >= seconds { self.stops() }
                self.contentOffset = last
                if past >= seconds { if says { self.delegate?.scrollViewDidEndScrollingAnimation(self) }; done?() }
            }
        }
        gliding = t
        RunLoop.main.add(t, forMode: .common)
    }
    var isBelowItsTop: Bool { isScrollEnabled && contentOffset.y > ends.y.lowerBound + 0.5 }
    /// To its top, as for a tap on the clock: fast first, and a second in all.
    @_spi(Modules) public final func goesToTop() {
        guard isBelowItsTop, delegate?.scrollViewShouldScrollToTop(self) != false else { return }
        glide(1, along: { 1 - 0.7915 * exp(-8.9 * $0) - 0.2085 * exp(-15.8 * $0) }, says: false, to: { [weak self] in self.map { CGPoint(x: $0.contentOffset.x, y: $0.ends.y.lowerBound) } }) { [weak self] in if let self { self.delegate?.scrollViewDidScrollToTop(self) } }
    }
    @_spi(Modules) public func stops() {
        gliding?.invalidate(); gliding = nil
        coasting?.invalidate(); coasting = nil
        if going == .coasts { going = .stands }
    }
    open func scrollRectToVisible(_ r: CGRect, animated: Bool) {
        let i = coveredInset, seen = bounds.inset(by: i)
        var to = contentOffset
        if r.maxX > seen.maxX { to.x += r.maxX - seen.maxX }
        if r.minX < to.x + i.left { to.x = r.minX - i.left }
        if r.maxY > seen.maxY { to.y += r.maxY - seen.maxY }
        if r.minY < to.y + i.top { to.y = r.minY - i.top }
        if to != contentOffset { setContentOffset(to, animated: animated) }
    }
    open var isScrollEnabled = true, isPagingEnabled = false, isDirectionalLockEnabled = false, bounces = true, alwaysBounceVertical = false, alwaysBounceHorizontal = false, bouncesZoom = true, bouncesVertically = true, bouncesHorizontally = true, transfersVerticalScrollingToParent = true, transfersHorizontalScrollingToParent = true
    open var showsVerticalScrollIndicator = true, showsHorizontalScrollIndicator = true, indicatorStyle = IndicatorStyle.default, verticalScrollIndicatorInsets = UIEdgeInsets.zero, horizontalScrollIndicatorInsets = UIEdgeInsets.zero, automaticallyAdjustsScrollIndicatorInsets = true
    open var scrollIndicatorInsets: UIEdgeInsets { get { verticalScrollIndicatorInsets } set { (verticalScrollIndicatorInsets, horizontalScrollIndicatorInsets) = (newValue, newValue) } }
    open var indexDisplayMode = IndexDisplayMode.automatic, allowsKeyboardScrolling = true
    /// Those that stand for how far it is show themselves while `f` scrolls it.
    open func withScrollIndicatorsShown(forContentOffsetChanges f: () -> Void) { flashScrollIndicators(); f() }
    open func flashScrollIndicators() { if bars == nil { bars = ScrollBars(self) }; bars?.show(); bars?.rest() }
    open var decelerationRate = DecelerationRate.normal, delaysContentTouches = true, canCancelContentTouches = true, scrollsToTop = true, keyboardDismissMode = KeyboardDismissMode.none
    open var refreshControl: UIRefreshControl? {
        didSet {
            guard refreshControl !== oldValue else { return }
            oldValue?.removeFromSuperview()
            if let refreshControl { insertSubview(refreshControl, at: 0); setNeedsLayout() }
        }
    }
    var hand = false {
        didSet {
            if hand { stops(); going = .held }
            if hand != oldValue { marks("Scroll_Dragging", hand); if hand { marks("Scroll_DraggingAndDeceleration", true) } }
        }
    }
    /// Fingers are on it, and it could go with them.
    var touched = false
    /// The only direction that it goes in with this finger, if it keeps to one
    var lane: UIAxis = []
    open var isTracking: Bool { hand || touched }
    /// So is one that a finger threw, until it rests.
    open var isDragging: Bool { hand || thrown && coasting != nil }
    var thrown = false
    open var isDecelerating: Bool { coasting != nil }
    open var isScrollAnimating: Bool { gliding != nil }
    open var minimumZoomScale: CGFloat = 1 { didSet { unpinches() } }
    open var maximumZoomScale: CGFloat = 1 { didSet { unpinches() } }
    var zoom: Zoom?
    /// What of it two fingers make larger
    @_spi(Modules) open var zoomed: UIView? { delegate?.viewForZooming(in: self) }
    private var pan: UIPanGestureRecognizer?
    public var panGestureRecognizer: UIPanGestureRecognizer {
        if let pan { return pan }
        let g = UIPanGestureRecognizer()
        // Known before it is added: a subclass that is told of it may ask which one is this.
        pan = g
        g.delegate = self
        addGestureRecognizer(g)
        return g
    }
    func isOwn(_ g: UIGestureRecognizer) -> Bool { g === pan || g === pinch }
    private var pinch: UIPinchGestureRecognizer?
    /// There is none where there is but one scale.
    private func unpinches() {
        guard let g = pinch, minimumZoomScale >= maximumZoomScale else { return }
        pinch = nil
        removeGestureRecognizer(g)
    }
    /// Before the one that moves it: what is larger has other ends.
    public var pinchGestureRecognizer: UIPinchGestureRecognizer? {
        if let pinch { return pinch }
        guard zooms else { return nil }
        let g = UIPinchGestureRecognizer()
        pinch = g
        g.delegate = self
        insertGestureRecognizer(g)
        return g
    }
    /// What is on it has the fingers, and nobody around it hears of them.
    open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {}
    open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {}
    open override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {}
    open override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {}
    open func touchesShouldBegin(_ touches: Set<UITouch>, with event: UIEvent?, in view: UIView) -> Bool { true }
    /// A control keeps the finger that it has.
    open func touchesShouldCancel(in view: UIView) -> Bool { !(view is UIControl) }
    /// Whether what is in it hears of a finger only once that doesn't go anywhere, which one with nowhere to go asks for too.
    @_spi(Modules) open func holdsBack(_ v: UIView) -> Bool { delaysContentTouches && !(v is SideIndex) }
    /// Whether it can have a finger that what is in it may already have. Those around it are asked as well, before it.
    func gets(_ t: UITouch) -> Bool {
        guard let v = t.told, v !== self else { return true }
        var mine = false
        for s in sequence(first: self as UIView, next: \.superview).compactMap({ $0 as? UIScrollView }).filter({ $0 === self || $0.isScrollEnabled }).reversed() { let may = s.canCancelContentTouches && s.touchesShouldCancel(in: v); if s === self { mine = may } }
        return mine
    }
    public var contentLayoutGuide: UILayoutGuide { guide("UIScrollView-contentLayoutGuide", .content) }
    public var frameLayoutGuide: UILayoutGuide { guide("UIScrollView-frameLayoutGuide", .frame) }
    open func stopScrollingAndZooming() { stops() }
}

// MARK: Controls

@MainActor @preconcurrency open class UIControl: UIView, UIContextMenuInteractionDelegate {
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    public convenience init(frame: CGRect, primaryAction: UIAction?) { self.init(frame: frame); if let primaryAction { does(primaryAction) } }
    /// What it is for; a button is called by it as well.
    func does(_ a: UIAction) { addAction(a, for: .primaryActionTriggered) }
    /// A finger goes through one that is off, to what is behind it: measured.
    open override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let hit = super.hitTest(p, with: event); return hit === self && !isEnabled ? nil : hit }
    /// What a finger does to a control is the control's, and nothing of who is behind it, as long as that is what the control is for.
    open override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard isEnabled, g.view !== self else { return true }
        switch g {
        case let t as UITapGestureRecognizer: return t.numberOfTapsRequired > 1 || t.numberOfTouchesRequired > 1 || !(self is UIButton || self is UISwitch || self is UIStepper || self is UISegmentedControl || self is UIPageControl || self is UITextField)
        case let p as UIPanGestureRecognizer:
            // What goes along them is theirs, and up or down it is for who scrolls. A page goes back by a finger on a switch all the same.
            let d = p.whole
            return abs(d.y) > abs(d.x) || !(self is UISegmentedControl || self is UISwitch && !(p is PagePan))
        case let w as UISwipeGestureRecognizer: if let s = self as? UISlider, !w.direction.isDisjoint(with: [.left, .right]) { return !s.thumbRect(forBounds: s.bounds, trackRect: s.trackRect(forBounds: s.bounds), value: s.value).contains(w.location(in: s)) }; return true
        default: return true
        }
    }
    @_foreign("UIControlEvents") public nonisolated struct Event: OptionSet, Sendable, Hashable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let touchDown = Self(rawValue: 1), touchDownRepeat = Self(rawValue: 2), touchDragInside = Self(rawValue: 4), touchDragOutside = Self(rawValue: 8), touchDragEnter = Self(rawValue: 16), touchDragExit = Self(rawValue: 32), touchUpInside = Self(rawValue: 64), touchUpOutside = Self(rawValue: 128), touchCancel = Self(rawValue: 256)
        public static let valueChanged = Self(rawValue: 1 << 12), primaryActionTriggered = Self(rawValue: 1 << 13), menuActionTriggered = Self(rawValue: 1 << 14), editingDidBegin = Self(rawValue: 1 << 16), editingChanged = Self(rawValue: 1 << 17), editingDidEnd = Self(rawValue: 1 << 18), editingDidEndOnExit = Self(rawValue: 1 << 19), allEvents = Self(rawValue: 0xFFFF_FFFF), allTouchEvents = Self(rawValue: 0xFFF), allEditingEvents = Self(rawValue: 0xF0000)
    }
    @_foreign public nonisolated struct State: OptionSet, Sendable, Hashable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let normal = Self([]), highlighted = Self(rawValue: 1), disabled = Self(rawValue: 2), selected = Self(rawValue: 4), focused = Self(rawValue: 8), application = Self(rawValue: 0xFF_0000), reserved = Self(rawValue: 0xFF00_0000) }
    @_foreign public nonisolated enum ContentVerticalAlignment: Int, Sendable { case center, top, bottom, fill }
    @_foreign public nonisolated enum ContentHorizontalAlignment: Int, Sendable { case center, left, right, fill, leading, trailing }
    private final class Told { weak var target: AnyObject?; let action: Selector, events: Event; init(_ t: AnyObject?, _ a: Selector, _ e: Event) { (target, action, events) = (t, a, e) } }
    private var told: [Told] = [], actions: [(UIAction, Event)] = []
    open var isEnabled = true, isSelected = false
    /// One that is off isn't.
    open var isHighlighted = false { didSet { if isHighlighted, !isEnabled { isHighlighted = false } } }
    open var contentVerticalAlignment = ContentVerticalAlignment.center { didSet { setNeedsLayout() } }
    open var contentHorizontalAlignment = ContentHorizontalAlignment.center { didSet { setNeedsLayout() } }
    /// As it is on this side of the world
    open var effectiveContentHorizontalAlignment: ContentHorizontalAlignment {
        let turned = effectiveUserInterfaceLayoutDirection == .rightToLeft
        return switch contentHorizontalAlignment { case .leading: turned ? .right : .left; case .trailing: turned ? .left : .right; default: contentHorizontalAlignment }
    }
    open var showsMenuAsPrimaryAction = false
    /// Whether a long press asks it for a menu. A button that is given one turns it on.
    open var isContextMenuInteractionEnabled = false {
        didSet {
            guard isContextMenuInteractionEnabled != oldValue, let i = contextMenuInteraction else { return }
            if isContextMenuInteractionEnabled { if i.view == nil { addInteraction(i) } } else { removeInteraction(i) }
        }
    }
    open var isSymbolAnimationEnabled = false
    /// What a pointer that rests on it is told. A phone has none.
    open var toolTip: String?
    public private(set) lazy var toolTipInteraction: UIToolTipInteraction? = UIToolTipInteraction()
    /// Where its menu comes from
    open func menuAttachmentPoint(for c: UIContextMenuConfiguration) -> CGPoint { CGPoint(x: bounds.midX, y: bounds.minY) }
    open var state: State { var s: State = []; if !isEnabled { s.insert(.disabled) }; if isSelected { s.insert(.selected) }; if isHighlighted { s.insert(.highlighted) }; return s }
    /// A tap opens a menu and does nothing else, and a finger that rests doesn't have to lift for that.
    var opensMenu: Bool { showsMenuAsPrimaryAction && (self as? UIButton)?.menu != nil }
    /// The finger that it follows, and whether that is on it: seventy points around count too.
    private weak var finger: UITouch?
    open var isTracking: Bool { finger != nil }
    public private(set) var isTouchInside = false
    open func addTarget(_ target: Any?, action: Selector, for events: Event) { told.append(Told(target as AnyObject?, action, events)) }
    open func removeTarget(_ target: Any?, action: Selector?, for events: Event) { told.removeAll { (target == nil || $0.target === target as AnyObject?) && (action == nil || $0.action == action) && !$0.events.isDisjoint(with: events) } }
    /// One of the same name takes its place.
    open func addAction(_ a: UIAction, for events: Event) { removeAction(identifiedBy: a.identifier, for: events); actions.append((a, events)) }
    open func removeAction(_ a: UIAction, for events: Event) { removeAction(identifiedBy: a.identifier, for: events) }
    open func removeAction(identifiedBy i: UIAction.Identifier, for events: Event) {
        actions = actions.compactMap { a, e in guard a.identifier == i else { return (a, e) }; let left = e.subtracting(events); return left.isEmpty ? nil : (a, left) }
    }
    open var allControlEvents: Event { actions.reduce(told.reduce([]) { $0.union($1.events) }) { $0.union($1.1) } }
    open func actions(forTarget t: Any?, forControlEvent e: Event) -> [String]? { let all = told.filter { $0.target === t as AnyObject? && !$0.events.isDisjoint(with: e) }.map { NSStringFromSelector($0.action) }; return all.isEmpty ? nil : all }
    open func enumerateEventHandlers(_ look: (_ action: UIAction?, _ target: (Any?, Selector)?, _ event: Event, _ stop: inout Bool) -> Void) {
        var stop = false
        for one in told { look(nil, (one.target, one.action), one.events, &stop); if stop { return } }
        for (a, e) in actions { look(a, nil, e, &stop); if stop { return } }
    }
    open func sendAction(_ a: UIAction) { a.from = self; a.handler(a) }
    @objc(sendAction:to:forEvent:) open func sendAction(_ action: Selector, to target: Any?, for event: UIEvent?) {
        if target == nil, let on = self.target(forAction: action, withSender: self) { action.send(to: on as AnyObject, self, event) } else { UIApplication.shared.sendAction(action, to: target, from: self, for: event) }
    }
    open func sendActions(for events: Event) { tell(events, nil) }
    func tell(_ events: Event, _ event: UIEvent?) {
        for one in told where !one.events.isDisjoint(with: events) { sendAction(one.action, to: one.target, for: event) }
        for (action, on) in actions where !on.isDisjoint(with: events) { sendAction(action) }
    }
    open var allTargets: Set<AnyHashable> { Set(told.compactMap { $0.target as? AnyHashable }) }
    open func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool { true }
    open func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool { true }
    open func endTracking(_ touch: UITouch?, with event: UIEvent?) {}
    open func cancelTracking(with event: UIEvent?) {}

    // MARK: A finger on it
    open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isEnabled, finger == nil, let t = touches.first else { return }
        (finger, isTouchInside) = (t, true)
        guard beginTracking(t, with: event) else { (finger, isTouchInside) = (nil, false); return }
        isHighlighted = true
        if opensMenu { Frame.after(Menus.rest) { [weak self, weak t] in guard let self, let t, finger === t, isTouchInside, opensMenu, !Menus.isOpen else { return }; (finger, isTouchInside, isHighlighted) = (nil, false, false); tapped() } }
        tell(t.tapCount > 1 ? [.touchDown, .touchDownRepeat] : .touchDown, event)
    }
    open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isEnabled, let t = finger, touches.contains(t) else { return }
        let was = isTouchInside, inside = near(t)
        (isTouchInside, isHighlighted) = (inside, inside)
        guard continueTracking(t, with: event) else { (finger, isTouchInside, isHighlighted) = (nil, false, false); return }
        if was != inside { tell(inside ? .touchDragEnter : .touchDragExit, event) }
        tell(inside ? .touchDragInside : .touchDragOutside, event)
    }
    open override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isEnabled, let t = finger, touches.contains(t) else { return }
        isTouchInside = near(t)
        endTracking(t, with: event)
        if let s = self as? UISlider, s.goesOn({ [weak self] in self?.lifted(event) }) { return isHighlighted = false }
        lifted(event)
    }
    private func lifted(_ event: UIEvent?) {
        let inside = isTouchInside
        (finger, isTouchInside, isHighlighted) = (nil, false, false)
        if inside { tapped(event) } else { tell(.touchUpOutside, event) }
    }
    open override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = finger, touches.contains(t) else { return }
        (finger, isTouchInside, isHighlighted) = (nil, false, false)
        cancelTracking(with: event)
        tell(.touchCancel, event)
    }
    private func near(_ t: UITouch) -> Bool { bounds.insetBy(dx: -70, dy: -70).contains(t.location(in: self)) }
    private func tapped(_ event: UIEvent? = nil) {
        if let s = self as? UISwitch { s.setOn(!s.isOn, animated: true); tell(.valueChanged, event) }
        // Neither of the two tells of a finger that lifts.
        if let f = self as? UITextField { _ = f.becomeFirstResponder(); return tell(.touchCancel, event) }
        if self is UISegmentedControl { return tell(.primaryActionTriggered, event) }
        if let b = self as? UIButton, b.changesSelectionAsPrimaryAction, b.menu == nil { b.isSelected.toggle() }
        if let b = self as? UIButton, b.showsMenuAsPrimaryAction, let m = b.menu { sendActions(for: .menuActionTriggered); return Menus.open(m, at: b.bounds, of: b, by: b, fixed: b.preferredMenuElementOrder == .fixed) }
        if showsMenuAsPrimaryAction, isContextMenuInteractionEnabled, let i = contextMenuInteraction, let c = contextMenuInteraction(i, configurationForMenuAtLocation: CGPoint(x: bounds.midX, y: bounds.midY)), let m = c.actionProvider?([]) {
            sendActions(for: .menuActionTriggered)
            contextMenuInteraction(i, willDisplayMenuFor: c, animator: nil)
            return Menus.open(m, at: bounds, of: self, by: self, fixed: c.preferredMenuElementOrder == .fixed) { [weak self] in self?.contextMenuInteraction(i, willEndFor: c, animator: nil) }
        }
        tell(.touchUpInside, event)
        if let s = self as? UISlider { s.says() } else { tell(.primaryActionTriggered, event) }
    }
    open override func accessibilityActivate() -> Bool { guard isEnabled else { return false }; tapped(); return true }
    public func performPrimaryAction() { tapped() }
    public private(set) lazy var contextMenuInteraction: UIContextMenuInteraction? = UIContextMenuInteraction(own: { [weak self] in (self as? UIButton).flatMap { $0.showsMenuAsPrimaryAction ? nil : $0.menu } }, self)
    // What a menu asks and tells is the control's own to answer.
    open func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation p: CGPoint) -> UIContextMenuConfiguration? { nil }
    open func contextMenuInteraction(_ i: UIContextMenuInteraction, willDisplayMenuFor c: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {}
    open func contextMenuInteraction(_ i: UIContextMenuInteraction, willEndFor c: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {}
    open func contextMenuInteraction(_ i: UIContextMenuInteraction, previewForHighlightingMenuWithConfiguration c: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
    open func contextMenuInteraction(_ i: UIContextMenuInteraction, previewForDismissingMenuWithConfiguration c: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
}
@MainActor @preconcurrency public protocol UIPickerViewDataSource: NSObjectProtocol { func numberOfComponents(in v: UIPickerView) -> Int; func pickerView(_ v: UIPickerView, numberOfRowsInComponent: Int) -> Int }
@MainActor @preconcurrency public protocol UIPickerViewDelegate: NSObjectProtocol {
    func pickerView(_ v: UIPickerView, titleForRow: Int, forComponent: Int) -> String?
    func pickerView(_ v: UIPickerView, attributedTitleForRow: Int, forComponent: Int) -> NSAttributedString?
    func pickerView(_ v: UIPickerView, viewForRow: Int, forComponent: Int, reusing: UIView?) -> UIView
    func pickerView(_ v: UIPickerView, widthForComponent: Int) -> CGFloat
    func pickerView(_ v: UIPickerView, rowHeightForComponent: Int) -> CGFloat
    func pickerView(_ v: UIPickerView, didSelectRow: Int, inComponent: Int)
}
@MainActor @preconcurrency public protocol UIPickerViewAccessibilityDelegate: UIPickerViewDelegate {
    func pickerView(_ v: UIPickerView, accessibilityLabelForComponent: Int) -> String?
    func pickerView(_ v: UIPickerView, accessibilityHintForComponent: Int) -> String?
    func pickerView(_ v: UIPickerView, accessibilityAttributedLabelForComponent: Int) -> NSAttributedString?
    func pickerView(_ v: UIPickerView, accessibilityAttributedHintForComponent: Int) -> NSAttributedString?
    func pickerView(_ v: UIPickerView, accessibilityUserInputLabelsForComponent: Int) -> [String]
    func pickerView(_ v: UIPickerView, accessibilityAttributedUserInputLabelsForComponent: Int) -> [NSAttributedString]
}
extension UIPickerViewAccessibilityDelegate {
    public func pickerView(_ v: UIPickerView, accessibilityLabelForComponent: Int) -> String? { nil }
    public func pickerView(_ v: UIPickerView, accessibilityHintForComponent: Int) -> String? { nil }
    public func pickerView(_ v: UIPickerView, accessibilityAttributedLabelForComponent c: Int) -> NSAttributedString? { pickerView(v, accessibilityLabelForComponent: c)?.spoken }
    public func pickerView(_ v: UIPickerView, accessibilityAttributedHintForComponent c: Int) -> NSAttributedString? { pickerView(v, accessibilityHintForComponent: c)?.spoken }
    public func pickerView(_ v: UIPickerView, accessibilityUserInputLabelsForComponent: Int) -> [String] { [] }
    public func pickerView(_ v: UIPickerView, accessibilityAttributedUserInputLabelsForComponent c: Int) -> [NSAttributedString] { pickerView(v, accessibilityUserInputLabelsForComponent: c).map(\.spoken) }
}
extension UIPickerViewDelegate {
    public func pickerView(_ v: UIPickerView, attributedTitleForRow: Int, forComponent: Int) -> NSAttributedString? { nil }
    public func pickerView(_ v: UIPickerView, viewForRow: Int, forComponent: Int, reusing: UIView?) -> UIView { UIView() }
    public func pickerView(_ v: UIPickerView, widthForComponent: Int) -> CGFloat { 0 }
    public func pickerView(_ v: UIPickerView, rowHeightForComponent: Int) -> CGFloat { 32 }
    public func pickerView(_ v: UIPickerView, titleForRow: Int, forComponent: Int) -> String? { nil }; public func pickerView(_ v: UIPickerView, didSelectRow: Int, inComponent: Int) {}
}
