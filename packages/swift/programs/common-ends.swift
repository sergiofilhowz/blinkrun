// What a cipher of CommonCrypto says and keeps where there is too little room, and what begins again
import CommonCrypto
import Foundation
func hex(_ b: some Sequence<UInt8>) -> String { return b.map { String(format: "%02x", $0) }.joined() }
let text = (0..<300).map { UInt8($0 * 7 & 255) }, key = (0..<64).map { UInt8(($0 * 5 + 1) & 255) }, iv = (0..<16).map { UInt8(200 - $0) }
var one: CCCryptorRef?, out = [UInt8](repeating: 0, count: 64), moved = 0
CCCryptorCreate(0, 0, 1, key, 16, iv, &one)
CCCryptorUpdate(one, text, 16, &out, 64, &moved)
for room in [16, 16, 15, 15, 16] { print(CCCryptorFinal(one, &out, room, &moved), moved, hex(out.prefix(16))) }
// Back, with little room
CCCryptorCreate(1, 0, 1, key, 16, iv, &one)
let sealed: [UInt8] = { var o = [UInt8](repeating: 0, count: 64), m = 0; CCCrypt(0, 0, 1, key, 16, iv, text, 20, &o, 64, &m); return Array(o.prefix(m)) }()
print(CCCryptorUpdate(one, sealed, 32, &out, 64, &moved), moved)
for room in [3, 15, 16, 16] { print(CCCryptorFinal(one, &out, room, &moved), moved, hex(out.prefix(4))) }
// RC4 begun again
CCCryptorCreate(0, 4, 0, key, 16, nil, &one)
print(CCCryptorUpdate(one, text, 8, &out, 64, &moved), hex(out.prefix(8)))
print(CCCryptorReset(one, nil), CCCryptorUpdate(one, text, 8, &out, 64, &moved), hex(out.prefix(8)))
// Without a place for how many
print(CCCrypt(0, 0, 1, key, 16, iv, text, 20, &out, 64, nil), hex(out.prefix(32)))
print(CCCryptorCreate(0, 0, 1, nil, 16, iv, &one), CCCrypt(0, 0, 1, nil, 16, iv, text, 20, &out, 64, &moved))
// In place, in one go and in parts
var here = text
print(CCCrypt(0, 0, 1, key, 16, iv, here, 200, &here, 300, &moved), moved, hex(here.prefix(208)) == hex({ var o = [UInt8](repeating: 0, count: 300), m = 0; CCCrypt(0, 0, 1, key, 16, iv, text, 200, &o, 300, &m); return o.prefix(m) }()))
// The counter goes over its end
CCCryptorCreateWithMode(0, 4, 0, 0, [UInt8](repeating: 255, count: 16), key, 16, nil, 0, 0, 2, &one)
print(CCCryptorUpdate(one, text, 40, &out, 64, &moved), hex(out.prefix(40)))
