final class H { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("bye", n) } }
struct Oops: Error {}
struct Pair {
  var a: [Int] = [1, 2], b: [Int]? = nil, all: [[Int]] = [[7], [8]], log = 0
  var inner: [Int] { get { log > 100 ? a : all[0] } set { print("set", newValue); all[0] = newValue } }
  var picked: [Int] {
    get { b ?? a }
    _modify {
      log += 1
      if b != nil { yield &b! } else if a.count < 3 { let n = a.count; print("short", n); yield &a } else { yield &all[all.count - 1] }
    }
  }
  var deep: [Int] {
    get { a }
    _modify {
      defer { print("deferred", log) }
      let h = H(log)
      if let first = a.first, first > 0 {
        let own = H(100 + first)
        if first > 1 { yield &a } else { yield &inner }
        
      } else { yield &all[1] }
    }
  }
  var early: Int { get { 0 } _modify { guard log > 0 else { var x = 5; yield &x; return }; yield &log } set { print("never", newValue) } }
}
func change(_ x: inout [Int], fails: Bool = false) throws { x.append(9); if fails { throw Oops() } }
var p = Pair()
p.picked.append(3); print(p)
p.picked.append(4); print(p)
p.b = [5]; p.picked[0] += 1; print(p)
try change(&p.picked); print(p.b!)
do { try change(&p.picked, fails: true) } catch { print(error, p.b!) }
p.deep.append(20); print(p)
p.a[0] = 2; p.deep.append(21); print(p)
p.a[0] = 0; p.deep.append(22); print(p)
do { try change(&p.deep, fails: true) } catch { print(error, p.all) }
p.a[0] = 1
do { try change(&p.deep, fails: true) } catch { print(error, p.all) }
for i in 0..<3 { p.picked.append(i); if i == 1 { p.b = nil } }
print(p)
struct Gen<E> { var x: E, y: E?; var it: E { get { y ?? x } _modify { if y != nil { yield &y! } else { yield &x } } } }
var g = Gen(x: "a", y: "b"); g.it += "c"; print(g); g.y = nil; g.it += "d"; print(g)
