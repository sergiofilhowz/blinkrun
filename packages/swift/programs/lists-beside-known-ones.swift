// A literal of a list beside something whose type is known, and lists that go where wider ones are asked for
struct Leaf: Hashable { var a: Int; init?(some a: Int) { self.a = a; if a < 0 { return nil } }; init(_ a: Int) { self.a = a } }
class Above {}
class Below: Above {}
protocol Held { var text: String { get } }
extension Int: Held { var text: String { "\(self)" } }
extension String: Held { var text: String { self } }
struct Given: Equatable, ExpressibleByArrayLiteral {
    var n: Int
    init(arrayLiteral all: (any Held)?...) { n = all.count }
    init(n: Int) { self.n = n }
}
func sameLists<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T) { do { print(try a() == b(), T.self) } catch {} }
func oneType<T>(_ a: T, _ b: T) { print(T.self) }
func givenTo<V: Held>(_ v: V, _ n: Int) { sameLists(Given(n: 1), [n]); sameLists(Given(n: 1), [v]); sameLists(Given(n: 1), [nil, v]); sameLists(Given(n: 1), []) }
func pairsOf(_ a: some Collection<(key: String, value: any Held)>) -> String { a.map { $0.key + $0.value.text }.joined() }
func countOf<S: Sequence>(_ a: S) -> Int where S.Element == (key: String, value: Any) { a.underestimatedCount }
func sameOf<A: Sequence, B: Sequence>(_ a: @autoclosure () -> A, _ b: @autoclosure () -> B) where A.Element: Equatable, A.Element == B.Element { print(a().elementsEqual(b()), B.self) }
func listsBeside() {
    let parts = [[3, 4][...], [1][...]]
    sameOf(parts.reversed(), [[1], [3, 4]]); sameOf(parts, [[3, 4]]); sameOf([[4, 3], [1]], parts.map { $0.reversed() })
    let set: Set<Leaf> = [Leaf(1)], list = [Leaf(1)], none: Leaf? = nil
    sameLists(set, [Leaf(some: 1), Leaf(1)]); sameLists(list, [Leaf(some: 1)]); sameLists(list, [Leaf(some: -1), nil])
    sameLists(set, [Leaf(1)]); sameLists([Leaf(some: 2)], list); sameLists(list, []); sameLists(list, [none])
    let b = [Below()]
    oneType([Below()], [Above()]); oneType(b, [Above()]); oneType([1], [nil, 2]); oneType(b, [1, 2] as [Any])
    oneType(["a"], ["a"].map { Optional($0) }); oneType(Set([1]), Set([Optional(1)]))
    givenTo("s", 3)
    sameLists(Given(n: 2), ["a", 1]); sameLists(Given(n: 2), ["a", nil])
    let d = ["a": 2], x = 5
    print(pairsOf(["a": 2] as [String: Int]), pairsOf(d), countOf(d), countOf(["x": "y"] as [String: String]), pairsOf(["a": x]), pairsOf(["b": "c"]))
}
listsBeside()
