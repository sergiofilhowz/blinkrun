// Swift 6
// A closure that takes the actor around it does so also in one that only names its own.
private actor Proxy {
    let base: (any Actor)?
    init(base: (any Actor)?) { self.base = base }
    nonisolated var unownedExecutor: UnownedSerialExecutor { (base ?? MainActor.shared).unownedExecutor }
    func perform(_ f: @Sendable () -> Void) { f() }
}
@globalActor private actor Own: GlobalActor { static let shared = Own() }
private func observe(@_inheritActorContext _ apply: @escaping @isolated(any) @Sendable () -> Void) {
    print(apply.isolation === Own.shared, apply.isolation === MainActor.shared, apply.isolation == nil)
    let proxy = Proxy(base: apply.isolation)
    let go: @Sendable () -> Void = { _ = Result(catching: apply).get() }
    go()
    Task { await proxy.perform { go() } }
}
func actorsOfClosuresInClosures() async throws {
    try await Task { @Own in
        observe { Own.assertIsolated(); print("own") }
        try await Task.sleep(nanoseconds: 50_000_000)
        Own.assertIsolated()
    }.value
    try await Task { @MainActor in
        observe { MainActor.assertIsolated(); print("main") }
        try await Task.sleep(nanoseconds: 50_000_000)
    }.value
    try await Task {
        observe { print("nobody's") }
        try await Task.sleep(nanoseconds: 50_000_000)
    }.value
}
try await actorsOfClosuresInClosures()
