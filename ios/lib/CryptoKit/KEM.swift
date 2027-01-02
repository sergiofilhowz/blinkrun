// Keys that are agreed on by sending one: ML-KEM (FIPS 203), and X-Wing (draft-connolly-cfrg-xwing-kem), which is ML-KEM-768 and X25519 together.
// UNMEASURED: which error a public key or a text of a wrong size gives.

import Foundation
import Native

public enum KEM: Sendable {
    public struct EncapsulationResult: Sendable {
        public let sharedSecret: SymmetricKey, encapsulated: Data
        public init(sharedSecret: SymmetricKey, encapsulated: Data) { (self.sharedSecret, self.encapsulated) = (sharedSecret, encapsulated) }
    }
    public enum Errors: Error { case publicKeyMismatchDuringInitialization, invalidSeed }
}
@preconcurrency public protocol KEMPublicKey: Sendable { func encapsulate() throws -> KEM.EncapsulationResult }
@preconcurrency public protocol KEMPrivateKey: Sendable {
    associatedtype PublicKey: KEMPublicKey
    static func generate() throws -> Self
    func decapsulate(_ encapsulated: Data) throws -> SymmetricKey
    var publicKey: PublicKey { get }
}
@preconcurrency public protocol KEMOneTimePrivateKey: Sendable, ~Copyable {
    associatedtype PublicKey: KEMPublicKey
    static func generate() throws -> Self
    consuming func decapsulate(_ encapsulated: Data) throws -> SymmetricKey
    var publicKey: PublicKey { get }
}
@preconcurrency public protocol HPKEKEMPublicKey: KEMPublicKey, HPKEPublicKeySerialization { associatedtype EphemeralPrivateKey: HPKEKEMPrivateKeyGeneration where EphemeralPrivateKey.PublicKey == Self }
@preconcurrency public protocol HPKEKEMPrivateKey: KEMPrivateKey where PublicKey: HPKEKEMPublicKey {}
@preconcurrency public protocol HPKEKEMPrivateKeyGeneration: HPKEKEMPrivateKey { init() throws }

