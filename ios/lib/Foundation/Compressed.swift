import Native

/// Bytes that are fewer, as Compression makes them: LZFSE, LZ4 in frames, LZMA in a file of xz, and deflate with nothing around it.
extension NSData {
    public enum CompressionAlgorithm: Int, Sendable {
        case lzfse, lz4, lzma, zlib
        fileprivate var name: String { return ["lzfse", "lz4", "xz", "raw"][rawValue] }
    }

    public func compressed(using algorithm: CompressionAlgorithm) throws -> Self {
        let packer = _Unpacker("to " + algorithm.name)
        return Self(data: Data((packer.push(UnsafeRawBufferPointer(start: bytes, count: length)) ?? []) + packer.finish()))
    }
    public func decompressed(using algorithm: CompressionAlgorithm) throws -> Self {
        let unpacker = _Unpacker(algorithm.name)
        guard let made = unpacker.push(UnsafeRawBufferPointer(start: bytes, count: length)), unpacker.isOver, !unpacker.hasMore else { throw CocoaError(CocoaError.Code(rawValue: 5377)) }
        return Self(data: Data(made))
    }
}

extension NSMutableData {
    public func compress(using algorithm: CompressionAlgorithm) throws { setData(Data(referencing: try compressed(using: algorithm))) }
    public func decompress(using algorithm: CompressionAlgorithm) throws { setData(Data(referencing: try decompressed(using: algorithm))) }
}
