// What a name or a range is of comes from what stands beside it.
protocol Style { var name: String { get } }
struct Tint: Style {
    var name: String
    static let accent = Tint(name: "accent of Tint"), second = Tint(name: "second of Tint")
}
struct Rank: Style { var name: String { "rank" } }
extension Style where Self == Rank { static var second: Rank { Rank() } }
extension Style where Self == Tint { static var accent: Tint { Tint(name: "accent of all") } }
func fill<S: Style>(_ s: S) { print(s.name) }

for on in [true, false] {
    fill(on ? Tint.accent : .second)
    fill(on ? .accent : Tint.second)
}
for line in ["red", nil] { fill(line.map { Tint(name: $0) } ?? .second) }
fill(.second)

protocol Grammar { func tokens(in text: String) -> [Int] }
struct Plain: Grammar { func tokens(in text: String) -> [Int] { [text.count] } }
struct Twice: Grammar { func tokens(in text: String) -> [Int] { [text.count, text.count] } }
extension Grammar {
    func chosen(over other: (any Grammar)?) -> [Int] {
        let one = other ?? self
        return one.tokens(in: "abc")
    }
}
func either<G: Grammar>(_ a: (any Grammar)?, _ b: G) -> [Int] { (a ?? b).tokens(in: "ab") }
print(Plain().chosen(over: nil), Plain().chosen(over: Twice()), either(nil, Plain()), either(Twice(), Plain()))

func group(_ code: Int) -> String {
    guard 100..<600 ~= code else { return "none" }
    if 200..<300 ~= code { return "good" }
    return 400... ~= code && !(500...599 ~= code) ? "asked wrong" : "other"
}
print([99, 200, 299, 300, 404, 503].map(group))
print(0.5..<1 ~= 0.75, "a"..."f" ~= "g")

@propertyWrapper struct Kept<T> {
    var wrappedValue: T
    init(_ type: T.Type = T.self) where T: RangeReplaceableCollection { wrappedValue = T() }
}
struct Shelf {
    @Kept private var hidden: String
    func show() { print(hidden.isEmpty) }
}
struct Box { @Kept var text: String; var n = 1 }
Shelf().show()
print(Box().text.count, Box(n: 2).n, Box(text: Kept(String.self), n: 3).n)
