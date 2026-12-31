topic = "read "
func shown(_ v: Any) -> String {
    switch v {
    case let s as String: return "\"\(s)\""
    case let a as [Any]: return "[" + a.map(shown).joined(separator: ", ") + "]"
    case let d as [String: Any]: return "{" + d.sorted { $0.key < $1.key }.map { "\($0): \(shown($1))" }.joined(separator: ", ") + "}"
    case is NSNull: return "null"
    case let n as NSNumber: return "\(n)"
    default: return "?\(v)"
    }
}
let texts = [
    "", " ", "{}", "[]", "[1]", "[1,]", "[,1]", "{\"a\"}", "{\"a\":}", "{\"a\":1,}", "{a:1}", "{\"a\":1 \"b\":2}", "[1 2]", "[", "{", "{\"a\"", "{\"a\":", "{\"a\":1", "[1", "\"a", "\"a\"", "1", "null", "true", "nul", "tru", "[tru]", "[nulL]", "[1]x", "{} {}",
    "[01]", "[-]", "[-1]", "[1.]", "[.5]", "[1e]", "[1e5]", "[1E+5]", "[1e-5]", "[1.5]", "[1.0]", "[100]", "[-0]", "[-0.0]", "[+1]", "[1.5e300]", "[1e400]", "[9223372036854775807]", "[9223372036854775808]", "[18446744073709551615]", "[18446744073709551616]", "[-9223372036854775808]", "[-9223372036854775809]", "[0.1]", "[0.30000000000000004]", "[123456789012345678901234567890]", "[3.141592653589793238462643]",
    "[\"\\n\\t\\r\\b\\f\\/\\\\\\\"\"]", "[\"\\u00e9\"]", "[\"\\ud83d\\ude00\"]", "[\"\\ud83d\"]", "[\"\\ude00\"]", "[\"\\ud83dx\"]", "[\"\\u12\"]", "[\"\\uzzzz\"]", "[\"\\x\"]", "[\"\\", "[\"a\nb\"]", "[\"a\tb\"]", "[\"é😀\"]", "[\"\\u0000\"]", "{\"a\":1,\"a\":2}", "{\"a\":{\"b\":[1,{\"c\":null}]}}", " \n\t{ \"a\" : [ true , false , null ] } \n", "[NaN]", "[Infinity]", "['a']", "[1]//x", "/*x*/[1]", "{\"\":1}", "{1:2}", "{\"a\":1}}", "[1]]", "[[[[1]]]]", "\u{FEFF}[1]", "{\"a\":nope}", "[1,\n2,\n  x]", "{\"a\": 1,\n \"b\": }",
]
for t in texts {
    let d = Data(t.utf8)
    trying("object \(t)") { shown(try JSONSerialization.jsonObject(with: d)) }
    trying("fragment \(t)") { shown(try JSONSerialization.jsonObject(with: d, options: .fragmentsAllowed)) }
}
for (n, b) in [("bad byte", [0x5b, 0x22, 0xff, 0x22, 0x5d]), ("cut", [0x5b, 0x22, 0xc3, 0x22, 0x5d]), ("utf16le", [0xff, 0xfe, 0x5b, 0, 0x31, 0, 0x5d, 0]), ("utf16 bare", [0x5b, 0, 0x31, 0, 0x5d, 0])] as [(String, [UInt8])] {
    trying(n) { shown(try JSONSerialization.jsonObject(with: Data(b))) }
    trying("decoder \(n)") { try JSONDecoder().decode([String].self, from: Data(b)) }
}
topic = "decode "
struct One<T: Codable>: Codable { var a: T }
struct Both: Codable, Equatable { var id: Int; var name: String?; var list: [Double]; var in_: [String: Bool]; enum CodingKeys: String, CodingKey { case id, name, list, in_ = "in" } }
enum Kind: String, Codable { case one, two }
enum Shape: Codable { case circle(radius: Double), square(Int, Int), none }
struct Snake: Codable { var firstName: String; var myURLValue: Int; var _x: Int? }
struct Nest: Codable { var a: [One<Int>] }
class Base: Codable { var x = 1 }
class Sub: Base { var y = 2; enum K: CodingKey { case y }
    override init() { super.init() }
    required init(from d: any Decoder) throws { let c = try d.container(keyedBy: K.self); y = try c.decode(Int.self, forKey: .y); try super.init(from: c.superDecoder()) }
    override func encode(to e: any Encoder) throws { var c = e.container(keyedBy: K.self); try c.encode(y, forKey: .y); try super.encode(to: c.superEncoder()) } }
