// The thread that an actor's own executor runs it on, whoever waits for it
import Foundation
final class Loop: SerialExecutor, @unchecked Sendable {
    var jobs: [UnownedJob] = []; let lock = NSCondition(); var t: Thread!
    init(_ n: String) { t = Thread { [unowned self] in while true { lock.lock(); while jobs.isEmpty { lock.wait() }; let j = jobs.removeFirst(); lock.unlock(); j.runSynchronously(on: self.asUnownedSerialExecutor()) } }; t.name = n; t.start() }
    func enqueue(_ job: UnownedJob) { lock.lock(); jobs.append(job); lock.signal(); lock.unlock() }
    func asUnownedSerialExecutor() -> UnownedSerialExecutor { UnownedSerialExecutor(ordinary: self) }
    var here: Bool { Thread.current === t }
}
actor A {
    nonisolated let loop: Loop
    nonisolated var unownedExecutor: UnownedSerialExecutor { loop.asUnownedSerialExecutor() }
    init(_ l: Loop) { loop = l }
    func check(_ l: Loop) -> Bool { l.here }
    func after(_ l: Loop) async -> Bool { await Task.yield(); return l.here }
    nonisolated func assume() -> Int { assumeIsolated { _ in 5 } }
}
let a = Loop("a"), b = Loop("b")
let x = A(a)
print(await x.check(a), await x.check(b), await x.after(a), a.here)
actor Same { nonisolated let unownedExecutor: UnownedSerialExecutor; init(_ l: Loop) { unownedExecutor = l.asUnownedSerialExecutor() }
  func go(_ l: Loop) -> (Bool, Bool, String?) { (l.here, pthread_equal(pthread_self(), pthread_self()) != 0, Thread.current.name) } }
print(await Same(b).go(b), await Same(a).go(b))
