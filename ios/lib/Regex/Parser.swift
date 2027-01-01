// Regular expressions, as ICU writes them, and the ways in which Swift's own differ. Foundation's NSRegularExpression and Swift's `Regex` both stand on this and on Engine.swift.

public struct RegexFault: Error { public let text: String, at: Int; public init(text: String, at: Int) { (self.text, self.at) = (text, at) } }

public struct RegexOptions: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let ignoreCase = Self(rawValue: 1), comments = Self(rawValue: 2), literal = Self(rawValue: 4), dotAll = Self(rawValue: 8), lines = Self(rawValue: 16), unixLines = Self(rawValue: 32), wideWords = Self(rawValue: 64)
    /// Swift's: a whole Character is matched at a time, `$` is only the very end, and `\u{41}` is a letter.
    public static let characters = Self(rawValue: 128), swift = Self(rawValue: 256)
    /// `(?n)`, `(?U)`, `(?W)`, `(?D)` and `(?S)`, which only Swift has.
    static let named = Self(rawValue: 512), lazy = Self(rawValue: 1024), asciiWord = Self(rawValue: 2048), asciiDigit = Self(rawValue: 4096), asciiSpace = Self(rawValue: 8192)
    /// What a count is that doesn't say: as few as will do, or all without giving back.
    static let reluctant = Self(rawValue: 16384), possessive = Self(rawValue: 32768)
}

/// Which characters go: the first 128 by a map, the others by how the set was written.
public struct RegexSet {
    indirect enum Rule {
        case ranges([UInt32]), category(UInt32), property(Property), script([UInt32])
        case any([Rule]), both(Rule, Rule), without(Rule, Rule), not(Rule), folded(Rule)
    }
    public enum Property { case alphabetic, white, upper, lower, word, emoji, emojiPresentation, emojiModifier, emojiBase, ideographic, math, hex, idStart, idContinue, ignorable, assigned, ascii, vertical, horizontal, punctuationOrSymbol, graph, print }
    var low: UInt64 = 0, high: UInt64 = 0
    let rule: Rule

    init(_ r: Rule) {
        rule = r
        for c: UInt32 in 0..<128 where RegexSet.has(c, r) { if c < 64 { low |= 1 << UInt64(c) } else { high |= 1 << UInt64(c - 64) } }
    }
    func contains(_ c: UInt32) -> Bool { c < 64 ? low >> UInt64(c) & 1 == 1 : c < 128 ? high >> UInt64(c - 64) & 1 == 1 : RegexSet.has(c, rule) }

