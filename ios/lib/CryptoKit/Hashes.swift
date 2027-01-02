// CryptoKit's hashes, and what stands on them: codes that prove a message, and keys made of others.

import Foundation
import Native

public enum CryptoKitError: Error { case incorrectKeySize, incorrectParameterSize, authenticationFailure, underlyingCoreCryptoError(error: Int32), wrapFailure, unwrapFailure, invalidParameter }
extension CryptoKitError: Equatable, Hashable {}
public enum CryptoKitASN1Error: Error, Equatable { case invalidFieldIdentifier, unexpectedFieldType, invalidObjectIdentifier, invalidASN1Object, invalidASN1IntegerEncoding, truncatedASN1Field, unsupportedFieldLength, invalidPEMDocument }

/// Whether they are the same, in a time that doesn't say where they aren't
func same(_ a: [UInt8], _ b: [UInt8]) -> Bool {
    guard a.count == b.count else { return false }
    var all: UInt8 = 0
    for i in a.indices { all |= a[i] ^ b[i] }
    return all == 0
}
func array(_ d: some ContiguousBytes) -> [UInt8] { return d.withUnsafeBytes { Array($0) } }
func hexadecimal(_ b: [UInt8]) -> String {
    let digits = Array("0123456789abcdef".utf8)
    return String(decoding: b.flatMap { [digits[Int($0 >> 4)], digits[Int($0 & 15)]] }, as: UTF8.self)
}

/// Bytes that are nobody else's: none of their text says what they are.
struct SecureBytes: Sendable {
    final class Backing: Sendable { let bytes: [UInt8]; init(_ b: [UInt8]) { bytes = b } }
    let backing: Backing
    init(_ b: [UInt8]) { backing = Backing(b) }
    var bytes: [UInt8] { return backing.bytes }
}

// MARK: Hashes

public protocol Digest: Hashable, ContiguousBytes, CustomStringConvertible, Sequence, Sendable where Element == UInt8 { static var byteCount: Int { get } }
public protocol _Hashed: Digest { var _bytes: [UInt8] { get }; static var _name: String { get } }
extension _Hashed {
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { return try _bytes.withUnsafeBytes(body) }
    public var description: String { return "\(Self._name) digest: \(hexadecimal(_bytes))" }
    public static func == (a: Self, b: Self) -> Bool { return same(a._bytes, b._bytes) }
    public func hash(into h: inout Hasher) { h.combine(_bytes) }
}
extension Digest {
    public func makeIterator() -> Array<UInt8>.Iterator { return withUnsafeBytes { Array($0) }.makeIterator() }
    public static func == <D: DataProtocol>(a: Self, b: D) -> Bool { return same(array(a), Array(b)) }
    public static func != <D: DataProtocol>(a: Self, b: D) -> Bool { return !(a == b) }
}

public protocol HashFunction: Sendable {
    associatedtype Digest: CryptoKit.Digest
    static var blockByteCount: Int { get }
    init()
    mutating func update(bufferPointer: UnsafeRawBufferPointer)
    func finalize() -> Digest
}
extension HashFunction {
    public static func hash(bufferPointer: UnsafeRawBufferPointer) -> Digest { var h = Self(); h.update(bufferPointer: bufferPointer); return h.finalize() }
    public static func hash<D: DataProtocol>(data: D) -> Digest { var h = Self(); h.update(data: data); return h.finalize() }
    public mutating func update<D: DataProtocol>(data: D) { for r in data.regions { r.withUnsafeBytes { update(bufferPointer: $0) } } }
    static func of(_ parts: [UInt8]...) -> [UInt8] { var h = Self(); for p in parts { p.withUnsafeBytes { h.update(bufferPointer: $0) } }; return array(h.finalize()) }
}

