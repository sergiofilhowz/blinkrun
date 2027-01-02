// Where a class may say `Self` in what it declares
struct Box<T> {}
class A {
    func a1() -> Self { self }
    func a2() -> Self? { self }
    func a3() -> [Self] { [self] } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func a5() -> (Self, Int) { (self, 1) } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func a6() -> () -> Self { { self } } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func a8() -> [String: Self] { [:] } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func b1(_ x: Self) {} // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    func b3(_ x: [Self]) {} // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    var d1: Self { self }
    var d2: Self? { self }
    var d3: [Self] { [self] } // refused: covariant 'Self' or 'Self?' can only appear at the top level of property type
    static func f2() -> [Self] { [] } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    class func f3() async throws -> [Self] { [] } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func g3() { let f: (Self) -> [Self] = { [$0] }; _ = f }
}
struct S { func a() -> [Self] { [self] }; func b(_ x: Self) {}; static let c: [Self] = []; typealias H = Self }
enum E { case a; func a() -> [Self] { [self] }; var x: [Self] { [] } }
