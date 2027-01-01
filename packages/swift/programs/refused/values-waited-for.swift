// What is read has its value by then, and a `let` gets it once
func a(_ c: Bool) { let x: Int; if c { x = 1 }; print(x); print(x) } // refused
func a1() { let x: Int; if true { x = 1 }; print(x) }
func a2() { let x: Int; while true { x = 1; break }; print(x) }
func a3() { let x: Int; repeat { x = 1 } while false; print(x) }
func a4() { let x: Int; repeat { x = 1 } while true } // refused
func a5(_ c: Int?) { let x: Int; guard let c else { return }; x = c; print(x) }
func a6(_ c: Int?) { let x: Int; guard let c else { print(x); return }; x = c; print(x) } // refused
func a7(_ c: Bool) { let x: Int; if c { x = 1 } else { fatalError() }; print(x) }
func a8(_ c: Bool) { let x: Int; switch c { case true: x = 1; case false: x = 2 }; print(x) }
func a9(_ c: Bool) { let x: Int; switch c { case true: x = 1; fallthrough; case false: x = 2 }; print(x) } // refused
func b1(_ c: Bool) { let x: Int; switch c { case true: x = 1; fallthrough; case false: print(x) } } // refused
func b2() { let x: Int; do { x = try t() } catch { print(x) } } // refused
func b3() { let x: Int; do { x = try t() } catch { x = 2 }; print(x) }
func b4() { let x: Int; do { x = 1; try v() } catch { x = 2 }; print(x) } // refused
func b5() { var x: Int; do { x = 1; try v() } catch { x = 2 }; print(x) }
func b6() { var x: Int; do { try v(); x = 1; try v() } catch { print(x) } } // refused
func t() throws -> Int { 1 }
func v() throws { }
func c1() { let x: Int; defer { print(x) }; x = 1 }
func c2(_ c: Bool) { let x: Int; defer { print(x) }; if c { return }; x = 1 } // refused
func c4() { var x: Int; do { defer { x = 1 }; print(1) }; print(x) } // refused
func d1() { var x: Int; let f = { x = 1 }; f(); print(x) } // refused
func d2() { var x: Int; x = 1; let f = { x = 2 }; f(); print(x) }
func d3() { let x: Int; let f = { print(x) }; x = 1; f() } // refused
func d4() { let x: Int; func g() { print(x) }; x = 1; g() }
func d5() { let x: Int; func g() { print(x) }; g(); x = 1 } // refused
func d6() { let x: Int; func g() { h() }; func h() { print(x) }; g(); x = 1 } // refused
func d7() { var x: Int; func g() { x = 1 }; g(); print(x) } // refused
func d8() { let x: Int; func g() { print(x) }; let k = g; x = 1; k() } // refused
func d9(_ c: Bool) { let x: Bool; _ = c && x; x = true } // refused
func e1(_ c: Int?) { let x: Int; _ = c ?? x; x = 1 } // refused
func e2() { let x: Int; _ = [1].map { $0 + x }; x = 1 } // refused
func e3() { let x: Int; _ = { [x] in print(x) }; x = 1 } // refused
func e4() { let x: Int; _ = [1].map { _ in let x = 2; return x }; x = 1 }
func e5() { var x: Int; x += 1; print(x) } // refused
func e6() { var x: [Int]; x.append(1); print(x) } // refused
func e7() { var x: [Int]; x[0] = 1; print(x) } // refused
func e8() { var s: S; s.a = 1; s.b = 2; print(s) } // refused
struct S { var a: Int, b: Int; func m() {}; mutating func n() {}; var p: Int { get { 1 } set {} } }
func e9() { var s: S; s.m(); print(s.a) } // refused
func f1() { var s: S; s.n(); s.p = 1; print(s.p) } // refused
func f2() { var t: (Int, Int); t.0 = 1; print(t.0); print(t.1); t.1 = 2; print(t) } // refused
func f3() { let t: (Int, Int); t.0 = 1; t.1 = 2; print(t) }
func f4() { let t: (Int, Int); t.0 = 1; t.0 = 2; print(t) } // refused
func f5() { let t: (a: Int, b: (Int, Int)); t.a = 1; t.b = (1, 2); print(t, t.b.0) }
func f6() { let t: (Int, Int); t = (1, 2); t = (1, 2); print(t) } // refused
func f7() { let a: Int, b: Int; (a, b) = (1, 2); print(a, b); (a, b) = (3, 4) } // refused
func f8() { let (a, b): (Int, Int); (a, _) = (1, 2); print(a, b) } // refused
func g1() { for i in 0..<2 { let x: Int; if i == 0 { continue }; x = 1; print(x) } }
func g2() { let x: Int; for i in 0..<2 { if i == 0 { x = 1 } }; print(x) } // refused
func g3() { let x: Int; while true { x = 1; return } }
func g4() { let x: Int; while true { x = 1; break }; print(x) }
func g5() { let x: Int; for _ in 0..<2 { x = 1; break }; print(x) } // refused
func g6() { let x: Int; l: for _ in 0..<2 { for _ in 0..<2 { x = 1; continue l } } } // refused
func g7() { let x: Int; l: for _ in 0..<2 { for _ in 0..<2 { x = 1; break l } } }
func g8() { var x: Int?; print(x as Any); x = 1; let y: Int?; print(y as Any) } // refused
func g9() { var x: Optional<Int>; print(x as Any); x = 1 } // refused
func h1() { var x: Int!; print(x as Any); x = 1; var y: (Int?, Int?); print(y); y = (1, 2) }
func h2() { weak var x: C?; print(x as Any); x = C(); unowned let u: C; print(u) } // refused
final class C { var n = 1; var k: Int { n } }
func h3() { let c: C; c.n = 1; print(c.k) } // refused
func h4() { let c: C; c = C(); c.n = 1; print(c.k) }
func h5(_ x: inout Int) { }
func h6() { var x: Int; h5(&x) } // refused
func h7() { let x: Int; return; }
func h8() { let x: Int; return; print(x) }
func h9() { let x: Int = { let y: Int; y = 1; return y }(); print(x) }
func i1() { _ = { let y: Int; print(y) } } // refused
func i2() { _ = { (c: Bool) -> Int in let y: Int; if c { y = 1 }; return y } } // refused
func i3() { let x: Int; if let y = Int("1") { x = y } else if let y = Int("2") { x = y } else { x = 3 }; print(x) }
func i4() { let x: Int; if let y = Int("1") { x = y } else if let y = Int("2") { x = y }; print(x) } // refused
func i5(_ c: Bool) { let x: Int; x = if c { 1 } else { 2 }; print(x) }
func i6() { let x: Int; print("a \(x)"); x = 1 } // refused
func i7() { let x: Int; _ = type(of: x); x = 1 }
func i8() { let x: Int; let y = (x, 1); x = y.1 } // refused
func i9() { var x: Int; _ = x; x = 1; let z: Int; z; z = 1 } // refused
func j1() async { let x: Int; async let y = x; x = 1; _ = await y } // refused
func j2() { let x: Int; withUnsafePointer(to: x) { _ in }; x = 1 } // refused
func j3() { let x: Int; switch x { default: break }; x = 1; switch x { case 1: break; default: break } } // refused
func j4<T>(_ a: T) -> T { let b: T; b = a; return b }
func j5() { var x: Int { 1 }; print(x); var y = 1 { didSet { print(y) } }; y = 2; lazy var z = 2; print(z) }
func j6(_ c: Bool) { let x: String; if c { x = "a" } else { return }; print(x) }
func j7() { var x: Int; if case let y = x { print(y) }; x = 1 } // refused
func j8() { let x: Int; x = 1; x = 2; x = 3 } // refused
func j9(_ c: Bool) { let x: Int; if c { x = 1 }; x = 2 } // refused
func k2() { let x: Int; let k = \S.a; _ = k; x = 1; var s = S(a: x, b: x); s[keyPath: k] = x }
func k3() { var x: Int; _ = { x = 1 } } // refused
