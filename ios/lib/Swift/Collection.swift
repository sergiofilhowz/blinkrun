protocol Collection<Element>: Sequence {
    associatedtype Element
    associatedtype Index: Comparable where Indices.Element == Index, Indices.Index == Index
    associatedtype Iterator = IndexingIterator<Self>
    associatedtype SubSequence: Collection = Slice<Self> where Element == SubSequence.Element, Index == SubSequence.Index, SubSequence.SubSequence == SubSequence
    associatedtype Indices: Collection = DefaultIndices<Self>
    var startIndex: Index { get }
    var endIndex: Index { get }
    subscript(position: Index) -> Element { get }
    subscript(bounds: Range<Index>) -> SubSequence { get }
    var indices: Indices { get }
    var isEmpty: Bool { get }
    var count: Int { get }
    func index(after i: Index) -> Index
    func formIndex(after i: inout Index)
    func index(_ i: Index, offsetBy distance: Int) -> Index
    func index(_ i: Index, offsetBy distance: Int, limitedBy limit: Index) -> Index?
    func distance(from start: Index, to end: Index) -> Int
    // What is at a place that then moves on, or nothing at the end: how an `IndexingIterator` goes
    func _step(_ at: inout Index) -> Element?
}
@frozen struct IndexingIterator<Elements: Collection>: IteratorProtocol, Sequence {
    typealias Element = Elements.Element
    let _elements: Elements
    var _position: Elements.Index
    @inline(__always) init(_elements: Elements) { self._elements = _elements; _position = _elements.startIndex }
    @inline(__always) mutating func next() -> Elements.Element? {
        return _elements._step(&_position)
    }
}
struct DefaultIndices<Elements: Collection>: Collection {
    typealias Index = Elements.Index
    typealias Element = Elements.Index
    typealias Indices = DefaultIndices<Elements>
    typealias SubSequence = DefaultIndices<Elements>
    let _elements: Elements
    let startIndex: Elements.Index
    let endIndex: Elements.Index
    func index(after i: Elements.Index) -> Elements.Index { return _elements.index(after: i) }
    func distance(from a: Elements.Index, to b: Elements.Index) -> Int { return _elements.distance(from: a, to: b) }
    func index(_ i: Elements.Index, offsetBy n: Int) -> Elements.Index { return _elements.index(i, offsetBy: n) }
    subscript(i: Elements.Index) -> Elements.Index { return i }
    subscript(bounds: Range<Elements.Index>) -> DefaultIndices<Elements> {
        return DefaultIndices(_elements: _elements, startIndex: bounds.lowerBound, endIndex: bounds.upperBound)
    }
    var indices: DefaultIndices<Elements> { return self }
}
extension DefaultIndices: BidirectionalCollection where Elements: BidirectionalCollection {
    func index(before i: Elements.Index) -> Elements.Index { return _elements.index(before: i) }
}
extension DefaultIndices: RandomAccessCollection where Elements: RandomAccessCollection {}

