// Bundles, what they say in other languages, archives of objects and caches.
let fm = FileManager.default
let place = fm.currentDirectoryPath + "/bundles-\(ProcessInfo.processInfo.processIdentifier)"
func put(_ path: String, _ text: String) { let u = URL(fileURLWithPath: place + "/" + path); try! fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true); try! Data(text.utf8).write(to: u) }
func here(_ s: String?) -> String { (s ?? "nil").replacingOccurrences(of: place, with: "HERE").replacingOccurrences(of: "/private", with: "") }
put("a.bundle/Info.plist", "<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>x.y.a</string><key>CFBundleName</key><string>A</string><key>CFBundleShortVersionString</key><string>1.2</string><key>CFBundleDevelopmentRegion</key><string>en</string><key>N</key><integer>5</integer><key>CFBundleExecutable</key><string>run</string></dict></plist>")
put("a.bundle/one.txt", "1"); put("a.bundle/two.txt", "2"); put("a.bundle/two.json", "{}"); put("a.bundle/noext", "n"); put("a.bundle/sub/deep.txt", "d"); put("a.bundle/a.b.c", "abc"); put("a.bundle/.hidden", "h")
put("a.bundle/en.lproj/Localizable.strings", "\"hi\" = \"Hello\";\n/* c */ \"n %d\" = \"%d things\";\n\"only en\" = \"English\";\n\"empty\" = \"\";"); put("a.bundle/pt-BR.lproj/Localizable.strings", "\"hi\" = \"Olá\";"); put("a.bundle/en.lproj/Other.strings", "hi = other;"); put("a.bundle/en.lproj/said.txt", "en"); put("a.bundle/pt-BR.lproj/said.txt", "pt"); put("a.bundle/en.lproj/InfoPlist.strings", "CFBundleName = \"A in English\";")
put("b.bundle/x.txt", "x")
topic = "bundle "
do {
    let b = Bundle(path: place + "/a.bundle")!
    say("said", [b.bundleIdentifier ?? "nil", here(b.bundlePath), here(b.bundleURL.path), here(b.resourcePath), "\(b.infoDictionary?["N"] ?? "nil")", "\(b.object(forInfoDictionaryKey: "CFBundleName") ?? "nil")", "\(b.infoDictionary?["CFBundleName"] ?? "nil")", "\(b.object(forInfoDictionaryKey: "none") ?? "nil")"])
    for (n, e) in [("one", "txt"), ("one", ".txt"), ("one.txt", nil), ("one.txt", ""), ("one", nil), ("noext", nil), ("noext", ""), ("two", "json"), ("none", "txt"), (nil, "json"), ("a.b", "c"), ("a.b.c", nil), ("said", "txt"), ("sub/deep", "txt"), ("deep", "txt"), ("ONE", "txt"), ("", nil), ("sub", nil), ("one", "TXT"), (".hidden", nil)] as [(String?, String?)] {
        say("url \(n ?? "nil") \(e ?? "nil")", here(b.url(forResource: n, withExtension: e)?.path)); say("path \(n ?? "nil") \(e ?? "nil")", here(b.path(forResource: n, ofType: e)))
    }
    say("in a folder", [here(b.url(forResource: "deep", withExtension: "txt", subdirectory: "sub")?.path), here(b.path(forResource: "deep", ofType: "txt", inDirectory: "sub")), here(b.url(forResource: "deep", withExtension: "txt", subdirectory: "none")?.path), here(b.url(forResource: "said", withExtension: "txt", subdirectory: nil, localization: "pt-BR")?.path)])
    say("all of a kind", [(b.urls(forResourcesWithExtension: "txt", subdirectory: nil) ?? []).compactMap { $0.lastPathComponent }.sorted(), b.paths(forResourcesOfType: "txt", inDirectory: nil).map { ($0 as NSString).lastPathComponent }.sorted(), b.paths(forResourcesOfType: "json", inDirectory: nil).map(here), b.paths(forResourcesOfType: "txt", inDirectory: "sub").map(here), b.paths(forResourcesOfType: "zzz", inDirectory: nil)])
    say("languages", [b.localizations.sorted(), b.preferredLocalizations, [b.developmentLocalization ?? "nil"]])
    say("in words", [b.localizedString(forKey: "hi", value: nil, table: nil), b.localizedString(forKey: "hi", value: "v", table: "Other"), b.localizedString(forKey: "none", value: nil, table: nil), b.localizedString(forKey: "none", value: "v", table: nil), b.localizedString(forKey: "none", value: "", table: nil), b.localizedString(forKey: "hi", value: "v", table: "NoTable"), b.localizedString(forKey: "empty", value: "v", table: nil), b.localizedString(forKey: "", value: "v", table: nil), NSLocalizedString("only en", bundle: b, comment: ""), NSLocalizedString("none", tableName: nil, bundle: b, value: "dflt", comment: ""), String(format: NSLocalizedString("n %d", bundle: b, comment: ""), 3)])
    say("of languages", [Bundle.preferredLocalizations(from: ["en", "pt-BR"], forPreferences: ["pt-PT"]), Bundle.preferredLocalizations(from: ["en", "pt-BR"], forPreferences: ["pt-BR", "en"]), Bundle.preferredLocalizations(from: ["en", "fr"], forPreferences: ["de"]), Bundle.preferredLocalizations(from: ["en-GB", "en"], forPreferences: ["en-AU"]), Bundle.preferredLocalizations(from: ["fr", "de"], forPreferences: ["es", "de-CH"]), Bundle.preferredLocalizations(from: [], forPreferences: ["en"])])
    say("others", [Bundle(path: place + "/none") == nil, Bundle(path: place + "/b.bundle") != nil, Bundle(url: URL(fileURLWithPath: place + "/a.bundle")) == b, Bundle(path: place + "/a.bundle/one.txt") == nil, Bundle(identifier: "x.y.a") == b, Bundle(identifier: "no.such") == nil])
    let c = Bundle(path: place + "/b.bundle")!; say("without a list", [c.bundleIdentifier ?? "nil", "\(c.infoDictionary?.isEmpty ?? true)", here(c.path(forResource: "x", ofType: "txt")), c.localizedString(forKey: "k", value: nil, table: nil)])
}
try? fm.removeItem(atPath: place)

