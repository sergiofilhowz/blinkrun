// What is declared in a class, named by way of `Self` in an expression: `[Self.Inner]()`
class Base {
    struct Inner { var a = 1 }
    enum Kind: String, CaseIterable { case one, two }
    typealias Number = Int
    class var name: String { "base" }
    func all() -> [String] {
        var inner = [Self.Inner]()
        inner.append(Self.Inner(a: 2))
        let table = [Self.Kind: Self.Number]()
        let numbers = [Self.Number](repeating: 3, count: 2)
        return ["\(inner.map(\.a))", "\(table)", "\(numbers)", "\([Self.Inner].self)", "\(Self.Kind.allCases.map(\.rawValue))", Self.Kind.two.rawValue, Self.name, "\(Self.self)"]
    }
}
class Below: Base { override class var name: String { "below" } }
print(Base().all())
print(Below().all())
