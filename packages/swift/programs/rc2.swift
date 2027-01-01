import CommonCrypto
func hex(_ b: [UInt8]) -> String { b.map { ($0 < 16 ? "0" : "") + String($0, radix: 16) }.joined() }
func crypt(_ op: Int, _ options: Int, _ key: [UInt8], _ iv: [UInt8], _ b: [UInt8]) -> (Int32, [UInt8]) {
    var out = [UInt8](repeating: 0, count: b.count + 8), n = 0
    let s = CCCrypt(CCOperation(op), CCAlgorithm(kCCAlgorithmRC2), CCOptions(options), key, key.count, iv, b, b.count, &out, out.count, &n)
    return (s, Array(out.prefix(n)))
}
let text = Array("The quick brown fox jumps over the lazy dog".utf8), iv: [UInt8] = [1, 2, 3, 4, 5, 6, 7, 8]
for n in [1, 5, 8, 16, 128] {
    let key = (0..<n).map { UInt8(truncatingIfNeeded: $0 * 7 + 1) }
    for o in [kCCOptionPKCS7Padding, kCCOptionPKCS7Padding | kCCOptionECBMode] {
        let (s, c) = crypt(kCCEncrypt, o, key, iv, text), (t, p) = crypt(kCCDecrypt, o, key, iv, c)
        print(n, o, s, hex(c), t, p == text)
    }
}
print(crypt(kCCEncrypt, 1, [], iv, text).0, crypt(kCCEncrypt, 1, Array(repeating: 1, count: 129), iv, text).0)
