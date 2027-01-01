// Types inside of types, and the many ways to name them.
import Combine
import Dispatch

// The type of something nested with its arguments, as an expression
func lists() {
    enum Wrong: Error { case one }
    var ends = [Subscribers.Completion<Wrong>]()
    ends.append(.failure(.one))
    ends.append(.finished)
    print(ends.count)
    var none = EmptyCollection<Int>.Iterator()
    print(none.next() as Any)
}

// `Parent` stands for the type it is in, its argument still to be said.
enum Space {}
extension Space {
    struct Clock<Value> {
        let value: Value
        fileprivate typealias Parent = Space.Clock
        final class Inside<Other, Value> {
            private var parent: Parent<Value>?
            init(_ parent: Space.Clock<Value>) { self.parent = parent }
            func say() { print(parent?.value as Any, Other.self) }
        }
    }
}
struct Outer<Value> {
    typealias Parent = Middle
    struct Middle { var n = 1 }
    struct Side<Below> {
        typealias Parent = Outer<Value>.Middle
        var parent: Parent?
        func say() { print(parent?.n as Any, type(of: parent)) }
    }
}

// An extension of what a generic name stands for
protocol Keyed { associatedtype Key; associatedtype Held }
struct ByText: Keyed { typealias Key = String; typealias Held = Int }
struct Both<A, B> { var n: Int }
typealias Of<K> = Both<K.Key, K.Held> where K: Keyed
typealias Twice<T> = Both<T, T>
extension Of<ByText> { static var main: Self { Both<String, Int>(n: 3) } }
extension Twice<Int> { var double: Int { n * 2 } }
extension Publishers {
    final class Ticks<S: Scheduler> {
        let every: Int
        init(_ every: Int) { self.every = every }
        final class Inside {
            weak var parent: Ticks?
            init(_ parent: Ticks) { self.parent = parent }
            func say() { print(parent?.every as Any) }
        }
    }
}

// The name that a protocol gives to an argument of a class above
protocol Container { associatedtype Element }
class Base<Element>: Container { var all: [Element] = [] }
final class Lists<T>: Base<[T]> {
    func add(_ one: Element) -> Element { all.append(one); return one + one }
    var kept: [Element] { all }
}

func names() {
    lists()
    Space.Clock<Int>.Inside<Int, String>(Space.Clock<String>(value: "a")).say()
    Outer<Int>.Side<String>(parent: .init()).say()
    print(Of<ByText>.main.n, Both<String, Int>.main.n, Both<Int, Int>(n: 4).double)
    let ticks = Publishers.Ticks<DispatchQueue>(5)
    Publishers.Ticks<DispatchQueue>.Inside(ticks).say()
    let lists = Lists<Int>()
    print(lists.add([1]), lists.kept)
}
names()
