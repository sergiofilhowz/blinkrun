// Keys and ciphers, counted by the runtime. All of them are bytes here; what an app holds is CryptoKit's and Security's matter.

@_native("rt.curve") func _curveStep(_ what: Int, _ curve: Int, _ a: Int, _ b: Int, _ count: Int, _ more: Int, _ out: Int, _ none: Int) -> Int
@_native("rt.twisted") func _twistedStep(_ what: Int, _ a: Int, _ b: Int, _ count: Int, _ more: Int, _ out: Int) -> Int
@_native("rt.lattice") func _latticeStep(_ what: Int, _ large: Int, _ a: Int, _ b: Int, _ more: Int, _ out: Int) -> Int
@_native("rt.rsa") func _rsaStep(_ what: Int, _ parts: Int, _ count: Int, _ out: Int) -> Int
@_native("rt.rsa_new") func _rsaNew(_ bits: Int, _ out: Int) -> Int
@_native("rt.cipher") func _cipherStep(_ what: Int, _ parts: Int, _ count: Int, _ out: Int) -> Int

private func at(_ b: [UInt8], _ body: (Int) -> Int) -> Int { return b.withUnsafeBytes { body(Int(bitPattern: $0.baseAddress)) } }
private func made(_ n: Int, _ body: (Int) -> Int) -> [UInt8]? {
    var out = [UInt8](repeating: 0, count: n)
    return out.withUnsafeMutableBytes { body(Int(bitPattern: $0.baseAddress)) } == 1 ? out : nil
}
/// Each part after its length in four bytes
private func joined(_ parts: [[UInt8]]) -> [UInt8] {
    var all: [UInt8] = []
    all.reserveCapacity(parts.reduce(0) { $0 + $1.count + 4 })
    for p in parts { all += [UInt8(p.count >> 24 & 255), UInt8(p.count >> 16 & 255), UInt8(p.count >> 8 & 255), UInt8(p.count & 255)]; all += p }
    return all
}
/// Bytes that nobody can guess
public func _chance(_ n: Int) -> [UInt8] {
    return [UInt8](unsafeUninitializedCapacity: n) { room, count in
        var have = 0
        // A call gives 256 bytes at most if it is interrupted.
        while have < n { let got = _native_call(318, Int(bitPattern: room.baseAddress!) + have, n - have, 0); if got <= 0 { continue }; have += got }
        count = n
    }
}

/// P-256, P-384 and P-521: a secret is a number, a public key x then y, a signature r then s.
public enum _Curve: Int, Sendable {
    case p256, p384, p521
    public var size: Int { return [32, 48, 66][rawValue] }
    public func publicKey(_ secret: [UInt8]) -> [UInt8]? { return secret.count != size ? nil : made(2 * size) { out in at(secret) { _curveStep(0, rawValue, $0, 0, 0, 0, out, 0) } } }
    public func newSecret() -> [UInt8] {
        while true {
            var s = _chance(size)
            if self == .p521 { s[0] &= 1 }
            if publicKey(s) != nil { return s }
        }
    }
    public func agreed(_ secret: [UInt8], _ other: [UInt8]) -> [UInt8]? { return made(size) { out in at(secret) { s in at(other) { _curveStep(1, rawValue, s, $0, 0, 0, out, 0) } } } }
    public func signature(_ secret: [UInt8], _ hash: [UInt8]) -> [UInt8] {
        while true {
            var once = _chance(size)
            if self == .p521 { once[0] &= 1 }
            if let s = signature(secret, hash, once: once) { return s }
        }
    }
    public func signature(_ secret: [UInt8], _ hash: [UInt8], once: [UInt8]) -> [UInt8]? { return made(2 * size) { out in at(secret) { s in at(hash) { h in at(once) { _curveStep(2, rawValue, s, h, hash.count, $0, out, 0) } } } } }
    public func isValid(_ signature: [UInt8], _ hash: [UInt8], by key: [UInt8]) -> Bool {
        return signature.count == 2 * size && at(key) { k in at(hash) { h in at(signature) { _curveStep(3, rawValue, k, h, hash.count, $0, 0, 0) } } } == 1
    }
    public func expanded(_ x: [UInt8], odd: Bool) -> [UInt8]? { return x.count != size ? nil : made(2 * size) { out in at(x) { _curveStep(4, rawValue, $0, 0, odd ? 1 : 0, 0, out, 0) } } }
    public func has(_ key: [UInt8]) -> Bool { return key.count == 2 * size && at(key) { _curveStep(5, rawValue, $0, 0, 0, 0, 0, 0) } == 1 }
}

