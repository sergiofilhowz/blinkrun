// A list of pairs with names and without has none; the first argument says those of `??`
final class Sealed { private(set) var p = 3; var m = 2; func path() -> ReferenceWritableKeyPath<Sealed, Int> { \.p } }
struct Quoted { var `self` = 4 }
func anyPath<R, V>(_ k: KeyPath<R, V>) { print(type(of: k)) }
func joinedNames() {
    let n = (x: 1, y: 2), m = (3, 4), d: [Int: (x: Int, y: Int)] = [:]
    print(type(of: [n, (3, 4)]), type(of: [(3, 4), n]), type(of: Bool.random() ? n : (3, 4)))
    print((d[1] ?? m).x, type(of: d[1] ?? (0, 0)), type(of: m as (Int, Int)? ?? (x: 1, y: 2)))
    anyPath(\Sealed.p); anyPath(\Sealed.m)
    print(type(of: Sealed().path()), Quoted().`self`, Quoted())
}
joinedNames()
