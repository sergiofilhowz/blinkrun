import Foundation

// A mesh: what its corners have, and which of them make its faces.

open class MDLSubmeshTopology: NSObject {
    open var faceTopology: (any MDLMeshBuffer)?, faceCount = 0
    open var vertexCreaseIndices: (any MDLMeshBuffer)?, vertexCreases: (any MDLMeshBuffer)?, vertexCreaseCount = 0
    open var edgeCreaseIndices: (any MDLMeshBuffer)?, edgeCreases: (any MDLMeshBuffer)?, edgeCreaseCount = 0
    open var holes: (any MDLMeshBuffer)?, holeCount = 0
    public override init() {}
    public init(submesh s: MDLSubmesh) { super.init(); if let t = s.topology { (faceTopology, faceCount) = (t.faceTopology, t.faceCount) } else { let n = s.faces; (faceTopology, faceCount) = (MDLMeshBufferData(type: .custom, data: Data(n.map { UInt8($0.count) })), n.count) } }
}
open class MDLSubmesh: NSObject, MDLNamed {
    open var name: String, material: MDLMaterial?, topology: MDLSubmeshTopology?
    public let indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType
    public init(name: String, indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial?, topology: MDLSubmeshTopology?) {
        (self.name, self.indexBuffer, self.indexCount, self.indexType, self.geometryType, self.material, self.topology) = (name, indexBuffer, indexCount, indexType, geometryType, material, topology)
    }
    public convenience init(name: String, indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial?) { self.init(name: name, indexBuffer: indexBuffer, indexCount: indexCount, indexType: indexType, geometryType: geometryType, material: material, topology: nil) }
    public convenience init(indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial?) { self.init(name: "", indexBuffer: indexBuffer, indexCount: indexCount, indexType: indexType, geometryType: geometryType, material: material, topology: nil) }
    /// The same faces, said in another way: strips and faces with many corners can be taken apart, not put together.
    public convenience init?(mdlSubmesh s: MDLSubmesh, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType) {
        if geometryType == s.geometryType { self.init(name: s.name, indexBuffer: s.indexBuffer(asIndexType: indexType), indexCount: s.indexCount, indexType: indexType, geometryType: geometryType, material: s.material, topology: s.topology); return }
        let f = s.faces
        switch geometryType {
        case .triangles: self.init(name: s.name, Self.cut(f), indexType, .triangles, s.material, s.indexBuffer.allocator)
        case .points: self.init(name: s.name, Array(Set(f.joined())).sorted(), indexType, .points, s.material, s.indexBuffer.allocator)
        case .lines: self.init(name: s.name, f.flatMap { f in f.indices.flatMap { [f[$0], f[($0 + 1) % f.count]] } }, indexType, .lines, s.material, s.indexBuffer.allocator)
        case .variableTopology: self.init(name: s.name, faces: f, s.material, s.indexBuffer.allocator, always: true)
        default: if f.allSatisfy({ $0.count == 4 }), geometryType == .quads { self.init(name: s.name, Array(f.joined()), indexType, .quads, s.material, s.indexBuffer.allocator) } else { return nil }
        }
    }
    convenience init(name: String, _ n: [UInt32], _ t: MDLIndexBitDepth, _ g: MDLGeometryType, _ m: MDLMaterial?, _ a: any MDLMeshBufferAllocator) { self.init(name: name, indexBuffer: a.newBuffer(with: Self.data(n, t), type: .index), indexCount: n.count, indexType: t, geometryType: g, material: m, topology: nil) }
    /// Triangles or squares where all are, and else each face with as many corners as it has
    convenience init(name: String, faces f: [[UInt32]], _ m: MDLMaterial?, _ a: any MDLMeshBufferAllocator, always: Bool = false) {
        let n = Array(f.joined())
        if !always, f.allSatisfy({ $0.count == 3 }) { self.init(name: name, n, .uInt32, .triangles, m, a); return }
        let t = MDLSubmeshTopology()
        (t.faceCount, t.faceTopology) = (f.count, a.newBuffer(with: Data(f.map { UInt8(min(255, $0.count)) }), type: .index))
        self.init(name: name, indexBuffer: a.newBuffer(with: Self.data(n, .uInt32), type: .index), indexCount: n.count, indexType: .uInt32, geometryType: .variableTopology, material: m, topology: t)
    }
    static func data(_ n: [UInt32], _ t: MDLIndexBitDepth) -> Data { switch t { case .uInt8: Data(n.map { UInt8(truncatingIfNeeded: $0) }); case .uInt16: n.map { UInt16(truncatingIfNeeded: $0) }.withUnsafeBytes { Data($0) }; default: n.withUnsafeBytes { Data($0) } } }
    static func cut(_ f: [[UInt32]]) -> [UInt32] { f.flatMap { f in f.count < 3 ? [] : (1..<f.count - 1).flatMap { [f[0], f[$0], f[$0 + 1]] } } }
    var numbers: [UInt32] {
        let m = indexBuffer.map(), b = m.bytes, n = min(indexCount, indexBuffer.length / max(1, Int(indexType.rawValue) / 8))
        return switch indexType { case .uInt8: (0..<n).map { UInt32((b + $0).load(as: UInt8.self)) }; case .uInt16: (0..<n).map { UInt32((b + 2 * $0).loadUnaligned(as: UInt16.self)) }; case .uInt32: (0..<n).map { (b + 4 * $0).loadUnaligned(as: UInt32.self) }; default: [] }
    }
    /// Each with its corners
    var faces: [[UInt32]] {
        let n = numbers
        func each(_ k: Int) -> [[UInt32]] { stride(from: 0, to: n.count / k * k, by: k).map { Array(n[$0..<$0 + k]) } }
        switch geometryType {
        case .points: return each(1)
        case .lines: return each(2)
        case .triangles: return each(3)
        case .quads: return each(4)
        case .triangleStrips: return n.count < 3 ? [] : (0..<n.count - 2).map { $0 % 2 == 0 ? [n[$0], n[$0 + 1], n[$0 + 2]] : [n[$0 + 1], n[$0], n[$0 + 2]] }
        case .variableTopology:
            guard let t = topology, let b = t.faceTopology else { return [] }
            let m = b.map()
            var at = 0, out: [[UInt32]] = []
            for i in 0..<min(t.faceCount, b.length) { let k = Int((m.bytes + i).load(as: UInt8.self)); if at + k > n.count { break }; out.append(Array(n[at..<at + k])); at += k }
            return out
        }
    }
    open func indexBuffer(asIndexType t: MDLIndexBitDepth) -> any MDLMeshBuffer { t == indexType ? indexBuffer : indexBuffer.allocator.newBuffer(with: Self.data(numbers, t), type: .index) }
}

