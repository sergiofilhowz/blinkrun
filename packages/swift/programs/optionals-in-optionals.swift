// Optionals of optionals: what makes them, asks them and puts them together, and what goes to `Any`
import Foundation
func s(_ v: Int??) -> String { switch v { case nil: return "nil"; case .some(nil): return "some(nil)"; case .some(.some(let x)): return "\(x)" } }
func a1(_ c: Int?) -> Int?? { c.map { $0 } }
func a2(_ c: Int?) -> Int?? { c }
func a3(_ c: Int?) -> Int?? { return c.map { $0 + 1 } }
func a4(_ c: Int?) -> Int?? { c.flatMap { $0 } }
func a5(_ c: Int??) -> Int? { c.flatMap { $0 } }
func a6(_ c: Int??) -> Int?? { c.map { $0 } }
func a7(_ c: Int?) -> Int?? { c == nil ? nil : c }
func a8(_ c: Int?) -> Int?? { if let c { return c }; return nil }
func a9(_ c: Int?) -> Int?? { let r: Int?? = c.map { .some($0) }; return r }
func b1<T>(_ c: T?) -> T?? { c.map { $0 } }
func b2<T>(_ c: T?) -> T?? { c }
func g(_ x: Int?) throws -> Int? { if x == 9 { throw CocoaError(.coderInvalidValue) }; return x }
func t1() {
    for c in [1, nil] as [Int?] { print(s(a1(c)), s(a2(c)), s(a3(c)), s(a4(c)), s(a7(c)), s(a8(c)), s(a9(c)), s(b1(c)), s(b2(c))) }
    for c in [.some(.some(1)), .some(nil), nil] as [Int??] { print(a5(c) as Any, s(a6(c)), c == nil, c == .some(nil), c ?? 7 as Any, (c ?? nil) as Any) }
    let t = try? g(nil), u = try? g(9), v: Int?? = try? g(nil), w: Int?? = try? g(1)
    print(t as Any, u as Any, s(v), s(w), type(of: t))
}
struct P { var n: Int?; var q: [String: Int?] = ["a": 1, "b": nil]; var i: Int! = nil; func m() -> Int? { n }; var c: Int { 3 }; mutating func set() -> Int { n = (n ?? 0) + 1; return n! } }
func t2() {
    var p: P? = P(n: nil)
    print(type(of: p?.n), type(of: p?.m()), type(of: p?.c), type(of: p?.q["a"]), p?.q["b"] as Any, p?.q["z"] as Any)
    if let x = p?.q["b"] { print("has", x as Any) } else { print("hasn't") }
    if case let x?? = p?.q["a"] { print("both", x) }
    if case .some(nil) = p?.q["b"] { print("nil inside") }
    p?.q["a"] = nil; print(p!.q.count); p?.q["c"] = .some(nil); print(p!.q.count); p?.q["d"] = Int?.none; print(p!.q.count); p?.q.updateValue(nil, forKey: "e"); print(p!.q.count)
    p?.n = 4; let r: ()? = p?.n = nil; print(r as Any, p?.n as Any, p?.set() as Any)
    p!.i = 5; let k = p!.i; print(type(of: k), k as Any, p!.i + 1); let z: Int = p!.i; print(z, [p!.i], [p!.i!])
    var d: [String: Int?] = [:]; d["x"] = nil; d["y"] = .some(nil); d["z"] = 3; print(d.count, d["y"] == nil, d["y"]! == nil, d["q"] == nil, d["z"] == 3, d["q"] ?? 8 as Any)
}
func t3() {
    let n: Int? = nil, o: Int? = 2, nn: Int?? = .some(nil), x: Any = n as Any, y: Any? = n, z: Any? = nn as Any
    print(x is Int, x as? Int as Any, x as? Int? as Any, y as Any, y == nil, z == nil, (x as? Int) == nil, "\(String(describing: nn))")
    print([n, o].compactMap { $0 }, [n, o].map { $0.map(String.init) ?? "-" }, [nn, 3].compactMap { $0 }, [nn, 3, nil].count)
    print((n ?? o ?? 5), (nn ?? o) as Any, (n ?? nil) as Any, type(of: n ?? o), type(of: nn ?? 1))
    let e = true ? n : 5, f = false ? nil : 5, h: Any = true ? o : nil; print(e as Any, f as Any, h)
    print(n == n, o != nil, [n: 1, o: 2].count, Set([n, o, nil]).count) 
    switch (n, o) { case (nil, let b?): print("b", b); default: print("d") }
    switch nn { case .none: print("none"); case .some(.none): print("some none"); case .some(.some(let v)): print(v) }
    guard case let v? = nn else { return }; print(v as Any)
    print(Optional(Optional(1)) as Any, Optional(n) as Any, type(of: Optional(n)), Int??(nilLiteral: ()) as Any, Optional<Int>.none.debugDescription, o.debugDescription, nn.debugDescription)
    let text: String? = "ab"; print(text?.count as Any, text?.first?.isLetter as Any, text.map { $0.count }.map { $0 * 2 } as Any, text?.isEmpty == false, text!.first!, (text?.uppercased()).self as Any)
}
func t4() {
    func f(_ a: Int?, _ b: Int?? = nil) -> String { "\(a as Any) \(b as Any)" }
    print(f(1), f(nil), f(1, 2), f(1, .some(nil)), f(Int("x"), Int("4")))
    let c: (Int) -> Int? = { $0 > 1 ? $0 : nil }, d: (Int?) -> Int? = { $0 }, e: (Int) -> Int? = d; print([1, 2].map(c), [1, 2].compactMap(c), e(5) as Any)
    let arr: [Int?]? = [1, nil]; print(arr?.count as Any, arr?[1] as Any, arr?.first as Any, arr?.first?.map { $0 } as Any, arr?.compactMap { $0 }.reduce(0, +) as Any, arr?.last! as Any)
    var v: Int? = 1; v? += 2; print(v as Any); v = v.map { $0 * 2 }; print(v!); v? = 9; print(v as Any); v = nil; v? = 3; print(v as Any); if v == nil { v = 0 }; v! -= 4; print(v as Any)
    let w = v.take(); print(w as Any, v as Any)
    while let q = [3, 2, 1].first(where: { $0 < 3 }), q > 1 { print(q); break }
    if let a = arr, let b = a.first, let c = b, c > 0 { print(c) }
    if let a = arr?.first { print(a as Any) }; if let a = arr?.first ?? nil { print(a) }
    print((arr as Any?) != nil, arr == [1, nil], arr != nil, (nil as [Int?]?) == nil, arr.flatMap { $0.first } as Any)
}
t1(); t2(); t3(); t4()
