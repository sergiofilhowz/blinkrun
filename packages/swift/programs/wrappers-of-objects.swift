// What a wrapper has for the object that it is in, for the variable and for its `$x`
@propertyWrapper struct Both<V> {
    var held: V; var log = 0
    @available(*, unavailable) var wrappedValue: V { get { fatalError() } set { fatalError() } }
    @available(*, unavailable) var projectedValue: [V] { get { fatalError() } set { fatalError() } }
    init(wrappedValue: V) { held = wrappedValue }
    static subscript<T: Own>(_enclosingInstance me: T, wrapped w: ReferenceWritableKeyPath<T, V>, storage s: ReferenceWritableKeyPath<T, Self>) -> V {
        get { me.told.append("get"); return me[keyPath: s].held }
        set { me.told.append("set"); me[keyPath: s].held = newValue }
    }
    static subscript<T: Own>(_enclosingInstance me: T, projected w: ReferenceWritableKeyPath<T, [V]>, storage s: ReferenceWritableKeyPath<T, Self>) -> [V] {
        get { me.told.append("$get"); return [me[keyPath: s].held] }
        set { me.told.append("$set"); me[keyPath: s].held = newValue[0] }
    }
}
@propertyWrapper struct OnlyProjected {
    var wrappedValue = 1
    var projectedValue: String { "own" }
    static subscript<T: Own>(_enclosingInstance me: T, projected w: KeyPath<T, String>, storage s: KeyPath<T, Self>) -> String { "\(type(of: me)) \(me[keyPath: s].wrappedValue)" }
}
@propertyWrapper struct OnlyWrapped {
    var held = 1
    @available(*, unavailable) var wrappedValue: Int { get { 0 } set {} }
    var projectedValue: String { "own \(held)" }
    static subscript<T: Own>(_enclosingInstance me: T, wrapped w: KeyPath<T, Int>, storage s: ReferenceWritableKeyPath<T, Self>) -> Int { get { me[keyPath: s].held } set { me[keyPath: s].held = newValue * 2 } }
}
class Own { var told: [String] = [] }
class M: Own { @Both var n = 1; @OnlyProjected var p; @OnlyWrapped var w: Int; func within() { $n = [n + 1]; w = 5; p = 9; print($n, n, $p, p, $w, w) } }
final class N: M { @Both var mine = "a" }
let m = N(); m.within(); print(m.told); m.told = []
m.$n = [7, 8]; m.$n[0] += 1; print(m.n, m.$n, m.told); m.told = []
m.mine += "b"; m.$mine.append("c"); print(m.mine, m.$mine, m.$p, m.told)
let k: ReferenceWritableKeyPath<N, [Int]> = \.$n; m[keyPath: k] = [3]; print(m[keyPath: \.$n], m[keyPath: \N.n])
struct S { @OnlyProjected var p }
print(S().$p, S().p)
