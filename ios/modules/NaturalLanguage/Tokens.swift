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
        let out = string.map { Self.cut($0, unit, language) } ?? []
        cut = out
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
            let letters = string[one].unicodeScalars
            var a: Attributes = []
            if letters.contains(where: { $0.properties.numericType != nil }) { a.insert(.numeric) }
            if letters.contains(where: { [.mathSymbol, .currencySymbol, .modifierSymbol, .otherSymbol].contains($0.properties.generalCategory) }) { a.insert(.symbolic) }
            if string[one].allSatisfy({ $0.unicodeScalars.first!.properties.isEmojiPresentation }) { a.insert(.emoji) }
            if !block(one, a) { return }
        }
    }
}

@_foreign public struct NLTagScheme: Hashable, Sendable, RawRepresentable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let tokenType = Self("TokenType"), lexicalClass = Self("LexicalClass"), nameType = Self("NameType"), nameTypeOrLexicalClass = Self("NameTypeOrLexicalClass"), lemma = Self("Lemma"), language = Self("Language"), script = Self("Script"), sentimentScore = Self("SentimentScore")
}
@_foreign public struct NLTag: Hashable, Sendable, RawRepresentable {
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
    /// Words and what is between them, or whole sentences.
    private func parts(_ u: NLTokenUnit) -> [Range<String.Index>] {
        guard let s = string, !s.isEmpty else { return [] }
        let all = NLTokenizer.cut(s, u)
        if u != .word { return all }
        var out: [Range<String.Index>] = [], at = s.startIndex
        func between(_ to: String.Index) {
            while at < to {
                let blank = s[at].isWhitespace
                var end = s.index(after: at)
                while blank, end < to, s[end].isWhitespace { end = s.index(after: end) }
                out.append(at..<end)
                at = end
            }
        }
        for one in all { between(one.lowerBound); out.append(one); at = one.upperBound }
        between(s.endIndex)
        return out
    }
    private func kind(_ r: Range<String.Index>) -> NLTag {
        guard let c = string![r].first else { return .other }
        return c.isWhitespace ? .whitespace : c.isPunctuation || c.isSymbol && !c.unicodeScalars.first!.properties.isEmoji ? .punctuation : c.isLetter || c.isNumber ? .word : .other
    }
    private func tag(_ r: Range<String.Index>, _ u: NLTokenUnit, _ scheme: NLTagScheme) -> NLTag? {
        switch scheme {
        case .tokenType: return u == .word ? kind(r) : nil
        case .language:
            if let own = said.last(where: { $0.0.overlaps(r) }) { return NLTag(own.1.rawValue) }
            return (u == .word ? parts(.sentence).first { $0.overlaps(r) } : r).flatMap { NLLanguageRecognizer.dominantLanguage(for: String(string![$0])) }.map { NLTag($0.rawValue) }
        case .script: return string![r].unicodeScalars.lazy.compactMap(Self.script).first.map { NLTag($0) }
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
        for one in parts(unit) where one.overlaps(r) {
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
