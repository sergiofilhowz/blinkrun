import CoreText
import UIKit

// The shapes that are said by their measures: their corners are worked out when somebody looks.

/// Lists that grow with each piece of a shape.
struct Weave {
    var points: [V3] = [], normals: [V3] = [], maps: [Float] = [], parts: [[Int32]] = []
    mutating func add(_ p: V3, _ n: V3, _ s: Float, _ t: Float) { points.append(p); normals.append(n); maps.append(s); maps.append(t) }
    /// A part of its own, which may have a material of its own.
    mutating func part() { parts.append([]) }
    mutating func face(_ a: Int, _ b: Int, _ c: Int) { parts[parts.count - 1].append(Int32(a)); parts[parts.count - 1].append(Int32(b)); parts[parts.count - 1].append(Int32(c)) }
    /// A net of corners, row by row, with two triangles in each of its meshes. Where a row is one point only one is left.
    mutating func net(_ across: Int, _ down: Int, _ corner: (Float, Float) -> (V3, V3)) {
        let at = points.count, w = across + 1
        for j in 0...down { for i in 0...across { let s = Float(i) / Float(across), t = Float(j) / Float(down), (p, n) = corner(s, t); add(p, n, s, t) } }
        for j in 0..<down {
            for i in 0..<across {
                let a = at + j * w + i, b = a + 1, c = a + w, d = c + 1
                if points[a] != points[b] { face(a, c, b) }
                if points[c] != points[d] { face(b, c, d) }
            }
        }
    }
    /// A round lid: its middle and its rim, looking up or down.
    mutating func lid(_ r: Float, _ y: Float, _ around: Int, up: Bool) {
        let at = points.count, n = V3(0, up ? 1 : -1, 0)
        add(V3(0, y, 0), n, 0.5, 0.5)
        for i in 0...around { let a = Weave.angle(i, around), s = sin(a), c = cos(a); add(V3(s * r, y, c * r), n, 0.5 + s / 2, up ? 0.5 + c / 2 : 0.5 - c / 2) }
        for i in 0..<around { if up { face(at, at + 1 + i, at + 2 + i) } else { face(at, at + 2 + i, at + 1 + i) } }
    }
    /// The last one is the first one again, to the last bit.
    static func angle(_ i: Int, _ of: Int) -> Float { Float(i % of) / Float(of) * 2 * .pi }
    var made: ([SCNGeometrySource], [SCNGeometryElement]) {
        ([SCNGeometrySource(points, .vertex), SCNGeometrySource(normals, .normal), SCNGeometrySource(maps, .texcoord, 2)],
         parts.map { p in points.count < 65_536 ? SCNGeometryElement(indices: p.map { UInt16($0) }, primitiveType: .triangles) : SCNGeometryElement(indices: p, primitiveType: .triangles) })
    }
}

/// A shape with measures: a change of one makes its corners anew.
open class _Measured: SCNGeometry {
    public override init() { super.init(); materials = [SCNMaterial()] }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    override func twin() -> SCNGeometry { let g = (type(of: self) as NSObject.Type).init() as! _Measured; g.measure(as: self); return g }
    func measure(as o: _Measured) {}
}

open class SCNPlane: _Measured {
    open var width: CGFloat = 1 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }; open var cornerRadius: CGFloat = 0 { didSet { anew() } }
    open var widthSegmentCount = 1 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }; open var cornerSegmentCount = 10 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(width: CGFloat, height: CGFloat) { self.init(); (self.width, self.height) = (width, height) }
    override func measure(as o: _Measured) { let o = o as! SCNPlane; (width, height, cornerRadius, widthSegmentCount, heightSegmentCount, cornerSegmentCount) = (o.width, o.height, o.cornerRadius, o.widthSegmentCount, o.heightSegmentCount, o.cornerSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "width": width; case "height": height; case "cornerRadius": cornerRadius; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "width": width = n; case "height": height = n; case "cornerRadius": cornerRadius = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        var w = Weave(); w.part()
        let (x, y) = (Float(width), Float(height)), r = min(Float(cornerRadius), x / 2, y / 2), n = V3(0, 0, 1)
        guard r > 0 else { w.net(max(1, widthSegmentCount), max(1, heightSegmentCount)) { s, t in (V3((s - 0.5) * x, (0.5 - t) * y, 0), n) }; return w.made }
        w.add(V3(), n, 0.5, 0.5)
        let k = max(1, cornerSegmentCount)
        for q in 0..<4 {
            let c = SIMD2<Float>(q == 0 || q == 3 ? x / 2 - r : r - x / 2, q < 2 ? y / 2 - r : r - y / 2)
            for i in 0...k { let a = (Float(q) + Float(i) / Float(k)) * .pi / 2, p = V3(c.x + r * cos(a), c.y + r * sin(a), 0); w.add(p, n, p.x / x + 0.5, 0.5 - p.y / y) }
        }
        let many = 4 * (k + 1)
        for i in 0..<many { w.face(0, 1 + i, 1 + (i + 1) % many) }
        return w.made
    }
}

