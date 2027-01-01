struct Oops: Error { let value: Int }
func outer<R, E>(_ n: Int, _ body: (Int) throws(E) -> R) throws(E) -> R {
    return try inner(n, body)
}
func inner<R, E: Error>(_ n: Int, _ body: (Int) throws(E) -> R) throws(E) -> R { try body(n) }
struct Box<Failure> where Failure: Error { var f: () throws(Failure) -> Int }
func show<E>(_ e: E, _ body: () throws(E) -> Void) -> String { return describe(e) }
func describe(_ e: any Error) -> String { "\(type(of: e))" }
func twice<E>(_ body: () throws(E) -> Void) throws(E) { try body(); try body() }
print(outer(2) { $0 * 2 })
do { _ = try outer(3) { n throws(Oops) -> Int in throw Oops(value: n) } } catch { print(error.value) }
print(show(Oops(value: 1)) { () throws(Oops) in })
var count = 0
do { try twice { () throws(Oops) in count += 1; if count == 2 { throw Oops(value: 7) } } } catch { print(error.value, count) }
