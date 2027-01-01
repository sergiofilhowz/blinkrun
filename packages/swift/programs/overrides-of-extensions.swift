// What an extension of a class has for Objective-C can be overridden
import Foundation
@objc protocol Q: NSObjectProtocol { func h(); var n: Int { get } }
@objc protocol R { func r() }
protocol S { func s() }
class B: NSObject {}
extension B: Q { func h() { print("B.h") }; var n: Int { 1 } }
extension B: R { func r() { print("B.r") } }
extension B: S { func s() {} }
extension B { @objc func a() { print("B.a") }; func b() {}; @objc var c: Int { 1 }; var d: Int { 1 } }
@objc extension B { func e() { print("B.e") }; var g: Int { 1 } }
@objcMembers class M: NSObject {}
extension M { func m() { print("M.m") } }
class C: B {
    override func h() { print("C.h"); super.h() }
    override var n: Int { 2 }
    override func r() { print("C.r"); super.r() }
    override func a() { print("C.a"); super.a() }
    override var c: Int { super.c + 1 }
    override func e() { print("C.e"); super.e() }
    override var g: Int { super.g + 1 }
}
class N: M { override func m() { print("N.m") } }
let c: B = C()
c.h(); c.r(); c.a(); c.e()
print(c.n, c.c, c.g)
let m: M = N(); m.m()
let q: Q = c; q.h();
