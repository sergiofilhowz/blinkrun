// A `switch` has something for each value that there is
enum E { case a, b, c }
enum P { case x(Int), y(E, Bool), z(l: String?, r: E), w }
indirect enum T { case leaf, node(T, T) }
enum N {}
enum U { case ok(Int), never(Never), deep(N, Int) }
struct S { var a = 1 }
final class K {}
func a1(_ e: E) { switch e { case .a: print(1); case .b: print(2) } } // refused
func a2(_ e: E) { switch e { case .a: print(1); case .b, .c: print(2) } }
func a3(_ e: E) { switch e { case .a: print(1); case .b: print(2); case .c where e == .c: print(3) } } // refused
func a4(_ e: E) { switch e { case .a: print(1); case let x: print(x) } }
func a5(_ e: E) { switch e { case .a: print(1); case _: print(2) } }
func a6(_ e: E) { switch e { case .a: print(1); case let x where x == .b: print(x); default: break } }
func a7(_ e: E) { switch e { case E.a, E.b: print(1); case E.c: print(2) } }
func b1(_ b: Bool) { switch b { case true: print(1) } } // refused
func b2(_ b: Bool) { switch b { case true: print(1); case false: print(2) } }
func b3(_ b: Bool) { switch b { case true: print(1); case !true: print(2) } } // refused
func b4(_ a: Bool, _ b: Bool) { switch (a, b) { case (true, _): print(1); case (_, true): print(2) } } // refused
func b5(_ a: Bool, _ b: Bool) { switch (a, b) { case (true, _): print(1); case (_, true): print(2); case (false, false): print(3) } }
func b6(_ a: Bool, _ b: Bool, _ c: Bool) { switch (a, b, c) { case (true, false, _): print(1); case (_, true, false): print(2); case (false, _, true): print(3) } } // refused
func b7(_ a: Bool, _ b: Bool, _ c: Bool) { switch (a, b, c) { case (true, false, _): print(1); case (_, true, false): print(2); case (false, _, true): print(3); case (true, true, true), (false, false, false): print(4) } }
func o1(_ e: E?) { switch e { case .a: print(1); case .b: print(2); case .c: print(3) } } // refused
func o2(_ e: E?) { switch e { case .a: print(1); case .b: print(2); case .c: print(3); case nil: print(4) } }
func o3(_ e: E?) { switch e { case .a?: print(1); case .b?: print(2); case .c?: print(3); case .none: print(4) } }
func o4(_ e: E?) { switch e { case .some(.a): print(1); case .some(let x): print(x); case .none: print(4) } }
func o5(_ e: E?) { switch e { case let x?: print(x); case nil: print(4) } }
func o6(_ e: E?) { switch e { case let x?: print(x) } } // refused
func o7(_ e: E??) { switch e { case let x??: print(x); case nil: print(4) } } // refused
func o8(_ e: E??) { switch e { case let x??: print(x); case .some(nil): print(3); case nil: print(4) } }
func o9(_ e: Int?) { switch e { case 1: print(1); case nil: print(4) } } // refused
func p1(_ p: P) { switch p { case .x: print(1); case .y(.a, _): print(2); case .y(_, true): print(3); case .z, .w: print(4) } } // refused
func p2(_ p: P) { switch p { case .x: print(1); case .y(.a, _): print(2); case .y(_, true): print(3); case .y(.b, false), .y(.c, false): print(5); case .z, .w: print(4) } }
func p3(_ p: P) { switch p { case .x(let n) where n > 1: print(1); case .y, .z, .w: print(4) } } // refused
func p4(_ p: P) { switch p { case .x(1): print(1); case .y, .z, .w: print(4) } } // refused
func p5(_ p: P) { switch p { case .x(_): print(1); case .y(let t): print(t); case .z(let l, .a): print(l as Any); case .z(l: nil, r: _): print(2); case .z(l: let s?, r: .b): print(s); case .w: print(4) } } // refused
func p6(_ p: P) { switch p { case .x(_): print(1); case .y(let t): print(t); case .z(let l, .a): print(l as Any); case .z(l: nil, r: _): print(2); case .z(l: let s?, r: .b), .z(let s?, .c): print(s); case .w: print(4) } }
func t1(_ t: T) { switch t { case .leaf: print(1); case .node(.leaf, _): print(2); case .node(_, .leaf): print(3) } } // refused
func t2(_ t: T) { switch t { case .leaf: print(1); case .node(.leaf, _): print(2); case .node(_, .leaf): print(3); case .node(.node, .node): print(4) } }
func n1(_ n: N) { switch n {} }
func n2(_ n: Never) { switch n {} }
func u1(_ u: U) { switch u { case .ok: print(1) } }
func u2(_ u: Result<Int, Never>) { switch u { case .success(let x): print(x) } }
func u3(_ u: Result<Int, N>) -> Int { switch u { case .success(let x): return x } } // refused
func u4(_ u: U) { switch u { case .ok: print(1); case .never, .deep: print(2) } }
func i1(_ i: Int) { switch i { case 0: print(1); case 1...: print(2); case ..<0: print(3) } } // refused
func i2(_ i: Int) { switch i { case 0: print(1); case let n: print(n) } }
func i3(_ i: UInt8) { switch i { case 0...255: print(1) } } // refused
func i4(_ s: String) { switch s { case "a": print(1) } } // refused
func s1(_ s: S) { switch s { case let x: print(x) } }
func s2(_ s: S) { switch s { case is S: print(1) } }
func s3(_ s: S) { switch s { case let x as S: print(x) } }
func s4(_ s: Any) { switch s { case is Int: print(1); case let x as String: print(x) } } // refused
func s5(_ s: Any) { switch s { case let x as Any: print(x) } }
func s6(_ s: K) { switch s { case is AnyObject: print(1) } }
func s7(_ s: E) { switch s { case let x as any Equatable: print(x) } }
func s8(_ s: K) { switch s { case let k: print(k) } }
func e1(_ e: E) { switch e {} } // refused
func v1(_ v: Void) { switch v { case (): print(1) } }
func v2(_ v: (E, Int)) { switch v { case (.a, let n), (.b, let n): print(n); case (.c, 0): print(1) } } // refused
func v3(_ v: (E, Int)) { switch v { case (.a, let n), (.b, let n): print(n); case (.c, _): print(1) } }
func v4(_ v: (E, Int)) { switch v { case let (e, n): print(e, n) } }
func v5(_ v: (E, (Bool, E?))) { switch v { case (.a, (true, _)), (.b, (_, nil)): print(1); case (_, (_, .a?)), (.c, _), (.a, (false, .some)): print(2); case (.a, (_, nil)): print(3) } } // refused
func f1(_ e: E) -> Int { let x = switch e { case .a: 1; case .b: 2 }; return x } // refused
func f2(_ e: E) -> Int { switch e { case .a: 1; case .b: 2; case .c: 3 } }
func f3(_ e: E) { switch e { case .a: fallthrough; case .b: print(1) } } // refused
func f4(_ e: E) { switch e { case .a: fallthrough; case .b: print(1); @unknown default: print(2) } }
func f5(_ e: E) { switch e { case .a: fallthrough; case .b: print(1); @unknown case _: print(2) } }
func g1<X>(_ r: Result<X, any Error>) { switch r { case .success: print(1); case .failure(let e as E): print(e) } } // refused
func g2<X>(_ r: Result<X, any Error>) { switch r { case .success: print(1); case .failure(let e): print(e) } }
extension E: Error {}
func c1(_ o: Optional<Optional<Bool>>) { switch o { case true: print(1); case false: print(2); case .some(.none): print(3); case .none: print(4) } }
