import UIKit

// Lazy stacks, grids and lists: only the elements near what shows have boxes. One that hasn't shown yet is taken to be as long as
// those that have are, on average, and it gets its view when it comes into sight. One that is far from there again keeps its view
// and how long it was, and nothing else is asked of it. All that are beside each other without boxes are one, however many: what a
// step costs goes with what shows, and not with how many there are or were.

@MainActor protocol Lazy: Node {
    /// The box that the elements are in.
    var lazyBox: Box? { get }
    var lazyAxis: Axis { get }
    /// Those under it that may have elements without boxes, as of the last change of the tree.
    var sleepers: (at: Int, all: [any Sleeper])? { get set }
    var looked: Looked? { get set }
}
/// A lazy stack or grid, which takes what it hasn't seen yet to be as long as what it has seen.
@MainActor protocol Averaging: Lazy { var mean: Mean { get set }; /* for another room across */ var aside: (mean: Mean, turn: Int)? { get set }; /* of a grid */ var tracks: [GridItem]? { get } }
extension Averaging {
    /// Whether nothing is known yet for such a room across. Who asks how small all may be, and then gives it its room, does so in every round: what was
    /// known for that room is still so.
    func startsOver(across: CGFloat) -> Bool {
        if alike(mean.across, across) { return mean.count == 0 }
        let turn = host?.turn ?? 0, other = aside
        aside = (mean, turn)
        guard let other, other.turn == turn, alike(other.mean.across, across) else { return true }
        mean = other.mean
        return mean.count == 0
    }
    /// How long all was said to be doesn't count any more.
    func unsaid() { mean.told = nil; aside?.mean.told = nil }
}
/// How long the things in a lazy stack are on average, or the rows of a grid. As on a phone each counts again with every step for which it is in its
/// place: the first two at the beginning, and then, each time it scrolled, all from the first one that was there before to the last one that is there
/// now. How long the whole is isn't told anew with each of them, but only once there are new ones and it is another tenth, when the last one is there,
/// or when a view around it is made anew: then by what was known before.
struct Mean {
    private(set) var sum: CGFloat = 0, count: CGFloat = 0
    init() {}
    init(across: CGFloat, begun: Bool) { (self.across, self.begun) = (across, begun) }
    /// What those that nobody has seen are taken for, and how long the whole was said to be: for a room across
    var one: CGFloat?, told: CGFloat?, across: CGFloat?
    /// How much further on than those before it say what is in sight stands, and with it all others
    var slid: CGFloat = 0
    /// The part that was in sight when it last counted
    var seen: (from: CGFloat, to: CGFloat)? { didSet { far = max(far, seen?.to ?? 0) } }
    private(set) var far: CGFloat = 0
    /// How long all in the scroll view was then
    var long: CGFloat = 0
    /// A view around it was made anew; some came that weren't there before; the first ones were taken.
    var asks = false, grew = false, begun = false
    var now: CGFloat? { count > 0 ? sum / count : nil }
    mutating func add(_ all: [CGFloat], _ times: CGFloat = 1) { sum += times * all.reduce(0, +); count += times * CGFloat(all.count) }
}
/// As wide, though one of them was added up of columns and isn't quite 402.
func alike(_ a: CGFloat?, _ b: CGFloat?) -> Bool { if let a, let b { return a == b || abs(a - b) < 0.001 }; return a == nil && b == nil }
/// What was in sight of a lazy container when it last looked and in the turn before, whose rows haven't all heard yet that they don't show any more.
struct Looked {
    var turn: Int, seen: CGRect, before: CGRect
    /// The first thing there, and where it begins: it is to stay there while others get their view.
    var first = WeakNode(node: nil), at: CGFloat = 0
    /// The turn in which others came or went before it: it stays until that is over, as what the others are taken for may change.
    var along = -1
    /// All that was there before, and where, which of all the elements those were, and how far all had been scrolled
    var there: [(node: WeakNode, at: CGFloat)] = [], places = 0..<0, scrolled: CGFloat = 0
    /// And how long all was.
    var long: CGFloat = 0
    /// Which elements are in sight as long as it isn't scrolled, as many as there is room for: what comes there is made before anybody is told
    var due = 0..<0
}
/// A node that has elements without boxes.
@MainActor protocol Sleeper: Named {
    var sleeping: [LateBox] { get }
    func wake(_ i: [Int])
    /// How many elements it has
    var count: Int { get }
    /// Gives a view to those of these that have none.
    func begins(_ all: Range<Int>)
    /// From this one on, as long as it's asked for more: each time for what has just got its view
    func wake(from i: Int, while more: (Node) -> Bool)
    /// These, the first and the last of those with boxes, have none from now on.
    func rest(_ all: [Resting])
    func guess(_ p: ProposedViewSize) -> Guess
    /// Whether what is in those without a node is told by their value
    var isOpen: Bool { get }
    var rested: [Resting] { get }
}
/// What an element without boxes is taken for: how large each of its boxes is, and how many it has.
struct Guess {
    let box: CGSize, parts: Parts
    var each: CGFloat { parts.all }
}
/// How many views something is beside each other, and which of them are over and under the rows of a section
struct Parts {
    var rows: CGFloat = 0, heads: CGFloat = 0, feet: CGFloat = 0
    var all: CGFloat { rows + heads + feet }
    mutating func add(_ o: Parts, _ k: CGFloat = 1) { rows += k * o.rows; heads += k * o.heads; feet += k * o.feet }
}
/// A view that is several. How many, and what their names are, its value says: what is far from the screen needs no node for that.
@MainActor protocol Many {
    /// Whether it may be another number of them each time
    static var varies: Bool { get }
    var parts: Parts { get }
    /// Whether one of them has this name: by the `ForEach` that makes it or, if that counts, by `id(_:)`
    func has(_ id: AnyHashable, said: Bool) -> Bool
    /// Whether all of them are told by that: a view of an app that stands for several shows them only in its body.
    static var isOpen: Bool { get }
}
/// What it is without what is said of it
@MainActor private func bare(_ t: Any.Type) -> Any.Type { var t = t; while let m = t as? any Modified.Type { t = m.inner }; return t }
@MainActor func varies(_ t: Any.Type) -> Bool { (bare(t) as? any Many.Type)?.varies ?? false }
@MainActor func isOpen(_ t: Any.Type) -> Bool { let t = bare(t); return (t as? any Many.Type)?.isOpen ?? (t is any Basic.Type) }
@MainActor func parts(_ v: any View) -> Parts {
    var v = v
    while let one = v as? any Modified { v = one.content }
    return (v as? any Many)?.parts ?? Parts(rows: v is EmptyView ? 0 : 1)
}
@MainActor func has(_ v: any View, _ id: AnyHashable, said: Bool) -> Bool {
    var v = v
    while let one = v as? any Modified { if said, one.name == "id", one.values.first as? AnyHashable == (id.base as? Untyped)?.id ?? id { return true }; v = one.content }
    return (v as? any Many)?.has(id, said: said) ?? false
}
extension ForEach: Many where Content: View {
    static var varies: Bool { !(Data.self is any FromViews.Type) }
    /// What isn't one of these is a row.
    static var isOpen: Bool { !(bare(Content.self) is any Many.Type) || SwiftUI.isOpen(Content.self) }
    var parts: Parts {
        if SwiftUI.varies(Content.self) { return data.reduce(into: Parts()) { $0.add(SwiftUI.parts(content($1))) } }
        let one = bare(Content.self)
        guard one is any Many.Type, let first = data.first else { return Parts(rows: one == EmptyView.self ? 0 : CGFloat(data.count)) }
        var all = Parts()
        all.add(SwiftUI.parts(content(first)), CGFloat(data.count))
        return all
    }
    func has(_ name: AnyHashable, said: Bool) -> Bool {
        let inner = said && Content.self is any Modified.Type || Content.self is any Many.Type
        return data.contains { !unnamed && AnyHashable(id($0)) == name || inner && SwiftUI.has(content($0), name, said: said) }
    }
}
extension Section: Many where Parent: View, Content: View, Footer: View {
    static var varies: Bool { true }
    static var isOpen: Bool { SwiftUI.isOpen(Content.self) }
    var parts: Parts { Parts(rows: open?.wrappedValue == false ? 0 : SwiftUI.parts(content).all, heads: min(1, SwiftUI.parts(header).all), feet: min(1, SwiftUI.parts(footer).all)) }
    func has(_ id: AnyHashable, said: Bool) -> Bool { SwiftUI.has(header, id, said: true) || SwiftUI.has(content, id, said: said) || SwiftUI.has(footer, id, said: true) }
}
extension TupleView: Many {
    static var varies: Bool { _Shape.of(T.self).fields.contains { SwiftUI.varies($0.type) } }
    static var isOpen: Bool { _Shape.of(T.self).fields.allSatisfy { SwiftUI.isOpen($0.type) } }
    var parts: Parts { all.reduce(into: Parts()) { $0.add(SwiftUI.parts($1)) } }
    func has(_ id: AnyHashable, said: Bool) -> Bool { all.contains { SwiftUI.has($0, id, said: said) } }
}
extension Group: Many where Content: View {
    static var varies: Bool { SwiftUI.varies(Content.self) }
    static var isOpen: Bool { SwiftUI.isOpen(Content.self) }
    var parts: Parts { SwiftUI.parts(content) }
    func has(_ id: AnyHashable, said: Bool) -> Bool { SwiftUI.has(content, id, said: said) }
}
/// Whether one is there at all isn't asked of each: that would be as many views as there are elements.
extension Optional: Many where Wrapped: View {
    static var varies: Bool { SwiftUI.varies(Wrapped.self) }
    static var isOpen: Bool { SwiftUI.isOpen(Wrapped.self) }
    var parts: Parts { map { SwiftUI.parts($0) } ?? Parts() }
    func has(_ id: AnyHashable, said: Bool) -> Bool { map { SwiftUI.has($0, id, said: said) } ?? false }
}
extension _ConditionalContent: Many where A: View, B: View {
    private var one: any View { switch storage { case .trueContent(let a): a; case .falseContent(let b): b } }
    static var varies: Bool { SwiftUI.varies(A.self) || SwiftUI.varies(B.self) }
    static var isOpen: Bool { SwiftUI.isOpen(A.self) && SwiftUI.isOpen(B.self) }
    var parts: Parts { SwiftUI.parts(one) }
    func has(_ id: AnyHashable, said: Bool) -> Bool { SwiftUI.has(one, id, said: said) }
}
/// An element that was in sight and is far from it now.
struct Resting {
    /// Which it is, and its view
    var at: Int, node: Node
    /// How long it was in all, in what room across, and its boxes there
    let length: CGFloat, across: CGFloat?, tally: Tally
    /// What made it may say something else by now.
    var old = false
}
/// What the boxes of some elements are together
struct Tally {
    var sum = CGSize.zero, widest = CGSize.zero, parts = Parts()
    var count: CGFloat { parts.all }
    @MainActor mutating func add(_ b: Box, _ p: ProposedViewSize, _ one: Parts = Parts(rows: 1)) {
        if let s = b.section {
            for h in s.header { add(h, p, Parts(heads: 1)) }
            for r in s.rows { add(r, p) }
            for f in s.footer { add(f, p, Parts(feet: 1)) }
            return
        }
        let late = b.core as? LateBox, s = b.size(p)
        add(Tally(sum: s, widest: s, parts: one), late.map { CGFloat($0.count) * $0.each(p) } ?? 1)
    }
    mutating func add(_ t: Tally, _ k: CGFloat = 1) {
        sum.width += k * t.sum.width; sum.height += k * t.sum.height; parts.add(t.parts, k)
        widest = CGSize(width: max(widest.width, t.widest.width), height: max(widest.height, t.widest.height))
    }
}
/// Lengths one after the other, some of them known and the others all alike.
struct Lengths {
    let count: Int, one: CGFloat, gap: CGFloat
    /// The known ones by their place, each with how long all known ones before it are together
    private var known: [(at: Int, length: CGFloat, before: CGFloat)] = []
    init(_ count: Int, _ one: CGFloat, _ gap: CGFloat) { (self.count, self.one, self.gap) = (count, one, gap) }
    mutating func add(_ at: Int, _ length: CGFloat) { known.append((at, length, known.last.map { $0.before + $0.length } ?? 0)) }
    /// How many of the known ones are before this one
    private func before(_ k: Int) -> Int {
        var a = 0, z = known.count
        while a < z { let m = (a + z) / 2; if known[m].at < k { a = m + 1 } else { z = m } }
        return a
    }
    func length(_ k: Int) -> CGFloat { let n = before(k); return n < known.count && known[n].at == k ? known[n].length : one }
    func start(_ k: Int) -> CGFloat {
        let n = before(k)
        return n == 0 ? CGFloat(k) * (one + gap) : known[n - 1].before + known[n - 1].length + CGFloat(n) * gap + CGFloat(k - n) * (one + gap)
    }
    var unknown: Int { count - known.count }
    var whole: CGFloat { count == 0 ? 0 : start(count - 1) + length(count - 1) }
    /// Those that may be between two places
    func between(_ a: CGFloat, _ z: CGFloat) -> Range<Int> {
        // The last one that starts at a place or before it
        func last(_ y: CGFloat) -> Int { var a = 0, z = count; while z - a > 1 { let m = (a + z) / 2; if start(m) <= y { a = m } else { z = m } }; return a }
        return count == 0 ? 0..<0 : max(0, last(a) - 1)..<min(count, last(z) + 2)
    }
}
/// Elements without boxes, one after the other. Its size is that of one of their boxes; who puts them knows how many there are.
final class LateBox: Box {
    let from: Int, count: Int, rests: ArraySlice<Resting>
    /// What each is that says so itself
    let own: [Parts]?
    weak var by: (any Runs)?
    init(_ from: Int, _ count: Int, _ rests: ArraySlice<Resting>, _ own: [Parts]?, _ n: Node) { (self.from, self.count, self.rests, self.own) = (from, count, rests, own); super.init(n) }
    func guess(_ p: ProposedViewSize) -> Guess { (node as? any Sleeper)?.guess(p) ?? Guess(box: .zero, parts: Parts(rows: 1)) }
    /// Whether they are sections of a list
    var isOfSections: Bool { (node as? any Sleeper)?.all.contains { $0.boxes.contains { $0.section != nil } } ?? false }
    /// How many boxes each has, as far as anybody knows
    func each(_ p: ProposedViewSize) -> CGFloat { guess(p).each }
    override func measure(_ p: ProposedViewSize) -> CGSize { guess(p).box }
}
/// What puts the elements that have no boxes.
@MainActor protocol Runs: AnyObject {
    /// Where one is, with all that is around it: in a list its row.
    func spot(_ k: Int, of b: LateBox) -> CGRect
    /// Those that may show between two places
    func between(_ a: CGFloat, _ z: CGFloat, of b: LateBox) -> Range<Int>
}
/// Those of a stack or a list, each like the first of them with all that is around it.
final class RunBox: Box, Runs {
    let first: Box, late: LateBox, axis: Axis, gap: CGFloat
    /// How long one is that has never shown, where that doesn't go by those that have
    let long: ((Parts) -> CGFloat)?
    private var lengths: (p: ProposedViewSize, all: Lengths, unseen: CGFloat, one: CGFloat)?
    init(_ first: Box, _ late: LateBox, _ axis: Axis, _ gap: CGFloat, _ n: Node, long: ((Parts) -> CGFloat)? = nil) { (self.first, self.late, self.axis, self.gap, self.long) = (first, late, axis, gap, long); super.init(n); late.by = self }
    override var inside: [Box] { [first] }
    override var rims: ViewSpacing { first.rims }
    override var along: Axis? { get { first.along } set { first.along = newValue } }
    override func forget() { super.forget(); lengths = nil }
    private func lengths(_ p: ProposedViewSize) -> Lengths {
        if let l = lengths, l.p == p { return l.all }
        let box = (node as? any Averaging)?.mean.one ?? (long == nil ? first.size(p)[axis] : 0)
        func length(_ n: Parts) -> CGFloat { long?(n) ?? n.all * box + (n.all - 1) * gap }
        // Where most show nothing, those that aren't known still have a place each.
        var all = Lengths(late.count, max(length(late.guess(p).parts), 0.5 - gap), gap), next = 0, unseen: CGFloat = 0
        func say(until k: Int) { if let own = late.own { while next < k { all.add(next, own[next].all == 0 ? -gap : length(own[next])); unseen += own[next].all; next += 1 } } }
        for r in late.rests where r.tally.count == 0 || alike(r.across, p[axis.other]) { let k = r.at - late.from; say(until: k); all.add(k, r.tally.count == 0 ? -gap : r.length); next = k + 1 }
        say(until: late.count)
        lengths = (p, all, unseen + CGFloat(all.unknown) * late.each(p), box)
        return all
    }
    override func measure(_ p: ProposedViewSize) -> CGSize {
        var s = first.size(p)
        s[axis] = lengths(p).whole
        s[axis] += spare(p)
        return s
    }
    /// What is a guess ends at a px: what comes after it is as sharp as where nothing was guessed. How long all is said to be doesn't change with that.
    func spare(_ p: ProposedViewSize) -> CGFloat {
        if long != nil { return 0 }
        _ = lengths(p)
        let k = max(1, env.displayScale), all = lengths!.unseen * lengths!.one
        return (all * k).rounded() / k - all
    }
    /// How many things nobody has seen are in it
    func unseen(_ p: ProposedViewSize) -> CGFloat { _ = lengths(p); return lengths!.unseen }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { first.line(id, p) }
    override func place(_ g: Ground) { first.put(frame.origin, proposal, g, by: self) }
    private var isBack: Bool { axis == .horizontal && turned }
    var goesBack: Bool { isBack }
    func spot(_ k: Int, of b: LateBox) -> CGRect {
        let all = lengths(proposal), at = all.start(k)
        var r = frame
        r.size[axis] = all.length(k)
        r.origin[axis] = isBack ? frame.maxX - at - r.width : r.origin[axis] + at
        return r
    }
    func between(_ a: CGFloat, _ z: CGFloat, of b: LateBox) -> Range<Int> {
        let r = frame
        return isBack ? lengths(proposal).between(r.maxX - z, r.maxX - a) : lengths(proposal).between(a - r.origin[axis], z - r.origin[axis])
    }
}

