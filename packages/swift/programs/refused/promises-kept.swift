// What a protocol asks for and a type doesn't have
protocol Shape { associatedtype Body: Shape; var body: Body { get }; var name: String { get } }
extension Never: Shape { var body: Never { fatalError() }; var name: String { "" } }
struct B: Shape { var body: Never { fatalError() } } // refused
struct A: Shape { typealias Body = Never; var name = "" } // refused
struct Ok: Shape { var body: Never { fatalError() }; let name = "" }
protocol P1 { func f(_ x: Int); func g() -> Int; mutating func h(); static func s(); init(a: Int); var v: Int { get set }; subscript(i: Int) -> Int { get }; func t() throws; func u(); func w() async }
struct C1: P1 { func f(_ x: String) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} } // refused
struct C2: P1 { func f(_ x: Int) {}; func g() -> String { "" }; func h() {}; static func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} } // refused
struct C3: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; mutating func h() {}; func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() throws {}; func u() {}; func w() async {} } // refused
struct C4: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(b: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} } // refused
struct C5: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(a: Int) {}; let v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} } // refused
struct C6: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(a: Int) {}; var v: Int { 1 }; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} } // refused
struct C7: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(a: Int) {}; var v = 1; func t() {}; func u() {}; func w() {} } // refused
struct C8: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() throws {}; func w() {} } // refused
struct C9: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; mutating func u() {}; func w() {} } // refused
struct C10: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() async {}; func w() {} } // refused
struct C11: P1 { func f(x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} } // refused
struct C12: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; static func s() {}; init?(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} } // refused
class D1: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; class func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} } // refused
final class D2: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; class func s() {}; init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} }
class D3: P1 { func f(_ x: Int) {}; func g() -> Int { 1 }; func h() {}; class func s() {}; required init(a: Int) {}; var v = 1; subscript(i: Int) -> Int { i }; func t() {}; func u() {}; func w() {} }
class D4: D3 {}
protocol P2: P1 { func more() }
class D5: D3, P2 {} // refused
extension D4: P2 {} // refused
struct E1 {}
extension E1: Shape {} // refused
enum E2: Shape { case name; var body: Never { fatalError() } } // refused
protocol P3 { associatedtype T; func take(_ t: T) }
struct F1: P3 {} // refused
struct F2: P3 { func take(_ t: Int) {} }
struct F3: P3 { typealias T = String; func take(_ t: Int) {} } // refused
struct F4<T>: P3 { func take(_ t: T) {} }
struct F5<U>: P3 { func take(_ t: U) {} }
struct F6: P3 { func take<X>(_ t: X) {} } // refused
protocol P4 { associatedtype T: Hashable; func give() -> T }
struct No {}
struct G1: P4 { func give() -> No { No() } } // refused
struct G2: P4 { func give() -> some Hashable { 1 } }
struct G3: P4 { typealias T = No; func give() -> No { No() } } // refused
