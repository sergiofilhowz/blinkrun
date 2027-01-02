// Security's keys: RSA and the curves P-256, P-384 and P-521, with what is written around a number before it is signed or sealed
// (PKCS #1 in RFC 8017, X9.62, X9.63, ECIES). What the functions say when they refuse is what an iPhone simulator says. They are
// here, as an app that imports only Foundation has them too; those that need the keychain are in Security.

import Native

public let kSecAttrKeyType = "type" as CFString, kSecAttrKeyTypeRSA = "42" as CFString, kSecAttrKeyTypeEC = "73" as CFString, kSecAttrKeyTypeECSECPrimeRandom = "73" as CFString
public let kSecAttrKeyClass = "kcls" as CFString, kSecAttrKeyClassPublic = "0" as CFString, kSecAttrKeyClassPrivate = "1" as CFString, kSecAttrKeyClassSymmetric = "2" as CFString
public let kSecAttrKeySizeInBits = "bsiz" as CFString, kSecAttrEffectiveKeySize = "esiz" as CFString, kSecAttrApplicationLabel = "klbl" as CFString
public let errSecSuccess: OSStatus = 0, errSecParam: OSStatus = -50, errSecVerifyFailed: OSStatus = -67808
public typealias SecKeyError = UnsafeMutablePointer<Unmanaged<CFError>?>

