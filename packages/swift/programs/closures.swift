func counter() -> (inc: () -> Int, get: () -> Int) { var n = 0; return ({ n += 1; return n }, { n }) }
let c = counter(); _ = c.inc(); _ = c.inc(); print(c.get())
func apply<T, U>(_ x: T, _ f: (T) throws -> U) rethrows -> U { try f(x) }
print(apply(3) { $0 * $0 }, apply("a") { $0 + $0 })
let add = { (a: Int, b: Int) -> Int in a + b }
print(add(1, 2))
func compose<A, B, C>(_ f: @escaping (A) -> B, _ g: @escaping (B) -> C) -> (A) -> C { return { g(f($0)) } }
let h = compose({ (x: Int) in x + 1 }, { "<\($0)>" }); print(h(4))
var fs: [(Int) -> Int] = []
for i in 1...3 { fs.append { $0 * i } }
print(fs.map { $0(10) })
func fib(_ n: Int) -> Int { func go(_ n: Int, _ a: Int, _ b: Int) -> Int { n == 0 ? a : go(n - 1, b, a + b) }; return go(n, 0, 1) }
print(fib(50))
func outer() -> Int { var total = 0; func add(_ k: Int) { total += k }; for i in 1...4 { add(i) }; [5, 6].forEach { add($0) }; return total }
print(outer())
struct Acc { var v = 0; mutating func run(_ f: (inout Int) -> Void) { f(&v) } }
var a = Acc(); a.run { $0 += 5 }; a.run { $0 *= 3 }; print(a.v)
func lazyValue(_ cond: Bool, _ v: @autoclosure () -> String) -> String { cond ? v() : "no" }
func noisy() -> String { print("noisy"); return "yes" }
print(lazyValue(false, noisy())); print(lazyValue(true, noisy()))
let m = "abc".uppercased; print(m())
let f2 = Int.init as (String) -> Int?; print(f2("42") ?? 0)
let op: (Int, Int) -> Int = (+); print(op(3, 4), [3, 1, 2].sorted(by: >))
func swapTwo<T>(_ a: inout T, _ b: inout T) { let t = a; a = b; b = t }
var p = 1, q = 2; swapTwo(&p, &q); print(p, q)
var xs = [1, 2, 3]; xs.swapAt(0, 2); print(xs)
let words = ["one", "two", "three"]; print(words.map(\.count), words.filter { $0.contains("o") })
var memo: [Int: Int] = [:]
func slow(_ n: Int) -> Int { if let r = memo[n] { return r }; let r = n < 2 ? n : slow(n - 1) + slow(n - 2); memo[n] = r; return r }
print(slow(80))
let nested = { () -> () -> Int in let z = 9; return { z } }; print(nested()())
