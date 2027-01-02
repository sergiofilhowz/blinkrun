import Foundation

// What moves by itself: along keyframes, or from one phase to the next.

// MARK: Keyframes

/// What an app makes a type of has a body of ours; ours are their own, and the `return` keeps the builder away from them.
public protocol Keyframes<Value> { associatedtype Value; associatedtype Body: Keyframes where Body.Value == Value; @KeyframesBuilder<Value> var body: Body { get } }
public protocol KeyframeTrackContent<Value> {
    associatedtype Value: Animatable = CGFloat
    associatedtype Body: KeyframeTrackContent where Body.Value == Value
    @KeyframeTrackContentBuilder<Value> var body: Body { get }
    var _steps: [KeyframeStep<Value>] { get }
}
extension KeyframeTrackContent { public var _steps: [KeyframeStep<Value>] { body._steps } }
/// Steps one after the other, as a builder joins them.
public struct KeyframeSteps<Value: Animatable>: KeyframeTrackContent { public let _steps: [KeyframeStep<Value>]; public var body: Self { return self } }
public struct KeyframeStep<Value> {
    public enum Way { case linear(UnitCurve), cubic, spring(Spring), jump }
    public let to: Value, way: Way
    /// A spring without one goes on until nothing is left to see of it.
    public fileprivate(set) var duration: TimeInterval?
    /// How fast it is there at both ends, where the app says so.
    var push: Value?, pull: Value?
    init(_ to: Value, _ duration: TimeInterval?, _ way: Way, push: Value? = nil, pull: Value? = nil) { (self.to, self.duration, self.way, self.push, self.pull) = (to, duration, way, push, pull) }
}
@resultBuilder public struct KeyframeTrackContentBuilder<Value: Animatable> {
    /// Those of one of two ways, whichever the app took.
    public struct Conditional<ConditionalValue, First: KeyframeTrackContent, Second: KeyframeTrackContent>: KeyframeTrackContent where ConditionalValue == First.Value, First.Value == Second.Value {
        public typealias Value = ConditionalValue
        public let _steps: [KeyframeStep<ConditionalValue>]
        public var body: Self { return self }
    }
    public static func buildExpression<K: KeyframeTrackContent>(_ k: K) -> K where K.Value == Value { k }
    public static func buildBlock() -> some KeyframeTrackContent<Value> { KeyframeSteps<Value>(_steps: []) }
    public static func buildPartialBlock<K: KeyframeTrackContent>(first: K) -> K where K.Value == Value { first }
    public static func buildPartialBlock(accumulated: some KeyframeTrackContent<Value>, next: some KeyframeTrackContent<Value>) -> some KeyframeTrackContent<Value> { KeyframeSteps(_steps: accumulated._steps + next._steps) }
    public static func buildArray(_ all: [some KeyframeTrackContent<Value>]) -> some KeyframeTrackContent<Value> { KeyframeSteps(_steps: all.flatMap(\._steps)) }
    public static func buildEither<First: KeyframeTrackContent, Second: KeyframeTrackContent>(first: First) -> Conditional<Value, First, Second> where First.Value == Value, First.Value == Second.Value { Conditional(_steps: first._steps) }
    public static func buildEither<First: KeyframeTrackContent, Second: KeyframeTrackContent>(second: Second) -> Conditional<Value, First, Second> where First.Value == Value, First.Value == Second.Value { Conditional(_steps: second._steps) }
}
public struct LinearKeyframe<Value: Animatable>: KeyframeTrackContent { public let _steps: [KeyframeStep<Value>]; public var body: Self { return self }; public init(_ to: Value, duration: TimeInterval, timingCurve: UnitCurve = .linear) { _steps = [KeyframeStep(to, duration, .linear(timingCurve))] } }
public struct CubicKeyframe<Value: Animatable>: KeyframeTrackContent { public let _steps: [KeyframeStep<Value>]; public var body: Self { return self }; public init(_ to: Value, duration: TimeInterval, startVelocity: Value? = nil, endVelocity: Value? = nil) { _steps = [KeyframeStep(to, duration, .cubic, push: startVelocity, pull: endVelocity)] } }
public struct SpringKeyframe<Value: Animatable>: KeyframeTrackContent { public let _steps: [KeyframeStep<Value>]; public var body: Self { return self }; public init(_ to: Value, duration: TimeInterval? = nil, spring: Spring = Spring(), startVelocity: Value? = nil) { _steps = [KeyframeStep(to, duration, .spring(spring), push: startVelocity)] } }
public struct MoveKeyframe<Value: Animatable>: KeyframeTrackContent { public let _steps: [KeyframeStep<Value>]; public var body: Self { return self }; public init(_ to: Value) { _steps = [KeyframeStep(to, 0, .jump)] } }

