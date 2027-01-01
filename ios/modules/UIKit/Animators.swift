import CoreGraphics
@_spi(Modules) import QuartzCore

// Movements that somebody holds in the hand: they may be stopped on the way, turned round, moved by a finger and let go again.

@_foreign public nonisolated enum UIViewAnimatingState: Int, Sendable { case inactive, active, stopped }
@_foreign public nonisolated enum UIViewAnimatingPosition: Int, Sendable { case end, start, current }
@_foreign public nonisolated enum UITimingCurveType: Int, Sendable { case builtin, cubic, spring, composed }

@MainActor @preconcurrency public protocol UIViewAnimating: NSObjectProtocol {
    var state: UIViewAnimatingState { get }
    var isRunning: Bool { get }
    var isReversed: Bool { get set }
    var fractionComplete: CGFloat { get set }
    func startAnimation()
    func startAnimation(afterDelay delay: TimeInterval)
    func pauseAnimation()
    func stopAnimation(_ withoutFinishing: Bool)
    func finishAnimation(at p: UIViewAnimatingPosition)
}
@MainActor @preconcurrency public protocol UIViewImplicitlyAnimating: UIViewAnimating {
    func addAnimations(_ animation: @escaping () -> Void, delayFactor: CGFloat)
    func addAnimations(_ animation: @escaping () -> Void)
    func addCompletion(_ completion: @escaping (UIViewAnimatingPosition) -> Void)
    func continueAnimation(withTimingParameters: (any UITimingCurveProvider)?, durationFactor: CGFloat)
}
extension UIViewImplicitlyAnimating {
    public func addAnimations(_ animation: @escaping () -> Void, delayFactor: CGFloat) { addAnimations(animation) }
    public func addAnimations(_ animation: @escaping () -> Void) {}
    public func addCompletion(_ completion: @escaping (UIViewAnimatingPosition) -> Void) {}
    public func continueAnimation(withTimingParameters: (any UITimingCurveProvider)?, durationFactor: CGFloat) { startAnimation() }
}

// MARK: How fast when

public protocol UITimingCurveProvider: NSCopying {
    var timingCurveType: UITimingCurveType { get }
    var cubicTimingParameters: UICubicTimingParameters? { get }
    var springTimingParameters: UISpringTimingParameters? { get }
}
public final class UICubicTimingParameters: NSObject, UITimingCurveProvider, @unchecked Sendable {
    public let animationCurve: UIView.AnimationCurve, controlPoint1: CGPoint, controlPoint2: CGPoint
    public let timingCurveType: UITimingCurveType
    public var cubicTimingParameters: UICubicTimingParameters? { self }
    public var springTimingParameters: UISpringTimingParameters? { nil }
    public override init() { (animationCurve, controlPoint1, controlPoint2, timingCurveType) = (.easeInOut, CGPoint(x: 0.25, y: 0.1), CGPoint(x: 0.25, y: 1), .builtin) }
    public init(animationCurve c: UIView.AnimationCurve) {
        let p = CAMediaTimingFunction(name: [.easeInEaseOut, .easeIn, .easeOut, .linear][c.rawValue]).points
        (animationCurve, controlPoint1, controlPoint2, timingCurveType) = (c, CGPoint(x: CGFloat(p.0), y: CGFloat(p.1)), CGPoint(x: CGFloat(p.2), y: CGFloat(p.3)), .builtin)
    }
    public init(controlPoint1 a: CGPoint, controlPoint2 b: CGPoint) { (animationCurve, controlPoint1, controlPoint2, timingCurveType) = (.easeInOut, a, b, .cubic) }
    public func copy(with zone: NSZone?) -> Any { self }
}
public final class UISpringTimingParameters: NSObject, UITimingCurveProvider, @unchecked Sendable {
    public let initialVelocity: CGVector
    let ratio: Double?, body: (mass: Double, stiffness: Double, damping: Double)
    public var timingCurveType: UITimingCurveType { .spring }
    public var cubicTimingParameters: UICubicTimingParameters? { nil }
    public var springTimingParameters: UISpringTimingParameters? { self }
    private init(_ r: Double?, _ b: (Double, Double, Double), _ v: CGVector) { (ratio, body, initialVelocity) = (r, b, v) }
    /// As the system's own go.
    public convenience override init() { self.init(nil, (3, 1000, 500), .zero) }
    public convenience init(dampingRatio r: CGFloat) { self.init(Double(r), (1, 100, 10), .zero) }
    public convenience init(dampingRatio r: CGFloat, initialVelocity v: CGVector) { self.init(Double(r), (1, 100, 10), v) }
    public convenience init(mass m: CGFloat, stiffness k: CGFloat, damping c: CGFloat, initialVelocity v: CGVector) { self.init(nil, (Double(m), Double(k), Double(c)), v) }
    public convenience init(duration d: TimeInterval = 0.5, bounce: CGFloat = 0, initialVelocity v: CGVector = .zero) { let w = 2 * .pi / max(d, 1e-4), z = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce); self.init(nil, (1, w * w, 2 * Double(z) * w), v) }
    /// Its push along the way: an animator moves many things, each along its own.
    var push: Double { Double(initialVelocity.dx != 0 ? initialVelocity.dx : initialVelocity.dy) }
    public var settlingDuration: TimeInterval { let a = CASpringAnimation(); (a.mass, a.stiffness, a.damping, a.initialVelocity) = (body.mass, body.stiffness, body.damping, push); return a.settlingDuration }
    public func copy(with zone: NSZone?) -> Any { self }
}
extension UITimingCurveProvider {
    /// How far it is of 1 after some seconds, if it lasts so long, and how long it lasts in truth: a spring that says what it is made of takes its own time.
    func law(_ d: Double) -> (lasts: Double, at: (Double) -> Double) {
        if let s = springTimingParameters {
            let b = s.body, push = s.push
            if let r = s.ratio { guard d > 0 else { return (0, { _ in 1 }) }; let (k, c, v) = Motion.spring(d, r, push); return (d, { springs($0, mass: 1, stiffness: k, damping: c, push: v) }) }
            return (s.settlingDuration, { springs($0, mass: b.mass, stiffness: b.stiffness, damping: b.damping, push: push) })
        }
        let c = cubicTimingParameters ?? UICubicTimingParameters(), (p, q) = (c.controlPoint1, c.controlPoint2)
        return (d, { d > 0 ? bow(p.x, p.y, q.x, q.y, at: $0 / d) : 1 })
    }
}

