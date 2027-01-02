// Hybrid public key encryption (RFC 9180): a key agreed on with one public key, and messages sealed in turn with what comes of it.

import Foundation
import Native

public protocol HPKEPublicKeySerialization: Sendable { init<D: ContiguousBytes>(_ serialization: D, kem: HPKE.KEM) throws; func hpkeRepresentation(kem: HPKE.KEM) throws -> Data }
public protocol HPKEDiffieHellmanPublicKey: HPKEPublicKeySerialization { associatedtype EphemeralPrivateKey: HPKEDiffieHellmanPrivateKeyGeneration where EphemeralPrivateKey.PublicKey == Self }
@preconcurrency public protocol DiffieHellmanKeyAgreement: Sendable { associatedtype PublicKey: Sendable; var publicKey: PublicKey { get }; func sharedSecretFromKeyAgreement(with publicKeyShare: PublicKey) throws -> SharedSecret }
public protocol HPKEDiffieHellmanPrivateKey: DiffieHellmanKeyAgreement where PublicKey: HPKEDiffieHellmanPublicKey {}
public protocol HPKEDiffieHellmanPrivateKeyGeneration: HPKEDiffieHellmanPrivateKey { init() }

private func fits(_ k: HPKE.KEM, _ c: _Curve) throws { if k != [HPKE.KEM.P256_HKDF_SHA256, .P384_HKDF_SHA384, .P521_HKDF_SHA512][c.rawValue] { throw HPKE.Errors.inconsistentCiphersuiteAndKey } }
extension _PublicPoint {
    public init<D: ContiguousBytes>(_ serialization: D, kem: HPKE.KEM) throws { try fits(kem, Self._curve); try self.init(x963Representation: serialization) }
    public func hpkeRepresentation(kem: HPKE.KEM) throws -> Data { try fits(kem, Self._curve); return x963Representation }
}
extension P256.KeyAgreement.PublicKey: HPKEDiffieHellmanPublicKey { public typealias EphemeralPrivateKey = P256.KeyAgreement.PrivateKey }
extension P384.KeyAgreement.PublicKey: HPKEDiffieHellmanPublicKey { public typealias EphemeralPrivateKey = P384.KeyAgreement.PrivateKey }
extension P521.KeyAgreement.PublicKey: HPKEDiffieHellmanPublicKey { public typealias EphemeralPrivateKey = P521.KeyAgreement.PrivateKey }
extension P256.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKeyGeneration { public init() { self.init(compactRepresentable: true) } }
extension P384.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKeyGeneration { public init() { self.init(compactRepresentable: true) } }
extension P521.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKeyGeneration { public init() { self.init(compactRepresentable: true) } }
extension SecureEnclave.P256.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKey {}
extension Curve25519.KeyAgreement.PublicKey: HPKEDiffieHellmanPublicKey {
    public typealias EphemeralPrivateKey = Curve25519.KeyAgreement.PrivateKey
    public init<D: ContiguousBytes>(_ serialization: D, kem: HPKE.KEM) throws { if kem != .Curve25519_HKDF_SHA256 { throw HPKE.Errors.inconsistentCiphersuiteAndKey }; try self.init(rawRepresentation: serialization) }
    public func hpkeRepresentation(kem: HPKE.KEM) throws -> Data { if kem != .Curve25519_HKDF_SHA256 { throw HPKE.Errors.inconsistentCiphersuiteAndKey }; return rawRepresentation }
}
extension Curve25519.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKeyGeneration {}

