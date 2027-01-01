protocol Shape { var name: String { get set }; var sides: Int { get set }; mutating func grow(); subscript(i: Int) -> Int { get set } }
struct Big: Shape {
    var name = "big", sides = 4, list = [1, 2, 3], other: AnyObject? = nil
    mutating func grow() { sides += 1; list.append(sides) }
    subscript(i: Int) -> Int { get { list[i] } set { list[i] = newValue } }
}
struct Listed: Shape {
    var list = ["a", "b"]
    var name: String { get { list[0] } set { list[0] = newValue } }
    var sides: Int { get { list.count } set { while list.count < newValue { list.append("x") } } }
    mutating func grow() { list.append("g") }
    subscript(i: Int) -> Int { get { list[i].count } set { list[i] = String(repeating: "z", count: newValue) } }
}
struct Small: Shape {
    var sides = 1
    var name: String { get { "s\(sides)" } set { sides = newValue.count } }
    mutating func grow() { sides += 1 }
    subscript(i: Int) -> Int { get { sides } set { sides = newValue } }
}
final class Kind: Shape { var name = "k", sides = 9; func grow() { sides += 1 }; subscript(i: Int) -> Int { get { i } set { sides = newValue } } }
func twice<S: Shape>(_ s: inout S) { s.grow(); s[0] = 7; s.name += "!" }
func all(_ make: () -> any Shape) {
    var a = make()
    let before = a
    a.grow(); a.sides += 2; a.name = "new"; a[1] = 5
    print(a, before)
    var many: [any Shape] = [a, a, make()]
    many[0].grow(); many[0].name += "?"; many[2][0] = 3
    twice(&many[1])
    for i in many.indices { many[i].sides += i }
    print(many)
    var table = ["x": a]
    table["x"]?.grow(); table["x"]?.name = "t"
    print(table, a)
    var maybe: (any Shape)? = a
    maybe?.grow(); maybe?[0] = 2
    print(maybe as Any, a)
}
all { Big() }; all { Listed() }; all { Small() }
var k: any Shape = Kind(); k.grow(); twice(&k); print(k.sides, k.name)