open class MDLMesh: MDLObject {
    public private(set) var vertexCount = 0
    open var vertexBuffers: [any MDLMeshBuffer] = [], submeshes: NSMutableArray? = NSMutableArray()
    public let allocator: any MDLMeshBufferAllocator
    private var laid = MDLVertexDescriptor()
    /// Another one lays the numbers of the corners out anew.
    open var vertexDescriptor: MDLVertexDescriptor {
        get { laid }
        set {
            let d = MDLVertexDescriptor(vertexDescriptor: newValue)
            lay(d, d.used.map { a in let old = vertexAttributeData(forAttributeNamed: a.name); return (a, (0..<vertexCount).map { old?.value($0) ?? a.initializationValue }) })
        }
    }
    public override convenience init() { self.init(bufferAllocator: nil) }
    public init(bufferAllocator: (any MDLMeshBufferAllocator)?) { allocator = bufferAllocator ?? MDLMeshBufferDataAllocator(); super.init() }
    public convenience init(vertexBuffer: any MDLMeshBuffer, vertexCount: Int, descriptor: MDLVertexDescriptor, submeshes: [MDLSubmesh]) { self.init(vertexBuffers: [vertexBuffer], vertexCount: vertexCount, descriptor: descriptor, submeshes: submeshes) }
    public init(vertexBuffers: [any MDLMeshBuffer], vertexCount n: Int, descriptor: MDLVertexDescriptor, submeshes: [MDLSubmesh]) {
        allocator = vertexBuffers.first?.allocator ?? MDLMeshBufferDataAllocator()
        super.init()
        (self.vertexBuffers, vertexCount, laid, self.submeshes) = (vertexBuffers, n, MDLVertexDescriptor(vertexDescriptor: descriptor), NSMutableArray(array: submeshes))
    }
    /// Corners that stand one after the other, in one buffer
    convenience init(_ p: [vector_float3], _ n: [vector_float3]?, _ t: [vector_float2]?, colors: [vector_float4]? = nil, colorFormat: MDLVertexFormat = .float4, _ s: [MDLSubmesh], _ a: (any MDLMeshBufferAllocator)?, _ name: String) {
        self.init(bufferAllocator: a)
        let d = MDLVertexDescriptor()
        var all: [(MDLVertexAttribute, [SIMD4<Float>])] = []
        func put(_ name: String, _ f: MDLVertexFormat, _ v: [SIMD4<Float>]) { let a = MDLVertexAttribute(name: name, format: f, offset: 0, bufferIndex: 0); d.attributes[all.count] = a; all.append((a, v)) }
        put(MDLVertexAttributePosition, .float3, p.map { SIMD4($0, 1) })
        if let n { put(MDLVertexAttributeNormal, .float3, n.map { SIMD4($0, 0) }) }
        if let t { put(MDLVertexAttributeTextureCoordinate, .float2, t.map { SIMD4($0.x, $0.y, 0, 1) }) }
        if let colors { put(MDLVertexAttributeColor, colorFormat, colors) }
        d.setPackedOffsets(); d.setPackedStrides()
        vertexCount = p.count
        lay(d, all)
        submeshes = NSMutableArray(array: s)
        self.name = name
    }
    private func lay(_ d: MDLVertexDescriptor, _ all: [(MDLVertexAttribute, [SIMD4<Float>])]) {
        let n = (all.map(\.0.bufferIndex).max() ?? -1) + 1
        for (a, _) in all where d.stride(a.bufferIndex) == 0 { (d.layouts[a.bufferIndex] as! MDLVertexBufferLayout).stride = all.filter { $0.0.bufferIndex == a.bufferIndex }.map { $0.0.offset + $0.0.format.size }.max() ?? 0 }
        let fresh = (0..<n).map { allocator.newBuffer(d.stride($0) * vertexCount, type: .vertex) }
        for (a, v) in all { let m = fresh[a.bufferIndex].map(), s = d.stride(a.bufferIndex); for i in 0..<min(v.count, vertexCount) { a.format.write(v[i], m.bytes + i * s + a.offset) } }
        (vertexBuffers, laid) = (fresh, d)
    }

