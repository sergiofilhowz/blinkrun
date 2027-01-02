// A class that is given as a value to decode is the class that is made, also where only one above it is known.
import Foundation
class Item: Codable {
    let name: String
    enum Keys: String, CodingKey { case name = "nm" }
    required init(from d: any Decoder) throws { name = try d.container(keyedBy: Keys.self).decode(String.self, forKey: .name) }
    func encode(to e: any Encoder) throws { var c = e.container(keyedBy: Keys.self); try c.encode(name, forKey: .name) }
}
final class Shape: Item {
    let sides: Int
    enum More: String, CodingKey { case sides }
    required init(from d: any Decoder) throws { sides = try d.container(keyedBy: More.self).decode(Int.self, forKey: .sides); try super.init(from: d) }
}
enum Family: String, Decodable {
    case plain, shape, other
    enum Keys: String, CodingKey { case type = "ty" }
    func type() -> AnyObject.Type { self == .shape ? Shape.self : Item.self }
}
struct Page: Decodable {
    var items: [Item], one: Item, maybe: Item?, by: Item
    enum Keys: String, CodingKey { case items, one }
    init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: Keys.self)
        items = try c.decode([Item].self, family: Family.self, forKey: .items)
        let type: Item.Type = Shape.self
        one = try c.decode(type, forKey: .one)
        maybe = try c.decodeIfPresent(type, forKey: .one)
        by = try c.superDecoder(forKey: .one).singleValueContainer().decode(type)
    }
}
extension KeyedDecodingContainer {
    func decode<T: Decodable>(_: [T].Type, family: Family.Type, forKey key: K) throws -> [T] {
        var all = try nestedUnkeyedContainer(forKey: key), again = all, out: [T] = []
        while !all.isAtEnd {
            let c = try all.nestedContainer(keyedBy: Family.Keys.self)
            let one = (try? c.decodeIfPresent(Family.self, forKey: .type)) ?? .other
            if let type = one.type() as? T.Type { out.append(try again.decode(type)) }
        }
        return out
    }
}
func classesDecodedByFamily() throws {
    let text = #"{"items": [{"ty": "plain", "nm": "a"}, {"ty": "shape", "nm": "b", "sides": 3}, {"nm": "c"}], "one": {"nm": "d", "sides": 4}}"#
    let page = try JSONDecoder().decode(Page.self, from: Data(text.utf8))
    print(page.items.map { "\(type(of: $0)) \($0.name)" }, type(of: page.one), type(of: page.maybe!), type(of: page.by))
    let type: Item.Type = Shape.self
    print(Swift.type(of: try JSONDecoder().decode(type, from: Data(#"{"nm": "e", "sides": 5}"#.utf8))))
    let list = try PropertyListEncoder().encode(["nm": "f"])
    do { print(Swift.type(of: try PropertyListDecoder().decode(type, from: list))) } catch { print("no sides") }
}
try! classesDecodedByFamily()
