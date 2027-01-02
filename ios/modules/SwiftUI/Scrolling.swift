@_spi(Modules) import UIKit

// What scrolls: a scroll view of UIKit with the boxes of a tree in it.

@MainActor protocol Scrolls: Node { var axes_: Axis.Set { get }; var scroll: UIScrollView? { get }; func spot(_ r: CGRect, _ anchor: UnitPoint?) -> CGPoint?; func lands(_ to: CGPoint, _ from: CGPoint, _ speed: CGPoint) -> CGPoint }
extension Scrolls {
    /// What is in a lazy stack that says of its elements that one scrolls to them.
    var hasLazyTargets: Bool {
        var some = false
        for k in kids { k.each { if !some, let t = $0 as? any Told, t.toldName == "scrollTargetLayout", t.toldValues.first as? Bool != false, $0.kids.contains(where: { $0 is any Lazy }) { some = true } } }
        return some
    }
    /// The header of a list that stays while its rows go by, and who draws what becomes of the page where it goes on under something: the screen with its bar, a bar of the app's, or the page itself under the hour
    var stuck: PinBox? { ((self as? ListNode)?.lazyBox as? LazyStack)?.pins.first { $0.isStuck } }
    var veiler: Box? {
        guard let box = boxes.first as? ScrollNode.ScrollBox else { return nil }
        for b in sequence(first: box as Box, next: { $0.over }) {
            if let b = b as? ScreenBox { return b.covers(self) ? b : nil }
            if let b = b as? Inset, b.isBar, b.edge == .top, b.own.node?.firstScroll === self { return b }
        }
        return box.isUnderHour() ? box : nil
    }
    /// What a veil takes the page's colour from: the list's own, or what lies behind it.
    var veilGround: VeilGround { (self as? ListNode)?.ground.map { VeilGround(Looks.ink($0, env.traits)) } ?? scroll?.veilGround ?? VeilGround(CGColor(gray: env.colorScheme == .dark ? 0 : 1, alpha: 1)) }
    /// Has `r` in view, or at `anchor` of it: at once, or along an animation. `along`: the only way it goes, if it is but one.
    func show(_ r: CGRect, _ anchor: UnitPoint?, with a: Animation? = nil, along: Axis? = nil) {
        guard let v = scroll, var to = spot(r, anchor) else { return }
        if let along { to[along.other] = v.contentOffset[along.other] }
        guard to != v.contentOffset else { return }
        // Bars may take less of it, or more, once it is there.
        if let a { v.glides(as: a, to: { to }) { [weak self] in self?.show(r, anchor, along: along) } } else { if host?.scrolls.keepsPace != true { v.stops() }; v.contentOffset = to }
    }
    /// A place in what is seen, which is said from the leading edge, as it is counted from the left.
    func facing(_ u: UnitPoint) -> UnitPoint { env.isTurned ? UnitPoint(x: 1 - u.x, y: u.y) : u }
    /// A room in it, counted from the leading edge, and the other way round.
    func led(_ r: CGRect) -> CGRect { env.isTurned ? CGRect(x: (scroll?.contentSize.width ?? 0) - r.maxX, y: r.minY, width: r.width, height: r.height) : r }
}

extension UIScrollView {
    /// Goes along an animation, or as UIKit has it where nobody says how.
    func glides(as a: Animation, to goal: @escaping () -> CGPoint?, done: @escaping () -> Void) {
        // Bars that go as it moves make no difference before it is there.
        let own = self as? HostingScrollView, was = own?.shown, to = { [weak own] in own?.reckoned = was; defer { own?.reckoned = nil }; return goal() }
        // A list does it as a table, whatever is said of how.
        if a == .default || own?.node is any Listing { glides(done: done, to: to) } else { glide(a.scrolls, along: a.value, to: to, done: done) }
    }
}

