// What of a text is a link, a mail address or a telephone number: a detector goes through it once and tells each with its place.

/// Finds what can be touched in a text. Dates, addresses and flights aren't found yet, and who asks for them is told so.
open class NSDataDetector: NSRegularExpression, @unchecked Sendable {
    public let checkingTypes: NSTextCheckingTypes
    private static let kinds: NSTextCheckingTypes = 8 | 16 | 32 | 2048 | 4096
    public init(types: NSTextCheckingTypes) throws {
        guard types & NSDataDetector.kinds != 0 else { throw CocoaError(CocoaError.Code(rawValue: 2048), userInfo: ["NSInvalidValue": types]) }
        checkingTypes = types
        super.init(finds: ())
    }
    public required convenience init?(coder: NSCoder) { try? self.init(types: NSTextCheckingTypes(bitPattern: coder.decodeInt64(forKey: "NSTypes"))) }
    open override func encode(with c: NSCoder) { c.encode(Int64(bitPattern: checkingTypes), forKey: "NSTypes") }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSDataDetector)?.checkingTypes == checkingTypes }
    open override var hash: Int { checkingTypes.hashValue }

    private func found(_ s: String, _ o: MatchingOptions, _ range: NSRange) -> [NSTextCheckingResult] {
        if checkingTypes & 8 != 0 { unready("finding dates in a text") }
        if checkingTypes & 16 != 0 { unready("finding addresses in a text") }
        if checkingTypes & 4096 != 0 { unready("finding flights in a text") }
        var f = TextFinder(Array(s.utf16), range.location..<NSMaxRange(range))
        if checkingTypes & 32 != 0 { f.findLinks() }
        if checkingTypes & 2048 != 0 { f.findPhones(Locale.current.region?.identifier ?? "US") }
        let all = f.found.sorted { $0.range.location < $1.range.location }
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
    private static func isLabel(_ c: UInt16) -> Bool { isPlain(c) || c == 45 || c > 160 && !parts(c) && !(0x2010...0x2BFF).contains(c) }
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
                while s < p, !TextFinder.isLetter(u[s]) { s += 1 }
                guard s < p else { continue }
                let slashes = p + 3 < w.upperBound && u[p + 1] == 47 && u[p + 2] == 47
                guard slashes || TextFinder.bare.contains(text(s..<p).lowercased()) else { continue }
                let from = slashes ? p + 3 : p + 1, e = end(from..<w.upperBound)
                if e > from, let to = URL(string: text(s..<e)) { return (s..<e, to) }
            case 64:
                var s = p
                while s > w.lowerBound, TextFinder.isLocal(u[s - 1]) { s -= 1 }
                while s < p, !TextFinder.isLabel(u[s]) { s += 1 }
                guard s < p, u[p - 1] != 46, let h = host(p + 1, w.upperBound), let to = URL(string: "mailto:" + text(s..<h)) else { continue }
                return (s..<h, to)
            case 46:
                var s = p
                while s > w.lowerBound, TextFinder.isLabel(u[s - 1]) { s -= 1 }
                while s < p, u[s] == 45 { s += 1 }
                guard s < p, s == w.lowerBound || ![46, 64, 95].contains(u[s - 1]), let h = host(s, w.upperBound) else { continue }
                // The name before an `@` is one's who gets mail.
                var q = h
                while q < w.upperBound, TextFinder.isLocal(u[q]) { q += 1 }
                if q < w.upperBound, u[q] == 64 { continue }
                var e = h
                if e + 1 < w.upperBound, u[e] == 58, TextFinder.isDigit(u[e + 1]) { e += 1; while e < w.upperBound, TextFinder.isDigit(u[e]) { e += 1 } }
                if e < w.upperBound, [47, 63, 35].contains(u[e]) { e = max(e + (u[e] == 47 ? 1 : 0), end(e..<w.upperBound)) }
                if let to = URL(string: "http://" + text(s..<e)) { return (s..<e, to) }
            default: continue
            }
        }
        return nil
    }
    /// Where a host ends that begins here: names between points, of which the last is one of those that there are.
    private func host(_ from: Int, _ to: Int) -> Int? {
        var i = from, last = from, best: Int?, names = 0
        while i < to {
            last = i
            while i < to, TextFinder.isLabel(u[i]) { i += 1 }
            while i > last, u[i - 1] == 45 { i -= 1 }
            guard i > last, u[last] != 45 else { break }
            names += 1
            if names > 1, HostEndings.has(text(last..<i)) { best = i }
            guard i + 1 < to, u[i] == 46, TextFinder.isLabel(u[i + 1]) else { break }
            i += 1
        }
        return best == i ? best : nil
    }
    /// Without the signs that end a sentence, and without what closes something that was opened before the link.
    private func end(_ r: Range<Int>) -> Int {
        var e = r.upperBound
        while e > r.lowerBound {
            switch u[e - 1] {
            case 33, 39, 44, 46, 58, 59, 63, 0x2026: e -= 1
            case 41, 93, 125:
                let open: UInt16 = u[e - 1] == 41 ? 40 : u[e - 1] == 93 ? 91 : 123, inside = u[r.lowerBound..<e]
                guard inside.count(where: { $0 == open }) < inside.count(where: { $0 == u[e - 1] }) else { return e }
                e -= 1
            default: return e
            }
        }
        return e
    }

    // MARK: Telephones

    mutating func findPhones(_ region: String) {
        var i = all.lowerBound
        while i < all.upperBound {
            let c = u[i], before: UInt16 = i > all.lowerBound ? u[i - 1] : 32
            guard c == 43 || c == 40 || TextFinder.isDigit(c), !TextFinder.isPlain(before), ![43, 45, 46, 47, 64, 95].contains(before) else { i += 1; continue }
            guard let end = phone(i, region) else { while i < all.upperBound, TextFinder.isDigit(u[i]) || u[i] == c { i += 1 }; continue }
            if !found.contains(where: { $0.range.intersection(NSRange(i..<end)) != nil }) { found.append(NSPhoneNumberCheckingResult(NSRange(i..<end), text(i..<end))) }
            i = end
        }
    }
    /// Where a number ends that begins here: groups of digits with a sign or a space between them, as many as the place has them
    private func phone(_ from: Int, _ region: String) -> Int? {
        var i = from, groups: [Int] = [], ends: [Int] = [], plus = false, open = false
        if u[i] == 43 { plus = true; i += 1 }
        while i < all.upperBound, groups.count < 8 {
            if u[i] == 40, !open { open = true; i += 1 }
            let s = i
            while i < all.upperBound, TextFinder.isDigit(u[i]) { i += 1 }
            guard i > s else { break }
            groups.append(i - s); ends.append(i)
            var closed = false
            if open, i < all.upperBound, u[i] == 41 { (open, closed) = (false, true); i += 1; ends[ends.count - 1] = i }
            guard i < all.upperBound else { break }
            if [32, 160].contains(u[i]) { i += 1; if i + 1 < all.upperBound, [45, 0x2013].contains(u[i]), u[i + 1] == 32 { i += 2 } }
            else if [45, 46, 47, 0x2010, 0x2011, 0x2013].contains(u[i]) { i += 1 }
            else if u[i] != 40, !(closed && TextFinder.isDigit(u[i])) { break }
        }
        while let e = ends.last {
            let after: UInt16 = e < all.upperBound ? u[e] : 32
            if fits(groups, plus, region), !TextFinder.isPlain(after), !(after == 37 || after == 64) { return more(e) }
            groups.removeLast(); ends.removeLast()
        }
        return nil
    }
    private func fits(_ g: [Int], _ plus: Bool, _ region: String) -> Bool {
        let n = g.reduce(0, +)
        if plus { return (8...15).contains(n) }
        switch region {
        case "US", "CA", "PR": return [[3, 3, 4], [1, 3, 3, 4], [10], [11], [3, 4], [3, 7]].contains(g)
        default: return (8...11).contains(n) && g.count <= 5
        }
    }
    /// An extension after it: `x123`, `ext. 123`
    private func more(_ e: Int) -> Int {
        var i = e
        while i < all.upperBound, u[i] == 32, i < e + 1 { i += 1 }
        let s = i
        while i < all.upperBound, TextFinder.isLetter(u[i]) { i += 1 }
        guard ["x", "ext", "extension"].contains(text(s..<i).lowercased()) else { return e }
        if i < all.upperBound, u[i] == 46 { i += 1 }
        if i < all.upperBound, u[i] == 32 { i += 1 }
        let d = i
        while i < all.upperBound, TextFinder.isDigit(u[i]) { i += 1 }
        return i > d ? i : e
    }
}
