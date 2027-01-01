// A `nil` as an object, in a list of objects, and back
import Foundation
protocol Serves { var id: Int { get } }
final class One: Serves { let id = 1 }
func asObject<T>(_ v: T?) -> AnyObject { v as AnyObject }
func maybeObject<T>(_ v: T?) -> AnyObject? { v as AnyObject }
final class Keeps { weak var it: AnyObject? }
struct Holds<T> {
    let keeps = Keeps()
    var value: T? { get { keeps.it as? T } nonmutating set { keeps.it = newValue as AnyObject } }
}
func objectsOfNothing() {
    let none: (any Serves)? = nil, some: (any Serves)? = One(), number: Int? = nil, text: String? = "a"
    print(none as AnyObject is NSNull, number as AnyObject is NSNull, text as AnyObject)
    print(asObject(none) is NSNull, asObject(number) is NSNull, asObject(some) === (some as AnyObject), asObject(text), maybeObject(none) is NSNull)
    let h = Holds<any Serves>(), one = One()
    h.value = one
    print("\(h.value?.id as Any)")
    h.value = nil
    print("\(h.value?.id as Any) \(h.keeps.it is NSNull)")
    let any: Any = number as Any, maybe = any as? AnyObject
    print("\(maybe is NSNull)", any is NSNull, any is NSObject, (any as? NSObject) == nil)
    let a: NSArray = [nil, 1] as [Int?] as NSArray
    print(a, a[0] is NSNull, a.contains(NSNull()))
    let n: Any = [nil, 1] as [Int?]
    print((n as AnyObject) is NSArray, (n as? NSArray)?.firstObject is NSNull)
    let d: NSDictionary = ["a": nil] as [String: Int?] as NSDictionary
    print("\(d) \(d["a"] is NSNull)")
    print("\((a as? [Int?]) as Any) \((NSNull() as Any as? Int?) as Any) \((NSNull() as Any as? Int) as Any)")
    let m = NSMutableArray()
    m.add(number as Any)
    print("\(m) \(m[0] is NSNull) \(NSNull() === NSNull())")
    print("\(NSArray(array: [nil, 2] as [Int?]))")
}
objectsOfNothing()