extension Collection where Iterator == IndexingIterator<Self> {
    @inline(__always) func makeIterator() -> IndexingIterator<Self> { return IndexingIterator(_elements: self) }
}
extension Collection where SubSequence == Slice<Self> {
    subscript(bounds: Range<Index>) -> Slice<Self> { return Slice(base: self, bounds: bounds) }
}
extension Collection where Indices == DefaultIndices<Self> {
    var indices: DefaultIndices<Self> { return DefaultIndices(_elements: self, startIndex: startIndex, endIndex: endIndex) }
}
extension Collection where SubSequence == Self {
    mutating func popFirst() -> Element? {
        if isEmpty { return nil }
        return removeFirst()
    }
    @discardableResult mutating func removeFirst() -> Element {
        precondition(!isEmpty, "Can't remove items from an empty collection")
        let one = self[startIndex]
        self = self[index(after: startIndex)..<endIndex]
        return one
    }
    mutating func removeFirst(_ k: Int) { self = self[index(startIndex, offsetBy: k)..<endIndex] }
}
extension Collection {
    @inline(__always) func _step(_ at: inout Index) -> Element? {
        if at == endIndex { return nil }
        let one = self[at]
        at = index(after: at)
        return one
    }
    @inline(__always) var isEmpty: Bool { return startIndex == endIndex }
    var count: Int { return distance(from: startIndex, to: endIndex) }
    var underestimatedCount: Int { return count }
    var first: Element? { return isEmpty ? nil : self[startIndex] }
    func formIndex(after i: inout Index) { i = index(after: i) }
    func formIndex(_ i: inout Index, offsetBy n: Int) { i = index(i, offsetBy: n) }
    func formIndex(_ i: inout Index, offsetBy n: Int, limitedBy limit: Index) -> Bool {
        if let at = index(i, offsetBy: n, limitedBy: limit) { i = at; return true }
        i = limit
        return false
    }
    func index(_ i: Index, offsetBy distance: Int) -> Index {
        precondition(distance >= 0, "Only BidirectionalCollections can be advanced by a negative amount")
        var at = i
        var n = distance
        while n > 0 { at = index(after: at); n -= 1 }
        return at
    }
    func index(_ i: Index, offsetBy distance: Int, limitedBy limit: Index) -> Index? {
        var at = i
        var n = distance
        while n > 0 {
            if at == limit { return nil }
            at = index(after: at)
            n -= 1
        }
        return at
    }
    func distance(from start: Index, to end: Index) -> Int {
        var at = start
        var n = 0
        while at != end { at = index(after: at); n += 1 }
        return n
    }
    subscript<R: RangeExpression>(r: R) -> SubSequence where R.Bound == Index { return self[r.relative(to: self)] }
    subscript(x: UnboundedRange) -> SubSequence { return self[startIndex..<endIndex] }
    func randomElement() -> Element? {
        var source = SystemRandomNumberGenerator()
        return randomElement(using: &source)
    }
    func randomElement<G: RandomNumberGenerator>(using source: inout G) -> Element? {
        if isEmpty { return nil }
        return self[index(startIndex, offsetBy: Int.random(in: 0..<count, using: &source))]
    }
    func dropFirst(_ k: Int = 1) -> SubSequence {
        let from = index(startIndex, offsetBy: k, limitedBy: endIndex) ?? endIndex
        return self[from..<endIndex]
    }
    func dropLast(_ k: Int = 1) -> SubSequence {
        let to = index(startIndex, offsetBy: Swift.max(0, count - k), limitedBy: endIndex) ?? endIndex
        return self[startIndex..<to]
    }
    func drop(while predicate: (Element) throws -> Bool) rethrows -> SubSequence {
        var at = startIndex
        while at != endIndex, try predicate(self[at]) { at = index(after: at) }
        return self[at..<endIndex]
    }
    func prefix(_ maxLength: Int) -> SubSequence {
        let to = index(startIndex, offsetBy: maxLength, limitedBy: endIndex) ?? endIndex
        return self[startIndex..<to]
    }
    func prefix(while predicate: (Element) throws -> Bool) rethrows -> SubSequence {
        var at = startIndex
        while at != endIndex, try predicate(self[at]) { at = index(after: at) }
        return self[startIndex..<at]
    }
    func suffix(_ maxLength: Int) -> SubSequence {
        let from = index(startIndex, offsetBy: Swift.max(0, count - maxLength), limitedBy: endIndex) ?? endIndex
        return self[from..<endIndex]
    }
    func prefix(upTo end: Index) -> SubSequence { return self[startIndex..<end] }
    func prefix(through position: Index) -> SubSequence { return self[startIndex..<index(after: position)] }
    func suffix(from start: Index) -> SubSequence { return self[start..<endIndex] }
    func firstIndex(where predicate: (Element) throws -> Bool) rethrows -> Index? {
        var at = startIndex
        while at != endIndex {
            if try predicate(self[at]) { return at }
            at = index(after: at)
        }
        return nil
    }
    func partitioningIndex(where belongsInSecondPartition: (Element) throws -> Bool) rethrows -> Index {
        var n = count
        var low = startIndex
        while n > 0 {
            let half = n / 2
            let mid = index(low, offsetBy: half)
            if try belongsInSecondPartition(self[mid]) { n = half } else {
                low = index(after: mid)
                n -= half + 1
            }
        }
        return low
    }
    func split(maxSplits: Int = Int.max, omittingEmptySubsequences: Bool = true, whereSeparator isSeparator: (Element) throws -> Bool) rethrows -> [SubSequence] {
        precondition(maxSplits >= 0, "Must take zero or more splits")
        var out: [SubSequence] = []
        var from = startIndex
        var at = from
        while at != endIndex && out.count < maxSplits {
            if try isSeparator(self[at]) {
                if from != at || !omittingEmptySubsequences { out.append(self[from..<at]) }
                at = index(after: at)
                from = at
            } else {
                at = index(after: at)
            }
        }
        if from != endIndex || !omittingEmptySubsequences { out.append(self[from..<endIndex]) }
        return out
    }
    func indices(where predicate: (Element) throws -> Bool) rethrows -> RangeSet<Index> {
        var out = RangeSet<Index>()
        var at = startIndex
        while at != endIndex {
            let next = index(after: at)
            if try predicate(self[at]) { out.insert(contentsOf: at..<next) }
            at = next
        }
        return out
    }
}
extension Collection where Element: Equatable {
    func firstIndex(of element: Element) -> Index? {
        var at = startIndex
        while at != endIndex {
            if self[at] == element { return at }
            at = index(after: at)
        }
        return nil
    }
    func index(of element: Element) -> Index? { return firstIndex(of: element) }
    func split(separator: Element, maxSplits: Int = Int.max, omittingEmptySubsequences: Bool = true) -> [SubSequence] {
        return split(maxSplits: maxSplits, omittingEmptySubsequences: omittingEmptySubsequences, whereSeparator: { $0 == separator })
    }
}

