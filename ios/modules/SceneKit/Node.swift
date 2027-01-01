import CoreImage
import UIKit

// Nodes: places in a tree, each with a place, a turn and a size of its own in the space of the one above it.

@objc public enum SCNMovabilityHint: Int, Sendable { case fixed, movable }
@objc public enum SCNNodeFocusBehavior: Int, Sendable { case none, occluding, focusable }

open class SCNNode: _Movable, NSCopying, NSSecureCoding, SCNBoundingVolume {
    /// A turn as it was said, so that it is read as it was written.
    enum Said { case quat(simd_quatf), axis(V4), angles(V3) }
    private var place = V3(), size = V3(1, 1, 1), said = Said.quat(Turn.none), hinge = matrix_identity_float4x4, slanted: M4?
    /// The transform of its own, without the pivot, once it was asked for.
    private var known: M4?
    private var kids: [SCNNode] = []
    private weak var above: SCNNode?
    weak var scene: SCNScene?
    var doing: [Doing] = []
    /// Of which node this one shows what is seen.
    private var original: SCNNode?

    public override init() { super.init() }
    public init(geometry: SCNGeometry?) { self.geometry = geometry; super.init() }
    public required init?(coder: NSCoder) { super.init(); read(coder) }
    open func encode(with coder: NSCoder) { write(coder) }
    open class var supportsSecureCoding: Bool { true }

    open var name: String?
    @Seen open var light: SCNLight?; @Seen open var camera: SCNCamera?; @Seen open var geometry: SCNGeometry?; @Seen open var skinner: SCNSkinner?; @Seen open var morpher: SCNMorpher?
    open var isHidden = false { didSet { changed("hidden", oldValue) } }
    open var opacity: CGFloat = 1 { didSet { changed("opacity", oldValue) } }
    @Seen open var renderingOrder = 0; @Seen open var castsShadow = true; @Seen open var categoryBitMask = 1; @Seen open var movabilityHint = SCNMovabilityHint.fixed
    @Seen open var focusBehavior = SCNNodeFocusBehavior.none
    open var isPaused = false { didSet { Clock.ask() } }
    @Seen open var physicsBody: SCNPhysicsBody?; @Seen open var physicsField: SCNPhysicsField?; @Seen open var constraints: [SCNConstraint]?; @Seen open var filters: [CIFilter]?
    open weak var rendererDelegate: (any SCNNodeRendererDelegate)?

    // MARK: Place, turn and size

    private func moved(_ name: String, _ old: @autoclosure () -> Any) { (known, slanted) = (nil, nil); changed(name, old()) }
    private func own() -> M4 { if let m = slanted ?? known { return m }; let m = Mat.made(place, simdOrientation, size); known = m; return m }
    open var simdPosition: SIMD3<Float> { get { place } set { let was = place; place = newValue; moved("position", SCNVector3(was)) } }
    open var simdScale: SIMD3<Float> { get { size } set { let was = size; size = newValue; moved("scale", SCNVector3(was)) } }
    open var simdOrientation: simd_quatf {
        get { switch said { case .quat(let q): q; case .axis(let v): Turn.quaternion(axis: v); case .angles(let v): Turn.quaternion(angles: v) } }
        set { let was = simdOrientation; said = .quat(newValue); moved("turn", Turned(was)) }
    }
    open var simdRotation: SIMD4<Float> {
        get { if case .axis(let v) = said { return v }; return Turn.axis(simdOrientation) }
        set { let was = simdOrientation; said = .axis(newValue); moved("turn", Turned(was)) }
    }
    open var simdEulerAngles: SIMD3<Float> {
        get { if case .angles(let v) = said { return v }; return Turn.angles(simdOrientation) }
        set { let was = simdEulerAngles; said = .angles(newValue); moved("eulerAngles", SCNVector3(was)) }
    }
    open var simdTransform: simd_float4x4 {
        get { own() }
        set {
            let was = own()
            let q: simd_quatf
            (place, q, size) = Mat.parts(newValue)
            said = .quat(q)
            moved("transform", SCNMatrix4(was))
            slanted = newValue
        }
    }
    open var simdPivot: simd_float4x4 { get { hinge } set { let was = hinge; hinge = newValue; changed("pivot", SCNMatrix4(was)) } }
    open var position: SCNVector3 { get { SCNVector3(simdPosition) } set { simdPosition = V3(newValue) } }
    open var scale: SCNVector3 { get { SCNVector3(simdScale) } set { simdScale = V3(newValue) } }
    open var orientation: SCNQuaternion { get { SCNQuaternion(simdOrientation.vector) } set { simdOrientation = simd_quatf(vector: V4(newValue)) } }
    open var rotation: SCNVector4 { get { SCNVector4(simdRotation) } set { simdRotation = V4(newValue) } }
    open var eulerAngles: SCNVector3 { get { SCNVector3(simdEulerAngles) } set { simdEulerAngles = V3(newValue) } }
    open var transform: SCNMatrix4 { get { SCNMatrix4(simdTransform) } set { simdTransform = M4(newValue) } }
    open var pivot: SCNMatrix4 { get { SCNMatrix4(hinge) } set { simdPivot = M4(newValue) } }

