// Swift 6
protocol Q { var n: Int { get set } }
struct A: Q { var n: Int }
func run() { var k = 0, z = 1
  func help<I>(_ value: I, _ n: inout Int, by m: inout [I]) { n += z; m.append(value); z += 1; print(n, type(of: value), m.count) }
  let a: Any = 3; var l: [Any] = []
  help(a, &k, by: &l); var l2 = [5]; help(a as! Int, &k, by: &l2); print(k, l.count, l2) }
run()
func grow<T: Q, S: TextOutputStream>(_ p: inout T, to s: inout S, _ n: inout Int) { p.n += 1; n += p.n; s.write("\(type(of: p))\(p.n) ") }
var p: any Q = A(n: 1), u = "", n = 0
for _ in 0..<3 { grow(&p, to: &u, &n) }
print(u, n, p)
struct Tr { var seen: [Int: Int] = [:], order: [String] = [] }
func dump<T>(_ value: T, to target: inout String, tracker: inout Tr) {
  func help<I>(_ value: I, to target: inout String) {
    tracker.order.append("\(type(of: value))")
    for c in Mirror(reflecting: value).children { help(c.value, to: &target) }
    target += "\(value);"
  }
  help(value, to: &target)
}
struct P { var a = 1, b = ("x", 2.5) }
var t = Tr(); var s = ""
dump(P(), to: &s, tracker: &t); print(s); print(t.order)
