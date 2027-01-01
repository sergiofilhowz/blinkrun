// Several ranges as one set, what they are of, and the places of a slice
var s = RangeSet([1..<3, 5..<8, 2..<4, 10..<10]); print(s, s.ranges, s.isEmpty, s.ranges.count, s.contains(3), s.contains(4))
s.insert(contentsOf: 4..<5); print(s); s.remove(contentsOf: 2..<6); print(s, RangeSet<Int>(), RangeSet<Int>().ranges)
debugPrint(s, s.ranges); print(String(reflecting: s), s.ranges[0], s.ranges.first!.lowerBound)
let t = RangeSet(0..<7)
print(s.union(t), s.intersection(t), s.symmetricDifference(t), s.subtracting(t), t.subtracting(s), s.isSubset(of: t), s.isSuperset(of: t), s.isDisjoint(t), t.isStrictSuperset(of: RangeSet(1..<2)), t.isStrictSubset(of: t))
var u = t; u.formUnion(s); u.formIntersection(RangeSet(3..<7)); u.formSymmetricDifference(RangeSet(5..<9)); u.subtract(RangeSet(0..<4)); print(u, u == RangeSet([4..<5, 7..<9]), Set([u, u, t]).count)
var a = Array("abcdefgh")
let v = a.indices { "aeiou".contains($0) }; print(v, a.indices(of: "b"), a.indices(where: { _ in false }))
let part = a[v]; print(part.count, Array(part), part.map { $0 }, part.base.count, part.subranges, part.first!, part[part.index(after: part.startIndex)])
print(part == a[v], part.hashValue == a[v].hashValue)
let q = a[RangeSet([0..<2, 4..<6])]; print(q.map { $0 }, type(of: q)); print([1, 2, 3, 4][RangeSet([0..<1, 2..<4])].reduce(0, +)); print(q); debugPrint(q.startIndex); print(q.index(before: q.endIndex) > q.startIndex)
let went = a.moveSubranges(v, to: 3); print(String(a), went); a.removeSubranges(RangeSet([0..<2, 6..<8])); print(String(a))
var r = RangeSet<Int>(); print(r.insert(3, within: a), r.insert(3, within: a), r); r.remove(3, within: a); print(r, RangeSet([0, 2, 3], within: a))
var text = "one two three"; let spaces = text.indices(of: " "); print(text[spaces].count, spaces.ranges.count); text.removeSubranges(spaces); print(text)
// A slice has the places of what it is of
struct S: RandomAccessCollection, RangeReplaceableCollection, MutableCollection {
    var a: [UInt8] = []; var startIndex: Int { 0 }; var endIndex: Int { a.count }; subscript(i: Int) -> UInt8 { get { a[i] } set { a[i] = newValue } }
    init() {}; init(_ b: [UInt8]) { a = b }
    mutating func replaceSubrange<C: Collection>(_ r: Range<Int>, with c: C) where C.Element == UInt8 { a.replaceSubrange(r, with: c) }
}
extension Slice where Base == S {
    func units(_ u: UnsafeBufferPointer<UInt8>) -> Int { UnsafeBufferPointer(rebasing: u[indices]).count }
    func range() -> Range<Int> { return indices }
}
var whole = S([1, 2, 3, 4, 5]); var p = whole[1..<4]; print(p.range(), whole.a.withUnsafeBufferPointer { p.units($0) }, type(of: p), type(of: p.indices))
whole.removeSubrange(p.indices); print(whole.a)
p.append(9); p.insert(8, at: 1); print(Array(p), p.startIndex, p.endIndex, p.base.a); p.removeFirst(); p.removeLast(2); print(Array(p), p.startIndex, p.endIndex, p.base.a)
p.replaceSubrange(p.startIndex..<p.startIndex, with: [7, 7]); p += [6]; p.removeAll { $0 == 7 }; print(Array(p), p.startIndex, p.endIndex); let e = Slice<S>([1, 2]); print(Array(e), e.startIndex, Array(Slice<S>(repeating: 3, count: 2)), Slice<S>().isEmpty)
print(type(of: Array([1, 2].lazy.map { $0 }.dropFirst().indices)), type(of: CollectionOfOne(1).indices))
let any = AnyCollection([1, 2, 3]); print(any[any.startIndex..<any.endIndex].map { $0 })