public struct SHA256Digest: _Hashed { public static let byteCount = 32, _name = "SHA256"; public let _bytes: [UInt8] }
public struct SHA384Digest: _Hashed { public static let byteCount = 48, _name = "SHA384"; public let _bytes: [UInt8] }
public struct SHA512Digest: _Hashed { public static let byteCount = 64, _name = "SHA512"; public let _bytes: [UInt8] }
public struct SHA256: HashFunction {
    public static let blockByteCount = 64, byteCount = 32
    private var state = _Digest(3)
    public init() {}
    public mutating func update(bufferPointer: UnsafeRawBufferPointer) { state.update(bufferPointer) }
    public func finalize() -> SHA256Digest { return SHA256Digest(_bytes: state.end()) }
}
public struct SHA384: HashFunction {
    public static let blockByteCount = 128, byteCount = 48
    private var state = _Digest(4)
    public init() {}
    public mutating func update(bufferPointer: UnsafeRawBufferPointer) { state.update(bufferPointer) }
    public func finalize() -> SHA384Digest { return SHA384Digest(_bytes: state.end()) }
}
public struct SHA512: HashFunction {
    public static let blockByteCount = 128, byteCount = 64
    private var state = _Digest(5)
    public init() {}
    public mutating func update(bufferPointer: UnsafeRawBufferPointer) { state.update(bufferPointer) }
    public func finalize() -> SHA512Digest { return SHA512Digest(_bytes: state.end()) }
}
public struct SHA3_256Digest: _Hashed { public static let byteCount = 32, _name = "SHA3_256"; public let _bytes: [UInt8] }
public struct SHA3_384Digest: _Hashed { public static let byteCount = 48, _name = "SHA3_384"; public let _bytes: [UInt8] }
public struct SHA3_512Digest: _Hashed { public static let byteCount = 64, _name = "SHA3_512"; public let _bytes: [UInt8] }
public struct SHA3_256: HashFunction {
    public static let blockByteCount = 136, byteCount = 32
    private var state = _Digest(8)
    public init() {}
    public mutating func update(bufferPointer: UnsafeRawBufferPointer) { state.update(bufferPointer) }
    public func finalize() -> SHA3_256Digest { return SHA3_256Digest(_bytes: state.end()) }
}
public struct SHA3_384: HashFunction {
    public static let blockByteCount = 104, byteCount = 48
    private var state = _Digest(9)
    public init() {}
    public mutating func update(bufferPointer: UnsafeRawBufferPointer) { state.update(bufferPointer) }
    public func finalize() -> SHA3_384Digest { return SHA3_384Digest(_bytes: state.end()) }
}
public struct SHA3_512: HashFunction {
    public static let blockByteCount = 72, byteCount = 64
    private var state = _Digest(10)
    public init() {}
    public mutating func update(bufferPointer: UnsafeRawBufferPointer) { state.update(bufferPointer) }
    public func finalize() -> SHA3_512Digest { return SHA3_512Digest(_bytes: state.end()) }
}
public typealias SHA2_256 = SHA256
public typealias SHA2_384 = SHA384
public typealias SHA2_512 = SHA512
/// Those that are broken, for what still speaks them
public enum Insecure {
    public struct SHA1Digest: _Hashed { public static let byteCount = 20, _name = "SHA1"; public let _bytes: [UInt8] }
    public struct MD5Digest: _Hashed { public static let byteCount = 16, _name = "MD5"; public let _bytes: [UInt8] }
    public struct SHA1: HashFunction {
        public static let blockByteCount = 64, byteCount = 20
        private var state = _Digest(1)
        public init() {}
        public mutating func update(bufferPointer: UnsafeRawBufferPointer) { state.update(bufferPointer) }
        public func finalize() -> SHA1Digest { return SHA1Digest(_bytes: state.end()) }
    }
    public struct MD5: HashFunction {
        public static let blockByteCount = 64, byteCount = 16
        private var state = _Digest(0)
        public init() {}
        public mutating func update(bufferPointer: UnsafeRawBufferPointer) { state.update(bufferPointer) }
        public func finalize() -> MD5Digest { return MD5Digest(_bytes: state.end()) }
    }
}

// MARK: Keys