// MARK: The animator

@MainActor @preconcurrency open class UIViewPropertyAnimator: NSObject, UIViewImplicitlyAnimating {
    /// What was said at one time: how far it is then, with the rest before it for what came later
    private final class Pace: Meter, @unchecked Sendable {
        weak var animator: UIViewPropertyAnimator?
        let since: Double
        init(_ a: UIViewPropertyAnimator, since: Double) { (animator, self.since) = (a, since) }
        override var part: Double { MainActor.assumeIsolated { animator?.part(since) ?? 1 } }
        override var isMoving: Bool { MainActor.assumeIsolated { animator?.isRunning ?? false } }
    }
    public let timingParameters: (any UITimingCurveProvider)?, delay: TimeInterval = 0
    private let given: Double
    open var duration: TimeInterval { timing.law(given).lasts }
    open var isInterruptible = true, isUserInteractionEnabled = true, isManualHitTestingEnabled = false, pausesOnCompletion = false
    /// Whether a finger moves it evenly, whatever its way of going is
    open var scrubsLinearly = true
    open private(set) var state = UIViewAnimatingState.inactive, isRunning = false
    private var timing: any UITimingCurveProvider { timingParameters ?? UICubicTimingParameters() }
    private var said: [(run: () -> Void, late: Double)] = [], ends: [(UIViewAnimatingPosition) -> Void] = [], paces: [Pace] = [], timer = 0
    /// It goes on by itself: whoever started it may forget it.
    private static var running: [ObjectIdentifier: UIViewPropertyAnimator] = [:]

    public init(duration d: TimeInterval, timingParameters t: any UITimingCurveProvider) { (given, timingParameters) = (d, t); super.init() }
    public convenience init(duration d: TimeInterval, curve c: UIView.AnimationCurve, animations: (() -> Void)? = nil) { self.init(duration: d, timingParameters: UICubicTimingParameters(animationCurve: c)); animations.map { addAnimations($0) } }
    public convenience init(duration d: TimeInterval, controlPoint1 a: CGPoint, controlPoint2 b: CGPoint, animations: (() -> Void)? = nil) { self.init(duration: d, timingParameters: UICubicTimingParameters(controlPoint1: a, controlPoint2: b)); animations.map { addAnimations($0) } }
    public convenience init(duration d: TimeInterval, dampingRatio r: CGFloat, animations: (() -> Void)? = nil) { self.init(duration: d, timingParameters: UISpringTimingParameters(dampingRatio: r)); animations.map { addAnimations($0) } }
    @discardableResult open class func runningPropertyAnimator(withDuration d: TimeInterval, delay: TimeInterval, options o: UIView.AnimationOptions = [], animations: @escaping () -> Void, completion: ((UIViewAnimatingPosition) -> Void)? = nil) -> Self {
        let a = Self(duration: d, timingParameters: UICubicTimingParameters(animationCurve: UIView.AnimationCurve(rawValue: Int(o.rawValue >> 16 & 3))!))
        a.addAnimations(animations)
        completion.map { a.addCompletion($0) }
        if delay > 0 { a.startAnimation(afterDelay: delay) } else { a.startAnimation() }
        return a
    }
    public required init(duration d: TimeInterval, timingParameters t: any UITimingCurveProvider, _ none: Void = ()) { (given, timingParameters) = (d, t); super.init() }

