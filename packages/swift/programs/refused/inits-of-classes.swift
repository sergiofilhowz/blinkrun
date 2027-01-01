// An `init` of a class gives what is its own, calls the one above, and only then uses `self`
import Foundation
class A { let a: Int; var b: Int; var c = 1; weak var d: A?; var e: Int { a }; func f() {}; static func s() {}; lazy var z = 1
    init() { a = 1 } // refused
    init(x: Int) { a = x; b = a; c = b; f() }
    init(y: Int) { b = a; a = y } // refused
    init(z: Int) { f(); a = 1; b = 2 } // refused
    init(k: Int) { a = 1; b = 2; _ = e; A.s(); Self.s() }
    init(l: Int) { a = 1; _ = e; b = 2 } // refused
    init(m: Int) { a = 1; print(self); b = 2 } // refused
    init(n: Int) { a = 1; b += 1 } // refused
    init(s: Int) { self.a = 1; self.b = self.a; _ = { self.b } }
    init(t: Int) { a = 1; _ = { self.b }; b = 1 } // refused
    init(u: Int) { a = 1; _ = { [weak self] in self?.f() }; b = 1 } // refused
    init(v: Int) { a = 1; b = 2; a = 3; self.a = 4 } // refused
    init(ah: Int) { a = 1; let c = ah > 1 && a == 1; b = 1; print(c) }
    init(ai: Int) { a = 1; b = ai > 1 ? a : c }
    init?(ad: Int) { a = 1; if ad > 1 { return nil }; b = 1 }
    init?(ae: Int) { return nil }
    init(af: Int) throws { a = 1; if af > 1 { throw E.a }; b = 1 }
    init(ag: Int) { a = 1; z = 2; d = nil; b = 1; d = self } // refused
    init(aj: Int) { (a, b) = (1, 2) }
    convenience init(ba: Int) { self.init() }
    convenience init(bb: Int) { b = 1; self.init() } // refused
    convenience init(bc: Int) { if bc > 1 { self.init() } } // refused
    convenience init(bd: Int) { } // refused
    convenience init(be: Int) { f(); self.init() } // refused
    convenience init(bf: Int) { self.init(); f(); b = 2 }
    convenience init?(bg: Int) { if bg > 1 { return nil }; self.init() }
    convenience init?(bh: Int) { return nil }
    convenience init(bi: Int) { _ = b; self.init(); self.init() } // refused
    convenience init(bj: Int) throws { let x = try g1(); self.init(x: x) }
    convenience init(bk: Int) { _ = { self.f() }; self.init() } // refused
    convenience init(bl: Int) { _ = type(of: self); A.s(); self.init() }
    convenience init(bm: Int) { do { try self.init(bj: 1) } catch { self.init() } }
}
enum E: Error { case a }
func b0(_ a: A) {}
func g1() throws -> Int { 1 }
class B: A { let p: Int; var q: Int = 2; var r: Int?; func g() {}
    override init() { p = 1; super.init() }
    override init(x: Int) { super.init(x: x); p = 1 } // refused
    override init(y: Int) { p = 1 } // refused
    override init(z: Int) { } // refused
    init(a1: Int) { p = 1; f(); super.init() } // refused
    init(a2: Int) { p = 1; super.init(); f(); g(); b = 2 }
    init(a3: Int) { p = 1; b = 2; super.init() } // refused
    init(a4: Int) { p = 1; _ = a; super.init() } // refused
    init(a5: Int) { p = 1; _ = p; _ = q; q = p; super.init() }
    init(a6: Int) { p = 1; print(self); super.init() } // refused
    init(a7: Int) { p = 1; if a7 > 1 { super.init() } } // refused
    init(a8: Int) { p = 1; super.init(); super.init() } // refused
    init(a9: Int) { p = 1; _ = { self.p }; super.init() } // refused
    init(b1: Int) { p = 1; super.init(x: p) }
    init(b2: Int) { p = 1; super.init(x: b) } // refused
    init?(b3: Int) { if b3 > 1 { return nil }; p = 1; super.init(y: 1) }
    init(b4: Int) { p = 1; f() } // refused
    init(b5: Int) { p = 1; g(); print(self) } // refused
    init(b6: Int) throws { let x = try g1(); p = x; super.init() }
    init(b7: Int) { super.init(); } // refused
    init(b8: Int) { p = 1; super.f(); super.init() } // refused
    init(b9: Int) { defer { f() }; p = 1; super.init() }
    init(c1: Int) { p = 1; super.init(); p = 2 } // refused
    init(c2: Int) { switch c2 { case 1: p = 1; super.init(); default: p = 2; super.init(x: 1) } }
    init(c3: Int) { for _ in 0..<2 { p = 1 }; super.init() } // refused
    init(c4: Int) { p = 1; _ = p > 1 && q > 2; super.init() }
    init(c5: Int) { p = 1; r = 2; q += 1; super.init() }
    init(c6: Int) { q = 1; if c6 > 1 { fatalError() }; super.init() } // refused
    init(c7: Int) { p = 1; fatalError() }
    init(c8: Int) { fatalError() }
}
class C: A { var t: Int; override init() { t = 1 }; init(a: Int) { t = a; super.init(x: a) } ; init(b: Int) { } } // refused
class D: A { override init(x: Int) { super.init(x: x) }; init(a: Int) { }; init(b: Int) { f() }; init(c: Int) { _ = c; }; init(d: Int) { let x = a; super.init(); _ = x } } // refused
class F: NSObject { let a: Int; override init() { a = 1 }; init(b: Int) { a = b; super.init(); print(self) }; init(c: Int) { super.init(); a = c }; init(d: Int) { a = 1; print(self) }; init(e: Int) { } ; init(f: Int) { a = f; _ = description } } // refused
class G { var a: A; var n: Int { didSet { print(n) } }
    init() { a.b = 1; n = 1 } // refused
    init(a: A) { self.a = a; self.a.b = 2; a.b = 3; n = 1; n = 2 }
    init(b: A) { a = b; _ = n; n = 1 } // refused
    init(c: A) { a = c; a.f(); _ = a.e; n = a.b }
    init(d: A) { (a, n) = (d, 1); b0(a) }
    init(h: A) { a = h; Task { [n] in print(n) }; n = 1 } // refused
}
class H { init() {}; init(a: Int) { f() }; func f() {}; convenience init(b: Int) { } } // refused
final class I { let x: Int; init(a: Int) { x = a; unowned let s = self; _ = s }; init(b: Int) { let s = self; x = b; _ = s } } // refused
actor J { let x: Int; var y: Int; init() { x = 1 }; init(a: Int) { x = a; y = 2 }; init(b: Int) { self.init() }; init(c: Int) { _ = y; x = 1; y = 1 } } // refused
