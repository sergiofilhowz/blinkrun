import CoreGraphics

// What two fingers are together: how far apart, and how far around each other.

@MainActor protocol TwoFingers: UIGestureRecognizer { func together(_ step: UIGestureRecognizer.Step, _ these: [UITouch], _ t: TimeInterval) }

/// A number that fingers make, and how fast it goes: by a quarter as in its last step, for the rest as in the one before.
@_spi(Modules) public struct PinchGauge {
    public init() {}
    public private(set) var now: CGFloat = 0, speed: CGFloat = 0
    private var step: CGFloat = 0, time: TimeInterval = 0, began: TimeInterval = 0
    public mutating func starts(_ v: CGFloat, _ t: TimeInterval) { (now, speed, step, time, began) = (v, 0, 0, t, t) }
    public mutating func sees(_ v: CGFloat, _ t: TimeInterval) {
        guard t - time > 0.0005 else { now = v; return }
        let fast = (v - now) / (t - time)
        speed = step == 0 ? fast : 0.25 * fast + 0.75 * step
        (now, step, time) = (v, fast, t)
    }
    /// Somebody says what it is now: it goes on from there as fast as it went, or, as it `begins`, as if it had always been that.
    public mutating func becomes(_ v: CGFloat, begins: Bool = false) {
        if begins, time > began { step = (now - v) / (time - began) }
        now = v
    }
}

extension UIGestureRecognizer {
    fileprivate func two() -> (a: CGPoint, b: CGPoint)? { fingers.count >= 2 ? (fingers[0].location(in: nil), fingers[1].location(in: nil)) : nil }
    /// Two fingers have whole points for their middle; as one of them goes it is where that one was.
    fileprivate func middle(_ view: UIView?, _ own: CGPoint, _ gone: UITouch?) -> CGPoint {
        if let gone, fingers.count > 1 { return gone.location(in: view) }
        guard let (a, b) = two() else { return own }
        let p = CGPoint(x: ((a.x + b.x) / 2).rounded(.down), y: ((a.y + b.y) / 2).rounded(.down))
        return view?.convert(p, from: nil) ?? p
    }
    fileprivate var going: Bool { state == .began || state == .changed }
    /// What is left when these fingers are gone: with none, it is over, and one that stays keeps it as it is.
    fileprivate func leaves(_ step: Step, _ these: [UITouch]) {
        guard !fingers.contains(where: { f in !these.contains { $0 === f } }) else { if going { state = .changed }; return }
        state = going ? step == .ended ? .ended : .cancelled : .failed
    }
}

@MainActor @preconcurrency open class UIPinchGestureRecognizer: UIGestureRecognizer, TwoFingers {
    /// How far apart they landed, and what of that is 1.
    private var gauge = PinchGauge(), first: CGFloat = 0, one: CGFloat = 0
    private weak var gone: UITouch?
    /// It takes eight points to know.
    private static let least: CGFloat = 8
    open var scale: CGFloat {
        get { gauge.now == 0 ? 1 : gauge.now }
        set { one *= scale / newValue; gauge.becomes(newValue, begins: state == .began) }
    }
    open var velocity: CGFloat { gauge.speed }
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    public override init?(coder: NSCoder) { super.init(coder: coder) }
    open override func location(in view: UIView?) -> CGPoint { middle(view, super.location(in: view), gone) }

    // MARK: On what scrolls

