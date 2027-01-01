// The keys of the values that a case has: `CircleCodingKeys` of the program, or what the compiler makes
import Foundation
enum Shape: Codable {
    case circle(radius: Double, name: String = "c"), none, pair(Int, Int?), hidden(Int = 4)
    enum CodingKeys: String, CodingKey { case circle = "C", none, pair, hidden }
    enum CircleCodingKeys: String, CodingKey { case radius = "r" }
    enum HiddenCodingKeys: CodingKey {}
}
enum Partly: Codable { case kept(Int), dropped(Int); enum CodingKeys: CodingKey { case kept } }
func told<T: Decodable>(_ t: T.Type, _ s: String) { do { print(try JSONDecoder().decode(t, from: Data(s.utf8))) } catch { print(error) } }
enum Odd: Codable { case url_path(_ a: Int), URLString(x: Int), x1(_0: Int, Int), `default`(Int), éa(n: Int) }
func go() throws {
    let e = JSONEncoder(); e.outputFormatting = .sortedKeys
    for s in [Shape.circle(radius: 2, name: "x"), .none, .pair(1, nil), .pair(1, 2), .hidden(9)] { print(String(decoding: try e.encode(s), as: UTF8.self)) }
    print(try JSONDecoder().decode([Shape].self, from: Data(#"[{"C":{"r":3}},{"none":{}},{"pair":{"_0":1}},{"hidden":{}}]"#.utf8)))
    told(Shape.self, #"{"C":{}}"#); told(Shape.self, #"{"pair":{}}"#); told(Shape.self, "{}"); told(Shape.self, #"{"none":{},"pair":{"_0":1}}"#); told(Shape.self, #"{"pair":5}"#)
    told(Partly.self, #"{"kept":{"_0":1}}"#); told(Partly.self, #"{"dropped":{"_0":1}}"#)
    print(String(decoding: try e.encode(Partly.kept(3)), as: UTF8.self)); do { print(try e.encode(Partly.dropped(3))) } catch let EncodingError.invalidValue(v, c) { print("not encoded:", v, c.debugDescription) }
    for s in ["{\"url_path\":{}}", "{\"URLString\":{}}", "{\"x1\":{\"_1\":1}}", "{\"default\":{}}", "{\"éa\":{}}"] { told(Odd.self, s) }
    print(String(decoding: try e.encode([Odd.url_path(1), .URLString(x: 2), .x1(_0: 3, 4), .default(5), .éa(n: 6)]), as: UTF8.self))
}
try go()
