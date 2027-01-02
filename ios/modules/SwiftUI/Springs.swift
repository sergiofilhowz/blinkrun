@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// Curves and springs, and how far something has gone along them. SwiftUI's own springs aren't a formula: they go in steps of a
// 300th of a second, so that one can be bent to another place, or made stiffer, while it swings.

public struct UnitCurve: Hashable, Sendable {
    enum Own: Hashable, Sendable { case bow(UnitPoint, UnitPoint), circleIn, circleOut, circleInOut, circleOutIn }
    let own: Own
    public static func bezier(startControlPoint a: UnitPoint, endControlPoint b: UnitPoint) -> UnitCurve { UnitCurve(own: .bow(a, b)) }
    private static func of(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> UnitCurve { UnitCurve(own: .bow(UnitPoint(x: x1, y: y1), UnitPoint(x: x2, y: y2))) }
    public static let linear = of(0, 0, 1, 1), easeIn = of(0.42, 0, 1, 1), easeOut = of(0, 0, 0.58, 1), easeInOut = of(0.42, 0, 0.58, 1)
    public static let circularEaseIn = UnitCurve(own: .circleIn), circularEaseOut = UnitCurve(own: .circleOut), circularEaseInOut = UnitCurve(own: .circleInOut)
    public func value(at x: Double) -> Double {
        let x = max(0, min(1, x))
        func round(_ v: Double) -> Double { max(0, 1 - v * v).squareRoot() }
        switch own {
        case .bow(let a, let b): return bow(a.x, a.y, b.x, b.y, at: x)
        case .circleIn: return 1 - round(x)
        case .circleOut: return round(1 - x)
        case .circleInOut: return x < 0.5 ? (1 - round(2 * x)) / 2 : (1 + round(2 - 2 * x)) / 2
        case .circleOutIn: return x < 0.5 ? round(1 - 2 * x) / 2 : 1 - round(2 * x - 1) / 2
        }
    }
    public func velocity(at x: Double) -> Double { let h = 1e-5; return (value(at: min(1, x + h)) - value(at: max(0, x - h))) / (min(1, x + h) - max(0, x - h)) }
    public var inverse: UnitCurve {
        switch own {
        case .bow(let a, let b): Self.of(a.y, a.x, b.y, b.x)
        case .circleIn: .circularEaseOut
        case .circleOut: .circularEaseIn
        case .circleInOut: UnitCurve(own: .circleOutIn)
        case .circleOutIn: .circularEaseInOut
        }
    }
}

public struct Spring: Hashable, Sendable {
    public var response: Double, dampingRatio: Double
    public init(response: Double, dampingRatio: Double) { (self.response, self.dampingRatio) = (response, dampingRatio) }
    public init(duration: Double = 0.5, bounce: Double = 0) { (response, dampingRatio) = (duration, bounce >= 0 ? 1 - bounce : 1 / (1 + bounce)) }
    public init(mass: Double = 1, stiffness: Double, damping: Double, allowOverDamping: Bool = false) { response = 2 * .pi * (mass / stiffness).squareRoot(); let r = damping / (2 * (mass * stiffness).squareRoot()); dampingRatio = allowOverDamping ? r : min(1, r) }
    /// One that is at rest after a time.
    public init(settlingDuration d: Double, dampingRatio z: Double, epsilon e: Double = 0.001) {
        var (lo, hi) = (1e-3, 1e3)
        for _ in 0..<60 { let m = (lo * hi).squareRoot(); if Spring(response: m, dampingRatio: z).settlingDuration(target: 1.0, epsilon: e) < d { lo = m } else { hi = m } }
        self.init(response: lo, dampingRatio: z)
    }
    public static let smooth = Self(duration: 0.5, bounce: 0), snappy = Self(duration: 0.5, bounce: 0.15), bouncy = Self(duration: 0.5, bounce: 0.3)
    public static func smooth(duration: Double = 0.5, extraBounce: Double = 0) -> Self { Self(duration: duration, bounce: extraBounce) }
    public static func snappy(duration: Double = 0.5, extraBounce: Double = 0) -> Self { Self(duration: duration, bounce: 0.15 + extraBounce) }
    public static func bouncy(duration: Double = 0.5, extraBounce: Double = 0) -> Self { Self(duration: duration, bounce: 0.3 + extraBounce) }

