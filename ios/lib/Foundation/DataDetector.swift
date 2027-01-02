// What of a text is a link, a mail address, a telephone number, a day, an address or a flight: a detector tells each with its place. The
// rules were read off what an iPhone finds, not off how it does it.

open class NSDataDetector: NSRegularExpression, @unchecked Sendable {
    public let checkingTypes: NSTextCheckingTypes
    private static let kinds: NSTextCheckingTypes = 8 | 16 | 32 | 2048 | 4096
    public init(types: NSTextCheckingTypes) throws {
        guard types & NSDataDetector.kinds != 0 else { _raise(.invalidArgumentException, "*** -[NSDataDetector initWithTypes:error:]: no data detector types specified") }
        checkingTypes = types
        super.init(finds: ())
    }
    public required convenience init?(coder: NSCoder) { try? self.init(types: NSTextCheckingTypes(bitPattern: coder.decodeInt64(forKey: "NSTypes"))) }
    open override func encode(with c: NSCoder) { c.encode(Int64(bitPattern: checkingTypes), forKey: "NSTypes") }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSDataDetector)?.checkingTypes == checkingTypes }
    open override var hash: Int { checkingTypes.hashValue }
    open override var description: String { let at = String(Int(bitPattern: ObjectIdentifier(self)), radix: 16); return "<\(type(of: self)): 0x\(at)> (null) 0x\(String(options.rawValue, radix: 16)) 0x\(String(checkingTypes, radix: 16))" }
    open override var numberOfCaptureGroups: Int { 1 }

    private func found(_ s: String, _ o: MatchingOptions, _ range: NSRange) -> [NSTextCheckingResult] {
        let r = range.location..<NSMaxRange(range)
        var f = TextFinder(Array(s.utf16), r), all: [NSTextCheckingResult] = []
        // A link's digits are no telephone and no day.
        f.findLinks()
        func add(_ more: [NSTextCheckingResult]) { all += more.filter { m in !all.contains { $0.range.intersection(m.range) != nil } } }
        add(f.found)
        if checkingTypes & (8 | 16 | 4096) != 0 {
            let pieces = TextPieces(f.u, r)
            var places = PlaceFinder(pieces)
            if checkingTypes & 16 != 0 { places.findAddresses() }
            if checkingTypes & 4096 != 0 { places.findFlights() }
            add(places.found)
            if checkingTypes & 8 != 0 { var days = DateFinder(pieces); days.run(); add(days.found) }
        }
        if checkingTypes & 2048 != 0 { f.found = []; f.findPhones(); add(f.found) }
        all = all.filter { checkingTypes & $0.resultType.rawValue != 0 }.sorted { $0.range.location < $1.range.location }
        return o.contains(.anchored) ? Array(all.prefix { $0.range.location == range.location }.prefix(1)) : all
    }
    open override func enumerateMatches(in s: String, options o: MatchingOptions = [], range: NSRange, using f: (NSTextCheckingResult?, MatchingFlags, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false)
        for r in found(s, o, range) { f(r, [], &stop); if stop.boolValue { return } }
        if o.contains(.reportCompletion) { f(nil, [.completed, .hitEnd], &stop) }
    }
    open override func matches(in s: String, options o: MatchingOptions = [], range: NSRange) -> [NSTextCheckingResult] { found(s, o, range) }
    open override func numberOfMatches(in s: String, options o: MatchingOptions = [], range: NSRange) -> Int { found(s, o, range).count }
    open override func firstMatch(in s: String, options o: MatchingOptions = [], range: NSRange) -> NSTextCheckingResult? { found(s, o, range).first }
    open override func rangeOfFirstMatch(in s: String, options o: MatchingOptions = [], range: NSRange) -> NSRange { found(s, o, range).first?.range ?? NSRange(location: NSNotFound, length: 0) }
    open override func stringByReplacingMatches(in s: String, options o: MatchingOptions = [], range: NSRange, withTemplate t: String) -> String {
        let out = NSMutableString(string: s)
        for r in found(s, o, range).reversed() { out.replaceCharacters(in: r.range, with: replacementString(for: r, in: s, offset: 0, template: t)) }
        return String(out)
    }
    open override func replaceMatches(in s: NSMutableString, options o: MatchingOptions = [], range: NSRange, withTemplate t: String) -> Int {
        let was = String(s), all = found(was, o, range)
        for r in all.reversed() { s.replaceCharacters(in: r.range, with: replacementString(for: r, in: was, offset: 0, template: t)) }
        return all.count
    }
}