    /// `many` when `c` only starts a character of several: what is written one by one doesn't have it, a kind does.
    static func has(_ c: UInt32, _ r: Rule, many: Bool = false) -> Bool {
        switch r {
        case .ranges where many: return false
        case let .ranges(all), let .script(all): var i = 0; while i < all.count { if c >= all[i], c <= all[i + 1] { return true }; i += 2 }; return false
        case let .category(mask): return mask >> category(c) & 1 == 1
        case let .property(p): return has(c, p)
        case let .any(all): for r in all where has(c, r, many: many) { return true }; return false
        case let .both(a, b): return has(c, a, many: many) && has(c, b, many: many)
        case let .without(a, b): return has(c, a, many: many) && !has(c, b, many: many)
        case let .not(a): return !has(c, a, many: many)
        case let .folded(a): return has(c, a, many: many) || !many && { let l = lower(c), u = upper(c); return l != c && has(l, a) || u != c && has(u, a) || u != c && { let k = lower(u); return k != c && has(k, a) }() }()
        }
    }
    /// Whatever the case: `[^a]` has neither `a` nor `A` then, so each part is made wider before it is turned round or taken away.
    static func folded(_ r: Rule) -> Rule {
        switch r {
        case let .any(all): return .any(all.map(folded))
        case let .both(a, b): return .both(folded(a), folded(b))
        case let .without(a, b): return .without(folded(a), folded(b))
        case let .not(a): return .not(folded(a))
        default: return .folded(r)
        }
    }
    /// The one scalar that is the same as a letter and its accent, when there is one.
    static func composed(_ s: String) -> UInt32? {
        let all = s.unicodeScalars, first = all.first!.value
        if all.count == 1 { return first }
        guard first < 128, has(first, .alphabetic) else { return nil }
        for c in 0xc0...0x24f as ClosedRange<UInt32> where String(Unicode.Scalar(c)!) == s { return c }
        for c in 0x1e00...0x1eff as ClosedRange<UInt32> where String(Unicode.Scalar(c)!) == s { return c }
        return nil
    }
    static let categories = ["Lu", "Ll", "Lt", "Lm", "Lo", "Mn", "Mc", "Me", "Nd", "Nl", "No", "Pc", "Pd", "Ps", "Pe", "Pi", "Pf", "Po", "Sm", "Sc", "Sk", "So", "Zs", "Zl", "Zp", "Cc", "Cf", "Cs", "Co", "Cn"]
    static func category(_ c: UInt32) -> UInt32 {
        guard let s = Unicode.Scalar(c) else { return 27 }
        switch s.properties.generalCategory {
        case .uppercaseLetter: return 0
        case .lowercaseLetter: return 1
        case .titlecaseLetter: return 2
        case .modifierLetter: return 3
        case .otherLetter: return 4
        case .nonspacingMark: return 5
        case .spacingMark: return 6
        case .enclosingMark: return 7
        case .decimalNumber: return 8
        case .letterNumber: return 9
        case .otherNumber: return 10
        case .connectorPunctuation: return 11
        case .dashPunctuation: return 12
        case .openPunctuation: return 13
        case .closePunctuation: return 14
        case .initialPunctuation: return 15
        case .finalPunctuation: return 16
        case .otherPunctuation: return 17
        case .mathSymbol: return 18
        case .currencySymbol: return 19
        case .modifierSymbol: return 20
        case .otherSymbol: return 21
        case .spaceSeparator: return 22
        case .lineSeparator: return 23
        case .paragraphSeparator: return 24
        case .control: return 25
        case .format: return 26
        case .surrogate: return 27
        case .privateUse: return 28
        default: return 29
        }
    }
    public static func has(_ c: UInt32, _ p: Property) -> Bool {
        if c < 128 {
            let letter = c | 32 >= 97 && c | 32 <= 122, digit = c >= 48 && c <= 57
            switch p {
            case .word: return letter || digit || c == 95
            case .alphabetic: return letter
            case .white: return c == 32 || c >= 9 && c <= 13
            case .upper: return c >= 65 && c <= 90
            case .lower: return c >= 97 && c <= 122
            case .hex: return digit || c | 32 >= 97 && c | 32 <= 102
            case .ascii: return true
            case .horizontal: return c == 9 || c == 32
            case .vertical: return c >= 10 && c <= 13
            case .graph: return c > 32 && c < 127
            case .print: return c >= 32 && c < 127
            case .punctuationOrSymbol: return c > 32 && c < 127 && !letter && !digit
            default: break
            }
        }
        guard let s = Unicode.Scalar(c) else { return false }
        let q = s.properties
        switch p {
        case .alphabetic: return q.isAlphabetic
        case .white: return q.isWhitespace
        case .upper: return q.isUppercase
        case .lower: return q.isLowercase
        case .word: return q.isAlphabetic || (0b1000_1110_0000 >> category(c)) & 1 == 1 && category(c) != 9 && category(c) != 10 || category(c) == 8 || c == 0x200c || c == 0x200d
        case .emoji: return q.isEmoji
        case .emojiPresentation: return q.isEmojiPresentation
        case .emojiModifier: return q.isEmojiModifier
        case .emojiBase: return q.isEmojiModifierBase
        case .ideographic: return q.isIdeographic
        case .math: return q.isMath
        case .hex: return q.isHexDigit
        case .idStart: return q.isIDStart
        case .idContinue: return q.isIDContinue
        case .ignorable: return q.isDefaultIgnorableCodePoint
        case .assigned: return category(c) != 29
        case .ascii: return false
        case .horizontal: return category(c) == 22
        case .vertical: return c == 0x85 || c == 0x2028 || c == 0x2029
        case .graph: return !q.isWhitespace && ![25, 27, 29].contains(category(c))
        case .print: return !q.isWhitespace && ![25, 27, 29].contains(category(c)) || category(c) == 22
        case .punctuationOrSymbol: return (0x3ff800 >> category(c)) & 1 == 1
        }
    }
    static func lower(_ c: UInt32) -> UInt32 {
        if c < 128 { return c >= 65 && c <= 90 ? c + 32 : c }
        guard let m = Unicode.Scalar(c)?.properties.lowercaseMapping.unicodeScalars, m.count == 1 else { return c }
        return m.first!.value
    }
    static func upper(_ c: UInt32) -> UInt32 {
        if c < 128 { return c >= 97 && c <= 122 ? c - 32 : c }
        guard let m = Unicode.Scalar(c)?.properties.uppercaseMapping.unicodeScalars, m.count == 1 else { return c }
        return m.first!.value
    }
    /// One form for letters that differ only in their case.
    static func fold(_ c: UInt32) -> UInt32 { c < 128 ? lower(c) : lower(upper(c)) }

