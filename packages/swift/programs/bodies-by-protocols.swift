// An associated type that the extension of a protocol says, beside a type parameter of the same name
protocol Red<State, Action> {
    associatedtype State; associatedtype Action; associatedtype Body
    func run(_ s: inout State, _ a: Action)
    var body: Body { get }
}
extension Red where Body == Never { var body: Body { fatalError("none") } }
extension Red where Body: Red<State, Action> { func run(_ s: inout Body.State, _ a: Body.Action) { body.run(&s, a) } }
struct OnChange<Base: Red, Value, Body: Red>: Red where Base.State == Body.State, Base.Action == Body.Action {
    let base: Base, then: (Value) -> Body, v: Value
    func run(_ s: inout Base.State, _ a: Base.Action) { base.run(&s, a); then(v).run(&s, a) }
}
struct Add: Red { func run(_ s: inout Int, _ a: Int) { s += a } }
struct Twice: Red { var body: some Red<Int, Int> { OnChange(base: Add(), then: { _ in Add() }, v: 1) } }
struct Wrap<Body: Red>: Red { typealias State = Body.State; typealias Action = Body.Action; var body: Body }
var s = 1
Twice().run(&s, 5); print(s)
Wrap(body: Twice()).run(&s, 2); print(s)
