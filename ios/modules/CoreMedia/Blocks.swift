// The bytes of films: pieces of memory in a row, some of them there only once they are needed, some of them another's.

public typealias CMBlockBufferFlags = UInt32
public let kCMBlockBufferNoErr: OSStatus = 0
public var kCMBlockBufferAssureMemoryNowFlag: CMBlockBufferFlags { 1 }
public var kCMBlockBufferAlwaysCopyDataFlag: CMBlockBufferFlags { 2 }
public var kCMBlockBufferDontOptimizeDepthFlag: CMBlockBufferFlags { 4 }
public var kCMBlockBufferPermitEmptyReferenceFlag: CMBlockBufferFlags { 8 }
public var kCMBlockBufferCustomBlockSourceVersion: UInt32 { 0 }
@_foreign public struct CMBlockBufferCustomBlockSource {
    public var version: UInt32 = 0, AllocateBlock: ((UnsafeMutableRawPointer?, Int) -> UnsafeMutableRawPointer?)?, FreeBlock: ((UnsafeMutableRawPointer?, UnsafeMutableRawPointer, Int) -> Void)?, refCon: UnsafeMutableRawPointer?
    public init() {}
    public init(version: UInt32, AllocateBlock: ((UnsafeMutableRawPointer?, Int) -> UnsafeMutableRawPointer?)?, FreeBlock: ((UnsafeMutableRawPointer?, UnsafeMutableRawPointer, Int) -> Void)?, refCon: UnsafeMutableRawPointer?) {
        (self.version, self.AllocateBlock, self.FreeBlock, self.refCon) = (version, AllocateBlock, FreeBlock, refCon)
    }
}

/// A block of memory, which several may hold
final class Block: @unchecked Sendable {
    let size: Int, make: (Int) -> UnsafeMutableRawPointer?, free: ((UnsafeMutableRawPointer, Int) -> Void)?
    private(set) var at: UnsafeMutableRawPointer?
    init(_ at: UnsafeMutableRawPointer?, _ size: Int, _ free: ((UnsafeMutableRawPointer, Int) -> Void)?, make: @escaping (Int) -> UnsafeMutableRawPointer? = { .allocate(byteCount: max(1, $0), alignment: 16) }) { (self.at, self.size, self.make, self.free) = (at, size, make, free) }
    func get() -> UnsafeMutableRawPointer? { if at == nil { at = make(size) }; return at }
    deinit { if let at { free?(at, size) } }
}
public protocol CMBlockBufferProtocol {
    var startIndex: Int { get }
    var endIndex: Int { get }
    var _whole: CMBlockBuffer { get }
}
public final class CMBlockBuffer: NSObject, CMBlockBufferProtocol, CMAttachmentBearerProtocol, _CFKind, @unchecked Sendable {
    public typealias T = CMBlockBuffer
    public typealias CustomBlockAllocator = (Int) -> UnsafeMutableRawPointer?
    public typealias CustomBlockDeallocator = (UnsafeMutableRawPointer, Int) -> Void
    public enum Error {
        public static let structureAllocationFailed = failure(-12700), blockAllocationFailed = failure(-12701), badCustomBlockSource = failure(-12702), badOffsetParameter = failure(-12703), badLengthParameter = failure(-12704)
        public static let badPointerParameter = failure(-12705), emptyBlockBuffer = failure(-12706), unallocatedBlock = failure(-12707), insufficientSpace = failure(-12708)
    }
    public struct Flags: OptionSet, Sendable {
        public let rawValue: CMBlockBufferFlags
        public init(rawValue: CMBlockBufferFlags) { self.rawValue = rawValue }
        public static let assureMemoryNow = Self(rawValue: 1), alwaysCopyData = Self(rawValue: 2), dontOptimizeDepth = Self(rawValue: 4), permitEmptyReference = Self(rawValue: 8)
    }
    public struct Slice: CMBlockBufferProtocol {
        public let _whole: CMBlockBuffer, startIndex: Int, endIndex: Int
        fileprivate init(_ b: CMBlockBuffer, _ r: Range<Int>) { (_whole, startIndex, endIndex) = (b, r.lowerBound, r.upperBound) }
    }
    public class var typeID: CFTypeID { CMBlockBufferGetTypeID() }
    public var _cfType: CFTypeID { CMBlockBufferGetTypeID() }
    fileprivate(set) var pieces: [(block: Block, from: Int, count: Int)] = []
    public var _said: [String: CMAttachmentBearerAttachments.Value] = [:]
    override init() {}
    init(_ d: Data) {
        let b = Block(nil, d.count) { $0.deallocate(); _ = $1 }
        d.copyBytes(to: UnsafeMutableRawBufferPointer(start: b.get(), count: d.count), count: d.count)
        pieces = d.isEmpty ? [] : [(b, 0, d.count)]
    }
    public init(referencing o: CMBlockBuffer) { pieces = o.pieces }
    public convenience init(capacity: Int = 0, flags: Flags = []) throws { self.init() }
    public convenience init(length: Int, allocator: CFAllocator? = kCFAllocatorDefault, range: Range<Int>? = nil, flags: Flags = []) throws { self.init(); try append(length: length, allocator: allocator, range: range, flags: flags) }
    public convenience init(buffer b: UnsafeMutableRawBufferPointer, allocator: CFAllocator? = kCFAllocatorDefault, flags: Flags = []) throws { self.init(); try append(buffer: b, allocator: allocator, flags: flags) }
    public convenience init(buffer b: Swift.Slice<UnsafeMutableRawBufferPointer>, allocator: CFAllocator? = kCFAllocatorDefault, flags: Flags = []) throws { self.init(); try append(buffer: b, allocator: allocator, flags: flags) }
    public convenience init(length: Int, allocator: @escaping CustomBlockAllocator, deallocator: @escaping CustomBlockDeallocator, range: Range<Int>? = nil, flags: Flags = []) throws { self.init(); try append(length: length, allocator: allocator, deallocator: deallocator, range: range, flags: flags) }
    public convenience init(buffer b: UnsafeMutableRawBufferPointer, deallocator: @escaping CustomBlockDeallocator, flags: Flags = []) throws { self.init(); try append(buffer: b, deallocator: deallocator, flags: flags) }
    public convenience init(buffer b: Swift.Slice<UnsafeMutableRawBufferPointer>, deallocator: @escaping CustomBlockDeallocator, flags: Flags = []) throws { self.init(); try append(buffer: b, deallocator: deallocator, flags: flags) }
    public convenience init<T: CMBlockBufferProtocol>(bufferReference b: T, flags: Flags = []) throws { self.init(); try append(bufferReference: b, flags: flags) }

