import SceneKit
@_spi(Modules) import UIKit

// A scene goes onto the glass as one of SceneKit's: a node for each entity, which are changed when something of the scene has changed.

@_spi(Modules) @MainActor public final class Painter {
    public let scene: Scene
    let room = SCNScene()
    private final class Shown { let node = SCNNode(); var mark = -1, lamp: SCNNode?, seen = 0, mesh: SCNGeometry? }
    private var all: [ObjectIdentifier: Shown] = [:], round = 0
    init(_ s: Scene) { scene = s }

    private func shown(_ e: Entity, _ round: Int) -> SCNNode {
        let k = ObjectIdentifier(e), s = all[k] ?? Shown()
        all[k] = s
        s.seen = round
        s.node.simdTransform = e.part(BillboardComponent.self).map { turned(e, $0) } ?? e.transform.matrix
        let isThere = e.home == nil || e.isActive
        s.node.isHidden = !e.isEnabled || !isThere
        s.node.opacity = CGFloat(e.part(OpacityComponent.self)?.opacity ?? 1)
        let mesh = e.part(ModelComponent.self)?.mesh.shape
        if s.mark != e.mark || s.mesh !== mesh { (s.mark, s.mesh) = (e.mark, mesh); dress(e, s) }
        let want = e.kids.map { shown($0, round) } + (s.lamp.map { [$0] } ?? [])
        if s.node.childNodes != want { for n in s.node.childNodes where !want.contains(n) { n.removeFromParentNode() }; for (i, n) in want.enumerated() where i >= s.node.childNodes.count || s.node.childNodes[i] !== n { n.removeFromParentNode(); s.node.insertChildNode(n, at: min(i, s.node.childNodes.count)) } }
        return s.node
    }
    /// What an entity's parts make of its node
    private func dress(_ e: Entity, _ s: Shown) {
        s.node.geometry = nil
        s.node.castsShadow = e.part(DynamicLightShadowComponent.self)?.castsShadow ?? true
        s.node.renderingOrder = Int(e.part(ModelSortGroupComponent.self)?.order ?? 0)
        if let m = e.part(ModelComponent.self), !m.materials.isEmpty || m.mesh.expectedMaterialCount > 0 {
            let g = m.mesh.shape.copy() as! SCNGeometry
            g.materials = m.materials.isEmpty ? [Self.none] : m.materials.map(Self.made)
            s.node.geometry = g
        }
        if e.part(PortalComponent.self) != nil { unready("a portal of RealityKit") }
        s.node.light = nil
        s.lamp = nil
        let l = SCNLight()
        if let p = e.part(PointLightComponent.self) { (l.type, l.color, l.intensity) = (.omni, p.color, CGFloat(p.intensity / 26963.76) * 1000); l.attenuationEndDistance = CGFloat(p.attenuationRadius); l.attenuationFalloffExponent = CGFloat(p.attenuationFalloffExponent) }
        else if let d = e.part(DirectionalLightComponent.self) { (l.type, l.color, l.intensity) = (.directional, d.color, CGFloat(d.intensity / 2145.7078) * 1000); l.castsShadow = e.part(DirectionalLightComponent.Shadow.self) != nil }
        else if let d = e.part(SpotLightComponent.self) { (l.type, l.color, l.intensity, l.spotInnerAngle, l.spotOuterAngle) = (.spot, d.color, CGFloat(d.intensity / 6740.94) * 1000, CGFloat(d.innerAngleInDegrees) * 2, CGFloat(d.outerAngleInDegrees) * 2); l.attenuationEndDistance = CGFloat(d.attenuationRadius); l.castsShadow = e.part(SpotLightComponent.Shadow.self) != nil }
        else { return }
        s.node.light = l
    }
    /// What a material that is missing looks like
    private static let none: SCNMaterial = { let m = SCNMaterial(); (m.lightingModel, m.diffuse.contents) = (.constant, UIColor.magenta); return m }()
    private static func put(_ p: SCNMaterialProperty, _ t: MaterialParameterTypes.Texture?, _ k: Float = 1) { guard let t else { return }; p.contents = t.resource.image; p.intensity = CGFloat(k); t.sampler.access { d in
        func wrap(_ m: MTLSamplerAddressMode) -> SCNWrapMode { switch m { case .repeat: .repeat; case .mirrorRepeat, .mirrorClampToEdge: .mirror; case .clampToZero, .clampToBorderColor: .clampToBorder; default: .clamp } }
        (p.wrapS, p.wrapT, p.minificationFilter, p.magnificationFilter) = (wrap(d.sAddressMode), wrap(d.tAddressMode), d.minFilter == .nearest ? .nearest : .linear, d.magFilter == .nearest ? .nearest : .linear)
        p.mipFilter = d.mipFilter == .notMipmapped ? .none : d.mipFilter == .nearest ? .nearest : .linear
    } }
    private static func share(_ p: SCNMaterialProperty, _ v: _Share) { p.contents = NSNumber(value: v.scale); put(p, v.texture, v.scale) }
    private static func share(_ p: SCNMaterialProperty, _ v: MaterialScalarParameter) { switch v { case .float(let f): p.contents = NSNumber(value: f); case .texture(let t): put(p, MaterialParameterTypes.Texture(t)) } }
    private static func dye(_ m: SCNMaterial, _ c: _Dye) { m.diffuse.contents = c.tint; if let t = c.texture { put(m.diffuse, t); m.multiply.contents = c.tint } }
    private static func clear(_ m: SCNMaterial, _ b: PhysicallyBasedMaterial.Blending) { if case .transparent(let o) = b { m.transparency = CGFloat(o.scale); if o.texture != nil { put(m.transparent, o.texture) }; m.blendMode = .alpha } }
    private static func sides(_ m: SCNMaterial, _ c: MaterialParameterTypes.FaceCulling, _ f: MaterialParameterTypes.TriangleFillMode) { m.isDoubleSided = c == .none; m.cullMode = c == .front ? .front : .back; m.fillMode = f == .lines ? .lines : .fill }
    private static func made(_ m: any Material) -> SCNMaterial {
        let s = SCNMaterial()
        s.lightingModel = .physicallyBased
        switch m {
        case let m as SimpleMaterial: dye(s, m.color); share(s.roughness, m.roughness); share(s.metalness, m.metallic); sides(s, m.faceCulling, m.triangleFillMode); (s.writesToDepthBuffer, s.readsFromDepthBuffer) = (m.writesDepth, m.readsDepth)
        case let m as UnlitMaterial: s.lightingModel = .constant; dye(s, m.color); clear(s, m.blending); sides(s, m.faceCulling, m.triangleFillMode); (s.writesToDepthBuffer, s.readsFromDepthBuffer) = (m.writesDepth, m.readsDepth)
            if m.opacityThreshold != nil { unready("an opacityThreshold of a material") }
        case let m as PhysicallyBasedMaterial:
            dye(s, m.baseColor); share(s.roughness, m.roughness); share(s.metalness, m.metallic); share(s.clearCoat, m.clearcoat); share(s.clearCoatRoughness, m.clearcoatRoughness)
            put(s.normal, m.normal.texture); put(s.clearCoatNormal, m.clearcoatNormal.texture); put(s.ambientOcclusion, m.ambientOcclusion.texture)
            s.emission.contents = m.emissiveColor.color; put(s.emission, m.emissiveColor.texture); s.emission.intensity = CGFloat(m.emissiveIntensity)
            clear(s, m.blending); sides(s, m.faceCulling, m.triangleFillMode); (s.writesToDepthBuffer, s.readsFromDepthBuffer) = (m.writesDepth, m.readsDepth)
            if m.opacityThreshold != nil { unready("an opacityThreshold of a material") }
        case is OcclusionMaterial: (s.lightingModel, s.colorBufferWriteMask) = (.constant, [])
        case let m as any Showing: (s.lightingModel, s.diffuse.contents) = (.constant, m.shown)
        default: unready("a \(type(of: m)) of RealityKit")
        }
        return s
    }

