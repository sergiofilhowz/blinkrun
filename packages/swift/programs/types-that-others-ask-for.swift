// What the types that a function names ask of its parameters, types in a class that a parameter is made of, and a `typealias` of a type that waits for its own
class Obj { static var meta: Self { self.init() }; required init() {}; var n: Int { 1 } }
enum Box<O: Obj> { struct Stored<V: Equatable> { var v: V; var o: O }; class K<V> {} }
struct Out<O: Obj> { var o: O }
func a<O>(_ x: Out<O>) -> Int { O.meta.n }
func b<O, V>(_ x: Box<O>.Stored<V>) -> Bool { O.meta.n == 1 && x.v == x.v }
func c<O, V>(_ x: KeyPath<O, Box<O>.Stored<V>>) -> Int { O.meta.n }
struct W<O> {
    var s = ""
    static func asc<T>(_ k: KeyPath<O, Box<O>.Stored<T>>) -> Int { O.meta.n }
    init<T>(_ k: KeyPath<O, Box<O>.Stored<T>>, _ t: T) { s = "\(O.meta.n) \(t == t)" }
}
class M: Obj { var st: Box<M>.Stored<Int> { .init(v: 1, o: self) } }

protocol Dyn: AnyObject { associatedtype Oid; func oid() -> Oid }
class Kept: Dyn { typealias Oid = Int; func oid() -> Int { 4 }; typealias Also = String }
protocol Rel { associatedtype D: Kept; static func v(_ a: [D.Oid]) -> Int; static func w(_ a: D.Also) -> String }
struct R<D: Kept>: Rel { static func v(_ a: [D.Oid]) -> Int { a.count }; static func w(_ a: D.Also) -> String { a + "!" } }
extension Array: Rel where Element: Kept { typealias D = Element; static func v(_ a: [D.Oid]) -> Int { a[0] }; static func w(_ a: Element.Also) -> String { a } }
class Sub: Kept {}

enum N {
    final class Dis<O> {
        struct Ch<C: Collection>: Equatable where C: Equatable { var d: C }
        struct Res<I> { var i: [I] = []; struct Tr<J> { var j: J? }; struct Key<T: Hashable>: Hashable { let t: T } }
    }
}
extension N.Dis {
    struct Stage<C: Collection> where C: Equatable {
        var c: C, n: Int
        init(_ c: C) {
            typealias Ch = N.Dis<O>.Ch
            typealias Res = N.Dis<O>.Res
            let a = Ch(d: c), b = Res<Int>(i: [1]), list: [Ch<C>] = [a]
            self.c = list[0].d
            n = b.i.count
        }
        static func diff<E: Hashable>(_ e: E) -> Res<Int> {
            typealias Key = N.Dis<O>.Res<Int>.Key
            typealias Tr = Res<Int>.Tr
            let k = Key(t: e), t = Tr<String>(j: "\(k.t)")
            print(t.j!)
            return Res(i: [2])
        }
    }
}
typealias Whole = N.Dis<Bool>.Ch

protocol Nil: ExpressibleByNilLiteral { associatedtype W }
extension Optional: Nil { typealias W = Wrapped }
struct Later<V> { var f: () -> V }
extension Later where V: Nil {
    init(wrapped v: @autoclosure @escaping () -> V = nil, _ n: Int = 1) { f = v }
    init(plain v: V = nil) { f = { v } }
}
enum Con<O> {
    final class Optional<V> {
        let a: () -> V?
        init(_ k: String, initial: @autoclosure @escaping () -> V? = nil, t: Bool = false) { a = initial }
    }
}
func typesThatOthersAskFor() {
    print(a(Out(o: M())), b(M().st), c(\M.st), W<M>.asc(\.st), W<M>(\.st, 3).s)
    print(R<Sub>.v([1, 2]), R<Kept>.w("a"), [Sub].v([7]), [Kept].w("b"))
    print(N.Dis<Int>.Stage([1]).n, N.Dis<Int>.Stage<[Int]>.diff("q").i, Whole(d: [1]) == Whole<[Int]>(d: [2]), type(of: Whole(d: "s")))
    print(Later<Int?>(wrapped: nil).f() as Any, Later<Int?>(wrapped: 3).f() as Any, Later<String?>(plain: "a").f() as Any, Later<Int?>(wrapped: nil, 2).f() as Any)
    print(Con<Int>.Optional<Int>("a").a() as Any, Con<Int>.Optional<Int>("a", initial: 3).a() as Any)
}
typesThatOthersAskFor()
