// Who waits on the main actor is in its line again once what it waits for is there: before what the main thread asks for after some work, as
// here. What it asks for at once comes first: see `who-is-woken`.
import Foundation
@MainActor final class Door {
    var told: CheckedContinuation<Int, Never>?
    func ask() async -> Int { await withCheckedContinuation { told = $0 } }
    func deeper() async -> Int { await ask() }
}
var said: [String] = []
@MainActor func goes(_ name: String, _ wait: @escaping @MainActor (Door) async -> Int) async {
    let door = Door()
    said = []
    let one = Task { said.append("went on with \(await wait(door))") }
    while door.told == nil { await Task.yield() }
    door.told!.resume(returning: 1)
    said.append("resumed")
    usleep(20000)
    let two = Task { said.append("asked for after") }
    await one.value
    await two.value
    print("\(name): \(said.joined(separator: ", "))")
}
@MainActor func stream() async {
    let (all, to) = AsyncStream.makeStream(of: Int.self)
    said = []
    let one = Task { for await n in all { said.append("got \(n)") } }
    try? await Task.sleep(nanoseconds: 20_000_000)
    to.yield(1)
    usleep(20000)
    let two = Task { said.append("asked for after") }
    await two.value
    to.finish()
    await one.value
    print("a stream: \(said.joined(separator: ", "))")
}
@MainActor func value() async {
    said = []
    let door = Door()
    let first = Task { await door.ask() }
    let one = Task { said.append("has \(await first.value)") }
    while door.told == nil { await Task.yield() }
    try? await Task.sleep(nanoseconds: 20_000_000)
    door.told!.resume(returning: 1)
    usleep(20000)
    let two = Task { said.append("asked for after"); usleep(20000); said.append("done") }
    await one.value
    await two.value
    print("a task's: \(said.joined(separator: ", "))")
}
await goes("here") { await $0.ask() }
await goes("one deeper") { await $0.deeper() }
await stream()
await value()
// Somebody waits for a short time, and for who ends before that.
let short = Task { @MainActor in try? await Task.sleep(nanoseconds: 1_000_000); return 2 }
let gone = Task { @MainActor in do { try await Task.sleep(nanoseconds: 9_000_000_000); return 0 } catch { return 3 } }
gone.cancel()
print(await short.value, await gone.value)
@MainActor func add(_ n: Int) async -> Int { try? await Task.sleep(nanoseconds: UInt64(n) * 1_000_000); return n }
@MainActor func sum() async -> Int {
    await withTaskGroup(of: Int.self) { g in
        for n in 1...3 { g.addTask { await add(n) } }
        var all = 0
        for await n in g { all += n }
        return all
    }
}
print(await sum())
