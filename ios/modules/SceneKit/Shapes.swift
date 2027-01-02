import CoreText
import UIKit

// The shapes that are said by their measures: their corners are worked out when somebody looks.

/// The numbers of a shape while it is made: for each corner its place, the way it looks and its place on a picture, all in one list.
struct Weave {
    var numbers: [Float] = [], parts: [[Int32]] = []
    var count: Int { numbers.count / 8 }
    func point(_ i: Int) -> V3 { V3(numbers[8 * i], numbers[8 * i + 1], numbers[8 * i + 2]) }
    mutating func add(_ p: V3, _ n: V3, _ s: Float, _ t: Float) { numbers += [p.x, p.y, p.z, n.x, n.y, n.z, s, t] }
    /// A part of its own, which may have a material of its own.
    mutating func part() { parts.append([]) }
    mutating func face(_ a: Int, _ b: Int, _ c: Int) { parts[parts.count - 1].append(Int32(a)); parts[parts.count - 1].append(Int32(b)); parts[parts.count - 1].append(Int32(c)) }
    /// A net of corners, line after line, with two triangles in each of its meshes. Where a line has come together in one point there is only one.
    /// `turned`: the lines go to the right and not up.
    mutating func net(_ lines: Int, _ along: Int, turned: Bool = false, _ corner: (Int, Int) -> (V3, V3, SIMD2<Float>)) {
        let at = count, w = along + 1
        for i in 0...lines { for j in 0..<w { let (p, n, m) = corner(i, j); add(p, n, m.x, m.y) } }
        func put(_ a: Int, _ b: Int, _ c: Int) { let (x, y, z) = (point(a), point(b), point(c)); if x != y && y != z && z != x { face(a, b, c) } }
        for i in 0..<lines {
            for a in at + i * w..<at + i * w + along { let b = a + w; if turned { put(a, a + 1, b + 1); put(a, b + 1, b) } else { put(a, b + 1, a + 1); put(a, b, b + 1) } }
        }
    }
    /// What goes around the y axis: a line from the bottom to the top, said by how far from the axis and how high it is, which way it looks
    /// and how high it is on a picture. It starts behind and goes by the left.
    typealias Spot = (r: Float, y: Float, out: Float, up: Float, t: Float)
    mutating func around(_ n: Int, _ line: [Spot], back: Bool = false) {
        net(n, line.count - 1) { i, j in
            let (s, c) = Weave.way(i, n), p = line[j], u = Float(i) / Float(n)
            return (V3(s * p.r, p.y, c * p.r), V3(s * p.out, p.up, c * p.out), SIMD2(back ? 1 - u : u, p.t))
        }
    }
    /// A round lid that looks up or down, or a ring; the picture is laid on it from above.
    mutating func lid(_ n: Int, _ r: Float, _ inner: Float, _ y: Float, up: Bool) {
        net(n, 1) { i, j in
            let (s, c) = Weave.way(up ? i : n - i, n), k = j == 0 ? r : inner, l = r > 0 ? k / r / 2 : 0
            return (V3(s * k, y, c * k), V3(0, up ? 1 : -1, 0), SIMD2(0.5 - c * l, up ? 0.5 - s * l : 0.5 + s * l))
        }
    }
    /// Where the line i of n around the axis lies. The last one is the first one again, to the last bit.
    static func way(_ i: Int, _ n: Int) -> (Float, Float) { let a = Float(i % n) / Float(n) * 2 * .pi; return (-sin(a), -cos(a)) }
    func made(_ woven: Bool = true) -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let all = numbers.withUnsafeBytes { Data($0) }, n = count
        func source(_ s: SCNGeometrySource.Semantic, _ each: Int, _ at: Int) -> SCNGeometrySource { SCNGeometrySource(data: all, semantic: s, vectorCount: n, usesFloatComponents: true, componentsPerVector: each, bytesPerComponent: 4, dataOffset: n == 0 ? 0 : 4 * at, dataStride: n == 0 ? 4 * each : 32) }
        func element<I: FixedWidthInteger>(_ p: [I]) -> SCNGeometryElement { SCNGeometryElement(data: p.withUnsafeBytes { Data($0) }, primitiveType: .triangles, primitiveCount: p.count / 3, indicesChannelCount: 1, interleavedIndicesChannels: woven, bytesPerIndex: MemoryLayout<I>.stride) }
        return ([source(.vertex, 3, 0), source(.normal, 3, 3), source(.texcoord, 2, 6)], parts.map { p in n < 65_536 ? element(p.map { UInt16($0) }) : element(p) })
    }
}

/// A shape with measures: a change of one makes its corners anew.
open class _Measured: SCNGeometry {
    public override init() { super.init(); materials = [SCNMaterial()] }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    override func twin() -> SCNGeometry { let g = (type(of: self) as NSObject.Type).init() as! _Measured; g.measure(as: self); return g }
    func measure(as o: _Measured) {}
    final func half(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ ball: CGFloat? = nil) -> (V3, V3, Float?) { let v = V3(Float(x), Float(y), Float(z)); return (-v, v, ball.map { Float($0) }) }
}

