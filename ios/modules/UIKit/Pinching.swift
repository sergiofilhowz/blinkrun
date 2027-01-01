import CoreGraphics

// What two fingers are together: how far apart, and how far around each other.

@MainActor protocol TwoFingers: UIGestureRecognizer { func together(_ step: UIGestureRecognizer.Step, _ these: [UITouch], _ t: TimeInterval) }

/// A number that fingers make, and how fast it goes: by a quarter as in its last step, for the rest as in the one before.
@_spi(Modules) public struct Gauge {
    public init() {}
    public private(set) var now: CGFloat = 0, speed: CGFloat = 0
    private var step: CGFloat = 0, time: TimeInterval = 0
    public mutating func starts(_ v: CGFloat, _ t: TimeInterval) { (now, speed, step, time) = (v, 0, 0, t) }
    public mutating func sees(_ v: CGFloat, _ t: TimeInterval) {
        guard t - time > 0.0005 else { now = v; return }
        let fast = (v - now) / (t - time)
        speed = step == 0 ? fast : 0.25 * fast + 0.75 * step
        (now, step, time) = (v, fast, t)
    }
    /// Somebody says what it is now: it goes on from there as fast as it went.
    public mutating func becomes(_ v: CGFloat) { now = v }
}

extension UIGestureRecognizer {
    fileprivate func two() -> (a: CGPoint, b: CGPoint)? { fingers.count >= 2 ? (fingers[0].location(in: nil), fingers[1].location(in: nil)) : nil }
    /// Two fingers have whole points for their middle.
    fileprivate func middle(_ view: UIView?, _ own: CGPoint) -> CGPoint {
        guard let (a, b) = two() else { return own }
        let p = CGPoint(x: ((a.x + b.x) / 2).rounded(.down), y: ((a.y + b.y) / 2).rounded(.down))
        return view?.convert(p, from: nil) ?? p
    }
    /// What is left when these fingers are gone: with none, it is over.
    fileprivate func leaves(_ step: Step, _ these: [UITouch]) {
        guard !fingers.contains(where: { f in !these.contains { $0 === f } }) else { return }
        state = [.began, .changed].contains(state) ? step == .ended ? .ended : .cancelled : .failed
    }
}

@MainActor @preconcurrency open class UIPinchGestureRecognizer: UIGestureRecognizer, TwoFingers {
    /// How far apart they landed, and what of that is 1.
    private var gauge = Gauge(), first: CGFloat = 0, one: CGFloat = 0
    /// It takes eight points to know.
    private static let least: CGFloat = 8
    open var scale: CGFloat {
        get { gauge.now == 0 ? 1 : gauge.now }
        set { one *= scale / newValue; gauge.becomes(newValue) }
    }
    open var velocity: CGFloat { gauge.speed }
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    open override func location(in view: UIView?) -> CGPoint { middle(view, super.location(in: view)) }
    func together(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        func far() -> CGFloat { two().map { hypot($0.a.x - $0.b.x, $0.a.y - $0.b.y) } ?? 0 }
        switch step {
        case .began:
            guard fingers.count >= 2, fingers.count - these.count < 2 else { return }
            if state == .possible { first = far(); gauge.starts(1, t) } else { one = far() / scale }
        case .moved:
            guard fingers.count >= 2 else { return }
            let now = far()
            if state == .possible {
                guard abs(now - first) >= Self.least else { return }
                one = max(0.001, first + (now < first ? -Self.least : Self.least))
                gauge.sees(now / one, t)
                begin(.began)
            } else if [.began, .changed].contains(state) { gauge.sees(now / one, t); state = .changed }
        case .ended, .cancelled: leaves(step, these)
        }
    }
}
@MainActor @preconcurrency open class UIRotationGestureRecognizer: UIGestureRecognizer, TwoFingers {
    private var gauge = Gauge(), first: CGFloat = 0, last: CGFloat = 0
    open var rotation: CGFloat {
        get { gauge.now }
        set { gauge.becomes(newValue) }
    }
    open var velocity: CGFloat { gauge.speed }
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    open override func location(in view: UIView?) -> CGPoint { middle(view, super.location(in: view)) }
    private static let least: CGFloat = 0.107
    func together(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        func angle() -> CGFloat { two().map { atan2($0.b.y - $0.a.y, $0.b.x - $0.a.x) } ?? 0 }
        func way(_ a: CGFloat, _ b: CGFloat) -> CGFloat { let d = b - a; return d - (d / (2 * .pi)).rounded() * 2 * .pi }
        switch step {
        case .began:
            guard fingers.count >= 2, fingers.count - these.count < 2 else { return }
            if state == .possible { first = angle(); gauge.starts(0, t) }
            last = angle()
        case .moved:
            guard fingers.count >= 2 else { return }
            let now = angle()
            if state == .possible {
                let d = way(first, now)
                guard abs(d) >= Self.least else { return }
                last = now
                gauge.sees(d + (d < 0 ? Self.least : -Self.least), t)
                begin(.began)
            } else if [.began, .changed].contains(state) { gauge.sees(gauge.now + way(last, now), t); last = now; state = .changed }
        case .ended, .cancelled: leaves(step, these)
        }
    }
}
