protocol IteratorProtocol<Element> {
    associatedtype Element
    mutating func next() -> Element?
}

protocol Sequence<Element> {
    associatedtype Element
    associatedtype Iterator: IteratorProtocol where Iterator.Element == Element
    func makeIterator() -> Iterator
    var underestimatedCount: Int { get }
    func _customContainsEquatableElement(_ element: Element) -> Bool?
    // A collection is gone through by its places, where a sequence has only its iterator.
    func _mapByPlaces<T, E: Error>(_ transform: (Element) throws(E) -> T) throws(E) -> [T]?
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R?
}
extension Sequence where Self: IteratorProtocol {
    typealias Iterator = Self
    func makeIterator() -> Self { return self }
}

extension Sequence {
    var underestimatedCount: Int { return 0 }
    func _customContainsEquatableElement(_ element: Element) -> Bool? { return nil }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R? { return nil }
    @inline(__always) func _mapByPlaces<T, E: Error>(_ transform: (Element) throws(E) -> T) throws(E) -> [T]? { return nil }
    func map<T, E: Error>(_ transform: (Element) throws(E) -> T) throws(E) -> [T] {
        if let out = try _mapByPlaces(transform) { return out }
        var out = [T]()
        out.reserveCapacity(underestimatedCount)
        for one in self { out.append(try transform(one)) }
        return out
    }
    func filter(_ isIncluded: (Element) throws -> Bool) rethrows -> [Element] {
        var out = [Element]()
        for one in self where try isIncluded(one) { out.append(one) }
        return out
    }
    func forEach(_ body: (Element) throws -> Void) rethrows {
        for one in self { try body(one) }
    }
    func first(where predicate: (Element) throws -> Bool) rethrows -> Element? {
        for one in self where try predicate(one) { return one }
        return nil
    }
    func contains(where predicate: (Element) throws -> Bool) rethrows -> Bool {
        for one in self where try predicate(one) { return true }
        return false
    }
    func allSatisfy(_ predicate: (Element) throws -> Bool) rethrows -> Bool {
        for one in self where try !predicate(one) { return false }
        return true
    }
    func count<E: Error>(where predicate: (Element) throws(E) -> Bool) throws(E) -> Int {
        var n = 0
        for one in self where try predicate(one) { n += 1 }
        return n
    }
    func reduce<Result>(_ initialResult: Result, _ nextPartialResult: (Result, Element) throws -> Result) rethrows -> Result {
        var out = initialResult
        for one in self { out = try nextPartialResult(out, one) }
        return out
    }
    func reduce<Result>(into initialResult: Result, _ updateAccumulatingResult: (inout Result, Element) throws -> ()) rethrows -> Result {
        var out = initialResult
        for one in self { try updateAccumulatingResult(&out, one) }
        return out
    }
    func flatMap<S: Sequence>(_ transform: (Element) throws -> S) rethrows -> [S.Element] {
        var out = [S.Element]()
        for one in self { out.append(contentsOf: try transform(one)) }
        return out
    }
    func compactMap<T>(_ transform: (Element) throws -> T?) rethrows -> [T] {
        var out = [T]()
        for one in self {
            if let made = try transform(one) { out.append(made) }
        }
        return out
    }
    func enumerated() -> EnumeratedSequence<Self> { return EnumeratedSequence(_base: self) }
    func reversed() -> [Element] {
        var out = Array(self)
        out.reverse()
        return out
    }
    func min(by areInIncreasingOrder: (Element, Element) throws -> Bool) rethrows -> Element? {
        var it = makeIterator()
        guard var least = it.next() else { return nil }
        while let one = it.next() {
            if try areInIncreasingOrder(one, least) { least = one }
        }
        return least
    }
    func max(by areInIncreasingOrder: (Element, Element) throws -> Bool) rethrows -> Element? {
        var it = makeIterator()
        guard var most = it.next() else { return nil }
        while let one = it.next() {
            if try areInIncreasingOrder(most, one) { most = one }
        }
        return most
    }
    func sorted(by areInIncreasingOrder: (Element, Element) throws -> Bool) rethrows -> [Element] {
        var out = Array(self)
        try out.sort(by: areInIncreasingOrder)
        return out
    }
    func shuffled() -> [Element] {
        var out = Array(self)
        out.shuffle()
        return out
    }
    func shuffled<G: RandomNumberGenerator>(using source: inout G) -> [Element] {
        var out = Array(self)
        out.shuffle(using: &source)
        return out
    }
    func dropFirst(_ k: Int = 1) -> DropFirstSequence<Self> { return DropFirstSequence(self, dropping: k) }
    func dropLast(_ k: Int = 1) -> [Element] {
        let all = Array(self)
        return Array(all[0..<Swift.max(0, all.count - k)])
    }
    func prefix(_ maxLength: Int) -> PrefixSequence<Self> { return PrefixSequence(self, maxLength: maxLength) }
    func suffix(_ maxLength: Int) -> [Element] {
        let all = Array(self)
        return Array(all[Swift.max(0, all.count - maxLength)..<all.count])
    }
    func prefix(while predicate: (Element) throws -> Bool) rethrows -> [Element] {
        var out = [Element]()
        for one in self {
            if try !predicate(one) { break }
            out.append(one)
        }
        return out
    }
    func drop(while predicate: (Element) throws -> Bool) rethrows -> DropWhileSequence<Self> {
        var it = makeIterator()
        var one = it.next()
        while let x = one, try predicate(x) { one = it.next() }
        return DropWhileSequence(_iterator: it, _next: one)
    }
    func split(maxSplits: Int = Int.max, omittingEmptySubsequences: Bool = true, whereSeparator isSeparator: (Element) throws -> Bool) rethrows -> [ArraySlice<Element>] {
        return try Array(self).split(maxSplits: maxSplits, omittingEmptySubsequences: omittingEmptySubsequences, whereSeparator: isSeparator)
    }
    func starts<P: Sequence>(with prefix: P, by areEquivalent: (Element, P.Element) throws -> Bool) rethrows -> Bool {
        var it = makeIterator()
        for wanted in prefix {
            guard let one = it.next() else { return false }
            if try !areEquivalent(one, wanted) { return false }
        }
        return true
    }
    func elementsEqual<O: Sequence>(_ other: O, by areEquivalent: (Element, O.Element) throws -> Bool) rethrows -> Bool {
        var a = makeIterator()
        var b = other.makeIterator()
        while true {
            switch (a.next(), b.next()) {
            case (let x?, let y?): if try !areEquivalent(x, y) { return false }
            case (nil, nil): return true
            default: return false
            }
        }
    }
    func lexicographicallyPrecedes<O: Sequence>(_ other: O, by areInIncreasingOrder: (Element, Element) throws -> Bool) rethrows -> Bool where O.Element == Element {
        var a = makeIterator()
        var b = other.makeIterator()
        while true {
            if let x = a.next() {
                guard let y = b.next() else { return false }
                if try areInIncreasingOrder(x, y) { return true }
                if try areInIncreasingOrder(y, x) { return false }
            } else {
                return b.next() != nil
            }
        }
    }
    var lazy: LazySequence<Self> { return LazySequence(_base: self) }
    func _copyToContiguousArray() -> ContiguousArray<Element> { return ContiguousArray(self) }
}
extension Sequence where Element: Equatable {
    func contains(_ element: Element) -> Bool {
        if let known = _customContainsEquatableElement(element) { return known }
        for one in self where one == element { return true }
        return false
    }
    // Whether two that lie in memory begin with the same, both being as long where `whole`; nil where one has to go through them
    private func _beginsAs<O: Sequence>(_ other: O, _ whole: Bool) -> Bool? where O.Element == Element {
        if !_isBits(Element.self) { return nil }
        let known = withContiguousStorageIfAvailable { a in
            other.withContiguousStorageIfAvailable { b in (whole ? a.count == b.count : a.count >= b.count) && (b.count == 0 || _compareBytes(a._from, b._from, b.count * _stride(Element.self)) == 0) }
        }
        return known ?? nil
    }
    func starts<P: Sequence>(with prefix: P) -> Bool where P.Element == Element { return _beginsAs(prefix, false) ?? starts(with: prefix, by: ==) }
    func elementsEqual<O: Sequence>(_ other: O) -> Bool where O.Element == Element { return _beginsAs(other, true) ?? elementsEqual(other, by: ==) }
    func split(separator: Element, maxSplits: Int = Int.max, omittingEmptySubsequences: Bool = true) -> [ArraySlice<Element>] {
        return split(maxSplits: maxSplits, omittingEmptySubsequences: omittingEmptySubsequences, whereSeparator: { $0 == separator })
    }
}
extension Sequence where Element: Comparable {
    func min() -> Element? { return self.min(by: { $0 < $1 }) }
    func max() -> Element? { return self.max(by: { $0 < $1 }) }
    func sorted() -> [Element] {
        var out = Array(self)
        out.sort()
        return out
    }
    func lexicographicallyPrecedes<O: Sequence>(_ other: O) -> Bool where O.Element == Element { return lexicographicallyPrecedes(other, by: { $0 < $1 }) }
}
extension Sequence where Element: Sequence {
    func joined() -> FlattenSequence<Self> { return FlattenSequence(_base: self) }
    func joined<S: Sequence>(separator: S) -> JoinedSequence<Self> where S.Element == Element.Element { return JoinedSequence(base: self, separator: separator) }
}
extension Sequence where Element: StringProtocol {
    func joined(separator: String = "") -> String {
        var out = ""
        var begun = false
        for one in self {
            if begun { out.append(separator) }
            begun = true
            out.append(contentsOf: one)
        }
        return out
    }
}