public struct SecKeyAlgorithm: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: CFString
    public init(rawValue: CFString) { self.rawValue = rawValue }
    fileprivate init(_ s: String) { rawValue = ("algid:" + s) as CFString }
    public static let rsaSignatureRaw = Self("sign:RSA:raw"), rsaSignatureDigestPKCS1v15Raw = Self("sign:RSA:digest-PKCS1v15")
    public static let rsaSignatureDigestPKCS1v15SHA1 = Self("sign:RSA:digest-PKCS1v15:SHA1"), rsaSignatureDigestPKCS1v15SHA224 = Self("sign:RSA:digest-PKCS1v15:SHA224"), rsaSignatureDigestPKCS1v15SHA256 = Self("sign:RSA:digest-PKCS1v15:SHA256")
    public static let rsaSignatureDigestPKCS1v15SHA384 = Self("sign:RSA:digest-PKCS1v15:SHA384"), rsaSignatureDigestPKCS1v15SHA512 = Self("sign:RSA:digest-PKCS1v15:SHA512")
    public static let rsaSignatureMessagePKCS1v15SHA1 = Self("sign:RSA:message-PKCS1v15:SHA1"), rsaSignatureMessagePKCS1v15SHA224 = Self("sign:RSA:message-PKCS1v15:SHA224"), rsaSignatureMessagePKCS1v15SHA256 = Self("sign:RSA:message-PKCS1v15:SHA256")
    public static let rsaSignatureMessagePKCS1v15SHA384 = Self("sign:RSA:message-PKCS1v15:SHA384"), rsaSignatureMessagePKCS1v15SHA512 = Self("sign:RSA:message-PKCS1v15:SHA512")
    public static let rsaSignatureDigestPSSSHA1 = Self("sign:RSA:digest-PSS:SHA1:SHA1:20"), rsaSignatureDigestPSSSHA224 = Self("sign:RSA:digest-PSS:SHA224:SHA224:24"), rsaSignatureDigestPSSSHA256 = Self("sign:RSA:digest-PSS:SHA256:SHA256:32")
    public static let rsaSignatureDigestPSSSHA384 = Self("sign:RSA:digest-PSS:SHA384:SHA384:48"), rsaSignatureDigestPSSSHA512 = Self("sign:RSA:digest-PSS:SHA512:SHA512:64")
    public static let rsaSignatureMessagePSSSHA1 = Self("sign:RSA:message-PSS:SHA1:SHA1:20"), rsaSignatureMessagePSSSHA224 = Self("sign:RSA:message-PSS:SHA224:SHA224:24"), rsaSignatureMessagePSSSHA256 = Self("sign:RSA:message-PSS:SHA256:SHA256:32")
    public static let rsaSignatureMessagePSSSHA384 = Self("sign:RSA:message-PSS:SHA384:SHA384:48"), rsaSignatureMessagePSSSHA512 = Self("sign:RSA:message-PSS:SHA512:SHA512:64")
    public static let ecdsaSignatureRFC4754 = Self("sign:ECDSA:RFC4754"), ecdsaSignatureDigestX962 = Self("sign:ECDSA:digest-X962")
    // The same signature as r and s one after the other. UNMEASURED: the text of their names.
    public static let ecdsaSignatureDigestRFC4754 = Self("sign:ECDSA:digest-RFC4754")
    public static let ecdsaSignatureDigestRFC4754SHA1 = Self("sign:ECDSA:digest-RFC4754:SHA1"), ecdsaSignatureDigestRFC4754SHA224 = Self("sign:ECDSA:digest-RFC4754:SHA224"), ecdsaSignatureDigestRFC4754SHA256 = Self("sign:ECDSA:digest-RFC4754:SHA256")
    public static let ecdsaSignatureDigestRFC4754SHA384 = Self("sign:ECDSA:digest-RFC4754:SHA384"), ecdsaSignatureDigestRFC4754SHA512 = Self("sign:ECDSA:digest-RFC4754:SHA512")
    public static let ecdsaSignatureMessageRFC4754SHA1 = Self("sign:ECDSA:message-RFC4754:SHA1"), ecdsaSignatureMessageRFC4754SHA224 = Self("sign:ECDSA:message-RFC4754:SHA224"), ecdsaSignatureMessageRFC4754SHA256 = Self("sign:ECDSA:message-RFC4754:SHA256")
    public static let ecdsaSignatureMessageRFC4754SHA384 = Self("sign:ECDSA:message-RFC4754:SHA384"), ecdsaSignatureMessageRFC4754SHA512 = Self("sign:ECDSA:message-RFC4754:SHA512")
    public static let ecdsaSignatureDigestX962SHA1 = Self("sign:ECDSA:digest-X962:SHA1"), ecdsaSignatureDigestX962SHA224 = Self("sign:ECDSA:digest-X962:SHA224"), ecdsaSignatureDigestX962SHA256 = Self("sign:ECDSA:digest-X962:SHA256")
    public static let ecdsaSignatureDigestX962SHA384 = Self("sign:ECDSA:digest-X962:SHA384"), ecdsaSignatureDigestX962SHA512 = Self("sign:ECDSA:digest-X962:SHA512")
    public static let ecdsaSignatureMessageX962SHA1 = Self("sign:ECDSA:message-X962:SHA1"), ecdsaSignatureMessageX962SHA224 = Self("sign:ECDSA:message-X962:SHA224"), ecdsaSignatureMessageX962SHA256 = Self("sign:ECDSA:message-X962:SHA256")
    public static let ecdsaSignatureMessageX962SHA384 = Self("sign:ECDSA:message-X962:SHA384"), ecdsaSignatureMessageX962SHA512 = Self("sign:ECDSA:message-X962:SHA512")
    public static let rsaEncryptionRaw = Self("encrypt:RSA:raw"), rsaEncryptionPKCS1 = Self("encrypt:RSA:PKCS1")
    public static let rsaEncryptionOAEPSHA1 = Self("encrypt:RSA:OAEP:SHA1"), rsaEncryptionOAEPSHA224 = Self("encrypt:RSA:OAEP:SHA224"), rsaEncryptionOAEPSHA256 = Self("encrypt:RSA:OAEP:SHA256"), rsaEncryptionOAEPSHA384 = Self("encrypt:RSA:OAEP:SHA384"), rsaEncryptionOAEPSHA512 = Self("encrypt:RSA:OAEP:SHA512")
    public static let rsaEncryptionOAEPSHA1AESGCM = Self("encrypt:RSA:OAEP:SHA1:AESGCM"), rsaEncryptionOAEPSHA224AESGCM = Self("encrypt:RSA:OAEP:SHA224:AESGCM"), rsaEncryptionOAEPSHA256AESGCM = Self("encrypt:RSA:OAEP:SHA256:AESGCM")
    public static let rsaEncryptionOAEPSHA384AESGCM = Self("encrypt:RSA:OAEP:SHA384:AESGCM"), rsaEncryptionOAEPSHA512AESGCM = Self("encrypt:RSA:OAEP:SHA512:AESGCM")
    public static let eciesEncryptionStandardX963SHA1AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA1:AESGCM"), eciesEncryptionStandardX963SHA224AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA224:AESGCM"), eciesEncryptionStandardX963SHA256AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA256:AESGCM")
    public static let eciesEncryptionStandardX963SHA384AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA384:AESGCM"), eciesEncryptionStandardX963SHA512AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA512:AESGCM")
    public static let eciesEncryptionCofactorX963SHA1AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA1:AESGCM"), eciesEncryptionCofactorX963SHA224AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA224:AESGCM"), eciesEncryptionCofactorX963SHA256AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA256:AESGCM")
    public static let eciesEncryptionCofactorX963SHA384AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA384:AESGCM"), eciesEncryptionCofactorX963SHA512AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA512:AESGCM")
    public static let eciesEncryptionStandardVariableIVX963SHA224AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA224:AESGCM-KDFIV"), eciesEncryptionStandardVariableIVX963SHA256AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA256:AESGCM-KDFIV")
    public static let eciesEncryptionStandardVariableIVX963SHA384AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA384:AESGCM-KDFIV"), eciesEncryptionStandardVariableIVX963SHA512AESGCM = Self("encrypt:ECIES:ECDH:KDFX963:SHA512:AESGCM-KDFIV")
    public static let eciesEncryptionCofactorVariableIVX963SHA224AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA224:AESGCM-KDFIV"), eciesEncryptionCofactorVariableIVX963SHA256AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA256:AESGCM-KDFIV")
    public static let eciesEncryptionCofactorVariableIVX963SHA384AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA384:AESGCM-KDFIV"), eciesEncryptionCofactorVariableIVX963SHA512AESGCM = Self("encrypt:ECIES:ECDHC:KDFX963:SHA512:AESGCM-KDFIV")
    public static let ecdhKeyExchangeStandard = Self("keyexchange:ECDH"), ecdhKeyExchangeCofactor = Self("keyexchange:ECDHC")
    public static let ecdhKeyExchangeStandardX963SHA1 = Self("keyexchange:ECDH:KDFX963:SHA1"), ecdhKeyExchangeStandardX963SHA224 = Self("keyexchange:ECDH:KDFX963:SHA224"), ecdhKeyExchangeStandardX963SHA256 = Self("keyexchange:ECDH:KDFX963:SHA256")
    public static let ecdhKeyExchangeStandardX963SHA384 = Self("keyexchange:ECDH:KDFX963:SHA384"), ecdhKeyExchangeStandardX963SHA512 = Self("keyexchange:ECDH:KDFX963:SHA512")
    public static let ecdhKeyExchangeCofactorX963SHA1 = Self("keyexchange:ECDHC:KDFX963:SHA1"), ecdhKeyExchangeCofactorX963SHA224 = Self("keyexchange:ECDHC:KDFX963:SHA224"), ecdhKeyExchangeCofactorX963SHA256 = Self("keyexchange:ECDHC:KDFX963:SHA256")
    public static let ecdhKeyExchangeCofactorX963SHA384 = Self("keyexchange:ECDHC:KDFX963:SHA384"), ecdhKeyExchangeCofactorX963SHA512 = Self("keyexchange:ECDHC:KDFX963:SHA512")
}
public enum SecKeyOperationType: CFIndex, Sendable { case sign, verify, encrypt, decrypt, keyExchange }
public struct SecKeyKeyExchangeParameter: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: CFString
    public init(rawValue: CFString) { self.rawValue = rawValue }
    public static let requestedSize = Self(rawValue: "requestedSize" as CFString), sharedInfo = Self(rawValue: "sharedInfo" as CFString)
}

