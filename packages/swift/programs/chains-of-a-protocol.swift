// `.ink.faded(0.5)` where any `Style` is wanted: only what the chain ends with goes there, so its first member
// may be of another type. Where the type is known, both are of it.
protocol Style { var said: String { get } }
struct Ink: Style { var name: String; var said: String { "ink \(name)" }; static let green = Ink(name: "green") }
struct Faded<S: Style>: Style { let own: S, by: Double; var said: String { "\(own.said) faded \(by)" } }
struct Wash: Style { let of: Ink; var said: String { "wash of \(of.said)" } }

extension Style where Self == Ink {
    static var blue: Ink { Ink(name: "blue") }
    static func mixed(_ a: String, _ b: String) -> Ink { Ink(name: a + b) }
}
extension Style {
    func faded(_ by: Double) -> some Style { Faded(own: self, by: by) }
    func twice() -> Faded<Faded<Self>> { Faded(own: Faded(own: self, by: 0.5), by: 0.5) }
}
extension Ink { var wash: Wash { Wash(of: self) }; var dark: Ink { Ink(name: "dark " + name) } }

func paint<S: Style>(_ s: S) -> String { "\(S.self): \(s.said)" }
func cover<S: Style>(_ s: S, with other: some Style, times: Int = 1) -> String { "\(s.said) with \(other.said) ×\(times)" }
func hidden(_ s: some Style) -> String { s.said }

print(paint(.blue))
print(paint(.blue.wash))
print(paint(.blue.dark.dark))
print(paint(.mixed("red", "green").wash))
print(paint(.blue.twice()))
print(hidden(.blue.faded(0.25)))
print(hidden(.blue.faded(0.25).faded(0.5)))
print(cover(.blue.wash, with: .mixed("a", "b").faded(1), times: 2))
print(hidden(Bool(true) ? .blue : .mixed("c", "d")))

func known(_ i: Ink) -> String { i.name }
print(known(.green.dark), known(.blue))
