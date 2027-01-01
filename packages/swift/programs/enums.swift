enum Shape { case circle(Double), rect(w: Double, h: Double), empty }
func area(_ s: Shape) -> Double {
    switch s {
    case .circle(let r): return 3.0 * r * r
    case let .rect(w, h): return w * h
    case .empty: return 0
    }
}
print(area(.circle(2)), area(.rect(w: 2, h: 3)), area(.empty))
print(Shape.rect(w: 1, h: 2.5))
enum E: Error { case bad(Int) }
func f(_ x: Int) throws -> Int { if x > 2 { throw E.bad(x) }; return x * 2 }
do { print(try f(1)); print(try f(5)) } catch E.bad(let n) { print("bad \(n)") } catch { print("other") }
print((try? f(9)) as Any)
var d = ["one": 1, "two": 2]
d["three"] = 3
print(d.count, d["two"] ?? 0, d["none"] as Any)
for k in d.keys.sorted() { print(k, d[k]!) }
let opt: Int? = 5
if let v = opt, v > 3 { print("v", v) }
guard let q = opt else { fatalError() }
print(q)
