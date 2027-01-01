// Several ranges as one set, and what a collection has at them.

struct RangeSet<Bound: Comparable>: Equatable {
    // Ranges that aren't empty and have something between them, in their order
    struct Ranges: RandomAccessCollection, Equatable, CustomStringConvertible {
        typealias Index = Int
        typealias Indices = Range<Int>
        var _storage: [Range<Bound>]
        var startIndex: Int { return 0 }
        var endIndex: Int { return _storage.count }
        subscript(i: Int) -> Range<Bound> { return _storage[i] }
        var description: String { return _storage.description }
        // The first that ends after `value`
        func _first(endingAfter value: Bound) -> Int {
            var low = 0, high = _storage.count
            while low < high {
                let middle = (low + high) / 2
                if _storage[middle].upperBound > value { high = middle } else { low = middle + 1 }
            }
            return low
        }
    }
    var _ranges: Ranges
    init(_sorted: [Range<Bound>]) { _ranges = Ranges(_storage: _sorted) }
    init() { self.init(_sorted: []) }
    init(_ range: Range<Bound>) { self.init(_sorted: range.isEmpty ? [] : [range]) }
    init<S: Sequence>(_ ranges: S) where S.Element == Range<Bound> {
        self.init()
        for one in ranges { insert(contentsOf: one) }
    }
    var isEmpty: Bool { return _ranges.isEmpty }
    var ranges: Ranges { return _ranges }
    func contains(_ value: Bound) -> Bool {
        let at = _ranges._first(endingAfter: value)
        return at < _ranges.count && _ranges[at].lowerBound <= value
    }
    mutating func insert(contentsOf range: Range<Bound>) {
        if range.isEmpty { return }
        var low = _ranges._first(endingAfter: range.lowerBound)
        // One that ends where this begins is one with it
        if low > 0 && _ranges[low - 1].upperBound == range.lowerBound { low -= 1 }
        var high = low
        while high < _ranges.count && _ranges[high].lowerBound <= range.upperBound { high += 1 }
        let whole = low == high ? range : Swift.min(_ranges[low].lowerBound, range.lowerBound)..<Swift.max(_ranges[high - 1].upperBound, range.upperBound)
        _ranges._storage.replaceSubrange(low..<high, with: CollectionOfOne(whole))
    }
    mutating func remove(contentsOf range: Range<Bound>) {
        if range.isEmpty { return }
        let low = _ranges._first(endingAfter: range.lowerBound)
        var high = low
        var left: [Range<Bound>] = []
        while high < _ranges.count && _ranges[high].lowerBound < range.upperBound {
            let one = _ranges[high]
            if one.lowerBound < range.lowerBound { left.append(one.lowerBound..<range.lowerBound) }
            if range.upperBound < one.upperBound { left.append(range.upperBound..<one.upperBound) }
            high += 1
        }
        _ranges._storage.replaceSubrange(low..<high, with: left)
    }

    mutating func formUnion(_ other: RangeSet<Bound>) { for one in other._ranges { insert(contentsOf: one) } }
    mutating func formIntersection(_ other: RangeSet<Bound>) { self = intersection(other) }
    mutating func formSymmetricDifference(_ other: RangeSet<Bound>) { self = symmetricDifference(other) }
    mutating func subtract(_ other: RangeSet<Bound>) { for one in other._ranges { remove(contentsOf: one) } }
    func union(_ other: RangeSet<Bound>) -> RangeSet<Bound> {
        var out = self
        out.formUnion(other)
        return out
    }
    func intersection(_ other: RangeSet<Bound>) -> RangeSet<Bound> {
        var out: [Range<Bound>] = []
        var a = 0, b = 0
        while a < _ranges.count && b < other._ranges.count {
            let one = _ranges[a], two = other._ranges[b]
            if one.overlaps(two) { out.append(one.clamped(to: two)) }
            if one.upperBound < two.upperBound { a += 1 } else { b += 1 }
        }
        return RangeSet(_sorted: out)
    }
    func symmetricDifference(_ other: RangeSet<Bound>) -> RangeSet<Bound> { return subtracting(other).union(other.subtracting(self)) }
    func subtracting(_ other: RangeSet<Bound>) -> RangeSet<Bound> {
        var out = self
        out.subtract(other)
        return out
    }
    func isSubset(of other: RangeSet<Bound>) -> Bool { return intersection(other) == self }
    func isSuperset(of other: RangeSet<Bound>) -> Bool { return other.isSubset(of: self) }
    func isStrictSubset(of other: RangeSet<Bound>) -> Bool { return self != other && isSubset(of: other) }
    func isStrictSuperset(of other: RangeSet<Bound>) -> Bool { return other.isStrictSubset(of: self) }
    func isDisjoint(_ other: RangeSet<Bound>) -> Bool { return intersection(other).isEmpty }
}
extension RangeSet: CustomStringConvertible {
    var description: String { return _ranges.description }
}
extension RangeSet: Hashable where Bound: Hashable {}
extension RangeSet.Ranges: Hashable where Bound: Hashable {}
extension RangeSet: Sendable where Bound: Sendable {}
extension RangeSet.Ranges: Sendable where Bound: Sendable {}
extension RangeSet {
    init<S: Sequence, C: Collection>(_ indices: S, within collection: C) where S.Element == C.Index, C.Index == Bound {
        self.init()
        for one in indices { insert(one, within: collection) }
    }
    @discardableResult mutating func insert<C: Collection>(_ index: Bound, within collection: C) -> Bool where C.Index == Bound {
        if contains(index) { return false }
        insert(contentsOf: index..<collection.index(after: index))
        return true
    }
    mutating func remove<C: Collection>(_ index: Bound, within collection: C) where C.Index == Bound {
        remove(contentsOf: index..<collection.index(after: index))
    }
}

