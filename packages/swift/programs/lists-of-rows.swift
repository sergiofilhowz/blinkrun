// `[all(), Row<Int>("b")]` as a list of something wider: what the first is only the other can say
import Foundation
import QuartzCore
protocol Shown { var text: String { get } }
struct Row<T>: Shown {
    var text: String
    init(_ text: String) { self.text = "\(text) of \(T.self)" }
}
func all<T>(_ n: Int = 0) -> Row<T> { Row("all \(n)") }
func join(_ rows: [any Shown]) -> String { rows.map(\.text).joined(separator: ", ") }
func over<T>(_ n: Int, _ t: T.Type) -> String { join([all(n), Row<T>("over")]) }
print(over(3, String.self), join([Row<Int>("a"), all(), all(2)]))
let any: [Any] = [Row<Bool>("x"), all()]
print(any.count, any.allSatisfy { $0 is Row<Bool> })

// What isn't for an async function still works in others.
final class Held {
    var n = 0
    func add() -> Int { objc_sync_enter(self); defer { objc_sync_exit(self) }; objc_sync_enter(self); n += 1; objc_sync_exit(self); return n }
}
let held = Held()
DispatchQueue.concurrentPerform(iterations: 200) { _ in _ = held.add() }
print(held.n, objc_sync_exit(held) == 0)
CATransaction.lock(); CATransaction.lock(); CATransaction.unlock(); CATransaction.unlock()
let lock = NSRecursiveLock()
print(lock.try(), lock.try()); lock.unlock(); lock.unlock()
