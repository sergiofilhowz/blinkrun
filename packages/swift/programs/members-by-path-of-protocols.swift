// `@dynamicMemberLookup` of a protocol, by paths and by names
struct Attribute { }
struct Key<T>: ExpressibleByStringLiteral { let name: String; init(name: String) { self.name = name }; init(stringLiteral s: String) { name = s } }
protocol Convertible {}
extension Int: Convertible {}
extension Array: Convertible where Element: Convertible {}
struct Attributes { var s: [String: Any] = [:] }
protocol NestedP { init(); static var ns: Self { get } }
extension NestedP { static var ns: Self { .init() } }
@dynamicMemberLookup protocol NS {
    associatedtype Nested: NestedP
    var attributes: Attributes { get set }
    subscript<T>(dynamicMember d: KeyPath<Nested, Key<T>>) -> T? where T: Convertible { get set }
    subscript<N>(dynamicMember d: KeyPath<Attribute, N>) -> N where N: NS { get }
}
extension NS {
    subscript<T>(dynamicMember d: KeyPath<Nested, Key<T>>) -> T? where T: Convertible {
        get { let k = Nested.ns[keyPath: d]; return attributes.s[k.name] as? T }
        set { let k = Nested.ns[keyPath: d]; attributes.s[k.name] = newValue }
    }
    subscript<N>(dynamicMember d: KeyPath<Attribute, N>) -> N where N: NS { Attribute()[keyPath: d] }
}
@dynamicMemberLookup struct HTTP: NS {
    var attributes: Attributes
    struct Nested: NestedP { init() {}; var code: Key<Int> { "http.code" }; var codes: Key<[Int]> { "http.codes" } }
}
var h = HTTP(attributes: Attributes())
h.code = 200
h.codes = [1, 2]
print(h.code ?? 0, h.codes ?? [], h.attributes.s.count)
func g<T: NS>(_ t: T) -> Int where T.Nested == HTTP.Nested { return t.code ?? 1 }
print(g(h))
@dynamicMemberLookup protocol Named { subscript(dynamicMember n: String) -> String { get } }
struct N: Named { subscript(dynamicMember n: String) -> String { return "<" + n + ">" } }
struct G<V: Named> { let v: V; var x: String { v.abc + v.def } }
let any: any Named = N()
print(N().one, any.two, G(v: N()).x)
struct Word<T> { let name: String }
protocol Inner { init() }
@dynamicMemberLookup protocol Short { associatedtype Nested: Inner
    subscript<T>(dynamicMember d: KeyPath<Nested, Word<T>>) -> T? { get } }
extension Short { subscript<T>(dynamicMember d: KeyPath<Nested, Word<T>>) -> T? { nil } }
struct H1: Short { struct Nested: Inner { init() {}; var code: Word<Int> { Word(name: "a") } } }
print(H1().code ?? 1)
@dynamicMemberLookup struct H2: Short { struct Nested: Inner { init() {}; var code: Word<Int> { Word(name: "a") } } }
print(H2().code ?? 1)
