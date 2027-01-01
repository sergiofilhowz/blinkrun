struct P: Equatable { var w = 0.0, h = 0.0 }
class A { var s = P() { didSet { print("did", oldValue, s) } }; var t = P(); var c: P { get { t } set { t = newValue } }
    func layout() { print("A.layout") } }
class M: A {}
class B: M { var on = false
    override var s: P { get { print("get"); if on { m() }; return super.s } set { super.s = newValue } }
    override var t: P { get { super.t } set { super.t = newValue } }
    override var c: P { get { super.c } set { super.c = newValue } }
    private var busy = false
    private func m() { guard !busy else { return }; busy = true; defer { busy = false }; let v = P(w: 3, h: 4); if super.s != v { super.s = v }; if super.t != v { super.t = v }; super.c.w += 2; super.s.h = 9 }
    override func layout() { super.layout(); m() } }
let b = B(); b.layout(); print(b.s, b.t, b.c); b.s = P(w: 1, h: 1); b.on = true; print(b.s); let a: A = b; print(a.s, a.t); a.t.h = 7; print(a.t)