    open func vertexAttributeData(forAttributeNamed n: String) -> MDLVertexAttributeData? {
        guard let a = laid.attributeNamed(n), a.bufferIndex < vertexBuffers.count else { return nil }
        let b = vertexBuffers[a.bufferIndex]
        return MDLVertexAttributeData(b.map(), a.offset, laid.stride(a.bufferIndex), a.format, b.length - a.offset)
    }
    /// Where the numbers are of another kind, they are written down once more, close together.
    open func vertexAttributeData(forAttributeNamed n: String, as f: MDLVertexFormat) -> MDLVertexAttributeData? {
        guard let d = vertexAttributeData(forAttributeNamed: n) else { return nil }
        if d.format == f { return d }
        let b = MDLMeshBufferData(type: .vertex, length: f.size * vertexCount), m = b.map()
        for i in 0..<vertexCount { f.write(d.value(i), m.bytes + i * f.size) }
        return MDLVertexAttributeData(m, 0, f.size, f, b.length)
    }
    func all(_ n: String) -> [SIMD4<Float>]? { vertexAttributeData(forAttributeNamed: n).map { d in (0..<vertexCount).map { d.value($0) } } }
    private func three(_ n: String) -> [vector_float3]? { all(n)?.map { vector_float3($0.x, $0.y, $0.z) } }
    var parts: [MDLSubmesh] { submeshes?.compactMap { $0 as? MDLSubmesh } ?? [] }
    open var boundingBox: MDLAxisAlignedBoundingBox { own.orZero }
    override var own: MDLAxisAlignedBoundingBox { var b = MDLAxisAlignedBoundingBox.nothing; for p in three(MDLVertexAttributePosition) ?? [] { b.take(p) }; return b }

    // MARK: Changes

