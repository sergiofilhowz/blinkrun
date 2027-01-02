@_exported import Foundation

/// What a text is cut into.
public enum NLTokenUnit: Int, Sendable { case word, sentence, paragraph, document }

/// Cuts a text into words, sentences or paragraphs, and passes over what stands between two words.
public final class NLTokenizer: NSObject {
    public struct Attributes: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let numeric = Self(rawValue: 1), symbolic = Self(rawValue: 2), emoji = Self(rawValue: 4)
    }
    public let unit: NLTokenUnit
    public var string: String? { didSet { cut = nil } }
    private var language: NLLanguage?, cut: [Range<String.Index>]?
    public init(unit: NLTokenUnit) { self.unit = unit; super.init() }
    public func setLanguage(_ l: NLLanguage) { (language, cut) = (l, nil) }
    private var all: [Range<String.Index>] {
        if let cut { return cut }
        var out = string.map { Self.cut($0, unit, language) } ?? []
        if unit == .word, let string { out = Self.pictured(string, out.flatMap { Self.undotted(string, $0) }) }
        cut = out
        return out
    }
    /// What a full stop holds together is one word for who tags words, and several here.
    private static func undotted(_ s: String, _ r: Range<String.Index>) -> [Range<String.Index>] {
        guard s[r].contains("."), !s[r].contains(where: \.isNumber) else { return [r] }
        return s[r].split(separator: ".").map { $0.startIndex..<$0.endIndex }
    }
    /// Pictures between words are tokens too.
    private static func pictured(_ s: String, _ words: [Range<String.Index>]) -> [Range<String.Index>] {
        guard s.unicodeScalars.contains(where: \.properties.isEmojiPresentation) else { return words }
        var out: [Range<String.Index>] = [], at = s.startIndex
        func between(_ to: String.Index) {
            while at < to {
                let end = s.index(after: at)
                if s[at].unicodeScalars.contains(where: \.properties.isEmojiPresentation) { out.append(at..<end) }
                at = end
            }
        }
        for one in words { between(one.lowerBound); out.append(one); at = one.upperBound }
        between(s.endIndex)
        return out
    }
    static func cut(_ s: String, _ unit: NLTokenUnit, _ language: NLLanguage? = nil) -> [Range<String.Index>] {
        if s.isEmpty { return [] }
        let kind: CFOptionFlags
        switch unit {
        case .document: return [s.startIndex..<s.endIndex]
        case .word: kind = kCFStringTokenizerUnitWord
        case .sentence: kind = kCFStringTokenizerUnitSentence
        case .paragraph: kind = kCFStringTokenizerUnitParagraph
        }
        let t = CFStringTokenizerCreate(nil, s as CFString, CFRangeMake(0, s.utf16.count), kind, language.map { Locale(identifier: $0.rawValue) as CFLocale })
        var out: [Range<String.Index>] = []
        while !CFStringTokenizerAdvanceToNextToken(t).isEmpty {
            let r = CFStringTokenizerGetCurrentTokenRange(t)
            out.append(String.Index(utf16Offset: r.location, in: s)..<String.Index(utf16Offset: r.location + r.length, in: s))
        }
        return out
    }
    /// The one that a letter is in; nothing from there on if it is in none.
    public func tokenRange(at i: String.Index) -> Range<String.Index> { all.first { $0.contains(i) } ?? i..<i }
    public func tokenRange(for r: Range<String.Index>) -> Range<String.Index> {
        let own = tokens(for: r)
        return own.isEmpty ? r : min(r.lowerBound, own[0].lowerBound)..<max(r.upperBound, own.last!.upperBound)
    }
    public func tokens(for r: Range<String.Index>) -> [Range<String.Index>] { all.filter { $0.overlaps(r) } }
    public func enumerateTokens(in r: Range<String.Index>, using block: (Range<String.Index>, Attributes) -> Bool) {
        guard let string else { return }
        for one in tokens(for: r) {
            let token = string[one]
            var a: Attributes = []
            // Of longer parts nothing is said.
            if unit != .word { if !block(one, a) { return }; continue }
            if token.contains(where: \.isNumber) { a.insert(.numeric) }
            if token.unicodeScalars.contains(where: \.properties.isEmojiPresentation) { a.insert(.emoji) } else if token.contains(where: { !$0.isLetter && !$0.isNumber && $0 != "'" && $0 != "’" }) { a.insert(.symbolic) }
            if !block(one, a) { return }
        }
    }
}

