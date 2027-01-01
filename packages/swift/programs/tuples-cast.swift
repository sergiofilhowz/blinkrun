func say<T>(_ x: T) { print(T.self, x as Any) }
let d: [String: Int?] = ["a": 1, "b": nil]
say(d["a"] ?? nil)
say(d["b"] ?? nil)
say(d["c"] ?? nil)
if let x = d["a"] ?? nil { say(x) }
let e: [String: Int] = ["a": 1]
say(e["a"] ?? nil)
let oo: Int?? = 3
say(oo ?? nil); say(oo ?? 4)
let f: [String: (() -> Int)?] = ["a": { 5 }]
if let g = f["a"] ?? nil { print(g()) }
let o: (Int, String)? = (1, "b")
print(o as Any); say(o)
func cast<T, U>(_ t: T, _ u: U.Type) -> U? { t as? U }
print(cast((1, "b"), (x: Int, y: String).self) != nil)
print(cast((1, "b"), (Int, String?).self) != nil)
print(cast((1, "b"), (Int, Any).self) != nil)
print(cast((x: 1, y: "b"), (Int, String).self) != nil, cast((x: 1, y: "b"), (a: Int, b: String).self) != nil, cast((1, "b"), (Int, Int).self) != nil, cast((1, "b"), (Int, String, Int).self) != nil)
let any: Any = (1, "b"); print(any as? (Int, String) as Any, any as? (x: Int, y: String) as Any, any is (Int, Any))
if let t = any as? (Int, Any) { print(t.0, t.1) }
struct R {
    let n: Int
    init(from f: () -> Int?) { n = f() ?? 4 }
    init(_ b: Bool) { self.init(from: { if b { return nil }; return 5 }) }
}
print(R(true).n, R(false).n)
class C { let n: Int; init(from f: () -> Int?) { n = f() ?? 4 }; convenience init?(_ b: Bool, _ c: Bool) { if c { return nil }; self.init(from: { if b { return nil }; return 5 }) } }
print(C(true, false)!.n, C(false, true) == nil ? "nil" : "one")
extension C: Equatable { static func == (a: C, b: C) -> Bool { a === b } }
