import SceneKit
import UIKit

// Surfaces: an app's own by lists of numbers, or a box, a ball, a plate and so on. Which corners they have is SceneKit's affair, which draws them too.

public struct MeshBuffer<Element>: Sendable where Element: Sendable {
    public enum Rate: Hashable, Sendable { case vertex, face, faceVarying }
    public let elements: [Element], indices: [UInt32]?
    public var rate: Rate
    public init(_ e: [Element]) { (elements, indices, rate) = (e, nil, .vertex) }
    public init(elements e: [Element], indices i: [UInt32]) { (elements, indices, rate) = (e, i, .faceVarying) }
    public var count: Int { elements.count }
}
extension MeshBuffer: Sequence { public func makeIterator() -> IndexingIterator<[Element]> { elements.makeIterator() } }
extension MeshBuffer: ExpressibleByArrayLiteral { public init(arrayLiteral e: Element...) { self.init(e) } }
public enum MeshBuffers {
    public typealias Positions = MeshBuffer<SIMD3<Float>>
    public typealias Normals = MeshBuffer<SIMD3<Float>>
    public typealias Tangents = MeshBuffer<SIMD3<Float>>
    public typealias TextureCoordinates = MeshBuffer<SIMD2<Float>>
    public typealias TriangleIndices = MeshBuffer<UInt32>
}
public struct MeshDescriptor: Sendable {
    public enum Primitives: Sendable { case triangles([UInt32]), trianglesAndQuads(triangles: [UInt32], quads: [UInt32]), polygons([UInt8], [UInt32]) }
    public enum Materials: Sendable { case allFaces(UInt32), perFace([UInt32]) }
    public var name: String, positions = MeshBuffers.Positions([]), normals: MeshBuffers.Normals?, tangents: MeshBuffers.Tangents?, bitangents: MeshBuffers.Tangents?, textureCoordinates: MeshBuffers.TextureCoordinates?
    public var primitives: Primitives?, materials = Materials.allFaces(0)
    public init(name n: String = "") { name = n }
    /// The corners of each triangle, and what it is made of
    fileprivate var faces: [(UInt32, [UInt32])] {
        var out: [[UInt32]] = []
        func all(_ n: Int, _ i: [UInt32]) { var k = 0; while k + n <= i.count { out.append(Array(i[k..<k + n])); k += n } }
        switch primitives {
        case .triangles(let i): all(3, i)
        case .trianglesAndQuads(let t, let q): all(3, t); all(4, q)
        case .polygons(let n, let i): var k = 0; for c in n { guard k + Int(c) <= i.count else { break }; out.append(Array(i[k..<k + Int(c)])); k += Int(c) }
        case nil: break
        }
        return out.enumerated().map { i, f in if case .perFace(let m) = materials { (i < m.count ? m[i] : 0, f) } else if case .allFaces(let m) = materials { (m, f) } else { (0, f) } }
    }
}

@MainActor @preconcurrency public final class MeshResource: Resource, Equatable {
    /// A surface as SceneKit has it, one element for each material
    private(set) var shape: SCNGeometry { get { look(); return drawn } set { drawn = newValue } }
    private var drawn: SCNGeometry, seen = 0
    /// Whose memory it shows
    public private(set) var lowLevelMesh: LowLevelMesh?
    private func look() { if let m = lowLevelMesh, m.changes != seen { (seen, drawn, room) = (m.changes, m.shape, m.room) } }
    init(low m: LowLevelMesh) { (drawn, lowLevelMesh, seen, room, expectedMaterialCount) = (m.shape, m, m.changes, m.room, (m.parts.map(\.materialIndex).max() ?? 0) + 1) }
    public func replace(with m: LowLevelMesh) throws { take(MeshResource(low: m)) }
    private var room: BoundingBox
    public private(set) var bounds: BoundingBox { get { look(); return room } set { room = newValue } }
    public private(set) var expectedMaterialCount: Int
    private(set) var joints: [String] = [], stands: [Transform] = []
    public nonisolated static func == (a: MeshResource, b: MeshResource) -> Bool { a === b }