protocol BidirectionalCollection<Element>: Collection where SubSequence: BidirectionalCollection, Indices: BidirectionalCollection {
    func index(before i: Index) -> Index
    func formIndex(before i: inout Index)
    func index(_ i: Index, offsetBy distance: Int) -> Index
    func index(_ i: Index, offsetBy distance: Int, limitedBy limit: Index) -> Index?
    func distance(from start: Index, to end: Index) -> Int
}
extension BidirectionalCollection {
    func formIndex(before i: inout Index) { i = index(before: i) }
    func index(_ i: Index, offsetBy distance: Int) -> Index {
        var at = i
        var n = distance
        while n > 0 { at = index(after: at); n -= 1 }
        while n < 0 { at = index(before: at); n += 1 }
        return at
    }
    func index(_ i: Index, offsetBy distance: Int, limitedBy limit: Index) -> Index? {
        var at = i
        var n = distance
        while n > 0 {
            if at == limit { return nil }
            at = index(after: at)
            n -= 1
        }
        while n < 0 {
            if at == limit { return nil }
            at = index(before: at)
            n += 1
        }
        return at
    }
    func distance(from start: Index, to end: Index) -> Int {
        var n = 0
        var at = start
        if start <= end {
            while at != end { at = index(after: at); n += 1 }
        } else {
            while at != end { at = index(before: at); n -= 1 }
        }
        return n
    }
    var last: Element? { return isEmpty ? nil : self[index(before: endIndex)] }
    func last(where predicate: (Element) throws -> Bool) rethrows -> Element? {
        if let at = try lastIndex(where: predicate) { return self[at] }
        return nil
    }
    func lastIndex(where predicate: (Element) throws -> Bool) rethrows -> Index? {
        var at = endIndex
        while at != startIndex {
            at = index(before: at)
            if try predicate(self[at]) { return at }
        }
        return nil
    }
    func reversed() -> ReversedCollection<Self> { return ReversedCollection(_base: self) }
    func dropLast(_ k: Int = 1) -> SubSequence {
        let to = index(endIndex, offsetBy: 0 - k, limitedBy: startIndex) ?? startIndex
        return self[startIndex..<to]
    }
    func suffix(_ maxLength: Int) -> SubSequence {
        let from = index(endIndex, offsetBy: 0 - maxLength, limitedBy: startIndex) ?? startIndex
        return self[from..<endIndex]
    }
}
extension BidirectionalCollection where Element: Equatable {
    func lastIndex(of element: Element) -> Index? { return lastIndex(where: { $0 == element }) }
}
extension BidirectionalCollection where SubSequence == Self {
    mutating func popLast() -> Element? {
        if isEmpty { return nil }
        return removeLast()
    }
    @discardableResult mutating func removeLast() -> Element {
        let at = index(before: endIndex)
        let one = self[at]
        self = self[startIndex..<at]
        return one
    }
    mutating func removeLast(_ k: Int) { self = self[startIndex..<index(endIndex, offsetBy: 0 - k)] }
}
struct ReversedCollection<Base: BidirectionalCollection>: BidirectionalCollection {
    typealias Element = Base.Element
    let _base: Base
    struct Index: Comparable {
        let base: Base.Index
        init(_ base: Base.Index) { self.base = base }
        static func == (a: Index, b: Index) -> Bool { return a.base == b.base }
        static func < (a: Index, b: Index) -> Bool { return a.base > b.base }
    }
    struct Iterator: IteratorProtocol {
        typealias Element = Base.Element
        let _elements: Base
        var _position: Base.Index
        mutating func next() -> Base.Element? {
            if _position == _elements.startIndex { return nil }
            _position = _elements.index(before: _position)
            return _elements[_position]
        }
    }
    func makeIterator() -> Iterator { return Iterator(_elements: _base, _position: _base.endIndex) }
    var startIndex: Index { return Index(_base.endIndex) }
    var endIndex: Index { return Index(_base.startIndex) }
    func index(after i: Index) -> Index { return Index(_base.index(before: i.base)) }
    func index(before i: Index) -> Index { return Index(_base.index(after: i.base)) }
    func index(_ i: Index, offsetBy n: Int) -> Index { return Index(_base.index(i.base, offsetBy: 0 - n)) }
    func index(_ i: Index, offsetBy n: Int, limitedBy limit: Index) -> Index? {
        return _base.index(i.base, offsetBy: 0 - n, limitedBy: limit.base).map { Index($0) }
    }
    func distance(from a: Index, to b: Index) -> Int { return _base.distance(from: b.base, to: a.base) }
    subscript(position: Index) -> Base.Element { return _base[_base.index(before: position.base)] }
    func reversed() -> Base { return _base }
}
extension ReversedCollection.Index: Hashable where Base.Index: Hashable {}
extension ReversedCollection: RandomAccessCollection where Base: RandomAccessCollection {}

