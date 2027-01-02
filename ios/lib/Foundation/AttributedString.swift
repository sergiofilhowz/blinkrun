// AttributedString: a text of which each stretch has values under keys that are types.

public protocol AttributedStringKey: SendableMetatype {
    associatedtype Value: Hashable
    static var name: String { get }
    static var inheritedByAddedText: Bool { get }
    static var runBoundaries: AttributedString.AttributeRunBoundaries? { get }
    static var invalidationConditions: Set<AttributedString.AttributeInvalidationCondition>? { get }
}
extension AttributedStringKey { public var description: String { Self.name }; public static var inheritedByAddedText: Bool { true } }
public protocol ObjectiveCConvertibleAttributedStringKey: AttributedStringKey { associatedtype ObjectiveCValue: NSObject; static func objectiveCValue(for v: Value) throws -> ObjectiveCValue; static func value(for o: ObjectiveCValue) throws -> Value }
public protocol EncodableAttributedStringKey: AttributedStringKey { static func encode(_ v: Value, to e: any Encoder) throws }
public protocol DecodableAttributedStringKey: AttributedStringKey { static func decode(from d: any Decoder) throws -> Value }
public typealias CodableAttributedStringKey = EncodableAttributedStringKey & DecodableAttributedStringKey
extension EncodableAttributedStringKey where Value: Encodable { public static func encode(_ v: Value, to e: any Encoder) throws { try v.encode(to: e) } }
extension DecodableAttributedStringKey where Value: Decodable { public static func decode(from d: any Decoder) throws -> Value { try Value(from: d) } }

public protocol AttributeScope: DecodingConfigurationProviding, EncodingConfigurationProviding, SendableMetatype { static func _has(_ name: String) -> Bool; static var decodingConfiguration: AttributeScopeCodableConfiguration { get }; static var encodingConfiguration: AttributeScopeCodableConfiguration { get } }
/// What an app puts in a scope of its own the types of its fields say; there is never a value to look into.
extension AttributeScope {
    public static func _has(_ name: String) -> Bool {
        _Shape.of(Self.self).fields.contains { f in (f.type as? any AttributedStringKey.Type)?.name == name || (f.type as? any AttributeScope.Type)?._has(name) == true }
    }
}
/// Only its type is ever used: a path through it names a key.
@dynamicMemberLookup public enum AttributeDynamicLookup { public subscript<T: AttributedStringKey>(_: T.Type) -> T { get { unready("a value of AttributeDynamicLookup") } } }
public enum AttributeScopes {}
extension AttributeScopes {
    public var foundation: FoundationAttributes.Type { FoundationAttributes.self }
    public struct FoundationAttributes: AttributeScope {
        public enum LinkAttribute: CodableAttributedStringKey { public typealias Value = URL; public static let name = "NSLink" }
        public enum InlinePresentationIntentAttribute: CodableAttributedStringKey { public typealias Value = InlinePresentationIntent; public static let name = "NSInlinePresentationIntent" }
        public enum PresentationIntentAttribute: CodableAttributedStringKey { public typealias Value = PresentationIntent; public static let name = "NSPresentationIntent" }
        public enum LanguageIdentifierAttribute: CodableAttributedStringKey { public typealias Value = String; public static let name = "NSLanguage" }
        public enum AlternateDescriptionAttribute: CodableAttributedStringKey { public typealias Value = String; public static let name = "NSAlternateDescription" }
        public enum ImageURLAttribute: CodableAttributedStringKey { public typealias Value = URL; public static let name = "NSImageURL" }
        public enum ListItemDelimiterAttribute: AttributedStringKey { public typealias Value = Character; public static let name = "NSListItemDelimiter" }
        public enum ReplacementIndexAttribute: CodableAttributedStringKey { public typealias Value = Int; public static let name = "NSReplacementIndex" }
        public enum PersonNameComponentAttribute: CodableAttributedStringKey { public enum Component: String, Codable, Sendable { case givenName, familyName, middleName, namePrefix, nameSuffix, nickname, delimiter }; public typealias Value = Component; public static let name = "NSPersonNameComponentKey" }
        public let personNameComponent: PersonNameComponentAttribute, dateField: DateFieldAttribute, durationField: DurationFieldAttribute, measurement: MeasurementAttribute, byteCount: ByteCountAttribute, numberFormat: NumberFormatAttributes
        public enum MarkdownSourcePositionAttribute: CodableAttributedStringKey { public typealias Value = AttributedString.MarkdownSourcePosition; public static let name = "NSMarkdownSourcePosition" }
        public let listItemDelimiter: ListItemDelimiterAttribute, markdownSourcePosition: MarkdownSourcePositionAttribute, localizedStringArgumentAttributes: LocalizedStringArgumentAttributes
        public let inflect: InflectionRuleAttribute, morphology: MorphologyAttribute, inflectionAlternative: InflectionAlternativeAttribute, agreeWithArgument: AgreementArgumentAttribute, agreeWithConcept: AgreementConceptAttribute, referentConcept: ReferentConceptAttribute
        public let link: LinkAttribute, inlinePresentationIntent: InlinePresentationIntentAttribute, presentationIntent: PresentationIntentAttribute, languageIdentifier: LanguageIdentifierAttribute, alternateDescription: AlternateDescriptionAttribute, imageURL: ImageURLAttribute, replacementIndex: ReplacementIndexAttribute
    }
}
extension AttributeDynamicLookup { public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.FoundationAttributes, T>) -> T { self[T.self] } }