    /// Brings SceneKit's scene to what is there now.
    public func bring() {
        scene.isStale = false
        round += 1
        let want = scene.tops.map { shown($0, round) }
        for n in room.rootNode.childNodes where n !== eye && !want.contains(n) { n.removeFromParentNode() }
        for n in want where n.parent == nil { room.rootNode.addChildNode(n) }
        all = all.filter { $0.value.seen == round }
        look()
        if let l = light { room.lightingEnvironment.contents = l } else if room.lightingEnvironment.contents == nil { room.lightingEnvironment.contents = Self.studio }
    }
    /// The picture of a room that an app gave for its light
    private var light: CGImage? {
        var out: CGImage?, lit = 0, all = 0
        scene.visit {
            guard $0.part(ModelComponent.self) != nil else { return }
            all += 1
            if let l = $0.part(ImageBasedLightReceiverComponent.self)?.imageBasedLight.part(ImageBasedLightComponent.self), case .single(let r) = l.source { lit += 1; if let out, let i = r.image, out !== i { unready("light of several rooms in one scene of RealityKit") }; out = r.image }
        }
        if lit > 0, lit < all { unready("light of a room on some entities and not on others (ImageBasedLightReceiverComponent)") }
        return out ?? given
    }
    var given: CGImage?
    /// A plain room, brighter above: ours, not Apple's
    private static let studio: CGImage = UIGraphicsImageRenderer(size: CGSize(width: 32, height: 16)).image { c in
        for y in 0..<16 { UIColor(white: 0.95 - 0.045 * CGFloat(y), alpha: 1).setFill(); c.fill(CGRect(x: 0, y: y, width: 32, height: 1)) }
    }.cgImage!

