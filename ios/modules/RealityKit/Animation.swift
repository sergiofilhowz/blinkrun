// What changes by the clock: places, sizes, turns and whatever else an app names.

public struct AnimationTimingFunction: Equatable, Sendable {
    let a: SIMD2<Float>, b: SIMD2<Float>
    private init(_ x: Float, _ y: Float, _ z: Float, _ w: Float) { (a, b) = (SIMD2(x, y), SIMD2(z, w)) }
    public static let `default` = Self(0.25, 0.1, 0.25, 1), linear = Self(0, 0, 1, 1), easeIn = Self(0.42, 0, 1, 1), easeOut = Self(0, 0, 0.58, 1), easeInOut = Self(0.42, 0, 0.58, 1)
    public static func cubicBezier(controlPoint1 a: SIMD2<Float>, controlPoint2 b: SIMD2<Float>) -> Self { Self(a.x, a.y, b.x, b.y) }
    func callAsFunction(_ x: Float) -> Float {
        if self == .linear || x <= 0 || x >= 1 { return x }
        func at(_ t: Float, _ p: Float, _ q: Float) -> Float { let u = 1 - t; return 3 * u * u * t * p + 3 * u * t * t * q + t * t * t }
        var (lo, hi): (Float, Float) = (0, 1)
        for _ in 0..<24 { let m = (lo + hi) / 2; if at(m, a.x, b.x) < x { lo = m } else { hi = m } }
        return at((lo + hi) / 2, a.y, b.y)
    }
}
public enum AnimationRepeatMode: Hashable, Codable, Sendable { case none, `repeat`, autoReverse, cumulative }
public struct AnimationFillMode: OptionSet, Hashable, Sendable { public let rawValue: UInt8; public init(rawValue: UInt8) { self.rawValue = rawValue }; public static let none: Self = [], forwards = Self(rawValue: 1), backwards = Self(rawValue: 2), both: Self = [.forwards, .backwards] }
public enum AnimationInterpolation: Hashable, Sendable { case linear, nearest }

/// What of an entity changes
public enum BindTarget: Hashable, Sendable {
    public struct EntityPath: Hashable, Sendable { let way: [String]; public func entity(_ n: String) -> Self { Self(way: way + [n]) }; public var transform: BindTarget { .path(way, "transform") }; public func parameter(_ n: String) -> BindTarget { .path(way, n) }; public var jointTransforms: BindTarget { .path(way, "joints") }; public var opacity: BindTarget { .path(way, "opacity") } }
    case transform, jointTransforms, parameter(String), path([String], String)
    public static let opacity = BindTarget.parameter("opacity"), scale = BindTarget.parameter("scale"), translation = BindTarget.parameter("translation"), rotation = BindTarget.parameter("rotation")
    public static func entity(_ n: String) -> EntityPath { EntityPath(way: [n]) }
}

@MainActor @preconcurrency public protocol AnimationDefinition {
    var name: String { get set }
    var blendLayer: Int32 { get set }
    var fillMode: AnimationFillMode { get set }
    var bindTarget: BindTarget? { get }
    var trimStart: TimeInterval? { get set }
    var trimEnd: TimeInterval? { get set }
    var trimDuration: TimeInterval? { get set }
    var offset: TimeInterval { get set }
    var delay: TimeInterval { get set }
    var speed: Float { get set }
    var duration: TimeInterval { get }
}
/// What an animation does at a moment of its own
@MainActor protocol Course: AnimationDefinition { var span: Double { get }; var round: AnimationRepeatMode { get }; func show(_ t: Double, on e: Entity, from s: Start, _ share: Float) }
/// How things stood when it began
@MainActor final class Start { var was: [BindTarget: Any] = [:]; func value<V>(_ b: BindTarget, _ make: () -> V) -> V { if let v = was[b] as? V { return v }; let v = make(); was[b] = v; return v } }
extension Course { public var duration: TimeInterval { trimDuration ?? (trimEnd ?? span) - (trimStart ?? 0) } }

