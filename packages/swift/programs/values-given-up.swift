final class H { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("bye", n) } }
func two() -> (H, H) { (H(1), H(2)) }
func a() {
  let x = H(0)
  print(x.n)
  _ = consume x
  print("after x")
}
func b() {
  var (p, q) = two()
  print(p.n, q.n)
  p = H(3)
  print("p changed")
  q = H(4)
  print("q changed", p.n, q.n)
}
func c() {
  let y = H(5)
  let z = consume y
  print("moved", z.n)
  _ = consume z
  print("gone")
}
func d() { let v = [H(6), H(7)]; print(v.count); _ = consume v; print("array gone") }
a(); b(); c(); d()
var g = H(9); g = H(10); print("end")
