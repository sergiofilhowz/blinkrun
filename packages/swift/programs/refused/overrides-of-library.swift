// The same for the classes of the library, and for results, closures and what is asked of every class
import Foundation
class A { func o() -> A? { nil }; func e(_ x: A) {}; func p() -> A { self }; func t() throws {}; func c(_ f: () -> Void) {}; func d(_ f: @escaping () -> Void) {}; func i() -> Int? { 1 }; func w(_ x: Int = 1) {}; func s() -> Self { self }; func any() -> Any { 1 }; weak var del: A?; var opt: A? { nil }; var arr: [A] { [] }; func iu() -> A! { nil } }
class B1: A { func o() -> B1? { nil } } // refused
class B2: A { func e(_ x: A?) {} } // refused
class B3: A { func p() -> B3 { self } } // refused
class B4: A { func t() {} } // refused
class B5: A { func o() -> A { self } } // refused
class B6: A { override func c(_ f: @escaping () -> Void) {} } // refused
class B7: A { override func d(_ f: () -> Void) {} } // refused
class B8: A { override func i() -> Int { 1 } }
class B9: A { override func w(_ x: Int) {} }
class C1: A { override func s() -> Self { self } }
class C2: A { override func any() -> Int { 1 } } // refused
class C3: A { override var del: A? { didSet {} } }
class C4: A { override var opt: A { self } }
class C5: A { override var opt: B1? { nil } }
class C6: A { override var arr: [B1] { [] } } // refused
class C7: A { override func iu() -> A { self } }
class C8: A { override func iu() -> A? { self } }
class C9: A { override func p() -> A? { self } } // refused
class N1: NSObject { func description() -> String { "" } }
class N2: NSObject { var description: String { "" } } // refused
class N3: NSObject { override var description: String { "" }; override func isEqual(_ o: Any?) -> Bool { true }; override var hash: Int { 1 } }
class N4: NSObject { override func isEqual(_ o: AnyObject?) -> Bool { true } } // refused
class N5: NSObject { init() {} } // refused
class N6: NSObject { override init() {} }
class N7: NSObject { init(a: Int) { super.init() } }
class N8: NSObject { var hashValue: Int { 1 } } // refused
class N9: Thread { override func main() {}; override func start() {} }
class M1: Thread { func main() {} } // refused
class M2: Formatter { override func string(for o: Any?) -> String? { nil } }
class M3: Operation { override var isAsynchronous: Bool { true }; override func main() {}; override var isReady: Bool { get { true } } }
class M4: URLProtocol { override class func canInit(with r: URLRequest) -> Bool { true }; override class func canonicalRequest(for r: URLRequest) -> URLRequest { r }; override func startLoading() {}; override func stopLoading() {} }
class M5: URLProtocol { class func canInit(with r: URLRequest) -> Bool { true } } // refused
class M6: InputStream { override func read(_ b: UnsafeMutablePointer<UInt8>, maxLength n: Int) -> Int { 0 } }
class E0 { @objc func ob() {}; func plain() {} }
extension E0 { @objc func ex() {}; func ey() {} }
class E1: E0 { override func ex() {} }
class E2: E0 {}
extension E2 { override func ob() {} } // refused
extension E2 { func plain() {} } // refused
extension E2 { func ob(_ x: Int) {} }
class F0 { required init() {}; }
class F1: F0 { var n = 1 }
class F2: F0 { init(a: Int) {} 
}; let q = 1 // refused
class F3: F0 { convenience init(a: Int) { self.init() } }
class F4: F0 { let n: Int  // refused
}; let q2 = 1 // refused
class F5: F0 { let n: Int; required init() { n = 1 } }
class F6: F0 { init() {} } // refused
class F7: F1 { init(a: Int) {} 
}; let q3 = 1 // refused
class F8 { let n: Int }; let q4 = 1 // refused
class F9 { var n: Int?; var m: Int! }
struct S { init() {}; required init(a: Int) {} } // refused
class K1 { class var x: Int { 1 }; static var y: Int { 1 } }
class K2: K1 { override class var x: Int { 2 } }
class K3: K1 { override static var x: Int { 2 } }
class K4: K1 { class var x: Int { 2 } } // refused
class K5: K1 { override class var y: Int { 2 } } // refused
class P0: CustomStringConvertible { var description: String { "" } }
class P1: P0 { var description: String { "" } } // refused
protocol Pr {}
extension Pr { func pf() {} }
class P2: Pr {}
class P3: P2 { func pf() {} }
class P4: P2 { override func pf() {} } // refused
class Q0 { deinit {} }
class Q1: Q0 { deinit {} }
class Q2: Q0 { override deinit {} } // refused
