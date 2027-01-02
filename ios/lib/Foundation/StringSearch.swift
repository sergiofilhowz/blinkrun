// Looking for one text in another and comparing two, as Foundation does it: by whole characters, so that `e` isn't found in `é`.
// Most of it goes over the UTF-8 bytes; characters are only taken apart when something in them isn't ASCII.

@_foreign("NSComparisonResult") public enum ComparisonResult: Int, Codable, Sendable { case orderedAscending = -1, orderedSame, orderedDescending }
public typealias Comparator = (Any, Any) -> ComparisonResult

extension String {
    @_foreign("NSStringCompareOptions") public struct CompareOptions: OptionSet, Hashable, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let caseInsensitive = Self(rawValue: 1), literal = Self(rawValue: 2), backwards = Self(rawValue: 4), anchored = Self(rawValue: 8), numeric = Self(rawValue: 64)
        public static let diacriticInsensitive = Self(rawValue: 128), widthInsensitive = Self(rawValue: 256), forcedOrdering = Self(rawValue: 512), regularExpression = Self(rawValue: 1024)
        var folds: Bool { !isDisjoint(with: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]) }
        var native: Int32 { (contains(.caseInsensitive) ? 1 : 0) | (contains(.diacriticInsensitive) ? 2 : 0) | (contains(.widthInsensitive) ? 4 : 0) }
    }
}

private func lower(_ c: UInt8) -> UInt8 { c >= 65 && c <= 90 ? c + 32 : c }

/// Where the bytes of a needle are in those of a text, by their numbers.
struct ByteSearch {
    let text: UnsafeBufferPointer<UInt8>, needle: [UInt8], anyCase: Bool, loose: Bool

    func here(_ i: Int) -> Bool { look(i, i + needle.count, 0) != nil }
    func next(from: Int, to: Int) -> Int? { look(from, to, 0) }
    func last(from: Int, to: Int) -> Int? { look(from, to, 1) }
    private func look(_ from: Int, _ to: Int, _ how: Int) -> Int? {
        guard to - from >= needle.count else { return nil }
        let i = needle.withUnsafeBytes { _native_find(UnsafeRawPointer(text.baseAddress!) + from, to - from, $0.baseAddress!, $0.count, how | (anyCase ? 2 : 0)) }
        return i < 0 ? nil : from + i
    }
    /// Whether characters begin and end where the needle does. `\r\n` is one, and a mark belongs to what is before it.
    func whole(_ i: Int) -> Bool {
        let end = i + needle.count
        if loose { return end >= text.count || text[end] < 0xCC || !SoughtText.goesOn(scalar(end)) }
        if i > 0, text[i] == 10, text[i - 1] == 13 { return false }
        if text[i] == 0xF0, flags(before: i) & 1 == 1 || flags(before: end) & 1 == 1, flags(before: end + 4) > flags(before: end) { return false }
        guard end < text.count else { return true }
        if text[end] == 10, needle.last == 13 { return false }
        return text[end] < 0xCC || !joins(scalar(end))
    }
    /// How many halves of flags are in front of a place, one after the other: two are one.
    private func flags(before i: Int) -> Int {
        var n = 0, k = i - 4
        while k >= 0, k + 4 <= text.count, text[k] == 0xF0, text[k + 1] == 0x9F, text[k + 2] == 0x87, text[k + 3] >= 0xA6 { n += 1; k -= 4 }
        return n
    }
    private func scalar(_ i: Int) -> Unicode.Scalar { String(decoding: UnsafeBufferPointer(rebasing: text[i..<min(i + 4, text.count)]), as: UTF8.self).unicodeScalars.first! }
}
/// What is written over a letter: all that the older searches know a character to go on with.
func isMark(_ c: Unicode.Scalar) -> Bool {
    if c.value < 0x300 { return false }
    switch c.properties.generalCategory { case .nonspacingMark, .spacingMark, .enclosingMark: return true; default: return false }
}
private func goesOn(_ c: Unicode.Scalar) -> Bool { c.value >= 0x300 && c.properties.isGraphemeExtend }
/// Whether a character goes on with this.
func joins(_ c: Unicode.Scalar) -> Bool { c.value >= 0x300 && String(String.UnicodeScalarView(["a", c])).count == 1 }