/// Looks through a text's UTF-16 for what each kind looks like.
struct TextFinder {
    let u: [UInt16], all: Range<Int>
    var found: [NSTextCheckingResult] = []
    init(_ u: [UInt16], _ r: Range<Int>) { (self.u, all) = (u, r) }

    private func text(_ r: Range<Int>) -> String { String(decoding: u[r], as: UTF16.self) }
    private static func isLetter(_ c: UInt16) -> Bool { (97...122).contains(c | 32) }
    private static func isDigit(_ c: UInt16) -> Bool { (48...57).contains(c) }
    private static func isPlain(_ c: UInt16) -> Bool { isLetter(c) || isDigit(c) }

    // MARK: Links

    /// Spaces, and the signs that no link goes over: quotation marks, angles, and those of Chinese and Japanese
    private static func parts(_ c: UInt16) -> Bool {
        switch c {
        case 0...32, 34, 127...160, 0x1680, 0x2000...0x200B, 0x2028...0x202F, 0x205F, 0x3000...0x3002, 0x3008...0x3011, 0xFF01, 0xFF08, 0xFF09, 0xFF0C, 0xFF1A, 0xFF1B, 0xFF1F: true
        default: false
        }
    }
    /// How a letter goes with a host's name.
    private enum Role {
        /// A letter, a digit: part of any name
        case word
        /// Part only of one that is written out, `www.例え.jp`: letters of other scripts (`joined`: those that stand between spaces as ours do), money and pictures
        case wide(joined: Bool)
        /// Belongs to the letter before it
        case mark
        /// Between two letters it parts nothing
        case middle
        case sign
    }
    private static func role(_ c: UInt16) -> Role {
        switch c {
        case 0..<128: return isPlain(c) ? .word : c == 36 || c == 94 || c == 96 ? .wide(joined: false) : .sign
        case 0x2018, 0xB7, 0x202F: return .middle
        case _ where parts(c): return .sign
        case 0xD800...0xDFFF: return .wide(joined: false)
        case 0x3000...0x303F, 0xFF00...0xFF0F, 0xFF1A...0xFF20: return .sign
        case 0x2E80...0xA4CF, 0xAC00...0xD7A3, 0xF900...0xFAFF, 0xFF10...0xFFDC: return .wide(joined: false)
        default:
            guard let s = UnicodeScalar(UInt32(c)) else { return .sign }
            switch s.properties.generalCategory {
            case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter, .decimalNumber: return c < 0x590 || 0x1E00..<0x2000 ~= c ? .word : .wide(joined: true)
            case .otherNumber, .letterNumber: return .word
            case .nonspacingMark, .enclosingMark, .spacingMark, .format: return .mark
            case .currencySymbol, .modifierSymbol, .otherSymbol: return .wide(joined: false)
            default: return .sign
            }
        }
    }
    private static func isWord(_ c: UInt16) -> Bool { if case .word = role(c) { true } else { false } }
    private static func isLabel(_ c: UInt16, _ wide: Bool) -> Bool {
        switch role(c) { case .word: true; case .wide: wide; default: c == 45 || c == 95 }
    }
    private static func isLocal(_ c: UInt16) -> Bool { if case .wide(joined: true) = role(c) { return true }; return isWord(c) || [33, 35, 36, 37, 38, 39, 42, 43, 45, 46, 47, 61, 63, 94, 95, 96, 123, 124, 125, 126].contains(c) }
    /// And not `²` or `½`
    private static func isLetterOrDigit(_ c: UInt16) -> Bool { isPlain(c) || c >= 128 && UnicodeScalar(UInt32(c))?.properties.isAlphabetic ?? false }
    /// Whether a name may begin here: not in the middle of another one. `scheme`: that of an URL, which has no letters but ours.
    private func opens(_ s: Int, scheme: Bool = false) -> Bool {
        let least = max(all.lowerBound, found.last.map { NSMaxRange($0.range) } ?? 0)
        var i = s, marks = false
        loop: while i > least { switch TextFinder.role(u[i - 1]) { case .mark: i -= 1; marks = true; case .middle: i -= 1; default: if scheme, u[i - 1] == 95 { i -= 1 } else { break loop } } }
        guard i > least else { return true }
        switch TextFinder.role(u[i - 1]) { case .word: return i == s && !(scheme && TextFinder.isLetterOrDigit(u[i - 1])); case .wide(joined: true): return false; default: return !marks || u[i - 1] != 46 }
    }
    /// Whether one may end here
    private func closes(_ e: Int) -> Bool {
        guard e < all.upperBound, u[e] != 95 else { return e >= all.upperBound }
        switch TextFinder.role(u[e]) {
        case .word: return !TextFinder.isLetterOrDigit(u[e])
        case .wide(let joined): return !joined
        case .mark: return false
        case .middle: return u[e] == 0x202F || e + 1 >= all.upperBound || !TextFinder.isWord(u[e + 1])
        case .sign: return true
        }
    }

