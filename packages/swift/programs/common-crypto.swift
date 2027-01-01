// Hashes, codes that prove a message, and keys made of passwords, as CommonCrypto has them
import CommonCrypto
import Foundation

func hex(_ b: some Sequence<UInt8>) -> String { return b.map { String(format: "%02x", $0) }.joined() }
let text = Data((0..<300).map { UInt8($0 * 7 & 255) }), little = Data("abc".utf8)

func digest(_ name: String, _ size: Int32, _ f: (UnsafeRawPointer?, CC_LONG, UnsafeMutablePointer<UInt8>?) -> UnsafeMutablePointer<UInt8>?) {
    var out = [UInt8](repeating: 0, count: Int(size))
    for d in [Data(), little, text] {
        let back = d.withUnsafeBytes { from in out.withUnsafeMutableBufferPointer { to in f(from.baseAddress, CC_LONG(d.count), to.baseAddress) == to.baseAddress } }
        print(name, d.count, hex(out), back)
    }
}
digest("MD2", CC_MD2_DIGEST_LENGTH) { CC_MD2($0, $1, $2) }
digest("MD4", CC_MD4_DIGEST_LENGTH) { CC_MD4($0, $1, $2) }
digest("MD5", CC_MD5_DIGEST_LENGTH) { CC_MD5($0, $1, $2) }
digest("SHA1", CC_SHA1_DIGEST_LENGTH) { CC_SHA1($0, $1, $2) }
digest("SHA224", CC_SHA224_DIGEST_LENGTH) { CC_SHA224($0, $1, $2) }
digest("SHA256", CC_SHA256_DIGEST_LENGTH) { CC_SHA256($0, $1, $2) }
digest("SHA384", CC_SHA384_DIGEST_LENGTH) { CC_SHA384($0, $1, $2) }
digest("SHA512", CC_SHA512_DIGEST_LENGTH) { CC_SHA512($0, $1, $2) }

// In parts, and a copy goes its own way
var one = CC_SHA256_CTX()
print(CC_SHA256_Init(&one))
var at = 0
for n in [1, 62, 1, 64, 130, 0, 42] {
    _ = text.withUnsafeBytes { CC_SHA256_Update(&one, $0.baseAddress! + at, CC_LONG(n)) }
    at += n
}
var copy = one, out = [UInt8](repeating: 0, count: 64)
print(CC_SHA256_Update(&copy, [1, 2, 3] as [UInt8], 3), CC_SHA256_Final(&out, &one), hex(out.prefix(32)))
print(CC_SHA256_Final(&out, &copy), hex(out.prefix(32)))
var big = CC_SHA512_CTX()
CC_SHA384_Init(&big)
CC_SHA384_Update(&big, "abc", 3)
CC_SHA384_Final(&out, &big)
print(hex(out.prefix(48)))
var small = CC_MD5_CTX()
CC_MD5_Init(&small)
text.withUnsafeBytes { all in for i in stride(from: 0, to: 300, by: 50) { CC_MD5_Update(&small, all.baseAddress! + i, 50) } }
CC_MD5_Final(&out, &small)
print(hex(out.prefix(16)))
print(CC_SHA1(nil, 0, nil) == nil, MemoryLayout<CC_SHA512_CTX>.size, MemoryLayout<CCHmacContext>.size, MemoryLayout<CC_MD5_CTX>.stride)

for (name, kind, size) in [("SHA1", kCCHmacAlgSHA1, CC_SHA1_DIGEST_LENGTH), ("MD5", kCCHmacAlgMD5, CC_MD5_DIGEST_LENGTH), ("SHA256", kCCHmacAlgSHA256, CC_SHA256_DIGEST_LENGTH), ("SHA384", kCCHmacAlgSHA384, CC_SHA384_DIGEST_LENGTH), ("SHA512", kCCHmacAlgSHA512, CC_SHA512_DIGEST_LENGTH), ("SHA224", kCCHmacAlgSHA224, CC_SHA224_DIGEST_LENGTH)] {
    for key in [Data(), little, text] {
        var mac = [UInt8](repeating: 0, count: Int(size))
        key.withUnsafeBytes { k in text.withUnsafeBytes { CCHmac(CCHmacAlgorithm(kind), k.baseAddress, key.count, $0.baseAddress, 300, &mac) } }
        var c = CCHmacContext()
        var again = mac
        key.withUnsafeBytes { CCHmacInit(&c, CCHmacAlgorithm(kind), $0.baseAddress, key.count) }
        text.withUnsafeBytes { CCHmacUpdate(&c, $0.baseAddress, 100); CCHmacUpdate(&c, $0.baseAddress! + 100, 200) }
        CCHmacFinal(&c, &again)
        print("Hmac\(name)", kind, key.count, hex(mac), mac == again)
    }
}

for (prf, rounds, size) in [(kCCPRFHmacAlgSHA1, 1, 20), (kCCPRFHmacAlgSHA1, 4096, 25), (kCCPRFHmacAlgSHA224, 10, 28), (kCCPRFHmacAlgSHA256, 1000, 32), (kCCPRFHmacAlgSHA256, 2, 100), (kCCPRFHmacAlgSHA384, 7, 10), (kCCPRFHmacAlgSHA512, 1000, 64)] {
    var key = [UInt8](repeating: 0, count: size)
    let salt: [UInt8] = Array("salt and pepper".utf8)
    let state = CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), "password", 8, salt, salt.count, CCPseudoRandomAlgorithm(prf), UInt32(rounds), &key, size)
    print("PBKDF2", prf, rounds, state, hex(key))
}
var key = [UInt8](repeating: 9, count: 8)
print(CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), "", 0, [1], 1, 1, 1, &key, 8), hex(key))
print(CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), nil, 0, [1], 1, 1, 1, &key, 8), hex(key))
print(CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), "a", 1, nil, 0, 1, 1, &key, 8), hex(key))
print(CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), "a", 1, [1], 1, 9, 1, &key, 8), hex(key))
print(CCKeyDerivationPBKDF(7, "a", 1, [1], 1, 1, 1, &key, 8), hex(key))
print(CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), "a", 1, [1], 1, 1, 0, &key, 8), hex(key))
print(CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), "a", 1, [1], 1, 1, 1, &key, 0), hex(key))
print(CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), "a", 1, [1], 1, 1, 1, nil, 8), hex(key))
print(CCCalibratePBKDF(CCPBKDFAlgorithm(kCCPBKDF2), 8, 8, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 32, 20) > 1000)
var chance = [UInt8](repeating: 0, count: 32)
print(CCRandomGenerateBytes(&chance, 32), chance != [UInt8](repeating: 0, count: 32), CCRandomGenerateBytes(nil, 4), CCRandomGenerateBytes(nil, 0))
print(kCCSuccess, kCCParamError, kCCBufferTooSmall, kCCMemoryFailure, kCCAlignmentError, kCCDecodeError, kCCUnimplemented, kCCOverflow, kCCRNGFailure, kCCUnspecifiedError, kCCCallSequenceError, kCCKeySizeError, kCCInvalidKey)
