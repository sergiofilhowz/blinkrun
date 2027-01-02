import UIKit

// The parts that RealityKit itself knows.

public struct ModelComponent: Component {
    public var mesh: MeshResource, materials: [any Material], boundsMargin: Float = 0
    public init(mesh: MeshResource, materials: [any Material]) { (self.mesh, self.materials) = (mesh, materials) }
}

// MARK: What bumps into what

public struct CollisionGroup: OptionSet, Hashable, Codable, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let `default` = Self(rawValue: 1), sceneUnderstanding = Self(rawValue: 2), all = Self(rawValue: .max)
}
public struct CollisionFilter: Hashable, Codable, Sendable {
    public var group: CollisionGroup, mask: CollisionGroup
    public init(group: CollisionGroup, mask: CollisionGroup) { (self.group, self.mask) = (group, mask) }
    public static let `default` = Self(group: .default, mask: .all), sensor = Self(group: .all, mask: .all)
    func meets(_ o: Self) -> Bool { !group.isDisjoint(with: o.mask) && !o.group.isDisjoint(with: mask) }
}
public struct CollisionComponent: Component, Equatable {
    public enum Mode: String, Hashable, Codable, Sendable { case `default`, trigger, colliding }
    public struct CollisionOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let `static` = Self(rawValue: 1), fullContactInformation = Self(rawValue: 2), none: Self = [] }
    public var shapes: [ShapeResource], mode: Mode, filter: CollisionFilter, collisionOptions: CollisionOptions
    public var isStatic: Bool { get { collisionOptions.contains(.static) } set { if newValue { collisionOptions.insert(.static) } else { collisionOptions.remove(.static) } } }
    public init(shapes: [ShapeResource], mode: Mode = .default, filter: CollisionFilter = .default) { (self.shapes, self.mode, self.filter, collisionOptions) = (shapes, mode, filter, []) }
    public init(shapes: [ShapeResource], isStatic: Bool, filter: CollisionFilter = .default) { self.init(shapes: shapes, mode: .default, collisionOptions: isStatic ? .static : [], filter: filter) }
    public init(shapes: [ShapeResource], mode: Mode = .default, collisionOptions: CollisionOptions, filter: CollisionFilter = .default) { (self.shapes, self.mode, self.filter, self.collisionOptions) = (shapes, mode, filter, collisionOptions) }
}

// MARK: Bodies

