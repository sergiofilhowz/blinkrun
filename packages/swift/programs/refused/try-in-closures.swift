// The same with closures, `for await`, accessors, values of variables and classes
import Foundation
enum E: Error { case a, b }
class C1: Error, @unchecked Sendable {}
final class C2: C1, @unchecked Sendable {}
func g() throws -> Int { 1 }
func h() throws(E) -> Int { throw .a }
func k() throws(C2) -> Int { 1 }
func s() async -> Int { 1 }
func p() -> Int { 1 }
func ge<X: Error>(_ f: () throws(X) -> Int) throws(X) -> Int { try f() }
func a1() { do { _ = try g() } catch let e as NSError { _ = e } }
func a2() { do { _ = try g() } catch let e as any Error { _ = e } }
func a3() { do { _ = try g() } catch _ { } }
func a4() { do { _ = try g() } catch let (e) { _ = e } }
func a5() { do { _ = try k() } catch let e as C1 { _ = e } }
func a6() { do { _ = try k() } catch is C2 { } }
func a7() { do { _ = try g() } catch is CancellationError { } catch let e where p() == 1 { _ = e } } // refused
func a8() async { defer { _ = await s() }; _ = p() }
func a9() throws(E) { _ = try ge { try h() } } // refused
func b1() throws(E) { _ = try [1].map { _ in try h() } } // refused
func b2() throws(E) { _ = try ge(h) }
func b3() throws(E) { do { _ = try ge { try h() } } catch { throw error } } // refused
func b4() { do { _ = try h() } catch let e { let x: E = e; _ = x } }
func b5() throws(E) { do throws(E) { throw .a } catch { throw error } }
func b6() { do { throw E.a } catch let e as E { _ = e } catch { } }
func b7(_ q: AsyncStream<Int>) async { for try await _ in q {} }
func b8(_ q: AsyncStream<Int>) async { do { for try await _ in q {} } }
func b9(_ q: AsyncThrowingStream<Int, any Error>) async { do { for try await _ in q {} } catch { } }
func c1<S: AsyncSequence>(_ q: S) async { for try await _ in q {} } // refused
func c2<S: AsyncSequence>(_ q: S) async where S.Failure == Never { for await _ in q {} }
func c3<S: AsyncSequence>(_ q: S) async throws { for await _ in q {} } // refused
func c4<S: AsyncSequence>(_ q: S) async throws(S.Failure) { for try await _ in q {} }
func c5() throws { let x = 1; let y = x == 1 ? 1 : 2 + try g(); _ = y } // refused
func c6() throws { let x: Int? = 1; let y = x ?? try g(); _ = y } // refused
func c7() throws { let x = p() == 1 && try g() == 2; _ = x } // refused
func c8() throws { let y = try g() == 2 && g() == 3; _ = y }
func c9() throws { _ = try g() as Any; _ = [try g(): try g()] }
func d1() async throws { _ = [1].map { _ in p() } + [try g()] }
func d2() async throws { _ = await s() == 1 ? try g() : try g() }
func d3() async { _ = await [s(), s()].map { _ in 1 } }
func d4() throws { let f = g; _ = try f(); let m = T.q; _ = try m(T())() }
struct T { func q() throws -> Int { 1 }; func callAsFunction() throws -> Int { 1 }; subscript(dynamicMember x: String) -> Int { 1 } }
func d5() throws { let t = T(); _ = try t(); _ = t() } // refused
func d6() { let t = T(); _ = t.q }
func d7() throws { let t: T? = T(); _ = try t?.q(); _ = t?.q() } // refused
func d8() { lazy var x = try! g(); _ = x; lazy var y = try g(); _ = y } // refused
func d9() throws { lazy var y = try g(); _ = y } // refused
func e1() throws { var y: Int { try g() }; _ = y } // refused
func e2() throws { var y: Int { get throws { try g() } }; _ = try y; _ = y } // refused
func e3() throws { func q() -> Int { try g() }; _ = q() } // refused
func e4() async { Task { @MainActor in _ = await s() }; Task.detached { _ = s() } } // refused
func e5() { DispatchQueue.main.async { _ = try g() } } // refused
func e6() { DispatchQueue.main.async { _ = await s() } } // refused
func e7() { _ = [1].first { _ in try g() == 1 } } // refused
func e8() { _ = (try? g()) ?? 1; _ = try? g() ?? 1 }
func e9() throws { _ = { try g() }() } // refused
func f1() throws { _ = try { try g() }() }
func f2() throws { _ = { g() }() } // refused
func f3() async { _ = await { await s() }() ; _ = { await s() }() } // refused
func f4(_ c: CheckedContinuation<Int, any Error>) { c.resume(with: Result { try g() }); c.resume(with: Result { g() }) } // refused
func f5() async throws { _ = try await withThrowingTaskGroup(of: Int.self) { q in q.addTask { try g() }; return try await q.next()! } }
func f6() async throws { _ = try await withCheckedThrowingContinuation { (c: CheckedContinuation<Int, any Error>) in c.resume(returning: g()) } } // refused
class B { init() throws {} ; func m() throws {} }
class D: B { override init() throws { try super.init() }; init(a: Int) throws { super.init() }; override func m() { super.m() } } // refused
class D2: B { override init() { try! super.init() }; init(a: Int) { super.init() } } // refused
struct G { var a = try? g(); var b: Int { get throws { try g() } set { _ = try g() } }; var c = 1 { didSet { _ = try g() } } } // refused
