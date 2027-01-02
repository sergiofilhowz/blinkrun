// NSLinguisticTagger, which NaturalLanguage's NLTagger has taken the place of: its names are here, and what it would say of a text isn't.

public struct NSLinguisticTagScheme: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let tokenType = Self(rawValue: "TokenType"), lexicalClass = Self(rawValue: "LexicalClass"), nameType = Self(rawValue: "NameType"), nameTypeOrLexicalClass = Self(rawValue: "NameTypeOrLexicalClass"), lemma = Self(rawValue: "Lemma"), language = Self(rawValue: "Language"), script = Self(rawValue: "Script")
}
public struct NSLinguisticTag: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let word = Self(rawValue: "Word"), punctuation = Self(rawValue: "Punctuation"), whitespace = Self(rawValue: "Whitespace"), other = Self(rawValue: "Other")
    public static let noun = Self(rawValue: "Noun"), verb = Self(rawValue: "Verb"), adjective = Self(rawValue: "Adjective"), adverb = Self(rawValue: "Adverb"), pronoun = Self(rawValue: "Pronoun"), determiner = Self(rawValue: "Determiner"), particle = Self(rawValue: "Particle"), preposition = Self(rawValue: "Preposition")
    public static let number = Self(rawValue: "Number"), conjunction = Self(rawValue: "Conjunction"), interjection = Self(rawValue: "Interjection"), classifier = Self(rawValue: "Classifier"), idiom = Self(rawValue: "Idiom"), otherWord = Self(rawValue: "OtherWord")
    public static let sentenceTerminator = Self(rawValue: "SentenceTerminator"), openQuote = Self(rawValue: "OpenQuote"), closeQuote = Self(rawValue: "CloseQuote"), openParenthesis = Self(rawValue: "OpenParenthesis"), closeParenthesis = Self(rawValue: "CloseParenthesis"), wordJoiner = Self(rawValue: "WordJoiner"), dash = Self(rawValue: "Dash"), otherPunctuation = Self(rawValue: "OtherPunctuation")
    public static let paragraphBreak = Self(rawValue: "ParagraphBreak"), otherWhitespace = Self(rawValue: "OtherWhitespace"), personalName = Self(rawValue: "PersonalName"), placeName = Self(rawValue: "PlaceName"), organizationName = Self(rawValue: "OrganizationName")
}
@_foreign public enum NSLinguisticTaggerUnit: Int, Sendable { case word, sentence, paragraph, document }
open class NSLinguisticTagger: NSObject {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let omitWords = Self(rawValue: 1), omitPunctuation = Self(rawValue: 2), omitWhitespace = Self(rawValue: 4), omitOther = Self(rawValue: 8), joinNames = Self(rawValue: 16)
    }
    public let tagSchemes: [NSLinguisticTagScheme]
    open var string: String?
    public init(tagSchemes: [NSLinguisticTagScheme], options: Int) { self.tagSchemes = tagSchemes }
    open class func dominantLanguage(for s: String) -> String? { unready("NSLinguisticTagger, which is NLLanguageRecognizer and NLTagger since iOS 12") }
    open var dominantLanguage: String? { Self.dominantLanguage(for: string ?? "") }
    open func enumerateTags(in r: NSRange, unit: NSLinguisticTaggerUnit, scheme: NSLinguisticTagScheme, options: Options = [], using f: (NSLinguisticTag?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) { unready("NSLinguisticTagger, which is NLTagger since iOS 12") as Void }
    open func enumerateTags(in r: NSRange, scheme: NSLinguisticTagScheme, options: Options = [], using f: (NSLinguisticTag?, NSRange, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) { unready("NSLinguisticTagger, which is NLTagger since iOS 12") as Void }
    open func tag(at i: Int, unit: NSLinguisticTaggerUnit, scheme: NSLinguisticTagScheme, tokenRange: NSRangePointer?) -> NSLinguisticTag? { unready("NSLinguisticTagger, which is NLTagger since iOS 12") }
}
