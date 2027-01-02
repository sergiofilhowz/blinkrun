// What is in a scope of attributes, one of an app's own too: its stored properties are of the types that are its keys, or are other scopes.
// With that a text is read, written and made with only what a scope has names for.

@_native("rt.type_count") private func _count(_ type: Any.Type) -> Int
@_native("rt.type_part") private func _part(_ type: Any.Type, _ i: Int) -> Any.Type

private enum Scopes {
    nonisolated(unsafe) static var known: [ObjectIdentifier: [String: any AttributedStringKey.Type]] = [:]
    static let lock = NSLock()
}
extension AttributeScope {
    /// Its keys by their names. There is never a value of a scope, only its type.
    static var keys: [String: any AttributedStringKey.Type] {
        if let all = Scopes.lock.withLock({ Scopes.known[ObjectIdentifier(Self.self)] }) { return all }
        var all: [String: any AttributedStringKey.Type] = [:]
        for i in 0..<_count(Self.self) {
            let type = _part(Self.self, i)
            if let key = type as? any AttributedStringKey.Type { all[key.name] = key }
            if let scope = type as? any AttributeScope.Type { all.merge(scope.keys) { a, _ in a } }
        }
        Scopes.lock.withLock { Scopes.known[ObjectIdentifier(Self.self)] = all }
        return all
    }
    public static func _has(_ name: String) -> Bool { keys[name] != nil }
    public static var attributeKeys: some Sequence<any AttributedStringKey.Type> { keys.values.sorted { $0.name < $1.name } }
}

// MARK: Keys that Markdown may have

/// A key that `^[words](name: value)` in a Markdown text gives a value.
public protocol MarkdownDecodableAttributedStringKey: AttributedStringKey {
    static func decodeMarkdown(from decoder: any Decoder) throws -> Value
    static var markdownName: String { get }
}
extension MarkdownDecodableAttributedStringKey { public static var markdownName: String { name } }
extension MarkdownDecodableAttributedStringKey where Self: DecodableAttributedStringKey { public static func decodeMarkdown(from decoder: any Decoder) throws -> Value { try decode(from: decoder) } }

/// What is between the brackets, read with the keys of a scope: each value is JSON, as loose as JSON5.
struct MarkedLooks: Decodable {
    static let keys = CodingUserInfoKey(rawValue: "keys")!
    private static let grammar: Set = ["inflect", "morphology", "inflectionAlternative", "agreeWithArgument", "agreeWithConcept", "referentConcept"]
    var all = AttributeContainer()
    init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: LookName.self)
        // (Those of grammar are read by Grammar.looks, which knows more ways to write them.)
        for case let key as any MarkdownDecodableAttributedStringKey.Type in (d.userInfo[Self.keys] as? [any AttributedStringKey.Type] ?? []) where !Self.grammar.contains(key.markdownName) { try read(key, c) }
    }
    private mutating func read<K: MarkdownDecodableAttributedStringKey>(_: K.Type, _ c: KeyedDecodingContainer<LookName>) throws {
        let name = LookName(stringValue: K.markdownName)
        if c.contains(name) { all[K.self] = try K.decodeMarkdown(from: c.superDecoder(forKey: name)) }
    }
    static func looks(_ s: String, _ keys: [any AttributedStringKey.Type], _ to: inout AttributeContainer) throws {
        let d = JSONDecoder()
        d.allowsJSON5 = true
        d.assumesTopLevelDictionary = true
        d.userInfo[Self.keys] = keys
        to.merge(try d.decode(MarkedLooks.self, from: Data(s.utf8)).all)
    }
}
struct LookName: CodingKey {
    var stringValue: String
    var intValue: Int? { nil }
    init(stringValue s: String) { stringValue = s }
    init?(intValue: Int) { nil }
}

