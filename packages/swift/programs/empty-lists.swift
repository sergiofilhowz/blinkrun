func s(_ x: Any) { print(type(of: x)) }
s([:]); s([]); s([1: []]); s([[]]); s([[:]]); s(["a": [:]]); s((1, [])); s([[], [1]])
func o(_ x: Any?) { print(type(of: x!)) }
o([]); o([:])
let x: Any? = []
print(type(of: x!))
let y: Any = [:]
print(type(of: y))
let z: [Any] = [[], [:], [1]]
print(z.map { "\(type(of: $0))" })
let w: [String: Any] = ["a": [], "b": [:], "c": ["d": []]]
for (k, v) in w.sorted(by: { $0.key < $1.key }) { print(k, type(of: v)) }
let m: Any.Type? = nil
let n = m ?? Int.self
print(type(of: n), n)
func g<A>(_ a: A.Type) { let y = m ?? A.self; print(type(of: y), y) }
g(Int.self)
print([Int.self, String.self], type(of: [Int.self as Any.Type, String.self]))
let yes = true
print(yes ? Int.self as Any.Type : String.self)
