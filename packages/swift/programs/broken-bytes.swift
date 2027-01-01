// Long texts made of bytes, whole and broken, with what is wrong beside each place where a part that is looked at begins
import Foundation
let odd: [[UInt8]] = [[0x80], [0xC0, 0x80], [0xC2], [0xC3, 0x41], [0xE0, 0x80, 0x80], [0xE0, 0x9F, 0xBF], [0xED, 0xA0, 0x80], [0xEF, 0xBF], [0xF0, 0x8F, 0xBF, 0xBF], [0xF0, 0x9F, 0x98], [0xF4, 0x90, 0x80, 0x80], [0xF5, 0x80, 0x80, 0x80], [0xFF], [0xC3, 0xA9, 0xA9]]
let good: [String] = ["\u{7F}", "é", "\u{7FF}", "\u{800}", "日", "\u{FFFF}", "\u{10000}", "😀", "\u{10FFFF}", "e\u{301}"]
func sum(_ s: String) -> UInt64 { s.utf8.reduce(5381) { $0 &* 33 &+ UInt64($1) } }
var bad = 0, all: UInt64 = 0
for fill in ["a", "é", "日", "😀"] {
    for at in [0, 1, 13, 14, 15, 16, 17, 29, 31, 32, 33, 63, 64, 32765, 32766, 32767, 32768, 32769, 65535] {
        // So many bytes before, the last of them ASCII where the letters don't fit
        let before = Array(String(repeating: fill, count: at / fill.utf8.count).utf8) + [UInt8](repeating: 98, count: at % fill.utf8.count)
        for (i, one) in odd.enumerated() {
            let bytes = before + one + Array(repeating: 99, count: i * 3)
            if String(validating: bytes, as: UTF8.self) != nil || String(data: Data(bytes), encoding: .utf8) != nil { bad += 1; print("taken", fill, at, one) }
            let s = String(decoding: bytes, as: UTF8.self)
            all = all &* 31 &+ sum(s)
            if at == 16 && fill == "é" { print(one.map { String($0, radix: 16) }, s.unicodeScalars.count, s.utf8.count, s.suffix(3 + i * 3).prefix(4)) }
        }
        for one in good {
            let bytes = before + Array(one.utf8) + [100]
            guard let s = String(validating: bytes, as: UTF8.self), let d = String(data: Data(bytes), encoding: .utf8), s == d, s == String(decoding: bytes, as: UTF8.self) else { bad += 1; print("refused", fill, at, one); continue }
            if Array(s.utf8) != bytes || s.utf8.last != 100 || s.unicodeScalars.count != before.filter({ $0 & 0xC0 != 0x80 }).count + one.unicodeScalars.count + 1 { bad += 1; print("other", fill, at, one) }
            all = all &* 31 &+ sum(s + "x")
        }
    }
}
print(bad, all)
var built = ""; for i in 0..<5000 { built += i % 7 == 0 ? "ção" : "abc" }; let whole = Data(built.utf8)
print(built.count, whole.count, String(data: whole.prefix(whole.count - 1), encoding: .utf8)?.count ?? -1, String(data: whole.dropFirst(1), encoding: .utf8) == nil, String(data: whole + [0xE3, 0x81], encoding: .utf8) == nil)
print(String(cString: [72, 105, 0xE9, 0] as [UInt8]).unicodeScalars.map { $0.value }, String(validatingUTF8: [72, -61, -87, 0]) ?? "nil", String(validatingUTF8: [72, -61, 0]) ?? "nil")
