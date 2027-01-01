func same<S1: Sequence, S2: Sequence, A: Equatable, B: Equatable>(_ a: S1, _ b: S2) -> Bool where S1.Element == (key: A, value: B), S2.Element == (key: A, value: B) {
    a.elementsEqual(b) { $0.key == $1.key && $0.value == $1.value }
}
func plain<S: Sequence, K, V>(_ s: S) -> [K] where S.Element == (K, V) { s.map { $0.0 } }
let bare: [(String, Int)] = [("a", 1), ("b", 2)]
let named: [(key: String, value: Int)] = [("a", 1), ("b", 2)]
print(same(bare, named), same(named, bare))
print(plain(named), Dictionary(uniqueKeysWithValues: named).count, Dictionary(uniqueKeysWithValues: named.filter { $0.value > 1 }))
func check<K: Hashable, V>(_ ref: [(key: K, value: V)]) -> Int { Dictionary(uniqueKeysWithValues: ref).count }
print(check(bare), check(named))
let d = ["x": 1, "y": 2]
print(Dictionary(uniqueKeysWithValues: d.sorted { $0.key < $1.key }.map { ($0.key, $0.value + 1) }).count, Dictionary(uniqueKeysWithValues: d.filter { $0.value > 1 }.sorted { $0.key < $1.key }))
