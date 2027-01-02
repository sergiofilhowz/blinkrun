// The rest of what Foundation gives a String.

extension StringProtocol {
    public func padding<T: StringProtocol>(toLength n: Int, withPad pad: T, startingAt i: Int) -> String {
        let units = utf16.count
        if units >= n { return String(decoding: utf16.prefix(n), as: UTF16.self) }
        let with = Array(pad.utf16)
        var out = Array(utf16), k = i
        while out.count < n { out.append(with[k % with.count]); k += 1 }
        return String(decoding: out, as: UTF16.self)
    }
    public var capitalized: String { titled(.swift) }
    /// In ICU's own way what starts with a digit is a word too, and a line holds two together: `3rd Foo_bar`, where Swift alone says `3Rd Foo_Bar`.
    func titled(_ way: Tongue.Title, _ locale: Locale? = nil) -> String {
        let own = way == .icu
        var out = "", inWord = false, before: Character = " ", length = 0
        for c in self {
            length = inWord ? length + 1 : 0
            defer { before = c }
            if let locale, c.isLetter, let own = inWord ? Tongue.next(c, after: length == 1 ? before : " ", locale) : Tongue.first(c, locale, own) { out += own; inWord = true; continue }
            // An ideograph or a kana is a word by itself.
            if c.isLetter, !(c.unicodeScalars.first!.value >= 0x2E80 && c.unicodeScalars.first!.value < 0xA4D0) { out += inWord ? c.lowercased() : way == .swift && c.isUppercase ? String(c) : c == "ß" ? "Ss" : c.unicodeScalars.count == 1 ? c.unicodeScalars.first!.properties.titlecaseMapping : c.uppercased(); inWord = true } else {
                out.append(c)
                // Inside a word an apostrophe between letters doesn't end it.
                if own, c.isNumber || c == "_" { inWord = true } else if inWord, !(c == "'" || c == "’" || c == "\u{AD}" || own && c == "·") { inWord = false }
            }
        }
        return out
    }
    public var localizedCapitalized: String { capitalized(with: .current) }
    public var localizedLowercase: String { lowercased(with: .current) }
    public var localizedUppercase: String { uppercased(with: .current) }
    public func capitalized(with locale: Locale?) -> String { finalSigmas(titled(.icu, locale)) }
    public func lowercased(with locale: Locale?) -> String { finalSigmas(locale.map { Tongue.lower(String(self), $0) } ?? lowercased()) }
    /// A sigma that ends a word has a form of its own, which Swift alone doesn't give.
    func finalSigmas(_ out: String) -> String {
        guard utf8.contains(0xCE), out.contains("σ") else { return out }
        let was = Array(unicodeScalars), now = Array(out.unicodeScalars)
        guard was.count == now.count else { return out }
        func letter(_ i: Int) -> Bool { was.indices.contains(i) && was[i].properties.isCased }
        return String(String.UnicodeScalarView(now.indices.map { was[$0] == "Σ" && now[$0] == "σ" && letter($0 - 1) && !letter($0 + 1) ? "ς" : now[$0] }))
    }
    public func uppercased(with locale: Locale?) -> String { locale.map { Tongue.upper(String(self), $0) } ?? uppercased() }
    public func folding(options: String.CompareOptions = [], locale: Locale?) -> String { folded(String(self), options, locale) }

    public var decomposedStringWithCanonicalMapping: String { withBytes(self, isASCII) ? String(self) : _native_normalize(String(self), 0) }
    public var precomposedStringWithCanonicalMapping: String { withBytes(self, isASCII) ? String(self) : _native_normalize(String(self), 1) }
    public var decomposedStringWithCompatibilityMapping: String { withBytes(self, isASCII) ? String(self) : _native_normalize(String(self), 2) }
    public var precomposedStringWithCompatibilityMapping: String { withBytes(self, isASCII) ? String(self) : _native_normalize(String(self), 3) }

    public func appending<T: StringProtocol>(_ other: T) -> String { String(self) + other }
    public func appendingFormat<T: StringProtocol>(_ format: T, _ args: any CVarArg...) -> String { String(self) + String(format: String(format), arguments: args) }
    public func substring(from i: Index) -> String { String(self[i...]) }
    public func substring(to i: Index) -> String { String(self[..<i]) }
    public func substring(with r: Range<Index>) -> String { String(self[r]) }
    public var hash: Int { String(self).hashValue }

    // MARK: %41

