// Functions of a type that is known only while running, given as values
protocol R { static func read(_ x: inout Int) throws -> Self }
extension R { static func again(_ x: inout Int) throws -> Self { x += 1; return try read(&x) } }
struct A: R { var n: Int; static func read(_ x: inout Int) throws -> A { A(n: x) } }
struct B: R { static func read(_ x: inout Int) throws -> B { B() } }
func make(_ f: (inout Int) throws -> R, _ n: inout Int) rethrows -> R { try f(&n) }
var n = 1; let types: [R.Type] = [A.self, B.self]
for t in types { print(try t.again(&n), try make(t.again, &n)) }

protocol Q { init(_ n: Int); func me() -> Self }
extension Q { func twice() -> Self { me() } ; static func new(_ n: Int) -> Self { Self(n) } }
struct A2: Q { var n: Int; init(_ n: Int) { self.n = n }; func me() -> A2 { self } }
let r: any Q = A2(1), t: any Q.Type = A2.self
let f: () -> any Q = r.twice, g: (Int) -> any Q = t.new, h: (Int) -> any Q = t.init, i: () -> any Q = r.me
print(f(), g(2), h(3), i())
print([1, 2].map(t.new), [3].map(t.init))

class C { var n: Int; required init(_ n: Int) { self.n = n }; class func name() -> String { "C" }; static func fixed() -> String { "f \(self)" } }
class D: C { override class func name() -> String { "D" } }
let u: C.Type = D.self, name = u.name, fixed = u.fixed, new = u.init, k = C.name, l = D.init, m = C.init
print(name(), fixed(), type(of: new(1)), k(), type(of: l(2)), type(of: m(3)), [1].map(u.init).map { $0.n }, [1].map(D.init).count)
struct S { var n = 1; static func a() -> Int { 1 }; static func g<T>(_ x: T) -> T { x } }; let s = S.a, j = S.init(n:), q: (Int) -> Int = S.g; print(s(), j(4).n, q(3))
func gen<T: C>(_ t: T.Type) -> (Int) -> T { t.init }; func gen2<T: C>(_ t: T.Type) -> (Int) -> T { T.init }
print(type(of: gen(D.self as C.Type)(1)), type(of: gen(D.self)(1)), type(of: gen2(D.self as C.Type)(1)))