    static let scripts: [String: [UInt32]] = [
        "latin": [0x41, 0x5a, 0x61, 0x7a, 0xaa, 0xaa, 0xba, 0xba, 0xc0, 0xd6, 0xd8, 0xf6, 0xf8, 0x2b8, 0x2e0, 0x2e4, 0x1d00, 0x1d25, 0x1d2c, 0x1d5c, 0x1d62, 0x1d65, 0x1d6b, 0x1d77, 0x1d79, 0x1dbe, 0x1e00, 0x1eff, 0x2071, 0x2071, 0x207f, 0x207f, 0x2090, 0x209c, 0x212a, 0x212b, 0x2132, 0x2132, 0x214e, 0x214e, 0x2160, 0x2188, 0x2c60, 0x2c7f, 0xa722, 0xa787, 0xa78b, 0xa7ff, 0xab30, 0xab5a, 0xab5c, 0xab64, 0xfb00, 0xfb06, 0xff21, 0xff3a, 0xff41, 0xff5a],
        "greek": [0x370, 0x373, 0x375, 0x377, 0x37a, 0x37d, 0x37f, 0x37f, 0x384, 0x384, 0x386, 0x386, 0x388, 0x3e1, 0x3f0, 0x3ff, 0x1d26, 0x1d2a, 0x1f00, 0x1ffe, 0x2126, 0x2126],
        "cyrillic": [0x400, 0x484, 0x487, 0x52f, 0x1c80, 0x1c8a, 0x1d2b, 0x1d2b, 0x1d78, 0x1d78, 0x2de0, 0x2dff, 0xa640, 0xa69f],
        "han": [0x2e80, 0x2e99, 0x2e9b, 0x2ef3, 0x2f00, 0x2fd5, 0x3005, 0x3005, 0x3007, 0x3007, 0x3021, 0x3029, 0x3038, 0x303b, 0x3400, 0x4dbf, 0x4e00, 0x9fff, 0xf900, 0xfa6d, 0xfa70, 0xfad9, 0x20000, 0x2a6df, 0x2a700, 0x2ee5d, 0x2f800, 0x2fa1d, 0x30000, 0x323af],
        "hiragana": [0x3041, 0x3096, 0x309d, 0x309f, 0x1b001, 0x1b11f, 0x1f200, 0x1f200],
        "katakana": [0x30a1, 0x30fa, 0x30fd, 0x30ff, 0x31f0, 0x31ff, 0x32d0, 0x32fe, 0x3300, 0x3357, 0xff66, 0xff6f, 0xff71, 0xff9d],
        "hangul": [0x1100, 0x11ff, 0x302e, 0x302f, 0x3131, 0x318e, 0x3200, 0x321e, 0x3260, 0x327e, 0xa960, 0xa97c, 0xac00, 0xd7a3, 0xd7b0, 0xd7fb, 0xffa0, 0xffdc],
        "arabic": [0x600, 0x604, 0x606, 0x60b, 0x60d, 0x61a, 0x61c, 0x61e, 0x620, 0x63f, 0x641, 0x64a, 0x656, 0x66f, 0x671, 0x6dc, 0x6de, 0x6ff, 0x750, 0x77f, 0x870, 0x8ff, 0xfb50, 0xfdff, 0xfe70, 0xfefc],
        "hebrew": [0x591, 0x5f4, 0xfb1d, 0xfb4f], "thai": [0xe01, 0xe3a, 0xe40, 0xe5b], "devanagari": [0x900, 0x950, 0x955, 0x963, 0x966, 0x97f, 0xa8e0, 0xa8ff], "armenian": [0x531, 0x58f, 0xfb13, 0xfb17], "georgian": [0x10a0, 0x10ff, 0x1c90, 0x1cbf, 0x2d00, 0x2d2d],
    ]
    /// `L`, `Letter`, `Alphabetic`, `Script=Greek`, `IsGreek`, `:alpha:`…
    static func named(_ said: String) -> Rule? {
        var n = String(String.UnicodeScalarView(said.lowercased().unicodeScalars.filter { $0 != "_" && $0 != " " && $0 != "-" }))
        if let eq = n.firstIndex(of: "=") {
            let k = n[..<eq], v = String(n[n.index(after: eq)...])
            if ["gc", "generalcategory", "script", "sc", "scx", "scriptextensions"].contains(k) { n = v } else if ["yes", "true", "t", "y"].contains(v) { n = String(k) } else if ["no", "false", "f", "n"].contains(v) { return named(String(k)).map { .not($0) } } else { return nil }
        }
        let long = ["letter": "l", "uppercaseletter": "lu", "lowercaseletter": "ll", "titlecaseletter": "lt", "modifierletter": "lm", "otherletter": "lo", "mark": "m", "nonspacingmark": "mn", "spacingmark": "mc", "enclosingmark": "me", "number": "n", "decimalnumber": "nd", "letternumber": "nl", "othernumber": "no", "punctuation": "p", "connectorpunctuation": "pc", "dashpunctuation": "pd", "openpunctuation": "ps", "closepunctuation": "pe", "initialpunctuation": "pi", "finalpunctuation": "pf", "otherpunctuation": "po", "symbol": "s", "mathsymbol": "sm", "currencysymbol": "sc", "modifiersymbol": "sk", "othersymbol": "so", "separator": "z", "spaceseparator": "zs", "lineseparator": "zl", "paragraphseparator": "zp", "other": "c", "control": "cc", "format": "cf", "surrogate": "cs", "privateuse": "co", "unassigned": "cn"]
        let short = long[n] ?? n
        var mask: UInt32 = 0
        for (i, c) in categories.enumerated() where c.lowercased() == short || short.utf8.count == 1 && c.lowercased().hasPrefix(short) { mask |= 1 << UInt32(i) }
        if short == "lc" { mask = 0b111 }
        if mask != 0 { return .category(mask) }
        switch n {
        case "alphabetic", "alpha": return .property(.alphabetic)
        case "whitespace", "space", "wspace": return .property(.white)
        case "uppercase", "upper": return .property(.upper)
        case "lowercase", "lower": return .property(.lower)
        case "digit": return .category(1 << 8)
        case "alnum": return .any([.property(.alphabetic), .category(1 << 8)])
        case "punct": return .property(.punctuationOrSymbol)
        case "xdigit", "hexdigit", "asciihexdigit", "ahex": return .property(.hex)
        case "word": return .property(.word)
        case "blank": return .property(.horizontal)
        case "cntrl": return .category(1 << 25)
        case "graph": return .property(.graph)
        case "print": return .property(.print)
        case "ascii": return .property(.ascii)
        case "any": return .not(.any([]))
        case "assigned": return .property(.assigned)
        case "emoji": return .property(.emoji)
        case "emojipresentation", "epres": return .property(.emojiPresentation)
        case "emojimodifier", "emod": return .property(.emojiModifier)
        case "emojimodifierbase", "ebase": return .property(.emojiBase)
        case "extendedpictographic", "extpict": return .property(.emoji)
        case "ideographic", "ideo": return .property(.ideographic)
        case "math": return .property(.math)
        case "idstart", "ids": return .property(.idStart)
        case "idcontinue", "idc": return .property(.idContinue)
        case "defaultignorablecodepoint", "di": return .property(.ignorable)
        default:
            if let s = scripts[n] ?? (n.hasPrefix("is") ? scripts[String(n.dropFirst(2))] : nil) { return .script(s) }
            return n.hasPrefix("is") ? named(String(n.dropFirst(2))) : nil
        }
    }
}

