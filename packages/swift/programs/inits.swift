struct D { var held: [Int], a: Int, b: Int
  init(whole x: [Int]) { (held, a, b) = (x, 0, x.count) }
  init(_ d: D) { self.init(whole: d.array) }
  var isWhole: Bool { a == 0 && b == held.count }
  var array: [Int] { isWhole ? held : [] } }
func f() { var d = D(whole: [1, 2, 3]); d = D(d); let x = [7, 7, 7]; print(d.held, x) }
@inline(never) func g(_ d: inout D) { d = D(d) }
f(); f()
var o = D(whole: [1, 2, 3]); g(&o); print(o.held, [7, 7, 7])
