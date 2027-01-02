// What a check of a text finds besides the matches of an expression: links, telephones, dates, addresses, flights, and what spelling and typing do to it.

public typealias NSTextCheckingTypes = UInt64
public var NSTextCheckingAllTypes: NSTextCheckingTypes { .max }
public var NSTextCheckingAllSystemTypes: NSTextCheckingTypes { 0xffff_ffff }
public var NSTextCheckingAllCustomTypes: NSTextCheckingTypes { 0xffff_ffff << 32 }

@_foreign public struct NSTextCheckingKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let name = Self(rawValue: "Name"), jobTitle = Self(rawValue: "JobTitle"), organization = Self(rawValue: "Organization"), street = Self(rawValue: "Street"), city = Self(rawValue: "City"), state = Self(rawValue: "State")
    public static let zip = Self(rawValue: "ZIP"), country = Self(rawValue: "Country"), phone = Self(rawValue: "Phone"), airline = Self(rawValue: "Airline"), flight = Self(rawValue: "Flight")
}

extension NSTextCheckingResult.CheckingType {
    public static let orthography = Self(rawValue: 1), spelling = Self(rawValue: 2), grammar = Self(rawValue: 4), date = Self(rawValue: 8), address = Self(rawValue: 16), link = Self(rawValue: 32)
    public static let quote = Self(rawValue: 64), dash = Self(rawValue: 128), replacement = Self(rawValue: 256), correction = Self(rawValue: 512), regularExpression = Self(rawValue: 1024)
    public static let phoneNumber = Self(rawValue: 2048), transitInformation = Self(rawValue: 4096)
}

/// The languages and scripts of a text
open class NSOrthography: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let dominantScript: String, languageMap: [String: [String]]
    public init(dominantScript s: String, languageMap m: [String: [String]]) { (dominantScript, languageMap) = (s, m) }
    public required convenience init?(coder c: NSCoder) {
        guard let s = c.decodeObject(forKey: "NSOrthographyDominantScript") as? String, let m = c.decodeObject(forKey: "NSOrthographyLanguageMap") as? [String: [String]] else { return nil }
        self.init(dominantScript: s, languageMap: m)
    }
    open func encode(with c: NSCoder) { c.encode(dominantScript, forKey: "NSOrthographyDominantScript"); c.encode(languageMap, forKey: "NSOrthographyLanguageMap") }
    open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open class func defaultOrthography(forLanguage l: String) -> Self { let s = LocaleData.likely(l, nil, nil)[1]; return self.init(dominantScript: s, languageMap: [s: [l]]) }
    open func languages(forScript s: String) -> [String]? { languageMap[s] }
    open func dominantLanguage(forScript s: String) -> String? { languageMap[s]?.first }
    open var dominantLanguage: String { dominantLanguage(forScript: dominantScript) ?? "und" }
    open var allScripts: [String] { languageMap.keys.sorted { ($0 == dominantScript ? 0 : 1, $0) < ($1 == dominantScript ? 0 : 1, $1) } }
    open var allLanguages: [String] { allScripts.flatMap { languageMap[$0]! } }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSOrthography).map { $0.dominantScript == dominantScript && $0.languageMap == languageMap } ?? false }
    open override var hash: Int { dominantScript.hashValue }
}

