// A builder that is generic in what it builds: what is in the closure says which one it is, as with Network's stacks of protocols
protocol Opts { associatedtype Below }
protocol One: Opts {}
struct IP: Opts { typealias Below = Never }
@resultBuilder struct StackBuilder<App: Opts, each P: Opts> { static func buildBlock(_ a: App, _ b: repeat each P) -> (App, repeat each P) { (a, repeat each b) } }
struct TCP: One { typealias Below = IP; var n = 0; init() {}; init(@StackBuilder<IP> _ b: () -> IP) { _ = b(); n = 1 } }
struct TLS: One { typealias Below = TCP; var t: TCP; init() { t = TCP() }; init(@StackBuilder<TCP> _ b: () -> TCP) { t = b() } }
final class Conn<A: Opts> {
    let a: A
    init(@StackBuilder<A> using b: () -> A) { a = b() }
}
let c = Conn { TLS { TCP { IP() } } }
print(type(of: c), c.a.t.n)
let d = Conn { TCP() }
print(type(of: d))
func two<A: Opts, B: Opts>(@StackBuilder<A, B> _ b: () -> (A, B)) -> (A, B) { b() }
let e = two { TLS(); TCP { IP() } }
print(type(of: e), e.1.n)

// How many there are below the first says the block too: none, one, or more.
struct Params<Top: Opts, each P: Opts> {
    let top: Top
    init(@StackBuilder<Top, repeat each P> _ b: () -> (Top, repeat each P)) { top = b().0 }
    static func parameters(@StackBuilder<Top, repeat each P> _ b: () -> (Top, repeat each P)) -> Params<Top, repeat each P> { .init(b) }
    func again() -> Self { self }
    var count: Int { var n = 1; for _ in repeat (each P).self { n += 1 }; return n }
}
func top<A: Opts, each B: Opts>(@StackBuilder<A, repeat each B> _ b: () -> (A, repeat each B)) -> A { b().0 }
let onTop = Params.parameters { TLS { TCP() } }.again().top
print(Params { TCP() }.count, Params.parameters { TLS(); TCP { IP() }; IP() }.again().count, type(of: onTop))
let t1 = top { TCP() }, t2 = top { IP(); TCP(); TLS() }
print(type(of: t1), type(of: t2))
@resultBuilder struct Line { static func buildBlock(_ a: String, _ b: Int...) -> String { "\(a) \(b)" } }
func line(@Line _ b: () -> String) -> String { b() }
print(line { "x"; 1; 2; 3 }, line { "y" })
func first<A, each B>(_ b: () -> (A, repeat each B)) -> A { b().0 }
print(first { 5 }, first { ("a", 1) }, first { ((1, 2), "x") })
