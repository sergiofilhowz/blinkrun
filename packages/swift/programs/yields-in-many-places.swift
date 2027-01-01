// A `_modify` that yields in one of several places, as on Apple's
import Foundation
struct Two { var a = 1, b = 2, which = 0
  var chosen: Int {
    _read { switch which { case 0: yield a; default: yield b } }
    _modify { switch which { case 0: yield &a; case 1: yield &b; default: var t = 9; yield &t; print("dropped", t) } }
  }
  var early: Int {
    get { a }
    _modify { if which == 0 { yield &a; return }; defer { print("after") }; yield &b }
  }
  var guarded: Int {
    get { b }
    _modify { guard which < 2 else { var z = 0; yield &z; print("z", z); return }; do { yield &b } }
  }
  subscript(i: Int) -> Int {
    _read { if i == 0 { yield a } else { yield b } }
    _modify { if i == 0 { yield &a } else if i == 1 { yield &b } else { fatalError("no \(i)") } }
  }
}
func add(_ x: inout Int, _ n: Int) { x += n }
enum E { case one(Int), two([Int])
  var n: Int { get { switch self { case .one(let n): n; case .two(let a): a.count } }
    _modify { switch self { case .one(var n): yield &n; self = .one(n); case .two(var a): var c = a.count; yield &c; while a.count > c { a.removeLast() }; self = .two(a) } } } }
struct Err: Error {}
func bad(_ x: inout Int) throws { x = 77; throw Err() }
final class C { var all: [String: [Int]] = [:]; subscript(k: String) -> [Int] { get { all[k] ?? [] } _modify { var v = all.removeValue(forKey: k) ?? []; defer { all[k] = v.isEmpty ? nil : v }; yield &v } } }
extension Two { var looped: Int { get { a } _modify { for i in 0..<3 where i == which { yield &a; return }; yield &b } } }
struct Deep { var a = [1, 2, 3], log: [String] = []
  var at: Int { get { a[0] }
    _modify {
      log.append("in")
      defer { log.append("out") }
      switch a.count {
      case 0: var none = 0; yield &none; log.append("none \(none)"); return
      case 1...2:
        if a[0] > 10 { yield &a[0]; log.append("big"); break }
        yield &a[a.count - 1]
        log.append("small")
      default:
        do { let i = a.count / 2; defer { log.append("do") }; yield &a[i]; log.append("middle \(i)") }
        log.append("default")
      }
      log.append("after")
    } }
}
struct Many<T> { var all: [T]; subscript(where f: (T) -> Bool) -> T { get { all.first(where: f)! } _modify { for i in all.indices { if f(all[i]) { yield &all[i]; return } }; fatalError("none") } } }
func question() async throws {
  var t = Two()
  t.chosen += 10; t.which = 1; t.chosen += 20; add(&t.chosen, 1); t.which = 2; t.chosen = 5; add(&t.chosen, 3)
  print(t.a, t.b, t.chosen)
  t.which = 0; t.early += 1; t.which = 1; t.early += 1; print(t.a, t.b)
  t.guarded *= 2; t.which = 5; t.guarded *= 2; print(t.b)
  t[0] += 1; t[1] += 1; add(&t[0], 5); print(t[0], t[1])
  var e = E.one(3); e.n += 4; print(e); e = .two([1, 2, 3, 4]); e.n -= 2; print(e)
  t.which = 0; do { try bad(&t.chosen) } catch { print("threw", t.a) }
  let c = C(); c["a"].append(1); c["a"].append(2); c["b"] = []; print(c.all); c["a"].removeAll(); print(c.all)
  for i in 0..<3 { t[i % 2] += i }; print(t[0], t[1])
  t.which = 2; t.looped = 100; t.which = 7; t.looped = 200; print(t.a, t.b)
  var d = Deep()
  d.at += 5; d.a = [20, 1]; d.at += 1; d.a[0] = 1; d.at += 7; d.a = []; d.at = 3
  print(d.log, d.a)
  do { d.a = [1, 2, 3]; d.log = []; try bad(&d.at) } catch { print("threw", d.log, d.a) }
  var m = Many(all: ["a", "bb", "ccc"]); m[where: { $0.count == 2 }] += "!"; m[where: { $0.hasPrefix("c") }].removeLast(); print(m.all)
  var nested = [Many(all: [[1], [2, 3]])]; nested[0][where: { $0.count == 2 }][0] = 9; nested[0][where: { $0[0] == 9 }].append(4); print(nested[0].all)
}
try await question()
