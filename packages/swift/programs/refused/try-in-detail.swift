// The same with `do`, `rethrows`, operators and what is worked out later
enum E: Error { case a, b }
enum F: Error { case c }
class C1: Error, @unchecked Sendable {}
final class C2: C1, @unchecked Sendable {}
func g() throws -> Int { 1 }
func h() throws(E) -> Int { throw .a }
func h2() throws(F) -> Int { throw .c }
func k() throws(C2) -> Int { 1 }
func n() throws(Never) -> Int { 1 }
func s() async -> Int { 1 }
func p() -> Int { 1 }
func ts() async throws -> Int { 1 }
func re(_ f: () throws -> Int) rethrows -> Int { try f() }
func a1() { do { throw E.a } catch { let x: E = error; _ = x } } // refused
func a2() { do { _ = try h() } catch let e as E { _ = e } }
func a3() { do { _ = try h() } catch is E { } }
func a4() { do throws(E) { throw .a } catch let e as E { _ = e } }
func a5() { do { _ = try h(); _ = try h2() } catch let e as E { _ = e } catch let e as F { _ = e } } // refused
func a6() { do { let e = E.a; throw e } catch is E { } } // refused
func a7() throws(C1) { _ = try k() }
func a8() { _ = n() }
func a9() { _ = try n() }
func b1() throws(any Error) { _ = try g() }
func b2() throws { _ = 1 + try g() } // refused
func b3() throws { var x = 1; x += try g(); x = 2; x = x == 1 ? try g() : 2 ; _ = x }
func b4() async { _ = 1 + await s() } // refused
func b5() async throws { _ = await try ts() }
func b6() throws { let x = try if p() == 1 { try g() } else { 2 }; _ = x }
func b7() throws { let x = if p() == 1 { try g() } else { 2 }; _ = x }
func b8() throws { let x = switch p() { case 1: try g(); default: 2 }; _ = x }
func b9() { _ = await p() } // refused
func c1() { _ = try p() }
func c2(_ f: () throws -> Int) rethrows -> Int { try g() } // refused
func c3(_ f: () throws -> Int) rethrows -> Int { throw E.a } // refused
func c4(_ f: () throws -> Int) rethrows -> Int { do { return try f() } catch { throw error } }
func c5(_ f: () throws -> Int) rethrows -> Int { do { return try g() } catch { throw error } } // refused
func c6(_ f: () throws -> Int) rethrows -> Int { try re(f) }
func c7(_ f: () throws -> Int) rethrows -> Int { try re { try f() } }
func c8(_ f: () throws -> Int) rethrows -> Int { try re { try g() } }
func c9(_ f: () throws -> Int) rethrows -> Int { do { return try f() } catch { throw E.a } }
func d1(_ f: () throws -> Int) rethrows -> Int { let q = f; return try q() } // refused
func d2(_ f: (() throws -> Int)?) throws -> Int { try f?() ?? 1 }
func d3() throws { _ = try (try g()) + g() }
func d4() throws { let x: Int? = 1; guard let y = x, try g() == y else { return } }
func d5() throws { while try g() == 2 {} ; for _ in 0..<(try g()) {}; repeat {} while try g() == 2; switch try g() { default: break } }
func d6() throws { if let _ = try? g(), case let x = try g(), x == 1 {} }
func d7() throws { switch 1 { case 1 where try g() == 1: break; default: break } }
func d8() throws { throw try g() == 1 ? E.a : E.b }
func d9() throws { _ = try [1].map { _ in try g() }.map { _ in try g() } }
func e1() throws { _ = try [1].map { _ in g() } } // refused
func e2() throws { _ = [1].map { _ in try! g() } }
func e3() throws { _ = try! [1].map { _ in try g() }; _ = try? [1].map { _ in g() } } // refused
func e4() async throws { async let x = g(); _ = try await x }
func e5() async throws { async let x = g(); _ = await x } // refused
func e6() async { let (a, b) = await (s(), s()); _ = (a, b); _ = (await s(), s()) } // refused
func e7() async { async let (a, b) = (s(), s()); _ = await (a, b); _ = a } // refused
func e8() async { defer { Task { await s() } }; _ = "\(await s())"; _ = "\(s())" } // refused
func e9() async { _ = await s() + s(); _ = s() + (await s()) } // refused
func f1(_ x: Int?) async { _ = await x ?? s(); } // refused
func f2(_ x: Int?) async { _ = x ?? (await s()) } // refused
func f3(_ x: Bool) async { if x, await s() == 1 {}; if await x && s() == 1 {} } // refused
struct T { init() throws {}; init(_ x: Int) async {}; func f() throws -> T { self }; var g: T { get async throws { self } }; static var z: Int { get throws { 1 } } }
func f4() throws { _ = try T().f().f(); _ = try (T()).f(); _ = (try T()).f() } // refused
func f5() async throws { _ = try await T().g.f().g; _ = try T().g } // refused
func f6() { _ = T.z; _ = try? T.z } // refused
func f7() { let q: [() throws -> Int] = [g]; _ = q[0]() ; _ = q.first?() } // refused
func f8() throws { let q = { try g() }; _ = q(); _ = try q() } // refused
func f9(_ q: (Int) throws -> Int) { _ = q(1) } // refused
func g1(_ q: (Int) throws(Never) -> Int) { _ = q(1) }
func g2<X: Error>(_ q: (Int) throws(X) -> Int) { _ = q(1) } // refused
func g3<X: Error>(_ q: (Int) throws(X) -> Int) throws(X) { _ = try q(1) }
func g4<X: Error>(_ q: (Int) throws(X) -> Int) throws { _ = try q(1) }
func g5<X: Error>(_ q: (Int) throws(X) -> Int) throws(E) { _ = try q(1) } // refused
func g6(_ q: (Int) throws(E) -> Int) { do { _ = try q(1) } catch .a { } catch .b { } } // refused
func g7(_ q: (Int) throws(E) -> Int) { do { _ = try q(1) } catch let e where e == .a { } } // refused
func g8() { do { } catch { } ; do { _ = p() } catch is E { } }
func g9() { do { do { _ = try g() } catch { throw error } } catch { } }
func h1() throws { do { _ = g() } catch { } } // refused
func h3() { do { _ = g() } catch { } } // refused
func h4() { do { _ = g() } catch is E { } } // refused
