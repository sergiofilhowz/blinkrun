// A typealias of a protocol that takes types of its own, seen through a type that isn't known yet
protocol Meta {}
protocol Opts {
    associatedtype Metadata: Meta
    associatedtype Content
    typealias Message<T> = (content: T, metadata: Metadata)
    typealias Both<A, B> = [(A, B, Content)]
    typealias Own = [Content]
    static func meta() -> Metadata
    static func content() -> Content
}
struct Plain: Opts { struct Metadata: Meta { var n = 1 }; static func meta() -> Metadata { Metadata() }; static func content() -> String { "text" } }
struct Box<T>: Opts { struct Metadata: Meta { var t = "\(T.self)" }; static func meta() -> Metadata { Metadata() }; static func content() -> Int { 7 } }
class Channel<P: Opts> {
    func whole() -> P.Message<[UInt8]> { ([1, 2], P.meta()) }
    func count() -> Int { whole().content.count }
    func as_<V: FixedWidthInteger>(_ t: V.Type) -> P.Message<V> { (V(whole().content[1]), whole().metadata) }
    func typed() -> P.Message<P.Content> { (P.content(), P.meta()) }
    func maybe() -> P.Message<[UInt8]>? { nil }
    func both() -> P.Both<Int, V2> { [(1, V2(), P.content())] }
    func own() -> P.Own { [P.content()] }
    struct V2 {}
    var all: AsyncStream<P.Message<P.Content>> { AsyncStream { k in k.yield(self.typed()); k.finish() } }
}
extension Channel where P == Plain { func plain() -> P.Message<Double> { (1.5, P.meta()) } }
extension Channel { func box<T>() -> P.Message<T?> where P == Box<T> { (nil, P.meta()) } }
let c = Channel<Plain>(), d = Channel<Box<Int>>()
let (bytes, m) = c.whole(); print(bytes, m, c.count(), c.as_(UInt16.self), c.typed(), c.plain().content, c.maybe() == nil)
print(d.typed(), d.box(), d.both().count, d.own(), type(of: d.as_(Int8.self)))
for await (s, meta) in c.all { print(s, meta.n) }
func outside<P: Opts>(_ p: P.Type, _ m: P.Message<Int>) -> Int { m.content + 1 }
let five: Plain.Message<Int> = (5, .init())
print(outside(Plain.self, (4, .init())), five.content)
