// Types written with less than all: nested ones with arguments in brackets, another name for one of
// a module, parts of a tuple that what is given fills in, and what a nested type asks of what it takes
struct E: Error {}
enum Subs {
    enum Comp<F: Error> { case failed(F), done }
    struct Pair<A, B> { var a: A; var b: B; init(_ a: A, _ b: B) { self.a = a; self.b = b } }
}
var all = [Subs.Comp<E>]()
all.append(.done)
all.append(.failed(E()))
print(all.count, all)
let names = [String: Subs.Comp<Never>]()
print(names.isEmpty, [Subs.Comp<E>](repeating: .done, count: 2).count, Subs.Comp<E>?.none as Any)

protocol Parser<Input, Output> { associatedtype Input; associatedtype Output; func parse(_ i: inout Input) throws -> Output }
enum Parsers {
    struct Many<P: Parser>: Parser {
        let p: P
        func parse(_ i: inout P.Input) throws -> [P.Output] { [try p.parse(&i), try p.parse(&i)] }
    }
}
struct First: Parser { func parse(_ i: inout Substring) throws -> Character { if i.isEmpty { throw E() }; return i.removeFirst() } }
enum Maker<Input, Output> {
    static func twice<P>(_ p: P) -> Parsers.Many<P> where P.Input == Input, P.Output == Output { .init(p: p) }
}
var text: Substring = "abc"
print(try! Maker.twice(First()).parse(&text), text)

struct Box<T> {
    struct Source { var left: Int }
    var value: T
    static func make(_ value: T) -> (Box<T>, Source) { (Box(value: value), Source(left: 3)) }
}
let (box, source): (Box?, Box.Source) = Box.make("x")
print(box?.value ?? "none", source.left)
