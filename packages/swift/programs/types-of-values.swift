// What a generic function gives of a type goes to an `Any.Type` as what the value is, not as an `Any`
struct Q<R> { var r: R; func own() -> Any.Type { type(of: Q(r: r)) } }
func me<T>(_ t: T) -> T.Type { T.self }
func a() -> Any.Type { return me(Optional(1)) }; func b() -> Any.Type { type(of: [1]) }; func c() -> Any.Type { return type(of: Array([1])) }
func d(_ x: Any) -> Any.Type { type(of: x) }; func e(_ t: Any.Type...) { print(t) }; func f(_ t: Any.Type?) { print(t ?? Int.self) }
protocol P {}; extension Int: P {}; extension Array: P {}; func g() -> any P.Type { me(5) }; func h(_ x: any P) -> any P.Type { type(of: x) }
print(Q(r: 1).own(), a(), b(), c(), d(1.5), g(), h([1]))
e(me(1), type(of: "a"), Int.self, me([1, 2]), type(of: 2.5 as Any)); f(me(1)); f(type(of: [1: "a"])); f(nil)
print(type(of: 5) == Int.self, me("a") == String.self, type(of: [1]) == [Int].self, type(of: 5 as Any) == Int.self, me(5) != Double.self)
let all: [Any.Type] = [me(1), type(of: ""), Bool.self]; print(all); let m: [String: Any.Type] = ["a": me(2.5), "b": type(of: [true])]; print(m["a"]!, m["b"]!)
let t: Any.Type = true ? me(1) : me("x"); print(t, ObjectIdentifier(me(1)) == ObjectIdentifier(Int.self), ObjectIdentifier(type(of: [1])) == ObjectIdentifier([Int].self))
let z: AnyObject.Type? = nil; print(z == nil); class K {}; class L: K {}; let k: K.Type = type(of: L()); print(k); func o() -> AnyObject.Type { type(of: L() as K) }; print(o())
struct S {}; let s: Any = S(); print(type(of: s), type(of: L() as Any), type(of: nil as Int?), type(of: (1, "a")), type(of: { (x: Int) in x }), type(of: type(of: 1)), type(of: L.self as K.Type))
switch type(of: 5) { case is Int.Type: print("int"); default: print("-") }
func same<T, U>(_ a: T, _ b: U) -> Bool { type(of: a) == type(of: b) }; print(same(1, 2), same(1, ""), same(K(), L()), same(L() as K, L()))
