// What a function has for its own: `consuming`, and `var` in patterns
func g(_ x: consuming [Int]) -> [Int] { x.append(1); x[0] = 9; return x }
let a = [1, 2]; print(g(a), a)
struct S { var a = [1]; consuming func eat() -> [Int] { a.append(2); a[0] = 5; return a }; consuming func me() -> S { self = S(a: [7]); self.a.append(8); return self } }
let s = S(); print(s.eat(), s.me(), s.a)
var t = S(); print(t.eat(), t.me(), t.a); t.a = []
enum E { case a(Int, [Int]), c }
func f(_ e: E) { if case .a(var n, var l) = e { n += 1; l.append(n); print(n, l, e) }; switch e { case var .a(n, l): n = 5; l = [n]; print(n, l, e); case .c: break } }
f(.a(1, [2]))
func loop(_ x: consuming Int) { while x > 0 { x -= 1 }; print(x) }
loop(3)
final class K { var n = 0 }
func obj(_ k: consuming K) -> Int { k = K(); k.n = 4; return k.n }
let k = K(); print(obj(k), k.n)
