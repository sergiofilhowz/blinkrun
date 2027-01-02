// An array is one pointer to an object that has its elements after its fields. All empty ones share one.

final class _Buffer<Element> {
    var count: Int
    var capacity: Int
    init() { count = 0; capacity = 0 }
    deinit {
        if !_isPlain(Element.self) {
            var at = _tail(self)
            var n = count
            while n > 0 {
                _destroy(at, Element.self)
                at = at + _stride(Element.self)
                n = n - 1
            }
        }
    }
    @inline(__always) static func make(_ room: Int) -> _Buffer<Element> {
        let made = _object(_Buffer<Element>.self, room * _stride(Element.self))
        _store(_address(&made.count), 0)
        let bytes = _room(made)
        _store(_address(&made.capacity), _stride(Element.self) == 0 ? Int.max : bytes / _stride(Element.self))
        return made
    }
}

@frozen struct Array<Element>: ExpressibleByArrayLiteral, RandomAccessCollection, MutableCollection, RangeReplaceableCollection, _ArrayLike {
    typealias Index = Int
    typealias Indices = Range<Int>
    typealias SubSequence = ArraySlice<Element>
    typealias Iterator = IndexingIterator<[Element]>
    typealias ArrayLiteralElement = Element
    var _buffer: _Buffer<Element>

    @inline(__always) init() { _buffer = _emptyObject(_Buffer<Element>.self) }
    @inline(__always) init(_buffer: _Buffer<Element>) { self._buffer = _buffer }
    @inline(__always) init(arrayLiteral elements: Element...) { self = elements }
    init(repeating repeatedValue: Element, count: Int) {
        precondition(count >= 0, "Can't construct Array with count < 0")
        if count == 0 { self = Self(); return }
        let made = _Buffer<Element>.make(count)
        var at = _tail(made)
        var n = count
        while n > 0 {
            _store(at, repeatedValue)
            at = at + _stride(Element.self)
            n = n - 1
        }
        made.count = count
        _buffer = made
    }
    init<S: Sequence>(_ elements: S) where S.Element == Element {
        if let same = elements as? [Element] { self = same; return }
        if let same = elements as? ContiguousArray<Element> { self = same._all; return }
        self.init()
        append(contentsOf: elements)
    }
    init(unsafeUninitializedCapacity: Int, initializingWith initializer: (inout UnsafeMutableBufferPointer<Element>, inout Int) throws -> Void) rethrows {
        let made = _Buffer<Element>.make(unsafeUninitializedCapacity)
        var all = UnsafeMutableBufferPointer<Element>(start: UnsafeMutablePointer(_address: _tail(made)), count: unsafeUninitializedCapacity)
        var n = 0
        defer { made.count = n }
        _buffer = made
        try initializer(&all, &n)
    }

    @inline(__always) var _base: Int { return _tail(_buffer) }
    @inline(__always) var count: Int { return _buffer.count }
    var capacity: Int { return _buffer.capacity }
    @inline(__always) var isEmpty: Bool { return _buffer.count == 0 }
    @inline(__always) var startIndex: Int { return 0 }
    @inline(__always) var endIndex: Int { return _buffer.count }
    @inline(__always) var indices: Range<Int> { return Range(uncheckedBounds: (lower: 0, upper: _buffer.count)) }
    @inline(__always) func index(after i: Int) -> Int { return i + 1 }
    @inline(__always) func index(before i: Int) -> Int { return i - 1 }
    @inline(__always) func index(_ i: Int, offsetBy n: Int) -> Int { return i + n }
    @inline(__always) func distance(from a: Int, to b: Int) -> Int { return b - a }
    @inline(__always) func makeIterator() -> IndexingIterator<[Element]> { return IndexingIterator(_elements: self) }
    @inline(__always) func _step(_ at: inout Int) -> Element? {
        if at >= _buffer.count { return nil }
        let one: Element = _load(_tail(_buffer) + at * _stride(Element.self))
        at = at + 1
        return one
    }

