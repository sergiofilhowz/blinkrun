// How things are said to move. How far they are along it is in Springs.swift, and what of the views goes along it in Moving.swift.

public nonisolated protocol Animatable { associatedtype AnimatableData: VectorArithmetic = EmptyAnimatableData; var animatableData: AnimatableData { get set } }
extension Animatable where AnimatableData == EmptyAnimatableData { public var animatableData: EmptyAnimatableData { get { EmptyAnimatableData() } set {} } }
extension Animatable where Self: VectorArithmetic { public var animatableData: Self { get { self } set { self = newValue } } }
public protocol VectorArithmetic: AdditiveArithmetic { mutating func scale(by: Double); var magnitudeSquared: Double { get } }
extension VectorArithmetic {
    public func scaled(by k: Double) -> Self { var v = self; v.scale(by: k); return v }
    public mutating func interpolate(towards o: Self, amount: Double) { self += (o - self).scaled(by: amount) }
    public func interpolated(towards o: Self, amount: Double) -> Self { var v = self; v.interpolate(towards: o, amount: amount); return v }
}
extension Float: VectorArithmetic, Animatable { public mutating func scale(by k: Double) { self *= Float(k) }; public var magnitudeSquared: Double { Double(self * self) } }
extension Double: VectorArithmetic, Animatable { public mutating func scale(by k: Double) { self *= k }; public var magnitudeSquared: Double { self * self } }
extension CGFloat: VectorArithmetic, Animatable { public mutating func scale(by k: Double) { self *= k }; public var magnitudeSquared: Double { Double(self * self) } }
extension CGPoint: Animatable { public var animatableData: AnimatablePair<CGFloat, CGFloat> { get { AnimatablePair(x, y) } set { (x, y) = (newValue.first, newValue.second) } } }
extension CGSize: Animatable { public var animatableData: AnimatablePair<CGFloat, CGFloat> { get { AnimatablePair(width, height) } set { (width, height) = (newValue.first, newValue.second) } } }
extension CGRect: Animatable { public var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> { get { AnimatablePair(origin.animatableData, size.animatableData) } set { (origin.animatableData, size.animatableData) = (newValue.first, newValue.second) } } }
public struct EmptyAnimatableData: VectorArithmetic, Sendable { public init() {}; public static let zero = Self(); public static func + (a: Self, b: Self) -> Self { a }; public static func - (a: Self, b: Self) -> Self { a }; public mutating func scale(by: Double) {}; public var magnitudeSquared: Double { 0 } }
public struct AnimatablePair<First: VectorArithmetic, Second: VectorArithmetic>: VectorArithmetic {
    public var first: First, second: Second
    public init(_ a: First, _ b: Second) { (first, second) = (a, b) }
    public static var zero: Self { Self(.zero, .zero) }
    public static func + (a: Self, b: Self) -> Self { Self(a.first + b.first, a.second + b.second) }
    public static func - (a: Self, b: Self) -> Self { Self(a.first - b.first, a.second - b.second) }
    public mutating func scale(by k: Double) { first.scale(by: k); second.scale(by: k) }
    public var magnitudeSquared: Double { first.magnitudeSquared + second.magnitudeSquared }
}
/// As many of them as one has
public struct AnimatableValues<each Value: VectorArithmetic>: VectorArithmetic {
    public var value: (repeat each Value)
    public init(_ v: repeat each Value) { value = (repeat each v) }
    public static var zero: Self { Self(repeat (each Value).zero) }
    public static func + (a: Self, b: Self) -> Self { Self(repeat each a.value + each b.value) }
    public static func - (a: Self, b: Self) -> Self { Self(repeat each a.value - each b.value) }
    public static func == (a: Self, b: Self) -> Bool { for (x, y) in repeat (each a.value, each b.value) where x != y { return false }; return true }
    public mutating func scale(by k: Double) { func by<V: VectorArithmetic>(_ v: V) -> V { var v = v; v.scale(by: k); return v }; value = (repeat by(each value)) }
    public var magnitudeSquared: Double { var n = 0.0; for v in repeat each value { n += v.magnitudeSquared }; return n }
}
extension AnimatablePair: Sendable where First: Sendable, Second: Sendable {}
@MainActor @preconcurrency public protocol GeometryEffect: Animatable, ViewModifier where Body == Never { func effectValue(size: CGSize) -> ProjectionTransform }
extension GeometryEffect { public nonisolated func ignoredByLayout() -> _IgnoredByLayoutEffect<Self> { _IgnoredByLayoutEffect(base: self) } }
/// It is seen, and who asks where a view is hears nothing of it.
protocol Unheard {}
extension _IgnoredByLayoutEffect: Unheard {}
public struct _IgnoredByLayoutEffect<Base: GeometryEffect>: GeometryEffect {
    public var base: Base
    public nonisolated var animatableData: Base.AnimatableData { get { base.animatableData } set { base.animatableData = newValue } }
    public func effectValue(size: CGSize) -> ProjectionTransform { base.effectValue(size: size) }
}
public struct ProjectionTransform: Equatable, Sendable { public var m11: CGFloat = 1, m12: CGFloat = 0, m13: CGFloat = 0, m21: CGFloat = 0, m22: CGFloat = 1, m23: CGFloat = 0, m31: CGFloat = 0, m32: CGFloat = 0, m33: CGFloat = 1; public init() {}; public init(_ t: CGAffineTransform) { (m11, m12, m21, m22, m31, m32) = (t.a, t.b, t.c, t.d, t.tx, t.ty) }; public init(_ t: CATransform3D) { (m11, m12, m13, m21, m22, m23, m31, m32, m33) = (t.m11, t.m12, t.m14, t.m21, t.m22, t.m24, t.m41, t.m42, t.m44) } }
extension ProjectionTransform {
    public var isIdentity: Bool { self == ProjectionTransform() }
    /// Whether what is parallel stays so
    public var isAffine: Bool { m13 == 0 && m23 == 0 && m33 == 1 }
    /// Whether it could be: what has no way back stays as it is
    @discardableResult public mutating func invert() -> Bool {
        let a = m22 * m33 - m23 * m32, b = m23 * m31 - m21 * m33, c = m21 * m32 - m22 * m31, d = m11 * a + m12 * b + m13 * c
        guard d != 0 else { return false }
        let t = self
        (m11, m12, m13) = (a / d, (t.m13 * t.m32 - t.m12 * t.m33) / d, (t.m12 * t.m23 - t.m13 * t.m22) / d)
        (m21, m22, m23) = (b / d, (t.m11 * t.m33 - t.m13 * t.m31) / d, (t.m13 * t.m21 - t.m11 * t.m23) / d)
        (m31, m32, m33) = (c / d, (t.m12 * t.m31 - t.m11 * t.m32) / d, (t.m11 * t.m22 - t.m12 * t.m21) / d)
        return true
    }
    public func inverted() -> ProjectionTransform { var t = self; t.invert(); return t }
    public func concatenating(_ o: ProjectionTransform) -> ProjectionTransform {
        var t = self
        (t.m11, t.m12, t.m13) = (m11 * o.m11 + m12 * o.m21 + m13 * o.m31, m11 * o.m12 + m12 * o.m22 + m13 * o.m32, m11 * o.m13 + m12 * o.m23 + m13 * o.m33)
        (t.m21, t.m22, t.m23) = (m21 * o.m11 + m22 * o.m21 + m23 * o.m31, m21 * o.m12 + m22 * o.m22 + m23 * o.m32, m21 * o.m13 + m22 * o.m23 + m23 * o.m33)
        (t.m31, t.m32, t.m33) = (m31 * o.m11 + m32 * o.m21 + m33 * o.m31, m31 * o.m12 + m32 * o.m22 + m33 * o.m32, m31 * o.m13 + m32 * o.m23 + m33 * o.m33)
        return t
    }
}

