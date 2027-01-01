// What a protocol says of a class above, and what an extension has, overridden below
import Foundation
protocol P: NSObjectProtocol { func f(); func g(_ x: Int) }
@objc protocol Q: NSObjectProtocol { func h(); @objc optional func o(); @objc optional func s(_ x: Int) }
class B: NSObject, P, Q { func f() {}; func g(_ x: Int) {}; func h() {} }
class D: B {
    override func f() {}
    override func g(_ x: Int) {}
    override func h() {}
    override func o() {} // refused
    override func s(_ x: Int) {} // refused
}
class D1: B { func o() {}; func s(_ x: Int) {} }
class D2: D1 { override func o() {}; override func s(_ x: Int) {} }
extension P { func k() {} }
class D3: B {
    override func k() {} // refused
}
class B2: NSObject {}
extension B2: Q { func h() {} }
class D4: B2 { override func h() {} }
class D5: B2 {
    override func o() {} // refused
}
class B3: NSObject, Q { func h() {}; func o() {} }
class D6: B3 { override func o() {} }
class D7: B3 {
    override func s(_ x: Int) {} // refused
}
class D8: B3 {
    func o() {} // refused
}
@objc protocol XQ: NSObjectProtocol { func h(); @objc optional var n: Int { get } }
@objc protocol XR { func r() }
protocol XS { func s() }
class XB: NSObject {}
extension XB: XQ { func h() { print("XB.h") }; var n: Int { 1 } }
extension XB: XR { func r() { print("XB.r") } }
extension XB: XS { func s() {} }
extension XB { @objc func a() { print("XB.a") }; func b() {}; @objc var c: Int { 1 }; var d: Int { 1 } }
@objc extension XB { func e() { print("XB.e") }; var g: Int { 1 } }
@objcMembers class XM: NSObject {}
extension XM { func m() { print("XM.m") } }
class XC: XB {
    override func h() { print("XC.h"); super.h() }
    override var n: Int { 2 }
    override func r() { print("XC.r"); super.r() }
    override func s() {} // refused
    override func a() { print("XC.a"); super.a() }
    override func b() {} // refused
    override var c: Int { super.c + 1 }
    override var d: Int { 2 } // refused
    override func e() { print("XC.e"); super.e() }
    override var g: Int { super.g + 1 }
}
class XN: XM { override func m() { print("XN.m") } }