public enum HPKE: Sendable {
    public enum Errors: Error { case inconsistentParameters, inconsistentCiphersuiteAndKey, exportOnlyMode, inconsistentPSKInputs, expectedPSK, unexpectedPSK, outOfRangeSequenceNumber, ciphertextTooShort }
    public enum KEM: CaseIterable, Hashable, Sendable {
        case P256_HKDF_SHA256, P384_HKDF_SHA384, P521_HKDF_SHA512, Curve25519_HKDF_SHA256, XWingMLKEM768X25519
        fileprivate var id: Int { switch self { case .P256_HKDF_SHA256: 0x10; case .P384_HKDF_SHA384: 0x11; case .P521_HKDF_SHA512: 0x12; case .Curve25519_HKDF_SHA256: 0x20; case .XWingMLKEM768X25519: 0x647A } }
        fileprivate var kdf: KDF { switch self { case .P256_HKDF_SHA256, .Curve25519_HKDF_SHA256, .XWingMLKEM768X25519: .HKDF_SHA256; case .P384_HKDF_SHA384: .HKDF_SHA384; case .P521_HKDF_SHA512: .HKDF_SHA512 } }
    }
    public enum DHKEM: Sendable {}
    public enum KDF: CaseIterable, Hashable, Sendable {
        case HKDF_SHA256, HKDF_SHA384, HKDF_SHA512
        fileprivate var id: Int { switch self { case .HKDF_SHA256: 1; case .HKDF_SHA384: 2; case .HKDF_SHA512: 3 } }
        fileprivate var size: Int { return 16 + 16 * id }
        /// The "labelled" forms of RFC 9180, 4
        fileprivate func extract(_ suite: [UInt8], _ salt: [UInt8], _ label: String, _ key: [UInt8]) -> [UInt8] {
            let k = Array("HPKE-v1".utf8) + suite + Array(label.utf8) + key
            switch self { case .HKDF_SHA256: return HKDF<SHA256>.extract(k, salt); case .HKDF_SHA384: return HKDF<SHA384>.extract(k, salt); case .HKDF_SHA512: return HKDF<SHA512>.extract(k, salt) }
        }
        fileprivate func expand(_ suite: [UInt8], _ key: [UInt8], _ label: String, _ info: [UInt8], _ n: Int) -> [UInt8] {
            let i = two(n) + Array("HPKE-v1".utf8) + suite + Array(label.utf8) + info
            switch self { case .HKDF_SHA256: return HKDF<SHA256>.expand(key, i, n); case .HKDF_SHA384: return HKDF<SHA384>.expand(key, i, n); case .HKDF_SHA512: return HKDF<SHA512>.expand(key, i, n) }
        }
    }
    public enum AEAD: CaseIterable, Hashable, Sendable {
        case AES_GCM_128, AES_GCM_256, chaChaPoly, exportOnly
        fileprivate var id: Int { switch self { case .AES_GCM_128: 1; case .AES_GCM_256: 2; case .chaChaPoly: 3; case .exportOnly: 0xFFFF } }
        fileprivate var size: Int { return self == .AES_GCM_128 ? 16 : 32 }
    }
    public struct Ciphersuite: Sendable {
        public let kem: KEM, kdf: KDF, aead: AEAD
        public init(kem: KEM, kdf: KDF, aead: AEAD) { (self.kem, self.kdf, self.aead) = (kem, kdf, aead) }
        public static let P521_SHA512_AES_GCM_256 = Ciphersuite(kem: .P521_HKDF_SHA512, kdf: .HKDF_SHA512, aead: .AES_GCM_256)
        public static let P384_SHA384_AES_GCM_256 = Ciphersuite(kem: .P384_HKDF_SHA384, kdf: .HKDF_SHA384, aead: .AES_GCM_256)
        public static let P256_SHA256_AES_GCM_256 = Ciphersuite(kem: .P256_HKDF_SHA256, kdf: .HKDF_SHA256, aead: .AES_GCM_256)
        public static let Curve25519_SHA256_ChachaPoly = Ciphersuite(kem: .Curve25519_HKDF_SHA256, kdf: .HKDF_SHA256, aead: .chaChaPoly)
        public static let XWingMLKEM768X25519_SHA256_AES_GCM_256 = Ciphersuite(kem: .XWingMLKEM768X25519, kdf: .HKDF_SHA256, aead: .AES_GCM_256)
        fileprivate var id: [UInt8] { return Array("HPKE".utf8) + two(kem.id) + two(kdf.id) + two(aead.id) }
    }
    fileprivate static func two(_ n: Int) -> [UInt8] { return [UInt8(n >> 8 & 255), UInt8(n & 255)] }
    /// What two have agreed on, as the key that all others come from
    private static func shared(_ k: KEM, _ agreed: [[UInt8]], _ keys: [[UInt8]]) -> [UInt8] {
        let suite = Array("KEM".utf8) + two(k.id)
        return k.kdf.expand(suite, k.kdf.extract(suite, [], "eae_prk", agreed.flatMap { $0 }), "shared_secret", keys.flatMap { $0 }, k.kdf.size)
    }
    fileprivate struct Context: Sendable {
        let suite: Ciphersuite, key: [UInt8], once: [UInt8], exporter: [UInt8]
        var turn: UInt64 = 0
        init(_ s: Ciphersuite, _ secret: [UInt8], _ info: [UInt8], _ psk: SymmetricKey?, _ id: [UInt8], known: Bool) {
            let k = s.kdf, i = s.id, mode: UInt8 = (known ? 2 : 0) + (psk == nil ? 0 : 1)
            let all = [mode] + k.extract(i, [], "psk_id_hash", id) + k.extract(i, [], "info_hash", info), start = k.extract(i, secret, "secret", psk?.sb.bytes ?? [])
            suite = s
            exporter = k.expand(i, start, "exp", all, k.size)
            (key, once) = s.aead == .exportOnly ? ([], []) : (k.expand(i, start, "key", all, s.aead.size), k.expand(i, start, "base_nonce", all, 12))
        }
        var nonce: [UInt8] { var n = once; for i in 0..<8 { n[11 - i] ^= UInt8(turn >> UInt64(8 * i) & 255) }; return n }
        func check() throws { if suite.aead == .exportOnly { throw Errors.exportOnlyMode }; if turn == .max { throw Errors.outOfRangeSequenceNumber } }
        func export(_ context: [UInt8], _ n: Int) -> SymmetricKey { return SymmetricKey(suite.kdf.expand(suite.id, exporter, "sec", context, n)) }
    }

