// The paths that a program goes over most, timed. test.sh doesn't run this; ../speed.sh does, by this Foundation and by the one that Swift has for Linux.
import Foundation
import Glibc
// Each line: a name, and the least time of one round in tenths of a microsecond.
func now() -> Double { var t = timespec(); clock_gettime(CLOCK_MONOTONIC, &t); return Double(t.tv_sec) * 1e6 + Double(t.tv_nsec) / 1e3 }
nonisolated(unsafe) var sink = 0
func time(_ n: String, _ f: () -> Int) {
    var best = Double.infinity, spent = 0.0, rounds = 0
    while rounds < 3 || spent < 250_000 && rounds < 2000 { let a = now(); sink &+= f(); let t = now() - a; best = min(best, t); spent += t; rounds += 1 }
    print("\(n)\t\(Int(best * 10))")
}
struct Item: Codable { var id: Int, name: String, tags: [String], price: Double, ok: Bool, when: Date, note: String? }
let items = (0..<2000).map { Item(id: $0, name: "Item número \($0) \"x\"", tags: ["a", "bee", "çê"], price: Double($0) * 1.25 + 0.1, ok: $0 % 2 == 0, when: Date(timeIntervalSince1970: Double($0) * 1000), note: $0 % 3 == 0 ? nil : "line\nbreak") }
let enc = JSONEncoder(), dec = JSONDecoder(); enc.dateEncodingStrategy = .iso8601; dec.dateDecodingStrategy = .iso8601
let plainEnc = JSONEncoder(), plainDec = JSONDecoder()
let json = try! enc.encode(items), plainJSON = try! plainEnc.encode(items)
time("JSONDecoder, 2,000 records") { try! plainDec.decode([Item].self, from: plainJSON).count }
time("JSONDecoder with ISO dates") { try! dec.decode([Item].self, from: json).count }
time("JSONEncoder, 2,000 records") { try! plainEnc.encode(items).count }
time("JSONEncoder with ISO dates") { try! enc.encode(items).count }
time("JSONSerialization reads") { (try! JSONSerialization.jsonObject(with: json) as! [Any]).count }
let tree = try! JSONSerialization.jsonObject(with: json)
time("JSONSerialization writes") { try! JSONSerialization.data(withJSONObject: tree).count }
let blob = Data((0..<1_000_000).map { UInt8(truncatingIfNeeded: $0 &* 31) }), b64 = blob.base64EncodedString()
time("base64 of 1 MB") { blob.base64EncodedString().utf8.count }
time("1 MB from base64") { Data(base64Encoded: b64)!.count }
let words = String(repeating: "The quick brown fox, jumps over; the lázy dog.\n", count: 4000), wordsData = Data(words.utf8)
time("text from 190 KB of UTF-8") { String(data: wordsData, encoding: .utf8)!.utf8.count }
time("components(separatedBy: line)") { words.components(separatedBy: "\n").count }
time("components(separatedBy: set)") { words.components(separatedBy: CharacterSet(charactersIn: ",;.")).count }
time("replacingOccurrences") { words.replacingOccurrences(of: "fox", with: "cat").utf8.count }
time("range(of:) at the end") { words.range(of: "no such words") == nil ? 1 : 0 }
time("range(of:) in any case") { words.range(of: "NO SUCH WORDS", options: .caseInsensitive) == nil ? 1 : 0 }
time("trimming 10,000 texts") { var n = 0; for i in 0..<10_000 { n += "  \(i) text \n".trimmingCharacters(in: .whitespacesAndNewlines).utf8.count }; return n }
time("contains, 10,000 short texts") { var n = 0; for i in 0..<10_000 { if "some text \(i) here".contains("9 h") { n += 1 } }; return n }
let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "America/New_York"); f.dateFormat = "yyyy-MM-dd HH:mm:ss"
let dates = (0..<2000).map { Date(timeIntervalSince1970: 1.7e9 + Double($0) * 54_321) }, texts = dates.map { f.string(from: $0) }
time("DateFormatter writes 2,000") { dates.reduce(0) { $0 + f.string(from: $1).utf8.count } }
time("DateFormatter reads 2,000") { texts.reduce(0) { $0 + (f.date(from: $1) == nil ? 0 : 1) } }
let iso = ISO8601DateFormatter(), isoTexts = dates.map { iso.string(from: $0) }
time("ISO8601DateFormatter writes 2,000") { dates.reduce(0) { $0 + iso.string(from: $1).utf8.count } }
time("ISO8601DateFormatter reads 2,000") { isoTexts.reduce(0) { $0 + (iso.date(from: $1) == nil ? 0 : 1) } }
time("Date.formatted, 2,000") { dates.reduce(0) { $0 + $1.formatted(date: .abbreviated, time: .shortened).utf8.count } }
var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "America/New_York")!
time("dateComponents, 2,000") { dates.reduce(0) { $0 + cal.dateComponents([.year, .month, .day, .hour, .weekday], from: $1).day! } }
time("startOfDay, 2,000") { dates.reduce(0) { $0 + Int(cal.startOfDay(for: $1).timeIntervalSince1970) } }
time("date(byAdding:), 2,000") { dates.reduce(0) { $0 + Int(cal.date(byAdding: .month, value: 1, to: $1)!.timeIntervalSince1970) } }
let nf = NumberFormatter(); nf.numberStyle = .decimal
time("NumberFormatter, 10,000") { var n = 0; for i in 0..<10_000 { n += nf.string(from: NSNumber(value: Double(i) * 1234.567))!.utf8.count }; return n }
time("Int.formatted, 10,000") { var n = 0; for i in 0..<10_000 { n += (i * 1234).formatted().utf8.count }; return n }
time("String(format:), 10,000") { var n = 0; for i in 0..<10_000 { n += String(format: "%04d %.2f %@", i, Double(i) / 3, "x").utf8.count }; return n }
let re = try! NSRegularExpression(pattern: "\\b(\\w+), (jump\\w*)"), all = NSRange(location: 0, length: words.utf16.count)
time("regular expression, 4,000 found") { re.numberOfMatches(in: words, range: all) }
let re2 = try! NSRegularExpression(pattern: "^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$", options: .caseInsensitive)
time("regular expression, 5,000 short") { var n = 0; for i in 0..<5000 { let s = "name\(i)@mail.example.com"; n += re2.numberOfMatches(in: s, range: NSRange(location: 0, length: s.utf16.count)) }; return n }
time("URL(string:), 10,000") { var n = 0; for i in 0..<10_000 { n += URL(string: "https://example.com/a/b\(i)?q=1#f")!.path.utf8.count }; return n }
time("appendingPathComponent, 10,000") { let u = URL(fileURLWithPath: "/tmp/dir"); var n = 0; for i in 0..<10_000 { n += u.appendingPathComponent("f\(i).txt").lastPathComponent.utf8.count }; return n }
time("UUID text, 10,000") { var n = 0; for _ in 0..<10_000 { n += UUID().uuidString.utf8.count }; return n }
let list: [String: Any] = Dictionary(uniqueKeysWithValues: (0..<3000).map { ("key \($0)", [$0, "v\($0)", Double($0) / 7] as [Any]) }), bin = try! PropertyListSerialization.data(fromPropertyList: list, format: .binary, options: 0), xml = try! PropertyListSerialization.data(fromPropertyList: list, format: .xml, options: 0)
time("binary property list reads") { (try! PropertyListSerialization.propertyList(from: bin, format: nil) as! [String: Any]).count }
time("XML property list reads") { (try! PropertyListSerialization.propertyList(from: xml, format: nil) as! [String: Any]).count }
time("binary property list writes") { try! PropertyListSerialization.data(fromPropertyList: list, format: .binary, options: 0).count }
