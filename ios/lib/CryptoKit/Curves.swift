// CryptoKit's keys on curves. P-256, P-384 and P-521 are the same but for their numbers, so what their keys do is said once, for
// whatever is a public key, a secret one or a signature.

import Foundation
import Native

/// The errors of a key's text, as CryptoKit names them
private func read<T>(_ body: () throws -> T) throws -> T {
    do { return try body() } catch let e as _DER.Wrong {
        switch e {
        case .cutShort: throw CryptoKitASN1Error.truncatedASN1Field
        case .badLength: throw CryptoKitASN1Error.unsupportedFieldLength
        case .otherKind: throw CryptoKitASN1Error.unexpectedFieldType
        case .badNumber: throw CryptoKitASN1Error.invalidASN1IntegerEncoding
        case .badObject: throw CryptoKitASN1Error.invalidObjectIdentifier
        case .badPEM: throw CryptoKitASN1Error.invalidPEMDocument
        case .missing, .more: throw CryptoKitASN1Error.invalidASN1Object
        }
    }
}
/// The only value of these bytes, of which all is as long as it says
private func whole(_ b: some Collection<UInt8>) throws -> _DER {
    var all = _DER(Array(b))
    let first = try all.take()
    if first.kind & 32 != 0 { try first.inside.check() }
    try all.end()
    if first.kind != 0x30 { throw _DER.Wrong.otherKind }
    return first.inside
}
/// What is between the two lines that say `names`: all lines but the last have 64 letters.
private func pem(_ text: String, _ names: String...) throws -> Data {
    let lines = text.split(whereSeparator: { $0.isNewline }), begin = "-----BEGIN ", end = "-----END ", stop = "-----"
    guard lines.count > 2, let first = lines.first, let last = lines.last, first.hasPrefix(begin), first.hasSuffix(stop), last.hasPrefix(end), last.hasSuffix(stop),
          first.dropFirst(begin.count) == last.dropFirst(end.count), names.contains(String(first.dropFirst(begin.count).dropLast(stop.count))) else { throw CryptoKitASN1Error.invalidPEMDocument }
    let body = lines[1..<(lines.count - 1)]
    guard body.dropLast().allSatisfy({ $0.utf8.count == 64 }), body.last!.utf8.count <= 64, let d = Data(base64Encoded: body.joined()) else { throw CryptoKitASN1Error.invalidPEMDocument }
    return d
}
private let curveKey = "1.2.840.10045.2.1"
extension _Curve {
    var name: String { return ["1.2.840.10045.3.1.7", "1.3.132.0.34", "1.3.132.0.35"][rawValue] }
    /// Of y and its opposite the smaller: then x says it all (draft-jivsov-ecc-compact).
    func isCompact(_ xy: [UInt8]) -> Bool { let y = Array(xy[size...]), other = opposite(y); return !other.lexicographicallyPrecedes(y) }
    func opposite(_ y: [UInt8]) -> [UInt8] {
        let p: [UInt8]
        switch self {
        case .p256: p = [255, 255, 255, 255, 0, 0, 0, 1] + [UInt8](repeating: 0, count: 12) + [UInt8](repeating: 255, count: 12)
        case .p384: p = [UInt8](repeating: 255, count: 31) + [254, 255, 255, 255, 255] + [UInt8](repeating: 0, count: 8) + [255, 255, 255, 255]
        case .p521: p = [1] + [UInt8](repeating: 255, count: 65)
        }
        var out = p, borrow = 0
        for i in p.indices.reversed() { let d = Int(p[i]) - Int(y[i]) - borrow; borrow = d < 0 ? 1 : 0; out[i] = UInt8(d & 255) }
        return out
    }
    fileprivate var algorithm: [UInt8] { return _DER.sequence(_DER.object(curveKey), _DER.object(name)) }
}