    // MARK: What it does
    open func addAnimations(_ animation: @escaping () -> Void, delayFactor: CGFloat) {
        if state == .inactive { said.append((animation, Double(delayFactor))) } else { let at = Double(fractionComplete); move(animation, since: at + (1 - at) * Double(delayFactor)) }
    }
    open func addAnimations(_ animation: @escaping () -> Void) { addAnimations(animation, delayFactor: 0) }
    open func addCompletion(_ completion: @escaping (UIViewAnimatingPosition) -> Void) { ends.append(completion) }
    private func move(_ body: () -> Void, since: Double) { let p = Pace(self, since: since); paces.append(p); Motion(duration, 0, [], meter: p).run(body, nil) }
    private func wakes() {
        guard state == .inactive else { return }
        state = .active
        let all = said
        said = []
        for one in all { move(one.run, since: one.late) }
    }

    // MARK: How far it is
    /// From where to where it goes now, by which way, since when: and where it stands if it doesn't go.
    private var way: (from: Double, to: Double, lasts: Double, at: (Double) -> Double, since: Double)?, stands = 0.0
    private var seen: Double { guard let w = way else { return stands }; return w.from + (w.to - w.from) * w.at(max(0, Frame.time - w.since)) }
    private func part(_ since: Double) -> Double { since > 0 ? (since < 1 ? max(0, seen - since) / (1 - since) : seen < 1 ? 0 : 1) : seen }
    open var fractionComplete: CGFloat {
        get { max(0, min(1, seen)) }
        set { wakes(); guard state == .active else { return }; halts(); stands = Double(max(0, min(1, newValue))); Frame.ask() }
    }
    open var isReversed = false { didSet { if isReversed != oldValue, isRunning { let left = abs((isReversed ? 0 : 1) - seen); halts(); goes(timing, left * duration) } } }
    private func halts() { stands = seen; way = nil; timer += 1; isRunning = false; Self.running[ObjectIdentifier(self)] = nil }
    private func goes(_ t: any UITimingCurveProvider, _ d: Double) {
        let law = t.law(d)
        (way, isRunning) = ((stands, isReversed ? 0 : 1, law.lasts, law.at, Frame.time), true)
        timer += 1
        let mine = timer
        Self.running[ObjectIdentifier(self)] = self
        Frame.after(law.lasts) { [weak self] in if let self, self.timer == mine { self.arrives() } }
        Frame.ask()
    }
    private func arrives() {
        halts()
        stands = isReversed ? 0 : 1
        if !pausesOnCompletion { ends(at: isReversed ? .start : .end) }
    }
    private func ends(at p: UIViewAnimatingPosition) {
        let all = ends, paces = paces
        (ends, self.paces, state, stands) = ([], [], .inactive, 0)
        for one in paces.reversed() { one.ends(at: p == .end ? 1 : p == .start ? 0 : nil) }
        for f in all { f(p) }
    }

    open func startAnimation() {
        guard state != .stopped, !isRunning else { return }
        let fresh = state == .inactive
        wakes()
        if fresh { stands = isReversed ? 1 : 0 }
        goes(timing, duration * abs((isReversed ? 0 : 1) - stands))
    }
    open func startAnimation(afterDelay d: TimeInterval) {
        guard d > 0 else { return startAnimation() }
        timer += 1
        let mine = timer
        Self.running[ObjectIdentifier(self)] = self
        Frame.after(d) { [weak self] in if let self, self.timer == mine { self.startAnimation() } }
    }
    open func pauseAnimation() { wakes(); if state == .active { halts() } }
    open func continueAnimation(withTimingParameters t: (any UITimingCurveProvider)?, durationFactor k: CGFloat) {
        guard state == .active, !isRunning else { return }
        goes(t ?? timing, k == 0 ? duration * abs((isReversed ? 0 : 1) - stands) : duration * Double(k))
    }
    open func stopAnimation(_ withoutFinishing: Bool) {
        guard state == .active else { return }
        halts()
        if withoutFinishing { ends = []; ends(at: .current) } else { state = .stopped; for p in paces { p.stops() } }
    }
    open func finishAnimation(at p: UIViewAnimatingPosition) { if state == .stopped { ends(at: p) } }
}
