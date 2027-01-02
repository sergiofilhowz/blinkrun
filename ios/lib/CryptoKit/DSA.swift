// Signatures that a quantum computer can't make either: ML-DSA (FIPS 204).
// UNMEASURED: which error a key of a wrong size gives, and a context that is too long; whether the same message is signed the same way twice.

import Foundation
import Native

/// What is signed: 64 bytes that stand for whose key it is, the context and the message
private func hash<D: DataProtocol>(_ open: [UInt8], _ context: [UInt8], _ data: D) -> [UInt8] {
    var h = _Digest(11)
    (_digest(11, open)[..<64] + [0, UInt8(context.count)] + context).withUnsafeBytes { h.update($0) }
    for r in data.regions { r.withUnsafeBytes { h.update($0) } }
    return Array(h.end()[..<64])
}
struct _DsaKey: Sendable {
    private let seed: SecureBytes, secret: SecureBytes, kind: _Dsa
    let open: [UInt8]
    init(_ k: _Dsa, _ s: [UInt8], _ known: [UInt8]? = nil) throws {
        if s.count != 32 { throw CryptoKitError.incorrectKeySize }
        let both = k.keys(s)
        (kind, seed, secret, open) = (k, SecureBytes(s), SecureBytes(both.secret), both.open)
        if let known, known != open { throw KEM.Errors.publicKeyMismatchDuringInitialization }
    }
    /// The seed, and what proves that it is whole
    init(_ k: _Dsa, checked b: [UInt8]) throws {
        if b.count != 64 { throw CryptoKitError.incorrectKeySize }
        try self.init(k, Array(b[..<32]))
        if !same(SHA3_256.of(open), Array(b[32...])) { throw KEM.Errors.publicKeyMismatchDuringInitialization }
    }
    var bytes: [UInt8] { seed.bytes }
    var checked: Data { Data(seed.bytes + SHA3_256.of(open)) }
    func signature<D: DataProtocol>(_ data: D, _ context: [UInt8]) throws -> Data {
        if context.count > 255 { throw CryptoKitError.incorrectParameterSize }
        return Data(kind.signature(secret.bytes, hash(open, context, data), _chance(32)))
    }
}
private func opened(_ k: _Dsa, _ b: [UInt8]) throws -> [UInt8] { if b.count != k.openSize { throw CryptoKitError.incorrectKeySize }; return b }

public enum MLDSA65: Sendable {
    public struct PublicKey: Sendable {
        let bytes: [UInt8]
        fileprivate init(_ b: [UInt8]) { bytes = b }
        public init<D: DataProtocol>(rawRepresentation: D) throws { bytes = try opened(.small, Array(rawRepresentation)) }
        public var rawRepresentation: Data { Data(bytes) }
        public func isValidSignature<S: DataProtocol, D: DataProtocol>(_ signature: S, for data: D) -> Bool { _Dsa.small.isValid(Array(signature), hash(bytes, [], data), by: bytes) }
        public func isValidSignature<S: DataProtocol, D: DataProtocol, C: DataProtocol>(_ signature: S, for data: D, context: C) -> Bool {
            context.count < 256 && _Dsa.small.isValid(Array(signature), hash(bytes, Array(context), data), by: bytes)
        }
    }
    public struct PrivateKey: Sendable {
        let key: _DsaKey
        public init() throws { key = try _DsaKey(.small, _chance(32)) }
        public init<D: DataProtocol>(seedRepresentation: D, publicKey: PublicKey?) throws { key = try _DsaKey(.small, Array(seedRepresentation), publicKey?.bytes) }
        public init<D: DataProtocol>(integrityCheckedRepresentation: D) throws { key = try _DsaKey(.small, checked: Array(integrityCheckedRepresentation)) }
        public var seedRepresentation: Data { Data(key.bytes) }
        public var integrityCheckedRepresentation: Data { key.checked }
        public var publicKey: PublicKey { PublicKey(key.open) }
        public func signature<D: DataProtocol>(for data: D) throws -> Data { try key.signature(data, []) }
        public func signature<D: DataProtocol, C: DataProtocol>(for data: D, context: C) throws -> Data { try key.signature(data, Array(context)) }
    }
}
public enum MLDSA87: Sendable {
    public struct PublicKey: Sendable {
        let bytes: [UInt8]
        fileprivate init(_ b: [UInt8]) { bytes = b }
        public init<D: DataProtocol>(rawRepresentation: D) throws { bytes = try opened(.large, Array(rawRepresentation)) }
        public var rawRepresentation: Data { Data(bytes) }
        public func isValidSignature<S: DataProtocol, D: DataProtocol>(_ signature: S, for data: D) -> Bool { _Dsa.large.isValid(Array(signature), hash(bytes, [], data), by: bytes) }
        public func isValidSignature<S: DataProtocol, D: DataProtocol, C: DataProtocol>(_ signature: S, for data: D, context: C) -> Bool {
            context.count < 256 && _Dsa.large.isValid(Array(signature), hash(bytes, Array(context), data), by: bytes)
        }
    }
    public struct PrivateKey: Sendable {
        let key: _DsaKey
        public init() throws { key = try _DsaKey(.large, _chance(32)) }
        public init<D: DataProtocol>(seedRepresentation: D, publicKey: PublicKey?) throws { key = try _DsaKey(.large, Array(seedRepresentation), publicKey?.bytes) }
        public init<D: DataProtocol>(integrityCheckedRepresentation: D) throws { key = try _DsaKey(.large, checked: Array(integrityCheckedRepresentation)) }
        public var seedRepresentation: Data { Data(key.bytes) }
        public var integrityCheckedRepresentation: Data { key.checked }
        public var publicKey: PublicKey { PublicKey(key.open) }
        public func signature<D: DataProtocol>(for data: D) throws -> Data { try key.signature(data, []) }
        public func signature<D: DataProtocol, C: DataProtocol>(for data: D, context: C) throws -> Data { try key.signature(data, Array(context)) }
    }
}
