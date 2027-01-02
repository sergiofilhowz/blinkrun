// A variable of an object that is reached through a protocol for objects is changed without the variable that holds the object.
class Base { var z = 0 }
protocol P: AnyObject { var x: Int { get set } }
protocol Q: Base { var y: Int { get set } }
final class One: Base, P, Q { var x = 0, y = 0 }
struct S { var n = 0 }
final class Holder {
    var p: any P = One() { didSet { print("p set") } }
    var q: any Q = One() { didSet { print("q set") } }
    var c = One() { didSet { print("c set") } }
    var o: (any Q)? = One() { didSet { print("o set") } }
    var b: Base & P = One() { didSet { print("b set") } }
    var s = S() { didSet { print("s set") } }
}
let h = Holder()
print("p"); h.p.x = 1
print("q"); h.q.y = 1
print("q.z"); h.q.z = 1
print("c"); h.c.x = 2
print("o"); h.o?.y = 3
print("b"); h.b.x = 3; h.b.z = 4
print("s"); h.s.n = 3
func g<T: Q>(_ t: T) { t.y = 9 }
g(One())
extension Q { var twice: Int { get { y * 2 } set { y = newValue / 2 } }; subscript(i: Int) -> Int { get { y + i } set { y = newValue - i } } }
print("extension"); h.q.twice = 8; h.q[2] = 7; h.q.y += 1; print(h.q.y)
func swapped(_ n: inout Int) { n += 1 }
swapped(&h.q.y); swapped(&h.p.x); print(h.q.y, h.p.x)
func gen<T: Q>(_ t: T) -> Int { t.twice = 20; t[1] += 4; return t.y }
print(gen(One()))
protocol V { var v: Int { get set } }
struct W: V { var v = 0 }
final class H2 { var v: any V = W() { didSet { print("v set", v.v) } } }
let h2 = H2(); h2.v.v = 3; h2.v.v += 1
