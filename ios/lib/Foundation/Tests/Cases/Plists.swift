// Property lists, as XML, as bytes and as the old text, through PropertyListSerialization and the coders.
func plain(_ v: Any?) -> String {
    switch v {
    case nil: return "nil"
    case let d as [String: Any]: return "{" + d.keys.sorted().map { "\($0): \(plain(d[$0]))" }.joined(separator: ", ") + "}"
    case let a as [Any]: return "[" + a.map { plain($0) }.joined(separator: ", ") + "]"
    case let d as Data: return "<" + d.map { String($0, radix: 16) }.joined(separator: " ") + ">"
    case let d as Date: return "@\(d.timeIntervalSince1970)"
    case let s as String: return "\"\(s)\""
    case let n as NSNumber: return "\(String(cString: n.objCType)) \(n)"
    default: return "\(v!)"
    }
}
func told(_ e: Error) -> String { let n = e as NSError; return "\(n.domain) \(n.code) \(n.localizedDescription) \(n.userInfo["NSDebugDescription"] ?? "-")" }
func read(_ name: String, _ d: Data) {
    var f = PropertyListSerialization.PropertyListFormat.xml
    do { let v = try PropertyListSerialization.propertyList(from: d, options: [], format: &f); say(name, "\(f.rawValue) \(plain(v))") } catch { say(name, told(error)) }
}
let head = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n"
topic = "xml "
for s in ["<string>a</string>", "<string></string>", "<string/>", "<string> a \n b </string>", "<string>&lt;&gt;&amp;&quot;&apos;&#65;&#x42;&#x1F468;</string>", "<string>&nope;</string>", "<string>&#0;</string>", "<string><![CDATA[a<b>&amp;]]></string>", "<string>x<![CDATA[y]]>z</string>", "<string>a<!-- c -->b</string>", "<integer>42</integer>", "<integer>-42</integer>", "<integer>+7</integer>", "<integer> 7 </integer>", "<integer>0x1F</integer>", "<integer>0x</integer>", "<integer>-</integer>", "<integer> </integer>", "<integer> 7</integer>", "<integer>- 7</integer>", "<integer>007</integer>", "<integer>-0</integer>", "<real> 1.5 </real>", "<real>1.5x</real>", "<real>0x10</real>", "<date>12024-07-01T12:34:56Z</date>", "<date>2024-07-01T12:34:56</date>", "<date> 2024-07-01T12:34:56Z</date>", "<date>2024-13-41T25:61:61Z</date>", "<data>a</data>", "<data>aGVsbG8=aGk=</data>", "<data>aGk=</data>", "<data>aG k=</data>", "<true>x</true>", "<integer>5<!-- c --></integer>", "<integer>-0x1F</integer>", "<integer>9223372036854775807</integer>", "<integer>9223372036854775808</integer>", "<integer>18446744073709551615</integer>", "<integer>18446744073709551616</integer>", "<integer>-9223372036854775808</integer>", "<integer>-9223372036854775809</integer>", "<integer>1.5</integer>", "<integer>a</integer>", "<integer></integer>", "<integer/>", "<real>1.5</real>", "<real>-1e10</real>", "<real>nan</real>", "<real>inf</real>", "<real>-infinity</real>", "<real>+infinity</real>", "<real>abc</real>", "<real></real>", "<real/>", "<real>1</real>", "<true/>", "<false/>", "<true></true>", "<date>2024-07-01T12:34:56Z</date>", "<date>2024-7-1T12:34:56Z</date>", "<date>2024-07-01</date>", "<date>2024-07-01T12:34:56.5Z</date>", "<date>-0100-07-01T12:34:56Z</date>", "<date></date>", "<data>aGVsbG8=</data>", "<data>\n\taGVs\n\tbG8=\n</data>", "<data></data>", "<data/>", "<data>!!</data>", "<data>aGVsbG8</data>", "<array/>", "<array></array>", "<array><string>a</string><integer>1</integer></array>", "<dict/>", "<dict></dict>", "<dict><key>a</key><string>b</string></dict>", "<dict><key>a</key></dict>", "<dict><string>a</string></dict>", "<dict><key>a</key><key>b</key></dict>", "<dict><key>a</key><integer>1</integer><key>a</key><integer>2</integer></dict>", "<dict><key/><integer>1</integer></dict>", "<dict><key>a&amp;b</key><array><dict><key>c</key><true/></dict></array></dict>", "<array><array><array/></array></array>", "", "<foo/>", "<string>a", "<string>a</strin>", "<array><string>a</string>", "<string>a</string><string>b</string>", "<array>text</array>", "<!-- c --><string>a</string><!-- d -->", "<key>a</key>", "<string >a</string >", "<string a=\"b\">a</string>", "<date>2024-02-30T00:00:00Z</date>"] { read(s, Data((head + s + "\n</plist>\n").utf8)) }
for s in ["<plist version=\"1.0\"><string>a</string></plist>", "<plist><string>a</string></plist>", "<string>a</string>", "<array><string>a</string></array>", "<?xml version=\"1.0\"?><plist/>", "<?xml version=\"1.0\"?>", "<", "<plist", "  <plist><true/></plist>", "\u{FEFF}<plist><true/></plist>", "<plist><true/></plist> x", "<plist><string>é</string></plist>", "<!DOCTYPE plist [<!ENTITY a \"b\">]><plist><string>x</string></plist>"] { read(s, Data(s.utf8)) }
read("utf16", (head.replacingOccurrences(of: "UTF-8", with: "UTF-16") + "<string>olá</string></plist>").data(using: .utf16)!)
read("latin", (head.replacingOccurrences(of: "UTF-8", with: "ISO-8859-1") + "<string>olá</string></plist>").data(using: .isoLatin1)!)
topic = "old "
for s in ["", " ", "a", "a b", "\"a b\"", "'a b'", "{}", "()", "(a, b)", "(a, b,)", "(a b)", "{a = b;}", "{a = b}", "{a = b; c = (d, e); f = {g = h;};}", "a = b;", "a = b; c = d;", "{a;}", "\"a\\\"b\\n\\t\\\\\"", "\"\\U00e9\\101\"", "<0102 ff>", "<0>", "<zz>", "/* c */ {a = b; // d\n}", "{a = 1; b = 1.5; c = YES;}", "{\"k k\" = \"v v\";}", "(", "{", "{a", "{a =", "\"a", "a-b.c/d:e_f$g", "a@b", "<*I5>", "<*BY>", "<*R1.5>", "<*D2024-07-01 12:34:56 +0000>", "\"key\" = \"value\";\n\"é\" = \"ü\";", "é", "\"é\"", "{a = b;} c", ")", ";"] { read(s, Data(s.utf8)) }

