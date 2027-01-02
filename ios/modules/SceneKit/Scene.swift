import UIKit

// The tree that is shown, and what belongs to the whole room: what lies behind all, fog, the light from everywhere, and how things fall.

open class SCNScene: NSObject, NSSecureCoding {
    @_foreign public struct Attribute: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let startTime = Self(rawValue: "kSceneStartTimeAttributeKey"), endTime = Self(rawValue: "kSceneEndTimeAttributeKey"), frameRate = Self(rawValue: "kSceneFrameRateAttributeKey"), upAxis = Self(rawValue: "kSceneUpAxisAttributeKey")
    }
    public let rootNode: SCNNode
    public let background = SCNMaterialProperty(nil), lightingEnvironment = SCNMaterialProperty(nil)
    public private(set) lazy var physicsWorld = SCNPhysicsWorld()
    @Seen open var fogStartDistance: CGFloat = 0; @Seen open var fogEndDistance: CGFloat = 0; @Seen open var fogDensityExponent: CGFloat = 1; @Seen open var fogColor: Any = UIColor.white
    open var isPaused = false { didSet { Clock.ask() } }
    open var wantsScreenSpaceReflection = false { didSet { if wantsScreenSpaceReflection { unready("reflections of a scene in itself (wantsScreenSpaceReflection)") } } }
    open var screenSpaceReflectionSampleCount = 64 { didSet { if wantsScreenSpaceReflection { unready("reflections of a scene in itself (wantsScreenSpaceReflection)") } } }
    open var screenSpaceReflectionMaximumDistance: CGFloat = 1000 { didSet { if wantsScreenSpaceReflection { unready("reflections of a scene in itself (wantsScreenSpaceReflection)") } } }
    open var screenSpaceReflectionStride: CGFloat = 8 { didSet { if wantsScreenSpaceReflection { unready("reflections of a scene in itself (wantsScreenSpaceReflection)") } } }
    private var says: [String: Any] = [:]
    public override init() { rootNode = SCNNode(); super.init(); rootNode.scene = self }
    public required init?(coder c: NSCoder) {
        guard let root = c.decodeObject(forKey: "rootNode") as? SCNNode else { return nil }
        rootNode = root
        super.init()
        root.scene = self
        read(c)
    }
    open func encode(with coder: NSCoder) { write(coder) }
    public class var supportsSecureCoding: Bool { true }
    public convenience init(url: URL, options: [SCNSceneSource.LoadingOption: Any]? = nil) throws { try self.init(copying: SCNSceneSource.whole(url, options)) }
    public convenience init?(named name: String) { self.init(named: name, inDirectory: nil, options: nil) }
    public convenience init?(named name: String, inDirectory folder: String?, options: [SCNSceneSource.LoadingOption: Any]? = nil) {
        guard let url = SCNSceneSource.find(name, folder), let s = try? SCNSceneSource.whole(url, options) else { return nil }
        self.init(copying: s)
    }
    /// What was read from a file, as this scene.
    private convenience init(copying s: SCNScene) {
        self.init()
        for k in s.rootNode.childNodes { rootNode.addChildNode(k) }
        rootNode.simdTransform = s.rootNode.simdTransform
        background.take(s.background); lightingEnvironment.take(s.lightingEnvironment)
        (fogStartDistance, fogEndDistance, fogDensityExponent, fogColor, says) = (s.fogStartDistance, s.fogEndDistance, s.fogDensityExponent, s.fogColor, s.says)
    }
    open func attribute(forKey k: String) -> Any? { says[k] }
    open func setAttribute(_ v: Any?, forKey k: String) { says[k] = v }
    open func write(to url: URL, options: [String: Any]? = nil, delegate: (any SCNSceneExportDelegate)? = nil, progressHandler: SCNSceneExportProgressHandler? = nil) -> Bool {
        switch url.pathExtension.lowercased() {
        // A small one is as good without being made smaller. A phone writes the same where a Mac writes Collada.
        case "scn", "scnz", "dae": break
        case let e:
            guard ["obj", "stl", "ply"].contains(e) else { unready("a scene written to a file .\(e)") }
            guard let p = Self.porter else { unready("a scene written to a file .\(e) by an app that doesn't import ModelIO") }
            return (try? p.write(self, url)) ?? false
        }
        let a = NSKeyedArchiver(requiringSecureCoding: false)
        a.encode(self, forKey: "root")
        return (try? a.encodedData.write(to: url)) != nil
    }
    open func addParticleSystem(_ p: SCNParticleSystem, transform: SCNMatrix4) { let n = SCNNode(); n.transform = transform; n.addParticleSystem(p); rootNode.addChildNode(n) }
    open func removeAllParticleSystems() { rootNode.enumerateHierarchy { n, _ in n.removeAllParticleSystems() } }
    open func removeParticleSystem(_ p: SCNParticleSystem) { rootNode.enumerateHierarchy { n, _ in n.removeParticleSystem(p) } }
    open var particleSystems: [SCNParticleSystem]? { var out: [SCNParticleSystem] = []; rootNode.enumerateHierarchy { n, _ in out += n.particleSystems ?? [] }; return out.isEmpty ? nil : out }
}
@_foreign public struct SCNParticleProperty: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let position = Self(rawValue: "position"), angle = Self(rawValue: "angle"), rotationAxis = Self(rawValue: "rotationAxis"), velocity = Self(rawValue: "velocity"), angularVelocity = Self(rawValue: "angularVelocity"), life = Self(rawValue: "life"), color = Self(rawValue: "color"), opacity = Self(rawValue: "opacity")
    public static let size = Self(rawValue: "size"), frame = Self(rawValue: "frame"), frameRate = Self(rawValue: "frameRate"), bounce = Self(rawValue: "bounce"), charge = Self(rawValue: "charge"), friction = Self(rawValue: "friction"), contactPoint = Self(rawValue: "contactPoint"), contactNormal = Self(rawValue: "contactNormal")
}
public typealias SCNSceneExportProgressHandler = (Float, (any Error)?, UnsafeMutablePointer<ObjCBool>) -> Void
public protocol SCNSceneExportDelegate: NSObjectProtocol { func write(_ image: UIImage, withSceneDocumentURL: URL, originalImageURL: URL?) -> URL? }

