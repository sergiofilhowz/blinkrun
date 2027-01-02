import Foundation
// A closure that says `@concurrent` isn't on the main thread, whoever gives it and whatever it calls.
private func place(_ s: String) { print(s, Thread.isMainThread) }
private final class Work: Sendable {
    func look() async { place("look") }
    nonisolated(nonsending) func stays() async { place("stays") }
}
@MainActor private func begin(_ f: @escaping @concurrent () async -> Void) async { await Task { @concurrent in place("closure"); await f() }.value }
@MainActor func closuresForAnywhere() async {
    let w = Work()
    await begin { @concurrent in await w.look() }
    await begin { @concurrent in await w.stays() }
    let f = { @concurrent in place("kept"); await w.stays() }
    await f()
    await Task { await w.look(); place("between"); await w.stays() }.value
    place("here")
}
await closuresForAnywhere()
