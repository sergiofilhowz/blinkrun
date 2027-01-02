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

public protocol UITimingCurveProvider: NSCoding, NSCopying {
    var timingCurveType: UITimingCurveType { get }
    var cubicTimingParameters: UICubicTimingParameters? { get }
    var springTimingParameters: UISpringTimingParameters? { get }
}
public final class UICubicTimingParameters: NSObject, UITimingCurveProvider, @unchecked Sendable {
    public init?(coder: NSCoder) { unready("a curve of a motion out of an archive") }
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
    public func copy(with zone: NSZone?) -> Any { timingCurveType == .cubic ? UICubicTimingParameters(controlPoint1: controlPoint1, controlPoint2: controlPoint2) : UICubicTimingParameters(self) }
    private init(_ o: UICubicTimingParameters) { (animationCurve, controlPoint1, controlPoint2, timingCurveType) = (o.animationCurve, o.controlPoint1, o.controlPoint2, o.timingCurveType) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? UICubicTimingParameters).map { $0.timingCurveType == timingCurveType && $0.animationCurve == animationCurve && $0.controlPoint1 == controlPoint1 && $0.controlPoint2 == controlPoint2 } ?? false }
    public override var hash: Int { Int(controlPoint1.x * 1000) ^ Int(controlPoint2.y * 1000) }
}
public final class UISpringTimingParameters: NSObject, UITimingCurveProvider, @unchecked Sendable {
    public init?(coder: NSCoder) { unready("a curve of a motion out of an archive") }
    public let initialVelocity: CGVector
    let ratio: Double?, body: (mass: Double, stiffness: Double, damping: Double)
    public var timingCurveType: UITimingCurveType { .spring }
    public var cubicTimingParameters: UICubicTimingParameters? { nil }
    public var springTimingParameters: UISpringTimingParameters? { self }
    private init(_ r: Double?, _ b: (Double, Double, Double), _ v: CGVector) { (ratio, body, initialVelocity) = (r, b, v) }
    /// As the system's own go.
    public convenience override init() { self.init(nil, (3, 1000, 500), .zero) }
    var isSystems: Bool { ratio == nil && body == (3, 1000, 500) && initialVelocity == .zero }
    public convenience init(dampingRatio r: CGFloat) { self.init(Double(r), (1, 100, 10), .zero) }
    public convenience init(dampingRatio r: CGFloat, initialVelocity v: CGVector) { self.init(Double(r), (1, 100, 10), v) }
    public convenience init(mass m: CGFloat, stiffness k: CGFloat, damping c: CGFloat, initialVelocity v: CGVector) { self.init(nil, (Double(m), Double(k), Double(c)), v) }
    public convenience init(duration d: TimeInterval = 0.5, bounce: CGFloat = 0, initialVelocity v: CGVector = .zero) { let w = 2 * .pi / max(d, 1e-4), z = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce); self.init(nil, (1, w * w, 2 * Double(z) * w), v) }
    /// Its push along the way: an animator moves many things, each along its own.
    var push: Double { Double(initialVelocity.dx != 0 ? initialVelocity.dx : initialVelocity.dy) }
    public var settlingDuration: TimeInterval { let a = CASpringAnimation(); (a.mass, a.stiffness, a.damping, a.initialVelocity) = (body.mass, body.stiffness, body.damping, push); return a.settlingDuration }
    public func copy(with zone: NSZone?) -> Any { UISpringTimingParameters(ratio, body, initialVelocity) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? UISpringTimingParameters).map { $0.ratio == ratio && $0.body == body && $0.initialVelocity == initialVelocity } ?? false }
    public override var hash: Int { Int((ratio ?? body.damping) * 1000) }
}
/// Which part of a push counts: that across, that down, or all of it, for what isn't a place.
enum PushAxis { case x, y, whole }
extension UITimingCurveProvider {
    /// How far it is of 1 after some seconds, if it lasts so long, and how long it lasts in truth: a spring that says what it is made of takes its own time.
    func law(_ d: Double, _ axis: PushAxis = .whole) -> (lasts: Double, at: (Double) -> Double) {
        if let s = springTimingParameters {
            let b = s.body, push = axis == .x ? Double(s.initialVelocity.dx) : axis == .y ? Double(s.initialVelocity.dy) : s.push
            if let r = s.ratio {
                guard d > 0 else { return (0, { _ in 1 }) }
                // Measured: a place goes by the stiffer of the springs that are found for its two pushes, and whatever else by that for the one across.
                let v = s.initialVelocity, one = Motion.spring(d, r, Double(axis == .whole ? s.push : v.dx)), other = axis == .whole ? one : Motion.spring(d, r, Double(v.dy)), (k, c, _) = one.0 >= other.0 ? one : other
                return (d, { springs($0, mass: 1, stiffness: k, damping: c, push: push) })
            }
            return (s.isSystems ? 0.5058 : s.settlingDuration, { springs($0, mass: b.mass, stiffness: b.stiffness, damping: b.damping, push: push) })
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
        let since: Double, axis: PushAxis
        init(_ a: UIViewPropertyAnimator, since: Double, _ x: PushAxis = .whole) { (animator, self.since, axis) = (a, since, x) }
        override var part: Double { MainActor.assumeIsolated { animator?.part(since, axis) ?? 1 } }
        override var isMoving: Bool { MainActor.assumeIsolated { animator?.isRunning ?? false } }
        override func lost() { MainActor.assumeIsolated { animator?.loses() } }
    }
    public let timingParameters: (any UITimingCurveProvider)?, delay: TimeInterval = 0
    let given: Double
    open var duration: TimeInterval { timing.law(given).lasts }
    open var isInterruptible = true, isUserInteractionEnabled = true, isManualHitTestingEnabled = false, pausesOnCompletion = false
    /// Whether a finger moves it evenly, whatever its way of going is
    open var scrubsLinearly = true
    open private(set) var state = UIViewAnimatingState.inactive, isRunning = false
    private var timing: any UITimingCurveProvider { timingParameters ?? UICubicTimingParameters() }
    private var said: [(run: () -> Void, late: Double)] = [], ends: [(UIViewAnimatingPosition) -> Void] = [], paces: [Pace] = [], timer = 0
    private static let over = UIViewAnimatingState(rawValue: 5)!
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
    public init(duration d: TimeInterval, timingParameters t: any UITimingCurveProvider, _ none: Void = ()) { (given, timingParameters) = (d, t); super.init() }

    // MARK: What it does
    open func addAnimations(_ animation: @escaping () -> Void, delayFactor: CGFloat) {
        if state == .inactive || state == Self.over { said.append((animation, Double(delayFactor))) } else { let at = Double(fractionComplete); move(animation, since: at + (1 - at) * Double(delayFactor)) }
    }
    open func addAnimations(_ animation: @escaping () -> Void) { addAnimations(animation, delayFactor: 0) }
    open func addCompletion(_ completion: @escaping (UIViewAnimatingPosition) -> Void) { ends.append(completion) }
    /// What is due is done before and after its blocks.
    open var flushUpdates = false
    private func move(_ body: () -> Void, since: Double) {
        let p = Pace(self, since: since), m = Motion(duration, 0, flushUpdates ? .flushUpdates : [], meter: p)
        m.held = isInterruptible && !isManualHitTestingEnabled ? .seen : .going
        paces.append(p)
        if let v = timing.springTimingParameters?.initialVelocity, v != .zero { let both = (Pace(self, since: since, .x), Pace(self, since: since, .y)); m.axes = both; paces += [both.0, both.1] }
        m.run(body, nil)
    }
    private func wakes() {
        guard state == .inactive else { return }
        state = .active
        let all = said
        said = []
        for one in all { move(one.run, since: one.late) }
    }

    // MARK: How far it is
    // Measured: while it goes, its fraction is that of its time, and what is seen is where its curve is then. Held, the fraction is how
    // far all is seen to be, if it scrubs evenly. When it goes on, it does so from the time at which its curve is just there.
    /// From which part of its time, forwards or back, as how long, by which curve, since when
    private var way: (from: Double, back: Bool, lasts: Double, by: any UITimingCurveProvider, since: Double, out: Double?)?
    /// Where it stands if it doesn't go: a part of the way, or of the time if it doesn't scrub evenly
    private var stands = 0.0, isEven = true
    /// The part of its time that is over
    private var time: Double { guard let w = way else { return stands }; return max(0, min(1, w.from + (w.back ? -1 : 1) * (w.lasts > 0 ? max(0, Frame.time - w.since) / w.lasts : 1))) }
    private func at(_ t: Double, _ by: any UITimingCurveProvider, _ axis: PushAxis) -> Double { if t <= 0 { return 0 }; if t >= 1 { return 1 }; let l = by.law(duration, axis); return l.at(t * l.lasts) }
    private func part(_ since: Double, _ axis: PushAxis = .whole) -> Double {
        let t = time, u = since > 0 ? since < 1 ? max(0, t - since) / (1 - since) : t < 1 ? 0 : 1 : t
        guard let w = way else { return isEven ? u : at(u, timing, axis) }
        // Another spring takes it from where it stands.
        if let out = w.out { let p = (w.back ? t <= 0 : t >= 1) ? 1 : w.by.law(w.lasts * (w.back ? out : 1 - out), axis).at(max(0, Frame.time - w.since)); return w.back ? out * (1 - p) : out + (1 - out) * p }
        return at(u, w.by, axis)
    }
    /// When a curve is there, for the first time
    private func when(_ p: Double, _ by: any UITimingCurveProvider) -> Double {
        if p <= 0 || p >= 1 { return max(0, min(1, p)) }
        var a = 0.0, b = 1.0
        if by.springTimingParameters != nil { let n = 200; b = Double((1...n).first { at(Double($0) / Double(n), by, .whole) >= p } ?? n) / Double(n); a = b - 1 / Double(n) }
        for _ in 0..<40 { let m = (a + b) / 2; if at(m, by, .whole) < p { a = m } else { b = m } }
        return (a + b) / 2
    }
    open var fractionComplete: CGFloat {
        get { state == .stopped || paces.isEmpty && way == nil && said.isEmpty ? 0 : max(0, min(1, isReversed ? 1 - time : time)) }
        set { if state == .inactive, said.isEmpty { return }; wakes(); guard state == .active else { return }; halts(); let f = Double(max(0, min(1, newValue))); stands = isReversed ? 1 - f : f; isEven = scrubsLinearly; Frame.ask() }
    }
    open var isReversed = false { didSet { if isReversed != oldValue, let w = way { let t = time, p = part(0); way = nil; if w.out != nil || w.by.springTimingParameters != nil { springs(w.by, p, w.lasts) } else { goes(w.by, from: t, lasts: w.lasts) } } } }
    private func halts() {
        guard way != nil else { return }
        let even = scrubsLinearly || way!.out != nil
        (stands, isEven) = (even ? part(0) : time, even)
        way = nil
        timer += 1
        isRunning = false
        Self.running[ObjectIdentifier(self)] = nil
    }
    private func goes(_ by: any UITimingCurveProvider, from t: Double, lasts: Double, out: Double? = nil, after: Double = 0) {
        way = (t, isReversed, lasts, by, Frame.time + after, out)
        isRunning = true
        timer += 1
        let mine = timer
        Self.running[ObjectIdentifier(self)] = self
        Frame.after(after + (isReversed ? t : 1 - t) * lasts) { [weak self] in if let self, self.timer == mine { self.arrives() } }
        Frame.ask()
    }
    private func arrives() {
        if pausesOnCompletion, !isInterruptible { refuses() }
        halts()
        (stands, isEven) = (isReversed ? 0 : 1, true)
        if !pausesOnCompletion { ends(at: isReversed ? .start : .end, goes: true) }
    }
    /// Nor is one held any longer whose views are gone: measured.
    private func loses() { if state == .active, paces.allSatisfy(\.isAway) { arrives() } }
    private func ends(at p: UIViewAnimatingPosition, goes: Bool) {
        let all = ends, paces = paces
        if p == .current { for one in paces { one.stops() } }
        (ends, self.paces, stands) = ([], [], 0)
        for one in paces.reversed() { one.ends(at: p == .end ? 1 : p == .start ? 0 : nil) }
        // Who is told of it still finds it going, in a state that has no name, or stopped: measured.
        (state, isRunning) = (goes ? Self.over : .stopped, goes)
        let mine = timer
        for f in all { f(p) }
        // It may have been started again there.
        if timer == mine { (state, isRunning, isReversed) = (.inactive, false, false) }
    }

    open func startAnimation() { starts(after: 0) }
    private func starts(after d: TimeInterval) {
        guard state != .stopped, !isRunning else { return }
        let fresh = state == .inactive
        wakes()
        // Where nothing is to move, it is over at once.
        if fresh, paces.allSatisfy(\.isEmpty) { return goes(timing, from: isReversed ? 0 : 1, lasts: 0, after: d) }
        // A spring that was held, or stood somewhere, is another one for what is left: measured.
        if !fresh, d == 0, timing.springTimingParameters != nil { return springs(timing, part(0), duration) }
        goes(timing, from: isEven ? when(stands, timing) : stands, lasts: duration, after: d)
    }
    open func startAnimation(afterDelay d: TimeInterval) { starts(after: max(0, d)) }
    open func pauseAnimation() { if !isInterruptible, state == .active { refuses() }; wakes(); if state == .active { halts() } }
    private func refuses() -> Never { _raise(.internalInconsistencyException, "An animator \(self) that is not interruptible cannot be paused!") }
    open func continueAnimation(withTimingParameters t: (any UITimingCurveProvider)?, durationFactor k: CGFloat) {
        guard state == .active, !isRunning else { return }
        let p = part(0), left = isReversed ? p : 1 - p, by = t ?? timing
        // So much of its time is left as there is of its way, or as it says.
        let whole = k == 0 || left == 0 ? duration : duration * Double(k) / left
        if by.springTimingParameters != nil { springs(by, p, whole) } else { goes(by, from: isEven ? when(stands, by) : stands, lasts: whole) }
    }
    /// A spring takes it from there to its end.
    private func springs(_ by: any UITimingCurveProvider, _ p: Double, _ whole: Double) {
        let left = isReversed ? p : 1 - p
        goes(by, from: p, lasts: left > 0 ? by.law(whole * left).lasts / left : 0, out: p)
    }
    open func stopAnimation(_ withoutFinishing: Bool) {
        guard state == .active else { return }
        halts()
        if withoutFinishing { ends = []; ends(at: .current, goes: false) } else { state = .stopped; for p in paces { p.stops() } }
    }
    open func finishAnimation(at p: UIViewAnimatingPosition) { if state == .stopped { ends(at: p, goes: false) } }
}