// MARK: Constraints

open class SCNConstraint: _Movable, NSCopying {
    @Seen open var isEnabled = true; @Seen open var isIncremental = true
    open var influenceFactor: CGFloat = 1 { didSet { changed("influenceFactor", oldValue) } }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    /// Another matrix in the world for a node that has this one.
    func bend(_ m: M4, _ n: SCNNode, eye: M4) -> M4 { unready("\(type(of: self))") }
    override func look(_ k: String) -> Any? { k == "influenceFactor" ? influenceFactor : nil }
    override func show(_ v: Any, _ k: String) { if k == "influenceFactor", let n = number(v) { influenceFactor = CGFloat(n) } }
}
open class SCNLookAtConstraint: SCNConstraint {
    open private(set) var target: SCNNode?
    @Seen open var isGimbalLockEnabled = false; @Seen open var targetOffset = SCNVector3Zero; @Seen open var localFront = SCNNode.localFront; @Seen open var worldUp = SCNNode.localUp
    public init(target: SCNNode?) { self.target = target; super.init() }
    override func bend(_ m: M4, _ n: SCNNode, eye: M4) -> M4 {
        guard let target else { return m }
        let (p, _, s) = Mat.parts(m), to = Mat.point(target.shownWorld, V3(targetOffset))
        // Without the lock it turns the shortest way from where its front was; with it, its up stays up.
        let q = isGimbalLockEnabled ? Turn.looking(to - p, up: V3(worldUp), front: V3(localFront)) : Turn.looking(to - p, up: simd_normalize(Mat.way(m, V3(0, 1, 0))), front: V3(localFront))
        return q.map { Mat.made(p, $0, s) } ?? m
    }
}
@_foreign public struct SCNBillboardAxis: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let X = Self(rawValue: 1), Y = Self(rawValue: 2), Z = Self(rawValue: 4), all = Self(rawValue: 7) }
open class SCNBillboardConstraint: SCNConstraint {
    open var freeAxes = SCNBillboardAxis.all { didSet { Clock.ask() } }
    override func bend(_ m: M4, _ n: SCNNode, eye: M4) -> M4 {
        let (p, q, s) = Mat.parts(m), turn = Mat.parts(eye).1
        if freeAxes == .all { return Mat.made(p, turn, s) }
        // It goes around one axis of its own only, as far as its front then looks to the camera.
        let z = turn.act(V3(0, 0, 1)), axis = q.act(freeAxes == .X ? V3(1, 0, 0) : freeAxes == .Y ? V3(0, 1, 0) : V3(0, 0, 1))
        guard freeAxes == .X || freeAxes == .Y || freeAxes == .Z else { unready("a billboard that is free around two axes") }
        if freeAxes == .Z { return Mat.made(p, simd_quatf(from: simd_normalize(q.act(V3(0, 1, 0))), to: turn.act(V3(0, 1, 0))) * q, s) }
        let flat = z - axis * simd_dot(z, axis)
        guard simd_length(flat) > 1e-6 else { return m }
        return Mat.made(p, simd_quatf(from: q.act(V3(0, 0, 1)), to: simd_normalize(flat)) * q, s)
    }
}
open class SCNTransformConstraint: SCNConstraint {
    private let isWorld: Bool, body: (SCNNode, SCNMatrix4) -> SCNMatrix4
    public init(inWorldSpace: Bool, with body: @escaping (SCNNode, SCNMatrix4) -> SCNMatrix4) { (isWorld, self.body) = (inWorldSpace, body); super.init() }
    open class func positionConstraint(inWorldSpace w: Bool, with body: @escaping (SCNNode, SCNVector3) -> SCNVector3) -> SCNTransformConstraint { SCNTransformConstraint(inWorldSpace: w) { n, m in var m = m; let p = body(n, SCNVector3(m.m41, m.m42, m.m43)); (m.m41, m.m42, m.m43) = (p.x, p.y, p.z); return m } }
    open class func orientationConstraint(inWorldSpace w: Bool, with body: @escaping (SCNNode, SCNQuaternion) -> SCNQuaternion) -> SCNTransformConstraint { SCNTransformConstraint(inWorldSpace: w) { n, m in let (p, q, s) = Mat.parts(M4(m)); return SCNMatrix4(Mat.made(p, simd_quatf(vector: V4(body(n, SCNQuaternion(q.vector)))), s)) } }
    override func bend(_ m: M4, _ n: SCNNode, eye: M4) -> M4 {
        if isWorld { return M4(body(n, SCNMatrix4(m))) }
        let up = n.parent?.shownWorld ?? matrix_identity_float4x4
        return Mat.then(M4(body(n, SCNMatrix4(Mat.then(m, Mat.back(up))))), up)
    }
}
open class SCNDistanceConstraint: SCNConstraint {
    @Seen open var target: SCNNode?; @Seen open var minimumDistance: CGFloat = 0; @Seen open var maximumDistance: CGFloat = .greatestFiniteMagnitude
    public init(target: SCNNode?) { self.target = target; super.init() }
    override func bend(_ m: M4, _ n: SCNNode, eye: M4) -> M4 {
        guard let to = target?.shownWorld.columns.3.xyz else { return m }
        let d = m.columns.3.xyz - to, k = simd_length(d), want = min(Float(maximumDistance), max(Float(minimumDistance), k))
        guard k > 0, want != k else { return m }
        var m = m
        m.columns.3 = V4(to + d * (want / k), 1)
        return m
    }
}
open class SCNReplicatorConstraint: SCNConstraint {
    open private(set) var target: SCNNode?
    @Seen open var replicatesOrientation = true; @Seen open var replicatesPosition = true; @Seen open var replicatesScale = true; @Seen open var orientationOffset = SCNQuaternion(0, 0, 0, 1)
    @Seen open var positionOffset = SCNVector3Zero; @Seen open var scaleOffset = SCNVector3(1, 1, 1)
    public init(target: SCNNode?) { self.target = target; super.init() }
    override func bend(_ m: M4, _ n: SCNNode, eye: M4) -> M4 {
        guard let target else { return m }
        let (p, q, s) = Mat.parts(m), (x, y, z) = Mat.parts(target.shownWorld)
        return Mat.made(replicatesPosition ? x + V3(positionOffset) : p, replicatesOrientation ? y * simd_quatf(vector: V4(orientationOffset)) : q, replicatesScale ? z * V3(scaleOffset) : s)
    }
}
open class SCNSliderConstraint: SCNConstraint { open var collisionCategoryBitMask = 0, radius: CGFloat = 1, offset = SCNVector3Zero }
open class SCNAvoidOccluderConstraint: SCNConstraint { open var target: SCNNode?, occluderCategoryBitMask = 1, bias: CGFloat = 1e-5; public init(target: SCNNode?) { self.target = target; super.init() } }
open class SCNAccelerationConstraint: SCNConstraint { open var maximumLinearAcceleration: CGFloat = .greatestFiniteMagnitude, maximumLinearVelocity: CGFloat = .greatestFiniteMagnitude, decelerationDistance: CGFloat = 0, damping: CGFloat = 0.1 }
open class SCNIKConstraint: SCNConstraint {
    public let chainRootNode: SCNNode
    open var targetPosition = SCNVector3Zero
    public init(chainRootNode: SCNNode) { self.chainRootNode = chainRootNode; super.init() }
}