indirect enum RegexNode {
    case empty, never
    case char(UInt32, folded: Bool), set(RegexSet), any(lines: Bool)
    case sequence([RegexNode]), choice([RegexNode])
    case times(RegexNode, Int, Int, Greed)
    case group(RegexNode, Int), atomic(RegexNode), look(RegexNode, ahead: Bool, not: Bool)
    case same(Int, folded: Bool), at(Place), line, cluster
    /// What a component of somebody's own takes; and what is made of what group `k` has, or of what component `from` gave.
    case own(Int), made(Int, k: Int, from: Int)
    enum Greed { case greedy, lazy, possessive }
    enum Place: Int { case start, end, last, lineStart, lineEnd, word, notWord, from, wideWord, notWideWord, last10, edge, notEdge }
}

struct RegexParser {
    private let b: [UInt32]
    private var i = 0, o: RegexOptions
    private(set) var groups = 0, names: [(String, Int)] = []
    /// `\k<name>` may come before its group.
    private var later: [(String, Int)] = []

    /// How many groups there are before its own, where it is a part of more.
    private let before: Int

    init(_ s: String, _ o: RegexOptions, before: Int = 0) { (b, self.o, self.before, groups) = (s.unicodeScalars.map { $0.value }, o, before, before) }

    mutating func parse() throws -> RegexNode {
        if o.contains(.literal) { return .sequence(b.map { .char(o.contains(.ignoreCase) ? RegexSet.fold($0) : $0, folded: o.contains(.ignoreCase)) }) }
        let n = try choice()
        if i < b.count { throw fault("a parenthesis that closes nothing") }
        return n
    }
    private func fault(_ s: String) -> RegexFault { RegexFault(text: s, at: i) }
    private func peek(_ k: Int = 0) -> UInt32 { i + k < b.count ? b[i + k] : 0 }
    private func has(_ s: StaticString) -> Bool {
        var k = 0
        while k < s.utf8CodeUnitCount { if i + k >= b.count || b[i + k] != UInt32(s.utf8Start[k]) { return false }; k += 1 }
        return true
    }
    private mutating func eat(_ s: StaticString) -> Bool { if has(s) { i += s.utf8CodeUnitCount; return true }; return false }

    private mutating func choice() throws -> RegexNode {
        let was = o
        defer { o = was }
        var all: [RegexNode] = [], now: [RegexNode] = []
        while i < b.count {
            let c = b[i]
            if c == 124 { i += 1; all.append(RegexParser.one(now)); now = []; continue }
            if c == 41 { break }
            guard let n = try piece() else { continue }
            // An accent goes with the letter before it, however the two are written.
            if o.contains(.characters), case let .char(d, _) = n, d >= 0x300, case let .char(c, folded)? = now.last, let x = Unicode.Scalar(c), let y = Unicode.Scalar(d), let one = RegexSet.composed(String(x) + String(y)) { now[now.count - 1] = folded ? char(one) : .char(one, folded: false); continue }
            now.append(n)
        }
        all.append(RegexParser.one(now))
        return all.count == 1 ? all[0] : .choice(all)
    }
    private static func one(_ all: [RegexNode]) -> RegexNode { all.isEmpty ? .empty : all.count == 1 ? all[0] : .sequence(all) }
    private mutating func blank() {
        guard o.contains(.comments) else { return }
        while i < b.count { if b[i] == 35 { while i < b.count, b[i] != 10 { i += 1 } } else if b[i] == 32 || b[i] >= 9 && b[i] <= 13 { i += 1 } else { break } }
    }

