// How things move. The curves are real. What scrolls goes along them; any other change is there at once, and whoever waits
// for its end is told when that would be.

public nonisolated protocol Animatable { associatedtype AnimatableData: VectorArithmetic = EmptyAnimatableData; var animatableData: AnimatableData { get set } }
extension Animatable where AnimatableData == EmptyAnimatableData { public var animatableData: EmptyAnimatableData { get { EmptyAnimatableData() } set {} } }
extension Animatable where Self: VectorArithmetic { public var animatableData: Self { get { self } set { self = newValue } } }
public protocol VectorArithmetic: AdditiveArithmetic { mutating func scale(by: Double); var magnitudeSquared: Double { get } }
extension Float: VectorArithmetic, Animatable { public mutating func scale(by k: Double) { self *= Float(k) }; public var magnitudeSquared: Double { Double(self * self) } }
extension Double: VectorArithmetic, Animatable { public mutating func scale(by k: Double) { self *= k }; public var magnitudeSquared: Double { self * self } }
extension CGFloat: VectorArithmetic, Animatable { public mutating func scale(by k: Double) { self *= k }; public var magnitudeSquared: Double { Double(self * self) } }
extension CGPoint: Animatable { public var animatableData: AnimatablePair<CGFloat, CGFloat> { get { AnimatablePair(x, y) } set { (x, y) = (newValue.first, newValue.second) } } }
extension CGSize: Animatable { public var animatableData: AnimatablePair<CGFloat, CGFloat> { get { AnimatablePair(width, height) } set { (width, height) = (newValue.first, newValue.second) } } }
extension CGRect: Animatable { public var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> { get { AnimatablePair(origin.animatableData, size.animatableData) } set { (origin.animatableData, size.animatableData) = (newValue.first, newValue.second) } } }
public struct EmptyAnimatableData: VectorArithmetic, Sendable { public init() {}; public static let zero = Self(); public static func + (a: Self, b: Self) -> Self { a }; public static func - (a: Self, b: Self) -> Self { a }; public mutating func scale(by: Double) {}; public var magnitudeSquared: Double { 0 } }
public struct AnimatablePair<A: VectorArithmetic, B: VectorArithmetic>: VectorArithmetic {
    public var first: A, second: B
    public init(_ a: A, _ b: B) { (first, second) = (a, b) }
    public static var zero: Self { Self(.zero, .zero) }
    public static func + (a: Self, b: Self) -> Self { Self(a.first + b.first, a.second + b.second) }
    public static func - (a: Self, b: Self) -> Self { Self(a.first - b.first, a.second - b.second) }
    public mutating func scale(by k: Double) { first.scale(by: k); second.scale(by: k) }
    public var magnitudeSquared: Double { first.magnitudeSquared + second.magnitudeSquared }
}
extension AnimatablePair: Sendable where A: Sendable, B: Sendable {}
@MainActor @preconcurrency public protocol GeometryEffect: Animatable, ViewModifier where Body == Never { func effectValue(size: CGSize) -> ProjectionTransform }
public struct ProjectionTransform: Equatable, Sendable { public var m11: CGFloat = 1, m12: CGFloat = 0, m13: CGFloat = 0, m21: CGFloat = 0, m22: CGFloat = 1, m23: CGFloat = 0, m31: CGFloat = 0, m32: CGFloat = 0, m33: CGFloat = 1; public init() {}; public init(_ t: CGAffineTransform) { (m11, m12, m21, m22, m31, m32) = (t.a, t.b, t.c, t.d, t.tx, t.ty) }; public init(_ t: CATransform3D) { (m11, m12, m13, m21, m22, m23, m31, m32, m33) = (t.m11, t.m12, t.m14, t.m21, t.m22, t.m24, t.m41, t.m42, t.m44) } }

