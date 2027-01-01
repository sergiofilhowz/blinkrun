import Foundation
func p(_ l: [any CodingKey]) -> String { l.map(\.stringValue).joined(separator: ".") }
struct A: Encodable {
    enum K: String, CodingKey { case a, b, c }
    var how: Int
    func encode(to e: any Encoder) throws {
        var k = e.container(keyedBy: K.self)
        var l = k.nestedUnkeyedContainer(forKey: .a)
        var o = k.nestedContainer(keyedBy: K.self, forKey: .b)
        var m = l.nestedContainer(keyedBy: K.self)
        try m.encode(1, forKey: .b)
        try o.encode([2.5], forKey: .c)
        if how == 1 { try l.encode(Double.nan) }
        if how == 2 { try o.encode(Double.nan, forKey: .c) }
        if how == 3 { try o.encode([1, Double.nan], forKey: .c) }
        if how == 4 { try m.encode(["x": Double.nan], forKey: .c) }
        if how == 5 { try k.encode(Double.nan, forKey: .c) }
    }
}
struct W: Encodable { var x: A }
for i in 1...5 { do { _ = try JSONEncoder().encode(W(x: A(how: i))) } catch EncodingError.invalidValue(_, let c) { print(i, p(c.codingPath), c.debugDescription) } }
let e = JSONEncoder(); e.keyEncodingStrategy = .custom { print("key", p($0)); return $0.last! }; e.outputFormatting = .sortedKeys
print(String(decoding: try e.encode(W(x: A(how: 0))), as: UTF8.self))
