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
    private func alike(_ keys: [any AttributedStringKey.Type]) -> [(look: AttributeContainer, range: Range<AttributedString.Index>)] {
        var out: [(look: AttributeContainer, range: Range<AttributedString.Index>)] = []
        for r in pieces(keys.map { $0.runBoundaries }) {
            if !r.fresh, let l = out.last, keys.allSatisfy({ l.look.all[$0.name] == r.look.all[$0.name] }) { out[out.count - 1].range = l.range.lowerBound..<r.range.upperBound } else { out.append((r.look, r.range)) }
        }
        return out
    }
    /// The stretches, cut where a key that holds for paragraphs or for one character begins anew: there even the same value is another stretch.
    func pieces(_ bounds: [AttributedString.AttributeRunBoundaries?]) -> [(look: AttributeContainer, range: Range<AttributedString.Index>, fresh: Bool)] {
        var cuts: Set<Int> = []
        for case let b? in bounds {
            switch b {
            case .paragraph: for p in whole.paragraphs(range) { cuts.insert(p.lowerBound) }
            case .character(let c): for at in whole.places(of: c, range) { cuts.insert(at.lowerBound); cuts.insert(at.upperBound) }
            }
        }
        if cuts.isEmpty { return map { ($0.attributes, $0.range, false) } }
        let places = cuts.sorted()
        var out: [(look: AttributeContainer, range: Range<AttributedString.Index>, fresh: Bool)] = [], n = 0
        for r in self {
            var from = r.range.lowerBound.at
            let to = r.range.upperBound.at
            while from < to {
                while n < places.count, places[n] < from { n += 1 }
                let fresh = n < places.count && places[n] == from
                if fresh { n += 1 }
                let next = Swift.min(to, n < places.count ? places[n] : to)
                out.append((r.attributes, .init(at: from, mark: whole.mark)..<(.init(at: next, mark: whole.mark)), fresh))
                from = next
            }
        }
        return out
    }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey>(_: T.Type, _: U.Type, _: V.Type) -> [(T.Value?, U.Value?, V.Value?, Range<AttributedString.Index>)] { alike([T.self, U.self, V.self]).map { ($0[T.self], $0[U.self], $0[V.self], $1) } }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, T>, _: KeyPath<AttributeDynamicLookup, U>, _: KeyPath<AttributeDynamicLookup, V>) -> [(T.Value?, U.Value?, V.Value?, Range<AttributedString.Index>)] { self[T.self, U.self, V.self] }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey>(_: T.Type, _: U.Type, _: V.Type, _: W.Type) -> [(T.Value?, U.Value?, V.Value?, W.Value?, Range<AttributedString.Index>)] { alike([T.self, U.self, V.self, W.self]).map { ($0[T.self], $0[U.self], $0[V.self], $0[W.self], $1) } }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey>(_: KeyPath<AttributeDynamicLookup, T>, _: KeyPath<AttributeDynamicLookup, U>, _: KeyPath<AttributeDynamicLookup, V>, _: KeyPath<AttributeDynamicLookup, W>) -> [(T.Value?, U.Value?, V.Value?, W.Value?, Range<AttributedString.Index>)] { self[T.self, U.self, V.self, W.self] }
    public subscript<T: AttributedStringKey, U: AttributedStringKey, V: AttributedStringKey, W: AttributedStringKey, X: AttributedStringKey>(_: T.Type, _: U.Type, _: V.Type, _: W.Type, _: X.Type) -> [(T.Value?, U.Value?, V.Value?, W.Value?, X.Value?, Range<AttributedString.Index>)] { alike([T.self, U.self, V.self, W.self, X.self]).map { ($0[T.self], $0[U.self], $0[V.self], $0[W.self], $0[X.self], $1) } }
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
        return to >= w.parts.count ? endIndex : .init(at: w.parts[to].start, mark: w.mark)
    }
    public static func == <T: AttributedStringProtocol>(a: Self, b: T) -> Bool { a.own == b.own }
}
extension AttributedString.Index {
    /// Whether it is a place in this text, whose words haven't changed since, and not its end
    public func isValid(within s: some AttributedStringProtocol) -> Bool { let v = s.characters; return (mark == 0 || mark == v.whole.mark) && v.range.contains(at) }
    public func isValid(within s: DiscontiguousAttributedSubstring) -> Bool { (mark == 0 || mark == s.whole.mark) && s.ranges.contains(self) }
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
extension AttributedString {
    /// The paragraphs that a part touches, each whole with what ends it
    func paragraphs(_ r: Range<Int>) -> [Range<Int>] {
        let bytes = text.utf8
        return bytes.withContiguousStorageIfAvailable { b in
            /// Whether a paragraph ends before `i`
            func ends(_ i: Int) -> Bool { b[i - 1] == 10 || b[i - 1] == 13 && !(i < b.count && b[i] == 10) || b[i - 1] == 0xA9 && i > 2 && b[i - 2] == 0x80 && b[i - 3] == 0xE2 }
            var out: [Range<Int>] = [], from = r.lowerBound
            while from > 0, !ends(from) { from -= 1 }
            repeat {
                var to = from
                while to < b.count { to += 1; if ends(to) { break } }
                if to > from { out.append(from..<to) }
                from = to
            } while from < r.upperBound
            return out
        } ?? []
    }
    /// Where a character stands by itself, as one sign of Unicode's
    func places(of c: Character, _ r: Range<Int>) -> [Range<Int>] {
        guard let sign = c.unicodeScalars.first else { return [] }
        var out: [Range<Int>] = [], at = r.lowerBound
        for u in text[place(r.lowerBound)..<place(r.upperBound)].unicodeScalars { let n = UTF8.width(u); if u == sign { out.append(at..<at + n) }; at += n }
        return out
    }
    /// The stretches of a part that have one value under a key, next to each other
    func stretches(_ name: String, _ r: Range<Int>) -> [Stretch] {
        guard !parts.isEmpty, !r.isEmpty else { return [] }
        var out: [Stretch] = []
        for i in part(r.lowerBound)..<parts.count where parts[i].start < r.upperBound { let v = parts[i].look.all[name]; if out.last?.value != v || out.isEmpty { out.append(Stretch(start: Swift.max(parts[i].start, r.lowerBound), value: v)) } }
        return out
    }
    struct Stretch: Equatable { let start: Int, value: AnyHashable? }
    /// Before other words come: what ends with its words goes from all of the stretch that they cut
    mutating func end(with r: Range<Int>) {
        let size = text.utf8.count
        for (name, rule) in Bound.all where rule.ends {
            let all = stretches(name, 0..<size)
            for (i, s) in all.enumerated() where s.value != nil && s.start < r.upperBound {
                let to = i + 1 < all.count ? all[i + 1].start : size
                if to > r.lowerBound { look(s.start..<to) { $0.all[name] = nil } }
            }
        }
    }
    /// What holds for whole paragraphs or for one character is put there, and nowhere else. `names`: of the keys that were set in `r`, which
    /// then go to all of a paragraph; without them other words came, and a paragraph is as its first character.
    mutating func fit(_ r: Range<Int>, _ names: Set<String>? = nil, paragraphs all: Bool = true) {
        for (name, rule) in Bound.all where names?.contains(name) ?? true {
            switch rule.boundaries {
            case nil: break
            case .paragraph?:
                for p in all ? paragraphs(r) : [] {
                    let all = stretches(name, p)
                    if all.count < 2 { continue }
                    let v = names == nil ? all[0].value : all.last { $0.start <= Swift.max(p.lowerBound, r.lowerBound) }!.value
                    lay(p) { $0.all[name] = v }
                }
            case .character(let c)?:
                if r.isEmpty { continue }
                var from = r.lowerBound
                for at in places(of: c, r) + [r.upperBound..<r.upperBound] {
                    if from < at.lowerBound, stretches(name, from..<at.lowerBound).contains(where: { $0.value != nil }) { lay(from..<at.lowerBound) { $0.all[name] = nil } }
                    from = at.upperBound
                }
            }
        }
    }
}
/// The keys whose attributes don't just stay where they were put, by their names. Most apps have none.
enum Bound {
    /// `ends`: with the words that it's for. `after`: the keys that take it along when they change.
    struct Rules { let inherited: Bool, boundaries: AttributedString.AttributeRunBoundaries?, ends: Bool, after: [String] }
    nonisolated(unsafe) private(set) static var all: [String: Rules] = [:]
    private static let lock = NSLock()
    static func know<K: AttributedStringKey>(_: K.Type) {
        let inherited = K.inheritedByAddedText, boundaries = K.runBoundaries, conditions = K.invalidationConditions
        if inherited, boundaries == nil, conditions == nil { return }
        lock.withLock { if all[K.name] == nil { all[K.name] = Rules(inherited: inherited && conditions?.contains(.textChanged) != true, boundaries: boundaries, ends: conditions?.contains(.textChanged) ?? false, after: (conditions ?? []).compactMap { $0.key }) } }
    }
    static func know(_ keys: some Sequence<any AttributedStringKey.Type>) { for k in keys { know(k) } }
    /// What goes because something else changed, unless it was set with it. `ruled` gets the keys that have to be put into their bounds.
    static func settle(_ was: AttributeContainer, _ now: inout AttributeContainer, _ given: AttributeContainer?, _ ruled: inout Set<String>) {
        // One that stays because it was given again takes others along all the same.
        var again = true, kept: Set<String> = []
        while again {
            again = false
            for (name, rule) in all where !rule.after.isEmpty && !kept.contains(name) {
                guard let v = now.all[name], was.all[name] == v, rule.after.contains(where: { was.all[$0] != now.all[$0] || kept.contains($0) }) else { continue }
                if given?.all[name] == nil { now.all[name] = nil } else { kept.insert(name) }
                again = true
            }
        }
        // (What goes because all was set anew goes from there alone, and not from a whole paragraph.)
        for (name, rule) in all where rule.boundaries != nil && (was.all[name] != now.all[name] && (given == nil || now.all[name] != nil) || given?.all[name] != nil) { ruled.insert(name) }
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