open class SCNBox: _Measured {
    open var width: CGFloat = 1 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }; open var length: CGFloat = 1 { didSet { anew() } }
    open var chamferRadius: CGFloat = 0 { didSet { anew() } }; open var widthSegmentCount = 1 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }
    open var lengthSegmentCount = 1 { didSet { anew() } }; open var chamferSegmentCount = 5 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(width: CGFloat, height: CGFloat, length: CGFloat, chamferRadius: CGFloat) { self.init(); (self.width, self.height, self.length, self.chamferRadius) = (width, height, length, chamferRadius) }
    override func measure(as o: _Measured) { let o = o as! SCNBox; (width, height, length, chamferRadius) = (o.width, o.height, o.length, o.chamferRadius); (widthSegmentCount, heightSegmentCount, lengthSegmentCount, chamferSegmentCount) = (o.widthSegmentCount, o.heightSegmentCount, o.lengthSegmentCount, o.chamferSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "width": width; case "height": height; case "length": length; case "chamferRadius": chamferRadius; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "width": width = n; case "height": height = n; case "length": length = n; case "chamferRadius": chamferRadius = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        var w = Weave()
        let size = V3(Float(width), Float(height), Float(length)), h = size / 2, r = max(0, min(Float(chamferRadius), h.x, h.y, h.z)), c = max(1, chamferSegmentCount)
        let (a, b, d) = (max(1, widthSegmentCount), max(1, heightSegmentCount), max(1, lengthSegmentCount))
        // Front, right, back, left, top and bottom: which way each looks, and which way is right and up on it.
        let sides: [(V3, V3, V3, Int, Int)] = [(V3(0, 0, 1), V3(1, 0, 0), V3(0, 1, 0), a, b), (V3(1, 0, 0), V3(0, 0, -1), V3(0, 1, 0), d, b), (V3(0, 0, -1), V3(-1, 0, 0), V3(0, 1, 0), a, b), (V3(-1, 0, 0), V3(0, 0, 1), V3(0, 1, 0), d, b), (V3(0, 1, 0), V3(1, 0, 0), V3(0, 0, -1), a, d), (V3(0, -1, 0), V3(1, 0, 0), V3(0, 0, 1), a, d)]
        if r == 0 { w.part() }
        for (n, x, y, i, j) in sides {
            if r > 0 { w.part() }
            guard r > 0 else { w.net(i, j) { s, t in (n * h + x * h * (2 * s - 1) + y * h * (1 - 2 * t), n) }; continue }
            // A side with its half of each round edge: what is pushed out of the small box goes as far as the radius.
            let inner = h - V3(repeating: r), us = Self.steps(simd_length(x * inner), r, i, c), vs = Self.steps(simd_length(y * inner), r, j, c), at = w.points.count
            for (v, vt) in vs { for (u, ut) in us { let p = n * h + x * u - y * v, core = simd_clamp(p, -inner, inner), out = simd_normalize(Self.round(p - core, n, r)); w.add(core + out * r, out, ut, vt) } }
            for v in 0..<vs.count - 1 { for u in 0..<us.count - 1 { let p = at + v * us.count + u, q = p + us.count; w.face(p, q, p + 1); w.face(p + 1, q, q + 1) } }
        }
        return w.made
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
    override func measure(as o: _Measured) { let o = o as! SCNPyramid; (width, height, length, widthSegmentCount, heightSegmentCount, lengthSegmentCount) = (o.width, o.height, o.length, o.widthSegmentCount, o.heightSegmentCount, o.lengthSegmentCount) }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        var w = Weave(); w.part()
        let (x, y, z) = (Float(width) / 2, Float(height), Float(length) / 2), rows = max(1, heightSegmentCount)
        for (n, r, many) in [(V3(0, 0, 1), V3(1, 0, 0), widthSegmentCount), (V3(1, 0, 0), V3(0, 0, -1), lengthSegmentCount), (V3(0, 0, -1), V3(-1, 0, 0), widthSegmentCount), (V3(-1, 0, 0), V3(0, 0, 1), lengthSegmentCount)] {
            let out = V3(x, 0, z), far = simd_length(n * out), up = simd_normalize(n * y + V3(0, far, 0))
            w.net(max(1, many), rows) { s, t in (V3(0, y * (1 - t), 0) + (n * out + r * out * (2 * s - 1)) * t, up) }
        }
        w.net(max(1, widthSegmentCount), max(1, lengthSegmentCount)) { s, t in (V3((2 * s - 1) * x, 0, (1 - 2 * t) * z), V3(0, -1, 0)) }
        return w.made
    }
}

