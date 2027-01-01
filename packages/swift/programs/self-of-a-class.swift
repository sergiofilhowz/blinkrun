// What `Self` is: in a class what the object is, in a protocol's extension what it is known as where it is asked
protocol P { init(); func me() -> String }
extension P { var own: String { "\(Self.self) \(type(of: self))" }; func another() -> String { "\(type(of: Self()))" }; static var s: String { "\(Self.self) \(self)" }; func inner() -> String { [1].map { _ in "\(Self.self)" }[0] } ; func me() -> String { "\(Self.self)" } }
class B: P { required init() {}; var mine: String { "\(Self.self) \(type(of: self))" }; func make() -> Self { Self() }; static var t: String { "\(Self.self) \(self)" }; class func u() -> String { "\(Self.self)" } }
final class D: B {}
let b: B = D(), p: any P = D()
func g<T: P>(_ x: T) -> String { x.own + " " + T.s + " " + x.me() }
print(b.own, "|", b.another(), "|", type(of: b).s, "|", b.inner(), "|", b.me(), "|", p.own, "|", p.inner(), "|", p.me(), "|", g(b), "|", g(D()), "|", D().own)
print(b.mine, "|", type(of: b.make()), "|", type(of: b).t, "|", type(of: b).u(), "|", B.s, D.s, D.t)