public struct Animation: Equatable, Hashable, Sendable {
    indirect enum Own: Hashable, Sendable { case curve(UnitCurve, Double), spring(Spring, over: Double = 0), physics(Spring, Double), delayed(Own, Double), faster(Own, Double), again(Own, Int?, Bool), told(Own, Double), custom(Any1) }
    struct Any1: Hashable, @unchecked Sendable { let v: AnyHashable }
    let own: Own
    public init<A: CustomAnimation>(_ a: A) { own = .custom(Any1(v: AnyHashable(a))) }
    init(_ o: Own) { own = o }
    /// What an app made it of, or what stands for one of these.
    public var base: any CustomAnimation { if case .custom(let a) = own, let c = a.v.base as? any CustomAnimation { return c }; return Built(of: self) }
    private struct Built: CustomAnimation {
        let of: Animation
        func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? { of.animate(value: value, time: time, context: &context) }
        func velocity<V: VectorArithmetic>(value: V, time: TimeInterval, context: AnimationContext<V>) -> V? { of.velocity(value: value, time: time, context: context) }
        func shouldMerge<V: VectorArithmetic>(previous: Animation, value: V, time: TimeInterval, context: inout AnimationContext<V>) -> Bool { of.shouldMerge(previous: previous, value: value, time: time, context: &context) }
    }
    /// As the keyboard comes and goes.
    static let keys = interpolatingSpring(stiffness: 555.027, damping: 47.118)
    public static let `default` = Animation(.spring(Spring())), linear = linear(duration: 0.35), easeIn = easeIn(duration: 0.35), easeOut = easeOut(duration: 0.35), easeInOut = easeInOut(duration: 0.35), spring = Animation(.spring(Spring())), smooth = Animation(.spring(.smooth)), snappy = Animation(.spring(.snappy)), bouncy = Animation(.spring(.bouncy)), interactiveSpring = interactiveSpring()
    public static func linear(duration d: TimeInterval) -> Animation { Animation(.curve(.linear, d)) }
    public static func easeIn(duration d: TimeInterval) -> Animation { Animation(.curve(.easeIn, d)) }
    public static func easeOut(duration d: TimeInterval) -> Animation { Animation(.curve(.easeOut, d)) }
    public static func easeInOut(duration d: TimeInterval) -> Animation { Animation(.curve(.easeInOut, d)) }
    public static func timingCurve(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, duration d: TimeInterval = 0.35) -> Animation { Animation(.curve(.bezier(startControlPoint: UnitPoint(x: x1, y: y1), endControlPoint: UnitPoint(x: x2, y: y2)), d)) }
    public static func timingCurve(_ c: UnitCurve, duration d: TimeInterval) -> Animation { Animation(.curve(c, d)) }
    // With nothing said at all it is the other one that is meant.
    @_disfavoredOverload public static func spring(response: Double = 0.5, dampingFraction: Double = 0.825, blendDuration: TimeInterval = 0) -> Animation { Animation(.spring(Spring(response: response, dampingRatio: dampingFraction), over: blendDuration)) }
    public static func spring(duration: TimeInterval = 0.5, bounce: Double = 0, blendDuration: Double = 0) -> Animation { Animation(.spring(Spring(duration: duration, bounce: bounce), over: blendDuration)) }
    public static func spring(_ s: Spring, blendDuration: TimeInterval = 0) -> Animation { Animation(.spring(s, over: blendDuration)) }
    public static func smooth(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation(.spring(Spring(duration: duration, bounce: extraBounce))) }
    public static func snappy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation(.spring(Spring(duration: duration, bounce: 0.15 + extraBounce))) }
    public static func bouncy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation(.spring(Spring(duration: duration, bounce: 0.3 + extraBounce))) }
    public static func interactiveSpring(duration: TimeInterval = 0.15, extraBounce: Double = 0, blendDuration: TimeInterval = 0.25) -> Animation { Animation(.spring(Spring(duration: duration, bounce: 0.15 + extraBounce), over: blendDuration)) }
    @_disfavoredOverload public static func interactiveSpring(response: Double = 0.15, dampingFraction: Double = 0.86, blendDuration: TimeInterval = 0.25) -> Animation { Animation(.spring(Spring(response: response, dampingRatio: dampingFraction), over: blendDuration)) }
    public static func interpolatingSpring(mass: Double = 1, stiffness: Double, damping: Double, initialVelocity: Double = 0) -> Animation { Animation(.physics(Spring(mass: mass, stiffness: stiffness, damping: damping), initialVelocity)) }
    public static func interpolatingSpring(_ s: Spring, initialVelocity: Double = 0) -> Animation { Animation(.physics(s, initialVelocity)) }
    public static func interpolatingSpring(duration: TimeInterval = 0.5, bounce: Double = 0, initialVelocity: Double = 0) -> Animation { Animation(.physics(Spring(duration: duration, bounce: bounce), initialVelocity)) }
    public static let interpolatingSpring = interpolatingSpring()
    public func delay(_ t: TimeInterval) -> Animation { Animation(.delayed(own, t)) }
    public func speed(_ k: Double) -> Animation { Animation(.faster(own, k)) }
    public func repeatCount(_ n: Int, autoreverses: Bool = true) -> Animation { Animation(.again(own, n, autoreverses)) }
    public func repeatForever(autoreverses: Bool = true) -> Animation { Animation(.again(own, nil, autoreverses)) }
    public func logicallyComplete(after: TimeInterval) -> Animation { Animation(.told(own, after)) }
}

