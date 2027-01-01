// Lists compared, and texts repeated, many bytes at a time: what is equal stays what it was
let a: [UInt16] = Array(0..<300), f: [Double] = [0, 1, .nan], z: [Double] = [0.0], m: [Double] = [-0.0]
struct Odd: Equatable { var n: UInt8; static func == (a: Odd, b: Odd) -> Bool { a.n & 1 == b.n & 1 } }
enum Side: Equatable { case left, right }
func all<T: Equatable>(_ x: [T], _ y: [T]) -> [Bool] { [x == y, x.elementsEqual(y), x.starts(with: y), x[...] == y[...], x.dropFirst() == y.dropFirst(), x.elementsEqual(y.lazy.map { $0 }), x.elementsEqual(Set([0]).isEmpty ? [] : y)] }
print(all(a, Array(0..<300)), all(a, Array(0..<299)), all(a, []), all([UInt16](), []), all(a, Array(1..<301)))
print(all(f, f), all([Double.nan], [Double.nan]), all(z, m), all([Float(0)], [-0]), all([Odd(n: 1)], [Odd(n: 3)]), all([Side.left], [.left]), all([true, false], [true, true]))
print(all([Int8(-1)], [-1]), all([Int?.some(1), nil], [1, nil]), all([1 as Int64, 2], [1, 3]), all(["a", "é"], ["a", "e\u{301}"]), all([[1, 2]], [[1, 2]]))
print("abc".utf8.elementsEqual([97, 98, 99]), "abcd".utf8.starts(with: "abc".utf8), "ab".utf8.starts(with: "abc".utf8), "abc".utf16.elementsEqual("abc".utf16), [1, 2, 3].starts(with: 1...2), (1...3).elementsEqual([1, 2, 3]), [UInt8]("é".utf8) == Array("é".utf8), "abc".utf8.starts(with: []))
a.withUnsafeBufferPointer { print($0.elementsEqual(a), $0.starts(with: a[..<5])) }
for n in [0, 1, 2, 3, 7, 15, 16, 17, 100, 5000, 9999] {
    let s = String(repeating: "ab", count: n), t = String(repeating: "é\u{1F44D}", count: n), c = String(repeating: "x" as Character, count: n)
    print(n, s.count, s.utf8.count, s.hasSuffix(n == 0 ? "" : "abab".suffix(min(n, 2) * 2)), s == Array(repeating: "ab", count: n).joined(), t.count, t.utf8.count, t == (0..<n).map { _ in "é\u{1F44D}" }.joined(), c.utf8.allSatisfy { $0 == 120 }, c.count)
}
var s = String(repeating: "abc", count: 3000), u = s; s.append("d"); u += "e"; print(s.utf8.count, s.last!, u.last!, String(repeating: "", count: 9).isEmpty)
