protocol Storage { associatedtype Value }
protocol Kept { associatedtype Rep: Storage }
protocol Wrappable: Kept { associatedtype OptRep: Storage where OptRep.Value == Rep.Value? }
struct RefStorage<V: AnyObject>: Storage { typealias Value = V }
struct OptRefStorage<V: AnyObject>: Storage { typealias Value = V? }
protocol Ref: AnyObject, Wrappable where Rep == RefStorage<_Base>, OptRep == OptRefStorage<_Base> { associatedtype _Base: AnyObject = Self }
extension Optional: Kept where Wrapped: Wrappable, Wrapped.Rep.Value == Wrapped { typealias Rep = Wrapped.OptRep }
final class Node: Ref { let next: Atomic<Node?>; init(_ n: Atomic<Node?>) { next = n } }
class Base: Ref {}
class Derived: Base {}
struct Atomic<V: Kept> where V.Rep.Value == V { var kept: [V] = []; func rep() -> Any.Type { V.Rep.self } }
print(Atomic<Node>().rep(), Atomic<Node?>().rep(), Atomic<Base?>().rep(), Derived.Rep.self)
enum Queue<E> { final class Node: Ref { var v: E; init(_ v: E) { self.v = v } } }
print(Atomic<Queue<Int>.Node?>().rep())