    public func addingPercentEncoding(withAllowedCharacters set: CharacterSet) -> String? {
        let set = set.kept.isEmpty ? set : set.subtracting(CharacterSet(charactersIn: set.kept))
        return withBytes(self) { b in
            let more = b.reduce(0) { $1 < 128 && set.has(ascii: $1) ? $0 : $0 + 2 }
            guard more > 0 else { return String(self) }
            return String(unsafeUninitializedCapacity: b.count + more) { out in
                var o = 0
                for c in b {
                    if c < 128, set.has(ascii: c) { out[o] = c; o += 1; continue }
                    out[o] = 37; out[o + 1] = upperHex(c >> 4); out[o + 2] = upperHex(c & 15); o += 3
                }
                return o
            }
        }
    }
    public var removingPercentEncoding: String? {
        withBytes(self) { b in
            guard b.contains(37) else { return String(self) }
            var out: [UInt8] = [], i = 0
            out.reserveCapacity(b.count)
            while i < b.count {
                if b[i] != 37 { out.append(b[i]); i += 1; continue }
                guard i + 2 < b.count, let x = hexDigit(b[i + 1]), let y = hexDigit(b[i + 2]) else { return nil }
                out.append(x << 4 | y); i += 3
            }
            return String(validating: out, as: UTF8.self)
        }
    }

    // MARK: Lines, words and the like

