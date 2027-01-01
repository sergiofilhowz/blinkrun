// What has nothing to read is read from anything, and is written as an object.
import Foundation
struct Empty: Codable {}
class Base: Codable {}
class Below: Base { var n = 1 }
struct Holds: Codable { var e: Empty; var o: Empty? }
func read<T: Codable>(_ t: T.Type, _ s: String) {
    do { print(t, s, String(decoding: try JSONEncoder().encode(JSONDecoder().decode(t, from: Data(s.utf8))), as: UTF8.self)) } catch { print(t, s, "no") }
}
for s in ["1", "[]", "{}", "null", "\"a\""] { read(Empty.self, s); read(Base.self, s); read(Below.self, s) }
read(Holds.self, #"{"e": 1}"#); read(Holds.self, #"{"e": null, "o": null}"#); read(Holds.self, "{}"); read([Empty].self, "[1, {}, null]")
