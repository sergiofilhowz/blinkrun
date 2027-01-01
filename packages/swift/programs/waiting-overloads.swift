func f(_ b: () throws -> Void) { print("f sync") }
func f(_ b: () async throws -> Void) async { print("f async") }
func g(_ b: () throws -> Void) { print("g sync") }
func g(isolation: isolated (any Actor)? = #isolation, _ b: () async throws -> Void) async { print("g async") }
func h() { print("h sync") }
func h() async { print("h async") }
func i(_ n: Int = 1) { print("i sync") }
func i(_ n: Int = 1, _ m: Int = 2) async { print("i async") }
func j(_ b: () throws -> Void) rethrows { print("j sync") }
func j(_ b: () async throws -> Void) async rethrows { print("j async") }
func k(_ n: Int) { print("k sync") }
func k(_ n: Int, m: Int = 1) async { print("k async") }
func whole() async {
    await f { }
    await f { await Task.yield() }
    await g { }
    await g { await Task.yield() }
    await h()
    await i()
    await j { }
    await k(1)
}
await whole()