@_foreign public struct NLTagScheme: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let tokenType = Self("TokenType"), lexicalClass = Self("LexicalClass"), nameType = Self("NameType"), nameTypeOrLexicalClass = Self("NameTypeOrLexicalClass"), lemma = Self("Lemma"), language = Self("Language"), script = Self("Script"), sentimentScore = Self("SentimentScore")
    static let learned: Set<Self> = [.lexicalClass, .nameType, .nameTypeOrLexicalClass, .lemma, .sentimentScore]
}
@_foreign public struct NLTag: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let word = Self("Word"), punctuation = Self("Punctuation"), whitespace = Self("Whitespace"), other = Self("Other")
    public static let noun = Self("Noun"), verb = Self("Verb"), adjective = Self("Adjective"), adverb = Self("Adverb"), pronoun = Self("Pronoun"), determiner = Self("Determiner"), particle = Self("Particle"), preposition = Self("Preposition"), number = Self("Number"), conjunction = Self("Conjunction"), interjection = Self("Interjection"), classifier = Self("Classifier"), idiom = Self("Idiom"), otherWord = Self("OtherWord")
    public static let sentenceTerminator = Self("SentenceTerminator"), openQuote = Self("OpenQuote"), closeQuote = Self("CloseQuote"), openParenthesis = Self("OpenParenthesis"), closeParenthesis = Self("CloseParenthesis"), wordJoiner = Self("WordJoiner"), dash = Self("Dash"), otherPunctuation = Self("OtherPunctuation"), paragraphBreak = Self("ParagraphBreak"), otherWhitespace = Self("OtherWhitespace")
    public static let personalName = Self("PersonalName"), placeName = Self("PlaceName"), organizationName = Self("OrganizationName")
}