public protocol TransactionKey { associatedtype Value; static var defaultValue: Value { get } }
public struct Transaction {
    public var animation: Animation?, disablesAnimations = false, isContinuous = false, tracksVelocity = false, scrollTargetAnchor: UnitPoint?
    /// Whether who scrolls on goes on from where the app puts it, and whether an end that is held on to is, as what scrolls gets longer.
    public var scrollPositionUpdatePreservesVelocity = false, scrollContentOffsetAdjustmentBehavior = ScrollContentOffsetAdjustmentBehavior.automatic
    private var own: [ObjectIdentifier: Any] = [:]
    /// Nothing is said but how it moves
    var isPlain: Bool { own.isEmpty && !isContinuous && !tracksVelocity }
    var ends: [(isAway: Bool, done: () -> Void)] = []
    public init() {}
    public init(animation: Animation?) { self.animation = animation }
    public subscript<K: TransactionKey>(key: K.Type) -> K.Value { get { own[ObjectIdentifier(key)] as? K.Value ?? K.defaultValue } set { own[ObjectIdentifier(key)] = newValue } }
    public mutating func addAnimationCompletion(criteria: AnimationCompletionCriteria = .logicallyComplete, _ done: @escaping () -> Void) { ends.append((criteria == .removed, done)) }
}
public struct ScrollContentOffsetAdjustmentBehavior: Equatable, Sendable { let own: Int; public static let automatic = Self(own: 0), disabled = Self(own: 1) }
public struct AnimationCompletionCriteria: Hashable, Sendable { let own: Int; public static let logicallyComplete = Self(own: 0), removed = Self(own: 1) }
/// How what changes now is to change, while it does.
final class Moving {
    nonisolated(unsafe) static var now: Moving?
    /// That of somebody who isn't on the main thread: what he changes gets there with it.
    static var elsewhere: Moving? { get { Thread.current.threadDictionary["SwiftUI.Moving"] as? Moving } set { Thread.current.threadDictionary["SwiftUI.Moving"] = newValue } }
    let animation: Animation?
    /// Something on a screen will be another for it.
    var touched = false
    /// Nothing under it is to move either, whatever it says.
    let isStill: Bool
    let scrolls: ScrollSaid
    /// All that was said with it, but who hears of the end
    let said: Transaction
    init(_ a: Animation?, still: Bool = false, scrolls: ScrollSaid = ScrollSaid(), said: Transaction? = nil) { (animation, isStill, self.scrolls, self.said) = (a, still, scrolls, said ?? Transaction(animation: a)) }
    /// Whether changes of both can go together.
    static func alike(_ a: Moving?, _ b: Moving?) -> Bool { a === b || a?.said.isPlain != false && b?.said.isPlain != false && a?.animation == b?.animation && (a?.isStill ?? false) == (b?.isStill ?? false) && (a?.scrolls ?? ScrollSaid()) == (b?.scrolls ?? ScrollSaid()) }
}
/// What a transaction says of scrolling: where what is scrolled to is to stand, whatever whoever names it says; whether who scrolls on goes on from
/// there; and whether an end that is held on to is left as the whole gets longer.
struct ScrollSaid: Equatable { var anchor: UnitPoint?, keepsPace = false, staysPut = false }
public func withTransaction<R>(_ t: Transaction, _ body: () throws -> R) rethrows -> R {
    let said = ScrollSaid(anchor: t.scrollTargetAnchor, keepsPace: t.scrollPositionUpdatePreservesVelocity, staysPut: t.scrollContentOffsetAdjustmentBehavior == .disabled)
    var told = t
    told.ends = []
    let m = Moving(t.disablesAnimations ? nil : t.animation, still: t.disablesAnimations, scrolls: said, said: told)
    guard Thread.isMainThread else {
        let was = Moving.elsewhere
        Moving.elsewhere = m
        defer { Moving.elsewhere = was }
        let r = try body()
        for (_, end) in t.ends { nonisolated(unsafe) let end = end; DispatchQueue.main.async { end() } }
        return r
    }
    let was = Moving.now
    Moving.now = m
    defer { Moving.now = was }
    let r = try body()
    // Of an animation that moves nothing the end is here already.
    for (isAway, end) in t.ends { nonisolated(unsafe) let end = end; let wait = m.touched ? (isAway ? m.animation?.rests : m.animation?.lasts) ?? 0 : 0; if wait > 0 { if wait.isFinite { Frame.after(wait) { end() } } } else { DispatchQueue.main.async { end() } } }
    return r
}
public func withTransaction<R, V>(_ path: WritableKeyPath<Transaction, V>, _ v: V, _ body: () throws -> R) rethrows -> R { var t = Transaction(animation: Moving.now?.animation); t[keyPath: path] = v; return try withTransaction(t, body) }
public func withAnimation<R>(_ a: Animation? = .default, _ body: () throws -> R) rethrows -> R { try withTransaction(Transaction(animation: a), body) }
public func withAnimation<R>(_ a: Animation? = .default, completionCriteria: AnimationCompletionCriteria = .logicallyComplete, _ body: () throws -> R, completion: @escaping () -> Void) rethrows -> R { var t = Transaction(animation: a); t.addAnimationCompletion(criteria: completionCriteria, completion); return try withTransaction(t, body) }