topic = "archive "
final class Pet: NSObject, NSSecureCoding {
    static var supportsSecureCoding: Bool { true }
    let name: String, age: Int, friend: Pet?, tags: [String]
    init(_ n: String, _ a: Int, _ f: Pet? = nil, _ t: [String] = []) { (name, age, friend, tags) = (n, a, f, t) }
    func encode(with c: NSCoder) { c.encode(name, forKey: "name"); c.encode(age, forKey: "age"); c.encode(friend, forKey: "friend"); c.encode(tags, forKey: "tags"); c.encode(2.5, forKey: "d"); c.encode(true, forKey: "b"); c.encode(Data([1, 2]), forKey: "data") }
    init?(coder c: NSCoder) {
        guard let n = c.decodeObject(of: NSString.self, forKey: "name") else { return nil }
        name = n as String; age = c.decodeInteger(forKey: "age"); friend = c.decodeObject(of: Pet.self, forKey: "friend"); tags = c.decodeObject(of: [NSArray.self, NSString.self], forKey: "tags") as? [String] ?? ["?"]
        said.append("\(c.decodeDouble(forKey: "d")) \(c.decodeBool(forKey: "b")) \(c.decodeObject(of: NSData.self, forKey: "data")?.length ?? -1) \(c.containsValue(forKey: "name")) \(c.containsValue(forKey: "no")) \(c.decodeInteger(forKey: "no")) \(c.decodeObject(forKey: "no") ?? "nil")")
    }
    var told: String { "\(name) \(age) \(tags) (\(friend?.told ?? "alone"))" }
}
nonisolated(unsafe) var said: [String] = []
/// The archive as a tree of values, with what each one refers to.
func tree(_ d: Data) -> String {
    let p = try! PropertyListSerialization.propertyList(from: d, format: nil) as! [String: Any]
    func one(_ v: Any) -> String {
        switch v {
        case let v as String: return "'\(v)'"
        case let v as NSNumber: return v.stringValue
        case let v as [Any]: return "[" + v.map(one).joined(separator: ", ") + "]"
        case let v as [String: Any]: return "{" + v.keys.sorted().map { "\($0): \(one(v[$0]!))" }.joined(separator: ", ") + "}"
        case let v as Data: return "<\(v.count)>"
        case let v as Date: return "date \(v.timeIntervalSince1970)"
        default: let s = "\(v)"; return "ref" + (s.range(of: "value = [0-9]+", options: .regularExpression).map { String(s[$0].dropFirst(8)) } ?? s)
        }
    }
    return ["$archiver", "$version", "$top", "$objects"].map { one(p[$0]!) }.joined(separator: " / ").replacingOccurrences(of: "NS.", with: "NS.")
}
do {
    NSKeyedArchiver.setClassName("Pet", for: Pet.self); NSKeyedUnarchiver.setClass(Pet.self, forClassName: "Pet")
    func around<T: NSObject & NSCoding>(_ n: String, _ o: T, _ shown: (T) -> String) { trying(n) { let d = try NSKeyedArchiver.archivedData(withRootObject: o, requiringSecureCoding: true); let back = try NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: d); return [shown(o), back.map(shown) ?? "nil"] } }
    let rex = Pet("Rex", 3), tom = Pet("Tom", 5, rex, ["x", "y"])
    around("pet", rex) { $0.told }; around("two pets", tom) { $0.told }; say("read", said); around("text", "a é" as NSString) { $0 as String }; around("number", 7 as NSNumber) { $0.stringValue }; around("real", 2.5 as NSNumber) { $0.stringValue }; around("date", NSDate(timeIntervalSince1970: 1e9)) { "\($0.timeIntervalSince1970)" }; around("data", NSData(data: Data([9, 8]))) { "\($0.length)" }; around("url", NSURL(string: "http://a/b")!) { $0.absoluteString ?? "nil" }; around("uuid", NSUUID(uuidString: "00112233-4455-6677-8899-AABBCCDDEEFF")!) { $0.uuidString }; around("null", NSNull()) { _ in "null" }
    trying("array") { let d = try NSKeyedArchiver.archivedData(withRootObject: [1, "a", [2.5]] as NSArray, requiringSecureCoding: false); let v = try NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, NSString.self, NSNumber.self], from: d) as? NSArray; return [v?.count ?? -1, v?[1] as? String ?? "nil", (v?[2] as? NSArray)?.count ?? -1] as [Any] }
    trying("table") { let d = try NSKeyedArchiver.archivedData(withRootObject: ["k": ["a": 1]] as NSDictionary, requiringSecureCoding: false); let v = try NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSDictionary.self, NSString.self, NSNumber.self], from: d) as? NSDictionary; return ((v?["k"] as? NSDictionary)?["a"] as? NSNumber)?.intValue }
