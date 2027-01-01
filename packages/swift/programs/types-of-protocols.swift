// `P.Protocol` and `any P.Type` as what tells functions of one name apart
protocol N { var n: Int { get } }
protocol At: N { var at: String { get } }
protocol Nm: N { var nm: String { get } }
extension N {
    func asP(_: N.Protocol) -> N { return self }
    func asP(_: At.Protocol) -> At? { return self as? At }
    func asP(_: Nm.Protocol) -> Nm? { return self as? Nm }
}
struct A: At { var n = 1; var at = "at" }
func f(_ x: some N) { if let a = x.asP(At.self) { print(a.at) }; if let b = x.asP(Nm.self) { print(b.nm) } else { print("none") }; print(x.asP(N.self).n) }
f(A())
let k: N.Protocol = N.self
print(k)
protocol M { var n: Int { get } }
protocol Bt: M { var at: String { get } }
struct S: M { var n = 1
    func asP(_: M.Protocol) -> M { return self } }
extension M { func asP(_: Bt.Protocol) -> Bt? { return self as? Bt } }
struct Ab: Bt { var n = 1; var at = "at" }
func ask(_ x: S) { if let a = x.asP(Bt.self) { print(a.at) } else { print("none") }; print(x.asP(M.self).n) }
ask(S())
func ty(_ t: any M.Type) { print(t) }
let t: any Bt.Type = Ab.self
ty(t); ty(Ab.self)
