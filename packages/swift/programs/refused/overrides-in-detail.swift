// How near the two have to be, and who sees them
class A { func a() async {}; func b() async throws {}; func c() {}; var x: A { self }; var y: A { get { self } set {} }; var z: Int { 1 }; private(set) var q = 1; func s() -> Self { self }; func cl(_ f: (A) -> Void) {}; func cr() -> () -> A { { self } }; func pr(_ x: any P) {}; func rp() -> any P { self }; func t(_ x: (A, Int)) {}; func rt() -> (A, Int) { (self, 1) }; func n(_ x: [A]) {}; func two(_ x: Int) {}; func two(_ x: String) {}; func mt(_ t: A.Type) {}; func io(_ x: inout A) {}; func vr(_ x: Int...) {}; lazy var lz = 1; static let sl = 1; func d(_ a: Int, b: Int = 2) {}; func te() throws(E) {} ; func oo() -> A?? { nil }; func op(_ f: (() -> Void)?) {} }
protocol P: AnyObject {}
extension A: P {}
struct E: Error {}
class B1: A { override func a() {} } // refused
class B2: A { override func b() {} } // refused
class B3: A { override func b() async {} }
class B4: A { func a() {} }
class B5: A { func c() async {} }
class B6: A { var x: Int { 1 } } // refused
class B7: A { override var x: Int { 1 } } // refused
class B8: A { override var y: B8 { get { self } set {} } } // refused
class B9: A { override var x: B9 { get { self } set {} } }
class C1: A { var z = 1 } // refused
class C2: A { override var q: Int { 2 } }
class C3: A { override func s() -> C3 { self } } // refused
class C4: A { func s() -> C4 { self } } // refused
class C5: A { override func cl(_ f: (C5) -> Void) {} }
class C6: A { override func cr() -> () -> C6 { { self } } }
class C7: A { override func pr(_ x: AnyObject) {} } // refused
class C8: A { override func rp() -> A { self } } // refused
class C9: A { override func t(_ x: (A?, Int)) {} }
class D1: A { override func rt() -> (D1, Int) { (self, 1) } }
class D2: A { override func n(_ x: [A?]) {} } // refused
class D3: A { override func two(_ x: Int) {} }
class D4: A { func two(_ x: Double) {} }
class D5: A { func two(_ x: Int?) {} } // refused
class D6: A { override func mt(_ t: AnyObject.Type) {} } // refused
class D7: A { override func io(_ x: inout A?) {} } // refused
class D8: A { override func vr(_ x: [Int]) {} } // refused
class D9: A { override var lz: Int { get { 1 } set {} } }
class E1: A { override class var sl: Int { 1 } } // refused
class E2: A { static let sl = 2 } // refused
class E3: A { override func d(_ a: Int, b: Int) {} }
class E4: A { override func d(_ a: Int) {} } // refused
class E5: A { override func te() throws {} } // refused
class E6: A { override func oo() -> A { self } } // refused
class E7: A { override func op(_ f: @escaping () -> Void) {} } // refused
class E8: A { override func d(_ a: Int, c: Int) {} } // refused
open class O1 { public init() {}; open func f() {}; public func g() {}; func h() {}; open var v: Int { 1 } }
public class O2: O1 { override func f() {} } // refused
public class O3: O1 { override public func f() {}; override func h() {}; override var v: Int { 1 } } // refused
class O4: O1 { override func f() {}; override func g() {} }
private class O5: O1 { override func f() {} }
class O6: O1 { override fileprivate func h() {} } // refused
class N1 {}
class N2: N1 { init() {} } // refused
class N3: N1 { override init() {} }
class N4 { convenience init(a: Int) { self.init() } }
class N5: N4 { init() {}; init(a: Int) { super.init() } } // refused
class N6 { var a: Int; init(a: Int) { self.a = a } }
class N7: N6 { init() { super.init(a: 1) } }
class N8: N7 { init(a: Int) { super.init() } }
class N9: N7 { override init() { super.init() } }
class M1 { let a: Int; init?(_ a: Int) { return nil } }
class M2: M1 { override init(_ a: Int) { super.init(a)! } }
class M3: N6 { override init?(a: Int) { nil } } // refused
class M4 { required init() {}; required convenience init(x: Int) { self.init() } }
class M5: M4 { init(y: Int) { super.init() }; required init() {} }
class M6: M4 { required init() {} }
class M7: M4 { required init() {}; required init(x: Int) {} }
class M8: M4 { init(y: Int) { super.init() }; required init() {}; convenience init(x: Int) { self.init() } } // refused
class G<T> { func f(_ x: T) {}; func g<U>(_ u: U, _ t: T) {}; func h<U: Equatable>(_ u: U) {}; func k() {}; init(_ t: T) {} }
class G1<T>: G<[T]> { override func f(_ x: [T]) {}; override func g<V>(_ u: V, _ t: [T]) {}; override func h<V: Hashable>(_ u: V) {}; override init(_ t: [T]) { super.init(t) } } // refused
class G2: G<Int> { override func h<V>(_ u: V) {}; func k<T>(_ t: T) {} }
class G3: G<Int> { override func g(_ u: Int, _ t: Int) {} } // refused
class G4: G<Int> { func g(_ u: Int, _ t: Int) {}; func h<V: Hashable>(_ u: V) {} }
actor Ac { func f() {} }
enum En { override func f() {}; func g() {} } // refused
protocol Pr { override func f(); func g() } // refused
override func top() {} // refused
final class Fi { final func f() {}; class func g() {} }
struct St { class func g() {}; final func f() {} } // refused
