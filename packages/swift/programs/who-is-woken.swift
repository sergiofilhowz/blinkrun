// Who goes on first on the main actor, of those that were woken by a cancel, a continuation, a value, a stream or a group, and in
// which order a cancel is heard. What comes of it most often in six goes; on Apple's simulator all but two did the same in 20 of 20.
import Foundation

@MainActor final class Said { var all = ""; func say(_ s: String) { all += s } }
actor Other { func go() {}; func sleepy() async { try? await Task.sleep(for: .seconds(60)) } }
nonisolated func plain(_ seconds: Int) async throws { try await Task.sleep(for: .seconds(seconds)) }
@concurrent func away(_ seconds: Int) async throws { try await Task.sleep(for: .seconds(seconds)) }
nonisolated(nonsending) func beside(_ seconds: Int) async throws { try await Task.sleep(for: .seconds(seconds)) }
struct MyClock: Clock {
    typealias Instant = ContinuousClock.Instant
    var now: Instant { ContinuousClock().now }
    var minimumResolution: Duration { .zero }
    func sleep(until d: Instant, tolerance: Duration?) async throws { try await ContinuousClock().sleep(until: d, tolerance: tolerance) }
}

@MainActor func often(_ name: String, _ one: @MainActor (Said) async -> Void) async {
    var seen: [String: Int] = [:]
    for _ in 0..<6 {
        let said = Said()
        await one(said)
        try? await Task.sleep(for: .milliseconds(2))
        seen[said.all, default: 0] += 1
    }
    print("\(name): \(seen.max { $0.value < $1.value }!.key)")
}
/// A sleeper, and then something that asks for a place in the line. `S` is the sleeper, `T` the task that is made after it was woken.
@MainActor func cancelled(_ name: String, _ wait: @escaping @MainActor () async throws -> Void) async {
    await often("cancel \(name), then a task") { said in
        let t = Task { @MainActor in do { try await wait(); said.say("s") } catch { said.say("S") } }
        try? await Task.sleep(for: .milliseconds(5))
        t.cancel()
        Task { @MainActor in said.say("T") }
        await Task.yield()
    }
}

