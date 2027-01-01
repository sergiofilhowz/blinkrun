// Lists that are given where lists of optionals are asked for
protocol Node {}
struct Part: Node { func to<X>(_ x: X.Type) -> X? { return self as? X } }
struct U: Node { var all: [Part] = [] }
protocol Fix {}
struct Move: Fix { let moved: [Part] }
struct Said { let wrong: [Part] }
func exchange<S: Node>(_ u: Part?, when: (S) -> Bool, right: [S?], message: (_ a: [Part]) -> some Any, fix: (_ a: [Part]) -> Fix, more: (_ a: [Part]) -> Fix? = { _ in nil }) { print(S.self, right.count, fix([Part()])) }
struct Opt { init?(token: Part) { return nil } }
let u: U? = U()
exchange(nil, when: { Opt(token: $0) != nil }, right: u?.all ?? [], message: { Said(wrong: $0) }, fix: { Move(moved: $0) })
struct T { let n: Int }
func one<S>(_ r: [S?]) { print(S.self, r.count) }
func two<S>(_ r: [S?], when: (S) -> Bool) { print(S.self, r.compactMap { $0 }.filter(when).count) }
func three<S>(_ r: [String: S?]) { print(S.self, r.count) }
func four<S>(_ r: Set<S?>) { print(S.self, r.count) }
let all = [T(n: 1), T(n: 2)], some: [T]? = all
one(all)
one([1, 2])
one(all.map(\.n))
one(some ?? [])
two(all, when: { $0.n > 1 })
two(some ?? [], when: { $0.n > 1 })
three(["a": 1])
let d = ["a": 1]
three(d)
func five<S>(_ r: [S]?) { print(S.self, r?.count ?? 0) }
five(all); five(some)
