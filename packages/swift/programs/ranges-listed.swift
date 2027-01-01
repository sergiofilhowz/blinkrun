// Many ranges in one list, each of them given to a subscript that is there for several kinds of ranges: what they are is known at
// once, and not after all ways were tried with all others.
let v = Array("0123456789abcdef"), w = 2
print([v[0..<2], v[2..<4], v[4..<6], v[6..<8], v[8..<10], v[10..<12], v[12..<14], v[14..<16], v[0..<2], v[2..<4], v[4..<6], v[6..<8]].map { String($0) }.joined(separator: "-") + "!")
print([v[0...2], v[2...4], v[4...6], v[6...8], v[8...10], v[10...12], v[12...14], v[13...15], v[0...2], v[2...4]].map { String($0) }.joined(separator: "-") + "!")
print([v[9...], v[10...], v[11...], v[12...], v[13...], v[14...], v[15...], v[9...], v[10...], v[11...]].map { String($0) }.joined(separator: "-") + "!")
print([v[..<w], v[...w], v[w..<w + 2], v[w...w + 2], v[(w * 2)...], v[...], v[..<w], v[...w]].map { String($0) }.joined(separator: "-") + "!")
// What the ends are is still said by others.
let d: [ClosedRange<Double>] = [0...1, 0.5...2, 1...3], c: Set<Character> = ["a", "z"]
print(d.map(\.upperBound), (0x41...0x5A).contains(UInt8(66)), ("a"..."f").contains("c"), c.filter { ("a"..."m").contains($0) }, [0..<3, 1..<4].map(\.count), (0...1.5).upperBound)
for (i, r) in zip(0..., ["x", "y"]) { print(i, r, terminator: " ") }
print((0..<3).map { Double($0) / 2 }, type(of: 1..<2), type(of: 1...2.5))
