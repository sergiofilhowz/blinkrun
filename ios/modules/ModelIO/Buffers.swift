import Foundation

// Memory for the numbers of meshes, and what says where in it they lie.

public class MDLMeshBufferMap: NSObject { public let bytes: UnsafeMutableRawPointer; private let keeps: AnyObject?; public init(bytes: UnsafeMutableRawPointer, deallocator: (() -> Void)? = nil) { (self.bytes, keeps, gone) = (bytes, nil, deallocator) }; init(_ b: UnsafeMutableRawPointer, _ k: AnyObject) { (bytes, keeps, gone) = (b, k, nil) }; private let gone: (() -> Void)?; deinit { gone?() } }
public protocol MDLMeshBuffer: NSObjectProtocol, NSCopying {
    func fill(_ data: Data, offset: Int)
    func map() -> MDLMeshBufferMap
    var length: Int { get }
    var allocator: any MDLMeshBufferAllocator { get }
    var zone: (any MDLMeshBufferZone)? { get }
    var type: MDLMeshBufferType { get }
}
public protocol MDLMeshBufferZone: NSObjectProtocol { var capacity: Int { get }; var allocator: any MDLMeshBufferAllocator { get } }
public protocol MDLMeshBufferAllocator: NSObjectProtocol {
    func newZone(_ capacity: Int) -> any MDLMeshBufferZone
    func newZoneForBuffers(withSize sizes: [NSNumber], andType types: [NSNumber]) -> any MDLMeshBufferZone
    func newBuffer(_ length: Int, type: MDLMeshBufferType) -> any MDLMeshBuffer
    func newBuffer(with data: Data, type: MDLMeshBufferType) -> any MDLMeshBuffer
    func newBuffer(from zone: (any MDLMeshBufferZone)?, length: Int, type: MDLMeshBufferType) -> (any MDLMeshBuffer)?
    func newBuffer(from zone: (any MDLMeshBufferZone)?, data: Data, type: MDLMeshBufferType) -> (any MDLMeshBuffer)?
}
open class MDLMeshBufferData: NSObject, MDLMeshBuffer, @unchecked Sendable {
    private let own: UnsafeMutableRawPointer
    public let length: Int, type: MDLMeshBufferType, zone: (any MDLMeshBufferZone)?
    fileprivate(set) var from: (any MDLMeshBufferAllocator)?
    public var allocator: any MDLMeshBufferAllocator { from ?? MDLMeshBufferDataAllocator() }
    public init(type: MDLMeshBufferType, length n: Int) {
        own = .allocate(byteCount: max(1, n), alignment: 16); own.initializeMemory(as: UInt8.self, repeating: 0, count: n)
        (self.type, length, zone) = (type, n, nil)
    }
    public init(type: MDLMeshBufferType, data: Data?) {
        let n = data?.count ?? 0
        let all = UnsafeMutableRawPointer.allocate(byteCount: max(1, n), alignment: 16)
        data?.withUnsafeBytes { if let b = $0.baseAddress { all.copyMemory(from: b, byteCount: n) } }
        own = all
        (self.type, length, zone) = (type, n, nil)
    }
    deinit { own.deallocate() }
    public var data: Data { Data(bytes: own, count: length) }
    public func fill(_ data: Data, offset: Int) { let n = min(data.count, length - offset); if n > 0 { data.withUnsafeBytes { (own + offset).copyMemory(from: $0.baseAddress!, byteCount: n) } } }
    public func map() -> MDLMeshBufferMap { MDLMeshBufferMap(own, self) }
    public func copy(with zone: NSZone? = nil) -> Any { let b = MDLMeshBufferData(type: type, data: data); b.from = from; return b }
}
open class MDLMeshBufferZoneDefault: NSObject, MDLMeshBufferZone { public let capacity: Int, allocator: any MDLMeshBufferAllocator; init(_ n: Int, _ a: any MDLMeshBufferAllocator) { (capacity, allocator) = (n, a) }; public override convenience init() { self.init(0, MDLMeshBufferDataAllocator()) } }
open class MDLMeshBufferDataAllocator: NSObject, MDLMeshBufferAllocator {
    public override init() {}
    open func newZone(_ n: Int) -> any MDLMeshBufferZone { MDLMeshBufferZoneDefault(n, self) }
    open func newZoneForBuffers(withSize s: [NSNumber], andType t: [NSNumber]) -> any MDLMeshBufferZone { MDLMeshBufferZoneDefault(s.reduce(0) { $0 + $1.intValue }, self) }
    private func mine(_ b: MDLMeshBufferData) -> MDLMeshBufferData { b.from = self; return b }
    open func newBuffer(_ n: Int, type: MDLMeshBufferType) -> any MDLMeshBuffer { mine(MDLMeshBufferData(type: type, length: n)) }
    open func newBuffer(with data: Data, type: MDLMeshBufferType) -> any MDLMeshBuffer { mine(MDLMeshBufferData(type: type, data: data)) }
    open func newBuffer(from zone: (any MDLMeshBufferZone)?, length: Int, type: MDLMeshBufferType) -> (any MDLMeshBuffer)? { newBuffer(length, type: type) }
    open func newBuffer(from zone: (any MDLMeshBufferZone)?, data: Data, type: MDLMeshBufferType) -> (any MDLMeshBuffer)? { newBuffer(with: data, type: type) }
}

