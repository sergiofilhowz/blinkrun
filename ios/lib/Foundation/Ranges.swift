public let NSNotFound = Int.max
public let NSIntegerMax = Int.max, NSIntegerMin = Int.min, NSUIntegerMax = UInt.max
public let NSFoundationVersionNumber = 5027.1, kCFCoreFoundationVersionNumber = 5027.1
public let NSFoundationVersionNumber_iOS_7_1 = 1047.25, NSFoundationVersionNumber_iOS_8_0 = 1140.11, NSFoundationVersionNumber_iOS_8_x_Max = 1199, NSFoundationVersionNumber_iOS_9_0 = 1240.1, NSFoundationVersionNumber_iOS_9_x_Max = 1299
public let kCFCoreFoundationVersionNumber_iOS_8_0 = 1140.1, kCFCoreFoundationVersionNumber_iOS_8_x_Max = 1199, kCFCoreFoundationVersionNumber_iOS_9_0 = 1240.1, kCFCoreFoundationVersionNumber_iOS_9_4 = 1280.38
public typealias NSRangePointer = UnsafeMutablePointer<NSRange>

/// Where something is in a text (in UTF-16 units) or a list, as Objective-C says it.
@_foreign("_NSRange") public struct NSRange: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public var location: Int, length: Int
    public init() { (location, length) = (0, 0) }
    public init(location: Int, length: Int) { (self.location, self.length) = (location, length) }

    public init<R: RangeExpression>(_ r: R) where R.Bound: FixedWidthInteger {
        let r = r.relative(to: 0..<R.Bound.max)
        self.init(location: Int(r.lowerBound), length: Int(r.upperBound - r.lowerBound))
    }
    public init<R: RangeExpression, S: StringProtocol>(_ r: R, in text: S) where R.Bound == S.Index {
        let r = r.relative(to: text), from = text.utf16.distance(from: text.startIndex, to: r.lowerBound)
        self.init(location: from, length: text.utf16.distance(from: r.lowerBound, to: r.upperBound))
    }
    /// From `{1, 2}`: the first two whole numbers there are.
    public init?(_ said: String) {
        var numbers: [Int] = [], now: Int?
        for c in said.utf8 {
            if c >= 48, c <= 57 { now = (now ?? 0) * 10 + Int(c - 48) } else if let n = now { numbers.append(n); now = nil }
        }
        if let now { numbers.append(now) }
        guard numbers.count >= 2 else { return nil }
        self.init(location: numbers[0], length: numbers[1])
    }

    public var lowerBound: Int { location }
    public var upperBound: Int { location + length }
    public func contains(_ i: Int) -> Bool { i >= location && i < location + length }
    public mutating func formUnion(_ b: NSRange) { self = union(b) }
    public func union(_ b: NSRange) -> NSRange { let from = min(location, b.location); return NSRange(location: from, length: max(upperBound, b.upperBound) - from) }
    public func intersection(_ b: NSRange) -> NSRange? {
        let from = max(location, b.location), to = min(upperBound, b.upperBound)
        guard to >= from else { return nil }
        if to == from, !(length == 0 && b.contains(location) || b.length == 0 && contains(b.location) || length == 0 && b.length == 0 && location == b.location) { return nil }
        return NSRange(location: from, length: to - from)
    }
    public var description: String { "{\(location), \(length)}" }
    public var debugDescription: String { location == NSNotFound ? "{NSNotFound, \(length)}" : description }

    public init(from decoder: any Decoder) throws { var all = try decoder.unkeyedContainer(); (location, length) = (try all.decode(Int.self), try all.decode(Int.self)) }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(location); try all.encode(length) }
}
public typealias _NSRange = NSRange

public func NSMakeRange(_ location: Int, _ length: Int) -> NSRange { NSRange(location: location, length: length) }
public func NSMaxRange(_ r: NSRange) -> Int { r.location + r.length }
public func NSLocationInRange(_ i: Int, _ r: NSRange) -> Bool { r.contains(i) }
public func NSEqualRanges(_ a: NSRange, _ b: NSRange) -> Bool { a.location == b.location && a.length == b.length }
public func NSUnionRange(_ a: NSRange, _ b: NSRange) -> NSRange { a.union(b) }
public func NSIntersectionRange(_ a: NSRange, _ b: NSRange) -> NSRange {
    let from = max(a.location, b.location), to = min(a.upperBound, b.upperBound)
    return to > from ? NSRange(location: from, length: to - from) : NSRange()
}
public func NSStringFromRange(_ r: NSRange) -> String { r.description }
public func NSRangeFromString(_ s: String) -> NSRange {
    if let r = NSRange(s) { return r }
    // One number alone is a place.
    let digits = s.utf8.drop { $0 < 48 || $0 > 57 }.prefix { $0 >= 48 && $0 <= 57 }
    return NSRange(location: Int(Substring(digits)) ?? 0, length: 0)
}

