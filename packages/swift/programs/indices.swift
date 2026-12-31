let c = "Cafe\u{301}\r\nx", s = c[c.index(after: c.startIndex)...]
print(c.unicodeScalars.indices.map { String.Index($0, within: c) != nil }, c.unicodeScalars.indices.map { String.Index($0, within: s) != nil }, "né".utf16.indices.map { $0.samePosition(in: "né") != nil }, String.Index("a".endIndex, within: "a") != nil)
protocol P { associatedtype C: RawRepresentable where C.RawValue: FixedWidthInteger; var n: Int { get } }
extension P { var c: C { C(rawValue: C.RawValue(n))! } }
struct K: RawRepresentable { var rawValue: Int; init(rawValue: Int) { self.rawValue = rawValue } }
struct S: P { typealias C = K; var n: Int { 3 } }
print(S().c)
struct Bad: Error {}
class A {
    let n: Int
    init(_ n: Int) throws { self.n = n; if n < 0 { throw Bad() } }
    convenience init?(maybe n: Int) { try? self.init(n) }
    deinit { print("bye", n) }
}
print(A(maybe: 1)?.n ?? -5, A(maybe: -1)?.n ?? -5)
let a: Any? = nil, t = a ?? "y"
print(type(of: t), "\(a ?? "x")", (nil as Any?) ?? 5)