public struct InlinePresentationIntent: OptionSet, Hashable, Codable, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let emphasized = Self(rawValue: 1), stronglyEmphasized = Self(rawValue: 2), code = Self(rawValue: 4), strikethrough = Self(rawValue: 32), softBreak = Self(rawValue: 64), lineBreak = Self(rawValue: 128), inlineHTML = Self(rawValue: 256), blockHTML = Self(rawValue: 512)
}
/// As a list: its name, then what goes with it.
extension PresentationIntent.Kind {
    public func encode(to e: any Encoder) throws {
        var all = e.unkeyedContainer()
        func put(_ name: String, _ n: Int) throws { try all.encode(name); try all.encode(n) }
        switch self {
        case .paragraph: try all.encode("paragraph")
        case let .header(n): try put("header", n)
        case .orderedList: try all.encode("orderedList")
        case .unorderedList: try all.encode("unorderedList")
        case let .listItem(n): try put("listItem", n)
        case let .codeBlock(h): try all.encode("codeBlock"); try all.encode(h)
        case .blockQuote: try all.encode("blockQuote")
        case .thematicBreak: try all.encode("thematicBreak")
        case let .table(c): try all.encode("table"); try all.encode(c)
        case .tableHeaderRow: try all.encode("tableHeaderRow")
        case let .tableRow(n): try put("tableRow", n)
        case let .tableCell(n): try put("tableCell", n)
        }
    }
    public init(from d: any Decoder) throws {
        var all = try d.unkeyedContainer()
        let name = try all.decode(String.self)
        switch name {
        case "paragraph": self = .paragraph
        case "header": self = .header(level: try all.decode(Int.self))
        case "orderedList": self = .orderedList
        case "unorderedList": self = .unorderedList
        case "listItem": self = .listItem(ordinal: try all.decode(Int.self))
        case "codeBlock": self = .codeBlock(languageHint: try all.decode(String?.self))
        case "blockQuote": self = .blockQuote
        case "thematicBreak": self = .thematicBreak
        case "table": self = .table(columns: try all.decode([PresentationIntent.TableColumn].self))
        case "tableHeaderRow": self = .tableHeaderRow
        case "tableRow": self = .tableRow(rowIndex: try all.decode(Int.self))
        case "tableCell": self = .tableCell(columnIndex: try all.decode(Int.self))
        default: throw DecodingError.dataCorruptedError(in: all, debugDescription: "Unknown presentation intent kind \(name)")
        }
    }
}
/// What block of a page a stretch is in, from the inside out.
public struct PresentationIntent: Hashable, Codable, Sendable, CustomDebugStringConvertible {
    public struct TableColumn: Hashable, Codable, Sendable { public enum Alignment: Int, Codable, Sendable { case left, center, right }; public var alignment: Alignment; public init(alignment: Alignment) { self.alignment = alignment } }
    public enum Kind: Hashable, Codable, Sendable, CustomDebugStringConvertible {
        case paragraph, header(level: Int), orderedList, unorderedList, listItem(ordinal: Int), codeBlock(languageHint: String?), blockQuote, thematicBreak, table(columns: [TableColumn]), tableHeaderRow, tableRow(rowIndex: Int), tableCell(columnIndex: Int)
        public var debugDescription: String {
            switch self {
            case .paragraph: return "paragraph"
            case let .header(n): return "header \(n)"
            case .orderedList: return "orderedList"
            case .unorderedList: return "unorderedList"
            case let .listItem(n): return "listItem \(n)"
            case let .codeBlock(h): return "codeBlock '\(h ?? "<none>")'"
            case .blockQuote: return "blockQuote"
            case .thematicBreak: return "thematicBreak"
            case let .table(c): return "table \(c)"
            case .tableHeaderRow: return "tableHeaderRow"
            case let .tableRow(n): return "tableRow \(n)"
            case let .tableCell(n): return "tableCell \(n)"
            }
        }
    }
    public struct IntentType: Hashable, Codable, Sendable, CustomDebugStringConvertible {
        public var kind: Kind, identity: Int
        public init(kind: Kind, identity: Int) { (self.kind, self.identity) = (kind, identity) }
        public var debugDescription: String { "\(kind.debugDescription) (id \(identity))" }
    }
    public var components: [IntentType]
    public init(types: [IntentType]) { components = types }
    public init(_ k: Kind, identity: Int, parent: PresentationIntent? = nil) { components = [IntentType(kind: k, identity: identity)] + (parent?.components ?? []) }
    public var debugDescription: String { "[" + components.map { $0.debugDescription }.joined(separator: ", ") + "]" }
}