    /// From its own space to that of the one above it.
    final var local: M4 { hinge == matrix_identity_float4x4 ? own() : Mat.then(Mat.back(hinge), own()) }
    open var simdWorldTransform: simd_float4x4 { get { parent.map { Mat.then(local, $0.simdWorldTransform) } ?? local } set { simdTransform = parent.map { Mat.then(newValue, Mat.back($0.simdWorldTransform)) } ?? newValue } }
    open var worldTransform: SCNMatrix4 { SCNMatrix4(simdWorldTransform) }
    open func setWorldTransform(_ m: SCNMatrix4) { simdWorldTransform = M4(m) }
    open var simdWorldPosition: SIMD3<Float> { get { simdWorldTransform.columns.3.xyz } set { simdPosition = parent.map { Mat.point(Mat.back($0.simdWorldTransform), newValue) } ?? newValue } }
    open var worldPosition: SCNVector3 { get { SCNVector3(simdWorldPosition) } set { simdWorldPosition = V3(newValue) } }
    private func worldTurn() -> simd_quatf { parent.map { $0.worldTurn() * simdOrientation } ?? simdOrientation }
    open var simdWorldOrientation: simd_quatf { get { worldTurn() } set { simdOrientation = parent.map { Mat.parts(Mat.then(M4(newValue), Mat.back($0.simdWorldTransform))).1 } ?? newValue } }
    open var worldOrientation: SCNQuaternion { get { SCNQuaternion(simdWorldOrientation.vector) } set { simdWorldOrientation = simd_quatf(vector: V4(newValue)) } }

    open class var simdLocalUp: SIMD3<Float> { V3(0, 1, 0) }
    open class var simdLocalRight: SIMD3<Float> { V3(1, 0, 0) }
    open class var simdLocalFront: SIMD3<Float> { V3(0, 0, -1) }
    open class var localUp: SCNVector3 { SCNVector3(simdLocalUp) }
    open class var localRight: SCNVector3 { SCNVector3(simdLocalRight) }
    open class var localFront: SCNVector3 { SCNVector3(simdLocalFront) }
    open var simdWorldUp: SIMD3<Float> { simdConvertVector(V3(0, 1, 0), to: nil) }
    open var simdWorldRight: SIMD3<Float> { simdConvertVector(V3(1, 0, 0), to: nil) }
    open var simdWorldFront: SIMD3<Float> { simdConvertVector(V3(0, 0, -1), to: nil) }
    open var worldUp: SCNVector3 { SCNVector3(simdWorldUp) }
    open var worldRight: SCNVector3 { SCNVector3(simdWorldRight) }
    open var worldFront: SCNVector3 { SCNVector3(simdWorldFront) }