open class MDLVertexAttribute: NSObject, NSCopying {
    open var name = "", format = MDLVertexFormat.invalid, offset = 0, bufferIndex = 0, time: TimeInterval = 0, initializationValue = vector_float4(0, 0, 0, 1)
    public override init() {}
    public init(name: String, format: MDLVertexFormat, offset: Int, bufferIndex: Int) { (self.name, self.format, self.offset, self.bufferIndex) = (name, format, offset, bufferIndex) }
    open func copy(with zone: NSZone? = nil) -> Any { let a = MDLVertexAttribute(name: name, format: format, offset: offset, bufferIndex: bufferIndex); (a.time, a.initializationValue) = (time, initializationValue); return a }
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? MDLVertexAttribute else { return false }; return o.name == name && o.format == format && o.offset == offset && o.bufferIndex == bufferIndex }
    open override var hash: Int { name.hashValue ^ offset }
    open override var description: String { "<MDLVertexAttribute: \(at(self)) name=\(name) format=\(format.word) offset=\(offset) bufferIndex=\(bufferIndex)>" }
}
extension MDLVertexFormat {
    /// As Apple's writes it: the kind with a large letter, how many, and whether they lie between nought and one
    var word: String {
        if self == .invalid { return "Invalid" }
        let kinds = ["UChar", "Char", "UChar", "Char", "UShort", "Short", "UShort", "Short", "UInt", "Int", "Half", "Float"], k = Int(rawValue >> 16)
        return rawValue & 0x1000 != 0 ? (k == 9 ? "UInt1010102Normalized" : "Int1010102Normalized") : kinds[k - 1] + (count > 1 ? "\(count)" : "") + ([3, 4, 7, 8].contains(k) ? "Normalized" : "")
    }
}
func at(_ o: AnyObject) -> String { "0x" + String(UInt(bitPattern: Unmanaged.passUnretained(o).toOpaque()), radix: 16) }

open class MDLVertexBufferLayout: NSObject, NSCopying {
    open var stride = 0
    public override init() {}
    public init(stride: Int) { self.stride = stride }
    open func copy(with zone: NSZone? = nil) -> Any { MDLVertexBufferLayout(stride: stride) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? MDLVertexBufferLayout)?.stride == stride }
    open override var hash: Int { stride }
    open override var description: String { "<MDLVertexBufferLayout: \(at(self)) stride=\(stride)>" }
}
/// Thirty-one places for what a corner has and for the buffers it lies in, as Metal has them
open class MDLVertexDescriptor: NSObject, NSCopying {
    open var attributes: NSMutableArray, layouts: NSMutableArray
    public override init() { attributes = NSMutableArray(array: (0..<31).map { _ in MDLVertexAttribute() }); layouts = NSMutableArray(array: (0..<31).map { _ in MDLVertexBufferLayout() }) }
    public init(vertexDescriptor d: MDLVertexDescriptor) { attributes = NSMutableArray(array: d.attributes.map { ($0 as! MDLVertexAttribute).copy() }); layouts = NSMutableArray(array: d.layouts.map { ($0 as! MDLVertexBufferLayout).copy() }) }
    open func copy(with zone: NSZone? = nil) -> Any { MDLVertexDescriptor(vertexDescriptor: self) }
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? MDLVertexDescriptor else { return false }; return o.attributes.isEqual(attributes) && o.layouts.isEqual(layouts) }
    open override var hash: Int { used.count }
    /// Those that are in use
    var used: [MDLVertexAttribute] { attributes.compactMap { $0 as? MDLVertexAttribute }.filter { $0.format != .invalid && !$0.name.isEmpty } }
    func stride(_ i: Int) -> Int { i < layouts.count ? (layouts[i] as? MDLVertexBufferLayout)?.stride ?? 0 : 0 }
    open func attributeNamed(_ n: String) -> MDLVertexAttribute? { used.first { $0.name == n } }
    open func addOrReplaceAttribute(_ a: MDLVertexAttribute) {
        for (i, b) in attributes.enumerated() { let b = b as! MDLVertexAttribute; if b.name == a.name && b.time == a.time && b.format != .invalid { attributes[i] = a; return } }
        for (i, b) in attributes.enumerated() where (b as! MDLVertexAttribute).format == .invalid { attributes[i] = a; return }
        attributes.add(a)
    }
    open func removeAttributeNamed(_ n: String) { for (i, b) in attributes.enumerated() where (b as! MDLVertexAttribute).name == n { attributes[i] = MDLVertexAttribute() } }
    open func reset() { for i in 0..<attributes.count { attributes[i] = MDLVertexAttribute() }; for i in 0..<layouts.count { layouts[i] = MDLVertexBufferLayout() } }
    open func setPackedOffsets() { var at = [Int: Int](); for a in used { a.offset = at[a.bufferIndex] ?? 0; at[a.bufferIndex] = a.offset + a.format.size } }
    open func setPackedStrides() {
        var ends = [Int: Int]()
        for a in used { ends[a.bufferIndex] = max(ends[a.bufferIndex] ?? 0, a.offset + a.format.size) }
        for i in 0..<layouts.count { (layouts[i] as! MDLVertexBufferLayout).stride = ends[i] ?? 0 }
    }
    open override var description: String { "<MDLVertexDescriptor: \(at(self)) attributes:(\n" + used.map { "    \"\($0)\"" }.joined(separator: ",\n") + "\n) layouts:(\n" + layouts.compactMap { $0 as? MDLVertexBufferLayout }.filter { $0.stride > 0 }.map { "    \"\($0)\"" }.joined(separator: ",\n") + "\n)>" }
}
open class MDLVertexAttributeData: NSObject {
    open var map: MDLMeshBufferMap, dataStart: UnsafeMutableRawPointer, stride: Int, format: MDLVertexFormat, bufferSize: Int
    init(_ m: MDLMeshBufferMap, _ offset: Int, _ stride: Int, _ f: MDLVertexFormat, _ size: Int) { (map, dataStart, self.stride, format, bufferSize) = (m, m.bytes + offset, stride, f, size) }
    func value(_ i: Int) -> SIMD4<Float> { format.read(dataStart + i * stride) }
}
