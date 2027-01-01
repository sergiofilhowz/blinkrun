// Published vectors (RFC 4231, 5869, 3394, 7748, 8032, 8439, 6979, 5903, and the ones of GCM's paper), and what is at the edges
import CryptoKit
import Foundation

func h(_ s: String) -> Data { var d = Data(), i = s.startIndex; while i < s.endIndex { let j = s.index(i, offsetBy: 2); d.append(UInt8(s[i..<j], radix: 16)!); i = j }; return d }
func x(_ b: some Sequence<UInt8>) -> String { b.map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined() }
func x(_ k: SymmetricKey) -> String { k.withUnsafeBytes { x($0) } }
func t(_ n: String, _ f: () throws -> Any) { do { print(n, "->", try f()) } catch { print(n, "threw", error) } }
func many(_ b: UInt8, _ n: Int) -> Data { Data(repeating: b, count: n) }

print("-- hashes")
let long = Data((0..<300_000).map { UInt8($0 % 251) })
func hash<H: HashFunction>(_: H.Type) {
    for n in [0, 3, 55, 56, 63, 64, 65, 111, 112, 127, 128, 129, 300_000] { print(H.self, n, x(H.hash(data: long.prefix(n)))) }
    var one = H(), i = 0
    while i < 1000 { let n = min(i % 37 + 1, 1000 - i); one.update(data: long[i..<(i + n)]); i += n }
    let before = one
    one.update(data: Data([1]))
    print(x(before.finalize()) == x(H.hash(data: long.prefix(1000))), x(before.finalize()) == x(one.finalize()))
}
hash(SHA256.self); hash(SHA384.self); hash(SHA512.self); hash(Insecure.SHA1.self); hash(Insecure.MD5.self)

print("-- HMAC")
for (k, d) in [(many(0x0b, 20), Data("Hi There".utf8)), (Data("Jefe".utf8), Data("what do ya want for nothing?".utf8)), (many(0xaa, 20), many(0xdd, 50)), (Data(1...25), many(0xcd, 50)),
               (many(0xaa, 131), Data("Test Using Larger Than Block-Size Key - Hash Key First".utf8)), (many(0xaa, 131), Data("This is a test using a larger than block-size key and a larger than block-size data. The key needs to be hashed before being used by the HMAC algorithm.".utf8))] {
    let key = SymmetricKey(data: k)
    print(HMAC<SHA256>.authenticationCode(for: d, using: key)); print(HMAC<SHA384>.authenticationCode(for: d, using: key)); print(HMAC<SHA512>.authenticationCode(for: d, using: key)); print(HMAC<Insecure.SHA1>.authenticationCode(for: d, using: key))
}
print(HMAC<SHA256>.authenticationCode(for: Data(), using: SymmetricKey(data: many(1, 1))))

print("-- HKDF")
let ikm = SymmetricKey(data: many(0x0b, 22))
print(HKDF<SHA256>.extract(inputKeyMaterial: ikm, salt: Data(0...12)))
print(x(HKDF<SHA256>.deriveKey(inputKeyMaterial: ikm, salt: Data(0...12), info: Data(0xf0...0xf9), outputByteCount: 42)))
print(x(HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: Data(0...0x4f)), salt: Data(0x60...0xaf), info: Data(0xb0...0xff), outputByteCount: 82)))
print(x(HKDF<SHA256>.deriveKey(inputKeyMaterial: ikm, outputByteCount: 42)), x(HKDF<Insecure.SHA1>.deriveKey(inputKeyMaterial: SymmetricKey(data: many(0x0c, 22)), outputByteCount: 42)))
print(x(HKDF<SHA512>.expand(pseudoRandomKey: many(3, 64), info: Data("i".utf8), outputByteCount: 130)))

