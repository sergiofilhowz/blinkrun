// The classes that hold values, how they compare and print, what `as` does between them and Swift's, and errors.
func bare(_ s: String) -> String { var s = s; while let r = s.range(of: "0x[0-9a-f]{6,}", options: .regularExpression) { s.replaceSubrange(r, with: "@") }; return s }
topic = "string "
do {
    let s = NSString(string: "Hello, wörld 👍 abc")
    say("basics", [s.length, Int(s.character(at: 8)), Int(s.character(at: 14)), Int(s.hash == NSString(string: "Hello, wörld 👍 abc").hash ? 1 : 0)])
    say("substrings", [s.substring(from: 7), s.substring(to: 5), s.substring(with: NSRange(location: 7, length: 5))])
    say("ranges", [s.range(of: "l"), s.range(of: "l", options: .backwards), s.range(of: "WÖRLD", options: .caseInsensitive), s.range(of: "zz"), s.range(of: ""), s.range(of: "l", options: [], range: NSRange(location: 4, length: 8))].map { $0.location == NSNotFound ? "none" : "\($0)" })
    say("composed", [s.rangeOfComposedCharacterSequence(at: 14), s.rangeOfComposedCharacterSequences(for: NSRange(location: 13, length: 1)), s.paragraphRange(for: NSRange(location: 1, length: 1)), s.lineRange(for: NSRange(location: 1, length: 1))])
    say("numbers", ["42abc", " -7", "3.5e2x", "abc", "", "0x10", "+5", "99999999999999999999", "true", "YES", "1", "no", "T", " y"].map { t in let n = t as NSString; return "\(n.intValue) \(n.integerValue) \(n.longLongValue) \(n.doubleValue) \(n.floatValue) \(n.boolValue)" })
    say("paths", ["/a/b.txt", "a", "a/", "/a/b/", "a.tar.gz", ".hidden", "a.", "//a//b"].map { t in let n = t as NSString; return [n.lastPathComponent, n.deletingLastPathComponent, n.pathExtension, n.deletingPathExtension, "\(n.pathComponents)", "\(n.isAbsolutePath)", n.appendingPathComponent("x"), n.appendingPathExtension("e") ?? "nil"].joined(separator: "|") })
    say("changed", [s.uppercased, s.lowercased, s.capitalized, s.appending("!"), s.padding(toLength: 22, withPad: "-+", startingAt: 1), s.padding(toLength: 3, withPad: "", startingAt: 0), s.trimmingCharacters(in: .letters), s.replacingOccurrences(of: "l", with: "L"), s.replacingCharacters(in: NSRange(location: 0, length: 5), with: "Bye")])
    say("parts", [s.components(separatedBy: " "), s.components(separatedBy: CharacterSet(charactersIn: ", "))])
    say("equal", [s.isEqual(to: "Hello, wörld 👍 abc"), s.isEqual("Hello, wörld 👍 abc"), s == NSString(string: "x"), s.hasPrefix("Hell"), s.hasSuffix("abc"), s.contains("rld"), NSString(string: "e\u{301}").isEqual(to: "é"), NSString(string: "e\u{301}") == NSString(string: "é")])
    say("compare", [s.compare("hello").rawValue, s.caseInsensitiveCompare("HELLO").rawValue, NSString("a").compare("B", options: .caseInsensitive).rawValue, NSString("a10").compare("a9", options: .numeric).rawValue, NSString("a").localizedCompare("B").rawValue])
    let m = NSMutableString(string: "abcabc")
    m.append("X"); m.insert("Y", at: 0); m.deleteCharacters(in: NSRange(location: 1, length: 2)); m.replaceCharacters(in: NSRange(location: 0, length: 1), with: "ZZ")
    say("mutable", [m as String, "\(m.replaceOccurrences(of: "c", with: "--", options: [], range: NSRange(location: 0, length: m.length)))", m as String])
#if !JUDGE
    say("format", [s.appendingFormat("%d-%@", 4, "z") as String, { let m = NSMutableString("n"); m.appendFormat("%03d", 7); return m as String }()])
#endif
    m.setString("new007"); say("mutable again", [m as String, "\(m.length)", "\(type(of: m.copy()) == type(of: m))"])
    say("copies", { let a = NSMutableString(string: "a"), b = a.mutableCopy() as! NSMutableString; b.append("b"); return [a as String, b as String] }())
    var e = 0, c = 0, l = 0
    ("ab\ncd\r\nef" as NSString).getLineStart(&e, end: &c, contentsEnd: &l, for: NSRange(location: 4, length: 0)); say("line", [e, c, l])
    say("described", ["\(s)", s.description, s.debugDescription, "\([s])", String(describing: s)])
#if !JUDGE
    s.enumerateSubstrings(in: NSRange(location: 0, length: s.length), options: .byWords) { w, r, _, stop in say("word", "\(w ?? "nil") \(r)") }
#endif
    say("data", [s.data(using: 4)?.count ?? -1, s.lengthOfBytes(using: 4), NSString(data: Data([0x61, 0x62]), encoding: 4)?.length ?? -1, NSString(bytes: [0x61, 0x62, 0x63], length: 2, encoding: 4)?.length ?? -1])
    say("utf8", String(cString: s.utf8String!))
    say("common", [NSString("abcd").commonPrefix(with: "abxx", options: []), s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil), NSString("%41%C3%A9").removingPercentEncoding ?? "nil", NSString("a é").addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "nil"])
}
topic = "number "
for (n, v) in [("int", NSNumber(value: 42)), ("minus", NSNumber(value: -1)), ("big", NSNumber(value: UInt64.max)), ("double", NSNumber(value: 2.75)), ("whole", NSNumber(value: 3.0)), ("float", NSNumber(value: Float(0.1))), ("true", NSNumber(value: true)), ("false", NSNumber(value: false)), ("i8", NSNumber(value: Int8(-5))), ("u8", NSNumber(value: UInt8(200))), ("i16", NSNumber(value: Int16(-300))), ("u16", NSNumber(value: UInt16(60000))), ("i32", NSNumber(value: Int32(7))), ("u32", NSNumber(value: UInt32(7))), ("nan", NSNumber(value: Double.nan)), ("inf", NSNumber(value: Double.infinity)), ("1e20", NSNumber(value: 1e20)), ("decimal", NSDecimalNumber(string: "1.10")), ("literal", 5 as NSNumber), ("real literal", 5.5 as NSNumber), ("bool literal", true as NSNumber)] {
    say(n, [v.description, v.stringValue, String(cString: v.objCType), "\(v.boolValue)", "\(v.floatValue)", "\(v.doubleValue)"])
    if !v.doubleValue.isNaN, abs(v.doubleValue) < 1e19 { say("\(n) whole", ["\(v.intValue)", "\(v.int8Value)", "\(v.uint8Value)", "\(v.int16Value)", "\(v.int32Value)"]) }
    say("\(n) as", ["\(v as? Int as Any)", "\(v as? Double as Any)", "\(v as? Bool as Any)", "\(v as? UInt8 as Any)", "\(v as? Float as Any)", "\(v as? String as Any)", "\(v as? UInt64 as Any)"])
}
let eq: [(NSNumber, NSNumber)] = [(1, 1.0), (true, 1), (false, 0), (2, 2.5), (NSNumber(value: UInt64.max), -1), (NSNumber(value: Double.nan), NSNumber(value: Double.nan)), (NSNumber(value: Float(0.1)), 0.1), (NSDecimalNumber(string: "1"), 1)]
for (a, b) in eq { say("\(a) and \(b)", [a.isEqual(to: b), a == b, a.hash == b.hash, a.compare(b) == .orderedSame]) }
do {
    let v: Any = NSNumber(value: 1); say("any one", [v is Int, v is Bool, v is Double, v is NSNumber, v is String])
    let w: Any = NSNumber(value: true); say("any true", [w is Int, w is Bool, w is Double, w as? Int == 1])
    let d: Any = 1.5; say("any double", [d is NSNumber, d as? Int == nil, d as? Double == 1.5, (d as? NSNumber)?.doubleValue == 1.5])
    let i: Any = 7; say("any int", [i is NSNumber, i as? Int == 7, i as? Double == nil, (i as? NSNumber)?.intValue == 7])
    let s: Any = "text"; say("any text", [s is NSString, s as? String == "text", (s as? NSString)?.length == 4])
    let n: Any = NSString(string: "ns"); say("any ns", [n is String, n as? String == "ns", n is NSString, n is Substring])
    let k: [String: Any] = ["a": 1, "b": "x", "c": [1, 2], "d": ["e": true], "f": NSNull(), "g": 2.5]
    let o = k as NSDictionary; say("to object", [o["a"] as? Int == 1, o["b"] as? String == "x", (o["c"] as? [Int]) ?? [] == [1, 2], (o["d"] as? [String: Bool]) ?? [:] == ["e": true], o["f"] is NSNull, o["zz"] == nil, o.count == 6])
    let back = o as? [String: Any]; say("and back", [back?.count ?? 0, back?["a"] as? Int ?? 0])
    say("typed back", [(o as? [String: Int]) == nil, (NSDictionary(dictionary: ["a": 1]) as? [String: Int]) ?? [:] == ["a": 1], (NSArray(array: [1, 2]) as? [Int]) ?? [] == [1, 2], (NSArray(array: [1, "a"]) as? [Int]) == nil, (NSArray(array: ["a"]) as? [String]) ?? [] == ["a"], NSSet(array: [1, 2]) as? Set<Int> == [1, 2]])
    let list = [1, "two", 3.5, NSNull(), [4], Date(timeIntervalSince1970: 0), URL(string: "http://a")!] as [Any]
    let l = list as NSArray; say("list", [l.count, l.index(of: "two"), l.index(of: 3.5), l.index(of: 9) == NSNotFound ? -1 : 0, (l[4] as? [Int])?.count ?? -1])
    say("list text", bare("\(l)"))
    say("described", ["\(o["a"]!)", "\(NSNull())", "\(NSNull() == NSNull())", "\(NSNull().isEqual(NSNull()))"])
}
topic = "array "
do {
    let a = NSArray(array: [3, 1, 2]), m = NSMutableArray(array: a)
    say("basics", [a.count, a.object(at: 0) as! Int, a.firstObject as! Int, a.lastObject as! Int, a.contains(2) ? 1 : 0, a.contains(9) ? 1 : 0, NSArray().firstObject == nil ? 1 : 0])
    m.add(9); m.insert(8, at: 0); m.removeObject(at: 1); m.replaceObject(at: 0, with: "x"); m.exchangeObject(at: 0, withObjectAt: 1); m.addObjects(from: ["y", "z"]); m.remove("y"); m.removeLastObject()
    say("mutable", m.map { "\($0)" })
    say("equal", [a.isEqual(to: [3, 1, 2]), a == NSArray(array: [3, 1, 2]), a == m, a.isEqual([3, 1, 2]), a.hash == NSArray(array: [3, 1, 2]).hash])
    say("sorted", a.sortedArray(comparator: { ($0 as! NSNumber).compare($1 as! NSNumber) }).map { "\($0)" })
    say("sorted by function", a.sorted { ($0 as! Int) > ($1 as! Int) }.map { "\($0)" })
    say("joined", NSArray(array: ["a", "b"]).componentsJoined(by: "-"))
    say("sub", a.subarray(with: NSRange(location: 1, length: 2)).map { "\($0)" })
    say("adding", a.adding(4).map { "\($0)" })
    var seen: [String] = []; a.enumerateObjects { o, i, stop in seen.append("\(i)=\(o)"); if i == 1 { stop.pointee = true } }; say("enumerated", seen)
    say("backwards", a.reverseObjectEnumerator().allObjects.map { "\($0)" })
    say("indexes", [a.indexesOfObjects { o, _, _ in (o as! Int) > 1 }.map { $0 }, a.objects(at: IndexSet([0, 2])).map { $0 as! Int }])
    say("text", ["\(a)", NSArray(array: ["a b", "c", "é", "", "1", "a-b", "a.b", [1, 2], ["k": "v"]]).description, NSArray().description])
    m.removeAllObjects(); say("emptied", m.count)
    let s = NSMutableArray(array: [2, 3, 1]); s.sort(comparator: { ($0 as! NSNumber).compare($1 as! NSNumber) }); say("sort", s.map { "\($0)" })
    s.removeObjects(in: NSRange(location: 0, length: 2)); say("removed", s.map { "\($0)" })
    say("filtered", a.filter { ($0 as! Int) != 1 }.count)
}
topic = "dictionary "
do {
    let d = NSDictionary(dictionary: ["b": 2, "a": 1]), m = d.mutableCopy() as! NSMutableDictionary
    say("basics", [d.count, d["a"] as! Int, d.object(forKey: "b") as! Int, d.value(forKey: "a") as! Int, d["c"] == nil ? 1 : 0])
    say("keys", [(d.allKeys as! [String]).sorted(), (d.allValues as! [Int]).sorted().map { "\($0)" }, d.allKeys(for: 2) as! [String]])
    m["c"] = 3; m.setObject(4, forKey: "d" as NSString); m["e"] = 5; m.removeObject(forKey: "a"); m["b"] = nil; m.addEntries(from: ["f": 6]); m["c"] = nil
    say("mutable", (m.allKeys as! [String]).sorted())
    say("equal", [d.isEqual(to: ["a": 1, "b": 2]), d == NSDictionary(dictionary: ["a": 1, "b": 2]), d == m, d.hash == NSDictionary(dictionary: ["a": 1, "b": 2]).hash])
    say("text", [NSDictionary(dictionary: ["a": 1]).description, NSDictionary(dictionary: ["a b": ["c", 2]]).description, NSDictionary().description, "\(["a": NSNumber(value: 1)] as NSDictionary)"])
    var seen: [String] = []; d.enumerateKeysAndObjects { k, v, _ in seen.append("\(k)=\(v)") }; say("enumerated", seen.sorted())
    say("sorted by value", d.keysSortedByValue(comparator: { ($0 as! NSNumber).compare($1 as! NSNumber) }).map { "\($0)" })
    say("pairs", d.map { "\($0.key)=\($0.value)" }.sorted())
    say("init", [NSDictionary(object: 1, forKey: "k" as NSString).count, NSDictionary(objects: [1, 2], forKeys: ["a" as NSString, "b" as NSString]).count, NSMutableDictionary(capacity: 4).count])
    say("number keys", [NSDictionary(dictionary: [1: "a"])[1] as? String ?? "nil", NSDictionary(dictionary: [1: "a"])[NSNumber(value: 1.0)] as? String ?? "nil"])
}
topic = "set "
do {
    let a = NSSet(array: [1, 2, 2]), m = NSMutableSet(set: a); m.add(5); m.remove(1); m.union([9]); m.minus([2])
    say("basics", [a.count, a.contains(2) ? 1 : 0, a.member(1) as! Int, m.count, a.isSubset(of: [1, 2, 3]) ? 1 : 0, a.intersects([2]) ? 1 : 0, a == NSSet(array: [2, 1]) ? 1 : 0])
    say("mutable", m.allObjects.map { $0 as! Int }.sorted())
    let c = NSCountedSet(array: ["a", "b", "a"]); c.remove("b"); c.add("a"); say("counted", [c.count(for: "a"), c.count(for: "b"), c.count])
    let o = NSMutableOrderedSet(array: [3, 1, 3, 2]); o.add(1); o.add(7); say("ordered", [o.map { $0 as! Int }, [o.index(of: 2), o.count]])
    say("text", [NSSet(array: ["a"]).description])
}
topic = "value "
do {
    let r = NSValue(range: NSRange(location: 1, length: 2)); say("range", [r.rangeValue.location, r.rangeValue.length, r.isEqual(NSValue(range: NSRange(location: 1, length: 2))) ? 1 : 0])
    say("date", [NSDate(timeIntervalSince1970: 5).timeIntervalSince1970, NSDate(timeIntervalSince1970: 5).addingTimeInterval(2).timeIntervalSince1970, (NSDate(timeIntervalSince1970: 5) as Date).timeIntervalSince1970])
    say("date order", [NSDate(timeIntervalSince1970: 5).compare(Date(timeIntervalSince1970: 6)).rawValue, NSDate(timeIntervalSince1970: 5).isEqual(to: Date(timeIntervalSince1970: 5)) ? 1 : 0, NSDate(timeIntervalSince1970: 7).laterDate(Date(timeIntervalSince1970: 6)).timeIntervalSince1970 == 7 ? 1 : 0])
    say("url", [NSURL(string: "http://a/b?c")!.absoluteString ?? "", NSURL(fileURLWithPath: "/a/b").path ?? "", NSURL(string: "http://a/b.c")!.pathExtension ?? "", NSURL(string: "http://a/b")!.lastPathComponent ?? "", "\(NSURL(string: "http://a") == NSURL(string: "http://a"))"])
    say("uuid", [NSUUID(uuidString: "12345678-1234-1234-1234-1234567890ab")!.uuidString, "\(NSUUID(uuidString: "x") == nil)", "\(NSUUID(uuidString: "12345678-1234-1234-1234-1234567890ab")!)"])
    let d = NSMutableData(data: Data([1, 2, 3])); d.append(Data([4])); d.replaceBytes(in: NSRange(location: 0, length: 1), withBytes: [9, 9], length: 2); d.resetBytes(in: NSRange(location: 1, length: 1)); say("data", ["\(Array(d as Data))", "\(d.length)", "\(d.subdata(with: NSRange(location: 1, length: 2)).count)", "\(d.isEqual(to: Data([9, 0, 2, 3, 4])))", d.base64EncodedString()])
    say("data text", [NSData(data: Data([1, 2, 255])).description, Data([1, 2, 255]).description, Data([1, 2, 255]).debugDescription, NSData().description])
    let i = NSMutableIndexSet(indexesIn: NSRange(location: 2, length: 3)); i.add(9); i.remove(3); say("indexes", ["\(i.count)", "\(i.firstIndex)", "\(i.lastIndex)", "\(i.contains(3))", "\(i.indexGreaterThanIndex(4))", "\(i)".replacingOccurrences(of: "0x[0-9a-f]+", with: "@", options: .regularExpression)])
    let p = NSIndexPath(indexes: [1, 2, 3], length: 3); say("path", [p.length, p.index(atPosition: 1), p.compare(IndexPath(indexes: [1, 3])).rawValue])
}
topic = "object "
class Thing: NSObject { var n = 1; override var description: String { "Thing \(n)" }; override func isEqual(_ o: Any?) -> Bool { (o as? Thing)?.n == n }; override var hash: Int { n } }
class Plain: NSObject {}
do {
    let a = Thing(), b = Thing(); say("own equality", [a == b, a === b, a.isEqual(b), a.hash == b.hash, Set([a, b]).count == 1, [a].contains(b), Plain() == Plain()])
    say("text", ["\(a)", "\(a as Any)", a.debugDescription, bare("\(Plain())"), "\([a])", "\(Optional(a) as Any)", String(describing: a), String(reflecting: a)])
    say("kinds", [a.isKind(of: NSObject.self), a.isMember(of: Thing.self), a.isMember(of: NSObject.self), a.isKind(of: Plain.self)])
    say("class", [NSStringFromClass(NSObject.self), "\(type(of: a))"])
}
topic = "error "
enum Bad: Error { case one, two(Int), three(String) }
struct Said: LocalizedError { var errorDescription: String? { "said" }; var failureReason: String? { "why" }; var recoverySuggestion: String? { "do" }; var helpAnchor: String? { "help" } }
struct Coded: CustomNSError { static var errorDomain: String { "coded" }; var errorCode: Int { 77 }; var errorUserInfo: [String: Any] { ["k": 1] } }
struct Quiet: LocalizedError {}
enum Numbered: Int, Error { case a = 5, b = 9 }
class Classy: Error {}
func parts(_ e: Error) -> [String] { let n = e as NSError; return [n.domain, "\(n.code)", n.localizedDescription, e.localizedDescription, n.localizedFailureReason ?? "-", n.localizedRecoverySuggestion ?? "-", n.helpAnchor ?? "-", "\(n.userInfo.keys.sorted())", bare("\(n)")] }
for (n, e) in [("one", Bad.one as Error), ("two", Bad.two(3)), ("three", Bad.three("x")), ("said", Said()), ("coded", Coded()), ("quiet", Quiet()), ("numbered", Numbered.b), ("class", Classy()), ("cancel", CancellationError()), ("cocoa", CocoaError(.fileNoSuchFile)), ("cocoa with info", CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: "/a/b"])), ("cocoa coder", CocoaError(.coderReadCorrupt)), ("url", URLError(.timedOut)), ("url with info", URLError(.badURL, userInfo: [NSLocalizedDescriptionKey: "mine"])), ("posix", POSIXError(.ENOENT)), ("ns", NSError(domain: "d", code: 3)), ("ns with text", NSError(domain: "d", code: 3, userInfo: [NSLocalizedDescriptionKey: "text", NSLocalizedFailureReasonErrorKey: "why", "z": 1])), ("ns with reason", NSError(domain: "d", code: 3, userInfo: [NSLocalizedFailureReasonErrorKey: "why"])), ("ns cocoa", NSError(domain: NSCocoaErrorDomain, code: 260)), ("ns posix", NSError(domain: NSPOSIXErrorDomain, code: 13)), ("ns url", NSError(domain: NSURLErrorDomain, code: -1009)), ("ns os", NSError(domain: NSOSStatusErrorDomain, code: -43)), ("decoding", DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "dd"))), ("encoding", EncodingError.invalidValue(1, .init(codingPath: [], debugDescription: "ee")))] {
    say(n, parts(e))
}
for c in [-1, -999, -1000, -1001, -1002, -1003, -1004, -1005, -1006, -1007, -1008, -1009, -1010, -1011, -1012, -1013, -1014, -1015, -1016, -1017, -1018, -1019, -1020, -1021, -1022, -1100, -1101, -1102, -1103, -1200, -1201, -1202, -1203, -1204, -1205, -1206, -2000, -3000, -3001, -3002, -3003, -3004, -3005, -3006, -3007, -995, -996, -997, -1234] { say("url \(c)", NSError(domain: NSURLErrorDomain, code: c).localizedDescription) }
for c in [0, 4, 255, 256, 257, 258, 259, 260, 261, 262, 263, 264, 512, 513, 514, 516, 517, 518, 640, 642, 768, 1024, 1025, 2048, 3072, 3328, 3329, 3584, 3585, 3840, 3841, 3842, 3851, 4097, 4099, 4101, 4353, 4354, 4355, 4608, 4609, 4864, 4865, 4866, 5000] {
    let n = NSError(domain: NSCocoaErrorDomain, code: c); say("cocoa \(c)", [n.localizedDescription, n.localizedFailureReason ?? "-", n.localizedRecoverySuggestion ?? "-"])
    let f = NSError(domain: NSCocoaErrorDomain, code: c, userInfo: [NSFilePathErrorKey: "/dir/file.txt"]); say("cocoa \(c) of a file", [f.localizedDescription, f.localizedFailureReason ?? "-", f.localizedRecoverySuggestion ?? "-"])
}
for c in 0...106 { let n = NSError(domain: NSPOSIXErrorDomain, code: c); say("posix \(c)", [n.localizedDescription, n.localizedFailureReason ?? "-"]) }
do {
    let n = NSError(domain: "d", code: 3, userInfo: ["a": 1])
    say("equal", [n == NSError(domain: "d", code: 3, userInfo: ["a": 1]), n == NSError(domain: "d", code: 3), n.isEqual(NSError(domain: "d", code: 4)), (Bad.one as NSError) == (Bad.one as NSError)])
    let e: Error = n; say("as", [(e as NSError) === n, e is NSError, e is CocoaError, (NSError(domain: NSCocoaErrorDomain, code: 4) as Error) is CocoaError, (NSError(domain: NSCocoaErrorDomain, code: 4) as? CocoaError)?.code == .fileNoSuchFile, (NSError(domain: NSURLErrorDomain, code: -999) as? URLError)?.code == .cancelled, (Bad.two(1) as NSError) as Error is Bad])
    do { throw NSError(domain: NSURLErrorDomain, code: -1001) } catch URLError.timedOut { say("pattern", "timed out") } catch { say("pattern", "no") }
    do { throw NSError(domain: NSCocoaErrorDomain, code: 260) } catch CocoaError.fileReadNoSuchFile { say("cocoa pattern", "none") } catch { say("cocoa pattern", "no") }
    do { throw CocoaError(.fileNoSuchFile) } catch { let e = error as NSError; say("caught", [e.domain, "\(e.code)"]) }
    say("text", [bare("\(URLError(.timedOut))"), bare("\(CocoaError(.fileNoSuchFile))"), "\(URLError.Code.timedOut)", "\(CocoaError.Code.fileNoSuchFile)", bare("\(POSIXError(.EPERM))")])
#if !JUDGE
    say("under all", NSError(domain: "d", code: 1, userInfo: [NSUnderlyingErrorKey: n]).underlyingErrors.count)
#endif
    say("under", [(URLError(.timedOut, userInfo: [NSUnderlyingErrorKey: n]).userInfo[NSUnderlyingErrorKey] as? NSError)?.code ?? 0])
    say("url parts", ["\(URLError(.badURL, userInfo: [NSURLErrorFailingURLErrorKey: URL(string: "http://a")!]).failingURL?.absoluteString ?? "nil")", "\(URLError(.badURL).errorCode)", "\(URLError.errorDomain)"])
}