    private func ends(_ c: Unicode.Scalar, _ paragraphs: Bool) -> Bool { c.value >= 10 && (c == "\n" || c == "\r" || c.value == 0x2029 || !paragraphs && (c.value == 0x85 || c.value == 0x2028)) }
    /// Where what holds a range starts, ends, and ends without its mark.
    private func around(_ r: Range<Index>, _ paragraphs: Bool) -> (start: Index, end: Index, contentsEnd: Index) {
        let all = unicodeScalars
        /// Half of a character of two units is in that character.
        func first(_ i: Index) -> Index { i > startIndex && i < endIndex ? all.index(before: all.index(after: i)) : i }
        var from = first(r.lowerBound), to = first(r.upperBound)
        if to < r.upperBound { to = all.index(after: to) }
        if from > startIndex, from < endIndex, all[from] == "\n", all[all.index(before: from)] == "\r" { from = all.index(before: from) }
        while from > startIndex { let i = all.index(before: from); if ends(all[i], paragraphs) { break }; from = i }
        // A range that ends just after a mark ends there.
        if to > r.lowerBound {
            let i = all.index(before: to)
            if ends(all[i], paragraphs) { to = i; if all[i] == "\n", i > from, all[all.index(before: i)] == "\r" { to = all.index(before: i) } }
        } else if to > startIndex, to < endIndex, all[to] == "\n", all[all.index(before: to)] == "\r" { to = all.index(before: to) }
        while to < endIndex, !ends(all[to], paragraphs) { to = all.index(after: to) }
        let contents = to
        if to < endIndex { let first = all[to]; to = all.index(after: to); if first == "\r", to < endIndex, all[to] == "\n" { to = all.index(after: to) } }
        return (from, to, contents)
    }
    public func lineRange(for r: some RangeExpression<String.Index>) -> Range<Index> { let a = around(r.relative(to: self), false); return a.start..<a.end }
    public func paragraphRange(for r: some RangeExpression<String.Index>) -> Range<Index> { let a = around(r.relative(to: self), true); return a.start..<a.end }
    public func getLineStart<R: RangeExpression>(_ start: UnsafeMutablePointer<Index>, end: UnsafeMutablePointer<Index>, contentsEnd: UnsafeMutablePointer<Index>, for r: R) where R.Bound == String.Index {
        (start.pointee, end.pointee, contentsEnd.pointee) = around(r.relative(to: self), false)
    }
    public func getParagraphStart<R: RangeExpression>(_ start: UnsafeMutablePointer<Index>, end: UnsafeMutablePointer<Index>, contentsEnd: UnsafeMutablePointer<Index>, for r: R) where R.Bound == String.Index {
        (start.pointee, end.pointee, contentsEnd.pointee) = around(r.relative(to: self), true)
    }
    public func rangeOfComposedCharacterSequence(at i: Index) -> Range<Index> { rangeOfComposedCharacterSequences(for: i..<i) }
    public func rangeOfComposedCharacterSequences<R: RangeExpression>(for r: R) -> Range<Index> where R.Bound == String.Index {
        let r = r.relative(to: self)
        guard r.lowerBound < endIndex else { return r }
        let first = composed(r.lowerBound)
        return r.isEmpty ? first : first.lowerBound..<composed(unicodeScalars.index(before: r.upperBound)).upperBound
    }
    /// Nothing around a place is anything but a letter by itself.
    private func isAlone(_ i: Index) -> Bool {
        let all = unicodeScalars
        guard all[i].value < 0x300 else { return false }
        let next = all.index(after: i)
        return next == endIndex || all[next].value < 0x300
    }
    /// The letter that a place is in with the marks on it, as far as a caret goes at once. Consonants that are written as one are letters of their
    /// own here, which a `Character` has together, as it has a Thai letter and its AM; a vowel of Burma's stays with its letter, and what
    /// keeps two letters apart is with neither.
    func letter(_ i: Index) -> Range<Index> {
        let all = unicodeScalars
        if isAlone(i) { let i = all.index(before: all.index(after: i)); return i..<all.index(after: i) }
        let next = index(after: i)
        var from = index(before: next), to = next
        func isMark(_ i: Index) -> Bool { all[i].value >= 0x900 && [.nonspacingMark, .spacingMark, .enclosingMark].contains(all[i].properties.generalCategory) }
        if all[from] == "\r", to > all.index(after: from) { let middle = all.index(after: from); return i < middle ? from..<middle : middle..<to }
        while from > startIndex, isMark(from) { from = index(before: from) }
        while to < endIndex, isMark(to) { to = index(after: to) }
        var at = from, before: Unicode.Scalar?
        while at < to {
            let c = all[at]
            if let b = before, c.value != 0x200D, c.value >= 0x80 || b.value >= 0x80, c.value == 0xE33 || c.value == 0xEB3 || c.value == 0x200C || b.value == 0x200C || b.isVirama && !isMark(at) { if at > i { return from..<at }; from = at }
            if c.value != 0x200D { before = c }
            at = all.index(after: at)
        }
        return from..<to
    }
    /// With the consonants that a virama makes one with it. Tamil writes two pairs as one, and the others one after the other.
    private func composed(_ i: Index) -> Range<Index> {
        let one = letter(i), all = unicodeScalars
        if one.upperBound == endIndex || all[one.upperBound].value < 0x80 && isAlone(one.lowerBound), one.lowerBound == startIndex || all[all.index(before: one.lowerBound)].value < 0x300 { return one }
        /// Whether what ends here goes on with the letter behind it
        func goesOn(_ r: Range<Index>) -> Bool {
            guard r.upperBound < endIndex, all[r.upperBound].properties.isAlphabetic else { return false }
            var k = all.index(before: r.upperBound), joins = false
            if all[k].value == 0x200D, k > r.lowerBound { k = all.index(before: k); joins = true }
            guard all[k].isVirama, k > r.lowerBound else { return joins }
            guard all[k].value == 0xBCD else { return true }
            return switch (all[all.index(before: k)].value, all[r.upperBound].value) { case (0xB95, 0xBB7), (0xBB6, 0xBB0), (0xBB8, 0xBB0): true; default: false }
        }
        var from = one, to = one
        while from.lowerBound > startIndex, case let p = letter(all.index(before: from.lowerBound)), goesOn(p) { from = p }
        while goesOn(to) { to = letter(to.upperBound) }
        return from.lowerBound..<to.upperBound
    }
    /// What a stroke of the delete key takes of a letter: from Hebrew to Mongolian one sign after the other, elsewhere all of it.
    func deleted(_ i: Index) -> Range<Index> {
        let one = letter(i), all = unicodeScalars
        func isApart(_ c: Unicode.Scalar) -> Bool { c.value >= 0x530 && c.value < 0x1950 && !(c.value >= 0x1100 && c.value < 0x1200) }
        guard all[one.lowerBound..<one.upperBound].contains(where: isApart) else { return one }
        var from = all.index(before: all.index(after: i))
        if all[from].value == 0x200D, from > one.lowerBound { from = all.index(before: from) }
        var to = all.index(after: from)
        if to < one.upperBound, all[to].value == 0x200D { to = all.index(after: to) }
        return from..<to
    }
    public func enumerateLines(invoking f: @escaping (String, inout Bool) -> Void) {
        var i = startIndex, stop = false
        while i < endIndex, !stop { let a = around(i..<i, false); f(String(self[i..<a.contentsEnd]), &stop); i = a.end }
    }
    public func enumerateSubstrings<R: RangeExpression>(in r: R, options o: String.EnumerationOptions = [], _ f: @escaping (String?, Range<Index>, Range<Index>, inout Bool) -> Void) where R.Bound == String.Index {
        let r = r.relative(to: self)
        var pieces: [(Range<Index>, Range<Index>)] = []
        var i = r.lowerBound
        switch o.rawValue & 0xFF {
        case 0, 1:
            while i < r.upperBound { let a = around(i..<i, o.rawValue & 0xFF == 1); pieces.append((Swift.max(a.start, r.lowerBound)..<Swift.min(a.contentsEnd, r.upperBound), Swift.max(a.start, r.lowerBound)..<Swift.min(a.end, r.upperBound))); i = a.end }
        case 2, 5, 6:
            let kind = o.rawValue & 0xFF
            while i < r.upperBound { let one = kind == 2 ? rangeOfComposedCharacterSequence(at: i) : kind == 5 ? letter(i) : deleted(i); pieces.append((one, one)); i = one.upperBound }
        case 3, 4:
            let words = o.rawValue & 0xFF == 3
            var gap = i
            for end in _native_breaks(String(self[r]), words ? 0 : 1) {
                let to = utf16.index(r.lowerBound, offsetBy: abs(end))
                if !words { pieces.append((i..<to, i..<to)) } else if end < 0 { pieces.append((i..<to, gap..<to)); gap = to }
                i = to
            }
            // What is around a word goes with the one before it, but for what is in front of the first.
            for k in pieces.indices where words { pieces[k].1 = (k == 0 ? r.lowerBound : pieces[k].0.lowerBound)..<(k + 1 < pieces.count ? pieces[k + 1].0.lowerBound : r.upperBound) }
        default: unready("enumerateSubstrings with the option \(o.rawValue & 0xFF)")
        }
        if o.contains(.reverse) { pieces.reverse() }
        var stop = false
        for (one, whole) in pieces { f(o.contains(.substringNotRequired) ? nil : String(self[one]), one, whole, &stop); if stop { return } }
    }

