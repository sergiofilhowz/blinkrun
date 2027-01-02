// A signature of a curve as r and s one after the other (RFC 4754), of a message and of its digest, and what the two forms have to do with each other
import CryptoKit
import Foundation

var e: Unmanaged<CFError>?
for (bits, size) in [(256, 32), (384, 48), (521, 66)] {
    let secret = SecKeyCreateRandomKey([kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: bits] as CFDictionary, &e)!, open = SecKeyCopyPublicKey(secret)!
    let words = Data("some words".utf8), digest = Data(SHA256.hash(data: words))
    for (name, a, what) in [("message", .ecdsaSignatureMessageRFC4754SHA256, words), ("digest", .ecdsaSignatureDigestRFC4754SHA256, digest), ("any digest", .ecdsaSignatureDigestRFC4754, digest), ("before", .ecdsaSignatureRFC4754, digest)] as [(String, SecKeyAlgorithm, Data)] {
        let s = SecKeyCreateSignature(secret, a, what as CFData, &e)! as Data
        print(bits, name, s.count == 2 * size, SecKeyIsAlgorithmSupported(secret, .sign, a), SecKeyIsAlgorithmSupported(open, .verify, a), SecKeyVerifySignature(open, .ecdsaSignatureMessageRFC4754SHA256, words as CFData, s as CFData, &e), SecKeyVerifySignature(open, .ecdsaSignatureMessageRFC4754SHA512, words as CFData, s as CFData, nil))
        if bits == 256 { print("  CryptoKit", try P256.Signing.PublicKey(x963Representation: SecKeyCopyExternalRepresentation(open, nil)! as Data).isValidSignature(P256.Signing.ECDSASignature(rawRepresentation: s), for: words)) }
    }
    print(bits, "too short a digest", SecKeyCreateSignature(secret, .ecdsaSignatureDigestRFC4754SHA256, Data([1, 2, 3]) as CFData, nil) == nil)
}
