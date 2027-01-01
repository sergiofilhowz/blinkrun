// How near an answer has to be to what is asked for
import Foundation
protocol A0 { func c(_ f: @escaping () -> Void) }
struct A1: A0 { func c(_ f: () -> Void) {} }
protocol B0 { func c(_ f: () -> Void) }
struct B1: B0 { func c(_ f: @escaping () -> Void) {} } // refused
protocol C0 { func o() -> Int? ; func p(_ x: Int?); var q: Int? { get }; func r(_ x: Int!) }
struct C1: C0 { func o() -> Int! { 1 }; func p(_ x: Int!) {}; var q: Int! { 1 }; func r(_ x: Int?) {} } // refused
protocol D0 { func c(_ f: () -> Int); func d(_ f: @Sendable () -> Int); func e(_ f: @MainActor () -> Int) }
struct D1: D0 { func c(_ f: @autoclosure () -> Int) {}; func d(_ f: @Sendable () -> Int) {}; func e(_ f: @MainActor () -> Int) {} }
struct D2: D0 { func c(_ f: () -> Int) {}; func d(_ f: () -> Int) {}; func e(_ f: @MainActor () -> Int) {} }
struct D3: D0 { func c(_ f: () -> Int) {}; func d(_ f: @Sendable () -> Int) {}; func e(_ f: () -> Int) {} } // refused
protocol E0 { var v: Int { get set }; subscript(i: Int) -> Int { get set } }
struct E1: E0 { private(set) var v: Int; subscript(i: Int) -> Int { get { 1 } set {} } } // refused
struct E2: E0 { var v: Int; subscript(i: Int) -> Int { 1 } } // refused
struct E3: E0 { @Lazy var v: Int = 1; subscript(i: Int) -> Int { get { 1 } nonmutating set {} } }
@propertyWrapper struct Lazy<T> { var wrappedValue: T }
struct E4: E0 { lazy var v = 1; subscript(i: Int) -> Int { get { 1 } set {} } } // refused
struct E5: E0 { var v: Int { mutating get { 1 } set {} }; subscript(i: Int) -> Int { get { 1 } set {} } } // refused
struct E6: E0 { weak var w: AnyObject?; var v = 1 { didSet {} }; subscript(i: Int) -> Int { get { 1 } set {} } }
protocol F0 { func f() -> Self; static func make() -> Self }
class F1: F0 { func f() -> F1 { self }; class func make() -> Self { fatalError() } } // refused
final class F2: F0 { func f() -> F2 { self }; static func make() -> F2 { F2() } }
class F3: F0 { func f() -> Self { self }; class func make() -> F3 { F3() } } // refused
struct F4: F0 { func f() -> F4 { self }; static func make() -> Self { F4() } }
protocol G0 { func g() }
extension G0 where Self: AnyObject { func g() {} }
struct G1: G0 {} // refused
class G2: G0 {}
extension G0 where Self: Equatable { func g() {} }
struct G3: G0, Equatable {}
struct G4<T> {}
extension G4: Equatable where T: Equatable { static func == (a: Self, b: Self) -> Bool { true } }
extension G4: G0 {} // refused
struct G5<T> {}
extension G5 where T: Equatable { func g() {} }
extension G5: G0 where T: Hashable {}
struct G6<T> {}
extension G6 where T: Hashable { func g() {} }
extension G6: G0 where T: Equatable {} // refused
class H0 { func g() {}; required init() {}; var v = 1; subscript(i: Int) -> Int { get { 1 } set {} } }
class H1: H0, G0, E0 {}
protocol I0 { init() }
class I1: H0, I0 {}
class I2: I0 {} // refused
final class I3: I0 {}
class I4: I0 { required init() {} }
class I5: NSObject, I0 {} // refused
struct I6: I0 { var a = 1 }
struct I7: I0 { var a: Int } // refused
enum I8: I0 { case a } // refused
actor I9: I0 {}
protocol J0 { associatedtype X = Int; associatedtype Y: Collection where Y.Element == X; var y: Y { get } }
struct J1: J0 { var y: [Int] }
struct J2: J0 { var y: [String] }
struct J3: J0 { typealias X = String; var y: [String] }
struct J4: J0 { var y: Int } // refused
protocol K0: J0 where X == Int { func k(_ x: X) }
struct K1: K0 { var y = [1]; func k(_ x: Int) {} }
struct K2: K0 { typealias X = String; var y = ["1"]; func k(_ x: String) {} } // refused
protocol L0 { func l(_ x: some Equatable) -> Int; func m<T: L0>(_ t: T) -> T.Type }
struct L1: L0 { func l<E: Equatable>(_ x: E) -> Int { 1 }; func m<T: L0>(_ t: T) -> T.Type { T.self } }
struct L2: L0 { func l<E>(_ x: E) -> Int { 1 }; func m<T>(_ t: T) -> T.Type { T.self } }
struct L3: L0 { func l(_ x: Any) -> Int { 1 }; func m<T>(_ t: T) -> T.Type { T.self } } // refused
struct M1: Equatable { @Lazy var n: Int = 1 } // refused
struct M2: Codable { @Lazy var n: Int = 1 } // refused
struct M3: Codable { var n = 1; var x: () -> Void = {}; enum CodingKeys: CodingKey { case n } }
struct M4: Codable { var n = 1; var x: () -> Void; enum CodingKeys: CodingKey { case n } } // refused
struct M5: Codable { var n = 1; var x: Int?; enum CodingKeys: CodingKey { case n } }
struct M6: Codable { var n = 1; let x: Int?; enum CodingKeys: CodingKey { case n } } // refused
struct M7: Codable { var n = 1; enum CodingKeys: CodingKey { case n, z } } // refused
struct M8: Encodable { var n: [any Equatable] } // refused
struct M9: Equatable { var n: (Int, Int) } // refused
struct N1: Equatable { var n: [M4] } // refused
struct N2: Equatable { var c: () -> Void { {} }; lazy var z = 1 }
enum N3: Hashable { case a(Int), b(M4) } // refused
struct N4<T>: Equatable { var t: T } // refused
struct N5<T> { var t: T }
extension N5: Equatable where T: Equatable {}
extension N5: Hashable where T: Equatable {} // refused
struct N6: Hashable { weak var w: NSObject?; unowned var u: NSObject }
class N7: Codable { var x = 1 }
class N8: N7 { var y: NSObject? }
struct N9: Codable { var d: Date, u: URL?, x: [String: Data], s: Set<UUID>, r: Range<Int>, o: Int?? }
