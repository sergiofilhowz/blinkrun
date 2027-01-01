// CommonCrypto's ciphers: whole, in parts, in each mode, and what they say of what is wrong
import CommonCrypto
import Foundation
setvbuf(stdout, nil, _IONBF, 0)

func hex(_ b: some Sequence<UInt8>) -> String { return b.map { String(format: "%02x", $0) }.joined() }
let text = (0..<300).map { UInt8($0 * 7 & 255) }, key = (0..<64).map { UInt8(($0 * 5 + 1) & 255) }, iv = (0..<16).map { UInt8(200 - $0) }
let pad = kCCOptionPKCS7Padding, ecb = kCCOptionECBMode, all = [(kCCAlgorithmAES, [16, 24, 32], "AES"), (kCCAlgorithmDES, [8], "DES"), (kCCAlgorithm3DES, [24], "3DES"), (kCCAlgorithmRC4, [1, 5, 16], "RC4")]

func crypt(_ op: Int, _ alg: Int, _ options: Int, _ key: [UInt8], _ iv: [UInt8]?, _ from: [UInt8], room: Int = 400) -> (Int32, Int, [UInt8]) {
    var out = [UInt8](repeating: 0xEE, count: 400), moved = -1
    let s = CCCrypt(CCOperation(op), CCAlgorithm(alg), CCOptions(options), key, key.count, iv, from, from.count, &out, room, &moved)
    return (s, moved, s == 0 ? Array(out.prefix(moved)) : [])
}
for (alg, sizes, name) in all {
    for size in sizes {
        for options in alg == kCCAlgorithmRC4 ? [0] : [0, pad, ecb, pad | ecb] {
            for n in options & pad != 0 || alg == kCCAlgorithmRC4 ? [0, 5, 16, 33] : [0, 16, 48] {
                let (s, moved, sealed) = crypt(kCCEncrypt, alg, options, Array(key.prefix(size)), iv, Array(text.prefix(n)))
                let (t, back, plain) = crypt(kCCDecrypt, alg, options, Array(key.prefix(size)), iv, sealed)
                print(name, size, options, n, s, moved, hex(sealed), t, back, plain == Array(text.prefix(n)))
            }
        }
    }
}
print("no iv", hex(crypt(kCCEncrypt, kCCAlgorithmAES, 0, Array(key.prefix(16)), nil, Array(text.prefix(32))).2))

print("what is wrong")
let k = Array(key.prefix(16)), t = Array(text.prefix(32))
print("not whole", crypt(kCCEncrypt, kCCAlgorithmAES, 0, k, iv, Array(text.prefix(20))))
print("not whole, back", crypt(kCCDecrypt, kCCAlgorithmAES, 0, k, iv, Array(text.prefix(20))))
print("nothing, padded, back", crypt(kCCDecrypt, kCCAlgorithmAES, pad, k, iv, []))
print("key of 15", crypt(kCCEncrypt, kCCAlgorithmAES, 0, Array(key.prefix(15)), iv, t))
print("key of 0", crypt(kCCEncrypt, kCCAlgorithmAES, 0, [], iv, t))
print("key of 7", crypt(kCCEncrypt, kCCAlgorithmDES, 0, Array(key.prefix(7)), iv, t))
print("key of 16", crypt(kCCEncrypt, kCCAlgorithm3DES, 0, Array(key.prefix(16)), iv, t))
print("room 31", crypt(kCCEncrypt, kCCAlgorithmAES, 0, k, iv, t, room: 31))
print("room 32, padded", crypt(kCCEncrypt, kCCAlgorithmAES, pad, k, iv, t, room: 32))
print("room 47, padded", crypt(kCCEncrypt, kCCAlgorithmAES, pad, k, iv, t, room: 47))
print("room 0", crypt(kCCEncrypt, kCCAlgorithmAES, pad, k, iv, t, room: 0))
let sealed = crypt(kCCEncrypt, kCCAlgorithmAES, pad, k, iv, Array(text.prefix(20))).2
print("room 20, back", crypt(kCCDecrypt, kCCAlgorithmAES, pad, k, iv, sealed, room: 20))
print("room 19, back", crypt(kCCDecrypt, kCCAlgorithmAES, pad, k, iv, sealed, room: 19))
for last in [0, 1, 2, 15, 16, 17, 255] as [UInt8] {
    let made = crypt(kCCEncrypt, kCCAlgorithmAES, 0, k, iv, Array(text.prefix(15)) + [last]).2
    print("padding ends with", last, crypt(kCCDecrypt, kCCAlgorithmAES, pad, k, iv, made))
}
let three = crypt(kCCEncrypt, kCCAlgorithmAES, 0, k, iv, Array(text.prefix(12)) + [1, 4, 4, 4]).2
print("padding half right", crypt(kCCDecrypt, kCCAlgorithmAES, pad, k, iv, three))

