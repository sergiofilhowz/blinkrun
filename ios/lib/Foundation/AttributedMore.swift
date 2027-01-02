// The less common part of AttributedString: several keys at a time, attributes that end when something near them changes or that hold for
// whole paragraphs, and where the words of a Markdown text stood.

// MARK: Several keys at a time

extension AttributedString.Runs {
    /// What a text is cut into by the values of one key or several
    public typealias AttributesSlice1<T: AttributedStringKey> = [(T.Value?, Range<AttributedString.Index>)]
    public typealias AttributesSlice2<T: AttributedStringKey, U: AttributedStringKey> = [(T.Value?, U.Value?, Range<AttributedString.Index>)]
    public typealias AttributesSlice3<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey> = [(T.Value?, U.Value?, V.Value?, Range<AttributedString.Index>)]
    public typealias AttributesSlice4<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey> = [(T.Value?, U.Value?, V.Value?, W.Value?, Range<AttributedString.Index>)]
    public typealias AttributesSlice5<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey, X: AttributedStringKey> = [(T.Value?, U.Value?, V.Value?, W.Value?, X.Value?, Range<AttributedString.Index>)]
    /// Stretches in which all of some keys have the same values
    private func alike(_ names: [String]) -> [(look: AttributeContainer, range: Range<AttributedString.Index>)] {
        var out: [(look: AttributeContainer, range: Range<AttributedString.Index>)] = []
        for r in self {
            if let l = out.last, names.allSatisfy({ l.look.all[$0] == r.attributes.all[$0] }) { out[out.count - 1].range = l.range.lowerBound..<r.range.upperBound } else { out.append((r.attributes, r.range)) }
        }
        return out
    }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey>(_: T.Type, _: U.Type, _: V.Type) -> [(T.Value?, U.Value?, V.Value?, Range<AttributedString.Index>)] { alike([T.name, U.name, V.name]).map { ($0[T.self], $0[U.self], $0[V.self], $1) } }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, T>, _: KeyPath<AttributeDynamicLookup, U>, _: KeyPath<AttributeDynamicLookup, V>) -> [(T.Value?, U.Value?, V.Value?, Range<AttributedString.Index>)] { self[T.self, U.self, V.self] }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey>(_: T.Type, _: U.Type, _: V.Type, _: W.Type) -> [(T.Value?, U.Value?, V.Value?, W.Value?, Range<AttributedString.Index>)] { alike([T.name, U.name, V.name, W.name]).map { ($0[T.self], $0[U.self], $0[V.self], $0[W.self], $1) } }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, T>, _: KeyPath<AttributeDynamicLookup, U>, _: KeyPath<AttributeDynamicLookup, V>, _: KeyPath<AttributeDynamicLookup, W>) -> [(T.Value?, U.Value?, V.Value?, W.Value?, Range<AttributedString.Index>)] { self[T.self, U.self, V.self, W.self] }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey, X: AttributedStringKey>(_: T.Type, _: U.Type, _: V.Type, _: W.Type, _: X.Type) -> [(T.Value?, U.Value?, V.Value?, W.Value?, X.Value?, Range<AttributedString.Index>)] { alike([T.name, U.name, V.name, W.name, X.name]).map { ($0[T.self], $0[U.self], $0[V.self], $0[W.self], $0[X.self], $1) } }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey, X: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, T>, _: KeyPath<AttributeDynamicLookup, U>, _: KeyPath<AttributeDynamicLookup, V>, _: KeyPath<AttributeDynamicLookup, W>, _: KeyPath<AttributeDynamicLookup, X>) -> [(T.Value?, U.Value?, V.Value?, W.Value?, X.Value?, Range<AttributedString.Index>)] { self[T.self, U.self, V.self, W.self, X.self] }
}
extension AttributedString {
    /// What was made of one key's value: the key goes, and what stands for it comes.
    private mutating func put<K: AttributedStringKey>(_ t: SingleAttributeTransformer<K>) {
        guard t.changed else { return }
        look(t.range.lowerBound.at..<t.range.upperBound.at) { $0[K.self] = nil; $0.merge(t.look) }
    }
    public func transformingAttributes<K1: AttributedStringKey, K2: AttributedStringKey>(_: K1.Type, _: K2.Type, _ f: (inout SingleAttributeTransformer<K1>, inout SingleAttributeTransformer<K2>) -> Void) -> AttributedString {
        var out = self
        for (a, b, r) in runs[K1.self, K2.self] {
            var x = SingleAttributeTransformer<K1>(range: r, first: a), y = SingleAttributeTransformer<K2>(range: r, first: b)
            f(&x, &y)
            out.put(x); out.put(y)
        }
        return out
    }
    public func transformingAttributes<K1: AttributedStringKey, K2: AttributedStringKey, K3: AttributedStringKey>(_: K1.Type, _: K2.Type, _: K3.Type, _ f: (inout SingleAttributeTransformer<K1>, inout SingleAttributeTransformer<K2>, inout SingleAttributeTransformer<K3>) -> Void) -> AttributedString {
        var out = self
        for (a, b, c, r) in runs[K1.self, K2.self, K3.self] {
            var x = SingleAttributeTransformer<K1>(range: r, first: a), y = SingleAttributeTransformer<K2>(range: r, first: b), z = SingleAttributeTransformer<K3>(range: r, first: c)
            f(&x, &y, &z)
            out.put(x); out.put(y); out.put(z)
        }
        return out
    }
    public func transformingAttributes<K1: AttributedStringKey, K2: AttributedStringKey, K3: AttributedStringKey, K4: AttributedStringKey>(_: K1.Type, _: K2.Type, _: K3.Type, _: K4.Type, _ f: (inout SingleAttributeTransformer<K1>, inout SingleAttributeTransformer<K2>, inout SingleAttributeTransformer<K3>, inout SingleAttributeTransformer<K4>) -> Void) -> AttributedString {
        var out = self
        for (a, b, c, d, r) in runs[K1.self, K2.self, K3.self, K4.self] {
            var x = SingleAttributeTransformer<K1>(range: r, first: a), y = SingleAttributeTransformer<K2>(range: r, first: b), z = SingleAttributeTransformer<K3>(range: r, first: c), w = SingleAttributeTransformer<K4>(range: r, first: d)
            f(&x, &y, &z, &w)
            out.put(x); out.put(y); out.put(z); out.put(w)
        }
        return out
    }
    public func transformingAttributes<K1: AttributedStringKey, K2: AttributedStringKey, K3: AttributedStringKey, K4: AttributedStringKey, K5: AttributedStringKey>(_: K1.Type, _: K2.Type, _: K3.Type, _: K4.Type, _: K5.Type, _ f: (inout SingleAttributeTransformer<K1>, inout SingleAttributeTransformer<K2>, inout SingleAttributeTransformer<K3>, inout SingleAttributeTransformer<K4>, inout SingleAttributeTransformer<K5>) -> Void) -> AttributedString {
        var out = self
        for (a, b, c, d, e, r) in runs[K1.self, K2.self, K3.self, K4.self, K5.self] {
            var x = SingleAttributeTransformer<K1>(range: r, first: a), y = SingleAttributeTransformer<K2>(range: r, first: b), z = SingleAttributeTransformer<K3>(range: r, first: c)
            var w = SingleAttributeTransformer<K4>(range: r, first: d), v = SingleAttributeTransformer<K5>(range: r, first: e)
            f(&x, &y, &z, &w, &v)
            out.put(x); out.put(y); out.put(z); out.put(w); out.put(v)
        }
        return out
    }
    public func transformingAttributes<K1: AttributedStringKey, K2: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, K1>, _: KeyPath<AttributeDynamicLookup, K2>, _ f: (inout SingleAttributeTransformer<K1>, inout SingleAttributeTransformer<K2>) -> Void) -> AttributedString { transformingAttributes(K1.self, K2.self, f) }
    public func transformingAttributes<K1: AttributedStringKey, K2: AttributedStringKey, K3: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, K1>, _: KeyPath<AttributeDynamicLookup, K2>, _: KeyPath<AttributeDynamicLookup, K3>, _ f: (inout SingleAttributeTransformer<K1>, inout SingleAttributeTransformer<K2>, inout SingleAttributeTransformer<K3>) -> Void) -> AttributedString { transformingAttributes(K1.self, K2.self, K3.self, f) }
    public func transformingAttributes<K1: AttributedStringKey, K2: AttributedStringKey, K3: AttributedStringKey, K4: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, K1>, _: KeyPath<AttributeDynamicLookup, K2>, _: KeyPath<AttributeDynamicLookup, K3>, _: KeyPath<AttributeDynamicLookup, K4>, _ f: (inout SingleAttributeTransformer<K1>, inout SingleAttributeTransformer<K2>, inout SingleAttributeTransformer<K3>, inout SingleAttributeTransformer<K4>) -> Void) -> AttributedString { transformingAttributes(K1.self, K2.self, K3.self, K4.self, f) }
    public func transformingAttributes<K1: AttributedStringKey, K2: AttributedStringKey, K3: AttributedStringKey, K4: AttributedStringKey, K5: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, K1>, _: KeyPath<AttributeDynamicLookup, K2>, _: KeyPath<AttributeDynamicLookup, K3>, _: KeyPath<AttributeDynamicLookup, K4>, _: KeyPath<AttributeDynamicLookup, K5>, _ f: (inout SingleAttributeTransformer<K1>, inout SingleAttributeTransformer<K2>, inout SingleAttributeTransformer<K3>, inout SingleAttributeTransformer<K4>, inout SingleAttributeTransformer<K5>) -> Void) -> AttributedString { transformingAttributes(K1.self, K2.self, K3.self, K4.self, K5.self, f) }
}
extension AttributedStringProtocol {
    /// Itself as a text of its own
    private var own: AttributedString { let v = characters; return v.whole.cut(v.range) }
    public func mergingAttributes(_ a: AttributeContainer, mergePolicy p: AttributedString.AttributeMergePolicy = .keepNew) -> AttributedString { var s = own; s.mergeAttributes(a, mergePolicy: p); return s }
    public func replacingAttributes(_ a: AttributeContainer, with b: AttributeContainer) -> AttributedString { var s = own; s.replaceAttributes(a, with: b); return s }
    public func index(_ i: AttributedString.Index, offsetByRuns n: Int) -> AttributedString.Index {
        let w = characters.whole, at = i.at >= w.text.utf8.count ? w.parts.count : w.part(i.at), to = at + n
        return to >= w.parts.count ? endIndex : .init(at: w.parts[to].start)
    }
    public static func == <T: AttributedStringProtocol>(a: Self, b: T) -> Bool { a.own == b.own }
}
extension AttributedString.Index {
    /// Whether it is where a character of this text begins, or at its end
    public func isValid(within s: some AttributedStringProtocol) -> Bool {
        let v = s.characters
        return at >= v.range.lowerBound && at <= v.range.upperBound && (at == v.whole.text.utf8.count || v.whole.text.utf8[v.whole.place(at)] & 0xC0 != 0x80)
    }
}