// MARK: Falling

@objc public enum SCNPhysicsBodyType: Int, Sendable { case `static`, dynamic, kinematic }
@_foreign public struct SCNPhysicsCollisionCategory: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let `default` = Self(rawValue: 1), `static` = Self(rawValue: 2), all = Self(rawValue: .max) }
/// How things fall and push each other isn't worked out yet: a scene with something that falls says so as soon as it goes on.
open class SCNPhysicsWorld: NSObject {
    public typealias TestOption = SCNPhysicsTestOption
    public typealias TestSearchMode = SCNPhysicsTestSearchMode
    open var gravity = SCNVector3(0, -9.8, 0), speed: CGFloat = 1, timeStep: TimeInterval = 1 / 60, contactDelegate: (any SCNPhysicsContactDelegate)?
    open private(set) var allBehaviors: [SCNPhysicsBehavior] = []
    open func addBehavior(_ b: SCNPhysicsBehavior) { allBehaviors.append(b) }
    open func removeBehavior(_ b: SCNPhysicsBehavior) { allBehaviors.removeAll { $0 === b } }
    open func removeAllBehaviors() { allBehaviors = [] }
    open func rayTestWithSegment(from: SCNVector3, to: SCNVector3, options: [SCNPhysicsTestOption: Any]? = nil) -> [SCNHitTestResult] { unready("a ray through the bodies of a scene") }
    open func contactTestBetween(_ a: SCNPhysicsBody, _ b: SCNPhysicsBody, options: [SCNPhysicsTestOption: Any]? = nil) -> [SCNPhysicsContact] { unready("where two bodies of a scene touch") }
    open func contactTest(with a: SCNPhysicsBody, options: [SCNPhysicsTestOption: Any]? = nil) -> [SCNPhysicsContact] { unready("where two bodies of a scene touch") }
    open func convexSweepTest(with shape: SCNPhysicsShape, from: SCNMatrix4, to: SCNMatrix4, options: [SCNPhysicsTestOption: Any]? = nil) -> [SCNPhysicsContact] { unready("where two bodies of a scene touch") }
    open func updateCollisionPairs() {}
}
@_foreign public struct SCNPhysicsTestOption: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let collisionBitMask = Self(rawValue: "collisionBitMask"), searchMode = Self(rawValue: "searchMode"), backfaceCulling = Self(rawValue: "backfaceCulling")
}
@_foreign public struct SCNPhysicsTestSearchMode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let any = Self(rawValue: "any"), closest = Self(rawValue: "closest"), all = Self(rawValue: "all") }
open class SCNPhysicsContact: NSObject {
    open var nodeA: SCNNode { unready("where two bodies of a scene touch") }
    open var nodeB: SCNNode { nodeA }
    open var contactPoint: SCNVector3 { SCNVector3() }
    open var contactNormal: SCNVector3 { SCNVector3() }
    open var collisionImpulse: CGFloat { 0 }
    open var penetrationDistance: CGFloat { 0 }
    open var sweepTestFraction: CGFloat { 0 }
}
public protocol SCNPhysicsContactDelegate: AnyObject {
    func physicsWorld(_ world: SCNPhysicsWorld, didBegin contact: SCNPhysicsContact)
    func physicsWorld(_ world: SCNPhysicsWorld, didUpdate contact: SCNPhysicsContact)
    func physicsWorld(_ world: SCNPhysicsWorld, didEnd contact: SCNPhysicsContact)
}
extension SCNPhysicsContactDelegate {
    public func physicsWorld(_ world: SCNPhysicsWorld, didBegin contact: SCNPhysicsContact) {}
    public func physicsWorld(_ world: SCNPhysicsWorld, didUpdate contact: SCNPhysicsContact) {}
    public func physicsWorld(_ world: SCNPhysicsWorld, didEnd contact: SCNPhysicsContact) {}
}
open class SCNPhysicsBehavior: NSObject {}
open class SCNPhysicsField: NSObject {
    open var strength: CGFloat = 1, falloffExponent: CGFloat = 0, minimumDistance: CGFloat = 1e-6, isActive = true, isExclusive = false, halfExtent = SCNVector3(Float.infinity, .infinity, .infinity), usesEllipsoidalExtent = false, offset = SCNVector3Zero, direction = SCNVector3(0, -1, 0), categoryBitMask = -1
    open class func drag() -> SCNPhysicsField { SCNPhysicsField() }
    open class func vortex() -> SCNPhysicsField { SCNPhysicsField() }
    open class func radialGravity() -> SCNPhysicsField { SCNPhysicsField() }
    open class func linearGravity() -> SCNPhysicsField { SCNPhysicsField() }
    open class func spring() -> SCNPhysicsField { SCNPhysicsField() }
    open class func electric() -> SCNPhysicsField { SCNPhysicsField() }
    open class func magnetic() -> SCNPhysicsField { SCNPhysicsField() }
    open class func noiseField(smoothness: CGFloat, animationSpeed: CGFloat) -> SCNPhysicsField { SCNPhysicsField() }
    open class func turbulenceField(smoothness: CGFloat, animationSpeed: CGFloat) -> SCNPhysicsField { SCNPhysicsField() }
}
open class SCNPhysicsShape: NSObject, NSCopying {
    @_foreign public struct Option: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let type = Self(rawValue: "type"), keepAsCompound = Self(rawValue: "keepAsCompound"), scale = Self(rawValue: "scale"), collisionMargin = Self(rawValue: "collisionMargin") }
    @_foreign public struct ShapeType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let boundingBox = Self(rawValue: "boundingBox"), convexHull = Self(rawValue: "convexHull"), concavePolyhedron = Self(rawValue: "concavePolyhedron") }
    public let options: [Option: Any]?, sourceObject: Any, transforms: [NSValue]?
    private init(_ o: Any, _ options: [Option: Any]?, _ t: [NSValue]?) { (sourceObject, self.options, transforms) = (o, options, t) }
    public convenience init(geometry: SCNGeometry, options: [Option: Any]? = nil) { self.init(geometry as Any, options, nil) }
    public convenience init(node: SCNNode, options: [Option: Any]? = nil) { self.init(node as Any, options, nil) }
    public convenience init(shapes: [SCNPhysicsShape], transforms: [NSValue]?) { self.init(shapes as Any, nil, transforms) }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class SCNPhysicsBody: NSObject, NSCopying {
    open var type: SCNPhysicsBodyType, physicsShape: SCNPhysicsShape?
    open var mass: CGFloat = 1, momentOfInertia = SCNVector3Zero, usesDefaultMomentOfInertia = true, charge: CGFloat = 0, friction: CGFloat = 0.5, restitution: CGFloat = 0.5, rollingFriction: CGFloat = 0, damping: CGFloat = 0.1, angularDamping: CGFloat = 0.1
    open var velocity = SCNVector3Zero, angularVelocity = SCNVector4Zero, velocityFactor = SCNVector3(1, 1, 1), angularVelocityFactor = SCNVector3(1, 1, 1), allowsResting = true, isAffectedByGravity = true
    open var categoryBitMask: Int, collisionBitMask = -1, contactTestBitMask = 0, centerOfMassOffset = SCNVector3Zero, linearRestingThreshold: CGFloat = 0.1, angularRestingThreshold: CGFloat = 0.1, continuousCollisionDetectionThreshold: CGFloat = 0
    open private(set) var isResting = false
    public init(type: SCNPhysicsBodyType, shape: SCNPhysicsShape?) { (self.type, physicsShape) = (type, shape); categoryBitMask = type == .static ? 2 : 1; mass = type == .dynamic ? 1 : 0 }
    public convenience override init() { self.init(type: .dynamic, shape: nil) }
    open class func `static`() -> SCNPhysicsBody { SCNPhysicsBody(type: .static, shape: nil) }
    open class func dynamic() -> SCNPhysicsBody { SCNPhysicsBody(type: .dynamic, shape: nil) }
    open class func kinematic() -> SCNPhysicsBody { SCNPhysicsBody(type: .kinematic, shape: nil) }
    open func applyForce(_ f: SCNVector3, asImpulse: Bool) { unready("a force on a body of a scene") }
    open func applyForce(_ f: SCNVector3, at p: SCNVector3, asImpulse: Bool) { unready("a force on a body of a scene") }
    open func applyTorque(_ t: SCNVector4, asImpulse: Bool) { unready("a force on a body of a scene") }
    open func clearAllForces() {}
    open func resetTransform() {}
    open func setResting(_ on: Bool) { isResting = on }
    open func copy(with zone: NSZone? = nil) -> Any {
        let b = SCNPhysicsBody(type: type, shape: physicsShape)
        (b.mass, b.charge, b.friction, b.restitution, b.rollingFriction, b.damping, b.angularDamping, b.velocity, b.angularVelocity) = (mass, charge, friction, restitution, rollingFriction, damping, angularDamping, velocity, angularVelocity)
        (b.categoryBitMask, b.collisionBitMask, b.contactTestBitMask, b.isAffectedByGravity, b.allowsResting, b.velocityFactor, b.angularVelocityFactor) = (categoryBitMask, collisionBitMask, contactTestBitMask, isAffectedByGravity, allowsResting, velocityFactor, angularVelocityFactor)
        return b
    }
}

