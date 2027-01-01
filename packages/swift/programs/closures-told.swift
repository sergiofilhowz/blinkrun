// What a closure gives, said by where that goes; types of several things in one list; names of a class
// above that are only its own.
final class Later<V> {
    let value: V?, error: (any Error)?
    init(_ v: V) { value = v; error = nil }
    init(error e: any Error) { value = nil; error = e }
}
struct Bad: Error { var why = "" }
func failed<T>(_ e: any Error) -> Later<T> { Later<T>(error: e) }
func flat<T: Sendable>(_ f: @escaping () -> Later<T>) -> Later<T> { f() }
nonisolated(unsafe) var offer: Int?
func one() -> Later<Void> { flat { if offer != nil { return failed(Bad(why: "x")) }; return failed(Bad(why: "y")) } }
func two() -> Later<Int> { flat { guard let it = offer else { return failed(Bad(why: "none")) }; return Later(it) } }
print(one().error!, two().error!)
offer = 4
print(one().error!, two().value!)
let free = flat { guard let it = offer else { return Later(3) }; return Later(it) }
print(free.value!)

protocol Trait { static var name: String { get } }
struct Size: Trait { static var name: String { "size" } }
struct Tone: Trait { static var name: String { "tone" } }
final class View {
    func watch<T: AnyObject>(_ all: [any Trait.Type], handler: @escaping (T, Int) -> Void) { print("any", all.map { $0.name }) }
    func watch(_ all: [any Trait.Type], handler: @escaping (View, Int) -> Void) { print("view", all.map { $0.name }) }
}
final class Other {}
View().watch([Size.self, Tone.self]) { (o: Other, _: Int) in }
class Top {}
class Left: Top {}
class Right: Top {}
let kinds = [Left.self, Right.self]
print(type(of: kinds))

class Base<Box> { let box: Box; init(box: Box) { self.box = box } }
class Box { var n = 1 }
final class Child: Base<Box> { init() { let b = Box(); b.n = 4; super.init(box: b) } }
print(Child().box.n)

func with<R>(_ n: Int, _ f: (Int) -> R) -> R { f(n) }
@discardableResult func say(_ n: Int) -> Int { print("say", n); return n }
func quiet() { return with(2) { say($0) } }
quiet()

actor Gate { func open() {} }
func wait() async -> Int {
    await withCheckedContinuation { c in
        Task { say(1); c.resume(returning: 7) }
    }
}
print(await wait())

protocol Changes { associatedtype Body; func body(_ n: Int) -> Body }
struct Shown<Item, Body: CustomStringConvertible>: Changes {
    let item: Item, content: (Item) -> Body
    func body(_ n: Int) -> some Any { n > 1 ? AnyHashable(n) : AnyHashable("one") }
}
func all<C: Changes>(_ c: C) { let b: C.Body = c.body(2); print(b, C.Body.self != Int.self) }
all(Shown(item: 1) { $0 + 1 })
struct Kept<Body>: Changes { let it: Body; func body(_ n: Int) -> Body { it } }
all(Kept(it: "k"))
var bytes = (UInt8(1), UInt8(2))
print(withUnsafeBytes(of: &bytes) { $0[1] }, withUnsafeBytes(of: bytes) { $0.count })