// MARK: Attributes that end, and those of whole paragraphs

extension AttributedString {
    /// When an attribute goes by itself
    public struct AttributeInvalidationCondition: Hashable, Sendable {
        /// The other key, or nil for the words themselves
        let key: String?
        public static let textChanged = Self(key: nil)
        public static func attributeChanged<T: AttributedStringKey>(_: T.Type) -> Self { Self(key: T.name) }
        public static func attributeChanged<T: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, T>) -> Self { Self(key: T.name) }
    }
    /// What an attribute always holds for as a whole
    public enum AttributeRunBoundaries: Hashable, Sendable { case paragraph, character(Character) }
}
/// The keys whose attributes don't just stay where they were put, by their names. Most apps have none.
enum Bound {
    struct Rules { let inherited: Bool, boundaries: AttributedString.AttributeRunBoundaries?, conditions: Set<AttributedString.AttributeInvalidationCondition>? }
    nonisolated(unsafe) private(set) static var all: [String: Rules] = [:]
    private static let lock = NSLock()
    static func know<K: AttributedStringKey>(_: K.Type) {
        let inherited = K.inheritedByAddedText, boundaries = K.runBoundaries, conditions = K.invalidationConditions
        if inherited, boundaries == nil, conditions == nil { return }
        lock.withLock { if all[K.name] == nil { all[K.name] = Rules(inherited: inherited, boundaries: boundaries, conditions: conditions) } }
    }
}
extension AttributeContainer {
    private func with(_ f: (Bound.Rules?) -> Bool) -> AttributeContainer { var c = self; c.all = all.filter { f(Bound.all[$0.key]) }; return c }
    public func filter(inheritedByAddedText: Bool) -> AttributeContainer { with { ($0?.inherited ?? true) == inheritedByAddedText } }
    public func filter(runBoundaries: AttributedString.AttributeRunBoundaries?) -> AttributeContainer { with { $0?.boundaries == runBoundaries } }
}
extension AttributedStringKey {
    public static var runBoundaries: AttributedString.AttributeRunBoundaries? { nil }
    public static var invalidationConditions: Set<AttributedString.AttributeInvalidationCondition>? { nil }
}

