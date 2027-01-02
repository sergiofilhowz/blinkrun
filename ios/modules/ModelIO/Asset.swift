import Foundation

// What a file has in it: a list of trees.

open class MDLAsset: NSObject, NSCopying, Sequence {
    private let held = MDLObjectContainer()
    public private(set) var url: URL?, vertexDescriptor: MDLVertexDescriptor?
    public let bufferAllocator: any MDLMeshBufferAllocator
    open var frameInterval: TimeInterval = 0, startTime: TimeInterval = 0, endTime: TimeInterval = 0, upAxis = vector_float3(0, 1, 0)
    open var masters: any MDLObjectContainerComponent = MDLObjectContainer(), animations: any MDLObjectContainerComponent = MDLObjectContainer(), resolver: (any MDLAssetResolver)?
    open var originals: any MDLObjectContainerComponent { get { masters } set { masters = newValue } }
    public override init() { bufferAllocator = MDLMeshBufferDataAllocator() }
    public init(bufferAllocator a: (any MDLMeshBufferAllocator)?) { bufferAllocator = a ?? MDLMeshBufferDataAllocator() }
    public convenience init(url: URL) { self.init(url: url, vertexDescriptor: nil, bufferAllocator: nil) }
    public convenience init(url: URL?, vertexDescriptor d: MDLVertexDescriptor?, bufferAllocator a: (any MDLMeshBufferAllocator)?) { self.init(bufferAllocator: a); if let url { try? read(url, d, false) } }
    public convenience init(url: URL, vertexDescriptor d: MDLVertexDescriptor?, bufferAllocator a: (any MDLMeshBufferAllocator)?, preserveTopology whole: Bool, error: NSErrorPointer) {
        self.init(bufferAllocator: a)
        do { try read(url, d, whole) } catch let e { error?.pointee = e as NSError }
    }
    public convenience init(url: URL, bufferAllocator: (any MDLMeshBufferAllocator)?, preserveIndexing: Bool, error: NSErrorPointer) { self.init(url: url, vertexDescriptor: nil, bufferAllocator: bufferAllocator, preserveTopology: false, error: error) }
    private func read(_ u: URL, _ d: MDLVertexDescriptor?, _ whole: Bool) throws {
        (url, vertexDescriptor) = (u, d)
        let kind = u.pathExtension.lowercased()
        guard let bytes = try? Data(contentsOf: u) else { throw NSError(domain: "MDLErrorDomain", code: 0, userInfo: [NSLocalizedDescriptionKey: "Could not open file at \(u.path)"]) }
        let all: [MDLMesh]
        switch kind {
        case "obj": all = WavefrontFile(bytes, u, bufferAllocator, whole).meshes
        case "stl": all = try [StereoFile.read(bytes, u.deletingPathExtension().lastPathComponent, bufferAllocator)]
        case "ply": all = try [PolygonFile.read(bytes, u.deletingPathExtension().lastPathComponent, bufferAllocator, whole)]
        case "usd", "usda", "usdc", "usdz", "abc": unready("a model in a file .\(kind) (.obj, .stl and .ply are read)")
        default: throw NSError(domain: "MDLErrorDomain", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unsupported file type .\(kind)"])
        }
        for m in all { if let d { m.vertexDescriptor = d }; add(m) }
    }
    open func copy(with zone: NSZone? = nil) -> Any { let a = MDLAsset(bufferAllocator: bufferAllocator); for o in held.objects { a.held.add(o) }; (a.url, a.vertexDescriptor, a.frameInterval, a.startTime, a.endTime, a.upAxis) = (url, vertexDescriptor, frameInterval, startTime, endTime, upAxis); return a }

    open var count: Int { held.count }
    open func object(at i: Int) -> MDLObject { if i < 0 || i >= count { _raise(NSExceptionName.rangeException, "Model I/O: no object \(i) in an asset of \(count)") }; return held.object(at: i) }
    open subscript(i: Int) -> MDLObject? { i >= 0 && i < count ? held.object(at: i) : nil }
    open func add(_ o: MDLObject) { held.add(o) }
    open func remove(_ o: MDLObject) { held.remove(o) }
    public func makeIterator() -> AnyIterator<Any> { held.makeIterator() }
    /// All of a class, from the top down
    open func childObjects(of c: AnyClass) -> [MDLObject] { var all: [MDLObject] = []; for o in held.objects { o.all(&all) }; return all.filter { $0.isKind(of: c) } }
    open func object(atPath p: String) -> MDLObject? { held.objects.lazy.compactMap { $0.find(p) }.first }
    open var boundingBox: MDLAxisAlignedBoundingBox { boundingBox(atTime: 0) }
    open func boundingBox(atTime t: TimeInterval) -> MDLAxisAlignedBoundingBox { var b = MDLAxisAlignedBoundingBox.nothing; for o in held.objects { b.take(o.room(t), o.transform?.at(t) ?? matrix_identity_float4x4) }; return b.orZero }
    /// Pictures that are only named become pictures.
    open func loadTextures() {
        let r = resolver ?? MDLRelativeAssetResolver(asset: self)
        for m in childObjects(of: MDLMesh.self) { for s in (m as! MDLMesh).parts { s.material?.loadTextures(using: r) } }
    }

    private static let both = ["obj", "stl", "ply", "usd", "usda", "usdc", "abc"]
    open class func canImportFileExtension(_ e: String) -> Bool { both.contains(e.lowercased()) || e.lowercased() == "usdz" }
    open class func canExportFileExtension(_ e: String) -> Bool { both.contains(e.lowercased()) }
    open func export(to u: URL) throws {
        let all = childObjects(of: MDLMesh.self).map { $0 as! MDLMesh }.map { ($0, MDLTransform.globalTransform(with: $0, atTime: 0)) }, kind = u.pathExtension.lowercased()
        switch kind {
        case "obj": try WavefrontFile.write(all, u)
        case "stl": try StereoFile.write(all).write(to: u)
        case "ply": try PolygonFile.write(all).write(to: u)
        case "usd", "usda", "usdc", "usdz", "abc": unready("a model written to a file .\(kind) (.obj, .stl and .ply are written)")
        default: throw NSError(domain: "MDLErrorDomain", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unsupported file type .\(kind)"])
        }
    }
    open class func placeLightProbes(withDensity: Float, heuristic: MDLProbePlacement, using: any MDLLightProbeIrradianceDataSource) -> [MDLLightProbe] { unready("where Model I/O puts probes of light") }
}
@objc public enum MDLProbePlacement: Int, Sendable { case uniformGrid, irradianceDistribution }
public protocol MDLLightProbeIrradianceDataSource: NSObjectProtocol { var boundingBox: MDLAxisAlignedBoundingBox { get set } }
open class MDLUtility: NSObject { open class func convert(toUSDZ u: URL, writeTo o: URL) { unready("a model made into .usdz") } }