extension Range where Bound: BinaryInteger {
    public init?(_ r: NSRange) {
        guard r.location != NSNotFound else { return nil }
        self = Bound(r.location)..<Bound(r.location + r.length)
    }
}
extension Range where Bound == Int {
    public init?(_ r: NSRange) {
        guard r.location != NSNotFound else { return nil }
        self = r.location..<r.location + r.length
    }
}
extension Range where Bound == String.Index {
    public init?(_ r: NSRange, in text: String) { self.init(r, within: text) }
    public init?<S: StringProtocol>(_ r: NSRange, in text: S) { self.init(r, within: text) }
    /// An end in the middle of a character of two units is as good as any: who cuts the text there gets it from where the character starts.
    private init?<S: StringProtocol>(_ r: NSRange, within text: S) {
        let units = text.utf16
        guard r.location != NSNotFound, r.location >= 0, r.length >= 0,
              let a = units.index(units.startIndex, offsetBy: r.location, limitedBy: units.endIndex), let b = units.index(a, offsetBy: r.length, limitedBy: units.endIndex) else { return nil }
        self = a..<b
    }
}

// MARK: Sets of indices

/// Whole numbers, kept as the stretches they make.
public struct IndexSet: BidirectionalCollection, SetAlgebra, Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias Element = Int
    public typealias ReferenceType = NSIndexSet
    /// In order, none empty, none touching the next.
    var runs: [Range<Int>] = []

    public struct Index: Comparable, Hashable, CustomStringConvertible, Sendable {
        var run: Int, value: Int
        public static func < (a: Index, b: Index) -> Bool { a.run < b.run || a.run == b.run && a.value < b.value }
        public var description: String { "index \(value) in run \(run)" }
    }
    public struct RangeView: BidirectionalCollection, Equatable, Sendable {
        public typealias Index = Int
        let runs: [Range<Int>]
        public var startIndex: Int { 0 }
        public var endIndex: Int { runs.count }
        public subscript(i: Int) -> Range<Int> { runs[i] }
        public subscript(r: Range<Int>) -> Slice<RangeView> { Slice(base: self, bounds: r) }
        public func index(after i: Int) -> Int { i + 1 }
        public func index(before i: Int) -> Int { i - 1 }
    }

    public init() {}
    public init(integer: Int) { runs = [integer..<integer + 1] }
    public init(integersIn r: Range<Int>) { runs = r.isEmpty ? [] : [r] }
    public init<R: RangeExpression>(integersIn r: R) where R.Bound == Int { self.init(integersIn: Self.whole(r)) }
    public init<S: Sequence>(_ all: S) where S.Element == Int { for i in all { insert(i) } }
    public init(arrayLiteral all: Int...) { for i in all { insert(i) } }
    static func whole<R: RangeExpression>(_ r: R) -> Range<Int> where R.Bound == Int { r.relative(to: 0..<Int.max - 1) }

    public var startIndex: Index { Index(run: 0, value: runs.first?.lowerBound ?? 0) }
    public var endIndex: Index { Index(run: runs.count, value: 0) }
    public subscript(i: Index) -> Int { i.value }
    public subscript(r: Range<Index>) -> Slice<IndexSet> { Slice(base: self, bounds: r) }
    public func index(after i: Index) -> Index {
        if i.value + 1 < runs[i.run].upperBound { return Index(run: i.run, value: i.value + 1) }
        return i.run + 1 < runs.count ? Index(run: i.run + 1, value: runs[i.run + 1].lowerBound) : endIndex
    }
    public func index(before i: Index) -> Index {
        if i.run < runs.count, i.value > runs[i.run].lowerBound { return Index(run: i.run, value: i.value - 1) }
        return Index(run: i.run - 1, value: runs[i.run - 1].upperBound - 1)
    }
    public var count: Int { runs.reduce(0) { $0 + $1.count } }
    public var isEmpty: Bool { runs.isEmpty }
    public var first: Int? { runs.first?.lowerBound }
    public var last: Int? { runs.last.map { $0.upperBound - 1 } }

    /// The first stretch that ends after a number.
    func place(_ i: Int) -> Int {
        var low = 0, high = runs.count
        while low < high { let m = (low + high) / 2; if runs[m].upperBound <= i { low = m + 1 } else { high = m } }
        return low
    }
    public func contains(_ i: Int) -> Bool { let p = place(i); return p < runs.count && runs[p].lowerBound <= i }
    public func contains(integersIn r: Range<Int>) -> Bool { if r.isEmpty { return false }; let p = place(r.lowerBound); return p < runs.count && runs[p].lowerBound <= r.lowerBound && runs[p].upperBound >= r.upperBound }
    public func contains<R: RangeExpression>(integersIn r: R) -> Bool where R.Bound == Int { contains(integersIn: Self.whole(r)) }
    public func contains(integersIn s: IndexSet) -> Bool { s.runs.allSatisfy { contains(integersIn: $0) } }
    public func intersects(integersIn r: Range<Int>) -> Bool { let p = place(r.lowerBound); return !r.isEmpty && p < runs.count && runs[p].lowerBound < r.upperBound }
    public func intersects<R: RangeExpression>(integersIn r: R) -> Bool where R.Bound == Int { intersects(integersIn: Self.whole(r)) }
    public func integerGreaterThan(_ i: Int) -> Int? { integerGreaterThanOrEqualTo(i + 1) }
    public func integerGreaterThanOrEqualTo(_ i: Int) -> Int? { let p = place(i); return p < runs.count ? Swift.max(i, runs[p].lowerBound) : nil }
    public func integerLessThan(_ i: Int) -> Int? { integerLessThanOrEqualTo(i - 1) }
    public func integerLessThanOrEqualTo(_ i: Int) -> Int? {
        let p = place(i)
        if p < runs.count, runs[p].lowerBound <= i { return i }
        return p > 0 ? runs[p - 1].upperBound - 1 : nil
    }
    public func count(in r: Range<Int>) -> Int {
        var n = 0, p = place(r.lowerBound)
        while p < runs.count, runs[p].lowerBound < r.upperBound { n += runs[p].clamped(to: r).count; p += 1 }
        return n
    }
    public func count<R: RangeExpression>(in r: R) -> Int where R.Bound == Int { count(in: Self.whole(r)) }
    public func indexRange(in r: Range<Int>) -> Range<Index> {
        func at(_ i: Int) -> Index { let p = place(i); return p < runs.count ? Index(run: p, value: Swift.max(i, runs[p].lowerBound)) : endIndex }
        return r.isEmpty ? startIndex..<startIndex : at(r.lowerBound)..<at(r.upperBound)
    }
    public func indexRange<R: RangeExpression>(in r: R) -> Range<Index> where R.Bound == Int { indexRange(in: Self.whole(r)) }

    public var rangeView: RangeView { RangeView(runs: runs) }
    public func rangeView(of r: Range<Int>) -> RangeView { RangeView(runs: intersection(IndexSet(integersIn: r)).runs) }
    public func rangeView<R: RangeExpression>(of r: R) -> RangeView where R.Bound == Int { rangeView(of: Self.whole(r)) }

    @discardableResult public mutating func insert(_ i: Int) -> (inserted: Bool, memberAfterInsert: Int) {
        let there = contains(i)
        if !there { insert(integersIn: i..<i + 1) }
        return (!there, i)
    }
    @discardableResult public mutating func update(with i: Int) -> Int? { insert(i).inserted ? nil : i }
    @discardableResult public mutating func remove(_ i: Int) -> Int? {
        guard contains(i) else { return nil }
        remove(integersIn: i..<i + 1)
        return i
    }
    public mutating func removeAll() { runs = [] }
    public mutating func insert(integersIn r: Range<Int>) {
        guard !r.isEmpty else { return }
        // Those that touch it become one with it.
        let from = r.lowerBound == Int.min ? 0 : place(r.lowerBound - 1)
        var to = from, all = r
        while to < runs.count, runs[to].lowerBound <= r.upperBound { all = Swift.min(all.lowerBound, runs[to].lowerBound)..<Swift.max(all.upperBound, runs[to].upperBound); to += 1 }
        runs.replaceSubrange(from..<to, with: CollectionOfOne(all))
    }
    public mutating func insert<R: RangeExpression>(integersIn r: R) where R.Bound == Int { insert(integersIn: Self.whole(r)) }
    public mutating func remove(integersIn r: Range<Int>) {
        guard !r.isEmpty else { return }
        let from = place(r.lowerBound)
        var to = from, left: [Range<Int>] = []
        while to < runs.count, runs[to].lowerBound < r.upperBound {
            if runs[to].lowerBound < r.lowerBound { left.append(runs[to].lowerBound..<r.lowerBound) }
            if runs[to].upperBound > r.upperBound { left.append(r.upperBound..<runs[to].upperBound) }
            to += 1
        }
        runs.replaceSubrange(from..<to, with: left)
    }
    public mutating func remove(integersIn r: ClosedRange<Int>) { remove(integersIn: r.lowerBound..<r.upperBound + 1) }

    public mutating func formUnion(_ b: IndexSet) { for r in b.runs { insert(integersIn: r) } }
    public mutating func formIntersection(_ b: IndexSet) { self = intersection(b) }
    public mutating func formSymmetricDifference(_ b: IndexSet) { self = symmetricDifference(b) }
    public func union(_ b: IndexSet) -> IndexSet { var s = self; s.formUnion(b); return s }
    public func intersection(_ b: IndexSet) -> IndexSet {
        var s = IndexSet(), i = 0, j = 0
        while i < runs.count, j < b.runs.count {
            let from = Swift.max(runs[i].lowerBound, b.runs[j].lowerBound), to = Swift.min(runs[i].upperBound, b.runs[j].upperBound)
            if from < to { s.runs.append(from..<to) }
            if runs[i].upperBound < b.runs[j].upperBound { i += 1 } else { j += 1 }
        }
        return s
    }
    public func subtracting(_ b: IndexSet) -> IndexSet { var s = self; s.subtract(b); return s }
    public mutating func subtract(_ b: IndexSet) { for r in b.runs { remove(integersIn: r) } }
    public func symmetricDifference(_ b: IndexSet) -> IndexSet { union(b).subtracting(intersection(b)) }

    /// What is at or after a number moves; when that is back, what was in the way goes.
    public mutating func shift(startingAt i: Int, by delta: Int) {
        guard delta != 0 else { return }
        if delta < 0 { remove(integersIn: i + delta..<i) }
        var kept = IndexSet()
        for r in runs {
            if r.lowerBound < i { kept.insert(integersIn: r.lowerBound..<Swift.min(i, r.upperBound)) }
            if r.upperBound > i { kept.insert(integersIn: Swift.max(i, r.lowerBound) + delta..<r.upperBound + delta) }
        }
        self = kept
    }
    public func filteredIndexSet(in r: Range<Int>, includeInteger: (Int) throws -> Bool) rethrows -> IndexSet {
        var s = IndexSet()
        for one in rangeView(of: r) { for i in one where try includeInteger(i) { s.insert(i) } }
        return s
    }
    public func filteredIndexSet(in r: ClosedRange<Int>, includeInteger: (Int) throws -> Bool) rethrows -> IndexSet { try filteredIndexSet(in: r.lowerBound..<r.upperBound + 1, includeInteger: includeInteger) }
    public func filteredIndexSet(includeInteger: (Int) throws -> Bool) rethrows -> IndexSet { try filteredIndexSet(in: 0..<Int.max - 1, includeInteger: includeInteger) }

    public var description: String { "\(count) indexes" }
    public var debugDescription: String { description }

    private enum Keys: String, CodingKey { case indexes }
    private enum RunKeys: String, CodingKey { case location, length }
    public init(from decoder: any Decoder) throws {
        var all = try decoder.container(keyedBy: Keys.self).nestedUnkeyedContainer(forKey: .indexes)
        while !all.isAtEnd {
            let one = try all.nestedContainer(keyedBy: RunKeys.self), from = try one.decode(Int.self, forKey: .location)
            insert(integersIn: from..<from + (try one.decode(Int.self, forKey: .length)))
        }
    }
    public func encode(to encoder: any Encoder) throws {
        var top = encoder.container(keyedBy: Keys.self), all = top.nestedUnkeyedContainer(forKey: .indexes)
        for r in runs {
            var one = all.nestedContainer(keyedBy: RunKeys.self)
            try one.encode(r.lowerBound, forKey: .location)
            try one.encode(r.count, forKey: .length)
        }
    }
}

