// What a class may leave out of an `@objc` protocol is an optional, a property as well as a function
import Foundation
@objc protocol Q { @objc optional var n: Int { get }; @objc optional var t: String? { get }; @objc optional func f() -> Int; @objc optional func g(_ x: Int) -> String? }
class A: NSObject, Q { var n: Int { 2 }; func f() -> Int { 3 }; var t: String? { nil }; func g(_ x: Int) -> String? { x == 0 ? nil : "\(x)" } }
class B: NSObject, Q {}
let q: Q = A(), r: Q = B()
print(q.n as Any, r.n as Any)
let n = q.n; print(type(of: n), n as Any)
let t = q.t; print(type(of: t), t as Any, r.t as Any)
print(q.f?() as Any, r.f?() as Any, q.g?(0) as Any, q.g?(1) as Any, r.g?(1) as Any)
print(q.n ?? 7, r.n ?? 7, (q.t ?? "none") ?? "nil", (r.t ?? "none") ?? "nil")
if let n = q.n { print(n) }
func show(_ a: Any) { print(a) }
func opt<T>(_ a: T) { print(T.self, a) }
show(q.n as Any); opt(q.n); opt(q.t); opt(q.f); 
let any: [Any] = [q.n as Any, r.n as Any]; print(any)
let o: Q? = q; print(o?.n as Any, o?.f?() as Any, o?.t as Any)
