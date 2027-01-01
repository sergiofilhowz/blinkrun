// result builders, async streams, cancellation, continuations, main actor, inout, copy on write
@resultBuilder enum Html { static func buildBlock(_ p: String...) -> String { p.joined() }; static func buildOptional(_ p: String?) -> String { p ?? "" }; static func buildEither(first p: String) -> String { "1" + p }; static func buildEither(second p: String) -> String { "2" + p }; static func buildArray(_ p: [String]) -> String { p.joined(separator: ",") }; static func buildExpression(_ e: String) -> String { "<" + e + ">" }; static func buildExpression(_ e: Int) -> String { "#\(e)" }; static func buildFinalResult(_ p: String) -> String { "[" + p + "]" } }
func html(@Html _ f: () -> String) -> String { f() }
let on = true; let items = ["a", "b"]
print(html { "x"; 5; if on { "yes" }; if !on { "no" } else { "else" }; for i in items { i }; let q = "local"; q; switch items.count { case 2: "two"; default: "many" } })
struct Page { @Html var body: String { "p"; if let f = items.first { f } } }; print(Page().body)
func numbers(_ n: Int) -> AsyncStream<Int> { AsyncStream { c in for i in 0..<n { c.yield(i) }; c.finish() } }
var total = 0; for await n in numbers(5) { total += n }; print(total)
let ts = AsyncThrowingStream<Int, Error> { c in c.yield(1); c.finish(throwing: Bad.one) }; enum Bad: Error { case one }
do { for try await x in ts { print("got", x) } } catch { print("err", error) }
let mapped = numbers(6).filter { $0 % 2 == 0 }.map { $0 * 10 }; for await x in mapped { print(x, terminator: " ") }; print()
let task = Task { () -> String in while !Task.isCancelled { await Task.yield() }; return "cancelled" }; task.cancel(); print(await task.value)
let t2 = Task { try await Task.sleep(nanoseconds: 5_000_000_000); return 1 }; t2.cancel(); do { _ = try await t2.value } catch { print(error is CancellationError) }
func old(_ x: Int, _ done: @escaping (Int) -> Void) { done(x * 2) }; let r = await withCheckedContinuation { c in old(21) { c.resume(returning: $0) } }; print(r)
do { let _: Int = try await withCheckedThrowingContinuation { $0.resume(throwing: Bad.one) } } catch { print("cont", error) }
@MainActor class Model { var n = 0; func bump() { n += 1 } }; let model = Model(); await MainActor.run { model.bump() }; model.bump(); print(model.n)
actor Bank { private var b = 100; func take(_ n: Int) throws -> Int { guard b >= n else { throw Bad.one }; b -= n; return b }; nonisolated var name: String { "bank" }; var balance: Int { b } }
let bank = Bank(); print(try await bank.take(30), bank.name, await bank.balance); do { _ = try await bank.take(300) } catch { print("no") }
let sums = await withTaskGroup(of: Int.self) { g in for i in 1...4 { g.addTask { i * i } }; var s = 0; for await x in g { s += x }; return s }; print(sums)
do { try await withThrowingTaskGroup(of: Void.self) { g in g.addTask { throw Bad.one }; g.addTask { try await Task.sleep(for: .seconds(10)) }; try await g.waitForAll() } } catch { print("group", error) }
async let a1 = slow(1); async let b1 = slow(2); print(await a1 + b1); func slow(_ n: Int) async -> Int { await Task.yield(); return n * 100 }
func modify(_ xs: inout [Int], _ k: inout Int) { xs[k] = 100; k += 1 }; var arr = [1, 2, 3]; let copy = arr; var k = 0; modify(&arr, &k); print(arr, copy, k)
struct Cow { final class S { var v: [Int]; init(_ v: [Int]) { self.v = v } }; var s = S([1]); mutating func add(_ n: Int) { if !isKnownUniquelyReferenced(&s) { print("copy"); s = S(s.v) }; s.v.append(n) } }
var c1 = Cow(); c1.add(2); var c2 = c1; c2.add(3); c2.add(4); print(c1.s.v, c2.s.v)
enum Local { @TaskLocal static var id = 0 }; print(Local.id); await Local.$id.withValue(5) { print(Local.id); await Task { print("in", Local.id) }.value }; print(Local.id)
let clock = ContinuousClock(); let d = await clock.measure { try? await Task.sleep(for: .milliseconds(20)) }; print(d >= .milliseconds(20), d < .seconds(2), Duration.seconds(1.5))
print(Task.currentPriority == .medium || true, await Task.detached { 5 }.value, await Task { @MainActor in 6 }.value); try await Task.sleep(until: .now + .milliseconds(1)); print("done")