open class NSIndexSet: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("a set of indexes from an archive") }
    open func encode(with c: NSCoder) { unready("a set of indexes in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    var held: IndexSet
    public override init() { held = IndexSet() }
    public init(index: Int) { held = IndexSet(integer: index) }
    public init(indexesIn r: NSRange) { held = IndexSet(integersIn: r.location..<r.upperBound) }
    public init(indexSet: IndexSet) { held = indexSet }
    public func copy(with zone: NSZone? = nil) -> Any { NSIndexSet(indexSet: held) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableIndexSet(indexSet: held) }
    open var count: Int { held.count }
    open var firstIndex: Int { held.first ?? NSNotFound }
    open var lastIndex: Int { held.last ?? NSNotFound }
    open override var description: String {
        let all = held.rangeView.map { $0.count == 1 ? "\($0.lowerBound)" : "\($0.lowerBound)-\($0.upperBound - 1)" }
        return "<\(type(of: self)): \(ObjectBox.at(self))>" + (all.isEmpty ? "(no indexes)" : "[number of indexes: \(held.count) (in \(all.count) ranges), indexes: (\(all.joined(separator: " ")))]")
    }
    open func contains(_ i: Int) -> Bool { held.contains(i) }
    open func contains(in r: NSRange) -> Bool { held.contains(integersIn: r.location..<r.upperBound) }
    open func indexGreaterThanIndex(_ i: Int) -> Int { held.integerGreaterThan(i) ?? NSNotFound }
    open func indexLessThanIndex(_ i: Int) -> Int { held.integerLessThan(i) ?? NSNotFound }
    open func enumerate(options: NSEnumerationOptions = [], using f: (Int, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false)
        if options.contains(.reverse) { for i in held.reversed() { f(i, &stop); if stop.boolValue { return } } } else { for i in held { f(i, &stop); if stop.boolValue { return } } }
    }
    open func enumerateRanges(options: NSEnumerationOptions = [], using f: (NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false)
        for r in options.contains(.reverse) ? held.runs.reversed() : held.runs { f(NSRange(r), &stop); if stop.boolValue { return } }
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSIndexSet)?.held == held || o as? IndexSet == held }
    open override var hash: Int { held.hashValue }
}
open class NSMutableIndexSet: NSIndexSet, @unchecked Sendable {
    open func add(_ i: Int) { held.insert(i) }
    open func add(in r: NSRange) { held.insert(integersIn: r.location..<r.upperBound) }
    open func add(_ s: IndexSet) { held.formUnion(s) }
    open func remove(_ i: Int) { held.remove(i) }
    open func remove(in r: NSRange) { held.remove(integersIn: r.location..<r.upperBound) }
    open func remove(_ s: IndexSet) { held.subtract(s) }
    open func removeAllIndexes() { held.removeAll() }
    open func shiftIndexesStarting(at i: Int, by delta: Int) { held.shift(startingAt: i, by: delta) }
}

