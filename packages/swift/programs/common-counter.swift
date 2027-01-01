// How far CommonCrypto's counter counts, and which ways begin again
import CommonCrypto
import Foundation
func hex(_ b: some Sequence<UInt8>) -> String { return b.map { String(format: "%02x", $0) }.joined() }
let text = [UInt8](repeating: 0, count: 64), key = (0..<64).map { UInt8(($0 * 5 + 1) & 255) }
var out = text, moved = 0, one: CCCryptorRef?
for zeros in [4, 8, 12] {
    CCCrypt(0, 0, 2, key, 16, nil, [UInt8](repeating: 255, count: 16 - zeros) + [UInt8](repeating: 0, count: zeros), 16, &out, 64, &moved)
    print(zeros, hex(out.prefix(16)))
}
for (ones, size, alg) in [(16, 16, 0), (8, 16, 0), (4, 16, 0), (8, 8, 1), (4, 8, 1)] {
    CCCryptorCreateWithMode(0, 4, CCAlgorithm(alg), 0, [UInt8](repeating: 1, count: size - ones) + [UInt8](repeating: 255, count: ones), key, size, nil, 0, 0, 2, &one)
    CCCryptorUpdate(one, text, 48, &out, 64, &moved)
    print(ones, size, hex(out.prefix(48)))
}
// Begun again in each way
for mode in [1, 2, 3, 4, 7, 10] as [CCMode] {
    CCCryptorCreateWithMode(0, mode, 0, 0, key, key, 16, nil, 0, 0, 0, &one)
    CCCryptorUpdate(one, text, 32, &out, 64, &moved)
    let first = hex(out.prefix(32))
    let s = CCCryptorReset(one, key)
    CCCryptorUpdate(one, text, 32, &out, 64, &moved)
    print(mode, s, hex(out.prefix(32)) == first, CCCryptorReset(one, nil), CCCryptorUpdate(one, text, 32, &out, 64, &moved), hex(out.prefix(32)))
}