public enum PhysicsBodyMode: String, Hashable, Codable, Sendable { case `static`, kinematic, dynamic }
public struct PhysicsMassProperties: Equatable, Sendable {
    public var mass: Float, inertia: SIMD3<Float>, centerOfMass: (position: SIMD3<Float>, orientation: simd_quatf)
    public static let `default` = Self()
    public init() { self.init(mass: 1) }
    public init(mass: Float) { self.init(mass: mass, inertia: SIMD3(repeating: 0.1), centerOfMass: (SIMD3(), simd_quatf(ix: 0, iy: 0, iz: 0, r: 1))) }
    public init(mass: Float, inertia: SIMD3<Float>, centerOfMass: (position: SIMD3<Float>, orientation: simd_quatf)) { (self.mass, self.inertia, self.centerOfMass) = (mass, inertia, centerOfMass) }
    public init(shape: ShapeResource, mass: Float) { self.init(mass: mass, inertia: shape.inertia * mass, centerOfMass: (shape.bounds.center, simd_quatf(ix: 0, iy: 0, iz: 0, r: 1))) }
    public init(shape: ShapeResource, density: Float) { self.init(shape: shape, mass: shape.volume * density) }
    public static func == (a: Self, b: Self) -> Bool { a.mass == b.mass && a.inertia == b.inertia && a.centerOfMass.position == b.centerOfMass.position && a.centerOfMass.orientation == b.centerOfMass.orientation }
}
public final class PhysicsMaterialResource: Resource, Equatable, @unchecked Sendable {
    let friction: (Float, Float), restitution: Float
    init(_ s: Float, _ d: Float, _ r: Float) { (friction, restitution) = ((s, d), r) }
    public static let `default` = PhysicsMaterialResource(0.8, 0.8, 0)
    public static func generate(friction f: Float = 0.8, restitution r: Float = 0.8) -> PhysicsMaterialResource { PhysicsMaterialResource(f, f, r) }
    public static func generate(staticFriction s: Float = 0.8, dynamicFriction d: Float = 0.8, restitution r: Float = 0.8) -> PhysicsMaterialResource { PhysicsMaterialResource(s, d, r) }
    public static func == (a: PhysicsMaterialResource, b: PhysicsMaterialResource) -> Bool { a === b }
}
public struct PhysicsBodyComponent: Component, Equatable {
    public var mode: PhysicsBodyMode, massProperties: PhysicsMassProperties, material: PhysicsMaterialResource
    public var isTranslationLocked = (x: false, y: false, z: false), isRotationLocked = (x: false, y: false, z: false)
    public var isContinuousCollisionDetectionEnabled = false, isAffectedByGravity = true, linearDamping: Float = 0, angularDamping: Float = 0
    public init() { self.init(massProperties: .default) }
    public init(massProperties: PhysicsMassProperties, material: PhysicsMaterialResource? = nil, mode: PhysicsBodyMode = .dynamic) { (self.mode, self.massProperties, self.material) = (mode, massProperties, material ?? .default) }
    public init(shapes: [ShapeResource], mass: Float, material: PhysicsMaterialResource? = nil, mode: PhysicsBodyMode = .dynamic) { self.init(massProperties: shapes.first.map { PhysicsMassProperties(shape: $0, mass: mass) } ?? PhysicsMassProperties(mass: mass), material: material, mode: mode) }
    public init(shapes: [ShapeResource], density: Float, material: PhysicsMaterialResource? = nil, mode: PhysicsBodyMode = .dynamic) { self.init(shapes: shapes, mass: shapes.reduce(0) { $0 + $1.volume } * density, material: material, mode: mode) }
    public static func == (a: Self, b: Self) -> Bool {
        a.mode == b.mode && a.massProperties == b.massProperties && a.material == b.material && a.isTranslationLocked == b.isTranslationLocked && a.isRotationLocked == b.isRotationLocked
            && a.isAffectedByGravity == b.isAffectedByGravity && a.linearDamping == b.linearDamping && a.angularDamping == b.angularDamping && a.isContinuousCollisionDetectionEnabled == b.isContinuousCollisionDetectionEnabled
    }
}
public struct PhysicsMotionComponent: Component, Equatable {
    public var linearVelocity: SIMD3<Float>, angularVelocity: SIMD3<Float>
    public init(linearVelocity: SIMD3<Float> = SIMD3(), angularVelocity: SIMD3<Float> = SIMD3()) { (self.linearVelocity, self.angularVelocity) = (linearVelocity, angularVelocity) }
}
public struct PhysicsSimulationComponent: Component { public var gravity = SIMD3<Float>(0, -9.81, 0), collisionOptions = CollisionComponent.CollisionOptions.none; public init() {} }
extension HasPhysics {
    private func push(_ f: (inout PhysicsMotionComponent, PhysicsMassProperties) -> Void) { guard let b = physicsBody, b.mode == .dynamic else { return }; var m = physicsMotion ?? PhysicsMotionComponent(); f(&m, b.massProperties); physicsMotion = m }
    public func applyLinearImpulse(_ i: SIMD3<Float>, relativeTo e: Entity?) { let v = e?.convert(direction: i, to: nil) ?? i; push { $0.linearVelocity += v / $1.mass } }
    public func applyAngularImpulse(_ i: SIMD3<Float>, relativeTo e: Entity?) { let v = e?.convert(direction: i, to: nil) ?? i; push { $0.angularVelocity += v / $1.inertia } }
    public func applyImpulse(_ i: SIMD3<Float>, at p: SIMD3<Float>, relativeTo e: Entity?) { applyLinearImpulse(i, relativeTo: e); applyAngularImpulse(simd_cross((e?.convert(position: p, to: nil) ?? p) - position(relativeTo: nil), e?.convert(direction: i, to: nil) ?? i), relativeTo: nil) }
    /// A force acts for the next beat; until then it can be taken back.
    private func force(_ f: () -> Void) { let was = physicsMotion ?? PhysicsMotionComponent(); f(); guard let now = physicsMotion else { return }; let p = pushed ?? PhysicsMotionComponent(); pushed = PhysicsMotionComponent(linearVelocity: p.linearVelocity + now.linearVelocity - was.linearVelocity, angularVelocity: p.angularVelocity + now.angularVelocity - was.angularVelocity) }
    public func addForce(_ f: SIMD3<Float>, relativeTo e: Entity?) { force { applyLinearImpulse(f * Float(Scene.beat), relativeTo: e) } }
    public func addTorque(_ f: SIMD3<Float>, relativeTo e: Entity?) { force { applyAngularImpulse(f * Float(Scene.beat), relativeTo: e) } }
    public func addForce(_ f: SIMD3<Float>, at p: SIMD3<Float>, relativeTo e: Entity?) { force { applyImpulse(f * Float(Scene.beat), at: p, relativeTo: e) } }
    public func clearForcesAndTorques() { guard let p = pushed, var m = physicsMotion else { return }; m.linearVelocity -= p.linearVelocity; m.angularVelocity -= p.angularVelocity; (physicsMotion, pushed) = (m, nil) }
    public func resetPhysicsTransform(_ t: Transform = .identity, recursive: Bool = false) { transform = t; physicsMotion = PhysicsMotionComponent() }
}

