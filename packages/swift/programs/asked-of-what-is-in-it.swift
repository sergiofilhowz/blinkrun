// What a type is made of is asked for what the type is asked for, and a parameter that has the name of
// an associated type is it only where nothing else says it.
protocol Said { var word: String { get } }
struct One: Said { var word: String { "one" } }
struct Two: Said { var word: String { "two" } }
enum Either<A, B> { case a(A), b(B) }
extension Either: Said where A: Said, B: Said {
    var word: String { switch self { case .a(let x): x.word; case .b(let x): x.word } }
}
extension Optional: Said where Wrapped: Said { var word: String { map(\.word) ?? "none" } }
func ask<T: Said>(_ t: T) -> String { t.word }
struct Holder<Content: Said> {
    let content: () -> Content
    init<A, B>(_ a: @escaping () -> A, _ b: @escaping () -> B, _ first: Bool) where Content == Either<A, B> {
        print(ask(a()), ask(b()), a().word)
        content = { first ? .a(a()) : .b(b()) }
    }
    init<A>(only a: @escaping () -> A) where Content == A? { print(ask(a())); content = { a() } }
}

protocol Step {
    associatedtype Body
    func run(_ n: inout Int)
    var body: Body { get }
}
extension Step where Body == Never { var body: Body { fatalError("none") } }
extension Step where Body: Step { func run(_ n: inout Int) { body.run(&n) } }
extension Never: Step { typealias Body = Never; var body: Never { fatalError() } }
struct Add: Step { func run(_ n: inout Int) { n += 1 } }
struct Then<Base: Step, Body: Step>: Step {
    let base: Base, next: () -> Body
    func run(_ n: inout Int) { base.run(&n); next().run(&n) }
}
struct Both: Step { var body: some Step { Then(base: Add()) { Add() } } }
func kind<S: Step>(_ s: S) -> String { "\(S.Body.self)" }

struct Stack<E> { var all: [E] = [] }
class Way<R, V> { let name: String; init(_ n: String) { name = n } }
final class Through<R, V>: Way<R, V> {}
struct Scope<R, V> {
    let said: String
    init(_ w: Way<R, V?>) { said = "one of \(w.name)" }
    init(_ w: Way<R, Stack<V>>) { said = "many of \(w.name)" }
}
func askedOfWhatIsInIt() {
    print(Holder({ One() }, { Two() }, true).content().word, Holder(only: { Two() }).content().word)
    var n = 0
    Both().run(&n)
    print(n, kind(Add()), kind(Then(base: Add()) { Add() }))
    print(Scope(Through<Int, Stack<String>>("rows")).said, Scope(Through<Int, String?>("row")).said)
}
askedOfWhatIsInIt()
