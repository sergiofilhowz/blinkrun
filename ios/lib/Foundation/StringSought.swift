// Looking for a text as NSString does it, and everything that is given a language: marks belong to the letter that they are on, but a text
// may begin in the middle of one; digits of all writings are the same; and Hindi, Bengali and Gujarati are found by what collation looks at.
// Measured on an iPhone with every piece of words in thirty writings; how it gets there is ours.

/// Goes over the text's bytes, one letter with its marks after the other, for what bytes alone can't tell.
struct SoughtText {
    private let text: UnsafeBufferPointer<UInt8>, o: String.CompareOptions, tongue: Locale?
    var from: Int, to: Int
    private let byWeight: Bool, drops: Bool
    /// What has to be there, one after the other
    private var wanted: [UInt32] = []
    /// How many marks the last letter of it has
    private var lastMarks = 0
    /// What single letters come to: a text has few, many times each.
    private var known: [UInt32: [UInt32]] = [:]

    init(text: UnsafeBufferPointer<UInt8>, from: Int, to: Int, o: String.CompareOptions, needle: String, tongue: Locale?) {
        (self.text, self.from, self.to, self.o, self.tongue) = (text, from, to, o, tongue)
        let all = needle.unicodeScalars
        byWeight = all.contains { Self.isWeighed($0) } || all.allSatisfy { Self.isNorthern($0.value) && (Self.goesOn($0) || $0.properties.generalCategory == .spacingMark) }
        drops = o.contains(.diacriticInsensitive)
        withBytes(needle) { bytes in
            var s = self, i = 0
            (s.from, s.to) = (0, bytes.count)
            s = SoughtText(s, over: bytes)
            while i < bytes.count { let one = s.letter(i); wanted += one.bare ?? one.whole; lastMarks = one.marks; i = one.end }
            known = s.known
        }
    }
    private init(_ s: SoughtText, over bytes: UnsafeBufferPointer<UInt8>) { (text, o, tongue, from, to, byWeight, drops) = (bytes, s.o, s.tongue, 0, bytes.count, s.byWeight, s.drops) }

    // MARK: Letters

    /// The blocks of Devanagari, Bengali and Gujarati
    private static func isNorthern(_ v: UInt32) -> Bool { v >= 0x900 && v < 0xA00 || v >= 0xA80 && v < 0xB00 }
    /// A letter of theirs or any digit makes a search go by weights.
    private static func isWeighed(_ c: Unicode.Scalar) -> Bool {
        if c.value < 0x80 { return c.value >= 48 && c.value <= 57 }
        if c.value >= 0xA8F2, c.value <= 0xA8FE { return true }
        return isNorthern(c.value) ? !goesOn(c) && c.properties.generalCategory != .spacingMark && c.value != 0x964 && c.value != 0x965 : c.value < 0x10000 && c.properties.generalCategory == .decimalNumber
    }
    private static func isVirama(_ v: UInt32) -> Bool { v >= 0x94D && Unicode.Scalar(v)!.properties.canonicalCombiningClass.rawValue == 9 && v != 0xBCD }
    /// Whether a letter goes on with this. What joins two faces isn't a part of the first.
    static func goesOn(_ c: Unicode.Scalar) -> Bool {
        c.value >= 0x300 && c.value != 0x200D && !(c.value >= 0xAC00 && c.value < 0xD800) && !(c.value >= 0x3400 && c.value < 0xA000) && (c.properties.isGraphemeExtend || (0x1F3FB...0x1F3FF).contains(c.value))
    }
    private func scalar(_ i: Int) -> (Unicode.Scalar, Int) {
        let c = UInt32(text[i])
        func more(_ n: Int) -> UInt32 { i + n < text.count ? UInt32(text[i + n] & 0x3F) : 0 }
        if c < 0x80 { return (Unicode.Scalar(c)!, i + 1) }
        if c < 0xE0 { return (Unicode.Scalar((c & 0x1F) << 6 | more(1)) ?? "?", i + 2) }
        if c < 0xF0 { return (Unicode.Scalar((c & 0x0F) << 12 | more(1) << 6 | more(2)) ?? "?", i + 3) }
        return (Unicode.Scalar((c & 0x07) << 18 | more(1) << 12 | more(2) << 6 | more(3)) ?? "?", i + 4)
    }
    private func before(_ i: Int) -> Int { var k = i - 1; while k > 0, text[k] & 0xC0 == 0x80 { k -= 1 }; return k }

