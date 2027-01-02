// What the words of a text may have to agree with that isn't in it: a person, by how they want to be spoken of, or another phrase.

/// How somebody is spoken of: as he, as she, as they, or with words of their own.
public struct TermOfAddress: Hashable, Codable, Sendable {
    private enum Own: Hashable, Codable, Sendable { case neutral, feminine, masculine, user, own }
    private let own: Own
    public let language: Locale.Language?, pronouns: [Morphology.Pronoun]
    private init(_ o: Own, _ l: Locale.Language? = nil, _ p: [Morphology.Pronoun] = []) { (own, language, pronouns) = (o, l, p) }
    public static let neutral = Self(.neutral), feminine = Self(.feminine), masculine = Self(.masculine)
    /// The owner of the phone, who has said nothing of it.
    public static let currentUser = Self(.user)
    public static func localized(language: Locale.Language, pronouns: [Morphology.Pronoun]) -> Self { Self(.own, language, pronouns) }

    /// The word that stands for "they", "them", "their", "theirs" or "themselves", or nil for one that is none of those.
    fileprivate func word(_ s: String) -> String? {
        guard let i = Self.english.firstIndex(where: { $0.they == s || $0.others.contains(s) }) else { return nil }
        let one = Self.english[i]
        switch own {
        case .neutral, .user: return one.they
        case .feminine: return one.she
        case .masculine: return one.he
        case .own:
            return pronouns.first { p in
                let m = p.morphology
                return (i == 4) == (m.pronounType == .reflexive) && (i == 4 || m.grammaticalCase == [.nominative, .accusative, .genitive, .genitive][i] && (i < 2 || (m.determination == .independent) == (i == 3)))
            }?.pronoun ?? one.they
        }
    }
    private static let english: [(they: String, he: String, she: String, others: Set<String>)] = [
        ("they", "he", "she", ["he", "she"]), ("them", "him", "her", ["him"]), ("their", "his", "her", []), ("theirs", "his", "hers", ["hers"]), ("themself", "himself", "herself", ["themselves", "himself", "herself"]),
    ]
    /// "They" as this one is called, as it was written: small or with a capital.
    func said(_ s: String) -> String? { word(s.lowercased()).map { s.first?.isUppercase == true ? $0.prefix(1).uppercased() + $0.dropFirst() : $0 } }
}
extension Morphology {
    /// A word that stands for somebody, and in which place it does
    public struct Pronoun: Hashable, Codable, Sendable {
        public var pronoun: String, morphology: Morphology, dependentMorphology: Morphology?
        public init(pronoun: String, morphology: Morphology, dependentMorphology: Morphology? = nil) { (self.pronoun, self.morphology, self.dependentMorphology) = (pronoun, morphology, dependentMorphology) }
    }
}
public enum InflectionConcept: Hashable, Sendable { case termsOfAddress([TermOfAddress]), localizedPhrase(String) }

extension AttributedString {
    /// How a text that is translated is made.
    public struct LocalizationOptions: Sendable {
        /// What goes to the places that the text leaves open
        nonisolated(unsafe) public var replacements: [any CVarArg]?
        public var concepts: [InflectionConcept]?
        /// (On an iPhone it changes nothing by itself: what is bent are the words of `^[3 cup](inflect: true)`.)
        public var inflect = false, applyReplacementIndexAttribute = false
        public init() {}
        public static func termsOfAddressConcept(_ t: [TermOfAddress]) -> Self { var o = Self(); o.concepts = [.termsOfAddress(t)]; return o }
        public static func localizedPhraseConcept(_ s: String) -> Self { var o = Self(); o.concepts = [.localizedPhrase(s)]; return o }
        var formatting: FormattingOptions { applyReplacementIndexAttribute ? .applyReplacementIndexAttribute : [] }
    }
    /// How a text with looks of its own goes between words that have some.
    public struct InterpolationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        /// With its own alone, says the documentation. On an iPhone it has those around it all the same.
        public static let insertAttributesWithoutMerging = Self(rawValue: 1)
    }
    public init(localized v: String.LocalizationValue, options o: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil) { self.init(v, o.formatting, table, bundle, locale, more: o) }
    public init(localized k: StaticString, defaultValue v: String.LocalizationValue, options o: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil) { self.init(v, o.formatting, table, bundle, locale, key: "\(k)", more: o) }
    public init(localized r: LocalizedStringResource, options o: LocalizationOptions) { self.init(r, more: o) }
    public init<S: AttributeScope>(localized v: String.LocalizationValue, options o: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil, including scope: S.Type) { self = AttributedString(v, o.formatting, table, bundle, locale, keys: Array(S.keys.values), more: o) }
    public init<S: AttributeScope>(localized v: String.LocalizationValue, options o: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil, including scope: KeyPath<AttributeScopes, S.Type>) { self.init(localized: v, options: o, table: table, bundle: bundle, locale: locale, including: S.self) }
    public init<S: AttributeScope>(localized k: StaticString, defaultValue v: String.LocalizationValue, options o: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil, including scope: S.Type) { self = AttributedString(v, o.formatting, table, bundle, locale, key: "\(k)", keys: Array(S.keys.values), more: o) }
    public init<S: AttributeScope>(localized k: StaticString, defaultValue v: String.LocalizationValue, options o: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil, including scope: KeyPath<AttributeScopes, S.Type>) { self.init(localized: k, defaultValue: v, options: o, table: table, bundle: bundle, locale: locale, including: S.self) }
    public init<S: AttributeScope>(localized r: LocalizedStringResource, options o: LocalizationOptions, including scope: S.Type) { self = AttributedString(r, keys: Array(S.keys.values), more: o) }
    public init<S: AttributeScope>(localized r: LocalizedStringResource, options o: LocalizationOptions, including scope: KeyPath<AttributeScopes, S.Type>) { self.init(localized: r, options: o, including: S.self) }

    /// With the words that were told to be bent, by the numbers beside them and by who or what is spoken of.
    public func inflected(locale: Locale = .current, userTermOfAddress: TermOfAddress? = .currentUser, inflectionConcepts: [InflectionConcept] = []) -> AttributedString { inflected(locale.identifier, inflectionConcepts) }
}
