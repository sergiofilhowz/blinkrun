// What takes room: each box is asked what size it would be, given one, and then put in its place, as SwiftUI does it. A box
// is free to take less or more than it was offered; who asked puts it where the alignment says.

/// A view of UIKit that boxes are put in, with those of its subviews that are theirs.
@MainActor final class Board {
    private weak var own: UIView?
    var view: UIView { own ?? nowhere }
    private(set) var hosted: [UIView] = [], placed: [UIView] = []
    init(_ v: UIView) { own = v }
    func start() { placed = [] }
    /// The app has put one of these views elsewhere (a web view goes into a window of its own while it fills the screen): it is as its new place wants it.
    func isAway(_ v: UIView) -> Bool { v.superview !== view && hosted.contains { $0 === v } }
    func add(_ v: UIView, _ r: CGRect, _ g: Ground) {
        if isAway(v) { placed.append(v); return }
        if v.transform == .identity { if v.frame != r { v.frame = r } } else { v.bounds.size = r.size; v.center = CGPoint(x: r.midX, y: r.midY) }
        fade(v, g.alpha)
        // The boxes write it, where it comes among them.
        v.layer.isWrittenAbove = true
        placed.append(v)
    }
    /// How opaque a view is by itself, and what was made of it here: both count, as if there were a view around it.
    private var fades: [ObjectIdentifier: (own: CGFloat, made: CGFloat)] = [:]
    private func fade(_ v: UIView, _ k: CGFloat) {
        let id = ObjectIdentifier(v), was = fades[id]
        if k == 1, was == nil { return }
        let own = was.map { $0.made == v.alpha ? $0.own : v.alpha } ?? v.alpha
        fades[id] = k == 1 ? nil : (own, own * k)
        v.layer.shareAbove = Float(k)
        if v.alpha != own * k { v.alpha = own * k }
    }
    func settle() {
        let view = view, ours = Set(placed.map(ObjectIdentifier.init))
        if !fades.isEmpty { for id in fades.keys where !ours.contains(id) { fades[id] = nil } }
        for v in hosted where v.superview === view && !ours.contains(ObjectIdentifier(v)) { v.layer.isWrittenAbove = false; v.layer.shareAbove = 1; v.removeFromSuperview() }
        let now = view.subviews.filter { ours.contains(ObjectIdentifier($0)) }
        if now.count != placed.count || !zip(now, placed).allSatisfy({ $0 === $1 }) {
            // What was here and isn't any more was taken out by the app: it stays out until the app puts it back.
            let out = Set(hosted.filter { $0.superview !== view }.map(ObjectIdentifier.init)), here = placed.filter { !out.contains(ObjectIdentifier($0)) }
            if now.count != here.count || !zip(now, here).allSatisfy({ $0 === $1 }) { for v in here { view.addSubview(v); v.layer.isWrittenAbove = true } }
        }
        hosted = placed
        chosen?.follows()
    }
    /// The words in one of its texts that a finger has chosen.
    var chosen: ChosenText?
}
/// The view of a tree that has none any more.
@MainActor let nowhere = UIView()
/// Where a box is put: the view under it, all the room there and the part of it that nothing covers; and, when the keyboard covers
/// some of it, where that part would end without.
struct Ground {
    var canvas: Board, whole: CGRect, safe: CGRect, own: CGFloat? = nil, alpha: CGFloat = 1, hidden = false
    /// What was clear of bars before somebody said that he goes on under them
    var bare: CGRect?
    /// How high the buttons at the bottom are that what scrolls goes on under.
    var tools: CGFloat = 0
    /// Whether the screen that it is on has a field to search in at the bottom
    var isSearched = false
    /// How much of a bar at the top is gone, that what scrolls had room for.
    var slid: CGFloat = 0
    /// What the app keeps clear at the top and at the bottom for views of its own that are no bars.
    var kept: (top: CGFloat, bottom: CGFloat) = (0, 0)
    /// How much there is beyond each edge of a room that reaches the end of what is clear: what a reader says is not safe.
    func covered(_ r: CGRect, _ turned: Bool) -> EdgeInsets {
        let left = r.minX <= safe.minX + 0.01 ? max(0, r.minX - whole.minX).plain : 0, right = r.maxX >= safe.maxX - 0.01 ? max(0, whole.maxX - r.maxX).plain : 0
        return EdgeInsets(top: r.minY <= safe.minY + 0.01 ? max(0, r.minY - whole.minY).plain : 0, leading: turned ? right : left, bottom: r.maxY >= safe.maxY - 0.01 ? max(0, whole.maxY - r.maxY).plain : 0, trailing: turned ? left : right)
    }
}

@MainActor class Box {
    private(set) weak var node: Node?
    final private(set) var spot = CGRect.zero, proposal = ProposedViewSize.unspecified
    /// Where it is: in the end, or for who draws, now.
    final var frame: CGRect { if Self.isDrawn, let going { return going.now }; return spot }
    static var isDrawn = false
    static func drawn(_ f: () -> Void) { let was = isDrawn; isDrawn = true; f(); isDrawn = was }
    /// What of it is on its way.
    final var going: Going?, coming: Coming?
    final var past: Past?
    final var before: CGRect?
    /// How far a background goes on under the edges of the screen, if it ever did.
    final var beyond: Reach?
    private var turn = -1
    final var asPast: Past? { canvas == nil ? past : Past(spot, canvas, coming, going, beyond) }
    /// The view that it is around, if it is around one.
    final var core: Box { var at = self; while let a = at as? Around { at = a.own }; return at }
    /// It is in another place than before the turn: it goes there, if anything is to move it. As is said for it, whoever moved it: an offset, a padding or a place that is said around an animation goes by that too.
    /// `by`: the group around it that is in another place, which moves all in it as one. `within`: the one that is on its way.
    final func moved(_ host: Host, by: Node? = nil, within: Box? = nil) {
        guard turn == host.turn else { return }
        beyond?.moved(within == nil && before != nil, node.flatMap { host.motion(for: by ?? $0) })
        guard let was = before else {
            // What is new in a group comes where the group is now, and goes on with it.
            if going == nil, let within, let g = within.going { going = Going(spot, with: g, of: within.spot); before = spot }
            return
        }
        let now = spot
        before = now
        guard was != now, let node else { return }
        let a = host.motion(for: by ?? node)
        if going == nil { guard a != nil else { return }; going = Going(was) }
        going!.flow.go(to: now.animatableData, a)
        if !going!.flow.isMoving { going = nil }
    }
    /// Places are counted from elsewhere now: where it was is so much further on.
    final func counts(from axis: Axis, _ by: CGFloat, _ host: Host) {
        if turn == host.turn { before?.origin[axis] += by }
        if let going { going.flow = going.flow.changed { v in var r = CGRect.zero; r.animatableData = v; r.origin[axis] += by; return r.animatableData } }
    }
    final func isElsewhere(_ host: Host) -> Bool { turn == host.turn && before.map { $0 != spot } == true }
    /// Who put it, and the canvas that `frame` is of.
    final private(set) weak var over: Box?
    final private(set) weak var canvas: Board?
    private var sizes: [(p: ProposedViewSize, size: CGSize)] = []
    private var lines: [(id: any AlignmentID.Type, p: ProposedViewSize, at: CGFloat?)] = []
    final var voiced: Voiced?
    init(_ node: Node) { self.node = node }

