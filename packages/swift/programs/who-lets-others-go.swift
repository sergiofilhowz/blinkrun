import Foundation
func finish(_ f: @escaping @MainActor () async -> Void) { var done = false; Task { @MainActor in await f(); done = true }; while !done { RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1)) } }
@MainActor func probe(_ name: String, _ op: @MainActor () async -> Void) async {
    var ran = false
    DispatchQueue.main.async { ran = true }
    await op()
    print(name, ran ? "lets others" : "keeps")
    while !ran { await Task.yield() }
}
func empty() async {}
@MainActor func mainEmpty() async {}
func inherits(isolation: isolated (any Actor)? = #isolation) async {}
actor A { var n = 0; func add() { n += 1 }; func addLater() async { n += 1 }; nonisolated func loose() {}; nonisolated func looseAsync() async {} }
enum K { @TaskLocal static var x = 0 }
struct Two: AsyncSequence { typealias Element = Int; struct It: AsyncIteratorProtocol { var n = 0; mutating func next() async -> Int? { n += 1; return n < 3 ? n : nil } }; func makeAsyncIterator() -> It { It() } }
finish {
    let done = Task { 1 }; _ = await done.value
    await probe("empty") { await empty() }
    await probe("main empty") { await mainEmpty() }
    await probe("inherits") { await inherits() }
    await probe("done value") { _ = await done.value }
    await probe("done result") { _ = await done.result }
    await probe("continuation at once") { await withCheckedContinuation { $0.resume() } }
    await probe("unsafe continuation at once") { await withUnsafeContinuation { $0.resume() } }
    await probe("continuation by a task") { await withCheckedContinuation { c in Task { c.resume() } } }
    let (s, c) = AsyncStream<Int>.makeStream(); c.yield(1); c.yield(2); c.yield(3); c.finish()
    var it = s.makeAsyncIterator()
    await probe("stream next") { _ = await it.next() }
    await probe("stream for") { for await _ in s { break } }
    await probe("stream to the end") { for await _ in s {} }
    await probe("own sequence") { for await _ in Two() {} }
    await probe("empty group") { await withTaskGroup(of: Void.self) { _ in } }
    await probe("group of one") { await withTaskGroup(of: Void.self) { $0.addTask {} } }
    await probe("yield") { await Task.yield() }
    await probe("sleep 0") { try? await Task.sleep(nanoseconds: 0) }
    await probe("handler") { await withTaskCancellationHandler { } onCancel: {} }
    await probe("local") { await K.$x.withValue(1) { await mainEmpty() } }
    await probe("run") { await MainActor.run {} }
    let a = A()
    await probe("actor") { await a.add() }
    await probe("actor async") { await a.addLater() }
    await probe("actor value") { _ = await a.n }
    await probe("actor loose") { a.loose() }
    await probe("actor loose async") { await a.looseAsync() }
    await probe("async let") { async let x: Void = mainEmpty(); await x }
    await probe("measure") { _ = await ContinuousClock().measure { } }
    await probe("closure") { let f: () async -> Void = {}; await f() }
    await probe("sendable closure") { let f: @Sendable () async -> Void = {}; await f() }
    // A resumed one is in line from when it was resumed.
    var log: [String] = [], kept: CheckedContinuation<Void, Never>?
    let t = Task { await withCheckedContinuation { kept = $0 }; log.append("resumed") }
    await Task.yield(); await Task.yield()
    kept!.resume(); DispatchQueue.main.async { log.append("block") }
    await t.value; await Task.yield(); await Task.yield(); print(log)
    log = []
    let (s2, c2) = AsyncStream<Int>.makeStream()
    let t2 = Task { for await x in s2 { log.append("got \(x)") } }
    await Task.yield(); await Task.yield()
    c2.yield(1); DispatchQueue.main.async { log.append("block") }; c2.yield(2); c2.finish()
    await t2.value; await Task.yield(); await Task.yield(); print(log)
    log = []
    Task { log.append("1") }; Task(priority: .high) { log.append("2 high") }; Task(priority: .background) { log.append("3 low") }; Task { log.append("4") }; Task.immediate { log.append("now"); await Task.yield(); log.append("later") }; log.append("here")
    for _ in 0..<9 { await Task.yield() }; try? await Task.sleep(nanoseconds: 20_000_000); print(log)
}
