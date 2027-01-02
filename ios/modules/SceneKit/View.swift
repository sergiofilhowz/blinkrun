@_spi(Modules) import CoreGraphics
@_spi(Modules) import Metal
@_spi(Modules) import QuartzCore
import UIKit

// Who shows a scene: a view, or a renderer that only makes pictures. Both have a stage, which knows the scene, from where it is seen, and the time.
// The scene goes on sixty times a second as long as something moves, and its px are only made when somebody looks.

@_foreign public struct SCNDebugOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let showPhysicsShapes = Self(rawValue: 1), showBoundingBoxes = Self(rawValue: 2), showLightInfluences = Self(rawValue: 4), showLightExtents = Self(rawValue: 8), showPhysicsFields = Self(rawValue: 16), showWireframe = Self(rawValue: 32)
    public static let renderAsWireframe = Self(rawValue: 64), showSkeletons = Self(rawValue: 128), showCreases = Self(rawValue: 256), showConstraints = Self(rawValue: 512), showCameras = Self(rawValue: 1024)
}
@objc public enum SCNAntialiasingMode: UInt, Sendable { case none, multisampling2X, multisampling4X; var count: Int { self == .none ? 1 : self == .multisampling2X ? 2 : 4 } }
@objc public enum SCNRenderingAPI: UInt, Sendable { case metal, openGLES2 }

public protocol SCNSceneRendererDelegate: NSObjectProtocol {
    func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval)
    func renderer(_ renderer: any SCNSceneRenderer, didApplyAnimationsAtTime time: TimeInterval)
    func renderer(_ renderer: any SCNSceneRenderer, didSimulatePhysicsAtTime time: TimeInterval)
    func renderer(_ renderer: any SCNSceneRenderer, didApplyConstraintsAtTime time: TimeInterval)
    func renderer(_ renderer: any SCNSceneRenderer, willRenderScene scene: SCNScene, atTime time: TimeInterval)
    func renderer(_ renderer: any SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval)
}
extension SCNSceneRendererDelegate {
    public func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval) {}
    public func renderer(_ renderer: any SCNSceneRenderer, didApplyAnimationsAtTime time: TimeInterval) {}
    public func renderer(_ renderer: any SCNSceneRenderer, didSimulatePhysicsAtTime time: TimeInterval) {}
    public func renderer(_ renderer: any SCNSceneRenderer, didApplyConstraintsAtTime time: TimeInterval) {}
    public func renderer(_ renderer: any SCNSceneRenderer, willRenderScene scene: SCNScene, atTime time: TimeInterval) {}
    public func renderer(_ renderer: any SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval) {}
}

public protocol SCNSceneRenderer: NSObjectProtocol {
    var scene: SCNScene? { get set }
    var sceneTime: TimeInterval { get set }
    var delegate: (any SCNSceneRendererDelegate)? { get set }
    var pointOfView: SCNNode? { get set }
    var autoenablesDefaultLighting: Bool { get set }
    var isPlaying: Bool { get set }
    var loops: Bool { get set }
    var isJitteringEnabled: Bool { get set }
    var isTemporalAntialiasingEnabled: Bool { get set }
    var showsStatistics: Bool { get set }
    var debugOptions: SCNDebugOptions { get set }
    var usesReverseZ: Bool { get set }
    var currentViewport: CGRect { get }
    var renderingAPI: SCNRenderingAPI { get }
    var device: (any MTLDevice)? { get }
    func hitTest(_ point: CGPoint, options: [SCNHitTestOption: Any]?) -> [SCNHitTestResult]
    func isNode(_ node: SCNNode, insideFrustumOf pointOfView: SCNNode) -> Bool
    func nodesInsideFrustum(of pointOfView: SCNNode) -> [SCNNode]
    func projectPoint(_ point: SCNVector3) -> SCNVector3
    func unprojectPoint(_ point: SCNVector3) -> SCNVector3
    func prepare(_ object: Any, shouldAbortBlock block: (() -> Bool)?) -> Bool
    func prepare(_ objects: [Any], completionHandler: ((Bool) -> Void)?)
    var stage: Stage { get }
}
extension SCNSceneRenderer {
    public func prepare(_ object: Any, shouldAbortBlock block: (() -> Bool)? = nil) -> Bool { true }
    public func prepare(_ objects: [Any], completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(true) }
    public var renderingAPI: SCNRenderingAPI { .metal }
    public func isNode(_ n: SCNNode, insideFrustumOf p: SCNNode) -> Bool { stage.sees(n, from: p) }
    public func nodesInsideFrustum(of p: SCNNode) -> [SCNNode] { var out: [SCNNode] = []; stage.scene?.rootNode.enumerateHierarchy { n, _ in if n.geometry != nil, stage.sees(n, from: p) { out.append(n) } }; return out }
    public func projectPoint(_ p: SCNVector3) -> SCNVector3 { SCNVector3(stage.project(V3(p))) }
    public func unprojectPoint(_ p: SCNVector3) -> SCNVector3 { SCNVector3(stage.unproject(V3(p))) }
    public func projectPoint(_ p: SIMD3<Float>) -> SIMD3<Float> { stage.project(p) }
    public func unprojectPoint(_ p: SIMD3<Float>) -> SIMD3<Float> { stage.unproject(p) }
    public func hitTest(_ p: CGPoint, options: [SCNHitTestOption: Any]? = nil) -> [SCNHitTestResult] { stage.hits(p, Aim(options ?? [:])) }
}

