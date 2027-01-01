@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// A row of a list on its way to another place, under a finger: by its handle while the list is edited, and after a long press
// otherwise. Measured on Apple's simulator (iOS 27.2).

/// The finger that takes a row up.
final class RowHold: UILongPressGestureRecognizer {
    var told: ((RowHold) -> Void)?
    override var state: State { didSet { if state != .possible, state != .failed { told?(self) } } }
}
/// What lies over all else while a row is carried: its picture, a little larger, with a shadow.
final class Platter: UIView {
    weak var carry: Carry?
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { carry?.paint(Pen(list: list, scale: scale), on: self) }
}

@MainActor final class Carry: NSObject, UIGestureRecognizerDelegate {
    private weak var list: ListNode?
    private let grip = RowHold(target: nil, action: nil), press = RowHold(target: nil, action: nil)
    /// The row that is carried, and that it is over for the finger.
    private var key: ObjectIdentifier?, falls: Double?
    /// The rows that it may stand between, as they were when it was taken up, and the place among them that it has now.
    private var rows: [(key: ObjectIdentifier, frame: CGRect, first: Bool, last: Bool, at: Int)] = [], from = 0, to = 0
    private var start = CGPoint.zero, way = CGPoint.zero, moved = false
    /// How much of it is taken up, how opaque it is, and how far the others are from where they stood.
    private var lift = Chase(0, 17.952), share = Chase(1), aside: [ObjectIdentifier: Chase] = [:]
    private var platter: Platter?

    init(_ l: ListNode) {
        list = l
        super.init()
        for g in [grip, press] {
            g.delegate = self
            g.told = { [weak self] in self?.follow($0) }
            l.scroll?.addGestureRecognizer(g)
        }
        grip.minimumPressDuration = 0
    }
    private func row(_ k: ObjectIdentifier) -> RowBox? { list?.rows.first { $0.key == k } }
    private func row(at p: CGPoint) -> RowBox? { list?.rows.first { p.y >= $0.frame.minY && p.y < $0.frame.maxY } }
    private func paints() { list?.scroll?.setNeedsDisplay(); platter?.setNeedsDisplay() }

