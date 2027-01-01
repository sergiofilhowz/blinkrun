// The name of a person in its parts, and how it is written: the given name first, or last where the parts are of Chinese, Japanese or Korean.

public struct PersonNameComponents: Hashable, Codable, Sendable, CustomStringConvertible {
    public var namePrefix: String?, givenName: String?, middleName: String?, familyName: String?, nameSuffix: String?, nickname: String?
    private var own: [PersonNameComponents] = []
    public var phoneticRepresentation: PersonNameComponents? { get { own.first } set { own = newValue.map { [$0] } ?? [] } }
    public init() {}
    public init(namePrefix: String? = nil, givenName: String? = nil, middleName: String? = nil, familyName: String? = nil, nameSuffix: String? = nil, nickname: String? = nil, phoneticRepresentation: PersonNameComponents? = nil) {
        (self.namePrefix, self.givenName, self.middleName, self.familyName, self.nameSuffix, self.nickname) = (namePrefix, givenName, middleName, familyName, nameSuffix, nickname)
        own = phoneticRepresentation.map { [$0] } ?? []
    }
    public init(_ s: String) throws { guard let c = PersonNameComponentsFormatter().personNameComponents(from: s) else { throw CocoaError(.formatting) }; self = c }
    public var description: String { [("namePrefix", namePrefix), ("givenName", givenName), ("middleName", middleName), ("familyName", familyName), ("nameSuffix", nameSuffix), ("nickname", nickname)].compactMap { k, v in v.map { "\(k): \($0)" } }.joined(separator: " ") }
    public func formatted() -> String { PersonNameComponentsFormatter.localizedString(from: self, style: .default) }
    public func formatted<S: Foundation.FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == PersonNameComponents { s.format(self) }
    public struct FormatStyle: Foundation.FormatStyle, Sendable {
        public enum Style: String, Codable, Sendable { case short, medium, long, abbreviated }
        public var style: Style, locale: Locale
        public init(style: Style = .medium, locale: Locale = .autoupdatingCurrent) { (self.style, self.locale) = (style, locale) }
        public func locale(_ l: Locale) -> Self { Self(style: style, locale: l) }
        public func format(_ c: PersonNameComponents) -> String { let f = PersonNameComponentsFormatter(); f.style = switch style { case .short: .short; case .medium: .medium; case .long: .long; case .abbreviated: .abbreviated }; return f.string(from: c) }
    }
}
extension FormatStyle where Self == PersonNameComponents.FormatStyle { public static func name(style: PersonNameComponents.FormatStyle.Style) -> Self { Self(style: style) } }

open class PersonNameComponentsFormatter: Formatter, @unchecked Sendable {
    public enum Style: Int, Sendable { case `default`, short, medium, long, abbreviated }
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let phonetic = Options(rawValue: 2) }
    open var style = Style.default, isPhonetic = false, locale: Locale! = Locale.current
    open class func localizedString(from c: PersonNameComponents, style: Style, options: Options = []) -> String { let f = PersonNameComponentsFormatter(); (f.style, f.isPhonetic) = (style, options.contains(.phonetic)); return f.string(from: c) }
    private static func isEastern(_ s: String) -> Bool { s.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) || (0x3400...0x9FFF).contains($0.value) || (0xAC00...0xD7AF).contains($0.value) } }
    open func string(from given: PersonNameComponents) -> String {
        let c = isPhonetic ? given.phoneticRepresentation ?? given : given, eastern = Self.isEastern((c.givenName ?? "") + (c.familyName ?? ""))
        func line(_ p: [String?]) -> String { p.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: eastern ? "" : " ") }
        switch style {
        case .abbreviated:
            if eastern { return c.familyName ?? c.givenName ?? "" }
            return [c.givenName, c.familyName].compactMap { $0?.first.map { String($0).uppercased() } }.joined()
        case .short: return c.nickname ?? (eastern ? line([c.familyName, c.givenName]) : c.givenName ?? c.familyName ?? "")
        case .long: return eastern ? line([c.familyName, c.givenName]) : line([c.namePrefix, c.givenName, c.middleName, c.familyName, c.nameSuffix])
        default: return eastern ? line([c.familyName, c.givenName]) : line([c.givenName, c.familyName])
        }
    }
    open override func string(for o: Any?) -> String? { (o as? PersonNameComponents).map { string(from: $0) } }
    /// Known words before and after it; the first of the rest is the given name, the last is the family's.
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