    /// Whether one in it can't be seen or touched now.
    func hides(_ b: Box) -> Bool { false }
    /// A recognizer of UIKit's sits on it.
    final var isListened = false
    func forget() { (sizes, lines, ranked) = ([], [], nil) }
    final func size(_ p: ProposedViewSize) -> CGSize {
        if let known = sizes.first(where: { $0.p == p }) { return known.size }
        Node.asks()
        let s = measure(p)
        if sizes.count > 7 { sizes.removeFirst() }
        sizes.append((p, s))
        return s
    }
    /// The size it takes when offered this one. Nil is "as much as you like best".
    func measure(_ p: ProposedViewSize) -> CGSize { .zero }
    final func put(_ at: CGPoint, _ p: ProposedViewSize, _ g: Ground, by over: Box?) {
        let s = size(p)
        var at = at
        // Everything is laid out from the leading edge: where that is the right one, it is turned over here.
        if let over, over.turned { at.x = over.mirrored(CGRect(origin: at, size: s), g).minX }
        if let host = node?.host {
            host.count()
            if turn != host.turn {
                turn = host.turn
                if let past { self.past = nil; if past.canvas === g.canvas { (before, coming, going, beyond) = (past.at, past.coming, past.going, past.reach) } }
                else { before = canvas === g.canvas ? spot : nil; if before == nil { going = nil } }
            }
        }
        (spot, proposal, self.over, canvas) = (CGRect(origin: at, size: s), p, over, g.canvas)
        place(g)
    }
    /// Where a room in this box is, that was counted from the leading edge
    final func mirrored(_ r: CGRect, _ g: Ground) -> CGRect {
        guard turned else { return r }
        let all = canvas === g.canvas ? frame : g.whole
        return CGRect(x: all.minX + all.maxX - r.maxX, y: r.minY, width: r.width, height: r.height)
    }
    /// Puts those inside it, by its `frame`.
    func place(_ g: Ground) {}
    var inside: [Box] { [] }
    /// The same, as they are read.
    var read: [Box] { inside }
    /// A guide that something in it says for itself, when it is offered `p`.
    func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { nil }
    /// The same, remembered as the size is: every stack asks all that is in it.
    final func line(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        if let known = lines.first(where: { $0.id == id && $0.p == p }) { return known.at }
        let at = guide(id, p)
        if lines.count > 15 { lines.removeFirst() }
        lines.append((id, p, at))
        return at
    }
    /// What of the room it has before others in its stack, remembered too: one around another asks it, and that the next.
    final var priority: Double { if let ranked { return ranked }; let r = ranks; ranked = r; return r }
    private var ranked: Double?
    var ranks: Double { 0 }
    var depth: Double { 0 }
    var isSpacer: Bool { false }
    /// Whether it draws what is in it larger, turned or moved, and how.
    var turns: Bool { false }
    var turning3: CATransform3D? { nil }
    /// The same, or as its transition does that while it comes.
    final var bend: CATransform3D? { let own = turns ? turning3 : nil; guard let coming, coming.bends else { return own }; let t = CATransform3DMakeAffineTransform(coming.way(self)); return own.map { $0.then(t) } ?? t }
    final var bends: Bool { turns || coming?.bends == true }
    /// Whether that goes on.
    var isBending: Bool { false }
    /// Its frame with each edge at a whole px. That is where what is turned or made larger lies, and what it turns around is a place of it.
    final var onPixels: CGRect {
        let k = env.displayScale, r = frame
        guard k > 0, r.minX.isFinite, r.minY.isFinite, r.width.isFinite, r.height.isFinite else { return r }
        func at(_ v: CGFloat) -> CGFloat { (v * k + (v < 0 ? 0 : 1e-4)).rounded() / k }
        let x = at(r.minX), y = at(r.minY)
        return CGRect(x: x, y: y, width: at(r.maxX) - x, height: at(r.maxY) - y)
    }
    /// What is at its edges, for the distance to others.
    var rims: ViewSpacing { ViewSpacing() }
    /// The way of the stack it is in: a spacer and a divider ask for it.
    var along: Axis? { get { nil } set {} }
    func value(_ key: ObjectIdentifier) -> Any? { nil }
    /// The parts that a stack or a list sees when this is one of theirs: a section is its header, rows and footer.
    var section: SectionBox? { nil }

    final func dimensions(_ p: ProposedViewSize) -> ViewDimensions {
        let s = size(p)
        return ViewDimensions(width: s.width, height: s.height, own: { [weak self] in self?.line($0, p) })
    }
    /// Whether it is laid out from the right.
    final var turned: Bool { env.isTurned }
    final var env: EnvironmentValues { node?.env ?? EnvironmentValues() }
}

/// A box around one other.
class Around: Box {
    /// A finger's point as what is inside has it: where it would be if nothing were made larger, turned or moved here. Nothing: none is.
    func inner(_ p: CGPoint) -> CGPoint? { p }
    let own: Box
    init(_ own: Box, _ node: Node) { self.own = own; super.init(node) }
    override var inside: [Box] { [own] }
    override var ranks: Double { own.priority }
    override var depth: Double { own.depth }
    override var isSpacer: Bool { own.isSpacer }
    override var rims: ViewSpacing { own.rims }
    override var along: Axis? { get { own.along } set { own.along = newValue } }
    override func value(_ key: ObjectIdentifier) -> Any? { own.value(key) }
    override var section: SectionBox? { own.section }
    override func measure(_ p: ProposedViewSize) -> CGSize { own.size(p) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { own.line(id, p) }
    override func place(_ g: Ground) { own.put(frame.origin, proposal, g, by: self) }
}

extension ProposedViewSize {
    subscript(a: Axis) -> CGFloat? { get { a == .horizontal ? width : height } set { if a == .horizontal { width = newValue } else { height = newValue } } }
    init(_ a: Axis, _ along: CGFloat?, _ across: CGFloat?) { self = a == .horizontal ? Self(width: along, height: across) : Self(width: across, height: along) }
}
extension CGSize { subscript(a: Axis) -> CGFloat { get { a == .horizontal ? width : height } set { if a == .horizontal { width = newValue } else { height = newValue } } } }
extension CGPoint { subscript(a: Axis) -> CGFloat { get { a == .horizontal ? x : y } set { if a == .horizontal { x = newValue } else { y = newValue } } } }
extension Axis { var other: Axis { self == .horizontal ? .vertical : .horizontal } }
extension ViewDimensions {
    subscript(id: any AlignmentID.Type) -> CGFloat { own(id) ?? id.defaultValue(in: self) }
    var size: CGSize { CGSize(width: width, height: height) }
}
extension CGFloat {
    var plain: CGFloat { isFinite ? self : 0 }
    /// What is left of this length after `at`: of one without an end, all of it, wherever its middle is.
    func after(_ at: CGFloat) -> CGFloat { isFinite ? self - at : self }
}

/// Guides of several, as one: the first line's is the highest, the last line's the lowest and any other the mean.
func together(_ id: any AlignmentID.Type, _ all: [CGFloat]) -> CGFloat? {
    guard !all.isEmpty else { return nil }
    if id == VerticalAlignment.firstTextBaseline.id || id == FirstMiddle.self { return all.min() }
    if id == VerticalAlignment.lastTextBaseline.id { return all.max() }
    return all.reduce(0, +) / CGFloat(all.count)
}

/// Boxes with places that something works out: the stacks, a grid, an app's own layout.
class Arranged: Box {
    struct Spot { var at: CGPoint, p: ProposedViewSize }
    var all: [Box]
    private var known: [(p: ProposedViewSize, size: CGSize, spots: [Spot])] = []
    init(_ all: [Box], _ node: Node) { self.all = all; super.init(node) }
    override func forget() { super.forget(); known = [] }
    override var inside: [Box] { all }
    func arrange(_ p: ProposedViewSize) -> (size: CGSize, spots: [Spot]) { (.zero, []) }
    final func arranged(_ p: ProposedViewSize) -> (size: CGSize, spots: [Spot]) {
        if let k = known.first(where: { $0.p == p }) { return (k.size, k.spots) }
        Node.asks()
        let a = arrange(p)
        if known.count > 3 { known.removeFirst() }
        known.append((p, a.size, a.spots))
        return a
    }
    override func measure(_ p: ProposedViewSize) -> CGSize { arranged(p).size }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        let across = isAcross(id)
        return together(id, zip(all, arranged(p).spots).compactMap { box, spot in box.line(id, spot.p).map { $0 + (across ? spot.at.x : spot.at.y) } })
    }
    override func place(_ g: Ground) {
        let spots = arranged(proposal).spots
        let order = all.indices.sorted { (all[$0].depth, $0) < (all[$1].depth, $1) }
        for i in order where i < spots.count { all[i].put(CGPoint(x: frame.minX + spots[i].at.x, y: frame.minY + spots[i].at.y), spots[i].p, g, by: self) }
    }
}
/// Which way a guide goes. They have the same kind of name both ways, so it is remembered for those that something used.
@MainActor private var acrossGuides: Set<ObjectIdentifier> = Set([HorizontalAlignment.leading, .center, .trailing].map { ObjectIdentifier($0.id) })
@MainActor func isAcross(_ id: any AlignmentID.Type) -> Bool { acrossGuides.contains(ObjectIdentifier(id)) }
@MainActor func usesAcross(_ a: HorizontalAlignment) { acrossGuides.insert(ObjectIdentifier(a.id)) }

