import UIKit

// Lazy stacks, grids and lists: only the elements that show have a view. One that hasn't shown yet is a box as long as those
// that have are, on average, and it gets its view when it comes into sight.

@MainActor protocol Lazy: Node {
    /// The box that the elements are in.
    var lazyBox: Box? { get }
    var lazyAxis: Axis { get }
    /// Those under it that may have elements without a view, as of the last change of the tree.
    var sleepers: (at: Int, all: [any Sleeper])? { get set }
}
/// A node that has elements without a view.
@MainActor protocol Sleeper: Node {
    var sleeping: [LateBox] { get }
    func wake(_ i: [Int])
    func guess(_ p: ProposedViewSize) -> CGSize
}
final class LateBox: Box {
    let index: Int, name: AnyHashable
    init(_ i: Int, _ name: AnyHashable, _ n: Node) { (index, self.name) = (i, name); super.init(n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { (node as? any Sleeper)?.guess(p) ?? .zero }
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
}
extension Lazy {
    /// Whether what `n` shows is out of sight. What stands for many rows, as a modifier of all of them does, never is as a whole.
    func hides(_ n: Node) -> Bool {
        guard n.boxes.count < 2, let canvas = lazyBox?.canvas, let scroll = canvas.view as? UIScrollView, let mine = (self as? ListNode)?.row(of: n) ?? n.lone(under: self), mine.canvas === canvas else { return false }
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
            // A row of a list comes as a whole, also if only its edge shows.
            let list = self as? ListNode, late = s.sleeping.filter { b in b.canvas === canvas && (seen.map { shows((list?.row(late: b) ?? b).frame, in: $0) } ?? true) }
            guard !late.isEmpty else { continue }
            s.wake(late.map(\.index))
            guard seen != nil else { continue }
            for b in late where b.frame.origin[lazyAxis] < scroll!.bounds.origin[lazyAxis] - 0.01 {
                let now = (s as? any Named)?.node(at: b.index)?.boxes.reduce(0) { $0 + $1.size(b.proposal)[lazyAxis] } ?? 0
                shift += now - b.frame.size[lazyAxis]
            }
        }
        if abs(shift) > 0.01, let scroll { var to = scroll.contentOffset; to[lazyAxis] += shift; scroll.contentOffset = to }
    }
}