    mutating func findLinks() {
        var i = all.lowerBound
        while i < all.upperBound {
            if TextFinder.parts(u[i]) { i += 1; continue }
            var end = i
            while end < all.upperBound, !TextFinder.parts(u[end]) { end += 1 }
            while i < end, let (r, to) = link(i..<end) { found.append(NSLinkCheckingResult(NSRange(r), to)); i = r.upperBound }
            i = max(i, end)
        }
    }
    /// The first link of a word
    private func link(_ w: Range<Int>) -> (Range<Int>, URL)? {
        func addressed(_ s: Int, _ e: Int, _ before: String) -> (Range<Int>, URL)? { URL(string: before + text(s..<e)).map { (s..<e, $0) } }
        var w = w, p = w.lowerBound
        while p < w.upperBound {
            defer { p += 1 }
            switch u[p] {
            case 58:
                var s = p
                while s > w.lowerBound, TextFinder.isPlain(u[s - 1]) || [43, 45, 46].contains(u[s - 1]) { s -= 1 }
                while s < p, !TextFinder.isLetter(u[s]) { s = TextFinder.isPlain(u[s]) ? p : s + 1 }
                guard s < p else { continue }
                // `b-https://…` is no scheme of an app.
                for known in ["https", "http"] where p - s > known.utf8.count && text(p - known.utf8.count..<p).lowercased() == known && [45, 46].contains(u[p - known.utf8.count - 1]) { s = p - known.utf8.count }
                guard opens(s, scheme: true) else { continue }
                let scheme = text(s..<p).lowercased()
                if p + 2 < w.upperBound, u[p + 1] == 47, u[p + 2] == 47 {
                    let from = p + 3, e = end(from, true)
                    guard e > from else { continue }
                    if ["http", "https"].contains(scheme) {
                        // A host that there can't be
                        let host = u[from..<e].prefix { $0 != 47 && $0 != 63 && $0 != 35 }
                        if !host.contains(37), !host.contains(0x2026), let found = addressed(s, e, "") { return found }
                    } else if let to = URL(string: TextFinder.legal(text(s..<e))) { return (s..<e, to) }
                    (w, p) = (e..<w.upperBound, e - 1)
                    continue
                }
                switch scheme {
                case "feed":
                    // `feed:https://…` is one link.
                    var q = p + 1
                    while q < w.upperBound, TextFinder.isLetter(u[q]) { q += 1 }
                    if q > p + 1, q + 2 < w.upperBound, u[q] == 58, u[q + 1] == 47, u[q + 2] == 47, let found = addressed(s, end(q + 3, true), "") { return found }
                case "mailto", "xmpp", "sip":
                    guard let at = u[p..<w.upperBound].firstIndex(of: 64), at > p + 1, u[p + 1..<at].allSatisfy(TextFinder.isLocal), var h = host(at + 1, w.upperBound, .mail) else { continue }
                    if h < w.upperBound, u[h] == 63 { h = end(h, false) }
                    if let found = addressed(s, h, "") { return found }
                case "tel", "sms", "news":
                    let e = end(p + 1, false)
                    if e > p + 1, let found = addressed(s, e, "") { return found }
                default: continue
                }
            case 64:
                // `@joe` is somebody's name.
                guard p > w.lowerBound, TextFinder.isLocal(u[p - 1]) else {
                    var q = p + 1
                    while q < w.upperBound, TextFinder.isWord(u[q]) || [45, 46, 95].contains(u[q]) { q += 1 }
                    if q == w.upperBound || u[q] != 58 { (w, p) = (q..<w.upperBound, q - 1) }
                    continue
                }
                var s = p
                while s > w.lowerBound, TextFinder.isLocal(u[s - 1]) { s -= 1 }
                while s < p, !TextFinder.isWord(u[s]), u[s] < 128, ![35, 63, 95].contains(u[s]) { s += 1 }
                guard s < p, u[p - 1] != 46, opens(s), let h = host(p + 1, w.upperBound, .mail) else { continue }
                // What a mail address has no letter for in an URL
                let name = text(s..<p).replacingOccurrences(of: "%", with: "%25").replacingOccurrences(of: "#", with: "%23"), at = text(p + 1..<h)
                guard let to = URL(string: "mailto:" + name + "@" + (at.utf8.allSatisfy { $0 < 128 } ? at : Punycode.host(at) ?? at)) else { continue }
                return (s..<h, to)
            case 46:
                var s = p
                let www = p >= w.lowerBound + 3 && text(p - 3..<p).lowercased() == "www" && (p == w.lowerBound + 3 || !TextFinder.isLabel(u[p - 4], false))
                while s > w.lowerBound, TextFinder.isLabel(u[s - 1], false), www || u[s - 1] != 45 || s < 2 || u[s - 2] != 45 { s -= 1 }
                while s < p, !TextFinder.isWord(u[s]) { s += 1 }
                guard s < p, opens(s), let h = (www ? host(s, w.upperBound, .www) : nil) ?? host(s, w.upperBound, .bare) else { continue }
                if www, u[s..<h].contains(where: { $0 == 94 || $0 == 96 }) { (w, p) = (h..<w.upperBound, h - 1); continue }
                // The name before an `@` is one's who gets mail.
                var q = h
                while q < w.upperBound, TextFinder.isLocal(u[q]) { q += 1 }
                if q < w.upperBound, u[q] == 64, host(q + 1, w.upperBound, .mail) != nil { continue }
                var e = h
                if e + 1 < w.upperBound, u[e] == 58, TextFinder.isDigit(u[e + 1]) { e += 1; while e < w.upperBound, TextFinder.isDigit(u[e]) { e += 1 } }
                if e < w.upperBound, u[e] == 47, !(e + 1 < all.upperBound && [60, 0x201C, 0x3001, 0xFF01, 0xFF1B, 0x2022].contains(u[e + 1])) { e = end(e + 1, false) }
                if let found = addressed(s, e, "https://") { return found }
            default: continue
            }
        }
        return nil
    }
    /// An address of an app's own, in which everything stays as it is but what no address can have
    private static func legal(_ s: String) -> String { s.utf8.map { $0 > 32 && $0 < 127 && ![34, 60, 62, 91, 92, 93, 94, 96, 123, 124, 125].contains($0) ? String(UnicodeScalar($0)) : "%" + String($0 >> 4, radix: 16, uppercase: true) + String($0 & 15, radix: 16, uppercase: true) }.joined() }
    private enum Kind { case bare, www, mail }
    /// Where a host ends that begins here: names between points, of which the last is one of those that there are.
    private func host(_ from: Int, _ to: Int, _ kind: Kind) -> Int? {
        var i = from, names = 0, digits = true
        while i < to {
            let s = i
            while i < to, TextFinder.isLabel(u[i], kind != .bare || i > from && names > 0) { i += 1 }
            guard i > s, u[s] != 45, kind == .mail || u[s] != 95 else { return nil }
            names += 1
            digits = digits && u[s..<i].allSatisfy(TextFinder.isDigit)
            if i + 1 < to, u[i] == 46, u[i - 1] != 45, TextFinder.isLabel(u[i + 1], true), u[i + 1] != 45 { i += 1; continue }
            // The last one goes as far as its letters.
            var e = s
            while e < i, u[e] != 45, u[e] != 95, !(u[s] < 128 && !TextFinder.isPlain(u[e])) { e += 1 }
            if u[s] >= 128 { while e < to, u[e] != 46 { if case .sign = TextFinder.role(u[e]) { break }; e += 1 } }
            guard names > (kind == .www ? 2 : 1), closes(e) else { return nil }
            return ends(s..<e, after: u[from], kind, digits) ? e : nil
        }
        return nil
    }
    /// Whether what ends so is a host. Where nothing says that it is one, only the endings that an iPhone goes by make it one; a full stop
    /// without a space after it is no end of a host (`end.It begins`).
    private func ends(_ r: Range<Int>, after first: UInt16, _ kind: Kind, _ digits: Bool) -> Bool {
        let s = text(r).lowercased()
        if kind == .mail, digits { return true }
        if kind != .bare, s.utf8.allSatisfy({ 97...122 ~= $0 }) { return kind == .www || s != "zip" }
        if kind == .mail, ["中国", "中國", "香港", "台湾", "台灣", "澳門"].contains(s) { return true }
        if kind == .bare, (65...90).contains(u[r.lowerBound]), (97...122).contains(first) { return false }
        return TextFinder.endings.contains(s)
    }
    private static let endings = Set("""
        ae ai ar at au be bg bid biz bo br bs ca cc ch cl club cm cn co com cx cz de dk edu ee es eu fi fm fr gdn gl google gov gr hk hn hr hu id ie il in
        info io ir is it jo jp kr la lc li link lk loan lt lu lv ly ma me ms mx my net nl no nz online org ph pk pl pn pt pw ro rs ru sa se sg si site sk so
        social st tech th tm tn to tr tt tv tw ua uk us uy va vip vn wang win xin 한국 ભારત भारत укр امارات السعودية مليسيا ไทย рус рф ਭਾਰਤ مصر xyz za
        """.split { $0 == " " || $0 == "\n" }.map(String.init))
    /// Where a link ends that has come as far as this: without the signs that end a sentence, and up to what is opened and not closed
    private func end(_ from: Int, _ whole: Bool) -> Int {
        var e = from, depth: [UInt16] = [], at: [Int] = [], paired = false
        loop: while e < all.upperBound {
            let c = u[e]
            switch c {
            case 40, 60, 123:
                guard whole else { break loop }
                depth.append(c == 40 ? 41 : c + 2); at.append(e)
            case 41, 62, 125:
                if depth.last == c { depth.removeLast(); at.removeLast(); paired = true } else if !paired || c != 41 { break loop }
            case 0x2060, 0xFEFF:
                // Up to the part that it stands in
                while e > from, TextFinder.isPlain(u[e - 1]) { e -= 1 }
                return e - 1
            default: if TextFinder.parts(c) || c == 0x2022 { break loop }
            }
            e += 1
        }
        if let first = at.first { e = first }
        while e > from {
            switch u[e - 1] {
            case 33, 44, 46, 59, 0x2026, 0x201C, 0x201D: e -= 1
            case 93 where !whole || all.contains(where: { $0 < from && u[$0] == 91 }), 39 where all.contains(where: { $0 < from && u[$0] == 39 }): e -= 1
            case 0x200D: while e > from, TextFinder.isPlain(u[e - 1]) || u[e - 1] == 0x200D { e -= 1 }; return e - 1
            default: return e
            }
        }
        return e
    }

