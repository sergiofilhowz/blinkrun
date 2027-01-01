import Foundation
setvbuf(stdout, nil, _IOLBF, 0)
struct Bad: Error { let n: Int }
final class Loud: Sendable { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone", n) } }
final class Quiet: Sendable { let n: Int; init(_ n: Int) { self.n = n } }
func wait(_ ms: UInt64) async -> UInt64 { try? await Task.sleep(nanoseconds: ms * 1_000_000); return ms }
func fails(_ n: Int) async throws -> Int { _ = await wait(2); throw Bad(n: n) }
func both() async -> (Int, String) { (await Int(wait(3)), "three") }
func cancels() async -> String { do { try await Task.sleep(nanoseconds: 3_000_000_000); return "slept" } catch { return "cancelled \(Task.isCancelled)" } }
func together() async { let t = Date(); async let a = wait(40), b = wait(40), c = wait(40); let sum = await a + b + c; print("sum", sum, Date().timeIntervalSince(t) < 0.1) }
func parts() async { async let (n, s) = both(); print(await s, await n, await n) }
func typed() async { async let x: Int? = 5; async let list: [Loud] = [Loud(1), Loud(2)]; print(await x as Any, await list.map(\.n)) ; print("end of typed") }
func throwing() async { do { async let a = fails(1); async let b = wait(1); print(await b); print(try await a) } catch { print("caught", error) } }
func unused() async { let t = Date(); async let a: Void = { let r = await cancels(); print("unused:", r) }(); print("leaves"); _ = t; if t.timeIntervalSinceNow > 5 { await a } }
func early() async throws { async let a: Void = { print("early:", await cancels()) }(); try await fails(7); await a }
func captured(_ k: Int) async -> Int { let l = Quiet(k); async let a = l.n * 2; async let b = { () async -> Int in await wait(1); return l.n * 3 }(); return await a + b }
func nested() async -> Int { async let a = captured(10); async let b: Int = { async let c = captured(20); return await c + 1 }(); let all = await [a, b]; return all.reduce(0, +) }
func inLoop() async { for i in 0..<3 { async let v = captured(i); if i == 1 { continue }; print("loop", i, await v) } }
func optional() async throws { async let a = fails(3); let r = try? await a; print("optional", r as Any); async let d = Result { try JSONDecoder().decode([Int].self, from: Data("[1,2]".utf8)) }; print(try await d.get()) }
func generic<T: Sendable>(_ a: T, _ f: @Sendable @escaping (T) async -> T) async -> [T] { async let x = f(a); async let y = f(f(a)); return await [a, x, y] }
actor Count { var n = 0; func up() -> Int { n += 1; return n }; func twice() async -> [Int] { async let a = up(); async let b = up(); return await [a, b].sorted() } }
await together(); await parts(); await typed(); await throwing(); await unused()
do { try await early() } catch { print("early threw", error) }
print(await nested()); await inLoop(); try await optional(); print(await generic(3) { $0 * 2 }, await Count().twice())