open class SCNPlane: _Measured {
    open var width: CGFloat = 1 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }; open var cornerRadius: CGFloat = 0 { didSet { anew() } }
    open var widthSegmentCount = 1 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }; open var cornerSegmentCount = 10 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(width: CGFloat, height: CGFloat) { self.init(); (self.width, self.height) = (width, height) }
    override var told: [(String, Any?)] { [("width", width), ("height", height)] }
    override var span: (V3, V3, Float?)? { half(width / 2, height / 2, 0) }
    override func measure(as o: _Measured) { let o = o as! SCNPlane; (width, height, cornerRadius, widthSegmentCount, heightSegmentCount, cornerSegmentCount) = (o.width, o.height, o.cornerRadius, o.widthSegmentCount, o.heightSegmentCount, o.cornerSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "width": width; case "height": height; case "cornerRadius": cornerRadius; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "width": width = n; case "height": height = n; case "cornerRadius": cornerRadius = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        var w = Weave(); w.part()
        let (x, y) = (Float(width), Float(height)), r = min(Float(cornerRadius), x / 2, y / 2), n = V3(0, 0, 1)
        guard r > 0 else {
            let (a, b) = (max(1, widthSegmentCount), max(1, heightSegmentCount))
            w.net(b, a, turned: true) { j, i in let (s, t) = (Float(i) / Float(a), Float(j) / Float(b)); return (V3((s - 0.5) * x, (t - 0.5) * y, 0), n, SIMD2(s, 1 - t)) }
            return w.made(false)
        }
        w.add(V3(), n, 0.5, 0.5)
        let k = max(1, cornerSegmentCount)
        for q in 0..<4 {
            let c = SIMD2<Float>(q == 0 || q == 3 ? x / 2 - r : r - x / 2, q < 2 ? y / 2 - r : r - y / 2)
            for i in 0...k { let a = (Float(q) + Float(i) / Float(k)) * .pi / 2, p = V3(c.x + r * cos(a), c.y + r * sin(a), 0); w.add(p, n, p.x / x + 0.5, 0.5 - p.y / y) }
        }
        let many = 4 * (k + 1)
        for i in 0..<many { w.face(0, 1 + i, 1 + (i + 1) % many) }
        return w.made()
    }
}

open class SCNBox: _Measured {
    open var width: CGFloat = 1 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }; open var length: CGFloat = 1 { didSet { anew() } }
    open var chamferRadius: CGFloat = 0 { didSet { anew() } }; open var widthSegmentCount = 1 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }
    open var lengthSegmentCount = 1 { didSet { anew() } }; open var chamferSegmentCount = 5 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(width: CGFloat, height: CGFloat, length: CGFloat, chamferRadius: CGFloat) { self.init(); (self.width, self.height, self.length, self.chamferRadius) = (width, height, length, chamferRadius) }
    override var told: [(String, Any?)] { [("width", width), ("height", height), ("length", length), ("chamferRadius", chamferRadius)] }
    override var span: (V3, V3, Float?)? { half(width / 2, height / 2, length / 2) }
    override func measure(as o: _Measured) { let o = o as! SCNBox; (width, height, length, chamferRadius) = (o.width, o.height, o.length, o.chamferRadius); (widthSegmentCount, heightSegmentCount, lengthSegmentCount, chamferSegmentCount) = (o.widthSegmentCount, o.heightSegmentCount, o.lengthSegmentCount, o.chamferSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "width": width; case "height": height; case "length": length; case "chamferRadius": chamferRadius; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "width": width = n; case "height": height = n; case "length": length = n; case "chamferRadius": chamferRadius = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        var w = Weave()
        let size = V3(Float(width), Float(height), Float(length)), h = size / 2, r = max(0, min(Float(chamferRadius), h.x, h.y, h.z)), c = max(1, chamferSegmentCount)
        let (a, b, d) = (max(1, widthSegmentCount), max(1, heightSegmentCount), max(1, lengthSegmentCount))
        // Front, right, back, left, top and bottom: which way each looks, and which way is right and up on it.
        let sides: [(V3, V3, V3, Int, Int)] = [(V3(0, 0, 1), V3(1, 0, 0), V3(0, 1, 0), a, b), (V3(1, 0, 0), V3(0, 0, -1), V3(0, 1, 0), d, b), (V3(0, 0, -1), V3(-1, 0, 0), V3(0, 1, 0), a, b), (V3(-1, 0, 0), V3(0, 0, 1), V3(0, 1, 0), d, b), (V3(0, 1, 0), V3(1, 0, 0), V3(0, 0, -1), a, d), (V3(0, -1, 0), V3(1, 0, 0), V3(0, 0, 1), a, d)]
        // With one material it is all one.
        if materials.count < 2 { w.part() }
        for (n, x, y, i, j) in sides {
            if materials.count > 1 { w.part() }
            guard r > 0 else { w.net(i, j) { a, b in let (s, t) = (Float(a) / Float(i), Float(b) / Float(j)); return (n * h + x * h * (2 * s - 1) + y * h * (2 * t - 1), n, SIMD2(s, 1 - t)) }; continue }
            // A side with its half of each round edge: what is pushed out of the small box goes as far as the radius.
            let inner = h - V3(repeating: r), us = Self.steps(simd_length(x * inner), r, i, c), vs = Self.steps(simd_length(y * inner), r, j, c), at = w.count
            for (v, vt) in vs { for (u, ut) in us { let p = n * h + x * u - y * v, core = simd_clamp(p, -inner, inner), out = simd_normalize(Self.round(p - core, n, r)); w.add(core + out * r, out, ut, vt) } }
            for v in 0..<vs.count - 1 { for u in 0..<us.count - 1 { let p = at + v * us.count + u, q = p + us.count; w.face(p, q, p + 1); w.face(p + 1, q, q + 1) } }
        }
        return w.made(false)
    }
    /// From one end of a side to the other: half an edge, the flat part, half an edge.
    private static func steps(_ flat: Float, _ r: Float, _ n: Int, _ c: Int) -> [(Float, Float)] {
        let all = 2 * (flat + r)
        var out: [Float] = []
        for i in 0..<c { out.append(-flat - r * tan(.pi / 4 * (1 - Float(i) / Float(c)))) }
        for i in 0...n { out.append(flat * (2 * Float(i) / Float(n) - 1)) }
        for i in 1...c { out.append(flat + r * tan(.pi / 4 * Float(i) / Float(c))) }
        return out.map { ($0, $0 / all + 0.5) }
    }
    private static func round(_ d: V3, _ n: V3, _ r: Float) -> V3 { simd_length(d) < 1e-9 ? n : d }
}

