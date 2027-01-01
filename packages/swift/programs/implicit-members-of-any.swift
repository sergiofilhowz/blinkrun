protocol P { }
struct A: P { var n = 0 }
extension P where Self == A { static var a: A { A() }; static func b(_ n: Int) -> A { A(n: n) } }
func f(_ a: any P) { print(a) }
f(.a)
f(.b(3))
let x: any P = .a
print(x)
let y: [any P] = [.a, .b(2)]
print(y)
protocol Q: P {}
struct B: Q { var k = "b"; func with(_ k: String) -> B { B(k: k) } }
extension Q where Self == B { static var b: B { B() } }
extension P where Self == B { static func of(_ k: String) -> Self { B(k: k) } }
func g(_ a: String? = nil, _ first: (any Q)? = nil, _ rest: any Q...) { print(a ?? "nil", first as Any, rest) }
g("x", .b, .b, .of("z"))
g("x", .b.with("w"))
g("y", nil, .of("q").with("t"))
struct Holder { var it: any P = .a; var many: [String: any P] = ["k": .b(4)] }
var h = Holder(); h.it = .of("h"); print(h)
func choose(_ on: Bool) -> any P { on ? .a : .of("no") }
print(choose(true), choose(false))
func both(_ on: Bool) -> any P & Sendable { if on { return .a }; return .of("e") }
print(both(true), both(false))