protocol RandomAccessCollection<Element>: BidirectionalCollection where SubSequence: RandomAccessCollection, Indices: RandomAccessCollection {
    func index(_ i: Index, offsetBy distance: Int) -> Index
    func index(_ i: Index, offsetBy distance: Int, limitedBy limit: Index) -> Index?
    func distance(from start: Index, to end: Index) -> Int
}
extension RandomAccessCollection where Index: Strideable, Index.Stride == Int, Indices == Range<Index> {
    @inline(__always) var indices: Range<Index> { return startIndex..<endIndex }
    @inline(__always) func index(after i: Index) -> Index { return i.advanced(by: 1) }
    @inline(__always) func index(before i: Index) -> Index { return i.advanced(by: -1) }
    @inline(__always) func index(_ i: Index, offsetBy distance: Int) -> Index { return i.advanced(by: distance) }
    @inline(__always) func distance(from start: Index, to end: Index) -> Int { return start.distance(to: end) }
}
extension RandomAccessCollection {
    func index(_ i: Index, offsetBy distance: Int, limitedBy limit: Index) -> Index? {
        let left = self.distance(from: i, to: limit)
        if distance > 0 ? left >= 0 && left < distance : left <= 0 && distance < left { return nil }
        return index(i, offsetBy: distance)
    }
}

protocol MutableCollection<Element>: Collection where SubSequence: MutableCollection {
    subscript(position: Index) -> Element { get set }
    subscript(bounds: Range<Index>) -> SubSequence { get set }
    mutating func swapAt(_ i: Index, _ j: Index)
    mutating func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R?
}
extension MutableCollection {
    subscript<R: RangeExpression>(r: R) -> SubSequence where R.Bound == Index {
        get { return self[r.relative(to: self)] }
        set { self[r.relative(to: self)] = newValue }
    }
    subscript(x: UnboundedRange) -> SubSequence {
        get { return self[startIndex..<endIndex] }
        set { self[startIndex..<endIndex] = newValue }
    }
    subscript(bounds: Range<Index>) -> Slice<Self> {
        get { return Slice(base: self, bounds: bounds) }
        set {
            var at = bounds.lowerBound
            for one in newValue {
                self[at] = one
                at = index(after: at)
            }
        }
    }
    mutating func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R? { return nil }
    mutating func swapAt(_ i: Index, _ j: Index) {
        if i == j { return }
        let kept = self[i]
        self[i] = self[j]
        self[j] = kept
    }
    mutating func partition(by belongsInSecondPartition: (Element) throws -> Bool) rethrows -> Index {
        guard var low = try firstIndex(where: belongsInSecondPartition) else { return endIndex }
        var at = index(after: low)
        while at != endIndex {
            if try !belongsInSecondPartition(self[at]) {
                swapAt(low, at)
                low = index(after: low)
            }
            at = index(after: at)
        }
        return low
    }
}
extension MutableCollection where Self: BidirectionalCollection {
    mutating func reverse() {
        if isEmpty { return }
        var low = startIndex
        var high = index(before: endIndex)
        while low < high {
            swapAt(low, high)
            low = index(after: low)
            high = index(before: high)
        }
    }
}
extension MutableCollection where Self: RandomAccessCollection {
    mutating func sort(by areInIncreasingOrder: (Element, Element) throws -> Bool) rethrows {
        let sorted = try _mergeSorted(Array(self), areInIncreasingOrder)
        var at = startIndex
        for one in sorted {
            self[at] = one
            at = index(after: at)
        }
    }
    mutating func shuffle() {
        var source = SystemRandomNumberGenerator()
        shuffle(using: &source)
    }
    mutating func shuffle<G: RandomNumberGenerator>(using source: inout G) {
        var left = count
        var at = startIndex
        while left > 1 {
            swapAt(at, index(at, offsetBy: Int.random(in: 0..<left, using: &source)))
            left -= 1
            at = index(after: at)
        }
    }
}
extension MutableCollection where Self: RandomAccessCollection, Element: Comparable {
    mutating func sort() { sort(by: { $0 < $1 }) }
}

