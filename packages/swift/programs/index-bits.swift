// What an index of a string is made of, and what it is between.
var s = "abcé👨‍👩‍👧x"
func bits(_ i: String.Index) -> UInt64 { unsafeBitCast(i, to: UInt64.self) }
print(s.utf8.indices.map { bits($0) >> 16 })
let second = s.utf16.index(s.utf16.startIndex, offsetBy: 5)
print(bits(second) >> 16, bits(second) >> 14 & 3, second > s.index(s.startIndex, offsetBy: 4), s.utf16[second])
print(bits(s.startIndex) & 1, bits(s.index(after: s.startIndex)) & 1)

// Half a pair of UTF-16 can be where a part begins and ends.
let halves = s.utf16[second...]
print(halves.count, halves.first!, Array(s.utf16[..<second]).count, s.utf16[..<second].last!)
print(s.utf16[second..<s.utf16.index(after: second)].map { $0 })

// A place within a character counts as where it begins.
let within = s.utf8.index(s.startIndex, offsetBy: 9)
print(s.distance(from: s.startIndex, to: within), s.index(after: within) == s.index(s.startIndex, offsetBy: 5), s.index(before: within) == s.index(s.startIndex, offsetBy: 3))

// The views of a substring are its own.
let part = s.dropFirst(3)
print(type(of: part.utf8), type(of: part.unicodeScalars), type(of: s.utf8[...]))
print(String(part.unicodeScalars.prefix(1)), String(part.utf8.prefix(2)) as String?, String(part.utf16.dropFirst(9)) as String? ?? "nil")
for scalar in ["x", "é", "👩"] as [Unicode.Scalar] { print(Array(scalar.utf8), Array(scalar.utf16)) }
