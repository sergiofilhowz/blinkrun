@_native("rt.unpack") func _unpack(_ what: Int, _ one: Int, _ at: Int, _ count: Int) -> Int
@_native("rt.unpack") func _unpackNamed(_ what: Int, _ one: Int, _ name: String) -> Int

/// Undoes what makes bytes fewer: "gzip", "deflate", "br", "zstd", or "raw" for deflate's blocks with nothing around them; "lz4", "lzfse"
/// and "xz" as Apple's Compression has them, and "lz4 alone" for one block that comes at once. With "to " before "raw" and the last four
/// it makes them fewer.
public final class _Unpacker {
    private let one: Int
    public init(_ name: String) { one = _unpackNamed(0, 0, name) }
    deinit { _ = _unpack(4, one, 0, 0) }
    /// All that was packed has come; what follows is nobody's.
    public var isOver: Bool { return _unpack(3, one, 0, 0) != 0 }
    /// Something did follow, of LZ4 and xz.
    public var hasMore: Bool { return _unpack(3, one, 0, 0) == 2 }
    /// What these bytes add; nil when they can't be right.
    public func push(_ bytes: UnsafeRawBufferPointer) -> [UInt8]? { return taken(_unpack(1, one, Int(bitPattern: bytes.baseAddress), bytes.count)) }
    /// Nothing more comes: what was still waiting for it, of who makes bytes fewer.
    public func finish() -> [UInt8] { return taken(_unpack(5, one, 0, 0)) ?? [] }
    private func taken(_ n: Int) -> [UInt8]? {
        if n < 0 { return nil }
        return [UInt8](unsafeUninitializedCapacity: n) { room, count in if n > 0 { _ = _unpack(2, one, Int(bitPattern: room.baseAddress), 0) }; count = n }
    }
}