// MARK: Where words stood in Markdown

extension AttributedString {
    /// Lines and columns from 1, the columns in bytes
    public struct MarkdownSourcePosition: Hashable, Codable, Sendable {
        public let startLine: Int, startColumn: Int, endLine: Int, endColumn: Int
        public init(startLine: Int, startColumn: Int, endLine: Int, endColumn: Int) { (self.startLine, self.startColumn, self.endLine, self.endColumn) = (startLine, startColumn, endLine, endColumn) }
    }
}

extension AttributedString.UTF8View { public typealias Subsequence = AttributedString.UTF8View }
extension AttributedString.UTF16View { public typealias Subsequence = AttributedString.UTF16View }
extension AttributedString {
    /// Which way a paragraph is read, where its letters don't say it
    @frozen public enum WritingDirection: Hashable, Codable, Sendable, CaseIterable { case leftToRight, rightToLeft }
}
extension AttributeScopes.FoundationAttributes {
    @frozen public enum WritingDirectionAttribute: CodableAttributedStringKey { public typealias Value = AttributedString.WritingDirection; public static let name = "Foundation.WritingDirectionAttribute" }
    public var writingDirection: WritingDirectionAttribute { unsafeBitCast((), to: WritingDirectionAttribute.self) }
    public var agreementArgument: AgreementArgumentAttribute { agreeWithArgument }
    public var agreementConcept: AgreementConceptAttribute { agreeWithConcept }
}
