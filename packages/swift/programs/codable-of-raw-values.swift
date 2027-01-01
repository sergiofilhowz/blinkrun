import Foundation
struct Name: RawRepresentable, Hashable, Codable, ExpressibleByStringLiteral { var rawValue: String; init(rawValue: String) { self.rawValue = rawValue }; init(stringLiteral s: String) { rawValue = s } }
struct Number: RawRepresentable, Codable { var rawValue: Int }
struct Options: OptionSet, Codable { let rawValue: UInt8; static let a = Options(rawValue: 1) }
struct Odd: RawRepresentable, Codable { struct Two: Codable { var x = 1, y = 2 }; var rawValue: Two }
struct Own: RawRepresentable, Codable { var rawValue: String; enum CodingKeys: String, CodingKey { case rawValue = "r" } }
struct Half: RawRepresentable, Encodable { var rawValue: Double }
struct Plain: RawRepresentable { var rawValue: String }
extension Plain: Codable {}
struct All: Codable { var n: Name = "apfs", m = Number(rawValue: 4), o: Options = [.a], odd = Odd(rawValue: .init()), own = Own(rawValue: "q"), p = Plain(rawValue: "p"), list: [Name] = ["a", "b"], d: [String: Number] = ["k": Number(rawValue: 1)] }
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
let text = try e.encode(All())
print(String(decoding: text, as: UTF8.self))
let back = try JSONDecoder().decode(All.self, from: text)
print(back.n, back.m, back.o, back.odd.rawValue.y, back.own, back.p, back.list)
print(String(decoding: try e.encode([Half(rawValue: 1.5)]), as: UTF8.self))
