import Metal
import UIKit

// A surface: lists of numbers for its corners, and lists of which corners make its triangles, lines and points.

public class SCNGeometrySource: NSObject, NSSecureCoding {
    @_foreign public struct Semantic: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let vertex = Self(rawValue: "kGeometrySourceSemanticVertex"), normal = Self(rawValue: "kGeometrySourceSemanticNormal"), color = Self(rawValue: "kGeometrySourceSemanticColor"), texcoord = Self(rawValue: "kGeometrySourceSemanticTexcoord")
        public static let tangent = Self(rawValue: "kGeometrySourceSemanticTangent"), vertexCrease = Self(rawValue: "kGeometrySourceSemanticVertexCrease"), edgeCrease = Self(rawValue: "kGeometrySourceSemanticEdgeCrease"), boneWeights = Self(rawValue: "kGeometrySourceSemanticBoneWeights"), boneIndices = Self(rawValue: "kGeometrySourceSemanticBoneIndices")
    }
    public let data: Data, semantic: Semantic, vectorCount: Int, usesFloatComponents: Bool, componentsPerVector: Int, bytesPerComponent: Int, dataOffset: Int, dataStride: Int
    public init(data: Data, semantic: Semantic, vectorCount: Int, usesFloatComponents: Bool, componentsPerVector: Int, bytesPerComponent: Int, dataOffset: Int, dataStride: Int) {
        (self.data, self.semantic, self.vectorCount, self.usesFloatComponents) = (data, semantic, vectorCount, usesFloatComponents)
        (self.componentsPerVector, self.bytesPerComponent, self.dataOffset, self.dataStride) = (componentsPerVector, bytesPerComponent, dataOffset, dataStride == 0 ? componentsPerVector * bytesPerComponent : dataStride)
    }
    convenience init(_ n: [Float], _ s: Semantic, _ each: Int) { self.init(data: n.withUnsafeBytes { Data($0) }, semantic: s, vectorCount: n.count / each, usesFloatComponents: true, componentsPerVector: each, bytesPerComponent: 4, dataOffset: 0, dataStride: 4 * each) }
    convenience init(_ v: [V3], _ s: Semantic) { var n: [Float] = []; n.reserveCapacity(3 * v.count); for p in v { n.append(p.x); n.append(p.y); n.append(p.z) }; self.init(n, s, 3) }
    public convenience init(vertices: [SCNVector3]) { self.init(vertices.map { V3($0) }, .vertex) }
    public convenience init(normals: [SCNVector3]) { self.init(normals.map { V3($0) }, .normal) }
    public convenience init(textureCoordinates p: [CGPoint]) { self.init(p.flatMap { [Float($0.x), Float($0.y)] }, .texcoord, 2) }
    public convenience init(buffer: any MTLBuffer, vertexFormat f: MTLVertexFormat, semantic: Semantic, vertexCount: Int, dataOffset: Int, dataStride: Int) {
        guard let (each, bytes, real) = f.parts else { unready("numbers of a surface that lie as MTLVertexFormat \(f.rawValue)") }
        self.init(data: Data(bytes: buffer.contents(), count: buffer.length), semantic: semantic, vectorCount: vertexCount, usesFloatComponents: real, componentsPerVector: each, bytesPerComponent: bytes, dataOffset: dataOffset, dataStride: dataStride)
    }
    public required init?(coder c: NSCoder) {
        data = c.decodeObject(forKey: "data") as? Data ?? Data()
        semantic = Semantic(rawValue: c.decodeObject(forKey: "semantic") as? String ?? "")
        (vectorCount, usesFloatComponents, componentsPerVector, bytesPerComponent, dataOffset, dataStride) = (c.decodeInteger(forKey: "vectorCount"), c.decodeBool(forKey: "floatComponents"), c.decodeInteger(forKey: "componentsPerVector"), c.decodeInteger(forKey: "bytesPerComponent"), c.decodeInteger(forKey: "dataOffset"), c.decodeInteger(forKey: "dataStride"))
    }
    public func encode(with coder: NSCoder) { write(coder) }
    public static var supportsSecureCoding: Bool { true }
    /// Its vectors, with `rest` where one has fewer than four parts.
    func vectors(_ rest: V4) -> [V4] {
        let n = min(4, componentsPerVector)
        guard vectorCount > 0, dataOffset + (vectorCount - 1) * dataStride + n * bytesPerComponent <= data.count else { return [] }
        return data.withUnsafeBytes { b in
            func one(_ at: Int) -> Float {
                switch (bytesPerComponent, usesFloatComponents) {
                case (4, true): b.loadUnaligned(fromByteOffset: at, as: Float.self)
                case (2, true): Float(b.loadUnaligned(fromByteOffset: at, as: Float16.self))
                case (8, true): Float(b.loadUnaligned(fromByteOffset: at, as: Double.self))
                case (1, _): semantic == .color ? Float(b[at]) / 255 : Float(b[at])
                case (2, _): semantic == .color ? Float(b.loadUnaligned(fromByteOffset: at, as: UInt16.self)) / 65535 : Float(b.loadUnaligned(fromByteOffset: at, as: UInt16.self))
                default: Float(b.loadUnaligned(fromByteOffset: at, as: UInt32.self))
                }
            }
            return (0..<vectorCount).map { i in var v = rest; let at = dataOffset + i * dataStride; for k in 0..<n { v[k] = one(at + k * bytesPerComponent) }; return v }
        }
    }
}
extension MTLVertexFormat {
    /// How many parts of how many bytes, and whether they are fractions.
    var parts: (Int, Int, Bool)? { switch self { case .float: (1, 4, true); case .float2: (2, 4, true); case .float3: (3, 4, true); case .float4: (4, 4, true); case .half2: (2, 2, true); case .half4: (4, 2, true); case .uchar4Normalized: (4, 1, false); default: nil } }
}

