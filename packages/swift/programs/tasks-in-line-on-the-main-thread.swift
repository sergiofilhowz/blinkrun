// A program that has the pool's work done by the main thread, as tests do for their tasks to run one after the other
import Foundation

typealias Original = @convention(thin) (UnownedJob) -> Void
typealias Hook = @convention(thin) (UnownedJob, Original) -> Void
let place = dlsym(dlopen(nil, 0), "swift_task_enqueueGlobal_hook").assumingMemoryBound(to: Hook?.self)

final class Kept: @unchecked Sendable { var all: [Int] = [] }
actor Counter {
    var all: [Int] = []
    func add(_ x: Int) { all.append(x); dispatchPrecondition(condition: .onQueue(.main)) }
}
nonisolated func onMain() -> Bool { Thread.isMainThread }

@MainActor func run(_ count: Int, _ work: @escaping @Sendable (Int) async -> Void) async {
    await withTaskGroup(of: Void.self) { group in
        for x in 1...count { group.addTask { await work(x) } }
    }
}

place.pointee = { job, _ in MainActor.shared.enqueue(job) }
let kept = Kept()
await run(20) { x in kept.all.append(x) }
print(kept.all)
kept.all = []
await run(10) { x in
    if x % 2 == 0 { await Task.yield() }
    kept.all.append(x)
}
print(kept.all)
let counter = Counter()
await run(10) { x in await counter.add(x) }
print(await counter.all)
print(await Task.detached { onMain() }.value, await Task { onMain() }.value)
kept.all = []
for x in 1...5 { Task.detached { kept.all.append(x); await MainActor.run { kept.all.append(x * 10) }; kept.all.append(x * 100) } }
while kept.all.count < 15 { await Task.yield() }
print(kept.all)
place.pointee = nil
print(await Task.detached { onMain() }.value)