print("-- AES-GCM")
let p60 = h("d9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39"), a20 = h("feedfacedeadbeeffeedfacedeadbeefabaddad2")
let k128 = h("feffe9928665731c6d6a8f9467308308"), n12 = h("cafebabefacedbaddecaf888")
let n60 = h("9313225df88406e555909c5aff5269aa6a7a9538534f7da1e4c303d2a318a728c3c0c95156809539fcf0e2429a6b525416aedbf5a0de6a57a637b39b")
for k in [k128, k128 + h("feffe9928665731c"), k128 + k128] {
    for n in [n12, n60, many(1, 16)] { t("\(k.count) \(n.count)") { let b = try AES.GCM.seal(p60, using: SymmetricKey(data: k), nonce: .init(data: n), authenticating: a20); return x(b.ciphertext) + " " + x(b.tag) } }
    t("nothing") { x(try AES.GCM.seal(Data(), using: SymmetricKey(data: k), nonce: .init(data: n12)).combined!) }
    t("long") { let key = SymmetricKey(data: k), b = try AES.GCM.seal(long, using: key, nonce: .init(data: n12), authenticating: long.prefix(1000)); return (SHA256.hash(data: b.combined!), try AES.GCM.open(b, using: key, authenticating: long.prefix(1000)) == long) }
}
let sealed = try AES.GCM.seal(p60, using: SymmetricKey(data: k128), nonce: .init(data: n12), authenticating: a20).combined!
for i in [0, 11, 12, 40, 71, 72, 87] { var w = sealed; w[i] ^= 0x80; t("changed \(i)") { try AES.GCM.open(.init(combined: w), using: SymmetricKey(data: k128), authenticating: a20) } }
t("changed also") { try AES.GCM.open(.init(combined: sealed), using: SymmetricKey(data: k128), authenticating: a20.dropLast()) }

print("-- AES key wrap")
for (kek, key) in [(16, 16), (24, 16), (32, 16), (24, 24), (32, 24), (32, 32)] {
    let k = SymmetricKey(data: Data(0..<UInt8(kek))), d = h("00112233445566778899aabbccddeeff000102030405060708090a0b0c0d0e0f").prefix(key)
    t("\(kek) \(key)") { let w = try AES.KeyWrap.wrap(SymmetricKey(data: d), using: k); return (x(w), x(try AES.KeyWrap.unwrap(w, using: k)) == x(d)) }
}

print("-- ChaCha20-Poly1305")
let ck = SymmetricKey(data: Data(0x80...0x9f)), cn = try ChaChaPoly.Nonce(data: h("070000004041424344454647")), ca = h("50515253c0c1c2c3c4c5c6c7")
let sun = Data("Ladies and Gentlemen of the class of '99: If I could offer you only one tip for the future, sunscreen would be it.".utf8)
let cb = try ChaChaPoly.seal(sun, using: ck, nonce: cn, authenticating: ca)
print(x(cb.ciphertext), x(cb.tag), try ChaChaPoly.open(cb, using: ck, authenticating: ca) == sun)
for i in [0, 12, 125, 126, 141] { var w = cb.combined; w[i] ^= 1; t("changed \(i)") { try ChaChaPoly.open(.init(combined: w), using: ck, authenticating: ca) } }
print(SHA256.hash(data: try ChaChaPoly.seal(long, using: ck, nonce: cn).combined))

print("-- X25519")
let al = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: h("77076d0a7318a57d3c16c17251b26645df4c2f92ebc0992ac177fba51db92c2a")), bo = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: h("5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb"))
print(x(al.publicKey.rawRepresentation), x(bo.publicKey.rawRepresentation), try al.sharedSecretFromKeyAgreement(with: bo.publicKey), try bo.sharedSecretFromKeyAgreement(with: al.publicKey))
for (s, u) in [("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", "e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c"), ("4b66e9d4d1b4673c5ad22691957d6af5c11b6421e0ea01d42ca4169e7918ba0d", "e5210f12786811d3f4b7959d0538ae2c31dbe7106fc03c3efc4cd549c715a493"),
               ("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", String(repeating: "00", count: 32)), ("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", "01" + String(repeating: "00", count: 31)),
               ("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", "e0eb7a7c3b41b8ae1656e3faf19fc46ada098deb9c32b1fd866205165f49b800"), ("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", "ecffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f"),
               ("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", "f0ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f"), ("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", String(repeating: "ff", count: 32))] {
    t(String(u.prefix(8))) { try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: h(s)).sharedSecretFromKeyAgreement(with: .init(rawRepresentation: h(u))) }
}