/// One track of any kind: how long it is, and what it makes of a value some time after its start.
protocol Tracked { func lasts<Root>(from: Root) -> Double; func put<Root>(_ time: Double, into v: inout Root, from: Root) }
public struct KeyframeTrack<Root, Value, Content: KeyframeTrackContent>: Keyframes where Value == Content.Value { public var body: Self { return self }; let path: AnyKeyPath, steps: [KeyframeStep<Value>] }
extension KeyframeTrack {
    public init(_ path: WritableKeyPath<Root, Value>, @KeyframeTrackContentBuilder<Value> content: () -> Content) { self.path = path; steps = content()._steps }
    public init(@KeyframeTrackContentBuilder<Root> content: () -> Content) where Root == Value { path = \Root.self; steps = content()._steps }
}
extension KeyframeTrack: Tracked {
    func lasts<R>(from: R) -> Double { (path as? WritableKeyPath<R, Value>).map { Self.walk(.infinity, from[keyPath: $0].animatableData, steps).long } ?? 0 }
    func put<R>(_ time: Double, into v: inout R, from: R) {
        guard let p = path as? WritableKeyPath<R, Value> else { return }
        let start = from[keyPath: p]
        var now = start
        now.animatableData = Self.walk(time, start.animatableData, steps).at
        v[keyPath: p] = now
    }
    private typealias Data = Value.AnimatableData
    private static func times(_ v: Data, _ k: Double) -> Data { var v = v; v.scale(by: k); return v }
    /// Each step starts where the one before it was, and as fast. A cubic one ends as fast as what comes after it starts, and between
    /// two of its kind that is by the way from the one before to the one after.
    private static func walk(_ time: Double, _ start: Data, _ steps: [KeyframeStep<Value>]) -> (at: Data, long: Double) {
        var at = start, speed = Data.zero, from = 0.0
        for (i, s) in steps.enumerated() {
            let to = s.to.animatableData
            var long = s.duration ?? 0
            if s.duration == nil, case .spring(let g) = s.way { long = g.settlingDuration(target: to - at, initialVelocity: s.push?.animatableData ?? speed, epsilon: 1e-4) }
            let now = time - from, isLast = i == steps.count - 1
            let t = min(max(now, 0), long), here = now <= long || isLast && time.isFinite
            switch s.way {
            case .jump: (at, speed) = (to, .zero)
            case .linear(let c):
                let way = to - at
                if here { return (long > 0 ? at + times(way, c.value(at: t / long)) : to, 0) }
                (at, speed) = (to, long > 0 ? times(way, c.velocity(at: 1) / long) : .zero)
            case .spring(let g):
                let way = to - at, push = s.push?.animatableData ?? speed
                let now = at + g.value(target: way, initialVelocity: push, time: here ? t : long)
                if here { return (now, 0) }
                (at, speed) = (now, g.velocity(target: way, initialVelocity: push, time: long))
            case .cubic:
                let a = s.push?.animatableData ?? speed, b = s.pull?.animatableData ?? leaving(to, long, i, at, steps)
                if here {
                    guard long > 0 else { return (to, 0) }
                    let x = t / long, x2 = x * x, x3 = x2 * x
                    return (times(at, 2 * x3 - 3 * x2 + 1) + times(a, (x3 - 2 * x2 + x) * long) + times(to, 3 * x2 - 2 * x3) + times(b, (x3 - x2) * long), 0)
                }
                (at, speed) = (to, b)
            }
            from += long
        }
        return (at, from)
    }
    private static func leaving(_ to: Data, _ long: Double, _ i: Int, _ was: Data, _ steps: [KeyframeStep<Value>]) -> Data {
        guard i + 1 < steps.count else { return .zero }
        let next = steps[i + 1], way = next.to.animatableData, after = next.duration ?? 0
        switch next.way {
        case .linear(let c): return after > 0 ? times(way - to, c.velocity(at: 0) / after) : .zero
        case .cubic, .spring: return next.push?.animatableData ?? times(way - was, 1 / max(1e-9, long + after))
        case .jump: return .zero
        }
    }
}
public struct AllKeyframes<Value>: Keyframes {
    let tracks: [any Tracked]
    public var body: Self { return self }
    static func tracks<K: Keyframes>(_ k: K) -> [any Tracked] { if let a = k as? AllKeyframes<K.Value> { return a.tracks }; return (k as? any Tracked).map { [$0] } ?? tracks(k.body) }
}
@resultBuilder public struct KeyframesBuilder<Value> {
    // Tracks, one beside the other. What one of them is of, among keyframes, is its root, and not the property that it moves.
    public static func buildExpression<V, C>(_ t: KeyframeTrack<Value, V, C>) -> AllKeyframes<Value> { AllKeyframes(tracks: [t]) }
    public static func buildExpression<K: Keyframes>(_ k: K) -> K where K.Value == Value { k }
    public static func buildPartialBlock<K: Keyframes>(first: K) -> K where K.Value == Value { first }
    public static func buildPartialBlock(accumulated: some Keyframes<Value>, next: some Keyframes<Value>) -> some Keyframes<Value> { AllKeyframes(tracks: AllKeyframes<Value>.tracks(accumulated) + AllKeyframes<Value>.tracks(next)) }
    public static func buildFinalResult<K: Keyframes>(_ k: K) -> K where K.Value == Value { k }
    // Or what one track is of, one after the other
    public static func buildExpression<K: KeyframeTrackContent>(_ k: K) -> K where K.Value == Value { k }
    @_disfavoredOverload public static func buildBlock() -> some Keyframes<Value> { AllKeyframes<Value>(tracks: []) }
    public static func buildBlock() -> some KeyframeTrackContent<Value> where Value: Animatable { KeyframeSteps<Value>(_steps: []) }
    public static func buildPartialBlock<K: KeyframeTrackContent>(first: K) -> K where K.Value == Value { first }
    public static func buildPartialBlock(accumulated: some KeyframeTrackContent<Value>, next: some KeyframeTrackContent<Value>) -> some KeyframeTrackContent<Value> { KeyframeSteps(_steps: accumulated._steps + next._steps) }
    public static func buildArray(_ all: [some KeyframeTrackContent<Value>]) -> some KeyframeTrackContent<Value> { KeyframeSteps(_steps: all.flatMap(\._steps)) }
    public static func buildEither<First: KeyframeTrackContent, Second: KeyframeTrackContent>(first: First) -> KeyframeTrackContentBuilder<Value>.Conditional<Value, First, Second> where First.Value == Value, First.Value == Second.Value { KeyframeTrackContentBuilder<Value>.Conditional(_steps: first._steps) }
    public static func buildEither<First: KeyframeTrackContent, Second: KeyframeTrackContent>(second: Second) -> KeyframeTrackContentBuilder<Value>.Conditional<Value, First, Second> where First.Value == Value, First.Value == Second.Value { KeyframeTrackContentBuilder<Value>.Conditional(_steps: second._steps) }
    public static func buildFinalResult<K: KeyframeTrackContent>(_ k: K) -> KeyframeTrack<Value, Value, K> where K.Value == Value { KeyframeTrack { k } }
}
/// Where a value is along all its tracks.
public struct KeyframeTimeline<Value> {
    private let first: Value, tracks: [any Tracked]
    public let duration: TimeInterval
    public init(initialValue: Value, @KeyframesBuilder<Value> content: () -> some Keyframes<Value>) { self.init(initialValue, content()) }
    init(_ v: Value, _ k: any Keyframes<Value>) {
        first = v
        func flat<K: Keyframes>(_ k: K) -> [any Tracked] { AllKeyframes<K.Value>.tracks(k) }
        let all = flat(k)
        tracks = all
        duration = all.map { $0.lasts(from: v) }.max() ?? 0
    }
    public func value(time: Double) -> Value { var v = first; for t in tracks { t.put(time, into: &v, from: first) }; return v }
    public func value(progress: Double) -> Value { value(time: progress * duration) }
}