    open func look(at p: SCNVector3) { simdLook(at: V3(p)) }
    open func look(at p: SCNVector3, up: SCNVector3, localFront f: SCNVector3) { simdLook(at: V3(p), up: V3(up), localFront: V3(f)) }
    open func simdLook(at p: SIMD3<Float>) { simdLook(at: p, up: simdWorldUp, localFront: Self.simdLocalFront) }
    open func simdLook(at p: SIMD3<Float>, up: SIMD3<Float>, localFront f: SIMD3<Float>) { if let q = Turn.looking(p - simdWorldPosition, up: up, front: f) { simdWorldOrientation = q } }
    open func localTranslate(by v: SCNVector3) { simdLocalTranslate(by: V3(v)) }
    open func simdLocalTranslate(by v: SIMD3<Float>) { simdPosition = Mat.point(own(), v) }
    open func localRotate(by q: SCNQuaternion) { simdLocalRotate(by: simd_quatf(vector: V4(q))) }
    open func simdLocalRotate(by q: simd_quatf) { simdOrientation = simdOrientation * q }
    open func rotate(by q: SCNQuaternion, aroundTarget p: SCNVector3) { simdRotate(by: simd_quatf(vector: V4(q)), aroundTarget: V3(p)) }
    open func simdRotate(by q: simd_quatf, aroundTarget p: SIMD3<Float>) { simdWorldTransform = Mat.then(Mat.then(Mat.then(simdWorldTransform, Mat.moved(-p)), M4(q)), Mat.moved(p)) }

    private func toward(_ n: SCNNode?, _ isBack: Bool) -> M4 {
        let a = simdWorldTransform, b = n?.simdWorldTransform ?? matrix_identity_float4x4
        return isBack ? Mat.then(b, Mat.back(a)) : Mat.then(a, Mat.back(b))
    }
    open func simdConvertPosition(_ p: SIMD3<Float>, to n: SCNNode?) -> SIMD3<Float> { Mat.point(toward(n, false), p) }
    open func simdConvertPosition(_ p: SIMD3<Float>, from n: SCNNode?) -> SIMD3<Float> { Mat.point(toward(n, true), p) }
    open func simdConvertVector(_ v: SIMD3<Float>, to n: SCNNode?) -> SIMD3<Float> { Mat.way(toward(n, false), v) }
    open func simdConvertVector(_ v: SIMD3<Float>, from n: SCNNode?) -> SIMD3<Float> { Mat.way(toward(n, true), v) }
    open func simdConvertTransform(_ m: simd_float4x4, to n: SCNNode?) -> simd_float4x4 { Mat.then(m, toward(n, false)) }
    open func simdConvertTransform(_ m: simd_float4x4, from n: SCNNode?) -> simd_float4x4 { Mat.then(m, toward(n, true)) }
    open func convertPosition(_ p: SCNVector3, to n: SCNNode?) -> SCNVector3 { SCNVector3(simdConvertPosition(V3(p), to: n)) }
    open func convertPosition(_ p: SCNVector3, from n: SCNNode?) -> SCNVector3 { SCNVector3(simdConvertPosition(V3(p), from: n)) }
    open func convertVector(_ v: SCNVector3, to n: SCNNode?) -> SCNVector3 { SCNVector3(simdConvertVector(V3(v), to: n)) }
    open func convertVector(_ v: SCNVector3, from n: SCNNode?) -> SCNVector3 { SCNVector3(simdConvertVector(V3(v), from: n)) }
    open func convertTransform(_ m: SCNMatrix4, to n: SCNNode?) -> SCNMatrix4 { SCNMatrix4(simdConvertTransform(M4(m), to: n)) }
    open func convertTransform(_ m: SCNMatrix4, from n: SCNNode?) -> SCNMatrix4 { SCNMatrix4(simdConvertTransform(M4(m), from: n)) }

    // MARK: The tree