/// The hashes by their places in the runtime
enum Hashed: Int {
    case md5, sha1, sha224, sha256, sha384, sha512
    init?(_ name: String) { switch name { case "SHA1": self = .sha1; case "SHA224": self = .sha224; case "SHA256": self = .sha256; case "SHA384": self = .sha384; case "SHA512": self = .sha512; default: return nil } }
    var size: Int { [16, 20, 28, 32, 48, 64][rawValue] }
    func of(_ b: [UInt8]) -> [UInt8] { _digest(rawValue, b) }
    /// What PKCS #1 puts before a hash to say which it is
    var name: [UInt8] {
        let n: [UInt8] = switch self {
        case .md5: [0x2A, 0x86, 0x48, 0x86, 0xF7, 0x0D, 2, 5]
        case .sha1: [0x2B, 0x0E, 3, 2, 0x1A]
        case .sha224: [0x60, 0x86, 0x48, 1, 0x65, 3, 4, 2, 4]
        case .sha256: [0x60, 0x86, 0x48, 1, 0x65, 3, 4, 2, 1]
        case .sha384: [0x60, 0x86, 0x48, 1, 0x65, 3, 4, 2, 2]
        case .sha512: [0x60, 0x86, 0x48, 1, 0x65, 3, 4, 2, 3]
        }
        return _DER.sequence(_DER.value(6, n), [5, 0])
    }
    func mask(_ seed: [UInt8], _ n: Int) -> [UInt8] {
        var out: [UInt8] = [], i = 0
        while out.count < n { out += of(seed + [UInt8(i >> 24 & 255), UInt8(i >> 16 & 255), UInt8(i >> 8 & 255), UInt8(i & 255)]); i += 1 }
        return Array(out.prefix(n))
    }
}
private func mixed(_ a: [UInt8], _ b: [UInt8]) -> [UInt8] { var out = a; for i in a.indices { out[i] ^= b[i] }; return out }

extension _RSANumbers {
    /// RFC 8017, 9.2
    func padded(_ info: [UInt8]) -> [UInt8]? {
        guard info.count + 11 <= size else { return nil }
        var all = [UInt8](repeating: 255, count: size - info.count)
        (all[0], all[1], all[all.count - 1]) = (0, 1, 0)
        return all + info
    }
    func isSigned(_ signature: [UInt8], _ info: [UInt8]) -> Bool { signature.count == size && open(signature).map { $0 == padded(info) } ?? false }
    /// PSS: 9.1, where the salt is as long as the hash
    func salted(_ digest: [UInt8], _ h: Hashed) -> [UInt8]? {
        let bits = self.bits - 1, n = (bits + 7) / 8, salt = _chance(h.size)
        guard n >= 2 * h.size + 2 else { return nil }
        let hash = h.of([UInt8](repeating: 0, count: 8) + digest + salt)
        var db = mixed([UInt8](repeating: 0, count: n - 2 * h.size - 2) + [1] + salt, h.mask(hash, n - h.size - 1))
        db[0] &= 255 >> UInt8(8 * n - bits)
        return [UInt8](repeating: 0, count: size - n) + db + hash + [0xBC]
    }
    func isSalted(_ signature: [UInt8], _ digest: [UInt8], _ h: Hashed) -> Bool {
        let bits = self.bits - 1, n = (bits + 7) / 8
        guard digest.count == h.size, signature.count == size, n >= 2 * h.size + 2, let whole = open(signature), whole.last == 0xBC else { return false }
        let m = Array(whole.suffix(n)), hash = Array(m[(n - h.size - 1)..<(n - 1)])
        if m[0] & ~(255 >> UInt8(8 * n - bits)) != 0 || whole.prefix(size - n).contains(where: { $0 != 0 }) { return false }
        var db = mixed(Array(m[..<(n - h.size - 1)]), h.mask(hash, n - h.size - 1))
        db[0] &= 255 >> UInt8(8 * n - bits)
        let salt = Array(db.suffix(h.size))
        guard db.dropLast(h.size + 1).allSatisfy({ $0 == 0 }), db[db.count - h.size - 1] == 1 else { return false }
        return h.of([UInt8](repeating: 0, count: 8) + digest + salt) == hash
    }
    /// OAEP: 7.1
    func sealed(_ text: [UInt8], _ h: Hashed) -> [UInt8]? {
        guard text.count + 2 * h.size + 2 <= size else { return nil }
        let seed = _chance(h.size), db = h.of([]) + [UInt8](repeating: 0, count: size - text.count - 2 * h.size - 2) + [1] + text
        let hidden = mixed(db, h.mask(seed, db.count))
        return open([0] + mixed(seed, h.mask(hidden, h.size)) + hidden)
    }
    func unsealed(_ b: [UInt8], _ h: Hashed) -> [UInt8]? {
        guard size >= 2 * h.size + 2, let m = close(b) else { return nil }
        let hidden = Array(m[(h.size + 1)...]), seed = mixed(Array(m[1...h.size]), h.mask(hidden, h.size)), db = mixed(hidden, h.mask(seed, hidden.count)), empty = h.of([])
        // All of it is looked at, wherever it is wrong: what is told apart can be asked for.
        var bad = m[0], end = 0, found: UInt8 = 0
        for i in 0..<h.size { bad |= db[i] ^ empty[i] }
        for i in h.size..<db.count {
            let one: UInt8 = db[i] == 1 ? 1 : 0, zero: UInt8 = db[i] == 0 ? 1 : 0
            if found == 0 { bad |= 1 - (one | zero); end = i }
            found |= one
        }
        return bad == 0 && found == 1 ? Array(db[(end + 1)...]) : nil
    }
    /// PKCS #1's first way (7.2). A message that isn't one is opened as something that nobody can guess, always the same for it: otherwise
    /// who asks often enough would learn the message (draft-irtf-cfrg-rsa-guidance).
    func opened(_ b: [UInt8]) -> [UInt8]? {
        guard let m = close(b) else { return nil }
        if m[0] == 0, m[1] == 2, let end = m.dropFirst(2).firstIndex(of: 0), end >= 10 { return Array(m[(end + 1)...]) }
        let secret = Hashed.sha256.of(d + b), n = Int(secret[0]) << 8 | Int(secret[1])
        return Hashed.sha256.mask(secret, n % (size - 10))
    }
}

