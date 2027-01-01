// The element that two lists, or a list and what a closure gives, have together
struct OID: ExpressibleByArrayLiteral, Equatable { let p: [UInt]; init(arrayLiteral e: UInt...) { p = e } }
struct Usage { let oid: OID }
struct EKU { let n: Int; init<U: Sequence>(_ u: U) throws where U.Element == Usage { n = Array(u).count } }
let e = try EKU((0..<32).map { Usage(oid: [1, $0]) })
print(e.n)
func g(_ u: UInt8) -> Int { Int(u) }
print((0..<3).map { g($0) })
func joined<T>(_ x: [T], _ y: [T]) -> [T] { x + y }
func merged<K, V>(_ x: [K: V], _ y: [K: V]) -> [K: V] { x.merging(y) { $1 } }
let i = [1], s: [Any] = ["a"]
print(joined(i, s), joined(s, i))
let p = ["a": 1], q: [String: Any] = ["b": 2.5]
print(merged(p, q).count, merged(q, p).count)
