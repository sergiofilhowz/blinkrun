// Parts of an attributed text that stay where they belong while it changes, and several parts taken as one.

extension AttributedString {
    /// Where a part is once `r` has given way to `n` bytes. What comes in at its ends stays outside, and a mere place goes on behind what is written there.
    private static func moved(_ t: Range<Int>, _ r: Range<Int>, _ n: Int) -> Range<Int> {
        let by = n - r.count
        func low(_ p: Int) -> Int { p < r.lowerBound ? p : p >= r.upperBound ? p + by : r.lowerBound + n }
        let a = low(t.lowerBound)
        if t.isEmpty { return a..<a }
        let p = t.upperBound
        return a..<Swift.max(a, p <= r.lowerBound ? p : p >= r.upperBound ? p + by : r.lowerBound)
    }
    mutating func follow(_ r: Range<Int>, _ n: Int) { if !followed.isEmpty { followed = followed.map { $0.map { Self.moved($0, r, n) } } } }

    /// Changes it and says where the parts are then, or nil if another text took its place.
    public mutating func transform<E: Error>(updating ranges: [Range<Index>], body: (inout AttributedString) throws(E) -> Void) throws(E) -> [Range<Index>]? {
        let depth = followed.count
        followed.append(ranges.map { $0.lowerBound.at..<$0.upperBound.at })
        func back() -> [Range<Index>]? { guard followed.count > depth else { return nil }; let mine = followed[depth]; followed.removeSubrange(depth...); let now = mark; return mine.map { Index(at: $0.lowerBound, mark: now)..<Index(at: $0.upperBound, mark: now) } }
        do { try body(&self) } catch { _ = back(); throw error }
        return back()
    }
    public mutating func transform<E: Error>(updating range: Range<Index>, body: (inout AttributedString) throws(E) -> Void) throws(E) -> Range<Index>? { try transform(updating: [range], body: body)?.first }
    public mutating func transform<E: Error>(updating ranges: inout [Range<Index>], body: (inout AttributedString) throws(E) -> Void) throws(E) {
        guard let now = try transform(updating: ranges, body: body) else { fatalError("The provided mutation body did not maintain index tracking resulting in a loss of tracked ranges") }
        ranges = now
    }
    public mutating func transform<E: Error>(updating range: inout Range<Index>, body: (inout AttributedString) throws(E) -> Void) throws(E) {
        guard let now = try transform(updating: [range], body: body)?.first else { fatalError("The provided mutation body did not maintain index tracking resulting in a loss of tracked ranges") }
        range = now
    }

    /// Several parts of it as one. What is set there is their looks.
    public subscript(_ ranges: RangeSet<Index>) -> DiscontiguousAttributedSubstring {
        get { DiscontiguousAttributedSubstring(whole: self, ranges: ranges) }
        set {
            guard newValue.ranges == ranges, newValue.whole.text == text else { unready("other words in place of several parts of an AttributedString") }
            for r in ranges.ranges { relook(r.lowerBound.at..<r.upperBound.at, newValue.whole) }
        }
    }
    public mutating func removeSubranges(_ ranges: RangeSet<Index>) { for r in Array(ranges.ranges).reversed() { removeSubrange(r) } }
    public init(_ s: DiscontiguousAttributedSubstring) { self.init(); for r in s.ranges.ranges { append(s.whole[r]) } }
}

@dynamicMemberLookup public struct DiscontiguousAttributedSubstring: AttributedStringAttributeMutation, Hashable, CustomStringConvertible, Sendable {
    var whole: AttributedString
    let ranges: RangeSet<AttributedString.Index>
    public var base: AttributedString { whole }
    public var characters: DiscontiguousSlice<AttributedString.CharacterView> { whole.characters[ranges] }
    public var unicodeScalars: DiscontiguousSlice<AttributedString.UnicodeScalarView> { whole.unicodeScalars[ranges] }
    public var utf8: DiscontiguousSlice<AttributedString.UTF8View> { whole.utf8[ranges] }
    public var utf16: DiscontiguousSlice<AttributedString.UTF16View> { whole.utf16[ranges] }
    public var description: String { AttributedString(self).description }
    public static func == (a: Self, b: Self) -> Bool { AttributedString(a) == AttributedString(b) }
    public func hash(into h: inout Hasher) { AttributedString(self).hash(into: &h) }
    private mutating func each(_ f: (inout AttributedSubstring) -> Void) { for r in ranges.ranges { var s = whole[r]; f(&s); whole[r] = s } }
    public mutating func setAttributes(_ a: AttributeContainer) { each { $0.setAttributes(a) } }
    public mutating func mergeAttributes(_ a: AttributeContainer, mergePolicy p: AttributedString.AttributeMergePolicy = .keepNew) { each { $0.mergeAttributes(a, mergePolicy: p) } }
    public mutating func replaceAttributes(_ a: AttributeContainer, with b: AttributeContainer) { each { $0.replaceAttributes(a, with: b) } }
    public subscript<K: AttributedStringKey>(_: K.Type) -> K.Value? { get { AttributedString(self)[K.self] } set { each { $0[K.self] = newValue } } }
    public subscript<K: AttributedStringKey>(dynamicMember path: KeyPath<AttributeDynamicLookup, K>) -> K.Value? { get { self[K.self] } set { self[K.self] = newValue } }
    public subscript<S: AttributeScope>(dynamicMember path: KeyPath<AttributeScopes, S.Type>) -> ScopedAttributeContainer<S> {
        get { AttributedString(self)[dynamicMember: path] }
        set { let n = newValue.held; mergeAttributes(n) }
    }
    /// What of it is there, with its gaps
    public subscript(_ bounds: some RangeExpression<AttributedString.Index>) -> DiscontiguousAttributedSubstring { let b = whole.bounds(bounds); return self[RangeSet(whole.place(b))] }
    public subscript(_ bounds: RangeSet<AttributedString.Index>) -> DiscontiguousAttributedSubstring { DiscontiguousAttributedSubstring(whole: whole, ranges: ranges.intersection(bounds)) }
}

extension AttributedString { func place(_ r: Range<Int>) -> Range<Index> { Index(at: r.lowerBound, mark: mark)..<Index(at: r.upperBound, mark: mark) } }
extension AttributedSubstring {
    public subscript(_ ranges: RangeSet<AttributedString.Index>) -> DiscontiguousAttributedSubstring { DiscontiguousAttributedSubstring(whole: whole, ranges: ranges.intersection(RangeSet(whole.place(range)))) }
}
extension AttributedStringProtocol {
    public func index(afterUnicodeScalar i: AttributedString.Index) -> AttributedString.Index { unicodeScalars.index(after: i) }
    public func index(beforeUnicodeScalar i: AttributedString.Index) -> AttributedString.Index { unicodeScalars.index(before: i) }
    public func index(_ i: AttributedString.Index, offsetByUnicodeScalars n: Int) -> AttributedString.Index { unicodeScalars.index(i, offsetBy: n) }
    public func index(afterRun i: AttributedString.Index) -> AttributedString.Index { let r = runs; return r[i].range.upperBound }
    /// Where the one before the run of `i` begins
    public func index(beforeRun i: AttributedString.Index) -> AttributedString.Index { let r = runs, all = characters.whole, n = i.at >= all.text.utf8.count ? r.endIndex : .init(i: all.part(i.at)); return r[r.index(before: n)].range.lowerBound }
}