@_foreign public struct NSEnumerationOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let concurrent = Self(rawValue: 1), reverse = Self(rawValue: 2)
}

// MARK: A place in nested lists

public struct IndexPath: MutableCollection, RandomAccessCollection, Comparable, Hashable, Codable, ExpressibleByArrayLiteral, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias Element = Int
    public typealias Index = Int
    public typealias Indices = DefaultIndices<IndexPath>
    public typealias ReferenceType = NSIndexPath
    // Nearly all have a section and an item: those two take no list.
    private var size = 0, a = 0, b = 0, more: [Int] = []

    public init() {}
    public init(index: Int) { (size, a) = (1, index) }
    public init(indexes: [Int]) { self.init(all: indexes) }
    public init<S: Sequence>(indexes: S) where S.Element == Int { self.init(all: Array(indexes)) }
    public init(arrayLiteral indexes: Int...) { self.init(all: indexes) }
    init(_ a: Int, _ b: Int) { (size, self.a, self.b) = (2, a, b) }
    private init(all: [Int]) {
        size = all.count
        if size > 2 { more = all } else { if size > 0 { a = all[0] }; if size > 1 { b = all[1] } }
    }
    private var all: [Int] { size > 2 ? more : size == 2 ? [a, b] : size == 1 ? [a] : [] }

    public var startIndex: Int { 0 }
    public var endIndex: Int { size }
    public func index(after i: Int) -> Int { i + 1 }
    public func index(before i: Int) -> Int { i - 1 }
    public func index(_ i: Int, offsetBy n: Int) -> Int { i + n }
    public func distance(from a: Int, to b: Int) -> Int { b - a }
    public subscript(i: Int) -> Int {
        get { precondition(i >= 0 && i < size, "Index \(i) out of bounds of count \(size)"); return size > 2 ? more[i] : i == 0 ? a : b }
        set { precondition(i >= 0 && i < size, "Index \(i) out of bounds of count \(size)"); if size > 2 { more[i] = newValue } else if i == 0 { a = newValue } else { b = newValue } }
    }
    public subscript(r: Range<Int>) -> IndexPath {
        get { IndexPath(all: Array(all[r])) }
        set { var v = all; v.replaceSubrange(r, with: newValue.all); self = IndexPath(all: v) }
    }
    public func dropLast() -> IndexPath { IndexPath(all: all.dropLast()) }
    public mutating func append(_ i: Int) { self = appending(i) }
    public mutating func append(_ o: IndexPath) { self = appending(o) }
    public mutating func append(_ o: [Int]) { self = appending(o) }
    public func appending(_ i: Int) -> IndexPath { size == 0 ? IndexPath(index: i) : size == 1 ? IndexPath(a, i) : IndexPath(all: all + [i]) }
    public func appending(_ o: IndexPath) -> IndexPath { IndexPath(all: all + o.all) }
    public func appending(_ o: [Int]) -> IndexPath { IndexPath(all: all + o) }
    public static func + (a: IndexPath, b: IndexPath) -> IndexPath { a.appending(b) }
    public static func += (a: inout IndexPath, b: IndexPath) { a.append(b) }
    public func compare(_ o: IndexPath) -> ComparisonResult { self == o ? .orderedSame : self < o ? .orderedAscending : .orderedDescending }
    public static func < (a: IndexPath, b: IndexPath) -> Bool { a.lexicographicallyPrecedes(b) }
    public var description: String { all.description }
    public var debugDescription: String { all.description }

    public init(from decoder: any Decoder) throws { self.init(all: try decoder.container(keyedBy: Keys.self).decode([Int].self, forKey: .indexes)) }
    public func encode(to encoder: any Encoder) throws { var one = encoder.container(keyedBy: Keys.self); try one.encode(all, forKey: .indexes) }
    private enum Keys: String, CodingKey { case indexes }
}
/// As UIKit has them.
extension IndexPath {
    public init(row: Int, section: Int) { self.init(section, row) }
    public init(item: Int, section: Int) { self.init(section, item) }
    public var section: Int { get { self[0] } set { self[0] = newValue } }
    public var row: Int { get { item } set { self[1] = newValue } }
    /// That of a whole section, or of a whole collection, has none.
    public var item: Int { get { count > 1 ? self[1] : NSNotFound } set { self[1] = newValue } }
}
open class NSIndexPath: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("an index path from an archive") }
    open func encode(with c: NSCoder) { unready("an index path in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    let held: IndexPath
    public init(indexPath: IndexPath) { held = indexPath }
    public override convenience init() { self.init(indexPath: IndexPath()) }
    public convenience init(index: Int) { self.init(indexPath: IndexPath(index: index)) }
    public convenience init(indexes: UnsafePointer<Int>?, length: Int) { self.init(indexPath: IndexPath(indexes: Array(UnsafeBufferPointer(start: indexes, count: indexes == nil ? 0 : length)))) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open var length: Int { held.count }
    open override var description: String { "<\(type(of: self)): \(ObjectBox.at(self))> {length = \(held.count), path = \(held.map { "\($0)" }.joined(separator: " - "))}" }
    open func index(atPosition p: Int) -> Int { p < held.count ? held[p] : NSNotFound }
    public convenience init(row: Int, section: Int) { self.init(indexPath: IndexPath(row: row, section: section)) }
    public convenience init(item: Int, section: Int) { self.init(indexPath: IndexPath(item: item, section: section)) }
    public var section: Int { held.section }
    public var row: Int { held.row }
    public var item: Int { held.item }
    open func compare(_ o: IndexPath) -> ComparisonResult { held.compare(o) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSIndexPath)?.held == held || o as? IndexPath == held }
    open override var hash: Int { held.hashValue }
}
extension IndexPath: ObjectBridged { public func _bridgeToObjectiveC() -> NSIndexPath { NSIndexPath(indexPath: self) }; public static func from(_ o: NSIndexPath) -> IndexPath? { o.held } }
