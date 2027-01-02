// An `any P<X>` whose `X` is a type parameter
struct Wrapped<Upstream: Sequence> {
    struct Iterator<One>: IteratorProtocol {
        typealias Element = One
        var upstream: any IteratorProtocol<Element>
        mutating func next() -> One? { upstream.next() }
    }
    var of: Upstream
    func makeIterator() -> Iterator<Upstream.Element> { Iterator(upstream: of.makeIterator()) }
}
protocol Giving<Gift> { associatedtype Gift; func give() -> Gift; func all() -> [Gift]; mutating func take() -> Gift? }
struct Three: Giving { func give() -> Int { 3 }; func all() -> [Int] { [1, 2] }; mutating func take() -> Int? { 4 } }
struct Plain<One> {
    var up: any Giving<One>
    func give() -> One { up.give() }
    func all() -> [One] { up.all() }
    mutating func take() -> One? { up.take() }
    func kept() -> One { let x = up.give(); print(x); return x }
}
func whatIsInAnAnyOf() {
    var w = Wrapped(of: [1, 2]).makeIterator()
    print(w.next() as Any, w.next() as Any, w.next() as Any)
    var p = Plain<Int>(up: Three())
    print(p.give(), p.all(), p.take() as Any, p.kept())
}
whatIsInAnAnyOf()