// MARK: Anchors

public struct AnchoringComponent: Component, Equatable {
    public enum Target: Equatable, Sendable {
        public struct Alignment: OptionSet, Hashable, Codable, Sendable { public let rawValue: UInt8; public init(rawValue: UInt8) { self.rawValue = rawValue }; public static let horizontal = Self(rawValue: 1), vertical = Self(rawValue: 2), any: Self = [.horizontal, .vertical] }
        public struct Classification: OptionSet, Hashable, Codable, Sendable { public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }; public static let wall = Self(rawValue: 1), floor = Self(rawValue: 2), ceiling = Self(rawValue: 4), table = Self(rawValue: 8), seat = Self(rawValue: 16), any = Self(rawValue: .max) }
        case camera, world(transform: float4x4), anchor(identifier: UUID), plane(Alignment, classification: Classification, minimumBounds: SIMD2<Float>), image(group: String, name: String), object(group: String, name: String), face, body
        /// Without a camera that looks at a room, nothing in the room is ever found.
        var isFound: Bool { switch self { case .camera, .world: true; default: false } }
    }
    public struct TrackingMode: Equatable, Codable, Sendable { let n: Int; public static let once = Self(n: 0), continuous = Self(n: 1), predicted = Self(n: 2) }
    public struct PhysicsSimulation: Equatable, Codable, Sendable { let n: Int; public static let isolated = Self(n: 0), none = Self(n: 1) }
    public var target: Target, trackingMode: TrackingMode, physicsSimulation = PhysicsSimulation.isolated
    public init(_ t: Target) { self.init(t, trackingMode: .continuous) }
    public init(_ t: Target, trackingMode m: TrackingMode) { (target, trackingMode) = (t, m) }
    public init(_ t: Target, trackingMode m: TrackingMode, physicsSimulation p: PhysicsSimulation) { (target, trackingMode, physicsSimulation) = (t, m, p) }
}

// MARK: Who looks

public enum CameraFieldOfViewOrientation: Hashable, Sendable { case vertical, horizontal }
public struct PerspectiveCameraComponent: Component, Equatable {
    public var near: Float, far: Float, fieldOfViewInDegrees: Float, fieldOfViewOrientation = CameraFieldOfViewOrientation.vertical
    public init(near: Float = 0.01, far: Float = .infinity, fieldOfViewInDegrees: Float = 60) { (self.near, self.far, self.fieldOfViewInDegrees) = (near, far, fieldOfViewInDegrees) }
}
public struct OrthographicCameraComponent: Component, Equatable {
    public var near: Float = 0.01, far: Float = .infinity, scale: Float = 1, scaleDirection = CameraFieldOfViewOrientation.vertical
    public init() {}
    public init(near: Float, far: Float, scale: Float) { (self.near, self.far, self.scale) = (near, far, scale) }
}
public struct ProjectiveTransformCameraComponent: Component, Equatable { public var transform: float4x4; public init(transform: float4x4 = matrix_identity_float4x4) { self.transform = transform } }

// MARK: Lights

