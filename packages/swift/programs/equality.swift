class N: Equatable { static func == (a: N, b: N) -> Bool { a.eq(b) }; func eq(_ o: N) -> Bool { self === o } }
class M: N { override func eq(_ o: N) -> Bool { true } }
let a: M? = M(); let b: M? = M(); print(a == b, a == nil, M() == M(), [M()] == [M()])
func g<T: Equatable>(_ a: T, _ b: T) -> Bool { a == b }; print(g(M(), M()), g(N(), N()))
struct A { struct B { var x = 1 }; enum E { case a, b(Int) }; class C {} }
print(A.B(), A.B.self, [A.B()], type(of: A.B()), [A.B.self], A.E.a, A.E.b(1), A.E.self, A.C.self, [A.E.b(2)])
print(String(reflecting: A.B.self), String(reflecting: A.B()), String(describing: A.B.self), Optional(A.B()) as Any, [A.C.self], Optional(A.C.self) as Any)
struct G<T> { struct I { var t: T }; var k = 2 }; print(G<A.B>.I(t: A.B()), G<A.B>.self, G<Int>.I.self, [G<A.B>()], String(reflecting: G<A.B>.I.self))
print(Dictionary<String, Int>.Index.self, Array<Int>.self, (Int, A.B).self, ((A.B) -> A.C).self, [A.B: Int]?.none as Any)
func h<T>(_ t: T.Type) -> Bool { t != Int.self }; print(h(Int.self), h(Bool.self)); let n: Any.Type? = nil; print(n == nil, n != Int.self)
extension A.B: Hashable {}
extension Int { struct Foo { var n = 1 }; enum Bar<T> { case x(T) } }; extension G { struct J<U> { var u: U } }
print(Int.Foo(), Int.Foo.self, [Int.Foo()], String(reflecting: Int.Bar<Int>.self), G<Int>.J<Bool>(u: true), [G<Int>.J<Bool>.self], G<Int>.J<Bool>.self)
