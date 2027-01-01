// Characters that are the same as one of ASCII although their bytes aren't, in what looks through the bytes
import Foundation
let long = String(repeating: "x", count: 20)
let texts = ["a\u{37E}b;c" + long, "1\u{212A}2K3" + long, "p\u{1FEF}q`r" + long, "a\u{37E}b;c", "r\r\ns\nt\rv" + long, "e\u{301}e\u{E9}e" + long]
let seps: [Character] = [";", "K", "`", "\n", "\r\n", "e", "\u{E9}", "\u{212A}", "\u{37E}"]
func show(_ xs: [Substring]) -> String { xs.map { "\($0.utf8.count)" }.joined(separator: ",") }
for t in texts {
    print(seps.map { show(t.split(separator: $0)) })
    print(seps.map { show(t.split(separator: String($0))) })
    print(seps.map { s in "\(t.contains(s)) \(t.contains(String(s))) \(t.firstIndex(of: s).map { t.utf8.distance(from: t.startIndex, to: $0) } ?? -1) \(t.lastIndex(of: s).map { t.utf8.distance(from: t.startIndex, to: $0) } ?? -1)" })
    print(seps.map { t.ranges(of: String($0)).count }, seps.map { t.replacing(String($0), with: "--").utf8.count }, seps.map { t.components(separatedBy: String($0)).count }, seps.map { t.replacingOccurrences(of: String($0), with: "--").utf8.count })
    print(seps.map { s in t.firstRange(of: String(s)).map { "\(t.utf8.distance(from: t.startIndex, to: $0.lowerBound))+\(t[$0].utf8.count)" } ?? "-" }, seps.map { t.hasPrefix("a" + String($0)) })
}
print("a\u{37E}b".split(separator: ";", maxSplits: 0).count, ("a\u{37E}b" as Substring).split(separator: ";").count, "k,,k,".split(separator: ",", omittingEmptySubsequences: false).count, "abab".ranges(of: "").count, "".ranges(of: "").count, "".split(separator: ",").count, "aaa".ranges(of: "aa").count, "abc".split(separator: "").count)
let u = "a;b\u{37E}c;d\u{37E}", k = "\u{212A}ova K k \u{212A}", g = "`x\u{1FEF}"
func at(_ s: String, _ r: Range<String.Index>?) -> String { r.map { "\(s.utf8.distance(from: s.startIndex, to: $0.lowerBound))+\(s[$0].utf8.count)" } ?? "-" }
let ways: [String.CompareOptions] = [[], .backwards, .anchored, [.anchored, .backwards], .literal, [.literal, .backwards], .caseInsensitive, [.caseInsensitive, .backwards], [.caseInsensitive, .anchored], .diacriticInsensitive]
for (s, w) in [(u, ";"), (u, "\u{37E}"), (k, "K"), (k, "k"), (k, "Kova"), (k, "kova"), (k, "\u{212A}"), (g, "`"), (g, "x`"), (g, "\u{1FEF}")] { print(w, ways.map { at(s, s.range(of: w, options: $0)) }) }
for (s, w) in [(u, ";"), (k, "K"), (k, "k")] { print(w, ways.map { s.replacingOccurrences(of: w, with: "<>", options: $0) }) }
var from = u.startIndex; while let r = u.range(of: ";", range: from..<u.endIndex) { print(at(u, r), terminator: " "); from = r.upperBound }
print(u.range(of: ";", range: u.index(u.startIndex, offsetBy: 2)..<u.index(u.startIndex, offsetBy: 3)) == nil, u.components(separatedBy: ";"), (u as NSString).range(of: ";", options: .backwards), (k as NSString).components(separatedBy: "K"))