public struct PointLightComponent: Component, Equatable {
    public typealias Color = UIColor
    public var color: Color, intensity: Float, attenuationRadius: Float, attenuationFalloffExponent: Float
    public init(color: Color = .white, intensity: Float = 26963.76, attenuationRadius: Float = 10) { self.init(color: color, intensity: intensity, attenuationRadius: attenuationRadius, attenuationFalloffExponent: 2) }
    public init(color: Color = .white, intensity: Float = 26963.76, attenuationRadius: Float = 10, attenuationFalloffExponent e: Float) { (self.color, self.intensity, self.attenuationRadius, attenuationFalloffExponent) = (color, intensity, attenuationRadius, e) }
}
public struct DirectionalLightComponent: Component, Equatable {
    public typealias Color = UIColor
    public var color: Color, intensity: Float, isRealWorldProxy: Bool
    public init(color: Color = .white, intensity: Float = 2145.7078, isRealWorldProxy: Bool = false) { (self.color, self.intensity, self.isRealWorldProxy) = (color, intensity, isRealWorldProxy) }
    public struct Shadow: Component, Equatable {
        public enum ShadowProjectionType: Equatable, Sendable { case automatic(maximumDistance: Float), fixed(zNear: Float, zFar: Float, orthographicScale: Float) }
        public var shadowProjection: ShadowProjectionType, depthBias: Float, cullMode: MaterialParameterTypes.FaceCulling?
        public var maximumDistance: Float { get { if case .automatic(let d) = shadowProjection { d } else { 5 } } set { shadowProjection = .automatic(maximumDistance: newValue) } }
        public init() { self.init(maximumDistance: 5, depthBias: 1) }
        public init(maximumDistance: Float = 5, depthBias: Float = 1) { self.init(shadowProjection: .automatic(maximumDistance: maximumDistance), depthBias: depthBias) }
        public init(shadowProjection: ShadowProjectionType, depthBias: Float = 1) { (self.shadowProjection, self.depthBias) = (shadowProjection, depthBias) }
    }
}
public struct SpotLightComponent: Component, Equatable {
    public typealias Color = UIColor
    public var color: Color, intensity: Float, innerAngleInDegrees: Float, outerAngleInDegrees: Float, attenuationRadius: Float, attenuationFalloffExponent: Float = 2
    public init(color: Color = .white, intensity: Float = 6740.94, innerAngleInDegrees: Float = 45, outerAngleInDegrees: Float = 60, attenuationRadius: Float = 10) { (self.color, self.intensity, self.innerAngleInDegrees, self.outerAngleInDegrees, self.attenuationRadius) = (color, intensity, innerAngleInDegrees, outerAngleInDegrees, attenuationRadius) }
    public init(color: Color = .white, intensity: Float = 6740.94, innerAngleInDegrees: Float = 45, outerAngleInDegrees: Float = 60, attenuationRadius: Float = 10, attenuationFalloffExponent e: Float) { self.init(color: color, intensity: intensity, innerAngleInDegrees: innerAngleInDegrees, outerAngleInDegrees: outerAngleInDegrees, attenuationRadius: attenuationRadius); attenuationFalloffExponent = e }
    public struct Shadow: Component, Equatable { public var depthBias: Float = 1; public init() {} }
}
public final class EnvironmentResource: Resource, @unchecked Sendable {
    let image: CGImage?
    init(_ i: CGImage?) { image = i }
    public convenience init(equirectangular i: CGImage, withName n: String? = nil) async throws { self.init(i) }
    public convenience init(named n: String, in b: Bundle? = nil) async throws { self.init(try await Self.find(n, b)) }
    @MainActor public static func load(named n: String, in b: Bundle? = nil) throws -> EnvironmentResource { EnvironmentResource(try find(n, b)) }
    @MainActor private static func find(_ n: String, _ b: Bundle?) throws -> CGImage {
        let b = b ?? .main
        for e in ["hdr", "exr", "png", "jpg", "jpeg", "heic"] { for inside in [nil, n + ".skybox"] { if let u = b.url(forResource: n, withExtension: e, subdirectory: inside), let i = UIImage(contentsOfFile: u.path)?.cgImage { return i } } }
        throw ResourceError.missing(n)
    }
}
public struct ImageBasedLightComponent: Component {
    public enum Source: Sendable { case none, single(EnvironmentResource), blend(EnvironmentResource, EnvironmentResource, Float) }
    public var source: Source, intensityExponent: Float, inheritsRotation = false
    public init(source: Source, intensityExponent: Float = 0) { (self.source, self.intensityExponent) = (source, intensityExponent) }
}
public struct ImageBasedLightReceiverComponent: Component { public var imageBasedLight: Entity; public init(imageBasedLight: Entity) { self.imageBasedLight = imageBasedLight } }
public struct EnvironmentLightingConfigurationComponent: Component { public var environmentLightingWeight: Float; public init(environmentLightingWeight: Float = 1) { self.environmentLightingWeight = environmentLightingWeight } }
public struct GroundingShadowComponent: Component, Equatable { public var castsShadow: Bool, receivesShadow: Bool, fadeBehaviorNearPhysicalObjects = FadeBehavior.automatic; public enum FadeBehavior: Hashable, Sendable { case automatic, constant }; public init(castsShadow: Bool, receivesShadow: Bool = true) { (self.castsShadow, self.receivesShadow) = (castsShadow, receivesShadow) } }
public struct DynamicLightShadowComponent: Component, Equatable { public var castsShadow: Bool; public init(castsShadow: Bool) { self.castsShadow = castsShadow } }