    open func addAttribute(withName n: String, format f: MDLVertexFormat) { add(n, f, nil) }
    open func addAttribute(withName n: String, format f: MDLVertexFormat, type: String, data: Data, stride s: Int) { add(n, f, data.withUnsafeBytes { b in (0..<vertexCount).map { s * $0 + f.size <= b.count ? f.read(b.baseAddress! + s * $0) : SIMD4(0, 0, 0, 1) } }) }
    open func addAttribute(withName n: String, format f: MDLVertexFormat, type: String, data: Data, stride s: Int, time: TimeInterval) { addAttribute(withName: n, format: f, type: type, data: data, stride: s); laid.attributeNamed(n)?.time = time }
    /// Into a buffer of its own
    private func add(_ n: String, _ f: MDLVertexFormat, _ v: [SIMD4<Float>]?) {
        laid.removeAttributeNamed(n)
        let i = vertexBuffers.count, a = MDLVertexAttribute(name: n, format: f, offset: 0, bufferIndex: i), b = allocator.newBuffer(f.size * vertexCount, type: .vertex), m = b.map()
        for k in 0..<vertexCount { f.write(v?[k] ?? a.initializationValue, m.bytes + k * f.size) }
        vertexBuffers.append(b)
        laid.addOrReplaceAttribute(a)
        if i < laid.layouts.count { laid.layouts[i] = MDLVertexBufferLayout(stride: f.size) } else { laid.layouts.add(MDLVertexBufferLayout(stride: f.size)) }
    }
    private func put(_ n: String, _ f: MDLVertexFormat, _ v: [SIMD4<Float>]) {
        guard let d = vertexAttributeData(forAttributeNamed: n) else { add(n, f, v); return }
        for i in 0..<vertexCount { d.format.write(v[i], d.dataStart + i * d.stride) }
    }
    open func removeAttributeNamed(_ n: String) { laid.removeAttributeNamed(n) }
    open func replaceAttributeNamed(_ n: String, with d: MDLVertexAttributeData) { let v = (0..<vertexCount).map { d.value($0) }; laid.removeAttributeNamed(n); add(n, d.format, v) }
    open func updateAttributeNamed(_ n: String, with d: MDLVertexAttributeData) { put(n, d.format, (0..<vertexCount).map { d.value($0) }) }
    open func flipTextureCoordinates(inAttributeNamed n: String) { guard let v = all(n) else { _missing(n) }; put(n, .float2, v.map { SIMD4($0.x, 1 - $0.y, $0.z, $0.w) }) }

