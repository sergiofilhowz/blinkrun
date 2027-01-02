import CoreGraphics

// Which way letters go. Hebrew and Arabic are written from the right, and words of both kinds may be in one line: each letter has a
// level, even for what goes to the right and odd for what goes to the left. The rules are Unicode's (UAX #9), and the painter has them.

public struct Ways: Sendable {
    /// For each UTF-16 unit of the text.
    public private(set) var levels: [UInt8] = []
    /// Where each paragraph ends, and its own level.
    public private(set) var paragraphs: [(end: Int, level: UInt8)] = []
    /// Signs that are written as others because they go to the left, such as brackets.
    public private(set) var turned: [Int: UInt16] = [:]

    /// Nothing for a text that only goes to the right, as most do. `way` is 1 or 2 where the app says that it starts at the left or the right.
    /// `ways` says it for the paragraph that starts at a unit.
    public init?(_ units: [UInt16], way: UInt32 = 0, ways: ((Int) -> UInt32)? = nil, turned some: Bool = false) {
        guard way == 2 || some || units.contains(where: Self.turns) else { return nil }
        var from = 0
        while from < units.count {
            let end = units[from...].firstIndex { $0 == 10 || $0 == 13 || $0 == 0x2029 } ?? units.count
            // What ends a paragraph has the paragraph's own level.
            let all = DisplayList.levels(Array(units[from..<end]) + [0x2029], ways?(from) ?? way)
            for (i, one) in all.dropLast().enumerated() { levels.append(UInt8(one & 0xFF)); if one > 0xFF { turned[from + i] = UInt16(truncatingIfNeeded: one >> 8) } }
            let own = UInt8((all.last ?? 0) & 0xFF)
            if end < units.count { levels.append(own) }
            from = min(units.count, end + 1)
            paragraphs.append((from, own))
        }
    }
    /// Whether a unit is of a script that goes to the left, or says that what follows does.
    private static func turns(_ c: UInt16) -> Bool {
        guard c >= 0x590 else { return false }
        return c < 0x900 || c == 0x200F || c == 0x202B || c == 0x202E || c == 0x2067 || (0xFB1D..<0xFE00).contains(c) || (0xFE70..<0xFEFF).contains(c) || c == 0xD802 || c == 0xD803 || c == 0xD83A || c == 0xD83B
    }
    public func level(ofParagraphAt i: Int) -> UInt8 { (paragraphs.first { $0.end > i } ?? paragraphs.last)?.level ?? 0 }
    public func isLeftward(_ i: Int) -> Bool { i < levels.count && levels[i] & 1 == 1 }
    /// The stretches of one level in a part of a line, as they come from the left.
    public func seen(_ r: Range<Int>) -> [Range<Int>] {
        var all: [(range: Range<Int>, level: UInt8)] = []
        for i in r { if let last = all.last, last.level == levels[i] { all[all.count - 1].range = last.range.lowerBound..<i + 1 } else { all.append((i..<i + 1, levels[i])) } }
        return Self.order(all.map(\.level)).map { all[$0].range }
    }
    /// Parts of a line that have these levels, as they come from the left.
    static func order(_ levels: [UInt8]) -> [Int] {
        var all = levels.enumerated().map { (at: $0.offset, level: $0.element) }
        guard var level = levels.max(), let least = levels.filter({ $0 & 1 == 1 }).min() else { return Array(levels.indices) }
        while level >= least {
            var i = 0
            while i < all.count {
                guard all[i].level >= level else { i += 1; continue }
                var end = i
                while end < all.count, all[end].level >= level { end += 1 }
                all[i..<end].reverse()
                i = end
            }
            level -= 1
        }
        return all.map(\.at)
    }
    /// Which way a token goes that stands for letters of a line that are gone. It goes as the nearest of these would, or in the middle as any that stays beside them and goes to the left.
    func token(for gone: Range<Int>, of line: Range<Int>) -> UInt8 {
        if gone.isEmpty { return level(ofParagraphAt: line.lowerBound) }
        if gone.lowerBound == line.lowerBound { return levels[gone.upperBound - 1] }
        return gone.upperBound == line.upperBound ? levels[gone.lowerBound] : max(levels[gone.lowerBound - 1], levels[gone.upperBound])
    }
    /// The same for the dots of a view: as the first of these did, or in the middle as the last one where that was deeper in words
    /// of the other kind. Blanks don't count, and numbers among words that go to the left do as those.
    public func dots(for gone: Range<Int>, of line: Range<Int>, in units: [UInt16]) -> UInt8 {
        let own = level(ofParagraphAt: line.lowerBound)
        func depth(_ i: Int) -> UInt8 { own == 0 && levels[i] == 2 && (0x30...0x39).contains(units[i]) ? 1 : levels[i] }
        guard let first = gone.first(where: { units[$0] != 0x20 }), let last = gone.last(where: { units[$0] != 0x20 }) else { return gone.isEmpty ? own : levels[gone.lowerBound] }
        return gone.lowerBound > line.lowerBound && gone.upperBound < line.upperBound ? max(levels[gone.lowerBound], depth(last)) : depth(first)
    }
    /// Whether the letter before a place and the one after it are written as one.
    @_spi(Modules) public static func joins(_ units: [UInt16], _ i: Int) -> Bool { i > 0 && i < units.count && Arabic.isOne(units[i - 1]) && Arabic.isOne(units[i]) && (1...2).contains(Arabic.form(units, i - 1)) }
    /// A line of this text with dots for some of its letters: the others go as they did. `before` and `after` are how many joiners are beside the dots.
    public func cut(_ line: Range<Int>, gone: Range<Int>, dots: UInt8, before: Int = 0, after: Int = 0) -> Ways {
        var out = self
        out.levels = Array(levels[line.lowerBound..<gone.lowerBound]) + Array(repeating: levels[max(0, gone.lowerBound - 1)], count: before) + [dots]
        out.levels += Array(repeating: levels[min(levels.count - 1, gone.upperBound)], count: after) + Array(levels[gone.upperBound..<line.upperBound])
        out.paragraphs = [(out.levels.count, level(ofParagraphAt: line.lowerBound))]
        out.turned = [:]
        for (i, c) in turned where line.contains(i) && !gone.contains(i) { out.turned[i < gone.lowerBound ? i - line.lowerBound : i - line.lowerBound - gone.count + before + 1 + after] = c }
        return out
    }
}