public struct UnitCurve: Hashable, Sendable {
    let a: UnitPoint, b: UnitPoint
    public static func bezier(startControlPoint a: UnitPoint, endControlPoint b: UnitPoint) -> UnitCurve { UnitCurve(a: a, b: b) }
    private static func of(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> UnitCurve { UnitCurve(a: UnitPoint(x: x1, y: y1), b: UnitPoint(x: x2, y: y2)) }
    public static let linear = of(0, 0, 1, 1), easeIn = of(0.42, 0, 1, 1), easeOut = of(0, 0, 0.58, 1), easeInOut = of(0.42, 0, 0.58, 1)
    private static func along(_ t: Double, _ p: Double, _ q: Double) -> Double { let u = 1 - t; return 3 * u * u * t * p + 3 * u * t * t * q + t * t * t }
    private func t(at x: Double) -> Double { var (lo, hi) = (0.0, 1.0); for _ in 0..<40 { let m = (lo + hi) / 2; if Self.along(m, a.x, b.x) < x { lo = m } else { hi = m } }; return (lo + hi) / 2 }
    public func value(at x: Double) -> Double { x <= 0 ? 0 : x >= 1 ? 1 : a == UnitPoint.zero && b == UnitPoint(x: 1, y: 1) ? x : Self.along(t(at: x), a.y, b.y) }
    public func velocity(at x: Double) -> Double { let h = 1e-5; return (value(at: min(1, x + h)) - value(at: max(0, x - h))) / (min(1, x + h) - max(0, x - h)) }
    public var inverse: UnitCurve { UnitCurve(a: UnitPoint(x: a.y, y: a.x), b: UnitPoint(x: b.y, y: b.x)) }
}
public struct Spring: Hashable, Sendable {
    public var response: Double, dampingRatio: Double
    public init(response: Double, dampingRatio: Double) { (self.response, self.dampingRatio) = (response, dampingRatio) }
    public init(duration: Double = 0.5, bounce: Double = 0) { (response, dampingRatio) = (duration, bounce >= 0 ? 1 - bounce : 1 / (1 + bounce)) }
    public init(mass: Double = 1, stiffness: Double, damping: Double, allowOverDamping: Bool = false) { response = 2 * .pi * (mass / stiffness).squareRoot(); let r = damping / (2 * (mass * stiffness).squareRoot()); dampingRatio = allowOverDamping ? r : min(1, r) }
    public static let smooth = Self(duration: 0.5, bounce: 0), snappy = Self(duration: 0.5, bounce: 0.15), bouncy = Self(duration: 0.5, bounce: 0.3)
    /// How far one has gone of 1 at a time, from a stand.
    public func value(at t: Double) -> Double {
        let w = 2 * .pi / response, z = dampingRatio
        if z < 1 { let d = w * (1 - z * z).squareRoot(); return 1 - exp(-z * w * t) * (cos(d * t) + z * w / d * sin(d * t)) }
        if z == 1 { return 1 - exp(-w * t) * (1 + w * t) }
        let s = (z * z - 1).squareRoot(), (r1, r2) = (-w * (z - s), -w * (z + s))
        return 1 - (r2 * exp(r1 * t) - r1 * exp(r2 * t)) / (r2 - r1)
    }
    public var settlingDuration: Double { log(1000) / (2 * .pi / response * (dampingRatio <= 1 ? dampingRatio : dampingRatio - (dampingRatio * dampingRatio - 1).squareRoot())) }
}
public struct AnimationContext<Value: VectorArithmetic> { public var environment = EnvironmentValues() }
public protocol CustomAnimation: Hashable, Sendable { func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? }
public struct Animation: Equatable, Hashable, Sendable {
    indirect enum Own: Hashable, Sendable { case curve(UnitCurve, Double), spring(Spring), delayed(Own, Double), faster(Own, Double), again(Own, Int?, Bool), custom(Any1) }
    struct Any1: Hashable, @unchecked Sendable { let v: AnyHashable }
    let own: Own
    public init<A: CustomAnimation>(_ a: A) { own = .custom(Any1(v: AnyHashable(a))) }
    init(_ o: Own) { own = o }
    public static let `default` = Animation(.spring(Spring(duration: 0.55))), linear = linear(duration: 0.35), easeIn = easeIn(duration: 0.35), easeOut = easeOut(duration: 0.35), easeInOut = easeInOut(duration: 0.35), spring = Animation(.spring(Spring())), smooth = Animation(.spring(.smooth)), snappy = Animation(.spring(.snappy)), bouncy = Animation(.spring(.bouncy)), interactiveSpring = interactiveSpring()
    public static func linear(duration d: TimeInterval) -> Animation { Animation(.curve(.linear, d)) }
    public static func easeIn(duration d: TimeInterval) -> Animation { Animation(.curve(.easeIn, d)) }
    public static func easeOut(duration d: TimeInterval) -> Animation { Animation(.curve(.easeOut, d)) }
    public static func easeInOut(duration d: TimeInterval) -> Animation { Animation(.curve(.easeInOut, d)) }
    public static func timingCurve(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, duration d: TimeInterval = 0.35) -> Animation { Animation(.curve(.bezier(startControlPoint: UnitPoint(x: x1, y: y1), endControlPoint: UnitPoint(x: x2, y: y2)), d)) }
    public static func timingCurve(_ c: UnitCurve, duration d: TimeInterval) -> Animation { Animation(.curve(c, d)) }
    public static func spring(response: Double = 0.5, dampingFraction: Double = 0.825, blendDuration: TimeInterval = 0) -> Animation { Animation(.spring(Spring(response: response, dampingRatio: dampingFraction))) }
    public static func spring(duration: TimeInterval = 0.5, bounce: Double = 0, blendDuration: Double = 0) -> Animation { Animation(.spring(Spring(duration: duration, bounce: bounce))) }
    public static func spring(_ s: Spring, blendDuration: TimeInterval = 0) -> Animation { Animation(.spring(s)) }
    public static func smooth(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation(.spring(Spring(duration: duration, bounce: extraBounce))) }
    public static func snappy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation(.spring(Spring(duration: duration, bounce: 0.15 + extraBounce))) }
    public static func bouncy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation(.spring(Spring(duration: duration, bounce: 0.3 + extraBounce))) }
    public static func interactiveSpring(response: Double = 0.15, dampingFraction: Double = 0.86, blendDuration: TimeInterval = 0.25) -> Animation { Animation(.spring(Spring(response: response, dampingRatio: dampingFraction))) }
    public static func interpolatingSpring(mass: Double = 1, stiffness: Double, damping: Double, initialVelocity: Double = 0) -> Animation { Animation(.spring(Spring(mass: mass, stiffness: stiffness, damping: damping))) }
    public func delay(_ t: TimeInterval) -> Animation { Animation(.delayed(own, t)) }
    public func speed(_ k: Double) -> Animation { Animation(.faster(own, k)) }
    public func repeatCount(_ n: Int, autoreverses: Bool = true) -> Animation { Animation(.again(own, n, autoreverses)) }
    public func repeatForever(autoreverses: Bool = true) -> Animation { Animation(.again(own, nil, autoreverses)) }
    public func logicallyComplete(after: TimeInterval) -> Animation { self }
}

