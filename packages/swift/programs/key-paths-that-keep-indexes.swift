// What stands in the brackets of a key path is worked out once, where the path is made.
final class Steps { var n = 0; func next() -> Int { n += 1; return n - 1 } }
@dynamicMemberLookup struct Lens<T> {
    var v: T
    subscript<U>(dynamicMember k: WritableKeyPath<T, U>) -> U { get { v[keyPath: k] } set { v[keyPath: k] = newValue } }
}
@dynamicMemberLookup struct Look<T> {
    var v: T
    subscript<U>(dynamicMember k: KeyPath<T, U>) -> U { v[keyPath: k] }
}
struct Grid {
    var all = [[1, 2], [3, 4]], i = 1
    subscript(a: Int, b: Int...) -> Int { a + b.reduce(0, +) }
    mutating func first() -> [Int] { let p = \Grid.all[i]; i = 0; return self[keyPath: p] + all[i] }
}
func keptIndexes() {
    var i = 0
    let first = \[Int].[i]
    i = 1
    print([10, 20][keyPath: first])
    let steps = Steps(), p = \[Int].[steps.next()]
    print([10, 20][keyPath: p], [10, 20][keyPath: p], steps.n)
    var lens = Lens(v: [1, 2, 3])
    print(lens[steps.next()], steps.n)
    lens[steps.next()] += 5
    print(lens.v, steps.n, lens.count)
    lens[i] = 7
    i = 2
    lens[i] = 8
    print(lens.v)
    let get = { (k: Int) in lens[k] }
    print(get(0))
    let look = Look(v: [1, 2, 3])
    print(look[1...2], look[0..<1].count, look.first as Any)
    var d = Lens(v: ["a": 1])
    d["b"] = 2
    d["a", default: 0] += 3
    print(d["a"] as Any, d["b"] as Any, d.v.count)
}
func byDefault(_ l: Look<[Int]>, _ a: [Int], _ i: Int, _ o: Int?) -> Int {
    let b = o ?? l[i + 1], c = o ?? a[i]
    let d: () -> Int = { o ?? l[i] + a[i] }
    return b + c * 10 + d() * 100
}
func each<K: Hashable, V>(_ k: K, _ d: [K: V]) -> [V?] {
    let f: ([K: V]) -> V? = \.[k]
    return [f(d)] + [d].map(\.[k])
}
func keptParts(_ id: String, _ x: Int) {
    var d = ["a": 1], key = id
    d[keyPath: \.[id, default: 0]] += 2
    let p = \[String: Int].[key, default: 5]
    key = "z"
    print(d[keyPath: p], d[keyPath: p] == d[id])
    print(Grid()[keyPath: \.[x, x + 1, 2]], \Grid.[x, x + 1, 2] == \Grid.[4, 5, 2])
    var g = Grid()
    print(g.first(), \Grid.all[x] == \Grid.all[4])
    print(byDefault(Look(v: [1, 2, 3]), [4, 5, 6], 1, nil), byDefault(Look(v: [1, 2, 3]), [4, 5, 6], 1, 7))
    print(each("a", ["a": 1]), each(1, [2: "x"]))
}
keptIndexes(); keptParts("a", 4); keptParts("b", 3)
