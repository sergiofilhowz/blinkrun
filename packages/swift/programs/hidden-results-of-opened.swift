// What a method with a hidden result gives when it is asked of what is in an `any P`, with another `any P`
protocol Style { func add(to all: inout [String]) }
struct Plain: Style { func add(to all: inout [String]) {} }
struct Word: Style { var w: String; func add(to all: inout [String]) { all.append(w) } }
struct Both<A: Style, B: Style>: Style { var a: A, b: B; func add(to all: inout [String]) { a.add(to: &all); b.add(to: &all) } }
@resultBuilder enum StyleBuilder {
    static func buildBlock() -> some Style { Plain() }
    static func buildBlock<S: Style>(_ one: S) -> some Style { one }
    static func buildPartialBlock<S: Style>(first: S) -> some Style { first }
    static func buildPartialBlock<A: Style, B: Style>(accumulated: A, next: B) -> some Style { Both(a: accumulated, b: next) }
}
extension Style {
    @StyleBuilder fileprivate func appending<S: Style>(_ other: S) -> some Style { self; other }
    func twice() -> some Style { Both(a: self, b: self) }
}
struct Kept { var style: Style = Word(w: "first") }
func change<V>(_ v: inout V, _ how: (inout V) -> Void) { how(&v) }
func words(_ s: any Style) -> [String] { var all: [String] = []; s.add(to: &all); return all }
func hiddenResultsOfOpened() {
    var k = Kept()
    let other: any Style = Word(w: "other"), none: Style = Plain()
    change(&k.style) { $0 = $0.appending(other) }
    print(words(k.style), type(of: k.style))
    change(&k.style) { $0 = $0.appending(none).twice() }
    print(words(k.style), type(of: k.style))
    k.style = k.style.appending(Word(w: "last"))
    print(words(k.style).count, words(Word(w: "a").appending(other)))
}
hiddenResultsOfOpened()