@objc public enum SCNGeometryPrimitiveType: Int, Sendable { case triangles, triangleStrip, line, point, polygon }
public class SCNGeometryElement: NSObject, NSSecureCoding {
    public let data: Data, primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, bytesPerIndex: Int, indicesChannelCount: Int, hasInterleavedIndicesChannels: Bool
    public var primitiveRange = NSRange(location: NSNotFound, length: 0), pointSize: CGFloat = 1, minimumPointScreenSpaceRadius: CGFloat = 1, maximumPointScreenSpaceRadius: CGFloat = 1
    public init(data: Data?, primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, indicesChannelCount: Int, interleavedIndicesChannels: Bool, bytesPerIndex: Int) {
        (self.primitiveType, self.primitiveCount, self.indicesChannelCount, hasInterleavedIndicesChannels) = (primitiveType, primitiveCount, max(1, indicesChannelCount), interleavedIndicesChannels)
        // Without a list the corners come one after the other.
        if let data { (self.data, self.bytesPerIndex) = (data, bytesPerIndex) } else { (self.data, self.bytesPerIndex) = (Data(), 0) }
    }
    public convenience init(data: Data?, primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, bytesPerIndex: Int) { self.init(data: data, primitiveType: primitiveType, primitiveCount: primitiveCount, indicesChannelCount: 1, interleavedIndicesChannels: true, bytesPerIndex: bytesPerIndex) }
    public convenience init<I: FixedWidthInteger>(indices: [I], primitiveType t: SCNGeometryPrimitiveType) {
        let n = indices.count
        let count = switch t { case .triangles: n / 3; case .triangleStrip: n - 2; case .line: n / 2; case .point: n; case .polygon: fatalError("Expected constant number of indices per primitive") }
        self.init(data: indices.withUnsafeBytes { Data($0) }, primitiveType: t, primitiveCount: count, bytesPerIndex: MemoryLayout<I>.stride)
    }
    public convenience init(buffer: any MTLBuffer, primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, bytesPerIndex: Int) { self.init(data: Data(bytes: buffer.contents(), count: buffer.length), primitiveType: primitiveType, primitiveCount: primitiveCount, bytesPerIndex: bytesPerIndex) }
    public required init?(coder c: NSCoder) {
        data = c.decodeObject(forKey: "elementData") as? Data ?? Data()
        primitiveType = SCNGeometryPrimitiveType(rawValue: c.decodeInteger(forKey: "primitiveType")) ?? .triangles
        (primitiveCount, bytesPerIndex, indicesChannelCount, hasInterleavedIndicesChannels) = (c.decodeInteger(forKey: "primitiveCount"), c.decodeInteger(forKey: "bytesPerIndex"), max(1, c.decodeInteger(forKey: "indicesChannelCount")), c.decodeBool(forKey: "interleavedIndicesChannels"))
    }
    public func encode(with coder: NSCoder) { write(coder) }
    public static var supportsSecureCoding: Bool { true }