@dynamicMemberLookup public struct AttributeContainer: Hashable, @unchecked Sendable, CustomStringConvertible {
    var all: [String: AnyHashable] = [:]
    public init() {}
    public subscript<K: AttributedStringKey>(_: K.Type) -> K.Value? { get { all[K.name]?.base as? K.Value } set { Bound.know(K.self); all[K.name] = newValue.map { AnyHashable($0) } } }
    public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> K.Value? { get { self[K.self] } set { self[K.self] = newValue } }
    public subscript<S: AttributeScope>(dynamicMember path: KeyPath<AttributeScopes, S.Type>) -> ScopedAttributeContainer<S> { get { ScopedAttributeContainer(held: self) } set { self = newValue.held } }
    public static subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> Builder<K> { Builder(held: AttributeContainer()) }
    public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> Builder<K> { Builder(held: self) }
    public struct Builder<K: AttributedStringKey>: Sendable { let held: AttributeContainer; public func callAsFunction(_ v: K.Value) -> AttributeContainer { var c = held; c[K.self] = v; return c } }
    public mutating func merge(_ o: AttributeContainer, mergePolicy p: AttributedString.AttributeMergePolicy = .keepNew) { all.merge(o.all) { p == .keepNew ? $1 : $0 } }
    public func merging(_ o: AttributeContainer, mergePolicy p: AttributedString.AttributeMergePolicy = .keepNew) -> AttributeContainer { var c = self; c.merge(o, mergePolicy: p); return c }
    public init(_ d: [NSAttributedString.Key: Any]) { for (k, v) in d {
            // These two are written in more than one way.
            if k.rawValue == AttributeScopes.FoundationAttributes.LinkAttribute.name { if let u = v as? URL ?? (v as? String ?? (v as? NSString).map { $0 as String }).flatMap({ URL(string: $0) }) { all[k.rawValue] = AnyHashable(u) }; continue }
            if k.rawValue == AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.name, let n = v as? NSNumber { all[k.rawValue] = AnyHashable(InlinePresentationIntent(rawValue: n.uintValue)); continue }
            if let h = AttributeContainer.value(v) { all[k.rawValue] = h }
        } }
    fileprivate static func value(_ v: Any) -> AnyHashable? { ((v as? NSObject).map(unboxed) as? AnyHashable) ?? (v as? AnyHashable) ?? (v as? NSObject).map { AnyHashable($0) } }
    /// Those of its attributes that a scope has.
    @_spi(Modules) public func within<S: AttributeScope>(_: S.Type) -> Self { var c = self; c.all = all.filter { S._has($0.key) }; return c }
    public var description: String { "{\n" + all.sorted { $0.key < $1.key }.map { "\t\($0.key) = \($0.value.base)\n" }.joined() + "}" }
}
@dynamicMemberLookup public struct ScopedAttributeContainer<S: AttributeScope>: @unchecked Sendable {
    var held: AttributeContainer
    public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<S, K>) -> K.Value? { get { held[K.self] } set { held[K.self] = newValue } }
}
extension Dictionary where Key == NSAttributedString.Key, Value == Any { public init(_ c: AttributeContainer) { self = Dictionary(uniqueKeysWithValues: c.all.map { (NSAttributedString.Key($0.key), ($0.value.base as? InlinePresentationIntent).map { NSNumber(value: $0.rawValue) } ?? $0.value.base) }) } }

/// Whose attributes may be set: a text's, a part's, or those of several parts together
public protocol AttributedStringAttributeMutation {
    mutating func setAttributes(_ a: AttributeContainer)
    mutating func mergeAttributes(_ a: AttributeContainer, mergePolicy: AttributedString.AttributeMergePolicy)
    mutating func replaceAttributes(_ a: AttributeContainer, with b: AttributeContainer)
}
/// What AttributedString and a part of it both have.
@dynamicMemberLookup public protocol AttributedStringProtocol: AttributedStringAttributeMutation, Hashable, CustomStringConvertible, Sendable {
    var startIndex: AttributedString.Index { get }
    var endIndex: AttributedString.Index { get }
    var runs: AttributedString.Runs { get }
    var characters: AttributedString.CharacterView { get }
    var unicodeScalars: AttributedString.UnicodeScalarView { get }
    subscript<K: AttributedStringKey>(_: K.Type) -> K.Value? { get set }
    subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> K.Value? { get set }
}

@dynamicMemberLookup public struct AttributedString: AttributedStringProtocol, ExpressibleByStringLiteral {
    public struct Index: Comparable, Hashable, Sendable { let at: Int; public static func < (a: Self, b: Self) -> Bool { a.at < b.at } }
    public enum AttributeMergePolicy: Sendable { case keepNew, keepCurrent }
    /// Each stretch from where it starts, in bytes, to the next one or the end. Two next to each other are never the same.
    var text: String, parts: [Part]
    struct Part: Hashable, Sendable { var start: Int, look: AttributeContainer }
    /// Parts that somebody wants to find again, by who asked last. Another text that is put in its place knows nothing of them.
    var followed: [[Range<Int>]] = []
    /// Words that were just put into a text, until those that go with a number are bent: one doesn't change them.
    var given: [Range<Int>] = []

    public init() { (text, parts) = ("", []) }
    public init(_ s: String, attributes a: AttributeContainer = .init()) { text = s; text.makeContiguousUTF8(); parts = s.isEmpty ? [] : [Part(start: 0, look: a)] }
    public init(_ s: Substring, attributes a: AttributeContainer = .init()) { self.init(String(s), attributes: a) }
    public init<S: Sequence>(_ s: S, attributes a: AttributeContainer = .init()) where S.Element == Character { self.init(String(s), attributes: a) }
    public init(_ s: AttributedSubstring) { self = s.whole.cut(s.range) }
    public init(stringLiteral s: String) { self.init(s) }
    /// With only what a scope has names for.
    public init<S: AttributeScope>(_ t: NSAttributedString, including scope: KeyPath<AttributeScopes, S.Type>) throws { try self.init(t, including: S.self) }
    public init<S: AttributeScope>(_ t: NSAttributedString, including scope: S.Type) throws {
        self.init(t)
        look(0..<text.utf8.count) { $0.all = $0.all.filter { S._has($0.key) } }
    }
    public init(_ t: NSAttributedString) {
        self.init()
        let s = t.string
        text = s
        var u = 0, i = s.startIndex
        t.enumerateAttributes(in: NSRange(location: 0, length: t.length)) { a, r, _ in
            _ = u
            let look = AttributeContainer(a)
            if parts.last?.look != look { parts.append(Part(start: s.utf8.distance(from: s.startIndex, to: i), look: look)) }
            i = s.utf16.index(i, offsetBy: r.length); u = NSMaxRange(r)
        }
    }
    public static func == (a: Self, b: Self) -> Bool { a.text == b.text && a.parts == b.parts }
    public func hash(into h: inout Hasher) { h.combine(text); h.combine(parts) }
    public var description: String { parts.indices.map { i in words(parts[i].start, end(i)) + " " + parts[i].look.description }.joined(separator: "\n") }