    private mutating func piece() throws -> RegexNode? {
        blank()
        guard i < b.count, b[i] != 124, b[i] != 41 else { return nil }
        guard var n = try atom() else { return nil }
        while true {
            blank()
            var low = 0, high = -1
            switch peek() {
            case 42 where i < b.count: i += 1
            case 43: low = 1; i += 1
            case 63: high = 1; i += 1
            case 123:
                let was = i
                i += 1
                if o.contains(.swift) {
                    // Blanks may be between them, and what isn't a count is only a brace.
                    while peek() == 32 { i += 1 }
                    let a = try number()
                    var z = a
                    while peek() == 32 { i += 1 }
                    if peek() == 44 { i += 1; while peek() == 32 { i += 1 }; z = try number(); while peek() == 32 { i += 1 } } else if a == nil { i = was; return n }
                    guard peek() == 125, a != nil || z != nil else { i = was; return n }
                    (low, high) = (a ?? 0, z ?? -1)
                } else {
                    blank()
                    guard let a = try number() else { throw fault("a number between braces") }
                    low = a; high = a
                    blank()
                    if peek() == 44 { i += 1; blank(); high = try number() ?? -1; blank() }
                    guard peek() == 125 else { throw fault("a brace that is not closed") }
                }
                i += 1
                if high >= 0, high < low { throw fault("more than there may be") }
            default: return n
            }
            var greed = RegexNode.Greed.greedy
            if peek() == 63, i < b.count { greed = .lazy; i += 1 } else if peek() == 43 { greed = .possessive; i += 1 }
            else if o.contains(.reluctant) { greed = .lazy } else if o.contains(.possessive) { greed = .possessive }
            if o.contains(.lazy), greed != .possessive { greed = greed == .lazy ? .greedy : .lazy }
            switch n {
            case .at(.word), .at(.notWord), .look: throw fault("a count of a place")
            case .at where o.contains(.swift): throw fault("a count of a place")
            case .at: n = low == 0 ? .choice([n, .empty]) : n
            default: n = .times(n, low, high, greed)
            }
            blank()
            if i < b.count, [42, 43, 63].contains(b[i]) || b[i] == 123 && !o.contains(.swift) { throw fault("a count of a count") }
            return n
        }
    }
    private mutating func number() throws -> Int? {
        var v = 0, any = false
        while peek() >= 48, peek() <= 57 { v = v * 10 + Int(peek() - 48); i += 1; any = true; if v > 0x7fffffff { throw fault("a number too big") } }
        return any ? v : nil
    }
    private func char(_ c: UInt32) -> RegexNode {
        guard o.contains(.ignoreCase) else { return .char(c, folded: false) }
        let f = RegexSet.fold(c)
        return .char(f, folded: RegexSet.upper(f) != f || c != f)
    }
    private func set(_ r: RegexSet.Rule) -> RegexNode { .set(RegexSet(o.contains(.ignoreCase) ? RegexSet.folded(r) : r)) }