/// Says of each part of a text what it is: a word or what stands between two, in which letters it is written and in which language. What needs a model that
/// has learned a language, as verbs and names do, isn't there.
public final class NLTagger: NSObject {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let omitWords = Self(rawValue: 1), omitPunctuation = Self(rawValue: 2), omitWhitespace = Self(rawValue: 4), omitOther = Self(rawValue: 8), joinNames = Self(rawValue: 16), joinContractions = Self(rawValue: 32)
    }
    public let tagSchemes: [NLTagScheme]
    public var string: String? { didSet { said = [] } }
    private var said: [(Range<String.Index>, NLLanguage)] = []
    public init(tagSchemes: [NLTagScheme]) { self.tagSchemes = tagSchemes; super.init() }
    public class func availableTagSchemes(for u: NLTokenUnit, language: NLLanguage) -> [NLTagScheme] { u == .word ? [.tokenType, .language, .script] : [.language, .script] }
    public var dominantLanguage: NLLanguage? { string.flatMap { NLLanguageRecognizer.dominantLanguage(for: $0) } }
    public func setLanguage(_ l: NLLanguage, range: Range<String.Index>) { said.append((range, l)) }
    public func setOrthography(_ o: NSOrthography, range: Range<String.Index>) { if o.dominantLanguage != "und" { setLanguage(NLLanguage(o.dominantLanguage), range: range) } }
    private var models: [NLTagScheme: [NLModel]] = [:], tables: [NLTagScheme: [NLGazetteer]] = [:]
    public func setModels(_ m: [NLModel], forTagScheme s: NLTagScheme) { models[s] = m }
    public func models(forTagScheme s: NLTagScheme) -> [NLModel] { models[s] ?? [] }
    public func setGazetteers(_ g: [NLGazetteer], for s: NLTagScheme) { tables[s] = g }
    public func gazetteers(for s: NLTagScheme) -> [NLGazetteer] { tables[s] ?? [] }
    @_foreign("NLTaggerAssetsResult") public enum AssetsResult: Int, Sendable { case available, notAvailable, error }
    /// What needs no model that has learned the language is there; the others don't come.
    private static let own: Set<NLTagScheme> = [.tokenType, .language, .script]
    public class func requestAssets(for l: NLLanguage, tagScheme s: NLTagScheme, completionHandler f: @escaping @Sendable (AssetsResult, (any Error)?) -> Void) { f(own.contains(s) ? .available : .notAvailable, nil) }
    public class func requestAssets(for l: NLLanguage, tagScheme s: NLTagScheme) async throws -> AssetsResult { own.contains(s) ? .available : .notAvailable }
    public func tagHypotheses(at i: String.Index, unit: NLTokenUnit, scheme: NLTagScheme, maximumCount n: Int) -> ([String: Double], Range<String.Index>) {
        let (t, r) = tag(at: i, unit: unit, scheme: scheme)
        guard let t, n > 0 else { return ([:], r) }
        // Nothing else is thought of than what the tag says.
        return ([t.rawValue: 1], r)
    }
    /// What an app's own tables call it: the longest term that begins or goes on here, in the words as they are written, and where that is. A table
    /// for one language says nothing of a text in another.
    private func term(_ r: Range<String.Index>, _ scheme: NLTagScheme) -> (label: NLTag, at: Range<String.Index>)? {
        guard let all = tables[scheme], let s = string else { return nil }
        for one in all where one.longest > 0 && (one.tongue == nil || one.tongue == dominantLanguage) {
            let words = NLTokenizer.cut(s, .word)
            guard let at = words.firstIndex(where: { $0.overlaps(r) }) else { continue }
            for n in stride(from: one.longest, to: 0, by: -1) {
                for from in max(0, at - n + 1)...at where from + n <= words.count {
                    let place = words[from].lowerBound..<words[from + n - 1].upperBound
                    if let l = one.label(for: String(s[place])) { return (NLTag(l), place) }
                }
            }
        }
        return nil
    }
    /// Words that are one term of an app's tables are one.
    private func joined(_ all: [Range<String.Index>], _ scheme: NLTagScheme) -> [Range<String.Index>] {
        guard tables[scheme]?.isEmpty == false else { return all }
        var out: [Range<String.Index>] = []
        for r in all { if let l = out.last, l.upperBound > r.lowerBound { continue }; out.append(term(r, scheme)?.at ?? r) }
        return out
    }
    /// What is no word of an app's own tables
    private func plain(_ r: Range<String.Index>) -> NLTag {
        switch kind(r) {
        case .whitespace: return .whitespace
        case .punctuation:
            switch string![r].unicodeScalars.first!.properties.generalCategory {
            case .openPunctuation: return .openParenthesis
            case .closePunctuation: return .closeParenthesis
            case .initialPunctuation: return .openQuote
            case .finalPunctuation: return .closeQuote
            case .dashPunctuation: return .dash
            default: return ".!?…。！？".contains(string![r]) ? .sentenceTerminator : .punctuation
            }
        default: return .other
        }
    }
    /// Where the second word begins of two that are written as one: it's, don't.
    private static func second(_ w: Substring) -> String.Index? {
        guard let sign = w.lastIndex(where: { $0 == "'" || $0 == "’" }), sign > w.startIndex else { return nil }
        let end = w[w.index(after: sign)...].lowercased()
        if end == "t", w[..<sign].lowercased().hasSuffix("n"), w[..<sign].count > 1 { return w.index(before: sign) }
        return ["s", "re", "ve", "ll", "d", "m"].contains(end) ? sign : nil
    }
    /// Words and what is between them, or whole sentences.
    private func parts(_ u: NLTokenUnit, joined: Bool = false) -> [Range<String.Index>] {
        guard let s = string, !s.isEmpty else { return u == .document && string != nil ? [string!.startIndex..<string!.endIndex] : [] }
        let all = NLTokenizer.cut(s, u)
        if u != .word { return all }
        var out: [Range<String.Index>] = [], at = s.startIndex
        func between(_ to: String.Index) {
            while at < to {
                let blank = s[at].isWhitespace
                var end = s.index(after: at)
                while blank, !s[at].isNewline, end < to, s[end].isWhitespace, !s[end].isNewline { end = s.index(after: end) }
                out.append(at..<end)
                at = end
            }
        }
        for one in all {
            between(one.lowerBound)
            if !joined, let n = Self.second(s[one]) { out += [one.lowerBound..<n, n..<one.upperBound] } else { out.append(one) }
            at = one.upperBound
        }
        between(s.endIndex)
        return out
    }
    private func kind(_ r: Range<String.Index>) -> NLTag {
        let s = string![r]
        guard let c = s.first else { return .other }
        return s.contains { $0.isLetter || $0.isNumber } ? .word : c.isWhitespace ? .whitespace : c.isPunctuation ? .punctuation : .other
    }
    private func language(_ r: Range<String.Index>) -> NLLanguage? {
        guard string![r].contains(where: \.isLetter) else { return nil }
        return said.last { $0.0.overlaps(r) }?.1 ?? NLLanguageRecognizer.dominantLanguage(for: String(string![r]))
    }
    private func tag(_ r: Range<String.Index>, _ u: NLTokenUnit, _ scheme: NLTagScheme) -> NLTag? {
        if u == .word, scheme != .tokenType, let own = term(r, scheme) { return own.label }
        switch scheme {
        case .tokenType: return u == .document ? nil : u == .word ? kind(r) : .other
        case .language:
            guard string![r].contains(where: \.isLetter) else { return nil }
            return language(u == .word ? parts(.sentence).first { $0.overlaps(r) } ?? r : r).map { NLTag($0.rawValue) }
        case .script:
            // The one that most of it is in
            var all: [String: Int] = [:]
            for u in string![r].unicodeScalars { if let s = Self.script(u) { all[s, default: 0] += 1 } }
            guard let most = all.max(by: { ($0.value, $1.key) < ($1.value, $0.key) })?.key else { return nil }
            // Han is of Japan where there is kana, and else of one of the two Chinas.
            guard most == "Hani" || all["Jpan"] != nil else { return NLTag(most) }
            switch language(u == .word ? parts(.sentence).first { $0.overlaps(r) } ?? r : r) {
            case .simplifiedChinese: return NLTag("Hans")
            case .traditionalChinese: return NLTag("Hant")
            case .japanese: return NLTag("Jpan")
            default: return NLTag(most == "Hani" ? "Hans" : most)
            }
        // A scheme of an app's own has nothing but what that app gave it.
        case let s where !NLTagScheme.learned.contains(s):
            if u == .document { return nil }
            return models[s]?.lazy.compactMap { $0.predictedLabel(for: String(self.string![r])) }.first.map { NLTag($0) } ?? (tables[s] == nil ? nil : u == .word ? plain(r) : .other)
        default: unready("a text's \(scheme.rawValue): it needs a model that has learned the language")
        }
    }
    private static func script(_ u: Unicode.Scalar) -> String? {
        guard u.properties.isAlphabetic else { return nil }
        return switch u.value {
        case 0x41...0x24F, 0x1E00...0x1EFF: "Latn"
        case 0x370...0x3FF, 0x1F00...0x1FFF: "Grek"
        case 0x400...0x52F: "Cyrl"
        case 0x531...0x58F: "Armn"
        case 0x590...0x5FF: "Hebr"
        case 0x600...0x6FF, 0x750...0x77F: "Arab"
        case 0x900...0x97F: "Deva"
        case 0x980...0x9FF: "Beng"
        case 0xA00...0xA7F: "Guru"
        case 0xA80...0xAFF: "Gujr"
        case 0xB00...0xB7F: "Orya"
        case 0xB80...0xBFF: "Taml"
        case 0xC00...0xC7F: "Telu"
        case 0xC80...0xCFF: "Knda"
        case 0xD00...0xD7F: "Mlym"
        case 0xD80...0xDFF: "Sinh"
        case 0xE00...0xE7F: "Thai"
        case 0xE80...0xEFF: "Laoo"
        case 0xF00...0xFFF: "Tibt"
        case 0x1000...0x109F: "Mymr"
        case 0x10A0...0x10FF: "Geor"
        case 0x1100...0x11FF, 0x3131...0x318E, 0xAC00...0xD7AF: "Kore"
        case 0x1200...0x139F: "Ethi"
        case 0x13A0...0x13FF: "Cher"
        case 0x1780...0x17FF: "Khmr"
        case 0x1800...0x18AF: "Mong"
        case 0x3040...0x30FF: "Jpan"
        case 0x3400...0x9FFF: "Hani"
        default: nil
        }
    }
    public func tokenRange(at i: String.Index, unit: NLTokenUnit) -> Range<String.Index> { parts(unit).first { $0.contains(i) } ?? i..<i }
    public func tokenRange(for r: Range<String.Index>, unit: NLTokenUnit) -> Range<String.Index> {
        let own = parts(unit).filter { $0.overlaps(r) }
        return own.isEmpty ? r : min(r.lowerBound, own[0].lowerBound)..<max(r.upperBound, own.last!.upperBound)
    }
    public func tag(at i: String.Index, unit: NLTokenUnit, scheme: NLTagScheme) -> (NLTag?, Range<String.Index>) { let r = tokenRange(at: i, unit: unit); return (r.isEmpty ? nil : tag(r, unit, scheme), r) }
    public func enumerateTags(in r: Range<String.Index>, unit: NLTokenUnit, scheme: NLTagScheme, options: Options = [], using block: (NLTag?, Range<String.Index>) -> Bool) {
        let all = parts(unit, joined: options.contains(.joinContractions))
        for one in unit == .word && options.contains(.joinNames) ? joined(all, scheme) : all where one.overlaps(r) || one.isEmpty {
            if unit == .word {
                let k = kind(one)
                if options.contains(k == .word ? .omitWords : k == .punctuation ? .omitPunctuation : k == .whitespace ? .omitWhitespace : .omitOther) { continue }
            }
            if !block(tag(one, unit, scheme), one) { return }
        }
    }
    public func tags(in r: Range<String.Index>, unit: NLTokenUnit, scheme: NLTagScheme, options: Options = []) -> [(NLTag?, Range<String.Index>)] {
        var out: [(NLTag?, Range<String.Index>)] = []
        enumerateTags(in: r, unit: unit, scheme: scheme, options: options) { out.append(($0, $1)); return true }
        return out
    }
}