/// One after the other. Those that give way least are asked first; what is left is for the rest.
final class Stack: Arranged {
    let axis: Axis, guide_: any AlignmentID.Type, gap: CGFloat?
    init(_ axis: Axis, _ guide: any AlignmentID.Type, _ gap: CGFloat?, _ all: [Box], _ node: Node) {
        (self.axis, guide_, self.gap) = (axis, guide, gap)
        super.init(all, node)
        for one in all { one.along = axis }
    }
    /// One of spacers alone is given room as late as they are.
    override var ranks: Double { !all.isEmpty && all.allSatisfy { $0.priority == -.infinity } ? -.infinity : 0 }
    override var rims: ViewSpacing {
        // One of spacers alone has nothing only at the ends, where they are.
        if !all.isEmpty, all.allSatisfy(\.isSpacer) { var s = ViewSpacing(); if axis == .vertical { (s.top, s.bottom) = ([], []) } else { (s.leading, s.trailing) = ([], []) }; return s }
        return .row(axis, all.map(\.rims))
    }
    override func arrange(_ p: ProposedViewSize) -> (size: CGSize, spots: [Spot]) {
        let a = arrange(p, across: p[axis.other])
        // Who is asked how large it is across gives all of them that room, and not what each would like.
        guard p[axis.other] == nil, zip(all, a.spots).contains(where: { $0.size($1.p)[axis.other] != a.size[axis.other] }) else { return a }
        return arrange(p, across: a.size[axis.other])
    }
    private func arrange(_ p: ProposedViewSize, across: CGFloat?) -> (size: CGSize, spots: [Spot]) {
        guard !all.isEmpty else { return (.zero, []) }
        let gaps = zip(all, all.dropFirst()).map { gap ?? $0.rims.distance(to: $1.rims, along: axis) }
        var offers = [CGFloat?](repeating: nil, count: all.count)
        if let whole = p[axis] {
            var left = whole - gaps.reduce(0, +)
            let ranks = Set(all.map(\.priority)).sorted(by: >)
            for (n, r) in ranks.enumerated() {
                let mine = all.indices.filter { all[$0].priority == r }
                // The ones that come later keep at least their smallest size.
                let kept = n + 1 < ranks.count ? all.filter { $0.priority < r }.reduce(0) { $0 + $1.size(ProposedViewSize(axis, 0, across))[axis] } : 0
                left -= kept
                let gives = mine.count == 1 ? [0] : mine.map { i in all[i].size(ProposedViewSize(axis, .infinity, across))[axis] - all[i].size(ProposedViewSize(axis, 0, across))[axis] }
                for (n, k) in mine.indices.sorted(by: { (gives[$0], $0) < (gives[$1], $1) }).enumerated() {
                    let offer = whole.isInfinite ? whole : max(0, left / CGFloat(mine.count - n))
                    offers[mine[k]] = offer
                    left -= all[mine[k]].size(ProposedViewSize(axis, offer, across))[axis]
                }
                left += kept
            }
        }
        var spots: [Spot] = [], pen: CGFloat = 0, above: CGFloat = 0, below: CGFloat = 0
        for (i, box) in all.enumerated() {
            let q = ProposedViewSize(axis, offers[i], across), d = box.dimensions(q), line = d[guide_]
            above = max(above, line); below = max(below, d.size[axis.other].after(line))
            var at = CGPoint.zero
            at[axis] = pen; at[axis.other] = -line
            spots.append(Spot(at: at, p: q))
            pen += d.size[axis] + (i < gaps.count ? gaps[i] : 0)
        }
        for i in spots.indices { spots[i].at[axis.other] = (spots[i].at[axis.other] + above).plain }
        var size = CGSize.zero
        size[axis] = pen; size[axis.other] = above + below
        return (size, spots)
    }
}

/// One over the other.
final class Pile: Arranged {
    let alignment: Alignment
    init(_ a: Alignment, _ all: [Box], _ node: Node) { alignment = a; super.init(all, node) }
    override var rims: ViewSpacing { .over(all.map(\.rims)) }
    override func arrange(_ p: ProposedViewSize) -> (size: CGSize, spots: [Spot]) {
        guard !all.isEmpty else { return (.zero, []) }
        // Those of the highest priority say how large it is; the others are offered that.
        let ranks = all.map(\.priority), top = ranks.max()!, first = ranks.map { $0 == top }
        func union(_ q: ProposedViewSize, _ which: (Int) -> Bool) -> (CGFloat, CGFloat, CGFloat, CGFloat) {
            var (l, r, t, b) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0)), any = false
            for i in all.indices where which(i) { let d = all[i].dimensions(q), x = d[alignment.horizontal.id], y = d[alignment.vertical.id]; if any { l = max(l, x); r = max(r, d.width.after(x)); t = max(t, y); b = max(b, d.height.after(y)) } else { (l, r, t, b, any) = (x, d.width.after(x), y, d.height.after(y), true) } }
            return (l, r, t, b)
        }
        let (l, r, t, b) = union(p) { first[$0] }, size = CGSize(width: l + r, height: t + b)
        // All get what there is in the end: what fills its room fills that of a picture beyond the screen as well.
        let q = ProposedViewSize(size), spots = all.map { let d = $0.dimensions(q); return Spot(at: CGPoint(x: (l - d[alignment.horizontal.id]).plain, y: (t - d[alignment.vertical.id]).plain), p: q) }
        return (size, spots)
    }
}

/// An app's own layout.
final class Custom<L: Layout>: Arranged {
    let layout: L
    private var cache: L.Cache?, old = false
    init(_ l: L, _ all: [Box], _ node: Node) {
        layout = l
        super.init(all, node)
        let way = L.layoutProperties.stackOrientation ?? (l is HStackLayout ? .horizontal : l is VStackLayout ? .vertical : nil)
        for one in all { one.along = way }
    }
    /// What a layout keeps is made again when it is next asked, however much has changed until then.
    override func forget() { super.forget(); old = true }
    private func kept<T>(_ f: (LayoutSubviews, inout L.Cache) -> T) -> T {
        Node.asks()
        let subs = subviews
        var c: L.Cache
        if var had = cache { if old { layout.updateCache(&had, subviews: subs) }; c = had } else { c = layout.makeCache(subviews: subs) }
        old = false
        let out = f(subs, &c)
        cache = c
        return out
    }
    override var rims: ViewSpacing { kept { layout.spacing(subviews: $0, cache: &$1) } }
    override func measure(_ p: ProposedViewSize) -> CGSize { kept { layout.sizeThatFits(proposal: p, subviews: $0, cache: &$1) } }
    private final class Hand: Placed {
        let box: Box
        var spot: Spot?
        init(_ b: Box) { box = b }
        func size(_ p: ProposedViewSize) -> CGSize { box.size(p) }
        func dimensions(_ p: ProposedViewSize) -> ViewDimensions { box.dimensions(p) }
        func put(_ at: CGPoint, _ anchor: UnitPoint, _ p: ProposedViewSize) { let s = box.size(p); spot = Spot(at: CGPoint(x: at.x - anchor.x * s.width, y: at.y - anchor.y * s.height), p: p) }
        func value(_ k: ObjectIdentifier) -> Any? { box.value(k) }
        var priority: Double { box.priority }
        var spacing: ViewSpacing { box.rims }
        var said: ContainerValues { box.said }
    }
    private lazy var hands = all.map(Hand.init)
    private var subviews: LayoutSubviews { LayoutSubviews(all: hands.map { LayoutSubview(own: $0) }, layoutDirection: env.layoutDirection) }
    override func arrange(_ p: ProposedViewSize) -> (size: CGSize, spots: [Spot]) {
        let size = size(p)
        // One with nothing in it isn't asked to put anything anywhere.
        if all.isEmpty { return (size, []) }
        for h in hands { h.spot = nil }
        kept { layout.placeSubviews(in: CGRect(origin: .zero, size: size), proposal: p, subviews: $0, cache: &$1) }
        // What a layout doesn't put anywhere is in the middle.
        return (size, hands.map { h in h.spot ?? { let q = ProposedViewSize(size), s = h.box.size(q); return Spot(at: CGPoint(x: (size.width - s.width) / 2, y: (size.height - s.height) / 2), p: q) }() })
    }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        let r = CGRect(origin: .zero, size: size(p)), across = isAcross(id)
        return kept { subs, c in across ? layout.explicitAlignment(of: HorizontalAlignment(id), in: r, proposal: p, subviews: subs, cache: &c) : layout.explicitAlignment(of: VerticalAlignment(id), in: r, proposal: p, subviews: subs, cache: &c) } ?? super.guide(id, p)
    }
}

