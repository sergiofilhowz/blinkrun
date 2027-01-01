// A value that holds itself, and a protocol that refines itself
import Foundation

struct H1 { var b: I1 } // refused: value type 'H1' cannot have a stored property that recursively contains it
struct I1 { var a: H1 } // refused: value type 'I1' cannot have a stored property that recursively contains it
struct H2 { var b: H2? } // refused: value type 'H2' cannot have a stored property that recursively contains it
struct H3 { var b: [H3] }
struct H4 { var b: (Int, H4) } // refused: value type 'H4' cannot have a stored property that recursively contains it
enum J1 { case a(J1), b } // refused: recursive enum 'J1' is not marked 'indirect'
enum J2 { case a(K2) } // refused: recursive enum 'J2' is not marked 'indirect'
enum K2 { case b(J2), c } // refused: recursive enum 'K2' is not marked 'indirect'
indirect enum J3 { case a(J3), b }
enum J4 { indirect case a(J4); case b }
struct H5 { var e: J5 } // refused: value type 'H5' cannot have a stored property that recursively contains it
enum J5 { case a(H5), b } // refused: recursive enum 'J5' is not marked 'indirect'
// Neither of these holds itself, though one of them holds one that does.
struct H6 { var b: H1, c: () -> H6, d: [String: H6], e: H6.Type }
final class C7 { var next: C7?; var h: H7?; init() {} }
struct H7 { var c: C7?; static var one: H7? = nil; var all: H7? { nil } }
struct Box<T> { var one: T; var of: [T] }
struct H8 { var b: Box<H8> } // refused: value type 'H8' cannot have a stored property that recursively contains it
struct H9 { var b: Box<[H9]> }
protocol P2: P2 {} // refused
protocol P3: Q3 {}
protocol Q3: P3 {} // refused: protocol 'Q3' refines itself
class C1: D1 {} // refused: 'C1' inherits from itself
class D1: E1 {}
class E1: C1 {}
typealias A1 = B1 // refused: type alias 'A1' references itself
typealias B1 = A1
extension A1 {}
typealias A2 = A2.B // refused: type alias 'A2' references itself
extension A2 {}