/// Whether nothing in a text could be written in another way, so that equal means the same bytes.
private func isPlain(_ b: UnsafeBufferPointer<UInt8>) -> Bool {
    // Up to U+02FF there is only the composed form. Punctuation, arrows, boxes and ideographs of the common block have one form too, and so have the
    // letters of Greek, Cyrillic, Arabic, Japanese and Korean as long as no mark stands by itself; digits have more.
    var i = 0
    while i < b.count {
        let c = b[i]
        if c < 0x80 { i += 1; continue }
        if c < 0xCC { i += 2; continue }
        if c < 0xE0, i + 1 < b.count {
            let d = b[i + 1]
            let isOne = switch c {
            case 0xCE: d != 0x87
            case 0xD2: d > 0x89 || d < 0x83
            case 0xCF...0xD4: true
            case 0xD8: d > 0x9A || d < 0x90
            case 0xD9: d != 0xB0 && (d > 0xA9 || d < 0x8B)
            case 0xDA: true
            case 0xDB: d > 0xB9 || d < 0x96
            default: false
            }
            if !isOne { return false }
            i += 2
            continue
        }
        if c == 0xE3, i + 2 < b.count { let d = b[i + 1], e = b[i + 2]; if d == 0x82 && (e == 0x99 || e == 0x9A) || d == 0x80 && (e >= 0xAA && e <= 0xAF || e == 0x88 || e == 0x89) { return false }; i += 3; continue }
        if c == 0xEA && i + 1 < b.count && b[i + 1] >= 0xB0 || c == 0xEB || c == 0xEC || c == 0xED && i + 1 < b.count && b[i + 1] < 0x9E { i += 3; continue }
        if c == 0xE2 && i + 1 < b.count && b[i + 1] >= 0x80 && b[i + 1] != 0x84 && b[i + 1] < 0xB8 && !(b[i + 1] == 0x80 && i + 2 < b.count && b[i + 2] <= 0x8D) { i += 3; continue }
        if c >= 0xE4 && c <= 0xE9 { i += 3; continue }
        if c == 0xF0 && i + 1 < b.count && b[i + 1] == 0x9F && !(i + 2 < b.count && b[i + 2] == 0x8F && i + 3 < b.count && b[i + 3] >= 0xBB) { i += 4; continue }
        return false
    }
    return true
}

/// Three signs are the same as `;`, `K` and a grave accent: those of them that stand for something in a needle of ASCII.
private func twins(_ n: UnsafeBufferPointer<UInt8>) -> [[UInt8]] {
    ([(0x3B, [0xCD, 0xBE]), (0x4B, [0xE2, 0x84, 0xAA]), (0x60, [0xE1, 0xBF, 0xAF])] as [(UInt8, [UInt8])]).filter { n.contains($0.0) }.map(\.1)
}

extension StringProtocol {
    private func place(_ n: Int) -> Index { utf8.index(utf8.startIndex, offsetBy: n) }