/// ML-KEM, 768 or 1024. The secret, as FIPS 203 has it, has the public key in it.
public enum _Kem: Int, Sendable {
    case small, large
    private var k: Int { return 3 + rawValue }
    public var openSize: Int { return 384 * k + 32 }
    public var textSize: Int { return 32 * ((10 + rawValue) * k + 4 + rawValue) }
    public func secret(_ seed: [UInt8]) -> [UInt8] { return made(2 * openSize + 32) { out in at(seed) { _latticeStep(0, rawValue, $0, 0, 0, out) } }! }
    public func open(_ secret: [UInt8]) -> [UInt8] { return Array(secret[(384 * k)..<(384 * k + openSize)]) }
    public func encapsulated(_ open: [UInt8], _ chance: [UInt8]) -> (key: [UInt8], text: [UInt8]) {
        let b = made(textSize + 32) { out in at(open) { o in at(chance) { _latticeStep(1, rawValue, o, $0, 0, out) } } }!
        return (Array(b[textSize...]), Array(b[..<textSize]))
    }
    public func decapsulated(_ text: [UInt8], _ secret: [UInt8]) -> [UInt8] { return made(32) { out in at(secret) { s in at(text) { _latticeStep(2, rawValue, s, $0, 0, out) } } }! }
    public func has(_ open: [UInt8]) -> Bool { return at(open) { _latticeStep(3, rawValue, $0, 0, 0, 0) } == 1 }
}
/// ML-DSA, 65 or 87. What is signed is a hash of 64 bytes.
public enum _Dsa: Int, Sendable {
    case small, large
    private var k: Int { return 6 + 2 * rawValue }
    public var openSize: Int { return 32 + 320 * k }
    public var size: Int { return self == .small ? 3309 : 4627 }
    public func keys(_ seed: [UInt8]) -> (open: [UInt8], secret: [UInt8]) {
        let b = made(openSize + (self == .small ? 4032 : 4896)) { out in at(seed) { _latticeStep(4, rawValue, $0, 0, 0, out) } }!
        return (Array(b[..<openSize]), Array(b[openSize...]))
    }
    public func signature(_ secret: [UInt8], _ hash: [UInt8], _ chance: [UInt8]) -> [UInt8] { return made(size) { out in at(secret) { s in at(hash) { h in at(chance) { _latticeStep(5, rawValue, s, h, $0, out) } } } }! }
    public func isValid(_ signature: [UInt8], _ hash: [UInt8], by open: [UInt8]) -> Bool { return signature.count == size && at(open) { o in at(hash) { h in at(signature) { _latticeStep(6, rawValue, o, h, $0, 0) } } } == 1 }
}

/// Curve25519, for signing (Ed25519) and for agreeing (X25519): all keys have 32 bytes.
public enum _Twisted {
    public static func signingKey(_ seed: [UInt8]) -> [UInt8] { return made(32) { out in at(seed) { _twistedStep(0, $0, 0, 0, 0, out) } }! }
    /// Another one each time, or with `chance` as false always the same (RFC 8032's)
    public static func signature(_ seed: [UInt8], _ text: [UInt8], chance: Bool = true) -> [UInt8] {
        let c = chance ? _chance(32) : []
        return made(64) { out in at(seed) { s in at(text) { t in at(c) { _twistedStep(1, s, t, text.count, chance ? $0 : 0, out) } } } }!
    }
    public static func isValid(_ signature: [UInt8], _ text: [UInt8], by key: [UInt8]) -> Bool { return signature.count == 64 && at(key) { k in at(text) { t in at(signature) { _twistedStep(2, k, t, text.count, $0, 0) } } } == 1 }
    public static func agreeingKey(_ secret: [UInt8]) -> [UInt8] { return made(32) { out in at(secret) { _twistedStep(3, $0, 0, 0, 0, out) } }! }
    public static func agreed(_ secret: [UInt8], _ other: [UInt8]) -> [UInt8]? { return made(32) { out in at(secret) { s in at(other) { _twistedStep(4, s, $0, 0, 0, out) } } } }
}

