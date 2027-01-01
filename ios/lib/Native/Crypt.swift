// What is counted over bytes by the runtime: hashes, and what stands on them.

@_native("rt.digest") func _digestStep(_ kind: Int, _ what: Int, _ state: Int, _ from: Int, _ count: Int, _ out: Int) -> Int

/// A hash that goes on: 0 MD5, 1 SHA-1, 2 SHA-224, 3 SHA-256, 4 SHA-384, 5 SHA-512. Its state is in itself, so a copy goes its own way.
public struct _Digest: Sendable {
    private typealias Five = (UInt64, UInt64, UInt64, UInt64, UInt64)
    private var state: (Five, Five, Five, Five, Five) = ((0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0))
    private let kind: Int, size: Int
    public init(_ kind: Int) {
        (self.kind, size) = (kind == 2 ? 3 : kind, [16, 20, 28, 32, 48, 64][kind])
        _ = withUnsafeMutableBytes(of: &state) { _digestStep(self.kind, 0, Int(bitPattern: $0.baseAddress!), 0, 0, 0) }
        // SHA-224 is the one of 256 from another start, and less of it at the end.
        if kind == 2 { state.0 = (0x367c_d507_c105_9ed8, 0xf70e_5939_3070_dd17, 0x6858_1511_ffc0_0b31, 0xbefa_4fa4_64f9_8fa7, state.0.4) }
    }
    public mutating func update(_ bytes: UnsafeRawBufferPointer) {
        if bytes.count == 0 { return }
        _ = withUnsafeMutableBytes(of: &state) { _digestStep(kind, 1, Int(bitPattern: $0.baseAddress!), Int(bitPattern: bytes.baseAddress!), bytes.count, 0) }
    }
    public func end() -> [UInt8] {
        var own = state, out = [UInt8](repeating: 0, count: 64)
        out.withUnsafeMutableBytes { to in _ = withUnsafeMutableBytes(of: &own) { _digestStep(kind, 2, Int(bitPattern: $0.baseAddress!), 0, 0, Int(bitPattern: to.baseAddress!)) } }
        out.removeLast(64 - size)
        return out
    }
}
public func _digest(_ kind: Int, _ bytes: [UInt8]) -> [UInt8] {
    var h = _Digest(kind)
    bytes.withUnsafeBytes { h.update($0) }
    return h.end()
}