    private mutating func atom() throws -> RegexNode? {
        let c = b[i]
        switch c {
        case 40: return try group()
        case 91:
            // `[:alpha:]` alone is a set too.
            if peek(1) == 58, !o.contains(.swift), let r = try named() { return set(r) }
            i += 1
            return set(try set())
        case 46: i += 1; return .any(lines: o.contains(.dotAll))
        case 94: i += 1; return .at(o.contains(.lines) ? .lineStart : .start)
        case 36: i += 1; return .at(o.contains(.lines) ? .lineEnd : o.contains(.swift) ? .end : o.contains(.unixLines) ? .last10 : .last)
        case 42, 43, 63: throw fault("a count of nothing")
        case 123, 125: if o.contains(.swift) { i += 1; return char(c) }; throw fault("a count of nothing")
        case 92: i += 1; return try escape()
        default: i += 1; return char(c)
        }
    }
    private mutating func name(_ end: UInt32) throws -> String {
        let from = i
        while i < b.count, b[i] != end { guard o.contains(.swift) ? RegexSet.has(b[i], .word) : b[i] < 128 && b[i] != 95 && RegexSet.has(b[i], .word) && (i > from || b[i] > 57) else { throw fault("a name with \(b[i])") }; i += 1 }
        guard i < b.count, i > from, b[from] < 48 || b[from] > 57 else { throw fault("a name") }
        i += 1
        return String(String.UnicodeScalarView(b[from..<(i - 1)].compactMap(Unicode.Scalar.init)))
    }
    private mutating func group() throws -> RegexNode? {
        i += 1
        var wrap: (RegexNode) -> RegexNode = { $0 }
        if eat("?#") { while i < b.count, b[i] != 41 { i += 1 }; guard i < b.count else { throw fault("a comment that is not closed") }; i += 1; return nil }
        if eat("?P="), o.contains(.swift) {
            let k = try known(41)
            return .same(k, folded: o.contains(.ignoreCase))
        }
        if o.contains(.swift), has("?<=") || has("?<!") { throw fault("a look behind, which Swift doesn't have") }
        if eat("?:") {} else if eat("?>") { wrap = { .atomic($0) } }
        else if eat("?=") { wrap = { .look($0, ahead: true, not: false) } } else if eat("?!") { wrap = { .look($0, ahead: true, not: true) } }
        else if eat("?<=") { wrap = { .look($0, ahead: false, not: false) } } else if eat("?<!") { wrap = { .look($0, ahead: false, not: true) } }
        else if has("?<") || o.contains(.swift) && has("?P<") {
            i += has("?<") ? 2 : 3
            let n = try name(62)
            guard !names.contains(where: { $0.0 == n }) else { throw fault("two groups of one name") }
            groups += 1
            let k = groups
            names.append((n, k)); wrap = { .group($0, k) }
        } else if eat("?") {
            // Options, for the rest of the group or for one of their own.
            var on = true, now = o
            if o.contains(.swift), peek() == 94, i < b.count { i += 1; now.subtract([.ignoreCase, .comments, .dotAll, .lines, .named, .lazy]) }
            while true {
                guard i < b.count else { throw fault("options that are not closed") }
                let c = b[i]
                i += 1
                var one: RegexOptions = []
                switch c {
                case 105: one = .ignoreCase
                case 120: one = .comments
                case 115: one = .dotAll
                case 109: one = .lines
                case 100 where !o.contains(.swift): one = .unixLines
                case 119 where !o.contains(.swift): one = .wideWords
                case 110 where o.contains(.swift): one = .named
                case 85 where o.contains(.swift): one = .lazy
                case 87 where o.contains(.swift): one = .asciiWord
                case 68 where o.contains(.swift): one = .asciiDigit
                case 83 where o.contains(.swift): one = .asciiSpace
                case 80 where o.contains(.swift): one = [.asciiWord, .asciiDigit, .asciiSpace]
                case 45: on = false; continue
                case 41: o = now; return nil
                case 58:
                    let was = o
                    o = now
                    let n = try choice()
                    o = was
                    guard peek() == 41, i < b.count else { throw fault("a parenthesis that is not closed") }
                    i += 1
                    return n
                default: throw fault("an option that there is not")
                }
                if on { now.insert(one) } else { now.remove(one) }
            }
        } else if !o.contains(.named) { groups += 1; let k = groups; wrap = { .group($0, k) } }
        let n = try choice()
        guard i < b.count, b[i] == 41 else { throw fault("a parenthesis that is not closed") }
        i += 1
        let whole = wrap(n)
        if case .look(_, false, _) = whole, !o.contains(.swift), RegexProgram.width(n).1 < 0 { throw fault("a look behind with no end") }
        return whole
    }

    /// A single character that a backslash stands for, or nil when it is something else.
    private mutating func letter(_ c: UInt32) throws -> UInt32? {
        func hex(_ most: Int, _ least: Int) throws -> UInt32 {
            var v: UInt32 = 0, n = 0
            while n < most, i < b.count, let d = RegexParser.hex(b[i]) { v = v << 4 | d; i += 1; n += 1 }
            guard n >= least else { throw fault("digits after a backslash") }
            return v
        }
        switch c {
        case 97: return 7
        case 101: return 27
        case 102: return 12
        case 110: return 10
        case 114: return 13
        case 116: return 9
        case 99 where !o.contains(.swift): guard i < b.count else { return c }; i += 1; return b[i - 1] & 31
        case 48: guard peek() >= 48 && peek() <= 55 || o.contains(.swift) else { throw fault("digits after a backslash") }; var v: UInt32 = 0, n = 0; while n < 3, peek() >= 48, peek() <= 55 { v = v * 8 + peek() - 48; i += 1; n += 1 }; return v
        case 120: if peek() == 123 { i += 1; let v = try hex(8, 1); guard peek() == 125, v <= 0x10ffff else { throw fault("a brace that is not closed") }; i += 1; return v }; return try hex(2, o.contains(.swift) ? 1 : 2)
        case 111 where o.contains(.swift) && peek() == 123:
            i += 1
            var v: UInt32 = 0
            while peek() >= 48, peek() <= 55, v < 0x110000 { v = v * 8 + peek() - 48; i += 1 }
            guard peek() == 125, b[i - 1] != 123, v <= 0x10ffff else { throw fault("digits after a backslash") }
            i += 1
            return v
        case 117: if peek() == 123, o.contains(.swift) { i += 1; let v = try hex(8, 1); guard peek() == 125 else { throw fault("a brace that is not closed") }; i += 1; return v }
            let v = try hex(4, 4)
            // Two halves of a character beyond the first 65,536.
            if v >= 0xd800, v < 0xdc00, has("\\u") { let was = i; i += 2; let w = try hex(4, 4); if w >= 0xdc00, w < 0xe000 { return 0x10000 + (v - 0xd800) << 10 + (w - 0xdc00) }; i = was }
            return v
        case 85: let v = try hex(8, 8); guard v <= 0x10ffff else { throw fault("a character past the last") }; return v
        case 78 where peek() == 123:
            let from = i + 1
            while i < b.count, b[i] != 125 { i += 1 }
            let n = String(String.UnicodeScalarView(b[min(from, i)..<i].compactMap(Unicode.Scalar.init))).uppercased()
            guard i < b.count, let v = _scalarNamed(n)?.value else { throw fault("a character of that name") }
            i += 1
            return v
        // Any other letter is itself for ICU.
        default: return RegexSet.has(c, .word) && c < 128 && (o.contains(.swift) || c == 78) ? nil : c
        }
    }
    private static func hex(_ c: UInt32) -> UInt32? { c >= 48 && c <= 57 ? c - 48 : c | 32 >= 97 && c | 32 <= 102 ? (c | 32) - 87 : nil }