    private var scroll: UIScrollView? { (view as? UIScrollView).flatMap { $0.pinchGestureRecognizer === self ? $0 : nil } }
    /// Where they landed, and when.
    private var starts: [(finger: ObjectIdentifier, at: CGPoint)] = [], landed: TimeInterval = 0
    /// Whether one of them has gone ten points, or they have been there for a while.
    var isFar: Bool {
        fingers.contains { f in let p = f.location(in: nil); return starts.contains { $0.finger == ObjectIdentifier(f) && hypot(p.x - $0.at.x, p.y - $0.at.y) >= 10 } } || (fingers.map(\.timestamp).max() ?? 0) - landed >= 0.1
    }
    /// The middle between them, as it is.
    func between(_ view: UIView) -> CGPoint { two().map { view.convert(CGPoint(x: ($0.a.x + $0.b.x) / 2, y: ($0.a.y + $0.b.y) / 2), from: nil) } ?? .zero }
    func together(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        if step == .began {
            if fingers.count == these.count { (starts, landed) = ([], t) }
            starts += these.map { (ObjectIdentifier($0), $0.location(in: nil)) }
        }
        let was = state
        goes(step, these, t)
        guard let scroll, state != .possible, state != .failed else { return }
        scroll.pinched(self, step == .ended && state == .changed && fingers.count - these.count < 2 ? .ended : was == .possible ? .began : state)
    }
    private func goes(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        func far() -> CGFloat { two().map { hypot($0.a.x - $0.b.x, $0.a.y - $0.b.y) } ?? 0 }
        gone = step == .ended && fingers.count > these.count ? these.last : nil
        switch step {
        case .began:
            if state == .possible, fingers.count > 2 { state = .failed }
            guard fingers.count >= 2, fingers.count - these.count < 2 else { return }
            if state == .possible { first = far(); gauge.starts(1, t) } else if going { one = far() / scale; state = .changed }
        case .moved:
            guard fingers.count >= 2 else { if going { state = .changed }; return }
            let now = far()
            if state == .possible {
                guard abs(now - first) >= Self.least else { return }
                one = max(0.001, first + (now < first ? -Self.least : Self.least))
                gauge.sees(now / one, t)
                begin(.began)
            } else if going { gauge.sees(now / one, t); state = .changed }
        case .ended, .cancelled: leaves(step, these)
        }
    }
}
@MainActor @preconcurrency open class UIRotationGestureRecognizer: UIGestureRecognizer, TwoFingers {
    private var gauge = PinchGauge(), first: CGFloat = 0, last: CGFloat = 0, apart: CGFloat = 0
    private weak var gone: UITouch?
    open var rotation: CGFloat {
        get { gauge.now }
        set { gauge.becomes(newValue) }
    }
    open var velocity: CGFloat { gauge.speed }
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    public override init?(coder: NSCoder) { super.init(coder: coder) }
    open override func location(in view: UIView?) -> CGPoint { middle(view, super.location(in: view), gone) }
    /// Five degrees, and more for fingers that come closer or go apart as they turn.
    private func least(_ far: CGFloat) -> CGFloat { .pi / 36 * (1 + abs(far / max(apart, 0.001) - 1).squareRoot()) }
    func together(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        func far() -> CGFloat { two().map { hypot($0.a.x - $0.b.x, $0.a.y - $0.b.y) } ?? 0 }
        func angle() -> CGFloat { two().map { atan2($0.b.y - $0.a.y, $0.b.x - $0.a.x) } ?? 0 }
        func way(_ a: CGFloat, _ b: CGFloat) -> CGFloat { let d = b - a; return d - (d / (2 * .pi)).rounded() * 2 * .pi }
        gone = step == .ended && fingers.count > these.count ? these.last : nil
        switch step {
        case .began:
            if state == .possible, fingers.count > 2 { state = .failed }
            guard fingers.count >= 2, fingers.count - these.count < 2 else { return }
            if state == .possible { (first, apart) = (angle(), far()); gauge.starts(0, t) }
            last = angle()
            if going { state = .changed }
        case .moved:
            guard fingers.count >= 2 else { if going { state = .changed }; return }
            let now = angle()
            if state == .possible {
                let d = way(first, now), least = least(far())
                guard abs(d) >= least else { return }
                last = now
                gauge.sees(d, t)
                gauge.becomes(d < 0 ? d + least : d - least)
                begin(.began)
            } else if going { gauge.sees(gauge.now + way(last, now), t); last = now; state = .changed }
        case .ended, .cancelled: leaves(step, these)
        }
    }
}