final class HostingScrollView: UIScrollView {
    /// `fades` does it, after all that SwiftUI draws.
    override func paintOver(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {}
    weak var node: (any Scrolls)?
    override var revealsByItself: Bool { true }
    override func layoutSubviews() {
        super.layoutSubviews()
        // A field that stays under a large title goes up with it, and a finger has to find it there.
        if let n = node as? ScrollNode, n.env.told("drawer") == Seek.At.under, n.env.told("largeTitle") == true { n.host?.unplaced() }
        node?.host?.scrolled()
        if let list = node as? ListNode { list.index?.stands(in: self); list.slides() }
        for name in ["shrinks", "barSlides"] { if let t: WeakNode = node?.env.told(name) { (t.node as? any Shrinking)?.scrolled(self) } }
    }
    /// What is in it, as it was last put in its place.
    weak var last: Box?
    /// The room over it that a field to search in comes out of, once all else is at its start and the finger pulls on.
    var drawer: CGFloat = 0
    /// Its insets, without what of that room is closed.
    override var coveredInset: UIEdgeInsets { shown }
    var shown: UIEdgeInsets {
        var i = contentInset
        if tall > 0 { i.top -= max(0, min(tall, contentOffset.y + i.top - drawer)) }
        if drawer > 0 { i.top -= max(0, min(drawer, drawer - (-contentOffset.y - (contentInset.top - drawer)))) }
        return i
    }
    /// What its bars took as it began to go somewhere, for who asks where that is
    var reckoned: UIEdgeInsets?
    /// The room over what is shorter than the screen and stands at its end: an inset, for who asks.
    var lead: CGFloat = 0
    override var insetsOfBars: UIEdgeInsets { var i = shown; i.top += lead; return i }
    /// The part of its insets that the app asked for.
    var margins = EdgeInsets()
    /// What the app asked for around its bars, and how high the buttons are that it goes on under.
    var ofBars = EdgeInsets(), tools: CGFloat = 0
    override var hasTools: Bool { tools > 0 }
    var searched = false
    override var isSearched: Bool { searched }
    override var roomOfBars: UIEdgeInsets {
        // A bar with a ground that always shows is as high as the title makes it.
        let title = tall > 0 && node?.env.told("largeTitle", 2) == true ? max(0, min(tall, contentOffset.y + contentInset.top - drawer)) : tall
        return UIEdgeInsets(top: contentInset.top - margins.top - title - drawer + ofBars.top, left: contentInset.left - margins.leading + ofBars.leading, bottom: contentInset.bottom - margins.bottom - tools + ofBars.bottom, right: contentInset.right - margins.trailing + ofBars.trailing)
    }
    /// What fades out goes as far as the bars, and not as far as what the app put there that is none.
    override var roomUnderBars: UIEdgeInsets { var i = roomOfBars; i.bottom = contentInset.bottom - margins.bottom - spared.bottom; i.top -= spared.top; return i }
    var spared: (top: CGFloat, bottom: CGFloat) = (0, 0)
    /// As the screen says that it is under.
    var isUnderFree = false
    override var isBarFree: Bool { isUnderFree }
    var isFieldFree = false
    override var highOfFree: CGFloat { isFieldFree ? 2 * ScreenBox.high : ScreenBox.high }
    override func fading(at e: UIRectEdge) -> Bool? { switch node?.env.edges[e == .top ? .top : .bottom] { case .hard: true; case .hidden: false; default: nil } }
    override var contentTop: CGFloat { -contentOffset.y - aside.top }
    override var isAcross: Bool { (node as? any Scrolls)?.axes_ == .horizontal }
    override var isOverTabs: Bool { node?.ups().contains { ($0 as? any Tabbed)?.hasRow == true } == true || super.isOverTabs }
    override var isOverRow: Bool { isOverTabs || super.isOverRow }
    /// The part of them at the sides that it doesn't scroll to. An app never hears of it.
    var aside = UIEdgeInsets.zero
    /// How high the title is that goes with what is in it. That room is no more once the title is gone.
    var tall: CGFloat = 0
    /// How high a row of the bar is that goes once the title has gone, for a field to take its place: nothing comes to rest within it
    var row: CGFloat = 0
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        super.paint(layer, into: list, scale: scale)
        guard let host = node?.host else { return }
        kept.write(into: list, scale, seen: clipsToBounds ? bounds : nil, host, self) { top?.write($0) }
    }
    private let kept = Written()
    override func setNeedsDisplay() { super.setNeedsDisplay(); kept.drop() }
    override var isRows: Bool { node is ListNode }
    override var isOfSwiftUI: Bool { true }
    override func isOthers(_ d: CGPoint) -> Bool { node?.host?.drags(hypot(d.x, d.y)) == true }
    override func went(from: Going, to: Going) {
        (node as? ScrollNode)?.went(from, to)
        if let t: WeakNode = node?.env.told("barSlides") { (t.node as? any Shrinking)?.goes(self, to) }
    }
    /// How much of the bar over it is gone: what is in it stays where it is as that changes.
    var slid: CGFloat = 0
    override func landing(_ to: CGPoint, from: CGPoint, _ speed: CGPoint) -> CGPoint { (node as? ScrollNode)?.lands(to, from, speed) ?? to }
    private func isSide(_ f: UITouch) -> Bool { (node as? ListNode)?.sides.takes(f, self) == true }
    var top: Box? { last ?? (node?.boxes.first as? ScrollNode.ScrollBox)?.own }
    /// What is told of what is in it
    var said: [NSObject]? { guard let top else { return nil }; return (top.node?.host?.far { self.top!.spoken() } ?? top.spoken()).dotsLast }
    /// A test finds all of it in one thing that is as large as it can scroll over.
    override var accessibilityElements: [Any]? {
        get {
            guard let said, Asked.isOn, let top else { return said }
            if let n = node as? ListNode { return Asked.isDeep ? n.shelled(said, self) : said }
            let r = CGRect(x: -aside.left, y: lead - aside.top, width: contentSize.width + aside.left, height: contentSize.height + aside.top), all = top.piece(.other, at: convert(r, to: nil), in: said, byPlace: true)
            all.isAccessibilityElement = false
            return [all]
        }
        set {}
    }
    override var part: AskedPart? { AskedPart(node is ListNode ? .collectionView : .scrollView, byPlace: !(node is ListNode)) }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled, !isHidden, alpha >= 0.01, bounds.contains(p) else { return nil }
        if let i = (node as? ListNode)?.index, i.superview === self, i.frame.contains(p) { return i }
        return top?.under(p, self, event) ?? self
    }
    override var isMultipleTouchEnabled: Bool { get { true } set {} }
    /// What is in it waits by itself.
    override func holdsBack(_ v: UIView) -> Bool { false }
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { node?.host?.keeps(g) != true && super.gestureRecognizerShouldBegin(g) }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { let t = t.filter { !isSide($0) }; if let top, !t.isEmpty { node?.host?.finger(t, self, top) } }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { let t = t.filter { !isSide($0) }; if let top, !t.isEmpty { node?.host?.finger(t, self, top) } }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { let t = t.filter { !isSide($0) }; if let top, !t.isEmpty { node?.host?.finger(t, self, top) } }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { let t = t.filter { !isSide($0) }; if let top, !t.isEmpty { node?.host?.finger(t, self, top) } }
}
extension ScrollView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ScrollNode(Self.self, up, host, env, { ($0 as! Self).content }) { v in let v = v as! Self; return (v.axes, v.showsIndicators) } } }
extension List: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ListNode(Self.self, up, host, env, { ($0 as! Self).content }) { _ in (.vertical, true) } } }
class ScrollNode: OneNode, Scrolls {
    private let view = HostingScrollView(frame: .zero), of: (Any) -> any View, about: (Any) -> (Axis.Set, Bool)
    private(set) var axes: Axis.Set = .vertical
    var axes_: Axis.Set { axes }
    private lazy var canvas = Board(view)
    /// Apple's has one; what it is told, the view here is told by itself, but for a finger that somebody only speaks of.
    private final class Heard: NSObject, UIScrollViewDelegate {
        func scrollViewWillBeginDragging(_ v: UIScrollView) { if v.going == .stands { v.isToldHeld = true } }
        func scrollViewDidEndDragging(_ v: UIScrollView, willDecelerate goesOn: Bool) { if !goesOn { v.isToldHeld = false } }
        func scrollViewDidEndDecelerating(_ v: UIScrollView) { v.isToldHeld = false }
    }
    private let heard = Heard()
    private var fresh = true, held: UnitPoint?, wants: [(role: ScrollAnchorRole?, at: UnitPoint?)] = []
    var scroll: UIScrollView? { view }
    /// Where the app wants it to begin
    var startsAt: UnitPoint? { wants.last { $0.role == nil || $0.role == .initialOffset }?.at }
    init(_ kind: Any.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues, _ of: @escaping (Any) -> any View, _ about: @escaping (Any) -> (Axis.Set, Bool)) {
        (self.of, self.about) = (of, about)
        super.init(kind, up, host, env)
        view.node = self
        view.delegate = heard
        view.contentInsetAdjustmentBehavior = .never
    }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        self.env = env
        let (a, bars) = about(v)
        if a != axes { axes = a; reshaped() }
        view.isScrollEnabled = env.isScrollEnabled
        func shows(_ v: ScrollIndicatorVisibility) -> Bool { v == .automatic ? bars : v != .hidden && v != .never }
        (view.showsVerticalScrollIndicator, view.showsHorizontalScrollIndicator) = (a.contains(.vertical) && shows(env.verticalScrollIndicatorVisibility), a.contains(.horizontal) && shows(env.horizontalScrollIndicatorVisibility))
        view.clipsToBounds = !(env.told("scrollClipDisabled") ?? false)
        let goes = env.scrollDismissesKeyboardMode
        // Unless the app says otherwise, the keys go as soon as what is under them goes up or down.
        view.keyboardDismissMode = goes == .immediately || goes == .automatic && a.contains(.vertical) ? .onDrag : goes == .interactively ? .interactive : .none
        // It gives way at its ends though all of it is to be seen, unless the app wants that by its size.
        (view.alwaysBounceVertical, view.alwaysBounceHorizontal) = (a.contains(.vertical) && env.verticalScrollBounceBehavior != .basedOnSize, a.contains(.horizontal) && env.horizontalScrollBounceBehavior != .basedOnSize)
        behavior = env.told("scrollTargetBehavior")
        if let any = behavior as? AnyScrollTargetBehavior { behavior = any.base }
        view.isPagingEnabled = behavior is PagingScrollTargetBehavior
        view.decelerationRate = behavior?.properties(context: ScrollTargetBehaviorPropertiesContext(environment: env, axes: axes)).limitsScrolls == true ? .fast : .normal
        phases = (env[told: "onScrollPhaseChange"] ?? []).compactMap { ($0 as? [Any])?.first }
        // Who waits for it is told at first that it stands.
        if !phases.isEmpty, !saidPhase { saidPhase = true; host?.settled { [weak self] in self?.went(.stands, .stands) } }
        wants = (env[told: "defaultScrollAnchor"] ?? []).compactMap { $0 as? [Any] }.map { ($0.count > 1 ? $0[1] as? ScrollAnchorRole : nil, $0[0] as? UnitPoint) }
        refresh = env[told: "refreshable"]?.first as? @Sendable () async -> Void
        if refresh == nil { view.refreshControl = nil }
        else if view.refreshControl == nil {
            let own = UIRefreshControl()
            own.addAction(UIAction { [weak self, weak own] _ in
                let f = self?.refresh
                Task { @MainActor in await f?(); own?.endRefreshing() }
            }, for: .valueChanged)
            view.refreshControl = own
        }
        var inner = env
        for name in ["itemMenu", "defaultScrollAnchor", "scrollPosition", "onScrollPhaseChange", "refreshable", "scrollTargetBehavior", "contentMargins"] where inner[told: name] != nil { inner[told: name] = nil }
        if let refresh { inner.refresh = RefreshAction(run: refresh) }
        // That was said of this one. What scrolls in it the other way still hears it.
        if axes.contains(.vertical) { inner.verticalScrollIndicatorVisibility = .automatic }
        if axes.contains(.horizontal) { inner.horizontalScrollIndicatorVisibility = .automatic }
        (margins, ofBars) = (EdgeInsets(), EdgeInsets())
        for one in (env[told: "contentMargins"] ?? []).compactMap({ $0 as? [Any] }) {
            let e = one[0] as! Edge.Set, place = (one[2] as? ContentMarginPlacement)?.own
            func add(_ m: inout EdgeInsets) { if let i = one[1] as? EdgeInsets { m = i } else if let n = one[1] as? CGFloat { if e.contains(.top) { m.top = n }; if e.contains(.leading) { m.leading = n }; if e.contains(.bottom) { m.bottom = n }; if e.contains(.trailing) { m.trailing = n } } }
            if place != 2 { add(&margins) }
            if place != 1 { add(&ofBars) }
        }
        kid = growAny(kid, of(v), inner)
    }
    private var margins = EdgeInsets(), ofBars = EdgeInsets(), refresh: (@Sendable () async -> Void)?, phases: [Any] = [], saidPhase = false, behavior: (any ScrollTargetBehavior)?
    /// Somebody, or itself, moves it, or nobody any more.
    func went(_ from: UIScrollView.Going, _ to: UIScrollView.Going) {
        if to == .held { began = view.contentOffset }
        // Of a list, and of pages, nobody hears them.
        guard !phases.isEmpty, from == to || !(self is any Listing), !isPages else { return }
        func phase(_ g: UIScrollView.Going) -> ScrollPhase { switch g { case .stands: .idle; case .held: .interacting; case .coasts: .decelerating; case .glides: .animating } }
        for f in phases {
            if let f = f as? (ScrollPhase, ScrollPhase) -> Void { f(phase(from), phase(to)) }
            if let f = f as? (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void { f(phase(from), phase(to), ScrollPhaseChangeContext(geometry: ScrollGeometry(view), velocity: .zero)) }
        }
    }
    /// Where it was as the finger came
    private var began = CGPoint.zero
    /// Where a finger that let go has it come to rest, as what the app said of its targets has it. That hears where it was before, and how far
    /// it goes in a thousandth of a second.
    func lands(_ to: CGPoint, _ from: CGPoint, _ speed: CGPoint) -> CGPoint {
        // A drawer over all else is open or closed, and so is a large title.
        let open = -view.contentInset.top - view.slid, closed = open + view.drawer
        for (a, b) in [(open, closed), (closed, closed + tall), (closed + tall, closed + tall + view.row)] where to.y > a && to.y < b { return CGPoint(x: to.x, y: to.y < (a + b) / 2 ? a : b) }
        guard let behavior, !(behavior is PagingScrollTargetBehavior) else { return to }
        var i = view.shown
        let open = view.drawer - view.contentInset.top, closes = isNew && tall > 0
        if closes { i.top = -open - tall }
        let room = CGSize(width: view.bounds.width - i.left - i.right, height: view.bounds.height - i.top - i.bottom)
        func rect(_ p: CGPoint) -> CGRect { CGRect(x: p.x + i.left, y: p.y + i.top, width: room.width, height: room.height) }
        // Where it would go by itself, past its ends too.
        var target = ScrollTarget(rect: led(rect(to)))
        ViewAlignedScrollTargetBehavior.aligns = { [weak self] in self?.starts ?? [] }
        defer { ViewAlignedScrollTargetBehavior.aligns = nil }
        behavior.updateTarget(&target, context: ScrollTargetBehaviorContext(originalTarget: ScrollTarget(rect: led(rect(began))), velocity: CGVector(dx: (env.isTurned ? -speed.x : speed.x) / 1000, dy: speed.y / 1000), contentSize: view.contentSize, containerSize: room, axes: axes, env: env))
        let a = facing(target.anchor ?? .topLeading), r = led(target.rect)
        return CGPoint(x: axes.contains(.horizontal) ? r.minX + (r.width - room.width) * a.x - i.left : to.x, y: axes.contains(.vertical) ? r.minY + (r.height - room.height) * a.y - i.top : to.y)
    }
    /// Where its targets start, in their order.
    private var starts: [CGPoint] {
        var from: Node?
        for k in kids { k.each { if from == nil, let t = $0 as? any Told, t.toldName == "scrollTargetLayout", t.toldValues.first as? Bool != false { from = $0 } } }
        guard let from else { return [] }
        var all: [CGPoint] = []
        func see(_ b: Box) { if b.canvas?.view === view { all.append(led(b.frame).origin) } }
        func look(_ n: Node) {
            if n !== from, n is any Scrolls { return }
            if let e = n as? any Named { e.all.forEach { $0.boxes.forEach(see) }; for b in (n as? any Sleeper)?.sleeping ?? [] where b.canvas?.view === view { if let by = b.by { all += (0..<b.count).map { led(by.spot($0, of: b)).origin } } }; return }
            n.kids.forEach(look)
        }
        look(from)
        return axes.contains(.horizontal) ? all.sorted { ($0.x, $0.y) < ($1.x, $1.y) } : all.sorted { ($0.y, $0.x) < ($1.y, $1.x) }
    }
    private func anchor(_ r: ScrollAnchorRole) -> UnitPoint? { wants.last { $0.role == r }?.at ?? wants.last { $0.role == nil }?.at }
    func content(_ all: [Box]) -> Box { all.count == 1 ? all[0] : Stack(.vertical, HorizontalAlignment.center.id, nil, all, self) }

    override func passes(_ from: Node) -> Bool { false }
    override func makeBoxes() -> [Box] { let b = ScrollBox(content(kid?.alone ?? []), self); return [b] }
    final class ScrollBox: Box {
        let own: Box
        /// Gone, when somebody still holds a box of a view that is.
        private weak var scroll: ScrollNode?
        init(_ own: Box, _ n: ScrollNode) { (self.own, scroll) = (own, n); super.init(n) }
        override var inside: [Box] { [own] }
        var view: UIScrollView { scroll?.view ?? UIScrollView() }
        private func inner(_ p: ProposedViewSize) -> ProposedViewSize { guard let scroll else { return p }; return ProposedViewSize(width: scroll.axes.contains(.horizontal) ? nil : p.width, height: scroll.axes.contains(.vertical) ? nil : p.height) }
        /// All it is offered the way it scrolls; the other way, as large as what is in it.
        override func measure(_ p: ProposedViewSize) -> CGSize {
            guard let scroll else { return .zero }
            let m = scroll.margins, q = ProposedViewSize(width: p.width.map { max(0, $0 - m.leading - m.trailing) }, height: p.height.map { max(0, $0 - m.top - m.bottom) }), s = own.size(inner(q))
            return CGSize(width: scroll.axes.contains(.horizontal) || scroll is any Listing ? p.width ?? s.width : s.width + m.leading + m.trailing, height: scroll.axes.contains(.vertical) ? p.height ?? s.height : s.height + m.top + m.bottom)
        }
        override func place(_ g: Ground) { (scroll?.scroll as? HostingScrollView)?.last = own; scroll?.place(own, frame, g, by: self) { self.inner($0) } }
    }
    /// Turns the pages of a `TabView`.
    private var isPages: Bool { (ups().dropFirst().first { $0 is any Scrolls || $0 is any Tabbed } as? any Tabbed)?.hasRow == false }
    /// What is free at its sides is part of what is in it.
    func keeps(_ left: CGFloat, _ right: CGFloat) -> Bool { false }
    private func place(_ own: Box, _ frame: CGRect, _ g: Ground, by box: Box, _ inner: (ProposedViewSize) -> ProposedViewSize) {
        // It lies on whole px.
        let k = max(1, env.displayScale), edges = [frame.minX, frame.minY, frame.maxX, frame.maxY].map { $0.isFinite ? ($0 * k).rounded() / k : $0 }
        // What is in it is offered the room that there is, whatever px that comes to: else it is made anew wherever the whole goes.
        let exact = frame.size
        let frame = CGRect(x: edges[0], y: edges[1], width: edges[2] - edges[0], height: edges[3] - edges[1])
        // It goes on under bars at all of its sides, and what is in it stays clear of them. But the pages of a `TabView` end where it does.
        let room = bled(frame, g, axes == .horizontal && isPages ? [] : .all)
        box.surround(view, g)
        g.canvas.add(view, room, g)
        let drawer: CGFloat = env.told("drawer") == Seek.At.pulled && axes.contains(.vertical) && room.minY < frame.minY ? ScreenBox.high : 0
        let had = (tall: tall, drawer: view.drawer), went = view.contentOffset.y + view.contentInset.top - view.drawer
        view.drawer = drawer
        let title: CGFloat = env.told("largeTitle") == true ? env.told("largeTitle", 1) ?? ScreenBox.tall(env) : 0
        tall = axes.contains(.vertical) && frame.minY - room.minY > title ? title : 0
        let inside = keeps(frame.minX - room.minX, room.maxX - frame.maxX)
        let under = UIEdgeInsets(top: frame.minY - room.minY + margins.top + drawer, left: (inside ? 0 : frame.minX - room.minX) + margins.leading, bottom: room.maxY - frame.maxY + margins.bottom, right: (inside ? 0 : room.maxX - frame.maxX) + margins.trailing)
        let slid = view.slid
        view.slid = g.slid
        let was = (offset: view.contentOffset, inset: view.contentInset, size: view.contentSize, bounds: lastRoom), seen = CGSize(width: room.width - under.left - under.right, height: room.height - under.top + drawer - under.bottom)
        let q = inner(ProposedViewSize(width: seen.width + (exact.width - frame.width).plain, height: seen.height + (exact.height - frame.height).plain)), s = own.size(q)
        let size = CGSize(width: max(s.width, axes.contains(.horizontal) ? 0 : seen.width), height: max(s.height, axes.contains(.vertical) ? 0 : seen.height))
        (view.margins, view.ofBars, view.tools, view.searched) = (margins, ofBars, room.maxY > frame.maxY ? g.tools : 0, g.isSearched)
        view.spared = (room.minY < frame.minY ? g.kept.top : 0, room.maxY > frame.maxY ? g.kept.bottom : 0)
        view.loose = UIEdgeInsets(top: margins.top + tall + drawer, left: margins.leading, bottom: margins.bottom, right: margins.trailing)
        if view.contentInset != under { view.contentInset = under }
        // What is in it has its place already, and the scroll view goes along once those have been told who asked for the change.
        let isAhead = host?.isAhead == true && was.inset == under && was.bounds == room.size
        if view.contentSize != size, !isAhead {
            if let host { view.later = { [weak host] f in host?.grown.append(f) } }
            view.contentSize = size
            view.later = nil
        }
        lastRoom = room.size
        // What is shorter than its room is at the start of it, or where the anchor says.
        let a = anchor(.alignment) ?? UnitPoint(x: 0, y: axes.contains(.vertical) ? 0 : 0.5)
        let at = CGPoint(x: max(0, max(size.width, seen.width) - s.width) * a.x, y: max(0, max(size.height, seen.height) - s.height) * a.y)
        view.lead = axes.contains(.vertical) ? at.y : 0
        canvas.start()
        // What lies under a bar that it doesn't scroll from under is not safe for who is in it: a background goes on there.
        let all = CGRect(origin: .zero, size: CGSize(width: max(size.width, seen.width), height: max(size.height, seen.height)))
        var whole = all
        view.aside = .zero
        if !(self is any Listing) {
            if !axes.contains(.horizontal) { (view.aside.left, view.aside.right) = (frame.minX - room.minX, room.maxX - frame.maxX) }
            if !axes.contains(.vertical) { (view.aside.top, view.aside.bottom) = (frame.minY - room.minY, room.maxY - frame.maxY) }
            whole = CGRect(x: -view.aside.left, y: -view.aside.top, width: all.width + view.aside.left + view.aside.right, height: all.height + view.aside.top + view.aside.bottom)
        }
        own.put(at, q, Ground(canvas: canvas, whole: whole, safe: all), by: box)
        canvas.settle()
        // (A scroll view goes by whole px.)
        func end(_ size: CGSize, _ room: CGSize, _ i: UIEdgeInsets, _ u: UnitPoint) -> CGPoint { CGPoint(x: -i.left + (max(0, size.width - (room.width - i.left - i.right)) * u.x * k).rounded() / k, y: -i.top + (max(0, size.height - (room.height - i.top - i.bottom)) * u.y * k).rounded() / k) }
        /// Where it begins. On a screen that is pushed that is found out before there are bars, which only move it then; rows begin at their start there.
        func begin() -> CGPoint {
            let a = facing(anchor(.initialOffset) ?? .topLeading)
            guard isPushed, axes.contains(.vertical), a.y > 0 else { return end(size, room.size, under, a) }
            var p = end(size, room.size, under, UnitPoint(x: a.x, y: 0))
            if !(self is any Listing) { p.y += max(0, size.height - room.height) * a.y }
            return p
        }
        /// A large title is small then, and what is under it goes up as it does, past its end too.
        func small(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: p.y + (anchor(.initialOffset) == nil ? 0 : max(0, min(tall, p.y + under.top - drawer)))) }
        if fresh {
            isPushed = host?.early(self) == .pushed
            // Rows on such a screen have been laid out once more by the time it is there.
            if isPushed, self is any Listing { view.wasTouched = true }
            if room.width > 0, room.height > 0 { fresh = false; Frame.after(0) { [weak self] in self?.isNew = false } }
            view.contentOffset = small(begin())
            // A drawer is closed, and so is a large title over a field that stays, if the app says when one searches.
            let least = drawer - under.top + (env.told("drawer") == Seek.At.under && env.told("drawer", 1) == true ? tall : 0)
            if view.contentOffset.y < least { view.contentOffset.y = least }
        } else if !isAhead, was.size != size || was.inset != under || was.bounds != room.size {
            // Where it was, unless that was an end that it holds on to. Whoever heard of the new size or place meanwhile, and went elsewhere, stays there.
            let hold = view.contentOffset == was.offset && host?.scrolls.staysPut != true ? anchor(.sizeChanges).map(facing) : nil
            // Past an end, it is under way back by itself, or a finger holds it there.
            let free = view.isTracking || view.isDecelerating || view.refreshControl?.isRefreshing == true
            if isNew, isPushed, anchor(.initialOffset) != nil, view.contentOffset == was.offset { view.contentOffset = small(begin()) }
            else if let hold, let b = was.bounds, holds(was.offset, end(was.size, b, was.inset, hold), hold) { view.contentOffset = end(size, room.size, under, hold) }
            else {
                var to = CGPoint(x: view.contentOffset.x + was.inset.left - under.left, y: view.contentOffset.y + was.inset.top + slid - under.top - g.slid)
                // From right to left it is as far from its right end as it was.
                if env.isTurned, axes.contains(.horizontal), let b = was.bounds { to.x = view.contentOffset.x + max(-under.left, size.width + under.right - room.width) - max(-was.inset.left, was.size.width + was.inset.right - b.width) }
                // How much of a title that is no more had gone counts no more, and one that comes is gone unless all is at its start.
                if tall != had.tall, went > 0 { to.y += tall > had.tall ? tall - had.tall : -min(had.tall - tall, went) }
                // A drawer that nobody has seen yet begins closed, also where it is known of only now.
                if isNew, drawer > had.drawer { to.y += drawer - had.drawer }
                // One that goes takes with it what of it was closed.
                if drawer < had.drawer { to.y -= min(had.drawer - drawer, max(0, went + had.drawer)) }
                var most = end(size, room.size, under, .bottomTrailing)
                // Past all that a lazy stack has left it stays, and shows nothing, as on an iPhone. With nothing left it comes back, as it does there now and then.
                // Who stood past the end already, and isn't under way back, stays there as all gets longer.
                let had = was.bounds.map { end(was.size, $0, was.inset, .bottomTrailing) } ?? most
                if was.offset.y > had.y + 1, size.height > was.size.height { most.y = max(most.y, was.offset.y) }
                if was.offset.x > had.x + 1, size.width > was.size.width { most.x = max(most.x, was.offset.x) }
                let past = (s.height > 0.01 || !axes.contains(.vertical)) && (s.width > 0.01 || !axes.contains(.horizontal)) && (to.y > most.y && to.y + under.top >= s.height && axes.contains(.vertical) || to.x > most.x && to.x + under.left >= s.width && axes.contains(.horizontal)) && isLazy
                if !past, !free { to.x = max(-under.left, min(to.x, most.x)); to.y = max(-under.top, min(to.y, most.y)) }
                if to != view.contentOffset { view.contentOffset = to }
            }
        }
    }
    private var lastRoom: CGSize?
    /// It came on a screen that was pushed.
    private var isPushed = false
    /// It stands at that end, or past it, where a title that got small left it.
    private func holds(_ a: CGPoint, _ b: CGPoint, _ u: UnitPoint) -> Bool { close(a, b) || u.y == 1 && abs(a.x - b.x) < 1 && a.y > b.y && a.y <= b.y + tall + 1 }
    private var tall: CGFloat { get { view.tall } set { view.tall = newValue } }
    /// Nobody has seen it yet: a large title comes only then, unless what is asked for by then has sent it away.
    private var isNew = true
    /// What it shows is in a lazy stack.
    private var isLazy: Bool {
        func look(_ n: Node) -> Bool { n is any Lazy || !(n is any Scrolls) && n.kids.contains(where: look) }
        return kids.contains(where: look)
    }
    private func close(_ a: CGPoint, _ b: CGPoint) -> Bool { abs(a.x - b.x) < 1 && abs(a.y - b.y) < 1 }
    func spot(_ r: CGRect, _ anchor: UnitPoint?) -> CGPoint? {
        var i = view.reckoned ?? view.shown, to = view.contentOffset
        let open = view.drawer - view.contentInset.top, closes = isNew && tall > 0
        if closes { i.top = -open - tall }
        let room = CGSize(width: view.bounds.width - i.left - i.right, height: view.bounds.height - i.top - i.bottom)
        if let a = anchor.map(facing) { to = CGPoint(x: r.minX + r.width * a.x - room.width * a.x - i.left, y: r.minY + r.height * a.y - room.height * a.y - i.top) }
        else {
            if r.minY < to.y + i.top { to.y = r.minY - i.top } else if r.maxY > to.y + i.top + room.height { to.y = min(r.minY, r.maxY - room.height) - i.top }
            if r.minX < to.x + i.left { to.x = r.minX - i.left } else if r.maxX > to.x + i.left + room.width { to.x = min(r.minX, r.maxX - room.width) - i.left }
        }
        to.x = axes.contains(.horizontal) ? max(-i.left, min(to.x, max(0, view.contentSize.width - room.width) - i.left)) : -i.left
        to.y = axes.contains(.vertical) ? max(-i.top, min(to.y, max(0, view.contentSize.height - room.height) - i.top)) : -i.top
        // Next to an end that it holds on to it goes all the way: a lazy stack may be a little longer than its rows.
        if axes.contains(.vertical), let e = self.anchor(.sizeChanges)?.y, case let end = max(0, view.contentSize.height - room.height) * e - i.top, abs(to.y - end) < 1 { to.y = end }
        if closes, to.y <= -i.top { to.y = open }
        return to
    }
    override func ended() { view.removeFromSuperview() }
}
extension Scrolls {
    /// The name of the element at a place of what shows, if it has one: of the layout that says its elements are targets.
    func target(_ a: UnitPoint) -> (Any?)? {
        var best: (id: Any?, far: CGFloat)?
        let some = eachTarget { r, seen, id in
            let p = CGPoint(x: seen.minX + seen.width * a.x, y: seen.minY + seen.height * a.y)
            // The one that is there; between two, the one whose own place is nearest.
            let q = CGPoint(x: r.minX + r.width * a.x, y: r.minY + r.height * a.y)
            func has(_ i: Axis, _ from: CGFloat, _ to: CGFloat) -> Bool { !axes_.contains(i == .vertical ? .vertical : .horizontal) || p[i] >= from - 0.5 && p[i] < to - 0.5 }
            let far = has(.vertical, r.minY, r.maxY) && has(.horizontal, r.minX, r.maxX) ? 0 : hypot(axes_.contains(.horizontal) ? q.x - p.x : 0, axes_.contains(.vertical) ? q.y - p.y : 0)
            if best == nil || far < best!.far { best = (id(), far) }
        }
        return some ? best?.id : nil
    }
    /// The names of those of which at least such a part shows, in their order.
    func targets(_ least: Double) -> [Any] {
        var out: [Any] = []
        eachTarget { r, seen, id in
            let part = r.intersection(seen), all = r.width * r.height
            if !part.isNull, all > 0, part.width * part.height / all >= least, let id = id() { out.append(id) }
        }
        return out
    }
    /// The elements that show something: where each is, what of the scroll view shows, both counted from the leading edge, and the name. False when no layout says that it has targets.
    @discardableResult private func eachTarget(_ f: (CGRect, CGRect, () -> Any?) -> Void) -> Bool {
        guard let v = scroll else { return false }
        let i = (v as? HostingScrollView)?.shown ?? v.contentInset, all = v.bounds.inset(by: i), seen = led(all)
        var from: Node?
        for k in kids { k.each { if from == nil, let t = $0 as? any Told, t.toldName == "scrollTargetLayout", t.toldValues.first as? Bool != false { from = $0 } } }
        guard let from else { return false }
        func look(_ n: Node) {
            if n !== from, n is any Scrolls { return }
            if let e = n as? any Named {
                for (k, own) in zip(e.awake, e.all) {
                    var r = CGRect.null
                    for b in own.boxes where b.canvas?.view === v { r = r.union(b.frame) }
                    guard !r.isNull, r.intersects(all) else { continue }
                    f(led(r), seen) {
                        if e.isNamed { return e.id(at: k).base }
                        var name: Any?
                        own.each { if name == nil, let t = $0 as? any Told, t.toldName == "id" { name = (t.toldValues.first as? AnyHashable)?.base } }
                        return name
                    }
                }
                return
            }
            n.kids.forEach(look)
        }
        look(from)
        return true
    }
}
extension Node {
    /// The first scroll view from here down.
    var firstScroll: (any Scrolls)? { if let s = self as? any Scrolls { return s }; for k in kids { if let s = k.firstScroll { return s } }; return nil }
    /// What has this name: said by `id(_:)`, or by the `ForEach` that made it, which may not have a view for it yet.
    func named(_ id: AnyHashable) -> (node: Node, late: (box: LateBox, at: Int)?)? {
        if let k = self as? any Told, k.toldName == "id", let v = k.toldValues.first as? AnyHashable, v == (id.base as? Untyped)?.id ?? id { return (self, nil) }
        if let e = self as? any Named, let i = (e.isNamed ? e.place(of: id) : nil) ?? e.sleeper(called: id) {
            // What is in the sections before it comes first.
            if let lazy = e.lazyAbove { for (k, n) in zip(e.awake, e.all) where k < i { for s in n.sleepersBelow where s.lazyAbove === lazy { if let n = s.named(id) { return n } } } }
            if let n = e.node(at: i) { return (n, nil) }
            _ = e.boxes
            if let b = (e as? any Sleeper)?.sleeping.first(where: { $0.from <= i && i < $0.from + $0.count }) { return (e, (b, i - b.from)) }
        }
        guard let e = self as? any Sleeper, !e.rested.isEmpty else { for k in kids { if let n = k.named(id) { return n } }; return nil }
        // The first that has something of that name, whether it is near what shows or not. Far from there it is the way to it itself.
        for (i, k, isFar) in (zip(e.awake, e.all).map { ($0, $1, false) } + e.rested.map { ($0.at, $0.node, true) }).sorted(by: { $0.0 < $1.0 }) {
            guard let n = k.named(id) else { continue }
            if !isFar { return n }
            _ = e.boxes
            return e.sleeping.first { $0.from <= i && i < $0.from + $0.count }.map { (e, ($0, i - $0.from)) }
        }
        return nil
    }
    /// Makes what nobody has seen of elements that have others in their body, as a view with a section in it does, until there is one of this name.
    private func uncovers(_ id: AnyHashable) -> Bool {
        for s in kids.flatMap(\.allSleepers) where !s.isOpen && s.all.count + s.rested.count < s.ids.count && s.all.contains(where: { $0.sleepersBelow.contains { $0.lazyAbove === s.lazyAbove } }) {
            for i in s.ids.indices where s.node(at: i) == nil && !s.rested.contains(where: { $0.at == i }) {
                s.wake([i])
                if s.node(at: i)?.named(id) != nil { return true }
            }
        }
        return false
    }
    private var allSleepers: [any Sleeper] { ((self as? any Sleeper).map { [$0] } ?? []) + kids.flatMap(\.allSleepers) }
    /// Where what has this name is, in the scroll view that it is in.
    func place(of id: AnyHashable) -> (own: any Scrolls, view: UIScrollView, at: CGRect, lazy: Bool, late: Bool)? {
        guard let (it, late) = named(id), let own = it.ups().dropFirst(late == nil ? 1 : 0).lazy.compactMap({ $0 as? any Scrolls }).first(where: { _ in true }), let v = own.scroll else { return nil }
        var r = CGRect.null
        func add(_ at: CGRect, _ b: Box) { if let c = b.canvas?.view { r = r.union(c === v ? at : c.convert(at, to: v)) } }
        // In a list it is all of the row, or of what is over and under a section.
        if let late { if let by = late.box.by { add(by.spot(late.at, of: late.box), late.box) } } else {
            for b in it.boxes {
                let b = sequence(first: b, next: \.over).first { $0 is RowBox || $0 is HeadBox || $0 is ScrollNode.ScrollBox }.flatMap { $0 is ScrollNode.ScrollBox ? nil : $0 } ?? b, r = ((b.over as? PinBox) ?? b).ofLine, gap = (b as? HeadBox)?.gap ?? 0
                add(CGRect(x: r.minX, y: r.minY + gap, width: r.width, height: r.height - gap), b)
            }
        }
        return r.isNull ? nil : (own, v, r, late != nil || it.ups().prefix { $0 === it || $0 === own || !($0 is any Scrolls) }.contains { $0 is any Lazy }, late != nil)
    }
    func scrollTo(_ id: AnyHashable, _ anchor: UnitPoint?, with a: Animation? = nil, again: Int = 4, far was: Bool? = nil) {
        if a == nil, let host, host.tellsAhead { return host.settled { [weak self] in self?.scrollTo(id, anchor, again: again, far: was) } }
        if again > 0, named(id) == nil, uncovers(id) {
            host?.unplaced()
            host?.settled { [weak self] in self?.scrollTo(id, anchor, with: a, again: again - 1) }
            return
        }
        guard let p = place(of: id) else { return }
        // All on the way there get their view, if it isn't far: then where it is is known.
        if p.late, a == nil, again > 0, let n = named(id), let late = n.late, let s = late.box.node as? any Sleeper, let near = (s.lazyAbove as? any Averaging)?.lastSeen(of: s), near < late.box.from + late.at, late.box.from + late.at - near < 50 {
            s.wake(Array(near + 1...late.box.from + late.at).filter { !s.awake.contains($0) })
            host?.unplaced()
            host?.settled { [weak self] in self?.scrollTo(id, anchor, again: again - 1) }
            return
        }
        if let a, p.view.window != nil {
            // How long those on the way are is known as they come: where it goes is looked up at each step.
            return p.view.glides(as: a, to: { [weak self] in self?.place(of: id).flatMap { $0.own.spot($0.at, anchor) } }) { [weak self] in self?.scrollTo(id, anchor) }
        }
        // Nothing in sight has to stay there, and where it goes is what those before it say.
        var at = p.at, far = was ?? false
        if p.lazy, let h = host, let n = named(id), let stack = (n.late?.box.node ?? n.node).ups().lazy.compactMap({ $0 as? any Averaging }).first, stack.lazyBox?.canvas?.view === p.view {
            far = was ?? stack.leapsFar(from: p.view, to: at)
            at.origin[stack.lazyAxis] -= stack.stands(h, far: far)
        }
        let was = p.view.contentOffset
        p.own.show(at, anchor)
        // Those that come into sight on the way are as long as they are, which moves it: it goes there again.
        if again > 0, p.late || p.view.contentOffset != was, p.lazy { host?.unplaced(); host?.settled { [weak self] in self?.scrollTo(id, anchor, again: again - 1, far: far) } }
    }
}
@MainActor protocol Told: Node { var toldName: String { get }; var toldValues: [Any] { get }; /* how often it was said anew */ var toldTurn: Int { get } }
/// What a tag stands for among those of one kind. One that says so isn't a value that may be nothing where it can't be.
func tagged<S>(_ v: [Any], _: S.Type) -> S? { guard let one = v.first, v.count == 1 || type(of: one) == S.self else { return nil }; return one as? S }
extension Told { func tagged<S>(_: S.Type) -> S? { SwiftUI.tagged(toldValues, S.self) } }