    private var count: Int { text.utf8.count }
    func end(_ i: Int) -> Int { i + 1 < parts.count ? parts[i + 1].start : count }
    func place(_ i: Int) -> String.Index { text.utf8.index(text.startIndex, offsetBy: i) }
    func words(_ a: Int, _ z: Int) -> String { String(text[place(a)..<place(z)]) }
    func part(_ at: Int) -> Int {
        var (low, high) = (0, parts.count - 1)
        while low < high { let m = (low + high + 1) / 2; if parts[m].start <= at { low = m } else { high = m - 1 } }
        return low
    }
    public var startIndex: Index { Index(at: 0) }
    public var endIndex: Index { Index(at: count) }

    func cut(_ r: Range<Int>) -> AttributedString {
        var out = AttributedString()
        guard !r.isEmpty else { return out }
        out.text = words(r.lowerBound, r.upperBound)
        for i in part(r.lowerBound)..<parts.count where parts[i].start < r.upperBound { out.parts.append(Part(start: max(0, parts[i].start - r.lowerBound), look: parts[i].look)) }
        return out
    }
    mutating func replace(_ r: Range<Int>, _ s: AttributedString) {
        var out: [Part] = []
        func add(_ p: Part) { if out.last?.look != p.look { out.append(p) } }
        for (i, p) in parts.enumerated() where p.start < r.lowerBound { _ = i; add(p) }
        for p in s.parts { add(Part(start: p.start + r.lowerBound, look: p.look)) }
        let by = s.count - r.count
        follow(r, s.count)
        for i in parts.indices where end(i) > r.upperBound { add(Part(start: max(parts[i].start, r.upperBound) + by, look: parts[i].look)) }
        text.replaceSubrange(place(r.lowerBound)..<place(r.upperBound), with: s.text)
        parts = out
    }
    /// The looks that the same words have elsewhere
    mutating func relook(_ r: Range<Int>, _ o: AttributedString) {
        guard !r.isEmpty else { return }
        var out: [Part] = []
        func add(_ start: Int, _ l: AttributeContainer) { if out.last?.look != l { out.append(Part(start: start, look: l)) } }
        for p in parts where p.start < r.lowerBound { add(p.start, p.look) }
        for i in o.part(r.lowerBound)..<o.parts.count where o.parts[i].start < r.upperBound { add(max(o.parts[i].start, r.lowerBound), o.parts[i].look) }
        for i in parts.indices where end(i) > r.upperBound { add(max(parts[i].start, r.upperBound), parts[i].look) }
        parts = out
    }
    /// Changes the looks from one place to another.
    mutating func look(_ r: Range<Int>, _ f: (inout AttributeContainer) -> Void) {
        guard !r.isEmpty else { return }
        var out: [Part] = []
        func add(_ s: Int, _ l: AttributeContainer) { if out.last?.look != l { out.append(Part(start: s, look: l)) } }
        for (i, p) in parts.enumerated() {
            let e = end(i)
            if e <= r.lowerBound || p.start >= r.upperBound { add(p.start, p.look); continue }
            if p.start < r.lowerBound { add(p.start, p.look) }
            var l = p.look
            f(&l)
            add(max(p.start, r.lowerBound), l)
            if e > r.upperBound { add(r.upperBound, p.look) }
        }
        parts = out
    }
    /// What all of a stretch has under a key, or nil.
    func value<K: AttributedStringKey>(_ r: Range<Int>, _: K.Type) -> K.Value? {
        guard !parts.isEmpty else { return nil }
        let first = parts[part(r.lowerBound)].look[K.self]
        guard first != nil else { return nil }
        for i in part(r.lowerBound)..<parts.count where parts[i].start < r.upperBound { if parts[i].look[K.self] != first { return nil } }
        return first
    }
    private var all: Range<Int> { 0..<count }

    public mutating func setAttributes(_ a: AttributeContainer) { look(all) { $0 = a } }
    public mutating func mergeAttributes(_ a: AttributeContainer, mergePolicy p: AttributeMergePolicy = .keepNew) { look(all) { $0.merge(a, mergePolicy: p) } }
    public mutating func replaceAttributes(_ a: AttributeContainer, with b: AttributeContainer) { look(all) { l in if a.all.allSatisfy({ l.all[$0.key] == $0.value }) { for k in a.all.keys { l.all[k] = nil }; l.merge(b) } } }
    public subscript<K: AttributedStringKey>(_: K.Type) -> K.Value? { get { value(all, K.self) } set { look(all) { $0[K.self] = newValue } } }
    public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> K.Value? { get { self[K.self] } set { self[K.self] = newValue } }
    public subscript<S: AttributeScope>(dynamicMember path: KeyPath<AttributeScopes, S.Type>) -> ScopedAttributeContainer<S> {
        get { ScopedAttributeContainer(held: parts.count == 1 ? parts[0].look : AttributeContainer()) }
        set { let n = newValue.held; look(all) { $0.merge(n) } }
    }
    func bounds<R: RangeExpression>(_ r: R) -> Range<Int> where R.Bound == Index { let c = r.relative(to: Places(count: count)); return c.lowerBound.at..<c.upperBound.at }
    public subscript<R: RangeExpression>(_ r: R) -> AttributedSubstring where R.Bound == Index {
        get { AttributedSubstring(whole: self, range: bounds(r)) }
        set {
            let b = bounds(r), n = newValue.whole
            if newValue.range == b, n.text == text { return relook(b, n) }
            // It was changed in itself: what is followed there went along.
            let same = !followed.isEmpty && n.followed.count == followed.count && newValue.range.lowerBound == b.lowerBound && n.count - newValue.range.upperBound == count - b.upperBound
            if same, n.words(0, b.lowerBound) == words(0, b.lowerBound), n.words(newValue.range.upperBound, n.count) == words(b.upperBound, count) { self = n } else { replace(b, AttributedString(newValue)) }
        }
    }
    public mutating func append<S: AttributedStringProtocol>(_ s: S) { replace(count..<count, whole(s)) }
    public mutating func insert<S: AttributedStringProtocol>(_ s: S, at i: Index) { replace(i.at..<i.at, whole(s)) }
    public mutating func removeSubrange<R: RangeExpression>(_ r: R) where R.Bound == Index { replace(bounds(r), AttributedString()) }
    public mutating func replaceSubrange<R: RangeExpression, S: AttributedStringProtocol>(_ r: R, with s: S) where R.Bound == Index { replace(bounds(r), whole(s)) }
    private func whole<S: AttributedStringProtocol>(_ s: S) -> AttributedString { (s as? AttributedString) ?? (s as? AttributedSubstring).map { AttributedString($0) } ?? AttributedString(String(s.characters)) }
    public static func + (a: Self, b: Self) -> Self { var a = a; a.append(b); return a }
    public static func + <S: AttributedStringProtocol>(a: Self, b: S) -> Self { var a = a; a.append(b); return a }
    public static func += (a: inout Self, b: Self) { a.append(b) }
    public static func += <S: AttributedStringProtocol>(a: inout Self, b: S) { a.append(b) }