struct EnumeratedSequence<Base: Sequence>: Sequence {
    typealias Element = (offset: Int, element: Base.Element)
    let _base: Base
    struct Iterator: IteratorProtocol {
        typealias Element = (offset: Int, element: Base.Element)
        var _base: Base.Iterator
        var _count: Int
        mutating func next() -> (offset: Int, element: Base.Element)? {
            guard let one = _base.next() else { return nil }
            let at = _count
            _count += 1
            return (offset: at, element: one)
        }
    }
    func makeIterator() -> Iterator { return Iterator(_base: _base.makeIterator(), _count: 0) }
    var underestimatedCount: Int { return _base.underestimatedCount }
}
extension EnumeratedSequence: Collection where Base: Collection {
    struct Index: Comparable {
        let base: Base.Index
        // 0 at the end, as nobody has counted
        let _offset: Int
        @inline(__always) static func == (a: Index, b: Index) -> Bool { return a.base == b.base }
        @inline(__always) static func < (a: Index, b: Index) -> Bool { return a.base < b.base }
    }
    var startIndex: Index { return Index(base: _base.startIndex, _offset: 0) }
    var endIndex: Index { return Index(base: _base.endIndex, _offset: 0) }
    var count: Int { return _base.count }
    var isEmpty: Bool { return _base.isEmpty }
    func _offset(of index: Index) -> Int { return index.base == _base.endIndex ? _base.count : index._offset }
    func distance(from start: Index, to end: Index) -> Int {
        if start.base == _base.endIndex || end.base == _base.endIndex { return _base.distance(from: start.base, to: end.base) }
        return end._offset - start._offset
    }
    func index(after index: Index) -> Index { return Index(base: _base.index(after: index.base), _offset: index._offset + 1) }
    func index(_ i: Index, offsetBy distance: Int) -> Index {
        let base = _base.index(i.base, offsetBy: distance)
        return Index(base: base, _offset: (distance < 0 ? _offset(of: i) : i._offset) + distance)
    }
    func index(_ i: Index, offsetBy distance: Int, limitedBy limit: Index) -> Index? {
        guard let base = _base.index(i.base, offsetBy: distance, limitedBy: limit.base) else { return nil }
        return Index(base: base, _offset: (distance < 0 ? _offset(of: i) : i._offset) + distance)
    }
    subscript(position: Index) -> (offset: Int, element: Base.Element) { return (offset: position._offset, element: _base[position.base]) }
}
extension EnumeratedSequence: BidirectionalCollection where Base: RandomAccessCollection {
    func index(before index: Index) -> Index { return Index(base: _base.index(before: index.base), _offset: _offset(of: index) - 1) }
}
extension EnumeratedSequence: RandomAccessCollection where Base: RandomAccessCollection {}

