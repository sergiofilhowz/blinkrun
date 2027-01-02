// Global actors and `nonisolated` on a line of its own, `@abi`, wrappers whose name begins with an underscore, and `async` as a name
@globalActor actor TA { static let shared = TA() }
@TA func q() { TA.assertIsolated(); print("there") }
protocol P: AnyObject { var name: String { get } }
nonisolated
final class F: P { init() {}
  var name: String { "F" } }
nonisolated
final class G: P {
  init() {}
  var name: String { "G" } }
public
final class H {}
struct K {
  @abi(
     func f<E: Decodable>(of e: E.Type, n: Int)
       -> Array<E>
  )
  func f<E: Decodable>(of e: E.Type, n: Int = 1) -> Array<E> { [] }
}
print(F().name, G().name, K().f(of: Int.self))
await q()
func g<T: GlobalActor>(_: T.Type) { print(T.self) }
@globalActor struct TB { actor Inner {}; static let shared = Inner() }
g(TA.self); g(TB.self)
@propertyWrapper struct _At<Value> { var wrappedValue: Value }
@propertyWrapper struct Xt<Value> { var wrappedValue: Value }
enum O { @propertyWrapper struct Ct<Value> { var wrappedValue: Value }; @propertyWrapper struct _Bt<Value> { var wrappedValue: Value } }
struct S { @_At var a = 1; @Xt var b = 2; @O._Bt var c = 3; @O.Ct var d = 4 }
extension S { func told() { print(_a, _b, _c, _d) } }
S().told()
func twice(_ f: (Int) -> Int) -> Int { f(f(1)) }
print(twice { async in async + 2 }, [3, 4].map { async in [async] })
let run: () async throws -> Int = { () async throws in 4 }
let two: (Int, Int) async -> Int = { a, b async in a + b }
print(try await run(), await two(1, 2))