public struct SymmetricKeySize: Sendable {
    public let bitCount: Int
    public init(bitCount: Int) { precondition(bitCount > 0 && bitCount % 8 == 0); self.bitCount = bitCount }
    public static var bits128: SymmetricKeySize { return .init(bitCount: 128) }
    public static var bits192: SymmetricKeySize { return .init(bitCount: 192) }
    public static var bits256: SymmetricKeySize { return .init(bitCount: 256) }
}
public struct SymmetricKey: ContiguousBytes, Equatable, Sendable {
    let sb: SecureBytes
    init(_ b: [UInt8]) { sb = SecureBytes(b) }
    public init<D: ContiguousBytes>(data: D) { self.init(array(data)) }
    public init(size: SymmetricKeySize) { self.init(_chance(size.bitCount / 8)) }
    public var bitCount: Int { return sb.bytes.count * 8 }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { return try sb.bytes.withUnsafeBytes(body) }
    public static func == (a: SymmetricKey, b: SymmetricKey) -> Bool { return same(a.sb.bytes, b.sb.bytes) }
}

// MARK: HMAC (RFC 2104)

public protocol MessageAuthenticationCode: Hashable, ContiguousBytes, CustomStringConvertible, Sequence, Sendable where Element == UInt8 { var byteCount: Int { get } }
extension MessageAuthenticationCode {
    public static func == (a: Self, b: Self) -> Bool { return same(array(a), array(b)) }
    public static func == <D: DataProtocol>(a: Self, b: D) -> Bool { return same(array(a), Array(b)) }
    public static func != <D: DataProtocol>(a: Self, b: D) -> Bool { return !(a == b) }
    public func makeIterator() -> Array<UInt8>.Iterator { return array(self).makeIterator() }
}
public struct HashedAuthenticationCode<H: HashFunction>: MessageAuthenticationCode {
    let bytes: [UInt8]
    public var byteCount: Int { return bytes.count }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { return try bytes.withUnsafeBytes(body) }
    public var description: String { return "HMAC with \(H.self): \(hexadecimal(bytes))" }
    public func hash(into h: inout Hasher) { h.combine(bytes) }
}
public struct HMAC<H: HashFunction>: Sendable {
    public typealias Key = SymmetricKey
    public typealias MAC = HashedAuthenticationCode<H>
    private var inner = H(), outer = H()
    public init(key: SymmetricKey) { self.init(key.sb.bytes) }
    init(_ key: [UInt8]) {
        var k = key.count > H.blockByteCount ? H.of(key) : key
        k += [UInt8](repeating: 0, count: H.blockByteCount - k.count)
        k.map { $0 ^ 0x36 }.withUnsafeBytes { inner.update(bufferPointer: $0) }
        k.map { $0 ^ 0x5C }.withUnsafeBytes { outer.update(bufferPointer: $0) }
    }
    public mutating func update<D: DataProtocol>(data: D) { inner.update(data: data) }
    mutating func update(_ b: [UInt8]) { b.withUnsafeBytes { inner.update(bufferPointer: $0) } }
    public func finalize() -> MAC {
        var o = outer
        inner.finalize().withUnsafeBytes { o.update(bufferPointer: $0) }
        return MAC(bytes: array(o.finalize()))
    }
    static func of(_ key: [UInt8], _ parts: [UInt8]...) -> [UInt8] { var h = HMAC(key); for p in parts { h.update(p) }; return h.finalize().bytes }
    public static func authenticationCode<D: DataProtocol>(for data: D, using key: SymmetricKey) -> MAC { var h = HMAC(key: key); h.update(data: data); return h.finalize() }
    public static func isValidAuthenticationCode<D: DataProtocol>(_ code: MAC, authenticating data: D, using key: SymmetricKey) -> Bool { return authenticationCode(for: data, using: key) == code }
    public static func isValidAuthenticationCode<C: ContiguousBytes, D: DataProtocol>(_ code: C, authenticating data: D, using key: SymmetricKey) -> Bool { return same(authenticationCode(for: data, using: key).bytes, array(code)) }
    public static func isValidAuthenticationCode(_ code: MAC, authenticating data: UnsafeRawBufferPointer, using key: SymmetricKey) -> Bool { return same(of(key.sb.bytes, Array(data)), code.bytes) }
}

// MARK: HKDF (RFC 5869)

