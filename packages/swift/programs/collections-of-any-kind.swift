func anyCollections() {
    let a = AnyCollection("héllo"), b = AnyBidirectionalCollection([1, 2, 3]), c = AnyRandomAccessCollection(0..<5)
    var at = a.startIndex; a.formIndex(after: &at)
    print(a[at], a.count, a.distance(from: a.startIndex, to: a.endIndex), a.startIndex < at, a.startIndex == at, type(of: at))
    print(Array(b.reversed()), b.last as Any, b[b.index(before: b.endIndex)], b.dropFirst().count)
    print(c[c.index(c.startIndex, offsetBy: 3)], c.suffix(2).map { $0 * 2 }, c.firstIndex(of: 4).map { c[$0] } as Any)
    print(AnyIndex(3) < AnyIndex(4), AnyIndex("a") == AnyIndex("a"), AnyIndex(3) == AnyIndex(4))
    print(Array(a.indices).count, String(a.prefix(2)), a.isEmpty, AnyCollection<Int>([]).isEmpty)
    let d: AnyCollection<Int> = AnyCollection(b), e: AnySequence<Int> = AnySequence(c)
    print(AnyBidirectionalCollection(AnyCollection([1])) == nil, AnyRandomAccessCollection(d) == nil, AnyRandomAccessCollection(AnyBidirectionalCollection(c)) == nil, AnyBidirectionalCollection(AnyCollection(c)) == nil)
    print(Array(d), Array(e), AnyBidirectionalCollection(d).map { Array($0) } as Any)
}
anyCollections()
