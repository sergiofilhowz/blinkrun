// A `fallthrough` to where a value would have been cast.
import Foundation
protocol Opt { var value: Any? { get } }
extension Optional: Opt { var value: Any? { self } }
func unwrap(_ value: Any) -> Any? {
  switch value {
  case let optional as Opt:
    guard let value = optional.value else { fallthrough }
    return unwrap(value)
  case is NSNull: return nil
  default: return value
  }
}
func dirty(_ n: Int) -> Int { var a = (n, n+1, n+2, n+3, n+4, n+5, n+6, n+7, n+8, n+9, n+10, n+11, n+12, n+13, n+14, n+15); var b = a; withUnsafeMutableBytes(of: &a) { for i in $0.indices { $0[i] = 9 } }; withUnsafeMutableBytes(of: &b) { for i in $0.indices { $0[i] = 9 } }; return a.3 &+ b.5 }
func say(_ v: Any) -> String { _ = dirty(4); return unwrap(v).map { "\($0)" } ?? "nil" }
enum E { case a(Int), b(Int), c(String), d }
final class K { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone", n) } }
enum F { case k(K), l(K), none }
func falls() {
  print(say(nil as Any? as Any), say(NSNull()), say(3))
  for e in [E.a(1), .b(2), .c("x"), .d] { switch e { case .a(let x): print("a", x); fallthrough; case .b(let x): print("b", x); fallthrough; default: print("rest") } }
  for f in [F.k(K(1)), .l(K(2)), .none] { switch f { case .k(let k): print("k", k.n); fallthrough; case .l(let k): print("l", k.n); case .none: print("none") } } 
  switch NSObject() as Any { case is Int: print("int"); case is NSObject: print("K"); fallthrough; case is String: print("s"); default: print("no") }
}
falls()