public protocol TransactionKey { associatedtype Value; static var defaultValue: Value { get } }
public struct Transaction {
    public var animation: Animation?, disablesAnimations = false, isContinuous = false, tracksVelocity = false, scrollTargetAnchor: UnitPoint?
    private var own: [ObjectIdentifier: Any] = [:]
    var ends: [() -> Void] = []
    public init() {}
    public init(animation: Animation?) { self.animation = animation }
    public subscript<K: TransactionKey>(key: K.Type) -> K.Value { get { own[ObjectIdentifier(key)] as? K.Value ?? K.defaultValue } set { own[ObjectIdentifier(key)] = newValue } }
    public mutating func addAnimationCompletion(criteria: AnimationCompletionCriteria = .logicallyComplete, _ done: @escaping () -> Void) { ends.append(done) }
}
public struct AnimationCompletionCriteria: Hashable, Sendable { let own: Int; public static let logicallyComplete = Self(own: 0), removed = Self(own: 1) }
/// How what changes now is to change, while it does.
final class Moving {
    nonisolated(unsafe) static var now: Moving?
    let animation: Animation?
    /// Something on a screen will be another for it.
    var touched = false
    init(_ a: Animation?) { animation = a }
}
extension Animation {
    /// How far it has gone, of 1, after some seconds.
    func value(at t: Double) -> Double { Self.value(own, t) }
    private static func value(_ o: Own, _ t: Double) -> Double {
        switch o {
        case .curve(let c, let d): return d > 0 ? c.value(at: t / d) : 1
        case .spring(let s): return s.value(at: max(0, t))
        case .delayed(let o, let d): return value(o, max(0, t - d))
        case .faster(let o, let k): return value(o, t * k)
        case .again(let o, let n, let back):
            let one = lasts(o), turn = (t / one).rounded(.down)
            if let n, turn >= Double(n) { return back && n % 2 == 0 ? 0 : 1 }
            let k = value(o, t - turn * one)
            return back && Int(turn) % 2 == 1 ? 1 - k : k
        case .custom(let a): return (a.v.base as? any CustomAnimation).flatMap { own in var c = AnimationContext<Double>(); return own.animate(value: 1.0, time: t, context: &c) } ?? 1
        }
    }
    /// Until it is as good as there, in seconds, and until nothing of it moves any more.
    var lasts: Double { Self.lasts(own) }
    var rests: Double { if case .spring(let s) = own { return s.settlingDuration }; return lasts }
    private static func lasts(_ o: Own) -> Double {
        switch o {
        case .curve(_, let d): d
        case .spring(let s): s.response
        case .delayed(let o, let d): lasts(o) + d
        case .faster(let o, let k): lasts(o) / max(k, 0.001)
        case .again(let o, let n, _): n.map { lasts(o) * Double($0) } ?? .infinity
        case .custom: 0.35
        }
    }
}
public func withTransaction<R>(_ t: Transaction, _ body: () throws -> R) rethrows -> R {
    guard Thread.isMainThread else { let r = try body(); for end in t.ends { nonisolated(unsafe) let end = end; DispatchQueue.main.async { end() } }; return r }
    let was = Moving.now, m = Moving(t.disablesAnimations ? nil : t.animation)
    Moving.now = m
    defer { Moving.now = was }
    let r = try body()
    // Of an animation that moves nothing the end is here already.
    let wait = m.touched ? m.animation?.lasts ?? 0 : 0
    for end in t.ends { nonisolated(unsafe) let end = end; if wait > 0 { if wait.isFinite { DispatchQueue.main.asyncAfter(deadline: .now() + wait) { end() } } } else { DispatchQueue.main.async { end() } } }
    return r
}
public func withTransaction<R, V>(_ path: WritableKeyPath<Transaction, V>, _ v: V, _ body: () throws -> R) rethrows -> R { var t = Transaction(animation: Moving.now?.animation); t[keyPath: path] = v; return try withTransaction(t, body) }
public func withAnimation<R>(_ a: Animation? = .default, _ body: () throws -> R) rethrows -> R { try withTransaction(Transaction(animation: a), body) }
public func withAnimation<R>(_ a: Animation? = .default, completionCriteria: AnimationCompletionCriteria = .logicallyComplete, _ body: () throws -> R, completion: @escaping () -> Void) rethrows -> R { var t = Transaction(animation: a); t.addAnimationCompletion(completion); return try withTransaction(t, body) }

