// The same by classes that have all of it, nothing, and a part in a class below; and of Apple's own protocols
import Foundation
@objc protocol Q: NSObjectProtocol {
  @objc optional var n: Int { get }
  @objc optional var w: NSString? { get set }
  @objc optional func f()
  @objc optional func g(_ x: Int, more y: String) -> String
  @objc optional func h(_ x: Int) -> NSNumber?
  @objc optional static func s() -> Int
  func need()
}
extension Q { func all() -> String { "\(n as Any) \(g?(1, more: "z") as Any)" } }
class All: NSObject, Q { var n: Int { 4 }; var w: NSString? = "w"; func f() { print("f") }; func g(_ x: Int, more y: String) -> String { y + "\(x)" }; func h(_ x: Int) -> NSNumber? { x > 0 ? NSNumber(value: x) : nil }; static func s() -> Int { 9 }; func need() {} }
class None: NSObject, Q { func need() {} }
class Below: None { @objc func f() { print("below") } }
func arg(_ s: String) -> Int { print("arg", s); return 1 }
func ask<T: Q>(_ t: T) -> String { "\(t.n as Any) \(t.h?(2) as Any)" }
for q in [All(), None(), Below()] as [any Q] {
  q.f?()
  print(q.g?(arg("g"), more: "m") as Any, q.h?(arg("h")) as Any, q.h?(0) as Any)
  print(q.w as Any, (q.w ?? nil)?.length as Any, q.all())
  if let f = q.f { f() }
  if let g = q.g { print(g(7, "q")) }
  if q.h != nil { print("has h") }
  print(q.h?(3)?.intValue ?? -1, (q.n ?? 0) + 1)
  guard let n = q.n else { print("no n"); continue }
  print(n)
}
print(ask(All()), ask(None()))
final class Owner { weak var delegate: (any Q)?; func go() -> Int? { delegate?.f?(); return delegate?.n } }
let o = Owner(); print(o.go() as Any); let a = All(); o.delegate = a; print(o.go() as Any)
let b = None(); o.delegate = b; print(o.go() as Any)
print(a.n + 1, a.g(2, more: "!"))
switch o.delegate?.n { case .some(let n): print("some", n); case nil: print("nil") }
let list = [a, b] as [any Q]; print(list.compactMap { $0.n }, list.map { $0.n }, list.map { $0.h?(1) })
// Apple's own
class Watch: NSObject, StreamDelegate, URLSessionTaskDelegate { func stream(_ s: Stream, handle e: Stream.Event) { print("told", e.rawValue) } }
let st: any StreamDelegate = Watch(); st.stream?(InputStream(data: Data()), handle: .openCompleted)
class Quiet: NSObject, StreamDelegate {}
let qu: any StreamDelegate = Quiet(); print(qu.stream?(InputStream(data: Data()), handle: .openCompleted) as Any)
