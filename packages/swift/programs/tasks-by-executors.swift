// Tasks run where the executor that they prefer runs them.
import Foundation
nonisolated(unsafe) var running = "nobody"
final class ByHand: TaskExecutor, @unchecked Sendable {
    let name: String
    private var jobs: [UnownedJob] = []
    private let lock = NSLock()
    init(_ name: String) { self.name = name }
    func enqueue(_ job: consuming ExecutorJob) { let one = UnownedJob(job); lock.withLock { jobs.append(one) } }
    func step() -> Bool {
        guard let one = lock.withLock({ jobs.isEmpty ? nil : jobs.removeFirst() }) else { return false }
        let had = running
        running = name
        one.runSynchronously(on: asUnownedTaskExecutor())
        running = had
        return true
    }
    func all() -> Int { var n = 0; while step() { n += 1 }; return n }
}
final class Heard: @unchecked Sendable {
    private let lock = NSLock()
    private var all: [String] = []
    func say(_ s: String) { lock.withLock { all.append(s) } }
    func read() -> [String] { lock.withLock { defer { all = [] }; return all } }
}
func tasksByExecutors() {
    let a = ByHand("a"), b = ByHand("b"), heard = Heard()
    _ = Task.detached(executorPreference: a) {
        heard.say("one \(running)")
        await Task.yield()
        heard.say("two \(running)")
        await withTaskExecutorPreference(b) { heard.say("on b \(running)") }
        heard.say("back \(running)")
    }
    print("before", heard.read())
    print(a.step(), heard.read())
    print(a.step(), heard.read())
    print(a.step(), b.all(), heard.read())
    print(a.all(), b.all(), heard.read())
    _ = Task.detached(executorPreference: a) {
        await withTaskGroup(of: Int.self) { group in
            group.addTask(executorPreference: b) { heard.say("child of b \(running)"); return 1 }
            group.addTask { heard.say("child as its parent \(running)"); return 2 }
            var sum = 0
            for await n in group { sum += n }
            heard.say("sum \(sum) \(running)")
        }
        async let c = { heard.say("async let \(running)"); return 3 }()
        heard.say("c \(await c)")
        heard.say("end")
    }
    for _ in 0..<200 { _ = a.all(); _ = b.all(); usleep(1000) }
    print(heard.read())
    let later = Heard()
    nonisolated(unsafe) var wait: CheckedContinuation<Int, Never>?
    _ = Task.detached(executorPreference: a) { let n = await withCheckedContinuation { wait = $0 }; later.say("resumed \(n) \(running)") }
    print(a.all(), wait != nil, later.read())
    wait?.resume(returning: 5)
    print(later.read(), a.all(), later.read())
}
tasksByExecutors()