    /// Each corner of each face becomes one of its own, and then those that are the same in all become one again.
    private func corners(_ change: (inout [String: [SIMD4<Float>]], [[UInt32]]) -> Void, unique: Bool = false) {
        let kinds = laid.used
        var v: [String: [SIMD4<Float>]] = [:], faces: [[[UInt32]]] = [], n: UInt32 = 0, from: [UInt32] = []
        for s in parts { faces.append(s.faces.map { f in from += f; n += UInt32(f.count); return (n - UInt32(f.count)..<n).map { $0 } }) }
        for a in kinds { let old = all(a.name)!; v[a.name] = from.map { old[Int($0)] } }
        change(&v, Array(faces.joined()))
        let names = v.keys.sorted()
        struct Key: Hashable { let v: [SIMD4<Float>] }
        var seen: [Key: UInt32] = [:], keep: [Int] = [], now: [UInt32] = []
        for i in 0..<Int(n) { let k = Key(v: names.map { v[$0]![i] }); if !unique, let j = seen[k] { now.append(j) } else { seen[k] = UInt32(keep.count); now.append(UInt32(keep.count)); keep.append(i) } }
        vertexCount = keep.count
        let d = MDLVertexDescriptor(vertexDescriptor: laid)
        lay(d, d.used.map { a in (a, keep.map { v[a.name]![$0] }) })
        submeshes = NSMutableArray(array: zip(parts, faces).map { s, f in
            let n = f.joined().map { now[Int($0)] }
            if s.geometryType == .triangleStrips { return MDLSubmesh(name: s.name, n, .uInt32, .triangles, s.material, allocator) }
            return MDLSubmesh(name: s.name, indexBuffer: allocator.newBuffer(with: MDLSubmesh.data(n, .uInt32), type: .index), indexCount: n.count, indexType: .uInt32, geometryType: s.geometryType, material: s.material, topology: s.topology)
        })
        for (n, w) in v where laid.attributeNamed(n) == nil { add(n, n == MDLVertexAttributeTangent ? .float4 : .float3, keep.map { w[$0] }) }
    }
    open func makeVerticesUnique() { corners({ _, _ in }, unique: true) }
    open func makeVerticesUniqueAndReturnError() throws { makeVerticesUnique() }
    /// Of the faces around a place, those whose own directions are near enough to each other are smoothed: nought smooths all, one none.
    open func addNormals(withAttributeNamed n: String?, creaseThreshold: Float) {
        let n = n ?? MDLVertexAttributeNormal
        guard laid.attributeNamed(MDLVertexAttributePosition) != nil else { _missing(MDLVertexAttributePosition) }
        corners({ v, faces in
            let p = v[MDLVertexAttributePosition]!.map { vector_float3($0.x, $0.y, $0.z) }
            /// As long as the face is large
            let own = faces.map { f in (1..<max(1, f.count - 1)).reduce(vector_float3()) { $0 + simd_cross(p[Int(f[$1])] - p[Int(f[0])], p[Int(f[$1 + 1])] - p[Int(f[0])]) } }
            func one(_ v: vector_float3) -> vector_float3 { let l = simd_length(v); return l > 0 ? v / l : v }
            let units = own.map(one)
            var around: [vector_float3: [Int]] = [:], out = [SIMD4<Float>](repeating: SIMD4(), count: p.count)
            for (i, f) in faces.enumerated() { for c in f { around[p[Int(c)], default: []].append(i) } }
            for (i, f) in faces.enumerated() { for c in f { out[Int(c)] = SIMD4(one(around[p[Int(c)]]!.filter { $0 == i || simd_dot(units[$0], units[i]) >= creaseThreshold }.reduce(vector_float3()) { $0 + own[$1] }), 0) } }
            v[n] = out
        })
    }
    /// For every corner the way in which its texture goes to the right, and up
    private func ways(_ t: String) -> ([vector_float3], [vector_float3]) {
        guard let p = three(MDLVertexAttributePosition) else { _missing(MDLVertexAttributePosition) }
        guard let u = all(t) else { _missing(t) }
        var r = [vector_float3](repeating: vector_float3(), count: p.count), up = r
        for s in parts { let n = MDLSubmesh.cut(s.faces).map { Int($0) }
            for i in stride(from: 0, to: n.count, by: 3) {
                let (a, b, c) = (n[i], n[i + 1], n[i + 2]), e = p[b] - p[a], f = p[c] - p[a], d = u[b] - u[a], g = u[c] - u[a], k = d.x * g.y - g.x * d.y
                if k == 0 { continue }
                let x = (e * g.y - f * d.y) / k, y = (f * d.x - e * g.x) / k
                for j in [a, b, c] { r[j] += x; up[j] += y }
            }
        }
        return (r, up)
    }
    open func addTangentBasis(forTextureCoordinateAttributeNamed t: String, tangentAttributeNamed a: String, bitangentAttributeNamed b: String?) {
        let (r, up) = ways(t), n = three(MDLVertexAttributeNormal)
        func flat(_ v: vector_float3, _ i: Int) -> SIMD4<Float> { var v = v; if let n { v -= n[i] * simd_dot(n[i], v) }; let l = simd_length(v); return SIMD4(l > 0 ? v / l : v, 1) }
        put(a, .float3, r.enumerated().map { flat($1, $0) })
        if let b { put(b, .float3, up.enumerated().map { flat($1, $0) }) }
    }
    /// The fourth number of a tangent says on which side the third way lies.
    open func addTangentBasis(forTextureCoordinateAttributeNamed t: String, normalAttributeNamed n: String, tangentAttributeNamed a: String) {
        guard let n = three(n) else { _missing(n) }
        let (r, up) = ways(t)
        put(a, .float4, r.indices.map { i in let v = r[i] - n[i] * simd_dot(n[i], r[i]), l = simd_length(v), x = l > 0 ? v / l : v; return SIMD4(x, simd_dot(simd_cross(n[i], x), up[i]) < 0 ? -1 : 1) })
    }
    open func addOrthTanBasis(forTextureCoordinateAttributeNamed t: String, normalAttributeNamed n: String, tangentAttributeNamed a: String) { addTangentBasis(forTextureCoordinateAttributeNamed: t, normalAttributeNamed: n, tangentAttributeNamed: a) }
    open func addUnwrappedTextureCoordinates(forAttributeNamed n: String) { unready("a mesh that is laid flat for its texture (addUnwrappedTextureCoordinates)") }
    open func generateAmbientOcclusionTexture(withQuality q: Float, laminationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { unready("shade worked out by Model I/O") }
    open func generateAmbientOcclusionVertexColors(withQuality q: Float, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String) -> Bool { unready("shade worked out by Model I/O") }
    open func generateLightMapTexture(withQuality q: Float, lightsToConsider: [MDLLight], objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { unready("light worked out by Model I/O") }
    open func generateLightMapVertexColors(withLightsToConsider: [MDLLight], objectsToConsider: [MDLObject], vertexAttributeNamed: String) -> Bool { unready("light worked out by Model I/O") }
}
func _missing(_ n: String) -> Never { _raise(NSExceptionName.invalidArgumentException, "Model I/O: the mesh has no attribute named \(n)") }