    public func applyingTransform(_ t: StringTransform, reverse: Bool) -> String? {
        switch (t, reverse) {
        case (.stripCombiningMarks, false): return _native_fold(String(self), 2)
        case (.stripDiacritics, false):
            // Only the marks over and under a letter: what joins letters in India, the tones of Thai and the voice of a kana stay, and so do the hamza and madda of Arabic.
            func isMark(_ c: Unicode.Scalar) -> Bool { let k = c.properties.canonicalCombiningClass.rawValue; return (k == 1 || k == 7 || k >= 10 && k < 84 || k >= 200) && c.properties.isDiacritic }
            var out = String.UnicodeScalarView()
            for c in unicodeScalars {
                let all = c.isASCII ? [c] : Array(_native_normalize(String(c), 0).unicodeScalars), kept = all.filter { !isMark($0) }
                out.append(contentsOf: kept.count == all.count ? [c] : kept)
            }
            return _native_normalize(String(out), 1)
        case (.toUnicodeName, false): return unicodeScalars.map { c in c.isASCII ? String(c) : "\\N{\(c.properties.name ?? c.properties.nameAlias ?? "")}" }.joined()
        case (.toXMLHex, false): return unicodeScalars.map { c in c.isASCII ? String(c) : "&#x\(String(c.value, radix: 16, uppercase: true));" }.joined()
        case (.toLatin, false) where withBytes(self, isASCII): return String(self)
        default: return TransformNames.all.ask(t.meant, reverse: reverse).map { Transform.string($0.apply(unicodeScalars.map { $0.value })) }
        }
    }
}
extension Unicode.Scalar {
    /// A sign that takes the vowel of a consonant and joins it to the next
    fileprivate var isVirama: Bool { value >= 0x94D && properties.canonicalCombiningClass.rawValue == 9 }
}
public struct StringTransform: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue: String) { self.rawValue = rawValue }
    /// The names of these are not ICU's: each is the name of its constant in CoreFoundation, after a parenthesis.
    private init(own: String) { rawValue = ")kCFStringTransform" + own }
    public static let toLatin = Self(own: "ToLatin"), latinToKatakana = Self(own: "LatinKatakana"), latinToHiragana = Self(own: "LatinHiragana"), hiraganaToKatakana = Self(own: "HiraganaKatakana"), mandarinToLatin = Self(own: "MandarinLatin")
    public static let latinToHangul = Self(own: "LatinHangul"), latinToArabic = Self(own: "LatinArabic"), latinToHebrew = Self(own: "LatinHebrew"), latinToThai = Self(own: "LatinThai"), latinToCyrillic = Self(own: "LatinCyrillic"), latinToGreek = Self(own: "LatinGreek")
    public static let stripCombiningMarks = Self(own: "StripCombiningMarks"), stripDiacritics = Self(own: "StripDiacritics"), fullwidthToHalfwidth = Self(own: "FullwidthHalfwidth")
    public static let toUnicodeName = Self(own: "ToUnicodeName"), toXMLHex = Self(own: "ToXMLHex")
    private static let meanings = [toLatin: "Any-Latin", latinToKatakana: "Latin-Katakana", latinToHiragana: "Latin-Hiragana", hiraganaToKatakana: "Hiragana-Katakana", mandarinToLatin: "Han-Latin", latinToHangul: "Latin-Hangul", latinToArabic: "Latin-Arabic",
        latinToHebrew: "Latin-Hebrew", latinToThai: "Latin-Thai", latinToCyrillic: "Latin-Cyrillic", latinToGreek: "Latin-Greek", stripCombiningMarks: "NFD; [:Nonspacing Mark:] Remove; NFC", stripDiacritics: "NFD; [:Diacritic:] Remove; NFC",
        fullwidthToHalfwidth: "Fullwidth-Halfwidth", toUnicodeName: "Any-Name", toXMLHex: "Any-Hex/XML"]
    /// What ICU is asked for
    var meant: String { rawValue.utf8.first == 41 ? StringTransform.meanings[self] ?? rawValue : rawValue }
}