// Equal elements stay in their order, as `swiftc`'s own sort has it though it doesn't promise it.
func _mergeSorted<T>(_ items: [T], _ before: (T, T) throws -> Bool) rethrows -> [T] {
    let n = items.count
    if n < 2 { return items }
    var from = items
    // Short runs by insertion
    let run = 16
    var start = 0
    while start < n {
        let end = Swift.min(start + run, n)
        var i = start + 1
        while i < end {
            let one = from[i]
            var k = i
            while k > start, try before(one, from[k - 1]) {
                from[k] = from[k - 1]
                k -= 1
            }
            if k != i { from[k] = one }
            i += 1
        }
        start = end
    }
    var width = run
    while width < n {
        var to = [T]()
        to.reserveCapacity(n)
        var low = 0
        while low < n {
            let mid = Swift.min(low + width, n)
            let high = Swift.min(low + 2 * width, n)
            var a = low
            var b = mid
            while a < mid && b < high {
                if try before(from[b], from[a]) { to.append(from[b]); b += 1 } else { to.append(from[a]); a += 1 }
            }
            while a < mid { to.append(from[a]); a += 1 }
            while b < high { to.append(from[b]); b += 1 }
            low = high
        }
        from = to
        width *= 2
    }
    return from
}

protocol RangeReplaceableCollection<Element>: Collection where SubSequence: RangeReplaceableCollection {
    init()
    init(repeating repeatedValue: Element, count: Int)
    init<S: Sequence>(_ elements: S) where S.Element == Element
    mutating func replaceSubrange<C: Collection>(_ subrange: Range<Index>, with newElements: C) where C.Element == Element
    mutating func reserveCapacity(_ n: Int)
    mutating func append(_ newElement: Element)
    mutating func append<S: Sequence>(contentsOf newElements: S) where S.Element == Element
    mutating func insert(_ newElement: Element, at i: Index)
    mutating func insert<C: Collection>(contentsOf newElements: C, at i: Index) where C.Element == Element
    @discardableResult mutating func remove(at i: Index) -> Element
    mutating func removeSubrange(_ bounds: Range<Index>)
    @discardableResult mutating func removeFirst() -> Element
    mutating func removeFirst(_ k: Int)
    mutating func removeAll(keepingCapacity keepCapacity: Bool)
    mutating func removeAll(where shouldBeRemoved: (Element) throws -> Bool) rethrows
}
extension RangeReplaceableCollection {
    init(repeating repeatedValue: Element, count: Int) {
        self.init()
        var n = 0
        while n < count { append(repeatedValue); n += 1 }
    }
    init<S: Sequence>(_ elements: S) where S.Element == Element {
        self.init()
        append(contentsOf: elements)
    }
    mutating func reserveCapacity(_ n: Int) {}
    mutating func append(_ newElement: Element) { insert(newElement, at: endIndex) }
    mutating func append<S: Sequence>(contentsOf newElements: S) where S.Element == Element {
        for one in newElements { append(one) }
    }
    mutating func insert(_ newElement: Element, at i: Index) { replaceSubrange(i..<i, with: CollectionOfOne(newElement)) }
    mutating func insert<C: Collection>(contentsOf newElements: C, at i: Index) where C.Element == Element { replaceSubrange(i..<i, with: newElements) }
    @discardableResult mutating func remove(at i: Index) -> Element {
        let one = self[i]
        replaceSubrange(i..<index(after: i), with: EmptyCollection())
        return one
    }
    mutating func removeSubrange(_ bounds: Range<Index>) { replaceSubrange(bounds, with: EmptyCollection()) }
    mutating func removeSubrange<R: RangeExpression>(_ bounds: R) where R.Bound == Index { removeSubrange(bounds.relative(to: self)) }
    mutating func replaceSubrange<C: Collection, R: RangeExpression>(_ subrange: R, with newElements: C) where C.Element == Element, R.Bound == Index {
        replaceSubrange(subrange.relative(to: self), with: newElements)
    }
    @discardableResult mutating func removeFirst() -> Element {
        precondition(!isEmpty, "Can't remove first element from an empty collection")
        return remove(at: startIndex)
    }
    mutating func removeFirst(_ k: Int) {
        if k == 0 { return }
        removeSubrange(startIndex..<index(startIndex, offsetBy: k))
    }
    mutating func removeAll(keepingCapacity keepCapacity: Bool = false) { self = Self() }
    mutating func removeAll(where shouldBeRemoved: (Element) throws -> Bool) rethrows {
        var kept = Self()
        for one in self where try !shouldBeRemoved(one) { kept.append(one) }
        self = kept
    }
    func filter(_ isIncluded: (Element) throws -> Bool) rethrows -> Self {
        var out = Self()
        for one in self where try isIncluded(one) { out.append(one) }
        return out
    }
    static func + <O: Sequence>(lhs: Self, rhs: O) -> Self where O.Element == Element {
        var out = lhs
        out.append(contentsOf: rhs)
        return out
    }
    static func + <O: Sequence>(lhs: O, rhs: Self) -> Self where O.Element == Element {
        var out = Self()
        out.append(contentsOf: lhs)
        out.append(contentsOf: rhs)
        return out
    }
    static func + <O: RangeReplaceableCollection>(lhs: Self, rhs: O) -> Self where O.Element == Element {
        var out = lhs
        out.append(contentsOf: rhs)
        return out
    }
    static func += <O: Sequence>(lhs: inout Self, rhs: O) where O.Element == Element { lhs.append(contentsOf: rhs) }
}
extension RangeReplaceableCollection where Self: BidirectionalCollection {
    mutating func popLast() -> Element? {
        if isEmpty { return nil }
        return remove(at: index(before: endIndex))
    }
    @discardableResult mutating func removeLast() -> Element {
        precondition(!isEmpty, "Can't remove last element from an empty collection")
        return remove(at: index(before: endIndex))
    }
    mutating func removeLast(_ k: Int) {
        if k == 0 { return }
        removeSubrange(index(endIndex, offsetBy: 0 - k)..<endIndex)
    }
}
extension RangeReplaceableCollection {
    mutating func removeSubranges(_ subranges: RangeSet<Index>) {
        var kept = Self()
        var at = startIndex
        while at != endIndex {
            if !subranges.contains(at) { kept.append(self[at]) }
            at = index(after: at)
        }
        self = kept
    }
}
extension MutableCollection where Self: RangeReplaceableCollection {
    @discardableResult mutating func moveSubranges(_ subranges: RangeSet<Index>, to insertionPoint: Index) -> Range<Index> {
        var before = Self()
        var moved = Self()
        var after = Self()
        var at = startIndex
        while at != endIndex {
            if subranges.contains(at) { moved.append(self[at]) } else if at < insertionPoint { before.append(self[at]) } else { after.append(self[at]) }
            at = index(after: at)
        }
        let low = before.count
        let high = low + moved.count
        self = before
        append(contentsOf: moved)
        append(contentsOf: after)
        return index(startIndex, offsetBy: low)..<index(startIndex, offsetBy: high)
    }
}

