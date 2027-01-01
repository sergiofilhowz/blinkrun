// An `encode(to:)` or an `init(from:)` that isn't a coder's leaves what is made by itself
import Foundation
struct Columns { var all: [String: Int] = [:] }
protocol Writes { func encode(to box: inout Columns) throws }
extension Writes where Self: Encodable { func encode(to box: inout Columns) throws { box.all["made"] = 1 } }
struct Both: Codable, Writes { var a = 1, b = "x" }
struct Own: Encodable, Writes { var a = 1; func encode(to box: inout Columns) { box.all["own"] = 2 } }
struct Read: Codable { var a = 1; init() {}; init(from data: Data) throws { self = try JSONDecoder().decode(Read.self, from: data) } }
func otherEncodes() throws {
    var b = Columns()
    try Both().encode(to: &b)
    Own().encode(to: &b)
    print(b.all.sorted { $0.key < $1.key }.map { $0.key })
    let e = JSONEncoder()
    e.outputFormatting = [.sortedKeys]
    print(String(decoding: try e.encode(Both()), as: UTF8.self), String(decoding: try e.encode(Own()), as: UTF8.self))
    print(try Read(from: Data(#"{"a": 4}"#.utf8)))
}
try otherEncodes()