    var speed: Double { 2 * .pi / response }
    public var duration: Double { response }
    public var bounce: Double { dampingRatio <= 1 ? 1 - dampingRatio : 1 / dampingRatio - 1 }
    public var mass: Double { 1 }
    /// Of one that is held back more than it takes not to swing, Apple's says it like this.
    public var stiffness: Double { speed * speed * (dampingRatio <= 1 ? 1 : 2 * dampingRatio * dampingRatio - 1) }
    public var damping: Double { 2 * dampingRatio * speed }
    /// How much is left at a time, of 1 and of a push of 1, and how fast that changes.
    private func left(_ t: Double) -> (of: Double, push: Double, fall: Double, slow: Double) {
        let w = speed, z = dampingRatio
        if abs(z - 1) < 1e-9 { let e = exp(-w * t); return (e * (1 + w * t), e * t, -w * w * t * e, e * (1 - w * t)) }
        if z < 1 {
            let d = w * (1 - z * z).squareRoot(), a = z * w, e = exp(-a * t), c = cos(d * t), s = sin(d * t)
            return (e * (c + a / d * s), e * s / d, -e * w * w / d * s, e * (c - a / d * s))
        }
        let s = w * (z * z - 1).squareRoot(), a = -z * w + s, b = -z * w - s, p = exp(a * t), q = exp(b * t)
        return ((a * q - b * p) / (a - b), (p - q) / (a - b), a * b * (q - p) / (a - b), (a * p - b * q) / (a - b))
    }
    private func sum<V: VectorArithmetic>(_ a: V, _ k: Double, _ b: V, _ l: Double) -> V { var (a, b) = (a, b); a.scale(by: k); b.scale(by: l); return a + b }
    public func value<V: VectorArithmetic>(target: V, initialVelocity: V = .zero, time: Double) -> V { let l = left(max(0, time)); return sum(target, 1 - l.of, initialVelocity, l.push) }
    public func velocity<V: VectorArithmetic>(target: V, initialVelocity: V = .zero, time: Double) -> V { let l = left(max(0, time)); return sum(target, -l.fall, initialVelocity, l.slow) }
    public func update<V: VectorArithmetic>(value: inout V, velocity: inout V, target: V, deltaTime: Double) {
        let l = left(max(0, deltaTime)), far = value - target
        (value, velocity) = (target + sum(far, l.of, velocity, l.push), sum(far, l.fall, velocity, l.slow))
    }
    public func force<V: VectorArithmetic>(target: V, position: V, velocity: V) -> V { sum(target - position, stiffness, velocity, -damping) }
    /// Until no more than that is left of the way.
    public func settlingDuration<V: VectorArithmetic>(target: V, initialVelocity: V = .zero, epsilon: Double) -> Double {
        let far = target.magnitudeSquared.squareRoot(), push = initialVelocity.magnitudeSquared.squareRoot(), a = dampingRatio * speed
        guard far > 0 || push > 0, a > 0 else { return 0 }
        if dampingRatio < 1 { return max(0, log((far + sum(target, a, initialVelocity, -1).magnitudeSquared.squareRoot()) / epsilon) / a) }
        var t = 0.0
        while t < 1000 { t += 0.1; let l = left(t); if abs(l.of * far - l.push * push) < epsilon { break } }
        return t
    }
    public var settlingDuration: Double { settlingDuration(target: 1.0, epsilon: 0.001) }
    public func settlingDuration<V: Animatable>(fromValue a: V, toValue b: V, initialVelocity v: V, epsilon: Double) -> TimeInterval { settlingDuration(target: b.animatableData - a.animatableData, initialVelocity: v.animatableData, epsilon: epsilon) }
    public func force<V: Animatable>(fromValue a: V, toValue b: V, position: V, velocity v: V) -> V { var out = b; out.animatableData = force(target: b.animatableData - a.animatableData, position: position.animatableData, velocity: v.animatableData); return out }
    public func value<V: Animatable>(fromValue a: V, toValue b: V, initialVelocity v: V, time: Double) -> V { var out = b; out.animatableData = a.animatableData + value(target: b.animatableData - a.animatableData, initialVelocity: v.animatableData, time: time); return out }
    public func velocity<V: Animatable>(fromValue a: V, toValue b: V, initialVelocity v: V, time: Double) -> V { var out = b; out.animatableData = velocity(target: b.animatableData - a.animatableData, initialVelocity: v.animatableData, time: time); return out }
}

// MARK: Along the way

public protocol AnimationStateKey { associatedtype Value; static var defaultValue: Value { get } }
/// What an animation keeps from one picture to the next.
public struct AnimationState<Value: VectorArithmetic> {
    private var own: [ObjectIdentifier: Any] = [:]
    public init() {}
    public subscript<K: AnimationStateKey>(key: K.Type) -> K.Value { get { own[ObjectIdentifier(key)] as? K.Value ?? K.defaultValue } set { own[ObjectIdentifier(key)] = newValue } }
}
public struct AnimationContext<Value: VectorArithmetic> {
    public var state = AnimationState<Value>(), isLogicallyComplete = false, environment = EnvironmentValues()
    /// Of a spring: how far it is, how fast, and at which of its steps.
    var swing: (at: Value, speed: Value, time: Double)?
    /// Of one that took over from another: the response it began with, and when.
    var bent: (from: Double, at: Double)?
    /// Of each thing that is done again: how often it was, and since when.
    var turns: [(Int, Double)] = []
    public func withState<T>(_ s: AnimationState<T>) -> AnimationContext<T> { var c = AnimationContext<T>(); (c.state, c.isLogicallyComplete, c.environment) = (s, isLogicallyComplete, environment); return c }
}
public protocol CustomAnimation: Hashable, Sendable {
    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V?
    func velocity<V: VectorArithmetic>(value: V, time: TimeInterval, context: AnimationContext<V>) -> V?
    func shouldMerge<V: VectorArithmetic>(previous: Animation, value: V, time: TimeInterval, context: inout AnimationContext<V>) -> Bool
}
extension CustomAnimation {
    public func velocity<V: VectorArithmetic>(value: V, time: TimeInterval, context: AnimationContext<V>) -> V? { nil }
    public func shouldMerge<V: VectorArithmetic>(previous: Animation, value: V, time: TimeInterval, context: inout AnimationContext<V>) -> Bool { false }
}
extension Animation: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        Self.says(own, "")
    }
    public var debugDescription: String { "AnyAnimator(\(Self.says(own, "SwiftUI.")))" }
    /// Of what kind it is, and what that says of itself: a name has its module before it but where an animation speaks for itself.
    private static func kind(_ o: Own, _ m: String) -> String {
        func with(_ o: Own, _ what: String) -> String { "\(m)InternalCustomAnimationModifiedContent<\(kind(o, m)), \(m)\(what)>" }
        return switch o {
        case .usual: m + "DefaultAnimation"
        case .curve: m + "BezierAnimation"
        case .spring: m + "FluidSpringAnimation"
        case .physics: m + "SpringAnimation"
        case .delayed(let o, _): with(o, "DelayAnimation")
        case .faster(let o, _): with(o, "SpeedAnimation")
        case .again(let o, _, _): with(o, "RepeatAnimation")
        case .told(let o, _): with(o, "LogicalCompletionModifier")
        case .custom(let a): m.isEmpty ? "\(type(of: a.v.base))" : String(reflecting: type(of: a.v.base))
        }
    }
    private static func says(_ o: Own, _ m: String) -> String {
        func with(_ o: Own, _ what: String) -> String {
            let all = "SwiftUI."
            return "(_base: SwiftUI.CustomAnimationModifiedContent<\(kind(o, all)), \(all)\(what.prefix { $0 != "(" })>(base: \(says(o, all)), modifier: \(all)\(what)))"
        }
        let name = kind(o, m)
        switch o {
        case .usual: return name + "()"
        case .spring(let s, let over): return name + "(response: \(s.response), dampingFraction: \(s.dampingRatio), blendDuration: \(over), delay: 0.0)"
        case .curve(let c, let d):
            guard case .bow(let a, let b) = c.own else { return name + "(duration: \(d), curve: \(c))" }
            let (cx, cy) = (3 * a.x, 3 * a.y), (bx, by) = (3 * (b.x - a.x) - cx, 3 * (b.y - a.y) - cy)
            return name + "(duration: \(d), curve: (extension in SwiftUI):SwiftUI.UnitCurve.CubicSolver(ax: \(1 - cx - bx), bx: \(bx), cx: \(cx), ay: \(1 - cy - by), by: \(by), cy: \(cy)))"
        case .physics(let s, let push): return name + "(mass: \(s.mass), stiffness: \(s.stiffness), damping: \(s.damping), initialVelocity: \(push))"
        case .delayed(let o, let d): return name + with(o, "DelayAnimation(delay: \(d))")
        case .faster(let o, let k): return name + with(o, "SpeedAnimation(speed: \(k))")
        case .again(let o, let n, let back): return name + with(o, "RepeatAnimation(repeatCount: \(n as Any), autoreverses: \(back))")
        case .told(let o, let d): return name + with(o, "LogicalCompletionModifier(duration: \(d))")
        case .custom(let a): return m.isEmpty ? "\(a.v.base)" : String(reflecting: a.v.base)
        }
    }
}
extension Animation {
    /// How much of a way is behind it after some seconds. Nothing once it is over.
    public func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? { Self.go(own, value, max(0, time), &context, 0) }
    public func velocity<V: VectorArithmetic>(value: V, time: TimeInterval, context: AnimationContext<V>) -> V? {
        if case .custom(let a) = own { return (a.v.base as? any CustomAnimation)?.velocity(value: value, time: time, context: context) }
        if let s = context.swing { return s.speed }
        var (a, b) = (context, context)
        guard let x = animate(value: value, time: max(0, time - 1e-3), context: &a), let y = animate(value: value, time: time, context: &b) else { return nil }
        var v = y - x
        v.scale(by: 1 / (time - max(0, time - 1e-3)))
        return v
    }
    public func shouldMerge<V: VectorArithmetic>(previous: Animation, value: V, time: TimeInterval, context: inout AnimationContext<V>) -> Bool {
        if case .custom(let a) = own { return (a.v.base as? any CustomAnimation)?.shouldMerge(previous: previous, value: value, time: time, context: &context) ?? false }
        guard swings, previous.swings, let old = previous.coil(context) else { return false }
        context.bent = context.swing.map { (old, $0.time) }
        return true
    }
    /// The response a spring has by now.
    private func coil<V>(_ c: AnimationContext<V>) -> Double? {
        func look(_ o: Own) -> Double? { switch o { case .usual: Self.response(Spring(), 0, c); case .spring(let s, let d): Self.response(s, d, c); case .faster(let o, _), .told(let o, _): look(o); default: nil } }
        return look(own)
    }
    /// It goes from that of the one before to its own little by little, the longer the slower. How much it is held back is its own at once.
    private static func response<V>(_ s: Spring, _ over: Double, _ c: AnimationContext<V>) -> Double {
        guard over > 0, let (from, at) = c.bent, let now = c.swing?.time, from != s.response else { return s.response }
        let p = max(0, min(1, (now - at) / over))
        return from + (s.response - from) * p * p * (3 - 2 * p)
    }
    /// One of SwiftUI's own springs, that can be sent elsewhere on its way.
    var swings: Bool { func look(_ o: Own) -> Bool { switch o { case .usual, .spring: true; case .faster(let o, _), .told(let o, _): look(o); default: false } }; return look(own) }