// MARK: Coming and going

public enum TransitionPhase: Sendable { case willAppear, identity, didDisappear; public var isIdentity: Bool { self == .identity }; public var value: Double { self == .identity ? 0 : self == .willAppear ? -1 : 1 } }
public struct TransitionProperties: Sendable { public var hasMotion: Bool; public init(hasMotion: Bool = true) { self.hasMotion = hasMotion } }
public struct PlaceholderContentView<T>: Basic { @_spi(Modules) public nonisolated init() {} }
@MainActor @preconcurrency public protocol Transition { associatedtype Body: View; typealias Content = PlaceholderContentView<Self>; @ViewBuilder @MainActor @preconcurrency func body(content: Content, phase: TransitionPhase) -> Body; static var properties: TransitionProperties { get } }
extension Transition { public static var properties: TransitionProperties { TransitionProperties() } }
/// The transitions of the system as kinds of their own.
public struct BlurReplaceTransition: Transition {
    public struct Configuration: Equatable, Sendable { let up: Bool; public static let downUp = Self(up: false), upUp = Self(up: true) }
    public var configuration: Configuration
    public init(configuration: Configuration) { self.configuration = configuration }
    public func body(content: Content, phase: TransitionPhase) -> some View {
        let there = phase.isIdentity, small = phase == .willAppear || configuration.up
        let size: CGFloat = there ? 1 : small ? 0.9 : 1.1
        return content.blur(radius: there ? 0 : 10).opacity(there ? 1 : 0).scaleEffect(size)
    }
}
public struct OpacityTransition: Transition { public init() {}; public func body(content: Content, phase: TransitionPhase) -> AnyView { AnyView(content.opacity(phase.isIdentity ? 1 : 0)) } }
public struct IdentityTransition: Transition { public init() {}; public func body(content: Content, phase: TransitionPhase) -> AnyView { AnyView(content) } }
extension Transition where Self == BlurReplaceTransition { public static var blurReplace: Self { Self(configuration: .downUp) }; public static func blurReplace(_ c: BlurReplaceTransition.Configuration = .downUp) -> Self { Self(configuration: c) } }
extension Transition where Self == OpacityTransition { public static var opacity: Self { Self() } }
extension Transition where Self == IdentityTransition { public static var identity: Self { Self() } }
public struct ScaleTransition: Transition {
    public var scale: Double, anchor: UnitPoint
    public init(_ scale: Double, anchor: UnitPoint = .center) { (self.scale, self.anchor) = (scale, anchor) }
    public func body(content: Content, phase: TransitionPhase) -> some View { content.scaleEffect(phase.isIdentity ? 1 : scale, anchor: anchor) }
}
public struct OffsetTransition: Transition {
    public var offset: CGSize
    public init(_ offset: CGSize) { self.offset = offset }
    public func body(content: Content, phase: TransitionPhase) -> some View { content.offset(phase.isIdentity ? .zero : offset) }
}
public struct MoveTransition: Transition {
    public var edge: Edge
    public init(edge: Edge) { self.edge = edge }
    public func body(content: Content, phase: TransitionPhase) -> some View { let there = phase.isIdentity, edge = edge; return content.visualEffect { v, g in v.offset(there ? .zero : edge.away(g.size)) } }
}
public struct SlideTransition: Transition {
    public init() {}
    public func body(content: Content, phase: TransitionPhase) -> some View { let side = phase.value; return content.visualEffect { v, g in v.offset(x: g.size.width * side) } }
}
public struct PushTransition: Transition {
    public var edge: Edge
    public init(edge: Edge) { self.edge = edge }
    public func body(content: Content, phase: TransitionPhase) -> some View {
        let side = -phase.value, there = phase.isIdentity, edge = edge
        return content.visualEffect { v, g in let way = edge.away(g.size); return v.offset(x: way.width * side, y: way.height * side) }.opacity(there ? 1 : 0)
    }
}
public struct AsymmetricTransition<Insertion: Transition, Removal: Transition>: Transition {
    public var insertion: Insertion, removal: Removal
    public init(insertion: Insertion, removal: Removal) { (self.insertion, self.removal) = (insertion, removal) }
    public func body(content: Content, phase: TransitionPhase) -> some View { removal.apply(content: insertion.apply(content: content, phase: phase == .willAppear ? phase : .identity), phase: phase == .didDisappear ? phase : .identity) }
}
struct BothTransition<A: Transition, B: Transition>: Transition { let a: A, b: B; func body(content: Content, phase: TransitionPhase) -> some View { b.apply(content: a.apply(content: content, phase: phase), phase: phase) } }
struct TimedTransition<A: Transition>: Transition { let own: A, by: Animation?; func body(content: Content, phase: TransitionPhase) -> some View { own.apply(content: content, phase: phase).animation(by) } }
private extension Edge {
    /// How far something of this size goes to be past the edge that it had
    nonisolated func away(_ s: CGSize) -> CGSize {
        switch self { case .top: CGSize(width: 0, height: -s.height); case .bottom: CGSize(width: 0, height: s.height); case .leading: CGSize(width: -s.width, height: 0); case .trailing: CGSize(width: s.width, height: 0) }
    }
}
/// Those that a view does as `AnyTransition`'s own are done: by the edges that it has on the screen, and not as modifiers.
protocol SystemTransition { @MainActor var any: AnyTransition { get } }
extension ScaleTransition: SystemTransition { var any: AnyTransition { .scale(scale: CGFloat(scale), anchor: anchor) } }
extension OffsetTransition: SystemTransition { var any: AnyTransition { .offset(offset) } }
extension MoveTransition: SystemTransition { var any: AnyTransition { .move(edge: edge) } }
extension SlideTransition: SystemTransition { var any: AnyTransition { .slide } }
extension PushTransition: SystemTransition { var any: AnyTransition { .push(from: edge) } }
extension AsymmetricTransition: SystemTransition { var any: AnyTransition { .asymmetric(insertion: AnyTransition(insertion), removal: AnyTransition(removal)) } }
extension BothTransition: SystemTransition { var any: AnyTransition { AnyTransition(a).combined(with: AnyTransition(b)) } }
extension TimedTransition: SystemTransition { var any: AnyTransition { AnyTransition(own).animation(by) } }
extension Transition where Self == ScaleTransition { public static var scale: Self { Self(1e-5) }; public static func scale(_ scale: Double, anchor: UnitPoint = .center) -> Self { Self(scale, anchor: anchor) } }
extension Transition where Self == OffsetTransition { public static func offset(_ s: CGSize) -> Self { Self(s) }; public static func offset(x: CGFloat = 0, y: CGFloat = 0) -> Self { Self(CGSize(width: x, height: y)) } }
extension Transition where Self == MoveTransition { public static func move(edge: Edge) -> Self { Self(edge: edge) } }
extension Transition where Self == SlideTransition { public static var slide: Self { Self() } }
extension Transition where Self == PushTransition { public static func push(from edge: Edge) -> Self { Self(edge: edge) } }
extension Transition {
    public static func asymmetric<A: Transition, B: Transition>(insertion: A, removal: B) -> Self where Self == AsymmetricTransition<A, B> { Self(insertion: insertion, removal: removal) }
    public func combined<T: Transition>(with other: T) -> some Transition { BothTransition(a: self, b: other) }
    public func animation(_ a: Animation?) -> some Transition { TimedTransition(own: self, by: a) }
    @ViewBuilder public func apply<V: View>(content: V, phase: TransitionPhase) -> some View { body(content: PlaceholderContentView<Self>(), phase: phase).holding(content) }
}
public struct AnyTransition: @unchecked Sendable {
    indirect enum Own { case opacity, scale(CGFloat, UnitPoint), slide, identity, move(Edge), push(Edge), offset(CGSize), both(AnyTransition, AnyTransition), sides(AnyTransition, AnyTransition), glass(GlassWay), timed(AnyTransition, Animation?), modifiers(Any, Any), custom(any Transition), blurReplace }
    let own: Own
    init(own o: Own) { own = o }
    public init<T: Transition>(_ t: T) { own = MainActor.assumeIsolated { (t as? any SystemTransition)?.any.own } ?? .custom(t) }
    public static let opacity = Self(own: .opacity), scale = Self(own: .scale(0, .center)), slide = Self(own: .slide), identity = Self(own: .identity)
    public static func scale(scale: CGFloat, anchor: UnitPoint = .center) -> Self { Self(own: .scale(scale, anchor)) }
    public static func move(edge: Edge) -> Self { Self(own: .move(edge)) }
    public static func push(from: Edge) -> Self { Self(own: .push(from)) }
    public static func offset(_ s: CGSize) -> Self { Self(own: .offset(s)) }
    public static func offset(x: CGFloat = 0, y: CGFloat = 0) -> Self { Self(own: .offset(CGSize(width: x, height: y))) }
    public static func modifier<M: ViewModifier>(active: M, identity: M) -> Self { Self(own: .modifiers(active, identity)) }
    public static func asymmetric(insertion: Self, removal: Self) -> Self { Self(own: .sides(insertion, removal)) }
    public func combined(with o: Self) -> Self { Self(own: .both(self, o)) }
    public func animation(_ a: Animation?) -> Self { Self(own: .timed(self, a)) }
}
public struct ContentTransition: Equatable, Sendable { let own: Int; var down = false, value: Double?, symbol: SymbolCall?; public static let identity = Self(own: 0), interpolate = Self(own: 1), opacity = Self(own: 2), numericText = Self(own: 3); /* what nobody said: none of the others */ static let usual = Self(own: 4); public static func numericText(countsDown: Bool = false) -> Self { var t = numericText; t.down = countsDown; return t }; public static func numericText(value: Double) -> Self { var t = numericText; t.value = value; return t } }

