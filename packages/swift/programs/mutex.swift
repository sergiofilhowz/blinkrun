import Dispatch
import Foundation
import Synchronization

struct Refused: Error, Equatable { var code: Int }
final class Store: Sendable {
    let names = Mutex<[String: Int]>([:])
    private let total = Mutex(0)
    func add(_ name: String, _ n: Int) -> Int {
        names.withLock { $0[name, default: 0] += n }
        return total.withLock { $0 += n; return $0 }
    }
    func checked(_ n: Int) throws(Refused) -> Int {
        try total.withLock { (t) throws(Refused) -> Int in
            if n < 0 { throw Refused(code: n) }
            t += n
            return t
        }
    }
}
let store = Store()
print(store.add("a", 1), store.add("b", 2), store.add("a", 3), store.names.withLock { $0.sorted { $0.key < $1.key }.map { "\($0.key)\($0.value)" } })
do { print(try store.checked(4)); print(try store.checked(-4)) } catch { print("refused", error.code) }
print(try! store.checked(0))

// Nobody else gets in while one has it, and it is taken by one stack for another.
func turns() {
    let gate = Mutex([Int]()), ready = DispatchSemaphore(value: 0), go = DispatchSemaphore(value: 0)
    DispatchQueue.global().async {
        gate.withLock { list in
            list.append(1)
            ready.signal()
            go.wait()
            list.append(2)
        }
    }
    ready.wait()
    print(gate.withLockIfAvailable { $0.count } as Any)
    DispatchQueue.global().async { usleep(20_000); go.signal() }
    print(gate.withLock { $0.append(3); return $0 }, gate.withLockIfAvailable { $0.count } as Any)
    print(gate.withLockIfAvailable { _ -> Int? in nil } as Any)
}
turns()

// Tasks and threads at once
let count = Mutex(0)
await withTaskGroup(of: Void.self) { group in
    for _ in 0..<20 { group.addTask { for _ in 0..<500 { count.withLock { $0 += 1 } } } }
}
DispatchQueue.concurrentPerform(iterations: 20) { _ in for _ in 0..<500 { count.withLock { let v = $0; if v % 97 == 0 { usleep(10) }; $0 = v + 1 } } }
print(count.withLock { $0 })

// What it holds goes with it.
final class Thing { deinit { print("gone") } }
do {
    let held = Mutex<Thing?>(Thing())
    held.withLock { $0 = Thing() }
    print("replaced")
    _ = held.withLock { $0 == nil }
}
print("end of the scope")
struct Ticket: ~Copyable { let n: Int; deinit { print("ticket", n) } }
// In a function: on Apple's nothing ends in a `do` of a main file that waits somewhere.
func tickets() {
    let ticket = Mutex<Int?>(4)
    let taken = ticket.withLock { value -> Ticket? in defer { value = nil }; return value.map { Ticket(n: $0) } }
    if let one = taken { print(one.n, ticket.withLock { $0 } as Any) }
}
tickets()
