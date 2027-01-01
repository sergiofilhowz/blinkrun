struct S { var x = 0 { didSet { if x > 10 { x = 10 }; n += 1 } }; var n = 0; var w = 1 { willSet { print("will", w, newValue) } didSet { self.w += 100; print("did", oldValue, w) } } }
var s = S(); s.x = 5; s.x = 50; print(s.x, s.n); s.w = 3; s.w += 1; print(s.w)
class A { var t = [1] { didSet { t.append(t.count); print("t", oldValue, t) } }
    var deep = 0 { didSet { if deep < 5 { let me = self; me.deep += 1 } } }
    var later = 0 { didSet { let f = { [self] in if later < 3 { later += 1 } }; f() } }
    static var k = 0 { didSet { k += 1; print("k", oldValue, k) } } }
class B: A { override var t: [Int] { didSet { if t.count < 9 { t.append(-1) }; print("Bt", oldValue, t) } }
    override var deep: Int { get { super.deep } set { super.deep = newValue } } }
let a = A(); a.t = [5]; a.deep = 1; a.later = 1; A.k = 4; print(a.t, a.deep, a.later, A.k)
let b = B(); b.t = [7]; print(b.t); b.t.append(9); print(b.t); b.deep = 2; print(b.deep)
var g = 1 { didSet { if g < 4 { g += 1 }; print("g", oldValue, g) } }; g = 2; print(g)
func f() { var l = 1 { didSet { l += 1; print("l", oldValue, l) } }; l = 5; print(l) }; f()
var half: Int { get { g / 2 } set { g = newValue * 2 } }; half = 20; half += 1; print(g, half)
func h() { var seen: [String] = []; var v = [1, 2] { willSet { seen.append("will \(newValue.count)") } didSet { if v.count > 3 { v.removeLast() }; seen.append("did \(oldValue) \(v)") } }
    v.append(3); v.append(4); v[0] = 9; let c = { v = [0]; v.swapAt(0, 0) }; c(); print(seen, v)
    var s = "" { didSet { guard s != oldValue else { return }; print("s", s) } }; for w in ["a", "a", "b"] { s = w }; func set(_ k: String) { s = k }; set("z") }; h()