func question() async throws {
    await cancelled("Task.sleep(for:)") { try await Task.sleep(for: .seconds(60)) }
    await cancelled("Task.sleep(nanoseconds:)") { try await Task.sleep(nanoseconds: 60_000_000_000) }
    await cancelled("Task.sleep(until:)") { try await Task.sleep(until: .now + .seconds(60)) }
    await cancelled("ContinuousClock.sleep") { try await ContinuousClock().sleep(for: .seconds(60)) }
    await cancelled("SuspendingClock.sleep") { try await SuspendingClock().sleep(for: .seconds(60)) }
    await cancelled("a clock of one's own") { try await MyClock().sleep(for: .seconds(60)) }
    await cancelled("Task.sleep by that clock") { try await Task.sleep(for: .seconds(60), clock: MyClock()) }
    await cancelled("nonisolated function") { try await plain(60) }
    await cancelled("concurrent function") { try await away(60) }
    await cancelled("nonsending function") { try await beside(60) }
    await cancelled("an actor's sleep") { await Other().sleepy(); try Task.checkCancellation() }
    await cancelled("a group's sleep") { try await withThrowingTaskGroup(of: Void.self) { g in g.addTask { try await Task.sleep(for: .seconds(60)) }; try await g.next() } }
    await cancelled("async let's sleep") { async let a: Void = Task.sleep(for: .seconds(60)); try await a }
    await cancelled("stream") { for await _ in AsyncStream<Int>(unfolding: { try? await Task.sleep(for: .seconds(60)); return nil }) {}; try Task.checkCancellation() }
    await cancelled("stream with nothing") { for await _ in AsyncStream<Int>.makeStream().stream {}; try Task.checkCancellation() }

    await often("handler that makes a task, as of a sleeper before it") { said in
        let a = Task { @MainActor in do { try await Task.sleep(for: .seconds(60)) } catch { said.say("x0 ") } }
        let b = Task { @MainActor in
            await withTaskCancellationHandler { try? await Task.sleep(for: .seconds(60)) } onCancel: { Task { @MainActor in said.say("h ") } }
            said.say("S ")
        }
        try? await Task.sleep(for: .milliseconds(5))
        a.cancel(); b.cancel()
        await Task.yield()
    }
    await often("two sleepers, the second cancelled first") { said in
        let a = Task { @MainActor in try? await Task.sleep(for: .seconds(60)); said.say("a") }
        let b = Task { @MainActor in try? await Task.sleep(for: .seconds(60)); said.say("b") }
        try? await Task.sleep(for: .milliseconds(5))
        b.cancel(); a.cancel()
        Task { @MainActor in said.say("T") }
        await Task.yield()
    }
    await often("checked continuation, resumed before a task") { said in
        var c: CheckedContinuation<Void, Never>?
        Task { @MainActor in await withCheckedContinuation { c = $0 }; said.say("C") }
        await Task.yield(); try? await Task.sleep(for: .milliseconds(2))
        c!.resume()
        Task { @MainActor in said.say("T") }
        await Task.yield()
    }
    await often("unsafe continuation, resumed before a task") { said in
        var c: UnsafeContinuation<Void, Never>?
        Task { @MainActor in await withUnsafeContinuation { c = $0 }; said.say("C") }
        await Task.yield(); try? await Task.sleep(for: .milliseconds(2))
        c!.resume()
        Task { @MainActor in said.say("T") }
        await Task.yield()
    }
    await often("a stream's next, yielded before a task") { said in
        let (s, c) = AsyncStream<Int>.makeStream()
        Task { @MainActor in for await n in s { said.say("\(n)") } }
        await Task.yield(); try? await Task.sleep(for: .milliseconds(2))
        c.yield(1)
        Task { @MainActor in said.say("T") }
        c.yield(2)
        await Task.yield()
        c.finish()
    }
    await often("who waits for a task's value, which ends before another task") { said in
        let t = Task { @MainActor in said.say("t"); Task { @MainActor in said.say("T") } }
        Task { @MainActor in await t.value; said.say("v") }
        await Task.yield()
    }
    await often("who waits for the value of a task that has ended") { said in
        let t = Task { @MainActor in said.say("t") }
        try? await Task.sleep(for: .milliseconds(2))
        Task { @MainActor in await t.value; said.say("v"); await t.value; said.say("v") }
        Task { @MainActor in said.say("T") }
        await Task.yield()
    }
    await often("a call of an actor and back") { said in
        let o = Other()
        Task { @MainActor in await o.go(); said.say("o") }
        Task { @MainActor in said.say("T") }
        await Task.yield()
    }
    await often("DispatchQueue.main, a task, and a sleeper that is cancelled between them") { said in
        let a = Task { @MainActor in try? await Task.sleep(for: .seconds(60)); said.say("a") }
        try? await Task.sleep(for: .milliseconds(5))
        DispatchQueue.main.async { said.say("q") }
        a.cancel()
        Task { @MainActor in said.say("T") }
        DispatchQueue.main.async { said.say("r") }
        try? await Task.sleep(for: .milliseconds(5))
    }
    await often("priorities") { said in
        Task(priority: .background) { @MainActor in said.say("b") }
        Task(priority: .high) { @MainActor in said.say("h") }
        Task(priority: .low) { @MainActor in said.say("l") }
        Task { @MainActor in said.say("m") }
        try? await Task.sleep(for: .milliseconds(5))
    }
    await often("handlers in handlers, and the sleeper in them") { said in
        let a = Task { @MainActor in
            await withTaskCancellationHandler {
                await withTaskCancellationHandler {
                    await withTaskCancellationHandler { try? await Task.sleep(for: .seconds(60)); said.say(" S") } onCancel: { MainActor.assumeIsolated { said.say("3") } }
                } onCancel: { MainActor.assumeIsolated { said.say("2") } }
            } onCancel: { MainActor.assumeIsolated { said.say("1") } }
        }
        try? await Task.sleep(for: .milliseconds(5))
        a.cancel()
        said.say("-")
        await Task.yield()
    }
    await often("children of a group, async lets, and a handler around them and within") { said in
        let a = Task { @MainActor in
            await withTaskCancellationHandler {
                async let x: Void = withTaskCancellationHandler { try? await Task.sleep(for: .seconds(60)) } onCancel: { MainActor.assumeIsolated { said.say("x") } }
                async let y: Void = withTaskCancellationHandler { try? await Task.sleep(for: .seconds(60)) } onCancel: { MainActor.assumeIsolated { said.say("y") } }
                await withTaskGroup(of: Void.self) { g in
                    for i in 1...3 { g.addTask { await withTaskCancellationHandler { try? await Task.sleep(for: .seconds(60)) } onCancel: { MainActor.assumeIsolated { said.say("\(i)") } } } }
                    await withTaskCancellationHandler { await g.waitForAll() } onCancel: { MainActor.assumeIsolated { said.say("i") } }
                }
                _ = await (x, y)
            } onCancel: { MainActor.assumeIsolated { said.say("o") } }
        }
        try? await Task.sleep(for: .milliseconds(10))
        a.cancel()
        try? await Task.sleep(for: .milliseconds(5))
    }
    await often("a group's next, of a child that ends before a task") { said in
        var c: CheckedContinuation<Void, Never>?
        Task { @MainActor in
            await withTaskGroup(of: Void.self) { g in
                g.addTask { @MainActor in await withCheckedContinuation { c = $0 }; Task { @MainActor in said.say("T") } }
                await g.next(); said.say("g")
            }
        }
        try? await Task.sleep(for: .milliseconds(5))
        c!.resume()
        try? await Task.sleep(for: .milliseconds(5))
    }
    await often("who waits for a value of a task that then makes another") { said in
        var c: CheckedContinuation<Void, Never>?
        let t = Task { @MainActor in await withCheckedContinuation { c = $0 }; said.say("t"); Task { @MainActor in said.say("T") } }
        Task { @MainActor in await t.value; said.say("v") }
        Task { @MainActor in await t.value; said.say("w") }
        try? await Task.sleep(for: .milliseconds(5))
        c!.resume()
        try? await Task.sleep(for: .milliseconds(5))
    }
    await often("Task.yield beside others") { said in
        Task { @MainActor in said.say("a"); await Task.yield(); said.say("b"); await Task.yield(); said.say("c") }
        Task { @MainActor in said.say("1"); await Task.yield(); said.say("2"); await Task.yield(); said.say("3") }
        try? await Task.sleep(for: .milliseconds(5))
    }
}
try await question()