    public struct Sender: Sendable {
        private var context: Context
        public let encapsulatedKey: Data
        public var exporterSecret: SymmetricKey { return SymmetricKey(context.exporter) }
        private init<PK: HPKEDiffieHellmanPublicKey>(_ to: PK, _ s: Ciphersuite, _ info: Data, _ own: ((PK) throws -> SharedSecret, Data)?, _ psk: SymmetricKey?, _ id: Data) throws {
            let other = try to.hpkeRepresentation(kem: s.kem), once = PK.EphemeralPrivateKey()
            encapsulatedKey = try once.publicKey.hpkeRepresentation(kem: s.kem)
            var agreed = [array(try once.sharedSecretFromKeyAgreement(with: to))], keys = [Array(encapsulatedKey), Array(other)]
            if let own { agreed.append(array(try own.0(to))); keys.append(Array(own.1)) }
            context = Context(s, HPKE.shared(s.kem, agreed, keys), Array(info), psk, Array(id), known: own != nil)
        }
        public init<PK: HPKEDiffieHellmanPublicKey>(recipientKey: PK, ciphersuite: Ciphersuite, info: Data) throws { try self.init(recipientKey, ciphersuite, info, nil, nil, Data()) }
        public init<PK: HPKEDiffieHellmanPublicKey>(recipientKey: PK, ciphersuite: Ciphersuite, info: Data, presharedKey: SymmetricKey, presharedKeyIdentifier: Data) throws { try self.init(recipientKey, ciphersuite, info, nil, presharedKey, presharedKeyIdentifier) }
        public init<SK: HPKEDiffieHellmanPrivateKey>(recipientKey: SK.PublicKey, ciphersuite: Ciphersuite, info: Data, authenticatedBy key: SK) throws {
            try self.init(recipientKey, ciphersuite, info, (key.sharedSecretFromKeyAgreement, key.publicKey.hpkeRepresentation(kem: ciphersuite.kem)), nil, Data())
        }
        public init<SK: HPKEDiffieHellmanPrivateKey>(recipientKey: SK.PublicKey, ciphersuite: Ciphersuite, info: Data, authenticatedBy key: SK, presharedKey: SymmetricKey, presharedKeyIdentifier: Data) throws {
            try self.init(recipientKey, ciphersuite, info, (key.sharedSecretFromKeyAgreement, key.publicKey.hpkeRepresentation(kem: ciphersuite.kem)), presharedKey, presharedKeyIdentifier)
        }
        public init<PK: HPKEKEMPublicKey>(recipientKey: PK, ciphersuite: Ciphersuite, info: Data) throws {
            // A suite for other keys is taken too, as by Apple's.
            let r = try recipientKey.encapsulate()
            encapsulatedKey = r.encapsulated
            context = Context(ciphersuite, r.sharedSecret.sb.bytes, Array(info), nil, [], known: false)
        }
        public mutating func seal<M: DataProtocol, A: DataProtocol>(_ msg: M, authenticating aad: A) throws -> Data {
            try context.check()
            let d = _Cipher.seal(Array(msg), key: context.key, nonce: context.nonce, also: Array(aad), chacha: context.suite.aead == .chaChaPoly)
            context.turn += 1
            return Data(d)
        }
        public mutating func seal<M: DataProtocol>(_ msg: M) throws -> Data { return try seal(msg, authenticating: Data()) }
        public func exportSecret<C: DataProtocol>(context c: C, outputByteCount: Int) throws -> SymmetricKey { return context.export(Array(c), outputByteCount) }
    }
    public struct Recipient: Sendable {
        private var context: Context
        public var exporterSecret: SymmetricKey { return SymmetricKey(context.exporter) }
        private init<SK: HPKEDiffieHellmanPrivateKey>(_ own: SK, _ s: Ciphersuite, _ info: Data, _ key: Data, _ from: SK.PublicKey?, _ psk: SymmetricKey?, _ id: Data) throws {
            let other = try SK.PublicKey(key, kem: s.kem)
            var agreed = [array(try own.sharedSecretFromKeyAgreement(with: other))], keys = [Array(key), Array(try own.publicKey.hpkeRepresentation(kem: s.kem))]
            if let from { agreed.append(array(try own.sharedSecretFromKeyAgreement(with: from))); keys.append(Array(try from.hpkeRepresentation(kem: s.kem))) }
            context = Context(s, HPKE.shared(s.kem, agreed, keys), Array(info), psk, Array(id), known: from != nil)
        }
        public init<SK: HPKEDiffieHellmanPrivateKey>(privateKey: SK, ciphersuite: Ciphersuite, info: Data, encapsulatedKey: Data) throws { try self.init(privateKey, ciphersuite, info, encapsulatedKey, nil, nil, Data()) }
        public init<SK: HPKEDiffieHellmanPrivateKey>(privateKey: SK, ciphersuite: Ciphersuite, info: Data, encapsulatedKey: Data, presharedKey: SymmetricKey, presharedKeyIdentifier: Data) throws { try self.init(privateKey, ciphersuite, info, encapsulatedKey, nil, presharedKey, presharedKeyIdentifier) }
        public init<SK: HPKEDiffieHellmanPrivateKey>(privateKey: SK, ciphersuite: Ciphersuite, info: Data, encapsulatedKey: Data, authenticatedBy key: SK.PublicKey) throws { try self.init(privateKey, ciphersuite, info, encapsulatedKey, key, nil, Data()) }
        public init<SK: HPKEDiffieHellmanPrivateKey>(privateKey: SK, ciphersuite: Ciphersuite, info: Data, encapsulatedKey: Data, authenticatedBy key: SK.PublicKey, presharedKey: SymmetricKey, presharedKeyIdentifier: Data) throws { try self.init(privateKey, ciphersuite, info, encapsulatedKey, key, presharedKey, presharedKeyIdentifier) }
        public init<SK: HPKEKEMPrivateKey>(privateKey: SK, ciphersuite: Ciphersuite, info: Data, encapsulatedKey: Data) throws {
            context = Context(ciphersuite, try privateKey.decapsulate(encapsulatedKey).sb.bytes, Array(info), nil, [], known: false)
        }
        public mutating func open<C: DataProtocol, A: DataProtocol>(_ ciphertext: C, authenticating aad: A) throws -> Data {
            try context.check()
            if ciphertext.count < 16 { throw Errors.ciphertextTooShort }
            guard let d = _Cipher.open(Array(ciphertext), key: context.key, nonce: context.nonce, also: Array(aad), chacha: context.suite.aead == .chaChaPoly) else { throw CryptoKitError.authenticationFailure }
            context.turn += 1
            return Data(d)
        }
        public mutating func open<C: DataProtocol>(_ ciphertext: C) throws -> Data { return try open(ciphertext, authenticating: Data()) }
        public func exportSecret<C: DataProtocol>(context c: C, outputByteCount: Int) throws -> SymmetricKey { return context.export(Array(c), outputByteCount) }
    }
}
