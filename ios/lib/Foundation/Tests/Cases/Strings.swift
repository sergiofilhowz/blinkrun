// What Foundation adds to String.
let en = Locale(identifier: "en_US")
let texts = ["", "a", "Hello, World", "  two  spaces ", "line\nline\r\nline\r", "ação É útil", "e\u{301}cole école", "👨‍👩‍👧 family 🇧🇷", "a,b,,c,", "ﬁne ﬃ ß SS", "İstanbul ıI", "日本語 テスト ﾃｽﾄ", "tab\there", "ÀÉÎ", "\u{FEFF}bom", "a\u{0}b", "file10.txt", "file9.txt", "ΑΣ ας", "Å\u{212B}A\u{30A}", "👍🏽 ok x.y o'clock a:b a·b mid-word 3rd ñandú", "don’t stop"]
func places(_ s: String, _ r: Range<String.Index>?) -> String { r.map { "\(s.utf16.distance(from: s.startIndex, to: $0.lowerBound))..<\(s.utf16.distance(from: s.startIndex, to: $0.upperBound))" } ?? "nil" }
for t in texts {
    topic = "\(t.unicodeScalars.map { $0.value < 127 && $0.value > 31 ? String($0) : "{\(String($0.value, radix: 16))}" }.joined()) "
    if t.contains("\0") { say("words", t.capitalized) } else { say("words", [t.capitalized, t.localizedCapitalized, t.localizedUppercase, t.localizedLowercase, t.uppercased(with: Locale(identifier: "tr")), t.lowercased(with: Locale(identifier: "tr")), t.capitalized(with: en)]) }
    say("split", [t.components(separatedBy: " "), t.components(separatedBy: ","), t.components(separatedBy: "\n"), t.components(separatedBy: ""), t.components(separatedBy: "line")])
    say("split set", [t.components(separatedBy: .whitespaces), t.components(separatedBy: .newlines), t.components(separatedBy: .whitespacesAndNewlines), t.components(separatedBy: .punctuationCharacters), t.components(separatedBy: CharacterSet(charactersIn: "ae"))])
    say("trimmed", [t.trimmingCharacters(in: .whitespaces), t.trimmingCharacters(in: .whitespacesAndNewlines), t.trimmingCharacters(in: .newlines), t.trimmingCharacters(in: .letters), t.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)])
    say("folded", [t.folding(options: .diacriticInsensitive, locale: nil), t.folding(options: .caseInsensitive, locale: nil), t.folding(options: .widthInsensitive, locale: nil), t.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: en)])
    say("forms", [t.precomposedStringWithCanonicalMapping, t.decomposedStringWithCanonicalMapping, t.precomposedStringWithCompatibilityMapping, t.decomposedStringWithCompatibilityMapping].map { $0.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: " ") })
    say("percent", [t.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed), t.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed), t.addingPercentEncoding(withAllowedCharacters: .alphanumerics), t.addingPercentEncoding(withAllowedCharacters: []), t.addingPercentEncoding(withAllowedCharacters: .urlHostAllowed)])
    say("percent back", t.addingPercentEncoding(withAllowedCharacters: .alphanumerics)?.removingPercentEncoding == t)
    say("sizes", [t.lengthOfBytes(using: .utf8), t.lengthOfBytes(using: .utf16), t.lengthOfBytes(using: .ascii), t.lengthOfBytes(using: .isoLatin1), t.lengthOfBytes(using: .utf32)])
    say("fits", [t.canBeConverted(to: .ascii), t.canBeConverted(to: .isoLatin1), t.canBeConverted(to: .windowsCP1252), t.canBeConverted(to: .utf8)])
    for (n, e) in [("ascii", String.Encoding.ascii), ("latin1", .isoLatin1), ("utf16", .utf16), ("utf16le", .utf16LittleEndian), ("utf16be", .utf16BigEndian), ("utf32", .utf32), ("cp1252", .windowsCP1252), ("nonLossy", .nonLossyASCII), ("macRoman", .macOSRoman)] {
        say("data \(n)", [t.data(using: e).map { $0.map { String($0, radix: 16) }.joined(separator: " ") } ?? "nil", t.data(using: e).flatMap { String(data: $0, encoding: e) } == t ? "back" : "other"])
    }
    say("lossy", [String.Encoding.ascii, .isoLatin1, .windowsCP1252, .utf16].map { e in (t.data(using: e, allowLossyConversion: true) ?? Data()).map { String($0, radix: 16) }.joined(separator: " ") })
    for (n, w) in [("l", "l"), ("e", "e"), ("É", "É"), ("space", " "), ("line", "\n"), ("cr", "\r\n"), ("none", ""), ("e'", "e\u{301}"), ("file", "FILE1"), ("i", "I"), ("ss", "ss"), ("family", "👩"), ("a ring", "å")] {
        say("find \(n)", [places(t, t.range(of: w)), places(t, t.range(of: w, options: .backwards)), places(t, t.range(of: w, options: .caseInsensitive)), places(t, t.range(of: w, options: [.caseInsensitive, .diacriticInsensitive])), places(t, t.range(of: w, options: .literal)), places(t, t.range(of: w, options: .anchored)), places(t, t.range(of: w, options: [.anchored, .backwards])), places(t, t.localizedStandardRange(of: w))])
        say("has \(n)", [t.contains(w), t.localizedStandardContains(w), t.localizedCaseInsensitiveContains(w)])
        say("replace \(n)", [t.replacingOccurrences(of: w, with: "<>"), t.replacingOccurrences(of: w, with: "", options: .caseInsensitive), t.replacingOccurrences(of: w, with: "[$0]", options: .regularExpression), t.replacingOccurrences(of: w, with: "-", options: .anchored)])
    }
    say("find set", [places(t, t.rangeOfCharacter(from: .whitespacesAndNewlines)), places(t, t.rangeOfCharacter(from: .decimalDigits)), places(t, t.rangeOfCharacter(from: .uppercaseLetters)), places(t, t.rangeOfCharacter(from: .uppercaseLetters, options: .backwards)), places(t, t.rangeOfCharacter(from: CharacterSet.alphanumerics.inverted)), places(t, t.rangeOfCharacter(from: CharacterSet(charactersIn: "👧"))) ])
    say("pattern", [places(t, t.range(of: "[a-z]+", options: .regularExpression)), places(t, t.range(of: "\\s", options: [.regularExpression, .backwards])), places(t, t.range(of: "^\\w+", options: .regularExpression)), t.replacingOccurrences(of: "(\\w)(\\w)", with: "$2$1", options: .regularExpression)])
    say("padded", [t.padding(toLength: 5, withPad: "*", startingAt: 0), t.padding(toLength: 20, withPad: "abc", startingAt: 1), t.padding(toLength: 0, withPad: " ", startingAt: 0)])
    if let one = t.firstIndex(of: "l") { say("ranges", [places(t, t.rangeOfComposedCharacterSequence(at: one)), places(t, t.lineRange(for: one..<one)), places(t, t.paragraphRange(for: one..<one)), places(t, t.rangeOfComposedCharacterSequences(for: one..<t.endIndex))]) }
    say("same start", [t.commonPrefix(with: "Hello there"), t.commonPrefix(with: "HELLO", options: .caseInsensitive), t.commonPrefix(with: "École", options: [.caseInsensitive, .diacriticInsensitive])])
    var seen: [String] = []
    t.enumerateLines { l, _ in seen.append(l) }
    say("lines", seen)
    var ways: [(String, String.EnumerationOptions)] = [("letters", .byComposedCharacterSequences), ("lines", .byLines), ("paragraphs", .byParagraphs)]
    #if !JUDGE
    ways += [("words", .byWords), ("sentences", .bySentences)]
    #endif
    for (n, o) in ways {
        seen = []
        t.enumerateSubstrings(in: t.startIndex..<t.endIndex, options: o) { s, r, e, _ in seen.append("\(s ?? "nil") \(places(t, r)) \(places(t, e))") }
        say("by \(n)", seen)
    }
    say("transformed", [t.applyingTransform(.stripDiacritics, reverse: false), t.applyingTransform(.stripCombiningMarks, reverse: false), t.applyingTransform(.fullwidthToHalfwidth, reverse: false)])
}
topic = "compare "
let names = ["a", "A", "b", "B", "á", "Á", "ab", "aB", "file1", "file2", "file10", "File10", "file 1", "1", "10", "9", "09", "1.5", "é", "e\u{301}", "ß", "ss", "", " ", "z", "Z", "ä", "æ", "日", "本", "_", "-", "a-b", "a b", "co-op", "coop", "ñ", "n", "o", "ø", "Straße", "Strasse", "résumé", "resume", "Resume"]
for a in names { for b in names {
    say("\(a) | \(b)", [a.compare(b).rawValue, a.compare(b, options: .caseInsensitive).rawValue, a.compare(b, options: .numeric).rawValue, a.compare(b, options: [.diacriticInsensitive, .caseInsensitive]).rawValue, a.compare(b, options: .literal).rawValue, a.caseInsensitiveCompare(b).rawValue, a.localizedCompare(b).rawValue, a.localizedCaseInsensitiveCompare(b).rawValue, a.localizedStandardCompare(b).rawValue, a.compare(b, options: [], range: nil, locale: Locale(identifier: "sv")).rawValue, a.compare(b, options: [.caseInsensitive, .numeric, .widthInsensitive, .forcedOrdering]).rawValue])
} }
say("sorted", [names.sorted { $0.localizedStandardCompare($1) == .orderedAscending }, names.sorted { $0.localizedCompare($1) == .orderedAscending }, names.sorted { $0.compare($1) == .orderedAscending }])
#if !JUDGE
say("comparator", [["file10", "file9", "File1"].sorted(using: String.StandardComparator.localizedStandard), ["b", "A", "a"].sorted(using: String.StandardComparator.localized), ["b", "A", "a"].sorted(using: String.StandardComparator.lexical)])
#endif
topic = "format "
func f(_ s: String, _ a: CVarArg...) { say(s, String(format: s, arguments: a)) }
for p in ["%d", "%5d", "%-5d|", "%05d", "%+d", "% d", "%.3d", "%8.3d", "%i", "%u", "%x", "%X", "%#x", "%o", "%#o", "%ld", "%lld", "%hd", "%hhd", "%'d", "%c", "%qd", "%zd", "%lu", "%llx", "%08X", "%02x", "%1$d %1$d"] { for v in [0, 1, -1, 42, 65, 1234567, -70000] { f(p, v) } }
for p in ["%f", "%.0f", "%.1f", "%.2f", "%.3f", "%10.2f", "%-10.2f|", "%010.2f", "%+.2f", "% .2f", "%#.0f", "%e", "%.2e", "%E", "%g", "%.3g", "%G", "%#g", "%a", "%.15g", "%.17g", "%.20f", "%lf", "%Lf", "%5.1f%%"] { for v in [0, 1, -1, 0.5, 1.5, 2.5, 0.125, 1234.5678, 1e10, 1e-5, 123456789.123, 1e100, -0.0, 0.1, .infinity, -.infinity, .nan, 5e-324] as [Double] { f(p, v) } }
f("%@", "text"); f("%@|%10@|%-10@|", "abc", "abc", "abc"); f("%2$@ %1$@", "a", "b"); f("%@ %d %.2f", "x", 5, 2.5); f("%@", 5 as NSNumber); f("%@", ["a", "b"] as NSArray); f("%@", NSNull()); f("%@", ["k": 1] as NSDictionary); f("%%"); f("100%"); f("%@", Date(timeIntervalSince1970: 0) as NSDate); f("%@", URL(string: "http://a.b/c")! as NSURL); f("%5.2@|", "abcdef"); f("%*d", 6, 42); f("%-*d|", 6, 42); f("%.*f", 2, 3.14159); f("%y %d", 1); f("é %@ 日", "ñ"); f("%s", ("c string" as NSString).utf8String!); f("%.3s", ("c string" as NSString).utf8String!); f("%C", 0xE9); f("%p", 255); f("%@", true as NSNumber); f("%@", 1.5 as NSNumber)
say("nested", String(format: "%@", String(format: "%03d", 7)))
topic = "made of "
say("bytes", [String(data: Data([0x61, 0xFF]), encoding: .utf8), String(data: Data([0xEF, 0xBB, 0xBF, 0x61]), encoding: .utf8), String(data: Data([0xFF, 0xFE, 0x61, 0]), encoding: .utf16), String(data: Data([0xFE, 0xFF, 0, 0x61]), encoding: .utf16), String(data: Data([0x61, 0]), encoding: .utf16), String(data: Data([0xE9]), encoding: .isoLatin1), String(data: Data([0xE9]), encoding: .ascii), String(data: Data([0x80, 0x93]), encoding: .windowsCP1252), String(data: Data(), encoding: .utf8), String(data: Data([0x61, 0, 0x62]), encoding: .utf8)])
say("bytes in", [String(bytes: [0x68, 0x69] as [UInt8], encoding: .utf8), String(bytes: [0xC3, 0xA9] as [UInt8], encoding: .utf8), String(bytes: "abc".utf8.dropFirst(), encoding: .ascii)])
say("c", [String(cString: "olá", encoding: .utf8), String(validatingUTF8: "olá"), String(utf8String: "olá")])
say("c back", [("olá".cString(using: .utf8) ?? []).map { Int($0) }, ("olá".cString(using: .ascii) ?? []).map { Int($0) }])
say("from units", String(utf16CodeUnits: Array("né".utf16), count: 2))
say("encodings", [String.Encoding.utf8.description, String.Encoding.ascii.description, String.Encoding.isoLatin1.description, String.Encoding.utf16.description, String.localizedName(of: .utf8), "\(String.Encoding.windowsCP1252.rawValue)", "\(String.Encoding.utf32LittleEndian.rawValue)"])
say("fastest", ["a".fastestEncoding == .ascii, "é".smallestEncoding.rawValue])
say("path", [("a/b/c.txt" as NSString).lastPathComponent, ("a/b/c.txt" as NSString).pathExtension, ("a/b/c.txt" as NSString).deletingLastPathComponent, ("a/b/c.txt" as NSString).deletingPathExtension, ("a/b" as NSString).appendingPathComponent("c"), ("a/b" as NSString).appendingPathExtension("txt") ?? "nil", ("~/x" as NSString).isAbsolutePath, ("/a/../b/./c//d/" as NSString).standardizingPath, ("a//b" as NSString).pathComponents, ("/" as NSString).pathComponents, NSString.path(withComponents: ["/", "a", "b"])] as [Any])
for p in ["/a/b/", "/", "", "a", "a.b.c", ".hidden", "/.x", "a.", "a/b.c/", "//a", "a/.", "..", "x.tar.gz", "a b.c d", "é.é"] { let n = p as NSString; say("path \(p)", [n.lastPathComponent, n.pathExtension, n.deletingLastPathComponent, n.deletingPathExtension, n.appendingPathComponent("z"), n.appendingPathComponent("/z/"), n.appendingPathComponent(""), p.isEmpty || p == "/" ? "" : n.appendingPathExtension("e") ?? "nil", n.standardizingPath, "\(n.pathComponents)", "\(n.isAbsolutePath)"]) }
say("read", [("12abc" as NSString).intValue.description, ("  -7" as NSString).integerValue.description, ("1.5e3x" as NSString).doubleValue.description, ("0x1F" as NSString).intValue.description, ("yes" as NSString).boolValue.description, ("1" as NSString).boolValue.description, ("no" as NSString).boolValue.description, ("T" as NSString).boolValue.description, ("99999999999999999999" as NSString).integerValue.description, ("99999999999" as NSString).intValue.description, ("" as NSString).doubleValue.description, (".5" as NSString).floatValue.description, ("1,5" as NSString).doubleValue.description, ("inf" as NSString).doubleValue.description, ("-" as NSString).integerValue.description, ("+5" as NSString).integerValue.description, (" 007" as NSString).integerValue.description])
topic = "many "
var r = Seeded(s: 7)
let bits = ["a", "B", "c", " ", "\n", "é", "É", "e\u{301}", "ß", "1", "10", "-", ".", "👍", "👍🏽", "日", "\r\n", "\t", "x", "ﬁ"]
for i in 0..<300 {
    let a = (0..<Int.random(in: 0...12, using: &r)).map { _ in bits.randomElement(using: &r)! }.joined(), b = (0..<Int.random(in: 1...2, using: &r)).map { _ in bits.randomElement(using: &r)! }.joined()
    say("\(i)", ["\(a) | \(b)", places(a, a.range(of: b)), places(a, a.range(of: b, options: .caseInsensitive)), places(a, a.range(of: b, options: [.backwards, .diacriticInsensitive, .caseInsensitive])), places(a, a.range(of: b, options: .literal)), a.replacingOccurrences(of: b, with: "_"), "\(a.components(separatedBy: b))", "\(a.compare(b).rawValue) \(a.compare(b, options: [.numeric, .caseInsensitive]).rawValue)", "\(a.hasPrefix(b)) \(a.hasSuffix(b)) \(a.contains(b))", a.capitalized, "\((a as NSString).length)"])
}
topic = "sets "
let marks = "a:b;c/d?e#f%20@&=+$,!*'()[]{}|\\^`<>\" ~-_."
var more = CharacterSet.urlPathAllowed; more.insert("x")
for (n, c) in [("path", CharacterSet.urlPathAllowed), ("path+x", more), ("query", .urlQueryAllowed), ("host", .urlHostAllowed), ("user", .urlUserAllowed), ("password", .urlPasswordAllowed), ("fragment", .urlFragmentAllowed), ("path - /", CharacterSet.urlPathAllowed.subtracting(CharacterSet(charactersIn: "/"))), ("path + #", CharacterSet.urlPathAllowed.union(CharacterSet(charactersIn: "#")))] { say(n, marks.addingPercentEncoding(withAllowedCharacters: c)) }
for (n, s) in [("path", CharacterSet.urlPathAllowed), ("query", .urlQueryAllowed), ("host", .urlHostAllowed), ("user", .urlUserAllowed), ("punct", .punctuationCharacters), ("symbols", .symbols), ("white", .whitespaces), ("whiteNew", .whitespacesAndNewlines), ("new", .newlines), ("letters", .letters), ("alnum", .alphanumerics), ("digits", .decimalDigits), ("control", .controlCharacters), ("marks", .nonBaseCharacters), ("lower", .lowercaseLetters), ("upper", .uppercaseLetters), ("title", .capitalizedLetters)] {
    say("in \(n)", String((0..<0x250).filter { Unicode.Scalar($0).map { s.contains($0) } ?? false }.map { String($0, radix: 16) }.joined(separator: " ")))
}
do {
    let v = CharacterSet(charactersIn: "aeiou"), l = CharacterSet(charactersIn: "a"..."f")
    say("sums", [v.union(l), v.intersection(l), v.subtracting(l), v.symmetricDifference(l), v.inverted].map { s in String(String.UnicodeScalarView((97..<123).map { Unicode.Scalar($0) }.filter { s.contains($0) })) })
    say("same", [v == CharacterSet(charactersIn: "uoiea"), v.isSuperset(of: CharacterSet(charactersIn: "ae")), v.isDisjoint(with: CharacterSet(charactersIn: "xyz")), v.isEmpty, CharacterSet().isEmpty, v.inverted.inverted == v, v.hashValue == CharacterSet(charactersIn: "uoiea").hashValue, v.contains("a"), v.isSubset(of: .letters)])
    var m = CharacterSet(); m.insert(charactersIn: "xyz"); m.remove("y"); m.formUnion(CharacterSet(charactersIn: "é日👍")); say("changed", [m.contains("x"), m.contains("y"), m.contains("é"), m.contains("👍"), m.contains("👎"), m.hasMember(inPlane: 1), m.hasMember(inPlane: 2)])
    say("bytes", [v.bitmapRepresentation.count, v.bitmapRepresentation.reduce(0) { $0 + $1.nonzeroBitCount }, CharacterSet(bitmapRepresentation: v.bitmapRepresentation) == v ? 1 : 0])
}
