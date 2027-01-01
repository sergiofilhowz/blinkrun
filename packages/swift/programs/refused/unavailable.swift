// What is `unavailable`, or `obsoleted` long ago, is used by nobody; who is unavailable too may name its types
import Combine
@available(*, unavailable, message: "no more") func gone() {}
@available(iOS, unavailable) func notHere() {}
@available(macOS, unavailable) func here() {}
@available(iOS, unavailable, message: "not on a phone") struct Gone { init() {}; var n: Int { 1 } }
@available(*, unavailable, renamed: "fresh(of:)") func old(of n: Int) {}
@available(*, unavailable, renamed: "fresh(of:)", message: "it was slow") func older(of n: Int) {}
func fresh(of n: Int) {}
@available(iOS, obsoleted: 15) func past() {}
@available(iOS, deprecated: 15) func late() {}
@available(swift, obsoleted: 5) func oldSwift() {}
struct Holder {
  @available(*, unavailable, message: "a property") var p: Int { 1 }
  @available(*, unavailable) subscript(i: Int) -> Int { i }
  @available(*, unavailable) static var s: Int { 1 }
  @available(*, unavailable) init(x: Int) {}
  @available(*, unavailable) static func + (a: Holder, b: Holder) -> Holder { a }
  init() {}
}
@available(iOS, unavailable) extension Holder { func inExtension() {}; var v: Int { 1 } }
enum E { case a; @available(*, unavailable) case b }
protocol P { func f() }
@available(*, unavailable) protocol Q {}
class Base { init() {}; @available(*, unavailable) required init(n: Int) {}; @available(*, unavailable) func g() {} }
class Sub: Base { override init() { super.init() }; required init(n: Int) { super.init() } }
class Sub2: Base { override func g() {} } // refused
@available(*, unavailable) func inner() { gone(); notHere(); _ = Gone() } // refused
@available(iOS, unavailable) func inner2() { gone(); notHere() } // refused
@available(*, unavailable) struct Around { func f() { gone() } } // refused
func pick(_ n: Any) -> String { "any" }
@available(*, unavailable) func pick(_ n: Int) -> String { "exact" }
func u1() { gone() } // refused
func u2() { notHere() } // refused
func u3() { here() }
func u4() { _ = Gone() } // refused
func u5(_ g: Gone) {} // refused
func u6() { old(of: 1) } // refused
func u7() { older(of: 1) } // refused
func u8() { past() } // refused
func u9() { late() }
func u10() { oldSwift() } // refused
func u11(_ h: Holder) { _ = h.p } // refused
func u12(_ h: Holder) { _ = h[1] } // refused
func u13() { _ = Holder.s } // refused
func u14() { _ = Holder(x: 1) } // refused
func u15(_ h: Holder) { _ = h + h } // refused
func u16(_ h: Holder) { h.inExtension() } // refused
func u17(_ h: Holder) { _ = h.v } // refused
func u18() { _ = E.b } // refused
func u19(_ e: E) { switch e { case .a: break } }
func u20(_ e: E) { switch e { case .a: break; case .b: break } }
func u21() { _ = Base(n: 1) } // refused
func u22(_ b: Base) { b.g() } // refused
func u23(_ b: Sub2) { b.g() }
func u24() { _ = gone } // refused
func u25() { _ = \Holder.p } // refused
func u26() { _ = pick(1) }
func u27(_ q: any Q) {} // refused
struct C1: Q {} // refused
func u28() { let g: Gone? = nil; _ = g } // refused
typealias T1 = Gone // refused
func u29() { [1].forEach { _ in gone() } } // refused
struct S { @Published var a = 1 } // refused
struct S2 { @Published var a: Int } // refused
class C { @Published var a = 1; func g() { _a.wrappedValue = 3 } } // refused
let global = Gone() // refused
func u30(x: Int = Holder.s) {} // refused
extension Gone { func more() {} } // refused
func u31<T: Q>(_ t: T) {} // refused
func wide(_ x: Float80) {} // refused