    open var parent: SCNNode? { if let original { return original.parent?.presentation }; return above }
    open var childNodes: [SCNNode] { if let original { return original.childNodes.map(\.presentation) }; return kids }
    open func addChildNode(_ n: SCNNode) { insertChildNode(n, at: n.above === self ? kids.count - 1 : kids.count) }
    open func insertChildNode(_ n: SCNNode, at i: Int) {
        var up: SCNNode? = self
        while let u = up { if u === n { fatalError("Can't add a node to one that is in it") }; up = u.above }
        n.above?.kids.removeAll { $0 === n }
        kids.insert(n, at: i)
        n.above = self
        Clock.ask()
    }
    open func removeFromParentNode() { guard let above else { return }; above.kids.removeAll { $0 === self }; self.above = nil; Clock.ask() }
    open func replaceChildNode(_ n: SCNNode, with other: SCNNode) { guard let i = kids.firstIndex(where: { $0 === n }) else { return }; n.removeFromParentNode(); insertChildNode(other, at: min(i, kids.count)) }
    open func childNode(withName name: String, recursively deep: Bool) -> SCNNode? {
        for k in childNodes where k.name == name { return k }
        if deep { for k in childNodes { if let n = k.childNode(withName: name, recursively: true) { return n } } }
        return nil
    }
    open func childNodes(passingTest p: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Bool) -> [SCNNode] { var out: [SCNNode] = []; enumerateChildNodes { n, stop in if p(n, stop) { out.append(n) } }; return out }
    open func enumerateChildNodes(_ body: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for k in childNodes { k.each(body, &stop); if stop.boolValue { return } } }
    open func enumerateHierarchy(_ body: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); each(body, &stop) }
    private func each(_ body: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Void, _ stop: inout ObjCBool) { body(self, &stop); for k in childNodes { if stop.boolValue { return }; k.each(body, &stop) } }

    // MARK: Copies

    private func fill(_ n: SCNNode) {
        (n.place, n.size, n.said, n.hinge, n.slanted, n.known) = (place, size, said, hinge, slanted, known)
        (n.name, n.light, n.camera, n.geometry, n.skinner, n.morpher) = (name, light, camera, geometry, skinner, morpher)
        (n.isHidden, n.opacity, n.renderingOrder, n.castsShadow, n.categoryBitMask, n.movabilityHint, n.isPaused) = (isHidden, opacity, renderingOrder, castsShadow, categoryBitMask, movabilityHint, isPaused)
        (n.constraints, n.filters, n.rendererDelegate, n.physicsField) = (constraints, filters, rendererDelegate, physicsField)
    }
    open func copy(with zone: NSZone? = nil) -> Any {
        let n = (type(of: self) as NSObject.Type).init() as! SCNNode
        fill(n)
        n.physicsBody = physicsBody?.copy() as? SCNPhysicsBody
        n.take(movesOf: self)
        return n
    }
    /// The node and all that is in it; surfaces and materials are shared.
    open func clone() -> Self { let n = copy() as! SCNNode; for k in kids { n.addChildNode(k.clone()) }; return n as! Self }
    /// All surfaces in it as one, in the place of this node.
    open func flattenedClone() -> Self {
        let n = copy() as! SCNNode
        n.geometry = Flat(self).geometry
        return n as! Self
    }
    /// What is seen of it now, if something in it moves.
    open var presentation: SCNNode {
        if original != nil { return self }
        let n = SCNNode()
        var back: [() -> Void] = []
        enact(Clock.now, &back)
        fill(n)
        for b in back.reversed() { b() }
        n.original = self
        return n
    }
    /// The matrices that it has on the screen.
    final var shownLocal: M4 { bent ?? (isMoving ? presentation.local : local) }
    final var shownWorld: M4 { above.map { Mat.then(shownLocal, $0.shownWorld) } ?? shownLocal }
    /// What its constraints made of its transform for the last picture.
    var bent: M4?

    // MARK: Values by name

    override func look(_ k: String) -> Any? {
        switch k {
        case "position": position
        case "position.x", "translation.x": place.x
        case "position.y", "translation.y": place.y
        case "position.z", "translation.z": place.z
        case "scale": scale
        case "scale.x": size.x
        case "scale.y": size.y
        case "scale.z": size.z
        case "eulerAngles": eulerAngles
        case "eulerAngles.x": simdEulerAngles.x
        case "eulerAngles.y": simdEulerAngles.y
        case "eulerAngles.z": simdEulerAngles.z
        case "rotation": rotation
        case "rotation.w": simdRotation.w
        case "orientation": orientation
        case "turn": Turned(simdOrientation)
        case "transform": transform
        case "pivot": pivot
        case "opacity": opacity
        case "hidden", "isHidden": isHidden ? 1.0 : 0
        default: nil
        }
    }
    override func show(_ v: Any, _ k: String) {
        let v = unpacked(v), n = number(v).map { Float($0) }
        switch (k, v) {
        case ("position", let v as SCNVector3): position = v
        case ("scale", let v as SCNVector3): scale = v
        case ("eulerAngles", let v as SCNVector3): eulerAngles = v
        case ("rotation", let v as SCNVector4): rotation = v
        case ("orientation", let v as SCNVector4): orientation = v
        case ("turn", let v as Turned): simdOrientation = v.q
        case ("transform", let v as SCNMatrix4): transform = v
        case ("transform", let v as M4): simdTransform = v
        case ("pivot", let v as SCNMatrix4): pivot = v
        default:
            guard let n else { return }
            switch k {
            case "position.x", "translation.x": simdPosition.x = n
            case "position.y", "translation.y": simdPosition.y = n
            case "position.z", "translation.z": simdPosition.z = n
            case "scale.x": simdScale.x = n
            case "scale.y": simdScale.y = n
            case "scale.z": simdScale.z = n
            case "scale": simdScale = V3(repeating: n)
            case "eulerAngles.x": simdEulerAngles.x = n
            case "eulerAngles.y": simdEulerAngles.y = n
            case "eulerAngles.z": simdEulerAngles.z = n
            case "rotation.w": simdRotation.w = n
            case "opacity": opacity = CGFloat(n)
            case "hidden", "isHidden": isHidden = n >= 0.5
            default: break
            }
        }
    }
    override func way(_ path: String) -> (_Movable, String)? {
        if path.hasPrefix("/") {
            // "/name.position": a node in this one, by its name.
            let rest = path.dropFirst(), dot = rest.firstIndex(of: ".") ?? rest.endIndex, name = String(rest[..<dot])
            guard dot != rest.endIndex, let n = name == self.name ? self : childNode(withName: name, recursively: true) else { return nil }
            return n.way(String(rest[rest.index(after: dot)...]))
        }
        let path = path.hasPrefix("transform.") ? path.replacingOccurrences(of: "transform.", with: "").replacingOccurrences(of: "rotation.", with: "eulerAngles.") : path
        for (name, o) in [("geometry.", geometry), ("light.", light), ("camera.", camera), ("morpher.", morpher)] as [(String, _Movable?)] where path.hasPrefix(name) { return o?.way(String(path.dropFirst(name.count))) }
        return super.way(path)
    }

    // MARK: What it takes of the room

    open var boundingBox: (min: SCNVector3, max: SCNVector3) {
        get { let b = box ?? extent() ?? (V3(), V3()); return (SCNVector3(b.0), SCNVector3(b.1)) }
        set { box = (V3(newValue.min), V3(newValue.max)) }
    }
    private var box: (V3, V3)?
    /// That of its surface and of all nodes in it, in its own space.
    private func extent() -> (V3, V3)? {
        var out: (V3, V3)?
        func add(_ b: (V3, V3)?) { guard let b else { return }; out = out.map { (pointwiseMin($0.0, b.0), pointwiseMax($0.1, b.1)) } ?? b }
        add(geometry?.bounds)
        for k in childNodes { add(k.extent().map { Mat.box($0, k.local) }) }
        return out
    }
    open var boundingSphere: (center: SCNVector3, radius: Float) { let b = ball() ?? (V3(), 0); return (SCNVector3(b.0), b.1) }
    /// The ball around that of its surface and those of all nodes in it.
    private func ball() -> (V3, Float)? {
        if let b = box { return ((b.0 + b.1) / 2, simd_length(b.1 - b.0) / 2) }
        var out = geometry?.ball
        for k in childNodes {
            guard let b = k.ball() else { continue }
            let s = simd_abs(k.size), c = Mat.point(k.local, b.0), r = b.1 * max(s.x, s.y, s.z)
            guard let o = out else { out = (c, r); continue }
            let d = simd_distance(o.0, c)
            if d + r <= o.1 { continue }
            if d + o.1 <= r { out = (c, r); continue }
            let all = (d + r + o.1) / 2
            out = (o.0 + (c - o.0) * ((all - o.1) / d), all)
        }
        return out
    }
    open func hitTestWithSegment(from a: SCNVector3, to b: SCNVector3, options: [String: Any]? = nil) -> [SCNHitTestResult] {
        let m = shownWorld
        var o: [SCNHitTestOption: Any] = [:]
        for (k, v) in options ?? [:] { o[SCNHitTestOption(rawValue: k)] = v }
        return Aim(o).hits(self, Mat.point(m, V3(a)), Mat.point(m, V3(b)))
    }

    // MARK: Particles and sounds

    open private(set) var particleSystems: [SCNParticleSystem]? { didSet { Clock.ask() } }
    open func addParticleSystem(_ p: SCNParticleSystem) { particleSystems = (particleSystems ?? []) + [p] }
    open func removeParticleSystem(_ p: SCNParticleSystem) { particleSystems?.removeAll { $0 === p }; if particleSystems?.isEmpty == true { particleSystems = nil } }
    open func removeAllParticleSystems() { particleSystems = nil }
    open private(set) var audioPlayers: [SCNAudioPlayer] = []
    open func addAudioPlayer(_ p: SCNAudioPlayer) { unready("a sound of a scene") }
    open func removeAudioPlayer(_ p: SCNAudioPlayer) { audioPlayers.removeAll { $0 === p } }
    open func removeAllAudioPlayers() { audioPlayers = [] }

    open override func value(forUndefinedKey key: String) -> Any? { given[key] }
    open override func setValue(_ v: Any?, forUndefinedKey key: String) { given[key] = v }
    private var given: [String: Any] = [:]
    open override var description: String {
        func all(_ v: V3) -> String { "(" + [v.x, v.y, v.z].map { String(format: "%f", $0) }.joined(separator: " ") + ")" }
        let n = childNodes.count, has: [String?] = [geometry.map { "geometry=\($0)" }, light.map { "light=\($0)" }, camera.map { "camera=\($0)" }, n == 0 ? "no child" : n == 1 ? "1 child" : "\(n) children"]
        return "<\(type(of: self)): \(at(self))\(called(name))\(place == V3() ? "" : " pos\(all(place))") | " + has.compactMap { $0 }.joined(separator: " | ") + ">"
    }
}
extension Mat {
    /// The box around a box that went through a matrix.
    static func box(_ b: (V3, V3), _ m: M4) -> (V3, V3) {
        let c = (b.0 + b.1) / 2, h = (b.1 - b.0) / 2, p = point(m, c), (x, y, z, _) = m.columns
        let r = simd_abs(x.xyz) * h.x + simd_abs(y.xyz) * h.y + simd_abs(z.xyz) * h.z
        return (p - r, p + r)
    }
}
extension Turn {
    /// The turn that brings `front` to go along d, and the up of the world as near to `up` as that allows. An iPhone finds none
    /// for what is straight behind.
    static func looking(_ d: V3, up: V3, front: V3) -> simd_quatf? {
        let n = simd_length(d)
        guard n > 0 else { return nil }
        let z = d / n
        if simd_dot(z, simd_normalize(front)) < -0.999999 { return simd_quatf(vector: V4()) }
        func base(_ z: V3, _ up: V3) -> simd_float3x3 {
            var x = simd_cross(z, up)
            if simd_length(x) < 1e-6 { x = simd_cross(z, abs(z.x) < 0.9 ? V3(-1, 0, 0) : V3(0, 1, 0)) }
            x = simd_normalize(x)
            return simd_float3x3(x, simd_cross(x, z), z)
        }
        let to = base(z, up), from = base(simd_normalize(front), abs(front.y) > 0.9 ? V3(0, 0, 1) : V3(0, 1, 0))
        let m = (to * from.transpose).columns, q = of(m.0, m.1, m.2)
        return q.real < 0 ? simd_quatf(vector: -q.vector) : q
    }
}

