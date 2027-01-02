// Where a class may say `Self` in what it declares, as Apple's compiler has it: what is given to a function in a parameter doesn't count
struct Box<T> {}
protocol P { func p() -> [Self]; var q: Self? { get }; func r(_ x: Self) }
protocol G { associatedtype T; func t() -> T }
class A {
    func a1() -> Self { self }
    func a2() -> Self? { self }
    func a3() -> [Self] { [self] } // refused
    func a4() -> Box<Self> { Box() } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func a5() -> (Self, Int) { (self, 1) } // refused
    func a6() -> () -> Self { { self } } // refused
    func a7() -> Self?? { self } // refused
    func a8() -> [String: Self] { [:] } // refused
    func a9() -> Self.Type { Self.self } // refused
    func b1(_ x: Self) {} // refused
    func b2(_ x: Self?) {} // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    func b3(_ x: [Self]) {} // refused
    func b4(_ f: (Self) -> Void) {}
    func b5(_ f: () -> Self) {}
    init(c1: Self) {} // refused
    init() {}
    var d1: Self { self }
    var d2: Self? { self }
    var d3: [Self] { [self] } // refused: covariant 'Self' or 'Self?' can only appear at the top level of property type
    var d4: Self { get { self } set {} } // refused: mutable property cannot have covariant 'Self' type
    var d5: Self? // refused
    let d6: Self? = nil // refused: stored property cannot have covariant 'Self' type
    lazy var d7: Self = self // refused
    static var d8: Self { get { fatalError() } }
    static let d9: [Self] = [] // refused
    subscript(e1 i: Int) -> Self { self }
    subscript(e2 i: Int) -> Self? { self }
    subscript(e3 i: Int) -> [Self] { [self] } // refused: covariant 'Self' or 'Self?' can only appear at the top level of subscript element type
    subscript(e4 i: Int) -> Self { get { self } set {} } // refused: mutable subscript cannot have covariant 'Self' type
    subscript(e5 i: Self) -> Int { 1 } // refused
    static func f1() -> Self { fatalError() }
    static func f2() -> [Self] { [] } // refused
    class func f3() async throws -> [Self] { [] } // refused
    func g1() { let x: [Self] = [self as! Self]; _ = x; func f(_ s: Self) -> [Self] { [s] }; _ = f }
    func g2<T: P>(_ t: T) where T == Self {} // refused: no type for 'T' can satisfy both 'T : A' and 'T == Self'
    func g3() { let f: (Self) -> [Self] = { [$0] }; _ = f }
    typealias H = Self // refused
}
extension A {
    func h1() -> [Self] { [self] } // refused
    func h2(_ x: Self) {} // refused
    var h3: Self { self }
}
final class F {
    func a3() -> [Self] { [self] } // refused
    func b1(_ x: Self) {} // refused
    var d5: Self? // refused
    static let d6: [Self] = [] // refused
    subscript(i: Self) -> [Self] { [] } // refused
}
struct S { func a() -> [Self] { [self] }; func b(_ x: Self) {}; static let c: [Self] = []; typealias H = Self }
enum E { case a; func a() -> [Self] { [self] }; var x: [Self] { [] } }
actor C { func a() -> [Self] { [self] }; func b(_ x: Self) {} } // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'C'?
class K: P { func p() -> [K] { [] }; var q: K? { nil }; func r(_ x: K) {} } // refused: property 'q' in non-final class 'K' must specify type 'Self' to conform to protocol 'P'
