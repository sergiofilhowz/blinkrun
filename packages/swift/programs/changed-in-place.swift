final class H { let n: Int; init(_ n: Int) { self.n = n } }
struct State { var key: H; var value: H?; var found = false; init(_ k: H) { key = k } }
struct Map {
  var p: UnsafeMutablePointer<(key: H, value: H)>
  init(_ k: H, _ v: H) { p = .allocate(capacity: 1); p.initialize(to: (k, v)) }
  func handle<R>(_ f: (UnsafeMutablePointer<(key: H, value: H)>) throws -> R) rethrows -> R { try f(p) }
  mutating func prepare(_ k: H) -> State { var s = State(k); fill(&s); return s }
  mutating func fill(_ s: inout State) { s.found = true; (s.key, s.value) = handle { $0.move() } }
  mutating func finish(_ s: __owned State) { if s.found, s.value != nil { handle { $0.initialize(to: (s.key, s.value.unsafelyUnwrapped)) } } }
  subscript(k: H) -> H? { get { p.pointee.value } _modify { var s = prepare(k); defer { finish(s) }; yield &s.value } }
}
func mutate<T, R>(_ v: inout T, _ f: (inout T) throws -> R) rethrows -> R { try f(&v) }
func made() -> (Map, Int) { (Map(H(1), H(2)), 3) }
func test() {
  let k = H(1)
  var (m, n) = made()
  mutate(&m[k]) { v in print(v!.n, isKnownUniquelyReferenced(&v)) }
  mutate(&m[k]) { v in v = H(5); print(v!.n, isKnownUniquelyReferenced(&v)) }
  n += m[k]!.n
  print(n)
  var s = m.prepare(k); print(isKnownUniquelyReferenced(&s.value)); m.finish(s)
  var s2 = State(k); m.fill(&s2); print(isKnownUniquelyReferenced(&s2.value)); m.finish(s2)
}
test()
