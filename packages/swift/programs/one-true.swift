// There is one true and one false number, which Core Foundation has too
import Foundation
let a = NSNumber(value: true), b = true as NSNumber, c: NSNumber = false
print(a === kCFBooleanTrue, b === kCFBooleanTrue, c === kCFBooleanFalse, a === b)
let d: Any = true
print((d as? NSNumber) === kCFBooleanTrue, (d as AnyObject) === kCFBooleanTrue)
let j = try JSONSerialization.jsonObject(with: Data("[true, 1, false]".utf8)) as! [Any]
for x in j { let n = x as! NSNumber; print(n === kCFBooleanTrue, n === kCFBooleanFalse, CFGetTypeID(n) == CFBooleanGetTypeID(), CFNumberGetType(n as CFNumber).rawValue) }
let y: [Any] = [true]
print((y as NSArray)[0] as AnyObject === kCFBooleanTrue)
print(NSNumber(value: 1 as Int8) === kCFBooleanTrue, NSNumber(value: 5) === NSNumber(value: 5))
func t(_ v: NSNumber) -> Bool { if v === kCFBooleanTrue { return true }; return false }
print(t(NSNumber(value: true as Bool)), t(true as NSNumber))
let any: (any Sendable)? = true
if let n = any as? NSNumber { print(n === kCFBooleanTrue) }