print("-- Ed25519")
for (s, m, g) in [("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60", "", "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"),
                  ("4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb", "72", "92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00"),
                  ("c5aa8df43f9f837bedb7442f31dcb7b166d38535076f094b85ce3a2e0b4458f7", "af82", "6291d657deec24024827e69c3abe01a30ce548a284743a445e3680d7db5ac3ac18ff9b538d16f290ae67f760984dc6594a7c15e9716ed28dc027beceea1ec40a")] {
    let k = try Curve25519.Signing.PrivateKey(rawRepresentation: h(s)), p = k.publicKey, d = h(m), sig = h(g)
    print(x(p.rawRepresentation), p.isValidSignature(sig, for: d), p.isValidSignature(sig, for: d + Data([0])), p.isValidSignature(try k.signature(for: d), for: d))
    // The same number plus the order of the group, which says the same but may not be written so
    let order: [UInt8] = [0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14] + [UInt8](repeating: 0, count: 15) + [0x10]
    var more = sig, carry = 0
    for i in 0..<32 { let n = Int(sig[32 + i]) + Int(order[i]) + carry; more[32 + i] = UInt8(n & 255); carry = n >> 8 }
    print(p.isValidSignature(more, for: d), p.isValidSignature(sig.dropLast(), for: d), p.isValidSignature(many(0, 64), for: d), p.isValidSignature(sig + Data([0]), for: d))
}
for k in ["00", "01", "ee", "ff"] { let p = try Curve25519.Signing.PublicKey(rawRepresentation: h(k) + many(k < "10" ? 0 : 255, 31)); print(k, p.isValidSignature(many(0, 64), for: Data()), p.isValidSignature(h("01") + many(0, 63), for: Data()), p.isValidSignature(many(1, 64), for: Data())) }

print("-- ECDSA")
let w256 = try P256.Signing.PrivateKey(rawRepresentation: h("c9afa9d845ba75166b5c215767b1d6934e50c3db36e89b127b8a622b120f6721")), w384 = try P384.Signing.PrivateKey(rawRepresentation: h("6b9d3dad2e1b8c1c05b19875b6659f4de23c3b667bf297ba9aa47740787137d896d5724e4c70a825f872c9ea60d2edf5"))
let w521 = try P521.Signing.PrivateKey(rawRepresentation: h("00fad06daa62ba3b25d2fb40133da757205de67f5bb0018fee8c86e1b68c7e75caa896eb32f1f47c70855836a6d16fcc1466f6d8fbec67db89ec0c08b0e996b83538"))
print(x(w256.publicKey.rawRepresentation)); print(x(w384.publicKey.rawRepresentation)); print(x(w521.publicKey.rawRepresentation))
let sample = Data("sample".utf8)
let s256 = h("efd48b2aacb6a8fd1140dd9cd45e81d69d2c877b56aaf991c34d0ea84eaf3716f7cb1c942d657c41d436c7a1b6e29f65f3e900dbb9aff4064dc4ab2f843acda8")
print(w256.publicKey.isValidSignature(try .init(rawRepresentation: s256), for: sample), w256.publicKey.isValidSignature(try .init(rawRepresentation: s256), for: Data("Sample".utf8)))
let s384 = h("94edbb92a5ecb8aad4736e56c691916b3f88140666ce9fa73d64c4ea95ad133c81a648152e44acf96e36dd1e80fabe4699ef4aeb15f178cea1fe40db2603138f130e740a19624526203b6351d0a3a94fa329c145786e679e7b82c71a38628ac8")
print(w384.publicKey.isValidSignature(try .init(rawRepresentation: s384), for: sample))
let s521 = h("00c328fafcbd79dd77850370c46325d987cb525569fb63c5d3bc53950e6d4c5f174e25a1ee9017b5d450606add152b534931d7d4e8455cc91f9b15bf05ec36e377fa00617cce7cf5064806c467f678d3b4080d6f1cc50af26ca209417308281b68af282623eaa63e5b5c0723d8b8c37ff0777b1a20f8ccb1dccc43997f1ee0e44da4a67a")
print(w521.publicKey.isValidSignature(try .init(rawRepresentation: s521), for: sample))
let n256 = h("ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551")
func less(_ a: Data, _ b: Data) -> Data { var out = a, borrow = 0; for i in (0..<32).reversed() { let d = Int(a[a.startIndex + i]) - Int(b[b.startIndex + i]) - borrow; borrow = d < 0 ? 1 : 0; out[out.startIndex + i] = UInt8(d & 255) }; return out }
for (n, r, s) in [("0 0", many(0, 32), many(0, 32)), ("r 0", s256.prefix(32), many(0, 32)), ("0 s", many(0, 32), s256.suffix(32)), ("n n", n256, n256), ("r n", s256.prefix(32), n256), ("1 1", many(0, 31) + Data([1]), many(0, 31) + Data([1])),
                  ("the other s", s256.prefix(32), less(n256, s256.suffix(32))), ("ff ff", many(255, 32), many(255, 32))] { print(n, w256.publicKey.isValidSignature(try .init(rawRepresentation: r + s), for: sample)) }
