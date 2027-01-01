import CoreGraphics
@_spi(Modules) import QuartzCore

// What goes with a finger that carries something: a picture of what was taken up, a little larger and with a shadow, and a sign of
// what would become of it where it is. Measured on Apple's simulator (iOS 27.2).

/// A picture that a finger carries: how large it is, what throws its shadow if that isn't all of it, and itself from its corner on, by
/// how much it has left its place. Words don't grow.
@_spi(Modules) public struct DragPicture {
    public let size: CGSize, shape: CGPath?, grows: Bool, paint: (DisplayList, CGFloat, CGFloat) -> Void
    public init(size: CGSize, shape: CGPath? = nil, grows: Bool = true, paint: @escaping (DisplayList, CGFloat, CGFloat) -> Void) { (self.size, self.shape, self.grows, self.paint) = (size, shape, grows, paint) }
    /// A tenth larger when it is taken up, and no more than 12 points.
    fileprivate var full: CGFloat { grows ? min(1.1, 1 + 12 / max(1, size.width, size.height)) : 1 }
    /// It fills `r`, whatever its own size is.
    fileprivate func write(into list: DisplayList, _ r: CGRect, _ opacity: CGFloat, _ scale: CGFloat, off: CGFloat = 1) {
        guard opacity > 0, size.width > 0, size.height > 0 else { return }
        list.save()
        list.transform(placed(r))
        if opacity < 1 { list.layer(opacity: opacity) }
        paint(list, scale, off)
        if opacity < 1 { list.restore() }
        list.restore()
    }
    fileprivate func placed(_ r: CGRect) -> CGAffineTransform { CGAffineTransform(a: r.width / size.width, b: 0, c: 0, d: r.height / size.height, tx: r.minX, ty: r.minY) }
}

@MainActor final class DragFigure {
    /// Those that are seen: the one under the finger, and what was let go and is still on its way.
    private static var all: [DragFigure] = []
    private enum Way { case held, taken, back, lost }
    private let first: DragPicture, home: CGPoint, traits: UITraitCollection
    /// How far from its middle the finger took it.
    private let hold: CGPoint
    private var second: DragPicture?
    private var caret: (at: CGRect, ink: CGColor)?, spot: CGRect?, rest: CGRect?
    private var way = Way.held, since = Frame.time, mid: CGPoint, grown: CGFloat = 0, carried = false
    /// How much of the way it has gone to where the finger carries it, and to the app's own picture if there is one; how much of the sign is seen, and where, which comes a little late.
    private var turned = Chase(0, 24), signed = Chase(0, 18), x: Chase, y: Chase, sign = UIDropOperation.cancel

    init(_ p: DragPicture, _ r: CGRect, _ finger: CGPoint, _ t: UITraitCollection) {
        (first, home, mid, traits) = (p, CGPoint(x: r.midX, y: r.midY), CGPoint(x: r.midX, y: r.midY), t)
        hold = CGPoint(x: finger.x - r.midX, y: finger.y - r.midY)
        (x, y) = (Chase(r.midX, 18), Chase(r.midY, 18))
        Self.all.append(self)
        Frame.ask()
    }
    func begins(_ p: DragPicture?) { (carried, second) = (true, p); turned.go(1); Frame.ask() }
    func goes(_ by: CGPoint) { mid = CGPoint(x: home.x + by.x, y: home.y + by.y); x.go(mid.x); y.go(mid.y); Frame.ask() }
    func says(_ o: UIDropOperation) {
        let on = o == .copy || o == .forbidden
        if on { sign = o }
        if (signed.to == 1) != on { signed.go(on ? 1 : 0); Frame.ask() }
    }
    /// It is let go, and somebody has it.
    func sinks() { lets(.taken) }
    /// Words come to rest where they are in a text: the caret first, and then those that have come there.
    func sinks(at caret: CGRect) { spot = caret }
    /// It comes to rest on a cell of a list, which is seen in its place from then on.
    func rests(on r: CGRect) { seat = r }
    private var seat: CGRect?
    func rests(in words: CGRect) { rest = words.insetBy(dx: -15, dy: -9.7) }
    /// Where words would go, if they were let go now.
    func marks(_ caret: CGRect?, _ ink: CGColor) { if caret != self.caret?.at { self.caret = caret.map { ($0, ink) }; Frame.ask() } }
    /// It is let go, and nobody has it: it goes back to where it was, and a picture of the app's own goes out where it is.
    func returns() { lets(second == nil ? .back : .lost) }
    private func lets(_ w: Way) { (grown, way, since, carried) = (sprung(Frame.time - since, 0.44, 0.7), w, Frame.time, false); Frame.ask() }
    /// Something else is there in its place.
    func ends() { Self.all.removeAll { $0 === self }; Frame.ask() }