/// What a camera sees: from the world to its own space, and from there to a square from -1 to 1 with the depth, as the matrix of a camera says it.
struct Sight {
    let eye: M4, view: M4, lens: M4, both: M4, camera: SCNCamera?
    init(_ eye: M4, _ lens: M4, _ c: SCNCamera?) { (self.eye, self.lens, camera) = (eye, lens, c); view = Mat.back(eye); both = Mat.then(view, lens) }
}

public final class Stage {
    weak var owner: (any SCNSceneRenderer)?
    var scene: SCNScene? { didSet { if scene !== oldValue { free = nil; Clock.ask() } } }
    weak var delegate: (any SCNSceneRendererDelegate)?
    /// Who was said to look, and who looks when nobody was said.
    var given: SCNNode? { didSet { if given !== oldValue { Clock.ask() } } }
    private var free: SCNNode?
    var lightsUp = false, clock = 0.0, last: Double?, size = CGSize(width: 1, height: 1), isPlaying = false

    /// Without a camera in the scene there is one that stands where it has all of it before itself.
    func eye() -> SCNNode? {
        if let given { return given }
        if let free { return free }
        free = first() ?? scene.flatMap { Stage.standing($0) }
        return free
    }
    /// The one that is told: the standing one is there from the first picture on.
    var told: SCNNode? { given ?? free ?? first() }
    private func first() -> SCNNode? {
        var found: SCNNode?
        scene?.rootNode.enumerateHierarchy { n, stop in if n.camera != nil { found = n; stop.pointee = true } }
        return found
    }
    /// The front of all that is there just fits into its picture.
    static func standing(_ s: SCNScene) -> SCNNode? {
        let b = s.rootNode.boundingBox, (low, high) = (V3(b.min), V3(b.max)), half = (high - low) / 2
        guard half != V3() else { return nil }
        let n = SCNNode(), c = SCNCamera()
        n.name = "default camera"
        n.camera = c
        c.fieldOfView = 45
        c.automaticallyAdjustsZRange = true
        n.simdPosition = (low + high) / 2 + V3(0, 0, half.z + max(half.x, half.y) * (1 + Float(2).squareRoot()))
        return n
    }
    func sight(from p: SCNNode? = nil) -> Sight {
        let wide = size.height > 0 ? Float(size.width / size.height) : 1
        guard let n = p ?? eye() else { return Sight(matrix_identity_float4x4, SCNCamera().projection(wide), nil) }
        let (q, r, _) = Mat.parts(n.shownWorld), c = n.camera ?? SCNCamera(), eye = Mat.made(q, r, V3(1, 1, 1))
        if let own = c.own { return Sight(eye, own, c) }
        guard c.automaticallyAdjustsZRange, let scene else { return Sight(eye, c.projection(wide), c) }
        // As near and as far as there is something to see.
        let b = Mat.box(scene.rootNode.shownBox(), Mat.back(eye)), far = max(-b.0.z, 0.01), near = max(-b.1.z, far / 10_000)
        return Sight(eye, c.projection(wide, near * 0.99, far * 1.01), c)
    }
    /// Nobody looks at a scene with nothing in it: then only what is up and what is down change places.
    func project(_ p: V3) -> V3 {
        guard eye() != nil else { return V3(p.x, Float(size.height) - p.y, p.z) }
        let c = Mat.of(sight().both, V4(p, 1)), v = c.w == 0 ? c.xyz : c.xyz / c.w
        return V3((v.x + 1) / 2 * Float(size.width), (1 - v.y) / 2 * Float(size.height), (v.z + 1) / 2)
    }
    func unproject(_ p: V3) -> V3 {
        guard eye() != nil else { return V3(p.x, Float(size.height) - p.y, p.z) }
        let v = V3(p.x / Float(size.width) * 2 - 1, 1 - p.y / Float(size.height) * 2, p.z * 2 - 1)
        return Mat.point(sight().both.inverse, v)
    }
    func hits(_ p: CGPoint, _ aim: Aim) -> [SCNHitTestResult] {
        guard let scene else { return [] }
        let (x, y) = (Float(p.x), Float(p.y)), root = aim.root ?? scene.rootNode
        return aim.hits(root, unproject(V3(x, y, 0)), unproject(V3(x, y, 1)))
    }
    func sees(_ n: SCNNode, from p: SCNNode) -> Bool {
        if n.isHidden { return false }
        let b = n.boundingBox, m = Mat.then(n.shownWorld, sight(from: p).both), (l, h) = (V3(b.min), V3(b.max))
        let all = (0..<8).map { Mat.of(m, V4($0 & 1 == 0 ? l.x : h.x, $0 & 2 == 0 ? l.y : h.y, $0 & 4 == 0 ? l.z : h.z, 1)) }
        for k in 0..<3 { if all.allSatisfy({ $0[k] > $0.w }) || all.allSatisfy({ $0[k] < -$0.w }) { return false } }
        return true
    }

