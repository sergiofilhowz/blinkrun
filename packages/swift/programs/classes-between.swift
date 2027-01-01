class A { var a: Int; var z = "z"; init(_ n: Int) { a = n }; init() { a = 7 } }
class M: A { var m = 5; lazy var l = m + 1; var names = ["m"]; var t = (1, "x") }
class N: M { var n = true; var o: String? }
class B: N { var b: Int; override init(_ k: Int) { b = k; super.init(k + 1); m += 1 }; init(none: Bool) { b = 2; super.init() } }
class C: B { var c = [1, 2] }
final class D: C { let d: Int; init(d: Int) { self.d = d; super.init(d) } }
func show(_ b: B) { print(b.a, b.z, b.m, b.l, b.names, b.t, b.n, b.o as Any, b.b) }
show(B(3)); show(B(none: true)); show(C(8)); show(D(d: 9)); print(C(1).c, N(4).names, N().m)
class V { let v: Int; required init(v: Int) { self.v = v } }; class W: V { var w = 3 }; class X: W { var x = 4; required init(v: Int) { super.init(v: v * 2) } }
let k: V.Type = X.self; let x = k.init(v: 4); print(x.v, (x as! X).w, (x as! X).x, W(v: 1).w)
class E { var e = 1; init() { e = 5 } }; class F: E { var f = 2 }; class G: F { var g = 3; override init() { g = 4 } }; let g = G(); print(g.e, g.f, g.g)
