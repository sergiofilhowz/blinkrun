import Foundation
import Native

// The C functions of <compression.h>, and the filters that Swift has over them. What packs and unpacks is packages/swift/src/pack
// and packages/net/src/deflate; a stream has one of it, and bytes that there was no room for yet.

public struct compression_algorithm: RawRepresentable, Hashable, Sendable {
    public var rawValue: UInt32
    public init(_ rawValue: UInt32) { self.rawValue = rawValue }
    public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public let COMPRESSION_LZ4 = compression_algorithm(0x100), COMPRESSION_LZ4_RAW = compression_algorithm(0x101), COMPRESSION_ZLIB = compression_algorithm(0x205)
public let COMPRESSION_LZMA = compression_algorithm(0x306), COMPRESSION_LZBITMAP = compression_algorithm(0x702), COMPRESSION_LZFSE = compression_algorithm(0x801), COMPRESSION_BROTLI = compression_algorithm(0xB02)

public struct compression_stream_operation: RawRepresentable, Hashable, Sendable {
    public var rawValue: UInt32
    public init(_ rawValue: UInt32) { self.rawValue = rawValue }
    public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public let COMPRESSION_STREAM_ENCODE = compression_stream_operation(0), COMPRESSION_STREAM_DECODE = compression_stream_operation(1)

public struct compression_stream_flags: RawRepresentable, Hashable, Sendable {
    public var rawValue: UInt32
    public init(_ rawValue: UInt32) { self.rawValue = rawValue }
    public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public let COMPRESSION_STREAM_FINALIZE = compression_stream_flags(1)

public struct compression_status: RawRepresentable, Hashable, Sendable {
    public var rawValue: Int32
    public init(_ rawValue: Int32) { self.rawValue = rawValue }
    public init(rawValue: Int32) { self.rawValue = rawValue }
}
public let COMPRESSION_STATUS_OK = compression_status(0), COMPRESSION_STATUS_ERROR = compression_status(-1), COMPRESSION_STATUS_END = compression_status(1)

public struct compression_stream {
    public var dst_ptr: UnsafeMutablePointer<UInt8>
    public var dst_size: Int
    public var src_ptr: UnsafePointer<UInt8>
    public var src_size: Int
    public var state: UnsafeMutableRawPointer?
    public init(dst_ptr: UnsafeMutablePointer<UInt8>, dst_size: Int, src_ptr: UnsafePointer<UInt8>, src_size: Int, state: UnsafeMutableRawPointer?) {
        self.dst_ptr = dst_ptr; self.dst_size = dst_size; self.src_ptr = src_ptr; self.src_size = src_size; self.state = state
    }
}

/// What the native side calls it. Nobody here writes Brotli, and LZBITMAP is described nowhere.
func named(_ a: compression_algorithm, packs: Bool) -> String? {
    switch a {
    case COMPRESSION_LZ4: return packs ? "to lz4" : "lz4"
    case COMPRESSION_LZ4_RAW: return packs ? "to lz4 alone" : "lz4 alone"
    case COMPRESSION_ZLIB: return packs ? "to raw" : "raw"
    case COMPRESSION_LZMA: return packs ? "to xz" : "xz"
    case COMPRESSION_LZFSE: return packs ? "to lzfse" : "lzfse"
    case COMPRESSION_BROTLI: if packs { unready("Compression: writing Brotli") }; return "br"
    case COMPRESSION_LZBITMAP: unready("Compression: LZBITMAP")
    default: return nil
    }
}

public func compression_encode_scratch_buffer_size(_ algorithm: compression_algorithm) -> Int { return 0 }
public func compression_decode_scratch_buffer_size(_ algorithm: compression_algorithm) -> Int { return 0 }

@discardableResult
public func compression_encode_buffer(_ dst_buffer: UnsafeMutablePointer<UInt8>, _ dst_size: Int, _ src_buffer: UnsafePointer<UInt8>, _ src_size: Int, _ scratch_buffer: UnsafeMutableRawPointer?, _ algorithm: compression_algorithm) -> Int {
    guard let name = named(algorithm, packs: true) else { return 0 }
    // Of nothing LZ4 makes its end alone, and without a frame nothing.
    if src_size == 0, algorithm == COMPRESSION_LZ4 || algorithm == COMPRESSION_LZ4_RAW {
        let end: [UInt8] = algorithm == COMPRESSION_LZ4 && dst_size >= 4 ? [0x62, 0x76, 0x34, 0x24] : []
        for i in end.indices { dst_buffer[i] = end[i] }
        return end.count
    }
    let packer = _Unpacker(name), first = packer.push(UnsafeRawBufferPointer(start: src_buffer, count: src_size)) ?? [], rest = packer.finish()
    guard first.count + rest.count <= dst_size else { return 0 }
    first.withUnsafeBufferPointer { if let from = $0.baseAddress { dst_buffer.update(from: from, count: $0.count) } }
    rest.withUnsafeBufferPointer { if let from = $0.baseAddress { (dst_buffer + first.count).update(from: from, count: $0.count) } }
    return first.count + rest.count
}

/// Without enough room there is as much as fits, of LZMA nothing; and nothing of what was cut off.
@discardableResult
public func compression_decode_buffer(_ dst_buffer: UnsafeMutablePointer<UInt8>, _ dst_size: Int, _ src_buffer: UnsafePointer<UInt8>, _ src_size: Int, _ scratch_buffer: UnsafeMutableRawPointer?, _ algorithm: compression_algorithm) -> Int {
    guard let name = named(algorithm, packs: false) else { return 0 }
    let unpacker = _Unpacker(name)
    guard let made = unpacker.push(UnsafeRawBufferPointer(start: src_buffer, count: src_size)), unpacker.isOver || made.count >= dst_size, algorithm != COMPRESSION_LZMA || made.count <= dst_size else { return 0 }
    let count = min(made.count, dst_size)
    made.withUnsafeBufferPointer { if count > 0 { dst_buffer.update(from: $0.baseAddress!, count: count) } }
    return count
}

private final class Running {
    let unpacker: _Unpacker, packs: Bool
    var waiting: [UInt8] = [], at = 0, finished = false
    init(_ name: String, packs: Bool) { unpacker = _Unpacker(name); self.packs = packs }
}

public func compression_stream_init(_ stream: UnsafeMutablePointer<compression_stream>, _ operation: compression_stream_operation, _ algorithm: compression_algorithm) -> compression_status {
    guard operation.rawValue < 2, algorithm != COMPRESSION_LZ4_RAW, let name = named(algorithm, packs: operation == COMPRESSION_STREAM_ENCODE) else { return COMPRESSION_STATUS_ERROR }
    UnsafeMutableRawPointer(stream).advanced(by: MemoryLayout<compression_stream>.offset(of: \.state)!).storeBytes(of: Unmanaged.passRetained(Running(name, packs: operation == COMPRESSION_STREAM_ENCODE)).toOpaque(), as: UnsafeMutableRawPointer?.self)
    return COMPRESSION_STATUS_OK
}

@discardableResult
public func compression_stream_process(_ stream: UnsafeMutablePointer<compression_stream>, _ flags: Int32) -> compression_status {
    guard let state = stream.pointee.state else { return COMPRESSION_STATUS_ERROR }
    let s = Unmanaged<Running>.fromOpaque(state).takeUnretainedValue(), ends = flags & 1 != 0
    /// Hands out what waits, as much as there is room for.
    func give() {
        let n = min(stream.pointee.dst_size, s.waiting.count - s.at)
        if n > 0 {
            s.waiting.withUnsafeBufferPointer { stream.pointee.dst_ptr.update(from: $0.baseAddress! + s.at, count: n) }
            stream.pointee.dst_ptr += n; stream.pointee.dst_size -= n; s.at += n
        }
        if s.at == s.waiting.count { s.waiting = []; s.at = 0 }
    }
    give()
    if s.waiting.isEmpty, stream.pointee.src_size > 0, !s.finished, s.packs || !s.unpacker.isOver {
        guard let made = s.unpacker.push(UnsafeRawBufferPointer(start: stream.pointee.src_ptr, count: stream.pointee.src_size)) else { return COMPRESSION_STATUS_ERROR }
        stream.pointee.src_ptr += stream.pointee.src_size; stream.pointee.src_size = 0
        s.waiting = made; give()
    }
    if s.waiting.isEmpty, ends, s.packs, !s.finished, stream.pointee.src_size == 0 { s.finished = true; s.waiting = s.unpacker.finish(); give() }
    if !s.waiting.isEmpty { return COMPRESSION_STATUS_OK }
    if s.packs ? s.finished : s.unpacker.isOver { return COMPRESSION_STATUS_END }
    // What is to be read ends before its end.
    return ends && !s.packs ? COMPRESSION_STATUS_ERROR : COMPRESSION_STATUS_OK
}

@discardableResult
public func compression_stream_destroy(_ stream: UnsafeMutablePointer<compression_stream>) -> compression_status {
    guard let state = stream.pointee.state else { return COMPRESSION_STATUS_ERROR }
    Unmanaged<Running>.fromOpaque(state).release()
    stream.pointee.state = nil
    return COMPRESSION_STATUS_OK
}

public enum Algorithm: CaseIterable, RawRepresentable, Sendable {
    case lzfse, zlib, lz4, lzma, lzbitmap, brotli
    public init?(rawValue: compression_algorithm) {
        guard let one = Algorithm.allCases.first(where: { $0.rawValue == rawValue }) else { return nil }
        self = one
    }
    public var rawValue: compression_algorithm {
        switch self {
        case .lzfse: return COMPRESSION_LZFSE
        case .zlib: return COMPRESSION_ZLIB
        case .lz4: return COMPRESSION_LZ4
        case .lzma: return COMPRESSION_LZMA
        case .lzbitmap: return COMPRESSION_LZBITMAP
        case .brotli: return COMPRESSION_BROTLI
        }
    }
}

public enum FilterOperation: RawRepresentable, Sendable {
    case compress, decompress
    public init?(rawValue: compression_stream_operation) {
        switch rawValue {
        case COMPRESSION_STREAM_ENCODE: self = .compress
        case COMPRESSION_STREAM_DECODE: self = .decompress
        default: return nil
        }
    }
    public var rawValue: compression_stream_operation { switch self { case .compress: return COMPRESSION_STREAM_ENCODE; case .decompress: return COMPRESSION_STREAM_DECODE } }
}

public enum FilterError: Error {
    /// It can't begin.
    case invalidState
    /// What it was given is nothing that was packed, or comes after the end.
    case invalidData
}

/// A stream with a place of its own, and a room for what comes out
private final class Process {
    let stream = UnsafeMutablePointer<compression_stream>.allocate(capacity: 1), room: UnsafeMutablePointer<UInt8>, capacity: Int
    init(_ operation: FilterOperation, _ algorithm: Algorithm, capacity: Int) throws {
        room = .allocate(capacity: max(capacity, 1)); self.capacity = capacity
        stream.initialize(to: compression_stream(dst_ptr: room, dst_size: 0, src_ptr: UnsafePointer(room), src_size: 0, state: nil))
        guard compression_stream_init(stream, operation.rawValue, algorithm.rawValue) == COMPRESSION_STATUS_OK else { throw FilterError.invalidState }
    }
    deinit { compression_stream_destroy(stream); stream.deallocate(); room.deallocate() }
    func step(finalizing: Bool) throws -> compression_status {
        let status = compression_stream_process(stream, finalizing ? 1 : 0)
        if status == COMPRESSION_STATUS_ERROR { throw FilterError.invalidData }
        return status
    }
}

public class OutputFilter {
    private let process: Process, writeBlock: (Data?) throws -> Void
    private var finalized = false
    public init(_ operation: FilterOperation, using algorithm: Algorithm, bufferCapacity: Int = 65536, writingTo writeBlock: @escaping (Data?) throws -> Void) throws {
        process = try Process(operation, algorithm, capacity: bufferCapacity); self.writeBlock = writeBlock
    }
    deinit { try? finalize() }
    private func step(finalizing: Bool) throws -> compression_status {
        process.stream.pointee.dst_ptr = process.room; process.stream.pointee.dst_size = process.capacity
        let status = try process.step(finalizing: finalizing), made = process.capacity - process.stream.pointee.dst_size
        if made > 0 { try writeBlock(Data(bytes: process.room, count: made)) }
        return status
    }
    public func write<D: DataProtocol>(_ data: D?) throws {
        guard let data, !data.isEmpty else { return try finalize() }
        if finalized { throw FilterError.invalidData }
        for region in data.regions {
            try region.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) throws -> Void in
                guard let from = bytes.bindMemory(to: UInt8.self).baseAddress else { return }
                process.stream.pointee.src_ptr = from; process.stream.pointee.src_size = bytes.count
                while process.stream.pointee.src_size > 0 { if try step(finalizing: false) == COMPRESSION_STATUS_END { break } }
            }
        }
    }
    public func finalize() throws {
        if finalized { return }
        finalized = true
        process.stream.pointee.src_size = 0
        while try step(finalizing: true) != COMPRESSION_STATUS_END {}
        try writeBlock(nil)
    }
}

public class InputFilter<D: DataProtocol> {
    private let process: Process, readBlock: (Int) throws -> D?
    private var noMore = false, over = false, begun = false
    public init(_ operation: FilterOperation, using algorithm: Algorithm, bufferCapacity: Int = 65536, readingFrom readBlock: @escaping (Int) throws -> D?) throws {
        process = try Process(operation, algorithm, capacity: bufferCapacity); self.readBlock = readBlock
    }
    private var given: [UInt8] = []
    public func readData(ofLength count: Int) throws -> Data? {
        precondition(count > 0, "number of bytes to read can't be 0")
        if over { return nil }
        var out = [UInt8](repeating: 0, count: count), left = count
        try out.withUnsafeMutableBufferPointer { to throws -> Void in
            let s = process.stream
            s.pointee.dst_ptr = to.baseAddress!; s.pointee.dst_size = count
            while s.pointee.dst_size > 0, !over {
                if s.pointee.src_size == 0, !noMore {
                    if let more = try readBlock(process.capacity), !more.isEmpty { given = [UInt8](more) } else { given = []; noMore = true }
                    s.pointee.src_size = given.count
                }
                let at = given.count - s.pointee.src_size
                try given.withUnsafeBufferPointer { from throws -> Void in
                    s.pointee.src_ptr = from.baseAddress.map { $0 + at } ?? UnsafePointer(process.room)
                    if try process.step(finalizing: noMore) == COMPRESSION_STATUS_END { over = true }
                }
            }
            left = s.pointee.dst_size
        }
        // Of nothing at all there is once nothing, before the end.
        defer { begun = true }
        return left == count && begun ? nil : Data(out.prefix(count - left))
    }
}
