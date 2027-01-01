// What gives something back does on every way through it, and a `guard` leaves
func a1() -> Int { while true {} }
func a2() -> Int { if true { return 1 } }
func a3() -> Int { let t = true; while t {} }
func a4() -> Int { if 1 == 1 { return 1 } }
func a5() -> Int { while true { break } } // refused
func a6(_ c: Bool) -> Int { while true { if c { break } } } // refused
func a7(_ c: Bool) -> Int { while true { while c { break } } }
func a8(_ c: Bool) -> Int { l: while true { while c { break l } } } // refused
func a9() -> Int { repeat {} while true }
func b1() -> Int { for _ in 0... { } } // refused
func b2(_ c: Bool) -> Int { if c { return 1 } else if !c { return 2 } } // refused
func b3(_ c: Bool) -> Int { switch c { case true: return 1; case false: break } } // refused
func b4(_ c: Bool) -> Int { switch c { case true: fallthrough; case false: return 1 } }
func b5(_ c: Bool) -> Int { do { try t1(); return 1 } catch { print(1) } } // refused
func b6(_ c: Bool) -> Int { do { try t1(); return 1 } catch is E1 { return 2 } catch { fatalError() } }
func b7() -> Int { do { return 1 } catch { } }
func b8() -> Int { do { print(1) } } // refused
func t1() throws { throw E1() }
struct E1: Error {}
func b9() throws -> Int { throw E1() }
func c1() -> Int { let x = fatalError(); print(x) }
func c2(_ c: Bool) -> Int { _ = c ? 2 : 1 } // refused
func c3(_ c: Int?) -> Int { _ = c ?? { fatalError() }() } // refused
func c4(_ c: Int?) -> Int { guard let c else { return 1 }; print(c) } // refused
func c5() -> Int { print("a", fatalError()); print(2) }
enum Nope {}
func n1() -> Nope { fatalError() }
func n2() -> Int { n1() }
func n3() -> Int { _ = n1(); }
func g1<T>(_ t: T.Type) -> T { fatalError() }
func n4() -> Int { _ = g1(Never.self) }
func n5() -> Int { let f: () -> Never = { fatalError() }; f() }
func d1() -> Int { defer { print(1) } } // refused
func d2() -> Int { return 1; print(2) }
func d3() -> () {}
func d4() -> Void? { } // refused
func d5() -> Any { } // refused
func d6() -> Int? { } // refused
func d7() -> Int? { if 1 > 2 { return 1 } } // refused
let e1: () -> Int? = { print(1); print(2) } // refused
let e2: () -> Any = { print(1); print(2) } // refused
let e3: () -> Void = { }
let e4 = { () -> Int in print(1); print(2) } // refused
let e5 = { (x: Int) -> Int in if x > 1 { return 1 } else { return 2 } }
let e6 = { (x: Int) -> Int in if x > 1 { return 1 }; print(1) } // refused
var v1: Int { print(1); print(2) } // refused
var v2: Int { get { if 1 > 2 { return 1 } } set { } } // refused
struct S { subscript(_ i: Int) -> Int { print(i); print(2) }; func m() -> Int { print(1); print(2) }; static func s() -> Int { } } // refused
func f1(_ c: Int?) { guard let c else { print(1) }; print(c) } // refused
func f2(_ c: Int?) { guard let c else { }; print(c) } // refused
func f3(_ c: Int?) { guard let c else { if 1 > 2 { return } }; print(c) } // refused
func f4(_ c: Int?) { for _ in 0..<2 { guard let c else { continue }; print(c); guard c > 1 else { break } } }
func f5(_ c: Int?) { guard let c else { while true {} }; print(c) }
func f6(_ c: Int?) { guard let c else { do { return } }; print(c) }
func f7(_ c: Int?) { guard let c else { switch 1 { case 1: return; default: fatalError() } }; print(c) }
func f8(_ c: Int?) { guard let c else { if true { return } }; print(c) }
func h1() -> Never { } // refused
func h2() -> Never { while true {} }
func h3() -> Never { h2() }
func h4() -> Int { h2(); }
func h5(_ c: Bool) -> Int { if c { h2() } else { h2() } }
func h6(_ c: Bool) -> Int { assert(c); assertionFailure(); }
func h7(_ c: Bool) -> Int { assert(c); precondition(false) }
func h8(_ c: Bool) -> Int { guard c else { return 1 } } // refused
func i1(_ c: Bool) -> Int { let x = if c { 1 } else { fatalError() }; print(x) } // refused
func i2(_ c: Bool) -> Int { if c { 1 } else { 2 } }
func i3(_ c: Bool) -> Int { if c { 1 } else { print(2); return 1 } } // refused
func i4(_ c: Int) -> Int { switch c { case 1: 1; default: fatalError() } }
func i5(_ c: Bool) -> Int { #if DEBUG
  return 1
  #else
  return 2
  #endif
}
func i6() -> Int { while !false {} }
func i7() -> Int { let n = 1; if n == 1 { return 1 } }
func i8() -> Int { while (true) {} }
func i9() -> Int { if #available(macOS 11, *) { return 1 } }
func j1() -> Int { if #available(macOS 11, *) { return 1 } else { return 2 } }
func j2() -> Int { if MemoryLayout<Int>.size == 8 { return 1 } } // refused
func j3() -> Int { guard true else { } ; return 1 }
func j4() -> Int { guard false else { return 1 } }
func j5(_ x: Int) -> Int { switch x { case 1, 2: return 1 default: () } } // refused
func j6() -> Int { if false { } else { return 1 } }
func j7() -> Int { while true, 1 > 0 {} }