// MARK: How it looks and is touched

public struct OpacityComponent: Component, Equatable { public var opacity: Float; public init(opacity: Float = 1) { self.opacity = opacity } }
public struct BillboardComponent: Component, Equatable {
    public enum RotationAxis: Hashable, Sendable { case free, constrained(SIMD3<Float>) }
    public var blendFactor: Float = 1, rotationAxis = RotationAxis.free, upDirection = SIMD3<Float>(0, 1, 0), forwardDirection = SIMD3<Float>(0, 0, 1)
    public init() {}
}
public struct InputTargetComponent: Component, Equatable {
    public struct InputType: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let direct = Self(rawValue: 1), indirect = Self(rawValue: 2), all: Self = [.direct, .indirect] }
    public var isEnabled = true, allowedInputTypes: InputType
    public init(allowedInputTypes: InputType = .all) { self.allowedInputTypes = allowedInputTypes }
}
public struct HoverEffectComponent: Component {
    public struct HoverEffect: Sendable {
        public struct SpotlightHoverEffectStyle: Sendable { public var color: UIColor?, strength: Float; public static let `default` = Self(); public init(color: UIColor? = nil, strength: Float = 1) { (self.color, self.strength) = (color, strength) } }
        public struct HighlightHoverEffectStyle: Sendable { public var color: UIColor?, strength: Float; public static let `default` = Self(); public init(color: UIColor? = nil, strength: Float = 1) { (self.color, self.strength) = (color, strength) } }
        public static func spotlight(_ s: SpotlightHoverEffectStyle) -> Self { Self() }
        public static func highlight(_ s: HighlightHoverEffectStyle) -> Self { Self() }
    }
    public var hoverEffect: HoverEffect
    public init() { hoverEffect = .spotlight(.default) }
    public init(_ h: HoverEffect) { hoverEffect = h }
}
public struct AccessibilityComponent: Component {
    public var isAccessibilityElement = false, label: LocalizedStringResource?, value: LocalizedStringResource?, traits: AccessibilityTraits = [], customActions: [LocalizedStringResource] = [], systemActions: SupportedActions = []
    public struct SupportedActions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let activate = Self(rawValue: 1), decrement = Self(rawValue: 2), increment = Self(rawValue: 4) }
    /// SwiftUI has traits by this name too; these are the parts of UIKit's that RealityKit names.
    public struct AccessibilityTraits: OptionSet, Sendable { public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }; public static let button = Self(rawValue: 1), image = Self(rawValue: 2), header = Self(rawValue: 4), staticText = Self(rawValue: 8), selected = Self(rawValue: 16), adjustable = Self(rawValue: 32), updatesFrequently = Self(rawValue: 64) }
    public init() {}
}
public struct SynchronizationComponent: Component { public var isOwner: Bool { true }; public var ownershipTransferMode = OwnershipTransferMode.autoAccept; public enum OwnershipTransferMode: Hashable, Sendable { case autoAccept, manual }; public init() {} }
extension HasSynchronization { public var synchronization: SynchronizationComponent? { get { part(SynchronizationComponent.self) } set { components[SynchronizationComponent.self] = newValue } }; public var isOwner: Bool { true } }
public struct ModelSortGroup: Equatable, Sendable { public enum DepthPass: Hashable, Sendable { case prePass, postPass }; public let depthPass: DepthPass?; private let id = UUID(); public init(depthPass: DepthPass? = nil) { self.depthPass = depthPass }; public static let planarUIPlacement = Self(), planarUIInline = Self(), planarUIAlwaysBehind = Self(), planarUIAlwaysInFront = Self() }
public struct ModelSortGroupComponent: Component { public var group: ModelSortGroup, order: Int32; public init(group: ModelSortGroup, order: Int32) { (self.group, self.order) = (group, order) } }
public struct ModelDebugOptionsComponent: Component, Equatable { public enum VisualizationMode: Hashable, Sendable { case none, normal, tangent, bitangent, baseColor, textureCoordinates, finalColor, finalAlpha, roughness, metallic, ambientOcclusion, specular, emissive, clearcoat, clearcoatRoughness, lightingDiffuse, lightingSpecular }; public let visualizationMode: VisualizationMode; public init(visualizationMode: VisualizationMode) { self.visualizationMode = visualizationMode } }
public struct WorldComponent: Component { public init() {} }
public struct PortalComponent: Component { public var target: Entity; public init(target: Entity) { self.target = target } }
public struct PortalCrossingComponent: Component { public init() {} }
public struct BlendShapeWeightsComponent: Component { public var weights: BlendShapeWeights; public init(weights: BlendShapeWeights = BlendShapeWeights()) { self.weights = weights } }
public struct SceneUnderstandingComponent: Component { public enum EntityType: Hashable, Sendable { case face, meshChunk }; public var entityType: EntityType?; public init(entityType: EntityType? = nil) { self.entityType = entityType } }

