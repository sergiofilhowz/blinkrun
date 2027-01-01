struct H { var all: [String] = [] }
extension H: RangeReplaceableCollection, RandomAccessCollection, MutableCollection {
    typealias Element = String
    typealias Index = Int
    var startIndex: Int { all.startIndex }
    var endIndex: Int { all.endIndex }
    subscript(i: Int) -> String { get { all[i] } set { all[i] = newValue } }
    mutating func replaceSubrange<C>(_ r: Range<Int>, with n: C) where C: Collection, Element == C.Element { all.replaceSubrange(r, with: n) }
}
var h = H(); h.append("a"); h.append("b"); h[0] = "c"
print(h.map { $0 }, h.index(after: 0), type(of: h.indices), h.last!)
struct Spot: Comparable { var n: Int; static func < (a: Spot, b: Spot) -> Bool { a.n < b.n } }
struct Own: RandomAccessCollection {
    var startIndex: Spot { Spot(n: 0) }
    var endIndex: Spot { Spot(n: 3) }
    func index(after i: Spot) -> Spot { Spot(n: i.n + 1) }
    func index(before i: Spot) -> Spot { Spot(n: i.n - 1) }
    subscript(i: Spot) -> Int { i.n * 2 }
}
print(type(of: Own().indices), Own().indices.count, Own().last!, type(of: Own()[...]))
struct Few: MutableCollection, BidirectionalCollection {
    var kept = [1, 2]
    var startIndex: Int { 0 }
    var endIndex: Int { 2 }
    func index(after i: Int) -> Int { i + 1 }
    func index(before i: Int) -> Int { i - 1 }
    subscript(i: Int) -> Int { get { kept[i] } set { kept[i] = newValue } }
}
print(type(of: Few().indices), type(of: Few()[...]))
