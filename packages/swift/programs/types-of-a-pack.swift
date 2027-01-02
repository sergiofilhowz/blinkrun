protocol Zeroed { static var zero: Self { get }; static func make(_ n: Int) -> Self; init(seed: Int) }
extension Int: Zeroed { static func make(_ n: Int) -> Int { n * 2 }; init(seed: Int) { self = seed } }
extension String: Zeroed { static var zero: String { "zero" }; static func make(_ n: Int) -> String { "made \(n)" }; init(seed: Int) { self = "seed \(seed)" } }
struct Many<each V: Zeroed> {
    var value: (repeat each V)
    init(_ v: repeat each V) { value = (repeat each v) }
    static var zero: Self { Self(repeat (each V).zero) }
    static func made(_ n: Int) -> Self { Self(repeat (each V).make(n)) }
    static func seeded(_ n: Int) -> Self { Self(repeat (each V)(seed: n)) }
    static func inits(_ n: Int) -> Self { Self(repeat (each V).init(seed: n)) }
    static func names() -> [String] { var out: [String] = []; repeat out.append("\((each V).self)"); return out }
}
func all<each V: Zeroed>(_ t: repeat (each V).Type) -> (repeat each V) { (repeat (each t).zero) }
print(Many<Int, String>.zero.value, Many<String>.made(3).value, Many<Int, String>.seeded(4).value, Many<Int, Int>.inits(5).value, Many<Int, String>.names())
print(all(Int.self, String.self))
func a<each V>(_ v: repeat each V) { repeat print((each V).self) }
func b<each V>(_ v: repeat each V) { var out: [Any.Type] = []; repeat out.append((each V).self); print(out) }
func c<each V>(_ v: repeat each V) { for t in repeat (each V).self { print(t) } }
func d<each V>(_ v: repeat each V) { repeat print("\((each V).self)") }
func e<each V>(_ v: repeat each V) -> (repeat (each V).Type) { (repeat (each V).self) }
a(1, "x"); b(1, "x"); print(e(1, "x")); d(1, "x"); c(1, "x")