func hexDigit(_ c: UInt8) -> UInt8? { c >= 48 && c <= 57 ? c - 48 : c >= 97 && c <= 102 ? c - 87 : c >= 65 && c <= 70 ? c - 55 : nil }
func upperHex(_ n: UInt8) -> UInt8 { n < 10 ? n + 48 : n + 55 }
func lowerHex(_ n: UInt8) -> UInt8 { n < 10 ? n + 48 : n + 87 }

extension String {
    public typealias EnumerationOptions = NSString.EnumerationOptions
    public typealias EncodingConversionOptions = NSString.EncodingConversionOptions
}

// MARK: Order as a value

extension String {
    public struct StandardComparator: SortComparator, Codable, Sendable {
        let options: CompareOptions, isLocalized: Bool
        public static let localizedStandard = StandardComparator([.caseInsensitive, .numeric, .widthInsensitive, .forcedOrdering], true), localized = StandardComparator([], true), lexical = StandardComparator([], false)
        public var order = SortOrder.forward
        private init(_ o: CompareOptions, _ l: Bool) { (options, isLocalized) = (o, l) }
        private enum Keys: CodingKey { case options, isLocalized, order }
        public init(from d: any Decoder) throws {
            let c = try d.container(keyedBy: Keys.self)
            self.init(CompareOptions(rawValue: try c.decode(UInt.self, forKey: .options)), try c.decode(Bool.self, forKey: .isLocalized))
            order = try c.decode(SortOrder.self, forKey: .order)
        }
        public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: Keys.self); try c.encode(options.rawValue, forKey: .options); try c.encode(isLocalized, forKey: .isLocalized); try c.encode(order, forKey: .order) }
        public init(_ base: StandardComparator, order: SortOrder = .forward) { self = base; self.order = order }
        public func compare(_ a: String, _ b: String) -> ComparisonResult {
            let r = !isLocalized ? a.compare(b) : options.isEmpty ? a.localizedCompare(b) : a.localizedStandardCompare(b)
            return order == .forward ? r : r.reversed
        }
    }
    public struct Comparator: SortComparator, Codable, Sendable {
        private enum Keys: CodingKey { case options, locale, order }
        public init(from d: any Decoder) throws {
            let c = try d.container(keyedBy: Keys.self)
            self.init(options: CompareOptions(rawValue: try c.decode(UInt.self, forKey: .options)), locale: try c.decodeIfPresent(Locale.self, forKey: .locale), order: try c.decode(SortOrder.self, forKey: .order))
        }
        public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: Keys.self); try c.encode(options.rawValue, forKey: .options); try c.encodeIfPresent(locale, forKey: .locale); try c.encode(order, forKey: .order) }
        public let options: CompareOptions, locale: Locale?
        public var order: SortOrder
        public init(options: CompareOptions, locale: Locale? = Locale.current, order: SortOrder = .forward) { (self.options, self.locale, self.order) = (options, locale, order) }
        public init(_ standard: StandardComparator) {
            self.init(options: standard.options, locale: standard.isLocalized ? .current : nil, order: standard.order)
        }
        public func compare(_ a: String, _ b: String) -> ComparisonResult { let r = a.compare(b, options: options, locale: locale); return order == .forward ? r : r.reversed }
    }
}
extension SortComparator where Self == String.Comparator {
    public static var localizedStandard: Self { Self(.localizedStandard) }
    public static var localized: Self { Self(.localized) }
}
extension ComparisonResult { var reversed: ComparisonResult { self == .orderedSame ? self : self == .orderedAscending ? .orderedDescending : .orderedAscending } }