    /// Whether there is anything that would look different in a moment.
    private(set) var moves = false
    /// Goes on to a time: first who listens, then actions and animations, then constraints.
    func step(_ t: Double) {
        guard let scene, let owner else { return }
        let dt = last.map { max(0, t - $0) } ?? 0
        last = t
        Clock.now = t
        delegate?.renderer(owner, updateAtTime: t)
        moves = false
        var bends = false
        func go(_ n: SCNNode, _ paused: Bool) {
            let paused = paused || n.isPaused
            if !paused {
                if n.hasActions { moves = true; n.act(dt) }
                for o in [n, n.geometry, n.light, n.camera, n.morpher] as [_Movable?] { if let o, o.isMoving { moves = true; o.settle(t) } }
                for m in n.geometry?.materials ?? [] { if m.isMoving { moves = true; m.settle(t) }; for (_, p) in m.parts where p.isMoving { moves = true; p.settle(t) } }
            }
            if n.constraints?.isEmpty == false { bends = true } else { n.bent = nil }
            if let b = n.physicsBody, b.type == .dynamic || n.physicsField != nil { unready("things that fall and push each other in a scene (SCNPhysicsBody)") }
            if n.particleSystems != nil { unready("particles of a scene (SCNParticleSystem)") }
            for k in n.childNodes { go(k, paused) }
        }
        go(scene.rootNode, scene.isPaused)
        delegate?.renderer(owner, didApplyAnimationsAtTime: t)
        delegate?.renderer(owner, didSimulatePhysicsAtTime: t)
        if bends { bend(scene.rootNode) }
        delegate?.renderer(owner, didApplyConstraintsAtTime: t)
        delegate?.renderer(owner, willRenderScene: scene, atTime: t)
        delegate?.renderer(owner, didRenderScene: scene, atTime: t)
    }
    private func bend(_ root: SCNNode) {
        let eye = self.eye()?.shownWorld ?? matrix_identity_float4x4
        root.enumerateHierarchy { n, _ in
            guard let all = n.constraints, !all.isEmpty else { return }
            n.bent = nil
            let up = n.parent?.shownWorld ?? matrix_identity_float4x4, own = Mat.then(n.shownLocal, up)
            var m = own
            for c in all where c.isEnabled && c.influenceFactor > 0 {
                let to = c.bend(m, n, eye: eye), k = Float(c.influenceFactor)
                if k >= 1 { m = to } else { let (p, q, s) = Mat.parts(m), (x, y, z) = Mat.parts(to); m = Mat.made(p + (x - p) * k, simd_slerp(q, y, k), s + (z - s) * k) }
            }
            n.bent = Mat.then(m, Mat.back(up))
        }
    }
    /// What is seen now, so many px wide and high: red, green, blue and the opacity that they are multiplied by.
    func picture(_ width: Int, _ height: Int, ground: UIColor?, samples: Int) -> Data {
        guard let scene, width > 0, height > 0 else { return Data(count: max(0, width * height * 4)) }
        return Brush(self, scene, width, height, ground, samples).data
    }
}
extension SCNNode {
    /// The box around all that is seen of it, in the space of the one above it.
    func shownBox() -> (V3, V3) {
        var out: (V3, V3)?
        func go(_ n: SCNNode, _ m: M4) {
            guard !n.isHidden else { return }
            if let g = n.geometry { let b = Mat.box(g.bounds, m); out = out.map { (pointwiseMin($0.0, b.0), pointwiseMax($0.1, b.1)) } ?? b }
            for k in n.childNodes { go(k, Mat.then(k.shownLocal, m)) }
        }
        go(self, shownLocal)
        return out ?? (V3(), V3())
    }
}

