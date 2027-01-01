// Closures that take a tuple under names of their own, types written without their parts, and results that are let go
let d = ["a": [1, 2]]
let t = d.map { (arg: (key: String, values: [Int])) -> (String, Int) in
    let (k, v) = arg
    return (k, v.count)
}
print(t)
let o: [String: [Int]]? = d
let u = o?.map { (arg: (key: String, values: [Int])) in (arg.key, arg.values.count) }
print(u!)
let list: Array = [1]
struct S { let s: Set = [1, 2]; static let d: Dictionary = ["a": 1]; var o: Optional = 3 }
func f() { let r: Range = 0..<3; var k: Set = ["a"]; k.insert("b"); print(r, k.count)
  if let q: Range = Optional(1..<2) { print(q) }
  guard let z: Range = Optional(1..<4) else { return }; print(z)
  while let y: ClosedRange = Optional(1...2) { print(y); break }
}
f(); print(list, S().s.count, S.d, S().o as Any)
struct Note { var s: String; @discardableResult static func add(_ s: String) -> Note { print(s); return Note(s: s) } }
struct Fut<V> {
    let v: V
    func map<N>(_ f: @escaping (V) -> N) -> Fut<N> { Fut<N>(v: f(v)) }
    func whenFailure(_ f: @escaping (any Error) -> Void) { print(V.self) }
}
struct Loop { func sched<T>(_ f: @escaping () throws -> T) -> Fut<T> { Fut<T>(v: try! f()) } }
Loop().sched { Note.add("late") }.map { Note.add("fine") }.whenFailure { _ in }
Loop().sched { Note.add("late") }.map { Note.add("fine" + $0.s) }.whenFailure { _ in }
