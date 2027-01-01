// What is always so, for who asks whether the end is reached and for who asks for a value
func a1() { let x: Int; if true { x = 1 }; print(x) }
func a2() { let x: Int; if !false { x = 1 }; print(x) } // refused
func a3() { let x: Int; if 1 == 1 { x = 1 }; print(x) } // refused
func a4() { let x: Int; if #available(macOS 11, *) { x = 1 }; print(x) } // refused
func a5() { let x: Int; if true && true { x = 1 }; print(x) } // refused
func a6() { let x: Int; if (true) { x = 1 }; print(x) }
func a7() { let x: Int; if false { } else { x = 1 }; print(x) }
func a8() { let x: Int; if let y = Optional(1) { x = y }; print(x) } // refused
func a9(_ c: Bool) { let x: Int; if c { x = 1 } else { assertionFailure() }; print(x) } // refused
func b1(_ c: Bool) { let x: Int; if c { x = 1 } else { precondition(false) }; print(x) } // refused
func b2(_ c: Bool) { let x: Int; if c is Bool { x = 1 }; print(x) } // refused
func b3(_ c: Bool) { let x: Int; let y: Int? = 3; if let y { x = y }; print(x) } // refused
func b4(_ c: Bool) { let x: Int; if true, c { x = 1 }; print(x) } // refused
func b5(_ c: Bool) { let x: Int; while true { if c { x = 1; break } }; print(x) }
func b6(_ c: Bool) { let x: Int; switch true { case true: x = 1; case false: break }; print(x) } // refused
func b7(_ c: Bool) { let x: Int; let e = E.a; switch e { case .a: x = 1; case .b: break }; print(x) } // refused
enum E { case a, b }
func b8(_ c: Bool) { let x: Int; guard true else { return }; x = 1; print(x) }
func b9(_ c: Bool) { let x: Int; if false { print(x) }; x = 1; }
func c1(_ c: Bool) { let x: Int; if 1 == 2 { print(x) }; x = 1; } // refused
func c2(_ c: Bool) { let x: Int; let f = false; if f { print(x) }; x = 1; } // refused
func c3(_ c: Bool) { let x: Int; if !true { print(x) }; x = 1; } // refused
func c4(_ c: Bool) { let x: Int; if #available(macOS 11, *) { } else { print(x) }; x = 1 } // refused
func c5(_ c: Bool) { let x: Int; x = 1; if false { x = 2 }; if !true { x = 3 } } // refused
func c6(_ c: Bool) { let x: Int; guard #available(macOS 11, *) else { print(x); return }; x = 1 } // refused
func c7(_ c: Bool) { let x: Int; if c || true { x = 1 }; print(x) } // refused
func c8() -> Int { let c = true; guard c else { }; return 1 }
func c9() -> Int { guard #available(macOS 11, *) else { }; return 1 }
func d3() -> Int { if #unavailable(macOS 11) { } else { return 1 } }
func d4() -> Int { if 2 > 1 { return 1 } }
func d5() -> Int { let n = 3; if n * 2 > 5 { return 1 } }
func d6() -> Int { if "a" == "a" { return 1 } } // refused
func d7() -> Int { if 1.5 > 1 { return 1 } }
func d8() -> Int { if Int.max > 5 { return 1 } }
func d9() -> Int { let a = [1]; if a.count == 1 { return 1 } } // refused
func e1() -> Int { var n = 1; n += 1; if n == 2 { return 1 } }
func e2() -> Int { if let x = Optional(3) { return x } } // refused
func e3() -> Int { let x: Int? = nil; if let x { return x } } // refused
func e4() -> Int { let x: Int? = nil; if x == nil { return 1 } } // refused
func e5() -> Int { switch 1 { case 1: return 1; default: break } }
func e6() -> Int { switch true { case true: return 1; case false: break } }
func e7() -> Int { switch (true, false) { case (true, _): return 1; default: break } }
func e8() -> Int { let t = (1, true); if t.1 { return 1 } }
func e9() -> Int { if E.a == .a { return 1 } } // refused
func f1() -> Int { if case .a = E.a { return 1 } }
func f2() -> Int { let x = F.b(3); if case .b(let y) = x { return y } }
enum F { case a, b(Int) }
func f3() -> Int { if k { return 1 } } // refused
let k = true
struct S { static let on = true; let p = true; func m() -> Int { if p { return 1 } }; func n() -> Int { if S.on { return 1 } } } // refused
func f4() -> Int { if UInt8(3) > 2 { return 1 } }
func f5() -> Int { if Bool(true) { return 1 } }
func f6() -> Int { let c: Bool; c = true; if c { return 1 } }
func f7() -> Int { for _ in 0..<1 { return 1 } } // refused
func f8() -> Int { let c = [1, 2]; for x in c { return x } } // refused
func f9() -> Int { print(1); assert(false) }
func g1() -> Int { preconditionFailure("a") }
func g2() -> Int { let t = 1; while t == 1 { } }
func g3() -> Int { repeat { } while 1 == 1 }
func g4() -> Int { if MemoryLayout<Int>.size == 4 { } else { return 1 } } // refused
func g5(_ x: Any) -> Int { if x is Any { return 1 } }
func g6(_ x: C) -> Int { if x is C { return 1 } }
func g7(_ x: D) -> Int { if x is C { return 1 } }
func g8(_ x: Int) -> Int { if let y = x as? Int { return y } }
func g9(_ x: Int) -> Int { if x is CustomStringConvertible { return 1 } }
class C {}; class D: C {}
func h1(_ x: Int) -> Int { if x is String { } else { return 1 } }
func h2(_ x: Int) -> Int { return x > 1 ? 1 : 2; }
func h3(_ x: Int) -> Int { assert(x > 1, "a"); preconditionFailure() }
func h4(_ x: Int) -> Int { if x == x { return 1 } } // refused
func h5() -> Int { let b = !false; if b { return 1 } }
func h7() -> Int { let b = true ? 1 : 2; if b == 1 { return 1 } }