// MARK: Coming and going

public enum TransitionPhase: Sendable { case willAppear, identity, didDisappear; public var isIdentity: Bool { self == .identity }; public var value: Double { self == .identity ? 0 : self == .willAppear ? -1 : 1 } }
public struct TransitionProperties: Sendable { public var hasMotion: Bool; public init(hasMotion: Bool = true) { self.hasMotion = hasMotion } }
public struct PlaceholderContentView<T>: Basic {}
@MainActor @preconcurrency public protocol Transition { associatedtype Body: View; typealias Content = PlaceholderContentView<Self>; @ViewBuilder @MainActor @preconcurrency func body(content: Content, phase: TransitionPhase) -> Body; static var properties: TransitionProperties { get } }
extension Transition { public static var properties: TransitionProperties { TransitionProperties() } }
public struct AnyTransition: @unchecked Sendable {
    indirect enum Own { case opacity, scale(CGFloat, UnitPoint), slide, identity, move(Edge), push(Edge), offset(CGSize), both(AnyTransition, AnyTransition), sides(AnyTransition, AnyTransition), timed(AnyTransition, Animation?), modifiers(Any, Any), custom(any Transition), blurReplace }
    let own: Own
    init(_ o: Own) { own = o }
    public init<T: Transition>(_ t: T) { own = .custom(t) }
    public static let opacity = Self(.opacity), scale = Self(.scale(0, .center)), slide = Self(.slide), identity = Self(.identity)
    public static func scale(scale: CGFloat, anchor: UnitPoint = .center) -> Self { Self(.scale(scale, anchor)) }
    public static func move(edge: Edge) -> Self { Self(.move(edge)) }
    public static func push(from: Edge) -> Self { Self(.push(from)) }
    public static func offset(_ s: CGSize) -> Self { Self(.offset(s)) }
    public static func offset(x: CGFloat = 0, y: CGFloat = 0) -> Self { Self(.offset(CGSize(width: x, height: y))) }
    public static func modifier<M: ViewModifier>(active: M, identity: M) -> Self { Self(.modifiers(active, identity)) }
    public static func asymmetric(insertion: Self, removal: Self) -> Self { Self(.sides(insertion, removal)) }
    public func combined(with o: Self) -> Self { Self(.both(self, o)) }
    public func animation(_ a: Animation?) -> Self { Self(.timed(self, a)) }
}
public struct ContentTransition: Equatable, Sendable { let own: Int; public static let identity = Self(own: 0), interpolate = Self(own: 1), opacity = Self(own: 2), numericText = Self(own: 3); public static func numericText(countsDown: Bool = false) -> Self { .numericText }; public static func numericText(value: Double) -> Self { .numericText } }