public struct HKDF<H: HashFunction>: Sendable {
    static func extract(_ key: [UInt8], _ salt: [UInt8]) -> [UInt8] { return HMAC<H>.of(salt, key) }
    static func expand(_ key: [UInt8], _ info: [UInt8], _ count: Int) -> [UInt8] {
        var out: [UInt8] = [], last: [UInt8] = [], n = 0
        while out.count < count {
            n += 1
            precondition(n < 256, "HKDF gives no more than 255 hashes")
            last = HMAC<H>.of(key, last, info, [UInt8(n)])
            out += last
        }
        return Array(out.prefix(count))
    }
    public static func deriveKey<Salt: DataProtocol, Info: DataProtocol>(inputKeyMaterial: SymmetricKey, salt: Salt, info: Info, outputByteCount: Int) -> SymmetricKey { return SymmetricKey(expand(extract(inputKeyMaterial.sb.bytes, Array(salt)), Array(info), outputByteCount)) }
    public static func deriveKey<Info: DataProtocol>(inputKeyMaterial: SymmetricKey, info: Info, outputByteCount: Int) -> SymmetricKey { return deriveKey(inputKeyMaterial: inputKeyMaterial, salt: [UInt8](), info: info, outputByteCount: outputByteCount) }
    public static func deriveKey<Salt: DataProtocol>(inputKeyMaterial: SymmetricKey, salt: Salt, outputByteCount: Int) -> SymmetricKey { return deriveKey(inputKeyMaterial: inputKeyMaterial, salt: salt, info: [UInt8](), outputByteCount: outputByteCount) }
    public static func deriveKey(inputKeyMaterial: SymmetricKey, outputByteCount: Int) -> SymmetricKey { return deriveKey(inputKeyMaterial: inputKeyMaterial, salt: [UInt8](), info: [UInt8](), outputByteCount: outputByteCount) }
    public static func extract<Salt: DataProtocol>(inputKeyMaterial: SymmetricKey, salt: Salt?) -> HashedAuthenticationCode<H> { return .init(bytes: extract(inputKeyMaterial.sb.bytes, salt.map { Array($0) } ?? [])) }
    public static func expand<PRK: ContiguousBytes, Info: DataProtocol>(pseudoRandomKey: PRK, info: Info?, outputByteCount: Int) -> SymmetricKey { return SymmetricKey(expand(array(pseudoRandomKey), info.map { Array($0) } ?? [], outputByteCount)) }
}

/// What two have agreed on, of which keys are made
public struct SharedSecret: ContiguousBytes, Hashable, CustomStringConvertible, Sendable {
    let ss: SecureBytes
    init(_ b: [UInt8]) { ss = SecureBytes(b) }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { return try ss.bytes.withUnsafeBytes(body) }
    public var description: String { return "SharedSecret: \(hexadecimal(ss.bytes))" }
    public func hash(into h: inout Hasher) { h.combine(ss.bytes) }
    public static func == (a: SharedSecret, b: SharedSecret) -> Bool { return same(a.ss.bytes, b.ss.bytes) }
    public static func == <D: DataProtocol>(a: SharedSecret, b: D) -> Bool { return same(a.ss.bytes, Array(b)) }
    public static func != <D: DataProtocol>(a: SharedSecret, b: D) -> Bool { return !(a == b) }
    /// SEC 1, 3.6.1
    public func x963DerivedSymmetricKey<H: HashFunction, D: DataProtocol>(using: H.Type, sharedInfo: D, outputByteCount: Int) -> SymmetricKey {
        var out: [UInt8] = [], n: UInt32 = 1
        let info = Array(sharedInfo)
        while out.count < outputByteCount { out += H.of(ss.bytes, [UInt8(n >> 24), UInt8(n >> 16 & 255), UInt8(n >> 8 & 255), UInt8(n & 255)], info); n += 1 }
        return SymmetricKey(Array(out.prefix(outputByteCount)))
    }
    public func hkdfDerivedSymmetricKey<H: HashFunction, Salt: DataProtocol, D: DataProtocol>(using: H.Type, salt: Salt, sharedInfo: D, outputByteCount: Int) -> SymmetricKey { return HKDF<H>.deriveKey(inputKeyMaterial: SymmetricKey(ss.bytes), salt: salt, info: sharedInfo, outputByteCount: outputByteCount) }
}
