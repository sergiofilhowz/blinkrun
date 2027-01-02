// A function with a `some` that calls itself says nothing of what it is; and `some Base` of a class.
protocol P { var told: String { get } }
extension Int: P { var told: String { "int \(self)" } }
extension String: P { var told: String { "string \(self)" } }
class Base { var n = 3 }
class Sub: Base { override init() { super.init(); n = 4 } }
func q(_ b: Bool) -> some P { if b { return 1 }; return q(!b) }
func r(_ b: Bool) -> some P { if !b { return r(!b) }; return 1 }
func m() -> some Base { Sub() }
func n(_ b: Bool) -> some Base { if b { return Sub() }; return n(!b) }
print(q(false).told, r(false).told, m().n, n(false).n, type(of: m()))
struct V<each T> { }
func one() -> (some P, some P) { return (1, "") }
func two(_ b: Bool) -> [some P] { if b { return [1, 2] }; return [] }
func three(_ b: Bool) -> (some P)? { return b ? nil : 4 }
func four() -> (some P)? { let x = 3; return x }
print(one().1.told, two(true).map(\.told), three(false)?.told ?? "-", four()?.told ?? "-", two(false).count)
extension Base { func told() -> some P { "base \(n)" } }
func sum(_ xs: some Sequence<Int>) -> some P { xs.reduce(0, +) }
func deep(_ n: Int) -> some P { n == 0 ? 7 : n * 2 }
struct Tree { let left: [Tree]; func all() -> some P { if let one = left.first { return one.all() }; return left.count } }
print(m().told().told, n(true).told().told, sum([1, 2]).told, deep(2).told, Tree(left: [Tree(left: [])]).all().told)