open class SCNPyramid: _Measured {
    open var width: CGFloat = 1 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }; open var length: CGFloat = 1 { didSet { anew() } }
    open var widthSegmentCount = 1 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }; open var lengthSegmentCount = 1 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(width: CGFloat, height: CGFloat, length: CGFloat) { self.init(); (self.width, self.height, self.length) = (width, height, length) }
    override var told: [(String, Any?)] { [("width", width), ("height", height), ("length", length)] }
    override var span: (V3, V3, Float?)? { (V3(-Float(width) / 2, 0, -Float(length) / 2), V3(Float(width) / 2, Float(height), Float(length) / 2), nil) }
    override func measure(as o: _Measured) { let o = o as! SCNPyramid; (width, height, length, widthSegmentCount, heightSegmentCount, lengthSegmentCount) = (o.width, o.height, o.length, o.widthSegmentCount, o.heightSegmentCount, o.lengthSegmentCount) }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        var w = Weave()
        let (x, y, z) = (Float(width) / 2, Float(height), Float(length) / 2), rows = max(1, heightSegmentCount)
        for (n, r, many) in [(V3(0, 0, 1), V3(1, 0, 0), widthSegmentCount), (V3(1, 0, 0), V3(0, 0, -1), lengthSegmentCount), (V3(0, 0, -1), V3(-1, 0, 0), widthSegmentCount), (V3(-1, 0, 0), V3(0, 0, 1), lengthSegmentCount)] {
            let out = V3(x, 0, z), far = simd_length(n * out), up = simd_normalize(n * y + V3(0, far, 0))
            w.part()
            w.net(max(1, many), rows) { i, j in let (s, t) = (Float(i) / Float(max(1, many)), Float(j) / Float(rows)); return (V3(0, y * t, 0) + (n * out + r * out * (2 * s - 1)) * (1 - t), up, SIMD2(s, 1 - t)) }
        }
        let (a, b) = (max(1, widthSegmentCount), max(1, lengthSegmentCount))
        w.part()
        w.net(b, a, turned: true) { j, i in let (s, t) = (Float(i) / Float(a), Float(j) / Float(b)); return (V3((2 * s - 1) * x, 0, (2 * t - 1) * z), V3(0, -1, 0), SIMD2(s, 1 - t)) }
        return w.made()
    }
}

