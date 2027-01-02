// A function that gives `some P`, asked of an `any P`: what it gives is another type for each that
// may be in there, so it comes as an `any P` too.

protocol Style {
    func collect(_ texts: inout [String])
}

struct Name: Style {
    let text: String
    func collect(_ texts: inout [String]) { texts.append(text) }
}

struct Empty: Style {
    func collect(_ texts: inout [String]) { texts.append("-") }
}

struct Pair<A: Style, B: Style>: Style {
    let a: A, b: B
    func collect(_ texts: inout [String]) {
        a.collect(&texts)
        b.collect(&texts)
    }
}

extension Style {
    func twice() -> some Style { Pair(a: self, b: self) }
    func with<S: Style>(_ other: S) -> some Style { Pair(a: self, b: other) }
    func maybe(_ on: Bool) -> (some Style)? { on ? twice() : nil }
    func both() -> [some Style] { [twice(), twice()] }
    func later() async throws -> some Style { Pair(a: self, b: self) }
    var doubled: some Style { Pair(a: self, b: self) }
    subscript(times: Int) -> some Style { Pair(a: self, b: Name(text: "\(times)")) }
    static func first(_ one: Self) -> some Style { Pair(a: one, b: Empty()) }
    var texts: some Collection<String> {
        var all: [String] = []
        collect(&all)
        return all
    }
}

func told(_ style: any Style) -> String {
    var texts: [String] = []
    style.collect(&texts)
    return "\(type(of: style)) " + texts.joined(separator: " ")
}

func open<S: Style>(_ one: S) -> some Style { one.with(one.twice()) }
func joined(_ a: some Style, _ b: some Style) -> some Style { Pair(a: a, b: b) }

let one: any Style = Name(text: "a")
let two: any Style = one.twice()
print(told(one.twice()))
print(told(two))
print(told(one.with(Name(text: "b"))))
print(told(one.with(two)), told(Name(text: "c").with(two)))
print(told(one.doubled), told(one[3]))
print(one.maybe(true).map { told($0) } ?? "none", one.maybe(false).map { told($0) } ?? "none")
print(one.both().map(told))
print(told(try await one.later()))
print(two.texts.count, two.texts.map { $0 + "!" })
print(told(open(two)))
print(told(joined(one, two)), told(joined(Empty(), one)))

var all: [any Style] = [one, Empty()]
for style in all { all.append(style.with(style)) }
print(all.map(told))

var growing: any Style = Empty()
for i in 0..<3 { growing = growing.with(Name(text: "\(i)")) }
print(told(growing))

// As a change to what is in a variable
func change(_ style: inout any Style, _ body: (inout any Style) -> Void) { body(&style) }
change(&growing) { $0 = $0.with(one) }
print(told(growing))

// What is known by itself keeps its type.
let known = Name(text: "k").twice()
let same = [known, Name(text: "k").twice()]
print(same.count, told(same[1]))

// Of a class, and with what the protocol asks for
protocol Box: AnyObject {
    associatedtype Item: Style
    var item: Item { get }
    init(_ item: Item)
}

final class Held<Item: Style>: Box {
    let item: Item
    init(_ item: Item) { self.item = item }
}

extension Box {
    func inside() -> some Style { item.twice() }
    func around() -> some Box { Held(item.twice()) }
}

let box: any Box = Held(Name(text: "h"))
print(told(box.inside()), told(box.around().item), told(box.around().around().inside()))