/// What the enclave, which is this process, closes its keys with for who keeps them
public let _enclaveKey = Hashed.sha256.of(Array("Blinkrun's enclave".utf8))
/// A key as an app gets to keep it: as long as Apple's, both parts of the key and 52 bytes
public func _enclaveBlob(_ secret: [UInt8], _ both: Int) -> Data {
    let once = _chance(12)
    return Data(once + _Cipher.seal(secret + [UInt8](repeating: 0, count: both + 24 - secret.count), key: _enclaveKey, nonce: once, also: [], chacha: true))
}
public final class SecKey: NSObject, @unchecked Sendable {
    enum Own { case rsa(_RSANumbers), curve(_Curve, [UInt8], secret: [UInt8]?), twisted([UInt8]) }
    let own: Own
    /// Who may use it, for one that is in the phone's enclave: it is never given out.
    public private(set) var _enclave: SecAccessControl?
    /// What CryptoKit's keys of the enclave are made from again
    lazy var blob: Data = _enclaveBlob(bytes, size == 48 ? 145 : 91)
    init(_ own: Own) { self.own = own }
    public convenience init(_sealed c: SecAccessControl, _ bits: Int) { let curve = bits == 384 ? _Curve.p384 : .p256, s = curve.newSecret(); self.init(.curve(curve, curve.publicKey(s)!, secret: s)); _enclave = c }
    /// A new one: of RSA with so many bits, or on a curve
    public convenience init?(_rsa bits: Int) { if bits < 512 || bits % 16 != 0 { return nil }; self.init(.rsa(_RSANumbers(bits: bits))) }
    public convenience init?(_curve bits: Int) {
        guard let c: _Curve = [256: .p256, 384: .p384, 521: .p521][bits] else { return nil }
        let s = c.newSecret()
        self.init(.curve(c, c.publicKey(s)!, secret: s))
    }
    public var _isSecret: Bool { switch own { case .rsa(let n): !n.d.isEmpty; case .curve(_, _, let s): s != nil; case .twisted: false } }
    var open: SecKey { switch own { case .rsa(let n): SecKey(.rsa(_RSANumbers(n: n.n, e: n.e))); case .curve(let c, let p, _): SecKey(.curve(c, p, secret: nil)); case .twisted: self } }
    /// PKCS #1's for RSA (the secret one is of RFC 8017's version 0), X9.63's for curves
    var bytes: [UInt8] {
        switch own {
        case .rsa(let k) where k.d.isEmpty: return _DER.sequence(_DER.number(k.n), _DER.number(k.e))
        case .rsa(let k): return _DER.sequence(_DER.number([0]), _DER.number(k.n), _DER.number(k.e), _DER.number(k.d), _DER.number(k.p), _DER.number(k.q), _DER.number(k.dp), _DER.number(k.dq), _DER.number(k.inverse))
        case .curve(_, let p, let s): return [4] + p + (s ?? [])
        case .twisted(let b): return b
        }
    }
    var size: Int { switch own { case .rsa(let n): n.size; case .curve(let c, _, _): c.size; case .twisted: 32 } }
    var bits: Int { switch own { case .rsa(let n): n.bits; case .curve(let c, _, _): [256, 384, 521][c.rawValue]; case .twisted: 256 } }
    public override var description: String {
        func hex(_ b: [UInt8]) -> String { b.map { ($0 < 16 ? "0" : "") + String($0, radix: 16, uppercase: true) }.joined() }
        if _enclave != nil { return "<SecKeyRef:('com.apple.setoken') 0x\(String(UInt(bitPattern: Unmanaged.passUnretained(self).toOpaque()), radix: 16))>" }
        let at = "addr: 0x" + String(UInt(bitPattern: Unmanaged.passUnretained(self).toOpaque()), radix: 16)
        switch own {
        case .rsa(let k): return "<SecKeyRef algorithm id: 1, key type: RSA\(_isSecret ? "Private" : "Public")Key, version: 4, \(bits) bits (block size: \(size)), " + (_isSecret ? "" : "exponent: {hex: \(k.e.reduce("") { $0 + ($0.isEmpty ? String($1, radix: 16) : ($1 < 16 ? "0" : "") + String($1, radix: 16)) }), decimal: \(k.e.reduce(0) { $0 << 8 | UInt64($1) })}, modulus: \(hex(k.n)), ") + at + ">"
        case .curve(let c, let p, _): return "<SecKeyRef curve type: kSecECCurveSecp\(bits)r1, algorithm id: 3, key type: EC\(_isSecret ? "Private" : "Public")Key, version: 4, block size: \(bits) bits, " + (_isSecret ? "" : "y: \(hex(Array(p[c.size...]))), x: \(hex(Array(p[..<c.size]))), ") + at + ">"
        case .twisted: return "<SecKeyRef algorithm id: 6, key type: Ed25519PublicKey, version: 4, \(at)>"
        }
    }
    public override func isEqual(_ other: Any?) -> Bool { (other as? SecKey).map { $0 === self || $0.bytes == bytes } ?? false }
    public override var hash: Int { bytes.hashValue }
}

