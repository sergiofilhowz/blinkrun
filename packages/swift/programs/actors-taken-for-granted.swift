// `$0` of `assumeIsolated` is the actor itself
actor K { var n = 0 }
let k = K()
func run(_ f: () -> Void) { f() }
func g() {
    run { print("a", k.assumeIsolated { $0.n }) }
    run { let x = k.assumeIsolated { $0.n }; print(x) }
    print(k.assumeIsolated { $0.n })
    let y = k.assumeIsolated { $0.n }
    print("a", y)
    print("a", k.assumeIsolated { a in a.n })
}
func two<A: Actor>(_ a: A, _ f: (Int, isolated A) -> Int) async -> Int { await f(1, a) }
print(await two(k) { $0 + $1.n })
await k.run { _ in g() }
extension Actor { func run(_ f: (isolated Self) -> Void) { f(self) } }
