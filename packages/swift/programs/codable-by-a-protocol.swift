import Foundation
protocol Short: Codable { var name: String { get }; init(name: String) }
extension Short {
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(name) }
    init(from decoder: any Decoder) throws { self.init(name: try decoder.singleValueContainer().decode(String.self)) }
}
struct A: Short { var name: String }
struct B: Short { var name: String; func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode("b" + name) } }
protocol Loose { var name: String { get } }
extension Loose where Self: Encodable { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode("loose " + name) } }
struct C: Loose, Encodable { var name: String }
protocol Other { var name: String { get } }
extension Other { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode("other " + name) } }
struct D: Other, Encodable { var name: String }
func t<T: Encodable>(_ x: T) { print(String(decoding: try! JSONEncoder().encode([x]), as: UTF8.self)) }
t(A(name: "a")); t(B(name: "b")); t(C(name: "c")); t(D(name: "d"))
print(try JSONDecoder().decode([A].self, from: Data("[\"q\"]".utf8)))
