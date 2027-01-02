// What is wrong with keys and texts of ML-KEM, X-Wing and ML-DSA: the errors, as Apple's give them.
import Foundation
import CryptoKit
import LocalAuthentication
import Security
nonisolated(unsafe) var only = ""
func tell(_ all: Any..., separator: String = " ") { Swift.print(all.map { "\($0)" }.joined(separator: separator)) }
func part(_ n: String, _ body: () -> Void) { if ["others", "publics", "publicsX", "publicsD", "sends", "texts768", "texts1024", "textsX", "zero", "suites", "uses"].contains(n) { body() } }
func seed(_ n: Int, _ from: Int = 0) -> Data { Data((0..<n).map { UInt8(($0 + from) & 255) }) }
func b(_ s: String) -> Data { Data(base64Encoded: s)! }
func hex(_ b: some Sequence<UInt8>) -> String { b.map { String(format: "%02x", $0) }.joined() }
func bytes(_ k: SymmetricKey) -> Data { k.withUnsafeBytes { Data($0) } }
func of(_ d: Data) -> String { "\(d.count) \(hex(SHA256.hash(data: d)).prefix(24))" }
func show(_ n: String, _ f: () throws -> Any) { do { tell(n, "=", try f()) } catch { tell(n, "error", type(of: error), error, "|", (error as NSError).domain, (error as NSError).code, "|", error.localizedDescription) } }

