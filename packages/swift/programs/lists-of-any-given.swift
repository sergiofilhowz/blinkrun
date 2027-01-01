protocol Attr: RawRepresentable where RawValue == Int64 {}
enum A: Int64, Attr { case a1 = 1, a2 }
enum B: Int64, Attr { case b1 = 1, b2 }
struct Attrs: ExpressibleByArrayLiteral { var n = 0; init() {}; init(arrayLiteral e: any Attr...) { n = e.count } }
enum V { case s(String)
 static func attributed(_ v: some CustomStringConvertible & Sendable, attributes: Attrs) -> Self { .s("\(v) \(attributes.n)") }
 static func plain(_ v: String, attributes: Attrs) -> Self { .s("\(v) \(attributes.n)") } }
func f(_ a: Attrs) { print(a) }
f([A.a1])
let p: V = .plain("x", attributes: [A.a1])
print(p)
print(V.attributed("y", attributes: [A.a1]))
let v: V = .attributed("hello", attributes: [A.a1])
let w: V = .attributed("hello", attributes: [A.a1, B.b2])
print(v, w)
func g(_ a: Attrs) { print("attrs", a.n) }
func g(_ a: Int) { print("int", a) }
g([A.a1, B.b1]); g(3); g([A.a1])
struct Log { func log(_ m: String, attributes: Attrs = []) { print(m, attributes.n) }; func log(_ m: Int, attributes: Attrs = []) { print(m, attributes.n) } }
Log().log("a", attributes: [A.a1]); Log().log(1, attributes: [A.a1, B.b2])
