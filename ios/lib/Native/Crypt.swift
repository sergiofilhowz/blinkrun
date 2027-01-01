// What is counted over bytes by the runtime: hashes, and what stands on them.

@_native("rt.digest") func _digestStep(_ kind: Int, _ what: Int, _ state: Int, _ from: Int, _ count: Int, _ out: Int) -> Int

/// A hash that goes on: 0 MD5, 1 SHA-1, 3 SHA-256, 4 SHA-384, 5 SHA-512. Its state is in itself, so a copy goes its own way.
public struct _Digest: Sendable {
    private typealias Five = (UInt64, UInt64, UInt64, UInt64, UInt64)
    private var state: (Five, Five, Five, Five, Five) = ((0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0))
    public let kind: Int
    public static func size(_ kind: Int) -> Int { return [16, 20, 0, 32, 48, 64][kind] }
    public init(_ kind: Int) {
        self.kind = kind
        _ = withUnsafeMutableBytes(of: &state) { _digestStep(kind, 0, Int(bitPattern: $0.baseAddress!), 0, 0, 0) }
    }
    public mutating func update(_ bytes: UnsafeRawBufferPointer) {
        if bytes.count == 0 { return }
        _ = withUnsafeMutableBytes(of: &state) { _digestStep(kind, 1, Int(bitPattern: $0.baseAddress!), Int(bitPattern: bytes.baseAddress!), bytes.count, 0) }
    }
    public func end() -> [UInt8] {
        var own = state, out = [UInt8](repeating: 0, count: _Digest.size(kind))
        out.withUnsafeMutableBytes { to in _ = withUnsafeMutableBytes(of: &own) { _digestStep(kind, 2, Int(bitPattern: $0.baseAddress!), 0, 0, Int(bitPattern: to.baseAddress!)) } }
        return out
    }
}
public func _digest(_ kind: Int, _ bytes: [UInt8]) -> [UInt8] {
    var h = _Digest(kind)
    bytes.withUnsafeBytes { h.update($0) }
    return h.end()
}
