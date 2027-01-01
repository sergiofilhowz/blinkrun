// Types of parameters that only what a closure does with them says.
final class Gate: @unchecked Sendable {
    var waiter: CheckedContinuation<Void, Never>?, open = false
    func wait() async {
        await withCheckedContinuation { if open { $0.resume() } else { waiter = $0 } }
    }
    func pass() async {
        await withCheckedContinuation { c in
            waiter = c
            Task { self.go() }
        }
    }
    func number() async -> Int {
        await withCheckedContinuation { c in
            let twice = 2 * 21
            c.resume(returning: twice)
        }
    }
    func go() { open = true; let one = waiter; waiter = nil; one?.resume() }
}
let gate = Gate()
Task { gate.go() }
await gate.wait()
print("through")
gate.open = false
await gate.pass()
print("again", gate.open)
print(await gate.number())
await withCheckedContinuation { c in
    print("before")
    c.resume()
}
await withUnsafeContinuation { c in
    for i in 0..<2 { print(i) }
    Task { c.resume() }
}
let text = await withCheckedContinuation { c in
    let both = ["a", "b"]
    c.resume(returning: both.joined())
}
print(text)
let all = [1]
do {
    try await withCheckedThrowingContinuation { c in
        struct Bad: Error {}
        if all.isEmpty { c.resume() } else { c.resume(throwing: Bad()) }
    }
} catch { print("thrown", error) }