// MARK: What isn't done yet

/// A part of an entity that a phone would show and we don't: it is refused when somebody puts it on.
@MainActor protocol Undone: Component { func refuse() }
extension BlendShapeWeightsComponent: Undone { func refuse() { unready("a mesh of RealityKit that is bent by weights (BlendShapeWeightsComponent)") } }
extension EnvironmentLightingConfigurationComponent: Undone { func refuse() { if environmentLightingWeight != 1 { unready("less light of the room on one entity (EnvironmentLightingConfigurationComponent)") } } }
extension GroundingShadowComponent: Undone { func refuse() { if castsShadow { _noted("RealityKit: the shadow that an entity has on the ground without a light (GroundingShadowComponent) isn't drawn") } } }
extension ModelDebugOptionsComponent: Undone { func refuse() { if visualizationMode != .none { unready("a model of RealityKit shown as its normals or another part of it (ModelDebugOptionsComponent)") } } }
extension ProjectiveTransformCameraComponent: Undone { func refuse() { unready("a camera of RealityKit with a matrix of its own (ProjectiveTransformCameraComponent)") } }
extension WorldComponent: Undone { func refuse() { unready("a world behind a portal of RealityKit") } }
extension ImageBasedLightComponent: Undone { func refuse() { if inheritsRotation { unready("light of a room that turns with its entity (ImageBasedLightComponent)") }; if case .blend = source { unready("light of two rooms mixed (ImageBasedLightComponent)") } } }

// MARK: Who walks

public struct CharacterControllerComponent: Component, Equatable {
    public struct CollisionFlags: OptionSet, Sendable { public let rawValue: UInt8; public init(rawValue: UInt8) { self.rawValue = rawValue }; public static let side = Self(rawValue: 1), top = Self(rawValue: 2), bottom = Self(rawValue: 4) }
    public enum SlopeLimitBehavior: Hashable, Sendable { case preventClimbing, preventClimbingAndForceSliding }
    public var radius: Float, height: Float, skinWidth: Float, slopeLimit: Float, stepLimit: Float, upVector = SIMD3<Float>(0, 1, 0), slopeLimitBehavior = SlopeLimitBehavior.preventClimbing, collisionFilter: CollisionFilter
    public init(radius: Float = 0, height: Float = 0, skinWidth: Float = 0.01, slopeLimit: Float = .pi / 4, stepLimit: Float = 0, upVector: SIMD3<Float> = SIMD3(0, 1, 0), collisionFilter: CollisionFilter = .default) { (self.radius, self.height, self.skinWidth, self.slopeLimit, self.stepLimit, self.upVector, self.collisionFilter) = (radius, height, skinWidth, slopeLimit, stepLimit, upVector, collisionFilter) }
}
extension Entity {
    public struct CharacterControllerCollision { public let hitEntity: Entity, hitPosition: SIMD3<Float>, hitNormal: SIMD3<Float>, moveDirection: SIMD3<Float>, moveDistance: Float }
    @discardableResult public func moveCharacter(by d: SIMD3<Float>, deltaTime t: Float, relativeTo e: Entity?, collisionHandler: ((CharacterControllerCollision) -> Void)? = nil) -> CharacterControllerComponent.CollisionFlags { unready("a character that walks by what stands in its way (moveCharacter)") }
}
