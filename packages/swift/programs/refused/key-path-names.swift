// Paths of names that Objective-C has nothing for
import Foundation
class A: NSObject { @objc var a = 1; var plain = 2; @objc var next: A?; @objc var s: String = ""; @objc func m() {} }
@objcMembers class B: NSObject { var a = 1; private var b = 2; static let k = #keyPath(b) } // refused
struct S { var a = 1 }
_ = #keyPath(A.plain) // refused
_ = #keyPath(A.zip) // refused
_ = #keyPath(A.next.plain) // refused
_ = #keyPath(A.s.count) // refused
_ = #keyPath(A.m) // refused
_ = #keyPath(S.a) // refused
_ = #keyPath(A) // refused
_ = #keyPath(B.a)
let x: StaticString = #keyPath(A.a)
let y: Int = #keyPath(A.a) // refused
_ = #keyPath(A.a) + "x"
