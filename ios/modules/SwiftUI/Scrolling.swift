// What scrolls: a scroll view of UIKit with the boxes of a tree in it.

@MainActor protocol Scrolls: Node { var scroll: UIScrollView? { get }; func show(_ r: CGRect, _ anchor: UnitPoint?) }

final class HostingScrollView: UIScrollView {
    weak var node: (any Scrolls)?
    override func layoutSubviews() { super.layoutSubviews(); node?.host?.scrolled() }
    private var top: Box? { (node?.boxes.first as? ScrollNode.ScrollBox)?.own }
    override var accessibilityElements: [Any]? { get { top?.spoken() } set {} }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled, !isHidden, alpha >= 0.01, bounds.contains(p) else { return nil }
        return top?.under(p, self, event) ?? self
    }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { for one in t { if let top { node?.host?.finger(one, self, top) } } }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { for one in t { if let top { node?.host?.finger(one, self, top) } } }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { for one in t { if let top { node?.host?.finger(one, self, top) } } }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { for one in t { if let top { node?.host?.finger(one, self, top) } } }
}
extension ScrollView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ScrollNode(Self.self, up, host, env, { ($0 as! Self).content }) { v in let v = v as! Self; return (v.axes, v.showsIndicators) } } }
extension List: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ListNode(Self.self, up, host, env, { ($0 as! Self).content }) { _ in (.vertical, true) } } }
extension Form: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ListNode(Self.self, up, host, env, { ($0 as! Self).content }) { _ in (.vertical, true) } } }
final class ListNode: ScrollNode, Listing {
    /// Rows no shorter than a finger needs, with the room of a list around what they say.
    override func content(_ all: [Box]) -> Box {
        func row(_ b: Box) -> Box {
            var own = EdgeInsets(top: 11, leading: 20, bottom: 11, trailing: 20)
            for one in sequence(first: b, next: { ($0 as? Around)?.own }) { if let m = one as? Marked, m.name == "listRowInsets", let i = m.values[0] as? EdgeInsets { own = i } }
            return Flexible(.init(most: .infinity), .init(least: 44), .leading, Padded(own, b, self), self)
        }
        var rows: [Box] = []
        for b in all { if let s = b.section { rows += s.header.map { Padded(EdgeInsets(top: 16, leading: 20, bottom: 6, trailing: 20), $0, self) } + s.rows.map(row) + s.footer.map { Padded(EdgeInsets(top: 6, leading: 20, bottom: 16, trailing: 20), $0, self) } } else { rows.append(row(b)) } }
        return LazyStack(.vertical, HorizontalAlignment.leading.id, env.told("listRowSpacing") ?? 0, rows, self)
    }
}
class ScrollNode: OneNode, Scrolls {
    private let view = HostingScrollView(frame: .zero), of: (Any) -> any View, about: (Any) -> (Axis.Set, Bool)
    private(set) var axes: Axis.Set = .vertical
    private lazy var canvas = Board(view)
    private var fresh = true, held: UnitPoint?, wants: [(role: ScrollAnchorRole?, at: UnitPoint?)] = []
    var scroll: UIScrollView? { view }
    init(_ kind: Any.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues, _ of: @escaping (Any) -> any View, _ about: @escaping (Any) -> (Axis.Set, Bool)) {
        (self.of, self.about) = (of, about)
        super.init(kind, up, host, env)
        view.node = self
        view.contentInsetAdjustmentBehavior = .never
    }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        self.env = env
        let (a, bars) = about(v)
        if a != axes { axes = a; reshaped() }
        view.isScrollEnabled = env.isScrollEnabled
        let hidden = (env.told("scrollIndicators") as ScrollIndicatorVisibility?).map { $0 == .hidden || $0 == .never } ?? !bars
        (view.showsVerticalScrollIndicator, view.showsHorizontalScrollIndicator) = (!hidden && a.contains(.vertical), !hidden && a.contains(.horizontal))
        view.clipsToBounds = !(env.told("scrollClipDisabled") ?? false)
        if let m: ScrollDismissesKeyboardMode = env.told("scrollDismissesKeyboard") { view.keyboardDismissMode = m == .immediately ? .onDrag : m == .interactively ? .interactive : .none }
        if let b: ScrollBounceBehavior = env.told("scrollBounceBehavior") { view.alwaysBounceVertical = b == .always && a.contains(.vertical) } else { view.alwaysBounceVertical = a.contains(.vertical) }
        view.isPagingEnabled = env.told("scrollTargetBehavior") as PagingScrollTargetBehavior? != nil
        wants = (env[told: "defaultScrollAnchor"] ?? []).compactMap { $0 as? [Any] }.map { ($0.count > 1 ? $0[1] as? ScrollAnchorRole : nil, $0[0] as? UnitPoint) }
        if env[told: "refreshable"] != nil { if view.refreshControl == nil { view.refreshControl = UIRefreshControl() } } else { view.refreshControl = nil }
        var inner = env
        for name in ["defaultScrollAnchor", "scrollPosition", "onScrollPhaseChange", "refreshable", "scrollTargetBehavior", "contentMargins"] where inner[told: name] != nil { inner[told: name] = nil }
        if let f = env[told: "refreshable"]?.first as? @Sendable () async -> Void { inner.refresh = RefreshAction(run: f) }
        margins = EdgeInsets()
        for one in (env[told: "contentMargins"] ?? []).compactMap({ $0 as? [Any] }) where (one[2] as? ContentMarginPlacement)?.own != 2 {
            let e = one[0] as! Edge.Set
            if let i = one[1] as? EdgeInsets { margins = i } else if let n = one[1] as? CGFloat { if e.contains(.top) { margins.top = n }; if e.contains(.leading) { margins.leading = n }; if e.contains(.bottom) { margins.bottom = n }; if e.contains(.trailing) { margins.trailing = n } }
        }
        kid = growAny(kid, of(v), inner)
    }
    private var margins = EdgeInsets()
    private func anchor(_ r: ScrollAnchorRole) -> UnitPoint? { wants.last { $0.role == r }?.at ?? wants.last { $0.role == nil }?.at }
    func content(_ all: [Box]) -> Box { all.count == 1 ? all[0] : Stack(.vertical, HorizontalAlignment.center.id, nil, all, self) }

    override func makeBoxes() -> [Box] { let b = ScrollBox(content(kid?.boxes ?? []), self); return [b] }
    final class ScrollBox: Box {
        let own: Box
        private unowned let scroll: ScrollNode
        init(_ own: Box, _ n: ScrollNode) { (self.own, scroll) = (own, n); super.init(n) }
        override var inside: [Box] { [own] }
        private func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(width: scroll.axes.contains(.horizontal) ? nil : p.width, height: scroll.axes.contains(.vertical) ? nil : p.height) }
        /// All it is offered the way it scrolls; the other way, as large as what is in it.
        override func measure(_ p: ProposedViewSize) -> CGSize {
            let m = scroll.margins, q = ProposedViewSize(width: p.width.map { max(0, $0 - m.leading - m.trailing) }, height: p.height.map { max(0, $0 - m.top - m.bottom) }), s = own.size(inner(q))
            return CGSize(width: scroll.axes.contains(.horizontal) ? p.width ?? s.width : max(s.width + m.leading + m.trailing, p.width.map { $0.isFinite && scroll.axes.contains(.vertical) ? $0 : 0 } ?? 0), height: scroll.axes.contains(.vertical) ? p.height ?? s.height : s.height + m.top + m.bottom)
        }
        override func place(_ g: Ground) { scroll.place(own, frame, g, by: self) { self.inner($0) } }
    }
    private func place(_ own: Box, _ frame: CGRect, _ g: Ground, by box: Box, _ inner: (ProposedViewSize) -> ProposedViewSize) {
        let room = bled(frame, g, axes.contains(.vertical) ? [.top, .bottom] : [.leading, .trailing])
        g.canvas.add(view, room, g)
        let under = UIEdgeInsets(top: frame.minY - room.minY + margins.top, left: frame.minX - room.minX + margins.leading, bottom: room.maxY - frame.maxY + margins.bottom, right: room.maxX - frame.maxX + margins.trailing)
        let was = (offset: view.contentOffset, inset: view.contentInset, size: view.contentSize, bounds: lastRoom), seen = CGSize(width: room.width - under.left - under.right, height: room.height - under.top - under.bottom)
        let q = inner(ProposedViewSize(seen)), s = own.size(q)
        let size = CGSize(width: max(s.width, axes.contains(.horizontal) ? 0 : seen.width), height: max(s.height, axes.contains(.vertical) ? 0 : seen.height))
        if view.contentInset != under { view.contentInset = under }
        if view.contentSize != size { view.contentSize = size }
        lastRoom = room.size
        // What is shorter than its room is at the start of it, or where the anchor says.
        let a = anchor(.alignment) ?? UnitPoint(x: axes.contains(.horizontal) && !axes.contains(.vertical) ? 0 : 0.5, y: axes.contains(.vertical) ? 0 : 0.5)
        let at = CGPoint(x: max(0, max(size.width, seen.width) - s.width) * a.x, y: max(0, max(size.height, seen.height) - s.height) * a.y)
        canvas.start()
        own.put(at, q, Ground(canvas: canvas, whole: CGRect(origin: .zero, size: CGSize(width: max(size.width, seen.width), height: max(size.height, seen.height))), safe: CGRect(origin: .zero, size: CGSize(width: max(size.width, seen.width), height: max(size.height, seen.height)))), by: box)
        canvas.settle()
        func end(_ size: CGSize, _ room: CGSize, _ i: UIEdgeInsets, _ u: UnitPoint) -> CGPoint { CGPoint(x: -i.left + max(0, size.width - (room.width - i.left - i.right)) * u.x, y: -i.top + max(0, size.height - (room.height - i.top - i.bottom)) * u.y) }
        if fresh {
            if room.width > 0, room.height > 0 { fresh = false }
            view.contentOffset = end(size, room.size, under, anchor(.initialOffset) ?? .topLeading)
        } else if was.size != size || was.inset != under || was.bounds != room.size {
            // Where it was, unless that was an end that it holds on to.
            let hold = anchor(.sizeChanges)
            if let hold, let b = was.bounds, close(was.offset, end(was.size, b, was.inset, hold)) { view.contentOffset = end(size, room.size, under, hold) }
            else {
                var to = CGPoint(x: was.offset.x + was.inset.left - under.left, y: was.offset.y + was.inset.top - under.top)
                let most = end(size, room.size, under, .bottomTrailing)
                to.x = max(-under.left, min(to.x, most.x)); to.y = max(-under.top, min(to.y, most.y))
                if to != view.contentOffset { view.contentOffset = to }
            }
        }
    }
    private var lastRoom: CGSize?
    private func close(_ a: CGPoint, _ b: CGPoint) -> Bool { abs(a.x - b.x) < 1 && abs(a.y - b.y) < 1 }
    func show(_ r: CGRect, _ anchor: UnitPoint?) {
        let i = view.contentInset, room = CGSize(width: view.bounds.width - i.left - i.right, height: view.bounds.height - i.top - i.bottom)
        var to = view.contentOffset
        if let a = anchor { to = CGPoint(x: r.minX + r.width * a.x - room.width * a.x - i.left, y: r.minY + r.height * a.y - room.height * a.y - i.top) }
        else {
            if r.minY < to.y + i.top { to.y = r.minY - i.top } else if r.maxY > to.y + i.top + room.height { to.y = min(r.minY, r.maxY - room.height) - i.top }
            if r.minX < to.x + i.left { to.x = r.minX - i.left } else if r.maxX > to.x + i.left + room.width { to.x = min(r.minX, r.maxX - room.width) - i.left }
        }
        to.x = axes.contains(.horizontal) ? max(-i.left, min(to.x, max(0, view.contentSize.width - room.width) - i.left)) : -i.left
        to.y = axes.contains(.vertical) ? max(-i.top, min(to.y, max(0, view.contentSize.height - room.height) - i.top)) : -i.top
        if to != view.contentOffset { view.contentOffset = to }
    }
    override func ended() { view.removeFromSuperview() }
}
extension Node {
    /// The first scroll view from here down.
    var firstScroll: (any Scrolls)? { if let s = self as? any Scrolls { return s }; for k in kids { if let s = k.firstScroll { return s } }; return nil }
    /// What has this name: said by `id(_:)`, or by the `ForEach` that made it.
    func named(_ id: AnyHashable) -> Node? {
        if let k = self as? any Told, k.toldName == "id", let v = k.toldValues.first as? AnyHashable, v == id { return self }
        if let e = self as? any Named, let i = e.ids.firstIndex(of: id), i < e.all.count { return e.all[i] }
        for k in kids { if let n = k.named(id) { return n } }
        return nil
    }
    func scrollTo(_ id: AnyHashable, _ anchor: UnitPoint?) {
        guard let it = named(id), let own = it.ups().dropFirst().lazy.compactMap({ $0 as? any Scrolls }).first, let v = own.scroll else { return }
        var r = CGRect.null
        for b in it.boxes { if let c = b.canvas?.view { r = r.union(c === v ? b.frame : c.convert(b.frame, to: v)) } }
        if !r.isNull { own.show(r, anchor) }
    }
}
@MainActor protocol Told: Node { var toldName: String { get }; var toldValues: [Any] { get } }

