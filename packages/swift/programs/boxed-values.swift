import Foundation
struct D: CustomStringConvertible { var description: String { "hi" } }
struct G: CustomDebugStringConvertible { var debugDescription: String { "dbg" } }
struct H: CustomStringConvertible, CustomDebugStringConvertible { var description: String { "hi" }; var debugDescription: String { "dbg" } }
struct S { var a = 1, b = "x" }
class K {}
for x in [D(), G(), H(), S(), Int.self, K.self, (1, "a"), { 1 } as () -> Int] as [Any] {
    let o = x as AnyObject
    print("\(o)" == "\(x)", String(reflecting: o) == String(reflecting: x))
}
print(D() as AnyObject, G() as AnyObject, H() as AnyObject, S() as AnyObject, K.self as AnyObject)
print("\(S() as AnyObject)", String(describing: H() as AnyObject), String(reflecting: H() as AnyObject))
print([S() as AnyObject], ["a": H() as AnyObject])
print(NSArray(array: [S(), H()]))
let y: Any = S() as AnyObject
print(y, y is S, type(of: y))
