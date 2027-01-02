import UIKit

// What stands over or under the rows of a section in a lazy stack or grid, and stays in sight while the section does.

extension Node {
    /// The section under `top` that it is over or under the rows of
    func bar(under top: Node) -> (of: any Sectioned, isFoot: Bool)? {
        var at: Node = self
        while let up = at.up, up !== top {
            if let s = up as? any Sectioned { if s.isHead(at) { return (s, false) }; if s.isFoot(at) { return (s, true) } }
            at = up
        }
        return nil
    }
}
/// A header or a footer that stays in sight. This box is where it would be, and what is in it where it is.
final class PinBox: Around, Drawn {
    let isFoot: Bool, axis: Axis
    /// The first and the last of the rows of its section: it gives way where they end, and not only where what is at their other end does.
    private weak var first: Box?, last: Box?
    private var ground: Ground?, slid: CGFloat = 0
    init(_ own: Box, _ axis: Axis, isFoot: Bool, _ n: Node) { (self.isFoot, self.axis) = (isFoot, axis); super.init(own, n) }
    /// It is over the rows that go by, if nobody says otherwise.
    override var depth: Double { own.depth == 0 ? 1e-9 : own.depth }
    override func place(_ g: Ground) { ground = g; stand() }
    func look(_ pen: Pen) { pen.live { [weak self] in self?.own.write($0) } }
    private func stand() {
        guard let ground else { return }
        var at = frame.origin
        at[axis] += slid
        own.put(at, proposal, ground, by: self)
    }
    /// It goes where it is to be seen, once all others are in their places and whenever it scrolls.
    func slides() {
        guard let scroll = canvas?.view as? UIScrollView, let first, let last, scroll.bounds.width > 0 else { return }
        let room = scroll.bounds.inset(by: (scroll as? HostingScrollView)?.shown ?? scroll.adjustedContentInset), back = axis == .horizontal && turned
        // Counted from the leading edge
        func from(_ r: CGRect) -> CGFloat { back ? -r.maxX : r.origin[axis] }
        func to(_ r: CGRect) -> CGFloat { back ? -r.minX : r.maxOn(axis) }
        let at = from(frame), long = frame.size[axis]
        let by = isFoot ? min(at, max(from(first.frame), to(room) - long)) - at : max(at, min(to(last.frame) - long, from(room))) - at
        guard abs(by - slid) > 1e-6 else { return }
        slid = by
        stand()
    }
    /// The boxes of a lazy container with those in it that stay in sight.
    static func pinned(_ all: [Box], _ which: PinnedScrollableViews, _ axis: Axis, _ n: Node) -> (all: [Box], pins: [PinBox]) {
        guard !which.isEmpty else { return (all, []) }
        var out = all, pins: [PinBox] = []
        for i in all.indices {
            guard let b = all[i].core.node?.bar(under: n), which.contains(b.isFoot ? .sectionFooters : .sectionHeaders) else { continue }
            let one = PinBox(all[i], axis, isFoot: b.isFoot, n)
            out[i] = one
            pins.append(one)
        }
        for (i, one) in zip(out.indices.filter { out[$0] is PinBox }, pins) {
            guard let s = all[i].core.node?.bar(under: n)?.of else { continue }
            func isIn(_ k: Int) -> Bool { all[k].core.node?.ups().contains { $0 === s } == true && (all[k].core.node?.bar(under: n).map { $0.of !== s || $0.isFoot == one.isFoot } ?? true) }
            var a = i, z = i
            if one.isFoot { while a > 0, isIn(a - 1) { a -= 1 } } else { while z + 1 < all.count, isIn(z + 1) { z += 1 } }
            (one.first, one.last) = (out[a], out[z])
        }
        return (out, pins)
    }
}