extension Entity {
    /// What a target names is read and written by the kind of its value.
    func look<V>(_ b: BindTarget, _ v: V.Type) -> V? {
        switch b {
        case .transform: return transform as? V
        case .jointTransforms: return (self as? any HasModel).flatMap { JointTransforms($0.jointTransforms) as? V }
        case .path(let way, let what): return Self.down(self, way)?.look(what == "transform" ? .transform : what == "joints" ? .jointTransforms : .parameter(what), v)
        case .parameter("opacity"): return (part(OpacityComponent.self)?.opacity ?? 1) as? V
        case .parameter("scale"): return scale as? V
        case .parameter("translation"): return position as? V
        case .parameter("rotation"): return orientation as? V
        case .parameter(let n): return parameters[n] as? V
        }
    }
    func show(_ v: Any, at b: BindTarget) {
        switch b {
        case .transform: if let t = v as? Transform { transform = t }
        case .jointTransforms: if let t = v as? JointTransforms { (self as? any HasModel)?.jointTransforms = Array(t) }
        case .path(let way, let what): Self.down(self, way)?.show(v, at: what == "transform" ? .transform : what == "joints" ? .jointTransforms : .parameter(what))
        case .parameter("opacity"): if let f = v as? Float { set(OpacityComponent(opacity: f)) }
        case .parameter("scale"): if let s = v as? SIMD3<Float> { scale = s }
        case .parameter("translation"): if let p = v as? SIMD3<Float> { position = p }
        case .parameter("rotation"): if let q = v as? simd_quatf { orientation = q }
        case .parameter(let n): if let d = v as? any BindableData { parameters[n] = d }
        }
    }
    private static func down(_ e: Entity, _ way: [String]) -> Entity? { var e = e; for n in way { guard let k = e.kids.first(where: { $0.name == n }) ?? e.findEntity(named: n) else { return nil }; e = k }; return e }
    public var parameters: ParameterSet { get { part(Parameters.self)?.all ?? ParameterSet() } set { set(Parameters(all: newValue)) } }
}
public typealias BindableData = AnimatableData
public struct ParameterSet { var all: [String: any BindableData] = [:]; public subscript(n: String) -> (any BindableData)? { get { all[n] } set { all[n] = newValue } } }
struct Parameters: Component { var all: ParameterSet }

// MARK: Kinds of animations