    // MARK: Fingers

    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let list, let v = list.scroll, list.env.isEnabled, key == nil || falls != nil else { return false }
        let p = g.location(in: v)
        guard let row = row(at: p), row.deeds.moves, row.place != nil else { return false }
        if g === grip { return list.edits && row.handle.map { $0.insetBy(dx: -16, dy: -30).contains(p) } == true }
        // A menu comes by the same press.
        return !list.edits && !row.says("contextMenu")
    }
    private func follow(_ g: RowHold) {
        guard let v = list?.scroll else { return }
        let p = g.location(in: v)
        switch g.state {
        case .began: take(p)
        case .changed:
            way = CGPoint(x: p.x - start.x, y: p.y - start.y)
            if !moved, way != .zero { moved = true; share.go(0.8) }
            settle()
        case .ended: drop(moves: true)
        default: drop(moves: false)
        }
        paints()
    }
    private func take(_ p: CGPoint) {
        guard let list, let one = row(at: p), let spot = one.place else { return }
        end()
        // Those that aren't built yet stand nowhere.
        rows = list.rows.compactMap { r in r.frame.height > 0 ? r.place.flatMap { $0.of === spot.of ? (r.key, r.frame, r.first, r.last, $0.at) : nil } : nil }
        guard let i = rows.firstIndex(where: { $0.key == one.key }) else { rows = []; return }
        (key, from, to, start, way, moved) = (one.key, i, i, p, .zero, false)
        (lift, share) = (Chase(list.edits ? 1 : 0, 17.952), Chase(list.edits ? 0.8 : 1))
        lift.go(1)
        if let w = list.scroll?.window {
            let over = Platter(frame: w.bounds)
            (over.carry, over.isUserInteractionEnabled, over.backgroundColor) = (self, false, nil)
            w.addSubview(over)
            platter = over
        }
    }
    /// From one row to the next, with what is between them.
    private var step: CGFloat {
        let i = from + 1 < rows.count ? from : from - 1
        return i < 0 ? 0 : from + 1 < rows.count ? rows[i + 1].frame.minY - rows[i].frame.minY : rows[from].frame.maxY - rows[i].frame.maxY
    }
    /// How far a row makes room.
    private func room(_ i: Int) -> CGFloat { from < i && i <= to ? -step : to <= i && i < from ? step : 0 }
    /// Where the top of the one that is carried would be at a place.
    private func top(_ i: Int) -> CGFloat { i == from ? rows[i].frame.minY : i > from ? rows[i].frame.maxY - rows[from].frame.height : rows[i].frame.minY }
    /// It belongs to the nearest place, and the others make room.
    private func settle() {
        guard key != nil, falls == nil, !rows.isEmpty else { return }
        let y = rows[from].frame.minY + way.y
        to = rows.indices.min { abs(top($0) - y) < abs(top($1) - y) }!
        for (i, r) in rows.enumerated() where i != from {
            var c = aside[r.key] ?? Chase(0, 20.944)
            c.go(room(i))
            aside[r.key] = c
        }
    }
    /// It goes where there is room for it. The list is told, and has the rows in their new order from then on.
    private func drop(moves: Bool) {
        guard let key, falls == nil, let list else { return }
        if !moves { to = from; way.y = 0; settle() }
        falls = Frame.time
        share.put(1)
        var seen: [ObjectIdentifier: CGFloat] = [:]
        for r in rows where r.key != key { seen[r.key] = r.frame.minY + (aside[r.key]?.now() ?? 0) }
        let before = rows[from].frame, last = CGPoint(x: before.minX + way.x, y: before.minY + way.y)
        if to != from, let f = row(key)?.deeds.move { f(IndexSet(integer: rows[from].at), to > from ? rows[to].at + 1 : rows[to].at) }
        list.host?.settled { [weak self] in
            guard let self, let list = self.list, self.falls != nil else { return }
            for r in list.rows { if let y = seen[r.key] { var c = self.aside[r.key] ?? Chase(0, 20.944); c.put(y - r.frame.minY); c.go(0); self.aside[r.key] = c } }
            self.rows = []
            guard let one = self.row(key) else { return self.end() }
            (self.start, self.way) = (one.frame.origin, CGPoint(x: last.x - one.frame.minX, y: last.y - one.frame.minY))
            self.paints()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in MainActor.assumeIsolated { if let self, self.key == key, let t = self.falls, Frame.time - t >= 0.54 { self.end() } } }
    }
    func end() {
        platter?.removeFromSuperview()
        (key, falls, platter, rows) = (nil, nil, nil, [])
        aside = aside.filter { !$0.value.rests }
        paints()
    }

    // MARK: Pictures

    /// How far it is on its way down, from 0 to 1.
    private var fallen: CGFloat { CGFloat(UnitCurve.easeInOut.value(at: Double(passed(0.42)))) }
    /// The part of so many seconds that is over since the finger let go.
    private func passed(_ s: Double) -> CGFloat { falls.map { CGFloat(min(1, max(0, (Frame.time - $0) / s))) } ?? 0 }
    var isOn: Bool { key != nil || !aside.isEmpty }
    /// A row of the list itself.
    func look(_ r: RowBox, _ pen: Pen) {
        if r.key == key {
            // It stays half where it was until the first of the others makes room, and is there again as it comes down.
            if falls != nil { Frame.moves = true }
            let part = falls == nil ? to == from && !aside.values.contains { !$0.rests } ? 0.5 : 0 : fallen
            guard part > 0 else { return }
            var p = pen
            p.fade *= part
            p.layer { r.face($0, first: r.first, last: r.last, lined: falls != nil) }
            return
        }
        let y = aside[r.key]?.now() ?? 0
        var (first, last) = (r.first, r.last)
        // Who stands where the first stood has its corners.
        if let i = rows.firstIndex(where: { $0.key == r.key }) { let n = from < i && i <= to ? i - 1 : to <= i && i < from ? i + 1 : i; (first, last) = (rows[n].first, rows[n].last) }
        pen.list.save()
        pen.list.transform(CGAffineTransform(translationX: 0, y: y))
        r.face(pen, first: first, last: last, lined: true)
        pen.list.restore()
        if falls == nil, key == nil, aside[r.key]?.rests == true { aside[r.key] = nil }
    }
    fileprivate func paint(_ pen: Pen, on over: UIView) {
        guard let key, let r = row(key), let v = list?.scroll else { return }
        let up = lift.now(), down = fallen, o = v.convert(CGPoint.zero, to: over), f = r.frame, k = 1 + 12 / f.width * up * (1 - down), list = pen.list
        list.save()
        // Its middle is where the finger has it, whatever its size.
        list.transform(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: o.x + way.x * (1 - down) + f.midX * (1 - k), ty: o.y + way.y * (1 - down) + f.midY * (1 - k)))
        // The shadow deepens as it is let go, and takes longer to go than what throws it.
        let black = CGColor(gray: 0, alpha: falls == nil ? 0.2 * up * share.now() : 0.33 * up * (1 - passed(0.55)))
        list.shadow(.rect(f), CGSize(width: 0, height: 1), sigma: 3, black, hollow: true)
        list.shadow(.rect(f), .zero, sigma: 19, black, hollow: true)
        list.layer(opacity: share.now() * (1 - down))
        // Its round corners go as it is taken up.
        if r.first || r.last, up < 0.99 { r.face(pen, first: r.first, last: r.last, lined: false) }
        list.layer(opacity: r.first || r.last ? min(1, up) : 1)
        r.face(pen, first: false, last: false, lined: false)
        list.restore()
        list.restore()
        list.restore()
    }
}
