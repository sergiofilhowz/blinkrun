// `Self` in a class is the class of whoever was called: in a cast, in a pattern, and in closures and functions inside, which hold that
// class and not the object.
class A {
    class var word: String { "a" }
    required init() {}
    class func make(_ x: Any) -> Self? { x as? Self }
    class func force(_ x: Any) -> Self { x as! Self }
    class func sure(_ x: Any) -> String { x is Self ? "yes" : "no" }
    class func which(_ x: Any) -> String { switch x { case let s as Self: "one \(type(of: s))"; case is A: "another"; default: "none" } }
    class func each(_ all: [A]) -> Int { all.compactMap { $0 as? Self }.count }
    static func all(_ x: [A]) -> Int { x.filter { $0 is Self }.count }
    func same(_ x: A?) -> Bool { x as? Self != nil }
    func alike(_ x: A) -> Bool { guard let y = x as? Self else { return false }; return y === self || type(of: y) == type(of: self) }
    func fits() -> (A) -> Bool { { $0 is Self } }
    class func f() -> () -> String { { Self.word } }
    func g() -> () -> String { { Self.word } }
    class func h() -> () -> A { { Self() } }
    class func i() -> () -> String { { { "\(Self.self)" }() } }
}
class B: A { override class var word: String { "b" } }
class C<T>: B {
    override class var word: String { "c" }
    func k() -> () -> String { { [weak self] in "\(Self.word) \(self == nil)" } }
    func l() -> String { func one() -> String { Self.word }; return [1, 2].map { "\($0)\(Self.word)" }.joined() + one() }
    func auto(_ s: @autoclosure () -> String) -> String { s() }
    func m() -> String { auto(Self.word) }
    lazy var n = { Self.word }()
}
class D: C<Int> { override class var word: String { "d" } }
final class E: A { static func mine(_ x: Any) -> Bool { x is Self } }

func casts() {
    let a = A(), b = B(), d = D(), e = E(), all = [a, b, d, e]
    print(B.make(a) == nil, B.make(b) == nil, A.make(b) == nil, B.make(d) == nil, D.make(b) == nil, B.make(3) == nil)
    print(B.sure(a), B.sure(b), D.sure(b), A.sure(d), A.sure("x"))
    print(B.which(a), B.which(b), B.which(d), B.which(1), A.which(d))
    print(A.each(all), B.each(all), D.each(all), E.each(all), B.all(all), E.all(all), E.mine(a), E.mine(e))
    print(B.force(d) === d, a.same(b), b.same(a), b.same(nil), d.same(d))
    print(b.alike(a), b.alike(b), b.alike(B()), a.alike(b))
    print(a.fits()(b), b.fits()(a), b.fits()(d))
}
func closures() {
    print(B.f()(), B().g()(), type(of: B.h()()), B.i()())
    var d: D? = D()
    let k = d!.k()
    print(k(), d!.l(), d!.m(), d!.n)
    d = nil
    print(k())
}
casts()
closures()
