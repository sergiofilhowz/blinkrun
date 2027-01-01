// What is different between two collections, and what puts one into the other
import Foundation
func say<T>(_ d: CollectionDifference<T>) -> String { d.map { c in switch c { case .insert(let o, let e, let w): return "+\(o)\(e)\(w.map { "@\($0)" } ?? "")"; case .remove(let o, let e, let w): return "-\(o)\(e)\(w.map { "@\($0)" } ?? "")" } }.joined(separator: " ") }
func two(_ a: String, _ b: String) {
    let d = Array(b).difference(from: Array(a)), m = d.inferringMoves(), i = d.inverse()
    print(a, b, "|", say(d), "|", say(m), "|", say(i), "|", String(Array(a).applying(d)!) == b, String(Array(b).applying(i)!) == a, a.applying(b.difference(from: a)) == b)
}
two("", ""); two("", "ab"); two("ab", ""); two("abcabba", "cbabac"); two("abc", "abc"); two("abcd", "dabc"); two("kitten", "sitting"); two("abab", "baba"); two("xaxbxc", "abcx"); two("aaaa", "aa"); two("hello world", "world hello")
// Many pairs, as one number
nonisolated(unsafe) var seed: UInt64 = 7; func next(_ n: Int) -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int(seed >> 33) % n }
var hash: UInt64 = 1469598103934665603, kept = 0
for round in 0..<3000 {
    let letters = 2 + round % 5, a = (0..<next(14)).map { _ in next(letters) }, b = (0..<next(14)).map { _ in next(letters) }
    let d = b.difference(from: a), m = d.inferringMoves()
    for u in (say(d) + say(m)).utf8 { hash = (hash ^ UInt64(u)) &* 1099511628211 }
    if a.applying(d) == b, b.applying(d.inverse()) == a, a.applying(m) == b { kept += 1 }
}
print(hash, kept)
let d = [1, 2, 3, 5].difference(from: [1, 3, 4])
print(d.count, d.insertions.count, d.removals.count, d.isEmpty, d.first!, d[d.index(after: d.startIndex)], d == d.inverse().inverse(), d.hashValue == d.inverse().inverse().hashValue)
print([1].applying(d) as Any, [1, 3].applying(d) as Any, [7, 8, 9].applying(d) as Any, [7, 8, 9, 10].applying(d) as Any, ([] as [Int]).applying(d) as Any)
typealias C = CollectionDifference<String>.Change
func made(_ c: [C]) { print(CollectionDifference(c).map { say($0) } as Any) }
made([.insert(offset: 2, element: "c", associatedWith: nil), .insert(offset: 0, element: "a", associatedWith: nil), .remove(offset: 3, element: "x", associatedWith: nil), .remove(offset: 1, element: "y", associatedWith: nil)])
made([.insert(offset: 2, element: "c", associatedWith: nil), .insert(offset: 2, element: "a", associatedWith: nil)]); made([.remove(offset: 2, element: "c", associatedWith: nil), .remove(offset: 2, element: "a", associatedWith: nil)])
made([.insert(offset: -1, element: "c", associatedWith: nil)]); made([.insert(offset: 0, element: "c", associatedWith: 1)]); made([.insert(offset: 0, element: "c", associatedWith: 1), .remove(offset: 1, element: "c", associatedWith: 0)]); made([.insert(offset: 0, element: "c", associatedWith: 1), .remove(offset: 1, element: "d", associatedWith: 2)]); made([.insert(offset: 0, element: "c", associatedWith: 1), .remove(offset: 1, element: "c", associatedWith: nil)])
let coder = JSONEncoder(); coder.outputFormatting = .sortedKeys
let text = String(data: try coder.encode(["a", "c"].difference(from: ["b", "a"]).inferringMoves()), encoding: .utf8)!; print(text)
print(say(try JSONDecoder().decode(CollectionDifference<String>.self, from: Data(text.utf8))))
print(say("héllo".difference(from: "hello") { $0 == $1 }), say([1.5, 2].difference(from: [1, 2]) { Int($0) == Int($1) }))
let long = (0..<20000).map { $0 }, other = long.filter { $0 % 1000 != 7 } + [5]; let big = other.difference(from: long); print(big.count, big.removals.count, long.applying(big) == other)