    private func sprung(_ t: Double, _ response: Double, _ damping: Double) -> CGFloat {
        let w = 2 * Double.pi / response
        return CGFloat(springs(t, mass: 1, stiffness: w * w, damping: 2 * damping * w, push: 0))
    }
    static func write(into list: DisplayList, scale: CGFloat) {
        all.removeAll { $0.way != .held && Frame.time - $0.since > ($0.spot == nil ? 0.8 : 1) }
        for one in all { one.write(list, scale) }
    }
    private func write(_ list: DisplayList, _ scale: CGFloat) {
        let t = Frame.time - since
        var up = grown, opacity: CGFloat = 1, mid = mid, off = min(1, up)
        switch way {
        case .held:
            up = sprung(t, 0.44, 0.7)
            off = min(1, up)
            opacity = carried ? 0.8 : 1
            if t < 1 { Frame.moves = true }
        case .taken, .lost: Frame.moves = true
        case .back:
            let p = sprung(t, 0.51, 0.9)
            up *= 1 - p
            off = max(0, 1 - sprung(t, 0.72, 0.85))
            mid = CGPoint(x: mid.x + (home.x - mid.x) * p, y: mid.y + (home.y - mid.y) * p)
            if turned.to != 0 { turned.go(0) }
            Frame.moves = true
        }
        if way == .held, let c = caret { list.fill(.rounded(CGRect(x: c.at.minX - 1, y: c.at.minY, width: 2, height: c.at.height), 1, smooth: false), .color(c.ink)) }
        let gone = turned.now(), p = second == nil ? 0 : gone, one = 1 + (first.full - 1) * up, two = 1 + ((second?.full ?? 1) - 1) * up
        // The app's own picture lies over the finger. Of the view's the finger keeps the point that it took.
        if second != nil { mid = CGPoint(x: mid.x + hold.x * p, y: mid.y + (hold.y - 16.2) * p) } else { mid = CGPoint(x: mid.x - hold.x * (one - 1) * gone, y: mid.y - hold.y * (one - 1) * gone) }
        func around(_ s: CGSize, _ k: CGFloat) -> CGRect { CGRect(x: mid.x - s.width * k / 2, y: mid.y - s.height * k / 2, width: s.width * k, height: s.height * k) }
        func between(_ a: CGRect, _ b: CGRect, _ p: CGFloat) -> CGRect { CGRect(x: a.minX + (b.minX - a.minX) * p, y: a.minY + (b.minY - a.minY) * p, width: max(0, a.width + (b.width - a.width) * p), height: max(0, a.height + (b.height - a.height) * p)) }
        let large = around(first.size, one), small = second.map { around($0.size, two) } ?? large
        var r = between(large, small, p), a = around(first.size, one * (1 + (small.width / max(1, large.width) - 1) * p)), b = second.map { around($0.size, two * (1 + 0.21 * (1 - p))) } ?? a
        if way == .taken || way == .lost {
            var to: CGRect
            if let seat {
                let p = sprung(t, 0.4, 1)
                to = between(r, seat, p)
                up *= 1 - p
                opacity = t < 0.4 ? 1 : max(0, 1 - (t - 0.4) / 0.08)
            } else if let spot {
                // It goes to the caret until the words are there, and fades over them.
                let at = CGRect(x: spot.midX - 15, y: spot.midY - 16.5, width: 30, height: 33), late = t - 0.24
                to = between(r, at, sprung(min(t, 0.24), 0.45, 1))
                if late > 0 {
                    if let rest { to = between(to, rest, sprung(late, 0.51, 1)) }
                    opacity = max(0, 1 - sprung(late, 0.72, 0.85))
                }
            } else {
                let end = way == .lost ? 1.48 : 1 / 3 / (p < 0.5 ? first : second ?? first).full, k = 1 + (end - 1) * sprung(t, 0.51, 1)
                to = r.insetBy(dx: r.width * (1 - k) / 2, dy: r.height * (1 - k) / 2)
                opacity = max(0, 1 - sprung(t, 0.72, 0.85))
            }
            let (x, y) = (to.width / max(1, r.width), to.height / max(1, r.height)), old = r
            func moved(_ q: CGRect) -> CGRect { CGRect(x: to.minX + (q.minX - old.minX) * x, y: to.minY + (q.minY - old.minY) * y, width: q.width * x, height: q.height * y) }
            (r, a, b) = (to, moved(a), moved(b))
        }
        if opacity < 1 { list.layer(opacity: opacity) }
        // Nothing of the shadow is seen where the picture is clear.
        var under = Outline.rect(r)
        if let (shown, at) = p < 0.5 ? (first, a) : second.map({ ($0, b) }), let s = shown.shape?.copy(using: [shown.placed(at)]) { under = .path(s) }
        let shade = max(0, min(1, up))
        list.shadow(under, CGSize(width: 0, height: 1), sigma: 3.5, CGColor(gray: 0, alpha: 0.18 * shade), hollow: true)
        list.shadow(under, .zero, sigma: 20, CGColor(gray: 0, alpha: 0.2 * shade), hollow: true)
        first.write(into: list, a, 1 - p, scale, off: off)
        second?.write(into: list, b, p, scale)
        if opacity < 1 { list.restore() }
        guard way == .held, carried else { return }
        let s = signed.now(), at = CGPoint(x: x.now() + r.maxX - self.mid.x, y: y.now() + r.minY - self.mid.y)
        if s > 0.004 { mark(list, at, s) }
    }
    /// A plus for what would be copied, and a bar through a ring for what nobody may have there.
    private func mark(_ list: DisplayList, _ at: CGPoint, _ s: CGFloat) {
        let k = 0.2 + 0.8 * s, white = CGColor(gray: 1, alpha: 1)
        func disc(_ r: CGFloat) -> Outline { .ellipse(CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)) }
        func line(_ a: CGPoint, _ b: CGPoint, _ width: CGFloat, _ cap: CGLineCap) {
            let p = CGMutablePath()
            p.move(to: a); p.addLine(to: b)
            list.stroke(.path(p), .color(white), ListLine(width, cap: cap))
        }
        list.save()
        list.transform(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: at.x, ty: at.y))
        if s < 1 { list.layer(opacity: s) }
        list.fill(disc(12.5), .color(white))
        list.fill(disc(11.5), .color(Looks.ink(sign == .copy ? .systemGreen : .systemGray, traits)))
        if sign == .copy {
            line(CGPoint(x: -5.5, y: 0), CGPoint(x: 5.5, y: 0), 2.3, .round)
            line(CGPoint(x: 0, y: -5.5), CGPoint(x: 0, y: 5.5), 2.3, .round)
        } else {
            list.stroke(disc(7.05), .color(white), ListLine(1.9))
            line(CGPoint(x: -4.9, y: -4.9), CGPoint(x: 4.9, y: 4.9), 1.7, .butt)
        }
        if s < 1 { list.restore() }
        list.restore()
    }
}
