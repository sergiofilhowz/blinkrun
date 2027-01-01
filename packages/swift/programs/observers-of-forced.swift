// `oldValue` and `newValue` of what is declared with `!` are optionals that are forced where asked
struct Name {
    private(set) var n: String! { didSet { [1].forEach { _ in told(oldValue, n) }; let o = oldValue; print(type(of: o)) } }
    func told(_ a: String?, _ b: String) { print(a as Any, b) }
    mutating func set() { n = "a"; n = "b" }
}
final class State<T> {
    var n: T! { willSet { will(newValue, n) } didSet { did(oldState: oldValue, newState: n) } }
    func will(_ a: T, _ b: T) { print(a, b) }
    func did(oldState a: T?, newState b: T) { print(a as Any, b) }
    init(_ t: T) { n = t }
}
class Finish {
    var done: ((Int) -> Void)?
    func done(_ x: Int) { done?(x) }
    var n = 0
    func n(_ a: Int) -> Int { a }
}
func observersOfForced() {
    var s = Name()
    s.set()
    State(1).n = 3
    let m = Finish()
    m.done = { print($0) }
    m.done(3)
    m.n = 4
    let k: (Int) -> Int = m.n
    print(m.n, m.n(5), k(2))
}
observersOfForced()
