// The name of a person in its parts, and how it is written: the given name first, or last where the language or the parts are of those that say the family first.

public struct PersonNameComponents: Hashable, Codable, Sendable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var namePrefix: String?, givenName: String?, middleName: String?, familyName: String?, nameSuffix: String?, nickname: String?
    private var own: [PersonNameComponents] = []
    public var phoneticRepresentation: PersonNameComponents? { get { own.first } set { own = newValue.map { [$0] } ?? [] } }
    private enum CodingKeys: CodingKey { case namePrefix, givenName, middleName, familyName, nameSuffix, nickname, phoneticRepresentation }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        func part(_ k: CodingKeys) throws -> String? { try c.decodeIfPresent(String.self, forKey: k) }
        self.init(namePrefix: try part(.namePrefix), givenName: try part(.givenName), middleName: try part(.middleName), familyName: try part(.familyName), nameSuffix: try part(.nameSuffix), nickname: try part(.nickname), phoneticRepresentation: try c.decodeIfPresent(Self.self, forKey: .phoneticRepresentation))
    }
    public func encode(to e: any Encoder) throws {
        var c = e.container(keyedBy: CodingKeys.self)
        for (k, v) in [(CodingKeys.namePrefix, namePrefix), (.givenName, givenName), (.middleName, middleName), (.familyName, familyName), (.nameSuffix, nameSuffix), (.nickname, nickname)] { try c.encodeIfPresent(v, forKey: k) }
        try c.encodeIfPresent(phoneticRepresentation, forKey: .phoneticRepresentation)
    }
    public init() {}
    public init(namePrefix: String? = nil, givenName: String? = nil, middleName: String? = nil, familyName: String? = nil, nameSuffix: String? = nil, nickname: String? = nil, phoneticRepresentation: PersonNameComponents? = nil) {
        (self.namePrefix, self.givenName, self.middleName, self.familyName, self.nameSuffix, self.nickname) = (namePrefix, givenName, middleName, familyName, nameSuffix, nickname)
        own = phoneticRepresentation.map { [$0] } ?? []
    }
    public init(_ s: String) throws { guard let c = PersonNameComponentsFormatter().personNameComponents(from: s) else { throw CocoaError(.formatting) }; self = c }
    public var description: String { [("namePrefix", namePrefix), ("givenName", givenName), ("middleName", middleName), ("familyName", familyName), ("nameSuffix", nameSuffix), ("nickname", nickname)].compactMap { k, v in v.map { "\(k): \($0)" } }.joined(separator: " ") }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: [("namePrefix", namePrefix), ("givenName", givenName), ("middleName", middleName), ("familyName", familyName), ("nameSuffix", nameSuffix), ("nickname", nickname)].compactMap { k, v in v.map { (k, $0) } }, displayStyle: .struct) }
    public func formatted() -> String { PersonNameComponentsFormatter.localizedString(from: self, style: .default) }
    public func formatted<S: Foundation.FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == PersonNameComponents { s.format(self) }
    /// Takes a name apart as PersonNameComponentsFormatter does.
    public struct ParseStrategy: Foundation.ParseStrategy, Sendable {
        public init() {}
        public func parse(_ s: String) throws -> PersonNameComponents { try PersonNameComponents(s) }
    }
    public init<S: Foundation.ParseStrategy>(_ v: S.ParseInput, strategy: S) throws where S.ParseOutput == PersonNameComponents { self = try strategy.parse(v) }
    public struct FormatStyle: ParseableFormatStyle, Sendable {
        public var parseStrategy: ParseStrategy { ParseStrategy() }
        public enum Style: Int, Codable, Sendable { case short = 1, medium, long, abbreviated }
        public var style: Style, locale: Locale
        public init(style: Style = .medium, locale: Locale = .autoupdatingCurrent) { (self.style, self.locale) = (style, locale) }
        public func locale(_ l: Locale) -> Self { Self(style: style, locale: l) }
        var writer: PersonNameComponentsFormatter { let f = PersonNameComponentsFormatter(); f.locale = locale; f.style = switch style { case .short: .short; case .medium: .medium; case .long: .long; case .abbreviated: .abbreviated }; return f }
        public func format(_ c: PersonNameComponents) -> String { writer.string(from: c) }
    }
}
/// The parts of a name, as Objective-C keeps them
open class NSPersonNameComponents: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    fileprivate var held = PersonNameComponents()
    public override init() {}
    init(_ c: PersonNameComponents) { held = c }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) {
        func part(_ k: String) -> String? { c.decodeObject(forKey: "NS." + k) as? String }
        held = PersonNameComponents(namePrefix: part("namePrefix"), givenName: part("givenName"), middleName: part("middleName"), familyName: part("familyName"), nameSuffix: part("nameSuffix"), nickname: part("nickname"), phoneticRepresentation: (c.decodeObject(forKey: "NS.phoneticRepresentation") as? NSPersonNameComponents)?.held)
    }
    open func encode(with c: NSCoder) {
        for (k, x) in [("namePrefix", namePrefix), ("givenName", givenName), ("middleName", middleName), ("familyName", familyName), ("nameSuffix", nameSuffix), ("nickname", nickname)] { c.encode(x, forKey: "NS." + k) }
        c.encode(held.phoneticRepresentation.map(NSPersonNameComponents.init), forKey: "NS.phoneticRepresentation")
    }
    open var namePrefix: String? { get { held.namePrefix } set { held.namePrefix = newValue } }
    open var givenName: String? { get { held.givenName } set { held.givenName = newValue } }
    open var middleName: String? { get { held.middleName } set { held.middleName = newValue } }
    open var familyName: String? { get { held.familyName } set { held.familyName = newValue } }
    open var nameSuffix: String? { get { held.nameSuffix } set { held.nameSuffix = newValue } }
    open var nickname: String? { get { held.nickname } set { held.nickname = newValue } }
    open var phoneticRepresentation: PersonNameComponents? { get { held.phoneticRepresentation } set { held.phoneticRepresentation = newValue } }
    public func copy(with zone: NSZone? = nil) -> Any { NSPersonNameComponents(held) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSPersonNameComponents)?.held == held }
    open override var hash: Int { held.hashValue }
    open override var description: String {
        func part(_ n: String, _ v: Any?) -> String { "\(n) = \(v.map { "\($0)" } ?? "(null)")" }
        return super.description + " {\([part("givenName", givenName), part("familyName", familyName), part("middleName", middleName), part("namePrefix", namePrefix), part("nameSuffix", nameSuffix), part("nickname", nickname)].joined(separator: ", ")) \(part("phoneticRepresentation", phoneticRepresentation)) }"
    }
}
extension PersonNameComponents: ObjectBridged { public func _bridgeToObjectiveC() -> NSPersonNameComponents { NSPersonNameComponents(self) }; public static func from(_ o: NSPersonNameComponents) -> PersonNameComponents? { o.held } }
extension FormatStyle where Self == PersonNameComponents.FormatStyle { public static func name(style: PersonNameComponents.FormatStyle.Style) -> Self { Self(style: style) } }

