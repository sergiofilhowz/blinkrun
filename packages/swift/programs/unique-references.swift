final class H { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("bye", n) } }
func two() -> (key: H, value: H) { (H(1), H(2)) }
func a() { var x = H(0), y: H? = nil; (x, y) = two(); print("set"); print(x.n, isKnownUniquelyReferenced(&y)); print("end a") }
func b() { var y: H? = two().value; print("set"); print(isKnownUniquelyReferenced(&y)) }
func c() { var y: H? = nil; y = H(3); print(isKnownUniquelyReferenced(&y)) }
func d() { let p = UnsafeMutablePointer<(key: H, value: H)>.allocate(capacity: 1); p.initialize(to: (H(4), H(5)))
  var (q, r) = p.move(); print("moved", isKnownUniquelyReferenced(&q), isKnownUniquelyReferenced(&r)); p.deallocate() }
func e() { let p = UnsafeMutablePointer<(key: H, value: H)>.allocate(capacity: 1); p.initialize(to: (H(6), H(7)))
  var x = H(0), y: H? = nil
  (x, y) = p.move(); print("moved", isKnownUniquelyReferenced(&x), isKnownUniquelyReferenced(&y)); p.deallocate() }
func f() { let p = UnsafeMutablePointer<H>.allocate(capacity: 1); let h = H(8); p.initialize(to: h); var o: H? = h; print(isKnownUniquelyReferenced(&o)); _ = consume h; print(isKnownUniquelyReferenced(&o)); p.deinitialize(count: 1); print(isKnownUniquelyReferenced(&o)); p.deallocate() }
a(); b(); c(); d(); e(); f()
