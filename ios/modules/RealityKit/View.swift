import ARKit
@_spi(Modules) import UIKit

// The view of UIKit that shows a scene. A simulator has no camera that looks at a room, so nothing of the room is ever found.

@MainActor @preconcurrency open class ARView: SceneGlass {
    public enum CameraMode: Hashable, Sendable { case ar, nonAR }
    public struct RenderOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let disablePersonOcclusion = Self(rawValue: 1), disableDepthOfField = Self(rawValue: 2), disableMotionBlur = Self(rawValue: 4), disableCameraGrain = Self(rawValue: 8), disableGroundingShadows = Self(rawValue: 16), disableFaceMesh = Self(rawValue: 32), disableHDR = Self(rawValue: 64), disableAREnvironmentLighting = Self(rawValue: 128) }
    public struct DebugOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let none: Self = [], showPhysics = Self(rawValue: 1), showStatistics = Self(rawValue: 2), showAnchorOrigins = Self(rawValue: 4), showAnchorGeometry = Self(rawValue: 8), showWorldOrigin = Self(rawValue: 16), showFeaturePoints = Self(rawValue: 32), showSceneUnderstanding = Self(rawValue: 64) }
    public struct Environment {
        public struct Background { enum Kind { case color(UIColor), cameraFeed, skybox(EnvironmentResource) }; let kind: Kind; public static func color(_ c: UIColor) -> Self { Self(kind: .color(c)) }; public static func cameraFeed(exposureCompensation: Float? = nil) -> Self { Self(kind: .cameraFeed) }; public static func skybox(_ r: EnvironmentResource) -> Self { Self(kind: .skybox(r)) } }
        public struct ImageBasedLight { public var resource: EnvironmentResource?, intensityExponent: Float = 0 }
        public struct SceneUnderstanding { public struct Options: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let collision = Self(rawValue: 1), occlusion = Self(rawValue: 2), physics = Self(rawValue: 4), receivesLighting = Self(rawValue: 8), `default`: Self = [] }; public var options: Options = [] }
        public var background = Background.cameraFeed(), lighting = ImageBasedLight(), sceneUnderstanding = SceneUnderstanding(), reverb = 0
    }
    public struct EntityGestures: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let translation = Self(rawValue: 1), rotation = Self(rawValue: 2), scale = Self(rawValue: 4), all: Self = [.translation, .rotation, .scale] }

    public var scene: Scene { stage }
    public private(set) var cameraMode: CameraMode
    public var session = ARSession(), automaticallyConfigureSession: Bool, renderOptions: RenderOptions = []
    public var environment = Environment() { didSet { ground() } }
    public var debugOptions: DebugOptions = []
    public init(frame: CGRect, cameraMode m: CameraMode, automaticallyConfigureSession a: Bool) { (cameraMode, automaticallyConfigureSession) = (m, a); super.init(Scene(), frame: frame); ground() }
    public convenience init(frame: CGRect) { self.init(frame: frame, cameraMode: .ar, automaticallyConfigureSession: true) }
    public required init?(coder: NSCoder) { (cameraMode, automaticallyConfigureSession) = (.ar, true); super.init(coder: coder); ground() }
    private func ground() {
        switch environment.background.kind {
        case .color(let c): backgroundColor = c
        case .cameraFeed: backgroundColor = .black
        case .skybox: unready("a picture of a room behind a scene of RealityKit (skybox)")
        }
        painter.given = environment.lighting.resource?.image
        scene.isStale = true
    }
    public var cameraTransform: Transform { painter.camera.map { Transform(matrix: $0.transformMatrix(relativeTo: nil)) } ?? painter.stand }
    public func ray(through p: CGPoint) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? { way(through: p) }
    public func project(_ p: SIMD3<Float>) -> CGPoint? { place(of: p) }
    public func unproject(_ p: CGPoint, ontoPlane m: float4x4) -> SIMD3<Float>? {
        guard let r = way(through: p) else { return nil }
        let n = m.columns.1.three, k = simd_dot(r.direction, n)
        guard k != 0 else { return nil }
        let t = simd_dot(m.columns.3.three - r.origin, n) / k
        return t >= 0 ? r.origin + r.direction * t : nil
    }
    public func unproject(_ p: CGPoint, viewport: CGRect) -> SIMD3<Float>? { way(through: p)?.origin }
    public func entity(at p: CGPoint) -> Entity? { hits(p, .nearest).first?.entity }
    public func entities(at p: CGPoint) -> [Entity] { hits(p).map(\.entity) }
    public func hitTest(_ p: CGPoint, query q: CollisionCastQueryType = .all, mask m: CollisionGroup = .all) -> [CollisionCastHit] { hits(p, q, m) }
    public func makeRaycastQuery(from p: CGPoint, allowing t: ARRaycastQuery.Target, alignment a: ARRaycastQuery.TargetAlignment) -> ARRaycastQuery? { way(through: p).map { ARRaycastQuery(origin: $0.origin, direction: $0.direction, allowing: t, alignment: a) } }
    public func raycast(from p: CGPoint, allowing t: ARRaycastQuery.Target, alignment a: ARRaycastQuery.TargetAlignment) -> [ARRaycastResult] { [] }
    public func snapshot(saveToHDR: Bool, completion f: @escaping (UIImage?) -> Void) { let i = picture(); DispatchQueue.main.async { f(i) } }

    /// Fingers that move, turn and size an entity
    @discardableResult public func installGestures(_ g: EntityGestures = .all, for e: any HasCollision) -> [any EntityGestureRecognizer] {
        var out: [any EntityGestureRecognizer] = []
        if g.contains(.translation) { out.append(EntityTranslationGestureRecognizer(e, self)) }
        if g.contains(.rotation) { out.append(EntityRotationGestureRecognizer(e, self)) }
        if g.contains(.scale) { out.append(EntityScaleGestureRecognizer(e, self)) }
        for r in out { addGestureRecognizer(r) }
        return out
    }
}
@MainActor @preconcurrency public protocol EntityGestureRecognizer: UIGestureRecognizer { var entity: (any HasCollision)? { get set } }
extension EntityGestureRecognizer { func isOn(_ v: SceneGlass, _ p: CGPoint) -> Bool { var e: Entity? = v.hits(p, .nearest).first?.entity; while let one = e { if one === entity { return true }; e = one.parent }; return false } }
public final class EntityTranslationGestureRecognizer: UIPanGestureRecognizer, EntityGestureRecognizer {
    public var entity: (any HasCollision)?
    private weak var glass: SceneGlass?
    private var was: SIMD3<Float>?
    init(_ e: any HasCollision, _ v: SceneGlass) { (entity, glass) = (e, v); super.init(target: nil, action: nil); addTarget(self, action: #selector(go)) }
    /// Where a finger is on the plate on which the entity stands
    private func at() -> SIMD3<Float>? {
        guard let glass, let entity, let r = glass.way(through: location(in: glass)) else { return nil }
        let y = was?.y ?? entity.position(relativeTo: nil).y
        guard abs(r.direction.y) > 1e-4 else { return nil }
        let t = (y - r.origin.y) / r.direction.y
        return t > 0 ? r.origin + r.direction * t : nil
    }
    private var gap = SIMD3<Float>()
    @objc private func go() {
        guard let glass, let entity else { return }
        switch state {
        case .began: let d = translation(in: glass), p = location(in: glass); guard isOn(glass, CGPoint(x: p.x - d.x, y: p.y - d.y)) else { state = .failed; return }; if let p = at() { gap = entity.position(relativeTo: nil) - p; was = entity.position(relativeTo: nil) }
        case .changed: if was != nil, let p = at() { entity.setPosition(p + gap, relativeTo: nil) }
        default: was = nil
        }
    }
    public func translation(in e: Entity?) -> SIMD3<Float>? { guard let was, let entity else { return nil }; let d = entity.position(relativeTo: nil) - was; return e?.convert(direction: d, from: nil) ?? d }
    public func location(in e: Entity?) -> SIMD3<Float>? { at().map { e?.convert(position: $0, from: nil) ?? $0 } }
}
public final class EntityRotationGestureRecognizer: UIRotationGestureRecognizer, EntityGestureRecognizer {
    public var entity: (any HasCollision)?
    private weak var glass: SceneGlass?
    private var was = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
    init(_ e: any HasCollision, _ v: SceneGlass) { (entity, glass) = (e, v); super.init(target: nil, action: nil); addTarget(self, action: #selector(go)) }
    @objc private func go() { guard let entity else { return }; if state == .began { was = entity.orientation }; if state == .changed { entity.orientation = simd_quatf(angle: -Float(rotation), axis: SIMD3(0, 1, 0)) * was } }
}
public final class EntityScaleGestureRecognizer: UIPinchGestureRecognizer, EntityGestureRecognizer {
    public var entity: (any HasCollision)?
    private weak var glass: SceneGlass?
    private var was = SIMD3<Float>(1, 1, 1)
    init(_ e: any HasCollision, _ v: SceneGlass) { (entity, glass) = (e, v); super.init(target: nil, action: nil); addTarget(self, action: #selector(go)) }
    @objc private func go() { guard let entity else { return }; if state == .began { was = entity.scale }; if state == .changed { entity.scale = was * Float(scale) } }
}
extension AnchorEntity { public convenience init(anchor a: ARAnchor) { self.init(.world(transform: a.transform)) }; public convenience init(raycastResult r: ARRaycastResult) { self.init(.world(transform: r.worldTransform)) } }