struct Slice<Base: Collection>: Collection {
    typealias Element = Base.Element
    typealias Index = Base.Index
    typealias SubSequence = Slice<Base>
    typealias Iterator = IndexingIterator<Slice<Base>>
    typealias Indices = DefaultIndices<Slice<Base>>
    var _base: Base
    var startIndex: Base.Index
    var endIndex: Base.Index
    init(base: Base, bounds: Range<Base.Index>) {
        _base = base
        startIndex = bounds.lowerBound
        endIndex = bounds.upperBound
    }
    var base: Base { return _base }
    func index(after i: Base.Index) -> Base.Index { return _base.index(after: i) }
    func index(_ i: Base.Index, offsetBy n: Int) -> Base.Index { return _base.index(i, offsetBy: n) }
    func distance(from a: Base.Index, to b: Base.Index) -> Int { return _base.distance(from: a, to: b) }
    subscript(position: Base.Index) -> Base.Element { return _base[position] }
    subscript(bounds: Range<Base.Index>) -> Slice<Base> { return Slice(base: _base, bounds: bounds) }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<Base.Element>) throws -> R) rethrows -> R? {
        return try _base.withContiguousStorageIfAvailable { all in
            let at = _base.distance(from: _base.startIndex, to: startIndex)
            return try body(UnsafeBufferPointer(start: all.baseAddress.map { $0 + at }, count: _base.distance(from: startIndex, to: endIndex)))
        }
    }
}
extension Slice: BidirectionalCollection where Base: BidirectionalCollection {
    func index(before i: Base.Index) -> Base.Index { return _base.index(before: i) }
}
extension Slice: RandomAccessCollection where Base: RandomAccessCollection {}
extension Slice: MutableCollection where Base: MutableCollection {
    subscript(position: Base.Index) -> Base.Element {
        get { return _base[position] }
        set { _base[position] = newValue }
    }
    subscript(bounds: Range<Base.Index>) -> Slice<Base> {
        get { return Slice(base: _base, bounds: bounds) }
        set {
            var at = bounds.lowerBound
            for one in newValue { _base[at] = one; at = _base.index(after: at) }
        }
    }
}