open class SCNSphere: _Measured {
    open var radius: CGFloat = 0.5 { didSet { anew() } }; open var segmentCount = 24 { didSet { anew() } }; open var isGeodesic = false { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(radius: CGFloat) { self.init(); self.radius = radius }
    override var told: [(String, Any?)] { [("radius", radius)] }
    override var span: (V3, V3, Float?)? { half(radius, radius, radius, radius) }
    override func measure(as o: _Measured) { let o = o as! SCNSphere; (radius, segmentCount, isGeodesic) = (o.radius, o.segmentCount, o.isGeodesic) }
    override func look(_ k: String) -> Any? { k == "radius" ? radius : super.look(k) }
    override func show(_ v: Any, _ k: String) { if k == "radius", let n = number(v) { radius = n } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        if isGeodesic { unready("a geodesic sphere") }
        var w = Weave(); w.part()
        let r = Float(radius), n = max(3, segmentCount)
        w.around(n, Weave.arc(-1, 1, n, r, 0, 1, 0))
        return w.made()
    }
}

/// What goes around the y axis.
open class SCNCylinder: _Measured {
    open var radius: CGFloat = 0.5 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }; open var radialSegmentCount = 48 { didSet { anew() } }
    open var heightSegmentCount = 1 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(radius: CGFloat, height: CGFloat) { self.init(); (self.radius, self.height) = (radius, height) }
    override var told: [(String, Any?)] { [("radius", radius), ("height", height)] }
    override var span: (V3, V3, Float?)? { half(radius, height / 2, radius, hypot(radius, height / 2)) }
    override func measure(as o: _Measured) { let o = o as! SCNCylinder; (radius, height, radialSegmentCount, heightSegmentCount) = (o.radius, o.height, o.radialSegmentCount, o.heightSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "radius": radius; case "height": height; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "radius": radius = n; case "height": height = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, radialSegmentCount), r = Float(radius), h = Float(height)
        var w = Weave(); w.part()
        w.around(n, Weave.wall(r, r, h, max(1, heightSegmentCount)))
        w.part(); w.lid(n, r, 0, h / 2, up: true)
        w.part(); w.lid(n, r, 0, -h / 2, up: false)
        return w.made()
    }
}
extension Weave {
    /// The side of something round, from its bottom up. It looks straight away from the axis, also where it leans.
    static func wall(_ top: Float, _ bottom: Float, _ h: Float, _ rows: Int) -> [Spot] { (0...rows).map { let t = Float($0) / Float(rows); return (bottom + (top - bottom) * t, h * (t - 0.5), 1, 0, 1 - t) } }
    /// A part of a circle: from -1, its bottom, over 0 to 1, its top; then how high its middle lies, and between which heights of a picture.
    static func arc(_ from: Int, _ to: Int, _ n: Int, _ r: Float, _ y: Float, _ low: Float, _ high: Float) -> [Spot] {
        (0...n).map { i in
            let t = Float(i) / Float(n), pole = i == 0 && from == -1 || i == n && to == 1, a = (Float(from) + Float(to - from) * t) * .pi / 2, (s, c) = (pole ? (i == 0 ? -1 : 1) : sin(a), pole ? 0 : cos(a))
            return (r * c, y + r * s, c, s, low + (high - low) * t)
        }
    }
}
open class SCNCone: _Measured {
    open var topRadius: CGFloat = 0 { didSet { anew() } }; open var bottomRadius: CGFloat = 0.5 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }
    open var radialSegmentCount = 48 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(topRadius: CGFloat, bottomRadius: CGFloat, height: CGFloat) { self.init(); (self.topRadius, self.bottomRadius, self.height) = (topRadius, bottomRadius, height) }
    override var told: [(String, Any?)] { [("topRadius", topRadius), ("bottomRadius", bottomRadius), ("height", height)] }
    override var span: (V3, V3, Float?)? { let r = max(topRadius, bottomRadius); return half(r, height / 2, r, hypot(r, height / 2)) }
    override func measure(as o: _Measured) { let o = o as! SCNCone; (topRadius, bottomRadius, height, radialSegmentCount, heightSegmentCount) = (o.topRadius, o.bottomRadius, o.height, o.radialSegmentCount, o.heightSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "topRadius": topRadius; case "bottomRadius": bottomRadius; case "height": height; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "topRadius": topRadius = n; case "bottomRadius": bottomRadius = n; case "height": height = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, radialSegmentCount), a = Float(topRadius), b = Float(bottomRadius), h = Float(height)
        var w = Weave(); w.part()
        w.around(n, Weave.wall(a, b, h, max(1, heightSegmentCount)))
        if a > 0 { w.part(); w.lid(n, a, 0, h / 2, up: true) }
        if b > 0 { w.part(); w.lid(n, b, 0, -h / 2, up: false) }
        return w.made()
    }
}
open class SCNTube: _Measured {
    open var innerRadius: CGFloat = 0.25 { didSet { anew() } }; open var outerRadius: CGFloat = 0.5 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }
    open var radialSegmentCount = 48 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(innerRadius: CGFloat, outerRadius: CGFloat, height: CGFloat) { self.init(); (self.innerRadius, self.outerRadius, self.height) = (innerRadius, outerRadius, height) }
    override var told: [(String, Any?)] { [("innerRadius", innerRadius), ("outerRadius", outerRadius), ("height", height)] }
    override var span: (V3, V3, Float?)? { half(outerRadius, height / 2, outerRadius, hypot(outerRadius, height / 2)) }
    override func measure(as o: _Measured) { let o = o as! SCNTube; (innerRadius, outerRadius, height, radialSegmentCount, heightSegmentCount) = (o.innerRadius, o.outerRadius, o.height, o.radialSegmentCount, o.heightSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "innerRadius": innerRadius; case "outerRadius": outerRadius; case "height": height; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "innerRadius": innerRadius = n; case "outerRadius": outerRadius = n; case "height": height = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, radialSegmentCount), a = Float(innerRadius), b = Float(outerRadius), h = Float(height), rows = max(1, heightSegmentCount)
        var w = Weave(); w.part()
        w.around(n, Weave.wall(b, b, h, rows))
        w.part(); w.around(n, Weave.wall(a, a, h, rows).reversed().map { ($0.r, $0.y, -1, 0, $0.t) }, back: true)
        w.part(); w.lid(n, b, a, h / 2, up: true)
        w.part(); w.lid(n, b, a, -h / 2, up: false)
        return w.made()
    }
}
open class SCNCapsule: _Measured {
    open var capRadius: CGFloat = 0.5 { didSet { anew() } }; open var height: CGFloat = 2 { didSet { anew() } }; open var radialSegmentCount = 48 { didSet { anew() } }
    open var heightSegmentCount = 1 { didSet { anew() } }; open var capSegmentCount = 24 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(capRadius: CGFloat, height: CGFloat) { self.init(); (self.capRadius, self.height) = (capRadius, height) }
    override var told: [(String, Any?)] { [("capRadius", capRadius), ("height", height)] }
    override var span: (V3, V3, Float?)? { half(capRadius, max(capRadius, height / 2), capRadius, max(capRadius, height / 2)) }
    override func measure(as o: _Measured) { let o = o as! SCNCapsule; (capRadius, height, radialSegmentCount, heightSegmentCount, capSegmentCount) = (o.capRadius, o.height, o.radialSegmentCount, o.heightSegmentCount, o.capSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "capRadius": capRadius; case "height": height; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "capRadius": capRadius = n; case "height": height = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, radialSegmentCount), r = Float(capRadius), h = max(0, Float(height) - 2 * r), k = max(2, capSegmentCount), rows = max(1, heightSegmentCount)
        // A quarter of a circle, the straight side, and the other quarter.
        let side = Weave.wall(r, r, h, rows).map { Weave.Spot(r: $0.r, y: $0.y, out: 1, up: 0, t: $0.t / 2 + 0.25) }
        var w = Weave(); w.part()
        w.around(n, Weave.arc(-1, 0, k, r, -h / 2, 1, 0.75) + side + Weave.arc(0, 1, k, r, h / 2, 0.25, 0))
        return w.made()
    }
}
open class SCNTorus: _Measured {
    open var ringRadius: CGFloat = 0.5 { didSet { anew() } }; open var pipeRadius: CGFloat = 0.25 { didSet { anew() } }; open var ringSegmentCount = 48 { didSet { anew() } }
    open var pipeSegmentCount = 24 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(ringRadius: CGFloat, pipeRadius: CGFloat) { self.init(); (self.ringRadius, self.pipeRadius) = (ringRadius, pipeRadius) }
    override var told: [(String, Any?)] { [("ringRadius", ringRadius), ("pipeRadius", pipeRadius)] }
    override var span: (V3, V3, Float?)? { half(ringRadius + pipeRadius, pipeRadius, ringRadius + pipeRadius, ringRadius + pipeRadius) }
    override func measure(as o: _Measured) { let o = o as! SCNTorus; (ringRadius, pipeRadius, ringSegmentCount, pipeSegmentCount) = (o.ringRadius, o.pipeRadius, o.ringSegmentCount, o.pipeSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "ringRadius": ringRadius; case "pipeRadius": pipeRadius; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "ringRadius": ringRadius = n; case "pipeRadius": pipeRadius = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, ringSegmentCount), m = max(3, pipeSegmentCount), ring = Float(ringRadius), pipe = Float(pipeRadius)
        var w = Weave(); w.part()
        // Around the pipe from its inner side by the bottom.
        w.around(n, (0...m).map { let (u, c) = Weave.way($0, m); return (ring + pipe * c, pipe * u, c, u, 1 - Float($0) / Float(m)) })
        return w.made()
    }
}
/// A ground without an end, which mirrors a little what stands on it.
open class SCNFloor: _Measured {
    @Seen open var reflectivity: CGFloat = 0.25; @Seen open var reflectionFalloffStart: CGFloat = 0; @Seen open var reflectionFalloffEnd: CGFloat = 0; @Seen open var reflectionResolutionScaleFactor: CGFloat = 0.5
    @Seen open var reflectionCategoryBitMask = -1
    open var width: CGFloat = 0 { didSet { anew() } }; open var length: CGFloat = 0 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    /// It reaches as far as its width to each side, and everywhere without one.
    private var reach: (Float, Float)? { width > 0 || length > 0 ? (width > 0 ? Float(width) : 1e9, length > 0 ? Float(length) : 1e9) : nil }
    override var span: (V3, V3, Float?)? { let (x, z) = reach ?? (1e9, 1e9); return (V3(-x, 0, -z), V3(x, 1e-5, z), 0) }
    override func measure(as o: _Measured) { let o = o as! SCNFloor; (reflectivity, reflectionFalloffStart, reflectionFalloffEnd, reflectionResolutionScaleFactor, width, length) = (o.reflectivity, o.reflectionFalloffStart, o.reflectionFalloffEnd, o.reflectionResolutionScaleFactor, o.width, o.length) }
    /// What its lists say is a small square; on the screen it lies flat and goes on and on.
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        var w = Weave(); w.part()
        w.net(10, 10, turned: true) { j, i in let (s, t) = (Float(i) / 10, Float(j) / 10); return (V3(2 * s - 1, 1 - 2 * t, 0), V3(0, 0, 1), SIMD2(s, 1 - t)) }
        return w.made(false)
    }
    override func meshed() -> Mesh {
        var w = Weave(); w.part()
        let (x, z) = reach.map { (min(1000, $0.0), min(1000, $0.1)) } ?? (1000, 1000)
        // A picture on it is 100 wide and long, and begins in the middle.
        w.net(1, 1, turned: true) { j, i in let p = V3(i == 0 ? -x : x, 0, j == 0 ? z : -z); return (p, V3(0, 1, 0), SIMD2(p.x / 100, p.z / 100)) }
        let m = w.made()
        return Mesh(m.0, m.1)
    }
}