    /// Looks between two of the text's own places. Bytes in, places out.
    /// `loose` is how what is older than Swift's String looks, and all that is given a language: a line's end is in `\r\n`, and one face in a family.
    func find(_ needle: some StringProtocol, _ o: String.CompareOptions, from: Index, to: Index, loose: Bool = false, locale: Locale? = nil) -> Range<Index>? {
        var at: Range<Index>?
        findAll(needle, o, from: from, to: to, loose: loose, locale: locale) { at = $0; return false }
        return at
    }
    /// One after the other, from the end with `.backwards`, for as long as `more` wants another.
    func findAll(_ needle: some StringProtocol, _ o: String.CompareOptions, from: Index, to: Index, loose: Bool = false, locale: Locale? = nil, _ more: (Range<Index>) -> Bool) {
        // Who doesn't look at marks doesn't look letter by letter either.
        let o = loose && o.contains(.diacriticInsensitive) ? o.subtracting(.literal) : o
        var a = utf8.distance(from: startIndex, to: from), z = utf8.distance(from: startIndex, to: to)
        let backwards = o.contains(.backwards), tongue = o.contains(.caseInsensitive) && locale?.hasTwoIs == true ? locale : nil
        /// Says what was found, and goes on behind it.
        func found(_ at: Range<Int>) -> Bool {
            if backwards { z = at.lowerBound } else { a = at.upperBound }
            return more(place(at.lowerBound)..<place(at.upperBound))
        }
        withBytes(self) { text in
            let known: Bool = withBytes(needle) { n in
                guard n.count > 0, z > a else { return true }
                if tongue != nil { return false }
                let plainNeedle = isASCII(n), folds = o.folds
                if folds, !(plainNeedle && isASCII(text)) { return false }
                // A digit is found in every writing.
                if loose, plainNeedle, !o.contains(.literal) || o.contains(.caseInsensitive), n.contains(where: { $0 >= 48 && $0 <= 57 }), !isASCII(text) { return false }
                if !plainNeedle, !o.contains(.literal), !(isPlain(n) && isPlain(text)) { return false }
                // With an ASCII needle the only other ways to write it are three signs that hardly anybody writes.
                let anyCase = o.contains(.caseInsensitive), s = ByteSearch(text: text, needle: anyCase ? n.map(lower) : Array(n), anyCase: anyCase, loose: loose), literal = o.contains(.literal), twins = plainNeedle && !literal ? twins(n) : []
                /// Whether a twin is where the needle would have been found before.
                func twin(_ from: Int, _ to: Int) -> Bool {
                    twins.contains { $0.withUnsafeBytes { _native_find(UnsafeRawPointer(text.baseAddress!) + from, to - from, $0.baseAddress!, $0.count) } >= 0 }
                }
                while z - a >= n.count {
                    var at: Int?
                    if o.contains(.anchored) {
                        let i = backwards ? z - n.count : a
                        if s.here(i), literal || s.whole(i) { at = i }
                    } else if backwards {
                        var end = z
                        while let i = s.last(from: a, to: end) { if literal || s.whole(i) { at = i; break }; end = i + n.count - 1 }
                    } else {
                        var start = a
                        while let i = s.next(from: start, to: z) { if literal || s.whole(i) { at = i; break }; start = i + 1 }
                    }
                    if !twins.isEmpty {
                        // Each takes up to three bytes.
                        let reach = 3 * n.count, anchored = o.contains(.anchored)
                        if backwards ? twin(Swift.max(a, anchored ? z - reach : at ?? a), z) : twin(a, Swift.min(z, (anchored ? a : at ?? z) + reach)) { return false }
                    }
                    guard let i = at, found(i..<i + n.count) else { break }
                }
                return true
            }
            if known { return }
            if loose, !o.contains(.literal) {
                var s = SoughtText(text: text, from: a, to: z, o: o, needle: String(needle), tongue: tongue)
                while a < z, let at = s.find(), found(at), !at.isEmpty { (s.from, s.to) = (a, z) }
                return
            }
            // One that begins with a mark begins no character.
            if !loose, o.contains(.diacriticInsensitive), let c = needle.unicodeScalars.first, goesOn(c) { return }
            let wanted = loose ? FoldedSearch.seen(String(needle), o, tongue) : FoldedSearch.bared(String(needle), o, tongue)
            guard !wanted.isEmpty else { return }
            var s = FoldedSearch(text: text, from: a, to: z, o: o, loose: loose, wanted: wanted, tongue: tongue)
            while a < z, let at = s.find(), found(at) { (s.from, s.to) = (a, z) }
        }
    }
}

/// What stands over or under a letter when texts are compared, and the colour of a skin.
private func isOver(_ c: Unicode.Scalar) -> Bool { c.value >= 0x300 && ([.nonspacingMark, .enclosingMark].contains(c.properties.generalCategory) || (0x1F3FB...0x1F3FF).contains(c.value)) }
/// Looks character by character at what is left of each once the options have let go of what they don't look at.
struct FoldedSearch {
    let text: UnsafeBufferPointer<UInt8>, o: String.CompareOptions, loose: Bool, wanted: [UInt32], tongue: Locale?
    var from: Int, to: Int
    /// What single ones come to: a text has few, many times each.
    private var known: [UInt32: [UInt32]] = [:]