struct RangeSet<Bound: Comparable>: Equatable {
    var _ranges: [Range<Bound>]
    init() { _ranges = [] }
    init(_ range: Range<Bound>) { _ranges = range.isEmpty ? [] : [range] }
    init<S: Sequence>(_ ranges: S) where S.Element == Range<Bound> {
        _ranges = []
        for one in ranges { insert(contentsOf: one) }
    }
    var isEmpty: Bool { return _ranges.isEmpty }
    var ranges: [Range<Bound>] { return _ranges }
    func contains(_ value: Bound) -> Bool { return _ranges.contains(where: { $0.contains(value) }) }
    mutating func insert(contentsOf range: Range<Bound>) {
        if range.isEmpty { return }
        var low = range.lowerBound
        var high = range.upperBound
        var out: [Range<Bound>] = []
        var placed = false
        for one in _ranges {
            if one.upperBound < low {
                out.append(one)
            } else if high < one.lowerBound {
                if !placed { out.append(low..<high); placed = true }
                out.append(one)
            } else {
                low = Swift.min(low, one.lowerBound)
                high = Swift.max(high, one.upperBound)
            }
        }
        if !placed { out.append(low..<high) }
        _ranges = out
    }
}

struct AnyCollection<Element>: Collection {
    let _items: [Element]
    typealias Index = Int
    typealias Indices = Range<Int>
    init<C: Collection>(_ base: C) where C.Element == Element { _items = Array(base) }
    var startIndex: Int { return 0 }
    var endIndex: Int { return _items.count }
    var indices: Range<Int> { return 0..<_items.count }
    func index(after i: Int) -> Int { return i + 1 }
    subscript(position: Int) -> Element { return _items[position] }
}
typealias AnyBidirectionalCollection = AnyRandomAccessCollection
struct AnyRandomAccessCollection<Element>: RandomAccessCollection {
    let _items: [Element]
    typealias Index = Int
    typealias Indices = Range<Int>
    init<C: Collection>(_ base: C) where C.Element == Element { _items = Array(base) }
    var startIndex: Int { return 0 }
    var endIndex: Int { return _items.count }
    subscript(position: Int) -> Element { return _items[position] }
}

// ---- what is different ----

extension CollectionDifference: Equatable where ChangeElement: Equatable {}
extension CollectionDifference: Hashable where ChangeElement: Hashable {}
extension CollectionDifference: Codable where ChangeElement: Codable {}
extension CollectionDifference.Change: Equatable where ChangeElement: Equatable {}
extension CollectionDifference.Change: Hashable where ChangeElement: Hashable {}
extension CollectionDifference.Change: Codable where ChangeElement: Codable {}
struct CollectionDifference<ChangeElement>: Collection {
    enum Change {
        case insert(offset: Int, element: ChangeElement, associatedWith: Int?)
        case remove(offset: Int, element: ChangeElement, associatedWith: Int?)
    }
    let insertions: [Change]
    let removals: [Change]
    typealias Element = Change
    typealias Index = Int
    typealias Indices = Range<Int>
    init?<C: Collection>(_ changes: C) where C.Element == Change {
        var added: [Change] = [], gone: [Change] = []
        for one in changes {
            switch one {
            case .insert: added.append(one)
            case .remove: gone.append(one)
            }
        }
        insertions = added
        removals = gone
    }
    var startIndex: Int { return 0 }
    var endIndex: Int { return insertions.count + removals.count }
    var indices: Range<Int> { return 0..<endIndex }
    func index(after i: Int) -> Int { return i + 1 }
    subscript(position: Int) -> Change { return position < removals.count ? removals[removals.count - 1 - position] : insertions[position - removals.count] }
}
extension BidirectionalCollection {
    func difference<C: BidirectionalCollection>(from other: C, by areEquivalent: (C.Element, Element) -> Bool) -> CollectionDifference<Element> where C.Element == Element {
        let old = Array(other), new = Array(self)
        let n = old.count, m = new.count
        // The longest common part, by rows
        var table = [[Int]](repeating: [Int](repeating: 0, count: m + 1), count: n + 1)
        var i = n - 1
        while i >= 0 {
            var j = m - 1
            while j >= 0 {
                table[i][j] = areEquivalent(old[i], new[j]) ? table[i + 1][j + 1] + 1 : Swift.max(table[i + 1][j], table[i][j + 1])
                j -= 1
            }
            i -= 1
        }
        var changes: [CollectionDifference<Element>.Change] = []
        var a = 0, b = 0
        while a < n || b < m {
            if a < n && b < m && areEquivalent(old[a], new[b]) { a += 1; b += 1 }
            else if a < n && (b == m || table[a + 1][b] >= table[a][b + 1]) { changes.append(.remove(offset: a, element: old[a], associatedWith: nil)); a += 1 }
            else { changes.append(.insert(offset: b, element: new[b], associatedWith: nil)); b += 1 }
        }
        return CollectionDifference<Element>(changes)!
    }
}
extension BidirectionalCollection where Element: Equatable {
    func difference<C: BidirectionalCollection>(from other: C) -> CollectionDifference<Element> where C.Element == Element { return difference(from: other, by: ==) }
}