@MainActor @preconcurrency open class SCNView: UIView, @preconcurrency SCNSceneRenderer {
    @_foreign public struct Option: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let preferredRenderingAPI = Self(rawValue: "SCNPreferredRenderingAPIKey"), preferredDevice = Self(rawValue: "SCNPreferredDeviceKey"), preferLowPowerDevice = Self(rawValue: "SCNPreferLowPowerDeviceKey")
    }
    open override class var layerClass: AnyClass { CAMetalLayer.self }
    public let stage = Stage()
    private var link: CADisplayLink?
    public init(frame: CGRect, options: [String: Any]? = nil) { super.init(frame: frame); start() }
    public override convenience init(frame: CGRect) { self.init(frame: frame, options: nil) }
    public required init?(coder: NSCoder) { super.init(coder: coder); start() }
    private func start() {
        stage.owner = self
        backgroundColor = .white
        Clock.views.append { [weak self] in MainActor.assumeIsolated { self?.wake() } != nil }
    }
    deinit { MainActor.assumeIsolated { link?.invalidate() } }

    open var scene: SCNScene? { get { stage.scene } set { stage.scene = newValue; wake() } }
    open var delegate: (any SCNSceneRendererDelegate)? { get { stage.delegate } set { stage.delegate = newValue } }
    open var pointOfView: SCNNode? { get { stage.size = bounds.size; return stage.told } set { stage.given = newValue } }
    open var autoenablesDefaultLighting: Bool { get { stage.lightsUp } set { stage.lightsUp = newValue; wake() } }
    open var isPlaying: Bool { get { stage.isPlaying } set { stage.isPlaying = newValue; wake() } }
    open var sceneTime: TimeInterval { get { stage.clock } set { stage.clock = newValue; wake() } }
    open var loops = true { didSet { wake() } }; open var rendersContinuously = false { didSet { wake() } }; open var preferredFramesPerSecond = 0 { didSet { wake() } }
    open var antialiasingMode = SCNAntialiasingMode.none { didSet { wake() } }; open var isJitteringEnabled = false { didSet { wake() } }; open var isTemporalAntialiasingEnabled = false { didSet { wake() } }
    open var usesReverseZ = true { didSet { wake() } }
    open var allowsCameraControl = false { didSet { hands() } }
    open var showsStatistics = false { didSet { if showsStatistics { unready("the statistics of an SCNView") } } }
    open var debugOptions: SCNDebugOptions = [] { didSet { if !debugOptions.isEmpty { unready("the debug options of an SCNView") } } }
    public private(set) lazy var defaultCameraController = SCNCameraController(self)
    open var currentViewport: CGRect { CGRect(origin: .zero, size: bounds.size) }
    open var device: (any MTLDevice)? { MTLCreateSystemDefaultDevice() }
    open func play(_ sender: Any?) { isPlaying = true }
    open func pause(_ sender: Any?) { isPlaying = false }
    open func stop(_ sender: Any?) { isPlaying = false; stage.clock = 0 }
    open func present(_ s: SCNScene, with t: Any, incomingPointOfView p: SCNNode?, completionHandler: (() -> Void)? = nil) { unready("a scene that comes in the place of another (present)") }
    public func projectPoint(_ p: SCNVector3) -> SCNVector3 { stage.size = bounds.size; return SCNVector3(stage.project(V3(p))) }
    public func unprojectPoint(_ p: SCNVector3) -> SCNVector3 { stage.size = bounds.size; return SCNVector3(stage.unproject(V3(p))) }
    public func hitTest(_ p: CGPoint, options: [SCNHitTestOption: Any]? = nil) -> [SCNHitTestResult] { stage.size = bounds.size; return stage.hits(p, Aim(options ?? [:])) }

    open override func didMoveToWindow() { super.didMoveToWindow(); wake() }
    open override func layoutSubviews() { super.layoutSubviews(); stage.size = bounds.size }
    /// Something changed: it goes on at least once more, and as long as something moves.
    private func wake() {
        guard window != nil, scene != nil else { link?.invalidate(); link = nil; return }
        isDue = true
        guard link == nil else { return }
        let l = CADisplayLink(target: self, selector: #selector(beat))
        l.add(to: .main, forMode: .common)
        link = l
    }
    private var isDue = false
    @objc private func beat() {
        guard window != nil, scene != nil else { link?.invalidate(); link = nil; return }
        let all = isPlaying || rendersContinuously
        guard isDue || all || stage.moves else { link?.invalidate(); link = nil; stage.last = nil; return }
        guard !isBusy else { return }
        isDue = false
        stage.size = bounds.size
        let t = link!.timestamp
        if isPlaying { stage.clock += stage.last.map { t - $0 } ?? 0 }
        guard stage.delegate != nil else { stage.step(t); show(); return }
        // Who listens hears of it on a thread of its own, as on an iPhone.
        isBusy = true
        let stage = stage
        // The view is let go of on the main thread, where it may end.
        var me: SCNView? = self
        SCNView.painter.async { stage.step(t); DispatchQueue.main.async { me?.isBusy = false; me?.show(); me = nil } }
    }
    private var isBusy = false
    private static let painter = DispatchQueue(label: "com.apple.scenekit.renderingQueue")
    private func show() { isStale = true; layer.setNeedsDisplay() }
    private var isStale = true, made: (CGImage, CGFloat)?
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        super.paint(layer, into: list, scale: scale)
        guard scene != nil, bounds.width > 0, bounds.height > 0 else { return }
        if isStale || made == nil || made!.1 != scale || made!.0.width != Int(bounds.width * scale) || made!.0.height != Int(bounds.height * scale) { made = (picture(scale), scale); isStale = false }
        list.image(made!.0, to: bounds)
    }
    private func picture(_ scale: CGFloat) -> CGImage {
        stage.size = bounds.size
        let (w, h) = (Int(bounds.width * scale), Int(bounds.height * scale)), px = stage.picture(w, h, ground: backgroundColor, samples: antialiasingMode.count)
        return CGImage(width: w, height: h, space: CGColorSpace(name: CGColorSpace.sRGB)!) { px }
    }
    open func snapshot() -> UIImage {
        let k = traitCollection.displayScale > 0 ? traitCollection.displayScale : UIScreen.main.scale
        if scene != nil { stage.size = bounds.size; stage.step(CACurrentMediaTime()) }
        return UIImage(cgImage: picture(k), scale: k, orientation: .up)
    }

    // MARK: Hands on the camera

    private var fingers: [UIGestureRecognizer] = []
    private func hands() {
        for f in fingers { removeGestureRecognizer(f) }
        fingers = []
        guard allowsCameraControl else { return }
        fingers = [UIPanGestureRecognizer(target: self, action: #selector(drag)), UIPinchGestureRecognizer(target: self, action: #selector(pinch))]
        for f in fingers { addGestureRecognizer(f) }
    }
    @objc private func drag(_ p: UIPanGestureRecognizer) {
        let d = p.translation(in: self)
        p.setTranslation(.zero, in: self)
        if p.numberOfTouches > 1 { defaultCameraController.translateInCameraSpaceBy(x: -Float(d.x) * 0.01, y: Float(d.y) * 0.01, z: 0) } else { defaultCameraController.rotateBy(x: -Float(d.x) * 0.5, y: -Float(d.y) * 0.5) }
    }
    @objc private func pinch(_ p: UIPinchGestureRecognizer) { defaultCameraController.dolly(toTarget: Float(log(p.scale)) * 5); p.scale = 1 }
}

@objc public enum SCNInteractionMode: Int, Sendable { case fly, orbitTurntable, orbitAngleMapping, orbitCenteredArcball, orbitArcball, pan, truck }
public protocol SCNCameraControllerDelegate: NSObjectProtocol {}
/// Moves who looks, by fingers or by what an app says.
open class SCNCameraController: NSObject {
    private weak var view: (any SCNSceneRenderer)?
    init(_ v: any SCNSceneRenderer) { view = v }
    open weak var delegate: (any SCNCameraControllerDelegate)?
    open var pointOfView: SCNNode? { get { view?.pointOfView } set { view?.pointOfView = newValue } }
    open var interactionMode = SCNInteractionMode.orbitTurntable, target = SCNVector3Zero, automaticTarget = false, worldUp = SCNVector3(0, 1, 0), inertiaEnabled = false, inertiaFriction: Float = 0.05
    open var minimumVerticalAngle: Float = 0, maximumVerticalAngle: Float = 0, minimumHorizontalAngle: Float = 0, maximumHorizontalAngle: Float = 0
    open var isInertiaRunning: Bool { false }
    open func rotateBy(x: Float, y: Float) {
        guard let n = pointOfView else { return }
        let to = V3(target), up = simd_normalize(V3(worldUp))
        n.simdRotate(by: simd_quatf(angle: x * .pi / 180, axis: up), aroundTarget: to)
        n.simdRotate(by: simd_quatf(angle: y * .pi / 180, axis: simd_normalize(n.simdWorldRight)), aroundTarget: to)
    }
    open func translateInCameraSpaceBy(x: Float, y: Float, z: Float) { pointOfView?.simdLocalTranslate(by: V3(x, y, z)) }
    open func dolly(toTarget d: Float) { guard let n = pointOfView else { return }; let v = V3(target) - n.simdWorldPosition, k = simd_length(v); if k > d + 0.01 { n.simdWorldPosition += v / k * d } }
    open func frameNodes(_ nodes: [SCNNode]) { unready("a camera that goes where it sees some nodes (frameNodes)") }
    open func rollAroundTarget(_ d: Float) { guard let n = pointOfView else { return }; n.simdRotate(by: simd_quatf(angle: d * .pi / 180, axis: simd_normalize(n.simdWorldFront)), aroundTarget: V3(target)) }
    open func clearRoll() {}
    open func stopInertia() {}
}

open class SCNRenderer: NSObject, SCNSceneRenderer {
    public let stage = Stage()
    public private(set) var device: (any MTLDevice)?
    public init(device: (any MTLDevice)?, options: [AnyHashable: Any]? = nil) { self.device = device; super.init(); stage.owner = self }
    open var scene: SCNScene? { get { stage.scene } set { stage.scene = newValue } }
    open var delegate: (any SCNSceneRendererDelegate)? { get { stage.delegate } set { stage.delegate = newValue } }
    open var pointOfView: SCNNode? { get { stage.eye() } set { stage.given = newValue } }
    open var autoenablesDefaultLighting: Bool { get { stage.lightsUp } set { stage.lightsUp = newValue } }
    open var isPlaying: Bool { get { stage.isPlaying } set { stage.isPlaying = newValue } }
    open var sceneTime: TimeInterval { get { stage.clock } set { stage.clock = newValue } }
    open var loops = true, isJitteringEnabled = false, isTemporalAntialiasingEnabled = false, usesReverseZ = true
    open var showsStatistics = false { didSet { if showsStatistics { unready("the statistics of an SCNRenderer") } } }
    open var debugOptions: SCNDebugOptions = [] { didSet { if !debugOptions.isEmpty { unready("the debug options of an SCNRenderer") } } }
    open var currentViewport: CGRect { CGRect(origin: .zero, size: stage.size) }
    open func update(atTime t: CFTimeInterval) { stage.step(t) }
    open func render(atTime t: CFTimeInterval, viewport: CGRect, commandBuffer: any MTLCommandBuffer, passDescriptor: MTLRenderPassDescriptor) {
        guard let b = commandBuffer as? MetalWork, let to = passDescriptor.colorAttachments[0].texture as? MetalPicture, [.rgba8Unorm, .rgba8Unorm_srgb, .bgra8Unorm, .bgra8Unorm_srgb].contains(to.pixelFormat) else { unready("a scene drawn into a texture of Metal that hasn't four bytes for each px") }
        stage.size = viewport.size
        stage.step(t)
        let (w, h, x, y) = (Int(viewport.width), Int(viewport.height), Int(viewport.minX), Int(viewport.minY)), px = stage.picture(w, h, ground: nil, samples: to.textureType == .type2DMultisample ? 4 : 1)
        let a = passDescriptor.colorAttachments[0]!, c = a.clearColor, first = a.loadAction == .clear ? SIMD4<Float>(Float(c.red), Float(c.green), Float(c.blue), Float(c.alpha)) : nil
        let isTurned = to.pixelFormat == .bgra8Unorm || to.pixelFormat == .bgra8Unorm_srgb, isLight = to.pixelFormat == .rgba8Unorm_srgb || to.pixelFormat == .bgra8Unorm_srgb
        b.then {
            func coded(_ v: Float) -> Float { !isLight ? v : v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055 }
            func put(_ at: UnsafeMutablePointer<UInt8>, _ v: SIMD4<Float>) { let v = (v.clamped(lowerBound: SIMD4(), upperBound: SIMD4(repeating: 1)) * 255 + 0.5); (at[isTurned ? 2 : 0], at[1], at[isTurned ? 0 : 2], at[3]) = (UInt8(v.x), UInt8(v.y), UInt8(v.z), UInt8(v.w)) }
            let all = to.room.assumingMemoryBound(to: UInt8.self)
            if let first { let v = SIMD4(coded(first.x), coded(first.y), coded(first.z), first.w); for r in 0..<to.height { for k in 0..<to.width { put(all + r * to.bytesPerRow + 4 * k, v) } } }
            px.withUnsafeBytes { p in
                for r in max(0, -y)..<max(max(0, -y), min(h, to.height - y)) { for k in max(0, -x)..<max(max(0, -x), min(w, to.width - x)) {
                    let i = 4 * (r * w + k), at = all + (r + y) * to.bytesPerRow + 4 * (k + x), clear = 1 - Float(p[i + 3]) / 255
                    guard clear < 1 else { continue }
                    let under = SIMD4(Float(at[isTurned ? 2 : 0]), Float(at[1]), Float(at[isTurned ? 0 : 2]), Float(at[3])) / 255
                    put(at, SIMD4(Float(p[i]), Float(p[i + 1]), Float(p[i + 2]), Float(p[i + 3])) / 255 + under * clear)
                } }
            }
        }
    }
    open func snapshot(atTime t: CFTimeInterval, with size: CGSize, antialiasingMode: SCNAntialiasingMode) -> UIImage {
        stage.size = size
        stage.step(t)
        let (w, h) = (Int(size.width), Int(size.height)), px = stage.picture(w, h, ground: nil, samples: antialiasingMode.count)
        return UIImage(cgImage: CGImage(width: w, height: h, space: CGColorSpace(name: CGColorSpace.sRGB)!) { px })
    }
}

/// Several passes of shaders over a scene
open class SCNTechnique: NSObject, NSCopying {
    public let dictionaryRepresentation: [String: Any]
    public init?(dictionary: [String: Any]) { dictionaryRepresentation = dictionary }
    public init?(bySequencingTechniques all: [SCNTechnique]) { unready("an SCNTechnique") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
public protocol SCNTechniqueSupport: NSObjectProtocol { var technique: SCNTechnique? { get set } }
extension SCNView: SCNTechniqueSupport { open var technique: SCNTechnique? { get { nil } set { if newValue != nil { unready("an SCNTechnique") } } } }