for d in [Data(), sample, long] {
    print(w256.publicKey.isValidSignature(try w256.signature(for: d), for: d), w384.publicKey.isValidSignature(try w384.signature(for: d), for: d), w521.publicKey.isValidSignature(try w521.signature(for: d), for: d))
    let a = SHA512.hash(data: d), b = Insecure.SHA1.hash(data: d)
    print(w256.publicKey.isValidSignature(try w256.signature(for: a), for: a), w384.publicKey.isValidSignature(try w384.signature(for: a), for: a), w521.publicKey.isValidSignature(try w521.signature(for: b), for: b), w256.publicKey.isValidSignature(try w256.signature(for: b), for: b))
}
for i: UInt8 in 1...4 {
    let a = try P256.Signing.PrivateKey(rawRepresentation: many(0, 31) + Data([i])), b = try P384.Signing.PrivateKey(rawRepresentation: many(0, 47) + Data([i])), c = try P521.Signing.PrivateKey(rawRepresentation: many(0, 65) + Data([i]))
    print(i, x(a.publicKey.compressedRepresentation), x(b.publicKey.compressedRepresentation), x(c.publicKey.compressedRepresentation))
}
t("the order less 1") { x(try P256.Signing.PrivateKey(rawRepresentation: less(n256, many(0, 31) + Data([1]))).publicKey.compressedRepresentation) }
t("the order") { try P256.Signing.PrivateKey(rawRepresentation: n256) }

print("-- ECDH")
func agree<K: HPKEDiffieHellmanPrivateKey>(_ a: K, _ b: K) throws -> (SharedSecret, Bool) { (try a.sharedSecretFromKeyAgreement(with: b.publicKey), try a.sharedSecretFromKeyAgreement(with: b.publicKey) == b.sharedSecretFromKeyAgreement(with: a.publicKey)) }
print(try agree(P256.KeyAgreement.PrivateKey(rawRepresentation: h("c88f01f510d9ac3f70a292daa2316de544e9aab8afe84049c62a9c57862d1433")), P256.KeyAgreement.PrivateKey(rawRepresentation: h("c6ef9c5d78ae012a011164acb397ce2088685d8f06bf9be0b283ab46476bee53"))))
print(try agree(P384.KeyAgreement.PrivateKey(rawRepresentation: h("099f3c7034d4a2c699884d73a375a67f7624ef7c6b3c0f160647b67414dce655e35b538041e649ee3faef896783ab194")), P384.KeyAgreement.PrivateKey(rawRepresentation: h("41cb0779b4bdb85d47846725fbec3c9430fab46cc8dc5060855cc9bda0aa2942e0308312916b8ed2960e4bd55a7448fc"))))
print(try agree(P521.KeyAgreement.PrivateKey(rawRepresentation: h("0037ade9319a89f4dabdb3ef411aaccca5123c61acab57b5393dce47608172a095aa85a30fe1c2952c6771d937ba9777f5957b2639bab072462f68c27a57382d4a52")), P521.KeyAgreement.PrivateKey(rawRepresentation: h("0145ba99a847af43793fdd0e872e7cdfa16be30fdc780f97bccc3f078380201e9c677d600b343757a3bdbf2a3163e4c2f869cca7458aa4a4effc311f5cb151685eb9"))))
let ss = try agree(P256.KeyAgreement.PrivateKey(rawRepresentation: many(1, 32)), P256.KeyAgreement.PrivateKey(rawRepresentation: many(2, 32))).0
print(x(ss.x963DerivedSymmetricKey(using: SHA256.self, sharedInfo: Data("info".utf8), outputByteCount: 100)), x(ss.hkdfDerivedSymmetricKey(using: SHA384.self, salt: Data("salt".utf8), sharedInfo: Data("info".utf8), outputByteCount: 100)))