    // Makes sure that no one else has the buffer, and that it has room for `n` elements.
    mutating func _own(_ n: Int, _ more: Bool) {
        let count = _buffer.count
        var room = n
        if more { room = Swift.max(n, Swift.max(4, count * 2)) }
        if _isUnique(&_buffer) {
            if n <= _buffer.capacity { return }
            let made = _Buffer<Element>.make(room)
            _copyBytes(_tail(made), _tail(_buffer), count * _stride(Element.self))
            made.count = count
            _buffer.count = 0
            _buffer = made
            return
        }
        let made = _Buffer<Element>.make(Swift.max(room, count))
        var from = _tail(_buffer)
        var to = _tail(made)
        if _isPlain(Element.self) {
            _copyBytes(to, from, count * _stride(Element.self))
        } else {
            var i = 0
            while i < count {
                _store(to, _load(from) as Element)
                from = from + _stride(Element.self)
                to = to + _stride(Element.self)
                i = i + 1
            }
        }
        made.count = count
        _buffer = made
    }
    @inline(__always) mutating func _unshare() {
        if !_isUnique(&_buffer) { _own(_buffer.count, false) }
    }

    @inline(__always) subscript(index: Int) -> Element {
        get {
            if UInt(bitPattern: index) >= UInt(bitPattern: _buffer.count) { _trap("Fatal error: Index out of range") }
            return _load(_tail(_buffer) + index * _stride(Element.self))
        }
        unsafeMutableAddress {
            _unshare()
            if UInt(bitPattern: index) >= UInt(bitPattern: _buffer.count) { _trap("Fatal error: Index out of range") }
            return UnsafeMutablePointer(_address: _tail(_buffer) + index * _stride(Element.self))
        }
    }
    subscript(bounds: Range<Int>) -> ArraySlice<Element> {
        get {
            precondition(bounds.lowerBound >= 0 && bounds.upperBound <= count, "Array index is out of range")
            return ArraySlice(_buffer: _buffer, startIndex: bounds.lowerBound, endIndex: bounds.upperBound, _shift: 0)
        }
        set { replaceSubrange(bounds, with: newValue) }
    }

    mutating func reserveCapacity(_ n: Int) {
        if n > _buffer.capacity { _own(n, false) }
    }
    @inline(__always) mutating func append(_ newElement: Element) {
        let n = _buffer.count
        if !_isUnique(&_buffer) || n >= _buffer.capacity { _own(n + 1, true) }
        _store(_tail(_buffer) + n * _stride(Element.self), newElement)
        _buffer.count = n + 1
    }
    mutating func append<S: Sequence>(contentsOf newElements: S) where S.Element == Element {
        // Plain ones that lie side by side go as one piece.
        if _isPlain(Element.self), newElements.withContiguousStorageIfAvailable({ _append($0._from, $0.count) }) != nil { return }
        let more = newElements.underestimatedCount
        if more > 0 { _own(count + more, count > 0) }
        for one in newElements { append(one) }
    }
    private mutating func _append(_ from: Int, _ more: Int) {
        let n = _buffer.count
        if more > 0 { _own(n + more, n > 0) }
        _copyBytes(_tail(_buffer) + n * _stride(Element.self), from, more * _stride(Element.self))
        if more > 0 { _buffer.count = n + more }
    }
    mutating func insert(_ newElement: Element, at i: Int) {
        let n = _buffer.count
        precondition(i >= 0 && i <= n, "Array index is out of range")
        _own(n + 1, true)
        let at = _tail(_buffer) + i * _stride(Element.self)
        _copyBytes(at + _stride(Element.self), at, (n - i) * _stride(Element.self))
        _store(at, newElement)
        _buffer.count = n + 1
    }
    mutating func replaceSubrange<C: Collection>(_ subrange: Range<Int>, with newElements: C) where C.Element == Element {
        let n = _buffer.count
        let low = subrange.lowerBound, high = subrange.upperBound
        precondition(low >= 0 && high <= n, "Array replace: subrange extends past the end")
        let items = Array(newElements)
        let more = items.count
        let size = _stride(Element.self)
        _own(n - (high - low) + more, more > high - low)
        let base = _tail(_buffer)
        var i = low
        while i < high { _destroy(base + i * size, Element.self); i = i + 1 }
        _copyBytes(base + (low + more) * size, base + high * size, (n - high) * size)
        i = 0
        if _isPlain(Element.self) { _copyBytes(base + low * size, _tail(items._buffer), more * size); _keep(items._buffer); i = more }
        while i < more { _store(base + (low + i) * size, items[i]); i = i + 1 }
        _buffer.count = n - (high - low) + more
    }
    @discardableResult mutating func remove(at i: Int) -> Element {
        let n = _buffer.count
        precondition(i >= 0 && i < n, "Index out of range")
        _unshare()
        let at = _tail(_buffer) + i * _stride(Element.self)
        let one: Element = _take(at)
        _copyBytes(at, at + _stride(Element.self), (n - i - 1) * _stride(Element.self))
        _buffer.count = n - 1
        return one
    }
    @discardableResult mutating func removeLast() -> Element {
        precondition(count > 0, "Can't remove last element from an empty collection")
        return remove(at: count - 1)
    }
    mutating func popLast() -> Element? { return count == 0 ? nil : remove(at: count - 1) }
    mutating func _customRemoveLast() -> Element? { return removeLast() }
    @discardableResult mutating func removeFirst() -> Element {
        precondition(count > 0, "Can't remove first element from an empty collection")
        return remove(at: 0)
    }
    mutating func removeAll(keepingCapacity keepCapacity: Bool = false) {
        if keepCapacity && _isUnique(&_buffer) {
            let kept = _buffer.capacity
            self = Array()
            reserveCapacity(kept)
        } else {
            self = Array()
        }
    }
    mutating func swapAt(_ i: Int, _ j: Int) {
        precondition(i >= 0 && i < count && j >= 0 && j < count, "Index out of range")
        if i == j { return }
        _unshare()
        let a = _tail(_buffer) + i * _stride(Element.self)
        let b = _tail(_buffer) + j * _stride(Element.self)
        let x: Element = _take(a)
        let y: Element = _take(b)
        _store(a, y)
        _store(b, x)
    }
    mutating func sort(by areInIncreasingOrder: (Element, Element) throws -> Bool) rethrows { self = try _mergeSorted(self, areInIncreasingOrder) }