/// Rows of cells: `columns` of a lazy grid.
final class Cells: Arranged, Runs {
    /// How far its rows are apart: where nobody says so, as far as what is in them wants to be, like those of a `Grid`.
    let axis: Axis, tracks: [GridItem], alignment: Alignment, gap: CGFloat?
    /// Of elements without boxes: how many cells each has, in which lane the first of all is, how many of them are in a row that others begin, and the rows after that. Of the last
    /// of these, where it isn't full, where it is, and whether what comes next begins another.
    private struct Run { var each = 1, lane = 0, begun = 0, rows = Lengths(0, 0, 0), from: CGFloat = 0, head: (at: CGFloat, length: CGFloat) = (0, 0), tail: (at: CGFloat, length: CGFloat)?, isOfSections = false, ends = false }
    private typealias Plan = (p: ProposedViewSize, lanes: [(at: CGFloat, length: CGFloat, item: GridItem)], by: CGFloat, runs: [ObjectIdentifier: Run], lines: [ObjectIdentifier: (at: CGFloat, length: CGFloat)])
    private var plan: Plan?
    let pins: [PinBox]
    /// What is over or under the rows of a section: it has a row of its own, as wide as all there is.
    private let wide: Set<ObjectIdentifier>
    init(_ axis: Axis, _ tracks: [GridItem], _ a: Alignment, _ gap: CGFloat?, _ all: [Box], _ which: PinnedScrollableViews, _ node: Node) {
        (self.axis, self.tracks, alignment, self.gap) = (axis, tracks, a, gap)
        let (all, pins) = PinBox.pinned(all, which, axis, node)
        self.pins = pins
        wide = Set(all.filter { $0.core.node?.bar(under: node) != nil }.map { ObjectIdentifier($0) })
        super.init(all, node)
        for b in all { (b.core as? LateBox)?.by = self }
    }
    func isWide(_ b: Box) -> Bool { wide.contains(ObjectIdentifier(b)) }
    override func place(_ g: Ground) { super.place(g); for one in pins { one.slides() } }
    override func forget() { super.forget(); plan = nil; if node?.host?.isWaking != true { averaging?.mean.told = nil } }
    private var averaging: (any Averaging)? { node as? any Averaging }
    /// How long all rows are, and how many of them nobody has seen
    private var lengths: (whole: CGFloat, unseen: Int) = (0, 0)
    var long: CGFloat { _ = planned(proposal); return lengths.whole }
    var unseen: CGFloat { _ = planned(proposal); return CGFloat(lengths.unseen) }
    /// Whether its elements are one cell each and go on to the right or down
    func goes(_ b: LateBox) -> Bool { !(axis == .horizontal && turned) && planned(proposal).runs[ObjectIdentifier(b)].map { $0.each == 1 && !$0.isOfSections } == true }
    /// How far the rows of those without boxes are apart, and whether what comes after them begins a row
    func row(of b: LateBox) -> (gap: CGFloat, ends: Bool) { planned(proposal).runs[ObjectIdentifier(b)].map { ($0.rows.gap, $0.ends) } ?? (gap ?? 8, false) }
    /// The section that each is in: it begins a row.
    private lazy var sections: [ObjectIdentifier?] = all.map { b in b.core.node.flatMap { n in n.ups().prefix { $0 !== node }.first { $0 is any Sectioned }.map { ObjectIdentifier($0) } } }
    /// What is around those without boxes is as with those beside them that have one, in their section or else in another.
    private func rims(_ i: Int) -> ViewSpacing {
        guard all[i].core is LateBox else { return all[i].rims }
        func has(_ k: Int) -> Bool { !(all[k].core is LateBox) && !isWide(all[k]) }
        func own(_ k: Int) -> Bool { sections[k] == sections[i] }
        return (all.indices[i...].prefix(while: own).first(where: has) ?? all.indices[..<i].reversed().prefix(while: own).first(where: has) ?? all.indices.first(where: has)).map { all[$0].rims } ?? all[i].rims
    }
    /// In which lane one without boxes is, and how wide all are
    func lane(_ k: Int, of b: LateBox) -> (at: Int, all: [CGFloat]) { let p = planned(proposal), n = p.lanes.count; return (((p.runs[ObjectIdentifier(b)]?.lane ?? 0) + k) % n, p.lanes.map(\.length)) }
    private func planned(_ p: ProposedViewSize) -> Plan { if let plan, plan.p == p { return plan }; _ = lay(p); return plan! }
    /// Where the row is that a box is in, and how long
    func line(_ b: Box) -> (at: CGFloat, length: CGFloat)? { planned(proposal).lines[ObjectIdentifier(b)].map { (frame.origin[axis] + $0.at, $0.length) } }
    func spot(_ k: Int, of b: LateBox) -> CGRect {
        let plan = planned(proposal)
        guard let r = plan.runs[ObjectIdentifier(b)] else { return .null }
        let cell = k * r.each, lanes = plan.lanes, lane = lanes[(r.lane + cell) % lanes.count]
        var at = frame.origin, size = CGSize.zero
        if r.isOfSections { size = frame.size; at[axis] += r.from + r.rows.start(k); size[axis] = r.rows.length(k); return CGRect(origin: at, size: size) }
        at[axis.other] += lane.at + plan.by
        size[axis.other] = lane.length
        if cell < r.begun { at[axis] += r.head.at; size[axis] = r.head.length } else if let t = r.tail, cell >= r.begun + (r.rows.count - 1) * lanes.count { at[axis] += t.at; size[axis] = t.length } else { let n = (cell - r.begun) / lanes.count; at[axis] += r.from + r.rows.start(n); size[axis] = r.rows.length(n) }
        if axis.other == .horizontal, turned { at.x = frame.minX + frame.maxX - at.x - size.width }
        return CGRect(origin: at, size: size)
    }
    func between(_ a: CGFloat, _ z: CGFloat, of b: LateBox) -> Range<Int> {
        let plan = planned(proposal), o = frame.origin[axis]
        guard let r = plan.runs[ObjectIdentifier(b)] else { return 0..<0 }
        let some = r.rows.between(a - o - r.from, z - o - r.from), n = plan.lanes.count
        if r.isOfSections { return some }
        // Those of the row that others begin are never many.
        return (some.lowerBound == 0 ? 0 : (r.begun + some.lowerBound * n) / r.each)..<min(b.count, (r.begun + some.upperBound * n) / r.each + 1)
    }
    /// Each track's start and length, in the room there is. Where that has no end they are as in none, so that a stack asks a grid before others.
    private func lengths(_ room: CGFloat?) -> [(at: CGFloat, length: CGFloat, item: GridItem)] {
        let whole = room.flatMap { $0.isFinite ? $0 : nil } ?? tracks.reduce(0) { sum, t in switch t.size { case .fixed(let n): sum + n; case .flexible(let least, _), .adaptive(let least, _): sum + least } }
        var left = whole - tracks.dropLast().reduce(0) { $0 + ($1.spacing ?? 8) }, waiting = tracks.count
        for t in tracks { if case .fixed(let n) = t.size { left -= n; waiting -= 1 } }
        var out: [(CGFloat, CGFloat, GridItem)] = [], pen: CGFloat = 0
        for t in tracks {
            let space = t.spacing ?? 8
            switch t.size {
            case .fixed(let n): out.append((pen, n, t)); pen += n + space
            case .flexible(let least, let most):
                let n = max(least, min(most, left / CGFloat(max(1, waiting))))
                left -= n; waiting -= 1; out.append((pen, n, t)); pen += n + space
            case .adaptive(let least, let most):
                let share = max(least, left / CGFloat(max(1, waiting))), count = max(1, Int((share + space) / (least + space))), n = min(most, (share - space * CGFloat(count - 1)) / CGFloat(count))
                left -= share; waiting -= 1
                for _ in 0..<count { out.append((pen, n, t)); pen += n + space }
            }
        }
        return out
    }
    override func arrange(_ p: ProposedViewSize) -> (size: CGSize, spots: [Spot]) { lay(p) }
    private func lay(_ p: ProposedViewSize) -> (size: CGSize, spots: [Spot]) {
        let across = axis.other, lanes = lengths(p[across])
        var plan: Plan = (p, lanes, 0, [:], [:]), begins = false
        defer { self.plan = plan }
        guard !lanes.isEmpty else { return (.zero, []) }
        if let a = averaging, let w = p[across], w.isFinite, !alike(a.mean.across, w) || a.mean.count == 0 {
            a.mean = Mean(across: w, begun: true)
            // The first two rows
            let first = all.lazy.filter { !self.isWide($0) }.prefix(2 * lanes.count).prefix { !($0.core is LateBox) }.enumerated().map { ($0 / lanes.count, $1.size(ProposedViewSize(axis, nil, lanes[$0 % lanes.count].length))[axis]) }
            a.mean.add((0..<2).compactMap { n in first.filter { $0.0 == n }.map(\.1).max() })
            a.mean.one = a.mean.now
            begins = all.contains { $0.core is LateBox }
        }
        var mean = averaging?.mean
        var spots = [Spot](repeating: Spot(at: .zero, p: p), count: all.count), pen: CGFloat = 0, lane = 0, unseen = 0
        // Of the row that isn't full yet: its boxes, and how long it is at least. Those without boxes may begin in the row of others, and end in one that others go on with.
        enum Part { case cell, head, tail }
        var row: [(i: Int, lane: Int, part: Part)] = [], long: CGFloat = 0, before: ViewSpacing?
        /// The room that is left before a row with this around it
        func goOn(_ r: @autoclosure () -> ViewSpacing) { let r = gap == nil ? r() : .zero; if let before { pen += gap ?? before.distance(to: r, along: axis) }; before = r }
        func end() {
            goOn(.row(across, row.map { rims($0.i) }))
            for (i, l, part) in row {
                if part != .cell {
                    let k = ObjectIdentifier(all[i].core)
                    if part == .head { plan.runs[k]!.head = (pen, long) } else { plan.runs[k]!.tail = (pen, long); plan.runs[k]!.rows.add(plan.runs[k]!.rows.count - 1, long) }
                    continue
                }
                plan.lines[ObjectIdentifier(all[i])] = (pen, long)
                let lane = lanes[l], a = lane.item.alignment ?? alignment, q = ProposedViewSize(axis, nil, lane.length), d = all[i].dimensions(q)
                var room = CGSize.zero; room[axis] = long; room[across] = lane.length
                let of = ViewDimensions(width: room.width, height: room.height, own: { _ in nil })
                var at = CGPoint(x: of[a.horizontal.id] - d[a.horizontal.id], y: of[a.vertical.id] - d[a.vertical.id])
                at[axis] += pen; at[across] += lane.at
                spots[i] = Spot(at: at, p: q)
            }
            pen += long
            (row, long, lane) = ([], 0, 0)
        }
        let most = lanes.last!.at + lanes.last!.length, room = p[across].flatMap { $0.isFinite ? max($0, most) : nil } ?? most
        for (i, box) in all.enumerated() {
            if !row.isEmpty, isWide(box) || sections[i] != sections[i - 1] {
                if let late = all[i - 1].core as? LateBox { plan.runs[ObjectIdentifier(late)]!.ends = true }
                end()
            }
            if isWide(box) {
                goOn(box.rims)
                let q = ProposedViewSize(axis, nil, room), d = box.dimensions(q), long = d.size[axis]
                var whole = CGSize.zero; whole[axis] = long; whole[across] = room
                let a = ViewDimensions(width: whole.width, height: whole.height, own: { _ in nil })
                var at = CGPoint(x: a[alignment.horizontal.id] - d[alignment.horizontal.id], y: a[alignment.vertical.id] - d[alignment.vertical.id])
                at[axis] = pen
                spots[i] = Spot(at: at, p: q)
                plan.lines[ObjectIdentifier(box)] = (pen, long)
                pen += long
                continue
            }
            let q = ProposedViewSize(axis, nil, lanes[lane].length), one = box.core is LateBox ? mean?.one ?? box.size(q)[axis] : box.size(q)[axis]
            // Whole sections, each from a row of its own on.
            if let late = box.core as? LateBox, let own = late.own, own.contains(where: { $0.heads + $0.feet > 0 }) {
                if !row.isEmpty { end() }
                goOn(rims(i))
                let gap = gap ?? before!.distance(to: before!, along: axis)
                func lines(_ n: Parts) -> CGFloat { n.heads + n.feet + (n.rows / CGFloat(lanes.count)).rounded(.up) }
                func length(_ n: Parts) -> CGFloat { let k = lines(n); return k * (one + gap) - gap }
                var run = Run(), next = 0
                (run.isOfSections, run.from, run.rows) = (true, pen, Lengths(late.count, one, gap))
                func say(until k: Int) { while next < k { run.rows.add(next, length(own[next])); unseen += Int(lines(own[next])); next += 1 } }
                for r in late.rests where r.tally.count == 0 || r.across == room || lanes.contains(where: { $0.length == r.across }) { let k = r.at - late.from; say(until: k); run.rows.add(k, r.tally.count == 0 ? -gap : r.length); next = k + 1 }
                say(until: late.count)
                spots[i].p = q
                spots[i].at[axis] = pen
                plan.runs[ObjectIdentifier(late)] = run
                pen += run.rows.whole
                continue
            }
            guard let late = box.core as? LateBox else {
                row.append((i, lane, .cell))
                (long, lane) = (max(long, one), lane + 1)
                if lane == lanes.count { end() }
                continue
            }
            let k = ObjectIdentifier(late), each = max(1, Int(late.each(q).rounded())), cells = late.count * each, known = late.rests.filter { r in lanes.contains { $0.length == r.across } }
            var run = Run()
            (run.each, run.lane) = (each, lane)
            spots[i].p = q
            spots[i].at[axis] = pen; spots[i].at[across] = lanes[lane].at
            /// How long a row is that has these
            func least(_ r: Range<Int>) -> CGFloat {
                let some = known.filter { r.contains(($0.at - late.from) * each) }, most = some.map(\.length).max() ?? 0
                return some.count * each < r.count ? max(most, one) : most
            }
            if lane > 0 || cells < lanes.count {
                run.begun = min(cells, lanes.count - lane)
                plan.runs[k] = run
                row.append((i, lane, .head))
                (long, lane) = (max(long, least(0..<run.begun)), lane + run.begun)
                if lane < lanes.count { continue }
                end()
                run = plan.runs[k]!
            }
            let left = cells - run.begun, full = left / lanes.count, rest = left % lanes.count, around = gap == nil ? rims(i) : .zero, gap = gap ?? around.distance(to: around, along: axis)
            if full > 0 { goOn(around) }
            run.from = pen
            run.rows = Lengths(full + (rest > 0 ? 1 : 0), one, gap)
            var last = -1
            for r in known { let c = (r.at - late.from) * each - run.begun, n = c / lanes.count; if c >= 0, n > last, n < full { run.rows.add(n, r.length); last = n } }
            if full > 0 { pen += run.rows.start(full) - gap }
            unseen += run.rows.unknown
            plan.runs[k] = run
            if rest > 0 { row.append((i, 0, .tail)); (long, lane) = (least(cells - rest..<cells), rest) }
        }
        if !row.isEmpty { end() }
        var size = CGSize.zero
        lengths = (pen, unseen)
        // First of all it goes by the first two rows alone, and what is over them.
        if begins, let one = mean?.one {
            var last = -CGFloat.infinity, rows = 0, told = pen
            for b in all { if let l = plan.lines[ObjectIdentifier(b)], l.at > last + 0.01 { last = l.at; if !isWide(b) { rows += 1 }; if rows > (isWide(b) ? 0 : 2) { told += one - l.length } } }
            averaging!.mean.told = told
            mean!.told = told
        }
        size[axis] = (mean.flatMap { alike($0.across, p[across]) ? $0.told : nil } ?? lengths.whole).rounded(.up); size[across] = lanes.last.map { $0.at + $0.length } ?? 0
        // It is as wide as it may be, and its columns are in there as it says.
        if let whole = p[across], whole.isFinite, whole > size[across] {
            var all_ = size
            all_[across] = whole
            let a = ViewDimensions(width: all_.width, height: all_.height, own: { _ in nil }), b = ViewDimensions(width: size.width, height: size.height, own: { _ in nil })
            plan.by = across == .horizontal ? a[alignment.horizontal.id] - b[alignment.horizontal.id] : a[alignment.vertical.id] - b[alignment.vertical.id]
            for i in spots.indices where !isWide(all[i]) { spots[i].at[across] += plan.by }
            size = all_
        }
        return (size, spots)
    }
}

