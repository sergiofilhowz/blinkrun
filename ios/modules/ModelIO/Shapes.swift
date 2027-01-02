import Foundation

// Meshes that are said by their measures. An extent is how far a shape goes from end to end.

private struct Made {
    var p: [vector_float3] = [], n: [vector_float3] = [], t: [vector_float2] = [], faces: [[UInt32]] = []
    /// Squares between `u` by `v` places, which `at` says
    mutating func sheet(_ u: Int, _ v: Int, turned: Bool = false, _ at: (Float, Float) -> (vector_float3, vector_float3)) {
        let from = UInt32(p.count), row = UInt32(u + 1)
        for j in 0...v { for i in 0...u { let (s, t) = (Float(i) / Float(u), Float(j) / Float(v)), (a, b) = at(s, t); p.append(a); n.append(b); self.t.append(vector_float2(s, t)) } }
        for j in 0..<UInt32(v) { for i in 0..<UInt32(u) { let a = from + j * row + i, f = [a, a + 1, a + row + 1, a + row]; faces.append(turned ? f.reversed() : f) } }
    }
    /// A round lid
    mutating func lid(_ r: vector_float2, _ y: Float, _ u: Int, up: Bool) {
        let from = UInt32(p.count), d: vector_float3 = [0, up ? 1 : -1, 0]
        p.append([0, y, 0]); n.append(d); t.append([0.5, 0.5])
        for i in 0...u { let a = Float(i) / Float(u) * 2 * .pi; p.append([r.x * sin(a), y, r.y * cos(a)]); n.append(d); t.append([0.5 + sin(a) / 2, 0.5 + cos(a) / 2]) }
        for i in 1...UInt32(u) { faces.append(up ? [from, from + i, from + i + 1] : [from, from + i + 1, from + i]) }
    }
    /// What lies in one place is no square.
    func mesh(_ g: MDLGeometryType, _ inward: Bool, _ a: (any MDLMeshBufferAllocator)?, _ name: String) -> MDLMesh {
        let a = a ?? MDLMeshBufferDataAllocator(), all: [[UInt32]] = faces.compactMap { f in var out: [UInt32] = []; for i in f where !out.contains(where: { p[Int($0)] == p[Int(i)] }) { out.append(i) }; return out.count < 3 ? nil : inward ? out.reversed() : out }
        let s: MDLSubmesh = switch g {
        case .quads where all.allSatisfy { $0.count == 4 }: MDLSubmesh(name: name, Array(all.joined()), .uInt32, .quads, nil, a)
        case .quads, .variableTopology: MDLSubmesh(name: name, faces: all, nil, a, always: true)
        case .lines: MDLSubmesh(name: name, all.flatMap { f in f.indices.flatMap { [f[$0], f[($0 + 1) % f.count]] } }, .uInt32, .lines, nil, a)
        case .points: MDLSubmesh(name: name, (0..<UInt32(p.count)).map { $0 }, .uInt32, .points, nil, a)
        default: MDLSubmesh(name: name, MDLSubmesh.cut(all), .uInt32, .triangles, nil, a)
        }
        s.material = MDLMaterial(name: "material", scatteringFunction: MDLScatteringFunction())
        return MDLMesh(p, inward ? n.map { -$0 } : n, t, [s], a, name)
    }
}
private func whole(_ n: UInt32) -> Int { max(1, Int(n)) }
extension MDLMesh {
    private convenience init(_ m: MDLMesh) { self.init(vertexBuffers: m.vertexBuffers, vertexCount: m.vertexCount, descriptor: m.vertexDescriptor, submeshes: m.parts); name = m.name }
    public convenience init(boxWithExtent e: vector_float3, segments s: vector_uint3, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) { self.init(MDLMesh.newBox(withDimensions: e, segments: s, geometryType: geometryType, inwardNormals: inwardNormals, allocator: allocator)) }
    public convenience init(sphereWithExtent e: vector_float3, segments s: vector_uint2, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) { self.init(MDLMesh.newEllipsoid(withRadii: e / 2, radialSegments: Int(s.x), verticalSegments: Int(s.y), geometryType: geometryType, inwardNormals: inwardNormals, hemisphere: false, allocator: allocator)) }
    public convenience init(hemisphereWithExtent e: vector_float3, segments s: vector_uint2, inwardNormals: Bool, cap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
        var m = Made()
        m.ball(e / 2, whole(s.x), whole(s.y), half: true)
        if cap { m.lid([e.x / 2, e.z / 2], 0, whole(s.x), up: false) }
        self.init(m.mesh(geometryType, inwardNormals, allocator, "hemisphere"))
    }
    public convenience init(cylinderWithExtent e: vector_float3, segments s: vector_uint2, inwardNormals: Bool, topCap: Bool, bottomCap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
        var m = Made()
        m.wall([e.x / 2, e.z / 2], [e.x / 2, e.z / 2], -e.y / 2, e.y / 2, whole(s.x), whole(s.y))
        if topCap { m.lid([e.x / 2, e.z / 2], e.y / 2, whole(s.x), up: true) }
        if bottomCap { m.lid([e.x / 2, e.z / 2], -e.y / 2, whole(s.x), up: false) }
        self.init(m.mesh(geometryType, inwardNormals, allocator, "cylinder"))
    }
    public convenience init(coneWithExtent e: vector_float3, segments s: vector_uint2, inwardNormals: Bool, cap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
        var m = Made()
        m.wall([e.x / 2, e.z / 2], [0, 0], -e.y / 2, e.y / 2, whole(s.x), whole(s.y))
        if cap { m.lid([e.x / 2, e.z / 2], -e.y / 2, whole(s.x), up: false) }
        self.init(m.mesh(geometryType, inwardNormals, allocator, "cone"))
    }
    public convenience init(capsuleWithExtent e: vector_float3, cylinderSegments s: vector_uint2, hemisphereSegments: Int32, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
        var m = Made()
        let r = vector_float2(e.x / 2, e.z / 2), h = max(0, e.y / 2 - r.x)
        m.ball([r.x, r.x, r.y], whole(s.x), whole(UInt32(max(1, hemisphereSegments))), half: true, up: h)
        m.wall(r, r, -h, h, whole(s.x), whole(s.y))
        m.ball([r.x, r.x, r.y], whole(s.x), whole(UInt32(max(1, hemisphereSegments))), half: true, up: -h, below: true)
        self.init(m.mesh(geometryType, inwardNormals, allocator, "capsule"))
    }
    public convenience init(planeWithExtent e: vector_float3, segments s: vector_uint2, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
        var m = Made()
        // It lies in the two ways in which it has an extent.
        let (u, v): (vector_float3, vector_float3) = e.z != 0 && e.y == 0 ? ([e.x, 0, 0], [0, 0, -e.z]) : e.x == 0 ? ([0, 0, -e.z], [0, e.y, 0]) : ([e.x, 0, 0], [0, e.y, 0]), n = simd_normalize(simd_cross(u, v))
        m.sheet(whole(s.x), whole(s.y)) { a, b in (u * (a - 0.5) + v * (b - 0.5), n) }
        self.init(m.mesh(geometryType, false, allocator, "plane"))
    }
    public convenience init(icosahedronWithExtent e: vector_float3, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
        var m = Made()
        let g: Float = (1 + Float(5).squareRoot()) / 2
        for p: vector_float3 in [[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]] {
            let d = simd_normalize(p)
            m.p.append(d * e / 2); m.n.append(d); m.t.append([0.5 + atan2(d.x, d.z) / (2 * .pi), 0.5 + asin(d.y) / .pi])
        }
        m.faces = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
        self.init(m.mesh(geometryType, inwardNormals, allocator, "icosahedron"))
    }
    public convenience init(meshBySubdividingMesh m: MDLMesh, submeshIndex: Int, subdivisionLevels: UInt32, allocator: (any MDLMeshBufferAllocator)?) { unready("a mesh that Model I/O makes finer") }

