// What a struct is given by the `init` that nobody wrote: values with builders, wrappers made of nothing, and labels left out.
@resultBuilder enum WordsBuilder { static func buildBlock(_ all: String...) -> String { all.joined(separator: " ") } }
struct Box { var size = 1; @WordsBuilder let inside: String; var show: String { "\(size): \(inside)" } }
print(Box { "a"; "b" }.show, Box(size: 2) { "c" }.show)
@propertyWrapper struct Empty { private var v = false; init() {}; var wrappedValue: Bool { get { v } set { v = newValue } } }
struct Form { var name: String; @Empty var on: Bool }
print(Form(name: "n").name, Form(name: "m").on)

func two(_ a: () -> String, _ b: () -> String) { print(a(), b()) }
two { "first" } _: { "second" }

enum Line { case line(width: Double = 1, dashed: Bool = false), none }
if case .line(let w, let d) = Line.line() { print(w, d) }
if case .line(let w, let d) = Line.line(dashed: true) { print(w, d) }

// What a function inside declares is its own, also for one that is inside of that one.
func outer(_ n: Int) -> () -> Int {
    func middle(_ m: Int) -> Int { let most = m * 2; func inner() -> Int { most + n }; return inner() }
    return { middle(3) }
}
print(outer(1)())
protocol Made { associatedtype Body; func make() -> Body }
func given<V>(_ f: () -> V) -> V { f() }
struct Shows<V> { let v: V; init(_ f: () -> V) { v = f() } }
extension Shows { static func some(_ f: () -> some CustomStringConvertible) -> String { f().description } }
print(Shows<Int>.some { 5 }, given { Shows { "s" } }.v)