open class SCNSphere: _Measured {
    open var radius: CGFloat = 0.5 { didSet { anew() } }; open var segmentCount = 48 { didSet { anew() } }; open var isGeodesic = false { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(radius: CGFloat) { self.init(); self.radius = radius }
    override func measure(as o: _Measured) { let o = o as! SCNSphere; (radius, segmentCount, isGeodesic) = (o.radius, o.segmentCount, o.isGeodesic) }
    override func look(_ k: String) -> Any? { k == "radius" ? radius : super.look(k) }
    override func show(_ v: Any, _ k: String) { if k == "radius", let n = number(v) { radius = n } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        if isGeodesic { unready("a geodesic sphere") }
        var w = Weave(); w.part()
        let r = Float(radius), n = max(3, segmentCount), half = max(3, n / 2)
        w.net(n, half) { s, t in
            // From the back around by the right hand, so that the middle of a picture is in front.
            let a = Weave.angle(2 * Int((s * Float(n)).rounded()) + n, 2 * n), j = Int((t * Float(half)).rounded()), b = Float(j) / Float(half) * .pi, k = j == 0 || j == half ? 0 : sin(b), out = V3(sin(a) * k, j == half ? -1 : cos(b), cos(a) * k)
            return (out * r, out)
        }
        return w.made
    }
}

/// What goes around the y axis.
open class SCNCylinder: _Measured {
    open var radius: CGFloat = 0.5 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }; open var radialSegmentCount = 48 { didSet { anew() } }
    open var heightSegmentCount = 1 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(radius: CGFloat, height: CGFloat) { self.init(); (self.radius, self.height) = (radius, height) }
    override func measure(as o: _Measured) { let o = o as! SCNCylinder; (radius, height, radialSegmentCount, heightSegmentCount) = (o.radius, o.height, o.radialSegmentCount, o.heightSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "radius": radius; case "height": height; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "radius": radius = n; case "height": height = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, radialSegmentCount), r = Float(radius), h = Float(height)
        var w = Weave(); w.part()
        w.wall(r, r, h, n, max(1, heightSegmentCount))
        w.part(); w.lid(r, h / 2, n, up: true)
        w.part(); w.lid(r, -h / 2, n, up: false)
        return w.made
    }
}
extension Weave {
    /// The side of something round, from its top down; `inside` looks at the axis.
    mutating func wall(_ top: Float, _ bottom: Float, _ h: Float, _ n: Int, _ rows: Int, inside: Bool = false) {
        let up = bottom - top
        net(n, rows) { s, t in
            let i = Int((s * Float(n)).rounded()), a = Weave.angle(inside ? n - i : i, n), r = top + (bottom - top) * t, out = simd_normalize(V3(sin(a) * h, up, cos(a) * h))
            return (V3(sin(a) * r, h * (0.5 - t), cos(a) * r), inside ? -out : out)
        }
    }
}
open class SCNCone: _Measured {
    open var topRadius: CGFloat = 0 { didSet { anew() } }; open var bottomRadius: CGFloat = 0.5 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }
    open var radialSegmentCount = 48 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(topRadius: CGFloat, bottomRadius: CGFloat, height: CGFloat) { self.init(); (self.topRadius, self.bottomRadius, self.height) = (topRadius, bottomRadius, height) }
    override func measure(as o: _Measured) { let o = o as! SCNCone; (topRadius, bottomRadius, height, radialSegmentCount, heightSegmentCount) = (o.topRadius, o.bottomRadius, o.height, o.radialSegmentCount, o.heightSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "topRadius": topRadius; case "bottomRadius": bottomRadius; case "height": height; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "topRadius": topRadius = n; case "bottomRadius": bottomRadius = n; case "height": height = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, radialSegmentCount), a = Float(topRadius), b = Float(bottomRadius), h = Float(height)
        var w = Weave(); w.part()
        w.wall(a, b, h, n, max(1, heightSegmentCount))
        if a > 0 { w.part(); w.lid(a, h / 2, n, up: true) }
        if b > 0 { w.part(); w.lid(b, -h / 2, n, up: false) }
        return w.made
    }
}
open class SCNTube: _Measured {
    open var innerRadius: CGFloat = 0.25 { didSet { anew() } }; open var outerRadius: CGFloat = 0.5 { didSet { anew() } }; open var height: CGFloat = 1 { didSet { anew() } }
    open var radialSegmentCount = 48 { didSet { anew() } }; open var heightSegmentCount = 1 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(innerRadius: CGFloat, outerRadius: CGFloat, height: CGFloat) { self.init(); (self.innerRadius, self.outerRadius, self.height) = (innerRadius, outerRadius, height) }
    override func measure(as o: _Measured) { let o = o as! SCNTube; (innerRadius, outerRadius, height, radialSegmentCount, heightSegmentCount) = (o.innerRadius, o.outerRadius, o.height, o.radialSegmentCount, o.heightSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "innerRadius": innerRadius; case "outerRadius": outerRadius; case "height": height; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "innerRadius": innerRadius = n; case "outerRadius": outerRadius = n; case "height": height = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, radialSegmentCount), a = Float(innerRadius), b = Float(outerRadius), h = Float(height), rows = max(1, heightSegmentCount)
        var w = Weave(); w.part()
        w.wall(b, b, h, n, rows)
        w.part(); w.wall(a, a, h, n, rows, inside: true)
        for up in [true, false] {
            w.part()
            w.net(n, 1) { s, t in
                let i = Int((s * Float(n)).rounded()), g = Weave.angle(up ? i : n - i, n), r = a + (b - a) * t
                return (V3(sin(g) * r, up ? h / 2 : -h / 2, cos(g) * r), V3(0, up ? 1 : -1, 0))
            }
        }
        return w.made
    }
}
open class SCNCapsule: _Measured {
    open var capRadius: CGFloat = 0.5 { didSet { anew() } }; open var height: CGFloat = 2 { didSet { anew() } }; open var radialSegmentCount = 48 { didSet { anew() } }
    open var heightSegmentCount = 1 { didSet { anew() } }; open var capSegmentCount = 24 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(capRadius: CGFloat, height: CGFloat) { self.init(); (self.capRadius, self.height) = (capRadius, height) }
    override func measure(as o: _Measured) { let o = o as! SCNCapsule; (capRadius, height, radialSegmentCount, heightSegmentCount, capSegmentCount) = (o.capRadius, o.height, o.radialSegmentCount, o.heightSegmentCount, o.capSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "capRadius": capRadius; case "height": height; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "capRadius": capRadius = n; case "height": height = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, radialSegmentCount), r = Float(capRadius), h = max(0, Float(height) - 2 * r), k = max(2, capSegmentCount), rows = max(1, heightSegmentCount)
        // A quarter of a circle, the straight side, and the other quarter.
        var line: [(V3, V3)] = (0...k).map { let b = Float($0) / Float(k) * .pi / 2, o = V3($0 == 0 ? 0 : sin(b), $0 == k ? 0 : cos(b), 0); return (o * r + V3(0, h / 2, 0), o) }
        if h > 0 { for i in 1...rows { line.append((V3(r, h / 2 - h * Float(i) / Float(rows), 0), V3(1, 0, 0))) } }
        line += (1...k).map { let b = Float($0) / Float(k) * .pi / 2, o = V3($0 == k ? 0 : cos(b), -sin(b), 0); return (o * r - V3(0, h / 2, 0), o) }
        var w = Weave(); w.part()
        w.net(n, line.count - 1) { s, t in
            let a = Weave.angle(Int((s * Float(n)).rounded()), n), (p, o) = line[Int((t * Float(line.count - 1)).rounded())]
            return (V3(sin(a) * p.x, p.y, cos(a) * p.x), V3(sin(a) * o.x, o.y, cos(a) * o.x))
        }
        return w.made
    }
}
open class SCNTorus: _Measured {
    open var ringRadius: CGFloat = 0.5 { didSet { anew() } }; open var pipeRadius: CGFloat = 0.25 { didSet { anew() } }; open var ringSegmentCount = 48 { didSet { anew() } }
    open var pipeSegmentCount = 24 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(ringRadius: CGFloat, pipeRadius: CGFloat) { self.init(); (self.ringRadius, self.pipeRadius) = (ringRadius, pipeRadius) }
    override func measure(as o: _Measured) { let o = o as! SCNTorus; (ringRadius, pipeRadius, ringSegmentCount, pipeSegmentCount) = (o.ringRadius, o.pipeRadius, o.ringSegmentCount, o.pipeSegmentCount) }
    override func look(_ k: String) -> Any? { switch k { case "ringRadius": ringRadius; case "pipeRadius": pipeRadius; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "ringRadius": ringRadius = n; case "pipeRadius": pipeRadius = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        let n = max(3, ringSegmentCount), m = max(3, pipeSegmentCount), ring = Float(ringRadius), pipe = Float(pipeRadius)
        var w = Weave(); w.part()
        w.net(n, m) { s, t in
            let a = Weave.angle(Int((s * Float(n)).rounded()), n), b = Weave.angle(Int((t * Float(m)).rounded()), m), o = V3(sin(a) * cos(b), -sin(b), cos(a) * cos(b))
            return (V3(sin(a), 0, cos(a)) * ring + o * pipe, o)
        }
        return w.made
    }
}
/// A ground without an end, which mirrors a little what stands on it.
open class SCNFloor: _Measured {
    @Seen open var reflectivity: CGFloat = 0.25; @Seen open var reflectionFalloffStart: CGFloat = 0; @Seen open var reflectionFalloffEnd: CGFloat = 0; @Seen open var reflectionResolutionScaleFactor: CGFloat = 1
    @Seen open var reflectionCategoryBitMask = -1
    open var width: CGFloat = 0 { didSet { anew() } }; open var length: CGFloat = 0 { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    override func measure(as o: _Measured) { let o = o as! SCNFloor; (reflectivity, reflectionFalloffStart, reflectionFalloffEnd, reflectionResolutionScaleFactor, width, length) = (o.reflectivity, o.reflectionFalloffStart, o.reflectionFalloffEnd, o.reflectionResolutionScaleFactor, o.width, o.length) }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        var w = Weave(); w.part()
        let (x, z) = (width > 0 ? Float(width) : 2000, length > 0 ? Float(length) : 2000)
        let at = V3(x / 2, 0, z / 2)
        for (s, t) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] as [(Float, Float)] { let p = V3(s, 0, t) * at; w.add(p, V3(0, 1, 0), p.x + 0.5, p.z + 0.5) }
        w.face(0, 2, 1); w.face(1, 2, 3)
        return w.made
    }
}