    /// What a letter comes to with its marks (`whole`) and, where they may be left out, without them; where it ends, and where its marks begin.
    private struct Letter { var whole: [UInt32], bare: [UInt32]? = nil, marks = 0, start: Int, base: Int, end: Int }
    private mutating func letter(_ i: Int) -> Letter {
        let (c, next) = scalar(i)
        if byWeight { return Letter(whole: weights(c), start: i, base: next, end: next) }
        var end = next, marks = 0
        while end < to, text[end] >= 0xCC { let (m, n) = scalar(end); guard Self.goesOn(m) else { break }; marks += 1; end = n }
        // Marks are left out of Latin, Greek and Cyrillic in any form, and elsewhere where they stand for themselves.
        let isOlder = c.value < 0x510 || c.value >= 0x1D00 && c.value < 0x2100
        if drops, isOlder { return Letter(whole: single(c, o), start: i, base: next, end: end) }
        let rest = o.subtracting(.diacriticInsensitive), bare = single(c, rest)
        guard marks > 0 else { return Letter(whole: bare, start: i, base: next, end: end) }
        return Letter(whole: FoldedSearch.seen(String(decoding: UnsafeBufferPointer(rebasing: text[i..<end]), as: UTF8.self), rest, tongue), bare: drops ? bare : nil, marks: marks, start: i, base: next, end: end)
    }
    private mutating func single(_ c: Unicode.Scalar, _ o: String.CompareOptions) -> [UInt32] {
        if c.value < 0x80 { return [c.value >= 65 && c.value <= 90 && o.contains(.caseInsensitive) ? c.value == 73 && tongue != nil ? 0x131 : c.value + 32 : c.value] }
        if let one = known[c.value] { return one }
        let all = FoldedSearch.seen(String(c), o, tongue)
        known[c.value] = all
        return all
    }
    /// What collation sees of a character: a digit's worth, whatever it is written in; and without regard to case, neither marks nor another form of the same.
    private mutating func weights(_ c: Unicode.Scalar) -> [UInt32] {
        if let one = known[c.value] { return one }
        var all: [UInt32] = []
        let anyCase = o.contains(.caseInsensitive)
        if c.value >= 0x80, let n = c.properties.numericValue, n >= 0, n < 10, n == n.rounded(), c.properties.generalCategory != .otherLetter, !(0xA6E6...0xA6EF).contains(c.value), _native_normalize(String(c), 2) == String(c), anyCase || !((0x24F5...0x24FF).contains(c.value) || (0x2776...0x2793).contains(c.value)) { all = [48 + UInt32(n)] } else {
            let s = _native_normalize(anyCase ? folded(String(c), .caseInsensitive, tongue) : String(c), anyCase ? 2 : 0)
            for x in s.unicodeScalars where !(anyCase && Self.isLight(x)) { all.append(x.value) }
        }
        known[c.value] = all
        return all
    }
    /// What collation gives no weight of its own: accents, a dot under or over a letter, but no vowel and no virama.
    private static func isLight(_ c: Unicode.Scalar) -> Bool {
        guard c.value >= 0x300 else { return false }
        if isNorthern(c.value) { return [0x93C, 0x9BC, 0x9FE, 0xABC].contains(c.value) || (0x900...0x903).contains(c.value) || (0x951...0x954).contains(c.value) || (0x981...0x983).contains(c.value) || (0xA81...0xA83).contains(c.value) || c.value >= 0xAFA && c.value < 0xB00 }
        if c.value == 0x200D { return true }
        let k = c.properties.canonicalCombiningClass.rawValue
        return goesOn(c) && k != 9 && (k != 0 || !c.properties.isAlphabetic)
    }

    // MARK: Finding

    /// Where a match that starts here ends.
    private mutating func match(_ start: Int) -> Int? {
        if byWeight, text[start] >= 0xCC {
            let (c, _) = scalar(start)
            if Self.isNorthern(c.value), Self.goesOn(c) || c.properties.generalCategory == .spacingMark { return nil }
            if start > 0, text[start - 1] >= 0x80, Self.isNorthern(c.value), Self.isVirama(scalar(before(start)).0.value) { return nil }
        }
        var i = start, k = 0
        var last: Letter?, wasBare = false
        func goes(_ x: [UInt32]) -> Bool { guard k + x.count <= wanted.count else { return false }; for n in x.indices where wanted[k + n] != x[n] { return false }; return true }
        while k < wanted.count {
            guard i < to else { return nil }
            let one = letter(i)
            if one.whole.isEmpty && one.bare == nil && k == 0 { return nil }
            if let bare = one.bare, goes(bare) { k += bare.count; wasBare = true } else if goes(one.whole) { k += one.whole.count; wasBare = false } else { return nil }
            (last, i) = (one, one.end)
        }
        guard let last else { return nil }
        if byWeight {
            while i < to, text[i] >= 0xCC {
                let (c, next) = scalar(i)
                guard Self.isLight(c) else { break }
                if !o.contains(.caseInsensitive) { return nil }
                i = next
            }
            return i
        }
        // Without its marks a letter ends before them, but for as many as were looked for; behind a letter of Europe they are counted.
        if wasBare, start != last.start || start == from || scalar(before(start)).0.value >= 0x510 { i = last.base; for _ in 0..<Swift.min(lastMarks, last.marks) { i = scalar(i).1 } } else if drops {
            // The rarest marks and the colour of a skin are left out without being counted.
            i = last.base
            while i < last.end, text[i] < 0xF0 { i = scalar(i).1 }
        } else if i < to {
            // What a virama joins to the next letter, or a joiner to the next face, isn't whole without that.
            let v = scalar(before(i)).0.value
            if v == 0x200D || Self.isVirama(v), case let n = scalar(i).0, n.value >= 0x2000 || n.properties.isAlphabetic { return nil }
        }
        return i
    }
    mutating func find() -> Range<Int>? {
        // Marks that weigh nothing are at the beginning of everything.
        if wanted.isEmpty { return o.contains(.backwards) ? to..<to : from..<from }
        if !o.contains(.backwards) {
            var i = from
            while i < to { if let e = match(i) { return i..<e }; if o.contains(.anchored) { return nil }; i = Swift.min(scalar(i).1, to) }
            return nil
        }
        var i = to
        while i > from { i = before(i); if let e = match(i) { if !o.contains(.anchored) || e == to { return i..<e } else { return nil } } }
        return nil
    }
}