    func withUnsafeBufferPointer<R, E: Error>(_ body: (UnsafeBufferPointer<Element>) throws(E) -> R) throws(E) -> R {
        defer { _keep(_buffer) }
        return try body(UnsafeBufferPointer(start: UnsafePointer(_address: _tail(_buffer)), count: count))
    }
    mutating func withUnsafeMutableBufferPointer<R, E: Error>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws(E) -> R) throws(E) -> R {
        _unshare()
        var all = UnsafeMutableBufferPointer<Element>(start: UnsafeMutablePointer(_address: _tail(_buffer)), count: count)
        defer { _keep(_buffer) }
        return try body(&all)
    }
    func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R {
        defer { _keep(_buffer) }
        return try body(UnsafeRawBufferPointer(start: UnsafeRawPointer(_address: _tail(_buffer)), count: count * _stride(Element.self)))
    }
    mutating func withUnsafeMutableBytes<R>(_ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R {
        _unshare()
        defer { _keep(_buffer) }
        return try body(UnsafeMutableRawBufferPointer(start: UnsafeMutableRawPointer(_address: _tail(_buffer)), count: count * _stride(Element.self)))
    }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R? { return try withUnsafeBufferPointer(body) }
    mutating func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R? {
        return try withUnsafeMutableBufferPointer(body)
    }
    static func + (lhs: [Element], rhs: [Element]) -> [Element] {
        var out = lhs
        out.append(contentsOf: rhs)
        return out
    }
    // `[nil] + all`: a list goes to one of optionals.
    @_disfavoredOverload static func + (lhs: [Element?], rhs: [Element]) -> [Element?] {
        var out = lhs
        for one in rhs { out.append(one) }
        return out
    }
    @_disfavoredOverload static func + (lhs: [Element], rhs: [Element?]) -> [Element?] {
        var out: [Element?] = []
        for one in lhs { out.append(one) }
        out.append(contentsOf: rhs)
        return out
    }
    static func += (lhs: inout [Element], rhs: [Element]) { lhs.append(contentsOf: rhs) }
}
protocol _ArrayLike {}


extension Array: Equatable where Element: Equatable {
    static func == (a: [Element], b: [Element]) -> Bool {
        let n = a.count
        if n != b.count { return false }
        if a._buffer === b._buffer { return true }
        if _isBits(Element.self) { return a.withUnsafeBufferPointer { x in b.withUnsafeBufferPointer { _compareBytes(x._from, $0._from, n * _stride(Element.self)) == 0 } } }
        var i = 0
        while i < n {
            if !(a[i] == b[i]) { return false }
            i = i + 1
        }
        return true
    }
}
extension Array: Hashable where Element: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher._feed(UInt64(count))
        for one in self { hasher.combine(one) }
    }
}
extension Array: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String {
        var out = "["
        var begun = false
        for one in self {
            if begun { out.append(", ") }
            begun = true
            _debugPrintAny(one, &out)
        }
        out.append("]")
        return out
    }
    var debugDescription: String { return description }
}
extension Array: Encodable where Element: Encodable {
    func encode(to encoder: any Encoder) throws {
        var c = encoder.unkeyedContainer()
        for one in self { try c.encode(one) }
    }
}
extension Array: Decodable where Element: Decodable {
    init(from decoder: any Decoder) throws {
        self.init()
        var c = try decoder.unkeyedContainer()
        while !c.isAtEnd { append(try c.decode(Element.self)) }
    }
}