    // MARK: Who looks

    let eye: SCNNode = { let n = SCNNode(); n.camera = SCNCamera(); return n }()
    /// Where it is seen from if nobody in the scene looks
    public var stand = Transform(translation: SIMD3(0, 0, 2))
    /// An entity that looks, and through which lens
    weak var chosen: Entity?
    public var camera: Entity? { if let chosen { return chosen }; var out: Entity?; scene.visit { if out == nil, $0.isActive, $0.components.has(PerspectiveCameraComponent.self) || $0.components.has(OrthographicCameraComponent.self) { out = $0 } }; return out }
    /// One that turns to who looks: about all axes, or only about its own one
    private func turned(_ e: Entity, _ b: BillboardComponent) -> simd_float4x4 {
        let from = camera.map { $0.position(relativeTo: nil) } ?? stand.translation, own = e.transform, above = e.parent?.orientation(relativeTo: nil) ?? simd_quatf(angle: 0, axis: [0, 1, 0])
        var to = above.inverse.act(from - e.position(relativeTo: nil)), up = b.upDirection
        if case .constrained(let a) = b.rotationAxis { up = simd_normalize(a); to -= up * simd_dot(to, up) }
        guard length(to) > 1e-5 else { return own.matrix }
        func frame(_ z: SIMD3<Float>, _ y: SIMD3<Float>) -> simd_quatf? { let x = simd_cross(y, z); guard length(x) > 1e-5 else { return nil }; let u = simd_normalize(x); return simd_quatf(simd_float3x3(u, simd_cross(z, u), z)) }
        guard let a = frame(simd_normalize(b.forwardDirection), up), let z = frame(simd_normalize(to), up) else { return own.matrix }
        var t = own
        t.rotation = simd_slerp(own.rotation, z * a.inverse, b.blendFactor)
        return t.matrix
    }
    private func look() {
        if eye.parent == nil { room.rootNode.addChildNode(eye) }
        let e = camera, c = eye.camera!
        eye.simdTransform = e.map { var t = Transform(matrix: $0.world); t.scale = SIMD3(1, 1, 1); return t.matrix } ?? stand.matrix
        if let o = e?.part(OrthographicCameraComponent.self) { (c.usesOrthographicProjection, c.orthographicScale, c.projectionDirection, c.zNear, c.zFar) = (true, Double(o.scale), o.scaleDirection == .vertical ? .vertical : .horizontal, Double(o.near), Double(o.far.isFinite ? o.far : 1000)); return }
        let p = e?.part(PerspectiveCameraComponent.self) ?? PerspectiveCameraComponent()
        (c.usesOrthographicProjection, c.fieldOfView, c.projectionDirection) = (false, CGFloat(p.fieldOfViewInDegrees), p.fieldOfViewOrientation == .vertical ? .vertical : .horizontal)
        (c.zNear, c.zFar) = (Double(p.near), Double(p.far.isFinite ? p.far : 1000))
    }
}
/// A material that an overlay knows more about, e.g. one that shows a film
@_spi(Modules) public protocol Showing: Material { var shown: Any { get } }

