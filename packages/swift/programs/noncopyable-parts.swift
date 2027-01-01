struct One: ~Copyable { var n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone", n) } }
enum S: ~Copyable { case pair(One, One), three(One, One, One), one(One) }
func a(_ s: consuming S) { switch consume s { case .pair(let a, _): print("a", a.n); case .three(let a, let b, _): print("t", a.n, b.n); case .one: print("one") }; print("after") }
func b(_ s: consuming S) { switch s { case .pair(_, let b): print("b", b.n); case .three(_, let b, _): print("t", b.n); case .one(let x): print("one", x.n) }; print("after") }
func c(_ s: consuming S) { switch consume s { case .pair(let a, let b): print("a", a.n, b.n); case .three(let a, let b, let c): print("t", a.n, b.n, c.n); print("x"); case .one: print("one") }; print("after") }
func d(_ s: consuming S) { if case .pair(let a, let b) = consume s { print(a.n, b.n); print("in") }; print("after") }
print("a"); a(.pair(One(1), One(2))); a(.three(One(3), One(4), One(5))); a(.one(One(6)))
print("b"); b(.pair(One(1), One(2))); b(.three(One(3), One(4), One(5))); b(.one(One(6)))
print("c"); c(.pair(One(1), One(2))); c(.three(One(3), One(4), One(5))); c(.one(One(6)))
print("d"); d(.pair(One(1), One(2))); d(.three(One(3), One(4), One(5)))
