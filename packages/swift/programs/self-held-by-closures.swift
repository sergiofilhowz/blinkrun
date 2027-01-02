// `Self` in a closure, and in what `??` and `&&` put off, is the class that the object is of.
class Base {
    class var n: Int { 0 }
    class func named(_ k: String) -> Any? { nil }
    required init() {}
    let none: Int? = nil
    func direct() { let f = { Self.n }; print("direct", f(), Self.n, Self.self) }
    func weakly() { let f = { [weak self] in _ = self; return Self.n }; print("weakly", f()) }
    func put() { print("put off", none ?? Self.n, none ?? type(of: self).n, true && Self.n == 1, (none as Any?) ?? Self.named("x") as Any) }
    func made() { print("made", [1].map { _ in type(of: Self()) }, [1].map { _ in Self.init() is Sub }) }
    func local() { func inner() -> Int { Self.n }; print("local", inner(), { { Self.n }() }()) }
    final func generic<T>(_ t: T) { print("generic", [t].map { _ in Self.n }, none ?? Self.n) }
    class func fixed() { let none: Int? = nil; print("fixed", none ?? Self.n, none ?? n, [1].map { _ in Self.n }, [1].map { _ in self }) }
    lazy var later: () -> Int = { Self.n }
}
final class Sub: Base {
    override class var n: Int { 1 }
    override class func named(_ k: String) -> Any? { k }
}
final class Held: Base {
    func keep() -> () -> Int { { Self.n } }
    deinit { print("gone") }
}
func selfInClosures() {
    for one in [Base(), Sub()] {
        one.direct(); one.weakly(); one.put(); one.made(); one.local(); one.generic("x")
        print(one.later())
    }
    Base.fixed(); Sub.fixed()
    var held: Held? = Held()
    let f = held!.keep()
    held = nil
    print("let go of", f())
}
selfInClosures()
