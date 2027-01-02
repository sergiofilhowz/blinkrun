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
        case 0...32, 127...160, 34, 60, 62: true
        case 171, 187, 0x1680, 0x2000...0x200B, 0x2018...0x201F, 0x2028...0x202F, 0x2039, 0x203A, 0x205F, 0x3000...0x3002, 0x3008...0x3011, 0xFF01, 0xFF08, 0xFF09, 0xFF0C, 0xFF1A, 0xFF1B, 0xFF1F: true
        default: false
        }
    }
    /// What a name of a host is made of besides points: letters of any script, digits and dashes
    private static func isLabel(_ c: UInt16) -> Bool { isPlain(c) || c == 45 || c == 95 || (0xC0..<0x2000).contains(c) && c != 0xD7 && c != 0xF7 }
    private static func isLocal(_ c: UInt16) -> Bool { isLabel(c) || [33, 35, 36, 37, 38, 39, 42, 43, 46, 47, 61, 63, 94, 95, 96, 123, 124, 125, 126].contains(c) }
    /// Those that stand without `//`
    private static let bare: Set<String> = ["mailto", "tel", "sms", "facetime", "facetime-audio", "imessage"]

    mutating func findLinks() {
        var i = all.lowerBound
        while i < all.upperBound {
            if TextFinder.parts(u[i]) { i += 1; continue }
            var end = i
            while end < all.upperBound, !TextFinder.parts(u[end]) { end += 1 }
            while i < end, let (r, to) = link(i..<end) { found.append(NSLinkCheckingResult(NSRange(r), to)); i = r.upperBound }
            i = end
        }
    }
    /// The first link of a word
    private func link(_ w: Range<Int>) -> (Range<Int>, URL)? {
        for p in w {
            switch u[p] {
            case 58:
                var s = p
                while s > w.lowerBound, TextFinder.isPlain(u[s - 1]) || [43, 45, 46].contains(u[s - 1]) { s -= 1 }
                while s < p, !TextFinder.isPlain(u[s]) { s += 1 }
                guard s < p, TextFinder.isLetter(u[s]) else { continue }
                // `feed:https://…` is one link.
                var q = p
                while q + 1 < w.upperBound, TextFinder.isLetter(u[q + 1]) { q += 1 }
                let inner = q > p && q + 3 < w.upperBound && u[q + 1] == 58 && u[q + 2] == 47 && u[q + 3] == 47
                let slashes = inner || p + 3 < w.upperBound && u[p + 1] == 47 && u[p + 2] == 47
                guard slashes || TextFinder.bare.contains(text(s..<p).lowercased()) else { continue }
                let from = slashes ? p + 3 : p + 1, e = end(from..<w.upperBound, true)
                if e > from, let to = URL(string: text(s..<e)) { return (s..<e, to) }
            case 64:
                var s = p
                while s > w.lowerBound, TextFinder.isLocal(u[s - 1]) { s -= 1 }
                while s < p, !TextFinder.isLabel(u[s]) { s += 1 }
                guard s < p, u[p - 1] != 46, let h = host(p + 1, w.upperBound, mail: true), let to = URL(string: "mailto:" + text(s..<h)) else { continue }
                return (s..<h, to)
            case 46:
                var s = p
                while s > w.lowerBound, TextFinder.isLabel(u[s - 1]), !(u[s - 1] == 45 && u[s] == 45) { s -= 1 }
                while s < p, u[s] == 45 { s += 1 }
                guard s < p, s == w.lowerBound || ![46, 64].contains(u[s - 1]), let h = host(s, w.upperBound) else { continue }
                // The name before an `@` is one's who gets mail.
                var q = h
                while q < w.upperBound, TextFinder.isLocal(u[q]) { q += 1 }
                if q < w.upperBound, u[q] == 64 { continue }
                var e = h
                if e + 1 < w.upperBound, u[e] == 58, TextFinder.isDigit(u[e + 1]) { e += 1; while e < w.upperBound, TextFinder.isDigit(u[e]) { e += 1 } }
                if e < w.upperBound, u[e] == 47 { e = max(e + 1, end(e..<w.upperBound, false)) }
                if let to = URL(string: "https://" + text(s..<e)) { return (s..<e, to) }
            default: continue
            }
        }
        return nil
    }
    /// Where a host ends that begins here: names between points, of which the last is one of those that there are.
    private func host(_ from: Int, _ to: Int, mail: Bool = false) -> Int? {
        var i = from, last = from, best: Int?, names = 0
        while i < to {
            last = i
            while i < to, TextFinder.isLabel(u[i]) { i += 1 }
            while i > last, u[i - 1] == 45 { i -= 1 }
            guard i > last, u[last] != 45 else { break }
            names += 1
            if names > 1, mail || ends(last..<i, after: u[from]) { best = i }
            guard i + 1 < to, u[i] == 46, TextFinder.isLabel(u[i + 1]) else { break }
            i += 1
        }
        return best == i ? best : nil
    }
    /// Whether a name without `https://` is taken for a host for how it ends. A full stop without a space after it is no end of a host
    /// (`end.It begins`), nor is that of a file (`readme.md`).
    private func ends(_ r: Range<Int>, after first: UInt16) -> Bool {
        let s = text(r)
        if (65...90).contains(u[r.lowerBound]), (97...122).contains(first) { return false }
        return (r.count == 2 || TextFinder.old.contains(s.lowercased())) && !["md", "py", "sh", "pm"].contains(s.lowercased()) && HostEndings.has(s)
    }
    private static let old: Set<String> = ["com", "org", "net", "edu", "gov", "mil", "int", "info", "biz", "xyz"]
    /// Without the signs that end a sentence, and up to what is opened and not closed; a host without `https://` has nothing in parentheses.
    private func end(_ r: Range<Int>, _ whole: Bool) -> Int {
        var e = r.upperBound
        for (open, close) in [(40, 41), (91, 93), (123, 125)] as [(UInt16, UInt16)] {
            var depth = 0, at: [Int] = []
            for i in r.lowerBound..<e { if u[i] == open { if !whole { e = i; break }; depth += 1; at.append(i) } else if u[i] == close { if depth == 0 { e = i; break }; depth -= 1; at.removeLast() } }
            if depth > 0 { e = at[0] }
        }
        while e > r.lowerBound {
            switch u[e - 1] {
            case 33, 44, 46, 59, 0x2026: e -= 1
            default: return e
            }
        }
        return e
    }

    // MARK: Telephones

    mutating func findPhones() {
        var i = all.lowerBound
        while i < all.upperBound {
            let c = u[i], before: UInt16 = i > all.lowerBound ? u[i - 1] : 32
            guard c == 43 || c == 40 || TextFinder.isDigit(c), !TextFinder.isPlain(before), ![36, 43, 44, 45, 46, 47, 64, 95, 0xA3, 0x20AC].contains(before) else { i += 1; continue }
            guard let end = phone(i) else { i += 1; while c != 40, i < all.upperBound, TextFinder.isDigit(u[i]) || u[i] == c { i += 1 }; continue }
            let (to, more) = more(end)
            let words = text(i..<end).split(separator: " ").joined(separator: " ")
            found.append(NSPhoneNumberCheckingResult(NSRange(i..<to), words + more))
            i = to
        }
    }
    /// Where a number ends that begins here: groups of digits with a sign or a space between them, as many as the place has them
    private func phone(_ from: Int) -> Int? {
        if let e = spelled(from) { return e }
        var i = from, groups: [Int] = [], ends: [Int] = [], between: [UInt16] = [], plus = false, open = false
        if u[i] == 43 { plus = true; i += 1 }
        while i < all.upperBound, groups.count < 8 {
            // Before brackets there is only what calls another country: `1 (888) 555-5512`.
            if u[i] == 40, !open { if !plus, groups.first ?? 0 > 1 { break }; open = true; i += 1 }
            let s = i
            while i < all.upperBound, TextFinder.isDigit(u[i]) { i += 1 }
            guard i > s else { break }
            if s > from { between.append(u[s - 1]) }
            groups.append(i - s); ends.append(i)
            var closed = false
            if open, i < all.upperBound, u[i] == 41 { (open, closed) = (false, true); i += 1; ends[ends.count - 1] = i }
            guard i < all.upperBound else { break }
            if [32, 160].contains(u[i]) { i += 1; if i + 1 < all.upperBound, [45, 0x2013].contains(u[i]), u[i + 1] == 32 { i += 2 }; while closed, i < all.upperBound, u[i] == 32 { i += 1 } }
            else if [45, 46, 47, 0x2010, 0x2011, 0x2013].contains(u[i]) { i += 1 }
            else if u[i] != 40, !(closed && TextFinder.isDigit(u[i])) { break }
        }
        if open { return nil }
        while let e = ends.last {
            let after: UInt16 = e < all.upperBound ? u[e] : 32
            if fits(groups, between, plus, text(from..<min(from + 4, e))), !TextFinder.isPlain(after), !(after == 37 || after == 64) { return e }
            groups.removeLast(); ends.removeLast(); _ = between.popLast()
        }
        return nil
    }
    /// `1-800-MY-APPLE`
    private func spelled(_ from: Int) -> Int? {
        var i = from, n = 0, letters = false
        for c in "1-8" { guard i < all.upperBound, u[i] == c.utf16.first! else { return nil }; i += 1 }
        i -= 1
        while i < all.upperBound, TextFinder.isPlain(u[i]) || u[i] == 45 && i + 1 < all.upperBound && TextFinder.isPlain(u[i + 1]) { if u[i] != 45 { n += 1; if n > 3, TextFinder.isLetter(u[i]) { guard u[i] < 97 else { return nil }; letters = true } }; i += 1 }
        return letters && n == 10 ? i : nil
    }
    private func fits(_ g: [Int], _ between: [UInt16], _ plus: Bool, _ start: String) -> Bool {
        let n = g.reduce(0, +)
        if plus { return (8...15).contains(n) }
        // Days, the numbers of a machine in a net, and what has a fraction
        if between.contains(47) || g.count == 2 && between == [46] && g != [3, 4] || g == [4, 2, 2] || g == [2, 2, 4] { return false }
        if start.hasPrefix("00") || start.hasPrefix("011"), (12...17).contains(n) { return true }
        return g.count <= 5 && !g.dropFirst().contains(1) && (7...11).contains(n)
    }
    /// An extension after it, `x123` or `ext. 123`: where it ends, and how it is told
    private func more(_ e: Int) -> (Int, String) {
        var i = e
        if i < all.upperBound, u[i] == 59 { i += 1 } else {
            while i < all.upperBound, u[i] == 32, i < e + 1 { i += 1 }
            let s = i
            while i < all.upperBound, TextFinder.isLetter(u[i]) { i += 1 }
            guard ["x", "ext", "extension"].contains(text(s..<i).lowercased()) else { return (e, "") }
            if i < all.upperBound, u[i] == 46 { i += 1 }
            if i < all.upperBound, u[i] == 32 { i += 1 }
        }
        let d = i
        while i < all.upperBound, TextFinder.isDigit(u[i]) { i += 1 }
        return i > d ? (i, ";" + text(d..<i)) : (e, "")
    }
}
