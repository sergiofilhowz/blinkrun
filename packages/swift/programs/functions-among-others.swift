// Lists of pairs with functions that differ, closures that never come back, functions of several
// parameters where one of any type is asked for, `+=` of an object, overloads by `T?` and by closure
class Tests {
    func a() {}
    func b() throws { print("b") }
    static func all() -> [(String, (Tests) -> () throws -> Void)] {
        let tests = [("a", a), ("b", b)]
        return tests
    }
}
try Tests.all()[1].1(Tests())()
func a() {}
func b() throws {}
let pairs = [(1, a), (2, b)]
print(type(of: pairs))
print(type(of: [b, a]), type(of: [a, b]), type(of: true ? a : b))

let never = { fatalError("a") }
print(type(of: never))
func check(_ x: Int) {
    let fail = { preconditionFailure("x \(x)") }
    if x > 2 { fail() }
    print("ok")
}
check(1)

func register<S, A>(_ type: S.Type, factory: @escaping (A) -> Any) { print(A.self) }
func register2<S, A1>(_ type: S.Type, factory: @escaping (String, A1) -> S) { register(type, factory: factory) }
func register3<S, A1, A2>(_ type: S.Type, factory: @escaping (String, A1, A2) -> S) { register(type, factory: factory) }
register2(Int.self, factory: { (_: String, a: Double) in 1 })
register3(Int.self, factory: { (_: String, a: Double, b: Int) in 1 })

struct Holder {
    class Count {
        var value = 0
        static func += (left: Count, right: Int) { left.value += right }
    }
    var count = Count()
    mutating func go() { self.count += 1; count += 2 }
}
var holder = Holder()
holder.go()
print(holder.count.value)
let count = Holder.Count()
count += 5
print(count.value)

func optional<T>(from x: T) -> Optional<T> { print("any"); return Optional.some(x) }
func optional<T>(from x: Optional<T>) -> Optional<T> { print("optional"); return x }
class Node { weak var before: AnyObject? }
let node = Node()
node.before = node
if let x = optional(from: node.before) { print(x === node) }
if let x = optional(from: node) { print(x === node) }

func value<T>(key: String, initial: @autoclosure () -> T) -> T { print("auto"); return initial() }
func value<T>(key: String, initial: () -> T) -> T { print("closure"); return initial() }
print(value(key: "a", initial: 5), value(key: "b", initial: { 6 }))

class Base {
    init(_ all: [Int], parent: Int?) { print(all) }
    convenience init(all: [Int]) { self.init(_: all, parent: nil) }
}
_ = Base(all: [1])
var types = [Any.Type]()
types.append(Int.self)
print(types, types.first! == Int.self)
