// What `extension Actor` adds is done on the actor, and the main actor is found as an actor too.
import Foundation

actor Own { var n = 0; func own() { assertIsolated(); print("own \(Thread.isMainThread)") }; func given(_ f: (isolated Own) -> Void) { assertIsolated(); f(self) } }
extension Own { func ext() { assertIsolated(); print("ext \(Thread.isMainThread)") } }
extension Actor {
    func any() { assertIsolated(); print("any \(Thread.isMainThread)") }
    func anyAsync() async { assertIsolated(); print("anyAsync \(Thread.isMainThread)"); await Task.yield(); assertIsolated(); print("still \(Thread.isMainThread)") }
    var here: Bool { assertIsolated(); return Thread.isMainThread }
}
protocol Kept: Actor { var n: Int { get set } }
extension Kept { func add() { assertIsolated(); n += 1; print("add \(n) \(Thread.isMainThread)") } }
extension Own: Kept {}
func par(_ k: isolated Own) { k.assertIsolated(); print("par \(Thread.isMainThread)") }
func gen<A: Actor>(_ k: isolated A) { k.assertIsolated(); print("gen \(Thread.isMainThread)") }
func some(_ k: isolated any Actor) { k.assertIsolated(); print("some \(Thread.isMainThread)") }
@MainActor func onMain() { MainActor.shared.assertIsolated(); MainActor.assertIsolated(); MainActor.preconditionIsolated(); print("main") }

func question() async throws {
    let k = Own()
    await k.own()
    await k.given { $0.assertIsolated(); print("given \(Thread.isMainThread)") }
    await k.ext()
    await k.any()
    await k.anyAsync()
    print("here \(await k.here)")
    await k.add()
    await par(k)
    await gen(k)
    await some(k)
    await onMain()
    await MainActor.shared.any()
    await MainActor.shared.anyAsync()
    print("here \(await MainActor.shared.here)")
    await gen(MainActor.shared)
    await some(MainActor.shared)
}
try await question()