    private static func go<V: VectorArithmetic>(_ o: Own, _ way: V, _ t: Double, _ c: inout AnimationContext<V>, _ deep: Int) -> V? {
        func part(_ k: Double) -> V { var v = way; v.scale(by: k); return v }
        switch o {
        case .curve(let u, let d): return t > d ? nil : part(d > 0 ? u.value(at: t / d) : 1)
        case .usual: return swing(Spring(), 0, way, t, &c)
        case .spring(let s, let d): return swing(s, d, way, t, &c)
        case .physics(let s, let push):
            return t >= rests(s, push) ? nil : part(s.value(target: 1.0, initialVelocity: push, time: t))
        case .delayed(let o, let d): return t < d ? .zero : go(o, way, t - d, &c, deep)
        case .faster(let o, let k): return go(o, way, t * k, &c, deep)
        case .told(let o, _): return go(o, way, t, &c, deep)
        case .again(let o, let n, let back):
            while c.turns.count <= deep { c.turns.append((0, 0)) }
            let (turn, from) = c.turns[deep], isBack = back && turn % 2 == 1
            if let v = go(o, way, t - from, &c, deep + 1) { return isBack ? way - v : v }
            // One turn is over when it has nothing more to say, and the next one begins there.
            if let n, turn + 1 >= n { return nil }
            c.turns.removeSubrange(deep...)
            c.turns.append((turn + 1, t))
            c.swing = nil
            return isBack ? .zero : way
        case .custom(let a): return (a.v.base as? any CustomAnimation)?.animate(value: way, time: t, context: &c)
        }
    }
    private static func swing<V: VectorArithmetic>(_ s: Spring, _ over: Double, _ to: V, _ t: Double, _ c: inout AnimationContext<V>) -> V? {
        var (at, speed, now) = c.swing ?? (.zero, .zero, 0)
        guard s.response > 0, t - now < 10 else { return nil }
        let step = 1.0 / 300
        // What it is by the end of this picture counts for all of it.
        if c.bent != nil { c.swing!.time = max(now, t - 1.5 * step) }
        let w = 2 * .pi / response(s, over, c), hold = 1 - 2 * s.dampingRatio * w * step
        while now + step < t {
            var pull = to - at
            pull.scale(by: w * w * step)
            speed.scale(by: hold)
            speed += pull
            var by = speed
            by.scale(by: step)
            at += by
            now += step
        }
        c.swing = (at, speed, now)
        // At rest once it hardly moves and nothing pulls at it, whatever it is that moves: points, or 128ths of a colour.
        var pull = to - at, drag = speed
        pull.scale(by: w * w)
        drag.scale(by: 2 * s.dampingRatio * w)
        return max(speed.magnitudeSquared, (pull - drag).magnitudeSquared) <= 0.07 * 0.07 ? nil : at
    }

