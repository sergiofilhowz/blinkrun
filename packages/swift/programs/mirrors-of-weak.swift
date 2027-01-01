final class Parent { let name: String; var child: Child?; init(_ n: String) { name = n } }
final class Child { weak var parent: Parent?; unowned let owner: Parent; unowned(unsafe) var other: Parent; var n = 1; init(_ p: Parent) { owner = p; other = p; parent = p } }
struct S { weak var p: Parent?; weak var q: Parent? }
let p = Parent("x"); let c = Child(p); p.child = c
for (l, v) in Mirror(reflecting: c).children { print(l ?? "-", type(of: v), "\(v)".hasPrefix("Optional("), (v as? Parent)?.name ?? "none", Mirror(reflecting: v).displayStyle as Any) }
for (l, v) in Mirror(reflecting: S(p: p)).children { print(l ?? "-", type(of: v), (v as? Parent)?.name ?? "none", v as Any is Parent? , Mirror(reflecting: v).displayStyle as Any, Mirror(reflecting: v).children.count) }
dump(S(p: p), maxDepth: 2)
