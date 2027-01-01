// Tuples of optionals begin with nils; the names of a pair may be there or not; lists of pairs
class T1 {
    var r: (Int?, String?)
    func new(_ s: (Int?, String?)) { r = s }
}
let t = T1()
print(t.r)
t.new((1, "a"))
print(t.r)
struct T2 {
    var r: (a: Int?, (Int?, Int?))
    static var s: (Int?, Int?)
}
print(T2(), T2.s, T2(r: (1, (2, 3))))
func local() {
    var x: (Int?, Int?)
    print(x)
    x.0 = 1
    print(x)
}
local()
var y: (Int?, [Int]!)
print(y)

let d = [1: "a"]
print(Dictionary(uniqueKeysWithValues: Array(d)))
protocol Pairs: Collection where Element == (key: Key, value: Value) {
    associatedtype Key: Hashable
    associatedtype Value
}
extension Dictionary: Pairs {}
func count<C: Pairs>(_ d: C) -> Int { Dictionary(uniqueKeysWithValues: Array(d)).count }
print(count([1: 2]))
print([(1, "a"), (2.5, "b")])

var counts: [Int: (new: Int, gone: Int)] = [:]
counts[1] = (3, 1)
func left(_ of: Int) -> Int {
    let k = counts[of] ?? (0, 0)
    return k.new - k.gone
}
print(left(1), left(2), counts[3, default: (0, 0)].new)
struct Half { let parts: (x: [Int], y: Set<Int>)? }
func add(_ half: Half) {
    var info = half.parts ?? ([], [])
    info.x.append(1)
    info.y.insert(3)
    print(info.x, info.y.count)
}
add(Half(parts: nil))
add(Half(parts: ([1], [2])))
func words(_ n: Int) -> (title: String, under: String?, image: Int?) { ("a", nil, 2) }
let w: Int? = 1
let said = w.map(words) ?? (title: "", under: nil, image: nil)
func take(title: String, image: Int? = nil) { print(title, image as Any) }
take(title: said.title, image: said.image)
