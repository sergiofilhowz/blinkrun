// What an `init` of a class changes of who calls it.
class A { let n: Int; init(_ s: inout String, _ m: inout [Int], by: Int = 2) { n = by; s += "a"; m.append(by) }; init?(maybe k: inout Int) { k += 1; if k > 2 { return nil }; n = k } 
  convenience init(both s: inout String) { var l: [Int] = []; self.init(&s, &l, by: 7); s += "c\(l)" } }
class B: A { var t = "t"; override init(_ s: inout String, _ m: inout [Int], by: Int) { super.init(&s, &m, by: by + 1); s += "b"; t = s } }
struct Box<T> { var v: T; var w: Int }
class G<T> { let n: Int; init(_ b: inout Box<T>, _ v: T) { b.v = v; b.w += 1; n = b.w } }
func places() {
  var s = "x", m = [1]; let a = A(&s, &m); let b = B(&s, &m, by: 4);
  print(s, m, a.n, b.n, b.t); 
  var k = 1; print(A(maybe: &k)?.n as Any, A(maybe: &k)?.n as Any, k)
  print(A(both: &s).n, s)
  var x = Box(v: "q", w: 1); print(G(&x, "r").n, x);
  func make(_ f: (inout Box<String>, String) -> G<String>) { print(f(&x, "z").n, x) }; make(G.init); make { G(&$0, $1 + "!") }
}
places()