private func wrong(_ e: SecKeyError?, _ code: OSStatus, _ text: String) { e?.pointee = .passRetained(NSError(domain: NSOSStatusErrorDomain, code: Int(code), userInfo: ["NSDescription": text as CFString, "numberOfErrorsDeep": 0])) }
public func SecKeyGetTypeID() -> CFTypeID { 75 }
public func SecKeyCreateWithData(_ keyData: CFData, _ attributes: CFDictionary, _ error: SecKeyError?) -> SecKey? {
    let b = Array(keyData as Data), kind = attributes[kSecAttrKeyType].map { "\($0)" }, open = attributes[kSecAttrKeyClass].map { "\($0)" }
    guard let kind else { wrong(error, errSecParam, "Unsupported key type: (null)"); return nil }
    guard let open, open == "0" || open == "1" else { wrong(error, errSecParam, "Unsupported key class: \(open ?? "(null)")"); return nil }
    let key: SecKey.Own?
    switch kind {
    case "42": key = (open == "1" ? try? rsaSecret(b) : try? rsaOpen(b)).map { .rsa($0) }
    case "73":
        if let c = _Curve.named(b.count - 1, secret: open == "1"), b[0] == 4, c.has(Array(b[1...(2 * c.size)])) {
            key = .curve(c, Array(b[1...(2 * c.size)]), secret: open == "1" ? Array(b[(2 * c.size + 1)...]) : nil)
        } else { key = nil }
    default: wrong(error, errSecParam, "Unsupported \(open == "1" ? "private" : "public") key type: \(kind)"); return nil
    }
    if let key { return SecKey(key) }
    wrong(error, errSecParam, "\(kind == "42" ? "RSA" : "EC") \(open == "1" ? "private" : "public") key creation from data failed")
    return nil
}
extension _Curve { fileprivate static func named(_ n: Int, secret: Bool) -> _Curve? { [_Curve.p256, .p384, .p521].first { $0.size * (secret ? 3 : 2) == n } } }
private func rsaSecret(_ b: [UInt8]) throws -> _RSANumbers {
    var all = _DER(b), s = try all.sequence()
    guard try s.number() == [0] else { throw _DER.Wrong.badNumber }
    var k = _RSANumbers(n: try s.number(), e: try s.number())
    let d = try s.number(), p = try s.number(), q = try s.number(), h = max(p.count, q.count)
    func wide(_ x: [UInt8], _ n: Int) -> [UInt8] { [UInt8](repeating: 0, count: max(0, n - x.count)) + x }
    (k.d, k.p, k.q, k.dp, k.dq, k.inverse) = (d, wide(p, h), wide(q, h), wide(try s.number(), h), wide(try s.number(), h), wide(try s.number(), h))
    return k
}
/// PKCS #1's, or in what says of which kind a key is
private func rsaOpen(_ b: [UInt8]) throws -> _RSANumbers {
    var all = _DER(b), s = try all.sequence()
    if s.next == 0x30 { _ = try s.take(); return try rsaOpen(try s.bits()) }
    let k = _RSANumbers(n: try s.number(), e: try s.number())
    guard s.isEmpty, k.bits >= 512 else { throw _DER.Wrong.more }
    return k
}
extension SecKey {
    /// From a certificate: what kind, and the key
    convenience init?(info: ArraySlice<UInt8>) {
        var all = _DER(info)
        guard var s = try? all.sequence(), var kind = try? s.sequence(), let bits = try? s.bits(), let name = try? kind.object() else { return nil }
        switch name {
        case "1.2.840.113549.1.1.1": guard let k = try? rsaOpen(bits) else { return nil }; self.init(.rsa(k))
        case "1.2.840.10045.2.1":
            guard let c: _Curve = ["1.2.840.10045.3.1.7": .p256, "1.3.132.0.34": .p384, "1.3.132.0.35": .p521][(try? kind.object()) ?? ""], bits.count == 2 * c.size + 1, bits[0] == 4, c.has(Array(bits[1...])) else { return nil }
            self.init(.curve(c, Array(bits[1...]), secret: nil))
        case "1.3.101.112" where bits.count == 32: self.init(.twisted(bits))
        default: return nil
        }
    }
}
extension SecKey {
    /// A secret one as PKCS #8 has it (RFC 5958), on a curve as RFC 5915 says
    convenience init?(pkcs8: ArraySlice<UInt8>) {
        var all = _DER(pkcs8)
        guard var s = try? all.sequence(), (try? s.number()) != nil, var kind = try? s.sequence(), let name = try? kind.object(), let b = try? s.take(4).content else { return nil }
        switch name {
        case "1.2.840.113549.1.1.1": guard let k = try? rsaSecret(Array(b)) else { return nil }; self.init(.rsa(k))
        case "1.2.840.10045.2.1":
            guard let c: _Curve = ["1.2.840.10045.3.1.7": .p256, "1.3.132.0.34": .p384, "1.3.132.0.35": .p521][(try? kind.object()) ?? ""] else { return nil }
            var inner = _DER(b)
            guard var k = try? inner.sequence(), (try? k.number()) == [1], let d = try? k.take(4).content, d.count <= c.size else { return nil }
            let secret = [UInt8](repeating: 0, count: c.size - d.count) + d
            guard let p = c.publicKey(secret) else { return nil }
            self.init(.curve(c, p, secret: secret))
        default: return nil
        }
    }
}
public func SecKeyCopyPublicKey(_ key: SecKey) -> SecKey? { key.open }
public func SecKeyCopyExternalRepresentation(_ key: SecKey, _ error: SecKeyError?) -> CFData? {
    if key._enclave != nil { wrong(error, -4, "export not implemented for key \(key)"); return nil }
    return Data(key.bytes) as CFData
}
public func SecKeyGetBlockSize(_ key: SecKey) -> Int { key.size }
public func SecKeyCopyAttributes(_ key: SecKey) -> CFDictionary? {
    let secret = key._isSecret, rsa: Bool, label: [UInt8]
    switch key.own { case .rsa: rsa = true; label = key.open.bytes; default: rsa = false; label = key.open.bytes }
    let yes = ["asen": false, "decr": secret || rsa, "drve": secret && !rsa, "encr": !secret, "extr": true, "modi": true, "next": false, "perm": true, "priv": true, "sens": false, "sign": secret, "snrc": false, "unwp": secret, "vrfy": !secret, "vyrc": false, "wrap": !secret]
    var all: [String: Any] = yes.mapValues { NSNumber(value: $0) }
    all["bsiz"] = key.bits; all["esiz"] = key.bits; all["class"] = "keys"; all["kcls"] = secret ? "1" : "0"; all["type"] = rsa ? "42" : "73"
    all["klbl"] = Data(Hashed.sha1.of(label)); all["v_Data"] = Data(key.bytes)
    if let c = key._enclave {
        for n in ["asen", "sens", "snrc", "unwp", "vyrc", "v_Data"] { all[n] = nil }
        for n in ["decr", "extr", "modi"] { all[n] = NSNumber(value: false) }
        all["next"] = NSNumber(value: true); all["accc"] = c; all["tkid"] = "com.apple.setoken"; all["toid"] = key.blob
    }
    return all as CFDictionary
}

