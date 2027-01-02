// Swift 6
// Who puts a function where the pool's work is handed out is given every piece of it, and runs it when it likes.
import Foundation
@_silgen_name("swift_job_run") func run(_ job: UnownedJob, _ on: UnownedSerialExecutor)
typealias Original = @convention(thin) (UnownedJob) -> Void
typealias Hook = @convention(thin) (UnownedJob, Original) -> Void
final class Runs: SerialExecutor {
    func enqueue(_ job: UnownedJob) { job.runSynchronously(on: asUnownedSerialExecutor()) }
}
let runs = Runs()
nonisolated(unsafe) var waiting: [UnownedJob] = []
nonisolated(unsafe) let place = dlsym(dlopen(nil, 0), "swift_task_enqueueGlobal_hook").assumingMemoryBound(to: Hook?.self)
func drain(_ what: String) {
    print(what)
    while !waiting.isEmpty { run(waiting.removeFirst(), runs.asUnownedSerialExecutor()) }
}
// An actor that is wherever another one is
actor Guest {
    let host: any Actor
    init(_ host: any Actor) { self.host = host }
    nonisolated var unownedExecutor: UnownedSerialExecutor { host.unownedExecutor }
    func here() { host.assertIsolated(); print("where the host is") }
}
@globalActor actor Own { static let shared = Own() }
func told(_ over: @escaping @Sendable () -> Void) {
    print(MemoryLayout<UnownedJob>.size)
    place.pointee = { job, original in waiting.append(job) }
    nonisolated(unsafe) var go: CheckedContinuation<Int, Never>?
    let task = Task {
        print("begins")
        print("has", await withCheckedContinuation { go = $0 })
        await Task.yield()
        print("after the yield")
        async let a = 4, b = 5
        return await a + b
    }
    print("made")
    drain("first")
    print("waits")
    go!.resume(returning: 5)
    print("resumed")
    drain("second")
    place.pointee = nil
    let ended = DispatchSemaphore(value: 0)
    Task {
        print(await task.value)
        await Guest(MainActor.shared).here()
        await Guest(Own.shared).here()
        ended.signal()
    }
    ended.wait()
    print("over")
    over()
}
func workGivenAway() async {
    await withCheckedContinuation { c in
        let thread = Thread { told { c.resume() } }
        thread.start()
    }
}
await workGivenAway()
