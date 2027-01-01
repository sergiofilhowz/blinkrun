// Types by the names that symbols and the runtime of Objective-C have for them
import Foundation
struct Plain { struct Inner { enum Deep { case a } }; class C {} }
enum Kind { case a }
class Box { class In: NSObject {}; struct S { class T {} } }
class Top {}
actor Act {}
for n in ["4main5PlainV", "4main5PlainV5InnerV", "4main5PlainV5InnerV4DeepO", "4main5PlainV1CC", "4main4KindO", "4main3BoxC", "4main4KindV", "4main4NoneV", "4main", "", "oops"] {
    print(n, _typeByName(n) as Any)
}
print(NSStringFromClass(Top.self), NSStringFromClass(Box.In.self), NSStringFromClass(Box.S.T.self), Box.In().description.hasPrefix("<_TtCC4main3Box2In: 0x"))
for n in ["main.Top", "main.Box.In", "_TtC4main3Top", "_TtCC4main3Box2In", "_TtCVC4main3Box1S1T", "_TtC4main3Topx", "main.Act", "Top"] { print(n, NSClassFromString(n) as Any) }
// Places of other types are compared too.
var a: [UInt8] = [1, 2, 3]
a.withUnsafeMutableBufferPointer { p in
    let p = p.baseAddress!, q = UnsafeMutablePointer<CChar>(OpaquePointer(p)), r = UnsafeRawPointer(p)
    print(q == p, q == p + 1, q != p, q < p + 1, r == p, r >= p + 1, r + 1 > q, p == p)
}
