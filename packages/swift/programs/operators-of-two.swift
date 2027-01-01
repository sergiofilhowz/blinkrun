// `==`, `<` and `hash` that aren't those that a protocol asks for, and some that stand beside the type
struct X: Equatable { let n: Int; static func == (a: X, b: Int) -> Bool { a.n == b }; static func == (a: Int, b: X) -> Bool { b == a } }
print(X(n: 1) == X(n: 1), X(n: 1) == 1, 2 == X(n: 2), X(n: 1) != X(n: 2))
enum L: Comparable { case a, b(Int); static func < (a: L, b: Int) -> Bool { false } }
print(L.a < .b(1), L.b(1) < 2, [L.b(2), .a, .b(1)].sorted().map { "\($0)" })
struct H: Hashable { let n: Int; var hashValue: Int { n }; static func == (a: H, b: H) -> Bool { a.n == b.n } }
final class C: Hashable { let n = 7; var hashValue: Int { n }; static func == (a: C, b: C) -> Bool { a === b } }
print(H(n: 3).hashValue, C().hashValue, Set([H(n: 1), H(n: 1), H(n: 2)]).count)
var h = Hasher(), g = Hasher(); H(n: 3).hash(into: &h); g.combine(3); print(h.finalize() == g.finalize())
struct G<T: Hashable>: Hashable { let t: T; static func == (a: G<T>, b: G) -> Bool { a.t == b.t } }
print(G(t: 1) == G(t: 1), Set([G(t: 1), G(t: 1)]).count)
struct W { let w: Int }
extension W: Equatable { static func == (a: Self, b: W) -> Bool { true } }
print(W(w: 1) == W(w: 2))
struct Oc: Equatable { let n: Int; static func == (a: Oc, b: Oc?) -> Bool { true } }
print([Oc(n: 1)] == [Oc(n: 2)])
struct Kw: Hashable { static let hash = Kw(); func hash(_ n: Int) -> Int { n } }
print(Kw.hash == Kw(), Kw().hash(2))
struct Tw: Equatable { let n: Int }
func == (a: Tw, b: Tw) -> Bool { true }
func same<T: Equatable>(_ a: T, _ b: T) -> Bool { a == b }
print(Tw(n: 1) == Tw(n: 2), same(Tw(n: 1), Tw(n: 2)))
struct Me: Equatable { typealias A = Me; let n: Int; static func == (a: A, b: A) -> Bool { true } }
print(same(Me(n: 1), Me(n: 2)))