    // MARK: Telephones

    /// The value of a digit: ours, a wide one, an Arabic one
    private static func digit(_ c: UInt16) -> Int? { switch c { case 48...57: Int(c) - 48; case 0xFF10...0xFF19: Int(c) - 0xFF10; case 0x660...0x669: Int(c) - 0x660; default: nil } }
    private static func isDash(_ c: UInt16) -> Bool { c == 45 || c == 0x2212 || 0x2010...0x2014 ~= c }
    private static func isGap(_ c: UInt16) -> Bool { [32, 160, 0x2009, 0x202F, 0x3000].contains(c) }

    /// Groups of digits in a row, and what is between them
    private struct Groups {
        var plus = false, said: [[Int]] = [], ends: [Int] = [], between: [UInt16] = []
        /// How many digits each has
        func shape(_ n: Int) -> [Int] { said[..<n].map(\.count) }
    }
    mutating func findPhones() {
        var i = all.lowerBound
        while i < all.upperBound {
            guard u[i] == 43 || u[i] == 40 || TextFinder.digit(u[i]) != nil else { i += 1; continue }
            let (why, least) = word(before: i)
            if why == .no || !begins(i) { i = past(i); continue }
            guard let end = spelled(i) ?? phone(i, least) else { i = past(i); continue }
            let (to, more) = more(end)
            found.append(NSPhoneNumberCheckingResult(NSRange(i..<to), told(i..<end) + more))
            i = to
        }
    }
    /// The digits that begin here are done with.
    private func past(_ i: Int) -> Int {
        var i = i + 1
        // No country has a 0.
        if u[i - 1] == 43, i < all.upperBound, u[i] == 48 { while i < all.upperBound, TextFinder.digit(u[i]) != nil || TextFinder.isGap(u[i]) { i += 1 }; return i }
        while i < all.upperBound, TextFinder.digit(u[i]) != nil, TextFinder.digit(u[i - 1]) != nil { i += 1 }
        return i
    }
    /// As it is dialled: wide digits and long dashes are ours, and a `(0)` after the country isn't there.
    private func told(_ r: Range<Int>) -> String {
        var out: [UInt16] = [], i = r.lowerBound
        while i < r.upperBound {
            if i + 2 < r.upperBound, u[i] == 40, u[i + 1] == 48, u[i + 2] == 41 { i += 3; if out.last == 32, i < r.upperBound, u[i] == 32 { i += 1 }; continue }
            if u[i] == 32, out.last == 32 { i += 1; continue }
            out.append(0xFF10...0xFF19 ~= u[i] ? u[i] - 0xFF10 + 48 : u[i] == 0x2013 || u[i] == 0x2014 ? 45 : u[i]); i += 1
        }
        return String(decoding: out, as: UTF16.self)
    }
    private enum Why { case no, number, called }
    /// What the word before it says: how few digits are enough after `tel:` or `call`, and that what follows `ID` is none.
    private func word(before i: Int) -> (Why, Int) {
        var e = i
        while e > all.lowerBound, [32, 46, 58].contains(u[e - 1]) { e -= 1 }
        var s = e
        while s > all.lowerBound, TextFinder.isWord(u[s - 1]) { s -= 1 }
        guard s < e, e < i else { return (.number, 99) }
        switch text(s..<e).lowercased() {
        case "tel", "phone", "fax", "mobile", "cell", "telephone": return (.called, 5)
        case "call": return (.called, 3)
        case "id", "order": return (.no, 0)
        default: return (.number, 99)
        }
    }
    /// Not in the middle of a word, of another number or of an amount
    private func begins(_ i: Int) -> Bool {
        guard i > all.lowerBound else { return true }
        let c = u[i - 1], before = i - 1 > all.lowerBound ? u[i - 2] : 32, inside = TextFinder.isWord(before)
        switch TextFinder.role(c) {
        case .word: return !TextFinder.isLetterOrDigit(c) && ![0xB2, 0xB3, 0xB9].contains(c)
        case .mark: return false
        case .wide(joined: true): return !inside
        case .middle: return c != 0x2018 || TextFinder.digit(before) == nil
        default: break
        }
        switch c {
        case 36, 0x20AC, 0xA3: return TextFinder.digit(before) != nil
        case 0x200B: return !inside
        case 37, 47, 0xB0, 43: return false
        case 95: return !inside
        case 45, 44, 46, 59, 0x2010...0x2014, 0xFF0C, 0xFF1B:
            // After an amount (`$555-123-4567`) it goes on with the next group.
            if let d = TextFinder.digit(before), d >= 0 { var k = i - 2; while k > all.lowerBound, TextFinder.digit(u[k - 1]) != nil { k -= 1 }; return k > all.lowerBound && [36, 0x20AC, 0xA3].contains(u[k - 1]) && !(k - 1 > all.lowerBound && TextFinder.isWord(u[k - 2])) && c == 45 }
            return !(c == 45 && inside)
        default: return true
        }
    }
    /// And nothing that makes more of it behind it
    private func ends(_ e: Int, more extended: Bool = false) -> Bool {
        guard e < all.upperBound else { return true }
        let next = e + 1 < all.upperBound ? u[e + 1] : 32, more = TextFinder.isWord(next) || TextFinder.digit(next) != nil
        switch u[e] {
        case 39, 40, 41, 42, 44, 47, 62, 91, 93, 95, 123, 124, 125, 0x2019, 0x3002, 0xFF1F, 0xFF0C, 0xFF08, 0xFF09, 0x300A...0x3011, 9, 10, 13, 32, 160, 0x2009, 0x2028, 0x202F, 0x3000: return true
        case 0x2013, 0x2014: return true
        case 46, 59: return !more || extended && TextFinder.digit(next) != nil
        case 33, 34, 58, 63, 0x200B, 0x201D, 0x2026, 0xFF1A: return !more
        case 126: return TextFinder.digit(next) != nil
        default:
            if case .wide(let joined) = TextFinder.role(u[e]) { return joined ? !more : u[e] >= 0x2E80 }
            return false
        }
    }
    /// Where a number ends that begins here: as many groups of digits, with a sign or a space between them, as make a number.
    private func phone(_ from: Int, _ least: Int) -> Int? {
        var i = from, g = Groups(), open = false
        if u[i] == 43 { g.plus = true; i += 1 }
        while i < all.upperBound, g.said.count < 9 {
            if u[i] == 40, !open {
                // Before brackets there is only what calls another country: `1 (888) 555-5512`.
                if !g.plus, g.said.first?.count ?? 0 > 1 { break }
                open = true; i += 1
                if g.plus, g.said.count == 1, i + 1 < all.upperBound, u[i] == 48, u[i + 1] == 41 { open = false; i += 2; if i < all.upperBound, TextFinder.isGap(u[i]) { i += 1 }; continue }
            }
            let s = i
            while i < all.upperBound, TextFinder.digit(u[i]) != nil { i += 1 }
            guard i > s else { break }
            if !g.said.isEmpty { g.between.append(u[s - 1] == 40 || u[s - 1] == 41 ? 41 : u[s - 1]) }
            g.said.append(u[s..<i].map { TextFinder.digit($0)! }); g.ends.append(i)
            if open { guard i < all.upperBound, u[i] == 41 else { g.said.removeLast(); g.ends.removeLast(); break }; open = false; i += 1; g.ends[g.ends.count - 1] = i }
            guard i < all.upperBound else { break }
            if TextFinder.isGap(u[i]) { i += 1; if i + 1 < all.upperBound, TextFinder.isDash(u[i]), u[i + 1] == 32 { i += 2 }; while u[i - 2] == 41, i < all.upperBound, u[i] == 32 { i += 1 } }
            else if TextFinder.isDash(u[i]) || u[i] == 46 || u[i] == 47 { i += 1 }
            else if u[i] != 40, !(u[i - 1] == 41 && TextFinder.digit(u[i]) != nil) { break } // (555)123-4567
        }
        for n in (0..<g.said.count).reversed() where ends(g.ends[n], more: n > 0 && !g.between[..<n].contains(46)) && fits(g, n + 1, least, from) { return g.ends[n] }
        return nil
    }
    /// `1-800-MY-APPLE`
    private func spelled(_ from: Int) -> Int? {
        var i = from, n = 0, letters = false
        for c in "1-8".utf8 { guard i < all.upperBound, u[i] == UInt16(c) else { return nil }; i += 1 }
        i -= 1
        while i < all.upperBound, TextFinder.isPlain(u[i]) || u[i] == 45 && i + 1 < all.upperBound && TextFinder.isPlain(u[i + 1]) { if u[i] != 45 { n += 1; if n > 3, TextFinder.isLetter(u[i]) { guard u[i] < 97 else { return nil }; letters = true } }; i += 1 }
        return letters && n == 10 ? i : nil
    }
    /// Whether the first `k` groups are a number. Which are, was asked for every way to part up to sixteen digits.
    private func fits(_ g: Groups, _ k: Int, _ least: Int, _ from: Int) -> Bool {
        let s = g.shape(k), n = s.reduce(0, +), between = g.between[..<(k - 1)], first = g.said[0][0]
        func all(_ f: (UInt16) -> Bool) -> Bool { between.allSatisfy { f($0) || $0 == 41 } }
        if g.plus { return first != 0 && (first == 1 ? 6...13 ~= n : 8...15 ~= n) && s.dropFirst(2).allSatisfy { $0 > 1 } }
        if n >= least, n <= (least == 3 ? 6 : 15), s.dropFirst().allSatisfy({ $0 > 1 }) { return true }
        if first == 0, g.said[0].allSatisfy({ $0 == 0 }), k == 1 { return false }
        // From one country into another
        if g.said[0].starts(with: [0, 0]) || g.said[0] == [0, 1, 1] && k > 3 { return 9...17 ~= n && !between.contains(47) && !(between.contains(46)) }
        guard k > 1 else { return first == 0 ? 9...14 ~= n : first == 1 ? 7...11 ~= n || n == 13 || n == 14 : 7...12 ~= n || n == 14 }
        // A number in a net, an amount
        if between.contains(46) {
            guard all({ $0 == 46 }) else { return false }
            switch k {
            case 2: return s == [3, 4] || s == [6, 4]
            case 3: return s == [2, 4, 4] || s == [3, 3, 4]
            case 4: return s == [1, 3, 3, 4] && first == 1 || (s[0] == 2 || s[0] == 3) && 7...9 ~= n - s[0] && s.dropFirst().allSatisfy { 2...4 ~= $0 }
            default: return k == 5 && s.allSatisfy { $0 == 2 }
            }
        }
        if between.contains(47) { return between.first == 47 && !between.dropFirst().contains(47) && s[0] >= 3 && (s == [3, 3, 4] || k == 2 && n >= 9 && first == 0) }
        let dashed = between.allSatisfy(TextFinder.isDash)
        switch k {
        case 2: return s[0] == 1 ? s[1] == 6 && !dashed : 7...12 ~= n && !(dashed && s[0] == 5 && (s[1] == 3 && first != 0 || s[1] == 4))
        case 3:
            if dashed, isDay(g) { return false }
            return n >= 7 && (s[0] == 1 ? s[2] == 5 && 2...4 ~= s[1] || s[1] == 3 && s[2] == 4 && first == 8 : s[0] < 5 && s[1] <= 5 && s[2] <= (s[0] == 3 && s[1] == 3 ? 6 : 5) || s[0] == 5 && s[1] <= 2 && s[2] <= 5)
        case 4: return n >= 8 && !(dashed && n == 16) && (s[3] > 1 || n == 11) && s[1] > 1 && s[2] > 1 && !(s[0] == 1 && s[2] == 2 && s[3] == 2) && s.allSatisfy { $0 <= 4 }
        default: return k <= 6 && n <= 15 && s.dropFirst().allSatisfy { $0 > 1 && $0 <= 4 }
        }
    }
    /// `2024-03-05`, `03-05-2024`
    private func isDay(_ g: Groups) -> Bool {
        func number(_ i: Int) -> Int { g.said[i].reduce(0) { $0 * 10 + $1 } }
        let s = g.shape(3), a = number(0), b = number(1), c = number(2)
        func fine(_ a: Int, _ b: Int) -> Bool { 1...12 ~= min(a, b) && 1...31 ~= max(a, b) }
        return s[0] == 4 && s[1] <= 2 && s[2] <= 2 && 1900...2100 ~= a && fine(b, c) || s[2] == 4 && s[0] <= 2 && s[1] <= 2 && 1900...2100 ~= c && fine(a, b)
    }
    /// An extension after it, `x123`, `ext. 123` or `,8`: where it ends, and how it is told
    private func more(_ e: Int) -> (Int, String) {
        var i = e, sign = ";", short = false
        guard i < all.upperBound else { return (e, "") }
        if [44, 46, 59].contains(u[i]) { sign = text(i..<i + 1); i += 1 } else {
            while i < all.upperBound, u[i] == 32, i < e + 1 { i += 1 }
            let s = i
            while i < all.upperBound, TextFinder.isLetter(u[i]) { i += 1 }
            short = i == s + 1
            guard ["x", "ext", "extension"].contains(text(s..<i).lowercased()) else { return (e, "") }
            if i < all.upperBound, u[i] == 46 { i += 1 }
            if i < all.upperBound, u[i] == 32 { i += 1 }
        }
        let d = i
        while i < all.upperBound, TextFinder.isDigit(u[i]) { i += 1 }
        return i > (short ? d + 1 : d) && ends(i) ? (i, sign + text(d..<i)) : (e, "")
    }
}
