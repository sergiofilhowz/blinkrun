protocol Collection<Element>: Sequence {
    associatedtype Element
    associatedtype Index: Comparable where Indices.Element == Index, Indices.Index == Index
    associatedtype Iterator = IndexingIterator<Self>
    associatedtype SubSequence: Collection = Slice<Self> where Element == SubSequence.Element, Index == SubSequence.Index, SubSequence.SubSequence == SubSequence
    associatedtype Indices: Collection = DefaultIndices<Self> where Indices.SubSequence == Indices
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
    // Who knows where things are without looking at each says it here: a place, `.some(nil)` for
    // nowhere, and nil where one has to look
    func _customIndexOfEquatableElement(_ element: Element) -> Index??
    func _customLastIndexOfEquatableElement(_ element: Element) -> Index??
    func _customFind<C: Collection>(_ other: C, _ from: Index) -> Range<Index>?? where C.Element == Element
    func _failEarlyRangeCheck(_ index: Index, bounds: Range<Index>)
    func _failEarlyRangeCheck(_ index: Index, bounds: ClosedRange<Index>)
    func _failEarlyRangeCheck(_ range: Range<Index>, bounds: Range<Index>)
    // What is at a place that then moves on, or nothing at the end: how an `IndexingIterator` goes
    func _step(_ at: inout Index) -> Element?
}
@frozen struct IndexingIterator<Elements: Collection>: IteratorProtocol, Sequence {
    typealias Element = Elements.Element
    let _elements: Elements
    var _position: Elements.Index
    @inline(__always) init(_elements: Elements) { self._elements = _elements; _position = _elements.startIndex }
    @inline(__always) init(_elements: Elements, _position: Elements.Index) { self._elements = _elements; self._position = _position }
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
    let _startIndex: Elements.Index
    let _endIndex: Elements.Index
    var startIndex: Elements.Index { return _startIndex }
    var endIndex: Elements.Index { return _endIndex }
    func index(after i: Elements.Index) -> Elements.Index { return _elements.index(after: i) }
    func distance(from a: Elements.Index, to b: Elements.Index) -> Int { return _elements.distance(from: a, to: b) }
    func index(_ i: Elements.Index, offsetBy n: Int) -> Elements.Index { return _elements.index(i, offsetBy: n) }
    subscript(i: Elements.Index) -> Elements.Index { return i }
    subscript(bounds: Range<Elements.Index>) -> DefaultIndices<Elements> {
        return DefaultIndices(_elements: _elements, _startIndex: bounds.lowerBound, _endIndex: bounds.upperBound)
    }
    var indices: DefaultIndices<Elements> { return self }
}
extension DefaultIndices: BidirectionalCollection where Elements: BidirectionalCollection {
    func index(before i: Elements.Index) -> Elements.Index { return _elements.index(before: i) }
}
extension DefaultIndices: RandomAccessCollection where Elements: RandomAccessCollection {}

