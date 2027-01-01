// Properties and subscripts that give what they have where it is: `borrow` and `mutate`
struct Pair {
    var a = 1, b = [1, 2], c: (Int, String) = (4, "c")
    var x: [Int] { borrow { b } mutate { &b } }
    var xx: [Int] { borrow { return x } mutate { return &x } }
    var s: String { borrow { c.1 } mutate { &c.1 } }
    subscript(i: Int) -> Int { borrow { precondition(i < 9, "out"); return c.0 } mutate { c.1 += "\(i)"; return &c.0 } }
    subscript(i: Int, j: Int) -> Int { borrow { c.0 } }
}
struct G<T: ~Copyable>: ~Copyable {
    var t: T
    var look: T { borrow { t } mutate { &t } }
    subscript(name: String) -> T { borrow { print("look at", name); return look } mutate { print("change", name); return &look } }
}
struct One: ~Copyable {
    var v: Int
    mutating func up() { v += 10 }
    func shown() -> String { "one \(v)" }
    deinit { print("gone", v) }
}
func up(_ x: inout Int) { x *= 2 }
func see(_ o: borrowing One) { print("seen", o.v) }
func change(_ o: inout One) { o.v += 100 }
do {
    var p = Pair()
    p.x.append(3); p.xx[0] = 9; p.s += "!"; p[3] += 5; up(&p[4])
    print(p, p[1], p[1, 2], p.xx)
    let q = p
    print(q.x, q.s, q[0], p.b)
    p.x = []; p.xx += [7, 8]; p[0] = 2; p.x.swapAt(0, 1)
    print(p, p.x.count, p.xx.map { $0 + 1 }, p.s.count)
    var all = [p, q]
    all[0].x[1] = 70; all[1][5] -= 1; all[1].xx.removeLast()
    print(all)
}
do {
    var o = G(t: One(v: 1))
    o.look.up(); o.look.v += 1
    print(o.look.shown(), o.t.v)
    o.look = One(v: 5)
    print(o.look.v)
    see(o.look); see(o["a"]); change(&o.look); change(&o["b"]); o["c"].up()
    print(o["d"].v, o["e"].shown())
    o["f"] = One(v: 6)
    let same = o
    see(same["g"])
    if same.look.v == 6 { print("six") }
}
do {
    var n = G(t: [1: "a"])
    n.look[2] = "b"; n["x"][1]? += "c"
    print(n.look.count, n["y"][1] ?? "-", n.t[2]!)
}