/// RSA's numbers, and no more: what goes around a message is somebody else's.
public struct _RSANumbers: Sendable {
    public var n: [UInt8], e: [UInt8], d: [UInt8] = [], p: [UInt8] = [], q: [UInt8] = [], dp: [UInt8] = [], dq: [UInt8] = [], inverse: [UInt8] = []
    public init(n: [UInt8], e: [UInt8]) { self.n = Array(n.drop { $0 == 0 }); self.e = Array(e.drop { $0 == 0 }) }
    /// A new key of so many bits
    public init(bits: Int) {
        var all = [UInt8](repeating: 0, count: bits / 16 * 7)
        _ = all.withUnsafeMutableBytes { _rsaNew(bits, Int(bitPattern: $0.baseAddress)) }
        let h = bits / 16, part = { (i: Int, n: Int) -> [UInt8] in Array(all[(i * h)..<((i + n) * h)]) }
        self.init(n: [], e: [1, 0, 1])
        (p, q, d, dp, dq, inverse) = (part(0, 1), part(1, 1), part(2, 2), part(4, 1), part(5, 1), part(6, 1))
        n = _RSANumbers.product(p, q)
    }
    static func product(_ a: [UInt8], _ b: [UInt8]) -> [UInt8] {
        var out = [UInt64](repeating: 0, count: a.count + b.count)
        for i in a.indices.reversed() {
            var carry: UInt64 = 0
            for j in b.indices.reversed() { let t = out[i + j + 1] + UInt64(a[i]) * UInt64(b[j]) + carry; out[i + j + 1] = t & 255; carry = t >> 8 }
            out[i] += carry
        }
        return out.map { UInt8($0) }
    }
    public var size: Int { return n.count }
    public var bits: Int { return n.isEmpty ? 0 : n.count * 8 - n[0].leadingZeroBitCount }
    /// x^e, or nil if x isn't below n
    public func open(_ x: [UInt8]) -> [UInt8]? { let all = joined([n, e, x]); return made(n.count) { out in at(all) { _rsaStep(0, $0, all.count, out) } } }
    /// x^d
    public func close(_ x: [UInt8]) -> [UInt8]? { let all = joined([n, e, p, q, dp, dq, inverse, x]); return made(n.count) { out in at(all) { _rsaStep(1, $0, all.count, out) } } }
}

public enum _Cipher {
    /// Text and tag; `chacha`, or AES in GCM by the length of the key
    public static func seal(_ text: [UInt8], key: [UInt8], nonce: [UInt8], also: [UInt8], chacha: Bool) -> [UInt8] {
        let all = joined([key, nonce, also, text])
        return made(text.count + 16) { out in at(all) { _cipherStep(chacha ? 2 : 0, $0, all.count, out) } }!
    }
    /// nil if it isn't what was sealed.
    public static func open(_ sealed: [UInt8], key: [UInt8], nonce: [UInt8], also: [UInt8], chacha: Bool) -> [UInt8]? {
        let all = joined([key, nonce, also, sealed])
        return sealed.count < 16 ? nil : made(sealed.count - 16) { out in at(all) { _cipherStep(chacha ? 3 : 1, $0, all.count, out) } }
    }
    /// AES over whole blocks, each by itself
    public static func blocks(_ text: [UInt8], key: [UInt8], back: Bool) -> [UInt8] {
        let all = joined([key, [], [], text])
        return made(text.count) { out in at(all) { _cipherStep(back ? 5 : 4, $0, all.count, out) } }!
    }
}