    /// `\d`, `\p{L}` and the like.
    private mutating func many(_ c: UInt32) throws -> RegexSet.Rule? {
        func not(_ no: Bool, _ r: RegexSet.Rule, _ ascii: RegexOptions = []) -> RegexSet.Rule { let r = !ascii.isEmpty && o.contains(ascii) ? .both(r, .property(.ascii)) : r; return no ? .not(r) : r }
        switch c {
        case 100, 68: return not(c == 68, .category(1 << 8), .asciiDigit)
        case 119, 87: return not(c == 87, .property(.word), .asciiWord)
        case 115, 83: return not(c == 83, .property(.white), .asciiSpace)
        case 104, 72: return not(c == 72, .property(.horizontal))
        case 118, 86: return not(c == 86, .property(.vertical))
        case 112, 80:
            guard peek() == 123, i < b.count else { throw fault("a property") }
            i += 1
            let no = c == 80
            let from = i
            while i < b.count, b[i] != 125 { i += 1 }
            guard i < b.count else { throw fault("a brace that is not closed") }
            let n = String(String.UnicodeScalarView(b[from..<i].compactMap(Unicode.Scalar.init)))
            guard let r = kind(n) else { throw fault("a property that there is not, or is not known here: \(n)") }
            i += 1
            return not(no, r)
        default: return nil
        }
    }
    private mutating func known(_ end: UInt32) throws -> Int {
        let n = try name(end)
        guard let k = names.first(where: { $0.0 == n })?.1 else { throw fault("a group that there is not: \(n)") }
        return k
    }
    private mutating func escape() throws -> RegexNode? {
        guard i < b.count else { throw fault("a backslash at the end") }
        let c = b[i]
        i += 1
        if let r = try many(c) { return set(r) }
        switch c {
        case 98: return .at(o.contains(.wideWords) ? .wideWord : .word)
        case 66: return .at(o.contains(.wideWords) ? .notWideWord : .notWord)
        case 65: return .at(.start)
        case 122: return .at(.end)
        case 90: return .at(.last)
        case 71: return .at(.from)
        case 82: return .line
        case 88: return .cluster
        case 81:
            var all: [RegexNode] = []
            while i < b.count, !has("\\E") { all.append(char(b[i])); i += 1 }
            _ = eat("\\E")
            return .sequence(all)
        case 69 where o.contains(.swift): return nil
        case 121 where o.contains(.swift): return .at(.edge)
        case 89 where o.contains(.swift): return .at(.notEdge)
        case 117 where o.contains(.swift) && peek() == 123:
            // Several letters may be in one pair of braces.
            var all: [RegexNode] = []
            i += 1
            while true {
                while peek() == 32 { i += 1 }
                var v: UInt32 = 0, n = 0
                while i < b.count, n < 8, let d = RegexParser.hex(b[i]) { v = v << 4 | d; i += 1; n += 1 }
                guard n > 0, Unicode.Scalar(v) != nil else { throw fault("digits after a backslash") }
                all.append(char(v))
                while peek() == 32 { i += 1 }
                if peek() == 125 { i += 1; return RegexParser.one(all) }
            }
        case 103 where o.contains(.swift):
            let closed = peek() == 123
            if closed { i += 1 }
            guard let k = try number(), k <= total, !closed || peek() == 125 else { throw fault("a group that there is not") }
            if closed { i += 1 }
            return .same(before + k, folded: o.contains(.ignoreCase))
        case 107:
            guard peek() == 60 else { throw fault("a name") }
            i += 1
            return .same(try known(62), folded: o.contains(.ignoreCase))
        case 49...57:
            var k = Int(c - 48)
            // As many digits as still name a group.
            let all = total
            guard k <= all else { throw fault("a group that there is not") }
            while peek() >= 48, peek() <= 57, k * 10 + Int(peek() - 48) <= all { k = k * 10 + Int(peek() - 48); i += 1 }
            return .same(before + k, folded: o.contains(.ignoreCase))
        default:
            guard let v = try letter(c) else { throw fault("a letter that means nothing after a backslash") }
            return char(v)
        }
    }
    /// How many groups the whole of it has.
    private lazy var total: Int = {
        var n = 0, k = 0, inSet = 0
        while k < b.count {
            if b[k] == 92 { k += 2; continue }
            if b[k] == 91 { inSet += 1 } else if b[k] == 93 { inSet = max(0, inSet - 1) }
            else if b[k] == 40, inSet == 0, k + 1 >= b.count || b[k + 1] != 63 || k + 3 < b.count && b[k + 2] == 60 && b[k + 3] != 61 && b[k + 3] != 33 { n += 1 }
            k += 1
        }
        return n
    }()