// MARK: Outlines

@objc public enum SCNChamferMode: Int, Sendable { case both, front, back }
open class SCNShape: _Measured {
    open var path: UIBezierPath? { didSet { anew() } }; open var extrusionDepth: CGFloat = 1 { didSet { anew() } }; open var chamferRadius: CGFloat = 0 { didSet { anew() } }
    open var chamferProfile: UIBezierPath? { didSet { anew() } }; open var chamferMode = SCNChamferMode.both { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(path: UIBezierPath?, extrusionDepth: CGFloat) { self.init(); (self.path, self.extrusionDepth) = (path, extrusionDepth) }
    override func measure(as o: _Measured) { let o = o as! SCNShape; (path, extrusionDepth, chamferRadius, chamferProfile, chamferMode) = (o.path, o.extrusionDepth, o.chamferRadius, o.chamferProfile, o.chamferMode) }
    override func look(_ k: String) -> Any? { switch k { case "extrusionDepth": extrusionDepth; case "chamferRadius": chamferRadius; default: super.look(k) } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "extrusionDepth": extrusionDepth = n; case "chamferRadius": chamferRadius = n; default: break } } }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) {
        guard let path else { return ([], []) }
        return Weave.solid(path.cgPath, path.flatness, path.usesEvenOddFillRule ? .evenOdd : .winding, Float(extrusionDepth), chamferRadius)
    }
}
open class SCNText: _Measured {
    open var string: Any? { didSet { anew() } }; open var extrusionDepth: CGFloat = 0 { didSet { anew() } }
    open var font: UIFont! = UIFont(name: "Helvetica", size: 36) ?? UIFont.systemFont(ofSize: 36) { didSet { anew() } }; open var flatness: CGFloat = 0.6 { didSet { anew() } }
    open var chamferRadius: CGFloat = 0 { didSet { anew() } }; open var chamferProfile: UIBezierPath? { didSet { anew() } }; open var isWrapped = false { didSet { anew() } }
    open var containerFrame = CGRect.zero { didSet { anew() } }; open var truncationMode = "none" { didSet { anew() } }; open var alignmentMode = "natural" { didSet { anew() } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(string: Any?, extrusionDepth: CGFloat) { self.init(); (self.string, self.extrusionDepth) = (string, extrusionDepth) }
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
        // Lines stand one under the other, the last one on zero.
        let lines = text.components(separatedBy: "\n"), high = font.lineHeight
        for (i, one) in lines.enumerated() { put(CTLineCreateWithAttributedString((lines.count == 1 ? all : NSAttributedString(string: one, attributes: [.font: font!])) as CFAttributedString), CGPoint(x: 0, y: CGFloat(lines.count - 1 - i) * high)) }
        return out
    }
    override func make() -> ([SCNGeometrySource], [SCNGeometryElement]) { Weave.solid(outline(), flatness, .winding, Float(extrusionDepth), chamferRadius) }
}

