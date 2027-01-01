// A subscript that only reads beside one that writes, and functions beside a generic one of their name
struct Ix: Comparable { var v: Int; static func < (a: Ix, b: Ix) -> Bool { a.v < b.v } }
protocol Nd { var k: Int { get set } }
protocol SC: BidirectionalCollection where Element: Nd, Index == Ix { var all: [Element] { get set } }
extension SC {
    var startIndex: Ix { Ix(v: 0) }
    var endIndex: Ix { Ix(v: all.count) }
    func index(after i: Ix) -> Ix { Ix(v: i.v + 1) }
    func index(before i: Ix) -> Ix { Ix(v: i.v - 1) }
    subscript(position: Ix) -> Element { get { all[position.v] } set { print("set"); all[position.v] = newValue } }
}
struct N: Nd { var k: Int }
struct L: SC { typealias Element = N; var all: [N] }
func f<C: SC>(_ c: C) -> C {
    var r = c
    if let first = c.first { var first = first; first.k += 1; let index = c.startIndex; r[index] = first; r[index].k += 1 }
    return r
}
func g(_ l: L) -> L { var l = l; l[l.startIndex].k = 9; return l }
print(f(L(all: [N(k: 1)])).all, g(L(all: [N(k: 1)])).all)
protocol Sy {}
protocol Ch: Sy {}
struct Any1: Sy {}
struct Aa: Sy { enum E: Ch, Hashable { case a, b }; var e: E? = .a }
struct B: Sy {}
struct Cc: Sy {}
class Rw {
    @available(*, deprecated) func visit(_ n: Any1) -> Any1 { n }
    func visit<T: Ch>(_ n: T) -> T { print("T"); return n }
    func visit(_ n: Aa) -> Aa { n }
    func visit(_ n: B) -> Any1 { Any1() }
    func visit(_ n: Cc) -> Cc { n }
}
final class Sub: Rw {
    override func visit(_ n: Aa) -> Aa {
        var r = n
        if let e = n.e { r.e = visit(e) }
        let l = [Aa.E.a].map { visit($0) }
        print(l)
        return r
    }
    override func visit(_ n: B) -> Any1 { super.visit(n) }
}
_ = Sub().visit(Aa())
