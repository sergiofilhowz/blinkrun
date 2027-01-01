import Foundation
indirect enum J: Decodable, CustomStringConvertible {
    case null, bool(Bool), int(Int), real(Double), text(String), list([J]), object([String: J])
    init(from d: any Decoder) throws {
        if let c = try? d.container(keyedBy: K.self) { var o: [String: J] = [:]; for k in c.allKeys { o[k.stringValue] = try c.decode(J.self, forKey: k) }; self = .object(o); return }
        if var c = try? d.unkeyedContainer() { var l: [J] = []; while !c.isAtEnd { l.append(try c.decode(J.self)) }; self = .list(l); return }
        let c = try d.singleValueContainer()
        if c.decodeNil() { self = .null } else if let b = try? c.decode(Bool.self) { self = .bool(b) } else if let i = try? c.decode(Int.self) { self = .int(i) } else if let r = try? c.decode(Double.self) { self = .real(r) } else { self = .text(try c.decode(String.self)) }
    }
    struct K: CodingKey { var stringValue: String; var intValue: Int? { nil }; init?(stringValue: String) { self.stringValue = stringValue }; init?(intValue: Int) { nil } }
    var description: String {
        switch self {
        case .null: "null"; case .bool(let b): "\(b)"; case .int(let i): "i\(i)"; case .real(let r): "r\(r)"; case .text(let t): t.debugDescription
        case .list(let l): "[" + l.map(\.description).joined(separator: ",") + "]"
        case .object(let o): "{" + o.keys.sorted().map { "\($0.debugDescription):\(o[$0]!)" }.joined(separator: ",") + "}"
        }
    }
}
func plain(_ x: Any) -> String {
    switch x {
    case let n as NSNumber: return CFGetTypeID(n) == CFBooleanGetTypeID() ? "\(n.boolValue)" : "\(String(cString: n.objCType))\(n)"
    case let s as String: return s.debugDescription
    case let l as [Any]: return "[" + l.map(plain).joined(separator: ",") + "]"
    case let o as [String: Any]: return "{" + o.keys.sorted().map { "\($0.debugDescription):\(plain(o[$0]!))" }.joined(separator: ",") + "}"
    default: return "null"
    }
}
func why(_ e: any Error) -> String {
    if case DecodingError.dataCorrupted(let c) = e { return "corrupted \(c.codingPath.map(\.stringValue)) \(c.debugDescription) / " + (c.underlyingError.map { why($0) } ?? "-") }
    let n = e as NSError
    return "\(n.domain) \(n.code) \(n.userInfo[NSDebugDescriptionErrorKey] ?? "-") \(n.userInfo["NSJSONSerializationErrorIndex"] ?? "-")"
}
func show(_ s: String, top: Bool = false) {
    let d = JSONDecoder(); d.allowsJSON5 = true; d.assumesTopLevelDictionary = top
    var out = ""
    do { out = "\(try d.decode(J.self, from: Data(s.utf8)))" } catch { out = why(error) }
    let o: JSONSerialization.ReadingOptions = top ? [.json5Allowed, .topLevelDictionaryAssumed] : [.json5Allowed, .fragmentsAllowed]
    var old = ""
    do { old = plain(try JSONSerialization.jsonObject(with: Data(s.utf8), options: o)) } catch { old = why(error) }
    print(s.debugDescription, top ? "top" : ""); print("   ", out); print("   ", old)
}
for s in [
    "{a: 1, 'b': 2, \"c\": 3, $d_1: 4, é: 5, \\u0061b: 6,}", "// one\n[1, /* two */ 2, // three\n 3,]", "[1,,2]", "[,]", "{,}", "{a 1}", "{1a: 1}", "{a-b: 1}", "{a:1,,}",
    "[.5, 5., +1, -.5, +.5, -5., 0x1F, -0x10, +0xff, 0X2a, 1e3, 1.5E+2, .5e1, 5.e1]", "[Infinity, -Infinity, +Infinity]", "[NaN, -NaN, +NaN]", "NaN", "Infinity", "-Infinity", "[infinity]", "[nan]", "[Inf]",
    "['it\\'s', \"it's\", 'say \"x\"', '\\x41\\v\\0', 'a\\\nb', 'a\\\r\nb', '\\q\\a', '\\u00e9']", "'a\nb'", "\"a\nb\"", "'tab\tin'", "'\\01'", "'\\1'", "'\\xg1'", "'\\u12'",
    "[01]", "[+]", "[-]", "[.]", "[0x]", "[0xg]", "[1e]", "[- 1]", "[0x1.5]", "[0x1e2]", "[0xFFFFFFFFFFFFFFFFF]", "[-0]", "[+0]", "[-0x0]", "[1.0]", "[+1.0]", "[00]", "[1_0]",
    "\u{A0}[1]\u{FEFF}", "\u{2028}[1,\u{2029}2]\u{2003}", "[1\u{B}\u{C}]", "/* never ends", "/* a */", "// a", "[1] // end", "[1] /", "[1] x", "", "  ", "{a: 1", "[1", "'abc", "{\"a\": 1, a: 2}", "/", "[1 /* x */, 2]", "{/**/a/**/:/**/1/**/}", "{true: 1, null: 2}", "{\u{200C}a: 1}", "{a\u{200C}: 1}", "undefined", "tru", "{\"\": 1, '': 2}", "[truex]", "{a: truex}", "nul",
] { show(s) }
for s in ["'\\0'", "'\\0a'", "'\\q'", "'\\a'", "'\\x41'", "'\\x00'", "'\\u0000'", "\"\\x41\"", "'a\\\nb'", "'a\\\r\nb'", "'a\\\rb'", "'a\\\u{2028}b'", "'\\'\\\"'", "'\\u00e9\\ud83d\\ude00'", "'\\ud83d'", "'\\xe9'", "'a\u{2028}b'", "'é\\n'",
  "{a\\u0062: 1}", "{a\\u00zz: 1}", "{\\u0031a: 1}", "{$: 1, _: 2}", "{π: 1}", "{€: 1}", "{a€: 1}", "{😀: 1}", "{a.b: 1}", "{a\u{301}: 1}", "{a\n:\n1}", "{a 'b': 1}", "{'a'}", "{a}", "{a:}", "{'a' 1}", "{[1]: 1}", "{1: 1}",
  "[1abc]", "[0b1]", "[1x]", "[1.2.3]", "[++1]", "[+-1]", "[1-1]", "[1.5e]", "[e1]", "[.e1]", "[+.]", "[-.]", "[5.5.]", "[0x-1]", "[--Infinity]", "[NaNa]", "[Infinityx]", "[-I]", "[+N]", "[1n]", "[-0.0]", "[-0x8000000000000000]", "[9223372036854775808]", "[+9223372036854775807]", "[123456789012345678901234567890]", "[1e400]", "[0.1e-400]",
  "[1,]", "[1,,]", "[1 2]", "['a' 'b']", "{a:1 b:2}", "{a:1,", "[1,", "[", "{", "{a", "{a:", "[1]//", "[1]/**/", "[1]/*", "/**/[1]", "[/", "[1/2]", "[1/", "['\\", "[/*", "//\r[1]", "//\u{2028}[1]", "'\u{1}'", "'\u{7f}'"] { show(s) }
for s in ["a: 1, b: 2", "{a: 1}", "a: 1,", "", "a", "// c\na: [1]\n", "'x': {y: 1}, z: 2 }", " { a: 1 } ", "[1]", "a: 1\nb: 2"] { show(s, top: true) }
let d = JSONDecoder(); d.assumesTopLevelDictionary = true
for s in ["\"a\": 1, \"b\": 2", "{\"a\": 1}", "\"a\": 1,", "", "a: 1", "[1]", " \"a\": {\"b\": 1} "] { do { print(s, try d.decode(J.self, from: Data(s.utf8))) } catch { print(s, why(error)) }
  do { print(s, plain(try JSONSerialization.jsonObject(with: Data(s.utf8), options: [.topLevelDictionaryAssumed]))) } catch { print(s, why(error)) } }
