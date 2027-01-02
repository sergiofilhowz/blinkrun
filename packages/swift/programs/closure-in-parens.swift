// A closure in parentheses is built by the parameter's result builder as one without them is, and an
// extension of a type that only its use says what it is
@resultBuilder struct Words {
    static func buildBlock(_ parts: String...) -> String { parts.joined(separator: " ") }
}
func say(@Words _ a: () -> String, @Words end: () -> String) -> String { a() + "." + end() }
print(say({ "one"; "two" }, end: ({ "three"; "four" })))
print(say(({ "one" }), end: (({ }))) + "|")

struct All: Sequence {
    let own: [Int]
    func makeIterator() -> IndexingIterator<[Int]> { own.makeIterator() }
}
extension IndexingIterator where Elements == [Int] { mutating func second() -> Element? { _ = next(); return next() } }
var i = All(own: [4, 5, 6]).makeIterator()
print(i.second() ?? 0)

struct Shape { static func tag(_ n: Int?, _ m: (any Sequence)?) -> Int { n ?? (m == nil ? 1 : 2) } }
print(Shape.tag(nil, All(own: [])), Shape.tag(nil, nil))