    init(_ g: SCNGeometry, at p: SIMD3<Float> = SIMD3(), count: Int = 1) {
        let b = g.boundingBox
        drawn = g
        room = BoundingBox(min: SIMD3(Float(b.min.x), Float(b.min.y), Float(b.min.z)), max: SIMD3(Float(b.max.x), Float(b.max.y), Float(b.max.z)))
        expectedMaterialCount = count
    }

    // MARK: Those that one asks for by their measures

    /// A surface of SceneKit's moved to where RealityKit has it
    private static func moved(_ g: SCNGeometry, _ m: simd_float4x4, count: Int = 1) -> MeshResource {
        let p = Self.numbers(g, .vertex).map { m.point($0.three) }, n = Self.numbers(g, .normal).map { m.normal($0.three) }, t = Self.numbers(g, .texcoord).map { SIMD2($0.x, $0.y) }
        return MeshResource(made(p, n, t, g.elements), count: count)
    }
    private static func numbers(_ g: SCNGeometry, _ s: SCNGeometrySource.Semantic) -> [SIMD4<Float>] {
        guard let from = g.sources(for: s).first else { return [] }
        return from.data.withUnsafeBytes { b in (0..<from.vectorCount).map { i in var v = SIMD4<Float>(); for k in 0..<min(4, from.componentsPerVector) { v[k] = b.loadUnaligned(fromByteOffset: from.dataOffset + i * from.dataStride + k * 4, as: Float.self) }; return v } }
    }
    private static func made(_ p: [SIMD3<Float>], _ n: [SIMD3<Float>], _ t: [SIMD2<Float>], _ e: [SCNGeometryElement]) -> SCNGeometry {
        var s = [SCNGeometrySource(vertices: p.map { SCNVector3($0.x, $0.y, $0.z) })]
        if !n.isEmpty { s.append(SCNGeometrySource(normals: n.map { SCNVector3($0.x, $0.y, $0.z) })) }
        // A picture's first row is its lowest here.
        if !t.isEmpty { s.append(SCNGeometrySource(textureCoordinates: t.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) })) }
        return SCNGeometry(sources: s, elements: e)
    }
    public static func generateBox(size: Float, cornerRadius: Float = 0) -> MeshResource { generateBox(size: SIMD3(repeating: size), cornerRadius: cornerRadius) }
    public static func generateBox(size s: SIMD3<Float>, cornerRadius: Float = 0) -> MeshResource { generateBox(width: s.x, height: s.y, depth: s.z, cornerRadius: cornerRadius) }
    public static func generateBox(size s: SIMD3<Float>, majorCornerRadius: Float, minorCornerRadius: Float) -> MeshResource { unready("a box with two kinds of round corners (RealityKit)") }
    public static func generateBox(width w: Float, height h: Float, depth d: Float, cornerRadius r: Float = 0, splitFaces: Bool = false) -> MeshResource {
        let b = SCNBox(width: CGFloat(w), height: CGFloat(h), length: CGFloat(d), chamferRadius: CGFloat(min(r, min(w, h, d) / 2)))
        return MeshResource(b, count: splitFaces ? 6 : 1)
    }
    public static func generateSphere(radius r: Float) -> MeshResource { MeshResource(SCNSphere(radius: CGFloat(r))) }
    /// Upright, looking forward
    public static func generatePlane(width w: Float, height h: Float, cornerRadius r: Float = 0) -> MeshResource { let p = SCNPlane(width: CGFloat(w), height: CGFloat(h)); p.cornerRadius = CGFloat(r); return MeshResource(p) }
    /// Lying, looking up
    public static func generatePlane(width w: Float, depth d: Float, cornerRadius r: Float = 0) -> MeshResource {
        let p = SCNPlane(width: CGFloat(w), height: CGFloat(d)); p.cornerRadius = CGFloat(r)
        return moved(p, simd_float4x4(SIMD4(1, 0, 0, 0), SIMD4(0, 0, -1, 0), SIMD4(0, 1, 0, 0), SIMD4(0, 0, 0, 1)))
    }
    public static func generateCylinder(height h: Float, radius r: Float) -> MeshResource { MeshResource(SCNCylinder(radius: CGFloat(r), height: CGFloat(h))) }
    public static func generateCone(height h: Float, radius r: Float) -> MeshResource { MeshResource(SCNCone(topRadius: 0, bottomRadius: CGFloat(r), height: CGFloat(h))) }
    /// An outline with a depth; its middle is that of the depth.
    public static func generateText(_ s: String, extrusionDepth d: Float = 0.25, font f: MeshResource.Font = .systemFont(ofSize: MeshResource.Font.systemFontSize), containerFrame c: CGRect = .zero, alignment a: CTTextAlignment = .left, lineBreakMode m: CTLineBreakMode = .byTruncatingTail) -> MeshResource {
        let t = SCNText(string: s, extrusionDepth: CGFloat(d))
        t.font = f
        if c != .zero { t.containerFrame = c; t.isWrapped = true; t.alignmentMode = (a == .center ? CATextLayerAlignmentMode.center : a == .right ? .right : .left).rawValue }
        return MeshResource(t)
    }
    public typealias Font = UIFont

    // MARK: An app's own

    public static func generate(from all: [MeshDescriptor]) throws -> MeshResource {
        var p: [SIMD3<Float>] = [], n: [SIMD3<Float>] = [], t: [SIMD2<Float>] = [], parts: [UInt32: [UInt32]] = [:], hasPicture = false
        for d in all {
            let faces = d.faces, last = UInt32(d.positions.elements.count)
            guard faces.allSatisfy({ $0.1.allSatisfy { $0 < last } }) else { throw ResourceError.broken(d.name) }
            // What is given for each corner of each face keeps its corners apart; so does a surface that has to find out by itself which way it looks.
            let isLoose = d.normals?.rate == .faceVarying || d.textureCoordinates?.rate == .faceVarying || d.positions.rate == .faceVarying
            var k = 0
            func at<E>(_ b: MeshBuffer<E>?, _ corner: UInt32, _ place: Int) -> E? { guard let b else { return nil }; if let i = b.indices { return place < i.count ? b.elements[Int(i[place])] : nil }; return Int(corner) < b.elements.count ? b.elements[Int(corner)] : nil }
            let base = UInt32(p.count)
            var own: [SIMD3<Float>] = []
            if d.normals == nil {
                own = [SIMD3<Float>](repeating: SIMD3(), count: Int(last))
                for (_, f) in faces where f.count > 2 { let a = d.positions.elements[Int(f[0])], v = simd_cross(d.positions.elements[Int(f[1])] - a, d.positions.elements[Int(f[2])] - a); for c in f { own[Int(c)] += v } }
                own = own.map { length($0) > 0 ? simd_normalize($0) : SIMD3(0, 1, 0) }
            }
            if !isLoose {
                p += d.positions.elements
                n += d.normals?.elements ?? own
                if let c = d.textureCoordinates { hasPicture = true; t += c.elements }
                while n.count < p.count { n.append(SIMD3(0, 1, 0)) }
            }
            while t.count < (isLoose ? Int(base) : p.count) { t.append(SIMD2()) }
            for (m, f) in faces {
                let first = isLoose ? UInt32(p.count) : 0
                if isLoose { for c in f { p.append(d.positions.elements[Int(c)]); n.append(at(d.normals, c, k) ?? own[Int(c)]); if let q = at(d.textureCoordinates, c, k) { hasPicture = true; t.append(q) } else { t.append(SIMD2()) }; k += 1 } }
                let c: [UInt32] = isLoose ? f.indices.map { first + UInt32($0) } : f.map { base + $0 }
                for i in 1..<max(1, c.count - 1) { parts[m, default: []] += [c[0], c[i], c[i + 1]] }
            }
        }
        let count = Int(parts.keys.max() ?? 0) + 1
        return MeshResource(made(p, n, hasPicture ? t : [], (0..<UInt32(count)).map { SCNGeometryElement(indices: parts[$0] ?? [], primitiveType: .triangles) }), count: count)
    }
    public static func generateAsync(from all: [MeshDescriptor]) -> LoadRequest<MeshResource> { LoadRequest { try generate(from: all) } }
    public convenience init(from all: [MeshDescriptor]) async throws { let m = try Self.generate(from: all); self.init(m.shape, count: m.expectedMaterialCount) }

    /// An outline that is given a depth, or stays flat
    public struct ShapeExtrusionOptions: Sendable {
        public enum ExtrusionMethod: Sendable { case linear(depth: Float), traceTransforms([simd_float4x4]), tracePositions([SIMD3<Float>]) }
        public enum ChamferMode: Sendable { case front, back, both }
        public struct MaterialAssignment: Sendable { public var front: UInt32, back: UInt32, extrusion: UInt32, frontChamfer: UInt32, backChamfer: UInt32; public init(front: UInt32 = 0, back: UInt32 = 0, extrusion: UInt32 = 0, frontChamfer: UInt32 = 0, backChamfer: UInt32 = 0) { (self.front, self.back, self.extrusion, self.frontChamfer, self.backChamfer) = (front, back, extrusion, frontChamfer, backChamfer) } }
        public var chamferMode = ChamferMode.both, chamferRadius: Float = 0, extrusionMethod = ExtrusionMethod.linear(depth: 1), materialAssignment = MaterialAssignment()
        public init() {}
    }
    static func drawn(_ p: CGPath, _ o: ShapeExtrusionOptions) -> MeshResource {
        guard case .linear(let d) = o.extrusionMethod else { unready("an outline of RealityKit's that is drawn along a way") }
        if o.chamferRadius > 0 { unready("an outline of RealityKit's with cut edges") }
        let m = o.materialAssignment
        if [m.front, m.back, m.extrusion, m.frontChamfer, m.backChamfer].contains(where: { $0 != 0 }) { unready("an outline of RealityKit's with several materials") }
        return MeshResource(SCNShape(path: UIBezierPath(cgPath: p), extrusionDepth: CGFloat(d)))
    }
    // MARK: Its numbers

    /// Things that are found by their names
    public struct Named<Element: Identifiable & Sendable>: Collection, ExpressibleByArrayLiteral, Sendable where Element.ID == String {
        private var all: [Element] = []
        public init() {}
        public init<S: Sequence>(_ s: S) where S.Element == Element { for e in s { insert(e) } }
        public init(arrayLiteral e: Element...) { self.init(e) }
        public var startIndex: Int { 0 }
        public var endIndex: Int { all.count }
        public func index(after i: Int) -> Int { i + 1 }
        public subscript(i: Int) -> Element { all[i] }
        public subscript(id: String) -> Element? { get { all.first { $0.id == id } } set { all.removeAll { $0.id == id }; if let newValue { all.append(newValue) } } }
        @discardableResult public mutating func insert(_ e: Element) -> (inserted: Bool, memberAfterInsert: Element) { if let was = self[e.id] { return (false, was) }; all.append(e); return (true, e) }
        @discardableResult public mutating func update(_ e: Element) -> Element? { let was = self[e.id]; if let i = all.firstIndex(where: { $0.id == e.id }) { all[i] = e } else { all.append(e) }; return was }
        @discardableResult public mutating func remove(id: String) -> Element? { let was = self[id]; self[id] = nil; return was }
        public mutating func removeAll() { all = [] }
    }
    public struct Part: Identifiable, Sendable {
        public let id: String
        public var materialIndex: Int, positions = MeshBuffers.Positions([]), normals: MeshBuffers.Normals?, tangents: MeshBuffers.Tangents?, bitangents: MeshBuffers.Tangents?, textureCoordinates: MeshBuffers.TextureCoordinates?, triangleIndices: MeshBuffers.TriangleIndices?
        public init(id: String, materialIndex: Int) { (self.id, self.materialIndex) = (id, materialIndex) }
    }
    public struct Model: Identifiable, Sendable { public let id: String; public var parts: Named<Part>; public init(id: String, parts: [Part]) { (self.id, self.parts) = (id, Named(parts)) } }
    public struct Instance: Identifiable, Sendable { public let id: String; public var model: String, transform: float4x4; public init(id: String, model: String, at m: float4x4 = matrix_identity_float4x4) { (self.id, self.model, transform) = (id, model, m) } }
    public struct Contents: Sendable { public var models = Named<Model>(), instances = Named<Instance>(); public init() {} }
    public var contents: Contents {
        let p = Self.numbers(shape, .vertex).map(\.three), n = Self.numbers(shape, .normal).map(\.three), t = Self.numbers(shape, .texcoord).map { SIMD2($0.x, $0.y) }
        var c = Contents()
        c.models.insert(Model(id: "MeshModel", parts: shape.elements.enumerated().map { i, e in
            // Only the corners that it has
            var places: [Int: UInt32] = [:], own: [Int] = [], all: [UInt32] = []
            for k in Self.corners(e) { if let at = places[k] { all.append(at) } else { places[k] = UInt32(own.count); all.append(UInt32(own.count)); own.append(k) } }
            var part = Part(id: "MeshPart\(i)", materialIndex: expectedMaterialCount > 1 ? i : 0)
            part.positions = MeshBuffer(own.map { p[$0] })
            if !n.isEmpty { part.normals = MeshBuffer(own.map { n[$0] }) }
            if !t.isEmpty { part.textureCoordinates = MeshBuffer(own.map { t[$0] }) }
            part.triangleIndices = MeshBuffer(all)
            return part
        }))
        c.instances.insert(Instance(id: "MeshModel-0", model: "MeshModel"))
        return c
    }
    private static func corners(_ e: SCNGeometryElement) -> [Int] {
        guard e.primitiveType == .triangles else { return [] }
        return e.data.withUnsafeBytes { b in (0..<e.primitiveCount * 3).map { i in switch e.bytesPerIndex { case 1: Int(b[i]); case 2: Int(b.loadUnaligned(fromByteOffset: i * 2, as: UInt16.self)); case 4: Int(b.loadUnaligned(fromByteOffset: i * 4, as: UInt32.self)); default: i } } }
    }
    public static func generate(from c: Contents) throws -> MeshResource {
        try generate(from: (c.instances.isEmpty ? c.models.map { Instance(id: $0.id, model: $0.id) } : Array(c.instances)).flatMap { one in
            guard let m = c.models[one.model] else { throw ResourceError.broken(one.model) }
            return m.parts.map { p in
                var d = MeshDescriptor(name: p.id)
                d.positions = MeshBuffer(p.positions.elements.map { one.transform.point($0) })
                if let n = p.normals { d.normals = MeshBuffer(n.elements.map { one.transform.normal($0) }) }
                (d.textureCoordinates, d.materials) = (p.textureCoordinates, .allFaces(UInt32(p.materialIndex)))
                d.primitives = .triangles(p.triangleIndices?.elements ?? (0..<UInt32(p.positions.count)).map { $0 })
                return d
            }
        })
    }
    public convenience init(from c: Contents) async throws { let m = try Self.generate(from: c); self.init(m.shape, count: m.expectedMaterialCount) }
    public func replace(with c: Contents) throws { take(try Self.generate(from: c)) }
    public func replace(with all: [MeshDescriptor]) throws { take(try Self.generate(from: all)) }
    private func take(_ m: MeshResource) { (shape, bounds, expectedMaterialCount, known, lowLevelMesh, seen) = (m.shape, m.bounds, m.expectedMaterialCount, nil, m.lowLevelMesh, m.seen); Systems.stir() }

    /// The corners of its triangles, three by three
    var triangles: [SIMD3<Float>] {
        if let known { return known }
        let p = Self.numbers(shape, .vertex).map(\.three), all = shape.elements.flatMap(Self.corners).map { p[$0] }
        known = all
        return all
    }
    private var known: [SIMD3<Float>]?
}