topic = "write "
let date = Date(timeIntervalSince1970: 1_719_837_296.75)
let values: [(String, Any)] = [("string", "a"), ("signs", "<a>&\"'é\u{1F468}\n\t"), ("empty", ""), ("controls", "a\u{1}b"), ("int", 42), ("minus", -42), ("big", Int64.max), ("least", Int64.min), ("unsigned", UInt64.max), ("double", 1.5), ("third", 1.0 / 3), ("whole", 2.0), ("tiny", 1e-300), ("nan", Double.nan), ("inf", Double.infinity), ("-inf", -Double.infinity), ("float", Float(0.1)), ("true", true), ("false", false), ("date", date), ("old date", Date(timeIntervalSince1970: -1e10)), ("data", Data("hello".utf8)), ("long data", Data((0..<100).map { UInt8($0) })), ("no data", Data()), ("array", ["a", 1, true, 2.5] as [Any]), ("no array", [Any]()), ("dict", ["é": 1] as [String: Any]), ("several", ["b": 1, "a": "x", "C": [1, 2], "é": false, "aa": 1, "B": 2, "10": 1, "9": 2] as [String: Any]), ("no dict", [String: Any]()), ("deep", ["a": [["b": ["c": [Data([1]), date]]]]] as [String: Any]), ("shared", ["same", "same", "other", 5, 5, 5.0] as [Any]), ("long", (0..<20).map { "item \($0)" }), ("many", (0..<300).map { $0 * 1000 }), ("wide", "日本語"), ("long wide", String(repeating: "é", count: 20))]
for (n, v) in values {
    for f in [PropertyListSerialization.PropertyListFormat.xml, .binary] {
        do {
            let d = try PropertyListSerialization.data(fromPropertyList: v, format: f, options: 0)
            say("\(n) \(f.rawValue)", f == .xml ? String(decoding: d, as: UTF8.self).replacingOccurrences(of: head, with: "") : n == "several" ? "\(d.count)" : d.map { String($0, radix: 16) }.joined(separator: " "))
            read("\(n) \(f.rawValue) back", d)
        } catch { say("\(n) \(f.rawValue)", told(error)) }
    }
}
trying("not a value") { do { return try PropertyListSerialization.data(fromPropertyList: ["a": NSNull()], format: .xml, options: 0).count } catch { return "\((error as NSError).domain) \((error as NSError).code)" } }
say("valid", [PropertyListSerialization.propertyList(["a": 1], isValidFor: .xml), PropertyListSerialization.propertyList(["a": NSNull()], isValidFor: .xml), PropertyListSerialization.propertyList([1: 1], isValidFor: .binary), PropertyListSerialization.propertyList(Date(), isValidFor: .binary)])
do {
    let d = try PropertyListSerialization.data(fromPropertyList: ["a": ["b"]], format: .xml, options: 0)
    let m = try PropertyListSerialization.propertyList(from: d, options: .mutableContainers, format: nil)
    say("mutable", [m is NSMutableDictionary, (m as? NSMutableDictionary)?["a"] is NSMutableArray])
} catch { say("mutable", told(error)) }
topic = "broken bytes "
let good = try! PropertyListSerialization.data(fromPropertyList: ["b": ["c", "d", 1] as [Any]] as [String: Any], format: .binary, options: 0)
for n in [0, 5, 7, 8, 20, 39, 40, good.count - 1] { read("cut \(n)", good.prefix(n)) }
for (i, x) in [(good.count - 1, UInt8(200)), (good.count - 26, 0), (good.count - 25, 9), (good.count - 9, 77), (8, 0xff)] { var d = good; d[i] = x; read("changed \(i - good.count) \(x)", d) }