    init(text: UnsafeBufferPointer<UInt8>, from: Int, to: Int, o: String.CompareOptions, loose: Bool, wanted: [UInt32], tongue: Locale?) { (self.text, self.from, self.to, self.o, self.loose, self.wanted, self.tongue) = (text, from, to, o, loose, wanted, tongue) }

    /// Nothing of a character that is only marks.
    static func seen(_ s: String, _ o: String.CompareOptions, _ l: Locale?) -> [UInt32] {
        let all = folded(o.contains(.literal) ? s : s.precomposedStringWithCanonicalMapping, o, l).unicodeScalars
        // Without regard to case a digit is the same in every writing, letter by letter too.
        if o.contains([.caseInsensitive, .literal]) { return all.map { c in c.value >= 0x80 ? c.properties.numericValue.flatMap { c.properties.numericType != .numeric && $0 >= 0 && $0 < 10 ? 48 + UInt32($0) : nil } ?? c.value : c.value } }
        // The colour of a skin is taken for a mark here, and nowhere else.
        return o.contains(.diacriticInsensitive) ? all.compactMap { (0x1F3FB...0x1F3FF).contains($0.value) ? nil : $0.value } : all.map { $0.value }
    }
    /// The same for a whole character of Swift's: nothing of any writing is left that only goes on with a letter, if it is written apart from that.
    static func bared(_ s: String, _ o: String.CompareOptions, _ l: Locale?) -> [UInt32] {
        guard o.contains(.diacriticInsensitive), !o.contains(.literal), s.unicodeScalars.contains(where: { $0.value >= 0x510 }) else { return seen(s, o, l) }
        let all = s.unicodeScalars.filter { !goesOn($0) }
        return seen(String(String.UnicodeScalarView(all)), o, l)
    }
    private func string(_ a: Int, _ z: Int) -> String { String(decoding: UnsafeBufferPointer(rebasing: text[a..<z]), as: UTF8.self) }
    private func next(_ i: Int) -> Int { let c = text[i]; return min(i + (c < 0x80 ? 1 : c < 0xE0 ? 2 : c < 0xF0 ? 3 : 4), to) }
    /// Where the character that starts here ends.
    private func end(_ i: Int) -> Int {
        let c = text[i], n = next(i)
        if o.contains(.literal) || n >= to { return n }
        let d = text[n]
        if loose { var e = n; while e < to, text[e] >= 0xCC, isMark(string(e, next(e)).unicodeScalars.first!) { e = next(e) }; return e }
        if c < 0xCC || c >= 0xE4 && c <= 0xE9, d < 0xCC || d >= 0xE4 && d <= 0xE9 { return c == 13 && d == 10 ? n + 1 : n }
        var wide = 32
        while true {
            var z = min(i + wide, to)
            while z < to, text[z] & 0xC0 == 0x80 { z -= 1 }
            let s = string(i, z), e = i + s[..<s.index(after: s.startIndex)].utf8.count
            // One that fills what was looked at may go on.
            if e < z || z == to { return e }
            wide *= 2
        }
    }
    /// Where a match that starts here ends. One may stand for many: `ß` is found as `ss`.
    private mutating func match(_ start: Int) -> Int? {
        var i = start, k = 0
        while k < wanted.count {
            guard i < to else { return nil }
            let e = end(i), c = text[i]
            if e == i + 1 {
                guard wanted[k] == (c == 73 && tongue != nil ? 0x131 : UInt32(o.contains(.caseInsensitive) ? lower(c) : c)) else { return nil }
                k += 1
            } else {
                var all: [UInt32]
                if e == next(i) {
                    var v = UInt32(c & (c < 0xE0 ? 0x1F : c < 0xF0 ? 0x0F : 0x07))
                    for j in i + 1..<e { v = v << 6 | UInt32(text[j] & 0x3F) }
                    if let one = known[v] { all = one } else { all = loose ? FoldedSearch.seen(string(i, e), o, tongue) : FoldedSearch.bared(string(i, e), o, tongue); known[v] = all }
                } else { all = loose ? FoldedSearch.seen(string(i, e), o, tongue) : FoldedSearch.bared(string(i, e), o, tongue) }
                if all.isEmpty, k == 0 { return nil }
                // A mark that has one sign with its letter is a part of that too.
                if !loose, o.contains(.diacriticInsensitive), all != Array(wanted[k..<Swift.min(k + all.count, wanted.count)]) { all = FoldedSearch.bared(string(i, e).precomposedStringWithCanonicalMapping, o, tongue) }
                for x in all { guard k < wanted.count, wanted[k] == x else { return nil }; k += 1 }
            }
            i = e
        }
        return i
    }
    mutating func find() -> Range<Int>? {
        if !o.contains(.backwards) {
            var i = from
            while i < to { if let e = match(i) { return i..<e }; if o.contains(.anchored) { return nil }; i = end(i) }
            return nil
        }
        var marks: [Int] = [], i = from
        while i < to { marks.append(i); i = end(i) }
        for i in marks.reversed() { if let e = match(i) { return !o.contains(.anchored) || e == to ? i..<e : nil } }
        return nil
    }
}

