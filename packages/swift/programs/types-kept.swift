// A type is looked at where it is kept, not the place it is read from
protocol Mark { static var name: String { get } }
extension Mark { static var name: String { "a mark" } }
struct M: Mark {}
struct N {}
class C: Mark {}
final class D: C {}
final class K { let t: Any.Type; var o: Any.Type?; init(_ t: Any.Type) { self.t = t; o = t } }
struct S { var t: Any.Type; var all: [Any.Type]; nonisolated(unsafe) static var kept: Any.Type = N.self; var made: Any.Type { all[0] } }
func property(_ k: K) -> Bool { k.t is any Mark.Type }
func local(_ k: K) -> Bool { let t = k.t; return t is any Mark.Type }
func cast(_ k: K) -> String { (k.t as? any Mark.Type)?.name ?? "none" }
func maybe(_ k: K) -> Bool { k.o is any Mark.Type }
func given(_ t: Any.Type) -> Bool { t is any Mark.Type }
func whole(_ k: K) -> String { switch k.t { case let m as any Mark.Type: m.name; case is N.Type: "N"; default: "other" } }
let types: [Any.Type] = [M.self, N.self, C.self, D.self, Int.self, (any Mark).self, (Int, N).self, [M].self]
for t in types {
    let k = K(t), s = S(t: t, all: [t, N.self])
    S.kept = t
    print(t, property(k), local(k), cast(k), maybe(k), given(t), whole(k), s.t is any Mark.Type, s.all[0] is any Mark.Type, S.kept is any Mark.Type, s.made is any Mark.Type, (k.t as? C.Type).map { "\($0)" } ?? "no C", k.t is D.Type, k.t is N.Type, k.t is AnyClass, k.t as? AnyObject.Type != nil)
}
let m = K(M.self), n = K(N.self)
print(m.t is any Mark.Type, n.t is any Mark.Type, m.o as? any Mark.Type != nil, n.o as? any Mark.Type != nil)
let a: Any.Type = M.self, b: Any.Type = N.self
print(a is any Mark.Type, b is any Mark.Type, a as? M.Type != nil, b as? M.Type != nil)
func inside() { let m = K(M.self), n = K(N.self); print(m.t is any Mark.Type, n.t is any Mark.Type) }
inside()
func asked<T>(_ t: T.Type) -> [Bool] { [t is any Mark.Type, t is any Error.Type, t is any Sendable.Type, t is AnyObject.Type, t is AnyClass, t is any Hashable.Type, t is any (Mark & AnyObject).Type] }
print(asked((any Mark).self), asked((any Error).self), asked((any Mark & AnyObject).self), asked(AnyObject.self), asked(Any.self), asked(D.self), asked(M.self), asked(String.self), asked((any Hashable).self))
let inner: [Any] = [M.self, D.self, N.self, M(), D()]
for x in inner { print(x is any Mark.Type, x is any Mark, x is AnyClass, x is M.Type, x is C.Type, x is Any.Type) }
