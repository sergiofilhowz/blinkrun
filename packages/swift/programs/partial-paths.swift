// Paths of which not all is known: what they lead to is an `Any`
// x
struct P { var x = 1; var y = "a" }

let paths: [PartialKeyPath<P>] = [\.x, \.y]
for p in paths { print(P()[keyPath: p]) }
let any: AnyKeyPath = \P.y
print(P()[keyPath: any] as Any)
@dynamicMemberLookup struct Case<R> { let r: R; subscript<V>(dynamicMember p: KeyPath<R, V>) -> V { r[keyPath: p] } }
func f(_ p: PartialKeyPath<Case<P>>) -> Any { Case(r: P())[keyPath: p] }
print(f(\.x))
func rest<C: ~Copyable>(_ c: borrowing C) {}
extension _AppendKeyPath { func twice<R, V>() -> Int where Self == KeyPath<R, V> { 2 } }
let whole: KeyPath<P, Int> = \.x
print(whole.twice())