    /// The corners of its triangles, lines (two each) or points, each with as many numbers as there are channels.
    func corners() -> [Int32] {
        let all: [Int32] = data.withUnsafeBytes { b in
            switch bytesPerIndex {
            case 1: b.map { Int32($0) }
            case 2: (0..<b.count / 2).map { Int32(b.loadUnaligned(fromByteOffset: 2 * $0, as: UInt16.self)) }
            case 4: (0..<b.count / 4).map { Int32(truncatingIfNeeded: b.loadUnaligned(fromByteOffset: 4 * $0, as: UInt32.self)) }
            case 8: (0..<b.count / 8).map { Int32(truncatingIfNeeded: b.loadUnaligned(fromByteOffset: 8 * $0, as: Int.self)) }
            default: []
            }
        }
        let c = indicesChannelCount, n = primitiveCount
        var out: [Int32] = []
        /// The corner that comes as number `i` of `many`, after the first `skip` numbers.
        func corner(_ i: Int, _ many: Int, _ skip: Int = 0) { for k in 0..<c { let at = skip + (hasInterleavedIndicesChannels ? i * c + k : k * many + i); out.append(bytesPerIndex == 0 ? Int32(i) : at < all.count ? all[at] : 0) } }
        switch primitiveType {
        case .triangles: for i in 0..<3 * n { corner(i, 3 * n) }
        case .triangleStrip: for i in 0..<max(0, n) { for k in i % 2 == 0 ? [0, 1, 2] : [0, 2, 1] { corner(i + k, n + 2) } }
        case .line: for i in 0..<2 * n { corner(i, 2 * n) }
        case .point: for i in 0..<n { corner(i, n) }
        case .polygon:
            guard all.count >= n else { return [] }
            let many = all[..<n].reduce(0) { $0 + Int($1) }
            var at = 0
            for p in 0..<n { let k = Int(all[p]); if k > 2 { for i in 1..<k - 1 { corner(at, many, n); corner(at + i, many, n); corner(at + i + 1, many, n) } }; at += k }
        }
        return out
    }
}

/// A surface as it is drawn and hit: one list for all that a corner has.
final class Mesh {
    var points: [V3] = [], normals: [V3] = [], maps: [[SIMD2<Float>]] = [], colors: [V4] = []
    struct Part { let type: SCNGeometryPrimitiveType, corners: [Int32], size: CGFloat, least: CGFloat, most: CGFloat }
    var parts: [Part] = [], low = V3(), high = V3(), bones: [(SIMD4<Int32>, V4)] = []
    init(_ sources: [SCNGeometrySource], _ elements: [SCNGeometryElement], _ channels: [NSNumber]? = nil) {
        func of(_ s: SCNGeometrySource.Semantic, _ rest: V4 = V4()) -> [(Int, [V4])] { sources.enumerated().filter { $0.element.semantic == s }.map { (channels.flatMap { c in $0.offset < c.count ? c[$0.offset].intValue : nil } ?? 0, $0.element.vectors(rest)) } }
        let p = of(.vertex), n = of(.normal), m = of(.texcoord), c = of(.color, V4(0, 0, 0, 1)), several = elements.contains { $0.indicesChannelCount > 1 }
        guard let first = p.first else { return }
        if !several { points = first.1.map(\.xyz); normals = n.first?.1.map(\.xyz) ?? []; maps = m.map { $0.1.map { SIMD2($0.x, $0.y) } }; colors = c.first?.1 ?? [] }
        for e in elements {
            var all = e.corners(), k = e.indicesChannelCount
            if several {
                // Each corner has places of its own in the lists, so it becomes one of its own.
                var own: [Int32] = []
                for i in 0..<all.count / k {
                    func at(_ s: (Int, [V4])) -> V4 { let j = Int(all[i * k + min(s.0, k - 1)]); return j < s.1.count ? s.1[j] : V4() }
                    own.append(Int32(points.count))
                    points.append(at(first).xyz)
                    if let n = n.first { normals.append(at(n).xyz) }
                    if let c = c.first { colors.append(at(c)) }
                    for (j, m) in m.enumerated() { if maps.count <= j { maps.append([]) }; let v = at(m); maps[j].append(SIMD2(v.x, v.y)) }
                }
                (all, k) = (own, 1)
            }
            let most = Int32(points.count), step = e.primitiveType == .line ? 2 : e.primitiveType == .point ? 1 : 3
            if e.primitiveRange.location != NSNotFound, e.primitiveRange.length > 0 { let r = e.primitiveRange; all = Array(all[min(all.count, r.location * step)..<min(all.count, (r.location + r.length) * step)]) }
            if all.contains(where: { $0 < 0 || $0 >= most }) { all = all.count % step == 0 ? stride(from: 0, to: all.count, by: step).filter { i in (0..<step).allSatisfy { all[i + $0] >= 0 && all[i + $0] < most } }.flatMap { i in (0..<step).map { all[i + $0] } } : [] }
            parts.append(Part(type: e.primitiveType, corners: all, size: e.pointSize, least: e.minimumPointScreenSpaceRadius, most: e.maximumPointScreenSpaceRadius))
        }
        if normals.count != points.count { normals = [] }
        if colors.count != points.count { colors = [] }
        maps = maps.map { $0.count == points.count ? $0 : [] }
        measure()
    }
    /// The same shape, to be bent.
    init(_ m: Mesh) { (points, normals, maps, colors, parts) = (m.points, m.normals, m.maps, m.colors, m.parts) }
    func measure() { if let a = points.first { (low, high) = (a, a); for p in points { low = pointwiseMin(low, p); high = pointwiseMax(high, p) } } }
}

