// Names of Apple's modules before what the standard library has here.
typealias P = _Concurrency.TaskPriority
let p: P = .medium
let t: _Concurrency.Task<Int, Never> = _Concurrency.Task { 3 }
print(p == Swift.TaskPriority.medium, await t.value)