public struct FromToByAnimation<Value: AnimatableData>: Course {
    public var name: String, from: Value?, to: Value?, by: Value?, timing: AnimationTimingFunction, isAdditive: Bool, bindTarget: BindTarget?, blendLayer: Int32, repeatMode: AnimationRepeatMode, fillMode: AnimationFillMode, isScaleAnimated = true, isRotationAnimated = true, isTranslationAnimated = true
    public var trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval, delay: TimeInterval, speed: Float
    let span: Double
    var round: AnimationRepeatMode { repeatMode }
    public init(name: String = "", from: Value? = nil, to: Value? = nil, by: Value? = nil, duration: TimeInterval = 1, timing: AnimationTimingFunction = .linear, isAdditive: Bool = false, bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) {
        (self.name, self.from, self.to, self.by, span, self.timing, self.isAdditive, self.bindTarget, self.blendLayer, self.repeatMode, self.fillMode) = (name, from, to, by, duration, timing, isAdditive, bindTarget, blendLayer, repeatMode, fillMode)
        (self.trimStart, self.trimEnd, self.trimDuration, self.offset, self.delay, self.speed) = (trimStart, trimEnd, trimDuration, offset, delay, speed)
    }
    func show(_ t: Double, on e: Entity, from s: Start, _ share: Float) {
        let b = bindTarget ?? .transform
        guard let was = s.value(b, { e.look(b, Value.self) }) ?? from ?? to, let was = was as? any Blending else { return }
        func go<B: Blending>(_ was: B) {
            let from = from as? B, to = to as? B, by = by as? B
            let a = from ?? (to != nil && by != nil ? to! : was), z = to ?? by.map { a.added($0) } ?? was
            var v = a.blended(z, timing(Float(span > 0 ? t / span : 1)))
            if isAdditive { v = was.added(v) }
            if !(isScaleAnimated && isRotationAnimated && isTranslationAnimated), var t = v as? Transform, let w = was as? Transform {
                if !isScaleAnimated { t.scale = w.scale }; if !isRotationAnimated { t.rotation = w.rotation }; if !isTranslationAnimated { t.translation = w.translation }
                v = t as! B
            }
            e.show(share < 1 ? was.blended(v, share) : v, at: b)
        }
        go(was)
    }
}
public struct SampledAnimation<Value: AnimatableData>: Course {
    public var name: String, frames: [Value], start: TimeInterval, end: TimeInterval, frameInterval: Float, tweenMode: AnimationInterpolation, isAdditive: Bool, bindTarget: BindTarget?, blendLayer: Int32, repeatMode: AnimationRepeatMode, fillMode: AnimationFillMode
    public var trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval, delay: TimeInterval, speed: Float
    var span: Double { end - start }
    var round: AnimationRepeatMode { repeatMode }
    public init(frames: [Value], name: String = "", tweenMode: AnimationInterpolation = .linear, frameInterval: Float = 1 / 30, isAdditive: Bool = false, bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) {
        (self.frames, self.name, self.tweenMode, self.frameInterval, self.isAdditive, self.bindTarget, self.blendLayer, self.repeatMode, self.fillMode) = (frames, name, tweenMode, frameInterval, isAdditive, bindTarget, blendLayer, repeatMode, fillMode)
        (start, end) = (0, Double(frameInterval) * Double(frames.count))
        (self.trimStart, self.trimEnd, self.trimDuration, self.offset, self.delay, self.speed) = (trimStart, trimEnd, trimDuration, offset, delay, speed)
    }
    func show(_ t: Double, on e: Entity, from s: Start, _ share: Float) {
        guard !frames.isEmpty else { return }
        let b = bindTarget ?? .transform, x = Float(t) / frameInterval, i = min(frames.count - 1, Int(x)), j = min(frames.count - 1, i + 1)
        func go<B: Blending>(_ a: B) { e.show(tweenMode == .nearest ? a : a.blended(frames[j] as! B, x - Float(i)), at: b) }
        if let a = frames[i] as? any Blending { go(a) }
    }
}
/// Round a place, in turns
public struct OrbitAnimation: Course {
    public var name: String, axis: SIMD3<Float>, startTransform: Transform, spinClockwise: Bool, orientToPath: Bool, rotationCount: Float, bindTarget: BindTarget?, blendLayer: Int32, repeatMode: AnimationRepeatMode, fillMode: AnimationFillMode, isAdditive: Bool
    public var trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval, delay: TimeInterval, speed: Float
    let span: Double
    var round: AnimationRepeatMode { repeatMode }
    public init(name: String = "", duration: TimeInterval = 1, axis: SIMD3<Float> = SIMD3(0, 1, 0), startTransform: Transform = .identity, spinClockwise: Bool = false, orientToPath: Bool = false, rotationCount: Float = 1, bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], isAdditive: Bool = false, trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) {
        (self.name, span, self.axis, self.startTransform, self.spinClockwise, self.orientToPath, self.rotationCount, self.bindTarget, self.blendLayer, self.repeatMode, self.fillMode, self.isAdditive) = (name, duration, axis, startTransform, spinClockwise, orientToPath, rotationCount, bindTarget, blendLayer, repeatMode, fillMode, isAdditive)
        (self.trimStart, self.trimEnd, self.trimDuration, self.offset, self.delay, self.speed) = (trimStart, trimEnd, trimDuration, offset, delay, speed)
    }
    func show(_ t: Double, on e: Entity, from s: Start, _ share: Float) {
        let q = simd_quatf(angle: Float(span > 0 ? t / span : 1) * rotationCount * 2 * .pi * (spinClockwise ? -1 : 1), axis: simd_normalize(axis))
        var m = startTransform
        m.translation = q.act(m.translation)
        if orientToPath { m.rotation = q * m.rotation }
        e.show(isAdditive ? s.value(.transform) { e.transform }.added(m) : m, at: bindTarget ?? .transform)
    }
}
/// Several at once
public struct AnimationGroup: Course {
    public var name: String, group: [any AnimationDefinition], repeatMode: AnimationRepeatMode, fillMode: AnimationFillMode, blendLayer: Int32 = 0, bindTarget: BindTarget?
    public var trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval, delay: TimeInterval, speed: Float
    var span: Double { group.map { ($0.duration + $0.delay) / Double($0.speed) }.max() ?? 0 }
    var round: AnimationRepeatMode { repeatMode }
    public init(group: [any AnimationDefinition], name: String = "", repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) { (self.group, self.name, self.repeatMode, self.fillMode, self.trimStart, self.trimEnd, self.trimDuration, self.offset, self.delay, self.speed) = (group, name, repeatMode, fillMode, trimStart, trimEnd, trimDuration, offset, delay, speed) }
    func show(_ t: Double, on e: Entity, from s: Start, _ share: Float) { for g in group { (g as? any Course)?.play(t, on: e, from: s, share) } }
}
/// A part of another one
public struct AnimationView: Course {
    public var name: String, source: any AnimationDefinition, bindTarget: BindTarget?, blendLayer: Int32, repeatMode: AnimationRepeatMode, fillMode: AnimationFillMode
    public var trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval, delay: TimeInterval, speed: Float
    var span: Double { source.duration }
    var round: AnimationRepeatMode { repeatMode }
    public init(source: any AnimationDefinition, name: String = "", bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) { (self.source, self.name, self.bindTarget, self.blendLayer, self.repeatMode, self.fillMode, self.trimStart, self.trimEnd, self.trimDuration, self.offset, self.delay, self.speed) = (source, name, bindTarget, blendLayer, repeatMode, fillMode, trimStart, trimEnd, trimDuration, offset, delay, speed) }
    func show(_ t: Double, on e: Entity, from s: Start, _ share: Float) { (source as? any Course)?.show(t, on: e, from: s, share) }
}
/// One after the other, which is how a sequence is kept
struct Row: Course {
    var name = "", all: [any Course], bindTarget: BindTarget?, blendLayer: Int32 = 0, fillMode: AnimationFillMode = [], trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1
    var span: Double { all.reduce(0) { $0 + $1.whole } }
    var round: AnimationRepeatMode { .none }
    func show(_ t: Double, on e: Entity, from s: Start, _ share: Float) {
        var t = t
        for (i, a) in all.enumerated() { if t < a.whole || i == all.count - 1 { a.play(t, on: e, from: s, share); return }; t -= a.whole }
    }
}
/// Several times over
struct Again: Course {
    var name = "", one: any Course, times: Double, bindTarget: BindTarget?, blendLayer: Int32 = 0, fillMode: AnimationFillMode = [], trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1
    var span: Double { one.whole * times }
    var round: AnimationRepeatMode { .none }
    func show(_ t: Double, on e: Entity, from s: Start, _ share: Float) { let w = one.whole; one.play(w > 0 && t < span ? t.truncatingRemainder(dividingBy: w) : w, on: e, from: s, share) }
}
extension Course {
    /// From its start to its end, with what it waits for
    var whole: Double { round == .none ? delay + duration / Double(speed) : .infinity }
    /// At a moment of whoever plays it
    func play(_ t: Double, on e: Entity, from s: Start, _ share: Float) {
        var t = (t - delay) * Double(speed)
        if t < 0 { guard fillMode.contains(.backwards) else { return }; t = 0 }
        t += offset
        let d = duration
        switch round {
        case .none: t = min(t, d)
        case .repeat, .cumulative: if d > 0 { t = t.truncatingRemainder(dividingBy: d) }
        case .autoReverse: if d > 0 { t = t.truncatingRemainder(dividingBy: 2 * d); if t > d { t = 2 * d - t } }
        }
        show(t + (trimStart ?? 0), on: e, from: s, share)
    }
}