/// A `Grid`: every column as wide as its widest cell.
final class GridBox: Arranged {
    let layout: GridLayout, rows: [(cells: Range<Int>, alignment: VerticalAlignment?, whole: Bool)]
    init(_ l: GridLayout, _ rows: [(boxes: [Box], alignment: VerticalAlignment?, whole: Bool)], _ node: Node) {
        layout = l
        var at = 0
        self.rows = rows.map { r in defer { at += r.boxes.count }; return (at..<at + r.boxes.count, r.alignment, r.whole) }
        super.init(rows.flatMap(\.boxes), node)
    }
    override var rims: ViewSpacing { .row(.vertical, rows.map { .row(.horizontal, all[$0.cells].map(\.rims)) }) }
    /// What is said of a cell by the modifiers right around it: how many columns it takes, where in its room it is, and along which axes it asks for none.
    private struct Cell { let box: Box, line: Int, column: Int, span: Int, anchor: UnitPoint?, unsized: Axis.Set, across: HorizontalAlignment?, whole: Bool }
    private lazy var cells: [Cell] = rows.enumerated().flatMap { line, r -> [Cell] in
        var at = 0
        return r.cells.map { i in
            var span = 1, anchor: UnitPoint?, unsized: Axis.Set = [], across: HorizontalAlignment?
            for one in sequence(first: all[i], next: { ($0 as? Around)?.own }) {
                guard let m = one as? Marked else { continue }
                switch m.name {
                case "gridCellColumns": if span == 1, let n = m.values[0] as? Int { span = max(1, n) }
                case "gridCellAnchor": anchor = anchor ?? m.values[0] as? UnitPoint
                case "gridCellUnsizedAxes": if let x = m.values[0] as? Axis.Set { unsized.formUnion(x) }
                case "gridColumnAlignment": across = across ?? m.values[0] as? HorizontalAlignment
                default: break
                }
            }
            defer { at += span }
            return Cell(box: all[i], line: line, column: at, span: r.whole ? 1 : span, anchor: anchor, unsized: unsized, across: across, whole: r.whole)
        }
    }
    /// Cell by cell, those that give way least first: measured. Each is offered its share of what the columns and rows leave that are settled, which one is when all in it have
    /// said what they want.
    override func arrange(_ p: ProposedViewSize) -> (size: CGSize, spots: [Spot]) {
        let inner = cells.filter { !$0.whole }, count = max(1, inner.map { $0.column + $0.span }.max() ?? 1), gapX = layout.horizontalSpacing ?? 8
        let edges = rows.map { ViewSpacing.row(.horizontal, all[$0.cells].map(\.rims)) }, gapsY = zip(edges, edges.dropFirst()).map { layout.verticalSpacing ?? $0.distance(to: $1, along: .vertical) }
        // Columns under one view belong together: they are settled when all of them are.
        var group = Array(0..<count), waits = [Int](repeating: 0, count: count), rest = [Int](repeating: 0, count: rows.count)
        for c in inner where c.span > 1 { let to = group[c.column], from = Set(group[c.column..<c.column + c.span]); for i in 0..<count where from.contains(group[i]) { group[i] = to } }
        for c in cells { rest[c.line] += 1; if !c.whole { waits[group[c.column]] += 1 } }
        var wide = [CGFloat](repeating: 0, count: count), high = [CGFloat](repeating: 0, count: rows.count), up = high, down = high, whole: CGFloat = 0
        var settled = (0..<count).filter { waits[group[$0]] == 0 }
        func gaps(_ n: Int) -> CGFloat { gapX * CGFloat(n - 1) }
        func room(_ c: Cell) -> CGFloat { wide[c.column..<c.column + c.span].reduce(0, +) + gaps(c.span) }
        func offer(_ c: Cell) -> ProposedViewSize {
            var q = ProposedViewSize(width: nil, height: nil)
            if c.unsized.contains(.horizontal) { q.width = c.whole ? max(whole, wide.reduce(0, +) + gaps(count)) : room(c) } else if let all = p.width {
                if c.whole { q.width = all } else {
                    // What a settled column leaves of its share goes to the others, one after the other: a text sees the last digit of that, as an iPhone's does.
                    var share = (all - gaps(count)) / CGFloat(count), open = count
                    for i in settled { open -= 1; if open > 0 { share += (share - wide[i]) / CGFloat(open) } }
                    q.width = max(0, share) * CGFloat(c.span) + gaps(c.span)
                }
            }
            if c.unsized.contains(.vertical) { q.height = high[c.line] } else if let all = p.height {
                let left = all - gapsY.reduce(0, +) - rest.indices.reduce(0) { rest[$1] > 0 ? $0 : $0 + high[$1] }
                q.height = max(0, left / CGFloat(rest.count { $0 > 0 }))
            }
            return q
        }
        var order = Array(cells.indices), same = [CGFloat](repeating: 0, count: cells.count)
        if p.width != nil {
            let gives = cells.map { c in let least = c.box.size(.zero).width; return c.box.size(ProposedViewSize(width: .infinity, height: .infinity)).width - least }
            order.sort { (gives[$0], $0) < (gives[$1], $1) }
            same = gives
        }
        // Those that give way as much as each other are offered the same width.
        var alike: [Int: CGFloat?] = [:], last: CGFloat?
        var offers = [ProposedViewSize](repeating: .unspecified, count: cells.count), sizes = [CGSize](repeating: .zero, count: cells.count), broad: [(Cell, CGFloat)] = []
        for i in order {
            let c = cells[i]
            var q = offer(c)
            if p.width != nil, !c.unsized.contains(.horizontal), !c.whole, c.span == 1 {
                if last != same[i] { (alike, last) = ([:], same[i]) }
                if let w = alike[1] { q.width = w } else { alike[1] = q.width }
            }
            let d = c.box.dimensions(q)
            (offers[i], sizes[i]) = (q, d.size)
            if !c.unsized.contains(.horizontal), d.width.isFinite { if c.whole { whole = max(whole, d.width) } else if c.span > 1 { broad.append((c, d.width)) } else { wide[c.column] = max(wide[c.column], d.width) } }
            if !c.unsized.contains(.vertical) {
                if c.anchor != nil { high[c.line] = max(high[c.line], d.height) } else { let v = (rows[c.line].alignment ?? layout.alignment.vertical).id; up[c.line] = max(up[c.line], d[v]); down[c.line] = max(down[c.line], d.height - d[v]) }
                high[c.line] = max(high[c.line], up[c.line] + down[c.line])
            }
            rest[c.line] -= 1
            if !c.whole { let g = group[c.column]; waits[g] -= 1; if waits[g] == 0 { settled += (0..<count).filter { group[$0] == g } } }
        }
        // One that takes several columns makes them wider where they have too little for it.
        for (c, wants) in broad where wants > room(c) { let more = (wants - room(c)) / CGFloat(c.span); for i in c.column..<c.column + c.span { wide[i] += more } }
        whole = max(whole, wide.reduce(0, +) + gaps(count))
        // What a row of one view wants beyond the columns, as a line does, is for all of them alike.
        let more = (whole - wide.reduce(0, +) - gaps(count)) / CGFloat(count)
        if more > 0 { for i in 0..<count { wide[i] += more } }
        var spots: [Spot] = [], y: CGFloat = 0, left = [CGFloat](), x: CGFloat = 0
        for w in wide { left.append(x); x += w + gapX }
        let across = (0..<count).map { i in inner.first { $0.column == i && $0.across != nil }?.across ?? layout.alignment.horizontal }
        for (line, r) in rows.enumerated() {
            let v = (r.alignment ?? layout.alignment.vertical).id
            for i in r.cells {
                let c = cells[i], of = CGSize(width: c.whole ? whole : room(c), height: high[line])
                // Who doesn't fill its room as it is, is offered just that.
                let q = abs(sizes[i].width - of.width) < 0.001 && abs(sizes[i].height - of.height) < 0.001 ? offers[i] : ProposedViewSize(of), d = c.box.dimensions(q), start = c.whole ? 0 : left[c.column]
                if let a = c.anchor { spots.append(Spot(at: CGPoint(x: start + (of.width - d.width) * a.x, y: y + (of.height - d.height) * a.y), p: q)); continue }
                let h = (c.whole || c.span > 1 ? layout.alignment.horizontal : across[c.column]).id, all = ViewDimensions(width: of.width, height: 0, own: { _ in nil })
                // One that takes all the height there is has it, wherever the line of the others is.
                spots.append(Spot(at: CGPoint(x: start + all[h] - d[h], y: c.unsized.contains(.vertical) || d.height > sizes[i].height && d.height >= high[line] ? y + (high[line] - d.height) / 2 : y + up[line] - d[v]), p: q))
            }
            y += high[line] + (line < gapsY.count ? gapsY[line] : 0)
        }
        return (CGSize(width: whole, height: y), spots)
    }
}