extension Weave {
    /// An outline with a depth: front, back, and the side all around.
    static func solid(_ path: CGPath, _ flat: CGFloat, _ rule: CGPathFillRule, _ depth: Float, _ chamfer: CGFloat) -> ([SCNGeometrySource], [SCNGeometryElement]) {
        if chamfer > 0 && depth > 0 { unready("cut edges of an outline with a depth (chamferRadius)") }
        let regions = path.flattened(threshold: max(1e-4, flat)).componentsSeparated(using: rule).map { Region($0) }, box = path.boundingBoxOfPath
        var w = Weave()
        func map(_ p: SIMD2<Float>) -> (Float, Float) { (box.width > 0 ? (p.x - Float(box.minX)) / Float(box.width) : 0, box.height > 0 ? 1 - (p.y - Float(box.minY)) / Float(box.height) : 0) }
        for front in depth > 0 ? [true, false] : [true] {
            w.part()
            for r in regions {
                let at = w.points.count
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
                    let n = V3(d.y / l, -d.x / l, 0), at = w.points.count
                    for (p, s) in [(a, far / long), (b, (far + l) / long)] { w.add(V3(p.x, p.y, depth / 2), n, s, 0); w.add(V3(p.x, p.y, -depth / 2), n, s, 1) }
                    w.face(at, at + 1, at + 2); w.face(at + 2, at + 1, at + 3)
                    far += l
                }
            } }
        }
        return w.made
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