    /// Only so that `..<i` and `i...` can be made whole.
    struct Places: RandomAccessCollection {
        typealias Indices = DefaultIndices<Places>
        let count: Int
        var startIndex: Index { Index(at: 0) }
        var endIndex: Index { Index(at: count) }
        func index(after i: Index) -> Index { Index(at: i.at + 1) }
        func index(before i: Index) -> Index { Index(at: i.at - 1) }
        func index(_ i: Index, offsetBy n: Int) -> Index { Index(at: i.at + n) }
        func distance(from a: Index, to b: Index) -> Int { b.at - a.at }
        subscript(i: Index) -> Int { i.at }
    }

    // MARK: Views

    public var characters: CharacterView { get { CharacterView(whole: self, range: 0..<count) } set { self = newValue.whole } }
    public var unicodeScalars: UnicodeScalarView { get { UnicodeScalarView(whole: self, range: 0..<count) } set { self = newValue.whole } }
    public var utf8: UTF8View { UTF8View(whole: self, range: 0..<count) }
    public var utf16: UTF16View { UTF16View(whole: self, range: 0..<count) }
    public var runs: Runs { Runs(whole: self, range: 0..<count) }

    /// Words that come into it look as what they replace, or as what is before them. `range`: of a view, which grows with them.
    private mutating func put(_ new: String, _ r: Range<Index>, _ range: inout Range<Int>) {
        let look = parts.isEmpty ? AttributeContainer() : parts[part(r.isEmpty ? Swift.max(0, r.lowerBound.at - 1) : r.lowerBound.at)].look
        replace(r.lowerBound.at..<r.upperBound.at, AttributedString(new, attributes: look))
        range = range.lowerBound..<range.upperBound + new.utf8.count - (r.upperBound.at - r.lowerBound.at)
    }
    public struct CharacterView: BidirectionalCollection, RangeReplaceableCollection, Sendable {
        var whole: AttributedString, range: Range<Int>
        public init() { (whole, range) = (AttributedString(), 0..<0) }
        init(whole: AttributedString, range: Range<Int>) { (self.whole, self.range) = (whole, range) }
        public var startIndex: Index { Index(at: range.lowerBound) }
        public var endIndex: Index { Index(at: range.upperBound) }
        private func next(_ i: Int) -> Int { let s = whole.text; return s.utf8.distance(from: s.startIndex, to: s.index(after: whole.place(i))) }
        public func index(after i: Index) -> Index { Index(at: Swift.min(next(i.at), range.upperBound)) }
        public func index(before i: Index) -> Index { let s = whole.text; return Index(at: Swift.max(range.lowerBound, s.utf8.distance(from: s.startIndex, to: s.index(before: whole.place(i.at))))) }
        public subscript(i: Index) -> Character { get { whole.text[whole.place(i.at)] } set { replaceSubrange(i..<index(after: i), with: [newValue]) } }
        public mutating func replaceSubrange<C: Collection>(_ r: Range<Index>, with new: C) where C.Element == Character {
            whole.put(String(new), r, &range)
        }
    }
    public struct UnicodeScalarView: BidirectionalCollection, RangeReplaceableCollection, Sendable {
        var whole: AttributedString, range: Range<Int>
        public init() { (whole, range) = (AttributedString(), 0..<0) }
        init(whole: AttributedString, range: Range<Int>) { (self.whole, self.range) = (whole, range) }
        public var startIndex: Index { Index(at: range.lowerBound) }
        public var endIndex: Index { Index(at: range.upperBound) }
        public func index(after i: Index) -> Index { let u = whole.text.unicodeScalars; return Index(at: whole.text.utf8.distance(from: u.startIndex, to: u.index(after: whole.place(i.at)))) }
        public func index(before i: Index) -> Index { let u = whole.text.unicodeScalars; return Index(at: whole.text.utf8.distance(from: u.startIndex, to: u.index(before: whole.place(i.at)))) }
        public subscript(i: Index) -> UnicodeScalar { whole.text.unicodeScalars[whole.place(i.at)] }
        public mutating func replaceSubrange<C: Collection>(_ r: Range<Index>, with new: C) where C.Element == UnicodeScalar { whole.put(String(String.UnicodeScalarView(new)), r, &range) }
    }
    public struct UTF8View: BidirectionalCollection, Sendable {
        var whole: AttributedString, range: Range<Int>
        public var startIndex: Index { Index(at: range.lowerBound) }
        public var endIndex: Index { Index(at: range.upperBound) }
        public func index(after i: Index) -> Index { Index(at: i.at + 1) }
        public func index(before i: Index) -> Index { Index(at: i.at - 1) }
        public subscript(i: Index) -> UInt8 { whole.text.utf8[whole.place(i.at)] }
    }
    /// In the middle of a character of two units there is no place of its own: both are said to be where it starts.
    public struct UTF16View: BidirectionalCollection, Sendable {
        var whole: AttributedString, range: Range<Int>
        public var startIndex: Index { Index(at: range.lowerBound) }
        public var endIndex: Index { Index(at: range.upperBound) }
        public func index(after i: Index) -> Index { let u = whole.text.utf16, s = whole.text; return Index(at: s.utf8.distance(from: s.startIndex, to: u.index(after: whole.place(i.at)))) }
        public func index(before i: Index) -> Index { let u = whole.text.utf16, s = whole.text; return Index(at: s.utf8.distance(from: s.startIndex, to: u.index(before: whole.place(i.at)))) }
        public func index(_ i: Index, offsetBy n: Int) -> Index { let u = whole.text.utf16, s = whole.text; return Index(at: s.utf8.distance(from: s.startIndex, to: u.index(whole.place(i.at), offsetBy: n))) }
        public func distance(from a: Index, to b: Index) -> Int { whole.text.utf16.distance(from: whole.place(a.at), to: whole.place(b.at)) }
        public var count: Int { distance(from: startIndex, to: endIndex) }
        public subscript(i: Index) -> UInt16 { whole.text.utf16[whole.place(i.at)] }
    }