public protocol _PublicPoint: Sendable { static var _curve: _Curve { get }; var _xy: [UInt8] { get }; init(_xy: [UInt8]) }
extension _PublicPoint {
    private static var n: Int { return _curve.size }
    public init<D: ContiguousBytes>(rawRepresentation: D) throws { let b = array(rawRepresentation); if b.count != 2 * Self.n { throw CryptoKitError.incorrectParameterSize }; self.init(_xy: b) }
    public init<D: ContiguousBytes>(x963Representation: D) throws { try self.init(point: array(x963Representation)) }
    private init(point b: [UInt8]) throws {
        if b.count != 2 * Self.n + 1 { throw CryptoKitError.incorrectParameterSize }
        if b[0] != 4 { throw CryptoKitError.invalidParameter }
        self.init(_xy: Array(b[1...]))
    }
    public init<D: ContiguousBytes>(compactRepresentation: D) throws {
        let x = array(compactRepresentation)
        if x.count != Self.n { throw CryptoKitError.incorrectParameterSize }
        guard var xy = Self._curve.expanded(x, odd: false) else { throw CryptoKitError.incorrectParameterSize }
        if !Self._curve.isCompact(xy) { xy = x + Self._curve.opposite(Array(xy[Self.n...])) }
        self.init(_xy: xy)
    }
    public init<D: ContiguousBytes>(compressedRepresentation: D) throws {
        let b = array(compressedRepresentation)
        if b.count != Self.n + 1 { throw CryptoKitError.incorrectParameterSize }
        if b[0] != 2 && b[0] != 3 { throw CryptoKitError.invalidParameter }
        guard let xy = Self._curve.expanded(Array(b[1...]), odd: b[0] == 3) else { throw CryptoKitError.incorrectParameterSize }
        self.init(_xy: xy)
    }
    public init<B: RandomAccessCollection>(derRepresentation: B) throws where B.Element == UInt8 {
        let point = try read { () -> [UInt8] in
            var key = try whole(derRepresentation)
            var kind = try key.sequence()
            guard try kind.object() == curveKey else { throw CryptoKitASN1Error.invalidASN1Object }
            // A key of another of the curves has another length, which is what is said then.
            _ = try kind.object()
            let point = try key.bits()
            try key.end()
            return point
        }
        try self.init(point: point)
    }
    public init(pemRepresentation: String) throws {
        try self.init(derRepresentation: pem(pemRepresentation, "PUBLIC KEY"))
    }
    public var rawRepresentation: Data { return Data(_xy) }
    public var x963Representation: Data { return Data([4] + _xy) }
    public var compactRepresentation: Data? { return Self._curve.has(_xy) && Self._curve.isCompact(_xy) ? Data(_xy[..<Self.n]) : nil }
    public var compressedRepresentation: Data { return Data([2 + (_xy.last! & 1)] + _xy[..<Self.n]) }
    public var derRepresentation: Data { return Data(_DER.sequence(Self._curve.algorithm, _DER.bits([4] + _xy))) }
    public var pemRepresentation: String { return _DER.pem("PUBLIC KEY", Array(derRepresentation)) }
}

