// Lists and dictionaries that are long enough for their elements to be solved each by itself.
class Animal { var name: String { "animal" } }
class Dog: Animal { override var name: String { "dog" } }
class Cat: Animal { override var name: String { "cat" } }
enum Side { case left, right, up(Int) }
struct Row { let id: Int; var name = "none"; var sides: [Side] = []; var make: () -> Int = { 0 } }

let numbers = [1, 2, 3, 4, 5, 6, 7, 8.5, 9, 10]
print(type(of: numbers), numbers)
let bytes: [UInt8] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 0xff]
print(type(of: bytes), bytes.reduce(0) { $0 + Int($1) })
let some = [1, nil, 3, 4, 5, 6, 7, 8, 9]
print(type(of: some), some.compactMap { $0 }.count)
let pets = [Dog(), Dog(), Dog(), Dog(), Dog(), Dog(), Dog(), Dog(), Cat()]
print(type(of: pets), pets.map { $0.name }.joined(separator: " "))
let any: [Any] = [1, "a", 2.5, nil as Int? as Any, Side.left, [1, 2], ["k": 1], true, Dog().name]
print(any)
let sides: [Side] = [.left, .right, .up(1), .left, .right, .up(2), .left, .right, .up(3)]
print(sides)
let rows = [Row(id: 1), Row(id: 2, name: "b"), Row(id: 3, sides: [.left, .up(4)]), Row(id: 4) { 40 }, Row(id: 5), Row(id: 6), Row(id: 7), Row(id: 8), Row(id: 9) { let x = 9; return x * 10 }]
print(rows.map { $0.make() }, rows[2].sides)
let maybe: [Row]? = [Row(id: 1), Row(id: 2), Row(id: 3), Row(id: 4), Row(id: 5), Row(id: 6), Row(id: 7), Row(id: 8), Row(id: 9)]
print(maybe?.count ?? 0)
let set: Set = [1, 2, 3, 4, 5, 6, 7, 8, 9, 9, 9]
print(type(of: set), set.count)
let letters: Set<Character> = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "a"]
print(letters.count)
let table = ["a": 1, "b": 2, "c": 3, "d": 4, "e": 5, "f": 6, "g": 7, "h": 8.5, "i": 9]
print(type(of: table), table["h"]!, table["a"]!)
let calls: [String: (Int) -> Int] = ["a": { $0 }, "b": { $0 + 1 }, "c": { x in x * 2 }, "d": abs, "e": { -$0 }, "f": { _ in 0 }, "g": { $0 }, "h": { $0 }, "i": { $0 }]
print(calls["c"]!(21), calls["d"]!(-3), calls["e"]!(4))
let pairs = [(1, "a"), (2, "b"), (3, "c"), (4, "d"), (5, "e"), (6, "f"), (7, "g"), (8, "h"), (9, "i")]
print(pairs.last!, type(of: pairs))
let tuples: [(id: Int, name: String?)] = [(1, "a"), (2, nil), (3, "c"), (4, "d"), (5, "e"), (6, "f"), (7, "g"), (8, "h"), (9, "i")]
print(tuples[1], tuples[2])
let made = [{ 1 }, { 2 }, { 3 }, { 4 }, { 5 }, { 6 }, { 7 }, { 8 }, { 9 }]
print(made.map { $0() }.reduce(0, +))
let nested = [[1, 2], [3], [], [4, 5], [6], [7], [8], [9], [10.5]]
print(type(of: nested), nested.joined().reduce(0, +))
struct Words: ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral {
    var all: [String]
    init(arrayLiteral x: String...) { all = x }
    init(dictionaryLiteral x: (String, Int)...) { all = x.map { "\($0)=\($1)" } }
}
let words: Words = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j"]
let more: Words = ["a": 1, "b": 2, "c": 3, "d": 4, "e": 5, "f": 6, "g": 7, "h": 8, "i": 9]
print(words.all.count, more.all)
func rest() -> [Double] { [1, 2, 3, 4, 5, 6, 7, 8, 9, 10.5] }
var hidden: some Sequence<Int> { [1, 2, 3, 4, 5, 6, 7, 8, 9] }
print(rest(), hidden.reduce(0, +))
var place = [0, 0, 0, 0, 0, 0, 0, 0, 0]
place = [9, 8, 7, 6, 5, 4, 3, 2, 1]
print(place, place == [9, 8, 7, 6, 5, 4, 3, 2, 1])
func build() throws -> [Int] { func one() throws -> Int { 1 }; return [try one(), 2, 3, 4, 5, 6, 7, 8, try one()] }
print(try! build())

// What lists in lists have goes together.
class A {}; class B: A {}; class C: A {}
print(type(of: [[B()], [C()]]), type(of: ["x": [B()], "y": [C()]]), type(of: [["k": B()], ["j": C()]]))
let b = [B()], c = [C()], i = [1], o: [Int?] = [1]
print(type(of: [b, c]), type(of: [i, o]), type(of: [B() as B?, C()]))
let yes = true
print(yes ? B() : C(), type(of: yes ? [B()] : [C()]))
print(type(of: [[1], [nil]]), type(of: [(1, 2), (1, 2.5)]), type(of: [[1]: 2, [2.5]: 3]))
print([[1, 2], ["a"]] as [Any], [[1], [2.5]].joined().reduce(0, +))