// MARK: Around one

/// `frame(width:height:)`.
final class Fixed: Around {
    let w: CGFloat?, h: CGFloat?, alignment: Alignment
    init(_ w: CGFloat?, _ h: CGFloat?, _ a: Alignment, _ own: Box, _ n: Node) { (self.w, self.h, alignment) = (w.map { max(0, $0) }, h.map { max(0, $0) }, a); super.init(own, n) }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(width: w ?? p.width, height: h ?? p.height) }
    override var isSpacer: Bool { false }
    override var ranks: Double { own.priority == -.infinity ? 0 : own.priority }
    override var rims: ViewSpacing { own.rims.plain(h == nil ? .horizontal : .all) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = w != nil && h != nil ? .zero : own.size(inner(p)); return CGSize(width: w ?? s.width, height: h ?? s.height) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { let q = inner(p); return own.line(id, q).map { $0 + (isAcross(id) ? shift(q, size(p)).x : shift(q, size(p)).y) } }
    private func shift(_ q: ProposedViewSize, _ s: CGSize) -> CGPoint { aligned(own.dimensions(q), s, alignment) }
    override func place(_ g: Ground) { let q = inner(proposal), d = shift(q, frame.size); own.put(CGPoint(x: frame.minX + d.x, y: frame.minY + d.y), q, g, by: self) }
}
/// Where something of these dimensions goes in a room of that size.
@MainActor func aligned(_ d: ViewDimensions, _ room: CGSize, _ a: Alignment) -> CGPoint {
    let r = ViewDimensions(width: room.width, height: room.height, own: { _ in nil })
    return CGPoint(x: (r[a.horizontal.id] - d[a.horizontal.id]).plain, y: (r[a.vertical.id] - d[a.vertical.id]).plain)
}
/// `frame(minWidth:…)`.
final class Flexible: Around {
    struct Way { var least: CGFloat?, ideal: CGFloat?, most: CGFloat? }
    let x: Way, y: Way, alignment: Alignment
    init(_ x: Way, _ y: Way, _ a: Alignment, _ own: Box, _ n: Node) { (self.x, self.y, alignment) = (x, y, a); super.init(own, n) }
    override var isSpacer: Bool { false }
    override var ranks: Double { own.priority == -.infinity ? 0 : own.priority }
    override var rims: ViewSpacing { own.rims.plain(y.least == nil && y.ideal == nil && y.most == nil ? .horizontal : .all) }
    private func offer(_ p: CGFloat?, _ w: Way) -> CGFloat? { guard let v = p ?? w.ideal else { return nil }; return min(w.most ?? .infinity, max(w.least ?? 0, v)) }
    private func result(_ child: CGFloat, _ p: CGFloat?, _ w: Way) -> CGFloat {
        guard let p else { let v = w.ideal ?? child; return min(w.most ?? .infinity, max(w.least ?? 0, v)) }
        let low = w.least ?? (w.most == nil ? child : min(child, w.most!)), high = w.most ?? (w.least == nil ? child : max(child, w.least!))
        return min(max(low, high), max(low, p))
    }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(width: offer(p.width, x), height: offer(p.height, y)) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = own.size(inner(p)); return CGSize(width: result(s.width, p.width, x), height: result(s.height, p.height, y)) }
    /// What is inside is offered the room there turned out to be. Where nobody offered any, and no limit is met, that stays so.
    private func settled(_ p: ProposedViewSize) -> ProposedViewSize {
        let s = own.size(inner(p))
        func last(_ child: CGFloat, _ p: CGFloat?, _ w: Way) -> CGFloat? { let r = result(child, p, w); return p == nil && w.ideal == nil && r == child ? nil : r }
        return ProposedViewSize(width: last(s.width, p.width, x), height: last(s.height, p.height, y))
    }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { let q = settled(p), d = aligned(own.dimensions(q), size(p), alignment); return own.line(id, q).map { $0 + (isAcross(id) ? d.x : d.y) } }
    override func place(_ g: Ground) { let q = settled(proposal), d = aligned(own.dimensions(q), frame.size, alignment); own.put(CGPoint(x: frame.minX + d.x, y: frame.minY + d.y), q, g, by: self) }
}
class Padded: Around {
    final let given: EdgeInsets
    var by: EdgeInsets { given }
    init(_ by: EdgeInsets, _ own: Box, _ n: Node) { given = by; super.init(own, n) }
    override var isSpacer: Bool { false }
    override var ranks: Double { own.priority == -.infinity ? 0 : own.priority }
    override var rims: ViewSpacing { own.rims.plain([by.top == 0 ? [] : .top, by.bottom == 0 ? [] : .bottom, .horizontal]) }
    private var x: CGFloat { by.leading + by.trailing }
    private var y: CGFloat { by.top + by.bottom }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(width: p.width.map { max(0, $0 - x) }, height: p.height.map { max(0, $0 - y) }) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = own.size(inner(p)); return CGSize(width: max(0, s.width + x), height: max(0, s.height + y)) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { own.line(id, inner(p)).map { $0 + (isAcross(id) ? by.leading : by.top) } }
    override func place(_ g: Ground) { own.put(CGPoint(x: frame.minX + by.leading, y: frame.minY + by.top), inner(proposal), g, by: self) }
}
/// Another view behind or before one, which alone says the size.
final class Layered: Around {
    let other: [Box], front: Bool, alignment: Alignment, wide: Edge.Set
    /// Around a section of a list: what lies under each of its rows.
    var ofRows: [ObjectIdentifier: [Box]] = [:]
    /// Several of them are one over the other, and each is offered what all of them take together.
    init(_ other: [Box], front: Bool, _ a: Alignment, wide: Edge.Set = [], _ own: Box, _ n: Node) { (self.other, self.front, alignment, self.wide) = (other.count > 1 ? [Pile(a, other, n)] : other, front, a, wide); super.init(own, n) }
    override var inside: [Box] { front ? [own] + other : other + [own] }
    /// What lies over or under something in a stack is in that stack, too: a line in it stands or lies like the stack's own.
    override var along: Axis? { get { super.along } set { super.along = newValue; for one in other { for b in (one as? Pile)?.all ?? [one] { b.along = newValue } } } }
    override func place(_ g: Ground) {
        if front { super.place(g) }
        let room = wide.isEmpty ? frame : bled(frame, g, wide)
        let q = ProposedViewSize(room.size)
        for one in other { let d = aligned(one.dimensions(q), room.size, alignment); one.put(CGPoint(x: room.minX + d.x, y: room.minY + d.y), q, g, by: self) }
        if !front { super.place(g) }
    }
}
/// A place that touches the edge of what is safe goes on to the edge of all there is.
func bled(_ r: CGRect, _ g: Ground, _ edges: Edge.Set, _ of: SafeAreaRegions = .all) -> CGRect {
    var (l, t, right, b) = (r.minX, r.minY, r.maxX, r.maxY)
    if !of.contains(.container) { return edges.contains(.bottom) && b >= g.safe.maxY - 0.01 && g.own ?? 0 > b ? CGRect(x: l, y: t, width: right - l, height: g.own! - t) : r }
    if edges.contains(.leading), l <= g.safe.minX + 0.01, g.whole.minX < l { l = g.whole.minX }
    if edges.contains(.top), t <= g.safe.minY + 0.01, g.whole.minY < t { t = g.whole.minY }
    if edges.contains(.trailing), right >= g.safe.maxX - 0.01, g.whole.maxX > right { right = g.whole.maxX }
    if edges.contains(.bottom), b >= g.safe.maxY - 0.01, g.whole.maxY > b, g.own == nil || of.contains(.keyboard) { b = g.whole.maxY }
    return CGRect(x: l, y: t, width: right - l, height: b - t)
}
final class Bleeding: Around {
    let edges: Edge.Set, of: SafeAreaRegions, alignment: Alignment?
    init(_ e: Edge.Set, _ of: SafeAreaRegions, _ a: Alignment? = nil, _ own: Box, _ n: Node) { (edges, self.of, alignment) = (e, of, a); super.init(own, n) }
    override func place(_ g: Ground) {
        // The edges that it touches go on, and it is offered that much more.
        let room = bled(frame, g, edges, of), q = ProposedViewSize(width: proposal.width.map { $0 + room.width - frame.width }, height: proposal.height.map { $0 + room.height - frame.height })
        var g = g
        if g.bare == nil, of.contains(.container) { g.bare = g.safe }
        // Who doesn't mind the keyboard isn't told of it either.
        if edges.contains(.bottom), of.contains(.keyboard), let end = g.own, let b = g.bare { g.bare!.size.height = max(b.height, end - b.minY) }
        g.safe = bled(g.safe, g, edges, of)
        if edges.contains(.bottom), of.contains(.keyboard) { g.own = nil }
        // It begins where its room does, or ends there if only the far edge is one that it goes under. Nobody puts it in the middle.
        let d = own.dimensions(q)
        if let alignment { let at = aligned(d, room.size, alignment); return own.put(CGPoint(x: room.minX + at.x, y: room.minY + at.y), q, g, by: self) }
        func at(_ first: Edge.Set, _ last: Edge.Set, _ low: CGFloat, _ high: CGFloat, _ size: CGFloat) -> CGFloat { edges.contains(last) && !edges.contains(first) ? high - size : low }
        own.put(CGPoint(x: at(.leading, .trailing, room.minX, room.maxX, d.width), y: at(.top, .bottom, room.minY, room.maxY, d.height)), q, g, by: self)
    }
}
/// Another view along an edge, that what is inside goes under.
final class Inset: Around {
    let bar: [Box], edge: Edge, alignment: Alignment, gap: CGFloat
    /// What scrolls under it is seen as under a bar.
    let isBar: Bool
    init(_ bar: [Box], _ e: Edge, _ a: Alignment, _ gap: CGFloat?, _ own: Box, _ n: Node, isBar: Bool = false) { (self.bar, edge, alignment, self.gap, self.isBar) = (bar, e, a, gap ?? 8, isBar && !bar.isEmpty); super.init(own, n) }
    override var inside: [Box] { [own] + bar }
    /// A bar at the top is read before what is under it.
    override var read: [Box] { isBar && (edge == .top || edge == .leading) ? bar + [own] : inside }
    private var axis: Axis { edge == .top || edge == .bottom ? .vertical : .horizontal }
    /// It is as wide as the wider of the two.
    private func wide(_ p: ProposedViewSize) -> CGFloat { bar.map { $0.size(ProposedViewSize(axis, nil, p[axis.other]))[axis.other] }.max() ?? 0 }
    private func thick(_ p: ProposedViewSize) -> CGFloat { bar.isEmpty ? 0 : (bar.map { $0.size(ProposedViewSize(axis, nil, p[axis.other]))[axis] }.max() ?? 0) + gap }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize { var q = p; q[axis] = p[axis].map { max(0, $0 - thick(p)) }; return q }
    override func measure(_ p: ProposedViewSize) -> CGSize { var s = own.size(inner(p)); s[axis] += thick(p); s[axis.other] = max(s[axis.other], wide(p)); return s }
    override func place(_ g: Ground) {
        let t = thick(proposal)
        var g2 = g, at = frame.origin
        // What doesn't reach the edge of what is safe ends where it ends.
        if edge == .bottom, frame.maxY < g.safe.maxY - 0.01 { g2.whole.size.height = frame.maxY - g.whole.minY }
        if edge == .trailing, frame.maxX < g.safe.maxX - 0.01 { g2.whole.size.width = frame.maxX - g.whole.minX }
        if edge == .top, frame.minY > g.safe.minY + 0.01 { g2.whole = CGRect(x: g.whole.minX, y: frame.minY, width: g.whole.width, height: g.whole.maxY - frame.minY) }
        if edge == .leading, frame.minX > g.safe.minX + 0.01 { g2.whole = CGRect(x: frame.minX, y: g.whole.minY, width: g.whole.maxX - frame.minX, height: g.whole.height) }
        switch edge {
        case .top: at.y += t; g2.safe = CGRect(x: g.safe.minX, y: max(g.safe.minY, frame.minY) + t, width: g.safe.width, height: g.safe.maxY - max(g.safe.minY, frame.minY) - t)
        case .bottom: g2.safe.size.height = min(g.safe.maxY, frame.maxY) - t - g.safe.minY; g2.own = nil
        case .leading: at.x += t; g2.safe = CGRect(x: max(g.safe.minX, frame.minX) + t, y: g.safe.minY, width: g.safe.maxX - max(g.safe.minX, frame.minX) - t, height: g.safe.height)
        case .trailing: g2.safe.size.width = min(g.safe.maxX, frame.maxX) - t - g.safe.minX
        }
        if edge == .top { g2.kept.top = isBar ? 0 : g.kept.top + t } else if edge == .bottom { g2.kept.bottom = isBar ? 0 : g.kept.bottom + t }
        let d = own.dimensions(inner(proposal))
        if d.size[axis.other] < frame.size[axis.other] { at[axis.other] += aligned(d, frame.size, alignment)[axis.other] }
        own.put(at, inner(proposal), g2, by: self)
        for one in bar {
            let q = ProposedViewSize(axis, nil, frame.size[axis.other]), d = one.dimensions(q), a = aligned(d, frame.size, alignment)
            var spot = CGPoint(x: frame.minX + a.x, y: frame.minY + a.y)
            spot[axis] = edge == .top || edge == .leading ? frame.origin[axis] : frame.origin[axis] + frame.size[axis] - d.size[axis]
            one.put(spot, q, g, by: self)
        }
    }
}
/// `safeAreaPadding`: only what is safe gets smaller.
final class SafePadded: Around {
    let by: EdgeInsets
    init(_ by: EdgeInsets, _ own: Box, _ n: Node) { self.by = by; super.init(own, n) }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(width: p.width.map { max(0, $0 - by.leading - by.trailing) }, height: p.height.map { max(0, $0 - by.top - by.bottom) }) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = own.size(inner(p)); return CGSize(width: s.width + by.leading + by.trailing, height: s.height + by.top + by.bottom) }
    override func place(_ g: Ground) {
        var g = g
        g.safe = CGRect(x: frame.minX + by.leading, y: frame.minY + by.top, width: frame.width - by.leading - by.trailing, height: frame.height - by.top - by.bottom)
        g.whole = g.whole.union(frame)
        own.put(g.safe.origin, inner(proposal), g, by: self)
    }
}
final class FixedSize: Around {
    let x: Bool, y: Bool
    init(_ x: Bool, _ y: Bool, _ own: Box, _ n: Node) { (self.x, self.y) = (x, y); super.init(own, n) }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(width: x ? nil : p.width, height: y ? nil : p.height) }
    override func measure(_ p: ProposedViewSize) -> CGSize { own.size(inner(p)) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { own.line(id, inner(p)) }
    override func place(_ g: Ground) { own.put(frame.origin, inner(proposal), g, by: self) }
}
final class Aspect: Around {
    let ratio: CGFloat?, fill: Bool
    init(_ r: CGFloat?, fill: Bool, _ own: Box, _ n: Node) { (ratio, self.fill) = (r, fill); super.init(own, n) }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize {
        let r = ratio ?? { let s = own.size(.unspecified); return s.height > 0 ? s.width / s.height : 1 }()
        switch (p.width, p.height) {
        case (nil, nil): return p
        case (let w?, nil): return ProposedViewSize(width: w, height: w / r)
        case (nil, let h?): return ProposedViewSize(width: h * r, height: h)
        case (let w?, let h?): return fit(CGSize(width: w, height: h), r)
        }
    }
    private func fit(_ s: CGSize, _ r: CGFloat) -> ProposedViewSize {
        if s.width.isInfinite && s.height.isInfinite { return ProposedViewSize(s) }
        return (s.width / r <= s.height) != fill ? ProposedViewSize(width: s.width, height: s.width / r) : ProposedViewSize(width: s.height * r, height: s.height)
    }
    override func measure(_ p: ProposedViewSize) -> CGSize { own.size(inner(p)) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { own.line(id, inner(p)) }
    override func place(_ g: Ground) { own.put(frame.origin, inner(proposal), g, by: self) }
}
/// Seen somewhere else than where its room is.
final class Moved: Around {
    let by: CGSize
    init(_ by: CGSize, _ own: Box, _ n: Node) { self.by = by; super.init(own, n) }
    override func place(_ g: Ground) { own.put(CGPoint(x: frame.minX + by.width, y: frame.minY + by.height), proposal, g, by: self) }
}
final class Centred: Around {
    let at: CGPoint
    init(_ at: CGPoint, _ own: Box, _ n: Node) { self.at = at; super.init(own, n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = own.size(p); return CGSize(width: p.width ?? s.width, height: p.height ?? s.height) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { nil }
    override func place(_ g: Ground) { let s = own.size(proposal); own.put(CGPoint(x: frame.minX + at.x - s.width / 2, y: frame.minY + at.y - s.height / 2), proposal, g, by: self) }
}
/// The same place and size, with something more said of it.
final class Said: Around {
    /// The name of a control and the control beside it keep others as far away as the control by itself does.
    var isOfControl = false
    /// Who wants to know what of the screen is clear where it is put.
    var hears: ((Ground) -> Void)?
    override func place(_ g: Ground) { hears?(g); super.place(g) }
    override var rims: ViewSpacing { isOfControl ? ViewSpacing() : own.rims }
    var rank: Double?, over_: Double?, values: [ObjectIdentifier: Any] = [:], guides: [(id: any AlignmentID.Type, of: (ViewDimensions) -> CGFloat)] = []
    override var ranks: Double { rank ?? own.priority }
    override var depth: Double { over_ ?? own.depth }
    override func value(_ key: ObjectIdentifier) -> Any? { values[key] ?? own.value(key) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        if let g = guides.first(where: { $0.id == id }) { let s = own.size(p); return g.of(ViewDimensions(width: s.width, height: s.height, own: { [own] in own.line($0, p) })) }
        return own.line(id, p)
    }
}
/// The first of several that fits.
final class Fitting: Box {
    let all: [Box], axes: Axis.Set
    init(_ all: [Box], _ axes: Axis.Set, _ n: Node) { (self.all, self.axes) = (all, axes); super.init(n) }
    private func pick(_ p: ProposedViewSize) -> Box? {
        // Only along the axes that it has to fit in it may be as large as it wants.
        let free = ProposedViewSize(width: axes.contains(.horizontal) ? nil : p.width, height: axes.contains(.vertical) ? nil : p.height)
        return all.first { b in let s = b.size(free); return (!axes.contains(.horizontal) || s.width <= (p.width ?? .infinity) + 0.01) && (!axes.contains(.vertical) || s.height <= (p.height ?? .infinity) + 0.01) } ?? all.last
    }
    private(set) weak var shown: Box?
    /// It is as far from others as its first wants to be, whichever of them is shown: measured.
    override var rims: ViewSpacing { all.first?.rims ?? .zero }
    override var inside: [Box] { shown.map { [$0] } ?? [] }
    override func measure(_ p: ProposedViewSize) -> CGSize { pick(p)?.size(p) ?? .zero }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { pick(p)?.line(id, p) }
    override func place(_ g: Ground) { shown = pick(proposal); shown?.put(frame.origin, proposal, g, by: self) }
}

// MARK: With nothing inside

final class SpacerBox: Box {
    let least: CGFloat
    private var way: Axis?
    init(_ l: CGFloat?, _ n: Node) { least = l ?? 8; super.init(n) }
    override var isSpacer: Bool { true }
    /// The last one to be given room, if nobody says otherwise
    override var ranks: Double { -.infinity }
    override var rims: ViewSpacing { .zero }
    override var along: Axis? { get { way } set { way = newValue } }
    override func measure(_ p: ProposedViewSize) -> CGSize {
        func long(_ v: CGFloat?) -> CGFloat { max(least, v ?? least) }
        return CGSize(width: way == .vertical ? 0 : long(p.width), height: way == .horizontal ? 0 : long(p.height))
    }
}
final class LineBox: Box {
    private var way: Axis?
    override var along: Axis? { get { way } set { way = newValue } }
    override func measure(_ p: ProposedViewSize) -> CGSize { let thin = 1 / env.displayScale; return way == .horizontal ? CGSize(width: thin, height: p.height ?? 10) : CGSize(width: p.width ?? 10, height: thin) }
}
/// As large as it is let: a colour, a shape.
final class Filling: Box {
    let of: (ProposedViewSize) -> CGSize
    /// What a shape covers of its room, or its line does. Nothing: all of it.
    let outline: ((CGRect, CGPoint) -> Bool)?
    init(_ n: Node, outline: ((CGRect, CGPoint) -> Bool)? = nil, _ of: @escaping (ProposedViewSize) -> CGSize = { $0.replacingUnspecifiedDimensions() }) { (self.of, self.outline) = (of, outline); super.init(n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { of(p) }
    func covers(_ p: CGPoint) -> Bool { outline?(frame, p) ?? frame.contains(p) }
}
/// The parts of a `Section`.
final class SectionBox: Box {
    let header: [Box], content: [Box], actions: [Box], footer: [Box]
    var rows: [Box] { actions.isEmpty ? content : content + actions }
    init(_ h: [Box], _ r: [Box], _ a: [Box], _ f: [Box], _ n: Node) { (header, content, actions, footer) = (h, r, a, f); super.init(n) }
    override var section: SectionBox? { self }
}
