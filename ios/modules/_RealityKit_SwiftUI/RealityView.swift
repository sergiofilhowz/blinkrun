// What SwiftUI has for RealityKit: a view that shows a scene, and gestures on what is in it

@_spi(Modules) import RealityKit
@_spi(Modules) import SwiftUI
import UIKit

@MainActor private final class Glass: SceneGlass {
    /// All that are somewhere in a window
    static var all: [() -> Glass?] = []
    var controls = CameraControls.none { didSet { if controls != oldValue { hands() } } }
    var target: Entity?
    private var fingers: [UIGestureRecognizer] = [], around = (yaw: Float(0), pitch: Float(0), far: Float(2), at: SIMD3<Float>())
    init() { super.init(RealityKit.Scene(), frame: .zero); backgroundColor = .clear; Self.all.removeAll { $0() == nil }; Self.all.append { [weak self] in self } }
    required init?(coder: NSCoder) { nil }

    private func hands() {
        for f in fingers { removeGestureRecognizer(f) }
        fingers = controls == .none ? [] : [UIPanGestureRecognizer(target: self, action: #selector(drag)), UIPinchGestureRecognizer(target: self, action: #selector(pinch))]
        for f in fingers { addGestureRecognizer(f) }
        around.at = (target?.visualBounds(relativeTo: nil) ?? stage.entities.reduce(into: BoundingBox()) { $0.formUnion($1.visualBounds(relativeTo: nil)) }).center
    }
    @objc private func drag(_ p: UIPanGestureRecognizer) {
        let d = p.translation(in: self), w = Float(max(1, bounds.width)), x = Float(d.x) / w, y = Float(d.y) / w
        p.setTranslation(.zero, in: self)
        switch controls {
        case .orbit: around.yaw -= x * .pi; around.pitch = max(-.pi / 2 + 0.01, min(.pi / 2 - 0.01, around.pitch - y * .pi))
        case .tilt: around.pitch = max(-.pi / 2 + 0.01, min(.pi / 2 - 0.01, around.pitch - y * .pi))
        case .dolly: around.far = max(0.01, around.far * (1 + y))
        default: around.at += painter.stand.rotation.act(SIMD3(-x, y, 0)) * around.far
        }
        stand()
    }
    @objc private func pinch(_ p: UIPinchGestureRecognizer) { around.far = max(0.01, around.far / Float(p.scale)); p.scale = 1; stand() }
    private func stand() {
        let q = simd_quatf(angle: around.yaw, axis: SIMD3(0, 1, 0)) * simd_quatf(angle: around.pitch, axis: SIMD3(1, 0, 0))
        painter.stand = Transform(rotation: q, translation: around.at + q.act(SIMD3(0, 0, around.far)))
        painter.bring()
    }
}

public struct CameraControls: Hashable, Sendable { private let n: Int; public static let none = Self(n: 0), orbit = Self(n: 1), pan = Self(n: 2), dolly = Self(n: 3), tilt = Self(n: 4) }
public enum RealityViewLayoutBehavior: Hashable, Sendable { case flexible, centered, fixedSize }
private struct ControlsKey: EnvironmentKey { static let defaultValue = CameraControls.none }
extension EnvironmentValues { fileprivate var realityControls: CameraControls { get { self[ControlsKey.self] } set { self[ControlsKey.self] = newValue } } }
extension View {
    public nonisolated func realityViewCameraControls(_ c: CameraControls) -> some View { environment(\.realityControls, c) }
    public nonisolated func realityViewLayoutBehavior(_ b: RealityViewLayoutBehavior) -> some View { self }
}

public struct RealityViewCamera: Hashable, Sendable { private let n: Int; public static let virtual = Self(n: 0), spatialTracking = Self(n: 1), worldTracking = Self(n: 2) }
public struct RealityViewEnvironment: @unchecked Sendable { enum Kind { case usual, color(Color), sky(EnvironmentResource) }; let kind: Kind; public static let `default` = Self(kind: .usual); public static func color(_ c: Color) -> Self { Self(kind: .color(c)) }; public static func skybox(_ r: EnvironmentResource) -> Self { Self(kind: .sky(r)) } }
public struct RealityViewRenderingEffects: Equatable, Sendable {
    public struct Effect: Equatable, Sendable { private let n: Int; public static let none = Self(n: 0), automatic = Self(n: 1) }
    public struct Antialiasing: Equatable, Sendable { private let n: Int; public static let none = Self(n: 0), multisample4X = Self(n: 1) }
    public struct DynamicRange: Equatable, Sendable { private let n: Int; public static let standard = Self(n: 0), high = Self(n: 1), extended = Self(n: 2) }
    public var cameraGrain = Effect.automatic, depthOfField = Effect.automatic, motionBlur = Effect.automatic, antialiasing = Antialiasing.multisample4X, dynamicRange = DynamicRange.standard
}

@MainActor @preconcurrency public protocol RealityViewContentProtocol {
    associatedtype Entities: EntityCollection
    var entities: Entities { get nonmutating set }
}
extension RealityViewContentProtocol {
    public func add(_ e: Entity) { entities.append(e) }
    public func remove(_ e: Entity) { entities.remove(e) }
}
@MainActor @preconcurrency public protocol EntityCollection: RandomAccessCollection where Element == Entity, Index == Int { func append(_ e: Entity); func remove(_ e: Entity) }
/// What stands in a RealityView
@MainActor @preconcurrency public struct RealityViewEntityCollection: @preconcurrency EntityCollection {
    public typealias Element = Entity
    public typealias Index = Int
    let scene: RealityKit.Scene
    public var startIndex: Int { 0 }
    public var endIndex: Int { scene.entities.count }
    public subscript(i: Int) -> Entity { scene.entities[i] }
    public func append(_ e: Entity) { scene.put(e) }
    public func append<S: Sequence>(contentsOf s: S) where S.Element: Entity { for e in s { scene.put(e) } }
    public func remove(_ e: Entity) { if scene.entities.contains(where: { $0 === e }) { e.removeFromParent() } }
    public func remove(at i: Int) { scene.entities[i].removeFromParent() }
    public func removeAll() { for e in scene.entities { e.removeFromParent() } }
    public func removeAll(where f: (Entity) throws -> Bool) rethrows { for e in try scene.entities.filter(f) { e.removeFromParent() } }
    public func index(of e: Entity) -> Int? { scene.entities.firstIndex { $0 === e } }
}

@MainActor @preconcurrency public struct RealityViewCameraContent: RealityViewContentProtocol {
    fileprivate let glass: Glass
    public var entities: RealityViewEntityCollection { get { RealityViewEntityCollection(scene: glass.stage) } nonmutating set {} }
    /// A simulator has no camera that looks at a room, so both show what is made.
    public var camera: RealityViewCamera = .spatialTracking
    public var cameraTarget: Entity? { get { glass.target } nonmutating set { glass.target = newValue } }
    public var environment: RealityViewEnvironment = .default { didSet { switch environment.kind { case .usual: glass.backgroundColor = .clear; case .color(let c): glass.backgroundColor = UIColor(c); case .sky: unready("a picture of a room behind a scene of RealityKit (skybox)") } } }
    public var renderingEffects = RealityViewRenderingEffects()
    fileprivate init(glass: Glass) { self.glass = glass }
    public func subscribe<E: Event>(to e: E.Type, on s: (any EventSource)? = nil, componentType c: (any Component.Type)? = nil, _ f: @escaping (E) -> Void) -> EventSubscription { glass.stage.subscribe(to: e, on: s, componentType: c, f) as! EventSubscription }

    /// From the scene to the glass and back
    public func project(_ p: SIMD3<Float>, from s: some RealityCoordinateSpace = .scene, to c: some CoordinateSpaceProtocol) -> CGPoint? { glass.place(of: s.inScene(p)).map { c.coordinateSpace == .global ? glass.convert($0, to: nil) : $0 } }
    private func own(_ p: CGPoint, _ c: some CoordinateSpaceProtocol) -> CGPoint { c.coordinateSpace == .global ? glass.convert(p, from: nil) : p }
    public func ray(through p: CGPoint, in c: some CoordinateSpaceProtocol, to s: some RealityCoordinateSpace) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? { glass.way(through: own(p, c)).map { r in let a = s.outOfScene(r.origin); return (a, simd_normalize(s.outOfScene(r.origin + r.direction) - a)) } }
    public func unproject(_ p: CGPoint, from c: some CoordinateSpaceProtocol, to s: some RealityCoordinateSpace) -> SIMD3<Float>? { glass.way(through: own(p, c)).map { s.outOfScene($0.origin) } }
    public func unproject(_ p: CGPoint, from c: some CoordinateSpaceProtocol, to s: some RealityCoordinateSpace, ontoPlane m: float4x4) -> SIMD3<Float>? { glass.way(through: own(p, c)).flatMap { cut($0, m) }.map { s.outOfScene($0) } }
    public func hitTest(point p: CGPoint, in c: some CoordinateSpaceProtocol, query q: CollisionCastQueryType = .all, mask m: CollisionGroup = .all) -> [CollisionCastHit] { glass.hits(own(p, c), q, m) }

    public struct Body<Placeholder: View>: View {
        let make: @MainActor (inout RealityViewCameraContent) async -> Void, update: (@MainActor (inout RealityViewCameraContent) -> Void)?, placeholder: Placeholder?
        @State private var held = Held()
        @State private var isMade = false
        @Environment(\.realityControls) private var controls
        @MainActor fileprivate final class Held { lazy var glass = Glass(); var content: RealityViewCameraContent?; var isDue = true }
        public var body: some View {
            Shown(held: held, controls: controls, isMade: isMade, update: update)
                .overlay { if !isMade, let placeholder { placeholder } }
                .task {
                    guard held.isDue else { return }
                    held.isDue = false
                    var c = RealityViewCameraContent(glass: held.glass)
                    await make(&c)
                    held.content = c
                    isMade = true
                }
        }
        private struct Shown: UIViewRepresentable {
            let held: Held, controls: CameraControls, isMade: Bool, update: (@MainActor (inout RealityViewCameraContent) -> Void)?
            func makeUIView(context: Context) -> SceneGlass { held.glass }
            func updateUIView(_ v: SceneGlass, context: Context) { held.glass.controls = controls; if isMade, var c = held.content { update?(&c); held.content = c } }
            func sizeThatFits(_ p: ProposedViewSize, uiView: SceneGlass, context: Context) -> CGSize? { p.replacingUnspecifiedDimensions() }
        }
    }
}
@MainActor private func cut(_ r: (origin: SIMD3<Float>, direction: SIMD3<Float>), _ m: float4x4) -> SIMD3<Float>? {
    let n = SIMD3(m.columns.1.x, m.columns.1.y, m.columns.1.z), at = SIMD3(m.columns.3.x, m.columns.3.y, m.columns.3.z), k = simd_dot(r.direction, n)
    guard k != 0 else { return nil }
    let t = simd_dot(at - r.origin, n) / k
    return t >= 0 ? r.origin + r.direction * t : nil
}
public struct RealityViewDefaultPlaceholder: View { public var body: some View { EmptyView() } }

public struct RealityView<Content: View>: View {
    private let content: Content
    public init(make: @escaping @MainActor (inout RealityViewCameraContent) async -> Void, update: (@MainActor (inout RealityViewCameraContent) -> Void)? = nil) where Content == RealityViewCameraContent.Body<RealityViewDefaultPlaceholder> { content = Content(make: make, update: update, placeholder: nil) }
    public init<P: View>(make: @escaping @MainActor (inout RealityViewCameraContent) async -> Void, update: (@MainActor (inout RealityViewCameraContent) -> Void)? = nil, @ViewBuilder placeholder: () -> P) where Content == RealityViewCameraContent.Body<P> { content = Content(make: make, update: update, placeholder: placeholder()) }
    public var body: some View { content }
}

// MARK: Spaces

@MainActor @preconcurrency public protocol RealityCoordinateSpace { func inScene(_ p: SIMD3<Float>) -> SIMD3<Float>; func outOfScene(_ p: SIMD3<Float>) -> SIMD3<Float> }
public struct SceneRealityCoordinateSpace: RealityCoordinateSpace { public func inScene(_ p: SIMD3<Float>) -> SIMD3<Float> { p }; public func outOfScene(_ p: SIMD3<Float>) -> SIMD3<Float> { p } }
extension RealityCoordinateSpace where Self == SceneRealityCoordinateSpace { public static var scene: Self { Self() } }
extension Entity: RealityCoordinateSpace { public func inScene(_ p: SIMD3<Float>) -> SIMD3<Float> { convert(position: p, to: nil) }; public func outOfScene(_ p: SIMD3<Float>) -> SIMD3<Float> { convert(position: p, from: nil) } }

// MARK: Gestures

/// What a gesture says, and on which entity it is
@MainActor @preconcurrency @dynamicMemberLookup public struct EntityTargetValue<Value> {
    public let gestureValue: Value, entity: Entity
    fileprivate let glass: Glass, inWindow: @MainActor (CGPoint, CoordinateSpace) -> CGPoint
    public subscript<T>(dynamicMember k: KeyPath<Value, T>) -> T { gestureValue[keyPath: k] }
    private func own(_ p: CGPoint, _ c: some CoordinateSpaceProtocol) -> CGPoint { glass.convert(inWindow(p, c.coordinateSpace), from: nil) }
    /// On the plate through the entity that looks at the camera
    public func convert(_ p: CGPoint, from c: some CoordinateSpaceProtocol, to s: some RealityCoordinateSpace) -> SIMD3<Float>? {
        guard let r = glass.way(through: own(p, c)) else { return nil }
        let t = simd_dot(entity.position(relativeTo: nil) - r.origin, r.direction)
        return s.outOfScene(r.origin + r.direction * max(0, t))
    }
    public func unproject(_ p: CGPoint, from c: some CoordinateSpaceProtocol, to s: some RealityCoordinateSpace) -> SIMD3<Float>? { convert(p, from: c, to: s) }
    public func unproject(_ p: CGPoint, from c: some CoordinateSpaceProtocol, to s: some RealityCoordinateSpace, ontoPlane m: float4x4) -> SIMD3<Float>? { glass.way(through: own(p, c)).flatMap { cut($0, m) }.map { s.outOfScene($0) } }
    public func ray(through p: CGPoint, in c: some CoordinateSpaceProtocol, to s: some RealityCoordinateSpace) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? { glass.way(through: own(p, c)).map { r in let a = s.outOfScene(r.origin); return (a, simd_normalize(s.outOfScene(r.origin + r.direction) - a)) } }
    public func hitTest(point p: CGPoint, in c: some CoordinateSpaceProtocol, query q: CollisionCastQueryType = .all, mask m: CollisionGroup = .all) -> [CollisionCastHit] { glass.hits(own(p, c), q, m) }
}
extension EntityTargetValue: @preconcurrency Equatable where Value: Equatable { public static func == (a: Self, b: Self) -> Bool { a.gestureValue == b.gestureValue && a.entity === b.entity } }

extension Gesture {
    private nonisolated func aimed(_ fits: @escaping @MainActor (Entity) -> Bool) -> some Gesture<EntityTargetValue<Value>> {
        AimedGesture<Self, EntityTargetValue<Value>>(self, aim: { p in
            // The view in front is the one that was made last.
            for g in Glass.all.reversed() {
                guard let g = g(), g.window != nil else { continue }
                let q = g.convert(p, from: nil)
                guard g.bounds.contains(q) else { continue }
                for h in g.hits(q) { var e: Entity? = h.entity; while let one = e { if let t = one.components[InputTargetComponent.self] { if t.isEnabled, fits(h.entity) { return (g, h.entity) }; break }; e = one.parent } }
            }
            return nil
        }) { v, at, place in let (g, e) = at as! (Glass, Entity); return EntityTargetValue(gestureValue: v, entity: e, glass: g, inWindow: place) }
    }
    public nonisolated func targetedToAnyEntity() -> some Gesture<EntityTargetValue<Value>> { aimed { _ in true } }
    public nonisolated func targetedToEntity(_ e: Entity) -> some Gesture<EntityTargetValue<Value>> { aimed { one in var k: Entity? = one; while let x = k { if x === e { return true }; k = x.parent }; return false } }
    public nonisolated func targetedToEntity(where p: QueryPredicate<Entity>) -> some Gesture<EntityTargetValue<Value>> { aimed { p.says($0) } }
}