@MainActor @preconcurrency public final class AnimationResource: Resource, Equatable {
    let one: any Course
    init(_ o: any Course) { one = o }
    public var name: String? { one.name.isEmpty ? nil : one.name }
    public var definition: any AnimationDefinition { one }
    public nonisolated static func == (a: AnimationResource, b: AnimationResource) -> Bool { a === b }
    public static func generate(with d: any AnimationDefinition) throws -> AnimationResource { guard let c = d as? any Course else { unready("an animation of RealityKit's that is a \(type(of: d))") }; return AnimationResource(c) }
    public static func sequence(with all: [AnimationResource]) throws -> AnimationResource { AnimationResource(Row(all: all.map(\.one))) }
    public static func group(with all: [AnimationResource]) throws -> AnimationResource { AnimationResource(AnimationGroup(group: all.map(\.one))) }
    public func `repeat`(count n: Int = .max) -> AnimationResource { AnimationResource(Again(one: one, times: n == .max ? .infinity : Double(n))) }
    public func `repeat`(duration d: TimeInterval = .infinity) -> AnimationResource { AnimationResource(Again(one: one, times: one.whole > 0 ? d / one.whole : 1)) }
    public func store(in e: Entity) -> AnimationResource { self }
}
public struct AnimationLibraryComponent: Component {
    public struct AnimationCollection: Sequence { var all: [(String, AnimationResource)] = []; public subscript(n: String) -> AnimationResource? { get { all.first { $0.0 == n }?.1 } set { all.removeAll { $0.0 == n }; if let newValue { all.append((n, newValue)) } } }; public func makeIterator() -> AnyIterator<(key: String, value: AnimationResource)> { var i = all.makeIterator(); return AnyIterator { i.next().map { (key: $0.0, value: $0.1) } } } }
    public var animations = AnimationCollection(), defaultKey: String?
    public var unkeyedResources: [AnimationResource] = []
    public init() {}
    public init(animations: [String: AnimationResource]) { for (k, v) in animations { self.animations[k] = v } }
}

