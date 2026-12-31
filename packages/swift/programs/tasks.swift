func fetch(_ n: Int) async -> Int { try? await Task.sleep(nanoseconds: UInt64(n) * 1_000_000); return n * 10 }
actor Counter { var n = 0; func add(_ k: Int) { n += k }; func value() -> Int { return n } }
let c = Counter()
await withTaskGroup(of: Int.self) { group in
    for i in 1...3 { group.addTask { await fetch(i) } }
    for await r in group { await c.add(r) }
}
print(await c.value())
let t = Task { () -> String in "done" }
print(await t.value)