topic = "coded "
struct Inner: Codable, Equatable { var a: Int, b: String?, c: [Double], d: Date, e: Data, f: Bool, g: URL, h: Float, i: UInt8, j: [String: Int], k: Kind }
enum Kind: String, Codable { case one, two }
struct Outer: Codable, Equatable { var x: [Inner], y: Inner?, z: [Int: String], u: UUID, w: Decimal }
let inner = Inner(a: 1, b: nil, c: [1, 2.5], d: Date(timeIntervalSince1970: 1_719_837_296), e: Data([1, 2, 3]), f: true, g: URL(string: "http://a/b")!, h: 0.5, i: 255, j: ["k": 1], k: .two)
let outer = Outer(x: [inner], y: nil, z: [3: "c"], u: UUID(uuidString: "12345678-1234-1234-1234-1234567890AB")!, w: Decimal(string: "1.25")!)
for f in [PropertyListSerialization.PropertyListFormat.xml, .binary] {
    let e = PropertyListEncoder(); e.outputFormat = f
    trying("outer \(f.rawValue)") { let d = try e.encode(outer); var g = PropertyListSerialization.PropertyListFormat.openStep; let back = try PropertyListDecoder().decode(Outer.self, from: d, format: &g); return (f == .xml ? String(decoding: d, as: UTF8.self).replacingOccurrences(of: head, with: "") : "\(d.count) bytes") + " \(back == outer) \(g.rawValue)" }
}
let en = PropertyListEncoder(); en.outputFormat = .xml
trying("array") { String(decoding: try en.encode([1, 2]), as: UTF8.self).replacingOccurrences(of: head, with: "") }
trying("nils") { String(decoding: try en.encode([1, nil, 2]), as: UTF8.self).replacingOccurrences(of: head, with: "") }
trying("nils back") { try PropertyListDecoder().decode([Int?].self, from: en.encode([1, nil, 2])) }
trying("alone") { String(decoding: try en.encode(1), as: UTF8.self) }
trying("alone text") { String(decoding: try en.encode("a"), as: UTF8.self) }
trying("alone date") { String(decoding: try en.encode(date), as: UTF8.self) }
trying("alone none") { String(decoding: try en.encode(Int?.none), as: UTF8.self) }
struct Nothing: Encodable { func encode(to e: Encoder) throws {} }
trying("nothing") { String(decoding: try en.encode(Nothing()), as: UTF8.self) }
trying("nothing inside") { String(decoding: try en.encode(["a": Nothing()]), as: UTF8.self) }
struct Num<T: Codable>: Codable { var v: T }
func num<T: Codable>(_ n: String, _ xml: String, _ t: T.Type) {
    let d = Data((head + "<dict><key>v</key>" + xml + "</dict></plist>").utf8)
    trying(n) { try PropertyListDecoder().decode(Num<T>.self, from: d).v }
    trying(n + " in bytes") { try PropertyListDecoder().decode(Num<T>.self, from: PropertyListSerialization.data(fromPropertyList: PropertyListSerialization.propertyList(from: d, format: nil), format: .binary, options: 0)).v }
}
num("int of real", "<real>1</real>", Int.self); num("int of 1.5", "<real>1.5</real>", Int.self); num("double of int", "<integer>1</integer>", Double.self); num("bool of int", "<integer>1</integer>", Bool.self); num("int of bool", "<true/>", Int.self); num("int of text", "<string>1</string>", Int.self); num("text of int", "<integer>1</integer>", String.self); num("uint8 of 300", "<integer>300</integer>", UInt8.self); num("uint of -1", "<integer>-1</integer>", UInt.self); num("date of text", "<string>x</string>", Date.self); num("data of text", "<string>x</string>", Data.self); num("array of dict", "<dict/>", [Int].self); num("dict of array", "<array/>", [String: Int].self); num("array inside", "<array><integer>1</integer><string>a</string></array>", [Int].self); num("url of text", "<string>http://a b</string>", URL.self); num("null", "<string>$null</string>", String?.self); num("null text", "<string>$null</string>", String.self); num("kind", "<string>three</string>", Kind.self); num("float of real", "<real>0.1</real>", Float.self); num("float of big", "<real>1e300</real>", Float.self); num("optional", "<integer>1</integer>", Int?.self)
trying("no key") { try PropertyListDecoder().decode(Num<Int>.self, from: Data((head + "<dict><key>w</key><true/></dict></plist>").utf8)).v }
trying("not a dict") { try PropertyListDecoder().decode(Num<Int>.self, from: Data((head + "<array/></plist>").utf8)).v }
trying("deep path") { try PropertyListDecoder().decode([String: [Num<Int>]].self, from: Data((head + "<dict><key>a</key><array><dict><key>v</key><true/></dict></array></dict></plist>").utf8)) }
trying("not a list") { do { _ = try PropertyListDecoder().decode([Int].self, from: Data("{".utf8)); return "" } catch let DecodingError.dataCorrupted(c) { return "\(c.debugDescription) \(c.codingPath) \((c.underlyingError as NSError?)?.code ?? 0)" } }