/// Shows a scene, and lets it go on for as long as it is seen and something moves.
@_spi(Modules) @MainActor @preconcurrency open class SceneGlass: UIView {
    public let stage: Scene, painter: Painter
    /// SceneKit's view does the drawing.
    private let screen = SCNView(frame: .zero)
    private var beats: CADisplayLink?, last: Double?
    public init(_ s: Scene, frame: CGRect) { (stage, painter) = (s, Painter(s)); super.init(frame: frame); start() }
    public required init?(coder: NSCoder) { let s = Scene(); (stage, painter) = (s, Painter(s)); super.init(coder: coder); start() }
    private func start() {
        (screen.scene, screen.pointOfView, screen.antialiasingMode, screen.backgroundColor, screen.isUserInteractionEnabled) = (painter.room, painter.eye, .multisampling4X, .clear, false)
        addSubview(screen)
        stage.wake = { [weak self] in self?.stir() }
    }
    open override func layoutSubviews() { super.layoutSubviews(); screen.frame = bounds }
    public func picture() -> UIImage { if stage.isStale { painter.bring() }; screen.frame = bounds; return screen.snapshot() }
    open override func didMoveToWindow() { super.didMoveToWindow(); if window != nil { stir() } else { beats?.invalidate(); (beats, last) = (nil, nil) } }
    private func stir() {
        guard window != nil, beats == nil else { return }
        let l = CADisplayLink(target: self, selector: #selector(beat))
        l.add(to: .main, forMode: .common)
        beats = l
    }
    @objc private func beat() {
        guard let beats, window != nil else { return }
        let now = beats.timestamp
        stage.step(last.map { now - $0 } ?? Scene.beat)
        last = now
        if stage.isStale { painter.bring() }
        if !stage.moves { beats.invalidate(); (self.beats, last) = (nil, nil) }
    }

    // MARK: From the glass into the scene

    /// Where a ray begins that goes through a place on the glass, and its direction
    public func way(through p: CGPoint) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? {
        guard bounds.width > 0, bounds.height > 0 else { return nil }
        screen.frame = bounds
        if stage.isStale { painter.bring() }
        let a = screen.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), 0)), b = screen.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), 0.5))
        let from = SIMD3(Float(a.x), Float(a.y), Float(a.z)), d = SIMD3(Float(b.x), Float(b.y), Float(b.z)) - from
        return length(d) > 0 ? (from, simd_normalize(d)) : nil
    }
    public func place(of p: SIMD3<Float>) -> CGPoint? { if stage.isStale { painter.bring() }; let q = screen.projectPoint(SCNVector3(p.x, p.y, p.z)); return q.z <= 1 ? CGPoint(x: CGFloat(q.x), y: CGFloat(q.y)) : nil }
    public func hits(_ p: CGPoint, _ q: CollisionCastQueryType = .all, _ m: CollisionGroup = .all) -> [CollisionCastHit] { way(through: p).map { stage.raycast(origin: $0.origin, direction: $0.direction, length: 1000, query: q, mask: m) } ?? [] }
}
