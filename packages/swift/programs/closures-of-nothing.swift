// Closures and functions that take or give nothing, where something may be taken or given.
struct Wrong: Error {}
final class Promise<T> {
    let value: T
    init(_ value: T) { self.value = value }
    @discardableResult func done(on queue: Int? = 1, _ body: (T) -> Void) -> Promise<Void> { body(value); return Promise<Void>(()) }
    func map<U>(on queue: Int? = 1, _ body: (T) -> U) -> Promise<U> { Promise<U>(body(value)) }
}
protocol Chained { associatedtype T; var value: T { get } }
extension Promise: Chained {}
extension Chained {
    func map<U>(on queue: Int? = 1, _ body: (T) throws -> U) -> U? { print("may throw"); return try? body(value) }
}
func after(seconds: Double) -> Promise<Void> { Promise(()) }
func after(_ n: Int) -> Promise<Void> { Promise(()) }
final class Hope { func fulfill() { print("fulfilled") } }
func finish() { print("finished") }

struct Later<T> { var n: Int }
func expect<T>(_ body: () async throws -> T?) -> Later<T> { Later(n: 1) }
func expect<T>(_ body: () -> (() async throws -> T)) -> Later<T> { Later(n: 2) }

func ask(_ body: () -> Int) { print("plain") }
func ask(_ body: () throws -> Int) { print("throws") }

enum Kind { case a, b }
func tell(_ kind: Kind) { switch kind { case .a: print("a") case .b: print("b"); default: break } }

func nothing() {
    let hope = Hope()
    after(seconds: 1).done(hope.fulfill).done(finish)
    after(1).done(on: 2, finish)
    Promise(3).done { print($0) }
    print(after(1).map(on: nil) { throw Wrong() } as Int? as Any)
    let a: Later<Void> = expect {}, b: Later<Void> = expect { return }, c: Later<Void> = expect { () -> Void in }
    print(a.n, b.n, c.n)
    ask { throw Wrong() }
    ask { 1 }
    tell(.a)
    tell(.b)
}
nothing()
