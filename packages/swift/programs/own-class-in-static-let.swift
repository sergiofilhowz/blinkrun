// The first value of a `static let` has no `self`, but what it takes from a class above is asked of the class it is written in.
class A { required init(_ s: String) {}; static func of(_ s: String) -> Self { Self(s) }; class func made(_ s: String) -> Self { Self(s) } }
class B: A {
    static let one: B = of("x"), two: B = made("x"), three: B = B.of("x"), four = of("y")
    static var five: B { of("x") }
    class func six() -> Self { of("x") }
}
class C: A {
    static let one: C = { of("x") }(), all = [of("1"), made("2")], pair = (of("a"), 1), held: [C] = ["a", "b"].map { of($0) }
    class D: A { static let one = of("e"); static let other = two; class var two: Self { of("2") } }
}
class E<T>: A { class var one: E<T> { of("x") } }
print(type(of: B.one), type(of: B.two), type(of: B.three), type(of: B.four), type(of: B.five), type(of: B.six()))
print(type(of: C.one), type(of: C.all[0]), type(of: C.all[1]), type(of: C.pair.0), type(of: C.held[1]), type(of: C.D.one), type(of: C.D.other), type(of: E<Int>.one))
class F { class var name: String { "F" }; class func say() -> String { "\(self) \(name)" } }
class G: F { override class var name: String { "G" }; static let said = say(), its = name, late = { say() } }
print(G.said, G.its, G.late())