// Its elements are those from `startIndex + _shift` on in the buffer.
@frozen struct ArraySlice<Element>: ExpressibleByArrayLiteral, RandomAccessCollection, MutableCollection, RangeReplaceableCollection {
    typealias Index = Int
    typealias Indices = Range<Int>
    typealias SubSequence = ArraySlice<Element>
    typealias Iterator = IndexingIterator<ArraySlice<Element>>
    typealias ArrayLiteralElement = Element
    var _buffer: _Buffer<Element>
    var startIndex: Int
    var endIndex: Int
    var _shift: Int
    init() { self.init([]) }
    init(_buffer: _Buffer<Element>, startIndex: Int, endIndex: Int, _shift: Int) {
        self._buffer = _buffer
        self.startIndex = startIndex
        self.endIndex = endIndex
        self._shift = _shift
    }
    init(arrayLiteral elements: Element...) { self.init(elements) }
    init(_ all: [Element]) { self.init(_buffer: all._buffer, startIndex: 0, endIndex: all.count, _shift: 0) }
    var _owner: AnyObject? { return _shift == 0 ? _buffer : nil }
    init<S: Sequence>(_ elements: S) where S.Element == Element { self.init(Array(elements)) }
    @inline(__always) var count: Int { return endIndex - startIndex }
    @inline(__always) var isEmpty: Bool { return endIndex == startIndex }
    func makeIterator() -> IndexingIterator<ArraySlice<Element>> { return IndexingIterator(_elements: self) }
    func _step(_ at: inout Int) -> Element? {
        if at >= endIndex { return nil }
        let one: Element = _load(_tail(_buffer) + (at + _shift) * _stride(Element.self))
        at = at + 1
        return one
    }
    // Its own buffer, with its elements alone
    mutating func _unshare() {
        if _isUnique(&_buffer) && startIndex + _shift == 0 && endIndex + _shift == _buffer.count { return }
        let all = Array(self)
        _buffer = all._buffer
        _shift = 0 - startIndex
    }
    @inline(__always) subscript(index: Int) -> Element {
        get {
            if index < startIndex || index >= endIndex { _trap("Fatal error: Index out of bounds") }
            return _load(_tail(_buffer) + (index + _shift) * _stride(Element.self))
        }
        unsafeMutableAddress {
            _unshare()
            if index < startIndex || index >= endIndex { _trap("Fatal error: Index out of bounds") }
            return UnsafeMutablePointer(_address: _tail(_buffer) + (index + _shift) * _stride(Element.self))
        }
    }
    subscript(bounds: Range<Int>) -> ArraySlice<Element> {
        get {
            precondition(bounds.lowerBound >= startIndex && bounds.upperBound <= endIndex, "ArraySlice index is out of range")
            return ArraySlice(_buffer: _buffer, startIndex: bounds.lowerBound, endIndex: bounds.upperBound, _shift: _shift)
        }
        set { replaceSubrange(bounds, with: newValue) }
    }
    mutating func replaceSubrange<C: Collection>(_ subrange: Range<Int>, with newElements: C) where C.Element == Element {
        var all = Array(self)
        let before = all.count
        all.replaceSubrange((subrange.lowerBound - startIndex)..<(subrange.upperBound - startIndex), with: newElements)
        endIndex = endIndex + all.count - before
        _buffer = all._buffer
        _shift = 0 - startIndex
    }
    mutating func append(_ newElement: Element) {
        _unshare()
        var all = Array(_buffer: _buffer)
        _buffer = _emptyObject(_Buffer<Element>.self)
        all.append(newElement)
        _buffer = all._buffer
        endIndex = endIndex + 1
    }
    func withUnsafeBufferPointer<R, E: Error>(_ body: (UnsafeBufferPointer<Element>) throws(E) -> R) throws(E) -> R {
        defer { _keep(_buffer) }
        return try body(UnsafeBufferPointer(start: UnsafePointer(_address: _tail(_buffer) + (startIndex + _shift) * _stride(Element.self)), count: count))
    }
    mutating func withUnsafeMutableBufferPointer<R, E: Error>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws(E) -> R) throws(E) -> R {
        _unshare()
        var all = UnsafeMutableBufferPointer<Element>(start: UnsafeMutablePointer(_address: _tail(_buffer) + (startIndex + _shift) * _stride(Element.self)), count: count)
        defer { _keep(_buffer) }
        return try body(&all)
    }
    mutating func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R? { return try withUnsafeMutableBufferPointer(body) }
    func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R {
        defer { _keep(_buffer) }
        return try body(UnsafeRawBufferPointer(start: UnsafeRawPointer(_address: _tail(_buffer) + (startIndex + _shift) * _stride(Element.self)), count: count * _stride(Element.self)))
    }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R? { return try withUnsafeBufferPointer(body) }
}
extension ArraySlice: Equatable where Element: Equatable {
    static func == (a: ArraySlice<Element>, b: ArraySlice<Element>) -> Bool {
        if a.count != b.count { return false }
        return (a._buffer === b._buffer && a.startIndex + a._shift == b.startIndex + b._shift) || a.elementsEqual(b)
    }
}
extension ArraySlice: Hashable where Element: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher._feed(UInt64(count))
        for one in self { hasher.combine(one) }
    }
}
extension ArraySlice: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { return Array(self).description }
    var debugDescription: String { return "ArraySlice(" + description + ")" }
}

