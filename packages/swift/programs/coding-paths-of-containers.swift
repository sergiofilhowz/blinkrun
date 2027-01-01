import Foundation
func p(_ l: [any CodingKey]) -> String { l.map(\.stringValue).joined(separator: ".") }
struct In: Encodable { func encode(to e: any Encoder) throws { print("in", p(e.codingPath)); var c = e.singleValueContainer(); try c.encode(1) } }
struct A: Encodable {
    enum K: String, CodingKey { case a, b, c }
    func encode(to e: any Encoder) throws {
        var k = e.container(keyedBy: K.self)
        var l = k.nestedUnkeyedContainer(forKey: .a); print("list", p(l.codingPath))
        try l.encode(In()); print("super", p(l.superEncoder().codingPath)); try In().encode(to: l.superEncoder())
        var m = l.nestedUnkeyedContainer(); print("list in list", p(m.codingPath)); try m.encode(In()); print("super", p(m.superEncoder().codingPath)); try m.encode(2)
        var n = l.nestedContainer(keyedBy: K.self); print("keys in list", p(n.codingPath)); try n.encode(In(), forKey: .c); print("super", p(n.superEncoder().codingPath), p(n.superEncoder(forKey: .b).codingPath)); try In().encode(to: n.superEncoder(forKey: .b)); try In().encode(to: n.superEncoder())
        var o = k.nestedContainer(keyedBy: K.self, forKey: .b); print("keys", p(o.codingPath)); try o.encode(In(), forKey: .c); print("super", p(o.superEncoder(forKey: .a).codingPath)); try In().encode(to: o.superEncoder(forKey: .a))
        var q = o.nestedUnkeyedContainer(forKey: .b); print(p(q.codingPath)); try q.encode(In()); try In().encode(to: q.superEncoder())
    }
}
struct W: Encodable { var x = A(); var y = [A()] }
print(String(decoding: try JSONEncoder().encode(W()), as: UTF8.self).count)
print(try PropertyListEncoder().encode(W()).count > 0)