/// All surfaces under a node as one.
struct Flat {
    let geometry: SCNGeometry?
    init(_ root: SCNNode) {
        var points: [V3] = [], normals: [V3] = [], maps: [Float] = [], elements: [(SCNGeometryPrimitiveType, [Int32])] = [], materials: [SCNMaterial] = []
        func go(_ n: SCNNode, _ m: M4) {
            if let g = n.geometry {
                let mesh = g.mesh, at = Int32(points.count), turn = Mat.normals(m)
                points += mesh.points.map { Mat.point(m, $0) }
                normals += mesh.normals.isEmpty ? mesh.points.map { _ in V3() } : mesh.normals.map { simd_normalize(turn * $0) }
                for i in mesh.points.indices { let p = mesh.maps.first.flatMap { $0.isEmpty ? nil : $0[i] } ?? SIMD2(); maps.append(p.x); maps.append(p.y) }
                for (i, p) in mesh.parts.enumerated() {
                    let w = g.materials.isEmpty ? SCNMaterial() : g.materials[i % g.materials.count], c = p.corners.map { $0 + at }
                    if let k = materials.firstIndex(where: { $0 === w }), elements[k].0 == p.type { elements[k].1 += c } else { materials.append(w); elements.append((p.type, c)) }
                }
            }
            for k in n.childNodes { go(k, Mat.then(k.local, m)) }
        }
        go(root, matrix_identity_float4x4)
        guard !points.isEmpty else { geometry = nil; return }
        let g = SCNGeometry(sources: [SCNGeometrySource(points, .vertex), SCNGeometrySource(normals, .normal), SCNGeometrySource(maps, .texcoord, 2)], elements: elements.map { SCNGeometryElement(indices: $0.1, primitiveType: $0.0 == .triangleStrip || $0.0 == .polygon ? .triangles : $0.0) })
        g.materials = materials
        geometry = g
    }
}
public protocol SCNNodeRendererDelegate: AnyObject { func renderNode(_ node: SCNNode, renderer: SCNRenderer, arguments: [String: Any]) }

