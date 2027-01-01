// Members of a protocol's extension for one type, named where only the protocol is known; wrapped static
// variables in an extension; where a default argument says that it is.
protocol Trait { var name: String { get } }
protocol Loud: Trait {}
struct Named: Trait, Loud { let name: String }
struct Plain: Trait { var name: String { "plain" } }
extension Trait where Self == Named {
    static func named(_ s: String) -> Self { Named(name: s) }
    static var usual: Self { Named(name: "usual") }
}
extension Trait where Self == Plain { static var plain: Self { Plain() } }
extension Loud where Self == Named { static var loud: Named { Named(name: "LOUD") } }

func one(_ t: any Trait) { print(t.name, type(of: t)) }
func many(_ all: any Trait...) { print(all.map(\.name)) }
func loud(_ t: any Loud) { print(t.name) }
one(.usual)
one(.named("a"))
one(.plain)
many(.usual, .named("b"), .plain)
loud(.loud)
loud(.usual)
let list: [any Trait] = [.plain, .named("c")]
print(list.map(\.name))
let maybe: (any Trait)? = .usual
print(maybe?.name ?? "nobody")
struct Holder { var traits: [any Trait]; init(_ all: any Trait...) { traits = all } }
print(Holder(.usual, .plain).traits.count)

@propertyWrapper struct Tag {
    let wrappedValue: String
    init(_ f: String = #function, line: Int = #line) { wrappedValue = "\(f) \(line)" }
}
enum Tags {}
extension Tags { @Tag static var slow: String }
extension Tags {
    @Tag static var quick: String
    enum Inner { @Tag static var deep: String }
}
print(Tags.slow, Tags.quick, Tags.Inner.deep)

func place(_ line: Int = #line, _ column: Int = #column, _ name: String = #function) -> String { "\(line):\(column) \(name)" }
func asks() { print(place()); print([1].map { _ in place() }) }
asks()
struct Asks { var at = place(); init() { print(place()) } }
print(Asks().at)
