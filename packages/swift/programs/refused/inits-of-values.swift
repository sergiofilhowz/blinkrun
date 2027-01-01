// An `init` of a struct or an enum gives all that there is before `self` is used
import CoreGraphics
struct A { let a: Int; var b: Int; var c = 1; var d: Int?; var e: Int { a }; func f() {}; static func s() {}; lazy var z = 1
    init() { a = 1 } // refused
    init(x: Int) { a = x; b = a; c = b; f() }
    init(y: Int) { b = a; a = y } // refused
    init(z: Int) { f(); a = 1; b = 2 } // refused
    init(k: Int) { a = 1; b = 2; _ = e; A.s(); Self.s() }
    init(l: Int) { a = 1; _ = e; b = 2 } // refused
    init(m: Int) { a = 1; print(self); b = 2 } // refused
    init(n: Int) { a = 1; b += 1 } // refused
    init(o: Int) { self = A(x: 1) }
    init(p: Int) { self.init(x: 1); b = 2 }
    init(q: Int) { b = 2; self.init(x: 1) } // refused
    init(r: Int) { if r > 1 { self.init(x: 1) } } // refused
    init(s: Int) { self.a = 1; self.b = self.a; _ = { self.b } }
    init(t: Int) { a = 1; _ = { self.b }; b = 1 } // refused
    init(u: Int) { a = 1; _ = { c }; b = 1 } // refused
    init(v: Int) { a = 1; b = 2; a = 3; self.a = 4 } // refused
    init(w: Int) { self = A(x: 1); a = 2 } // refused
    init(ab: Int) { a = 1; _ = d; _ = c; c = 2; d = 3; b = d! }
    init(ac: Int) { a = 1; z = 2; b = 2 } // refused
    init?(ad: Int) { a = 1; if ad > 1 { return nil }; b = 1 }
    init?(ae: Int) { return nil }
    init(af: Int) throws { a = 1; if af > 1 { throw E.a }; b = 1 }
    init?(ag: Int) { guard ag > 1 else { return }; a = 1; b = 1 } // refused
    init(ah: Int) { a = 1; let c = ah > 1 && a == 1; b = 1; print(c) }
    init(ai: Int) { a = 1; b = [1].map { $0 + a }[0] } // refused
    init(aj: Int) { (a, b) = (1, 2) }
    init(ak: Int) { a = 1; defer { b = 2 }; print(1) } // refused
    init(al: Int) { defer { f() }; a = 1; b = 2 }
    init(am: Int) { for i in 0..<2 { a = i }; b = 1 } // refused
    init(an: Int) { func g() { print(a) }; a = 1; b = 1; g() }
    init(ao: Int) { func g() { print(a) }; a = 1; g(); b = 1 } // refused
    init(ap: Int) { a = 1; b = 2; self.f(); return }
    init(aq: Int) { a = 1; return } // refused
    init(ar: Int) { a = 1; fatalError() }
    init(at: Int) { a = 1; h(&b); b = 1 } // refused
    init(au: Int) { a = 1; _ = MemoryLayout<A>.size; _ = type(of: self); b = 1 }
    init(av: Int) { do { a = try g1(); b = 2 } catch { a = 1; b = 1 } }
    init(aw: Int) { do { a = try g1(); b = try g1() } catch { b = 1 } } // refused
    init(ax: Int) { a = 1; b = 2; if ax > 1 { self = A(x: 2) } } // refused
    init(ay: Int) { a = 1; b = 1; d = nil; self.d = self.b }
}
func g1() throws -> Int { 1 }
func h(_ x: inout Int) {}
enum E: Error { case a, b(Int)
    init() { } // refused
    init(a: Int) { self = .a }
    init(b: Int) { if b > 1 { self = .a } else { self.init(a: 1) } }
    init(c: Int) { if b > 1 { self = .a } } // refused
    init(d: Int) { print(self); self = .a } // refused
    init(e: Int) { f(); self = .a } // refused
    init?(f: Int) { if f > 1 { return nil }; self = .a; self = .b(f) }
    init?(g: Int) { if g > 1 { return nil } } // refused
    init(h: Int) { switch h { case 1: self = .a; default: self = .b(h) } }
    init(i: Int) throws { throw E.a }
    init(j: Int) { _ = { self }; self = .a } // refused
    func f() {} ; var b: Int { 1 } }
extension A { init(ba: Int) { a = 1; b = 2 }; init(bb: Int) { self.init(x: 2) }; init(bc: Int) { } } // refused
extension CGPoint { init(a: Int) { self.init(x: Double(a), y: 1) }; init(b: Int) { self.init(); x = 1 }; init(c: Int) { if c > 1 { self.init() } } ; init(d: Int) { self = CGPoint(x: 1, y: 1) }; init(e: Int) { x = 1; self.init() } } // refused
protocol P { init(); var v: Int { get set } }
extension P { init(a: Int) { self.init(); v = a }; init(b: Int) { v = b; self.init() }; init(c: Int) { }; init(d: Int) { self = Self() } } // refused
struct T { var t: (Int, Int); var u: (Int, Int)
   init() { t.0 = 1; t.1 = 2; u = t }
   init(a: Int) { t.0 = 1; u = (1, 2) } // refused
   init(b: Int) { t = (1, 2); u.0 = t.1; u.1 = 2; t.0 = 3 } }
struct U { var a: A; var n: Int { didSet { print(n) } }; var o: Int = 1 { willSet { print(newValue) } }
   init() { a.b = 1; n = 1 } // refused
   init(a: Int) { self.a = A(x: 1); self.a.b = 2; n = 1; n = 2; self.n = 3 }
   init(b: Int) { self.a = A(x: 1); _ = n; n = 1 } } // refused
struct V { init() {}; init(a: Int) { f() }; func f() {} }
struct W { let a = 1; let b: Int?; var c: Int!; init() {}; init(a: Int) { b = nil }; init(b: Int) { self.b = b; self.b = b } } // refused
