import Darwin

// Bytes in pieces that are never copied to be put together or cut: each piece is a part of a block, which goes when nobody has a part of it.

private final class Block: @unchecked Sendable {
    let bytes: UnsafeRawPointer, count: Int, end: DispatchData.Deallocator
    init(_ bytes: UnsafeRawPointer, _ count: Int, _ end: DispatchData.Deallocator) { (self.bytes, self.count, self.end) = (bytes, count, end) }
    deinit {
        switch end {
        case .free: UnsafeMutableRawPointer(mutating: bytes).deallocate()
        case .unmap: munmap(UnsafeMutableRawPointer(mutating: bytes), count)
        case .custom(let queue, let body): (queue ?? DispatchQueue.global()).async { body() }
        }
    }
}
private struct Piece {
    let block: Block, bytes: UnsafeRawPointer, count: Int
    /// Where it begins in the whole
    var at: Int
    var raw: UnsafeRawBufferPointer { return UnsafeRawBufferPointer(start: bytes, count: count) }
}

public struct DispatchData: RandomAccessCollection, @unchecked Sendable {
    public enum Deallocator {
        case free, unmap, custom(DispatchQueue?, @convention(block) () -> Void)
    }
    public typealias Element = UInt8
    public typealias Index = Int
    public typealias Iterator = DispatchDataIterator
    public typealias SubSequence = Slice<DispatchData>
    fileprivate var pieces: [Piece]
    public private(set) var count: Int
    public static let empty = DispatchData()
    private init() { (pieces, count) = ([], 0) }
    private init(_ block: Block) { (pieces, count) = ([Piece(block: block, bytes: block.bytes, count: block.count, at: 0)], block.count) }
    private init(copied bytes: UnsafeRawPointer?, _ count: Int) {
        self.init()
        guard let bytes, count > 0 else { return }
        let to = UnsafeMutableRawPointer.allocate(byteCount: count, alignment: 16)
        to.copyMemory(from: bytes, byteCount: count)
        self.init(Block(to, count, .free))
    }
    public init(bytes buffer: UnsafeRawBufferPointer) { self.init(copied: buffer.baseAddress, buffer.count) }
    public init(bytes buffer: UnsafeBufferPointer<UInt8>) { self.init(copied: buffer.baseAddress, buffer.count) }
    public init(bytesNoCopy bytes: UnsafeRawBufferPointer, deallocator: Deallocator = .free) {
        self.init()
        guard let base = bytes.baseAddress else { return }
        let block = Block(base, bytes.count, deallocator)
        if bytes.count > 0 { self.init(block) }
    }

    public var startIndex: Int { return 0 }
    public var endIndex: Int { return count }
    public func index(after i: Int) -> Int { return i + 1 }
    public func index(before i: Int) -> Int { return i - 1 }
    public func makeIterator() -> DispatchDataIterator { return DispatchDataIterator(self) }
    /// Which piece a byte is in
    private func piece(_ at: Int) -> Int {
        precondition(at >= 0 && at < count, "Index out of range")
        var low = 0, high = pieces.count - 1
        while low < high {
            let middle = (low + high + 1) / 2
            if pieces[middle].at <= at { low = middle } else { high = middle - 1 }
        }
        return low
    }
    public subscript(index: Int) -> UInt8 {
        let p = pieces[piece(index)]
        return p.bytes.load(fromByteOffset: index - p.at, as: UInt8.self)
    }
    public subscript(bounds: Range<Int>) -> Slice<DispatchData> { return Slice(base: self, bounds: bounds) }
    public func subdata(in range: Range<Int>) -> DispatchData {
        var out = DispatchData()
        each(range) { out.add($0.block, $0.bytes, $0.count) }
        return out
    }
    /// The parts of a range, a piece at a time
    private func each(_ range: Range<Int>, _ body: (Piece) -> Void) {
        let from = Swift.max(0, range.lowerBound), to = Swift.min(count, range.upperBound)
        guard from < to else { return }
        for p in pieces[piece(from)...] {
            if p.at >= to { return }
            let low = Swift.max(from, p.at), high = Swift.min(to, p.at + p.count)
            body(Piece(block: p.block, bytes: p.bytes + (low - p.at), count: high - low, at: low - from))
        }
    }
    private mutating func add(_ block: Block, _ bytes: UnsafeRawPointer, _ n: Int) {
        pieces.append(Piece(block: block, bytes: bytes, count: n, at: count))
        count += n
    }