// MARK: What can be done with them

/// An algorithm, taken apart: what it is for, of which kind, and the names after these
private struct Way {
    let does: String, kind: String, rest: [String]
    init(_ a: SecKeyAlgorithm) { let p = (a.rawValue as String).split(separator: ":").map { String($0) }; (does, kind, rest) = p.count > 2 ? (p[1], p[2], Array(p[3...])) : ("", "", []) }
    var hash: Hashed? { rest.lazy.compactMap { Hashed($0) }.first }
    func fits(_ k: SecKey, _ op: SecKeyOperationType) -> Bool {
        let secret = k._isSecret, rsa = if case .rsa = k.own { true } else { false }
        if case .twisted = k.own { return false }
        switch op {
        case .sign: return does == "sign" && secret && rsa == (kind == "RSA")
        case .verify: return does == "sign" && rsa == (kind == "RSA") && (!secret || rsa)
        case .encrypt: return does == "encrypt" && !secret && rsa == (kind == "RSA")
        // RSA's public half does the same as its secret one where nobody looks at what comes of it.
        case .decrypt: return does == "encrypt" && rsa == (kind == "RSA") && (secret || rsa && rest.last != "AESGCM")
        case .keyExchange: return does == "keyexchange" && secret && !rsa
        }
    }
}
private func usable(_ k: SecKey, _ op: SecKeyOperationType, _ a: SecKeyAlgorithm, _ e: SecKeyError?) -> Way? {
    let w = Way(a)
    if w.fits(k, op) { return w }
    wrong(e, errSecParam, "\(a.rawValue): algorithm not supported by the key \(k)")
    return nil
}
public func SecKeyIsAlgorithmSupported(_ key: SecKey, _ operation: SecKeyOperationType, _ algorithm: SecKeyAlgorithm) -> Bool { Way(algorithm).fits(key, operation) }

