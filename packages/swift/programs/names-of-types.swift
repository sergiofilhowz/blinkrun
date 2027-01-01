// Extensions of a name for a generic type, a name for the type it is in, a member called `self`
protocol Sched { associatedtype Time; associatedtype Options }
struct Any1<T, O>: Sched { typealias Time = T; typealias Options = O; let name: String }
typealias AnyOf<S> = Any1<S.Time, S.Options> where S: Sched
struct Queue: Sched { struct Time {}; struct Options {} }
extension Sched { func erased() -> Any1<Time, Options> { Any1(name: "\(Self.self)") } }
extension AnyOf<Queue> { static var main: Self { Queue().erased() }; static func other(_ n: Int) -> Self { Any1(name: "\(n)") } }
let a: AnyOf<Queue> = .main
print(a.name, AnyOf<Queue>.other(3).name)
enum Pubs {}
extension Pubs { final class Timer<S: Sched> { let s: S; init(_ s: S) { self.s = s }
  private typealias Parent = Pubs.Timer
  private final class Inner<D> { private var parent: Parent<S>?; let d: D; init(_ p: Parent<S>, _ d: D) { parent = p; self.d = d }; var text: String { "\(parent?.s as Any) \(d)" } }
  func go() -> String { Inner(self, 1).text } } }
print(Pubs.Timer(Queue()).go())
struct Path<R, V> { let n: Int; static func make() -> Path { Path(n: 1) } }
extension Path where R == V { static var `self`: Path { Path(n: 7) }; init(_ t: R.Type) { self = .self } }
prefix operator /
prefix func / <R>(t: R.Type) -> Path<R, R> { .self }
print((/Int.self).n, Path<Int, Int>(Int.self).n)
class Up { let n: Int; init(n: Int = 3) { self.n = n } }
final class Down: Up { let s: String; init(s: String) { self.s = s } }
print(Down(s: "a").n)
