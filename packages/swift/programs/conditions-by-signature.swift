// What a function's own parameters say of its types goes without saying
func count<K>(_ all: [K: Int], _ k: K) -> Int { k == k ? all[k] ?? -1 : 0 }
func both<K, V>(_ a: Set<K>, _ b: [K: V]) -> [K: [V]] { var out: [K: [V]] = [:]; for k in a { out[k, default: []] += b[k].map { [$0] } ?? [] }; return out }
struct Pair<A: Comparable, B> { var a: A, b: B; func with<C>(_ c: C) -> Pair<C, A> { let n = c < c ? 1 : 2; _ = n; return Pair<C, A>(a: c, b: a) } }
extension Pair { init<S>(of s: Set<S>, a: A, b: B) where S: CustomStringConvertible { self.init(a: a, b: b); print(s.count, s.first!.description, s.first!.hashValue == s.first!.hashValue) } }
struct Table { subscript<K>(_ d: [K: Int], k: K) -> Int? { d[k] } }
func opt<T>(_ x: Pair<T, Int>?) -> T? { x.map { max($0.a, $0.a) } }
func made<T>(_ f: () -> Set<T>) -> Int { Set(f().map { $0.hashValue }).count }
func elements<S: Sequence>(_ s: S, _ t: Set<S.Element>.Type) -> Int { var seen = t.init(); for x in s { seen.insert(x) }; return seen.count }
print(count(["a": 1], "a"), both([1, 2], [1: "x"]).sorted { $0.key < $1.key }.map { "\($0)" }, Pair(a: 1, b: 2).with("z"), Table()[["q": 4], "q"] as Any)
print(opt(Pair(a: 3, b: 1)) as Any, made { [1, 2, 2] }, elements([1, 1, 2], Set<Int>.self))
_ = Pair(of: [1], a: 1, b: 2)