// Collections go to those of wider types, and are asked whether they are of narrower ones, by what
// they have. The compiler calls these.
func _mapArray<A, B>(_ all: [A], _ f: (A) -> B) -> [B] {
    var out = [B]()
    out.reserveCapacity(all.count)
    for one in all { out.append(f(one)) }
    return out
}
func _castArray<A, B>(_ all: [A]) -> [B]? {
    var out = [B]()
    out.reserveCapacity(all.count)
    for one in all {
        guard let x = one as? B else { return nil }
        out.append(x)
    }
    return out
}
/// A number for a variable that is set by its name: what it has no room for is cut off, as C does.
func _cutNumber<A, B>(_ v: A) -> B? {
    if let same = v as? B { return same }
    guard let kind = B.self as? any _Cuts.Type else { return nil }
    if let n = v as? Int64 { return kind._cut(n) as? B }
    if let n = v as? UInt64 { return kind._cut(Int64(bitPattern: n)) as? B }
    return (v as? Double).flatMap { kind._cut($0) as? B }
}
protocol _Cuts { static func _cut(_ n: Int64) -> Self; static func _cut(_ d: Double) -> Self }
extension _Cuts where Self: FixedWidthInteger {
    static func _cut(_ n: Int64) -> Self { return Self(truncatingIfNeeded: n) }
    static func _cut(_ d: Double) -> Self { return Self(truncatingIfNeeded: Int64(exactly: d.rounded(.towardZero)) ?? 0) }
}
extension _Cuts where Self: BinaryFloatingPoint {
    static func _cut(_ n: Int64) -> Self { return Self(n) }
    static func _cut(_ d: Double) -> Self { return Self(d) }
}
extension Int: _Cuts {}
extension Int8: _Cuts {}
extension Int16: _Cuts {}
extension Int32: _Cuts {}
extension Int64: _Cuts {}
extension UInt: _Cuts {}
extension UInt8: _Cuts {}
extension UInt16: _Cuts {}
extension UInt32: _Cuts {}
extension UInt64: _Cuts {}
extension Double: _Cuts {}
extension Float: _Cuts {}
extension CGFloat: _Cuts {}
extension Bool: _Cuts {
    static func _cut(_ n: Int64) -> Bool { return n != 0 }
    static func _cut(_ d: Double) -> Bool { return d != 0 }
}
func _castSet<A: Hashable, B: Hashable>(_ all: Set<A>) -> Set<B>? {
    var out = Set<B>()
    for one in all {
        guard let x = one as? B else { return nil }
        out.insert(x)
    }
    return out
}
func _castDictionary<K: Hashable, V, L: Hashable, W>(_ all: [K: V]) -> [L: W]? {
    var out = [L: W]()
    for (key, value) in all {
        guard let k = key as? L, let v = value as? W else { return nil }
        out[k] = v
    }
    return out
}
