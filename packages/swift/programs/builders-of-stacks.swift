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
