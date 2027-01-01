// Which queue something runs on: an actor whose executor is a queue, queues that end in others, and many things at a time
import Foundation
final class OnQueue: SerialExecutor {
    let queue: DispatchQueue
    init(_ queue: DispatchQueue) { self.queue = queue }
    func enqueue(_ job: UnownedJob) { print("asked"); queue.async { job.runSynchronously(on: self.asUnownedSerialExecutor()) } }
    func asUnownedSerialExecutor() -> UnownedSerialExecutor { UnownedSerialExecutor(ordinary: self) }
    func checkIsolated() { dispatchPrecondition(condition: .onQueue(queue)) }
}
let key = DispatchSpecificKey<String>()
func place() -> String { "\(DispatchQueue.getSpecific(key: key) ?? "none") \(Thread.isMainThread ? "main" : "not main")" }
actor Keeper {
    let on: OnQueue
    var n = 0
    init(_ on: OnQueue) { self.on = on }
    nonisolated var unownedExecutor: UnownedSerialExecutor { on.asUnownedSerialExecutor() }
    func add() -> String { n += 1; return "\(n) \(place())" }
    func waits() async -> String { let a = add(); try? await Task.sleep(nanoseconds: 1_000_000); return a + ", " + add() }
    func asks(_ other: Keeper) async -> String { let a = add(), b = await other.add(); return a + ", other " + b + ", " + place() }
    func fails() throws { throw CancellationError() }
}
let queue = DispatchQueue(label: "q")
queue.setSpecific(key: key, value: "q")
let one = Keeper(OnQueue(queue)), same = Keeper(one.on), main = Keeper(OnQueue(.main))
print(await one.add(), "then", place())
print(await one.waits())
print(await one.asks(same))
print(await main.add().replacingOccurrences(of: "none", with: "no key"))
do { try await one.fails() } catch { print("threw", place()) }
queue.sync { print("already there:", one.assumeIsolated { $0.n }) }
let all = await withTaskGroup(of: String.self) { g in
    for _ in 0..<3 { g.addTask { await one.add() } }
    return await g.reduce(into: [String]()) { $0.append($1) }
}
print(all.sorted())

// A queue ends in a global one of its class, or in the one that it was given.
func ends(_ name: String, _ q: DispatchQueue, in other: DispatchQueue) { q.sync { dispatchPrecondition(condition: .onQueue(other)) }; print(name, "is there") }
func apart(_ name: String, _ q: DispatchQueue, from other: DispatchQueue) { q.sync { dispatchPrecondition(condition: .notOnQueue(other)) }; print(name, "isn't there") }
let more: UInt = 2
ends("serial", DispatchQueue(label: "s"), in: __dispatch_get_global_queue(0x15, more))
ends("serial of a class", DispatchQueue(label: "s", qos: .background), in: __dispatch_get_global_queue(0x09, more))
ends("several at a time", DispatchQueue(label: "c", attributes: .concurrent), in: .global())
ends("with a target", DispatchQueue(label: "t", target: .global(qos: .utility)), in: .global(qos: .utility))
ends("in another", DispatchQueue(label: "i", target: queue), in: queue)
apart("serial", DispatchQueue(label: "s"), from: .global())
apart("with a target", DispatchQueue(label: "t", target: .global(qos: .utility)), from: .global())
print(String(cString: __dispatch_queue_get_label(.global(qos: .userInitiated))), String(cString: __dispatch_queue_get_label(__dispatch_get_global_queue(0x19, more))))

// One of several that waits for another, which has its turn meanwhile
let first = DispatchSemaphore(value: 0), second = DispatchSemaphore(value: 0), lock = NSLock()
var said: [String] = []
func say(_ s: String) { lock.withLock { said.append(s) } }
DispatchQueue.concurrentPerform(iterations: 2) { i in
    if i == 0 { first.wait(); say("0 goes on"); second.signal() } else { say("1 begins"); first.signal(); second.wait(); say("1 ends") }
}
print(said)
var sum = 0
DispatchQueue.concurrentPerform(iterations: 1000) { i in lock.withLock { sum += i } }
print(sum)

// Who writes a file is alone with it.
let file = URL(fileURLWithPath: NSTemporaryDirectory() + "where-blocks-run"), begun = DispatchSemaphore(value: 0), done = DispatchSemaphore(value: 0)
said = []
DispatchQueue.global().async {
    NSFileCoordinator().coordinate(writingItemAt: file, options: .forMerging, error: nil) { _ in say("writes"); begun.signal(); Thread.sleep(forTimeInterval: 0.02); say("wrote") }
    done.signal()
}
begun.wait()
NSFileCoordinator().coordinate(readingItemAt: file, error: nil) { _ in say("reads") }
done.wait()
print(said)
