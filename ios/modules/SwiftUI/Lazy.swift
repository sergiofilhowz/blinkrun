import UIKit

// Lazy stacks, grids and lists: only the elements that show have a view. One that hasn't shown yet is taken to be as long as
// those that have are, on average, and it gets its view when it comes into sight. In a stack and in a list those that are
// beside each other are one box, however many: what a list costs is what of it was in sight.

@MainActor protocol Lazy: Node {
    /// The box that the elements are in.
    var lazyBox: Box? { get }
    var lazyAxis: Axis { get }
    /// Those under it that may have elements without a view, as of the last change of the tree.
    var sleepers: (at: Int, all: [any Sleeper])? { get set }
    /// Whether its elements are one after the other, and nothing else.
    var isRow: Bool { get }
}
/// A node that has elements without a view.
@MainActor protocol Sleeper: Node {
    var sleeping: [LateBox] { get }
    func wake(_ i: [Int])
    func guess(_ p: ProposedViewSize) -> CGSize
}
/// Elements without a view, one after the other.
final class LateBox: Box {
    let from: Int, count: Int
    /// The way of the stack they are in, and the room between two there. In a list it is as long as one: its rows know of the others.
    private var gap: (along: Axis, by: CGFloat)?
    init(_ from: Int, _ count: Int, _ n: Node) { (self.from, self.count) = (from, count); super.init(n) }
    func one(_ p: ProposedViewSize) -> CGSize { (node as? any Sleeper)?.guess(p) ?? .zero }
    override func measure(_ p: ProposedViewSize) -> CGSize {
        var s = one(p)
        if let (a, by) = gap { s[a] += CGFloat(count - 1) * (s[a] + by) }
        return s
    }
    /// `outer` is what the stack has of it: all that is around it is as long as it is.
    func stack(_ a: Axis, _ by: CGFloat, in outer: Box) {
        guard count > 1, gap?.along != a || gap?.by != by else { return }
        gap = (a, by)
        for one in sequence(first: outer, next: { ($0 as? Around)?.own }) { one.forget() }
    }
    private var rows: RowsBox? { sequence(first: self as Box, next: \.over).first { $0 is RowsBox || $0 is ScrollNode.ScrollBox } as? RowsBox }
    /// Where its elements are, and what shows when they do: in a list all of the row.
    func places() -> (own: (Int) -> CGRect, row: (Int) -> CGRect, step: CGFloat) {
        if let r = rows { let own = frame, first = r.first.frame, step = first.height + r.gap; return ({ own.offsetBy(dx: 0, dy: CGFloat($0) * step) }, { first.offsetBy(dx: 0, dy: CGFloat($0) * step) }, step) }
        guard let gap, count > 1 else { let own = frame; return ({ _ in own }, { _ in own }, 0) }
        let all = frame, s = one(proposal)[gap.along], step = s + gap.by, back = gap.along == .horizontal && turned
        let at = { (k: Int) -> CGRect in
            var r = all
            r.size[gap.along] = s
            r.origin[gap.along] = back ? all.maxX - s - CGFloat(k) * step : all.origin[gap.along] + CGFloat(k) * step
            return r
        }
        return (at, at, back ? -step : step)
    }
}

extension Node {
    /// The lazy container that this node's boxes go to, if nothing on the way puts them in a box of its own.
    var lazyAbove: (any Lazy)? {
        var from: Node = self
        while let n = from.up {
            if let l = n as? any Lazy { return l }
            guard n.passes(from) else { return nil }
            from = n
        }
        return nil
    }
    /// Whether nothing on the way to the lazy container does something to each of this node's boxes, and that puts them in a row.
    var isInRow: Bool {
        var from: Node = self
        while let n = from.up {
            if let l = n as? any Lazy { return l.isRow }
            guard n.joins(from) else { return false }
            from = n
        }
        return false
    }
}
extension Lazy {
    /// Whether what `n` shows is out of sight. What stands for many rows, as a modifier of all of them does, never is as a whole.
    func hides(_ n: Node) -> Bool {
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
    /// Gives a view to those that came into sight. What is over the top of the screen moves nothing under it.
    func rouse(_ h: Host) {
        guard let own = lazyBox, let canvas = own.canvas, h.view.window != nil || !(canvas.view is UIScrollView) else { return }
        let scroll = canvas.view as? UIScrollView, seen = scroll.map { h.isAskedFar ? far($0) : $0.bounds }
        if let seen, seen.width <= 0 || seen.height <= 0 { return }
        if sleepers?.at != h.changes {
            var all: [any Sleeper] = []
            func look(_ n: Node) { if let s = n as? any Sleeper { all.append(s) }; for k in n.kids where !(k is any Scrolls) { look(k) } }
            for k in kids { look(k) }
            sleepers = (h.changes, all)
        }
        var shift: CGFloat = 0
        for s in sleepers!.all where !s.sleeping.isEmpty && s.lazyAbove === self {
            var late: [Int] = [], over: [(at: Int, was: CGFloat, p: ProposedViewSize)] = []
            for b in s.sleeping where b.canvas === canvas {
                guard let seen else { late += b.from..<b.from + b.count; continue }
                // A row of a list comes as a whole, also if only its edge shows.
                let (own, row, step) = b.places(), start = row(0)
                var some = 0..<b.count
                if abs(step) > 0.01 {
                    let a = (seen.origin[lazyAxis] - start.origin[lazyAxis]) / step, z = a + seen.size[lazyAxis] / step, one = start.size[lazyAxis] / abs(step) + 1
                    some = some.clamped(to: Int(max(0, min(a, z) - one))..<Int(max(0, max(a, z) + one)) + 1)
                }
                for k in some where shows(row(k), in: seen) {
                    late.append(b.from + k)
                    let r = own(k)
                    if r.origin[lazyAxis] < scroll!.bounds.origin[lazyAxis] - 0.01 { over.append((b.from + k, r.size[lazyAxis], b.proposal)) }
                }
            }
            guard !late.isEmpty else { continue }
            s.wake(late)
            for one in over {
                let now = (s as? any Named)?.node(at: one.at)?.boxes.reduce(0) { $0 + $1.size(one.p)[lazyAxis] } ?? 0
                shift += now - one.was
            }
        }
        if abs(shift) > 0.01, let scroll { var to = scroll.contentOffset; to[lazyAxis] += shift; scroll.contentOffset = to }
    }
}
