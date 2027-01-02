// What Apple's Swift gives an object of a class that isn't below NSObject, for who has it as an `AnyObject`
import Foundation
class A {}
class B: A { @objc func mine() {} }
class N: NSObject {}
class E: Equatable, CustomStringConvertible {
    let n: Int; init(_ n: Int) { self.n = n }
    static func == (a: E, b: E) -> Bool { a.n == b.n }
    var description: String { "E \(n)" }
}
final class F: E {}
final class H: Hashable, CustomDebugStringConvertible {
    let n: Int; init(_ n: Int) { self.n = n }
    static func == (a: H, b: H) -> Bool { a.n == b.n }
    func hash(into h: inout Hasher) { h.combine(n) }
    var debugDescription: String { "H! \(n)" }
}
func name(_ c: AnyClass??) -> String { c.flatMap { $0 }.map { NSStringFromClass($0).components(separatedBy: ".").last! } ?? "nil" }
func test() {
    let b: AnyObject = B()
    print("super", name((B.self as AnyClass).superclass()), name((A.self as AnyClass).superclass()), name(b.superclass))
    print("kind", b.isKind(of: A.self), b.isKind(of: N.self), b.isMember(of: A.self), b.isMember(of: B.self), (B.self as AnyClass).isSubclass(of: A.self), (A.self as AnyClass).isSubclass(of: B.self))
    print("equal", b.isEqual(b), b.isEqual(A()), b.isEqual(nil), b.isProxy())
    print("hash", b.hash == nil, b.hash == ObjectIdentifier(b).hashValue, b.hash == Int(bitPattern: Unmanaged.passUnretained(b).toOpaque()))
    print("text", b.description?.hasSuffix(".B") as Any, b.debugDescription?.hasSuffix(".B") as Any)
    print("responds", b.responds(to: NSSelectorFromString("description")), b.responds(to: NSSelectorFromString("other")), b.responds(to: NSSelectorFromString("mine")))
    let e: AnyObject = E(1), h: AnyObject = H(1)
    print("equatable", e.isEqual(E(1)), e.isEqual(E(2)), e.isEqual(F(1)), F(1).isEqualTo(e), e.isEqual(h), e.isEqual(nil))
    print(e.hash == Int(bitPattern: Unmanaged.passUnretained(e).toOpaque()), e.hash.map { $0 < 100 ? $0 : -1 } as Any, e.description as Any, e.debugDescription as Any)
    print("hashable", h.isEqual(H(1)), h.isEqual(H(2)), h.hash == H(1).hashValue, h.description as Any, h.debugDescription as Any)
    print("sets", NSSet(array: [H(1), H(1), H(2)]).count, NSArray(array: [E(1), E(2)]).index(of: E(2)))
}
extension E { func isEqualTo(_ o: AnyObject) -> Bool { (self as AnyObject).isEqual(o) } }
test()
