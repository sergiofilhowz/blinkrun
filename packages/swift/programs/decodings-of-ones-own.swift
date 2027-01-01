import Foundation
@propertyWrapper struct Loose: Codable, Equatable { var wrappedValue: Int; init(wrappedValue: Int) { self.wrappedValue = wrappedValue }
  init(from d: any Decoder) throws { let c = try d.singleValueContainer(); if let i = try? c.decode(Int.self) { wrappedValue = i } else { wrappedValue = Int(try c.decode(String.self)) ?? 0 } }
  func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(wrappedValue) } }
extension KeyedDecodingContainer {
  func decode(_ t: Loose.Type, forKey k: Key) throws -> Loose { try decodeIfPresent(t, forKey: k) ?? Loose(wrappedValue: -1) }
  func decode(_ t: Bool.Type, forKey k: Key) throws -> Bool { if let i = try? decode(Int.self, forKey: k) { return i != 0 }; return try decodeIfPresent(t, forKey: k) ?? false }
  func decodeIfPresent(_ t: String.Type, forKey k: Key) throws -> String? { contains(k) ? "<" + (try decode(String.self, forKey: k)) + ">" : nil }
}
struct S: Codable { @Loose var a: Int; var b: Bool; var c: String?; var d: String; var e: [Bool] }
final class C: Codable { @Loose var a = 1; var b: Bool; var n: Box<Bool> }
struct Box<T: Codable>: Codable { var v: T; var b: Bool }
enum E: Codable { case x(Bool, s: String?) }
let d = JSONDecoder()
print(try d.decode(S.self, from: Data(#"{"d": "q", "e": [true]}"#.utf8)))
print(try d.decode(S.self, from: Data(#"{"a": "12", "b": 1, "c": "x", "d": "q", "e": []}"#.utf8)))
let c = try d.decode(C.self, from: Data(#"{"b": 1, "n": {"v": true, "b": 1}}"#.utf8)); print(c.a, c.b, c.n)
do { print(try d.decode(Box<Bool>.self, from: Data(#"{"v": 1, "b": 1}"#.utf8))) } catch { print("no") }
do { print(try d.decode(E.self, from: Data(#"{"x": {"_0": 1, "s": "t"}}"#.utf8))) } catch { print("no") }
extension KeyedEncodingContainer { mutating func encode(_ v: Bool, forKey k: Key) throws { try encode(v ? 1 : 0, forKey: k) } }
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
func t<V: Encodable>(_ v: V) throws { print(String(decoding: try e.encode(v), as: UTF8.self)) }
try t(E.x(true, s: nil)); try t(E.x(false, s: "a")); try t(c); try t(Box(v: true, b: true))
print(try JSONDecoder().decode(E.self, from: Data(#"{"x": {"_0": true}}"#.utf8)))