    /// Swift has no symbols among its punctuation, and has dashes in its words.
    private func kind(_ n: String) -> RegexSet.Rule? {
        if o.contains(.swift) { switch n.lowercased() { case "punct": return .category(0b1111111 << 11); case "word": return .without(.any([.property(.word), .category(1 << 12)]), .category(1 << 11)); default: break } }
        return RegexSet.named(n)
    }
    /// `[:alpha:]`, or nil when what is here only starts like one.
    private mutating func named() throws -> RegexSet.Rule? {
        var k = i + 2
        while k + 1 < b.count, !(b[k] == 58 && b[k + 1] == 93) { k += 1 }
        guard k + 1 < b.count else { return nil }
        var n = String(String.UnicodeScalarView(b[(i + 2)..<k].compactMap(Unicode.Scalar.init)))
        let not = n.first == "^"
        if not { n.removeFirst() }
        guard let r = kind(n) else { throw fault("a class that there is not") }
        i = k + 2
        return not ? .not(r) : r
    }
    // After its `[`.
    private mutating func set() throws -> RegexSet.Rule {
        var no = false, all: [RegexSet.Rule] = [], ranges: [UInt32] = [], first = true, left: (RegexSet.Rule, Int)?
        if peek() == 94, i < b.count { no = true; i += 1 }
        func whole() -> RegexSet.Rule { let r = ranges.isEmpty ? all : all + [.ranges(ranges)]; let now: RegexSet.Rule = r.count == 1 ? r[0] : .any(r); guard let left else { return now }; return left.1 == 0 ? .both(left.0, now) : left.1 == 1 ? .without(left.0, now) : .without(.any([left.0, now]), .both(left.0, now)) }
        while true {
            guard i < b.count else { throw fault("a set that is not closed") }
            let c = b[i]
            if o.contains(.swift), all.isEmpty, ranges.isEmpty, c == 93 || has("&&") || has("--") || has("~~") { throw fault("a set with nothing in it") }
            if c == 93, !first { i += 1; break }
            first = false
            if o.contains(.comments), c == 32 || c == 10 || c == 9 { i += 1; continue }
            if has("&&") || has("--") || o.contains(.swift) && has("~~") { let kind = c == 38 ? 0 : c == 45 ? 1 : 2; left = (whole(), kind); (all, ranges) = ([], []); i += 2; first = false; continue }
            if c == 91 {
                if peek(1) == 58 {
                    guard let r = try named() else { throw fault("a class that there is not") }
                    all.append(r)
                    continue
                }
                i += 1; all.append(try set()); continue
            }
            var low = c
            i += 1
            if c == 92 {
                guard i < b.count else { throw fault("a backslash at the end") }
                let e = b[i]
                i += 1
                if let r = try many(e) {
                    if o.contains(.swift), peek() == 45, i + 1 < b.count, b[i + 1] != 93, b[i + 1] != 45 { throw fault("a range from a kind") }
                    all.append(r)
                    continue
                }
                if e == 81 { while i < b.count, !has("\\E") { ranges += [b[i], b[i]]; i += 1 }; _ = eat("\\E"); continue }
                if e == 69 { continue }
                if e == 98 { low = 8 } else { guard let v = try letter(e) else { throw fault("a letter that means nothing after a backslash") }; low = v }
            }
            if o.contains(.characters), c != 92, i < b.count, b[i] >= 0x300, let x = Unicode.Scalar(low), let y = Unicode.Scalar(b[i]), (String(x) + String(y)).count == 1 {
                guard let one = RegexSet.composed(String(x) + String(y)) else { throw fault("a set with a character of several scalars, which is not ready") }
                low = one
                i += 1
            }
            var high = low
            if peek() == 45, i + 1 < b.count, b[i + 1] != 93, b[i + 1] != 91, !(b[i + 1] == 45) {
                i += 1
                high = b[i]
                i += 1
                if high == 92 {
                    guard i < b.count else { throw fault("a backslash at the end") }
                    let e = b[i]
                    i += 1
                    if try many(e) != nil { throw fault("a range up to a kind") }
                    guard let v = e == 98 ? 8 : try letter(e) else { throw fault("a letter that means nothing after a backslash") }
                    high = v
                }
                guard low <= high else { throw fault("a range that goes back") }
            }
            ranges += [low, high]
        }
        return no ? .not(whole()) : whole()
    }
}
