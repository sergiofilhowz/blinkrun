// The Secure Enclave: keys that never leave it. An iPhone simulator has one (its Mac's), so this one does too, and it is this process.
// What an app keeps of a key is a blob that only the enclave can read: what is in it is nobody's business, but not that it holds
// the key in the open.

import Foundation
import Native

public enum SecureEnclave: Sendable {
    public static var isAvailable: Bool { return true }
    private static let size = 143
    private static let own = SHA256.of(Array("Blinkrun's enclave".utf8))
    fileprivate static func blob(_ secret: [UInt8]) -> Data {
        let once = _chance(12)
        return Data(once + _Cipher.seal(secret + [UInt8](repeating: 0, count: size - 60), key: own, nonce: once, also: [], chacha: true))
    }
    fileprivate static func secret(_ blob: Data) throws -> [UInt8] {
        let b = Array(blob)
        guard b.count == size, let s = _Cipher.open(Array(b[12...]), key: own, nonce: Array(b[..<12]), also: [], chacha: true) else {
            throw NSError(domain: "CryptoTokenKit", code: -3, userInfo: [NSLocalizedDescriptionKey: "corrupted objectID detected"])
        }
        return Array(s[..<32])
    }
    public enum P256: Sendable {
        public enum Signing {
            public struct PrivateKey: Sendable {
                private let key: CryptoKit.P256.Signing.PrivateKey
                public let dataRepresentation: Data
                public init(compactRepresentable: Bool = true) throws { key = .init(compactRepresentable: compactRepresentable); dataRepresentation = SecureEnclave.blob(key._secret) }
                public init(dataRepresentation: Data) throws { key = try .init(rawRepresentation: SecureEnclave.secret(dataRepresentation)); self.dataRepresentation = dataRepresentation }
                public var publicKey: CryptoKit.P256.Signing.PublicKey { return key.publicKey }
                public func signature<D: Digest>(for digest: D) throws -> CryptoKit.P256.Signing.ECDSASignature { return try key.signature(for: digest) }
                public func signature<D: DataProtocol>(for data: D) throws -> CryptoKit.P256.Signing.ECDSASignature { return try key.signature(for: data) }
            }
        }
        public enum KeyAgreement {
            public struct PrivateKey: Sendable {
                private let key: CryptoKit.P256.KeyAgreement.PrivateKey
                public let dataRepresentation: Data
                public init(compactRepresentable: Bool = true) throws { key = .init(compactRepresentable: compactRepresentable); dataRepresentation = SecureEnclave.blob(key._secret) }
                public init(dataRepresentation: Data) throws { key = try .init(rawRepresentation: SecureEnclave.secret(dataRepresentation)); self.dataRepresentation = dataRepresentation }
                public var publicKey: CryptoKit.P256.KeyAgreement.PublicKey { return key.publicKey }
                public func sharedSecretFromKeyAgreement(with publicKeyShare: CryptoKit.P256.KeyAgreement.PublicKey) throws -> SharedSecret { return try key.sharedSecretFromKeyAgreement(with: publicKeyShare) }
            }
        }
    }
}
