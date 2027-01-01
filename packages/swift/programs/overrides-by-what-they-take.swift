// Which of a class's functions with one name an `override` stands for: the one that takes the same.
class P { let n = "p" }
class Q: P {}
class A {
    func f(_ x: P) -> P { print("A.f(P)"); return x }
    func f(_ x: Q) -> Q { print("A.f(Q)"); return x }
    func g<T>(_ x: [T], _ p: P) -> P { print("A.g(P)"); return p }
    func g<T>(_ x: [T], _ p: Q) -> Q { print("A.g(Q)"); return p }
    func o(_ x: P?) { print("A.o(P?)") }
    func o(_ x: [Q]) { print("A.o([Q])") }
    func o(_ x: [P]) { print("A.o([P])") }
}
class C: A { override func f(_ x: Q) -> Q { print("C.f(Q)"); return super.f(x) }; override func g<T>(_ x: [T], _ p: Q) -> Q { print("C.g(Q)"); return super.g(x, p) }; override func o(_ x: [Q]) { print("C.o([Q])") } }
class D: A { override func f(_ x: P) -> P { print("D.f(P)"); return x }; override func f(_ x: Q) -> Q { print("D.f(Q)"); return x } }
class E: A { override func f(_ x: Q) -> Q { print("E.f(Q)"); return x }; override func f(_ x: P) -> P { print("E.f(P)"); return x }; override func o(_ x: [P]) { print("E.o([P])") } }
for x in [A(), C(), D(), E()] { _ = x.f(P()); _ = x.f(Q()); _ = x.g([1], P()); _ = x.g([1], Q()); x.o([P()]); x.o([Q()]); x.o(Q()) }
class G<V: Hashable> { func f<M>(_ x: [V: M]) -> Int { 1 }; func f<M>(_ x: [M]) -> Int { 2 }; func h(_ x: V) -> Int { 3 }; func h(_ x: Int) -> Int { 4 } }
class H<V: Hashable>: G<V> { override func f<M>(_ x: [M]) -> Int { 20 + super.f(x) }; override func h(_ x: V) -> Int { 30 } }
let h: G<String> = H<String>()
print(h.f(["a": 1]), h.f([1]), h.h("a"), h.h(1))
// The same for what nobody writes `override` for a second time: one that takes more
class K { func take(_ x: Q) -> Any { "K" } }
class L: K { override func take(_ x: P) -> Any { "L" } }
let k: K = L()
print(k.take(Q()))
final class N { var s = "a" }
func a<T>(_ k: WritableKeyPath<N, T>) -> Int { 1 }
func a<T>(_ k: ReferenceWritableKeyPath<N, T>) -> Int { 2 }
func a<T>(_ k: KeyPath<N, T>) -> Int { 3 }
print(a(\.s), a(\N.s), a(\.s.count))
struct S { var n = N(); var v = 1; let c = 2; var o: N? }
print(type(of: (\S.n).appending(path: \.s)), type(of: (\S.n).appending(path: \N.s)), type(of: (\S.n).appending(path: \.s.count)), type(of: (\S.o).appending(path: \.!.s)))
// What is known only by its parameters' own parts: T is a W is an R, as the key paths are.
class R<A, B> { func f<M>(_ x: R<B, M>) -> R<A, M> { print("R.f(R)"); return R<A, M>() }; func f<M>(_ x: T<B, M>) -> T<A, M> { print("R.f(T)"); return T<A, M>() } }
class W<A, B>: R<A, B> { func f<M>(_ x: W<B, M>) -> W<A, M> { print("W.f(W)"); return W<A, M>() }; override func f<M>(_ x: T<B, M>) -> T<A, M> { print("W.f(T)"); return super.f(x) } }
class T<A, B>: W<A, B> { override func f<M>(_ x: W<B, M>) -> T<A, M> { print("T.f(W)"); return T<A, M>() } }
let all: [R<Int, String>] = [R(), W(), T()]
for one in all { print("-", type(of: one)); _ = one.f(R<String, Bool>()); _ = one.f(T<String, Bool>()); _ = one.f(W<String, Bool>()) }
for one in [W<Int, String>(), T<Int, String>()] { print("-", type(of: one)); _ = one.f(R<String, Bool>()); _ = one.f(T<String, Bool>()); _ = one.f(W<String, Bool>()) }