    public class func newBox(withDimensions e: vector_float3, segments s: vector_uint3, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)?) -> Self {
        var m = Made()
        let h = e / 2, (a, b, c) = (whole(s.x), whole(s.y), whole(s.z))
        for (n, u, v, i, j) in [([0, 0, 1], [1, 0, 0], [0, 1, 0], a, b), ([0, 0, -1], [-1, 0, 0], [0, 1, 0], a, b), ([1, 0, 0], [0, 0, -1], [0, 1, 0], c, b), ([-1, 0, 0], [0, 0, 1], [0, 1, 0], c, b), ([0, 1, 0], [1, 0, 0], [0, 0, -1], a, c), ([0, -1, 0], [1, 0, 0], [0, 0, 1], a, c)] as [(vector_float3, vector_float3, vector_float3, Int, Int)] {
            m.sheet(i, j) { x, y in ((n + u * (2 * x - 1) + v * (2 * y - 1)) * h, n) }
        }
        return m.mesh(geometryType, inwardNormals, allocator, "box") as! Self
    }
    public class func newEllipsoid(withRadii r: vector_float3, radialSegments: Int, verticalSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, hemisphere: Bool, allocator: (any MDLMeshBufferAllocator)?) -> Self {
        var m = Made()
        m.ball(r, max(3, radialSegments), max(2, verticalSegments), half: hemisphere)
        return m.mesh(geometryType, inwardNormals, allocator, hemisphere ? "hemisphere" : "sphere") as! Self
    }
    public class func newCylinder(withHeight h: Float, radii r: vector_float2, radialSegments: Int, verticalSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)?) -> Self { MDLMesh(cylinderWithExtent: [2 * r.x, h, 2 * r.y], segments: [UInt32(radialSegments), UInt32(verticalSegments)], inwardNormals: inwardNormals, topCap: true, bottomCap: true, geometryType: geometryType, allocator: allocator) as! Self }
    public class func newEllipticalCone(withHeight h: Float, radii r: vector_float2, radialSegments: Int, verticalSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)?) -> Self { MDLMesh(coneWithExtent: [2 * r.x, h, 2 * r.y], segments: [UInt32(radialSegments), UInt32(verticalSegments)], inwardNormals: inwardNormals, cap: true, geometryType: geometryType, allocator: allocator) as! Self }
    public class func newPlane(withDimensions d: vector_float2, segments: vector_uint2, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) -> Self { MDLMesh(planeWithExtent: [d.x, 0, d.y], segments: segments, geometryType: geometryType, allocator: allocator) as! Self }
    public class func newIcosahedron(withRadius r: Float, inwardNormals: Bool, geometryType: MDLGeometryType = .triangles, allocator: (any MDLMeshBufferAllocator)?) -> Self { MDLMesh(icosahedronWithExtent: vector_float3(repeating: 2 * r), inwardNormals: inwardNormals, geometryType: geometryType, allocator: allocator) as! Self }
}
extension Made {
    mutating func ball(_ r: vector_float3, _ u: Int, _ v: Int, half: Bool, up: Float = 0, below: Bool = false) {
        sheet(u, v) { s, t in
            // From its foot to its top
            let b: Float = below ? -.pi / 2 * (1 - t) : half ? .pi / 2 * t : .pi * (t - 0.5), a = 2 * .pi * s, d = vector_float3(cos(b) * sin(a), sin(b), cos(b) * cos(a))
            return (t == 1 && !below ? [0, r.y + up, 0] : t == 0 && (below || !half) ? [0, up - r.y, 0] : d * r + [0, up, 0], simd_normalize(d / r))
        }
    }
    mutating func wall(_ low: vector_float2, _ high: vector_float2, _ from: Float, _ to: Float, _ u: Int, _ v: Int) {
        let slope = (low.x - high.x) / max(to - from, .leastNormalMagnitude)
        sheet(u, v) { s, t in let a = 2 * Float.pi * s, r = low + (high - low) * t; return ([r.x * sin(a), from + (to - from) * t, r.y * cos(a)], simd_normalize([sin(a), slope, cos(a)])) }
    }
}