open class SCNSkinner: NSObject { public override init() { super.init(); unready("a surface that bones move (SCNSkinner)") } }
@objc public enum SCNMorpherCalculationMode: Int, Sendable { case normalized, additive }
open class SCNMorpher: _Movable {
    @Seen open var targets: [SCNGeometry] = []; @Seen open var calculationMode = SCNMorpherCalculationMode.normalized; @Seen open var unifiesNormals = false
    open var weights: [NSNumber] = [] { didSet { Clock.ask() } }
    open func setWeight(_ w: CGFloat, forTargetAt i: Int) { while weights.count <= i { weights.append(0) }; let was = weights[i].doubleValue; weights[i] = NSNumber(value: Double(w)); changed("weights[\(i)]", was) }
    open func weight(forTargetAt i: Int) -> CGFloat { i < weights.count ? CGFloat(weights[i].doubleValue) : 0 }
    open func setWeight(_ w: CGFloat, forTargetNamed n: String) { if let i = targets.firstIndex(where: { $0.name == n }) { setWeight(w, forTargetAt: i) } }
    /// The shape that the targets bend it to now.
    func mixed(_ m: Mesh) -> Mesh {
        let on = targets.enumerated().map { ($0.element.mesh, Float(weight(forTargetAt: $0.offset))) }.filter { $0.1 != 0 }
        if on.isEmpty { return m }
        let out = Mesh(m), rest = calculationMode == .normalized ? 1 - on.reduce(0) { $0 + $1.1 } : 1
        out.points = m.points.map { $0 * rest }; out.normals = m.normals.map { $0 * rest }
        for (t, w) in on {
            for i in 0..<min(t.points.count, out.points.count) { out.points[i] += t.points[i] * w }
            for i in 0..<min(t.normals.count, out.normals.count) { out.normals[i] += t.normals[i] * w }
        }
        out.measure()
        return out
    }
    open func weight(forTargetNamed n: String) -> CGFloat { targets.firstIndex { $0.name == n }.map { weight(forTargetAt: $0) } ?? 0 }
    private func index(_ k: String) -> Int? { k.hasPrefix("weights[") ? Int(k.dropFirst(8).dropLast()) : nil }
    override func look(_ k: String) -> Any? { index(k).map { Double(weight(forTargetAt: $0)) } }
    override func show(_ v: Any, _ k: String) { if let i = index(k), let n = number(v) { setWeight(CGFloat(n), forTargetAt: i) } }
}
