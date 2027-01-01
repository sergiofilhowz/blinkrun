enum J: ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral, ExpressibleByIntegerLiteral, ExpressibleByStringLiteral, ExpressibleByNilLiteral, ExpressibleByBooleanLiteral {
    case list([J]), table([(String, J)]), number(Int), text(String), none, flag(Bool)
    init(arrayLiteral x: J...) { self = .list(x) }
    init(dictionaryLiteral x: (String, J)...) { self = .table(x) }
    init(integerLiteral x: Int) { self = .number(x) }
    init(stringLiteral x: String) { self = .text(x) }
    init(nilLiteral: ()) { self = .none }
    init(booleanLiteral x: Bool) { self = .flag(x) }
    var size: Int { switch self { case .list(let x): return x.reduce(1) { $0 + $1.size }; case .table(let x): return x.reduce(1) { $0 + $1.1.size }; default: return 1 } }
}
func send(_ x: J) -> Int { x.size }
func send(_ x: Int) -> Int { -x }
func all(_ x: [J], _ y: J? = nil) -> Int { x.reduce(0) { $0 + $1.size } }
print(send(["a": ["b": 1, "c": ["d": nil]], "e": ["f": [1, 2], "g": []]]))
print(send([["a": 1], ["b": 2, "c": "x"]]), send([[1], [true, nil]]))
print(all([["a": 1], ["b": [["c": 1], ["d": 2]]]]), all([[1], [2, 3]], [["k": 1], ["j": 2]]))
struct Call { let name: String, with: J; init(_ n: String, _ w: J) { (name, with) = (n, w) }; init(_ n: String, with: [String: J]) { (name, self.with) = (n, .table(Array(with))) } }
print(Call("x", ["a": ["b": 1], "c": ["d": [["e": 1], ["f": 2]]]]).with.size, Call("x", with: ["a": ["b": 1], "c": ["d": 2]]).with.size)
func eq<T: Equatable>(_ a: T, _ b: T) -> Bool { a == b }
print(eq(["a": ["b": 1], "c": ["d": 2]], ["a": ["b": 1], "c": ["d": 2]]), [[1], [2]] == [[1], [2]])
let items: [J] = [["a": "b"], ["c": "d"]]
func same<T>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T) rethrows -> T { _ = try b(); return try a() }
print(same([["id": "s1", "url": "x"], ["id": "s2", "url": "y"]], items).count, same(items, [["id": "s1"], ["id": ["s2", nil]]]).count)