public enum AnimationHandoffType: Hashable, Sendable { case snapshotAndReplace, replace, compose, stop }
@MainActor @preconcurrency public final class AnimationPlaybackController: Equatable, EventSource {
    let one: Playing
    init(_ p: Playing) { one = p }
    public nonisolated static func == (a: AnimationPlaybackController, b: AnimationPlaybackController) -> Bool { MainActor.assumeIsolated { a.one === b.one } }
    public var entity: Entity? { one.entity }
    public var isValid: Bool { one.entity != nil && !one.isOver }
    public var isComplete: Bool { one.isOver }
    public var isPaused: Bool { one.isPaused }
    public var isStopped: Bool { one.isOver }
    public var isPlaying: Bool { !one.isOver && !one.isPaused }
    public var time: TimeInterval { get { one.t } set { one.t = newValue; one.show() } }
    public var duration: TimeInterval { one.course.whole }
    public var speed: Float { get { one.speed } set { one.speed = newValue } }
    public var blendFactor: Float { get { one.share } set { one.share = newValue } }
    public func pause() { one.isPaused = true }
    public func resume() { one.isPaused = false; one.entity?.scene?.wake?() }
    public func stop(blendOutDuration: TimeInterval = 0) { one.stop() }
}
@MainActor final class Playing: EventSource {
    let course: any Course, start = Start(), within: TimeInterval
    weak var entity: Entity?
    var t = 0.0, isPaused: Bool, isOver = false, speed: Float = 1, share: Float = 1
    private var rounds = 0
    /// Whoever asked for it keeps it, and an event names the same one
    private(set) weak var handle: AnimationPlaybackController?
    var controller: AnimationPlaybackController { if let handle { return handle }; let c = AnimationPlaybackController(self); handle = c; return c }
    init(_ c: any Course, _ e: Entity, paused: Bool, within w: TimeInterval) { (course, entity, isPaused, within) = (c, e, paused, w) }
    func show() { if let entity { course.play(t, on: entity, from: start, share * (within > 0 ? Float(min(1, t / within)) : 1)) } }
    func go(_ dt: Double) {
        guard !isPaused, !isOver, let entity else { return }
        t += dt * Double(speed)
        show()
        if t >= course.whole {
            isOver = true
            if !course.fillMode.contains(.forwards), course.round == .none, let back = course.goesBack { for (b, v) in start.was where back { entity.show(v, at: b) } }
            entity.scene?.tell(AnimationEvents.PlaybackCompleted(playbackController: controller), entity, controller)
            return
        }
        let d = course.round == .none ? 0 : course.duration / Double(course.speed)
        if d > 0 { let n = Int((t - course.delay) / d); if n > rounds { rounds = n; entity.scene?.tell(AnimationEvents.PlaybackLooped(playbackController: controller), entity, controller) } }
    }
    func stop() {
        guard !isOver else { return }
        isOver = true
        if let entity { entity.scene?.tell(AnimationEvents.PlaybackTerminated(playbackController: controller), entity, controller); entity.moves.removeAll { $0 === self } }
    }
}
extension Course {
    /// Whether what it changed is as before once it is over: not known of Apple's yet, so it stays.
    var goesBack: Bool? { nil }
}