func folded(_ s: String, _ o: String.CompareOptions, _ l: Locale?) -> String {
    guard o.contains(.caseInsensitive), let l else { return folded(s, o) }
    if l.hasTwoIs {
        // The marks go first: what is left of an `İ` then is an I.
        let bare = folded(s.replacingOccurrences(of: "I\u{307}", with: "i", options: .literal), o.subtracting(.caseInsensitive))
        return folded(bare.replacingOccurrences(of: "İ", with: "i", options: .literal).replacingOccurrences(of: "I", with: "ı", options: .literal), o.intersection([.caseInsensitive, .widthInsensitive]))
    }
    // Lithuanian tells the dot that stays under a grave accent.
    if l.language.languageCode?.identifier == "lt", !o.contains(.diacriticInsensitive), s.unicodeScalars.contains("Ì") { return folded(s.replacingOccurrences(of: "Ì", with: "i\u{307}\u{300}", options: .literal), o) }
    return folded(s, o)
}
func folded(_ s: String, _ o: String.CompareOptions) -> String {
    guard o.folds else { return s }
    if withBytes(s, isASCII) {
        guard o.contains(.caseInsensitive) else { return s }
        return s.utf8.contains { $0 >= 65 && $0 <= 90 } ? String(decoding: s.utf8.map(lower), as: UTF8.self) : s
    }
    return _native_fold(s, o.native)
}

extension StringProtocol {
    public func range<T: StringProtocol>(of other: T, options o: String.CompareOptions = [], range r: Range<Index>? = nil, locale: Locale? = nil) -> Range<Index>? {
        if o.contains(.regularExpression) { return regexRange(String(other), o, r) }
        return find(other, o, from: r?.lowerBound ?? startIndex, to: r?.upperBound ?? endIndex, loose: locale != nil, locale: locale)
    }
    public func contains<T: StringProtocol>(_ other: T) -> Bool { find(other, [], from: startIndex, to: endIndex) != nil }
    public func localizedCaseInsensitiveContains<T: StringProtocol>(_ other: T) -> Bool { find(other, .caseInsensitive, from: startIndex, to: endIndex, loose: true, locale: .current) != nil }
    public func localizedStandardContains<T: StringProtocol>(_ other: T) -> Bool { localizedStandardRange(of: other) != nil }
    public func localizedStandardRange<T: StringProtocol>(of other: T) -> Range<Index>? { find(other, [.caseInsensitive, .diacriticInsensitive], from: startIndex, to: endIndex, loose: true, locale: .current) }

    public func rangeOfCharacter(from set: CharacterSet, options o: String.CompareOptions = [], range r: Range<Index>? = nil) -> Range<Index>? {
        let r = r ?? startIndex..<endIndex, all = unicodeScalars
        if o.contains(.anchored) {
            guard !r.isEmpty else { return nil }
            let i = o.contains(.backwards) ? all.index(before: r.upperBound) : r.lowerBound
            return set.contains(all[i]) ? i..<all.index(after: i) : nil
        }
        if o.contains(.backwards) {
            var i = r.upperBound
            while i > r.lowerBound { let end = i; i = all.index(before: i); if set.contains(all[i]) { return i..<end } }
            return nil
        }
        var i = r.lowerBound
        while i < r.upperBound { let next = all.index(after: i); if set.contains(all[i]) { return i..<next }; i = next }
        return nil
    }

