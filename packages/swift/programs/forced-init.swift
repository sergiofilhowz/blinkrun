final class N { let x = 1; init!() {} ; init!(no: Int) { return nil } }
print(N().x)
func take(_ n: N) -> Int { n.x }
print(take(N()))
func f(_ n: N?) -> N { n ?? N() }
print(f(nil).x)
let a = N()
print(type(of: a))
let b: N = N()
print(b.x, N(no: 1) == nil)
struct V { var y: Int; init!(_ s: String) { guard let v = Int(s) else { return nil }; y = v } }
print(V("3").y + 1, V("x") as Any)
let all: [N] = [N(), N()]
print(all.count)
if let c = N() { print("c", c.x) }
func show(_ x: Any!) -> String { "\(x!)" }
print(show([:]), show([]))
class K {}
let c = K.self as AnyObject
print(c as? K.Type as Any)
protocol P { static var inner: Any.Type { get } }
extension Optional: P { static var inner: Any.Type { Wrapped.self } }
func g<A>(_ a: A.Type) { let inner = (A.self as? any P.Type)?.inner ?? A.self; print(inner == Int.self) }
g(Int?.self); g(Int.self); g(String.self)