public protocol SCNBoundingVolume: NSObjectProtocol {
    var boundingBox: (min: SCNVector3, max: SCNVector3) { get set }
    var boundingSphere: (center: SCNVector3, radius: Float) { get }
}
open class SCNGeometry: _Shadable, SCNBoundingVolume, NSCopying, NSSecureCoding {
    open var name: String?
    private var given: ([SCNGeometrySource], [SCNGeometryElement])?, made: ([SCNGeometrySource], [SCNGeometryElement])?, drawn: Mesh?, box: (V3, V3)?
    public private(set) var geometrySourceChannels: [NSNumber]?
    open var materials: [SCNMaterial] = [] { didSet { Clock.ask() } }
    open var levelsOfDetail: [SCNLevelOfDetail]? { didSet { Clock.ask() } }
    open var subdivisionLevel = 0 { didSet { Clock.ask() } }
    open var edgeCreasesElement: SCNGeometryElement? { didSet { Clock.ask() } }
    open var edgeCreasesSource: SCNGeometrySource? { didSet { Clock.ask() } }
    open var wantsAdaptiveSubdivision = true { didSet { Clock.ask() } }
    open var tessellator: SCNGeometryTessellator? { didSet { Clock.ask() } }
    public override init() { super.init() }
    public init(sources: [SCNGeometrySource], elements: [SCNGeometryElement]?) { given = (sources, elements ?? []); super.init(); materials = [SCNMaterial()] }
    public convenience init(sources: [SCNGeometrySource], elements: [SCNGeometryElement]?, sourceChannels: [NSNumber]?) { self.init(sources: sources, elements: elements); geometrySourceChannels = sourceChannels }
    public required init?(coder: NSCoder) { super.init(); read(coder) }
    open func encode(with coder: NSCoder) { write(coder) }
    public class var supportsSecureCoding: Bool { true }
    func give(_ s: [SCNGeometrySource], _ e: [SCNGeometryElement]) { given = (s, e) }

    /// What a shape that is said by its measures is made of. It is only worked out when somebody looks.
    func make() -> ([SCNGeometrySource], [SCNGeometryElement]) { ([], []) }
    private var now: ([SCNGeometrySource], [SCNGeometryElement]) { if let g = given ?? made { return g }; let g = make(); made = g; return g }
    /// Its measures are others now.
    final func anew() { (made, drawn, known) = (nil, nil, nil); if !Putting.on { Clock.ask() } }
    open var sources: [SCNGeometrySource] { now.0 }
    open var elements: [SCNGeometryElement] { now.1 }
    open func sources(for s: SCNGeometrySource.Semantic) -> [SCNGeometrySource] { sources.filter { $0.semantic == s } }
    open var elementCount: Int { elements.count }
    open func element(at i: Int) -> SCNGeometryElement { elements[i] }
    final var mesh: Mesh { if let drawn { return drawn }; let m = meshed(); drawn = m; return m }
    func meshed() -> Mesh { Mesh(sources, elements, geometrySourceChannels) }
    /// Once it is to be drawn or hit.
    final var ready: Mesh { if subdivisionLevel > 0 { unready("a surface of SceneKit made finer (subdivisionLevel)") }; return mesh }

