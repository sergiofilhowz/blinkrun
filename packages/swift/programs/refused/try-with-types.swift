// The same with what `throws(E)` says, of types that have `E` as a parameter too
import Foundation
enum E: Error { case a, b }
func g() throws -> Int { 1 }
func s() async -> Int { 1 }
struct Box<F: Error> { var v: Int { get throws(F) { 1 } }; subscript(i: Int) -> Int { get throws(F) { i } }; func f() throws(F) -> Int { 1 }; init() {}; init(x: Int) throws(F) {} }
func a1(_ t: Task<Int, Never>) async { _ = await t.value; _ = t.value } // refused
func a2(_ t: Task<Int, any Error>) async { _ = await t.value } // refused
func a3(_ t: Task<Int, any Error>) async throws { _ = try await t.value }
func a4(_ t: Task<Int, any Error>) async { _ = await t.result }
func a5(_ b: Box<Never>) { _ = b.v; _ = b[1]; _ = b.f() }
func a6(_ b: Box<E>) { _ = b.v } // refused
func a7(_ b: Box<E>) { _ = b[1] } // refused
func a8(_ b: Box<E>) { _ = b.f() } // refused
func a9(_ b: Box<E>) throws(E) { _ = try b.v + b[1] + b.f(); _ = try Box<E>(x: 1) }
func b1(_ b: Box<any Error>) throws(E) { _ = try b.v } // refused
func b2(_ b: Box<any Error>) throws(E) { _ = try b[1] } // refused
func b3<F>(_ b: Box<F>) throws(F) { _ = try b[1] + b.v }
func b4<F>(_ b: Box<F>) throws(E) { _ = try b.v } // refused
func b5(_ r: Result<Int, Never>) -> Int { r.get() }
func b6(_ r: Result<Int, E>) throws(E) -> Int { try r.get() }
func b7(_ r: Result<Int, E>) -> Int { r.get() } // refused
func b8(_ r: Result<Int, any Error>) throws(E) -> Int { try r.get() } // refused
protocol Q { associatedtype Fa: Error; var v: Int { get throws(Fa) }; func f() async throws(Fa) -> Int; static func m() throws }
func b9<X: Q>(_ q: X) throws(X.Fa) { _ = try q.v }
func c1<X: Q>(_ q: X) async throws(X.Fa) { _ = try await q.f() }
func c2<X: Q>(_ q: X) { _ = q.v } // refused
func c3<X: Q>(_ q: X) where X.Fa == Never { _ = q.v }
func c4(_ q: any Q) throws { _ = try q.v; try type(of: q).m() }
func c5(_ q: any Q) { _ = q.v } // refused
struct R: Q { typealias Fa = Never; var v: Int { 1 }; func f() async -> Int { 1 }; static func m() {} }
func c6() async { _ = R().v; _ = await R().f(); R.m() }
func c7() throws { let d = try JSONDecoder().decode([Int].self, from: Data()); _ = d; _ = try? JSONEncoder().encode(d) }
func c8() { _ = JSONDecoder().decode([Int].self, from: Data()) } // refused
func c9() async throws { let n = Task { try g() }; _ = try await n.value; let m = Task { 1 }; _ = await m.value; _ = await n.value } // refused
func d1() async { let n = Task { await s() }; _ = await n.value; n.cancel() }
func d2() async throws { try await Task.sleep(nanoseconds: 1); await Task.yield(); await Task.sleep(nanoseconds: 1) } // refused
func d3() async { await withTaskGroup(of: Int.self) { q in q.addTask { await s() }; for await x in q { _ = x } } }
func d4() async throws { try await withThrowingTaskGroup(of: Int.self) { q in q.addTask { try g() }; for try await x in q { _ = x }; for await x in q { _ = x } } } // refused
func d5() async { _ = await withCheckedContinuation { c in c.resume(returning: 1) } }
func d6() async { _ = withCheckedContinuation { c in c.resume(returning: 1) } } // refused
@MainActor final class M { var x = 1; func f() async throws {}; func h() { Task { try await f() }; Task { await f() }; Task { f() } } } // refused
actor Ac { var n = 0; func up() { n += 1 }; func two() async { up(); await three(); three() }; func three() async {} } // refused
func d7(_ a: Ac) async { await a.up(); _ = await a.n; a.three() } // refused
func d8() throws { let x = [1, 2]; _ = try x.map { try g() + $0 }.filter { _ in try g() == 1 }.reduce(0) { try $0 + $1 + g() }; try x.forEach { _ in try g() } }
func d9() throws { let x = [1, 2]; x.forEach { _ in _ = try g() } } // refused
func e1() { let x = [1, 2]; _ = x.sorted { _, _ in try g() == 1 } } // refused
func e2() throws { let x = [1: 2]; _ = try x.mapValues { _ in try g() }; _ = x.mapValues { _ in try g() } } // refused
func e3() { let x: Int? = 1; _ = x.map { _ in try g() } } // refused
func e4() throws { let x: Int? = 1; _ = try x.map { _ in try g() }; _ = try x.flatMap { _ in try g() } }
func e5() throws { let f = FileManager.default; let p = try f.contentsOfDirectory(atPath: "/"); _ = p; f.removeItem(atPath: "x") } // refused
func e6() throws { let h = { (x: Int) throws in _ = try g() }; h(1) } // refused
func e7() throws { try FileManager.default.removeItem(atPath: "x") ; try? FileManager.default.removeItem(atPath: "x"); try! FileManager.default.removeItem(atPath: "x") }
func e8() { switch (try? g()) { case .some(let x) where x == 1: break; case nil, .some: break } }
func e9() throws { let a = [try g(), 2], b = ["a": try g()]; _ = (a, b); let c = try (g(), g()); _ = c; let d: [Int] = try [g()] + [g()]; _ = d }
