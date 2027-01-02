import Metal
import SceneKit

// A mesh whose memory is the app's to write, in a layout of its own.

@MainActor @preconcurrency public final class LowLevelMesh: Sendable {
    public enum VertexSemantic: Hashable, Sendable { case position, color, normal, tangent, bitangent, uv0, uv1, uv2, uv3, uv4, uv5, uv6, uv7, unspecified }
    public struct Attribute: Equatable, Sendable {
        public var semantic: VertexSemantic, format: MTLVertexFormat, layoutIndex: Int, offset: Int
        public init(semantic: VertexSemantic, format: MTLVertexFormat, layoutIndex: Int = 0, offset: Int) { (self.semantic, self.format, self.layoutIndex, self.offset) = (semantic, format, layoutIndex, offset) }
    }
    public struct Layout: Equatable, Sendable {
        public var bufferIndex: Int, bufferOffset: Int, bufferStride: Int
        public init(bufferIndex: Int, bufferOffset: Int = 0, bufferStride: Int) { (self.bufferIndex, self.bufferOffset, self.bufferStride) = (bufferIndex, bufferOffset, bufferStride) }
    }
    public struct Part: Equatable, Sendable {
        /// In bytes
        public var indexOffset: Int
        public var indexCount: Int, topology: MTLPrimitiveType, materialIndex: Int, bounds: BoundingBox
        public init(indexOffset: Int = 0, indexCount: Int, topology: MTLPrimitiveType = .triangle, materialIndex: Int = 0, bounds: BoundingBox) { (self.indexOffset, self.indexCount, self.topology, self.materialIndex, self.bounds) = (indexOffset, indexCount, topology, materialIndex, bounds) }
    }
    public struct PartsCollection: RandomAccessCollection, MutableCollection, RangeReplaceableCollection, Sendable {
        private var all: [Part] = []
        public init() {}
        public var startIndex: Int { 0 }
        public var endIndex: Int { all.count }
        public subscript(i: Int) -> Part { get { all[i] } set { all[i] = newValue } }
        public mutating func replaceSubrange<C: Collection>(_ r: Range<Int>, with n: C) where C.Element == Part { all.replaceSubrange(r, with: n) }
        public mutating func replaceAll<S: Sequence>(_ n: S) where S.Element == Part { all = Array(n) }
    }
    public struct Descriptor: Sendable {
        public var vertexCapacity: Int, vertexAttributes: [Attribute], vertexLayouts: [Layout], indexCapacity: Int, indexType: MTLIndexType
        public init(vertexCapacity: Int = 0, vertexAttributes: [Attribute] = [], vertexLayouts: [Layout] = [], indexCapacity: Int = 0, indexType: MTLIndexType = .uint32) {
            (self.vertexCapacity, self.vertexAttributes, self.vertexLayouts, self.indexCapacity, self.indexType) = (vertexCapacity, vertexAttributes, vertexLayouts, indexCapacity, indexType)
        }
        public var vertexBufferCount: Int { (vertexLayouts.map(\.bufferIndex).max() ?? -1) + 1 }
    }
    public let descriptor: Descriptor
    public var parts = PartsCollection() { didSet { changes += 1 } }
    private var buffers: [Data], corners: Data
    /// How often somebody has written in it: who shows it looks again.
    private(set) var changes = 0
    public var vertexCapacity: Int { descriptor.vertexCapacity }
    public var indexCapacity: Int { descriptor.indexCapacity }
    public init(descriptor d: Descriptor) throws {
        guard d.vertexAttributes.allSatisfy({ d.vertexLayouts.indices.contains($0.layoutIndex) }) else { throw ResourceError.broken("LowLevelMesh") }
        descriptor = d
        buffers = (0..<d.vertexBufferCount).map { i in Data(count: d.vertexLayouts.filter { $0.bufferIndex == i }.map { $0.bufferOffset + $0.bufferStride * d.vertexCapacity }.max() ?? 0) }
        corners = Data(count: d.indexCapacity * (d.indexType == .uint16 ? 2 : 4))
    }
    public func withUnsafeBytes<R>(bufferIndex i: Int, _ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try buffers[i].withUnsafeBytes(f) }
    public func withUnsafeMutableBytes<R>(bufferIndex i: Int, _ f: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { changes += 1; return try buffers[i].withUnsafeMutableBytes(f) }
    public func replaceUnsafeMutableBytes<R>(bufferIndex i: Int, _ f: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { try withUnsafeMutableBytes(bufferIndex: i, f) }
    public func withUnsafeIndices<R>(_ f: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try corners.withUnsafeBytes(f) }
    public func withUnsafeMutableIndices<R>(_ f: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { changes += 1; return try corners.withUnsafeMutableBytes(f) }
    public func replaceUnsafeMutableIndices<R>(_ f: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { try withUnsafeMutableIndices(f) }
    public func read(bufferIndex i: Int, using: any MTLCommandBuffer) -> any MTLBuffer { unready("memory of a LowLevelMesh on a graphics card") }
    public func replace(bufferIndex i: Int, using: any MTLCommandBuffer) -> any MTLBuffer { unready("memory of a LowLevelMesh on a graphics card") }

    /// As SceneKit draws it: the same memory, said in its words. Colours of corners are only for an app's own shaders.
    var shape: SCNGeometry {
        let words: [(VertexSemantic, SCNGeometrySource.Semantic)] = [(.position, .vertex), (.normal, .normal), (.uv0, .texcoord)]
        let sources = words.compactMap { k, s -> SCNGeometrySource? in
            guard let a = descriptor.vertexAttributes.first(where: { $0.semantic == k }) else { return nil }
            guard let (each, bytes, real) = a.format.said else { unready("corners of a LowLevelMesh that lie as MTLVertexFormat \(a.format.rawValue)") }
            let l = descriptor.vertexLayouts[a.layoutIndex]
            return SCNGeometrySource(data: buffers[l.bufferIndex], semantic: s, vectorCount: vertexCapacity, usesFloatComponents: real, componentsPerVector: each, bytesPerComponent: bytes, dataOffset: l.bufferOffset + a.offset, dataStride: l.bufferStride)
        }
        let wide = descriptor.indexType == .uint16 ? 2 : 4, count = (parts.map(\.materialIndex).max() ?? 0) + 1
        return SCNGeometry(sources: sources, elements: (0..<count).map { m in
            let own = parts.filter { $0.materialIndex == m }
            let kinds = Set(own.map(\.topology))
            let k = kinds.first ?? .triangle
            guard kinds.count < 2, k != .triangleStrip || own.count == 1 else { unready("parts of a LowLevelMesh of several kinds with one material") }
            let d = own.reduce(into: Data()) { $0.append(corners.subdata(in: min($1.indexOffset, corners.count)..<min($1.indexOffset + $1.indexCount * wide, corners.count))) }, n = d.count / wide
            switch k {
            case .triangle: return SCNGeometryElement(data: d, primitiveType: .triangles, primitiveCount: n / 3, bytesPerIndex: wide)
            case .triangleStrip: return SCNGeometryElement(data: d, primitiveType: .triangleStrip, primitiveCount: max(0, n - 2), bytesPerIndex: wide)
            case .line: return SCNGeometryElement(data: d, primitiveType: .line, primitiveCount: n / 2, bytesPerIndex: wide)
            case .point: return SCNGeometryElement(data: d, primitiveType: .point, primitiveCount: n, bytesPerIndex: wide)
            case .lineStrip: unready("a line of a LowLevelMesh that goes from corner to corner")
            }
        })
    }
    var room: BoundingBox { parts.reduce(BoundingBox.empty) { $0.union($1.bounds) } }
}
extension MTLVertexFormat {
    /// How many numbers of how many bytes, and whether they are fractions
    fileprivate var said: (Int, Int, Bool)? { switch self { case .float: (1, 4, true); case .float2: (2, 4, true); case .float3: (3, 4, true); case .float4: (4, 4, true); case .half2: (2, 2, true); case .half4: (4, 2, true); default: nil } }
}
extension MeshResource {
    public convenience init(from m: LowLevelMesh) throws { self.init(low: m) }
    public convenience init(from m: LowLevelMesh) async throws { self.init(low: m) }
}