#if !JUDGE
    trying("texts") { try NSKeyedUnarchiver.unarchivedArrayOfObjects(ofClass: NSString.self, from: try NSKeyedArchiver.archivedData(withRootObject: ["a", "b"] as NSArray, requiringSecureCoding: true))?.map { $0 as String } }
#endif
    say("tree of a pet", tree(try! NSKeyedArchiver.archivedData(withRootObject: tom, requiringSecureCoding: true))); say("tree of values", tree(try! NSKeyedArchiver.archivedData(withRootObject: ["k": [1, "a", "a", NSNull(), Date(timeIntervalSinceReferenceDate: 5), URL(string: "http://a")!, Data([1])] as [Any]] as NSDictionary, requiringSecureCoding: true)))
    let a = NSKeyedArchiver(requiringSecureCoding: false); a.outputFormat = .xml; a.encode("v", forKey: "k"); a.encode(4, forKey: "n"); a.finishEncoding(); say("by hand", tree(a.encodedData))
    let u = try! NSKeyedUnarchiver(forReadingFrom: a.encodedData); u.requiresSecureCoding = false; say("read by hand", ["\(u.decodeObject(forKey: "k") ?? "nil")", "\(u.decodeInteger(forKey: "n"))", "\(u.decodeObject(forKey: "x") ?? "nil")", "\(u.containsValue(forKey: "n"))"]); u.finishDecoding()
    trying("garbage") { try NSKeyedUnarchiver.unarchivedObject(ofClass: NSString.self, from: Data("junk".utf8)) }; trying("another list") { try NSKeyedUnarchiver.unarchivedObject(ofClass: NSString.self, from: try PropertyListSerialization.data(fromPropertyList: ["a": 1], format: .binary, options: 0)) }
}

topic = "cache "
do {
    let c = NSCache<NSString, NSObject>(), o = NSObject(); c.setObject(o, forKey: "a"); say("kept", c.object(forKey: "a") === o); c.removeObject(forKey: "a"); say("gone", c.object(forKey: "a") == nil); c.setObject(o, forKey: "a", cost: 5); c.setObject(NSObject(), forKey: "b"); c.removeAllObjects(); say("all gone", c.object(forKey: "a") == nil && c.object(forKey: "b") == nil); say("limits", [c.countLimit, c.totalCostLimit]); c.name = "n"; say("name", c.name)
    c.countLimit = 2; for k in ["1", "2", "3", "4"] { c.setObject(NSObject(), forKey: k as NSString) }; say("no more than two", ["1", "2", "3", "4"].filter { c.object(forKey: $0 as NSString) != nil }.count <= 2)
}
