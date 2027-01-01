// Result builders that have all from a protocol, `buildFinalResult` too, and by what their parts are
protocol Item { var n: Int { get } }
protocol Trailing: Item { var comma: Bool { get set } }
protocol ItemCollection: BidirectionalCollection, ExpressibleByArrayLiteral where Element: Item { init(_ x: [Element]) }
protocol ListBuilder {
    associatedtype FinalResult: ItemCollection
    typealias Expression = FinalResult.Element
    typealias Component = [Expression]
    static func buildBlock(_ components: Component...) -> Component
    static func buildExpression(_ expression: Expression) -> Component
    static func buildExpression(_ expression: some Sequence<Expression>) -> Component
    static func buildFinalResult(_ component: Component) -> FinalResult
}
extension ListBuilder {
    static func buildBlock(_ components: Component...) -> Component { components.flatMap { $0 } }
    static func buildExpression(_ expression: Expression) -> Component { [expression] }
    static func buildExpression(_ expression: some Sequence<Expression>) -> Component { .init(expression) }
    @_disfavoredOverload static func buildExpression(_ expression: FinalResult) -> Component { expression.map { $0 } }
    static func buildOptional(_ component: Component?) -> Component { component ?? [] }
    static func buildArray(_ components: [Component]) -> Component { components.flatMap { $0 } }
    static func buildFinalResult(_ component: Component) -> FinalResult { .init(component) }
}
extension ListBuilder where Expression: Trailing {
    static func buildFinalResult(_ component: Component) -> FinalResult {
        .init(component.enumerated().map { index, e in
            var e = e
            e.comma = index < component.endIndex - 1
            return e
        })
    }
}
struct Member: Item { var n: Int }
struct Arg: Trailing { var n: Int; var comma = false }
struct List<E: Item>: ItemCollection {
    var a: [E]
    init(_ x: [E]) { a = x }
    init(arrayLiteral: E...) { a = arrayLiteral }
    var startIndex: Int { 0 }
    var endIndex: Int { a.count }
    subscript(i: Int) -> E { a[i] }
    func index(after i: Int) -> Int { i + 1 }
    func index(before i: Int) -> Int { i - 1 }
}
@resultBuilder struct MembersBuilder: ListBuilder { typealias FinalResult = List<Member> }
@resultBuilder struct ArgsBuilder: ListBuilder { typealias FinalResult = List<Arg> }
func members(@MembersBuilder _ m: () throws -> List<Member>) rethrows -> [Int] { try m().map(\.n) }
func args(@ArgsBuilder _ m: () -> List<Arg>) -> [String] { m().map { "\($0.n)\($0.comma ? "," : "")" } }
func built(_ more: Bool) {
    print(members { Member(n: 1); if more { Member(n: 2) } })
    print(args { Arg(n: 1); Arg(n: 2); for i in 3...4 { Arg(n: i) } }, args { List([Arg(n: 7)]) }, args { [Arg(n: 8)] })
}
func buildersByAProtocol() { built(true); built(false) }
buildersByAProtocol()