/// One that a detector or a checker of spelling found: its kind, where it is and what it says.
class FoundResult: NSTextCheckingResult, @unchecked Sendable {
    init(_ r: NSRange) { super.init([r], nil) }
    required init?(coder: NSCoder) { nil }
    func moved(_ r: NSRange) -> NSTextCheckingResult { FoundResult(r) }
    /// What stands in its description after the place
    var told: String { "" }
    override func adjustingRanges(offset n: Int) -> NSTextCheckingResult { moved(NSRange(location: range.location + n, length: range.length)) }
    override func isEqual(_ o: Any?) -> Bool { (o as? FoundResult).map { type(of: $0) == type(of: self) && $0.range == range && $0.told == told } ?? false }
    override var description: String { "<\(type(of: self)): \(ObjectBox.at(self))>{\(range.location), \(range.length)}{\(told)}" }
}
final class NSLinkCheckingResult: FoundResult, @unchecked Sendable {
    let to: URL
    init(_ r: NSRange, _ u: URL) { to = u; super.init(r) }
    required init?(coder: NSCoder) { nil }
    override var resultType: CheckingType { .link }
    override var url: URL? { to }
    override var told: String { to.absoluteString }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSLinkCheckingResult(r, to) }
}
final class NSPhoneNumberCheckingResult: FoundResult, @unchecked Sendable {
    let number: String
    init(_ r: NSRange, _ n: String) { number = n; super.init(r) }
    required init?(coder: NSCoder) { nil }
    override var resultType: CheckingType { .phoneNumber }
    override var phoneNumber: String? { number }
    override var told: String { number }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSPhoneNumberCheckingResult(r, number) }
}
final class NSDateCheckingResult: FoundResult, @unchecked Sendable {
    let day: Date, span: TimeInterval, zone: TimeZone?
    init(_ r: NSRange, _ d: Date, _ s: TimeInterval = 0, _ z: TimeZone? = nil) { (day, span, zone) = (d, s, z); super.init(r) }
    required init?(coder: NSCoder) { nil }
    override var resultType: CheckingType { .date }
    override var date: Date? { day }
    override var duration: TimeInterval { span }
    override var timeZone: TimeZone? { zone }
    override var told: String { day.description }
    override func isEqual(_ o: Any?) -> Bool { super.isEqual(o) && (o as? NSDateCheckingResult).map { $0.day == day && $0.span == span && $0.zone == zone } ?? false }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSDateCheckingResult(r, day, span, zone) }
}
final class NSAddressCheckingResult: FoundResult, @unchecked Sendable {
    let parts: [NSTextCheckingKey: String]
    init(_ r: NSRange, _ p: [NSTextCheckingKey: String]) { parts = p; super.init(r) }
    required init?(coder: NSCoder) { nil }
    override var resultType: CheckingType { .address }
    override var addressComponents: [NSTextCheckingKey: String]? { parts }
    override var components: [NSTextCheckingKey: String]? { parts }
    override var told: String { parts.map { "\($0.key.rawValue) = \($0.value);" }.sorted().joined(separator: " ") }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSAddressCheckingResult(r, parts) }
}
final class NSTransitInformationCheckingResult: FoundResult, @unchecked Sendable {
    let parts: [NSTextCheckingKey: String]
    init(_ r: NSRange, _ p: [NSTextCheckingKey: String]) { parts = p; super.init(r) }
    required init?(coder: NSCoder) { nil }
    override var resultType: CheckingType { .transitInformation }
    override var addressComponents: [NSTextCheckingKey: String]? { parts }
    override var components: [NSTextCheckingKey: String]? { parts }
    override var told: String { parts.map { "\($0.key.rawValue) = \($0.value);" }.sorted().joined(separator: " ") }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSTransitInformationCheckingResult(r, parts) }
}
/// A quotation mark, a dash, a word in place of another, and the right spelling of one
final class NSSubstitutionCheckingResult: FoundResult, @unchecked Sendable {
    let kind: CheckingType, new: String, others: [String]
    init(_ r: NSRange, _ k: CheckingType, _ s: String, _ o: [String] = []) { (kind, new, others) = (k, s, o); super.init(r) }
    required init?(coder: NSCoder) { nil }
    override var resultType: CheckingType { kind }
    override var replacementString: String? { new }
    override var alternativeStrings: [String]? { kind == .correction ? others : nil }
    override var told: String { new }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSSubstitutionCheckingResult(r, kind, new, others) }
}
final class NSSpellCheckingResult: FoundResult, @unchecked Sendable {
    override var resultType: CheckingType { .spelling }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSSpellCheckingResult(r) }
}
final class NSGrammarCheckingResult: FoundResult, @unchecked Sendable {
    let all: [[String: Any]]
    init(_ r: NSRange, _ d: [[String: Any]]) { all = d; super.init(r) }
    required init?(coder: NSCoder) { nil }
    override var resultType: CheckingType { .grammar }
    override var grammarDetails: [[String: Any]]? { all }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSGrammarCheckingResult(r, all) }
}
final class NSOrthographyCheckingResult: FoundResult, @unchecked Sendable {
    let written: NSOrthography
    init(_ r: NSRange, _ o: NSOrthography) { written = o; super.init(r) }
    required init?(coder: NSCoder) { nil }
    override var resultType: CheckingType { .orthography }
    override var orthography: NSOrthography? { written }
    override func moved(_ r: NSRange) -> NSTextCheckingResult { NSOrthographyCheckingResult(r, written) }
}

extension NSTextCheckingResult {
    public class func orthographyCheckingResult(range r: NSRange, orthography o: NSOrthography) -> NSTextCheckingResult { NSOrthographyCheckingResult(r, o) }
    public class func spellCheckingResult(range r: NSRange) -> NSTextCheckingResult { NSSpellCheckingResult(r) }
    public class func grammarCheckingResult(range r: NSRange, details d: [[String: Any]]) -> NSTextCheckingResult { NSGrammarCheckingResult(r, d) }
    public class func dateCheckingResult(range r: NSRange, date d: Date) -> NSTextCheckingResult { NSDateCheckingResult(r, d) }
    public class func dateCheckingResult(range r: NSRange, date d: Date, timeZone z: TimeZone, duration s: TimeInterval) -> NSTextCheckingResult { NSDateCheckingResult(r, d, s, z) }
    public class func addressCheckingResult(range r: NSRange, components c: [NSTextCheckingKey: String]) -> NSTextCheckingResult { NSAddressCheckingResult(r, c) }
    public class func linkCheckingResult(range r: NSRange, url u: URL) -> NSTextCheckingResult { NSLinkCheckingResult(r, u) }
    public class func quoteCheckingResult(range r: NSRange, replacementString s: String) -> NSTextCheckingResult { NSSubstitutionCheckingResult(r, .quote, s) }
    public class func dashCheckingResult(range r: NSRange, replacementString s: String) -> NSTextCheckingResult { NSSubstitutionCheckingResult(r, .dash, s) }
    public class func replacementCheckingResult(range r: NSRange, replacementString s: String) -> NSTextCheckingResult { NSSubstitutionCheckingResult(r, .replacement, s) }
    public class func correctionCheckingResult(range r: NSRange, replacementString s: String) -> NSTextCheckingResult { NSSubstitutionCheckingResult(r, .correction, s) }
    public class func correctionCheckingResult(range r: NSRange, replacementString s: String, alternativeStrings a: [String]) -> NSTextCheckingResult { NSSubstitutionCheckingResult(r, .correction, s, a) }
    public class func phoneNumberCheckingResult(range r: NSRange, phoneNumber n: String) -> NSTextCheckingResult { NSPhoneNumberCheckingResult(r, n) }
    public class func transitInformationCheckingResult(range r: NSRange, components c: [NSTextCheckingKey: String]) -> NSTextCheckingResult { NSTransitInformationCheckingResult(r, c) }
}