    /// How far it has gone, of 1, after some seconds.
    func value(at t: Double) -> Double { var c = AnimationContext<Double>(); return part(at: t, &c) }
    private func part(at t: Double, _ c: inout AnimationContext<Double>) -> Double { animate(value: 1.0, time: t, context: &c) ?? end }
    private var end: Double { if case .again(_, let n?, true) = own, n % 2 == 0 { return 0 }; return 1 }
    /// Until it is as good as there, in seconds, and until nothing of it moves any more.
    var lasts: Double { Self.lasts(own, false) }
    var rests: Double { Self.lasts(own, true) }
    /// What scrolls along a spring stands still when a CASpringAnimation would.
    var scrolls: Double {
        func long(_ o: Own) -> Double {
            switch o {
            case .usual: Self.rests(Spring(), 0)
            case .spring(let s, _): Self.rests(s, 0)
            case .delayed(let o, let d): long(o) + d
            case .faster(let o, let k): long(o) / max(k, 0.001)
            case .told(let o, _): long(o)
            default: Self.lasts(o, true)
            }
        }
        return long(own)
    }
    private static func lasts(_ o: Own, _ rest: Bool) -> Double {
        switch o {
        case .curve(_, let d): return d
        case .usual: return lasts(.spring(Spring()), rest)
        case .spring(let s, _): return rest ? over(o) : s.response
        case .physics(let s, let push): return rest ? rests(s, push) : s.response
        case .delayed(let o, let d): return lasts(o, rest) + d
        case .faster(let o, let k): return lasts(o, rest) / max(k, 0.001)
        case .told(let o, let d): return rest ? lasts(o, rest) : d
        case .again(let o, let n, _): return n.map { lasts(o, rest) * Double($0) } ?? .infinity
        case .custom: return over(o)
        }
    }
    /// As a CASpringAnimation has it.
    private static func rests(_ s: Spring, _ push: Double) -> Double {
        let a = CASpringAnimation()
        (a.stiffness, a.damping, a.initialVelocity, a.allowsOverdamping) = (s.speed * s.speed, s.damping, push, true)
        return a.settlingDuration
    }
    /// It says that it is over by having nothing more to say.
    private static func over(_ o: Own) -> Double {
        var c = AnimationContext<Double>()
        for i in 0...3600 where go(o, 1.0, Double(i) / 60, &c, 0) == nil || c.isLogicallyComplete { return Double(i) / 60 }
        return .infinity
    }
}

