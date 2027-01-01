// What a key path may change says which one it is.
class C {
    let n = 1
    var m = 2
    private(set) var p = 3
}
struct S {
    let n = 1
    var m = 2
    var c: C { C() }
    var d = C()
    subscript(i: Int) -> Int { get { m } set { m = newValue } }
}
func writes<R, V>(_ k: WritableKeyPath<R, V>) { print(type(of: k)) }
func writesByReference<R, V>(_ k: ReferenceWritableKeyPath<R, V>) { print(type(of: k)) }
writes(\S.m)
writes(\C.m)
writesByReference(\C.m)
writesByReference(\S.c.m)
writes(\S.d.m)
writes(\C.p)
writes(\S[3])
writes(\S.self)
writes(\[Int][0])
writes(\[String: Int]["a"])
writes(\(a: Int, b: Int).a)

func change<R, V>(_ k: WritableKeyPath<R, V>, _ v: V) -> (inout R) -> Void { { $0[keyPath: k] = v } }
func change<R, V>(_ k: ReferenceWritableKeyPath<R, V>, _ v: V) -> (R) -> Void { { $0[keyPath: k] = v } }
func update<A>(_ a: A, _ all: ((inout A) -> Void)...) -> A {
    var a = a
    all.forEach { f in f(&a) }
    return a
}
func update<A>(_ a: A, _ all: ((inout A) throws -> Void)...) throws -> A {
    var a = a
    try all.forEach { f in try f(&a) }
    return a
}
let seven = change(\S.m, 7)
print(update(S(), seven).m)
let nine = change(\C.m, 9)
let c = C()
nine(c)
print(c.m)

struct Names {
    lazy var names = load()
    var loads = 0
    mutating func load() -> [String] { loads += 1; return ["a"] }
}
var names = Names()
print(names.names, names.names, names.loads)
