// A `.name` where anything that is an `Ink` goes, beside something whose type is known: it is of that type
protocol Ink { var name: String { get } }
struct Paint: Ink {
    var name: String
    static var second: Paint { Paint(name: "second paint") }
    static var first: Paint { Paint(name: "first paint") }
}
struct Level: Ink { var name: String }
extension Ink where Self == Level {
    static var second: Level { Level(name: "second level") }
    static var third: Level { Level(name: "third level") }
}
extension Ink where Self == Paint { static var red: Paint { Paint(name: "red") } }
func fill<S: Ink>(_ s: S) -> String { s.name }

let on = true, off = false, none: String? = nil
print(fill(on ? .second : Paint.first), fill(off ? Paint.first : .second))
print(fill(none.map { _ in Paint.first } ?? .second), fill(none.map { Paint(name: $0) } ?? .red))
print(fill(.second), fill(.third), fill(on ? .red : .red), fill(on ? .third : .second))
