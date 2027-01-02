// What is counted over bytes by the runtime: hashes, and what stands on them.

@_native("rt.digest") func _digestStep(_ kind: Int, _ what: Int, _ state: Int, _ from: Int, _ count: Int, _ out: Int) -> Int

@_native("rt.mac") func _macStep(_ kind: Int, _ what: Int, _ state: Int, _ from: Int, _ count: Int, _ out: Int) -> Int
@_native("rt.derive") func _derive(_ kind: Int, _ password: Int, _ count: Int, _ salt: Int, _ saltCount: Int, _ rounds: Int, _ out: Int, _ outCount: Int) -> Int
@_native("rt.cryptor") func _cryptorStep(_ what: Int, _ at: Int, _ a: Int, _ b: Int, _ c: Int, _ d: Int, _ e: Int, _ none: Int) -> Int

/// Many bytes go piece by piece, and others have their turn in between: the clock doesn't stop the runtime itself.
private func pieces(_ from: Int, _ count: Int, _ step: (Int, Int) -> Int) -> Int {
    var at = 0, last = 0
    repeat {
        let n = min(count - at, 1 << 20)
        last = step(from + at, n)
        at += n
        if at < count { _yieldStack() }
    } while at < count
    return last
}

/// The same over the program's own memory, as CommonCrypto has it: see `digest.kova` and `cryptor.kova`, which say what is asked.
@discardableResult public func _digestAt(_ kind: Int, _ what: Int, _ state: UnsafeMutableRawPointer, from: UnsafeRawPointer? = nil, _ count: Int = 0, to: UnsafeMutableRawPointer? = nil) -> Int { return pieces(Int(bitPattern: from), count) { _digestStep(kind, what, Int(bitPattern: state), $0, $1, Int(bitPattern: to)) } }
public func _macAt(_ kind: Int, _ what: Int, _ state: UnsafeMutableRawPointer, from: UnsafeRawPointer? = nil, _ count: Int = 0, to: UnsafeMutableRawPointer? = nil) {
    if what != 1 { _ = _macStep(kind, what, Int(bitPattern: state), Int(bitPattern: from), count, Int(bitPattern: to)); return }
    _ = pieces(Int(bitPattern: from), count) { _macStep(kind, what, Int(bitPattern: state), $0, $1, Int(bitPattern: to)) }
}
public func _deriveAt(_ kind: Int, _ password: UnsafeRawPointer?, _ count: Int, _ salt: UnsafeRawPointer?, _ saltCount: Int, rounds: Int, _ out: UnsafeMutableRawPointer, _ outCount: Int) { _ = _derive(kind, Int(bitPattern: password), count, Int(bitPattern: salt), saltCount, rounds, Int(bitPattern: out), outCount) }
public let _cryptorBytes = 400
public func _cryptorAt(_ what: Int, _ at: UnsafeMutableRawPointer, _ a: Int = 0, _ b: Int = 0, _ c: Int = 0, _ d: Int = 0, _ e: Int = 0) -> Int { return _cryptorStep(what, Int(bitPattern: at), a, b, c, d, e, 0) }

/// A hash that goes on: 0 MD5, 1 SHA-1, 2 SHA-224, 3 SHA-256, 4 SHA-384, 5 SHA-512, 8 SHA3-256, 9 SHA3-384, 10 SHA3-512, 11 96 bytes of SHAKE256. Its state is in itself, so a copy goes its own way.
public struct _Digest: Sendable {
    private typealias Five = (UInt64, UInt64, UInt64, UInt64, UInt64)
    private var state: (Five, Five, Five, Five, Five, UInt64) = ((0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 0, 0), 0)
    private let kind: Int, size: Int
    public init(_ kind: Int) {
        self.kind = kind
        size = withUnsafeMutableBytes(of: &state) { _digestStep(kind, 0, Int(bitPattern: $0.baseAddress!), 0, 0, 0) }
    }
    public mutating func update(_ bytes: UnsafeRawBufferPointer) {
        if bytes.count == 0 { return }
        withUnsafeMutableBytes(of: &state) { _digestAt(kind, 1, $0.baseAddress!, from: bytes.baseAddress!, bytes.count) }
    }
    public func end() -> [UInt8] {
        var own = state, out = [UInt8](repeating: 0, count: size)
        out.withUnsafeMutableBytes { to in _ = withUnsafeMutableBytes(of: &own) { _digestStep(kind, 2, Int(bitPattern: $0.baseAddress!), 0, 0, Int(bitPattern: to.baseAddress!)) } }
        return out
    }
}
public func _digest(_ kind: Int, _ bytes: [UInt8]) -> [UInt8] {
    var h = _Digest(kind)
    bytes.withUnsafeBytes { h.update($0) }
    return h.end()
}
