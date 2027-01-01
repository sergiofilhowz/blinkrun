// What a type that a function gives asks of its arguments goes without saying, and a literal is what the other argument says it is.
struct Chain<A: Sequence, B: Sequence> where A.Element == B.Element { let a: A, b: B }
extension Chain: Sequence {
    func makeIterator() -> AnyIterator<A.Element> {
        var x = a.makeIterator(), y = b.makeIterator()
        return AnyIterator { x.next() ?? y.next() }
    }
}
func chain<A, B>(_ a: A, _ b: B) -> Chain<A, B> { Chain(a: a, b: b) }
print(Array(chain([1, 2], 3...4)), Array(chain("ab", ["c"])))

func same<A: Sequence, B: Sequence>(_ a: @autoclosure () -> A, _ b: @autoclosure () -> B) -> Bool where A.Element: Equatable, A.Element == B.Element { Array(a()) == Array(b()) }
let all = [1, 2, 3, 4, 5]
let parts = [all[0..<2], all[2...]]
print(same(parts, [[1, 2], [3, 4, 5]]), same([[1, 2], [3, 4, 5]], parts), same(parts.reversed(), [[3, 4, 5], [1, 2]]), same(parts, []))

// What its parts are is told by the `subscript` that takes a range, and what it has by the one that takes an `Index`.
struct Pairs<Base: Collection>: Collection {
    typealias Element = (index: Base.Index, element: Base.Element)
    let base: Base
    var startIndex: Base.Index { base.startIndex }
    var endIndex: Base.Index { base.endIndex }
    subscript(at: Base.Index) -> Element { (index: at, element: base[at]) }
    func index(after i: Base.Index) -> Base.Index { base.index(after: i) }
}
extension Collection {
    func pairs() -> Pairs<Self> { Pairs(base: self) }
    func starts(where isStart: (Element, Element) -> Bool) -> [Index] {
        guard var before = first else { return [] }
        var out = [startIndex]
        for (index, element) in pairs().dropFirst() {
            if isStart(before, element) { out.append(index) }
            before = element
        }
        return out
    }
}
print([1, 2, 5, 6, 9].starts { $1 - $0 > 1 }, type(of: [1].pairs().dropFirst()))
