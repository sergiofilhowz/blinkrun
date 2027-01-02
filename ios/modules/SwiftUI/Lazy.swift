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
/// What was in sight of a lazy container when it last looked and in the turn before, whose rows haven't all heard yet that they don't show any more.
struct Looked {
    var turn: Int, seen: CGRect, before: CGRect
    /// The first thing there, and where it begins: it is to stay there while others get their view.
    var first = WeakNode(node: nil), at: CGFloat = 0
}
/// A node that has elements without boxes.
@MainActor protocol Sleeper: Named {
    var sleeping: [LateBox] { get }
    func wake(_ i: [Int])
    /// These, the first and the last of those with boxes, have none from now on.
    func rest(_ all: [Resting])
    func guess(_ p: ProposedViewSize) -> Guess
    /// Whether that stays as it is, as there were enough to fill the screen
    var isSure: Bool { get set }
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
}
/// What it is without what is said of it
@MainActor private func bare(_ t: Any.Type) -> Any.Type { var t = t; while let m = t as? any Modified.Type { t = m.inner }; return t }
@MainActor func varies(_ t: Any.Type) -> Bool { (bare(t) as? any Many.Type)?.varies ?? false }
@MainActor func parts(_ v: any View) -> Parts {
    var v = v
    while let one = v as? any Modified { v = one.content }
    return (v as? any Many)?.parts ?? Parts(rows: v is EmptyView ? 0 : 1)
}
@MainActor func has(_ v: any View, _ id: AnyHashable, said: Bool) -> Bool {
    var v = v
    while let one = v as? any Modified { if said, one.name == "id", one.values.first as? AnyHashable == id { return true }; v = one.content }
    return (v as? any Many)?.has(id, said: said) ?? false
}
extension ForEach: Many where Content: View {
    static var varies: Bool { !(Data.self is any FromViews.Type) }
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
    var parts: Parts { Parts(rows: open?.wrappedValue == false ? 0 : SwiftUI.parts(content).all, heads: min(1, SwiftUI.parts(header).all), feet: min(1, SwiftUI.parts(footer).all)) }
    func has(_ id: AnyHashable, said: Bool) -> Bool { SwiftUI.has(header, id, said: true) || SwiftUI.has(content, id, said: said) || SwiftUI.has(footer, id, said: true) }
}
extension TupleView: Many {
    static var varies: Bool { _Shape.of(T.self).fields.contains { SwiftUI.varies($0.type) } }
    var parts: Parts { all.reduce(into: Parts()) { $0.add(SwiftUI.parts($1)) } }
    func has(_ id: AnyHashable, said: Bool) -> Bool { all.contains { SwiftUI.has($0, id, said: said) } }
}
extension Group: Many where Content: View {
    static var varies: Bool { SwiftUI.varies(Content.self) }
    var parts: Parts { SwiftUI.parts(content) }
    func has(_ id: AnyHashable, said: Bool) -> Bool { SwiftUI.has(content, id, said: said) }
}
/// Whether one is there at all isn't asked of each: that would be as many views as there are elements.
extension Optional: Many where Wrapped: View {
    static var varies: Bool { SwiftUI.varies(Wrapped.self) }
    var parts: Parts { map { SwiftUI.parts($0) } ?? Parts() }
    func has(_ id: AnyHashable, said: Bool) -> Bool { map { SwiftUI.has($0, id, said: said) } ?? false }
}
extension _ConditionalContent: Many where A: View, B: View {
    private var one: any View { switch storage { case .trueContent(let a): a; case .falseContent(let b): b } }
    static var varies: Bool { SwiftUI.varies(A.self) || SwiftUI.varies(B.self) }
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
    private var lengths: (p: ProposedViewSize, all: Lengths)?
    init(_ first: Box, _ late: LateBox, _ axis: Axis, _ gap: CGFloat, _ n: Node, long: ((Parts) -> CGFloat)? = nil) { (self.first, self.late, self.axis, self.gap, self.long) = (first, late, axis, gap, long); super.init(n); late.by = self }
    override var inside: [Box] { [first] }
    override var rims: ViewSpacing { first.rims }
    override var along: Axis? { get { first.along } set { first.along = newValue } }
    override func forget() { super.forget(); lengths = nil }
    private func lengths(_ p: ProposedViewSize) -> Lengths {
        if let l = lengths, l.p == p { return l.all }
        let box = long == nil ? first.size(p)[axis] : 0
        func length(_ n: Parts) -> CGFloat { long?(n) ?? n.all * box + (n.all - 1) * gap }
        // Where most show nothing, those that aren't known still have a place each.
        var all = Lengths(late.count, max(length(late.guess(p).parts), 0.5 - gap), gap), next = 0
        func say(until k: Int) { if let own = late.own { while next < k { all.add(next, own[next].all == 0 ? -gap : length(own[next])); next += 1 } } }
        for r in late.rests where r.tally.count == 0 || r.across == p[axis.other] { let k = r.at - late.from; say(until: k); all.add(k, r.tally.count == 0 ? -gap : r.length); next = k + 1 }
        say(until: late.count)
        lengths = (p, all)
        return all
    }
    override func measure(_ p: ProposedViewSize) -> CGSize { var s = first.size(p); s[axis] = lengths(p).whole; return s }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? { first.line(id, p) }
    override func place(_ g: Ground) { first.put(frame.origin, proposal, g, by: self) }
    private var isBack: Bool { axis == .horizontal && turned }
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
extension Lazy {
    /// Whether what `n` shows is out of sight. What stands for many rows, as a modifier of all of them does, never is as a whole.
    func hides(_ n: Node) -> Bool {
        for up in n.ups() { if up === self { break }; if up.rests { return true } }
        guard n.boxes.count < 2, (n.boxes.first?.core as? LateBox)?.count ?? 1 < 2, let canvas = lazyBox?.canvas, let scroll = canvas.view as? UIScrollView, let mine = (self as? ListNode)?.row(of: n) ?? n.lone(under: self), mine.canvas === canvas else { return false }
        return scroll.bounds.width > 0 && !shows(mine.frame, in: host?.reads == true ? far(scroll) : scroll.bounds)
    }
    /// What only touches the edge of a stack's room isn't in sight; what has no length is, where it stands.
    private func shows(_ r: CGRect, in seen: CGRect) -> Bool {
        let edge = self is ListNode || r.size[lazyAxis] < 0.02 ? -0.01 : 0.01
        return r.intersects(seen.insetBy(dx: lazyAxis == .horizontal ? edge : -0.01, dy: lazyAxis == .vertical ? edge : -0.01))
    }
    /// Who reads the screen for a test is told of a page more before and after what is in sight. A list tells only what shows.
    private func far(_ v: UIScrollView) -> CGRect {
        guard !(self is ListNode) else { return v.bounds }
        let free = v.bounds.inset(by: (v as? HostingScrollView)?.shown ?? v.adjustedContentInset).size
        return v.bounds.insetBy(dx: lazyAxis == .horizontal ? -free.width : 0, dy: lazyAxis == .vertical ? -free.height : 0)
    }
    /// What puts the elements, and all that it puts
    private var laid: (by: Box, all: [Box])? {
        for b in sequence(first: lazyBox, next: { $0?.inside.first }) { if let b { if let l = b as? LazyStack { return (l.own, l.own.all) }; if let c = b as? Cells { return (c, c.all) } } else { return nil } }
        return nil
    }
    /// Gives a view to those that came into sight, and lets those rest that are far from it. What is over the top of the screen moves nothing under it.
    func rouse(_ h: Host) {
        guard let own = lazyBox, let canvas = own.canvas, h.view.window != nil || !(canvas.view is UIScrollView) else { return }
        let scroll = canvas.view as? UIScrollView, axis = lazyAxis
        if let l = looked, let n = l.first.node, let scroll {
            looked!.first.node = nil
            if let laid, let b = n.made?.first.flatMap({ outer($0, laid.by, canvas) }) {
                let by = start(row(b).frame, b) - zero(laid.all) - l.at
                if abs(by) > 0.01 { var to = scroll.contentOffset; to[axis] += by; scroll.contentOffset = to }
            }
        }
        let seen = scroll.map { h.isAskedFar ? far($0) : $0.bounds }
        if let seen, seen.width <= 0 || seen.height <= 0 { return }
        if let now = scroll?.bounds {
            if looked == nil { looked = Looked(turn: h.turn, seen: now, before: now) }
            if looked!.turn != h.turn { (looked!.turn, looked!.before) = (h.turn, looked!.seen) }
            if looked!.seen != now { h.rouses = true }
            looked!.seen = now
        }
        if sleepers?.at != h.changes {
            var all: [any Sleeper] = []
            func look(_ n: Node) { if let s = n as? any Sleeper { all.append(s) }; for k in n.kids where !(k is any Scrolls) { look(k) } }
            for k in kids { look(k) }
            sleepers = (h.changes, all)
        }
        var woke = false, first: (of: any Sleeper, at: Int)?
        let all = sleepers!.all
        for s in all where !s.sleeping.isEmpty && s.lazyAbove === self {
            var late: [Int] = []
            for b in s.sleeping where b.canvas === canvas {
                guard let seen, let by = b.by else { late += b.from..<b.from + b.count; continue }
                for k in by.between(seen.origin[axis], seen.origin[axis] + seen.size[axis], of: b) where shows(by.spot(k, of: b), in: seen) { late.append(b.from + k) }
            }
            guard !late.isEmpty else { if seen != nil, s.awake.count > 1, s.sleeping.allSatisfy({ $0.canvas === canvas }) { s.isSure = true }; continue }
            if !woke, looked != nil { woke = true; first = look(canvas, all.filter { $0.lazyAbove === self }) }
            s.wake(late)
        }
        if let first { looked!.first.node = first.of.node(at: first.at) }
    }
    /// The one that all others are beside which has this box in it
    private func outer(_ b: Box, _ by: Box, _ canvas: Board) -> Box? { b.canvas === canvas ? sequence(first: b, next: \.over).first { $0.over === by } : nil }
    /// In a list the row alone: what is between two is said by who puts them.
    private func row(_ b: Box) -> Box { (self is ListNode ? sequence(first: b, next: { $0.inside.first }).first { $0 is RowBox || $0 is RunBox } : nil) ?? b }
    /// What the places of things are counted from: the first of all, as a list may have other room over it by now. From right to left that one moves with how long all are.
    private func zero(_ all: [Box]) -> CGFloat { all.first.map { lazyAxis == .horizontal && $0.turned ? 0 : start(row($0).frame, $0) } ?? 0 }
    /// Where something begins, from right to left too
    private func start(_ r: CGRect, _ b: Box) -> CGFloat { lazyAxis == .horizontal && b.turned ? r.maxX : r.origin[lazyAxis] }
    /// Before others get their view: what stays where it is, and who rests from now on. Those that showed until now still have to hear that they don't.
    /// What is given back is the first thing in sight, if it has no view yet.
    private func look(_ canvas: Board, _ all: [any Sleeper]) -> (of: any Sleeper, at: Int)? {
        guard let laid else { return nil }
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
        let least = near.origin[axis] - page, most = near.origin[axis] + near.size[axis] + page
        /// All the room that an element has: from its first box to its last, with what is around them.
        func room(_ boxes: [Box]) -> (at: CGFloat, to: CGFloat, across: CGFloat?)? {
            guard let a = boxes.first.flatMap({ outer($0, laid.by, canvas) }), let z = boxes.last.flatMap({ outer($0, laid.by, canvas) }) else { return nil }
            if let c = laid.by as? Cells { return c.line(a).map { ($0.at, $0.at + $0.length, a.proposal[axis.other]) } }
            let (r, q) = (row(a).frame, row(z).frame)
            return (min(r.origin[axis], q.origin[axis]), max(r.origin[axis] + r.size[axis], q.origin[axis] + q.size[axis]), row(a).proposal[axis.other])
        }
        for s in all {
            let (nodes, which) = (s.all, s.awake)
            var out: [Resting] = []
            func far(_ order: some Sequence<Int>) {
                var some: [Resting] = []
                for i in order {
                    guard out.count + some.count < nodes.count - 1, let made = nodes[i].made, !made.contains(where: { $0.section != nil }) else { break }
                    // One that shows nothing goes with those beside it.
                    if made.isEmpty { some.append(Resting(at: which[i], node: nodes[i], length: 0, across: nil, tally: Tally())); continue }
                    guard let r = room(made), r.to < least || r.at > most else { break }
                    var t = Tally()
                    for b in made { t.add(b, b.proposal) }
                    out += some
                    some = []
                    out.append(Resting(at: which[i], node: nodes[i], length: r.to - r.at, across: r.across, tally: t))
                }
            }
            far(nodes.indices)
            far(nodes.indices.reversed())
            if !out.isEmpty { s.rest(out) }
        }
        return first
    }
}