    public struct Runs: BidirectionalCollection, Equatable, Sendable, CustomStringConvertible {
        let whole: AttributedString, range: Range<Int>
        public struct Index: Comparable, Hashable, Sendable { let i: Int; public static func < (a: Self, b: Self) -> Bool { a.i < b.i } }
        public var startIndex: Index { Index(i: whole.parts.isEmpty || range.isEmpty ? 0 : whole.part(range.lowerBound)) }
        public var endIndex: Index { Index(i: whole.parts.isEmpty || range.isEmpty ? 0 : whole.part(range.upperBound - 1) + 1) }
        public func index(after i: Index) -> Index { Index(i: i.i + 1) }
        public func index(before i: Index) -> Index { Index(i: i.i - 1) }
        public func index(_ i: Index, offsetBy n: Int) -> Index { Index(i: i.i + n) }
        public func distance(from a: Index, to b: Index) -> Int { b.i - a.i }
        public var count: Int { endIndex.i - startIndex.i }
        public subscript(i: Index) -> Run { let p = whole.parts[i.i]; return Run(whole: whole, from: Swift.max(p.start, range.lowerBound), to: Swift.min(whole.end(i.i), range.upperBound), attributes: p.look) }
        public subscript(i: AttributedString.Index) -> Run { self[Index(i: whole.part(i.at))] }
        public static func == (a: Self, b: Self) -> Bool { a.count == b.count && zip(a, b).allSatisfy { $0 == $1 } }
        public var description: String { map { $0.description }.joined(separator: "\n") }
        /// Stretches by one key alone, or by several.
        private func by<V: Equatable>(_ f: (AttributeContainer) -> V) -> [(V, Range<AttributedString.Index>)] {
            var out: [(V, Range<AttributedString.Index>)] = []
            for r in self { let v = f(r.attributes); if let l = out.last, l.0 == v { out[out.count - 1].1 = l.1.lowerBound..<r.range.upperBound } else { out.append((v, r.range)) } }
            return out
        }
        public subscript<K: AttributedStringKey>(_: K.Type) -> [(K.Value?, Range<AttributedString.Index>)] { by { $0[K.self] } }
        public subscript<K: AttributedStringKey>(_ p: KeyPath<AttributeDynamicLookup, K>) -> [(K.Value?, Range<AttributedString.Index>)] { by { $0[K.self] } }
        public subscript<K: AttributedStringKey, L: AttributedStringKey>(_: K.Type, _: L.Type) -> [(K.Value?, L.Value?, Range<AttributedString.Index>)] {
            var out: [(K.Value?, L.Value?, Range<AttributedString.Index>)] = []
            for r in self { let v = (r.attributes[K.self], r.attributes[L.self]); if let l = out.last, l.0 == v.0, l.1 == v.1 { out[out.count - 1].2 = l.2.lowerBound..<r.range.upperBound } else { out.append((v.0, v.1, r.range)) } }
            return out
        }
        public subscript<K: AttributedStringKey, L: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, K>, _: KeyPath<AttributeDynamicLookup, L>) -> [(K.Value?, L.Value?, Range<AttributedString.Index>)] { self[K.self, L.self] }

