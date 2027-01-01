// Key paths that go through an optional, which begin anywhere and may end early
class Node { var name: String; var next: Node?; init(_ n: String, _ x: Node? = nil) { name = n; next = x } }
struct V { var a: String?; var n = [1, 2]; struct In { var b: Int? = 1; var c: String { "c" }; var l = [3] }; var i: In? = In(); var d: [String: [Int]] = ["k": [7, 8]]; var o: Node?; var oo: Int?? = 5 }
struct W<T> { let p: KeyPath<V, T?>; init(_ p: KeyPath<V, T?>) { self.p = p } }
func f<T>(_ p: KeyPath<V, T?>) -> String { "\(T.self)" }
func g<T>(_ p: KeyPath<V, T>) -> String { "\(T.self)" }
print(f(\.a?.count), f(\.a), f(\.i?.b), f(\.i?.c), f(\.n.first), f(\.i?.b?.description))
print(g(\.a?.count), g(\.a), g(\.i?.b), g(\.i?.c))
print(V(a: "abc")[keyPath: W(\.a?.count).p] as Any, V()[keyPath: W(\.a?.count).p] as Any)
print(V()[keyPath: W(\.i?.b).p] as Any)
let full = V(a: "word", o: Node("x", Node("y"))), bare = V(i: nil, d: [:])
for v in [full, bare] {
    print(v[keyPath: \.a?.count] as Any, v[keyPath: \.i?.b] as Any, v[keyPath: \.i?.l[0]] as Any, v[keyPath: \.d["k"]?.count] as Any, v[keyPath: \.d["k"]?[1]] as Any)
    print(v[keyPath: \.o?.name] as Any, v[keyPath: \.o?.next?.name] as Any, v[keyPath: \.o?.next?.next?.name] as Any, v[keyPath: \.oo?.self] as Any)
}
print([full, bare].map(\.a?.count), [full, bare].compactMap(\.a?.count), [full, bare].map(\.o?.next?.name))
let p = \V.a?.count, q = \V.i?.l
print(type(of: p), type(of: q), p == \V.a?.count, p == \V.a, p.hashValue == (\V.a?.count).hashValue)
let long = (\V.i).appending(path: \.?.b)
print(type(of: long), full[keyPath: long] as Any, bare[keyPath: long] as Any)
let n: (V) -> Int? = \.a?.count
print(n(full) as Any, n(bare) as Any)
var w = full
w[keyPath: \.i!.b] = 9
w[keyPath: \.o!.next!.name] = "z"
print(w.i!.b as Any, full.o!.next!.name, type(of: \V.i!.b), type(of: \V.o!.name))