struct DiscontiguousSlice<Base: Collection>: Collection, CustomStringConvertible {
    typealias SubSequence = DiscontiguousSlice<Base>
    struct Index: Comparable, CustomStringConvertible {
        let base: Base.Index
        let _rangeOffset: Int
        static func == (a: Index, b: Index) -> Bool { return a.base == b.base }
        static func < (a: Index, b: Index) -> Bool { return a.base < b.base }
        var description: String { return "<base: \(String(reflecting: base)), rangeOffset: \(_rangeOffset)>" }
    }
    var _base: Base
    let subranges: RangeSet<Base.Index>
    var base: Base { return _base }
    var startIndex: Index { return subranges.isEmpty ? endIndex : Index(base: subranges.ranges[0].lowerBound, _rangeOffset: 0) }
    var endIndex: Index { return Index(base: _base.endIndex, _rangeOffset: subranges.ranges.endIndex) }
    func index(after i: Index) -> Index {
        let next = _base.index(after: i.base)
        if next != subranges.ranges[i._rangeOffset].upperBound { return Index(base: next, _rangeOffset: i._rangeOffset) }
        let after = i._rangeOffset + 1
        return after == subranges.ranges.count ? endIndex : Index(base: subranges.ranges[after].lowerBound, _rangeOffset: after)
    }
    var count: Int { return subranges.ranges.reduce(0) { $0 + _base.distance(from: $1.lowerBound, to: $1.upperBound) } }
    subscript(i: Index) -> Base.Element { return _base[i.base] }
    subscript(bounds: Range<Index>) -> DiscontiguousSlice<Base> {
        return DiscontiguousSlice(_base: _base, subranges: subranges.intersection(RangeSet(bounds.lowerBound.base..<bounds.upperBound.base)))
    }
    var description: String { return Array(self).description }
}
extension DiscontiguousSlice.Index: Hashable where Base.Index: Hashable {
    func hash(into hasher: inout Hasher) { hasher.combine(base) }
}
extension DiscontiguousSlice: BidirectionalCollection where Base: BidirectionalCollection {
    func index(before i: Index) -> Index {
        let at = i._rangeOffset
        if at < subranges.ranges.count && i.base != subranges.ranges[at].lowerBound { return Index(base: _base.index(before: i.base), _rangeOffset: at) }
        return Index(base: _base.index(before: subranges.ranges[at - 1].upperBound), _rangeOffset: at - 1)
    }
}
extension DiscontiguousSlice: Equatable where Base.Element: Equatable {
    static func == (a: DiscontiguousSlice<Base>, b: DiscontiguousSlice<Base>) -> Bool { return a.elementsEqual(b) }
}
extension DiscontiguousSlice: Hashable where Base.Element: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(count)
        for one in self { hasher.combine(one) }
    }
}
extension DiscontiguousSlice: Sendable where Base: Sendable, Base.Index: Sendable {}
extension DiscontiguousSlice.Index: Sendable where Base.Index: Sendable {}

extension Collection {
    subscript(subranges: RangeSet<Index>) -> DiscontiguousSlice<Self> { return DiscontiguousSlice(_base: self, subranges: subranges) }
    func indices(where predicate: (Element) throws -> Bool) rethrows -> RangeSet<Index> {
        var out: [Range<Index>] = []
        var from: Index? = nil
        var at = startIndex
        while at != endIndex {
            if try predicate(self[at]) {
                if from == nil { from = at }
            } else if let low = from {
                out.append(low..<at)
                from = nil
            }
            formIndex(after: &at)
        }
        if let low = from { out.append(low..<at) }
        return RangeSet(_sorted: out)
    }
}
extension Collection where Element: Equatable {
    func indices(of element: Element) -> RangeSet<Index> { return indices(where: { $0 == element }) }
}
extension RangeReplaceableCollection {
    mutating func removeSubranges(_ subranges: RangeSet<Index>) {
        if subranges.isEmpty { return }
        var kept = Self()
        var at = startIndex
        for one in subranges.ranges {
            kept.append(contentsOf: self[at..<one.lowerBound])
            at = one.upperBound
        }
        kept.append(contentsOf: self[at..<endIndex])
        self = kept
    }
}
extension MutableCollection {
    // What is at them goes together to `insertionPoint`; all keep their order
    @discardableResult mutating func moveSubranges(_ subranges: RangeSet<Index>, to insertionPoint: Index) -> Range<Index> {
        let moved = Array(self[subranges])
        let low = distance(from: startIndex, to: insertionPoint) - subranges.intersection(RangeSet(startIndex..<insertionPoint)).ranges.reduce(0) { $0 + distance(from: $1.lowerBound, to: $1.upperBound) }
        let rest = Array(self[RangeSet(startIndex..<endIndex).subtracting(subranges)])
        var at = startIndex
        var first = startIndex, last = startIndex
        for one in rest[..<low] { self[at] = one; formIndex(after: &at) }
        first = at
        for one in moved { self[at] = one; formIndex(after: &at) }
        last = at
        for one in rest[low...] { self[at] = one; formIndex(after: &at) }
        return first..<last
    }
}
