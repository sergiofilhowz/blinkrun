class A { class var name: String { "A" } }; class B: A { override class var name: String { "B" } }
protocol P { static var n: Int { get } }
extension Int: P { static var n: Int { 7 } }
struct S: P { static let n = 8 }
let a: A.Type = B.self, b: Any.Type = B.self, c: any P.Type = S.self, d: AnyClass = A.self
print(type(of: a), type(of: b), type(of: c), type(of: d), type(of: A.self), type(of: Int.self))
for x in [a, b, c, d, Int.self, String.self as Any.Type, type(of: B())] as [Any] { print(x, type(of: x), x is A.Type, x is Any.Type, (x as? any P.Type)?.n ?? -1, (x as? A.Type)?.name ?? "no") }
func g<T>(_ x: T) -> String { "\(T.self) \(type(of: x)) \(x)" }
print(g(a), g(b), g(c), g(Int.self))
print(type(of: type(of: 1)), type(of: type(of: a)))
let list: [Any.Type] = [Int.self, B.self]
print(list.map { $0 == Int.self }, type(of: list), type(of: list[1]))
dump(b); print(String(describing: c), String(reflecting: c))
