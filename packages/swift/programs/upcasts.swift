// A list of one class goes where a list of the one above it is wanted, also when it is made there.
class A { var n = 1; var kids: [A] = [] }
final class B: A {}
func lists(_ all: [B]) {
    var o: [A]?
    o = Array(all[1...])
    let p: [A]? = Array(all.dropFirst())
    let q: [A] = Array(all[1...])
    let r: [A] = all.filter { $0.n == 1 }
    let s: [Any] = Array(all.reversed())
    let t: Set<Int>? = Set(all.map(\.n))
    print(o!.count, p!.count, q.count, r.count, s.count, t!.count)
}
func after(_ v: A?) -> [A] {
    let over = (v as? B)?.kids.lastIndex { $0.n == 1 }.map { Array(v!.kids[$0...]) as [A] }
    let more = (v as? B)?.kids.firstIndex { $0.n == 2 }.map { Array((v as! B).kids[$0...]) as [AnyObject] }
    print(more?.count ?? -1)
    return over ?? []
}
lists([B(), B(), B()])
let b = B()
b.kids = [A(), A(), A()]
b.kids[2].n = 2
print(after(b).count, after(nil).count, after(A()).count)
