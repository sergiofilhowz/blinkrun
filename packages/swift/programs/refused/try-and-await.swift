// What may throw says `try` and is taken by somebody; what has to be waited for says `await`
enum E: Error { case a, b }
enum F: Error { case c }
func g() throws -> Int { 1 }
func h() throws(E) -> Int { throw .a }
func s() async -> Int { 1 }
func ts() async throws -> Int { 1 }
struct P { var t: Int { get throws { 1 } }; var s: Int { get async { 1 } }; subscript(i: Int) -> Int { get throws { i } }; subscript(s s: String) -> Int { get async throws { 1 } }; init() {}; init(t: Int) throws {}; init(s: Int) async {}; static func + (a: P, b: P) throws -> P { a }; static prefix func ! (a: P) throws -> Bool { true } }
func re(_ f: () throws -> Int) rethrows -> Int { try f() }
func au(_ f: @autoclosure () throws -> Int) rethrows -> Int { try f() }
func ap(_ f: @autoclosure () -> Int) -> Int { f() }
func at(_ f: @autoclosure () throws -> Int) -> Int { 1 }
func aa(_ f: () async -> Int) async -> Int { await f() }
func ge<X: Error>(_ f: () throws(X) -> Int) throws(X) -> Int { try f() }
func a1(_ p: P) { _ = p.t } // refused
func a2(_ p: P) { _ = p[1] } // refused
func a3(_ p: P) throws { _ = try p.t + p[1] }
func a4(_ p: P) throws { _ = p.t + (try p[1]) } // refused
func a5(_ p: P) async throws { _ = await p.s; _ = try await p[s: ""]; _ = p[s: ""] } // refused
func a6(_ p: P) { _ = p.s } // refused
func a7() { _ = P(t: 1) } // refused
func a8() throws { _ = P(t: 1) } // refused
func a9() async { _ = P(s: 1) } // refused
func b1(_ p: P) throws { _ = p + p } // refused
func b2(_ p: P) throws { _ = try p + p }
func b3(_ p: P) throws { if !p { } } // refused
func b4() { _ = re { 1 } }
func b5() throws { _ = re { try g() } } // refused
func b6() throws { _ = try re { try g() } }
func b7() throws { _ = try re { g() } } // refused
func b8() throws { _ = au(try g()) } // refused
func b9() throws { _ = try au(g()) }
func c1() throws { _ = try ap(g()) } // refused
func c2() { _ = at(try g()) }
func c3() throws { let x: Int? = nil; _ = try x ?? g() }
func c4() throws { let x: Int? = nil; _ = x ?? g() } // refused
func c5() throws { let x: Int? = nil; _ = x ?? (try g()) } // refused
func c6() throws { let x = true; if x && g() == 1 {} } // refused
func c7() throws { let x = true; if try x && g() == 1 {} }
func c8() throws { _ = 1 + (try g()) }
func c9() throws { let x = 1; let y = x == 1 ? try g() : try g(); _ = y }
func d1() throws { let x = 1; _ = try x == 1 ? g() : g() }
func d2() throws { var x = 1; x = try g(); x += try g(); _ = x }
func d3() throws { _ = [try g(), try g()]; _ = (try g(), 1); _ = "\(try g())" }
func d4() throws { _ = try "\(g())"; _ = try [g(), g()] }
func d5() throws { _ = [g()] } // refused
func d6() async { async let x = s(); _ = x } // refused
func d7() async { async let x = s(); _ = await x }
func d8() async { async let x = ts(); _ = await x } // refused
func d9() async throws { async let x = ts(); _ = try await x }
func e1() { async let x = s(); } // refused
func e2(_ q: AsyncStream<Int>) { for await _ in q {} } // refused
func e3(_ q: AsyncStream<Int>) async { for await _ in q {} }
func e4(_ q: AsyncStream<Int>) async { for _ in q {} } // refused
func e5(_ q: AsyncThrowingStream<Int, any Error>) async { for try await _ in q {} } // refused
func e6(_ q: AsyncThrowingStream<Int, any Error>) async throws { for try await _ in q {} }
func e7(_ q: AsyncThrowingStream<Int, any Error>) async throws { for await _ in q {} } // refused
func e8() { do { throw E.a } catch {} }
func e9() { do { throw E.a } catch let e as E { _ = e } } // refused
func f1() { do { throw E.a } catch let e as F { _ = e } catch { } }
func f2() { do { _ = try h(); throw F.c } catch let e as E { _ = e } } // refused
func f3() { do throws(E) { _ = try h() } catch { let x: E = error; _ = x } }
func f4() { do throws(E) { _ = try g() } catch { } } // refused
func f5() { do { do { _ = try g() } catch is E { } } catch { } }
func f6() { do { _ = try g() } catch is E { throw E.a } catch { } } // refused
func f7() { do { _ = try g() } catch { throw error } } // refused
func f8() throws { do { _ = try g() } catch { throw error } }
func f9() throws(E) { do { _ = try h() } catch { throw error } }
func g1() throws(E) { do { _ = try g() } catch { throw error } } // refused
func g2() { _ = try? g(); _ = try! g() }
func g3() { _ = try? re { try g() } }
func g4() { let f: () -> Int = { try g() }; _ = f } // refused
func g5() { let f: () throws -> Int = { try g() }; _ = f }
func g6() { let f: () throws -> Int = { g() }; _ = f } // refused
func g7() { let f = { () throws(E) -> Int in try g() }; _ = f } // refused
func g8() { let f = { () throws(E) -> Int in try h() }; _ = f }
func g9() { let f = { await s() }; _ = f }
func h1() { let f = { s() }; _ = f } // refused
func h2() { Task { s() } } // refused
func h3() { Task { await s() } }
func h4() { Task { _ = try await ts() } }
func h5() { Task { _ = await ts() } } // refused
func h6() async { _ = await aa { s() } } // refused
func h7() async { _ = await aa { await s() } }
func h8() throws(E) { _ = try ge { () throws(E) in try h() } }
func h9() { _ = ge { 1 } }
func i1() throws(E) { _ = try ge { try g() } } // refused
