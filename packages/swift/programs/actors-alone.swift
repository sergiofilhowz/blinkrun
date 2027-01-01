import Foundation
// An actor is entered by one at a time, in the order in which they come, and left where one waits.
actor Line {
    var log: [String] = [], n = 0
    func slow(_ name: String) { n += 1; log.append("\(name) in \(n)"); Thread.sleep(forTimeInterval: 0.005); log.append("\(name) out \(n)"); n -= 1 }
    func gives(_ name: String) async { log.append("\(name) before"); try? await Task.sleep(nanoseconds: 3_000_000); log.append("\(name) after") }
    func both() async { slow("a"); await gives("b"); slow("c") }
    var count: Int { log.count }
    nonisolated func free() -> Int { 7 }
}
@globalActor actor Store { static let shared = Store() }
@Store final class Shelf { var inside = 0, worst = 0
    func put() { inside += 1; worst = max(worst, inside); Thread.sleep(forTimeInterval: 0.002); inside -= 1 }
    func putLater() async { put(); await Task.yield(); put() } }
@Store func onStore(_ s: Shelf) -> Int { s.inside += 1; s.worst = max(s.worst, s.inside); Thread.sleep(forTimeInterval: 0.002); s.inside -= 1; return s.worst }
func given(_ l: isolated Line) -> Int { l.log.count }
func run() async {
    let line = Line()
    await withTaskGroup(of: Void.self) { g in for i in 0..<4 { g.addTask { await line.slow("t\(i)") } } }
    let log = await line.log
    print(log.count, log.enumerated().allSatisfy { $0.offset % 2 == 0 ? $0.element.hasSuffix("in 1") : $0.element.hasSuffix("out 1") })
    async let x: Void = line.both()
    async let y: Void = line.both()
    _ = await (x, y)
    print(await line.count, line.free(), await given(line))
    let s = await Shelf()
    await withTaskGroup(of: Void.self) { g in for _ in 0..<4 { g.addTask { await s.put() }; g.addTask { await s.putLater() }; g.addTask { _ = await onStore(s) }
        g.addTask { @Store in s.put() } } }
    print(await s.worst, await s.inside)
    // Inside of a Task that an actor makes, it is in the actor.
    print(await Maker().make())
}
actor Maker { var n = 0
    func make() async -> [Int] { let a = Task { n += 1; let was = n; Thread.sleep(forTimeInterval: 0.002); return was == n ? was : -1 }, b = Task { n += 1; return n }; return [await a.value, await b.value].sorted() } }
let done = DispatchSemaphore(value: 0)
Task.detached { await run(); done.signal() }
done.wait()
// What is set when it is first asked for, by several at once
enum Once { nonisolated(unsafe) static var times = 0; static let one: Int = { times += 1; Thread.sleep(forTimeInterval: 0.01); return 5 }()
    static let (p, q): (Int, Int) = { times += 10; Thread.sleep(forTimeInterval: 0.01); return (1, 2) }() }
let lock = NSLock(); nonisolated(unsafe) var sum = 0
for i in 0..<6 { Thread.detachNewThread { let v = i % 2 == 0 ? Once.one + Once.p : Once.q + Once.one; lock.lock(); sum += v; lock.unlock(); done.signal() } }
for _ in 0..<6 { done.wait() }
print(Once.times, sum)