// Ours, of which the iterator has what the places have, and sooner
protocol _Iterated: Collection {}
extension _Iterated {
    @inline(__always) func _mapByPlaces<T, E: Error>(_ transform: (Element) throws(E) -> T) throws(E) -> [T]? { return nil }
}
extension Array: _Iterated {}
extension ArraySlice: _Iterated {}
extension Range: _Iterated where Bound: Strideable, Bound.Stride: SignedInteger {}
extension ClosedRange: _Iterated where Bound: Strideable, Bound.Stride: SignedInteger {}
extension Set: _Iterated {}
extension Dictionary: _Iterated {}
extension Dictionary.Keys: _Iterated {}
extension Dictionary.Values: _Iterated {}
extension String: _Iterated {}
extension String.UTF8View: _Iterated {}
extension String.UTF16View: _Iterated {}
extension String.UnicodeScalarView: _Iterated {}
extension Substring: _Iterated {}
extension Substring {
    func filter(_ isIncluded: (Character) throws -> Bool) rethrows -> String {
        var out = ""
        for one in self where try isIncluded(one) { out.append(one) }
        return out
    }
}
extension Substring.UTF8View: _Iterated {}
extension Substring.UTF16View: _Iterated {}
extension Substring.UnicodeScalarView: _Iterated {}
extension UnsafeBufferPointer: _Iterated {}
extension UnsafeMutableBufferPointer: _Iterated {}
extension UnsafeRawBufferPointer: _Iterated {}
extension UnsafeMutableRawBufferPointer: _Iterated {}
extension ReversedCollection: _Iterated {}
extension EnumeratedSequence: _Iterated where Base: _Iterated {}
extension Collection {
    func _mapByPlaces<T, E: Error>(_ transform: (Element) throws(E) -> T) throws(E) -> [T]? {
        let n = count
        var out: [T] = []
        out.reserveCapacity(n)
        var i = startIndex
        for _ in 0..<n {
            out.append(try transform(self[i]))
            formIndex(after: &i)
        }
        precondition(i == endIndex, "invalid Collection: count differed in successive traversals")
        return out
    }
    @inline(__always) func _customIndexOfEquatableElement(_ element: Element) -> Index?? { return nil }
    @inline(__always) func _customLastIndexOfEquatableElement(_ element: Element) -> Index?? { return nil }
    @inline(__always) func _customFind<C: Collection>(_ other: C, _ from: Index) -> Range<Index>?? where C.Element == Element { return nil }
    func _failEarlyRangeCheck(_ index: Index, bounds: Range<Index>) {
        precondition(bounds.lowerBound <= index && index < bounds.upperBound, "Index out of bounds")
    }
    func _failEarlyRangeCheck(_ index: Index, bounds: ClosedRange<Index>) {
        precondition(bounds.lowerBound <= index && index <= bounds.upperBound, "Index out of bounds")
    }
    func _failEarlyRangeCheck(_ range: Range<Index>, bounds: Range<Index>) {
        precondition(bounds.lowerBound <= range.lowerBound && range.upperBound <= bounds.upperBound, "Range out of bounds")
    }
}
extension Collection where Iterator == IndexingIterator<Self> {
    @inline(__always) func makeIterator() -> IndexingIterator<Self> { return IndexingIterator(_elements: self) }
}
extension Collection where SubSequence == Slice<Self> {
    subscript(bounds: Range<Index>) -> Slice<Self> { return Slice(base: self, bounds: bounds) }
}
extension Collection where Indices == DefaultIndices<Self> {
    var indices: DefaultIndices<Self> { return DefaultIndices(_elements: self, _startIndex: startIndex, _endIndex: endIndex) }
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
}
extension Collection where Element: Equatable {
    func firstIndex(of element: Element) -> Index? {
        if let known = _customIndexOfEquatableElement(element) { return known }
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
    func lastIndex(of element: Element) -> Index? {
        if let known = _customLastIndexOfEquatableElement(element) { return known }
        return lastIndex(where: { $0 == element })
    }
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
    // From both ends, each that is on the wrong side with one that is on the other
    mutating func partition(by belongsInSecondPartition: (Element) throws -> Bool) rethrows -> Index {
        var low = startIndex
        var high = endIndex
        while true {
            while true {
                if low == high { return low }
                if try belongsInSecondPartition(self[low]) { break }
                formIndex(after: &low)
            }
            while true {
                formIndex(before: &high)
                if low == high { return low }
                if try !belongsInSecondPartition(self[high]) { break }
            }
            swapAt(low, high)
            formIndex(after: &low)
        }
    }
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
    // What a type does of its own to lose its last, if it does.
    mutating func _customRemoveLast() -> Element?
    mutating func _customRemoveLast(_ n: Int) -> Bool
}
extension RangeReplaceableCollection {
    mutating func _customRemoveLast() -> Element? { return nil }
    mutating func _customRemoveLast(_ n: Int) -> Bool { return false }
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
    mutating func removeAll(keepingCapacity keepCapacity: Bool = false) {
        if keepCapacity { replaceSubrange(startIndex..<endIndex, with: EmptyCollection<Element>()) } else { self = Self() }
    }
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
extension RangeReplaceableCollection where Self: MutableCollection {
    // In place: what stays goes before what goes, and the places of a slice are still those
    mutating func removeAll(where shouldBeRemoved: (Element) throws -> Bool) rethrows {
        guard var low = try firstIndex(where: shouldBeRemoved) else { return }
        var at = index(after: low)
        while at != endIndex {
            if try !shouldBeRemoved(self[at]) {
                swapAt(low, at)
                formIndex(after: &low)
            }
            formIndex(after: &at)
        }
        removeSubrange(low..<endIndex)
    }
}
extension RangeReplaceableCollection where Self: BidirectionalCollection {
    mutating func popLast() -> Element? {
        if isEmpty { return nil }
        return _customRemoveLast() ?? remove(at: index(before: endIndex))
    }
    @discardableResult mutating func removeLast() -> Element {
        precondition(!isEmpty, "Can't remove last element from an empty collection")
        return _customRemoveLast() ?? remove(at: index(before: endIndex))
    }
    mutating func removeLast(_ k: Int) {
        if k == 0 { return }
        precondition(k >= 0, "Number of elements to remove should be non-negative")
        if _customRemoveLast(k) { return }
        guard let at = index(endIndex, offsetBy: 0 - k, limitedBy: startIndex) else { fatalError("Can't remove more items from a collection than it contains") }
        removeSubrange(at..<endIndex)
    }
}
struct Slice<Base: Collection>: Collection {
    typealias Element = Base.Element
    typealias Index = Base.Index
    typealias SubSequence = Slice<Base>
    typealias Iterator = IndexingIterator<Slice<Base>>
    typealias Indices = Base.Indices
    var _base: Base
    var startIndex: Base.Index
    var endIndex: Base.Index
    init(base: Base, bounds: Range<Base.Index>) {
        _base = base
        startIndex = bounds.lowerBound
        endIndex = bounds.upperBound
    }
    var base: Base { return _base }
    var indices: Base.Indices { return _base.indices[startIndex..<endIndex] }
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
extension Slice: RangeReplaceableCollection where Base: RangeReplaceableCollection {
    // Of its base, as what conforms here isn't known to go backwards
    mutating func _customRemoveLast() -> Base.Element? { return nil }
    mutating func _customRemoveLast(_ n: Int) -> Bool { return false }
    init() {
        let none = Base()
        self.init(base: none, bounds: none.startIndex..<none.endIndex)
    }
    init<S: Sequence>(_ elements: S) where S.Element == Base.Element {
        let all = Base(elements)
        self.init(base: all, bounds: all.startIndex..<all.endIndex)
    }
    init(repeating repeatedValue: Base.Element, count: Int) {
        let all = Base(repeating: repeatedValue, count: count)
        self.init(base: all, bounds: all.startIndex..<all.endIndex)
    }
    // What it is of changes with it, and its places are counted again
    mutating func replaceSubrange<C: Collection>(_ subrange: Range<Base.Index>, with newElements: C) where C.Element == Base.Element {
        let before = _base.distance(from: _base.startIndex, to: startIndex)
        let count = _base.distance(from: startIndex, to: subrange.lowerBound) + newElements.count + _base.distance(from: subrange.upperBound, to: endIndex)
        _base.replaceSubrange(subrange, with: newElements)
        startIndex = _base.index(_base.startIndex, offsetBy: before)
        endIndex = _base.index(startIndex, offsetBy: count)
    }
}
extension RangeReplaceableCollection where SubSequence == Self {
    @discardableResult mutating func removeFirst() -> Element {
        precondition(!isEmpty, "Can't remove items from an empty collection")
        let one = self[startIndex]
        self = self[index(after: startIndex)..<endIndex]
        return one
    }
    mutating func removeFirst(_ k: Int) {
        if k == 0 { return }
        precondition(k >= 0, "Number of elements to remove should be non-negative")
        guard let at = index(startIndex, offsetBy: k, limitedBy: endIndex) else { fatalError("Can't remove more items from a collection than it contains") }
        self = self[at..<endIndex]
    }
}
extension RangeReplaceableCollection where Self: BidirectionalCollection, SubSequence == Self {
    mutating func _customRemoveLast() -> Element? {
        let at = index(before: endIndex)
        let one = self[at]
        self = self[startIndex..<at]
        return one
    }
    mutating func _customRemoveLast(_ n: Int) -> Bool {
        guard let at = index(endIndex, offsetBy: 0 - n, limitedBy: startIndex) else { fatalError("Can't remove more items from a collection than it contains") }
        self = self[startIndex..<at]
        return true
    }
    mutating func popLast() -> Element? {
        if isEmpty { return nil }
        return _customRemoveLast() ?? remove(at: index(before: endIndex))
    }
    @discardableResult mutating func removeLast() -> Element {
        precondition(!isEmpty, "Can't remove last element from an empty collection")
        return _customRemoveLast() ?? remove(at: index(before: endIndex))
    }
    mutating func removeLast(_ k: Int) {
        if k == 0 { return }
        precondition(k >= 0, "Number of elements to remove should be non-negative")
        if _customRemoveLast(k) { return }
        guard let at = index(endIndex, offsetBy: 0 - k, limitedBy: startIndex) else { fatalError("Can't remove more items from a collection than it contains") }
        removeSubrange(at..<endIndex)
    }
}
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

struct AnyIndex: Comparable {
    let _base: any Comparable
    init<BaseIndex: Comparable>(_ base: BaseIndex) { _base = base }
    private func _as<T: Comparable>(_: T) -> T {
        guard let one = _base as? T else { fatalError("Incompatible index types") }
        return one
    }
    static func == (a: AnyIndex, b: AnyIndex) -> Bool {
        func same<T: Comparable>(_ x: T) -> Bool { return x == b._as(x) }
        return same(a._base)
    }
    static func < (a: AnyIndex, b: AnyIndex) -> Bool {
        func less<T: Comparable>(_ x: T) -> Bool { return x < b._as(x) }
        return less(a._base)
    }
    var _at: Int { return _base as! Int }
}
// `_kind`: 0 for what only goes on, 1 for what goes back too, 2 for what goes anywhere at once.
struct AnyCollection<Element>: Collection {
    let _items: [Element], _kind: Int
    typealias Index = AnyIndex
    init<C: Collection>(_ base: C) where C.Element == Element { (_items, _kind) = (Array(base), 0) }
    init<C: BidirectionalCollection>(_ base: C) where C.Element == Element { (_items, _kind) = (Array(base), 1) }
    init<C: RandomAccessCollection>(_ base: C) where C.Element == Element { (_items, _kind) = (Array(base), 2) }
    init(_ other: AnyBidirectionalCollection<Element>) { (_items, _kind) = (other._items, other._kind) }
    init(_ other: AnyRandomAccessCollection<Element>) { (_items, _kind) = (other._items, 2) }
    var startIndex: AnyIndex { return AnyIndex(0) }
    var endIndex: AnyIndex { return AnyIndex(_items.count) }
    var count: Int { return _items.count }
    func index(after i: AnyIndex) -> AnyIndex { return AnyIndex(i._at + 1) }
    func index(_ i: AnyIndex, offsetBy n: Int) -> AnyIndex { return AnyIndex(i._at + n) }
    func distance(from a: AnyIndex, to b: AnyIndex) -> Int { return b._at - a._at }
    func makeIterator() -> AnyIterator<Element> { return AnyIterator(_items.makeIterator()) }
    subscript(position: AnyIndex) -> Element { return _items[position._at] }
}
struct AnyBidirectionalCollection<Element>: BidirectionalCollection {
    let _items: [Element], _kind: Int
    typealias Index = AnyIndex
    init<C: BidirectionalCollection>(_ base: C) where C.Element == Element { (_items, _kind) = (Array(base), 1) }
    init<C: RandomAccessCollection>(_ base: C) where C.Element == Element { (_items, _kind) = (Array(base), 2) }
    init(_ other: AnyRandomAccessCollection<Element>) { (_items, _kind) = (other._items, 2) }
    init?(_ other: AnyCollection<Element>) { if other._kind < 1 { return nil }; (_items, _kind) = (other._items, other._kind) }
    var startIndex: AnyIndex { return AnyIndex(0) }
    var endIndex: AnyIndex { return AnyIndex(_items.count) }
    var count: Int { return _items.count }
    func index(after i: AnyIndex) -> AnyIndex { return AnyIndex(i._at + 1) }
    func index(before i: AnyIndex) -> AnyIndex { return AnyIndex(i._at - 1) }
    func index(_ i: AnyIndex, offsetBy n: Int) -> AnyIndex { return AnyIndex(i._at + n) }
    func distance(from a: AnyIndex, to b: AnyIndex) -> Int { return b._at - a._at }
    func makeIterator() -> AnyIterator<Element> { return AnyIterator(_items.makeIterator()) }
    subscript(position: AnyIndex) -> Element { return _items[position._at] }
}
struct AnyRandomAccessCollection<Element>: RandomAccessCollection {
    let _items: [Element], _kind: Int
    typealias Index = AnyIndex
    init<C: RandomAccessCollection>(_ base: C) where C.Element == Element { (_items, _kind) = (Array(base), 2) }
    init?(_ other: AnyCollection<Element>) { if other._kind < 2 { return nil }; (_items, _kind) = (other._items, 2) }
    init?(_ other: AnyBidirectionalCollection<Element>) { if other._kind < 2 { return nil }; (_items, _kind) = (other._items, 2) }
    var startIndex: AnyIndex { return AnyIndex(0) }
    var endIndex: AnyIndex { return AnyIndex(_items.count) }
    var count: Int { return _items.count }
    func index(after i: AnyIndex) -> AnyIndex { return AnyIndex(i._at + 1) }
    func index(before i: AnyIndex) -> AnyIndex { return AnyIndex(i._at - 1) }
    func index(_ i: AnyIndex, offsetBy n: Int) -> AnyIndex { return AnyIndex(i._at + n) }
    func distance(from a: AnyIndex, to b: AnyIndex) -> Int { return b._at - a._at }
    func makeIterator() -> AnyIterator<Element> { return AnyIterator(_items.makeIterator()) }
    subscript(position: AnyIndex) -> Element { return _items[position._at] }
}

// ---- one collection in another ----

extension Collection where Element: Equatable {
    // Where `other` begins first from `from` on, or nil
    func _find<C: Collection>(_ other: C, _ from: Index) -> Range<Index>? where C.Element == Element {
        if let known = _customFind(other, from) { return known }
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
    // (One that an app has for a sequence goes first, as Apple's is in a module that comes after all others.)
    @_disfavoredOverload func contains<C: Collection>(_ other: C) -> Bool where C.Element == Element { return _find(other, startIndex) != nil }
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
    @_disfavoredOverload func split<C: Collection>(separator: C, maxSplits: Int = Int.max, omittingEmptySubsequences: Bool = true) -> [SubSequence] where C.Element == Element {
        var out: [SubSequence] = []
        var from = startIndex
        for one in ranges(of: separator) {
            if out.count == maxSplits { break }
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