extension Entity {
    private func run(_ c: any Course, within w: TimeInterval, paused: Bool, alone: Bool) -> AnimationPlaybackController {
        if alone { for m in moves where m.course.blendLayer == c.blendLayer { m.stop() } }
        let p = Playing(c, self, paused: paused, within: w)
        moves.append(p)
        scene?.wake?()
        return p.controller
    }
    @discardableResult public func playAnimation(_ a: AnimationResource, transitionDuration w: TimeInterval = 0, startsPaused p: Bool = false) -> AnimationPlaybackController { run(a.one, within: w, paused: p, alone: true) }
    @discardableResult public func playAnimation(_ a: AnimationResource, transitionDuration w: TimeInterval = 0, blendLayerOffset: Int, separateAnimatedValue: Bool = false, startsPaused p: Bool = false) -> AnimationPlaybackController { run(a.one, within: w, paused: p, alone: !separateAnimatedValue && blendLayerOffset == 0) }
    @discardableResult public func playAnimation(named n: String, transitionDuration w: TimeInterval = 0, startsPaused p: Bool = false, recursive: Bool = true) -> AnimationPlaybackController? { availableAnimations.first { $0.name == n }.map { playAnimation($0, transitionDuration: w, startsPaused: p) } }
    public var availableAnimations: [AnimationResource] { let l = part(AnimationLibraryComponent.self); return (l?.animations.map(\.value) ?? []) + (l?.unkeyedResources ?? []) }
    public func stopAllAnimations(recursive: Bool = true) { for m in moves { m.stop() }; if recursive { kids.forEach { $0.stopAllAnimations() } } }
    public var bindableValues: Never { unready("values of an entity by their paths (bindableValues)") }

    /// At once, or along the clock
    public func move(to t: Transform, relativeTo e: Entity?) { for m in moves { m.stop() }; setTransformMatrix(t.matrix, relativeTo: e) }
    public func move(to m: float4x4, relativeTo e: Entity?) { move(to: Transform(matrix: m), relativeTo: e) }
    @discardableResult public func move(to t: Transform, relativeTo e: Entity?, duration d: TimeInterval, timingFunction f: AnimationTimingFunction = .default) -> AnimationPlaybackController {
        let own = e === parent && e != nil ? t : Transform(matrix: (parent?.world.inverse ?? matrix_identity_float4x4) * (e === self ? world : e?.world ?? matrix_identity_float4x4) * t.matrix)
        return run(FromToByAnimation(from: transform, to: own, duration: d, timing: f, bindTarget: .transform, fillMode: .forwards), within: 0, paused: false, alone: true)
    }
    @discardableResult public func move(to m: float4x4, relativeTo e: Entity?, duration d: TimeInterval, timingFunction f: AnimationTimingFunction = .default) -> AnimationPlaybackController { move(to: Transform(matrix: m), relativeTo: e, duration: d, timingFunction: f) }
}
