// Keys and signatures that stand against a quantum computer, and SHA-3. The numbers were compared with OpenSSL's.
import CryptoKit
import Foundation

func seed(_ n: Int) -> Data { Data((0..<n).map { UInt8($0 & 255) }) }
func hex(_ b: some Sequence<UInt8>) -> String { b.map { String(format: "%02x", $0) }.joined() }
func of(_ d: Data) -> String { "\(d.count) \(hex(SHA256.hash(data: d)).prefix(24))" }
func tried(_ n: String, _ f: () throws -> Any) { do { print(n, try f()) } catch { print(n, "error", error) } }

for n in [0, 3, 71, 72, 103, 104, 135, 136, 200] { print(n, SHA3_256.hash(data: seed(n)), SHA3_384.hash(data: seed(n)), SHA3_512.hash(data: seed(n))) }
var parts = SHA3_256()
for p in [3, 130, 5, 62] { parts.update(data: seed(200).dropFirst([3: 0, 130: 3, 5: 133, 62: 138][p]!).prefix(p)) }
print(parts.finalize() == SHA3_256.hash(data: seed(200)), SHA3_256.blockByteCount, SHA2_256.self)
print(HMAC<SHA3_256>.authenticationCode(for: Data("hi".utf8), using: SymmetricKey(data: Data("key".utf8))))

func agrees<K: KEMPrivateKey>(_ k: K) throws -> [String] { let e = try k.publicKey.encapsulate(); return ["\(e.encapsulated.count)", "\(e.sharedSecret.bitCount)", "\(try k.decapsulate(e.encapsulated) == e.sharedSecret)"] }
tried("768") { let k = try MLKEM768.PrivateKey(seedRepresentation: seed(64), publicKey: nil); return [of(k.publicKey.rawRepresentation), hex(k.integrityCheckedRepresentation.suffix(32))] + (try agrees(k)) }
tried("1024") { let k = try MLKEM1024.PrivateKey(seedRepresentation: seed(64), publicKey: nil); return [of(k.publicKey.rawRepresentation), hex(k.integrityCheckedRepresentation.suffix(32))] + (try agrees(k)) }
tried("x-wing") { let k = try XWingMLKEM768X25519.PrivateKey(seedRepresentation: seed(32), publicKey: nil); return [of(k.publicKey.rawRepresentation), hex(k.integrityCheckedRepresentation.suffix(32))] + (try agrees(k)) }
tried("a text that isn't one") { let k = try MLKEM768.PrivateKey(seedRepresentation: seed(64), publicKey: nil); return hex(try k.decapsulate(Data(repeating: 9, count: 1088)).withUnsafeBytes { Data($0) }) }
tried("one time") { let k = try MLKEM768.OneTimePrivateKey.generate(), e = try k.publicKey.encapsulate(); return try k.decapsulate(e.encapsulated) == e.sharedSecret }
tried("another's key") { try MLKEM768.PrivateKey(seedRepresentation: seed(64), publicKey: MLKEM768.PrivateKey().publicKey) }
tried("a key too large") { try MLKEM768.PublicKey(rawRepresentation: Data(repeating: 255, count: 1184)).encapsulate() }

let message = Data("message".utf8), told = Data("ctx".utf8)
tried("65") {
    let k = try MLDSA65.PrivateKey(seedRepresentation: seed(32), publicKey: nil), s = try k.signature(for: message), t = try k.signature(for: message, context: told), p = k.publicKey
    return [of(p.rawRepresentation), hex(k.integrityCheckedRepresentation.suffix(32)), "\(s.count)", "\(p.isValidSignature(s, for: message)) \(p.isValidSignature(t, for: message, context: told)) \(p.isValidSignature(t, for: message)) \(p.isValidSignature(s.dropLast(), for: message))"]
}
tried("87") {
    let k = try MLDSA87.PrivateKey(seedRepresentation: seed(32), publicKey: nil), s = try k.signature(for: message), p = k.publicKey
    return [of(p.rawRepresentation), hex(k.integrityCheckedRepresentation.suffix(32)), "\(s.count)", "\((0..<s.count).filter { $0 % 463 == 0 }.contains { i in var bad = s; bad[i] ^= 4; return p.isValidSignature(bad, for: message) })"]
}
tried("sealed") {
    let k = try XWingMLKEM768X25519.PrivateKey(), way = HPKE.Ciphersuite.XWingMLKEM768X25519_SHA256_AES_GCM_256
    var a = try HPKE.Sender(recipientKey: k.publicKey, ciphersuite: way, info: Data()), b = try HPKE.Recipient(privateKey: k, ciphersuite: way, info: Data(), encapsulatedKey: a.encapsulatedKey)
    return [a.encapsulatedKey.count, String(decoding: try b.open(a.seal(Data("one".utf8))), as: UTF8.self), String(decoding: try b.open(a.seal(Data("two".utf8))), as: UTF8.self)] as [Any]
}
tried("the enclave's") {
    let k = try SecureEnclave.MLKEM1024.PrivateKey(), e = try k.publicKey.encapsulate(), s = try SecureEnclave.MLDSA65.PrivateKey(dataRepresentation: SecureEnclave.MLDSA65.PrivateKey().dataRepresentation)
    return [try SecureEnclave.MLKEM1024.PrivateKey(dataRepresentation: k.dataRepresentation).decapsulate(e.encapsulated) == e.sharedSecret, s.publicKey.isValidSignature(try s.signature(for: message), for: message)]
}