// MARK: Outlines

@objc public enum SCNChamferMode: Int, Sendable { case both, front, back }
open class SCNShape: _Measured {
    open var path: UIBezierPath? { didSet { anew() } }; open var extrusionDepth: CGFloat = 0 { didSet { anew() } }; open var chamferRadius: CGFloat = 0 { didSet { anew() } }
    open var chamferProfile: UIBezierPath? { didSet { anew() } }; open var chamferMode = SCNChamferMode.both { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(path: UIBezierPath?, extrusionDepth: CGFloat) { self.init(); (self.path, self.extrusionDepth) = (path, extrusionDepth) }
    override var told: [(String, Any?)] { [("path", path), ("extrusionDepth", extrusionDepth)] }
    override var span: (V3, V3, Float?)? { Weave.span(path?.cgPath, extrusionDepth, chamferRadius) }
    override func measure(as o: _Measured) { let o = o as! SCNShape; (path, extrusionDepth, chamferRadius, chamferProfile, chamferMode) = (o.path, o.extrusionDepth, o.chamferRadius, o.chamferProfile, o.chamferMode) }
    override func look(_ k: String) -> Any? { switch k { case "extrusionDepth": extrusionDepth; case "chamferRadius": chamferRadius; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "extrusionDepth": extrusionDepth = n; case "chamferRadius": chamferRadius = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        guard let path else { var w = Weave(); w.part(); return w.made() }
        return Weave.solid(path.cgPath, path.flatness, path.usesEvenOddFillRule ? .evenOdd : .winding, Float(extrusionDepth), chamferRadius)
    }
}
open class SCNText: _Measured {
    open var string: Any? { didSet { anew() } }; open var extrusionDepth: CGFloat = 0 { didSet { anew() } }
    open var font: UIFont! = UIFont(name: "Helvetica", size: 12) ?? UIFont.systemFont(ofSize: 12) { didSet { anew() } }; open var flatness: CGFloat = 1 { didSet { anew() } }
    open var chamferRadius: CGFloat = 0 { didSet { anew() } }; open var chamferProfile: UIBezierPath? { didSet { anew() } }; open var isWrapped = false { didSet { anew() } }
    open var containerFrame = CGRect.zero { didSet { anew() } }; open var truncationMode = "none" { didSet { anew() } }; open var alignmentMode = "natural" { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(string: Any?, extrusionDepth: CGFloat) { self.init(); (self.string, self.extrusionDepth) = (string, extrusionDepth) }
    override var told: [(String, Any?)] { [("string", string), ("extrusionDepth", extrusionDepth)] }
    override var span: (V3, V3, Float?)? { Weave.span(outline(), extrusionDepth, chamferRadius) }
    override func measure(as o: _Measured) { let o = o as! SCNText; (string, extrusionDepth, font, flatness, chamferRadius, chamferProfile, isWrapped, containerFrame, truncationMode, alignmentMode) = (o.string, o.extrusionDepth, o.font, o.flatness, o.chamferRadius, o.chamferProfile, o.isWrapped, o.containerFrame, o.truncationMode, o.alignmentMode) }
    override func look(_ k: String) -> Any? { switch k { case "extrusionDepth": extrusionDepth; case "string": string; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if k == "string" { string = v } else if k == "extrusionDepth", let n = number(v) { extrusionDepth = n } }
    private func outline() -> CGPath {
        let text = (string as? NSAttributedString)?.string ?? (string as? String) ?? string.map { "\($0)" } ?? ""
        let all = (string as? NSAttributedString) ?? NSAttributedString(string: text, attributes: [.font: font!])
        let out = CGMutablePath()
        func put(_ l: CTLine, _ at: CGPoint) {
            for r in CTLineGetGlyphRuns(l) as! [CTRun] {
                let n = CTRunGetGlyphCount(r), f = ((CTRunGetAttributes(r) as NSDictionary)[kCTFontAttributeName as String] as! CTFont?) ?? (font as CTFont)
                var g = [CGGlyph](repeating: 0, count: n), p = [CGPoint](repeating: .zero, count: n)
                CTRunGetGlyphs(r, CFRange(location: 0, length: 0), &g); CTRunGetPositions(r, CFRange(location: 0, length: 0), &p)
                for i in 0..<n { if let one = CTFontCreatePathForGlyph(f, g[i], nil) { out.addPath(one, transform: CGAffineTransform(translationX: at.x + p[i].x, y: at.y + p[i].y)) } }
            }
        }
        if isWrapped, !containerFrame.isEmpty {
            let s = NSMutableAttributedString(attributedString: all), style = NSMutableParagraphStyle()
            style.alignment = ["left": .left, "right": .right, "center": .center, "justified": .justified][alignmentMode] ?? .natural
            s.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: s.length))
            let frame = CTFramesetterCreateFrame(CTFramesetterCreateWithAttributedString(s as CFAttributedString), CFRange(location: 0, length: 0), CGPath(rect: containerFrame, transform: nil), nil), lines = CTFrameGetLines(frame) as! [CTLine]
            var at = [CGPoint](repeating: .zero, count: lines.count)
            CTFrameGetLineOrigins(frame, CFRange(location: 0, length: 0), &at)
            for (l, p) in zip(lines, at) { put(l, CGPoint(x: containerFrame.minX + p.x, y: containerFrame.minY + p.y)) }
            return out
        }
        // Lines stand one under the other, the last one on a whole number that leaves room for what hangs below it.
        let lines = text.components(separatedBy: "\n"), high = font.lineHeight, low = (-font.descender).rounded(.up)
        for (i, one) in lines.enumerated() { put(CTLineCreateWithAttributedString((lines.count == 1 ? all : NSAttributedString(string: one, attributes: [.font: font!])) as CFAttributedString), CGPoint(x: 0, y: low + CGFloat(lines.count - 1 - i) * high)) }
        return out
    }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) { let o = outline(); return o.isEmpty ? Weave().made() : Weave.solid(o, flatness, .winding, Float(extrusionDepth), chamferRadius) }
}

extension Weave {
    /// The room of an outline with a depth. Of cut edges the ball only has what lies between them.
    static func span(_ path: CGPath?, _ depth: CGFloat, _ cut: CGFloat) -> (V3, V3, Float?) {
        guard let path, !path.isEmpty else { return (V3(), V3(), 0) }
        let b = path.boundingBoxOfPath, (low, high) = (V3(Float(b.minX), Float(b.minY), -Float(depth / 2)), V3(Float(b.maxX), Float(b.maxY), Float(depth / 2)))
        let half = (high - low) / 2
        return (low, high, simd_length(V3(half.x, half.y, max(0, half.z - Float(cut)))))
    }
    /// An outline with a depth: front, back, and the side all around.
    static func solid(_ path: CGPath, _ flat: CGFloat, _ rule: CGPathFillRule, _ depth: Float, _ chamfer: CGFloat) -> ([SCNGeometrySource], [SCNGeometryElement]) {
        if chamfer > 0 && depth > 0 { unready("cut edges of an outline with a depth (chamferRadius)") }
        let regions = path.flattened(threshold: max(1e-4, flat)).componentsSeparated(using: rule).map { Region($0) }, box = path.boundingBoxOfPath
        var w = Weave()
        func map(_ p: SIMD2<Float>) -> (Float, Float) { (box.width > 0 ? (p.x - Float(box.minX)) / Float(box.width) : 0, box.height > 0 ? 1 - (p.y - Float(box.minY)) / Float(box.height) : 0) }
        for front in depth > 0 ? [true, false] : [true] {
            w.part()
            for r in regions {
                let at = w.count
                for p in r.points { let (s, t) = map(p); w.add(V3(p.x, p.y, front ? depth / 2 : -depth / 2), V3(0, 0, front ? 1 : -1), front ? s : 1 - s, t) }
                for (a, b, c) in r.triangles { if front { w.face(at + a, at + b, at + c) } else { w.face(at + a, at + c, at + b) } }
            }
        }
        if depth > 0 {
            w.part()
            for r in regions { for ring in r.rings {
                var far: Float = 0
                let long = ring.indices.reduce(Float(0)) { $0 + simd_distance(ring[$1], ring[($1 + 1) % ring.count]) }
                for i in ring.indices {
                    let a = ring[i], b = ring[(i + 1) % ring.count], d = b - a, l = simd_length(d)
                    guard l > 0 else { continue }
                    let n = V3(d.y / l, -d.x / l, 0), at = w.count
                    for (p, s) in [(a, far / long), (b, (far + l) / long)] { w.add(V3(p.x, p.y, depth / 2), n, s, 0); w.add(V3(p.x, p.y, -depth / 2), n, s, 1) }
                    w.face(at, at + 1, at + 2); w.face(at + 2, at + 1, at + 3)
                    far += l
                }
            } }
        }
        return w.made()
    }
}

/// A region with its holes, cut into triangles: the holes are joined to the outline by a line there and back, and then ear after ear is cut off.
struct Region {
    /// The outline goes against the clock, the holes with it.
    let rings: [[SIMD2<Float>]], points: [SIMD2<Float>]
    private(set) var triangles: [(Int, Int, Int)] = []
    private static func area(_ r: [SIMD2<Float>]) -> Float { r.indices.reduce(0) { let a = r[$1], b = r[($1 + 1) % r.count]; return $0 + a.x * b.y - b.x * a.y } / 2 }
    init(_ p: CGPath) {
        var all: [[SIMD2<Float>]] = p.flat().map { part in
            var r = part.map { SIMD2(Float($0.x), Float($0.y)) }, out: [SIMD2<Float>] = []
            while r.count > 1, r.first == r.last { r.removeLast() }
            for q in r where out.last != q { out.append(q) }
            return out
        }.filter { $0.count > 2 && Self.area($0) != 0 }
        all.sort { abs(Self.area($0)) > abs(Self.area($1)) }
        for i in all.indices where (Self.area(all[i]) > 0) != (i == 0) { all[i].reverse() }
        rings = all
        points = all.flatMap { $0 }
        cut()
    }
    private mutating func cut() {
        guard !rings.isEmpty else { return }
        let p = points
        func cross(_ a: Int, _ b: Int, _ c: Int) -> Float { let u = p[b] - p[a], v = p[c] - p[a]; return u.x * v.y - u.y * v.x }
        var ring = Array(rings[0].indices), at = rings[0].count
        var holes: [[Int]] = []
        for h in rings.dropFirst() { holes.append(Array(at..<at + h.count)); at += h.count }
        // From the right to the left: each is tied by its rightmost corner to a corner of the outline that it sees.
        holes.sort { a, b in a.map { p[$0].x }.max()! > b.map { p[$0].x }.max()! }
        for h in holes {
            let k = h.indices.max { p[h[$0]].x < p[h[$1]].x }!, m = h[k]
            func free(_ j: Int) -> Bool {
                let b = ring[j]
                for e in ring.indices { let c = ring[e], d = ring[(e + 1) % ring.count]; if c == b || d == b || p[c] == p[b] || p[d] == p[b] { continue }; if (cross(m, b, c) > 0) != (cross(m, b, d) > 0), (cross(c, d, m) > 0) != (cross(c, d, b) > 0) { return false } }
                return true
            }
            let near = ring.indices.sorted { simd_distance_squared(p[ring[$0]], p[m]) < simd_distance_squared(p[ring[$1]], p[m]) }
            let j = near.first { p[ring[$0]].x >= p[m].x && free($0) } ?? near.first { free($0) } ?? near[0]
            ring.insert(contentsOf: Array(h[k...]) + Array(h[...k]) + [ring[j]], at: j + 1)
        }
        var i = 0, tried = 0
        while ring.count > 3, tried <= ring.count {
            let n = ring.count, a = ring[(i + n - 1) % n], b = ring[i % n], c = ring[(i + 1) % n], turn = cross(a, b, c)
            var ear = turn > 0
            if ear { for q in ring where q != a && q != b && q != c && p[q] != p[a] && p[q] != p[b] && p[q] != p[c] { if cross(a, b, q) >= 0, cross(b, c, q) >= 0, cross(c, a, q) >= 0 { ear = false; break } } }
            if ear || turn == 0 && tried == n { if ear { triangles.append((a, b, c)) }; ring.remove(at: i % n); tried = 0; i = i % n == ring.count ? 0 : i % n } else { i = (i + 1) % n; tried += 1 }
        }
        if ring.count == 3, cross(ring[0], ring[1], ring[2]) > 0 { triangles.append((ring[0], ring[1], ring[2])) }
    }
}