// MARK: Particles and sounds

/// Keeps what it is told; a scene that would have to show it says that it can't.
open class SCNParticleSystem: _Movable, NSCopying {
    public typealias ParticleProperty = SCNParticleProperty
    open var particleImage: Any?, particleColor = UIColor.white, particleSize: CGFloat = 1, particleSizeVariation: CGFloat = 0, particleLifeSpan: CGFloat = 1, particleLifeSpanVariation: CGFloat = 0, particleVelocity: CGFloat = 0, particleVelocityVariation: CGFloat = 0
    open var birthRate: CGFloat = 1, birthRateVariation: CGFloat = 0, emissionDuration: CGFloat = 1, emissionDurationVariation: CGFloat = 0, idleDuration: CGFloat = 0, idleDurationVariation: CGFloat = 0, loops = true, warmupDuration: CGFloat = 0
    open var emitterShape: SCNGeometry?, emittingDirection = SCNVector3(0, 1, 0), spreadingAngle: CGFloat = 0, acceleration = SCNVector3Zero, isAffectedByGravity = false, isAffectedByPhysicsFields = false, isLocal = false, speedFactor: CGFloat = 1, blendMode = SCNParticleBlendMode.additive, colliderNodes: [SCNNode]?, particleDiesOnCollision = false
    open func copy(with zone: NSZone? = nil) -> Any { unready("a copy of particles of a scene") }
    public convenience init?(named n: String, inDirectory d: String?) { unready("a file with particles of a scene") }
    open func reset() {}
}
@objc public enum SCNParticleBlendMode: Int, Sendable { case additive, subtract, multiply, screen, alpha, replace }
open class SCNAudioSource: NSObject {
    open var isPositional = true, volume: Float = 1, rate: Float = 1, reverbBlend: Float = 0, loops = false, shouldStream = false
    public convenience init?(fileNamed n: String) { guard Bundle.main.url(forResource: n, withExtension: nil) != nil else { return nil }; self.init() }
    public convenience init?(named n: String) { self.init(fileNamed: n) }
    public convenience init?(url: URL) { guard FileManager.default.fileExists(atPath: url.path) else { return nil }; self.init() }
    open func load() {}
}
open class SCNAudioPlayer: NSObject { public let audioSource: SCNAudioSource?; public init(source: SCNAudioSource) { audioSource = source }; open var willStartPlayback: (() -> Void)?, didFinishPlayback: (() -> Void)? }