/// What the two sizes have in common
struct _KemKey: Sendable {
    private let seed: SecureBytes, secret: SecureBytes, kind: _Kem
    init(_ k: _Kem, _ s: [UInt8], _ known: [UInt8]? = nil) throws {
        if s.count != 64 { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
        (kind, seed, secret) = (k, SecureBytes(s), SecureBytes(k.secret(s)))
        if let known, known != open { throw KEM.Errors.publicKeyMismatchDuringInitialization }
    }
    /// The seed, and what proves that it is whole
    init(_ k: _Kem, checked b: [UInt8]) throws {
        if b.count != 96 { throw KEM.Errors.invalidSeed }
        try self.init(k, Array(b[..<64]))
        if !same(SHA3_256.of(open), Array(b[64...])) { throw KEM.Errors.publicKeyMismatchDuringInitialization }
    }
    var open: [UInt8] { kind.open(secret.bytes) }
    var bytes: [UInt8] { seed.bytes }
    var checked: Data { Data(seed.bytes + SHA3_256.of(open)) }
    func decapsulate(_ t: [UInt8]) throws -> SymmetricKey {
        if t.count != kind.textSize { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
        return SymmetricKey(kind.decapsulated(t, secret.bytes))
    }
}
private func encapsulated(_ k: _Kem, _ open: [UInt8]) throws -> KEM.EncapsulationResult { if !k.has(open) { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }; let r = k.encapsulated(open, _chance(32)); return .init(sharedSecret: SymmetricKey(r.key), encapsulated: Data(r.text)) }
/// Only its length is looked at here: whether its numbers are any is seen when it is used.
private func opened(_ k: _Kem, _ b: [UInt8]) throws -> [UInt8] { if b.count != k.openSize { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }; return b }

public enum MLKEM768: Sendable {
    public struct PublicKey: KEMPublicKey, Sendable {
        let bytes: [UInt8]
        fileprivate init(_ b: [UInt8]) { bytes = b }
        public init<D: DataProtocol>(rawRepresentation: D) throws { bytes = try opened(.small, Array(rawRepresentation)) }
        public var rawRepresentation: Data { Data(bytes) }
        public func encapsulate() throws -> KEM.EncapsulationResult { try encapsulated(.small, bytes) }
    }
    public struct PrivateKey: KEMPrivateKey, Sendable {
        let key: _KemKey
        public init() throws { key = try _KemKey(.small, _chance(64)) }
        public static func generate() throws -> PrivateKey { try PrivateKey() }
        public init<D: DataProtocol>(seedRepresentation: D, publicKey: PublicKey?) throws { key = try _KemKey(.small, Array(seedRepresentation), publicKey?.bytes) }
        public init<D: DataProtocol>(integrityCheckedRepresentation: D) throws { key = try _KemKey(.small, checked: Array(integrityCheckedRepresentation)) }
        public var seedRepresentation: Data { Data(key.bytes) }
        public var integrityCheckedRepresentation: Data { key.checked }
        public var publicKey: PublicKey { PublicKey(key.open) }
        public func decapsulate<D: DataProtocol>(_ encapsulated: D) throws -> SymmetricKey { try key.decapsulate(Array(encapsulated)) }
    }
    public struct OneTimePrivateKey: KEMOneTimePrivateKey, ~Copyable, Sendable {
        private let key: PrivateKey
        public init() throws { key = try PrivateKey() }
        public static func generate() throws -> OneTimePrivateKey { try OneTimePrivateKey() }
        public var publicKey: PublicKey { key.publicKey }
        public consuming func decapsulate<D: DataProtocol>(_ encapsulated: D) throws -> SymmetricKey { try key.decapsulate(encapsulated) }
    }
}
public enum MLKEM1024: Sendable {
    public struct PublicKey: KEMPublicKey, Sendable {
        let bytes: [UInt8]
        fileprivate init(_ b: [UInt8]) { bytes = b }
        public init<D: DataProtocol>(rawRepresentation: D) throws { bytes = try opened(.large, Array(rawRepresentation)) }
        public var rawRepresentation: Data { Data(bytes) }
        public func encapsulate() throws -> KEM.EncapsulationResult { try encapsulated(.large, bytes) }
    }
    public struct PrivateKey: KEMPrivateKey, Sendable {
        let key: _KemKey
        public init() throws { key = try _KemKey(.large, _chance(64)) }
        public static func generate() throws -> PrivateKey { try PrivateKey() }
        public init<D: DataProtocol>(seedRepresentation: D, publicKey: PublicKey?) throws { key = try _KemKey(.large, Array(seedRepresentation), publicKey?.bytes) }
        public init<D: DataProtocol>(integrityCheckedRepresentation: D) throws { key = try _KemKey(.large, checked: Array(integrityCheckedRepresentation)) }
        public var seedRepresentation: Data { Data(key.bytes) }
        public var integrityCheckedRepresentation: Data { key.checked }
        public var publicKey: PublicKey { PublicKey(key.open) }
        public func decapsulate<D: DataProtocol>(_ encapsulated: D) throws -> SymmetricKey { try key.decapsulate(Array(encapsulated)) }
    }
    public struct OneTimePrivateKey: KEMOneTimePrivateKey, ~Copyable, Sendable {
        private let key: PrivateKey
        public init() throws { key = try PrivateKey() }
        public static func generate() throws -> OneTimePrivateKey { try OneTimePrivateKey() }
        public var publicKey: PublicKey { key.publicKey }
        public consuming func decapsulate<D: DataProtocol>(_ encapsulated: D) throws -> SymmetricKey { try key.decapsulate(encapsulated) }
    }
}

public enum XWingMLKEM768X25519: Sendable {
    /// Both secrets, and what the other one could have changed
    private static func both(_ m: [UInt8], _ x: [UInt8], _ text: [UInt8], _ open: [UInt8]) -> SymmetricKey { SymmetricKey(SHA3_256.of(m, x, text, open, Array("\\.//^\\".utf8))) }
    public struct PublicKey: HPKEKEMPublicKey, Sendable {
        public typealias EphemeralPrivateKey = XWingMLKEM768X25519.PrivateKey
        public typealias HPKEEphemeralPrivateKey = XWingMLKEM768X25519.PrivateKey
        let bytes: [UInt8]
        fileprivate init(_ b: [UInt8]) { bytes = b }
        public init<D: ContiguousBytes>(rawRepresentation: D) throws {
            let b = array(rawRepresentation)
            if b.count != 1216 { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
            bytes = b
        }
        public var rawRepresentation: Data { Data(bytes) }
        public init<D: ContiguousBytes>(_ serialization: D, kem: HPKE.KEM) throws { if kem != .XWingMLKEM768X25519 { throw HPKE.Errors.inconsistentCiphersuiteAndKey }; try self.init(rawRepresentation: Data(array(serialization))) }
        public func hpkeRepresentation(kem: HPKE.KEM) throws -> Data { if kem != .XWingMLKEM768X25519 { throw HPKE.Errors.inconsistentCiphersuiteAndKey }; return rawRepresentation }
        public func encapsulate() throws -> KEM.EncapsulationResult {
            if !_Kem.small.has(Array(bytes[..<1184])) { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
            let m = _Kem.small.encapsulated(Array(bytes[..<1184]), _chance(32)), once = Curve25519.KeyAgreement.PrivateKey(), to = Array(bytes[1184...])
            let x = array(try once.sharedSecretFromKeyAgreement(with: .init(rawRepresentation: to))), text = Array(once.publicKey.rawRepresentation)
            return .init(sharedSecret: both(m.key, x, text, to), encapsulated: Data(m.text + text))
        }
    }
    public struct PrivateKey: HPKEKEMPrivateKeyGeneration, Sendable {
        private let seed: SecureBytes, one: _KemKey, two: Curve25519.KeyAgreement.PrivateKey
        private init(_ s: [UInt8], _ known: [UInt8]?) throws {
            if s.count != 32 { throw CryptoKitError.incorrectParameterSize }
            let all = _digest(11, s)
            (seed, one, two) = (SecureBytes(s), try _KemKey(.small, Array(all[..<64])), try .init(rawRepresentation: all[64...]))
            if let known, known != publicKey.bytes { throw KEM.Errors.publicKeyMismatchDuringInitialization }
        }
        public init() throws { try self.init(_chance(32), nil) }
        public static func generate() throws -> PrivateKey { try PrivateKey() }
        public init<D: DataProtocol>(seedRepresentation: D, publicKey: PublicKey?) throws { try self.init(Array(seedRepresentation), publicKey?.bytes) }
        public init<D: DataProtocol>(integrityCheckedRepresentation: D) throws {
            let b = Array(integrityCheckedRepresentation)
            if b.count != 64 { throw CryptoKitError.incorrectParameterSize }
            try self.init(Array(b[..<32]), nil)
            if !same(SHA3_256.of(publicKey.bytes), Array(b[32...])) { throw KEM.Errors.publicKeyMismatchDuringInitialization }
        }
        public var seedRepresentation: Data { Data(seed.bytes) }
        public var integrityCheckedRepresentation: Data { Data(seed.bytes + SHA3_256.of(publicKey.bytes)) }
        public var publicKey: PublicKey { PublicKey(one.open + Array(two.publicKey.rawRepresentation)) }
        public func decapsulate(_ encapsulated: Data) throws -> SymmetricKey {
            let t = Array(encapsulated)
            if t.count != 1120 { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
            let text = Array(t[1088...]), m = array(try one.decapsulate(Array(t[..<1088]))), x = array(try two.sharedSecretFromKeyAgreement(with: .init(rawRepresentation: text)))
            return both(m, x, text, Array(two.publicKey.rawRepresentation))
        }
    }
    public struct OneTimePrivateKey: KEMOneTimePrivateKey, ~Copyable, Sendable {
        private let key: PrivateKey
        public init() throws { key = try PrivateKey() }
        public static func generate() throws -> OneTimePrivateKey { try OneTimePrivateKey() }
        public var publicKey: PublicKey { key.publicKey }
        public consuming func decapsulate(_ encapsulated: Data) throws -> SymmetricKey { try key.decapsulate(encapsulated) }
    }
}