print("-- HPKE")
// RFC 9180, A.1.1: what was sealed for a known key
let rk = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: h("4612c550263fc8ad58375df3f557aac531d26850903e55a9f23f21d8534e8ac8")), info = h("4f6465206f6e2061204772656369616e2055726e")
t("A.1.1") {
    var r = try HPKE.Recipient(privateKey: rk, ciphersuite: .init(kem: .Curve25519_HKDF_SHA256, kdf: .HKDF_SHA256, aead: .AES_GCM_128), info: info, encapsulatedKey: h("37fda3567bdbd628e88668c3c8d7e97d1d1253b6d4ea6d44c150f741f1bf4431"))
    let first = try r.open(h("f938558b5d72f1a23810b4be2ab4f84331acc02fc97babc53a52ae8218a355a96d8770ac83d07bea87e13c512a"), authenticating: h("436f756e742d30"))
    let second = try r.open(h("af2d7e9ac9ae7e270f46ba1f975be53c09f8d875bdc8535458c2494e8a6eab251c03d0c22a56b8ca42c2063b84"), authenticating: h("436f756e742d31"))
    return (String(decoding: first, as: UTF8.self), String(decoding: second, as: UTF8.self), x(try r.exportSecret(context: Data(), outputByteCount: 32)))
}
func hpke<K: HPKEDiffieHellmanPrivateKeyGeneration>(_ k: K, _ c: HPKE.Ciphersuite) throws {
    let own = K(), psk = SymmetricKey(data: many(9, 32)), id = Data("id".utf8)
    for mode in 0..<4 {
        var s: HPKE.Sender, r: HPKE.Recipient
        switch mode {
        case 0: s = try .init(recipientKey: k.publicKey, ciphersuite: c, info: info); r = try .init(privateKey: k, ciphersuite: c, info: info, encapsulatedKey: s.encapsulatedKey)
        case 1: s = try .init(recipientKey: k.publicKey, ciphersuite: c, info: info, presharedKey: psk, presharedKeyIdentifier: id); r = try .init(privateKey: k, ciphersuite: c, info: info, encapsulatedKey: s.encapsulatedKey, presharedKey: psk, presharedKeyIdentifier: id)
        case 2: s = try .init(recipientKey: k.publicKey, ciphersuite: c, info: info, authenticatedBy: own); r = try .init(privateKey: k, ciphersuite: c, info: info, encapsulatedKey: s.encapsulatedKey, authenticatedBy: own.publicKey)
        default: s = try .init(recipientKey: k.publicKey, ciphersuite: c, info: info, authenticatedBy: own, presharedKey: psk, presharedKeyIdentifier: id); r = try .init(privateKey: k, ciphersuite: c, info: info, encapsulatedKey: s.encapsulatedKey, authenticatedBy: own.publicKey, presharedKey: psk, presharedKeyIdentifier: id)
        }
        var all: [String] = []
        for m in ["one", "", "three"] { let b = try s.seal(Data(m.utf8), authenticating: Data("also".utf8)); all.append("\(b.count) " + String(decoding: try r.open(b, authenticating: Data("also".utf8)), as: UTF8.self)) }
        print(mode, s.encapsulatedKey.count, all, x(try s.exportSecret(context: Data([1]), outputByteCount: 20)) == x(try r.exportSecret(context: Data([1]), outputByteCount: 20)))
        t("out of turn") { _ = try s.seal(Data()); return try r.open(s.seal(Data())) }
    }
}
try hpke(rk, .Curve25519_SHA256_ChachaPoly)
try hpke(P256.KeyAgreement.PrivateKey(), .P256_SHA256_AES_GCM_256)
try hpke(P384.KeyAgreement.PrivateKey(), .P384_SHA384_AES_GCM_256)
try hpke(P521.KeyAgreement.PrivateKey(), .P521_SHA512_AES_GCM_256)
t("export only") { var s = try HPKE.Sender(recipientKey: rk.publicKey, ciphersuite: .init(kem: .Curve25519_HKDF_SHA256, kdf: .HKDF_SHA256, aead: .exportOnly), info: info); return try s.seal(Data()) }
t("no name of the key") {
    var s = try HPKE.Sender(recipientKey: rk.publicKey, ciphersuite: .Curve25519_SHA256_ChachaPoly, info: info, presharedKey: SymmetricKey(data: many(9, 32)), presharedKeyIdentifier: Data())
    var r = try HPKE.Recipient(privateKey: rk, ciphersuite: .Curve25519_SHA256_ChachaPoly, info: info, encapsulatedKey: s.encapsulatedKey, presharedKey: SymmetricKey(data: many(9, 32)), presharedKeyIdentifier: Data())
    return try r.open(s.seal(Data([1, 2]))).count
}