        @dynamicMemberLookup public struct Run: Hashable, Sendable, CustomStringConvertible {
            let whole: AttributedString, from: Int, to: Int
            public let attributes: AttributeContainer
            public var range: Range<AttributedString.Index> { AttributedString.Index(at: from)..<AttributedString.Index(at: to) }
            public subscript<K: AttributedStringKey>(_: K.Type) -> K.Value? { attributes[K.self] }
            public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> K.Value? { attributes[K.self] }
            public subscript<S: AttributeScope>(dynamicMember path: KeyPath<AttributeScopes, S.Type>) -> ScopedAttributeContainer<S> { ScopedAttributeContainer(held: attributes) }
            public static func == (a: Self, b: Self) -> Bool { a.to - a.from == b.to - b.from && a.attributes == b.attributes }
            public func hash(into h: inout Hasher) { h.combine(to - from); h.combine(attributes) }
            public var description: String { whole.words(from, to) + " " + attributes.description }
        }
    }
}
@dynamicMemberLookup public struct AttributedSubstring: AttributedStringProtocol {
    var whole: AttributedString, range: Range<Int>
    public init() { (whole, range) = (AttributedString(), 0..<0) }
    init(whole: AttributedString, range: Range<Int>) { (self.whole, self.range) = (whole, range) }
    public var base: AttributedString { whole }
    public var startIndex: AttributedString.Index { .init(at: range.lowerBound) }
    public var endIndex: AttributedString.Index { .init(at: range.upperBound) }
    public var runs: AttributedString.Runs { .init(whole: whole, range: range) }
    public var characters: AttributedString.CharacterView { .init(whole: whole, range: range) }
    public var unicodeScalars: AttributedString.UnicodeScalarView { .init(whole: whole, range: range) }
    public var utf8: AttributedString.UTF8View { .init(whole: whole, range: range) }
    public var utf16: AttributedString.UTF16View { .init(whole: whole, range: range) }
    public static func == (a: Self, b: Self) -> Bool { AttributedString(a) == AttributedString(b) }
    public func hash(into h: inout Hasher) { AttributedString(self).hash(into: &h) }
    public var description: String { AttributedString(self).description }
    public mutating func setAttributes(_ a: AttributeContainer) { whole.look(range) { $0 = a } }
    public mutating func mergeAttributes(_ a: AttributeContainer, mergePolicy p: AttributedString.AttributeMergePolicy = .keepNew) { whole.look(range) { $0.merge(a, mergePolicy: p) } }
    public mutating func replaceAttributes(_ a: AttributeContainer, with b: AttributeContainer) { whole.look(range) { l in if a.all.allSatisfy({ l.all[$0.key] == $0.value }) { for k in a.all.keys { l.all[k] = nil }; l.merge(b) } } }
    public subscript<K: AttributedStringKey>(_: K.Type) -> K.Value? { get { whole.value(range, K.self) } set { whole.look(range) { $0[K.self] = newValue } } }
    public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> K.Value? { get { self[K.self] } set { self[K.self] = newValue } }
    public subscript<S: AttributeScope>(dynamicMember path: KeyPath<AttributeScopes, S.Type>) -> ScopedAttributeContainer<S> {
        get { ScopedAttributeContainer(held: runs.count == 1 ? runs.first!.attributes : AttributeContainer()) }
        set { let n = newValue.held; whole.look(range) { $0.merge(n) } }
    }
    public subscript<R: RangeExpression>(_ r: R) -> AttributedSubstring where R.Bound == AttributedString.Index { AttributedSubstring(whole: whole, range: whole.bounds(r)) }
}
extension AttributedStringProtocol {
    public func settingAttributes(_ a: AttributeContainer) -> AttributedString { var s = AttributedString(String(characters)); s.setAttributes(a); return s }
    public func range<T: StringProtocol>(of t: T, options o: String.CompareOptions = [], locale: Locale? = nil) -> Range<AttributedString.Index>? {
        let view = characters, s = view.whole, part = s.text[s.place(view.range.lowerBound)..<s.place(view.range.upperBound)]
        guard let r = part.range(of: t, options: o, locale: locale) else { return nil }
        let a = s.text.utf8.distance(from: s.text.startIndex, to: r.lowerBound)
        return AttributedString.Index(at: a)..<AttributedString.Index(at: a + s.text.utf8.distance(from: r.lowerBound, to: r.upperBound))
    }
    public func index(afterCharacter i: AttributedString.Index) -> AttributedString.Index { characters.index(after: i) }
    public func index(beforeCharacter i: AttributedString.Index) -> AttributedString.Index { characters.index(before: i) }
    public func index(_ i: AttributedString.Index, offsetByCharacters n: Int) -> AttributedString.Index { characters.index(i, offsetBy: n) }
}
extension Range where Bound == AttributedString.Index {
    public init?<S: AttributedStringProtocol>(_ r: NSRange, in s: S) {
        let units = s.characters.whole.utf16
        guard r.location != NSNotFound, r.location >= 0, r.location + r.length <= units.count else { return nil }
        let a = units.index(units.startIndex, offsetBy: r.location)
        self = a..<units.index(a, offsetBy: r.length)
    }
    public init?<S: AttributedStringProtocol>(_ r: Range<String.Index>, in s: S) {
        let t = s.characters.whole.text
        guard r.upperBound <= t.endIndex else { return nil }
        self = AttributedString.Index(at: t.utf8.distance(from: t.startIndex, to: r.lowerBound))..<AttributedString.Index(at: t.utf8.distance(from: t.startIndex, to: r.upperBound))
    }
}
extension AttributedString.Index {
    public init?(_ i: String.Index, within s: AttributedString) { self.init(at: s.text.utf8.distance(from: s.text.startIndex, to: i)) }
}
extension NSRange {
    public init<R: RangeExpression, S: AttributedStringProtocol>(_ r: R, in s: S) where R.Bound == AttributedString.Index {
        let w = s.characters.whole, b = w.bounds(r), u = w.utf16
        self.init(location: u.distance(from: u.startIndex, to: .init(at: b.lowerBound)), length: u.distance(from: .init(at: b.lowerBound), to: .init(at: b.upperBound)))
    }
}
extension NSAttributedString {
    public convenience init(_ s: AttributedString) {
        let t = NSMutableAttributedString(string: s.text), u = s.utf16
        var at = 0
        for r in s.runs { let n = u.distance(from: r.range.lowerBound, to: r.range.upperBound); t.look([Key: Any](r.attributes), NSRange(location: at, length: n)); at += n }
        self.init(attributedString: t)
    }
}
extension String { public init(_ v: AttributedString.CharacterView) { self = v.whole.words(v.range.lowerBound, v.range.upperBound) } }