// MARK: Keyframes

public protocol Keyframes<Value> { associatedtype Value }
public protocol KeyframeTrackContent<Value> { associatedtype Value: Animatable = CGFloat; var steps: [KeyframeStep<Value>] { get } }
public struct KeyframeStep<Value> { public enum Way { case linear(UnitCurve), cubic, spring(Spring), jump }; public let to: Value, duration: TimeInterval, way: Way }
@resultBuilder public struct KeyframeTrackContentBuilder<Value: Animatable> {
    public static func buildExpression<K: KeyframeTrackContent>(_ k: K) -> [KeyframeStep<Value>] where K.Value == Value { k.steps }
    public static func buildBlock(_ all: [KeyframeStep<Value>]...) -> [KeyframeStep<Value>] { all.flatMap { $0 } }
    public static func buildArray(_ all: [[KeyframeStep<Value>]]) -> [KeyframeStep<Value>] { all.flatMap { $0 } }
    public static func buildEither(first: [KeyframeStep<Value>]) -> [KeyframeStep<Value>] { first }
    public static func buildEither(second: [KeyframeStep<Value>]) -> [KeyframeStep<Value>] { second }
    public static func buildOptional(_ o: [KeyframeStep<Value>]?) -> [KeyframeStep<Value>] { o ?? [] }
}
public struct LinearKeyframe<Value: Animatable>: KeyframeTrackContent { public let steps: [KeyframeStep<Value>]; public init(_ to: Value, duration: TimeInterval, timingCurve: UnitCurve = .linear) { steps = [KeyframeStep(to: to, duration: duration, way: .linear(timingCurve))] } }
public struct CubicKeyframe<Value: Animatable>: KeyframeTrackContent { public let steps: [KeyframeStep<Value>]; public init(_ to: Value, duration: TimeInterval) { steps = [KeyframeStep(to: to, duration: duration, way: .cubic)] } }
public struct SpringKeyframe<Value: Animatable>: KeyframeTrackContent { public let steps: [KeyframeStep<Value>]; public init(_ to: Value, duration: TimeInterval? = nil, spring: Spring = Spring()) { steps = [KeyframeStep(to: to, duration: duration ?? spring.settlingDuration, way: .spring(spring))] } }
public struct MoveKeyframe<Value: Animatable>: KeyframeTrackContent { public let steps: [KeyframeStep<Value>]; public init(_ to: Value) { steps = [KeyframeStep(to: to, duration: 0, way: .jump)] } }
public struct KeyframeTrack<Root, Value: Animatable>: Keyframes { public typealias Track = Self; let path: AnyKeyPath, steps: [KeyframeStep<Value>] }
extension KeyframeTrack { 
    public init(_ path: WritableKeyPath<Root, Value>, @KeyframeTrackContentBuilder<Value> content: () -> [KeyframeStep<Value>]) { self.path = path; steps = content() }
    public init(@KeyframeTrackContentBuilder<Value> content: () -> [KeyframeStep<Value>]) where Root == Value { path = \Root.self; steps = content() }
}
public struct AllKeyframes<Value>: Keyframes { let tracks: [Any] }
@resultBuilder public struct KeyframesBuilder<Value> {
    public static func buildExpression<V: Animatable>(_ t: KeyframeTrack<Value, V>) -> AllKeyframes<Value> { AllKeyframes(tracks: [t]) }
    public static func buildExpression<K: KeyframeTrackContent>(_ k: K) -> AllKeyframes<Value> where K.Value == Value { AllKeyframes(tracks: [k]) }
    public static func buildExpression<K: Keyframes>(_ k: K) -> AllKeyframes<Value> where K.Value == Value { k as? AllKeyframes<Value> ?? AllKeyframes(tracks: [k]) }
    public static func buildBlock(_ all: AllKeyframes<Value>...) -> AllKeyframes<Value> { AllKeyframes(tracks: all.flatMap(\.tracks)) }
}

