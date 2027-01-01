// What a type's associated types are where only an extension of the protocol says it, by its `body`
protocol Parser<Input, Output> { associatedtype Input; associatedtype Output; associatedtype Body
  func parse(_ i: inout Input) throws -> Output
  @Build var body: Body { get } }
@resultBuilder enum Build { static func buildBlock<P: Parser>(_ p: P) -> P { p } }
extension Parser where Body == Never { var body: Body { fatalError() } }
extension Parser where Body: Parser, Body.Input == Input, Body.Output == Output { func parse(_ i: inout Body.Input) throws -> Body.Output { try body.parse(&i) } }
struct First: Parser { func parse(_ i: inout Substring) -> Character { i.removeFirst() } }
struct Two: Parser { var body: some Parser<Substring, Character> { First() } }
struct Back<P: Parser>: Parser { let p: P; init(@Build _ p: () -> P) { self.p = p() }; func parse(_ i: inout P.Input) throws -> P.Output { try p.parse(&i) } }
var t: Substring = "xyz"
print(try! Two().parse(&t), t)
let q: some Parser<Substring, Character> = Back { First() }
print(try! q.parse(&t), t)
func f() { let q: some Parser<Substring, Character> = Back { First() }; print(try! q.parse(&t), t) }
f()
// What a signature asks of `Self` and of what is around it
protocol Reads { associatedtype Out; func read() -> Out }
protocol Writes: Reads { func write(_ o: Out) }
protocol Turns { associatedtype A; associatedtype B; func turn(_ a: A) -> B }
enum Made { struct Map<U: Writes, D: Turns>: Reads where D.A == U.Out { let u: U; let d: D; func read() -> D.B { d.turn(u.read()) } } }
extension Reads {
    func map<C>(_ c: C) -> Made.Map<Self, C> { .init(u: self, d: c) }
    func map<O>(_ f: (Out) -> O) -> O { f(read()) }
}
struct One: Writes { func read() -> Int { 1 }; func write(_ o: Int) {} }
struct Second: Reads { func read() -> Int { 2 } }
struct Name: Turns { func turn(_ a: Int) -> String { "<\(a)>" } }
print(One().map(Name()).read(), One().map { $0 + 1 }, Second().map { $0 + 5 })
struct Twig<T> { let t: T; func sorted<U>(_ u: U) -> Dictionary<T, U> { [t: u] } }
print(Twig(t: 1).sorted("a"))