public enum SortOrder: Hashable, Codable, Sendable {
    case forward, reverse
    public init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Bool.self) ? .forward : .reverse }
    public func encode(to encoder: any Encoder) throws { var one = encoder.singleValueContainer(); try one.encode(self == .forward) }
}
public protocol SortComparator<Compared>: Hashable {
    associatedtype Compared
    var order: SortOrder { get set }
    func compare(_ a: Compared, _ b: Compared) -> ComparisonResult
}
public struct ComparableComparator<Compared: Comparable>: SortComparator {
    public var order: SortOrder
    public init(order: SortOrder = .forward) { self.order = order }
    public func compare(_ a: Compared, _ b: Compared) -> ComparisonResult { let r: ComparisonResult = a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame; return order == .forward ? r : r.reversed }
}
public struct KeyPathComparator<Compared>: SortComparator {
    public let keyPath: PartialKeyPath<Compared>
    public var order: SortOrder { didSet { if order != oldValue { flipped.toggle() } } }
    private var flipped = false
    private let id: AnyHashable, how: (Compared, Compared) -> ComparisonResult
    public init<V: Comparable>(_ path: KeyPath<Compared, V>, order: SortOrder = .forward) { self.init(path, comparator: ComparableComparator<V>(order: order)) }
    public init<V: Comparable>(_ path: KeyPath<Compared, V?>, order: SortOrder = .forward) {
        // Nothing comes first.
        let c = ComparableComparator<V>()
        (keyPath, self.order, id) = (path, order, "nil")
        how = { a, b in
            let r: ComparisonResult
            switch (a[keyPath: path], b[keyPath: path]) {
            case (nil, nil): r = .orderedSame
            case (nil, _): r = .orderedAscending
            case (_, nil): r = .orderedDescending
            case (let x?, let y?): r = c.compare(x, y)
            }
            return order == .forward ? r : r.reversed
        }
    }
    public init<V, C: SortComparator>(_ path: KeyPath<Compared, V>, comparator: C) where C.Compared == V { var bare = comparator; bare.order = .forward; (keyPath, order, id) = (path, comparator.order, AnyHashable(bare)); how = { comparator.compare($0[keyPath: path], $1[keyPath: path]) } }
    public init<V, C: SortComparator>(_ path: KeyPath<Compared, V>, comparator: C, order: SortOrder) where C.Compared == V { var c = comparator; c.order = order; self.init(path, comparator: c) }
    init(any path: PartialKeyPath<Compared>, order: SortOrder, _ f: @escaping (Compared, Compared) -> ComparisonResult) { (keyPath, self.order, id, how) = (path, order, "own", f) }
    public func compare(_ a: Compared, _ b: Compared) -> ComparisonResult { let r = how(a, b); return flipped ? r.reversed : r }
    public static func == (a: Self, b: Self) -> Bool { a.keyPath == b.keyPath && a.order == b.order && a.id == b.id }
    public func hash(into h: inout Hasher) { h.combine(keyPath); h.combine(order) }
}
extension Sequence {
    public func sorted<C: SortComparator>(using c: C) -> [Element] where C.Compared == Element { sorted { c.compare($0, $1) == .orderedAscending } }
    public func sorted<S: Sequence, C: SortComparator>(using all: S) -> [Element] where S.Element == C, C.Compared == Element {
        let all = Array(all)
        return sorted { a, b in for c in all { let r = c.compare(a, b); if r != .orderedSame { return r == .orderedAscending } }; return false }
    }
}
extension MutableCollection where Self: RandomAccessCollection {
    public mutating func sort<C: SortComparator>(using c: C) where C.Compared == Element { sort { c.compare($0, $1) == .orderedAscending } }
    public mutating func sort<S: Sequence, C: SortComparator>(using all: S) where S.Element == C, C.Compared == Element { let sorted = self.sorted(using: all); var i = startIndex; for x in sorted { self[i] = x; i = index(after: i) } }
}