print("in parts")
func parts(_ name: String, _ op: Int, _ mode: Int?, _ alg: Int, _ options: Int, _ sizes: [Int], from: [UInt8], then: Int = 0) -> [UInt8] {
    var one: CCCryptorRef?, made: [UInt8] = [], said: [String] = []
    let s: CCCryptorStatus
    let k = Array(key.prefix(alg == kCCAlgorithmDES ? 8 : 16))
    if let mode {
        s = CCCryptorCreateWithMode(CCOperation(op), CCMode(mode), CCAlgorithm(alg), CCPadding(options), iv, k, k.count, nil, 0, 0, CCModeOptions(then), &one)
    } else { s = CCCryptorCreate(CCOperation(op), CCAlgorithm(alg), CCOptions(options), k, k.count, iv, &one) }
    var at = 0
    for n in sizes {
        var out = [UInt8](repeating: 0, count: 64), moved = -1
        let room = CCCryptorGetOutputLength(one, n, false), all = CCCryptorGetOutputLength(one, n, true)
        let s = from.withUnsafeBytes { CCCryptorUpdate(one, $0.baseAddress! + at, n, &out, 64, &moved) }
        said.append("\(n):\(s),\(moved),\(room),\(all)")
        made += out.prefix(max(moved, 0))
        at += n
    }
    var out = [UInt8](repeating: 0, count: 64), moved = -1
    let end = CCCryptorFinal(one, &out, 64, &moved)
    made += out.prefix(max(moved, 0))
    print(name, s, said.joined(separator: " "), end, moved, hex(made), CCCryptorRelease(one))
    return made
}
for (name, mode) in [("usual", nil), ("ECB", kCCModeECB), ("CBC", kCCModeCBC)] {
    let a = parts(name, kCCEncrypt, mode, kCCAlgorithmAES, 1, [0, 5, 11, 1, 32, 15, 7], from: text)
    _ = parts(name, kCCDecrypt, mode, kCCAlgorithmAES, 1, [16, 1, 15, 32, a.count - 64], from: a)
    _ = parts(name, kCCDecrypt, mode, kCCAlgorithmAES, 0, [16, 1, 15, 32, a.count - 64], from: a)
}
for (name, mode) in [("CFB", kCCModeCFB), ("CTR", kCCModeCTR), ("OFB", kCCModeOFB), ("CFB8", kCCModeCFB8)] {
    for alg in [kCCAlgorithmAES, kCCAlgorithmDES] {
        let a = parts(name, kCCEncrypt, mode, alg, 0, [0, 5, 11, 1, 32, 15, 7], from: text, then: mode == kCCModeCTR ? kCCModeOptionCTR_BE : 0)
        let b = parts(name, kCCDecrypt, mode, alg, 0, [16, 1, 15, 32, a.count - 64], from: a, then: mode == kCCModeCTR ? kCCModeOptionCTR_BE : 0)
        print(name, b == Array(text.prefix(a.count)))
    }
}
_ = parts("CTR", kCCEncrypt, kCCModeCTR, kCCAlgorithmAES, 0, [20], from: text, then: 0)
_ = parts("CTR, padded", kCCEncrypt, kCCModeCTR, kCCAlgorithmAES, 1, [20], from: text, then: 0)
_ = parts("RC4", kCCEncrypt, kCCModeRC4, kCCAlgorithmRC4, 0, [1, 20, 3], from: text)
_ = parts("not whole", kCCEncrypt, kCCModeCBC, kCCAlgorithmAES, 0, [16, 3], from: text)

print("again")
var one: CCCryptorRef?, out = [UInt8](repeating: 0, count: 64), moved = 0
print(CCCryptorCreate(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES), CCOptions(pad), k, 16, iv, &one))
print(CCCryptorUpdate(one, text, 20, &out, 15, &moved), moved)
print(CCCryptorUpdate(one, text, 20, &out, 64, &moved), moved, hex(out.prefix(16)))
print(CCCryptorReset(one, nil), CCCryptorUpdate(one, text, 16, &out, 64, &moved), moved, hex(out.prefix(16)))
print(CCCryptorReset(one, iv), CCCryptorUpdate(one, text, 16, &out, 64, &moved), moved, hex(out.prefix(16)))
print(CCCryptorFinal(one, &out, 15, &moved), moved, CCCryptorFinal(one, &out, 16, &moved), moved, hex(out.prefix(16)))
print(CCCryptorFinal(one, &out, 16, &moved), moved)
print(CCCryptorRelease(one), CCCryptorRelease(nil))

print("keys in keys")
for n in [16, 24, 32, 8, 15] {
    var size = CCSymmetricWrappedSize(CCWrappingAlgorithm(kCCWRAPAES), n)
    var made = [UInt8](repeating: 0, count: 64), back = made, length = 64
    let room = size
    let s = CCSymmetricKeyWrap(CCWrappingAlgorithm(kCCWRAPAES), CCrfc3394_iv, CCrfc3394_ivLen, k, 16, text, n, &made, &size)
    let u = CCSymmetricKeyUnwrap(CCWrappingAlgorithm(kCCWRAPAES), CCrfc3394_iv, CCrfc3394_ivLen, k, 16, made, size, &back, &length)
    print(n, room, s, size, hex(made.prefix(s == 0 ? size : 0)), u, length, back.prefix(n) == text.prefix(n))
    made[3] ^= 1
    length = 64
    if s == 0 { print(CCSymmetricKeyUnwrap(CCWrappingAlgorithm(kCCWRAPAES), CCrfc3394_iv, CCrfc3394_ivLen, k, 16, made, size, &back, &length), length) }
}
print(CCSymmetricUnwrappedSize(CCWrappingAlgorithm(kCCWRAPAES), 40), CCrfc3394_ivLen, hex(UnsafeBufferPointer(start: CCrfc3394_iv, count: 8)))
