// Who hears that a task is cancelled never outlives the scope that it was given to: it may use what stands there.
import Foundation
final class Flag: @unchecked Sendable { private let l = NSLock(); private var v = false
    func set() { l.lock(); v = true; l.unlock() }
    func get() -> Bool { l.lock(); defer { l.unlock() }; return v }
    func wait() { while !get() { Thread.sleep(forTimeInterval: 0.001) } } }
final class Held: @unchecked Sendable { let words = (0..<4).map { "word \($0)" } }

// The operation ends while its handler is at work: the scope ends after both.
func late() async -> String {
    let heard = Flag(), over = Flag(), held = Held()
    await withTaskCancellationHandler { heard.wait() } onCancel: {
        heard.set()
        Thread.sleep(forTimeInterval: 0.05)
        if held.words.count == 4 { over.set() }
    }
    return "\(over.get())"
}
// The inner handler holds up the cancelling: no scope ends before all have been told, the outer one too.
func two(_ inner: Flag, _ outer: Flag) async {
    await withTaskCancellationHandler {
        await withTaskCancellationHandler { inner.wait() } onCancel: { inner.set(); Thread.sleep(forTimeInterval: 0.05) }
    } onCancel: { outer.set() }
}
func run(_ body: @escaping @Sendable () async -> Void) async {
    let begun = Flag()
    let one = Task.detached { begun.set(); await body() }
    begun.wait(); Thread.sleep(forTimeInterval: 0.01)
    one.cancel()
    await one.value
}
await run { print("handler over before its scope:", await late()) }
let inner = Flag(), outer = Flag()
await run { await two(inner, outer) }
print("inner heard:", inner.get(), "outer heard:", outer.get())
// Many at a time, with what the scope alone keeps
await withTaskGroup(of: Bool.self) { g in
    for _ in 0..<200 {
        g.addTask {
            let one = Task.detached { () -> Bool in
                let held = Held(), lock = NSLock()
                nonisolated(unsafe) var sum = 0
                await withTaskCancellationHandler { await Task.yield() } onCancel: { lock.withLock { for w in held.words { sum += w.count } } }
                return lock.withLock { sum == 0 || sum == 24 }
            }
            one.cancel()
            return await one.value
        }
    }
    var right = 0
    for await one in g where one { right += 1 }
    print("right:", right)
}
// A handler that is there when the task was cancelled before is called at once, and one of a task that ends by itself never.
let never = Flag()
await Task.detached { await withTaskCancellationHandler { } onCancel: { never.set() } }.value
print("never heard:", !never.get())
