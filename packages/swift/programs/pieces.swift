// What lies side by side is copied as one piece, and it must be as if it weren't.
let a = (1...40).map { UInt8($0) }
var b = a; b += a; b += a[3..<6]; b.append(contentsOf: a[...]); print(b.count, b[38...45], b.suffix(3))
b += b; print(b.count, b[122], b[123], b[124])
var c = [Int](); c.append(contentsOf: [Int]()); print(c.isEmpty, c.count); c.append(contentsOf: 1...3); c += c; print(c)
let held = c; c.append(contentsOf: c.reversed()); print(held, c)
c.replaceSubrange(2..<4, with: [70, 71, 72]); c.replaceSubrange(0..<0, with: held[1...2]); c.replaceSubrange(3..<5, with: []); print(c)
print(a.withUnsafeBytes { Array($0[3..<6]) }, a.withUnsafeBytes { Array($0.dropFirst(38)) }, a.withUnsafeBufferPointer { Array($0[1...2]) })
print(Array("héllo".utf8.dropFirst(2)), Array(Slice(base: [5, 6, 7, 8], bounds: 1..<3)), Array([1, 2, 3, 4].reversed()[1...2]), [1.5, 2] + [3])
print(Slice(base: [5, 6, 7, 8], bounds: 1..<3).withContiguousStorageIfAvailable { ($0.count, $0[0]) } as Any, Slice(base: 1..<9, bounds: 2..<4).withContiguousStorageIfAvailable { $0.count } as Any)
final class One { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone", n) } }
do { var x = [One(1), One(2)]; x += x; x += [One(3)][...]; print(x.map(\.n)); x.replaceSubrange(0..<2, with: [One(4)]); print(x.map(\.n)) }
var words = ["a", "b"]; words += words[1...]; words.append(contentsOf: ["long enough to be somewhere else"]); let kept = words; words.removeAll(); print(kept)
var slice = a[10..<14]; slice.append(contentsOf: [1, 2]); slice[11] = 0; print(slice, slice.startIndex, a[11])
struct Empty {}; var none = [Empty(), Empty()]; none += none; print(none.count)