struct Zip2Sequence<Sequence1: Sequence, Sequence2: Sequence>: Sequence {
    typealias Element = (Sequence1.Element, Sequence2.Element)
    let _sequence1: Sequence1
    let _sequence2: Sequence2
    struct Iterator: IteratorProtocol {
        typealias Element = (Sequence1.Element, Sequence2.Element)
        var _sequence1: Sequence1.Iterator
        var _sequence2: Sequence2.Iterator
        mutating func next() -> (Sequence1.Element, Sequence2.Element)? {
            guard let a = _sequence1.next(), let b = _sequence2.next() else { return nil }
            return (a, b)
        }
    }
    func makeIterator() -> Iterator { return Iterator(_sequence1: _sequence1.makeIterator(), _sequence2: _sequence2.makeIterator()) }
    var underestimatedCount: Int { return Swift.min(_sequence1.underestimatedCount, _sequence2.underestimatedCount) }
}
func zip<A: Sequence, B: Sequence>(_ a: A, _ b: B) -> Zip2Sequence<A, B> { return Zip2Sequence(_sequence1: a, _sequence2: b) }

struct DropFirstSequence<Base: Sequence>: Sequence {
    typealias Element = Base.Element
    let _base: Base
    let _limit: Int
    init(_ base: Base, dropping limit: Int) {
        precondition(limit >= 0, "Can't drop a negative number of elements from a sequence")
        _base = base
        _limit = limit
    }
    func dropFirst(_ k: Int) -> DropFirstSequence<Base> { return DropFirstSequence(_base, dropping: _limit + k) }
    func makeIterator() -> Base.Iterator {
        var it = _base.makeIterator()
        var n = 0
        while n < _limit, it.next() != nil { n += 1 }
        return it
    }
}
struct PrefixSequence<Base: Sequence>: Sequence {
    typealias Element = Base.Element
    let _base: Base
    let _limit: Int
    init(_ base: Base, maxLength: Int) {
        precondition(maxLength >= 0, "Can't take a prefix of negative length from a sequence")
        _base = base
        _limit = maxLength
    }
    func prefix(_ maxLength: Int) -> PrefixSequence<Base> { return PrefixSequence(_base, maxLength: Swift.min(maxLength, _limit)) }
    struct Iterator: IteratorProtocol {
        typealias Element = Base.Element
        var _base: Base.Iterator
        var _left: Int
        mutating func next() -> Base.Element? {
            if _left <= 0 { return nil }
            _left -= 1
            return _base.next()
        }
    }
    func makeIterator() -> Iterator { return Iterator(_base: _base.makeIterator(), _left: _limit) }
}
struct DropWhileSequence<Base: Sequence>: Sequence {
    typealias Element = Base.Element
    let _iterator: Base.Iterator
    let _next: Base.Element?
    struct Iterator: IteratorProtocol {
        typealias Element = Base.Element
        var _iterator: Base.Iterator
        var _next: Base.Element?
        mutating func next() -> Base.Element? {
            guard let one = _next else { return nil }
            _next = _iterator.next()
            return one
        }
    }
    func makeIterator() -> Iterator { return Iterator(_iterator: _iterator, _next: _next) }
}
struct FlattenSequence<Base: Sequence>: Sequence where Base.Element: Sequence {
    typealias Element = Base.Element.Element
    let _base: Base
    struct Iterator: IteratorProtocol {
        typealias Element = Base.Element.Element
        var _base: Base.Iterator
        var _inner: Base.Element.Iterator?
        mutating func next() -> Base.Element.Element? {
            while true {
                if _inner != nil {
                    if let one = _inner!.next() { return one }
                }
                guard let more = _base.next() else { return nil }
                _inner = more.makeIterator()
            }
        }
    }
    func makeIterator() -> Iterator { return Iterator(_base: _base.makeIterator(), _inner: nil) }
}
typealias FlattenCollection<T: Collection> = FlattenSequence<T> where T.Element: Collection
extension FlattenSequence: Collection where Base: Collection, Base.Element: Collection {
    struct Index: Comparable {
        let _outer: Base.Index
        let _inner: Base.Element.Index?
        static func == (a: Index, b: Index) -> Bool { return a._outer == b._outer && a._inner == b._inner }
        static func < (a: Index, b: Index) -> Bool {
            if a._outer != b._outer { return a._outer < b._outer }
            guard let x = a._inner else { return false }
            guard let y = b._inner else { return true }
            return x < y
        }
    }
    func _settle(_ outer: Base.Index) -> Index {
        var at = outer
        while at != _base.endIndex {
            let inner = _base[at]
            if !inner.isEmpty { return Index(_outer: at, _inner: inner.startIndex) }
            at = _base.index(after: at)
        }
        return Index(_outer: at, _inner: nil)
    }
    // To say more, all would have to be gone through
    var underestimatedCount: Int { return 0 }
    var startIndex: Index { return _settle(_base.startIndex) }
    var endIndex: Index { return Index(_outer: _base.endIndex, _inner: nil) }
    func index(after i: Index) -> Index {
        let inner = _base[i._outer]
        let next = inner.index(after: i._inner!)
        if next != inner.endIndex { return Index(_outer: i._outer, _inner: next) }
        return _settle(_base.index(after: i._outer))
    }
    subscript(i: Index) -> Base.Element.Element { return _base[i._outer][i._inner!] }
}
extension FlattenSequence.Index: Hashable where Base.Index: Hashable, Base.Element.Index: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(_outer)
        hasher.combine(_inner)
    }
}
extension FlattenSequence: BidirectionalCollection where Base: BidirectionalCollection, Base.Element: BidirectionalCollection {
    func index(before i: Index) -> Index {
        var at = i._outer
        if let inner = i._inner, inner != _base[at].startIndex { return Index(_outer: at, _inner: _base[at].index(before: inner)) }
        while true {
            _base.formIndex(before: &at)
            let items = _base[at]
            if !items.isEmpty { return Index(_outer: at, _inner: items.index(before: items.endIndex)) }
        }
    }
}
struct JoinedSequence<Base: Sequence>: Sequence where Base.Element: Sequence {
    typealias Element = Base.Element.Element
    let _base: Base
    let _separator: ContiguousArray<Element>
    init<S: Sequence>(base: Base, separator: S) where S.Element == Element { _base = base; _separator = ContiguousArray(separator) }
    struct Iterator: IteratorProtocol {
        typealias Element = Base.Element.Element
        var _base: Base.Iterator
        var _inner: Base.Element.Iterator?
        var _next: Base.Element.Iterator?
        let _separator: ContiguousArray<Base.Element.Element>
        var _at: Int
        init<S: Sequence>(base: Base.Iterator, separator: S) where S.Element == Base.Element.Element {
            _base = base
            _separator = ContiguousArray(separator)
            _at = _separator.count
        }
        mutating func next() -> Base.Element.Element? {
            while true {
                if _at < _separator.count {
                    _at += 1
                    return _separator[_at - 1]
                }
                if let begun = _next {
                    _inner = begun
                    _next = nil
                }
                if let one = _inner?.next() { return one }
                let first = _inner == nil
                // What follows is known before the separator is given: after the last there is none
                guard let more = _base.next() else { return nil }
                if first { _inner = more.makeIterator() } else {
                    _next = more.makeIterator()
                    _at = 0
                }
            }
        }
    }
    func makeIterator() -> Iterator { return Iterator(base: _base.makeIterator(), separator: _separator) }
}