extension ScrollViewReader: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, n in v.content(ScrollViewProxy(node: WeakNode(node: n))) } } }
extension ScrollGeometry { @MainActor init(_ v: UIScrollView) { let i = v.adjustedContentInset; self.init(contentOffset: v.contentOffset, contentSize: v.contentSize, contentInsets: EdgeInsets(top: i.top, leading: i.left, bottom: i.bottom, trailing: i.right), containerSize: v.bounds.size) } }
final class ScrollWatch<T: Equatable>: Doing {
    let of: (ScrollGeometry) -> T, tell_: (T, T) -> Void
    private var was: T?
    nonisolated init(_ of: @escaping (ScrollGeometry) -> T, _ f: @escaping (T, T) -> Void) { (self.of, tell_) = (of, f) }
    override func began(after old: Doing?) { was = (old as? ScrollWatch<T>)?.was }
    override func settle(_ h: Host) {
        guard let v = node?.firstScroll?.scroll, v.bounds.width > 0 else { return }
        let now = of(ScrollGeometry(v))
        guard was != now else { return }
        let old = was ?? now
        was = now
        tell_(old, now)
    }
}
/// Holds a scroll view where a binding says, by name, and the other way round.
final class ScrollTo<V: Hashable>: Doing {
    let place: Binding<V?>, anchor: UnitPoint?
    private var was: V??
    nonisolated init(_ b: Binding<V?>, _ a: UnitPoint?) { (place, anchor) = (b, a) }
    override func began(after old: Doing?) { was = (old as? ScrollTo<V>)?.was ?? nil }
    override func settle(_ h: Host) {
        let now = reading { place.wrappedValue }
        guard was != .some(now), let node, let s = node.firstScroll, s.scroll?.bounds.width ?? 0 > 0 else { return }
        was = .some(now)
        if let now { node.scrollTo(AnyHashable(now), anchor) }
    }
}
final class ScrollAt: Doing {
    let place: Binding<ScrollPosition>, anchor: UnitPoint?
    private var was: ScrollPosition?
    nonisolated init(_ b: Binding<ScrollPosition>, _ a: UnitPoint?) { (place, anchor) = (b, a) }
    override func began(after old: Doing?) { was = (old as? ScrollAt)?.was }
    override func settle(_ h: Host) {
        let now = reading { place.wrappedValue }
        guard was != now, let node, let s = node.firstScroll, let v = s.scroll, v.bounds.width > 0 else { return }
        was = now
        if let id = now.name { node.scrollTo(id, anchor) }
        else if let p = now.point { s.show(CGRect(x: p.x, y: p.y, width: 0, height: 0), .topLeading) }
        else if let e = now.edge { s.show(CGRect(origin: .zero, size: v.contentSize), e == .top ? .top : e == .bottom ? .bottom : e == .leading ? .leading : .trailing) }
    }
}
