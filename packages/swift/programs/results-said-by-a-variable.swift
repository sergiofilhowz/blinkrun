// What a generic function gives is told by where it goes
class V { required init() {} }
class L: V {}
func inner<T: V>(named n: String) -> T { return T() }
func a<T: V>() -> T { let v: T = inner(named: "a"); return v }
func b<T: V>(_ x: Int) -> T { return inner(named: "a") }
let l: L = a(), m: L = b(1)
print(type(of: l), type(of: m))
func c<T: V>() -> T? { let v: T? = inner(named: "a"); return v }
func d<T: V>(_ t: T) { let v: T; v = inner(named: "a"); print(type(of: v)) }
func e<T: V>() -> T { let m: T? = c(); return m ?? inner(named: "b") }
let q: L = e(); print(type(of: q)); d(l)
struct Box<T: V> { var v: T = inner(named: "a"); mutating func set() { v = inner(named: "c") } }
var bx = Box<L>(); bx.set(); print(type(of: bx.v))
class Top { var n = 1 }
class Low: Top { }
final class Q {
    var now: Top? = Low(); var all: [Top] = [Top()]
    func current<T: Top>() -> T? { now as? T }
    func current<T: Top>(id: String) -> T? { id == "a" ? now as? T : nil }
    func queued<T: Top>(id: String) -> T? { all.first { $0.n == 1 } as? T }
    func either<T: Top>(id: String) -> T? { return current(id: id) ?? queued(id: id) }
}
let low: Low? = Q().either(id: "a")
let top: Top? = Q().either(id: "b")
let none: Low? = Q().either(id: "b")
print(low != nil, top != nil, none != nil)