// MARK: Views of the time

public enum TimelineScheduleMode: Sendable { case normal, lowFrequency }
public protocol TimelineSchedule { associatedtype Entries: Sequence where Entries.Element == Date; typealias Mode = TimelineScheduleMode; func entries(from: Date, mode: TimelineScheduleMode) -> Entries }
public struct PeriodicTimelineSchedule: TimelineSchedule, Sendable { let start: Date, every: TimeInterval; public init(from: Date, by: TimeInterval) { (start, every) = (from, by) }; public func entries(from d: Date, mode: TimelineScheduleMode) -> UnfoldFirstSequence<Date> { let n = max(0, (d.timeIntervalSince(start) / every).rounded(.down)), step = every; return sequence(first: start + n * step) { $0 + step } } }
public struct AnimationTimelineSchedule: TimelineSchedule, Sendable { let least: Double?, paused: Bool; public init(minimumInterval: Double? = nil, paused: Bool = false) { (least, self.paused) = (minimumInterval, paused) }; public func entries(from d: Date, mode: TimelineScheduleMode) -> UnfoldFirstSequence<Date> { let step = least ?? 1 / 60, stopped = paused; return sequence(first: d) { stopped ? nil : $0 + step } } }
public struct EveryMinuteTimelineSchedule: TimelineSchedule, Sendable { public init() {}; public func entries(from d: Date, mode: TimelineScheduleMode) -> UnfoldFirstSequence<Date> { sequence(first: Date(timeIntervalSinceReferenceDate: (d.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60)) { $0 + 60 } } }
public struct ExplicitTimelineSchedule<Entries: Sequence>: TimelineSchedule where Entries.Element == Date { let all: Entries; public init(_ e: Entries) { all = e }; public func entries(from: Date, mode: TimelineScheduleMode) -> Entries { all } }
extension TimelineSchedule where Self == PeriodicTimelineSchedule { public static func periodic(from: Date, by: TimeInterval) -> Self { Self(from: from, by: by) } }
extension TimelineSchedule where Self == AnimationTimelineSchedule { public static var animation: Self { Self() }; public static func animation(minimumInterval: Double? = nil, paused: Bool = false) -> Self { Self(minimumInterval: minimumInterval, paused: paused) } }
extension TimelineSchedule where Self == EveryMinuteTimelineSchedule { public static var everyMinute: Self { Self() } }
extension TimelineSchedule { public static func explicit<S: Sequence>(_ s: S) -> Self where Self == ExplicitTimelineSchedule<S>, S.Element == Date { Self(s) } }
public struct TimelineViewDefaultContext: Sendable { public enum Cadence: Comparable, Sendable { case live, seconds, minutes }; public let date: Date, cadence: Cadence
    /// Nothing is drawn ahead for a screen that is always on.
    public func invalidateTimelineContent() {}
}
public struct TimelineView<Schedule: TimelineSchedule, Content> { public typealias Context = TimelineViewDefaultContext; let schedule: Schedule, content: (Context) -> Content }
extension TimelineView: View where Content: View { public typealias Body = Never; public var body: Never { unready("the body of a TimelineView") }; public nonisolated init(_ schedule: Schedule, @ViewBuilder content: @escaping (TimelineViewDefaultContext) -> Content) { (self.schedule, self.content) = (schedule, content) } }

/// What a modifier changes moves as it says, and what it is around doesn't for that.
public struct TimedModifier<M: ViewModifier>: ViewModifier { let own: M, by: Animation?; public func body(content: Content) -> some View { content.animation(by) { $0.modifier(own) } } }
public struct ToldModifier<M: ViewModifier>: ViewModifier { let own: M, change: (inout Transaction) -> Void; public func body(content: Content) -> some View { content.transaction(change) { $0.modifier(own) } } }
extension ViewModifier {
    public func animation(_ a: Animation?) -> some ViewModifier { TimedModifier(own: self, by: a) }
    public nonisolated func transaction(_ change: @escaping (inout Transaction) -> Void) -> some ViewModifier { ToldModifier(own: self, change: change) }
}
extension View {
    public nonisolated func animation(_ a: Animation?) -> some View { kept("animation", a as Any) }
    public nonisolated func animation<V: Equatable>(_ a: Animation?, value: V) -> some View { kept("animation", a as Any, value) }
    public nonisolated func animation<V: View>(_ a: Animation?, @ViewBuilder body: (PlaceholderContentView<Self>) -> V) -> some View { body(PlaceholderContentView()).holding(self, apart: true).kept("animation", a as Any) }
    public nonisolated func transaction(_ change: @escaping (inout Transaction) -> Void) -> some View { kept("transaction", change) }
    public nonisolated func transaction<V: Equatable>(value: V, _ change: @escaping (inout Transaction) -> Void) -> some View { kept("transaction", value, change) }
    public nonisolated func transaction<V: View>(_ change: @escaping (inout Transaction) -> Void, @ViewBuilder body: (PlaceholderContentView<Self>) -> V) -> some View { body(PlaceholderContentView()).holding(self, apart: true).kept("transaction", change) }
    /// What stands in the place that a closure was given for it. `apart` is what changes as all around does, and not as is said for what the closure makes of it.
    @_spi(Modules) public nonisolated func holding(_ content: Any, apart: Bool = false) -> some View { kept("holding", content, apart) }
    public nonisolated func transition(_ t: AnyTransition) -> some View { kept("transition", t) }
    @_disfavoredOverload public nonisolated func transition<T: Transition>(_ t: T) -> some View { kept("transition", t) }
    public nonisolated func contentTransition(_ t: ContentTransition) -> some View { kept("contentTransition", t) }
    public nonisolated func matchedGeometryEffect<ID: Hashable>(id: ID, in space: Namespace.ID, properties: MatchedGeometryProperties = .frame, anchor: UnitPoint = .center, isSource: Bool = true) -> some View { kept("matchedGeometryEffect", AnyHashable(id), space, properties, anchor, isSource) }
    public nonisolated func geometryGroup() -> some View { kept("geometryGroup") }
}
public struct MatchedGeometryProperties: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let position = Self(rawValue: 1), size = Self(rawValue: 2), frame: Self = [.position, .size] }