public protocol _SecretNumber: Sendable { associatedtype PublicKey: _PublicPoint; var _secret: [UInt8] { get }; var publicKey: PublicKey { get }; init(_secret: [UInt8], _ key: PublicKey) }
extension _SecretNumber {
    private static var curve: _Curve { return PublicKey._curve }
    private init(_ s: [UInt8]) throws {
        if s.count != Self.curve.size { throw CryptoKitError.underlyingCoreCryptoError(error: -1) }
        guard let xy = Self.curve.publicKey(s) else { throw CryptoKitError.underlyingCoreCryptoError(error: -22) }
        self.init(_secret: s, PublicKey(_xy: xy))
    }
    public init(compactRepresentable: Bool = true) {
        while true {
            let s = Self.curve.newSecret(), xy = Self.curve.publicKey(s)!
            if !compactRepresentable || Self.curve.isCompact(xy) { self.init(_secret: s, PublicKey(_xy: xy)); return }
        }
    }
    public init<D: ContiguousBytes>(rawRepresentation: D) throws { try self.init(array(rawRepresentation)) }
    public init<D: ContiguousBytes>(x963Representation: D) throws {
        let b = array(x963Representation), n = Self.curve.size
        if b.first != 4 { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
        if b.count != 3 * n + 1 { throw CryptoKitError.underlyingCoreCryptoError(error: -170) }
        let xy = Array(b[1...(2 * n)])
        if !Self.curve.has(xy) { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
        // As Apple's, which doesn't look whether the two belong together
        self.init(_secret: Array(b[(2 * n + 1)...]), PublicKey(_xy: xy))
    }
    /// A key by itself (RFC 5915), or one that says of what kind it is (RFC 5958)
    public init<B: RandomAccessCollection>(derRepresentation: B) throws where B.Element == UInt8 {
        let secret = try read { () -> [UInt8] in
            var key = try whole(derRepresentation)
            let version = try key.number()
            if key.next == 0x30 {
                guard version == [0] else { throw CryptoKitASN1Error.invalidASN1Object }
                var kind = try key.sequence()
                guard try kind.object() == curveKey, try kind.object() == Self.curve.name else { throw CryptoKitASN1Error.invalidASN1Object }
                var inner = _DER(try key.take(4).content)
                key = try inner.sequence()
                guard try key.number() == [1] else { throw CryptoKitASN1Error.invalidASN1Object }
            } else if version != [1] { throw CryptoKitASN1Error.invalidASN1Object }
            return Array(try key.take(4).content)
        }
        try self.init(secret)
    }
    public init(pemRepresentation: String) throws {
        try self.init(derRepresentation: pem(pemRepresentation, "PRIVATE KEY", "EC PRIVATE KEY"))
    }
    public var rawRepresentation: Data { return Data(_secret) }
    public var x963Representation: Data { return Data([4] + publicKey._xy + _secret) }
    public var derRepresentation: Data {
        let key = _DER.sequence(_DER.number([1]), _DER.value(4, _secret), _DER.value(0xA1, _DER.bits([4] + publicKey._xy)))
        return Data(_DER.sequence(_DER.number([0]), Self.curve.algorithm, _DER.value(4, key)))
    }
    public var pemRepresentation: String { return _DER.pem("PRIVATE KEY", Array(derRepresentation)) }
}

public protocol _PairOfNumbers: ContiguousBytes, Sendable { static var _curve: _Curve { get }; var rawRepresentation: Data { get set }; init(_raw: [UInt8]) }
extension _PairOfNumbers {
    public init<D: DataProtocol>(rawRepresentation: D) throws { if rawRepresentation.count != 2 * Self._curve.size { throw CryptoKitError.incorrectParameterSize }; self.init(_raw: Array(rawRepresentation)) }
    public init<D: DataProtocol>(derRepresentation: D) throws {
        let n = Self._curve.size, (r, s) = try read { () -> ([UInt8], [UInt8]) in
            var both = try whole(derRepresentation)
            let two = (try both.number(), try both.number())
            try both.end()
            return two
        }
        if r.count > n || s.count > n { throw CryptoKitError.incorrectParameterSize }
        self.init(_raw: [UInt8](repeating: 0, count: n - r.count) + r + [UInt8](repeating: 0, count: n - s.count) + s)
    }
    public var derRepresentation: Data { let b = Array(rawRepresentation), n = Self._curve.size; return Data(_DER.sequence(_DER.number(Array(b[..<n])), _DER.number(Array(b[n...])))) }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { return try rawRepresentation.withUnsafeBytes(body) }
}

public protocol _Signs: _SecretNumber { associatedtype Signature: _PairOfNumbers; associatedtype Hash: HashFunction }
extension _Signs {
    public func signature<D: Digest>(for digest: D) throws -> Signature { return Signature(_raw: PublicKey._curve.signature(_secret, array(digest))) }
    public func signature<D: DataProtocol>(for data: D) throws -> Signature { return try signature(for: Hash.hash(data: data)) }
}
public protocol _Verifies: _PublicPoint { associatedtype Signature: _PairOfNumbers; associatedtype Hash: HashFunction }
extension _Verifies {
    public func isValidSignature<D: Digest>(_ signature: Signature, for digest: D) -> Bool { return Self._curve.isValid(Array(signature.rawRepresentation), array(digest), by: _xy) }
    public func isValidSignature<D: DataProtocol>(_ signature: Signature, for data: D) -> Bool { return isValidSignature(signature, for: Hash.hash(data: data)) }
}
public protocol _Agrees: _SecretNumber {}
extension _Agrees {
    public func sharedSecretFromKeyAgreement(with publicKeyShare: PublicKey) throws -> SharedSecret {
        guard let s = PublicKey._curve.agreed(_secret, publicKeyShare._xy) else { throw CryptoKitError.underlyingCoreCryptoError(error: -1) }
        return SharedSecret(s)
    }
}

public enum P256: Sendable {
    public enum Signing {
        public struct PublicKey: _Verifies { public typealias Signature = ECDSASignature; public typealias Hash = SHA256; public static let _curve = _Curve.p256; public let _xy: [UInt8]; public init(_xy: [UInt8]) { self._xy = _xy } }
        public struct PrivateKey: _Signs { public typealias Signature = ECDSASignature; public typealias Hash = SHA256; public let publicKey: PublicKey; private let key: SecureBytes; public var _secret: [UInt8] { return key.bytes }; public init(_secret: [UInt8], _ k: PublicKey) { (key, publicKey) = (SecureBytes(_secret), k) } }
        public struct ECDSASignature: _PairOfNumbers { public static let _curve = _Curve.p256; public var rawRepresentation: Data; public init(_raw: [UInt8]) { rawRepresentation = Data(_raw) } }
    }
    public enum KeyAgreement {
        public struct PublicKey: _PublicPoint { public static let _curve = _Curve.p256; public let _xy: [UInt8]; public init(_xy: [UInt8]) { self._xy = _xy } }
        public struct PrivateKey: _Agrees { public let publicKey: PublicKey; private let key: SecureBytes; public var _secret: [UInt8] { return key.bytes }; public init(_secret: [UInt8], _ k: PublicKey) { (key, publicKey) = (SecureBytes(_secret), k) } }
    }
}
public enum P384: Sendable {
    public enum Signing {
        public struct PublicKey: _Verifies { public typealias Signature = ECDSASignature; public typealias Hash = SHA384; public static let _curve = _Curve.p384; public let _xy: [UInt8]; public init(_xy: [UInt8]) { self._xy = _xy } }
        public struct PrivateKey: _Signs { public typealias Signature = ECDSASignature; public typealias Hash = SHA384; public let publicKey: PublicKey; private let key: SecureBytes; public var _secret: [UInt8] { return key.bytes }; public init(_secret: [UInt8], _ k: PublicKey) { (key, publicKey) = (SecureBytes(_secret), k) } }
        public struct ECDSASignature: _PairOfNumbers { public static let _curve = _Curve.p384; public var rawRepresentation: Data; public init(_raw: [UInt8]) { rawRepresentation = Data(_raw) } }
    }
    public enum KeyAgreement {
        public struct PublicKey: _PublicPoint { public static let _curve = _Curve.p384; public let _xy: [UInt8]; public init(_xy: [UInt8]) { self._xy = _xy } }
        public struct PrivateKey: _Agrees { public let publicKey: PublicKey; private let key: SecureBytes; public var _secret: [UInt8] { return key.bytes }; public init(_secret: [UInt8], _ k: PublicKey) { (key, publicKey) = (SecureBytes(_secret), k) } }
    }
}
public enum P521: Sendable {
    public enum Signing {
        public struct PublicKey: _Verifies { public typealias Signature = ECDSASignature; public typealias Hash = SHA512; public static let _curve = _Curve.p521; public let _xy: [UInt8]; public init(_xy: [UInt8]) { self._xy = _xy } }
        public struct PrivateKey: _Signs { public typealias Signature = ECDSASignature; public typealias Hash = SHA512; public let publicKey: PublicKey; private let key: SecureBytes; public var _secret: [UInt8] { return key.bytes }; public init(_secret: [UInt8], _ k: PublicKey) { (key, publicKey) = (SecureBytes(_secret), k) } }
        public struct ECDSASignature: _PairOfNumbers { public static let _curve = _Curve.p521; public var rawRepresentation: Data; public init(_raw: [UInt8]) { rawRepresentation = Data(_raw) } }
    }
    public enum KeyAgreement {
        public struct PublicKey: _PublicPoint { public static let _curve = _Curve.p521; public let _xy: [UInt8]; public init(_xy: [UInt8]) { self._xy = _xy } }
        public struct PrivateKey: _Agrees { public let publicKey: PublicKey; private let key: SecureBytes; public var _secret: [UInt8] { return key.bytes }; public init(_secret: [UInt8], _ k: PublicKey) { (key, publicKey) = (SecureBytes(_secret), k) } }
    }
}

/// RFC 7748 and 8032
public enum Curve25519: Sendable {
    private static func key(_ b: [UInt8]) throws -> [UInt8] { if b.count != 32 { throw CryptoKitError.incorrectKeySize }; return b }
    public enum Signing {
        public struct PublicKey: Sendable {
            let bytes: [UInt8]
            public init<D: ContiguousBytes>(rawRepresentation: D) throws { bytes = try Curve25519.key(array(rawRepresentation)) }
            fileprivate init(_ b: [UInt8]) { bytes = b }
            public var rawRepresentation: Data { return Data(bytes) }
            public func isValidSignature<S: DataProtocol, D: DataProtocol>(_ signature: S, for data: D) -> Bool { return _Twisted.isValid(Array(signature), Array(data), by: bytes) }
        }
        public struct PrivateKey: Sendable {
            private let key: SecureBytes
            public let publicKey: PublicKey
            private init(_ b: [UInt8]) { (key, publicKey) = (SecureBytes(b), PublicKey(_Twisted.signingKey(b))) }
            public init() { self.init(_chance(32)) }
            public init<D: ContiguousBytes>(rawRepresentation: D) throws { self.init(try Curve25519.key(array(rawRepresentation))) }
            public var rawRepresentation: Data { return Data(key.bytes) }
            public func signature<D: DataProtocol>(for data: D) throws -> Data { return Data(_Twisted.signature(key.bytes, Array(data))) }
        }
    }
    public enum KeyAgreement {
        public struct PublicKey: Sendable {
            let bytes: [UInt8]
            public init<D: ContiguousBytes>(rawRepresentation: D) throws { bytes = try Curve25519.key(array(rawRepresentation)) }
            fileprivate init(_ b: [UInt8]) { bytes = b }
            public var rawRepresentation: Data { return Data(bytes) }
        }
        public struct PrivateKey: Sendable {
            private let key: SecureBytes
            public let publicKey: PublicKey
            private init(_ b: [UInt8]) { (key, publicKey) = (SecureBytes(b), PublicKey(_Twisted.agreeingKey(b))) }
            public init() { self.init(_chance(32)) }
            public init<D: ContiguousBytes>(rawRepresentation: D) throws { self.init(try Curve25519.key(array(rawRepresentation))) }
            public var rawRepresentation: Data { return Data(key.bytes) }
            public func sharedSecretFromKeyAgreement(with publicKeyShare: PublicKey) throws -> SharedSecret {
                guard let s = _Twisted.agreed(key.bytes, publicKeyShare.bytes) else { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
                return SharedSecret(s)
            }
        }
    }
}
