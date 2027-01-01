// A generic parameter that may be at most some class: what is asked of it says which one it is, and only if nothing does is it that class.
class Base { var n = 0 }
class A: Base {}
class B: Base { var s = "b" }
struct Pick<S: Base> { let what: String }
extension Pick where S == A { static func a(_ n: Int = 0) -> Self { Self(what: "a\(n)") } }
extension Pick where S == B { static func b(_ n: Int = 0) -> Self { Self(what: "b\(n)") }; static var plain: Self { Self(what: "b") } }
struct One<S: Base> { let p: Pick<S>; init(_ p: Pick<S>) { self.p = p }; var all: [S] { [] } }
struct Many<S: Base> { let p: [Pick<S>], limit: Int?; init(_ p: [Pick<S>], limit: Int? = nil) { (self.p, self.limit) = (p, limit) }; var all: [S] { [] } }
struct Sorted<S: Base> { let p: [Pick<S>], by: [(S, S) -> Bool]; init(_ p: [Pick<S>], by: [(S, S) -> Bool]) { (self.p, self.by) = (p, by) }; var all: [S] { [] } }
struct Free<S: Base> { init() {}; init(_ f: (S) -> Int) {}; func kind() -> String { "\(S.self)" } }
print(One(.a(1)).all, One(.a(1)).p.what, type(of: One(.plain)))
print(type(of: Many([.b(2)])), type(of: Many([.a(1), .a(2)], limit: 3)))
print(type(of: Sorted([.a(1)], by: []).all), type(of: Sorted([.b()], by: [{ $0.s < $1.s }]).all))
print(Free { $0.n }.kind(), Free { (b: B) in b.s.count }.kind(), Free<A>().kind())
func first<T: Base>(_ a: [T], where f: (T) -> Bool) -> T? { a.first(where: f) }
print(first([B()]) { $0.s == "b" }?.s ?? "-", type(of: first([A(), B()]) { $0.n == 0 }))
