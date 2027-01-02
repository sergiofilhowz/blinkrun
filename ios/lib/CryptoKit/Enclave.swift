// The Secure Enclave: keys that never leave it. An iPhone simulator has one (its Mac's), so this one does too, and it is this process.
// What an app keeps of a key is a blob that only the enclave can read: what is in it is nobody's business, but not that it holds
// the key in the open.
// A key that somebody would have to answer for isn't made: in a simulator there is nobody to ask.

import Foundation
import Native

/// Who may use a key if nobody says so: whoever has the phone, once it was opened.
public func _unlocked() -> SecAccessControl { SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly, [], nil)! }

public enum SecureEnclave: Sendable {
    public static var isAvailable: Bool { return true }
    private static let own = SHA256.of(Array("Blinkrun's enclave".utf8))
    fileprivate static func check(_ a: SecAccessControl) throws { if a._asks(key: true) { throw _nobodyToAsk() } }
    /// As long as Apple's: both parts of the key and 52 bytes
    fileprivate static func blob(_ secret: [UInt8], _ both: Int = 91) -> Data {
        let once = _chance(12)
        return Data(once + _Cipher.seal(secret + [UInt8](repeating: 0, count: both + 24 - secret.count), key: own, nonce: once, also: [], chacha: true))
    }
    fileprivate static func secret(_ blob: some ContiguousBytes, _ both: Int = 91, _ count: Int = 32) throws -> [UInt8] {
        let b = array(blob)
        guard b.count == both + 52, let s = _Cipher.open(Array(b[12...]), key: own, nonce: Array(b[..<12]), also: [], chacha: true) else {
            throw NSError(domain: "CryptoTokenKit", code: -3, userInfo: [NSLocalizedDescriptionKey: "corrupted objectID detected"])
        }
        return Array(s[..<count])
    }
    public enum P256: Sendable {
        public enum Signing {
            public struct PrivateKey: Sendable {
                private let key: CryptoKit.P256.Signing.PrivateKey
                public let dataRepresentation: Data
                public init(compactRepresentable: Bool = true, accessControl: SecAccessControl = _unlocked(), authenticationContext: (any _AuthenticationContext)? = nil) throws { try SecureEnclave.check(accessControl); key = .init(compactRepresentable: compactRepresentable); dataRepresentation = SecureEnclave.blob(key._secret) }
                public init(dataRepresentation: Data, authenticationContext: (any _AuthenticationContext)? = nil) throws { key = try .init(rawRepresentation: SecureEnclave.secret(dataRepresentation)); self.dataRepresentation = dataRepresentation }
                public var publicKey: CryptoKit.P256.Signing.PublicKey { return key.publicKey }
                public func signature<D: Digest>(for digest: D) throws -> CryptoKit.P256.Signing.ECDSASignature { return try key.signature(for: digest) }
                public func signature<D: DataProtocol>(for data: D) throws -> CryptoKit.P256.Signing.ECDSASignature { return try key.signature(for: data) }
            }
        }
        public enum KeyAgreement {
            public struct PrivateKey: Sendable {
                private let key: CryptoKit.P256.KeyAgreement.PrivateKey
                public let dataRepresentation: Data
                public init(compactRepresentable: Bool = true, accessControl: SecAccessControl = _unlocked(), authenticationContext: (any _AuthenticationContext)? = nil) throws { try SecureEnclave.check(accessControl); key = .init(compactRepresentable: compactRepresentable); dataRepresentation = SecureEnclave.blob(key._secret) }
                public init(dataRepresentation: Data, authenticationContext: (any _AuthenticationContext)? = nil) throws { key = try .init(rawRepresentation: SecureEnclave.secret(dataRepresentation)); self.dataRepresentation = dataRepresentation }
                public var publicKey: CryptoKit.P256.KeyAgreement.PublicKey { return key.publicKey }
                public func sharedSecretFromKeyAgreement(with publicKeyShare: CryptoKit.P256.KeyAgreement.PublicKey) throws -> SharedSecret { return try key.sharedSecretFromKeyAgreement(with: publicKeyShare) }
            }
        }
    }
    public enum MLKEM768: Sendable {
        public struct PrivateKey: KEMPrivateKey, Sendable {
            private let key: CryptoKit.MLKEM768.PrivateKey
            public let dataRepresentation: Data, publicKey: CryptoKit.MLKEM768.PublicKey
            private init(_ k: CryptoKit.MLKEM768.PrivateKey, _ d: Data) { (key, dataRepresentation, publicKey) = (k, d, k.publicKey) }
            public init(accessControl: SecAccessControl = _unlocked(), authenticationContext: (any _AuthenticationContext)? = nil) throws { try SecureEnclave.check(accessControl); let k = try CryptoKit.MLKEM768.PrivateKey(); self.init(k, SecureEnclave.blob(k.key.bytes, 2400 + 1184)) }
            public init<D: DataProtocol>(dataRepresentation: D, authenticationContext: (any _AuthenticationContext)? = nil) throws { self.init(try .init(seedRepresentation: SecureEnclave.secret(Data(dataRepresentation), 2400 + 1184, 64), publicKey: nil), Data(dataRepresentation)) }
            public static func generate() throws -> PrivateKey { try PrivateKey() }
            public func decapsulate<D: DataProtocol>(_ encapsulated: D) throws -> SymmetricKey { try key.decapsulate(encapsulated) }
        }
    }
    public enum MLKEM1024: Sendable {
        public struct PrivateKey: KEMPrivateKey, Sendable {
            private let key: CryptoKit.MLKEM1024.PrivateKey
            public let dataRepresentation: Data, publicKey: CryptoKit.MLKEM1024.PublicKey
            private init(_ k: CryptoKit.MLKEM1024.PrivateKey, _ d: Data) { (key, dataRepresentation, publicKey) = (k, d, k.publicKey) }
            public init(accessControl: SecAccessControl = _unlocked(), authenticationContext: (any _AuthenticationContext)? = nil) throws { try SecureEnclave.check(accessControl); let k = try CryptoKit.MLKEM1024.PrivateKey(); self.init(k, SecureEnclave.blob(k.key.bytes, 3168 + 1568)) }
            public init<D: DataProtocol>(dataRepresentation: D, authenticationContext: (any _AuthenticationContext)? = nil) throws { self.init(try .init(seedRepresentation: SecureEnclave.secret(Data(dataRepresentation), 3168 + 1568, 64), publicKey: nil), Data(dataRepresentation)) }
            public static func generate() throws -> PrivateKey { try PrivateKey() }
            public func decapsulate<D: DataProtocol>(_ encapsulated: D) throws -> SymmetricKey { try key.decapsulate(encapsulated) }
        }
    }
    public enum MLDSA65: Sendable {
        public struct PrivateKey: Sendable {
            private let key: CryptoKit.MLDSA65.PrivateKey
            public let dataRepresentation: Data, publicKey: CryptoKit.MLDSA65.PublicKey
            private init(_ k: CryptoKit.MLDSA65.PrivateKey, _ d: Data) { (key, dataRepresentation, publicKey) = (k, d, k.publicKey) }
            public init(accessControl: SecAccessControl = _unlocked(), authenticationContext: (any _AuthenticationContext)? = nil) throws { try SecureEnclave.check(accessControl); let k = try CryptoKit.MLDSA65.PrivateKey(); self.init(k, SecureEnclave.blob(k.key.bytes, 4032 + 1952)) }
            public init<D: DataProtocol>(dataRepresentation: D, authenticationContext: (any _AuthenticationContext)? = nil) throws { self.init(try .init(seedRepresentation: SecureEnclave.secret(Data(dataRepresentation), 4032 + 1952), publicKey: nil), Data(dataRepresentation)) }
            public func signature<D: DataProtocol>(for data: D) throws -> Data { try key.signature(for: data) }
            public func signature<D: DataProtocol, C: DataProtocol>(for data: D, context: C) throws -> Data { try key.signature(for: data, context: context) }
        }
    }
    public enum MLDSA87: Sendable {
        public struct PrivateKey: Sendable {
            private let key: CryptoKit.MLDSA87.PrivateKey
            public let dataRepresentation: Data, publicKey: CryptoKit.MLDSA87.PublicKey
            private init(_ k: CryptoKit.MLDSA87.PrivateKey, _ d: Data) { (key, dataRepresentation, publicKey) = (k, d, k.publicKey) }
            public init(accessControl: SecAccessControl = _unlocked(), authenticationContext: (any _AuthenticationContext)? = nil) throws { try SecureEnclave.check(accessControl); let k = try CryptoKit.MLDSA87.PrivateKey(); self.init(k, SecureEnclave.blob(k.key.bytes, 4896 + 2592)) }
            public init<D: DataProtocol>(dataRepresentation: D, authenticationContext: (any _AuthenticationContext)? = nil) throws { self.init(try .init(seedRepresentation: SecureEnclave.secret(Data(dataRepresentation), 4896 + 2592), publicKey: nil), Data(dataRepresentation)) }
            public func signature<D: DataProtocol>(for data: D) throws -> Data { try key.signature(for: data) }
            public func signature<D: DataProtocol, C: DataProtocol>(for data: D, context: C) throws -> Data { try key.signature(for: data, context: context) }
        }
    }
}