/// Changes one look of each stretch that has it.
extension AttributedString {
    public struct SingleAttributeTransformer<K: AttributedStringKey>: Sendable {
        public let range: Range<AttributedString.Index>
        let first: K.Value?
        var look = AttributeContainer(), changed = false
        public var value: K.Value? { get { changed ? look[K.self] : first } set { look = AttributeContainer(); look[K.self] = newValue; changed = true } }
        public mutating func replace<U: AttributedStringKey>(with: U.Type, value: U.Value) { look = AttributeContainer(); look[U.self] = value; changed = true }
        public mutating func replace<U: AttributedStringKey>(with: KeyPath<AttributeDynamicLookup, U>, value: U.Value) { replace(with: U.self, value: value) }
    }
    public func transformingAttributes<K: AttributedStringKey>(_: K.Type, _ f: (inout SingleAttributeTransformer<K>) -> Void) -> AttributedString {
        var out = self
        for (v, r) in runs[K.self] {
            var one = SingleAttributeTransformer<K>(range: r, first: v)
            f(&one)
            if one.changed { let look = one.look; out.look(r.lowerBound.at..<r.upperBound.at) { $0[K.self] = nil; $0.merge(look) } }
        }
        return out
    }
    public func transformingAttributes<K: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, K>, _ f: (inout SingleAttributeTransformer<K>) -> Void) -> AttributedString { transformingAttributes(K.self, f) }
}

// MARK: Coding

/// How the values under one key are written and read.
struct CodedLook: Sendable { let write: @Sendable (AnyHashable, any Encoder) throws -> Void, read: @Sendable (any Decoder) throws -> AnyHashable }
extension AttributeScopes {
    /// The keys that are written with a text; what has keys of its own adds them.
    nonisolated(unsafe) static var coded: [String: CodedLook] = {
        var all: [String: CodedLook] = [:]
        func add<K: CodableAttributedStringKey>(_: K.Type) { all[K.name] = look(K.self) }
        add(FoundationAttributes.LinkAttribute.self); add(FoundationAttributes.InlinePresentationIntentAttribute.self); add(FoundationAttributes.PresentationIntentAttribute.self); add(FoundationAttributes.LanguageIdentifierAttribute.self)
        add(FoundationAttributes.AlternateDescriptionAttribute.self); add(FoundationAttributes.ImageURLAttribute.self); add(FoundationAttributes.ReplacementIndexAttribute.self); add(FoundationAttributes.PersonNameComponentAttribute.self); add(FoundationAttributes.ListItemDelimiterAttribute.self)
        add(FoundationAttributes.InflectionRuleAttribute.self); add(FoundationAttributes.MorphologyAttribute.self); add(FoundationAttributes.InflectionAlternativeAttribute.self)
        add(FoundationAttributes.AgreementArgumentAttribute.self); add(FoundationAttributes.AgreementConceptAttribute.self); add(FoundationAttributes.ReferentConceptAttribute.self)
        add(FoundationAttributes.NumberFormatAttributes.NumberPartAttribute.self); add(FoundationAttributes.NumberFormatAttributes.SymbolAttribute.self); add(FoundationAttributes.DateFieldAttribute.self)
        add(FoundationAttributes.DurationFieldAttribute.self); add(FoundationAttributes.MeasurementAttribute.self); add(FoundationAttributes.ByteCountAttribute.self)
        return all
    }()
    private static func look<K: CodableAttributedStringKey>(_: K.Type) -> CodedLook {
        CodedLook(write: { if let v = $0.base as? K.Value { try K.encode(v, to: $1) } }, read: { AnyHashable(try K.decode(from: $0)) })
    }
    public static func code<K: CodableAttributedStringKey>(_: K.Type) { coded[K.name] = look(K.self) }
}
extension AttributeScopes.FoundationAttributes.ListItemDelimiterAttribute: CodableAttributedStringKey {
    public static func encode(_ v: Character, to e: any Encoder) throws { try String(v).encode(to: e) }
    public static func decode(from d: any Decoder) throws -> Character {
        let s = try String(from: d)
        guard s.count == 1 else { throw DecodingError.dataCorrupted(.init(codingPath: d.codingPath, debugDescription: "Expected a single character")) }
        return s.first!
    }
}
extension AttributeContainer: Codable {
    public func encode(to e: any Encoder) throws {
        var c = e.container(keyedBy: LookName.self)
        for (k, v) in all { if let one = AttributeScopes.coded[k] { try one.write(v, c.superEncoder(forKey: LookName(stringValue: k))) } }
    }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: LookName.self)
        for k in c.allKeys { if let one = AttributeScopes.coded[k.stringValue] { all[k.stringValue] = try one.read(try c.superDecoder(forKey: k)) } }
    }
}
/// A text alone when it has no looks; else each stretch and its looks, one after the other.
extension AttributedString: Codable {
    private enum CodingKeys: String, CodingKey { case runs, attributeTable }
    public func encode(to e: any Encoder) throws {
        if parts.isEmpty || parts.count == 1 && parts[0].look.all.isEmpty { var c = e.singleValueContainer(); try c.encode(text); return }
        var c = e.unkeyedContainer()
        for (i, p) in parts.enumerated() { try c.encode(words(p.start, end(i))); try c.encode(p.look) }
    }
    public init(from d: any Decoder) throws {
        self.init()
        if let c = try? d.singleValueContainer(), let s = try? c.decode(String.self) { self.init(s); return }
        if var c = try? d.unkeyedContainer() {
            while !c.isAtEnd { let s = try c.decode(String.self); append(AttributedString(s, attributes: try AttributeContainer(from: try c.superDecoder()))) }
            return
        }
        let c = try d.container(keyedBy: CodingKeys.self)
        var r = try c.nestedUnkeyedContainer(forKey: .runs)
        let table = try c.decode([AttributeContainer].self, forKey: .attributeTable)
        while !r.isAtEnd {
            let s = try r.decode(String.self), n = try r.decode(Int.self)
            guard table.indices.contains(n) else { throw DecodingError.dataCorruptedError(in: r, debugDescription: "Attribute table index \(n) is not within the bounds of the attribute table [0...\(table.count - 1)]") }
            append(AttributedString(s, attributes: table[n]))
        }
    }
}
