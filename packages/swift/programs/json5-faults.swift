// What JSONDecoder and JSONSerialization say of JSON5 that is none, and of what only one of them reads; what it prints is the Mac's.
import Foundation
func said(_ e: any Error) -> String {
    guard let d = e as? DecodingError else { return "\((e as NSError).code) \((e as NSError).userInfo[NSDebugDescriptionErrorKey] ?? "")" }
    switch d {
    case .dataCorrupted(let c): return "corrupt \(c.codingPath.map(\.stringValue)) \(c.debugDescription) | \(c.underlyingError.map { "\(($0 as NSError).code) \(($0 as NSError).userInfo[NSDebugDescriptionErrorKey] ?? "")" } ?? "-")"
    case .typeMismatch(let t, let c): return "mismatch \(t) \(c.debugDescription)"
    case .valueNotFound(let t, let c): return "none \(t) \(c.debugDescription)"
    case .keyNotFound(let k, let c): return "key \(k.stringValue) \(c.debugDescription)"
    @unknown default: return "?"
    }
}
func d<T: Decodable>(_ t: T.Type, _ s: String, _ top: Bool = false) -> String {
    let j = JSONDecoder(); j.allowsJSON5 = true; j.assumesTopLevelDictionary = top
    do { return "\(try j.decode(t, from: Data(s.utf8)))" } catch { return said(error) }
}
func o(_ s: String, _ more: JSONSerialization.ReadingOptions = []) -> String {
    do { let v = try JSONSerialization.jsonObject(with: Data(s.utf8), options: (more.isEmpty ? [.json5Allowed, .fragmentsAllowed] : [.json5Allowed] as JSONSerialization.ReadingOptions).union(more)); return "\(type(of: v) is AnyClass) \(v)".replacingOccurrences(of: "\n", with: "") } catch { return said(error) }
}
func numbers() {
    for s in ["1", "+1", "-1", "0x1F", "-0xff", "0XaB", ".5", "5.", "-.5", "+.5", "5.e2", "1e+2", "01", "0", "-0", "Infinity", "-Infinity", "+Infinity", "NaN", "-NaN", "nan", "infinity", "0x", "0xG", ".", "-", "+", "1_0", "9007199254740993", "0xFFFFFFFFFFFFFFFF", "0x1FFFFFFFFFFFFFFFF", "1.0", "0x1.8", "1e400", "- 1", "0x1p3"] {
        print(s, "|", d(Int.self, s), "|", d(Double.self, s), "|", d(Decimal.self, s), "|", o(s))
    }
}
func texts() {
    for s in [#"'a'"#, #""a'b""#, #"'a"b'"#, #"'a\'b'"#, #""\x41\v\0\b""#, #""a\qb""#, "'a\\\nb'", "'a\\\r\nb'", "'a\nb'", "\"a\u{2028}b\"", #"'\u00e9\ud83d\ude00'"#, #"'\x4'"#, #"'\xzz'"#, #"'\01'"#, #"'\1'"#, "'a", "\"a\tb\"", "a", "true", "True", "null", "'\u{1}'", "''"] {
        print(s.debugDescription, "|", d(String.self, s).debugDescription, "|", o(s).debugDescription)
    }
}
func more() {
    for s in ["[-]", "[- 1]", "[.]", "[0x]", "[+,1]", "-a", ".a", "0xfg", "1.e", "1e", "1ex", "[1e]", "0x1_", "-0x", "--1", "+-1", "-.", "[1.5.2]", "1 2", "[nu", "tru", "fals", "[Inf]", "-Inf", "N", "0x7FFFFFFFFFFFFFFF", "0x8000000000000000", "-0x8000000000000000", "1E5", "0e0", "-0x0", "00", "-01"] { print(s, "|", d(Int.self, s), "|", d(Double.self, s), "|", d([Int].self, s), "|", o(s)) }
    for s in [#"'\0'"#, #"'\0a'"#, #"'\v'"#, #"'\/'"#, #"'\a'"#, #"'\u12'"#, #"'\u12zz'"#, #"'\ud800'"#, #"'\udc00'"#, "'\\\u{2028}'", "'\\\ra'", "'\\\u{e9}'", "'\ra'", "'\r\na'", "'\u{7f}'", #"'\x"#, #"'\xe9'"#, "'\\", "'a\\"] { print(s.debugDescription, "|", d(String.self, s).debugDescription, "|", o(s).debugDescription) }
    for s in ["{a.b:1}", "{a+b:1}", "{a/b:1}", "{a//b\n:1}", "{a'b:1}", "{a\"b:1}", "{a,b:1}", "{a}", "{a]:1}", "{-a:1}", "{a\\:1}", "{\\x41:1}", "{a\u{a0}:1}", "{a\tb:1}", "{a\n:1}", "{\u{2160}:1}", "{a\u{300}:1}", "{\u{300}:1}", "{😀:1}", "{a😀:1}", "{a:1,b}", "{'a", "{'a'", "{a:1,", "[1,", "[", "{", "{a:/", "/*", "[1]/", "[1]//", "{/", "{\u{a0}a:1}"] { print(s.debugDescription, "|", d([String: Int].self, s), "|", o(s)) }
    let p = JSONDecoder()
    for s in ["\"a\tb\"", "\"a\nb\"", "\"a\r\nb\"", "\"\u{1}\"", "[1,\n2\n,x]", "[1,\r\n2,x]", "[\"a\n\",1]"] { do { print(s.debugDescription, try p.decode([String].self, from: Data(s.utf8))) } catch { print(s.debugDescription, said(error)) }; do { print("  ", try JSONSerialization.jsonObject(with: Data(s.utf8), options: .fragmentsAllowed)) } catch { print("  ", said(error)) } }
}
func rest() {
    for s in ["a:1", "{a:1}", "\"a\":1,", "a:1,b:2", "", "a:1}", "[1]", "1", "// x\na:1", " a : 1 ", "a", "a 1"] { print(s.debugDescription, "|", d([String: Int].self, s, true), "|", o(s, .topLevelDictionaryAssumed)) }
    let plain = JSONDecoder(); plain.assumesTopLevelDictionary = true
    for s in ["\"a\":1", "{\"a\":1}", "a:1", "\"a\":1,", "[1]", ""] { do { print(s, try plain.decode([String: Int].self, from: Data(s.utf8))) } catch { print(s, said(error)) }; do { print(" ", "\(try JSONSerialization.jsonObject(with: Data(s.utf8), options: .topLevelDictionaryAssumed))".replacingOccurrences(of: "\n", with: "")) } catch { print(" ", said(error)) } }
}
struct A: Codable { var unquoted: String, singleQuotes: String, lineBreaks: String, hexadecimal: Int, leadingDecimalPoint: Double, andTrailing: Double, positiveSign: Int, trailingComma: String, andIn: [String], backwardsCompatible: String }
func all() {
    let s = """
    {
      // comments
      unquoted: 'and you can quote me on that',
      singleQuotes: 'I can use "double quotes" here',
      lineBreaks: "Look, Mom! \\
    No \\\\n's!",
      hexadecimal: 0xdecaf,
      leadingDecimalPoint: .8675309, andTrailing: 8675309.,
      positiveSign: +1,
      trailingComma: 'in objects', andIn: ['arrays',],
      "backwardsCompatible": "with JSON",
    }
    """
    print(d(A.self, s)); print(d([String: String].self, "{a:'x', b: y}"), d([Double].self, "[1, 'x', 0x10]"), d([Int8].self, "[0x7f, 0x80]"), d([UInt64].self, "[0xFFFFFFFFFFFFFFFF, +3]"), d([Bool].self, "[true, false,]"), d([Int?].self, "[null, 1]"), d([Date].self, "[+5.]"), d([URL].self, "['http://a.b']"), d([Float].self, "[-Infinity, .25]"))
}
more(); rest(); all()
