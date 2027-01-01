// Keys, signatures and sealed boxes as text and bytes: what is read, what is refused and with which words
import CryptoKit
import Foundation
func t(_ n: String, _ f: () throws -> Any) { do { print(n, "->", try f()) } catch { print(n, "threw", error, type(of: error)) } }
func h(_ s: String) -> Data { var d = Data(), i = s.startIndex; while i < s.endIndex { let j = s.index(i, offsetBy: 2); d.append(UInt8(s[i..<j], radix: 16)!); i = j }; return d }
extension Data { var x: String { map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined() } }
func b64(_ d: Data, _ n: String, _ w: Int = 64) -> String { let s = d.base64EncodedString(); var o = "-----BEGIN \(n)-----\n", r = Substring(s); while !r.isEmpty { o += r.prefix(w) + "\n"; r = r.dropFirst(w) }; return o + "-----END \(n)-----" }
func all<K>(_ n: String, _ raw: Data, _ make: (Data) throws -> K, _ look: (K) -> [(String, Data?)]) throws { for (k, v) in look(try make(raw)) { print(n, k, v?.x ?? "nil") } }
let p = try P256.Signing.PrivateKey(rawRepresentation: Data(repeating: 3, count: 32))
do {
    let d = SHA256.hash(data: Data("abc".utf8))
    print(d); debugPrint(d); print(SHA384.hash(data: Data())); print(SHA512.hash(data: Data())); print(Insecure.MD5.hash(data: Data())); print(Insecure.SHA1.hash(data: Data()))
    print(d.hashValue == SHA256.hash(data: Data("abc".utf8)).hashValue, d == Data(d), d == SHA256.hash(data: Data()), Array(d).count, SHA256.byteCount, SHA256.blockByteCount, SHA256Digest.byteCount, type(of: d))
    print(Mirror(reflecting: d).children.count, d.makeIterator().underestimatedCount)
    let k = SymmetricKey(data: Data(repeating: 7, count: 16))
    print(k, k.bitCount, k == SymmetricKey(data: Data(repeating: 7, count: 16)), SymmetricKey(size: .bits256).bitCount, SymmetricKeySize.bits192.bitCount, SymmetricKeySize(bitCount: 200).bitCount)
    let m = HMAC<SHA256>.authenticationCode(for: Data("x".utf8), using: k)
    print(m); debugPrint(m); print(m.byteCount, type(of: m), HMAC<SHA256>.isValidAuthenticationCode(Data(m), authenticating: Data("x".utf8), using: k), HMAC<SHA256>.isValidAuthenticationCode(m, authenticating: Data("y".utf8), using: k))
    var h = HMAC<Insecure.MD5>(key: k); h.update(data: Data("x".utf8)); print(h.finalize())
    print(HKDF<SHA256>.deriveKey(inputKeyMaterial: k, outputByteCount: 10).withUnsafeBytes { Data($0).base64EncodedString() })
    print(HKDF<SHA256>.extract(inputKeyMaterial: k, salt: Data([1])))
    t("nonce") { try AES.GCM.Nonce(data: Data(repeating: 1, count: 11)) }
    t("nonce0") { try AES.GCM.Nonce(data: Data()) }
    print(Array(AES.GCM.Nonce()).count, Array(ChaChaPoly.Nonce()).count)
    t("cnonce") { try ChaChaPoly.Nonce(data: Data(repeating: 1, count: 13)) }
    let n = try AES.GCM.Nonce(data: Data(repeating: 1, count: 12)), n16 = try AES.GCM.Nonce(data: Data(repeating: 1, count: 16))
    let b = try AES.GCM.seal(Data("hello".utf8), using: k, nonce: n)
    print(b); print(b.combined!.base64EncodedString(), b.ciphertext.count, b.tag.count, type(of: b.ciphertext), type(of: b.nonce))
    let b16 = try AES.GCM.seal(Data("hello".utf8), using: k, nonce: n16, authenticating: Data("also".utf8))
    print(b16.combined as Any, b16.ciphertext.base64EncodedString(), b16.tag.base64EncodedString())
    t("open16") { String(decoding: try AES.GCM.open(b16, using: k, authenticating: Data("also".utf8)), as: UTF8.self) }
    t("open wrong") { try AES.GCM.open(b16, using: k) }
    t("bad key") { try AES.GCM.seal(Data(), using: SymmetricKey(data: Data(repeating: 1, count: 15))) }
    t("bad key open") { try AES.GCM.open(b, using: SymmetricKey(data: Data(repeating: 1, count: 17))) }
    t("combined short") { try AES.GCM.SealedBox(combined: Data(repeating: 1, count: 27)) }
    t("combined 28") { try AES.GCM.SealedBox(combined: Data(repeating: 1, count: 28)).ciphertext.count }
    t("tag short") { try AES.GCM.SealedBox(nonce: n, ciphertext: Data(), tag: Data(repeating: 1, count: 12)) }
    t("chacha key") { try ChaChaPoly.seal(Data(), using: k) }
    t("chacha combined short") { try ChaChaPoly.SealedBox(combined: Data(repeating: 1, count: 27)) }
    t("chacha open") { try ChaChaPoly.open(ChaChaPoly.SealedBox(combined: Data(repeating: 1, count: 28)), using: SymmetricKey(size: .bits256)) }
    t("chacha key open") { try ChaChaPoly.open(ChaChaPoly.SealedBox(combined: Data(repeating: 1, count: 28)), using: k) }
    t("chacha box") { try ChaChaPoly.SealedBox(nonce: ChaChaPoly.Nonce(data: Data(repeating: 1, count: 12)), ciphertext: Data([1]), tag: Data(repeating: 1, count: 16)) }
    t("wrap") { try AES.KeyWrap.wrap(SymmetricKey(data: Data(repeating: 9, count: 16)), using: k).base64EncodedString() }
    t("wrap odd") { try AES.KeyWrap.wrap(SymmetricKey(data: Data(repeating: 9, count: 17)), using: k) }
    t("wrap small") { try AES.KeyWrap.wrap(SymmetricKey(data: Data(repeating: 9, count: 8)), using: k) }
    t("wrap key") { try AES.KeyWrap.wrap(k, using: SymmetricKey(data: Data(repeating: 9, count: 8))) }
    t("unwrap") { try AES.KeyWrap.unwrap(Data(repeating: 1, count: 24), using: k) }
    t("unwrap odd") { try AES.KeyWrap.unwrap(Data(repeating: 1, count: 23), using: k) }
    t("unwrap small") { try AES.KeyWrap.unwrap(Data(repeating: 1, count: 8), using: k) }
    // Curves
    let s25 = try Curve25519.Signing.PrivateKey(rawRepresentation: Data(repeating: 3, count: 32))
    t("25519 short") { try Curve25519.Signing.PrivateKey(rawRepresentation: Data(repeating: 3, count: 31)) }
    t("25519 pub short") { try Curve25519.Signing.PublicKey(rawRepresentation: Data(repeating: 3, count: 31)) }
    t("x25519 short") { try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: Data(repeating: 3, count: 33)) }
    t("x25519 pub short") { try Curve25519.KeyAgreement.PublicKey(rawRepresentation: Data(repeating: 3, count: 33)) }
    let a25 = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: Data(repeating: 3, count: 32)), o25 = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: Data(repeating: 4, count: 32))
    t("x25519 zero") { try a25.sharedSecretFromKeyAgreement(with: Curve25519.KeyAgreement.PublicKey(rawRepresentation: Data(repeating: 0, count: 32))) }
    let ss = try a25.sharedSecretFromKeyAgreement(with: o25.publicKey)
    print(ss, ss.withUnsafeBytes { $0.count }, ss == (try o25.sharedSecretFromKeyAgreement(with: a25.publicKey)), ss == ss.withUnsafeBytes { Data($0) })
    print(ss.x963DerivedSymmetricKey(using: SHA256.self, sharedInfo: Data("i".utf8), outputByteCount: 40).withUnsafeBytes { Data($0).base64EncodedString() })
    print(ss.hkdfDerivedSymmetricKey(using: SHA256.self, salt: Data("s".utf8), sharedInfo: Data("i".utf8), outputByteCount: 40).withUnsafeBytes { Data($0).base64EncodedString() })
    print(p.rawRepresentation.count, p.x963Representation.count, p.publicKey.compactRepresentation?.count as Any, p.publicKey.compressedRepresentation.base64EncodedString())
    print(p.derRepresentation.base64EncodedString()); print(p.pemRepresentation); print(p.publicKey.derRepresentation.base64EncodedString()); print(p.publicKey.pemRepresentation)
    t("p256 short") { try P256.Signing.PrivateKey(rawRepresentation: Data(repeating: 3, count: 31)) }
    t("p256 zero") { try P256.Signing.PrivateKey(rawRepresentation: Data(repeating: 0, count: 32)) }
    t("p256 big") { try P256.Signing.PrivateKey(rawRepresentation: Data(repeating: 255, count: 32)) }
    t("p256 pub short") { try P256.Signing.PublicKey(rawRepresentation: Data(repeating: 3, count: 63)) }
    t("p256 x963 off") { try P256.Signing.PublicKey(x963Representation: Data(repeating: 3, count: 65)) }
    t("p256 x963 short") { try P256.Signing.PublicKey(x963Representation: Data(repeating: 4, count: 64)) }
    t("p256 compact short") { try P256.Signing.PublicKey(compactRepresentation: Data(repeating: 5, count: 31)) }
    t("p256 compressed") { try P256.Signing.PublicKey(compressedRepresentation: Data([5]) + Data(repeating: 5, count: 32)) }
    t("p256 der") { try P256.Signing.PublicKey(derRepresentation: Data([1, 2, 3])) }
    t("p256 der priv") { try P256.Signing.PrivateKey(derRepresentation: Data([0x30, 3, 2, 1, 1])) }
    t("p256 der empty") { try P256.Signing.PrivateKey(derRepresentation: Data()) }
    t("p256 other der") { try P256.Signing.PublicKey(derRepresentation: P384.Signing.PrivateKey().publicKey.derRepresentation) }
    t("p256 pem") { try P256.Signing.PublicKey(pemRepresentation: "hello") }
    t("p256 pem kind") { try P256.Signing.PublicKey(pemRepresentation: p.pemRepresentation) }
    t("p256 pem wrong") { try P256.Signing.PrivateKey(pemRepresentation: p.publicKey.pemRepresentation) }
    t("sig short") { try P256.Signing.ECDSASignature(rawRepresentation: Data(repeating: 1, count: 63)) }
    t("sig der bad") { try P256.Signing.ECDSASignature(derRepresentation: Data([1])) }
    let sig = try P256.Signing.ECDSASignature(rawRepresentation: Data(repeating: 1, count: 64))
    print(sig, sig.derRepresentation.base64EncodedString(), p.publicKey.isValidSignature(sig, for: Data()))
    let zero = try P256.Signing.ECDSASignature(rawRepresentation: Data(repeating: 0, count: 64))
    print(zero.derRepresentation.base64EncodedString(), p.publicKey.isValidSignature(zero, for: Data()))
    print(P256.Signing.PrivateKey().publicKey.compactRepresentation != nil, (0..<20).filter { _ in P256.Signing.PrivateKey(compactRepresentable: false).publicKey.compactRepresentation != nil }.count < 20)
    print(SecureEnclave.isAvailable)
    print(CryptoKitError.incorrectKeySize, CryptoKitError.authenticationFailure.localizedDescription, (CryptoKitError.authenticationFailure as NSError).domain, (CryptoKitError.authenticationFailure as NSError).code, (CryptoKitError.incorrectKeySize as NSError).code, (CryptoKitError.incorrectParameterSize as NSError).code)
    print((CryptoKitError.underlyingCoreCryptoError(error: 3) as NSError).code, (CryptoKitError.wrapFailure as NSError).code, (CryptoKitError.unwrapFailure as NSError).code, (CryptoKitError.invalidParameter as NSError).code)
}
do {
    let e = Curve25519.Signing.PrivateKey()
    print("ed same twice", try e.signature(for: Data([1])) == e.signature(for: Data([1])))
    print("ec same twice", try p.signature(for: Data([1])).rawRepresentation == p.signature(for: Data([1])).rawRepresentation)
    let d = p.derRepresentation, pub = p.publicKey.derRepresentation
    let sec1 = Data(d[d.startIndex + 29 - 3 ..< d.endIndex])
    print(sec1.x.prefix(20))
    t("sec1 der") { try P256.Signing.PrivateKey(derRepresentation: Data(d[(d.startIndex + 29 - 2)...])).rawRepresentation.x }
    for k in 24..<32 { t("from \(k)") { try P256.Signing.PrivateKey(derRepresentation: Data(d[(d.startIndex + k)...])).rawRepresentation.x.prefix(8) } }
    t("der more") { try P256.Signing.PrivateKey(derRepresentation: d + Data([0])).rawRepresentation.count }
    t("der cut") { try P256.Signing.PrivateKey(derRepresentation: d.dropLast()).rawRepresentation.count }
    t("der 384 in 256") { try P256.Signing.PrivateKey(derRepresentation: P384.Signing.PrivateKey().derRepresentation).rawRepresentation.count }
    t("pub der more") { try P256.Signing.PublicKey(derRepresentation: pub + Data([0])) }
    t("pub der cut") { try P256.Signing.PublicKey(derRepresentation: pub.dropLast()) }
    t("priv as pub") { try P256.Signing.PublicKey(derRepresentation: d) }
    t("pub as priv") { try P256.Signing.PrivateKey(derRepresentation: pub) }
    t("pem wide") { try P256.Signing.PrivateKey(pemRepresentation: b64(d, "PRIVATE KEY", 48)).rawRepresentation.count }
    t("pem one line") { try P256.Signing.PrivateKey(pemRepresentation: b64(d, "PRIVATE KEY", 400)).rawRepresentation.count }
    t("pem crlf") { try P256.Signing.PrivateKey(pemRepresentation: p.pemRepresentation.replacingOccurrences(of: "\n", with: "\r\n")).rawRepresentation.count }
    t("pem end") { try P256.Signing.PrivateKey(pemRepresentation: p.pemRepresentation + "\n").rawRepresentation.count }
    t("pem end2") { try P256.Signing.PrivateKey(pemRepresentation: p.pemRepresentation + "\n\n").rawRepresentation.count }
    t("pem before") { try P256.Signing.PrivateKey(pemRepresentation: "hello\n" + p.pemRepresentation).rawRepresentation.count }
    t("pem empty line") { try P256.Signing.PrivateKey(pemRepresentation: "\n" + p.pemRepresentation).rawRepresentation.count }
    t("pem space") { try P256.Signing.PrivateKey(pemRepresentation: "  " + p.pemRepresentation).rawRepresentation.count }
    t("pem EC") { try P256.Signing.PrivateKey(pemRepresentation: b64(Data(d[(d.startIndex + 27)...]), "EC PRIVATE KEY")).rawRepresentation.count }
    t("pem two") { try P256.Signing.PrivateKey(pemRepresentation: p.pemRepresentation + "\n" + p.pemRepresentation).rawRepresentation.count }
    t("pem mixed") { try P256.Signing.PrivateKey(pemRepresentation: p.pemRepresentation.replacingOccurrences(of: "END PRIVATE", with: "END PUBLIC")).rawRepresentation.count }
    t("pem cert") { try P256.Signing.PublicKey(pemRepresentation: b64(pub, "CERTIFICATE")) }
    t("pem bad letters") { try P256.Signing.PublicKey(pemRepresentation: "-----BEGIN PUBLIC KEY-----\n!!!!\n-----END PUBLIC KEY-----") }
    t("sig big") { try P256.Signing.ECDSASignature(derRepresentation: h("3026022101") + Data(repeating: 1, count: 32) + h("020101")) }
    t("sig neg") { try P256.Signing.ECDSASignature(derRepresentation: h("30060201ff020101")) }
    t("sig long") { try P256.Signing.ECDSASignature(derRepresentation: h("300702020001020101")) }
    t("sig three") { try P256.Signing.ECDSASignature(derRepresentation: h("3009020101020101020101")) }
    t("sig one") { try P256.Signing.ECDSASignature(derRepresentation: h("3003020101")) }
    t("sig after") { try P256.Signing.ECDSASignature(derRepresentation: h("300602010102010100")) }
    t("sig long length") { try P256.Signing.ECDSASignature(derRepresentation: h("308106020101020101")) }
    t("sig small") { try P256.Signing.ECDSASignature(derRepresentation: h("3006020101020102")).rawRepresentation.x }
    t("sig kind") { try P256.Signing.ECDSASignature(derRepresentation: h("3106020101020102")) }
    t("x963 priv") { try P256.Signing.PrivateKey(x963Representation: p.x963Representation).rawRepresentation.x }
    t("x963 priv off") { var x = p.x963Representation; x[10] ^= 1; return try P256.Signing.PrivateKey(x963Representation: x) }
    t("x963 priv short") { try P256.Signing.PrivateKey(x963Representation: Data(repeating: 4, count: 96)) }
    t("x963 priv kind") { var x = p.x963Representation; x[0] = 2; return try P256.Signing.PrivateKey(x963Representation: x) }
    let off = try P256.KeyAgreement.PublicKey(rawRepresentation: Data(repeating: 3, count: 64))
    t("agree off") { try P256.KeyAgreement.PrivateKey().sharedSecretFromKeyAgreement(with: off) }
    t("x963 off") { off.x963Representation.count }
    t("compressed off") { off.compressedRepresentation.x }
    t("compact off") { off.compactRepresentation as Any }
    print("verify off", try P256.Signing.PublicKey(rawRepresentation: Data(repeating: 3, count: 64)).isValidSignature(p.signature(for: Data([1])), for: Data([1])))
    t("compressed kind") { try P256.Signing.PublicKey(compressedRepresentation: Data([4]) + Data(repeating: 5, count: 32)) }
    t("compressed short") { try P256.Signing.PublicKey(compressedRepresentation: Data([2])) }
    t("compressed no point") { try P256.Signing.PublicKey(compressedRepresentation: Data([2]) + Data(repeating: 1, count: 32)) }
    t("compact no point") { try P256.Signing.PublicKey(compactRepresentation: Data(repeating: 1, count: 32)) }
    for i: UInt8 in 1...8 { t("compact \(i)") { let k = try P256.Signing.PrivateKey(rawRepresentation: Data(repeating: i, count: 32)).publicKey; return (k.compactRepresentation?.x.prefix(8) as Any, k.compressedRepresentation.x.prefix(8)) } }
    try all("384", Data(repeating: 5, count: 48), { try P384.Signing.PrivateKey(rawRepresentation: $0) }) { [("raw", $0.rawRepresentation), ("x963", $0.x963Representation), ("der", $0.derRepresentation), ("pub", $0.publicKey.rawRepresentation), ("pubder", $0.publicKey.derRepresentation), ("compressed", $0.publicKey.compressedRepresentation), ("compact", $0.publicKey.compactRepresentation)] }
    try all("521", Data([0, 77]) + Data(repeating: 5, count: 64), { try P521.Signing.PrivateKey(rawRepresentation: $0) }) { [("raw", $0.rawRepresentation), ("x963", $0.x963Representation), ("der", $0.derRepresentation), ("pub", $0.publicKey.rawRepresentation), ("pubder", $0.publicKey.derRepresentation), ("compressed", $0.publicKey.compressedRepresentation), ("compact", $0.publicKey.compactRepresentation)] }
    t("521 raw big") { try P521.Signing.PrivateKey(rawRepresentation: Data([2]) + Data(repeating: 5, count: 65)) }
    let a5 = try P521.KeyAgreement.PrivateKey(rawRepresentation: Data([0, 77]) + Data(repeating: 5, count: 64)), b5 = try P521.KeyAgreement.PrivateKey(rawRepresentation: Data([1, 7]) + Data(repeating: 6, count: 64))
    print(try a5.sharedSecretFromKeyAgreement(with: b5.publicKey))
    let a3 = try P384.KeyAgreement.PrivateKey(rawRepresentation: Data(repeating: 5, count: 48)), b3 = try P384.KeyAgreement.PrivateKey(rawRepresentation: Data(repeating: 6, count: 48))
    print(try a3.sharedSecretFromKeyAgreement(with: b3.publicKey))
    let s5 = try P521.Signing.PrivateKey(), m = Data("m".utf8), g = try s5.signature(for: m)
    print(s5.publicKey.isValidSignature(g, for: m), s5.publicKey.isValidSignature(g, for: Data()), g.rawRepresentation.count, s5.publicKey.isValidSignature(g, for: SHA512.hash(data: m)), s5.publicKey.isValidSignature(try s5.signature(for: SHA256.hash(data: m)), for: SHA256.hash(data: m)), p.publicKey.isValidSignature(try p.signature(for: SHA512.hash(data: m)), for: SHA512.hash(data: m)))
}
do {
    var x = p.x963Representation; x[x.endIndex - 1] ^= 1
    let o = try P256.Signing.PrivateKey(x963Representation: x)
    print(o.publicKey.rawRepresentation == p.publicKey.rawRepresentation, o.rawRepresentation == p.rawRepresentation, o.x963Representation == x)
    t("zero secret") { var x = p.x963Representation; for i in 65..<97 { x[i] = 0 }; return try P256.Signing.PrivateKey(x963Representation: x).rawRepresentation.count }
    t("big secret") { var x = p.x963Representation; for i in 65..<97 { x[i] = 255 }; return try P256.Signing.PrivateKey(x963Representation: x).rawRepresentation.count }
    t("long") { try P256.Signing.PrivateKey(x963Representation: p.x963Representation + Data([1])) }
    t("empty") { try P256.Signing.PrivateKey(x963Representation: Data()) }
    t("raw 33") { try P256.Signing.PrivateKey(rawRepresentation: Data(repeating: 3, count: 33)) }
    t("raw 0") { try P256.Signing.PrivateKey(rawRepresentation: Data()) }
    t("der other pub") { var d = p.derRepresentation; d[d.endIndex - 1] ^= 1; return try P256.Signing.PrivateKey(derRepresentation: d).publicKey.rawRepresentation == p.publicKey.rawRepresentation }
    t("der short secret") { try P256.Signing.PrivateKey(derRepresentation: Data([0x30, 7, 2, 1, 1, 4, 2, 1, 1])) }
    t("der version 2") { try P256.Signing.PrivateKey(derRepresentation: Data([0x30, 7, 2, 1, 2, 4, 2, 1, 1])) }
    t("der sec1 only") { try P256.Signing.PrivateKey(derRepresentation: Data([0x30, 37, 2, 1, 1, 4, 32] + [UInt8](repeating: 3, count: 32))).rawRepresentation.count }
    t("compressed prefix 1") { try P256.Signing.PublicKey(compressedRepresentation: Data([1]) + Data(repeating: 5, count: 32)) }
    t("compact big") { try P256.Signing.PublicKey(compactRepresentation: Data(repeating: 255, count: 32)) }
    t("open wrong size key") { try AES.GCM.open(AES.GCM.SealedBox(combined: Data(repeating: 0, count: 30)), using: SymmetricKey(size: .init(bitCount: 64))) }
    print(P256.Signing.ECDSASignature.self, type(of: p.publicKey), try p.signature(for: Data()).withUnsafeBytes { $0.count })
}