// ---- one collection in another ----

extension Collection where Element: Equatable {
    // Where `other` begins first from `from` on, or nil
    func _find<C: Collection>(_ other: C, _ from: Index) -> Range<Index>? where C.Element == Element {
        var at = from
        while true {
            var here = at
            var all = true
            for one in other {
                if here == endIndex { return nil }
                if self[here] != one { all = false; break }
                formIndex(after: &here)
            }
            if all { return at..<here }
            formIndex(after: &at)
        }
    }
    func contains<C: Collection>(_ other: C) -> Bool where C.Element == Element { return _find(other, startIndex) != nil }
    func firstRange<C: Collection>(of other: C) -> Range<Index>? where C.Element == Element { return _find(other, startIndex) }
    func ranges<C: Collection>(of other: C) -> [Range<Index>] where C.Element == Element {
        var out: [Range<Index>] = []
        var at = startIndex
        while let one = _find(other, at) {
            out.append(one)
            if one.isEmpty {
                if one.upperBound == endIndex { break }
                at = index(after: one.upperBound)
            } else { at = one.upperBound }
        }
        return out
    }
    func trimmingPrefix<P: Sequence>(_ prefix: P) -> SubSequence where P.Element == Element {
        var at = startIndex
        for one in prefix {
            if at == endIndex || self[at] != one { return self[...] }
            formIndex(after: &at)
        }
        return self[at...]
    }
    func split<C: Collection>(separator: C, maxSplits: Int = Int.max, omittingEmptySubsequences: Bool = true) -> [SubSequence] where C.Element == Element {
        var out: [SubSequence] = []
        var from = startIndex
        for one in ranges(of: separator) {
            if out.count == maxSplits { break }
            if one.isEmpty { continue }
            if !omittingEmptySubsequences || from != one.lowerBound { out.append(self[from..<one.lowerBound]) }
            from = one.upperBound
        }
        if !omittingEmptySubsequences || from != endIndex { out.append(self[from..<endIndex]) }
        return out
    }
}
extension RangeReplaceableCollection where Element: Equatable {
    func replacing<C: Collection, R: Collection>(_ other: C, with replacement: R, subrange: Range<Index>, maxReplacements: Int = Int.max) -> Self where C.Element == Element, R.Element == Element {
        var out = Self()
        out.append(contentsOf: self[startIndex..<subrange.lowerBound])
        var from = subrange.lowerBound
        var count = 0
        for one in self[subrange].ranges(of: other) {
            if count == maxReplacements { break }
            out.append(contentsOf: self[from..<one.lowerBound])
            out.append(contentsOf: replacement)
            from = one.upperBound
            count += 1
        }
        out.append(contentsOf: self[from..<endIndex])
        return out
    }
    func replacing<C: Collection, R: Collection>(_ other: C, with replacement: R, maxReplacements: Int = Int.max) -> Self where C.Element == Element, R.Element == Element {
        return replacing(other, with: replacement, subrange: startIndex..<endIndex, maxReplacements: maxReplacements)
    }
    mutating func replace<C: Collection, R: Collection>(_ other: C, with replacement: R, maxReplacements: Int = Int.max) where C.Element == Element, R.Element == Element {
        self = replacing(other, with: replacement, maxReplacements: maxReplacements)
    }
}
extension BidirectionalCollection where SubSequence == Substring {
    @_disfavoredOverload func contains(_ other: String) -> Bool { return _find(other, startIndex) != nil }
    @_disfavoredOverload func contains(_ other: Substring) -> Bool { return _find(other, startIndex) != nil }
}
