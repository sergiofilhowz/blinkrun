// A function of C is called as it is: nothing stands between to turn what it is given into something else
import Foundation
typealias P = UnsafePointer<CChar>
func forced(_ a: P!, _ n: Int32) -> Int32 { n }
func plain(_ a: P, _ n: Int32) -> Int32 { n }
func maybe(_ a: P?, _ n: Int32) -> Int32 { n }
func gives(_ n: Int32) -> P { fatalError() }
func object(_ a: AnyObject?) -> Int32 { 1 }
func own(_ a: NSObject?) {}
let a: @convention(c) (P, Int32) -> Int32 = plain
let b: @convention(c) (P?, Int32) -> Int32 = maybe
let c: @convention(c) (P?, Int32) -> Int32 = forced
let d: @convention(c) (P, Int32) -> Int32 = forced  // refused
let e: @convention(c) (P, Int32) -> Int32 = maybe  // refused
let f: @convention(c) (Int32) -> P? = gives  // refused
let g: @convention(c) (Int32) -> P = gives
let h: @convention(c) (AnyObject) -> Int32 = object
let i: @convention(c) (NSString) -> Void = own
let j: @convention(c) (P, Int32) -> Int32 = b  // refused
let k: @convention(block) (P, Int32) -> Int32 = forced
let l: (P, Int32) -> Int32 = b
let m: @convention(c) (P, Int32) -> Int32 = { a, n in maybe(a, n) }
let n: (@convention(c) (P, Int32) -> Int32)? = maybe  // refused
func takes(_ f: @convention(c) (P, Int32) -> Int32) {}
takes(plain)
takes(maybe)  // refused
takes { _, n in n }