extension Node {
    /// The lazy container that this node's boxes go to, if nothing on the way puts them in a box of its own.
    var lazyAbove: (any Lazy)? {
        var from: Node = self
        while let n = from.up {
            if let l = n as? any Lazy { return l }
            guard n.joins(from) else { return nil }
            from = n
        }
        return nil
    }
}
extension Node {
    /// All that may have elements without a view, from here down to the next scroll view
    var sleepersBelow: [any Sleeper] { var all: [any Sleeper] = []; sleepers(into: &all); return all }
    final func sleepers(into all: inout [any Sleeper]) {
        if let s = self as? any Sleeper { all.append(s) }
        for k in kids where !(k is any Scrolls) { k.sleepers(into: &all) }
    }
}
extension Box {
    /// Where it is, or in a lazy grid all of its row
    var ofLine: CGRect {
        guard let b = sequence(first: self, next: \.over).first(where: { $0.over is Cells }), let c = b.over as? Cells, c.node is any Lazy, let l = c.line(b) else { return frame }
        var r = frame
        (r.origin[c.axis], r.size[c.axis]) = (l.at, l.length)
        return r
    }
}
extension CGRect { func maxOn(_ a: Axis) -> CGFloat { a == .horizontal ? maxX : maxY } }
extension Averaging {
    /// Which of these was the last one in sight
    func lastSeen(of s: any Sleeper) -> Int? {
        guard let to = mean.seen?.to, let canvas = lazyBox?.canvas else { return nil }
        return zip(s.awake, s.all).reversed().first { $0.1.boxes.contains { $0.canvas === canvas && $0.frame.origin[lazyAxis] < to } }?.0
    }
    /// How many of its elements have their view from the beginning: two things of a stack, two rows of a grid. Of others that come later each has one.
    func takesFirst() -> Int {
        guard !mean.begun else { return 1 }
        mean.begun = true
        guard let tracks = tracks else { return 2 }
        return 2 * tracks.reduce(0) { if case .adaptive = $1.size { $0 + 3 } else { $0 + 1 } }
    }
    /// Tells how long the whole is by the average of now, if that is another tenth than what was said, or the end is in sight.
    func tell(_ h: Host, anyhow: Bool) {
        guard let now = mean.now, let box = lazyBox else { return }
        let axis = lazyAxis, used = mean.one ?? now, grew = mean.grew
        var long: CGFloat, whole: CGFloat, last: Box?, by: Box
        switch sequence(first: box, next: { $0.inside.first }).first(where: { $0 is LazyStack || $0 is Cells }) {
        case let s as LazyStack:
            (long, last, by) = (s.long(s.proposal) + mean.slid, s.own.all.last, s)
            whole = long
            let far = mean.far
            for b in s.own.all { if let r = b as? RunBox { whole += r.unseen(r.proposal) * (now - used) } else if b.frame.origin[axis] >= far { whole += now - b.frame.size[axis] } }
        case let c as Cells: (long, last, by) = (c.long, c.all.last, c); whole = long + c.unseen * (now - used)
        default: return
        }
        mean.grew = false
        // Nobody could go on to what is there if the end that was said came first.
        let to = (box.canvas?.view as? UIScrollView)?.bounds.maxOn(axis) ?? 0, from = by.frame.origin[axis], told = mean.told ?? long
        let ends = last.map { !($0 is RunBox || $0.core is LateBox) && $0.frame.origin[axis] < to } ?? false || whole > told && to > from + told - 0.01
        guard anyhow || ends || grew && (whole > told * 1.1 || whole < told / 1.1) else { return }
        guard whole != mean.told || now != used else { return }
        if now != used, let canvas = box.canvas { marks(canvas, h) }
        (mean.one, mean.told) = (now, whole)
        putsAnew(h)
    }
    /// Whether the first of all is in sight, and some between it and that place have no view
    func leapsFar(from v: UIScrollView, to r: CGRect) -> Bool {
        guard let all = laid?.all, let first = all.first, !(first is RunBox), shows(first.frame, in: v.bounds) else { return false }
        return all.contains { $0 is RunBox && $0.frame.origin[lazyAxis] < r.origin[lazyAxis] }
    }
    /// All stands where those before it say, and how much further on it was. What nobody has seen has one gap more when somebody goes beyond it from where
    /// all begins.
    func stands(_ h: Host, far: Bool) -> CGFloat {
        let by = mean.slid, now = far && !(lazyAxis == .horizontal && lazyBox?.turned == true) ? (laid?.by as? Stack)?.all.lazy.compactMap { ($0 as? RunBox)?.gap }.first ?? 0 : 0
        if by != now { mean.slid = now; putsAnew(h) }
        return by - now
    }
}
extension Node {
    /// Of what is in a lazy container: whether it is out of sight of that, or of another around it
    var isOutOfSight: Bool? {
        var some = false
        for up in ups() { if let up = up as? any Lazy { some = true; if up.hides(self) { return true } } }
        return some ? false : nil
    }
}
extension Lazy {
    /// Whether what `n` shows is out of sight. What stands for many rows, as a modifier of all of them does, never is as a whole.
    func hides(_ n: Node) -> Bool {
        for up in n.ups() { if up === self { break }; if up.rests { return true } }
        guard n.boxes.count < 2, (n.boxes.first?.core as? LateBox)?.count ?? 1 < 2, let canvas = lazyBox?.canvas, let scroll = canvas.view as? UIScrollView, let mine = (self as? ListNode)?.row(of: n) ?? n.lone(under: self), mine.canvas === canvas else { return false }
        // While everybody is told, it is as it was when those who are in sight got their view, wherever the app scrolls as it hears.
        let seen = n.host?.isBusy == true ? looked?.seen ?? scroll.bounds : scroll.bounds
        return seen.width > 0 && !shows(mine.frame, in: Host.reads ? far(scroll, seen) : seen)
    }
    /// What only touches the edge of a stack's room isn't in sight; what has no length is, where it stands.
    private func shows(_ r: CGRect, in seen: CGRect) -> Bool {
        let edge = self is ListNode || r.size[lazyAxis] < 0.02 ? -0.01 : 0.01
        return r.intersects(seen.insetBy(dx: lazyAxis == .horizontal ? edge : -0.01, dy: lazyAxis == .vertical ? edge : -0.01))
    }
    /// Who reads the screen for a test is told of a page more before and after what is in sight. A list tells only what shows.
    private func far(_ v: UIScrollView, _ bounds: CGRect? = nil) -> CGRect {
        let bounds = bounds ?? v.bounds
        guard !(self is ListNode) else { return bounds }
        let free = v.bounds.inset(by: (v as? HostingScrollView)?.shown ?? v.adjustedContentInset).size
        var r = bounds.insetBy(dx: lazyAxis == .horizontal ? -free.width : 0, dy: lazyAxis == .vertical ? -free.height : 0)
        // It ends where what is in there is said to end.
        let end = lazyBox?.frame.maxOn(lazyAxis) ?? 0
        r.size[lazyAxis] = max(bounds.maxOn(lazyAxis), min(r.maxOn(lazyAxis), end)) - r.origin[lazyAxis]
        return r
    }
    /// What puts the elements, and all that it puts
    private var laid: (by: Box, all: [Box])? { laid(lazyBox) }
    private func laid(_ own: Box?) -> (by: Box, all: [Box])? {
        for b in sequence(first: own, next: { $0?.inside.first }) { if let b { if let l = b as? LazyStack { return (l.own, l.own.all) }; if let c = b as? Cells { return (c, c.all) } } else { return nil } }
        return nil
    }
    /// Gives a view to those that came into sight, and lets those rest that are far from it. What is over the top of the screen moves nothing under it.
    func rouse(_ h: Host) {
        guard let own = lazyBox, let canvas = own.canvas, h.view.window != nil || !(canvas.view is UIScrollView) else { return }
        let scroll = canvas.view as? UIScrollView, axis = lazyAxis
        if let scroll { holds(scroll, canvas, h) }
        let seen = scroll.map { Host.reads ? far($0) : $0.bounds }
        if let seen, seen.width <= 0 || seen.height <= 0 { return }
        if let now = scroll?.bounds {
            if looked == nil { looked = Looked(turn: h.turn, seen: now, before: now) }
            if looked!.turn != h.turn { (looked!.turn, looked!.before) = (h.turn, looked!.seen) }
            if looked!.seen != now { h.rouses = true }
            looked!.seen = now
        }
        if sleepers?.at != h.changes {
            var all: [any Sleeper] = []
            for k in kids { k.sleepers(into: &all) }
            sleepers = (h.changes, all)
        }
        var woke = false, first: (of: any Sleeper, at: Int)?
        if self is any Averaging, looked != nil, let seen { counts(before: seen, h) }
        let all = sleepers!.all
        var some: [(s: any Sleeper, b: LateBox, at: CGFloat)] = []
        for s in all where !s.sleeping.isEmpty && s.lazyAbove === self { for b in s.sleeping where b.canvas === canvas { some.append((s, b, b.by.map { start($0.spot(0, of: b), b) } ?? 0)) } }
        if !(axis == .horizontal && own.turned) { some.sort { $0.at < $1.at } }
        // Those that come one after the other are as many as there is room for, and that shows with each that has got its view. What comes after them
        // stands so much further on.
        var further: CGFloat = 0
        for (s, b, _) in some {
            var late: [Int] = [], on: (from: Int, at: CGFloat)?
            if let seen, let by = b.by {
                let run = by as? RunBox, cells = by as? Cells, goes = run.map { !$0.goesBack } ?? cells?.goes(b) ?? false
                for k in by.between(seen.origin[axis] - further, seen.maxOn(axis) - further, of: b) {
                    var r = by.spot(k, of: b)
                    // One is there as soon as the room before it is.
                    if goes { let gap = run?.gap ?? cells?.row(of: b).gap ?? 0; r.origin[axis] -= gap; r.size[axis] += gap }
                    guard shows(further == 0 ? r : r.offsetBy(dx: axis == .horizontal ? further : 0, dy: axis == .vertical ? further : 0), in: seen) else { continue }
                    if goes { on = (k, r.maxOn(axis) - by.spot(k, of: b).size[axis] + further); break }
                    late.append(b.from + k)
                }
            } else { late = Array(b.from..<b.from + b.count) }
            guard !late.isEmpty || on != nil else { continue }
            if !woke, looked != nil {
                // Who stays as others come stays too while it is found out how long those are.
                let stays = looked!.along == h.turn && looked!.first.node != nil ? looked! : nil
                first = look(canvas, all.filter { $0.lazyAbove === self })
                if let stays { (looked!.along, looked!.first, looked!.at, first) = (stays.along, stays.first, stays.at, nil) }
            }
            woke = true
            if let on, let seen, let by = b.by {
                var at = on.at, k = on.from, was: CGFloat = 0
                let end = seen.maxOn(axis) - 0.01
                if let run = by as? RunBox {
                    let p = run.proposal, more = max(0, run.first.size(p)[axis] - run.first.core.size(run.first.core.proposal)[axis])
                    s.wake(from: b.from + k) { n in
                        was += run.spot(k, of: b).size[axis] + run.gap
                        k += 1
                        for b in n.boxes {
                            if b.section != nil, let long = run.long { var t = Tally(); t.add(b, p); at += long(t.parts); continue }
                            let many = (b.core as? LateBox).map { CGFloat($0.count) * $0.each(p) } ?? 1, one = many == 1 ? nil : (self as? any Averaging)?.mean.one
                            at += many * ((one ?? b.size(p)[axis]) + more + run.gap)
                        }
                        return at - run.gap < end
                    }
                    further += at - on.at - was
                } else if let cells = by as? Cells {
                    var (lane, lanes) = cells.lane(k, of: b), long: CGFloat = 0
                    let (gap, ends) = cells.row(of: b)
                    s.wake(from: b.from + k) { n in
                        if lane == 0 { was += cells.spot(k, of: b).size[axis] + gap }
                        k += 1
                        for b in n.boxes {
                            long = max(long, b.size(ProposedViewSize(axis, nil, lanes[lane]))[axis])
                            lane += 1
                            if lane == lanes.count { at += long + gap; (lane, long) = (0, 0) }
                        }
                        return at - gap < end
                    }
                    if ends, lane > 0, k == b.count { at += long + gap }
                    further += at - on.at - was
                }
            } else { s.wake(late) }
        }
        if let first { looked!.first.node = first.of.node(at: first.at) }
        if woke, let me = self as? any Averaging { (me.mean.one, me.mean.grew) = (me.mean.now, true) } else if self is any Averaging, looked != nil, let seen { counts(after: seen, h) }
    }
    /// Elements are about to come, go or change places: where all stands that is in sight or less than a page from it. Where all begins is in sight nobody stays.
    func keeps(_ h: Host) {
        let turn = h.isBusy ? h.turn : h.turn + 1
        // Who asked for that hears of it before the scroll view goes along, wherever it stands: once they have their places, and those of a list before.
        h.follows = true
        if !(self is ListNode) { h.laysAhead = true }
        h.others = turn
        guard looked != nil, looked!.along != turn, !(self is ListNode), let own = stood?.first, let laid = laid(own), let canvas = own.canvas, let scroll = canvas.view as? UIScrollView else { return }
        let axis = lazyAxis, seen = Host.reads ? far(scroll) : scroll.bounds
        looked!.due = due(laid.all, canvas, scroll.bounds)
        guard scroll.contentOffset[lazyAxis] > 0.01 else { return }
        let zero = zero(laid.all)
        var i = 0, some: [Int] = []
        (looked!.along, looked!.there, looked!.scrolled, looked!.long) = (turn, [], scroll.contentOffset[axis], scroll.contentSize[axis])
        for b in laid.all where b.canvas === canvas {
            if let late = late(b) {
                if let by = late.by { some += by.between(seen.origin[axis], seen.maxOn(axis), of: late).filter { shows(by.spot($0, of: late), in: seen) }.map { i + $0 } }
                i += late.count
            } else {
                if shows(b.frame, in: seen), let n = sequence(first: b, next: { $0.inside.first }).first(where: { $0.node !== self })?.core.node { some.append(i); looked!.there.append((WeakNode(node: n), start(b.frame, b) - zero)) }
                i += 1
            }
        }
        looked!.places = some.min().map { $0..<some.max()! + 1 } ?? 0..<0
    }
    private func due(_ all: [Box], _ canvas: Board, _ seen: CGRect) -> Range<Int> {
        var i = 0, from: Int?, to = 0, long: CGFloat = 0, end = seen.origin[lazyAxis]
        func takes(_ r: CGRect, _ i: Int) { if shows(r, in: seen) { from = from ?? i; (to, long, end) = (i + 1, long + r.size[lazyAxis], max(end, r.maxOn(lazyAxis))) } }
        for b in all where b.canvas === canvas {
            if let late = late(b) { if let by = late.by { for k in by.between(seen.origin[lazyAxis], seen.maxOn(lazyAxis), of: late) { takes(by.spot(k, of: late), i + k) } }; i += late.count } else { takes(b.frame, i); i += 1 }
        }
        guard let from, long > 0, let s = only, s.count == i else { return 0..<0 }
        let left = seen.maxOn(lazyAxis) - end
        return from..<to + (to == i && left > 0.01 ? Int((left * CGFloat(to - from) / long).rounded(.up)) : 0)
    }
    /// The one that all its elements are of
    private var only: (any Sleeper)? { var all: [any Sleeper] = []; for k in kids { k.sleepers(into: &all) }; return all.count == 1 && all[0].lazyAbove === self ? all[0] : nil }
    /// Those that came where it is in sight get their views, and have no place yet.
    func begins() {
        guard let due = looked?.due, !due.isEmpty else { return }
        looked!.due = 0..<0
        only?.begins(due)
    }
    /// Where the scroll view stands at the beginning
    private func least(_ v: UIScrollView) -> CGFloat { lazyAxis == .horizontal ? -v.adjustedContentInset.left : -v.adjustedContentInset.top }
    private func late(_ b: Box) -> LateBox? { (b as? RunBox)?.late ?? b.core as? LateBox }
    /// The first that is left of them stays where it is, if it is still one of those: as the twelfth, say, where the twelfth to the fiftieth had been there.
    /// The scroll view goes along with it, before anything is sent on its way: what stays doesn't move then, and the others go as they look. Nobody stays
    /// where nobody is one of those any more, or where all would begin after that, or where all is as long as before: as one comes at the end for one that goes above.
    func follow(_ h: Host) {
        guard looked?.along == h.turn, let laid, let canvas = lazyBox?.canvas, let scroll = canvas.view as? UIScrollView else { return }
        let zero = zero(laid.all), there = looked!.there
        looked!.there = []
        if abs(scroll.contentSize[lazyAxis] - looked!.long) < 0.01 { (looked!.along, looked!.first.node) = (-1, nil); return }
        var i = 0, which: [ObjectIdentifier: Int] = [:]
        for b in laid.all where b.canvas === canvas { which[ObjectIdentifier(b)] = i; i += late(b)?.count ?? 1 }
        guard let one = there.lazy.compactMap({ one in one.node.node.flatMap { n in n.gone ? nil : n.made?.first.flatMap { self.outer($0, laid.by, canvas) }.flatMap { b in which[ObjectIdentifier(b)].map { (node: n, was: one.at, at: self.start(b.frame, b) - zero, place: $0) } } } }).first(where: { self.looked!.places.contains($0.place) }),
              looked!.scrolled + one.at - one.was > least(scroll) - 0.01 else { (looked!.along, looked!.first.node) = (-1, nil); return }
        (looked!.first.node, looked!.at) = (one.node, one.was)
        let was = scroll.contentOffset[lazyAxis]
        holds(scroll, canvas, h, goes: true)
        let by = scroll.contentOffset[lazyAxis] - was
        guard by != 0, h.stirs, let outermost = sequence(first: lazyBox!, next: \.over).reversed().first(where: { $0.canvas === canvas }) else { return }
        func visit(_ b: Box) { b.counts(from: lazyAxis, by, h); for one in b.inside { visit(one) } }
        visit(outermost)
    }
    /// What is in sight stays there, however long what is before it turns out to be, and so does the scroll view: all of the stack stands by so much
    /// further on. Only near its beginning, which has to be where it belongs, the scroll view goes along, and if it `goes` anyhow.
    private func holds(_ scroll: UIScrollView, _ canvas: Board, _ h: Host, goes: Bool = false) {
        let stays = looked?.along == h.turn
        // Who stayed in a turn that is over doesn't any more.
        if !stays, looked != nil, looked!.along >= 0 { (looked!.along, looked!.first.node) = (-1, nil) }
        let node = looked?.first.node, stack = self as? any Averaging, slid = stack?.mean.slid ?? 0
        if !stays { looked?.first.node = nil }
        guard let laid, node != nil || slid != 0 else { return }
        let axis = lazyAxis
        var by: CGFloat = 0, at: Box?
        if let node, let b = node.made?.first.flatMap({ outer($0, laid.by, canvas) }) { (at, by) = (b, start(row(b).frame, b) - zero(laid.all) - looked!.at) }
        else if slid != 0 { at = laid.all.first { $0.canvas === canvas && shows($0.frame, in: scroll.bounds) } }
        guard let at else { return }
        if stays { looked!.at += by }
        if goes {
            guard abs(by) > 0.01 else { return }
            // What got shorter may have taken the scroll view back with its end: it goes from where it was, and not past that end. Who stands past it
            // goes no further than there.
            let i = scroll.adjustedContentInset, most = scroll.contentSize[axis] - scroll.bounds.size[axis] + (axis == .horizontal ? i.right : i.bottom), now = scroll.contentOffset[axis]
            scroll.contentOffset[axis] = by < 0 ? now < looked!.scrolled && abs(now - most) < 0.5 ? min(most, looked!.scrolled + by) : now + by : max(now, min(now + by, most))
            return
        }
        if let stack, laid.by is Stack, !(axis == .horizontal && at.turned), scroll.bounds.origin[axis] > laid.by.frame.origin[axis] - slid + scroll.bounds.size[axis] {
            guard abs(by) > 0.01 else { return }
            stack.mean.slid -= by
        } else {
            guard abs(by - slid) > 0.01 else { return }
            var to = scroll.contentOffset
            let least = least(scroll)
            if slid == 0 { to[axis] += by } else if to[axis] > least { to[axis] = max(least, to[axis] + by - slid) }
            scroll.contentOffset = to
            if slid == 0 { return }
            stack?.mean.slid = 0
        }
        putsAnew(h)
    }
    fileprivate func putsAnew(_ h: Host) { let was = h.isWaking; h.isWaking = true; resize(); h.isWaking = was }
    /// The things between two places that have a view, or the rows of a grid: how long each is
    private func lengths(_ from: CGFloat, _ to: CGFloat) -> [CGFloat] {
        guard let laid, let canvas = lazyBox?.canvas else { return [] }
        let axis = lazyAxis
        if let c = laid.by as? Cells {
            var all: [CGFloat] = [], last = -CGFloat.infinity
            for b in laid.all where b.canvas === canvas && !(b.core is LateBox) { if let l = c.line(b), l.at > last + 0.01, l.at < to, l.at + l.length > from { all.append(l.length); last = l.at } }
            return all
        }
        return laid.all.compactMap { b in b.canvas === canvas && !(b is RunBox) && b.frame.origin[axis] < to && b.frame.maxOn(axis) > from ? b.frame.size[axis] : nil }
    }
    /// A view around it was made anew: what was in its place counts, and how long the whole is is told.
    private func counts(before seen: CGRect, _ h: Host) {
        guard let me = self as? any Averaging, me.mean.asks else { return }
        me.mean.asks = false
        guard let was = me.mean.seen else { return }
        me.tell(h, anyhow: true)
        me.mean.add(lengths(was.from, was.to))
    }
    /// It scrolled, or is in its place for the first time.
    private func counts(after seen: CGRect, _ h: Host) {
        guard let me = self as? any Averaging else { return }
        let now = (from: seen.origin[lazyAxis], to: seen.maxOn(lazyAxis)), long = (lazyBox?.canvas?.view as? UIScrollView)?.contentSize[lazyAxis] ?? 0
        if let was = me.mean.seen {
            guard was != now else { return }
            let grown = long - me.mean.long
            me.mean.long = long
            // Who stays at the end as all gets longer or shorter sees nothing else, and would get ever further with each time it counts that.
            if abs(grown) > 0.01, abs(now.from - was.from - grown) < 1 { return me.mean.seen = now }
            me.mean.add(lengths(min(was.from, now.from), now.to))
            me.mean.seen = now
            me.tell(h, anyhow: false)
        } else {
            let all = lengths(now.from, now.to)
            guard !all.isEmpty else { return }
            (me.mean.seen, me.mean.long) = (now, long)
            // In an app that has just begun how long it is is told anew with what is in sight, and elsewhere as later on.
            me.mean.add(all, Host.reads || !h.isNew ? 2 : 3)
            me.tell(h, anyhow: h.isNew)
            me.mean.add(all)
            me.mean.asks = false
        }
    }
    /// The one that all others are beside which has this box in it
    private func outer(_ b: Box, _ by: Box, _ canvas: Board) -> Box? { b.canvas === canvas ? sequence(first: b, next: \.over).first { $0.over === by } : nil }
    /// In a list the row alone: what is between two is said by who puts them.
    private func row(_ b: Box) -> Box { (self is ListNode ? sequence(first: b, next: { $0.inside.first }).first { $0 is RowBox || $0 is RunBox } : nil) ?? b }
    /// What the places of things are counted from: the first of all, as a list may have other room over it by now. From right to left that one moves with how long all are.
    private func zero(_ all: [Box]) -> CGFloat { all.first.map { lazyAxis == .horizontal && $0.turned ? 0 : start(row($0).frame, $0) } ?? 0 }
    /// Where something begins, from right to left too
    private func start(_ r: CGRect, _ b: Box) -> CGFloat { lazyAxis == .horizontal && b.turned ? r.maxX : r.origin[lazyAxis] }
    /// Those that nobody has seen are about to be taken for another length: what is in sight stays where it is, unless somebody stays already.
    fileprivate func marks(_ canvas: Board, _ h: Host) {
        guard let laid, let seen = looked?.seen, looked!.along != h.turn, looked!.first.node == nil else { return }
        for b in laid.all where b.canvas === canvas && shows(b.frame, in: seen) {
            let one = row(b)
            guard !(one is RunBox), !(one.core is LateBox), let n = sequence(first: one, next: { $0.inside.first }).first(where: { $0.node !== self })?.core.node else { continue }
            (looked!.first.node, looked!.at) = (n, start(one.frame, b) - zero(laid.all))
            return
        }
    }
    /// Before others get their view: what stays where it is, and who rests from now on. Those that showed until now still have to hear that they don't.
    /// What is given back is the first thing in sight, if it has no view yet.
    private func look(_ canvas: Board, _ all: [any Sleeper]) -> (of: any Sleeper, at: Int)? {
        guard let laid else { return nil }
        looked!.along = -1
        let axis = lazyAxis, seen = looked!.seen, page = seen.size[axis], near = looked!.before.union(seen)
        var first: (of: any Sleeper, at: Int)?
        find: for b in laid.all where b.canvas === canvas && shows(b.frame, in: seen) {
            let one = row(b)
            if let late = (one as? RunBox)?.late ?? one.core as? LateBox, let by = late.by, let s = late.node as? any Sleeper {
                for k in by.between(seen.origin[axis], seen.origin[axis] + seen.size[axis], of: late) {
                    let r = by.spot(k, of: late)
                    if shows(r, in: seen) { (first, looked!.at) = ((s, late.from + k), start(r, b) - zero(laid.all)); break find }
                }
            } else if shows(one.frame, in: seen), let n = sequence(first: one, next: { $0.inside.first }).first(where: { $0.node !== self })?.core.node {
                (looked!.first.node, looked!.at) = (n, start(one.frame, b) - zero(laid.all))
                break
            }
        }
        let least = near.origin[axis] - page, most = near.maxOn(axis) + page
        /// All the room that an element has: from its first box to its last, with what is around them.
        func room(_ boxes: [Box]) -> (at: CGFloat, to: CGFloat, across: CGFloat?)? {
            guard let a = boxes.first.flatMap({ outer($0, laid.by, canvas) }), let z = boxes.last.flatMap({ outer($0, laid.by, canvas) }) else { return nil }
            if let c = laid.by as? Cells {
                let end = boxes.contains { outer($0, laid.by, canvas).map { c.isWide($0) } == true } ? c.line(z) : nil
                return c.line(a).map { ($0.at, (end ?? $0).at + (end ?? $0).length, a.proposal[axis.other]) }
            }
            let (r, q) = (row(a).frame, row(z).frame)
            return (min(r.origin[axis], q.origin[axis]), max(r.origin[axis] + r.size[axis], q.origin[axis] + q.size[axis]), row(a).proposal[axis.other])
        }
        /// One of those that were in sight until others went is far from it at once, and hasn't said so yet.
        func owes(_ n: Node) -> Bool { var some = false; n.each { if !some, $0.watched, ($0 as? any Settling)?.isShown == true { some = true } }; return some }
        for s in all {
            let (nodes, which) = (s.all, s.awake)
            var out: [Resting] = []
            func far(_ order: some Sequence<Int>) {
                var some: [Resting] = []
                for i in order {
                    guard out.count + some.count < nodes.count - 1, let made = nodes[i].made, !made.contains(where: { $0.section != nil }) else { break }
                    // One that shows nothing goes with those beside it.
                    if made.isEmpty { some.append(Resting(at: which[i], node: nodes[i], length: 0, across: nil, tally: Tally())); continue }
                    guard let r = room(made), r.to < least || r.at > most, !owes(nodes[i]) else { break }
                    var t = Tally()
                    for b in made { t.add(b, b.proposal) }
                    out += some
                    some = []
                    out.append(Resting(at: which[i], node: nodes[i], length: r.to - r.at, across: r.across, tally: t))
                }
            }
            far(nodes.indices)
            far(nodes.indices.reversed())
            if !out.isEmpty { let was = s.host?.isWaking == true; s.host?.isWaking = true; s.rest(out); s.host?.isWaking = was }
        }
        return first
    }
}