// Arabic letters of a word are joined, and each has another form for it: alone, as the first, in the middle and as the last.

enum Arabic {
    enum Join { case none, before, both, through }
    static func isOne(_ c: UInt16) -> Bool { (0x600..<0x700).contains(c) || c == 0x200D }
    /// Whether a letter joins the one before it, or that and the next one too; a vowel over a letter lets both meet.
    static func join(_ c: UInt16) -> Join {
        switch c {
        case 0x640, 0x200D: return .both
        case 0x610...0x61A, 0x64B...0x65F, 0x670, 0x6D6...0x6DC, 0x6DF...0x6E4, 0x6E7, 0x6E8, 0x6EA...0x6ED: return .through
        case 0x622...0x625, 0x627, 0x629, 0x62F...0x632, 0x648, 0x671...0x673, 0x675...0x677, 0x688...0x699, 0x6C0, 0x6C3...0x6CB, 0x6CD, 0x6CF, 0x6D2, 0x6D3, 0x6D5, 0x6EE, 0x6EF: return .before
        case 0x620, 0x626, 0x628, 0x62A...0x62E, 0x633...0x63F, 0x641...0x647, 0x649, 0x64A, 0x66E, 0x66F, 0x678...0x687, 0x69A...0x6BF, 0x6C1, 0x6C2, 0x6CC, 0x6CE, 0x6D0, 0x6D1, 0x6FA...0x6FC, 0x6FF: return .both
        default: return .none
        }
    }
    /// The form that a letter has among the others: 0 alone, 1 first, 2 in the middle, 3 last.
    static func form(_ units: [UInt16], _ i: Int) -> Int {
        let own = join(units[i])
        var b = i - 1, a = i + 1
        while b >= 0, join(units[b]) == .through { b -= 1 }
        while a < units.count, join(units[a]) == .through { a += 1 }
        // A joiner that has no letter before it to join doesn't either.
        while b > 0, units[b] == 0x200D, join(units[b - 1]) == .through || units[b - 1] == 0x200D { b -= 1 }
        if b >= 0, units[b] == 0x200D, b == 0 || !isOne(units[b - 1]) { b = -1 }
        let before = b >= 0 && join(units[b]) == .both && (own == .both || own == .before), after = own == .both && a < units.count && [.both, .before].contains(join(units[a]))
        return before ? after ? 2 : 3 : after ? 1 : 0
    }
    static func isAlef(_ c: UInt16) -> Bool { c == 0x622 || c == 0x623 || c == 0x625 || c == 0x627 }
}
extension CTFont {
    /// How far the pen goes on after each Arabic letter in a stretch of a text, as part of its word.
    public func arabic(_ units: [UInt16], _ r: Range<Int>) -> [Int: CGFloat] {
        guard file == nil, !isMono, r.contains(where: { Arabic.isOne(units[$0]) }) else { return [:] }
        var out: [Int: CGFloat] = [:], i = r.lowerBound, last: UInt16 = 0, lastForm = 0, alef: UInt16 = 0
        // Heavy letters were asked as the heaviest, which are so much heavier than bold ones.
        let bold = bolder, large = arabic.large, heavy = arabicBolder / 2.7013, light = arabic.light == 0 ? 1 - arabic.between : 0, over = max(0, min(80, size) - 28)
        while i < r.upperBound {
            let c = units[i]
            defer { i += 1 }
            guard (0x60C..<0x6D6).contains(c), !(0x660..<0x66E).contains(c), Arabic.join(c) != .through else { if !Arabic.isOne(c) { last = 0 }; continue }
            defer { last = c }
            let form = Arabic.form(units, i), many = 0x6D6 - 0x60C
            if c == 0x644, i + 1 < r.upperBound, Arabic.isAlef(units[i + 1]) { out[i] = formed(4 * many + (form >= 2 ? 1 : 0)); out[i + 1] = 0; i += 1; lastForm = form; alef = units[i]; continue }
            defer { alef = 0 }
            var w = formed(form * many + Int(c - 0x60C))
            // Most letters at the end of a word come nearer to some: في.
            // What stands after a lam and its alef, which are one, goes by that.
            if alef != 0 { w += form == 0 ? Syllables.more((lastForm >= 2 ? [0x640, 0x644, alef] : [0x644, alef])[...], before: c, bold: bold) * size / 2048 : 0; last = 0 }
            if form == 0 || form == 3, last != 0 { w += Beside.width(UInt32(last), UInt32(c), bold: bold) * size / 2048 }
            if last != 0 { w += Scripts.inWord(last, c, joinsBefore: lastForm >= 2, joinsAfter: form == 1 || form == 2, large: large, bold: heavy) * size / 2048 }
            // Large ones are nearer to each other where they join.
            if form == 1 || form == 2 { w -= 0.318 * over * size / 2048 }
            lastForm = form
            // God's name is one letter.
            if c == 0x647, form == 3, i >= r.lowerBound + 2, units[i - 1] == 0x644, units[i - 2] == 0x644, Arabic.form(units, i - 2) == 1 { w -= (314 + 77.7 * arabicBolder - 125 * light - 51 * large - over) * size / 2048 }
            out[i] = w
        }
        return out
    }
    /// Where the words of Arabic in a stretch end that are joined, each with its vowels: they are written as one.
    func word(_ units: ArraySlice<UInt16>, _ i: Int) -> Int {
        guard !isMono, (0x60C..<0x700).contains(units[i]), Arabic.join(units[i]) != .none || i + 1 < units.endIndex && Arabic.join(units[i + 1]) == .through else { return i }
        var end = i
        while end < units.endIndex, Arabic.join(units[end]) != .none { end += 1 }
        return max(end, i + 1)
    }
}