public func SecKeyCreateSignature(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ dataToSign: CFData, _ error: SecKeyError?) -> CFData? {
    guard let w = usable(key, .sign, algorithm, error) else { return nil }
    var d = Array(dataToSign as Data)
    let form = w.rest.first ?? ""
    if form.hasPrefix("message"), let h = w.hash { d = h.of(d) }
    switch key.own {
    case .rsa(let k):
        let m: [UInt8]?
        if w.rest == ["raw"] { if d.count > k.size { wrong(error, errSecParam, "RSAsign wrong input data length"); return nil }; m = [UInt8](repeating: 0, count: k.size - d.count) + d }
        else if form.hasSuffix("PSS") { m = k.salted(d, w.hash!) } else { m = k.padded(w.hash.map { _DER.sequence($0.name, _DER.value(4, d)) } ?? d) }
        guard let m else { wrong(error, errSecParam, "RSAsign wrong input data length"); return nil }
        guard let s = k.close(m) else { wrong(error, errSecParam, "\(key): sign - digest too big (\(m.count) bytes)"); return nil }
        return Data(s) as CFData
    case .curve(let c, _, let s):
        if form.hasPrefix("digest"), let h = w.hash, d.count != h.size { wrong(error, errSecParam, "bad digest size for signing with algorithm \(algorithm.rawValue)"); return nil }
        let raw = c.signature(s!, d)
        return Data(form.hasSuffix("RFC4754") ? raw : _DER.sequence(_DER.number(Array(raw[..<c.size])), _DER.number(Array(raw[c.size...])))) as CFData
    case .twisted: return nil
    }
}
public func SecKeyVerifySignature(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ signedData: CFData, _ signature: CFData, _ error: SecKeyError?) -> Bool {
    guard let w = usable(key, .verify, algorithm, error) else { return false }
    var d = Array(signedData as Data)
    let form = w.rest.first ?? "", s = Array(signature as Data)
    if form.hasPrefix("message"), let h = w.hash { d = h.of(d) }
    switch key.own {
    case .rsa(let k):
        let good: Bool
        if w.rest == ["raw"] {
            let before = [UInt8](repeating: 0, count: max(0, k.size - d.count))
            good = s.count == k.size && d.count <= k.size && k.open(s) == before + d
        }
        else if form.hasSuffix("PSS") { good = k.isSalted(s, d, w.hash!) }
        else { good = k.isSigned(s, w.hash.map { _DER.sequence($0.name, _DER.value(4, d)) } ?? d) }
        if !good { wrong(error, errSecVerifyFailed, "RSA signature verification failed, no match") }
        return good
    case .curve(let c, let p, _):
        if form.hasPrefix("digest"), let h = w.hash, d.count != h.size { wrong(error, errSecParam, "bad digest size for signing with algorithm \(algorithm.rawValue)"); return false }
        if form.hasSuffix("RFC4754") {
            if s.count != 2 * c.size { wrong(error, errSecVerifyFailed, "Wrong ECDSA RFC4754 signature"); return false }
            if c.isValid(s, d, by: p) { return true }
        } else {
            guard let raw = c.pair(s[...]) else { wrong(error, errSecVerifyFailed, "EC signature verification failed (ccerr -7)"); return false }
            if c.isValid(raw, d, by: p) { return true }
        }
        wrong(error, errSecVerifyFailed, "EC signature verification failed, no match")
        return false
    case .twisted: return false
    }
}
extension _Curve {
    /// A signature's two numbers as X9.62 writes them, each as long as the curve's
    func pair(_ b: ArraySlice<UInt8>) -> [UInt8]? {
        var all = _DER(b)
        guard var two = try? all.sequence(), let r = try? two.number(), let s = try? two.number(), two.isEmpty, all.isEmpty, r.count <= size, s.count <= size else { return nil }
        var out = [UInt8](repeating: 0, count: size - r.count) + r
        out += [UInt8](repeating: 0, count: size - s.count)
        return out + s
    }
    /// X9.63's: what was agreed on, made as long as wanted
    func derived(_ z: [UInt8], _ h: Hashed, _ info: [UInt8], _ n: Int) -> [UInt8] {
        var out: [UInt8] = [], i = 1
        while out.count < n { out += h.of(z + [UInt8(i >> 24 & 255), UInt8(i >> 16 & 255), UInt8(i >> 8 & 255), UInt8(i & 255)] + info); i += 1 }
        return Array(out.prefix(n))
    }
}
private let zeros = [UInt8](repeating: 0, count: 16)
public func SecKeyCreateEncryptedData(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ plaintext: CFData, _ error: SecKeyError?) -> CFData? {
    guard let w = usable(key, .encrypt, algorithm, error) else { return nil }
    let d = Array(plaintext as Data)
    switch key.own {
    case .rsa(let k):
        if w.rest == ["raw"] {
            guard d.count <= k.size, let s = k.open([UInt8](repeating: 0, count: k.size - d.count) + d) else { wrong(error, errSecParam, "RSApubkey wrong size of buffer to encrypt"); return nil }
            return Data(s) as CFData
        }
        let out: [UInt8]?
        if w.rest == ["PKCS1"] {
            var fill: [UInt8] = []
            while d.count + 11 <= k.size, fill.count < k.size - d.count - 3 { fill += _chance(k.size - d.count - 3 - fill.count).filter { $0 != 0 } }
            out = d.count + 11 > k.size ? nil : k.open([0, 2] + fill + [0] + d)
        } else if w.rest.last == "AESGCM" {
            let once = _chance(k.size >= 512 ? 32 : 16)
            out = k.sealed(once, w.hash!).map { $0 + _Cipher.seal(d, key: once, nonce: zeros, also: key.bytes, chacha: false) }
        } else { out = k.sealed(d, w.hash!) }
        if out == nil { wrong(error, errSecParam, "RSAencrypt wrong input size (err -23)") }
        return out.map { Data($0) as CFData }
    case .curve(let c, let p, _):
        let once = c.newSecret(), open = [4] + c.publicKey(once)!, (k, nonce) = c.keys(c.agreed(once, p)!, w, open)
        return Data(open + _Cipher.seal(d, key: k, nonce: nonce, also: [], chacha: false)) as CFData
    case .twisted: return nil
    }
}
extension _Curve {
    /// The key and the nonce: in the newer way both are derived, in the older one the nonce is zeros.
    fileprivate func keys(_ z: [UInt8], _ w: Way, _ once: [UInt8]) -> ([UInt8], [UInt8]) {
        let n = self == .p256 ? 16 : 32, newer = w.rest.last == "AESGCM-KDFIV", all = derived(z, w.hash!, once, n + (newer ? 16 : 0))
        return (Array(all[..<n]), newer ? Array(all[n...]) : zeros)
    }
}
public func SecKeyCreateDecryptedData(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ ciphertext: CFData, _ error: SecKeyError?) -> CFData? {
    guard let w = usable(key, .decrypt, algorithm, error) else { return nil }
    let d = Array(ciphertext as Data)
    switch key.own {
    case .rsa(var k):
        if w.rest.last == "AESGCM" {
            guard d.count >= k.size + 16, let once = k.unsealed(Array(d[..<k.size]), w.hash!) else { wrong(error, errSecParam, "RSAdecrypt wrong input (err -27)"); return nil }
            guard let o = _Cipher.open(Array(d[k.size...]), key: once, nonce: zeros, also: key.open.bytes, chacha: false) else { wrong(error, errSecParam, "RSA-WRAP: Failed to aes-gcm decrypt data (err -69)"); return nil }
            return Data(o) as CFData
        }
        if d.count > k.size { wrong(error, errSecParam, "\(key): sign - input buffer bad size (\((d.count + 7) / 8 * 8) bytes)"); return nil }
        let b = [UInt8](repeating: 0, count: k.size - d.count) + d
        // The public half opens what the secret one has closed.
        if k.d.isEmpty { guard let o = k.open(b) else { wrong(error, errSecParam, "RSAdecrypt wrong input (err -27)"); return nil }; return Data(o) as CFData }
        k.d = k.d.isEmpty ? [0] : k.d
        guard let o = w.rest == ["raw"] ? k.close(b) : w.rest == ["PKCS1"] ? k.opened(b) : k.unsealed(b, w.hash!) else { wrong(error, errSecParam, "RSAdecrypt wrong input (err -27)"); return nil }
        return Data(o) as CFData
    case .curve(let c, _, let s):
        let n = 2 * c.size + 1
        guard d.count >= n + 16, d[0] == 4, let z = c.agreed(s!, Array(d[1..<n])) else { wrong(error, errSecParam, "ECIES: Failed to aes-gcm decrypt data (err -69)"); return nil }
        let (k, nonce) = c.keys(z, w, Array(d[..<n]))
        guard let o = _Cipher.open(Array(d[n...]), key: k, nonce: nonce, also: [], chacha: false) else { wrong(error, errSecParam, "ECIES: Failed to aes-gcm decrypt data (err -69)"); return nil }
        return Data(o) as CFData
    case .twisted: return nil
    }
}
public func SecKeyCopyKeyExchangeResult(_ privateKey: SecKey, _ algorithm: SecKeyAlgorithm, _ publicKey: SecKey, _ parameters: CFDictionary, _ error: SecKeyError?) -> CFData? {
    guard let w = usable(privateKey, .keyExchange, algorithm, error), case .curve(let c, _, let s) = privateKey.own else { return nil }
    guard case .curve(let other, let p, _) = publicKey.own, other == c, let z = c.agreed(s!, p) else { wrong(error, errSecParam, "\(algorithm.rawValue): algorithm not supported by the key \(privateKey)"); return nil }
    guard let h = w.hash else { return Data(z) as CFData }
    guard let n = (parameters[SecKeyKeyExchangeParameter.requestedSize.rawValue] as? NSNumber)?.intValue else { wrong(error, errSecParam, "kSecKeyKeyExchangeParameterRequestedSize is missing"); return nil }
    return Data(c.derived(z, h, (parameters[SecKeyKeyExchangeParameter.sharedInfo.rawValue] as? Data).map { Array($0) } ?? [], n)) as CFData
}

public func SecRandomCopyBytes(_ rnd: SecRandomRef?, _ count: Int, _ bytes: UnsafeMutableRawPointer) -> Int32 {
    _chance(count).withUnsafeBytes { if count > 0 { bytes.copyMemory(from: $0.baseAddress!, byteCount: count) } }
    return errSecSuccess
}
/// (Null, as in C, though Swift's name for it says that it isn't.)
public let kSecRandomDefault: SecRandomRef = unsafeBitCast(0, to: SecRandomRef.self)
