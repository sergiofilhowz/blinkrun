// AsyncStream and AsyncThrowingStream made with unfolding: they end with the task that asks. As Apple's.
import Foundation
nonisolated(unsafe) var only = ""
let lock = NSRecursiveLock()
@Sendable func tell(_ s: String) { lock.withLock { Swift.print(s) } }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { tell("thrown \(error)") } } }
final class Count: @unchecked Sendable { let l = NSLock(); private var n = 0; func next() -> Int { l.withLock { n += 1; return n } }; var now: Int { l.withLock { n } } }
struct Broken: Error {}
func cancelled(_ body: @escaping @Sendable () async throws -> Void) async { let t = Task { while !Task.isCancelled { await Task.yield() }; do { try await body() } catch { tell("threw \(error)") } }; t.cancel(); await t.value }
func asks() async throws {
    await part("before") {
        let n = Count()
        await cancelled { var i = 0; for await x in AsyncStream(unfolding: { let k = n.next(); return k < 4 ? k : nil }, onCancel: { tell("onCancel") }) { i += x }; tell("plain \(i) called \(n.now)") }
        let m = Count(); await cancelled { var i = 0; for try await x in AsyncThrowingStream(unfolding: { let k = m.next(); return k < 4 ? k : nil }) { i += x }; tell("throwing \(i) called \(m.now)") }
        let o = Count(); await cancelled { for try await x in AsyncThrowingStream<Int, any Error>(unfolding: { _ = o.next(); throw Broken() }) { tell("\(x)") }; tell("broken called \(o.now)") }
        await cancelled { var i = 0; for await x in (AsyncStream<Int> { k in k.onTermination = { tell("ended \($0)") }; k.yield(1); k.yield(2); k.finish() }) { i += x }; tell("built \(i)") }
        await cancelled { var i = 0; for try await x in (AsyncThrowingStream<Int, any Error> { k in k.onTermination = { tell("ended \($0)") }; k.yield(1); k.yield(2); k.finish() }) { i += x }; tell("built, throwing \(i)") }
        await cancelled { var i = 0; for await x in (AsyncStream<Int> { k in k.onTermination = { tell("ended \($0)") }; k.yield(1); k.yield(2) }) { i += x }; tell("not finished \(i)") }
    }
    await part("during") {
        let t = Task { var i = 0; for await x in AsyncStream(unfolding: { () async -> Int? in do { try await Task.sleep(for: .seconds(30)); return 1 } catch { tell("woken \(Task.isCancelled)"); return 7 } }, onCancel: { tell("onCancel") }) { i += x; tell("has \(x)"); if i > 20 { break } }; tell("plain \(i)") }
        try await Task.sleep(for: .milliseconds(100)); t.cancel(); await t.value
        let u = Task { var i = 0; do { for try await x in AsyncThrowingStream(unfolding: { () async throws -> Int? in try await Task.sleep(for: .seconds(30)); return 1 }) { i += x }; tell("throwing \(i)") } catch { tell("throwing threw \(error)") } }
        try await Task.sleep(for: .milliseconds(100)); u.cancel(); await u.value
        let v = Task { var i = 0; do { for try await x in AsyncThrowingStream(unfolding: { () async throws -> Int? in do { try await Task.sleep(for: .seconds(30)); return 1 } catch { return 7 } }) { i += x; tell("has \(x)"); if i > 20 { break } }; tell("quiet \(i)") } catch { tell("quiet threw \(error)") } }
        try await Task.sleep(for: .milliseconds(100)); v.cancel(); await v.value
    }
    await part("between") {
        let t = Task { var i = 0; for await x in AsyncStream(unfolding: { 1 }, onCancel: { tell("onCancel") }) { i += x; if i == 3 { withUnsafeCurrentTask { $0?.cancel() }; tell("cancelled at 3") }; if i > 9 { break } }; tell("plain \(i)") }; await t.value
        let u = Task { var i = 0; do { for try await x in AsyncThrowingStream(unfolding: { 1 }) { i += x; if i == 3 { withUnsafeCurrentTask { $0?.cancel() } }; if i > 9 { break } }; tell("throwing \(i)") } catch { tell("throwing threw \(error)") } }; await u.value
    }
    await part("after") {
        let n = Count(), s = AsyncStream(unfolding: { () -> Int? in let k = n.next(); return k == 2 ? nil : k }); var i = s.makeAsyncIterator(), all: [Int?] = []
        for _ in 0..<4 { all.append(await i.next()) }; var j = s.makeAsyncIterator(); all.append(await j.next()); tell("\(all) called \(n.now)")
        let m = Count(), u = AsyncThrowingStream(unfolding: { () throws -> Int? in let k = m.next(); if k == 2 { throw Broken() }; return k }); var k = u.makeAsyncIterator()
        for _ in 0..<4 { do { tell("\(String(describing: try await k.next()))") } catch { tell("threw \(error)") } }; tell("called \(m.now)")
    }
}
func question() async throws { try await asks() }
try await question()
