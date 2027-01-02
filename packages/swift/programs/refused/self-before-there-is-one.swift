// `Self` of a class where there is nobody yet whose class it could be, and within closures and other types
struct Box<T> {}
protocol Of<T> { associatedtype T }
struct Mine<T>: Of {}
protocol P { func p() -> [Self] }
protocol PQ { var q: Self? { get } }
protocol PR { func r() -> Self }
protocol PS { func s(_ x: [Self]) }
class A {
    struct Inner {}
    static let z = 1
    static func give() -> Int { 1 }
    let a1 = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    var a2 = Self.give() // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    lazy var a3 = Self.z
    static let a4 = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    static var a5 = Self.give() // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    let a6 = { Self.z } // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    let a7: Int = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    var a8: Int { Self.z }
    func b1(_ x: Int = Self.z) {} // refused: covariant 'Self' type cannot be referenced from a default argument expression
    init(b2: Int = Self.z) {} // refused: covariant 'Self' type cannot be referenced from a default argument expression
    init() {}
    func b3(_ x: () -> Int = { Self.z }) {} // refused: covariant 'Self' type cannot be referenced from a default argument expression
    func b4() { func c(_ x: Int = Self.z) {}; c() }
    func c1(_ f: [(Self) -> Void]) {}
    func c2(_ f: ((Self) -> Void)?) {}
    func c3(_ f: ([Self]) -> Void) {}
    func c4(_ f: (Self) -> [Self]) {}
    func c5(_ f: Box<(Self) -> Void>) {}
    func c6(_ f: (Int, (Self) -> Void)) {}
    func c7(_ f: @escaping @Sendable (Self?) async -> Void) {}
    func c8(_ f: Self...) {} // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    func c9(_ f: inout Self) {} // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    func d1() -> Self! { self }
    func d2() -> (Self) { self }
    func d3() -> (Self) -> Void { { _ in } } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func d4() -> ((Self) -> Void)? { nil } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func d5() -> Inner { Inner() }
    func d6() -> Self.Inner { Inner() } // refused: 'Inner' is not a member type of type 'Self'
    func d7() -> some Of<Self> { Mine<Self>() } // refused: function with opaque return type cannot return the covariant 'Self' type of a class
    func d8() -> any Of<Self> { Mine<Self>() } // refused: covariant 'Self' or 'Self?' can only appear at the top level of method result type
    func d9(_ x: some Of<Self>) {} // refused
    func e1(_ x: any Of<Self>) {} // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    func e2(_ x: Self.Inner) {} // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    func e3(_ x: Self.Type) {} // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    func e4<T: Of>(_ x: T) where T.T == Self {} // refused: no type for 'T.T' can satisfy both 'T.T : A' and 'T.T == Self'
    func e5<T: Of<Self>>(_ x: T) {} // refused: no type for 'T.T' can satisfy both 'T.T : A' and 'T.T == Self'
    func e6<T>(_ x: T, _ f: (T, Self) -> T) {}
    var f1: (Self) -> Void { { _ in } } // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    var f2: (Self) -> Void = { _ in } // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    var f3: ((Self) -> Void)? // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    var f4: Self.Type { Self.self } // refused: covariant 'Self' or 'Self?' can only appear at the top level of property type
    var f5: Self! { self }
    weak var f6: Self? // refused: stored property cannot have covariant 'Self' type
    private(set) var f7: [Self] = [] // refused: stored property cannot have covariant 'Self' type
    typealias G1 = (Self) -> Void // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    typealias G2 = [Self] // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    typealias G3 = Self.Inner // refused: covariant 'Self' or 'Self?' can only appear as the type of a property, subscript or method result; did you mean 'A'?
    subscript(h1 f: (Self) -> Void) -> Int { 1 }
    subscript(h2 i: Int) -> (Self) -> Void { { _ in } } // refused: covariant 'Self' or 'Self?' can only appear at the top level of subscript element type
    subscript(h3 i: Int = Self.z) -> Int { 1 } // refused: covariant 'Self' type cannot be referenced from a default argument expression
}
final class F {
    static let z = 1
    let a1 = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    lazy var a3 = Self.z
    static let a4 = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    func b1(_ x: Int = Self.z) {} // refused: covariant 'Self' type cannot be referenced from a default argument expression
    func c3(_ f: (Self) -> Void) {}
}
actor C {
    static let z = 1
    let a1 = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    func b1(_ x: Int = Self.z) {} // refused: covariant 'Self' type cannot be referenced from a default argument expression
}
struct S { static let z = 1; let a1 = Self.z; func b1(_ x: Int = Self.z) {} }
extension A {
    static let y1 = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    func y2(_ x: Int = Self.z) {} // refused: covariant 'Self' type cannot be referenced from a default argument expression
}
class KP: P { func p() -> [KP] { [] } } // refused: protocol 'P' requirement 'p()' cannot be satisfied by a non-final class ('KP') because it uses 'Self' in a non-parameter, non-result type position
class KQ: PQ { var q: KQ? { nil } } // refused: property 'q' in non-final class 'KQ' must specify type 'Self' to conform to protocol 'PQ'
class KR: PR { func r() -> KR { self } } // refused: method 'r()' in non-final class 'KR' must return 'Self' to conform to protocol 'PR'
class KS: PS { func s(_ x: [KS]) {} }