    // MARK: Taking apart and putting together

    public func components<T: StringProtocol>(separatedBy separator: T) -> [String] {
        // The end of a line is found in `\r\n` too.
        pieces(separator, separator == "\n" ? .literal : [], loose: false)
    }
    func pieces(_ separator: some StringProtocol, _ o: String.CompareOptions, loose: Bool) -> [String] {
        var out: [String] = [], from = startIndex
        findAll(separator, o, from: from, to: endIndex, loose: loose) { out.append(String(self[from..<$0.lowerBound])); from = $0.upperBound; return true }
        out.append(String(self[from..<endIndex]))
        return out
    }
    public func components(separatedBy set: CharacterSet) -> [String] {
        var out: [String] = [], from = startIndex, i = startIndex
        let all = unicodeScalars
        while i < endIndex { let next = all.index(after: i); if set.contains(all[i]) { out.append(String(self[from..<i])); from = next }; i = next }
        out.append(String(self[from..<endIndex]))
        return out
    }
    public func trimmingCharacters(in set: CharacterSet) -> String {
        let all = unicodeScalars
        var from = startIndex, to = endIndex
        while from < to, set.contains(all[from]) { from = all.index(after: from) }
        while to > from { let i = all.index(before: to); if !set.contains(all[i]) { break }; to = i }
        return String(self[from..<to])
    }
    public func replacingOccurrences<T: StringProtocol, R: StringProtocol>(of target: T, with new: R, options o: String.CompareOptions = [], range r: Range<Index>? = nil) -> String {
        guard !target.isEmpty else { return String(self) }
        if o.contains(.regularExpression) { return regexReplacing(String(target), String(new), o, r) }
        var found: [Range<Index>] = []
        findAll(target, o, from: r?.lowerBound ?? startIndex, to: r?.upperBound ?? endIndex, loose: true) { if !$0.isEmpty { found.append($0) }; return true }
        guard !found.isEmpty else { return String(self) }
        if o.contains(.backwards) { found.reverse() }
        var out = "", from = startIndex
        for one in found { out += self[from..<one.lowerBound]; out += new; from = one.upperBound }
        out += self[from..<endIndex]
        return out
    }
    public func replacingCharacters<T: StringProtocol, R: RangeExpression>(in r: R, with new: T) -> String where R.Bound == Index {
        let r = r.relative(to: self)
        return String(self[startIndex..<r.lowerBound]) + new + self[r.upperBound..<endIndex]
    }

    // MARK: Comparing

