protocol Animal { var name: String { get }; func speak() -> String; static var kind: String { get } }
extension Animal { func speak() -> String { "..." }; func intro() -> String { "\(name): \(speak()) [\(Self.kind)]" } }
struct Dog: Animal { let name: String; func speak() -> String { "woof" }; static let kind = "dog" }
let d: any Animal = Dog(name: "Rex")
print(d.name)
print(Dog(name: "a").intro())
print(d.intro())
let t = type(of: d)
print(t)
print(t.kind)
func loudest(_ a: some Animal) -> some Animal { a }
print(loudest(Dog(name: "Max")).speak())
extension Animal { static func make(_ n: Int) -> String { "\(kind)\(n)" }; var tag: String { "<\(Self.kind)>" }; mutating func bump() { } }
struct Fish: Animal { var name: String; static var kind: String { "fish" } }
func describe<A: Animal>(_ a: A, twice: Bool) -> String { "\(A.kind) \(A.self) \(a.tag) \(twice)" }
func both<A: Animal, B: Animal>(_ a: A, _ b: B) -> String { "\(A.self)+\(B.self) \(type(of: a) == type(of: b))" }
func same<A: Animal>(_ a: A) -> A { a }
func change<A: Animal>(_ a: inout A, to: A) { a = to }
func byType<A: Animal>(_ t: A.Type) -> String { t.kind }
struct Cage { let inside: String; init<A: Animal>(_ a: A) { inside = A.kind } }
for a in [Dog(name: "x"), Fish(name: "y")] as [any Animal] {
    print(a.tag, type(of: a).make(3), describe(a, twice: true), both(a, d), same(a).name, Cage(a).inside)
}
var e: any Animal = Fish(name: "q"); e.bump(); print(e.name)
func outer(_ x: any Animal) -> String { let k = 5; func inner<S: Animal>(_ s: S) -> String { "\(S.kind)\(k)" }; return inner(x) }
print(outer(e))