func d<T: Decodable>(_ t: T.Type, _ s: String, _ set: (JSONDecoder) -> Void = { _ in }) { let j = JSONDecoder(); set(j); trying("\(t) \(s)") { try j.decode(t, from: Data(s.utf8)) } }
for t in ["", "{", "[1,]", "x", "nul", "{\"a\":1]", "\"abc", "[1] 2", "{\"a\" 1}", "[\"\\q\"]", "[1,\n 2,\n x]", "[tru]", "[01]", "[1.]", "[\"\\ud83d\"]"] { d([Int].self, t) }
for t in ["1", "1.0", "1.5", "-1", "300", "128", "\"1\"", "true", "null", "[1]", "{}", "1e2", "1e400", "1e-400", "18446744073709551615", "9007199254740993", "0.1", "1.0e0", "-0", "123456789.123456789"] {
    d(Int.self, t); d(Int8.self, t); d(UInt.self, t); d(Double.self, t); d(Float.self, t); d(Bool.self, t); d(String.self, t); d(Int?.self, t); d(Decimal.self, t); d(UInt64.self, t)
}
d(One<Int>.self, "{}"); d(One<Int>.self, "{\"a\":null}"); d(One<Int?>.self, "{}"); d(One<Int?>.self, "{\"a\":null}"); d(One<Int>.self, "{\"a\":\"x\"}"); d(One<Int>.self, "[1]"); d(One<Int>.self, "{\"a\":1,\"a\":2}"); d(One<[Int]>.self, "{\"a\":[1,\"x\"]}")
d(One<One<[One<Int>]>>.self, "{\"a\":{\"a\":[{\"a\":1},{\"b\":1}]}}"); d(One<Kind>.self, "{\"a\":\"three\"}"); d(One<Kind>.self, "{\"a\":\"two\"}"); d(One<URL>.self, "{\"a\":\"\"}"); d(One<URL>.self, "{\"a\":\"http://a b\"}"); d(One<UUID>.self, "{\"a\":\"x\"}")
d(One<Date>.self, "{\"a\":\"x\"}"); d(One<Date>.self, "{\"a\":1.5}"); d(One<Data>.self, "{\"a\":\"aGk=\"}"); d(One<Data>.self, "{\"a\":\"a\"}"); d(One<Data>.self, "{\"a\":1}"); d([String: Int].self, "{\"a\":1,\"b\":\"x\"}"); d([Int: Int].self, "{\"1\":1}"); d([Int: Int].self, "{\"x\":1}"); d((One<[String]>).self, "{\"a\":\"x\"}")
d(One<Range<Int>>.self, "{\"a\":[3,1]}"); d(Shape.self, "{\"circle\":{\"radius\":1}}"); d(Shape.self, "{\"square\":{\"_0\":1,\"_1\":2}}"); d(Shape.self, "{\"none\":{}}"); d(Shape.self, "{\"other\":{}}"); d(Shape.self, "{}"); d(Shape.self, "{\"none\":{},\"circle\":{}}"); d(Both.self, "{\"id\":1,\"list\":[1,2.5],\"in\":{\"t\":true}}"); d(Both.self, "{\"id\":1,\"list\":[1,true],\"in\":{}}"); d(Set<Int>.self, "[1,1]"); d([Int?].self, "[1,null]"); d([Int].self, "[1,null]")
d(Decimal.self, "12345678901234567890.123456789"); d([Date].self, "[\"2024-01-02T03:04:05Z\"]") { $0.dateDecodingStrategy = .iso8601 }; d([Date].self, "[\"2024-01-02T03:04:05.123Z\"]") { $0.dateDecodingStrategy = .iso8601 }; d([Date].self, "[\"x\"]") { $0.dateDecodingStrategy = .iso8601 }; d([Date].self, "[1.5]") { $0.dateDecodingStrategy = .secondsSince1970 }; d([Date].self, "[1500]") { $0.dateDecodingStrategy = .millisecondsSince1970 }
let day = DateFormatter(); day.locale = Locale(identifier: "en_US_POSIX"); day.timeZone = TimeZone(identifier: "GMT"); day.dateFormat = "yyyy-MM-dd"
d([Date].self, "[\"2024-02-03\"]") { $0.dateDecodingStrategy = .formatted(day) }; d([Date].self, "[\"2024\"]") { $0.dateDecodingStrategy = .formatted(day) }; d([Date].self, "[1]") { $0.dateDecodingStrategy = .custom { d in Date(timeIntervalSince1970: try d.singleValueContainer().decode(Double.self) * 10) } }
d([Double].self, "[\"inf\",\"-inf\",\"nan\",1]") { $0.nonConformingFloatDecodingStrategy = .convertFromString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan") }; d([Double].self, "[\"inf\"]"); d([Double].self, "[\"foo\"]") { $0.nonConformingFloatDecodingStrategy = .convertFromString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan") }
d(Snake.self, "{\"first_name\":\"a\",\"my_url_value\":1}") { $0.keyDecodingStrategy = .convertFromSnakeCase }; d([String: Int].self, "{\"first_name\":1,\"_a_b_\":2,\"__\":3,\"aB_cD\":4,\"a__b\":5}") { $0.keyDecodingStrategy = .convertFromSnakeCase }
struct Any_: CodingKey { var stringValue: String; var intValue: Int? { nil }; init(stringValue: String) { self.stringValue = stringValue }; init?(intValue: Int) { nil } }
struct Loose: Decodable, CustomStringConvertible { var keys: [String]; init(from d: any Decoder) throws { let c = try d.container(keyedBy: Any_.self); keys = c.allKeys.map(\.stringValue).sorted() }; var description: String { "\(keys)" } }
d(Loose.self, "{\"first_name\":1,\"_a_b_\":2,\"__\":3,\"aB_cD\":4,\"a__b\":5,\"abc_d1_e\":6,\"_\":7}") { $0.keyDecodingStrategy = .convertFromSnakeCase }
d(One<Int>.self, "{\"xa\":5}") { $0.keyDecodingStrategy = .custom { p in Any_(stringValue: String(p.last!.stringValue.dropFirst())) } }
struct Walk: Decodable { init(from d: any Decoder) throws { var u = try d.unkeyedContainer(); _ = try u.decode(Int.self); let k = try u.nestedContainer(keyedBy: Any_.self); say("walk", "\(u.count as Any) \(u.currentIndex) \(u.isAtEnd) \(k.allKeys.count) \(try k.decodeNil(forKey: Any_(stringValue: "n"))) \(k.contains(Any_(stringValue: "zz")))"); _ = try u.decode(Int.self) } }
d(Walk.self, "[1,{\"n\":null}]"); d(Walk.self, "[1,{\"n\":null},\"q\"]"); d(Walk.self, "[1]"); d(Walk.self, "[1,2]")
topic = "encode "
func e<T: Encodable>(_ n: String, _ v: T, _ f: JSONEncoder.OutputFormatting = [.sortedKeys], _ set: (JSONEncoder) -> Void = { _ in }) { let j = JSONEncoder(); j.outputFormatting = f; set(j); trying(n) { String(decoding: try j.encode(v), as: UTF8.self) } }
e("ints", [1, -1, Int.max, Int.min]); e("doubles", [1.0, 1.5, 0.1, 1e100, 1e-7, 123456789012345680, -0.0, 1e16, 1e15, 5e-324, .pi]); e("floats", [1.5 as Float, 0.1, 1e10, 16777216]); e("nan", [Double.nan]); e("inf in key", ["a": [1, Double.infinity]]); e("bools", [true, false]); e("nulls", [1, nil, 2] as [Int?]); e("strings", ["a\"b\\c/d", "\n\t\r\u{8}\u{c}\u{0}\u{1f}\u{7f}", "é😀\u{2028}"]); e("slashes", ["a/b"], [.withoutEscapingSlashes])
e("top string", "x"); e("top int", 1); e("top nil", Int?.none); e("top date", Date(timeIntervalSinceReferenceDate: 1.25)); e("dict", ["b": 1, "a": 2, "B": 3, "á": 4, "a10": 5, "a9": 6]); e("int dict", [1: 2]); e("struct", Both(id: 1, name: nil, list: [1, 2.5], in_: ["t": true])); e("struct 2", Both(id: 1, name: "x", list: [], in_: [:]))
e("pretty", Both(id: 1, name: "x", list: [1, 2], in_: [:]), [.prettyPrinted, .sortedKeys]); e("pretty empty", [[Int]](), [.prettyPrinted]); e("pretty nested", ["a": [[1], []], "b": [[2, 3]]], [.prettyPrinted, .sortedKeys]); e("pretty empty dict", ["x": [String: Int]()], [.prettyPrinted])
e("shape", [Shape.circle(radius: 1), .square(1, 2), .none]); e("sub", Sub()); e("url", [URL(string: "http://a/b?c")!]); e("uuid", [UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F")!]); e("data", [Data("hi".utf8)]); e("data deferred", [Data("hi".utf8)]) { $0.dataEncodingStrategy = .deferredToData }; e("data custom", [Data("hi".utf8)]) { $0.dataEncodingStrategy = .custom { d, e in var c = e.singleValueContainer(); try c.encode(d.count) } }
let when = Date(timeIntervalSince1970: 1704164645.123)
e("date", [when]); e("date 1970", [when]) { $0.dateEncodingStrategy = .secondsSince1970 }; e("date ms", [when]) { $0.dateEncodingStrategy = .millisecondsSince1970 }; e("date iso", [when]) { $0.dateEncodingStrategy = .iso8601 }; e("date formatted", [when]) { $0.dateEncodingStrategy = .formatted(day) }; e("date custom nothing", [when]) { $0.dateEncodingStrategy = .custom { _, _ in } }
e("snake", Snake(firstName: "a", myURLValue: 1, _x: 2)) { $0.keyEncodingStrategy = .convertToSnakeCase }; e("snake dict", ["firstName": 1]) { $0.keyEncodingStrategy = .convertToSnakeCase }; e("nonconforming", [Double.infinity, -.infinity, .nan]) { $0.nonConformingFloatEncodingStrategy = .convertToString(positiveInfinity: "+", negativeInfinity: "-", nan: "?") }
e("decimal", [Decimal(string: "12345678901234567890.123456789")!, Decimal(5)]); e("nested error", ["a": [One(a: Double.nan)]]); e("optional struct", One<Int?>(a: nil)); e("key nil", ["a": Int?.none]); e("range", [1..<3]); e("big", [UInt64.max]); e("locale", [Locale(identifier: "en_US")]); e("set", Set([1]))
struct Nothing: Encodable { func encode(to e: any Encoder) throws {} }; e("nothing", Nothing()); e("nothing in", [Nothing()]); e("nothing key", ["a": Nothing()])
topic = "write "
func w(_ n: String, _ v: Any, _ o: JSONSerialization.WritingOptions = [.sortedKeys]) { say("valid \(n)", JSONSerialization.isValidJSONObject(v)); trying(n) { String(decoding: try JSONSerialization.data(withJSONObject: v, options: o), as: UTF8.self) } }
w("plain", ["a": 1, "b": [true, false, NSNull(), 1.5, "x/y", -3, 0.1, 1e30, 1.0] as [Any], "c": ["z": 1]] as [String: Any]); w("pretty", ["a": 1, "b": [1, 2], "c": [String: Any](), "d": [Any]()] as [String: Any], [.prettyPrinted, .sortedKeys]); w("order", ["b": 1, "a": 2, "B": 3, "á": 4, "a10": 5, "a9": 6]); w("slash", ["a/b"], [.withoutEscapingSlashes]); w("escapes", ["\n\t\r\u{8}\u{c}\u{1}\"\\\u{7f}é"])
trying("fragment") { String(decoding: try JSONSerialization.data(withJSONObject: "x", options: .fragmentsAllowed), as: UTF8.self) }; trying("fragment number") { String(decoding: try JSONSerialization.data(withJSONObject: 5, options: .fragmentsAllowed), as: UTF8.self) }
say("valid number", JSONSerialization.isValidJSONObject(5)); say("valid date", JSONSerialization.isValidJSONObject([Date()])); say("valid nan", JSONSerialization.isValidJSONObject([Double.nan])); say("valid key", JSONSerialization.isValidJSONObject([1: 2]))
w("numbers", [NSNumber(value: true), NSNumber(value: 1), NSNumber(value: 1.5), NSNumber(value: UInt64.max), NSNumber(value: Float(0.1)), NSNumber(value: 100.0), NSNumber(value: 1e21), NSNumber(value: 1e-10), NSNumber(value: 123456.789), NSNumber(value: Int8(-5)), NSDecimalNumber(string: "1.50")])