open class PersonNameComponentsFormatter: Formatter, @unchecked Sendable {
    public enum Style: Int, Sendable { case `default`, short, medium, long, abbreviated }
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let phonetic = Options(rawValue: 2) }
    open var style = Style.default, isPhonetic = false, locale: Locale! = Locale.current
    open class func localizedString(from c: PersonNameComponents, style: Style, options: Options = []) -> String { let f = PersonNameComponentsFormatter(); (f.style, f.isPhonetic) = (style, options.contains(.phonetic)); return f.string(from: c) }
    private static func has(_ s: String, _ r: [ClosedRange<UInt32>]) -> Bool { s.unicodeScalars.contains { c in r.contains { $0.contains(c.value) } } }
    open func string(from given: PersonNameComponents) -> String { string(from: given, marks: false) }
    /// With what each piece of it is, under `NSPersonNameComponentKey`
    open func annotatedString(from given: PersonNameComponents) -> NSAttributedString {
        let keys = [NSPersonNameComponentGivenName, NSPersonNameComponentFamilyName, NSPersonNameComponentMiddleName, NSPersonNameComponentPrefix, NSPersonNameComponentSuffix, NSPersonNameComponentNickname, NSPersonNameComponentDelimiter]
        let out = NSMutableAttributedString()
        var open: [Int] = []
        for c in string(from: given, marks: true).unicodeScalars {
            switch c.value {
            case 0x10F000..<0x10F040: open.append(Int(c.value) - 0x10F000 - Mark.names)
            case 0x10FFFD: open.removeLast()
            default: out.append(NSAttributedString(string: String(Character(c)), attributes: open.last.flatMap { keys.indices.contains($0) ? [NSAttributedString.Key(NSPersonNameComponentKey): keys[$0]] : nil }))
            }
        }
        return NSAttributedString(attributedString: out)
    }
    /// `marks` say which part of a name each piece is.
    final func string(from given: PersonNameComponents, marks: Bool) -> String {
        var c = isPhonetic ? given.phoneticRepresentation ?? given : given, all = (c.givenName ?? "") + (c.familyName ?? "")
        let hangul = Self.has(all, [0xAC00...0xD7AF]), eastern = hangul || Self.has(all, [0x3040...0x30FF, 0x3400...0x9FFF])
        // Where the family comes first, it does so for everyone's name.
        let last = eastern || ["hu", "vi", "ja", "ko", "zh", "yue"].contains((locale ?? .current).language.languageCode?.identifier ?? "")
        // First letters are taken before the marks are there.
        if style == .abbreviated, !eastern {
            func first(_ s: String?) -> String? { s?.first.map { String($0).uppercased() } }
            if Self.has(all, [0x600...0x6FF]) { if c.givenName != nil { c.familyName = nil }; c.givenName = c.givenName.map { String($0.prefix(1)) }; c.familyName = c.familyName.map { String($0.prefix(1)) } } else { (c.givenName, c.familyName) = (first(c.givenName), first(c.familyName)) }
        }
        if marks { (c.givenName, c.familyName, c.middleName, c.namePrefix, c.nameSuffix, c.nickname) = (c.givenName?.marked(24), c.familyName?.marked(25), c.middleName?.marked(26), c.namePrefix?.marked(27), c.nameSuffix?.marked(28), c.nickname?.marked(29)) }
        func line(_ p: [String?], _ gap: String = " ") -> String { let gap = marks ? gap.marked(30) : gap; return p.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: gap) }
        let name = line(last ? [c.familyName, c.givenName] : [c.givenName, c.familyName], eastern ? "" : " ")
        switch style {
        case .abbreviated:
            // No first letters in Chinese, Japanese and Korean: the family's name, or Korean's given one. Arabic's letters would join, so there is one.
            if eastern { return (hangul ? c.givenName ?? c.familyName : c.familyName ?? c.givenName) ?? "" }
            return line(last ? [c.familyName, c.givenName] : [c.givenName, c.familyName], "")
        case .short: return c.nickname ?? (eastern ? name : c.givenName ?? c.familyName ?? "")
        case .long: return line([c.namePrefix] + (eastern ? [name] : last ? [c.familyName, c.givenName, c.middleName] : [c.givenName, c.middleName, c.familyName]) + [c.nameSuffix])
        default: return name
        }
    }
    open override func string(for o: Any?) -> String? { (o as? PersonNameComponents).map { string(from: $0) } }
    /// Known words before and after it; the first of the rest is the given name, the last is the family's.
    open override func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool {
        guard let n = personNameComponents(from: s) else { errorDescription?.pointee = "Person's name could not be detected" as NSString; return false }
        out?.pointee = n as NSPersonNameComponents
        return true
    }
    open func personNameComponents(from s: String) -> PersonNameComponents? {
        var words = s.split(whereSeparator: \.isWhitespace).map(String.init), c = PersonNameComponents()
        guard !words.isEmpty else { return nil }
        if let i = words.firstIndex(where: { $0.hasSuffix(",") }), i < words.count - 1, !["jr.", "sr.", "jr", "sr", "phd", "md", "ph.d.", "m.d.", "esq."].contains(words[i + 1].lowercased()) {
            // Smith, John
            let family = words[...i].joined(separator: " ").dropLast()
            words = Array(words[(i + 1)...]) + [String(family)]
        }
        if words.count > 1, ["dr", "dr.", "mr", "mr.", "mrs", "mrs.", "ms", "ms.", "miss", "prof", "prof.", "sir", "rev", "rev."].contains(words[0].lowercased()) { c.namePrefix = words.removeFirst() }
        if words.count > 1, ["jr", "jr.", "sr", "sr.", "ii", "iii", "iv", "phd", "ph.d.", "md", "m.d.", "esq", "esq."].contains(words.last!.lowercased()) { c.nameSuffix = words.removeLast(); if words.last!.hasSuffix(",") { words[words.count - 1].removeLast() } }
        // Of four, two are of each: Juan Carlos García López. Apple guesses more of them by the language that they seem to be of.
        if words.count == 4 { (c.givenName, c.familyName) = (words[..<2].joined(separator: " "), words[2...].joined(separator: " ")); return c }
        c.givenName = words.removeFirst()
        if !words.isEmpty { c.familyName = words.removeLast() }
        if !words.isEmpty { c.middleName = words.joined(separator: " ") }
        return c
    }
}

public let NSPersonNameComponentKey = "NSPersonNameComponentKey", NSPersonNameComponentGivenName = "givenName", NSPersonNameComponentFamilyName = "familyName", NSPersonNameComponentMiddleName = "middleName"
public let NSPersonNameComponentPrefix = "namePrefix", NSPersonNameComponentSuffix = "nameSuffix", NSPersonNameComponentNickname = "nickname", NSPersonNameComponentDelimiter = "delimiter"
