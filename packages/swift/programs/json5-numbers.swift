import Foundation
func why(_ e: any Error) -> String {
    if case DecodingError.dataCorrupted(let c) = e { return "corrupted \(c.codingPath.map(\.stringValue)) \(c.debugDescription) / " + (c.underlyingError.map { why($0) } ?? "-") }
    let n = e as NSError
    return "\(n.domain) \(n.code) \(n.userInfo[NSDebugDescriptionErrorKey] ?? "-") \(n.userInfo["NSJSONSerializationErrorIndex"] ?? "-")"
}
func t<T: Decodable>(_ s: String, _ type: T.Type, _ five: Bool = true) { let d = JSONDecoder(); d.allowsJSON5 = five; do { print(s.debugDescription, type, try d.decode(T.self, from: Data(s.utf8))) } catch { print(s.debugDescription, type, why(error)) } }
t("\"a\nb\"", String.self, false); t("\"ab\u{1}\"", String.self, false)
t("-9223372036854775808", Int.self, false); t("-9223372036854775808", Int.self)
t("0xFFFFFFFFFFFFFFFF", UInt64.self); t("0x1F", Double.self); t("0x1F", Float.self); t("0x1F", Int8.self); t("0xFF", Int8.self); t("0xFFFFFFFFFFFFFFFF", Int.self); t("-0x1F", Int.self); t("+0x1F", Double.self); t("0x1F", Decimal.self)
for s in ["Infinity", "-Infinity", "NaN", "1abc", "+", "-", ".", "1.2.3", "01", "1e", "1e400", "Inf", "0x", "0xg", "+-1", "5.", ".5", "+1", "- 1"] { t(s, Double.self); t(s, Int.self); t(s, Float.self); t(s, Decimal.self) }
print(try JSONSerialization.jsonObject(with: Data("[-9223372036854775808, 9223372036854775807]".utf8)))
