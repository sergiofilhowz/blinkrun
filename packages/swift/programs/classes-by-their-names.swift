// Types by the names that symbols and the runtime of Objective-C have for them
import Foundation
struct Plain { struct Inner { enum Deep { case a } }; class C {} }
enum Kind { case a }
class Box { class In: NSObject {}; struct S { class T {} } }
class Top {}
actor Act {}
let module = String(String(reflecting: Top.self).prefix { $0 != "." })
// As it is where the module is `main`, and the other way
func there(_ s: String) -> String { s.replacingOccurrences(of: "4main", with: "\(module.count)\(module)").replacingOccurrences(of: "main.", with: module + ".") }
func here(_ s: String) -> String { s.replacingOccurrences(of: "\(module.count)\(module)", with: "4main").replacingOccurrences(of: module + ".", with: "main.") }
func classesByTheirNames() {
    for n in ["4main5PlainV", "4main5PlainV5InnerV", "4main5PlainV5InnerV4DeepO", "4main5PlainV1CC", "4main4KindO", "4main3BoxC", "4main4KindV", "4main4NoneV", "4main", "", "oops"] {
        print(n, here("\(_typeByName(there(n)) as Any)"))
    }
    print(here(NSStringFromClass(Top.self)), here(NSStringFromClass(Box.In.self)), here(NSStringFromClass(Box.S.T.self)), here(Box.In().description).hasPrefix("<_TtCC4main3Box2In: 0x"))
    for n in ["main.Top", "main.Box.In", "_TtC4main3Top", "_TtCC4main3Box2In", "_TtCVC4main3Box1S1T", "_TtC4main3Topx", "main.Act", "Top"] { print(n, here("\(NSClassFromString(there(n)) as Any)")) }
    // Places of other types are compared too.
    var a: [UInt8] = [1, 2, 3]
    a.withUnsafeMutableBufferPointer { p in
        let p = p.baseAddress!, q = UnsafeMutablePointer<CChar>(OpaquePointer(p)), r = UnsafeRawPointer(p)
        print(q == p, q == p + 1, q != p, q < p + 1, r == p, r >= p + 1, r + 1 > q, p == p)
    }
}
classesByTheirNames()