    open var firstMaterial: SCNMaterial? { get { materials.first } set { if let newValue { if materials.isEmpty { materials = [newValue] } else { materials[0] = newValue } } else if !materials.isEmpty { materials.removeFirst() } } }
    open func insertMaterial(_ m: SCNMaterial, at i: Int) { materials.insert(m, at: i) }
    open func removeMaterial(at i: Int) { materials.remove(at: i) }
    open func replaceMaterial(at i: Int, with m: SCNMaterial) { materials[i] = m }
    open func material(named n: String) -> SCNMaterial? { materials.first { $0.name == n } }

    open var boundingBox: (min: SCNVector3, max: SCNVector3) {
        get { let b = bounds; return (SCNVector3(b.0), SCNVector3(b.1)) }
        set { box = (V3(newValue.min), V3(newValue.max)) }
    }
    var bounds: (V3, V3) { box ?? room.map { ($0.0, $0.1) } ?? (mesh.low, mesh.high) }
    private var known: (V3, V3, Float?)??
    private var room: (V3, V3, Float?)? { if let known { return known }; known = .some(span); return known! }
    /// The room that a shape takes by its measures, whatever corners it has, and the ball around it if it isn't that of its box.
    var span: (V3, V3, Float?)? { nil }
    final var ball: (V3, Float) { let (a, b) = bounds; return ((a + b) / 2, box == nil ? room?.2 ?? simd_length(b - a) / 2 : simd_length(b - a) / 2) }
    open var boundingSphere: (center: SCNVector3, radius: Float) { (SCNVector3(ball.0), ball.1) }

    open func copy(with zone: NSZone? = nil) -> Any {
        let g = twin()
        (g.given, g.made, g.drawn, g.box, g.geometrySourceChannels, g.materials, g.name, g.levelsOfDetail, g.subdivisionLevel) = (given, made, drawn, box, geometrySourceChannels, materials, name, levelsOfDetail, subdivisionLevel)
        g.take(movesOf: self)
        return g
    }
    /// Another one of its kind with the same measures.
    func twin() -> SCNGeometry { SCNGeometry() }
    override func way(_ path: String) -> (_Movable, String)? {
        if path.hasPrefix("firstMaterial.") { return firstMaterial?.way(String(path.dropFirst(14))) }
        if path.hasPrefix("materials["), let close = path.firstIndex(of: "]"), let i = Int(path[path.index(path.startIndex, offsetBy: 10)..<close]), i < materials.count { return materials[i].way(String(path[path.index(close, offsetBy: 2)...])) }
        return super.way(path)
    }
    /// Its measures, as its description has them.
    var told: [(String, Any?)] { [] }
    open override var description: String {
        let n = self is _Measured ? elementCount : 1
        return "<\(type(of: self)): \(at(self))\(called(name))\(n > 1 ? " | \(n) elements" : "")\(told.isEmpty ? "" : " | " + told.map { k, v in k + "=" + ((v as? CGFloat).map { String(format: "%.3f", $0) } ?? v.map { "\($0)" } ?? "(null)") }.joined(separator: " "))>"
    }
}
open class SCNLevelOfDetail: NSObject {
    public let geometry: SCNGeometry?, screenSpaceRadius: CGFloat, worldSpaceDistance: CGFloat
    private init(_ g: SCNGeometry?, _ r: CGFloat, _ d: CGFloat) { (geometry, screenSpaceRadius, worldSpaceDistance) = (g, r, d) }
    public class func levelOfDetail(with g: SCNGeometry?, screenSpaceRadius r: CGFloat) -> SCNLevelOfDetail { SCNLevelOfDetail(g, r, 0) }
    public class func levelOfDetail(with g: SCNGeometry?, worldSpaceDistance d: CGFloat) -> SCNLevelOfDetail { SCNLevelOfDetail(g, 0, d) }
    public convenience init(geometry g: SCNGeometry?, screenSpaceRadius r: CGFloat) { self.init(g, r, 0) }
    public convenience init(geometry g: SCNGeometry?, worldSpaceDistance d: CGFloat) { self.init(g, 0, d) }
}
open class SCNGeometryTessellator: NSObject { open var tessellationFactorScale: CGFloat = 1, isAdaptive = false, isScreenSpace = false, edgeTessellationFactor: CGFloat = 1, insideTessellationFactor: CGFloat = 1, maximumEdgeLength: CGFloat = 1
    /// Without it, and without a picture that moves the surface, the finer triangles lie as flat as the coarse ones.
    open var smoothingMode = SCNTessellationSmoothingMode.none { didSet { if smoothingMode != .none { unready("a surface of SceneKit that is made rounder (SCNGeometryTessellator.smoothingMode)") } } }
}
@objc public enum SCNTessellationSmoothingMode: Int, Sendable { case none, pnTriangles, phong }