extension ScrollViewReader: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, n in v.content(ScrollViewProxy(node: WeakNode(node: n))) } } }
extension ScrollGeometry {
    @MainActor init(_ v: UIScrollView) {
        let own = v as? HostingScrollView, i = own?.shown ?? v.adjustedContentInset, a = own?.aside ?? .zero, lead = own?.lead ?? 0
        self.init(
            contentOffset: CGPoint(x: v.contentOffset.x + a.left, y: v.contentOffset.y + a.top - lead), contentSize: v.contentSize,
            contentInsets: EdgeInsets(top: i.top - a.top + lead, leading: i.left - a.left, bottom: i.bottom - a.bottom, trailing: i.right - a.right),
            containerSize: v.isRows ? v.bounds.size : v.bounds.inset(by: i).size)
        whole = CGSize(width: containerSize.width + contentInsets.leading + contentInsets.trailing, height: containerSize.height + contentInsets.top + contentInsets.bottom)
    }
}
final class ScrollWatch<T: Equatable>: Doing {
    let of: (ScrollGeometry) -> T, tell_: (T, T) -> Void
    fileprivate var was: T?, first: First?
    /// What it said before the scroll view had its insets, and where that was then.
    fileprivate struct First { let screen: Early?, at: CGPoint; var silent: ScrollGeometry? }
    nonisolated init(_ of: @escaping (ScrollGeometry) -> T, _ f: @escaping (T, T) -> Void) { (self.of, tell_) = (of, f) }
    /// What wasn't said is once what is around it is made again, but for a screen of a tab.
    override func began(after old: Doing?) {
        guard let old = old as? ScrollWatch<T> else { return }
        (was, first) = (old.was, old.first)
        if first?.silent != nil, node?.ups().contains(where: { $0 is any Tabbed }) != true { first = nil }
    }
    override func settle(_ h: Host) {
        guard let node, let v = node.firstScroll?.scroll else { return }
        if was == nil {
            let screen = h.early(node)
            guard v.bounds.width > 0 || screen == .first else { return }
            let g = ScrollGeometry(v), at = CGPoint(x: g.contentOffset.x + g.contentInsets.leading, y: g.contentOffset.y + g.contentInsets.top)
            first = First(screen: screen, at: at)
            if v.isRows { tell(ScrollGeometry(contentOffset: .zero, contentSize: .zero, contentInsets: EdgeInsets(), containerSize: .zero)) }
            else { tell(begun(g, screen == .first ? .zero : screen == .pushed ? h.view.bounds.size : g.containerSize)) }
            // What an action scrolls goes there once all has settled, and this is said after that.
            return h.settled { h.settled { [weak node] in ((node as? any Told)?.toldValues.first as? ScrollWatch<T>)?.second(h) } }
        }
        if let f = first {
            guard let silent = f.silent, ScrollGeometry(v) != silent else { return }
            first = nil
        }
        if v.bounds.width > 0 { tell(ScrollGeometry(v)) }
    }
    private var from: ScrollNode? { node?.firstScroll as? ScrollNode }
    fileprivate var isAcross: Bool { from.map { !$0.axes.contains(.vertical) } ?? false }
    /// The same before anything was inset, in a room that isn't yet what it will be: as wide as that is what only scrolls up and down, and as high as what is in it is one that doesn't.
    fileprivate func begun(_ g: ScrollGeometry, _ room: CGSize) -> ScrollGeometry {
        var (size, room) = (g.contentSize, room)
        if isAcross { room.height = size.height } else if abs(size.width - g.containerSize.width) < 0.5 { size.width = room.width }
        let a = from?.startsAt ?? .topLeading
        return ScrollGeometry(contentOffset: CGPoint(x: max(0, size.width - room.width) * a.x, y: max(0, size.height - room.height) * a.y), contentSize: size, contentInsets: EdgeInsets(), containerSize: room)
    }
    fileprivate static func bare(_ g: ScrollGeometry, _ room: CGSize, at: CGPoint = .zero) -> ScrollGeometry { ScrollGeometry(contentOffset: at, contentSize: g.contentSize, contentInsets: EdgeInsets(), containerSize: room) }
    fileprivate func tell(_ g: ScrollGeometry) {
        let now = of(g)
        guard was != now else { return }
        let old = was ?? now
        was = now
        tell_(old, now)
    }
    /// How much lower the bars are at first than in the end: a large title is counted on until the screen has said that it has none.
    private func lower(_ g: ScrollGeometry, _ own: EdgeInsets, _ h: Host) -> CGFloat {
        let most = h.safeInsets.top + (node?.env.told("barTop") ?? 0) + 106, over = g.contentInsets.top - own.top
        return first?.screen == .first && node?.env.verticalSizeClass != .compact && most > over + 0.5 ? most - over : 0
    }
    private func startsLow() -> Bool { from?.startsAt.map { $0.y > 0 } == true }
    /// Everybody has heard that the screen came: now it has a room, if it had none, and who waits to be in sight hears that he is before the rest is said.
    private func second(_ h: Host) {
        guard let f = first, let node, let v = node.firstScroll?.scroll, v.bounds.width > 0 else { first = nil; return }
        guard f.screen == .first, !v.isRows, !isAcross else { return rest(h) }
        let g = ScrollGeometry(v)
        var room = g.containerSize
        room.height -= lower(g, (v as? HostingScrollView)?.margins ?? EdgeInsets(), h)
        tell(startsLow() ? begun(g, room) : Self.bare(g, room))
        h.settled { [weak node] in ((node as? any Told)?.toldValues.first as? ScrollWatch<T>)?.rest(h) }
    }
    /// What an action did as the screen came it did where nothing was inset yet; and only in a stack is it said what became of that.
    private func rest(_ h: Host) {
        guard let f = first, let node, let v = node.firstScroll?.scroll, v.bounds.width > 0 else { first = nil; return }
        let g = ScrollGeometry(v), own = (v as? HostingScrollView)?.margins ?? EdgeInsets(), low = lower(g, own, h)
        if v.isRows || isAcross || startsLow() { first = nil; return later(g, v, f.screen, low) }
        let at = CGPoint(x: g.contentOffset.x + g.contentInsets.leading, y: g.contentOffset.y + g.contentInsets.top), moved = abs(at.x - f.at.x) > 0.5 || abs(at.y - f.at.y) > 0.5
        // The title that was large is small by then.
        if f.screen == .pushed || f.screen == .first && moved && (low == 0 || ((v as? HostingScrollView)?.tall ?? 0) > 0) { tell(Self.bare(g, g.containerSize)) }
        if moved {
            var early = Self.bare(g, g.containerSize, at: CGPoint(x: at.x - own.leading, y: at.y - own.top))
            early.contentInsets = own
            tell(early)
            if f.screen == nil { first?.silent = g; return }
        } else if low > 0 {
            var early = g
            early.contentInsets.top += low
            early.contentOffset.y = -early.contentInsets.top
            tell(early)
        }
        first = nil
        tell(g)
    }
}
extension ScrollWatch {
    /// The same of a list, whose rows aren't there yet, of what only scrolls to the side, and of what begins at its end.
    private func later(_ g: ScrollGeometry, _ v: UIScrollView, _ screen: Early?, _ low: CGFloat) {
        guard !isAcross else { return tell(g) }
        var early = g
        early.contentInsets.top += low
        if v.isRows {
            if screen == .pushed { tell(Self.bare(g, g.containerSize)) } else {
                if low > 0 { early.contentOffset.y = -early.contentInsets.top }
                early.contentSize = .zero
                tell(early)
            }
        } else {
            early.contentOffset.y -= low
            if screen == .pushed || screen == .first && (low == 0 || ((v as? HostingScrollView)?.tall ?? 0) > 0) { tell(begun(g, g.containerSize)) }
            tell(early)
        }
        tell(g)
    }
}
/// How much of a view is in sight of what it scrolls in: it hears when that is as much as it asks for, and when it no longer is.
final class InSight: Doing {
    let least: Double, tell_: (Bool) -> Void
    private var was: Bool?, waits = false
    override var measures: Bool { true }
    override var isTold: Bool { true }
    nonisolated init(_ least: Double, _ f: @escaping (Bool) -> Void) { (self.least, tell_) = (least, f) }
    override func began(after old: Doing?) { if let old = old as? InSight { (was, waits) = (old.was, old.waits) } }
    override func settle(_ h: Host) {
        guard let node, !waits else { return }
        let now = h.shows(node) ? part(node) ?? whole(node) : 0, sees = now > 0 && now >= least
        // The first screen of a stack has no size when it comes.
        if was == nil, part(node) == nil, h.isFresh(node) { (was, waits) = (false, true); tell_(false); return h.settled { h.settled { [weak node, weak h] in if let now = (node as? any Told)?.toldValues.first as? InSight, let h { now.waits = false; now.settle(h) } } } }
        if sees != was { was = sees; tell_(sees) }
    }
    /// Where no scroll view is around it, all of it shows once it has a size.
    private func whole(_ n: Node) -> Double { n.boxes.contains { $0.frame.width > 0 && $0.frame.height > 0 } ? 1 : 0 }
    /// The part of all its room that shows, or nothing where no scroll view is around it.
    private func part(_ n: Node) -> Double? {
        guard let v = n.ups().dropFirst().lazy.compactMap({ ($0 as? any Scrolls)?.scroll }).first(where: { _ in true }) else { return nil }
        var r = CGRect.null
        for b in n.boxes { if let c = b.canvas?.view { r = r.union(c === v ? b.frame : c.convert(b.frame, to: v)) } }
        guard r.width > 0, r.height > 0 else { return 0 }
        // What is under a bar isn't in sight.
        let seen = r.intersection(v.bounds.inset(by: (v as? HostingScrollView)?.shown ?? v.adjustedContentInset))
        return seen.isNull ? 0 : seen.width * seen.height / (r.width * r.height)
    }
}
/// Which elements of a scroll view are in sight, by their names: it hears when they are others, and not what they are at first.
final class TargetsInSight<ID: Hashable>: Doing {
    let least: Double, tell_: ([ID]) -> Void
    private var was: [ID]?
    override var measures: Bool { true }
    override var isTold: Bool { true }
    nonisolated init(_ least: Double, _ f: @escaping ([ID]) -> Void) { (self.least, tell_) = (least, f) }
    override func began(after old: Doing?) { if let old = old as? TargetsInSight<ID> { was = old.was } }
    override func settle(_ h: Host) {
        guard let node, let s = node.firstScroll, let v = s.scroll, v.bounds.width > 0 else { return }
        let now = s.targets(least).compactMap { $0 as? ID }
        defer { was = now }
        if let was, was != now { tell_(now) }
    }
}
/// Where a scroll view was when whoever holds it somewhere last looked. It outlives him: another takes his place whenever the view is made again.
@MainActor private final class Footing {
    var at: (at: CGPoint, size: CGSize)?
    /// Where what is named was, by the same measure.
    private var spot: CGPoint?
    /// Others come and go, and what is named stays where it is seen: the scroll view goes along with it, and then to what it aligns to. In a lazy stack
    /// that counts for what is near too. What is so far that the stack has let go of it is brought to its place.
    func keeps(_ id: AnyHashable, _ anchor: UnitPoint?, in node: Node, _ s: any Scrolls, _ v: UIScrollView, _ h: Host) {
        guard let p = node.place(of: id)?.at else { spot = nil; return }
        let was = spot, now = CGPoint(x: p.minX, y: p.minY)
        spot = now
        guard let old = at, !h.scrolls.staysPut else { return }
        guard s.hasLazyTargets else { if old.size != v.contentSize, !v.isTracking, !p.intersects(v.bounds.insetBy(dx: 0.5, dy: 0.5)) { node.scrollTo(id, anchor) }; return }
        guard h.others == h.turn, let was else { return }
        let by = CGPoint(x: now.x - was.x, y: now.y - was.y), moved = abs(by.x) > 0.01 || abs(by.y) > 0.01, to = CGPoint(x: old.at.x + by.x, y: old.at.y + by.y)
        if v.isTracking { if moved { v.contentOffset = to }; return }
        // One before the first that is in sight is there still, and some that come after the last.
        func isNear(_ from: CGFloat, _ long: CGFloat, _ at: CGFloat, _ room: CGFloat) -> Bool { from + 2 * long > at + 0.01 && from < at + 2.25 * room }
        guard isNear(was.x, p.width, old.at.x, v.bounds.width), isNear(was.y, p.height, old.at.y, v.bounds.height) else { return node.scrollTo(id, anchor ?? .topLeading) }
        guard moved || v.contentSize.width < old.size.width - 0.01 || v.contentSize.height < old.size.height - 0.01 else { return }
        let i = v.adjustedContentInset, most = CGPoint(x: max(-i.left, v.contentSize.width + i.right - v.bounds.width), y: max(-i.top, v.contentSize.height + i.bottom - v.bounds.height))
        func within(_ p: CGPoint) -> CGPoint { CGPoint(x: max(-i.left, min(p.x, most.x)), y: max(-i.top, min(p.y, most.y))) }
        guard within(to) == to else { return node.scrollTo(id, anchor ?? .topLeading) }
        v.contentOffset = within(s.lands(to, to, .zero))
    }
}
/// Holds a scroll view where a binding says, by name, and the other way round.
final class ScrollTo<V: Hashable>: Doing {
    let place: Binding<V?>, anchor: UnitPoint?
    private var was: V??
    nonisolated init(_ b: Binding<V?>, _ a: UnitPoint?) { (place, anchor) = (b, a) }
    override func began(after old: Doing?) { let old = old as? ScrollTo<V>; (was, footing) = (old?.was ?? nil, old?.footing ?? footing) }
    override func settle(_ h: Host) {
        let now = reading { place.wrappedValue }
        guard let node, let s = node.firstScroll, let v = s.scroll, v.bounds.width > 0 else { return }
        if was != .some(now) {
            let began = was == nil
            was = .some(now)
            // Whoever watches the binding hears of it before it goes there.
            if let now { let (a, m) = (h.scrolls.anchor ?? anchor ?? (began && s.hasLazyTargets ? .topLeading : nil), h.motion(for: s)); if began { node.scrollTo(AnyHashable(now), a, with: m) } else { h.settled { [weak node] in node?.scrollTo(AnyHashable(now), a, with: m) } } }
            offset = nil
            h.settled { [footing, weak v] in if let v { footing.at = (v.contentOffset, v.contentSize) } }
            return
        }
        // On its way there it isn't anybody's choice.
        if v.isScrollAnimating { offset = offset.map { _ in (v.contentOffset, v.contentSize) }; return }
        if let now { footing.keeps(AnyHashable(now), anchor, in: node, s, v, h) }
        // Only a finger chooses another: where the app itself sends it, the binding keeps what it says.
        if let old = offset, v.wentByHand, old.at != v.contentOffset, old.size == v.contentSize, let found = s.target(anchor ?? .top), found == nil || found is V, found as? V != now {
            let top = found as? V
            // Somebody scrolled: the binding says what is there now.
            was = .some(top)
            place.wrappedValue = top
        }
        if offset != nil { offset = (v.contentOffset, v.contentSize) }
        if v.going == .stands, !v.isToldHeld { v.wentByHand = false }
    }
    private var footing = Footing()
    private var offset: (at: CGPoint, size: CGSize)? { get { footing.at } set { footing.at = newValue } }
}
/// Shows how far something is scrolled, for a moment.
final class Flashes<V: Equatable>: Doing {
    private let value: V, first: Bool
    private var was: V?
    nonisolated init(_ v: V, first: Bool) { (value, self.first) = (v, first) }
    override func began(after old: Doing?) { was = (old as? Flashes<V>)?.was }
    override func settle(_ h: Host) { let flash = was.map { $0 != value } ?? first; was = value; if flash { node?.firstScroll?.scroll?.flashScrollIndicators() } }
}
/// Holds a scroll view where a position says, and tells the position where a finger went.
final class ScrollAt: Doing {
    let place: Binding<ScrollPosition>, anchor: UnitPoint?
    private var was: ScrollPosition?, footing = Footing()
    private var offset: (at: CGPoint, size: CGSize)? { get { footing.at } set { footing.at = newValue } }
    nonisolated init(_ b: Binding<ScrollPosition>, _ a: UnitPoint?) { (place, anchor) = (b, a) }
    override func began(after old: Doing?) { let old = old as? ScrollAt; (was, footing) = (old?.was, old?.footing ?? footing) }
    override func settle(_ h: Host) {
        let now = reading { place.wrappedValue }
        guard let node, let s = node.firstScroll, let v = s.scroll, v.bounds.width > 0 else { return }
        func to(_ e: Edge, _ m: Animation?) { s.show(CGRect(origin: .zero, size: v.contentSize), e == .top ? .top : e == .bottom ? .bottom : e == .leading ? .leading : .trailing, with: m, along: e == .top || e == .bottom ? .vertical : .horizontal) }
        if was != now {
            let began = was == nil, (m, aim) = (h.motion(for: s), h.scrolls.anchor ?? now.anchor ?? anchor)
            if !began { h.asksLengths(in: v) }
            was = now
            func go() {
                if let id = now.name { node.scrollTo(id, aim, with: m) }
                else if let p = now.goal(from: CGPoint(x: v.contentOffset.x + v.adjustedContentInset.left, y: v.contentOffset.y + v.adjustedContentInset.top)) { s.show(CGRect(x: p.x, y: p.y, width: 0, height: 0), .topLeading, with: m) }
                else if let e = now.edge { to(e, m) }
            }
            // Whoever watches it hears of it before it goes there.
            // A list doesn't go anywhere for it.
            // One that is on its way goes on, unless it has to be elsewhere at once.
            if !now.isPositionedByUser, !(s is any Listing), m == nil || v.going != .glides { if began { go() } else { h.settled(go) } }
            offset = nil
            h.settled { [footing, weak v] in if let v { footing.at = (v.contentOffset, v.contentSize) } }
            return
        }
        if let id = now.name, !v.isScrollAnimating { footing.keeps(id, now.anchor ?? anchor, in: node, s, v, h) }
        guard let old = offset else { return }
        defer { offset = (v.contentOffset, v.contentSize); if v.going == .stands, !v.isToldHeld { v.wentByHand = false } }
        if v.isScrollAnimating { return }
        if old.size != v.contentSize {
            // What it names stays in sight as others come and go, and so does the edge it is at.
            if v.isTracking || h.scrolls.staysPut { return }
            if let e = now.edge, !v.wentByHand { to(e, nil) }
        } else if v.wentByHand, old.at != v.contentOffset {
            var next = now
            next.went(to: now.namesNone ? nil : s.target(now.anchor ?? anchor ?? .top) ?? nil)
            if next != now { was = next; place.wrappedValue = next }
        }
    }
}
/// What a view does on its way in at one end of a scroll view and out at the other.
final class Crossing: Doing {
    let leading: ScrollTransitionConfiguration, trailing: ScrollTransitionConfiguration, axis: Axis?, make: (ScrollTransitionPhase) -> any VisualEffect
    /// Where it is for one that goes by time and not with the finger: -1, 0 or 1, or on the way from one to another.
    private var part: Flow<Double>?
    nonisolated init(_ a: ScrollTransitionConfiguration, _ b: ScrollTransitionConfiguration, _ x: Axis?, _ f: @escaping (ScrollTransitionPhase) -> any VisualEffect) { (leading, trailing, axis, make) = (a, b, x, f) }
    override func began(after old: Doing?) { part = (old as? Crossing)?.part }
    override func wrap(_ b: Box, _ n: Node) -> Box { Marked("scrollTransition", [self], b, n) }
    /// How much of its way out it has gone at either end: -1 and 1 where nothing of it is in sight.
    private func gone(_ b: Box) -> (Double, ScrollTransitionConfiguration) {
        guard let room = b.scrolledRoom else { return (0, .identity) }
        let scroll = b.node?.ups().dropFirst().lazy.compactMap({ $0 as? any Scrolls }).first(where: { _ in true })
        let a = axis ?? (scroll?.axes_ == .horizontal ? .horizontal : .vertical), size = b.frame.size[a], long = room.size[a]
        // How far in it is from each end; where it is in farther than asked from both it looks like itself.
        func out(_ inside: CGFloat, _ c: ScrollTransitionConfiguration) -> Double { let d = c.from.depth(size, long); return inside >= d - 0.01 ? 0 : Double(min(1, (d - inside) / d)) }
        // What has to be in by nothing or less never comes in, at Apple's: it is beyond the end wherever it is.
        if min(leading.from.depth(size, long), trailing.from.depth(size, long)) <= 0 { return (1, trailing) }
        let first = out(size - room.origin[a], leading), last = out(room.origin[a] + long, trailing)
        return first > last ? (-first, leading) : (last, trailing)
    }
    func effect(_ b: Box) -> any VisualEffect {
        let (v, c) = gone(b), own = make(.identity)
        switch c.way {
        case .none: return own
        case .along(let curve, let lag):
            // The curve is that of the way in.
            let to = v == 0 ? 0 : (v < 0 ? -1 : 1) * (1 - curve.value(at: 1 - abs(v)))
            guard let lag else { part = nil; return to == 0 ? own : Mixed.of(own, make(to < 0 ? .topLeading : .bottomTrailing), CGFloat(abs(to))) }
            if part == nil { part = Flow(to) } else { part!.go(to: to, lag) }
            let now = part!.now()
            return now == 0 ? own : Mixed.of(own, make(now < 0 ? .topLeading : .bottomTrailing), CGFloat(abs(now)))
        case .moved(let a):
            let to = v == 0 ? 0.0 : v < 0 ? -1 : 1
            if part == nil { part = Flow(to) } else { part!.go(to: to, a) }
            let now = part!.now()
            return now == 0 ? own : Mixed.of(own, make(now < 0 ? .topLeading : .bottomTrailing), CGFloat(abs(now)))
        }
    }
}