    public mutating func append(_ other: DispatchData) { for p in other.pieces { add(p.block, p.bytes, p.count) } }
    public mutating func append(_ bytes: UnsafeRawBufferPointer) { append(DispatchData(bytes: bytes)) }
    public mutating func append(_ bytes: UnsafePointer<UInt8>, count: Int) { append(DispatchData(copied: bytes, count)) }
    public mutating func append<SourceType>(_ buffer: UnsafeBufferPointer<SourceType>) { append(DispatchData(bytes: UnsafeRawBufferPointer(buffer))) }

    /// All of it in one place, for as long as it is looked at.
    public func withUnsafeBytes<Result, ContentType>(body: (UnsafePointer<ContentType>) throws -> Result) rethrows -> Result {
        if pieces.count == 1 { return try body(pieces[0].bytes.assumingMemoryBound(to: ContentType.self)) }
        let room = UnsafeMutableRawPointer.allocate(byteCount: Swift.max(1, count), alignment: 16)
        defer { room.deallocate() }
        for p in pieces { (room + p.at).copyMemory(from: p.bytes, byteCount: p.count) }
        return try body(UnsafePointer(room.assumingMemoryBound(to: ContentType.self)))
    }
    public func enumerateBytes(_ block: (UnsafeBufferPointer<UInt8>, Int, inout Bool) -> Void) {
        var stop = false
        for p in pieces where !stop { block(UnsafeBufferPointer(start: p.bytes.assumingMemoryBound(to: UInt8.self), count: p.count), p.at, &stop) }
    }
    public func copyBytes(to pointer: UnsafeMutablePointer<UInt8>, count: Int) { copyBytes(to: pointer, from: 0..<count) }
    public func copyBytes(to pointer: UnsafeMutableRawBufferPointer, count: Int) { copyBytes(to: pointer, from: 0..<count) }
    public func copyBytes(to pointer: UnsafeMutablePointer<UInt8>, from range: Range<Int>) { each(range) { (UnsafeMutableRawPointer(pointer) + $0.at).copyMemory(from: $0.bytes, byteCount: $0.count) } }
    public func copyBytes(to pointer: UnsafeMutableRawBufferPointer, from range: Range<Int>) {
        guard let to = pointer.baseAddress else { return }
        each(range.lowerBound..<Swift.min(range.upperBound, range.lowerBound + pointer.count)) { (to + $0.at).copyMemory(from: $0.bytes, byteCount: $0.count) }
    }
    /// As many whole ones as there are and as there is room for; how many bytes that was.
    @discardableResult public func copyBytes<DestinationType>(to buffer: UnsafeMutableBufferPointer<DestinationType>, from range: Range<Int>? = nil) -> Int {
        guard count > 0 else { return 0 }
        let range = range ?? 0..<count
        precondition(range.lowerBound >= 0 && range.upperBound <= count, "range extends outside the bounds of the data")
        let size = MemoryLayout<DestinationType>.stride, n = Swift.min(buffer.count * size, range.count)
        if n > 0, let to = buffer.baseAddress { each(range.lowerBound..<range.lowerBound + n) { (UnsafeMutableRawPointer(to) + $0.at).copyMemory(from: $0.bytes, byteCount: $0.count) } }
        return n
    }
    /// The piece that a byte is in, and where that begins.
    public func region(location: Int) -> (data: DispatchData, offset: Int) {
        guard location >= 0, location < count else { return (.empty, count) }
        let p = pieces[piece(location)]
        var one = DispatchData()
        one.add(p.block, p.bytes, p.count)
        return (one, p.at)
    }
    /// Each piece and where it begins, for Foundation
    public var _pieces: [(UnsafeRawBufferPointer, Int)] { return pieces.map { ($0.raw, $0.at) } }
}
public struct DispatchDataIterator: IteratorProtocol, Sequence {
    private let all: DispatchData
    private var piece = 0, at = 0
    public init(_data: DispatchData) { all = _data }
    fileprivate init(_ data: DispatchData) { all = data }
    public mutating func next() -> UInt8? {
        guard piece < all.pieces.count else { return nil }
        let p = all.pieces[piece], byte = p.bytes.load(fromByteOffset: at, as: UInt8.self)
        at += 1
        if at == p.count { (piece, at) = (piece + 1, 0) }
        return byte
    }
}
