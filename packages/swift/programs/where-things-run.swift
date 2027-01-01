import Foundation
func on() -> String { Thread.isMainThread ? "main" : "off" }
func free() async -> String { on() }
@MainActor func mine() async -> String { on() }
@MainActor func mineNow() -> String { on() }
@MainActor final class M {
    var n = 0
    func sync() -> String { n += 1; return on() }
    func go() async -> String { let a = on(); await Task.yield(); return a + " " + on() }
    nonisolated func loose() -> String { on() }
    nonisolated func looseAsync() async -> String { let a = on(); let b = await sync(); return "\(a) \(b) \(on())" }
    var value: String { on() }
    subscript(i: Int) -> String { on() }
    struct Inner { func x() async -> String { on() } }
}
extension M { func more() async -> String { on() } }
@MainActor protocol Shown { func shown() async -> String }
struct S: Shown { func shown() async -> String { on() }; nonisolated func not() async -> String { on() } }
class Base: NSObject, Shown { func shown() async -> String { on() } }
class Below: Base { func below() async -> String { on() } }
actor W {
    func own() -> String { on() }
    func g(_ m: M) async -> [String] { [on(), await m.sync(), on(), await m.value, await m[1], await m.go(), on(), await free(), await mine(), await mineNow(), on()] }
}
func finish(_ f: @escaping @MainActor () async -> Void) {
    var done = false
    Task { @MainActor in await f(); done = true }
    while !done { RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1)) }
}
finish {
    let m = M(), w = W()
    print("1", on(), await free(), on(), await mine(), on())
    print("2", m.sync(), await m.go(), m.loose(), await m.looseAsync(), await m.more(), on())
    print("3", await w.own(), on(), await w.g(m), on())
    print("4", await S().shown(), await S().not(), await Base().shown(), await Below().below(), await M.Inner().x())
    print("5", await Task { on() }.value, await Task.detached { on() }.value, await Task.detached { @MainActor in on() }.value, await Task.detached { await m.sync() + on() }.value)
    print("6", await MainActor.run { on() }, await Task.detached { let a = on(); let b = await MainActor.run { on() }; return a + b + on() }.value)
    async let a = free(), b = mine(), c = on()
    print("7", await a, await b, await c, on())
    print("8", await withTaskGroup(of: String.self) { g in g.addTask { on() }; g.addTask { @MainActor in on() }; var all: [String] = []; for await x in g { all.append(x) }; return all.sorted() + [on()] }, on())
    print("9", await withCheckedContinuation { c in DispatchQueue.global().async { c.resume(returning: on()) } }, on())
    let f: @MainActor () -> String = { on() }, g: () async -> String = { on() }, h: @Sendable () async -> String = { on() }
    print("10", await Task.detached { await f() }.value, await g(), await h(), on())
    print("11", await Task { await withCheckedContinuation { c in DispatchQueue.main.async { Task { c.resume(returning: on()) } } } }.value)
    nonisolated func inner() async -> String { on() }
    func local() async -> String { on() }
    print("12", await inner(), await local(), on())
    try? await Task.sleep(nanoseconds: 1000); print("13", on())
    let s = AsyncStream<Int> { c in Task.detached { c.yield(1); c.yield(2); c.finish() } }
    for await x in s { print("14", x, on()) }
}
DispatchQueue.global().async { Task { print("15", on(), await mine(), on()) } }
Thread.sleep(forTimeInterval: 0.05); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