    public func append(length: Int, allocator: CFAllocator? = kCFAllocatorDefault, range: Range<Int>? = nil, flags: Flags = []) throws { try done(add(Block(nil, length, freed), range ?? 0..<length, flags)) }
    public func append(length: Int, allocator: @escaping CustomBlockAllocator, deallocator: @escaping CustomBlockDeallocator, range: Range<Int>? = nil, flags: Flags = []) throws { try done(add(Block(nil, length, deallocator, make: allocator), range ?? 0..<length, flags)) }
    /// Memory that is there already becomes this one's.
    public func append(buffer b: UnsafeMutableRawBufferPointer, allocator: CFAllocator? = kCFAllocatorDefault, flags: Flags = []) throws { try append(buffer: b[...], allocator: allocator, flags: flags) }
    public func append(buffer b: Swift.Slice<UnsafeMutableRawBufferPointer>, allocator: CFAllocator? = kCFAllocatorDefault, flags: Flags = []) throws { try append(buffer: b, deallocator: allocator === kCFAllocatorNull ? { _, _ in } : freed, flags: flags) }
    public func append(buffer b: UnsafeMutableRawBufferPointer, deallocator: @escaping CustomBlockDeallocator, flags: Flags = []) throws { try append(buffer: b[...], deallocator: deallocator, flags: flags) }
    public func append(buffer b: Swift.Slice<UnsafeMutableRawBufferPointer>, deallocator: @escaping CustomBlockDeallocator, flags: Flags = []) throws {
        guard let at = b.base.baseAddress else { throw Error.badPointerParameter }
        try done(add(Block(at, b.base.count, deallocator), b.startIndex..<b.endIndex, flags))
    }
    public func append<T: CMBlockBufferProtocol>(bufferReference b: T, flags: Flags = []) throws { try done(add(b._whole, b.startIndex, b.endIndex - b.startIndex, flags)) }
    fileprivate func add(_ b: Block, _ r: Range<Int>, _ f: Flags) -> OSStatus {
        guard b.size > 0 else { return -12704 }
        guard r.lowerBound >= 0, r.lowerBound <= b.size else { return -12703 }
        guard r.upperBound <= b.size else { return -12704 }
        if f.contains(.assureMemoryNow), b.get() == nil { return -12701 }
        pieces.append((b, r.lowerBound, r.count))
        return 0
    }
    /// A part of another, which goes on being that one's memory
    fileprivate func add(_ o: CMBlockBuffer, _ at: Int, _ n: Int, _ f: Flags) -> OSStatus {
        if o.pieces.isEmpty { return f.contains(.permitEmptyReference) ? 0 : -12706 }
        if let wrong = o.wrong(at, n) { return wrong }
        pieces += o.part(at, n)
        return f.contains(.assureMemoryNow) ? assure() : 0
    }
    fileprivate func wrong(_ at: Int, _ n: Int) -> OSStatus? { at < 0 || at > dataLength ? -12703 : n < 0 || at + n > dataLength ? -12704 : nil }
    fileprivate func part(_ at: Int, _ n: Int) -> [(block: Block, from: Int, count: Int)] {
        var all: [(block: Block, from: Int, count: Int)] = [], begin = 0
        for p in pieces {
            let (a, b) = (max(at, begin), min(at + n, begin + p.count))
            if a < b { all.append((p.block, p.from + a - begin, b - a)) }
            begin += p.count
        }
        return all
    }
    fileprivate func assure() -> OSStatus { pieces.isEmpty ? -12706 : pieces.allSatisfy { $0.block.get() != nil } ? 0 : -12701 }
    /// Each piece of a part in turn, and how far into the part it begins
    fileprivate func each(_ at: Int, _ n: Int, making: Bool = false, _ body: (UnsafeMutableRawBufferPointer, Int) -> Void) -> OSStatus {
        if pieces.isEmpty { return -12706 }
        if let wrong = wrong(at, n) { return wrong }
        var far = 0
        for p in part(at, n) {
            guard let m = making ? p.block.get() : p.block.at else { return making ? -12701 : -12707 }
            body(UnsafeMutableRawBufferPointer(start: m + p.from, count: p.count), far)
            far += p.count
        }
        return 0
    }
    fileprivate func pointer(_ at: Int) -> (UnsafeMutableRawBufferPointer?, OSStatus) {
        if pieces.isEmpty { return (nil, -12706) }
        guard at >= 0, at < dataLength, let p = part(at, dataLength - at).first else { return (nil, -12703) }
        return p.block.at.map { (UnsafeMutableRawBufferPointer(start: $0 + p.from, count: p.count), 0) } ?? (nil, -12707)
    }
    public func assureBlockMemory() throws { try done(assure()) }
    public var isEmpty: Bool { pieces.isEmpty }
    public var startIndex: Int { 0 }
    public var endIndex: Int { pieces.reduce(0) { $0 + $1.count } }
    public var _whole: CMBlockBuffer { self }
    public subscript(r: Range<Int>) -> Slice { Slice(self, r) }
    public subscript(r: ClosedRange<Int>) -> Slice { Slice(self, r.lowerBound..<r.upperBound + 1) }
    public subscript(r: PartialRangeFrom<Int>) -> Slice { Slice(self, r.lowerBound..<endIndex) }
    public subscript(r: PartialRangeUpTo<Int>) -> Slice { Slice(self, 0..<r.upperBound) }
    public subscript(r: PartialRangeThrough<Int>) -> Slice { Slice(self, 0..<r.upperBound + 1) }
    public subscript(r: UnboundedRange) -> Slice { Slice(self, 0..<endIndex) }
    public func withUnsafeMutableBytes<R>(atOffset at: Int = 0, _ body: (UnsafeMutableRawBufferPointer) throws -> R) throws -> R {
        let (p, r) = pointer(at)
        try done(r)
        return try body(p!)
    }
}
private func freed(_ p: UnsafeMutableRawPointer, _ n: Int) { p.deallocate() }
extension CMBlockBufferProtocol {
    public var dataLength: Int { endIndex - startIndex }
    public func copyDataBytes(to d: UnsafeMutableRawBufferPointer) throws { if d.count < dataLength { throw CMBlockBuffer.Error.insufficientSpace }; try done(_whole.each(startIndex, dataLength) { p, at in (d.baseAddress! + at).copyMemory(from: p.baseAddress!, byteCount: p.count) }) }
    public func dataBytes() throws -> Data {
        var d = Data(count: dataLength)
        if !d.isEmpty { try d.withUnsafeMutableBytes { try copyDataBytes(to: $0) } }
        return d
    }
    public func fillDataBytes(with b: UInt8) throws { try done(_whole.each(startIndex, dataLength, making: true) { p, _ in p.initializeMemory(as: UInt8.self, repeating: b) }) }
    public func replaceDataBytes(with s: UnsafeRawBufferPointer) throws { try done(_whole.each(startIndex, s.count, making: true) { p, at in p.baseAddress!.copyMemory(from: s.baseAddress! + at, byteCount: p.count) }) }
    public var isContiguous: Bool { _whole.part(startIndex, dataLength).count == 1 }
    public func makeContiguous(allocator: CFAllocator? = kCFAllocatorDefault, flags: CMBlockBuffer.Flags = []) throws -> CMBlockBuffer { try makeContiguous(allocator: { .allocate(byteCount: max(1, $0), alignment: 16) }, deallocator: freed, flags: flags) }
    /// What lies in one piece isn't copied unless that is asked for.
    public func makeContiguous(allocator: @escaping CMBlockBuffer.CustomBlockAllocator, deallocator: @escaping CMBlockBuffer.CustomBlockDeallocator, flags: CMBlockBuffer.Flags = []) throws -> CMBlockBuffer {
        if isContiguous, !flags.contains(.alwaysCopyData) { return try CMBlockBuffer(bufferReference: self, flags: flags) }
        let one = try CMBlockBuffer(length: dataLength, allocator: allocator, deallocator: deallocator, flags: flags.union(.assureMemoryNow))
        try one.withUnsafeMutableBytes { try copyDataBytes(to: $0) }
        return one
    }
    public func withContiguousStorage<R>(_ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { let one = try makeContiguous(); return try one.withUnsafeMutableBytes { try body(UnsafeRawBufferPointer($0)) } }
}
public func CMBlockBufferGetTypeID() -> CFTypeID { 283 }
private func custom(_ at: UnsafeMutableRawPointer?, _ n: Int, _ a: CFAllocator?, _ s: UnsafePointer<CMBlockBufferCustomBlockSource>?) -> Block {
    guard let s = s?.pointee else { return Block(at, n, a === kCFAllocatorNull ? nil : freed) }
    return Block(at, n, { s.FreeBlock?(s.refCon, $0, $1) }, make: { s.AllocateBlock?(s.refCon, $0) })
}
public func CMBlockBufferCreateEmpty(allocator: CFAllocator?, capacity: UInt32, flags: CMBlockBufferFlags, blockBufferOut out: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { out.pointee = CMBlockBuffer(); return 0 }
public func CMBlockBufferCreateWithMemoryBlock(allocator: CFAllocator?, memoryBlock: UnsafeMutableRawPointer?, blockLength: Int, blockAllocator: CFAllocator?, customBlockSource: UnsafePointer<CMBlockBufferCustomBlockSource>?, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags, blockBufferOut out: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus {
    let b = CMBlockBuffer(), r = CMBlockBufferAppendMemoryBlock(b, memoryBlock: memoryBlock, length: blockLength, blockAllocator: blockAllocator, customBlockSource: customBlockSource, offsetToData: offsetToData, dataLength: dataLength, flags: flags)
    out.pointee = r == 0 ? b : nil
    return r
}
public func CMBlockBufferCreateWithBufferReference(allocator: CFAllocator?, referenceBuffer o: CMBlockBuffer, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags, blockBufferOut out: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus {
    let b = CMBlockBuffer(), r = CMBlockBufferAppendBufferReference(b, targetBBuf: o, offsetToData: offsetToData, dataLength: dataLength, flags: flags)
    out.pointee = r == 0 ? b : nil
    return r
}
public func CMBlockBufferCreateContiguous(allocator: CFAllocator?, sourceBuffer o: CMBlockBuffer, blockAllocator: CFAllocator?, customBlockSource: UnsafePointer<CMBlockBufferCustomBlockSource>?, offsetToData at: Int, dataLength n: Int, flags: CMBlockBufferFlags, blockBufferOut out: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus {
    if let wrong = o.wrong(at, n) { return wrong }
    let n = n == 0 ? o.dataLength - at : n, from = custom(nil, n, blockAllocator, customBlockSource)
    do { out.pointee = try o[at..<at + n].makeContiguous(allocator: from.make, deallocator: from.free ?? freed, flags: .init(rawValue: flags)); return 0 } catch { return OSStatus((error as NSError).code) }
}
public func CMBlockBufferAppendMemoryBlock(_ b: CMBlockBuffer, memoryBlock: UnsafeMutableRawPointer?, length: Int, blockAllocator: CFAllocator?, customBlockSource: UnsafePointer<CMBlockBufferCustomBlockSource>?, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags) -> OSStatus {
    guard offsetToData >= 0 else { return -12703 }
    guard dataLength >= 0 else { return -12704 }
    return b.add(custom(memoryBlock, length, blockAllocator, customBlockSource), offsetToData..<offsetToData + dataLength, .init(rawValue: flags))
}
public func CMBlockBufferAppendBufferReference(_ b: CMBlockBuffer, targetBBuf o: CMBlockBuffer, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags) -> OSStatus { b.add(o, offsetToData, dataLength == 0 ? o.dataLength - offsetToData : dataLength, .init(rawValue: flags)) }
public func CMBlockBufferAssureBlockMemory(_ b: CMBlockBuffer) -> OSStatus { b.assure() }
public func CMBlockBufferAccessDataBytes(_ b: CMBlockBuffer, atOffset at: Int, length n: Int, temporaryBlock: UnsafeMutableRawPointer, returnedPointerOut out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> OSStatus {
    let (p, r) = b.pointer(at)
    guard let p else { return r }
    if let wrong = b.wrong(at, n) { return wrong }
    out.pointee = (p.count >= n ? p.baseAddress! : temporaryBlock).assumingMemoryBound(to: CChar.self)
    return p.count >= n ? 0 : CMBlockBufferCopyDataBytes(b, atOffset: at, dataLength: n, destination: temporaryBlock)
}
public func CMBlockBufferCopyDataBytes(_ b: CMBlockBuffer, atOffset at: Int, dataLength n: Int, destination d: UnsafeMutableRawPointer) -> OSStatus { b.each(at, n) { p, far in (d + far).copyMemory(from: p.baseAddress!, byteCount: p.count) } }
public func CMBlockBufferReplaceDataBytes(with s: UnsafeRawPointer, blockBuffer b: CMBlockBuffer, offsetIntoDestination at: Int, dataLength n: Int) -> OSStatus { b.each(at, n, making: true) { p, far in p.baseAddress!.copyMemory(from: s + far, byteCount: p.count) } }
public func CMBlockBufferFillDataBytes(with c: CChar, blockBuffer b: CMBlockBuffer, offsetIntoDestination at: Int, dataLength n: Int) -> OSStatus { b.each(at, n == 0 ? b.dataLength - at : n, making: true) { p, _ in p.initializeMemory(as: CChar.self, repeating: c) } }
public func CMBlockBufferGetDataPointer(_ b: CMBlockBuffer, atOffset at: Int, lengthAtOffsetOut n: UnsafeMutablePointer<Int>?, totalLengthOut all: UnsafeMutablePointer<Int>?, dataPointerOut out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> OSStatus {
    let (p, r) = b.pointer(at)
    n?.pointee = p?.count ?? 0
    all?.pointee = b.dataLength
    out?.pointee = p?.baseAddress?.assumingMemoryBound(to: CChar.self)
    return r
}
public func CMBlockBufferGetDataLength(_ b: CMBlockBuffer) -> Int { b.dataLength }
public func CMBlockBufferIsRangeContiguous(_ b: CMBlockBuffer, atOffset at: Int, length n: Int) -> Bool { b.wrong(at, n) == nil && b.part(at, n == 0 ? b.dataLength - at : n).count == 1 }
public func CMBlockBufferIsEmpty(_ b: CMBlockBuffer) -> Bool { b.isEmpty }