// MARK: Hits

@_foreign public struct SCNHitTestOption: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let firstFoundOnly = Self(rawValue: "kHitTestFirstFoundOnly"), sortResults = Self(rawValue: "kHitTestSortResults"), clipToZRange = Self(rawValue: "kHitTestClipToZRange"), backFaceCulling = Self(rawValue: "kHitTestBackFaceCulling"), boundingBoxOnly = Self(rawValue: "kHitTestBoundingBoxOnly")
    public static let ignoreChildNodes = Self(rawValue: "kHitTestIgnoreChildNodes"), rootNode = Self(rawValue: "kHitTestRootNode"), ignoreHiddenNodes = Self(rawValue: "kHitTestIgnoreHiddenNodes"), categoryBitMask = Self(rawValue: "kHitTestCategoryBitMask"), searchMode = Self(rawValue: "kHitTestSearchMode"), ignoreLightArea = Self(rawValue: "kHitTestIgnoreLightArea")
}
@objc public enum SCNHitTestSearchMode: Int, Sendable { case closest, all, any }
open class SCNHitTestResult: NSObject {
    public let node: SCNNode, geometryIndex: Int, faceIndex: Int, localCoordinates: SCNVector3, localNormal: SCNVector3, modelTransform: SCNMatrix4
    public var boneNode: SCNNode? { nil }
    private let corners: (Int, Int, Int), weights: V3
    let far: Float
    init(_ n: SCNNode, _ m: M4, part: Int, face: Int, at p: V3, out: V3, _ corners: (Int, Int, Int), _ weights: V3, far: Float) {
        (node, geometryIndex, faceIndex, localCoordinates, localNormal, modelTransform) = (n, part, face, SCNVector3(p), SCNVector3(out), SCNMatrix4(m))
        (self.corners, self.weights, self.far) = (corners, weights, far)
    }
    public var worldCoordinates: SCNVector3 { SCNVector3(Mat.point(M4(modelTransform), V3(localCoordinates))) }
    public var worldNormal: SCNVector3 { SCNVector3(simd_normalize(Mat.normals(M4(modelTransform)) * V3(localNormal))) }
    public var simdLocalCoordinates: SIMD3<Float> { V3(localCoordinates) }
    public var simdWorldCoordinates: SIMD3<Float> { V3(worldCoordinates) }
    public var simdLocalNormal: SIMD3<Float> { V3(localNormal) }
    public var simdWorldNormal: SIMD3<Float> { V3(worldNormal) }
    public var simdModelTransform: simd_float4x4 { M4(modelTransform) }
    open func textureCoordinates(withMappingChannel c: Int) -> CGPoint {
        guard let m = node.geometry?.mesh.maps, c < m.count, !m[c].isEmpty, corners.0 < m[c].count else { return .zero }
        let p = m[c][corners.0] * weights.x + m[c][corners.1] * weights.y + m[c][corners.2] * weights.z
        return CGPoint(x: CGFloat(p.x), y: CGFloat(p.y))
    }
}
/// What a hit test was asked to do.
struct Aim {
    var mode = SCNHitTestSearchMode.closest, culls = true, boxes = false, hidden = false, alone = false, mask = -1, root: SCNNode?, sorts = true, clips = true
    init(_ o: [SCNHitTestOption: Any]) {
        func yes(_ k: SCNHitTestOption, _ other: Bool) -> Bool { (o[k] as? NSNumber)?.boolValue ?? o[k] as? Bool ?? other }
        (culls, boxes, alone, sorts, clips) = (yes(.backFaceCulling, true), yes(.boundingBoxOnly, false), yes(.ignoreChildNodes, false), yes(.sortResults, true), yes(.clipToZRange, true))
        hidden = !yes(.ignoreHiddenNodes, true)
        if let n = (o[.searchMode] as? NSNumber)?.intValue ?? o[.searchMode] as? Int ?? (o[.searchMode] as? SCNHitTestSearchMode)?.rawValue { mode = SCNHitTestSearchMode(rawValue: n) ?? .closest }
        else if yes(.firstFoundOnly, false) { mode = .any } else if o[.sortResults] != nil || o[.firstFoundOnly] != nil { mode = .all }
        mask = (o[.categoryBitMask] as? NSNumber)?.intValue ?? o[.categoryBitMask] as? Int ?? -1
        root = o[.rootNode] as? SCNNode
    }
    /// How little beside a face still hits it.
    private static let edge: Float = 2e-7
    /// What lies on the way from one point of the world to another.
    func hits(_ n: SCNNode, _ a: V3, _ b: V3) -> [SCNHitTestResult] {
        var out: [SCNHitTestResult] = []
        func go(_ n: SCNNode, _ m: M4) {
            if n.isHidden && !hidden { return }
            if let g = n.geometry, n.categoryBitMask & mask != 0 { one(n, g, m, a, b, &out) }
            if !alone { for k in n.childNodes { go(k, Mat.then(k.shownLocal, m)) } }
        }
        go(n, n.shownWorld)
        if sorts || mode == .closest { out.sort { $0.far < $1.far } }
        // Where two faces meet both are hit.
        return mode == .closest ? out.filter { $0.far <= out[0].far } : out
    }
    private func one(_ n: SCNNode, _ g: SCNGeometry, _ m: M4, _ a: V3, _ b: V3, _ out: inout [SCNHitTestResult]) {
        let back = Mat.back(m), p = Mat.point(back, a), d = Mat.point(back, b) - p, (low, high) = g.bounds
        // First the box around it, for which the nearest and the farthest side are enough.
        var (near, far): (Float, Float) = (0, 1), side = 0
        for k in 0..<3 {
            if d[k] == 0 { if p[k] < low[k] || p[k] > high[k] { return }; continue }
            let (x, y) = ((low[k] - p[k]) / d[k], (high[k] - p[k]) / d[k])
            if min(x, y) > near { (near, side) = (min(x, y), k) }
            far = min(far, max(x, y))
        }
        guard near <= far + 1e-6 else { return }
        if boxes {
            var v = V3(); v[side] = d[side] > 0 ? -1 : 1
            // An iPhone says the way out of the world as the one of the node, and turns it once more for that of the world.
            v = simd_normalize(Mat.normals(m) * v)
            out.append(SCNHitTestResult(n, m, part: 0, face: 0, at: p + d * near, out: v, (0, 0, 0), V3(), far: near))
            return
        }
        let mesh = g.ready
        for (i, part) in mesh.parts.enumerated() where part.type != .line && part.type != .point {
            let w = g.materials.isEmpty ? nil : g.materials[i % g.materials.count], both = !culls || w?.isDoubleSided == true, turned = w?.cullMode == .front
            part.corners.withUnsafeBufferPointer { c in
                for f in 0..<c.count / 3 {
                    let (i0, i1, i2) = (Int(c[3 * f]), Int(c[3 * f + 1]), Int(c[3 * f + 2])), v = mesh.points[i0], e = mesh.points[i1] - v, h = mesh.points[i2] - v
                    let q = simd_cross(d, h), det = simd_dot(e, q)
                    if det == 0 || !both && (det > 0) == turned { continue }
                    let s = p - v, u = simd_dot(s, q) / det
                    if u < -Aim.edge || u > 1 + Aim.edge { continue }
                    let r = simd_cross(s, e), k = simd_dot(d, r) / det
                    if k < -Aim.edge || u + k > 1 + Aim.edge { continue }
                    let t = simd_dot(h, r) / det
                    if t < 0 || t > 1 { continue }
                    // The way out is that of the face, however round it is drawn.
                    out.append(SCNHitTestResult(n, m, part: i, face: f, at: p + d * t, out: simd_normalize(simd_cross(e, h)), (i0, i1, i2), V3(1 - u - k, u, k), far: t))
                    if mode == .any { return }
                }
            }
            if mode == .any, out.last?.node === n { return }
        }
    }
}