// MARK: A value on its way

/// A value on its way: where it is to be, and what the animations that were given to it make of the way there. Each goes from where
/// the ones before it are at that moment, so that a new one takes over from an old one little by little.
struct Flow<V: VectorArithmetic> {
    private struct Way { var to: V, by: Animation, from: Double, context = AnimationContext<V>() }
    private(set) var goal: V
    private var start: V, ways: [Way] = []
    init(_ v: V) { (goal, start) = (v, v) }
    /// With no animation it is there at once, but for what was still to go, which goes on.
    mutating func go(to new: V, _ a: Animation?) {
        guard new != goal else { return }
        let by = new - goal
        goal = new
        guard let a else { start += by; for i in ways.indices { ways[i].to += by }; return }
        let t = Frame.time
        if let i = ways.indices.last {
            // Said twice at the same time, it is one way.
            if ways[i].from == t, ways[i].by == a { ways[i].to = new; return }
            // A spring keeps its speed when it is sent elsewhere.
            if a.shouldMerge(previous: ways[i].by, value: ways[i].to - start, time: t - ways[i].from, context: &ways[i].context) { (ways[i].to, ways[i].by) = (new, a); return }
        }
        // After anything else it starts from a stand, where that is now.
        if a.swings { start = now(t); ways = [] }
        ways.append(Way(to: new, by: a, from: t))
    }
    var isMoving: Bool { !ways.isEmpty }
    /// The same way from and to other places
    func changed(_ f: (V) -> V) -> Self { var s = self; (s.goal, s.start) = (f(goal), f(start)); for i in ways.indices { s.ways[i].to = f(ways[i].to) }; return s }
    private mutating func now(_ t: Double) -> V {
        var at = start, over: Int?
        for i in ways.indices {
            if let gone = ways[i].by.animate(value: ways[i].to - at, time: t - ways[i].from, context: &ways[i].context) { at += gone } else { at = ways[i].to; over = i }
        }
        if let over { start = ways[over].to; ways.removeFirst(over + 1) }
        return at
    }
    /// Where it is now.
    mutating func now() -> V {
        guard !ways.isEmpty else { return goal }
        let at = now(Frame.time)
        if !ways.isEmpty { Frame.moves = true }
        return ways.isEmpty ? goal : at
    }
}

extension UIView {
    /// What is changed moves as it would with SwiftUI.
    public class func animate(_ animation: Animation, changes: () -> Void, completion: (() -> Void)? = nil) { moves(animation.rests, by: { animation.value(at: $0) }, changes, completion) }
}
/// What it is made of is not for an app, which sees only what that says of itself.
extension Animation: CustomReflectable {
    private struct Base: CustomStringConvertible { let description: String }
    public var customMirror: Mirror { Mirror(self, children: ["base": Base(description: description)]) }
}