func checked(_ n: Int) { show("768 checked \(n)") { try MLKEM768.PrivateKey(integrityCheckedRepresentation: seed(n)).seedRepresentation.count }; show("1024 checked \(n)") { try MLKEM1024.PrivateKey(integrityCheckedRepresentation: seed(n)).seedRepresentation.count }; show("65 checked \(n)") { try MLDSA65.PrivateKey(integrityCheckedRepresentation: seed(n)).seedRepresentation.count }; show("87 checked \(n)") { try MLDSA87.PrivateKey(integrityCheckedRepresentation: seed(n)).seedRepresentation.count }; show("xwing checked \(n)") { try XWingMLKEM768X25519.PrivateKey(integrityCheckedRepresentation: seed(n)).seedRepresentation.count } }
func others() {
    show("768 other key") { try MLKEM768.PrivateKey(seedRepresentation: seed(64), publicKey: MLKEM768.PrivateKey().publicKey).seedRepresentation.count }
    show("1024 other key") { try MLKEM1024.PrivateKey(seedRepresentation: seed(64), publicKey: MLKEM1024.PrivateKey().publicKey).seedRepresentation.count }
    show("65 other key") { try MLDSA65.PrivateKey(seedRepresentation: seed(32), publicKey: MLDSA65.PrivateKey().publicKey).seedRepresentation.count }
    show("87 other key") { try MLDSA87.PrivateKey(seedRepresentation: seed(32), publicKey: MLDSA87.PrivateKey().publicKey).seedRepresentation.count }
    show("xwing other key") { try XWingMLKEM768X25519.PrivateKey(seedRepresentation: seed(32), publicKey: XWingMLKEM768X25519.PrivateKey().publicKey).seedRepresentation.count }
}
let sizes = [0, 1183, 1184, 1185, 1216, 1568, 1952, 2592]
func publics(_ name: String, _ f: (Data) throws -> Int) { for n in sizes { for v in [255, 0] as [UInt8] { show("\(name) public \(n) \(v)") { try f(Data(repeating: v, count: n)) } } } }
func sends() {
    show("768 for ff") { try MLKEM768.PublicKey(rawRepresentation: Data(repeating: 255, count: 1184)).encapsulate().encapsulated.count }
    show("768 for 0") { try MLKEM768.PublicKey(rawRepresentation: Data(count: 1184)).encapsulate().encapsulated.count }
    show("xwing for 0") { try XWingMLKEM768X25519.PublicKey(rawRepresentation: Data(count: 1216)).encapsulate().encapsulated.count }
    show("65 by 0") { try MLDSA65.PublicKey(rawRepresentation: Data(count: 1952)).isValidSignature(Data(count: 3309), for: seed(3)) }
}
let lengths = [0, 1087, 1088, 1089, 1120, 1121, 1568]
func suites() {
    let k = try! XWingMLKEM768X25519.PrivateKey(seedRepresentation: seed(32), publicKey: nil)
    for (n, s) in [("p256", HPKE.Ciphersuite.P256_SHA256_AES_GCM_256), ("25519", .Curve25519_SHA256_ChachaPoly), ("xwing", .XWingMLKEM768X25519_SHA256_AES_GCM_256)] {
        show("there and back \(n)") { var a = try HPKE.Sender(recipientKey: k.publicKey, ciphersuite: s, info: seed(2)); let t = try a.seal(seed(5)); var b = try HPKE.Recipient(privateKey: k, ciphersuite: s, info: seed(2), encapsulatedKey: a.encapsulatedKey); return [a.encapsulatedKey.count, t.count, try b.open(t).count] }
    }
    show("serialized p256") { try k.publicKey.hpkeRepresentation(kem: .P256_HKDF_SHA256).count }
    show("made p256") { try XWingMLKEM768X25519.PublicKey(k.publicKey.rawRepresentation, kem: .P256_HKDF_SHA256).rawRepresentation.count }
}
let ways: [(String, SecAccessControlCreateFlags)] = [("none", []), ("use", .privateKeyUsage), ("presence", [.privateKeyUsage, .userPresence]), ("any", [.privateKeyUsage, .biometryAny]), ("code", [.privateKeyUsage, .devicePasscode]), ("password", [.privateKeyUsage, .applicationPassword])]
func keys() {
    for token in [true, false] { for (n, f) in ways {
        guard let c = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, f, nil) else { tell(n, "no control"); continue }
        var q: [String: Any] = [kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits as String: 256, kSecPrivateKeyAttrs as String: [kSecAttrIsPermanent as String: false, kSecAttrAccessControl as String: c] as [String: Any]]
        if token { q[kSecAttrTokenID as String] = kSecAttrTokenIDSecureEnclave }
        var e: Unmanaged<CFError>?
        guard let k = SecKeyCreateRandomKey(q as CFDictionary, &e) else { tell("\(token ? "enclave" : "own") \(n)", "error", e!.takeRetainedValue()); continue }
        let a = SecKeyCopyAttributes(k) as? [String: Any] ?? [:]
        tell("\(token ? "enclave" : "own") \(n)", a.keys.sorted(), SecKeyGetBlockSize(k))
        var w: Unmanaged<CFError>?
        let s = SecKeyCreateSignature(k, .ecdsaSignatureMessageX962SHA256, seed(3) as CFData, &w)
        tell("  signs", s != nil, w.map { "\($0.takeRetainedValue())" } ?? "nil")
        var x: Unmanaged<CFError>?
        let d = SecKeyCopyExternalRepresentation(k, &x); tell("  goes out", d.map { "\(($0 as Data).count)" } ?? "nil", x.map { "\($0.takeRetainedValue())" } ?? "nil")
    } }
}
func uses() {
    for (n, f) in ways { guard let c = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, f, nil) else { continue }
        show("768 \(n)") { try SecureEnclave.MLKEM768.PrivateKey(accessControl: c).dataRepresentation.count }
        show("65 \(n)") { try SecureEnclave.MLDSA65.PrivateKey(accessControl: c).signature(for: seed(3)).count }
        show("agreement \(n)") { try SecureEnclave.P256.KeyAgreement.PrivateKey(accessControl: c).sharedSecretFromKeyAgreement(with: P256.KeyAgreement.PrivateKey().publicKey).withUnsafeBytes { $0.count } }
        show("signing \(n)") { try SecureEnclave.P256.Signing.PrivateKey(accessControl: c).signature(for: seed(3)).rawRepresentation.count } }
    let gone = LAContext(); gone.invalidate()
    show("gone") { try SecureEnclave.P256.Signing.PrivateKey(authenticationContext: gone).signature(for: seed(3)).rawRepresentation.count }
}
func asks() {
    part("c95") { checked(95) }; part("c96") { checked(96) }; part("c97") { checked(97) }
    part("others") { others() }
    part("publics") { publics("768") { try MLKEM768.PublicKey(rawRepresentation: $0).rawRepresentation.count } }
    part("publics") { publics("1024") { try MLKEM1024.PublicKey(rawRepresentation: $0).rawRepresentation.count } }
    part("publicsX") { publics("xwing") { try XWingMLKEM768X25519.PublicKey(rawRepresentation: $0).rawRepresentation.count } }
    part("publicsD") { publics("65") { try MLDSA65.PublicKey(rawRepresentation: $0).rawRepresentation.count } }
    part("publicsD") { publics("87") { try MLDSA87.PublicKey(rawRepresentation: $0).rawRepresentation.count } }
    part("sends") { sends() }
    part("texts768") { for n in lengths { show("768 text \(n)") { try MLKEM768.PrivateKey().decapsulate(seed(n)).bitCount } } }
    part("texts1024") { for n in lengths { show("1024 text \(n)") { try MLKEM1024.PrivateKey().decapsulate(seed(n)).bitCount } } }
    part("textsX") { for n in lengths { show("xwing text \(n)") { try XWingMLKEM768X25519.PrivateKey().decapsulate(seed(n)).bitCount } } }
    part("zero") { show("xwing text with a zero point") { try XWingMLKEM768X25519.PrivateKey().decapsulate(Data(count: 1120)).bitCount } }
    part("suites") { suites() }
    part("keys") { keys() }
    part("uses") { uses() }
}
func question() async throws { asks() }
try await question()