func sequence<T>(first: T, next: @escaping (T) -> T?) -> UnfoldFirstSequence<T> {
    return UnfoldSequence(_state: (first, true), _next: { (state: inout (T?, Bool)) -> T? in
        if state.1 {
            state.1 = false
            return state.0
        }
        if let one = state.0 { state.0 = next(one) }
        return state.0
    })
}
func sequence<T, State>(state: State, next: @escaping (inout State) -> T?) -> UnfoldSequence<T, State> {
    return UnfoldSequence(_state: state, _next: next)
}
typealias UnfoldFirstSequence<T> = UnfoldSequence<T, (T?, Bool)>
struct UnfoldSequence<Element, State>: Sequence, IteratorProtocol {
    var _state: State
    let _next: (inout State) -> Element?
    var _done = false
    init(_state: State, _next: @escaping (inout State) -> Element?) { self._state = _state; self._next = _next }
    mutating func next() -> Element? {
        if _done { return nil }
        if let one = _next(&_state) { return one }
        _done = true
        return nil
    }
}
func repeatElement<T>(_ element: T, count n: Int) -> Repeated<T> { return Repeated(count: n, repeatedValue: element) }
struct Repeated<Element>: RandomAccessCollection {
    let count: Int
    let repeatedValue: Element
    typealias Index = Int
    typealias Indices = Range<Int>
    var startIndex: Int { return 0 }
    var endIndex: Int { return count }
    func index(after i: Int) -> Int { return i + 1 }
    func index(before i: Int) -> Int { return i - 1 }
    func index(_ i: Int, offsetBy n: Int) -> Int { return i + n }
    func distance(from a: Int, to b: Int) -> Int { return b - a }
    subscript(position: Int) -> Element { return repeatedValue }
}
struct CollectionOfOne<Element>: RandomAccessCollection, MutableCollection {
    var _element: Element
    typealias Index = Int
    typealias Indices = Range<Int>
    init(_ element: Element) { _element = element }
    var startIndex: Int { return 0 }
    var endIndex: Int { return 1 }
    func index(after i: Int) -> Int { return i + 1 }
    func index(before i: Int) -> Int { return i - 1 }
    subscript(position: Int) -> Element { get { return _element } set { _element = newValue } }
}
extension CollectionOfOne: Equatable where Element: Equatable {}
extension CollectionOfOne: Hashable where Element: Hashable {}
struct EmptyCollection<Element>: RandomAccessCollection, Hashable {
    struct Iterator: IteratorProtocol, Sequence {
        init() {}
        mutating func next() -> Element? { return nil }
    }
    typealias Index = Int
    typealias Indices = Range<Int>
    init() {}
    func makeIterator() -> Iterator { return Iterator() }
    static func == (a: EmptyCollection, b: EmptyCollection) -> Bool { return true }
    func hash(into hasher: inout Hasher) {}
    var startIndex: Int { return 0 }
    var endIndex: Int { return 0 }
    func index(after i: Int) -> Int { fatalError("Index out of range") }
    func index(before i: Int) -> Int { fatalError("Index out of range") }
    subscript(position: Int) -> Element { fatalError("Index out of range") }
}

// ---- any sequence ----

struct AnyIterator<Element>: IteratorProtocol, Sequence {
    let _next: () -> Element?
    init(_ body: @escaping () -> Element?) { _next = body }
    init<I: IteratorProtocol>(_ base: I) where I.Element == Element {
        var it = base
        _next = { it.next() }
    }
    func next() -> Element? { return _next() }
}
// What is left in an iterator
struct IteratorSequence<Base: IteratorProtocol>: IteratorProtocol, Sequence {
    var _base: Base
    init(_ base: Base) { _base = base }
    mutating func next() -> Base.Element? { return _base.next() }
}
struct AnySequence<Element>: Sequence {
    let _make: () -> AnyIterator<Element>
    init<S: Sequence>(_ base: S) where S.Element == Element { _make = { AnyIterator(base.makeIterator()) } }
    init<I: IteratorProtocol>(_ makeUnderlyingIterator: @escaping () -> I) where I.Element == Element { _make = { AnyIterator(makeUnderlyingIterator()) } }
    func makeIterator() -> AnyIterator<Element> { return _make() }
}
