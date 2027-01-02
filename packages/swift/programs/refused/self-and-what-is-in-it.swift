// What belongs to the `Self` of a class, `some P` of it, and what protocols ask of a class that isn't final
import Combine
import Observation

struct Box<T> { init(_ x: T) {} }
@propertyWrapper struct W<T> { var wrappedValue: T }
class A: ObservableObject {
    struct Inner {}
    typealias Al = Int
    static let z = 1
    var p1: Self.Inner { Inner() } // refused: 'Inner' is not a member type of type 'Self'
    let p2: Self.Inner = Inner() // refused: 'Inner' is not a member type of type 'Self'
    func p3() -> Self.Al { 1 } // refused: 'Al' is not a member type of type 'Self'
    func p4() -> Self.Al? { 1 } // refused: 'Al' is not a member type of type 'Self'
    func p5() -> [Self.Al] { [1] } // refused: 'Al' is not a member type of type 'Self'
    func p6() { let x: Self.Inner = Inner(); _ = x } // refused: 'Inner' is not a member type of type 'Self'
    func p7() { let x: Self.Al = 1; _ = x } // refused: 'Al' is not a member type of type 'Self'
    func p8() { let x = Self.Inner(); _ = x }
    func p9() { let x = [Self.Inner](); _ = x }
    func q1() { let f = { (x: Self.Al) -> Self.Al in x }; _ = f } // refused: 'Al' is not a member type of type 'Self'
    func q2<T>(_ x: T) where T == Self.Al {} // refused: 'Al' is not a member type of type 'Self'
    func q3(_ x: (Self.Al) -> Void) {} // refused: 'Al' is not a member type of type 'Self'
    func q4() { func g(_ x: Self.Al) -> Self.Inner { Inner() }; _ = g } // refused: 'Al' is not a member type of type 'Self'
    subscript(q5 i: Int) -> Self.Al { 1 } // refused: 'Al' is not a member type of type 'Self'
    @W var r1 = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    @Published var r2 = Self.z // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    func r3(_ x: Int = { Self.z }()) {} // refused: covariant 'Self' type cannot be referenced from a default argument expression
    var r4 = 1 { didSet { _ = Self.z } }
    static let r5: Int = { Self.z }() // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    let r6 = MemoryLayout<Self>.size // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    let r7 = "\(Self.z)" // refused: covariant 'Self' type cannot be referenced from a stored property initializer
    lazy var r8: Int = { Self.z }()
    lazy var r9 = [Self]() // refused: stored property cannot have covariant 'Self' type
    var s1: Int = { () -> Int in class N { static let z = 1; func y() -> Int { Self.z } }; return 1 }()
    let s2 = { (x: Self) in } // refused: stored property cannot have covariant 'Self' type
    func s3(_ x: Any = Self.self) {} // refused: covariant 'Self' type cannot be referenced from a default argument expression
}
protocol Shown {}
extension Array: Shown {}
extension Box: Shown {}
class V: Shown {
    required init() {}
    func t1() -> some Shown { self }
    var t2: some Shown { self }
    func t3() -> any Shown { self }
    func t4() -> some Shown { self as V }
    func t5() -> some Shown { let s = self; return s }
    func t6() -> some Shown { V() }
    func t7() -> some Shown { Self() } // refused: function with opaque return type cannot return the covariant 'Self' type of a class
    func t8() -> some Shown { [self] }
    func t9() -> some Shown { Box(self) }
    static func u1() -> some Shown { Self() } // refused: function with opaque return type cannot return the covariant 'Self' type of a class
    subscript(u2 i: Int) -> some Shown { self }
    func u3() { func f() -> some Shown { self }; _ = f }
    func u4() -> some Shown { Box(Self.self) } // refused: function with opaque return type cannot return the covariant 'Self' type of a class
    func u5() -> some Shown { Box({ self }) }
    func u6() -> (some Shown)? { Optional(self) }
}
final class VF: Shown { func t1() -> some Shown { self } }
actor VA: Shown { func t1() -> some Shown { self } }
extension Shown { func all() -> some Shown { self } }
class VS: Shown { func t1() -> some Shown { all() } }
@Observable class O { static let z = 1; var a = Self.z } // refused: covariant 'Self' type cannot be referenced from a stored property initializer
protocol PT { subscript(i: Int) -> Self { get } }
class KT: PT { subscript(i: Int) -> KT { self } } // refused: subscript 'subscript(_:)' in non-final class 'KT' must return 'Self' to conform to protocol 'PT'
protocol PU { static func u() -> Self? }
class KU: PU { static func u() -> KU? { nil } } // refused: method 'u()' in non-final class 'KU' must return 'Self' to conform to protocol 'PU'
protocol PV { static var shared: Self { get } }
class KV: PV { static let shared = KV() } // refused: property 'shared' in non-final class 'KV' must specify type 'Self' to conform to protocol 'PV'
protocol PW { var all: [Self] { get } }
class KW: PW { var all: [KW] { [] } } // refused: protocol 'PW' requirement 'all' cannot be satisfied by a non-final class ('KW') because it uses 'Self' in a non-parameter, non-result type position
protocol PX { func x(_ f: (Self) -> Void) }
class KX: PX { func x(_ f: (KX) -> Void) {} } // refused: protocol 'PX' requirement 'x' cannot be satisfied by a non-final class ('KX') because it uses 'Self' in a non-parameter, non-result type position
protocol PY { func y() -> (Self) -> Void }
class KY: PY { func y() -> (KY) -> Void { { _ in } } }
