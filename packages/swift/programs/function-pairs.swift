// A function of two parameters, kept in a name, goes to who calls one of a pair
func find(_ fits: (String, Int) -> Bool) -> Int? { return [("a", 1), ("b", 2)].first(where: fits)?.1 }
print(find { name, _ in name == "b" } as Any, find { $1 > 5 } as Any)
let add: (Int, Int) -> Int = { $0 + $1 }
func join(_ a: String, _ b: Int) -> String { "\(a)\(b)" }
func bad(_ a: String, _ b: Int) throws -> Bool { if b == 2 { throw Bad.two }; return a == "c" }
enum Bad: Error { case two }
struct Held {
    var fits: (String, Int) -> Bool
    let all = ["x": 1, "y": 2]
    func own(_ key: String, _ value: Int) -> Bool { value == 2 && fits(key, value) }
    func run() -> [String] { [all.first(where: fits)?.key ?? "none", all.filter(own).keys.joined(), all.contains(where: fits).description] }
}
print(zip([1, 2], [3, 4]).map(add), [("a", 1), ("b", 2)].map(join), ["k": 9].map(join))
print(Held { $0 == "y" && $1 == 2 }.run(), Held { _, _ in false }.run())
do { print(try [("a", 1), ("b", 2)].contains(where: bad)) } catch { print(error) }
print((try? [("c", 1), ("b", 2)].contains(where: bad)) as Any)
func each<A, B, R>(_ all: [(A, B)], _ f: (A, B) -> R) -> [R] { all.map(f) }
print(each([(1, "a"), (2, "b")]) { "\($1)\($0)" }, each([("a", 1)], join), each([(1, 2)], add), each([(1, 2)], +))
print([(1, (2, 3))].map(nest), [(a: 1, b: 2)].map(add), [(1, 2)].lazy.map(add).first ?? 0)
func nest(_ a: Int, _ b: (Int, Int)) -> Int { a + b.0 * b.1 }
var seen: [String] = []
let note: (Int, String) -> Void = { seen.append("\($0)\($1)") }
["a", "b"].enumerated().forEach(note); print(seen)
func three(_ a: Int, _ b: Int, _ c: Int) -> Int { a * 100 + b * 10 + c }
print([(1, 2, 3)].map(three), [(3, 1), (2, 5)].min { $0.1 < $1.1 }!)
let optional: ((String, Int) -> Bool)? = { $0 == "b" && $1 == 2 }
if let optional { print([("b", 2)].allSatisfy(optional)) }