// MARK: Views that go through them

/// What a view that never moves by an app's word has to be told.
struct Untold: Equatable {}
struct Keyframed<Of: View, Value, T: Equatable, V: View>: View {
    let own: Of, first: Value, trigger: T, repeats: Bool, content: (PlaceholderContentView<Of>, Value) -> V, keyframes: (Value) -> any Keyframes<Value>
    @State private var line: KeyframeTimeline<Value>?
    @State private var from = Date()
    @State private var rests: Value?
    private var isTold: Bool { !(trigger is Untold) }
    private func now(_ d: Date) -> Value {
        guard let line else { return rests ?? first }
        let t = max(0, d.timeIntervalSince(from))
        return line.value(time: repeats && !isTold && line.duration > 0 ? t.truncatingRemainder(dividingBy: line.duration) : t)
    }
    private func go() {
        let l = KeyframeTimeline(rests ?? first, keyframes(rests ?? first)), began = Date()
        (line, from) = (l, began)
        if isTold || !repeats { Frame.after(l.duration) { if from == began { rests = l.value(time: l.duration); line = nil } } }
    }
    var body: some View {
        TimelineView(.animation(paused: line == nil)) { c in content(PlaceholderContentView<Of>(), now(c.date)).holding(own) }
            .onAppear { if !isTold { go() } }
            .onChange(of: trigger) { go() }
    }
}
struct PhasesView<Of: View, P: Equatable, T: Equatable, V: View>: View {
    let own: Of, phases: [P], trigger: T, content: (PlaceholderContentView<Of>, P) -> V, animation: (P) -> Animation?
    @State private var at = 0
    @State private var isGoing = false
    @State private var here = false
    private var isTold: Bool { !(trigger is Untold) }
    /// Each phase begins once the one before it has come to rest; told by the app, they go round once.
    private func next() {
        guard here, phases.count > 1 else { isGoing = false; return }
        isGoing = true
        let i = (at + 1) % phases.count
        withAnimation(animation(phases[i]), completionCriteria: .removed) { at = i } completion: { if isTold, i == 0 { isGoing = false } else { next() } }
    }
    var body: some View {
        content(PlaceholderContentView<Of>(), phases[min(at, phases.count - 1)]).holding(own)
            .onAppear { here = true; if !isTold { next() } }
            .onDisappear { here = false }
            .onChange(of: trigger) { if !isGoing { next() } }
    }
}
extension View {
    public nonisolated func keyframeAnimator<V, K: Keyframes>(initialValue: V, repeating: Bool = true, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, V) -> some View, @KeyframesBuilder<V> keyframes: @escaping (V) -> K) -> some View where K.Value == V { Keyframed(own: self, first: initialValue, trigger: Untold(), repeats: repeating, content: content, keyframes: keyframes) }
    public nonisolated func keyframeAnimator<V, K: Keyframes>(initialValue: V, trigger: some Equatable, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, V) -> some View, @KeyframesBuilder<V> keyframes: @escaping (V) -> K) -> some View where K.Value == V { Keyframed(own: self, first: initialValue, trigger: trigger, repeats: false, content: content, keyframes: keyframes) }
    public nonisolated func phaseAnimator<P: Equatable>(_ phases: some Sequence<P>, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, P) -> some View, animation: @escaping (P) -> Animation? = { _ in .default }) -> some View { PhasesView(own: self, phases: Array(phases), trigger: Untold(), content: content, animation: animation) }
    public nonisolated func phaseAnimator<P: Equatable>(_ phases: some Sequence<P>, trigger: some Equatable, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, P) -> some View, animation: @escaping (P) -> Animation? = { _ in .default }) -> some View { PhasesView(own: self, phases: Array(phases), trigger: trigger, content: content, animation: animation) }
}
/// The same as views of their own.
nonisolated public struct PhaseAnimator<Phase: Equatable, Content: View>: View {
    private let all: AnyView
    public nonisolated init(_ phases: some Sequence<Phase>, @ViewBuilder content: @escaping (Phase) -> Content, animation: @escaping (Phase) -> Animation? = { _ in .default }) { all = AnyView(EmptyView().phaseAnimator(phases, content: { content($1) }, animation: animation)) }
    public nonisolated init(_ phases: some Sequence<Phase>, trigger: some Equatable, @ViewBuilder content: @escaping (Phase) -> Content, animation: @escaping (Phase) -> Animation? = { _ in .default }) { all = AnyView(EmptyView().phaseAnimator(phases, trigger: trigger, content: { content($1) }, animation: animation)) }
    public var body: some View { all }
}
nonisolated public struct KeyframeAnimator<Value, KeyframePath: Keyframes, Content: View>: View where KeyframePath.Value == Value {
    private let all: AnyView
    public nonisolated init(initialValue: Value, repeating: Bool = true, @ViewBuilder content: @escaping (Value) -> Content, @KeyframesBuilder<Value> keyframes: @escaping (Value) -> KeyframePath) { all = AnyView(Keyframed(own: EmptyView(), first: initialValue, trigger: Untold(), repeats: repeating, content: { content($1) }, keyframes: keyframes)) }
    public nonisolated init(initialValue: Value, trigger: some Equatable, @ViewBuilder content: @escaping (Value) -> Content, @KeyframesBuilder<Value> keyframes: @escaping (Value) -> KeyframePath) { all = AnyView(Keyframed(own: EmptyView(), first: initialValue, trigger: trigger, repeats: false, content: { content($1) }, keyframes: keyframes)) }
    public var body: some View { all }
}
