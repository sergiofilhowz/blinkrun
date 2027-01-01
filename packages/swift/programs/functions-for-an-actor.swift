// A function whose type names a global actor is on it from its first line to its last, whoever calls it and whatever it waits for
@globalActor actor Pipe { static let shared = Pipe() }
@concurrent func away<T>(_ f: @Sendable () -> T) async -> T { f() }
func here(_ what: String) { Pipe.shared.preconditionIsolated(); print(what) }

@Pipe final class Queue {
    var running = 0
    nonisolated init() {}
    func run(_ work: @Pipe @Sendable () async throws -> Void) async { running += 1; try? await work(); here("ran \(running)") }
}
@Pipe final class Work {
    var sum = 0
    let queue = Queue()
    nonisolated init() {}
    func all(_ done: @escaping @Pipe (Int) -> Void) async {
        @Sendable func decode() -> (Int, Double?) { (3, nil) }
        await queue.run { [weak self] in
            here("first")
            let (n, _) = await away(decode)
            here("and back")
            self?.sum += n
            done(n)
        }
        await queue.run { let x = await away { 5 }; here("again"); self.sum += x; await self.more(); here("after more") }
    }
    func more() async { sum += await away { 1 }; here("more \(sum)") }
}
let work = Work()
await work.all { here("done \($0)") }

// Called from where nobody is on it
let later: @Pipe @Sendable () async -> Int = { here("later"); let n = await away { 7 }; here("later \(n)"); return n }
let now: @Pipe @Sendable (Int) -> Int = { here("now"); return $0 + 1 }
func elsewhere() async { let a = await later(), b = await now(a); print(a, b) }
await elsewhere()

// Two that are at it for a while are never in it at once
@Pipe var busy = false
func long(_ n: Int) -> Int { var x = n; for i in 0..<300_000 { x = (x &* 31 &+ i) % 1_000_003 }; return x & 1 }
await withTaskGroup(of: Int.self) { group in
    for n in 0..<40 {
        let work: @Pipe @Sendable () async -> Int = {
            let odd = await away { n & 1 }
            precondition(!busy); busy = true
            let x = long(n)
            busy = false
            return odd + x * 0
        }
        group.addTask { await work() }
    }
    var sum = 0
    for await one in group { sum += one }
    print(sum)
}
