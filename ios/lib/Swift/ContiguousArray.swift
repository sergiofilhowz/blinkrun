// An array whose elements lie side by side whatever they are. Those of `Array` do so here as well, and it is one with another name.

@frozen struct ContiguousArray<Element>: ExpressibleByArrayLiteral, RandomAccessCollection, MutableCollection, RangeReplaceableCollection {
    typealias Index = Int
    typealias Indices = Range<Int>
    typealias SubSequence = ArraySlice<Element>
    typealias Iterator = IndexingIterator<ContiguousArray<Element>>
    typealias ArrayLiteralElement = Element
    var _all: [Element]

    @inline(__always) init() { _all = [] }
    @inline(__always) init(_all: [Element]) { self._all = _all }
    @inline(__always) init(arrayLiteral elements: Element...) { _all = elements }
    init(repeating repeatedValue: Element, count: Int) { _all = Array(repeating: repeatedValue, count: count) }
    init<S: Sequence>(_ elements: S) where S.Element == Element {
        if let same = elements as? ContiguousArray<Element> { self = same; return }
        _all = Array(elements)
    }
    init(unsafeUninitializedCapacity: Int, initializingWith initializer: (inout UnsafeMutableBufferPointer<Element>, inout Int) throws -> Void) rethrows {
        _all = try Array(unsafeUninitializedCapacity: unsafeUninitializedCapacity, initializingWith: initializer)
    }

    @inline(__always) var count: Int { return _all.count }
    var capacity: Int { return _all.capacity }
    @inline(__always) var isEmpty: Bool { return _all.isEmpty }
    @inline(__always) var startIndex: Int { return 0 }
    @inline(__always) var endIndex: Int { return _all.count }
    @inline(__always) var indices: Range<Int> { return _all.indices }
    @inline(__always) func index(after i: Int) -> Int { return i + 1 }
    @inline(__always) func index(before i: Int) -> Int { return i - 1 }
    @inline(__always) func index(_ i: Int, offsetBy n: Int) -> Int { return i + n }
    @inline(__always) func distance(from a: Int, to b: Int) -> Int { return b - a }
    @inline(__always) func makeIterator() -> IndexingIterator<ContiguousArray<Element>> { return IndexingIterator(_elements: self) }
    @inline(__always) func _step(_ at: inout Int) -> Element? { return _all._step(&at) }

    @inline(__always) subscript(index: Int) -> Element {
        get { return _all[index] }
        unsafeMutableAddress {
            _all._unshare()
            if UInt(bitPattern: index) >= UInt(bitPattern: _all.count) { _trap("Fatal error: Index out of range") }
            return UnsafeMutablePointer(_address: _all._base + index * _stride(Element.self))
        }
    }
    subscript(bounds: Range<Int>) -> ArraySlice<Element> {
        get { return _all[bounds] }
        set { _all.replaceSubrange(bounds, with: newValue) }
    }

    mutating func reserveCapacity(_ n: Int) { _all.reserveCapacity(n) }
    @inline(__always) mutating func append(_ newElement: Element) { _all.append(newElement) }
    mutating func append<S: Sequence>(contentsOf newElements: S) where S.Element == Element { _all.append(contentsOf: newElements) }
    mutating func insert(_ newElement: Element, at i: Int) { _all.insert(newElement, at: i) }
    mutating func replaceSubrange<C: Collection>(_ subrange: Range<Int>, with newElements: C) where C.Element == Element { _all.replaceSubrange(subrange, with: newElements) }
    @discardableResult mutating func remove(at i: Int) -> Element { return _all.remove(at: i) }
    @discardableResult mutating func removeLast() -> Element { return _all.removeLast() }
    mutating func popLast() -> Element? { return _all.popLast() }
    mutating func _customRemoveLast() -> Element? { return _all.removeLast() }
    @discardableResult mutating func removeFirst() -> Element { return _all.removeFirst() }
    mutating func removeAll(keepingCapacity keepCapacity: Bool = false) { _all.removeAll(keepingCapacity: keepCapacity) }
    mutating func swapAt(_ i: Int, _ j: Int) { _all.swapAt(i, j) }
    mutating func sort(by areInIncreasingOrder: (Element, Element) throws -> Bool) rethrows { try _all.sort(by: areInIncreasingOrder) }

    func withUnsafeBufferPointer<R, E: Error>(_ body: (UnsafeBufferPointer<Element>) throws(E) -> R) throws(E) -> R { return try _all.withUnsafeBufferPointer(body) }
    mutating func withUnsafeMutableBufferPointer<R, E: Error>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws(E) -> R) throws(E) -> R { return try _all.withUnsafeMutableBufferPointer(body) }
    func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { return try _all.withUnsafeBytes(body) }
    mutating func withUnsafeMutableBytes<R>(_ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { return try _all.withUnsafeMutableBytes(body) }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R? { return try _all.withUnsafeBufferPointer(body) }
    mutating func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R? { return try _all.withUnsafeMutableBufferPointer(body) }
}
extension ContiguousArray: _Iterated {}
extension ContiguousArray {
    // An array, unless one of these is wanted
    func filter(_ isIncluded: (Element) throws -> Bool) rethrows -> [Element] {
        var out = [Element]()
        for one in self where try isIncluded(one) { out.append(one) }
        return out
    }
}
extension ContiguousArray: Equatable where Element: Equatable {
    static func == (a: ContiguousArray<Element>, b: ContiguousArray<Element>) -> Bool { return a._all == b._all }
}
extension ContiguousArray: Hashable where Element: Hashable {
    func hash(into hasher: inout Hasher) { _all.hash(into: &hasher) }
}
extension ContiguousArray: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { return _all.description }
    var debugDescription: String { return "ContiguousArray(" + description + ")" }
}
extension ContiguousArray: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self, displayStyle: .collection) }
}
extension ContiguousArray: Encodable where Element: Encodable {
    func encode(to encoder: any Encoder) throws { try _all.encode(to: encoder) }
}
extension ContiguousArray: Decodable where Element: Decodable {
    init(from decoder: any Decoder) throws { _all = try Array(from: decoder) }
}
extension ContiguousArray: Iterable {
    typealias Failure = Never
    typealias BorrowingIterator = SpanIterator<Element>
    var span: Span<Element> { return _all.span }
    var mutableSpan: MutableSpan<Element> { mutating get { return withUnsafeMutableBufferPointer { MutableSpan(_unsafeElements: $0) } } }
    func makeBorrowingIterator() -> SpanIterator<Element> { return SpanIterator(span) }
    init<E: Error>(capacity: Int, initializingWith initializer: (inout OutputSpan<Element>) throws(E) -> Void) throws(E) {
        _all = try Array(capacity: capacity, initializingWith: initializer)
    }
    mutating func append<E: Error>(addingCapacity n: Int, initializingWith initializer: (inout OutputSpan<Element>) throws(E) -> Void) throws(E) {
        try _all.append(addingCapacity: n, initializingWith: initializer)
    }
}
