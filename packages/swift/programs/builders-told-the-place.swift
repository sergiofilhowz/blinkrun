// A builder's function with parameters that nobody gives: `#line` is that of the expression.
struct Place { var file: StaticString; var line: UInt }
@resultBuilder
struct Diagram {
    struct Component<T> { var component: T; var place: Place }
    static func buildExpression<S: Sequence>(_ e: S, file: StaticString = #file, line: UInt = #line) -> Component<S> { Component(component: e, place: Place(file: file, line: line)) }
    static func buildExpression(_ e: String, file: StaticString = #file, line: UInt = #line) -> Component<String> { Component(component: e, place: Place(file: file, line: line)) }
    static func buildPartialBlock(first: Component<String>) -> Component<[String]> { Component(component: [first.component + " \(first.place.line)"], place: first.place) }
    static func buildPartialBlock<S>(accumulated: Component<[String]>, next: Component<S>) -> Component<[String]> { Component(component: accumulated.component + ["\(next.component) \(next.place.line)"], place: next.place) }
    static func buildPartialBlock(accumulated: Component<[String]>, next: Component<String>, times: Int = 2) -> Component<[String]> { Component(component: accumulated.component + ["\(next.component) \(next.place.line) \(times)"], place: next.place) }
    static func buildFinalResult(_ c: Component<[String]>, mark: String = "!") -> [String] { c.component + [mark] }
}
func made(@Diagram _ b: () -> [String]) { print(b()) }
func buildersToldThePlace() {
    made {
        "a"
        [1, 2]
        "b"
    }
}
buildersToldThePlace()