extension AttributedString {
    public init<S: AttributeScope>(markdown s: String, including scope: S.Type, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { self = try AttributedString(markdown: s, options: o, baseURL: baseURL, keys: Array(S.keys.values), isScoped: true) }
    public init<S: AttributeScope>(markdown s: String, including scope: KeyPath<AttributeScopes, S.Type>, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: s, including: S.self, options: o, baseURL: baseURL) }
    public init<S: AttributeScope>(markdown d: Data, including scope: S.Type, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: String(decoding: d, as: UTF8.self), including: S.self, options: o, baseURL: baseURL) }
    public init<S: AttributeScope>(markdown d: Data, including scope: KeyPath<AttributeScopes, S.Type>, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: d, including: S.self, options: o, baseURL: baseURL) }
    public init<S: AttributeScope>(contentsOf u: URL, including scope: S.Type, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: try Data(contentsOf: u), including: S.self, options: o, baseURL: baseURL) }
    public init<S: AttributeScope>(contentsOf u: URL, including scope: KeyPath<AttributeScopes, S.Type>, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(contentsOf: u, including: S.self, options: o, baseURL: baseURL) }

    // A text that is translated
    public init<S: AttributeScope>(localized v: String.LocalizationValue, options: FormattingOptions = [], table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil, including scope: S.Type) { self = AttributedString(v, options, table, bundle, locale, keys: Array(S.keys.values)) }
    public init<S: AttributeScope>(localized v: String.LocalizationValue, options: FormattingOptions = [], table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil, including scope: KeyPath<AttributeScopes, S.Type>) { self.init(localized: v, options: options, table: table, bundle: bundle, locale: locale, including: S.self) }
    public init<S: AttributeScope>(localized k: StaticString, defaultValue v: String.LocalizationValue, options: FormattingOptions = [], table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil, including scope: S.Type) { self = AttributedString(v, options, table, bundle, locale, key: "\(k)", keys: Array(S.keys.values)) }
    public init<S: AttributeScope>(localized k: StaticString, defaultValue v: String.LocalizationValue, options: FormattingOptions = [], table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil, including scope: KeyPath<AttributeScopes, S.Type>) { self.init(localized: k, defaultValue: v, options: options, table: table, bundle: bundle, locale: locale, including: S.self) }
    public init<S: AttributeScope>(localized r: LocalizedStringResource, including scope: S.Type) { self = AttributedString(r, keys: Array(S.keys.values)) }
    public init<S: AttributeScope>(localized r: LocalizedStringResource, including scope: KeyPath<AttributeScopes, S.Type>) { self.init(localized: r, including: S.self) }
}
extension NSAttributedString {
    public convenience init(contentsOf u: URL, options o: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { self.init(try AttributedString(contentsOf: u, options: o, baseURL: baseURL)) }
}

// MARK: Apple's other scopes

extension AttributeScopes {
    public var accessibility: AccessibilityAttributes.Type { AccessibilityAttributes.self }
    /// How a text is to be spoken.
    public struct AccessibilityAttributes: AttributeScope {
        public enum AnnouncementPriorityAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey {
            public enum AnnouncementPriority: String, Codable, Sendable { case low, `default`, high }
            public typealias Value = AnnouncementPriority; public static let name = "UIAccessibilitySpeechAttributeAnnouncementPriority"
        }
        public enum AdjustedPitchAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey { public typealias Value = Double; public static let name = "UIAccessibilitySpeechAttributePitch" }
        public enum IPANotationAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = String; public static let name = "UIAccessibilitySpeechAttributeIPANotation" }
        public enum IncludesPunctuationAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = Bool; public static let name = "UIAccessibilitySpeechAttributePunctuation" }
        public enum QueueAnnouncementAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = Bool; public static let name = "UIAccessibilitySpeechAttributeQueueAnnouncement" }
        public enum SpellOutAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = Bool; public static let name = "UIAccessibilitySpeechAttributeSpellOut" }
        public enum SpeechSSMLAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = String; public static let name = "AXSpeechAttributeSSML" }
        public enum TextCustomAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = [String]; public static let name = "UIAccessibilityTextAttributeCustom" }
        public enum HeadingLevelAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey {
            public enum HeadingLevel: Int, Codable, Sendable { case unspecified, h1, h2, h3, h4, h5, h6 }
            public typealias Value = HeadingLevel; public static let name = "UIAccessibilityTextAttributeHeadingLevel"
        }
        public enum TextualContextAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey {
            public enum TextualContext: String, Codable, Sendable { case plain, console, fileSystem, messaging, narrative, sourceCode, spreadsheet, wordProcessing }
            public typealias Value = TextualContext; public static let name = "UIAccessibilityTextAttributeContext"
        }
        public let accessibilitySpeechAnnouncementPriority: AnnouncementPriorityAttribute, accessibilitySpeechAdjustedPitch: AdjustedPitchAttribute, accessibilitySpeechPhoneticNotation: IPANotationAttribute
        public let accessibilitySpeechIncludesPunctuation: IncludesPunctuationAttribute, accessibilitySpeechAnnouncementsQueued: QueueAnnouncementAttribute, accessibilitySpeechSpellsOutCharacters: SpellOutAttribute
        public let accessibilitySpeechSSML: SpeechSSMLAttribute, accessibilityHeadingLevel: HeadingLevelAttribute, accessibilityTextCustom: TextCustomAttribute, accessibilityTextualContext: TextualContextAttribute
    }
    public var translation: TranslationAttributes.Type { TranslationAttributes.self }
    /// Which words a translation leaves as they are
    public struct TranslationAttributes: AttributeScope {
        public enum SkipTranslationAttribute: CodableAttributedStringKey { public typealias Value = Bool; public static let name = "NSSkipsTranslation" }
        public let skipsTranslation: SkipTranslationAttribute
    }
}
extension AttributeDynamicLookup {
    public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.AccessibilityAttributes, T>) -> T { self[T.self] }
    public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.TranslationAttributes, T>) -> T { self[T.self] }
}