    public func compare<T: StringProtocol>(_ other: T, options o: String.CompareOptions = [], range r: Range<Index>? = nil, locale: Locale? = nil) -> ComparisonResult {
        let a = r.map { String(self[$0]) } ?? String(self), b = String(other)
        if let locale { return a.collate(b, o, locale) }
        return a.plainly(b, o)
    }
    var unmarked: String {
        let s = String(self)
        return withBytes(s, isASCII) || !s.unicodeScalars.contains(where: isOver) ? s : String(String.UnicodeScalarView(s.unicodeScalars.filter { !isOver($0) }))
    }
    private func plainly(_ b: String, _ o: String.CompareOptions) -> ComparisonResult {
        var x = folded(String(self), o), y = folded(b, o)
        // What folding leaves of marks, those of India's letters and of Arabic ones and the colour of a skin, doesn't count either.
        if o.contains(.diacriticInsensitive), !o.contains(.literal) {
            func bare(_ s: String) -> String { (s.unicodeScalars.contains { $0.value == 0x3099 || $0.value == 0x309A } ? s.precomposedStringWithCanonicalMapping : s).unmarked }
            (x, y) = (bare(x), bare(y))
        }
        if o.contains(.numeric) {
            if let r = byNumbers(x.precomposedStringWithCanonicalMapping, y.precomposedStringWithCanonicalMapping) { return r }
            return o.contains(.forcedOrdering) ? tied(b) : .orderedSame
        }
        if o.contains(.literal) {
            var i = x.utf16.makeIterator(), j = y.utf16.makeIterator()
            while true {
                let (c, d) = (i.next(), j.next())
                guard let c else { if d != nil { return .orderedAscending }; break }
                guard let d else { return .orderedDescending }
                if c != d { return c < d ? .orderedAscending : .orderedDescending }
            }
        } else if x != y { return x < y ? .orderedAscending : .orderedDescending }
        return o.contains(.forcedOrdering) && o.folds ? plainly(b, []) : .orderedSame
    }
    /// What is left to tell two apart: `9` before `09`, and then the bytes.
    private func tied(_ b: String) -> ComparisonResult {
        func bare(_ s: String) -> [UInt8] {
            var out: [UInt8] = []
            for c in s.utf8 { if c >= 48, c <= 57, out.last == 48, out.count < 2 || !(48...57).contains(out[out.count - 2]) { out.removeLast() }; out.append(c) }
            return out
        }
        if utf8.count != b.utf8.count, bare(String(self)) == bare(b) { return utf8.count < b.utf8.count ? .orderedAscending : .orderedDescending }
        return plainly(b, .literal)
    }
    /// Digits as the numbers they make; nil when that leaves the two the same.
    private func byNumbers(_ x: String, _ y: String) -> ComparisonResult? {
        let a = Array(x.unicodeScalars), b = Array(y.unicodeScalars)
        /// What a digit of any script is worth
        func worth(_ c: Unicode.Scalar) -> UInt32? { c.value < 0x80 ? c.value >= 48 && c.value <= 57 ? c.value - 48 : nil : c.properties.generalCategory == .decimalNumber ? c.properties.numericValue.map { UInt32($0) } : nil }
        func digit(_ c: Unicode.Scalar) -> Bool { worth(c) != nil }
        var i = 0, j = 0
        while i < a.count, j < b.count {
            if digit(a[i]), digit(b[j]) {
                while i < a.count, worth(a[i]) == 0 { i += 1 }
                while j < b.count, worth(b[j]) == 0 { j += 1 }
                var m = i, n = j
                while m < a.count, digit(a[m]) { m += 1 }
                while n < b.count, digit(b[n]) { n += 1 }
                if m - i != n - j { return m - i < n - j ? .orderedAscending : .orderedDescending }
                while i < m { let c = worth(a[i])!, d = worth(b[j])!; if c != d { return c < d ? .orderedAscending : .orderedDescending }; i += 1; j += 1 }
                continue
            }
            if a[i] != b[j] { return a[i] < b[j] ? .orderedAscending : .orderedDescending }
            i += 1; j += 1
        }
        return i < a.count ? .orderedDescending : j < b.count ? .orderedAscending : nil
    }
    func collate(_ other: some StringProtocol, _ o: String.CompareOptions, _ locale: Locale) -> ComparisonResult {
        let a = String(self), b = String(other)
        if a.utf8.elementsEqual(b.utf8) { return .orderedSame }
        let turkish = o.contains(.caseInsensitive) && ["tr", "az"].contains(locale.held.language ?? "") ? locale : nil
        let (i, j, over) = turkish != nil ? a.parting(b, o, turkish) : a.quickly(b, o) ?? a.parting(b, o, nil)
        var r = over ?? _native_collate(i > 0 ? String(a.utf8.dropFirst(i))! : a, j > 0 ? String(b.utf8.dropFirst(j))! : b, locale.held.order, o.native | (o.contains(.numeric) ? 8 : 0))
        // The marks that count are those of scripts after Cyrillic.
        if r == 0, over == nil, o.contains(.diacriticInsensitive), a.unicodeScalars.contains(where: { $0.value >= 0x510 }) || b.unicodeScalars.contains(where: { $0.value >= 0x510 }) { r = _native_collate(a, b, locale.held.order, o.subtracting(.diacriticInsensitive).native | (o.contains(.numeric) ? 8 : 0)) }
        let forced = o.contains(.forcedOrdering)
        if r != 0, over == nil || !forced { return r < 0 ? .orderedAscending : .orderedDescending }
        guard forced else { return .orderedSame }
        let finer = _native_collate(a, b, locale.held.order, 8 | 32)
        return finer < 0 ? .orderedAscending : finer > 0 ? .orderedDescending : a.tied(b)
    }
    /// `parting` of two texts of ASCII only.
    private func quickly(_ b: String, _ o: String.CompareOptions) -> (Int, Int, Int32?)? {
        withBytes(String(self)) { x in withBytes(b) { y in
            guard isASCII(x), isASCII(y) else { return nil }
            let least = min(x.count, y.count), anyCase = o.contains(.caseInsensitive)
            var i = 0
            while i < least, x[i] == y[i] || anyCase && lower(x[i]) == lower(y[i]) { i += 1 }
            if i == least { return (i, i, x.count == y.count ? 0 : x.count < y.count ? -1 : 1) }
            return (max(0, i - 1), max(0, i - 1), nil)
        } }
    }
    /// Where two texts go apart, one letter back, as how many bytes of each are the same; the third is who comes first when that is settled already.
    private func parting(_ b: String, _ o: String.CompareOptions, _ turkish: Locale?) -> (Int, Int, Int32?) {
        let x = Array(unicodeScalars), y = Array(b.unicodeScalars), marks = o.contains(.diacriticInsensitive), folds = o.folds
        func plain(_ c: Unicode.Scalar) -> String { folded(String(c), o, turkish) }
        func same(_ c: Unicode.Scalar, _ d: Unicode.Scalar) -> Bool { c == d || folds && c.value < 0x10000 && d.value < 0x10000 && !(marks && isOver(c)) && plain(c) == plain(d) }
        var i = 0, j = 0, last = (0, 0)
        while true {
            if marks, i > 0 { while i < x.count, isOver(x[i]) { i += 1 }; while j < y.count, isOver(y[j]) { j += 1 } }
            if i == x.count || j == y.count { return (i, j, i == x.count ? j == y.count ? 0 : -1 : 1) }
            if !same(x[i], y[j]) { break }
            if !isOver(x[i]) { last = (i, j) }
            i += 1; j += 1
        }
        if folds, i < x.count, j < y.count, !isOver(x[i]), !isOver(y[j]), folded(String(String.UnicodeScalarView(x[i...])), o, turkish) == folded(String(String.UnicodeScalarView(y[j...])), o, turkish), !(x[i...].contains { $0.value > 0xFFFF }) { return (i, j, 0) }
        return (x[..<last.0].reduce(0) { $0 + UTF8.width($1) }, y[..<last.1].reduce(0) { $0 + UTF8.width($1) }, nil)
    }
    public func caseInsensitiveCompare<T: StringProtocol>(_ other: T) -> ComparisonResult {
        // A letter comes before the same with a mark, whatever follows: by the letters and marks apart.
        let b = String(other), x = folded(String(self), .caseInsensitive).decomposedStringWithCanonicalMapping, y = folded(b, .caseInsensitive).decomposedStringWithCanonicalMapping
        for (c, d) in zip(x.unicodeScalars, y.unicodeScalars) where c != d { return c < d ? .orderedAscending : .orderedDescending }
        return x.utf8.count == y.utf8.count ? .orderedSame : x.utf8.count < y.utf8.count ? .orderedAscending : .orderedDescending
    }
    public func localizedCompare<T: StringProtocol>(_ other: T) -> ComparisonResult { collate(other, [], .current) }
    public func localizedCaseInsensitiveCompare<T: StringProtocol>(_ other: T) -> ComparisonResult { collate(other, .caseInsensitive, .current) }
    /// As the Finder orders names.
    public func localizedStandardCompare<T: StringProtocol>(_ other: T) -> ComparisonResult { collate(other, [.caseInsensitive, .widthInsensitive, .numeric, .forcedOrdering], .current) }
    public func commonPrefix<T: StringProtocol>(with other: T, options o: String.CompareOptions = []) -> String {
        var i = startIndex, j = other.startIndex
        while i < endIndex, j < other.endIndex, o.folds ? folded(String(self[i]), o) == folded(String(other[j]), o) : self[i] == other[j] { i = index(after: i); j = other.index(after: j) }
        return String(self[..<i])
    }
}