// MARK: Views of the time

public enum TimelineScheduleMode: Sendable { case normal, lowFrequency }
public protocol TimelineSchedule { associatedtype Entries: Sequence where Entries.Element == Date; typealias Mode = TimelineScheduleMode; func entries(from: Date, mode: TimelineScheduleMode) -> Entries }
public struct PeriodicTimelineSchedule: TimelineSchedule, Sendable { let start: Date, every: TimeInterval; public init(from: Date, by: TimeInterval) { (start, every) = (from, by) }; public func entries(from d: Date, mode: TimelineScheduleMode) -> UnfoldFirstSequence<Date> { let n = max(0, (d.timeIntervalSince(start) / every).rounded(.down)), step = every; return sequence(first: start + n * step) { $0 + step } } }
public struct AnimationTimelineSchedule: TimelineSchedule, Sendable { let least: Double?, paused: Bool; public init(minimumInterval: Double? = nil, paused: Bool = false) { (least, self.paused) = (minimumInterval, paused) }; public func entries(from d: Date, mode: TimelineScheduleMode) -> UnfoldFirstSequence<Date> { let step = least ?? 1 / 60, stopped = paused; return sequence(first: d) { stopped ? nil : $0 + step } } }
public struct EveryMinuteTimelineSchedule: TimelineSchedule, Sendable { public init() {}; public func entries(from d: Date, mode: TimelineScheduleMode) -> UnfoldFirstSequence<Date> { sequence(first: Date(timeIntervalSinceReferenceDate: (d.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60)) { $0 + 60 } } }
public struct ExplicitTimelineSchedule<E: Sequence>: TimelineSchedule where E.Element == Date { let all: E; public init(_ e: E) { all = e }; public func entries(from: Date, mode: TimelineScheduleMode) -> E { all } }
extension TimelineSchedule where Self == PeriodicTimelineSchedule { public static func periodic(from: Date, by: TimeInterval) -> Self { Self(from: from, by: by) } }
extension TimelineSchedule where Self == AnimationTimelineSchedule { public static var animation: Self { Self() }; public static func animation(minimumInterval: Double? = nil, paused: Bool = false) -> Self { Self(minimumInterval: minimumInterval, paused: paused) } }
extension TimelineSchedule where Self == EveryMinuteTimelineSchedule { public static var everyMinute: Self { Self() } }
extension TimelineSchedule { public static func explicit<S: Sequence>(_ s: S) -> Self where Self == ExplicitTimelineSchedule<S>, S.Element == Date { Self(s) } }
public struct TimelineViewDefaultContext: Sendable { public enum Cadence: Comparable, Sendable { case live, seconds, minutes }; public let date: Date, cadence: Cadence }
public struct TimelineView<Schedule: TimelineSchedule, Content> { public typealias Context = TimelineViewDefaultContext; let schedule: Schedule, content: (Context) -> Content }
extension TimelineView: View where Content: View { public typealias Body = Never; public var body: Never { unready("the body of a TimelineView") }; public nonisolated init(_ schedule: Schedule, @ViewBuilder content: @escaping (TimelineViewDefaultContext) -> Content) { (self.schedule, self.content) = (schedule, content) } }

extension View {
    public nonisolated func animation(_ a: Animation?) -> some View { kept("animation", a as Any) }
    public nonisolated func animation<V: Equatable>(_ a: Animation?, value: V) -> some View { kept("animation", a as Any, value) }
    public nonisolated func animation<V: View>(_ a: Animation?, @ViewBuilder body: (PlaceholderContentView<Self>) -> V) -> some View { kept("animation", a as Any, body(PlaceholderContentView())) }
    public nonisolated func transaction(_ change: @escaping (inout Transaction) -> Void) -> some View { kept("transaction", change) }
    public nonisolated func transaction<V: Equatable>(value: V, _ change: @escaping (inout Transaction) -> Void) -> some View { kept("transaction", value, change) }
    public nonisolated func transition(_ t: AnyTransition) -> some View { kept("transition", t) }
    @_disfavoredOverload public nonisolated func transition<T: Transition>(_ t: T) -> some View { kept("transition", t) }
    public nonisolated func contentTransition(_ t: ContentTransition) -> some View { kept("contentTransition", t) }
    public nonisolated func matchedGeometryEffect<ID: Hashable>(id: ID, in space: Namespace.ID, properties: MatchedGeometryProperties = .frame, anchor: UnitPoint = .center, isSource: Bool = true) -> some View { kept("matchedGeometryEffect", id, space, properties, anchor, isSource) }
    public nonisolated func geometryGroup() -> some View { kept("geometryGroup") }
    public nonisolated func keyframeAnimator<V, K: Keyframes>(initialValue: V, repeating: Bool = true, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, V) -> some View, @KeyframesBuilder<V> keyframes: @escaping (V) -> K) -> some View where K.Value == V { kept("keyframeAnimator", content(PlaceholderContentView(), initialValue)) }
    public nonisolated func keyframeAnimator<V, K: Keyframes>(initialValue: V, trigger: some Equatable, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, V) -> some View, @KeyframesBuilder<V> keyframes: @escaping (V) -> K) -> some View where K.Value == V { kept("keyframeAnimator", content(PlaceholderContentView(), initialValue)) }
    public nonisolated func phaseAnimator<P: Equatable>(_ phases: some Sequence<P>, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, P) -> some View, animation: @escaping (P) -> Animation? = { _ in .default }) -> some View { kept("phaseAnimator", phases.first { _ in true }.map { AnyView(content(PlaceholderContentView(), $0)) } as Any) }
    public nonisolated func phaseAnimator<P: Equatable>(_ phases: some Sequence<P>, trigger: some Equatable, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, P) -> some View, animation: @escaping (P) -> Animation? = { _ in .default }) -> some View { kept("phaseAnimator", phases.first { _ in true }.map { AnyView(content(PlaceholderContentView(), $0)) } as Any) }
}
public struct MatchedGeometryProperties: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let position = Self(rawValue: 1), size = Self(rawValue: 2), frame: Self = [.position, .size] }
