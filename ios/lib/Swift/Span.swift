// Views of elements that are somebody else's: an address and how many there are.

protocol BorrowingIteratorProtocol<Element, Failure>: ~Copyable, ~Escapable {
    associatedtype Element: ~Copyable
    associatedtype Failure: Error = Never
    mutating func nextSpan(maxCount: Int) throws(Failure) -> Span<Element>
    mutating func skip(by maximumOffset: Int) throws(Failure) -> Int
}
extension BorrowingIteratorProtocol where Self: ~Copyable & ~Escapable, Element: ~Copyable {
    mutating func nextSpan() throws(Failure) -> Span<Element> { return try nextSpan(maxCount: Int.max) }
    mutating func skip(by maximumOffset: Int) throws(Failure) -> Int {
        var left = maximumOffset
        while left > 0 {
            let some = try nextSpan(maxCount: left)
            if some.isEmpty { break }
            left -= some.count
        }
        return maximumOffset - left
    }
}
protocol Iterable<Element, Failure>: ~Copyable, ~Escapable {
    associatedtype Element: ~Copyable
    associatedtype Failure: Error = Never
    associatedtype BorrowingIterator: BorrowingIteratorProtocol<Element, Failure>, ~Copyable, ~Escapable
    var underestimatedCount: Int { get }
    func makeBorrowingIterator() -> BorrowingIterator
}
extension Iterable where Self: ~Copyable & ~Escapable, Element: ~Copyable {
    var underestimatedCount: Int { return 0 }
}

@frozen struct SpanIterator<Element: ~Copyable>: BorrowingIteratorProtocol {
    typealias Failure = Never
    var _rest: Span<Element>
    init(_ span: Span<Element>) { _rest = span }
    mutating func nextSpan(maxCount: Int) -> Span<Element> {
        let some = _rest.extracting(first: maxCount)
        _rest = _rest.extracting(droppingFirst: maxCount)
        return some
    }
}

@frozen struct Span<Element: ~Copyable>: Iterable, @unchecked Sendable {
    typealias Failure = Never
    typealias BorrowingIterator = SpanIterator<Element>
    typealias Index = Int
    let _pointer: UnsafeRawPointer?
    let _count: Int
    init() { _pointer = nil; _count = 0 }
    init(_unchecked pointer: UnsafeRawPointer?, count: Int) { _pointer = pointer; _count = count }
    init(_unsafeStart pointer: UnsafePointer<Element>, count: Int) {
        precondition(count >= 0, "Count must not be negative")
        self.init(_unchecked: UnsafeRawPointer(pointer), count: count)
    }
    init(_unsafeElements buffer: UnsafeBufferPointer<Element>) { self.init(_unchecked: UnsafeRawPointer(buffer.baseAddress), count: buffer.count) }
    init(_unsafeElements buffer: UnsafeMutableBufferPointer<Element>) { self.init(_unchecked: UnsafeRawPointer(buffer.baseAddress), count: buffer.count) }
    init(_unsafeElements buffer: Slice<UnsafeBufferPointer<Element>>) { self.init(_unsafeElements: UnsafeBufferPointer(rebasing: buffer)) }
    init(_unsafeElements buffer: Slice<UnsafeMutableBufferPointer<Element>>) { self.init(_unsafeElements: UnsafeMutableBufferPointer(rebasing: buffer)) }
    init(_unsafeBytes buffer: UnsafeRawBufferPointer) { self.init(_unchecked: buffer.baseAddress, count: buffer.count / _stride(Element.self)) }
    init(_unsafeBytes buffer: UnsafeMutableRawBufferPointer) { self.init(_unsafeBytes: UnsafeRawBufferPointer(buffer)) }
    init(_bytes bytes: RawSpan) { self.init(_unchecked: bytes._pointer, count: bytes._count / _stride(Element.self)) }
    @inline(__always) var _from: Int { return _bits(_pointer, Int.self) }
    @inline(__always) func _at(_ i: Int) -> Int { return _from + i * _stride(Element.self) }
    @inline(__always) var count: Int { return _count }
    @inline(__always) var isEmpty: Bool { return _count == 0 }
    var indices: Range<Int> { return 0..<_count }
    var underestimatedCount: Int { return _count }
    @inline(__always) subscript(position: Int) -> Element {
        unsafeAddress {
            precondition(position >= 0 && position < _count, "Index out of bounds")
            return UnsafePointer(_address: _at(position))
        }
    }
    @inline(__always) subscript(unchecked position: Int) -> Element {
        unsafeAddress { return UnsafePointer(_address: _at(position)) }
    }
    func extracting(_ bounds: Range<Int>) -> Span<Element> {
        precondition(bounds.lowerBound >= 0 && bounds.upperBound <= _count, "Index range out of bounds")
        return extracting(unchecked: bounds)
    }
    func extracting(unchecked bounds: Range<Int>) -> Span<Element> {
        return Span(_unchecked: _pointer.map { $0 + bounds.lowerBound * _stride(Element.self) }, count: bounds.upperBound - bounds.lowerBound)
    }
    func extracting(_ bounds: some RangeExpression<Int>) -> Span<Element> { return extracting(bounds.relative(to: indices)) }
    func extracting(unchecked bounds: ClosedRange<Int>) -> Span<Element> { return extracting(unchecked: bounds.lowerBound..<(bounds.upperBound + 1)) }
    func extracting(_: UnboundedRange) -> Span<Element> { return self }
    func extracting(first maxLength: Int) -> Span<Element> {
        precondition(maxLength >= 0, "Can't have a prefix of negative length")
        return Span(_unchecked: _pointer, count: min(maxLength, _count))
    }
    func extracting(droppingLast k: Int) -> Span<Element> {
        precondition(k >= 0, "Can't drop a negative number of elements")
        return Span(_unchecked: _pointer, count: _count - min(k, _count))
    }
    func extracting(last maxLength: Int) -> Span<Element> {
        precondition(maxLength >= 0, "Can't have a suffix of negative length")
        return extracting(unchecked: (_count - min(maxLength, _count))..<_count)
    }
    func extracting(droppingFirst k: Int) -> Span<Element> {
        precondition(k >= 0, "Can't drop a negative number of elements")
        return extracting(unchecked: min(k, _count)..<_count)
    }
    func _extracting(_ bounds: Range<Int>) -> Span<Element> { return extracting(bounds) }
    func _extracting(unchecked bounds: Range<Int>) -> Span<Element> { return extracting(unchecked: bounds) }
    func _extracting(_ bounds: some RangeExpression<Int>) -> Span<Element> { return extracting(bounds) }
    func _extracting(first maxLength: Int) -> Span<Element> { return extracting(first: maxLength) }
    func _extracting(droppingLast k: Int) -> Span<Element> { return extracting(droppingLast: k) }
    func _extracting(last maxLength: Int) -> Span<Element> { return extracting(last: maxLength) }
    func _extracting(droppingFirst k: Int) -> Span<Element> { return extracting(droppingFirst: k) }
    func withUnsafeBufferPointer<E: Error, R: ~Copyable>(_ body: (UnsafeBufferPointer<Element>) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeBufferPointer(start: _bits(_pointer, UnsafePointer<Element>?.self), count: _count))
    }
    func withUnsafeBytes<E: Error, R: ~Copyable>(_ body: (UnsafeRawBufferPointer) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeRawBufferPointer(start: _pointer, count: _count * _stride(Element.self)))
    }
    func isIdentical(to other: Span<Element>) -> Bool { return _from == other._from && _count == other._count }
    func isTriviallyIdentical(to other: Span<Element>) -> Bool { return isIdentical(to: other) }
    func indices(of other: Span<Element>) -> Range<Int>? {
        if other._count > _count { return nil }
        if other._count == 0 && _count == 0 { return other._from == _from ? 0..<0 : nil }
        let away = other._from - _from, step = _stride(Element.self)
        if away < 0 || away % step != 0 || away / step + other._count > _count { return nil }
        return (away / step)..<(away / step + other._count)
    }
    func makeBorrowingIterator() -> SpanIterator<Element> { return SpanIterator(self) }
}
extension Span where Element: BitwiseCopyable {
    var bytes: RawSpan { return RawSpan(_unchecked: _pointer, count: _count * _stride(Element.self)) }
}

@frozen struct RawSpan: @unchecked Sendable {
    let _pointer: UnsafeRawPointer?
    let _count: Int
    init() { _pointer = nil; _count = 0 }
    init(_unchecked pointer: UnsafeRawPointer?, count: Int) { _pointer = pointer; _count = count }
    init(_unsafeBytes buffer: UnsafeRawBufferPointer) { self.init(_unchecked: buffer.baseAddress, count: buffer.count) }
    init(_unsafeBytes buffer: UnsafeMutableRawBufferPointer) { self.init(_unchecked: UnsafeRawPointer(buffer.baseAddress), count: buffer.count) }
    init(_unsafeBytes buffer: Slice<UnsafeRawBufferPointer>) { self.init(_unsafeBytes: UnsafeRawBufferPointer(rebasing: buffer)) }
    init(_unsafeStart pointer: UnsafeRawPointer, byteCount: Int) { self.init(_unchecked: pointer, count: byteCount) }
    init<T>(_unsafeElements buffer: UnsafeBufferPointer<T>) { self.init(_unsafeBytes: UnsafeRawBufferPointer(buffer)) }
    init<T>(_unsafeElements buffer: UnsafeMutableBufferPointer<T>) { self.init(_unsafeBytes: UnsafeRawBufferPointer(buffer)) }
    init<T>(_elements span: Span<T>) { self.init(_unchecked: span._pointer, count: span._count * _stride(T.self)) }
    @inline(__always) var _from: Int { return _bits(_pointer, Int.self) }
    var byteCount: Int { return _count }
    var isEmpty: Bool { return _count == 0 }
    var byteOffsets: Range<Int> { return 0..<_count }
    subscript(offset: Int) -> UInt8 {
        precondition(offset >= 0 && offset < _count, "Index out of bounds")
        return _load(_from + offset)
    }
    subscript(unchecked offset: Int) -> UInt8 { return _load(_from + offset) }
    func extracting(_ bounds: Range<Int>) -> RawSpan {
        precondition(bounds.lowerBound >= 0 && bounds.upperBound <= _count, "Byte offset range out of bounds")
        return extracting(unchecked: bounds)
    }
    func extracting(unchecked bounds: Range<Int>) -> RawSpan {
        return RawSpan(_unchecked: _pointer.map { $0 + bounds.lowerBound }, count: bounds.upperBound - bounds.lowerBound)
    }
    func extracting(_ bounds: some RangeExpression<Int>) -> RawSpan { return extracting(bounds.relative(to: byteOffsets)) }
    func extracting(_: UnboundedRange) -> RawSpan { return self }
    func extracting(first maxLength: Int) -> RawSpan {
        precondition(maxLength >= 0, "Can't have a prefix of negative length")
        return RawSpan(_unchecked: _pointer, count: min(maxLength, _count))
    }
    func extracting(droppingLast k: Int) -> RawSpan { return RawSpan(_unchecked: _pointer, count: _count - min(k, _count)) }
    func extracting(last maxLength: Int) -> RawSpan { return extracting(unchecked: (_count - min(maxLength, _count))..<_count) }
    func extracting(droppingFirst k: Int) -> RawSpan { return extracting(unchecked: min(k, _count)..<_count) }
    func _extracting(_ bounds: Range<Int>) -> RawSpan { return extracting(bounds) }
    func _extracting(unchecked bounds: Range<Int>) -> RawSpan { return extracting(unchecked: bounds) }
    func _extracting(first maxLength: Int) -> RawSpan { return extracting(first: maxLength) }
    func _extracting(droppingFirst k: Int) -> RawSpan { return extracting(droppingFirst: k) }
    func withUnsafeBytes<E: Error, R: ~Copyable>(_ body: (UnsafeRawBufferPointer) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeRawBufferPointer(start: _pointer, count: _count))
    }
    func _unsafeView<T: BitwiseCopyable>(as type: T.Type) -> Span<T> { return Span(_bytes: self) }
    func unsafeLoad<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T {
        precondition(offset >= 0 && offset + _size(T.self) <= _count, "Byte offset range out of bounds")
        return _load(_from + offset)
    }
    func unsafeLoad<T>(fromUncheckedByteOffset offset: Int, as type: T.Type) -> T { return _load(_from + offset) }
    func unsafeLoadUnaligned<T: BitwiseCopyable>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return unsafeLoad(fromByteOffset: offset, as: type) }
    func unsafeLoadUnaligned<T: BitwiseCopyable>(fromUncheckedByteOffset offset: Int, as type: T.Type) -> T { return _load(_from + offset) }
    func isIdentical(to other: RawSpan) -> Bool { return _from == other._from && _count == other._count }
    func byteOffsets(of other: RawSpan) -> Range<Int>? {
        let away = other._from - _from
        if away < 0 || away + other._count > _count { return nil }
        return away..<(away + other._count)
    }
}

@frozen struct MutableSpan<Element: ~Copyable>: @unchecked Sendable {
    typealias Index = Int
    let _pointer: UnsafeMutableRawPointer?
    let _count: Int
    init() { _pointer = nil; _count = 0 }
    init(_unchecked pointer: UnsafeMutableRawPointer?, count: Int) { _pointer = pointer; _count = count }
    init(_unsafeStart pointer: UnsafeMutablePointer<Element>, count: Int) { self.init(_unchecked: UnsafeMutableRawPointer(pointer), count: count) }
    init(_unsafeElements buffer: UnsafeMutableBufferPointer<Element>) { self.init(_unchecked: UnsafeMutableRawPointer(buffer.baseAddress), count: buffer.count) }
    init(_unsafeElements buffer: Slice<UnsafeMutableBufferPointer<Element>>) { self.init(_unsafeElements: UnsafeMutableBufferPointer(rebasing: buffer)) }
    init(_unsafeBytes buffer: UnsafeMutableRawBufferPointer) { self.init(_unchecked: buffer.baseAddress, count: buffer.count / _stride(Element.self)) }
    @inline(__always) var _from: Int { return _bits(_pointer, Int.self) }
    @inline(__always) func _at(_ i: Int) -> Int { return _from + i * _stride(Element.self) }
    var _buffer: UnsafeMutableBufferPointer<Element> { return UnsafeMutableBufferPointer(start: _bits(_pointer, UnsafeMutablePointer<Element>?.self), count: _count) }
    @inline(__always) var count: Int { return _count }
    @inline(__always) var isEmpty: Bool { return _count == 0 }
    var indices: Range<Int> { return 0..<_count }
    var span: Span<Element> { return Span(_unchecked: _pointer.map { UnsafeRawPointer($0) }, count: _count) }
    @inline(__always) subscript(position: Int) -> Element {
        unsafeAddress {
            precondition(position >= 0 && position < _count, "Index out of bounds")
            return UnsafePointer(_address: _at(position))
        }
        nonmutating unsafeMutableAddress {
            precondition(position >= 0 && position < _count, "Index out of bounds")
            return UnsafeMutablePointer(_address: _at(position))
        }
    }
    @inline(__always) subscript(unchecked position: Int) -> Element {
        unsafeAddress { return UnsafePointer(_address: _at(position)) }
        nonmutating unsafeMutableAddress { return UnsafeMutablePointer(_address: _at(position)) }
    }
    mutating func swapAt(_ i: Int, _ j: Int) {
        precondition(i >= 0 && i < _count && j >= 0 && j < _count, "Index out of bounds")
        swapAt(unchecked: i, unchecked: j)
    }
    mutating func swapAt(unchecked i: Int, unchecked j: Int) {
        if i == j { return }
        let one: Element = _take(_at(i))
        _copyBytes(_at(i), _at(j), _stride(Element.self))
        _store(_at(j), one)
    }
    mutating func extracting(_ bounds: Range<Int>) -> MutableSpan<Element> {
        precondition(bounds.lowerBound >= 0 && bounds.upperBound <= _count, "Index range out of bounds")
        return extracting(unchecked: bounds)
    }
    mutating func extracting(unchecked bounds: Range<Int>) -> MutableSpan<Element> {
        return MutableSpan(_unchecked: _pointer.map { $0 + bounds.lowerBound * _stride(Element.self) }, count: bounds.upperBound - bounds.lowerBound)
    }
    mutating func extracting(_ bounds: some RangeExpression<Int>) -> MutableSpan<Element> { return extracting(bounds.relative(to: indices)) }
    mutating func extracting(_: UnboundedRange) -> MutableSpan<Element> { return self }
    mutating func extracting(first maxLength: Int) -> MutableSpan<Element> { return extracting(unchecked: 0..<min(maxLength, _count)) }
    mutating func extracting(droppingLast k: Int) -> MutableSpan<Element> { return extracting(unchecked: 0..<(_count - min(k, _count))) }
    mutating func extracting(last maxLength: Int) -> MutableSpan<Element> { return extracting(unchecked: (_count - min(maxLength, _count))..<_count) }
    mutating func extracting(droppingFirst k: Int) -> MutableSpan<Element> { return extracting(unchecked: min(k, _count)..<_count) }
    mutating func _extracting(_ bounds: Range<Int>) -> MutableSpan<Element> { return extracting(bounds) }
    mutating func _extracting(first maxLength: Int) -> MutableSpan<Element> { return extracting(first: maxLength) }
    mutating func _extracting(droppingFirst k: Int) -> MutableSpan<Element> { return extracting(droppingFirst: k) }
    func withUnsafeBufferPointer<E: Error, R: ~Copyable>(_ body: (UnsafeBufferPointer<Element>) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeBufferPointer(_buffer))
    }
    mutating func withUnsafeMutableBufferPointer<E: Error, R: ~Copyable>(_ body: (UnsafeMutableBufferPointer<Element>) throws(E) -> R) throws(E) -> R {
        return try body(_buffer)
    }
    func withUnsafeBytes<E: Error, R: ~Copyable>(_ body: (UnsafeRawBufferPointer) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeRawBufferPointer(_buffer))
    }
    mutating func withUnsafeMutableBytes<E: Error, R: ~Copyable>(_ body: (UnsafeMutableRawBufferPointer) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeMutableRawBufferPointer(_buffer))
    }
    mutating func _mutatingAll() -> MutableSpan<Element> { return self }
    func isIdentical(to other: Span<Element>) -> Bool { return span.isIdentical(to: other) }
}
extension MutableSpan where Element: Copyable {
    mutating func update(repeating repeatedValue: Element) { _buffer.update(repeating: repeatedValue) }
    mutating func update<S: Sequence>(from source: S) -> (unwritten: S.Iterator, index: Int) where S.Element == Element {
        var it = source.makeIterator()
        var n = 0
        while n < _count, let one = it.next() { _assign(_at(n), one); n += 1 }
        return (it, n)
    }
    mutating func update(from source: inout some IteratorProtocol<Element>) -> Int {
        var n = 0
        while n < _count, let one = source.next() { _assign(_at(n), one); n += 1 }
        return n
    }
    @discardableResult mutating func update(fromContentsOf source: some Collection<Element>) -> Int {
        var n = 0
        for one in source {
            precondition(n < _count, "destination span cannot contain every element from source.")
            _assign(_at(n), one)
            n += 1
        }
        return n
    }
    @discardableResult mutating func update(fromContentsOf source: Span<Element>) -> Int {
        precondition(source.count <= _count, "destination span cannot contain every element from source.")
        var n = 0
        while n < source.count { _assign(_at(n), source[unchecked: n]); n += 1 }
        return n
    }
    @discardableResult mutating func update(fromContentsOf source: MutableSpan<Element>) -> Int { return update(fromContentsOf: source.span) }
}
extension MutableSpan where Element: BitwiseCopyable {
    var bytes: RawSpan { return span.bytes }
    var mutableBytes: MutableRawSpan { mutating get { return MutableRawSpan(_unchecked: _pointer, count: _count * _stride(Element.self)) } }
}

@frozen struct MutableRawSpan: @unchecked Sendable {
    let _pointer: UnsafeMutableRawPointer?
    let _count: Int
    init() { _pointer = nil; _count = 0 }
    init(_unchecked pointer: UnsafeMutableRawPointer?, count: Int) { _pointer = pointer; _count = count }
    init(_unsafeBytes buffer: UnsafeMutableRawBufferPointer) { self.init(_unchecked: buffer.baseAddress, count: buffer.count) }
    init(_unsafeStart pointer: UnsafeMutableRawPointer, byteCount: Int) { self.init(_unchecked: pointer, count: byteCount) }
    init<T: BitwiseCopyable>(_elements span: MutableSpan<T>) { self.init(_unchecked: span._pointer, count: span._count * _stride(T.self)) }
    @inline(__always) var _from: Int { return _bits(_pointer, Int.self) }
    var byteCount: Int { return _count }
    var isEmpty: Bool { return _count == 0 }
    var byteOffsets: Range<Int> { return 0..<_count }
    var bytes: RawSpan { return RawSpan(_unchecked: _pointer.map { UnsafeRawPointer($0) }, count: _count) }
    mutating func storeBytes<T: BitwiseCopyable>(of value: T, toByteOffset offset: Int = 0, as type: T.Type) {
        precondition(offset >= 0 && offset + _size(T.self) <= _count, "Byte offset range out of bounds")
        _store(_from + offset, value)
    }
    mutating func storeBytes<T: BitwiseCopyable>(of value: T, toUncheckedByteOffset offset: Int, as type: T.Type) { _store(_from + offset, value) }
    func unsafeLoad<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return bytes.unsafeLoad(fromByteOffset: offset, as: type) }
    func unsafeLoadUnaligned<T: BitwiseCopyable>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return bytes.unsafeLoad(fromByteOffset: offset, as: type) }
    mutating func update(fromContentsOf source: RawSpan) -> Int {
        precondition(source._count <= _count, "destination span cannot contain every byte from source.")
        _copyBytes(_from, source._from, source._count)
        return source._count
    }
    mutating func extracting(_ bounds: Range<Int>) -> MutableRawSpan {
        precondition(bounds.lowerBound >= 0 && bounds.upperBound <= _count, "Byte offset range out of bounds")
        return MutableRawSpan(_unchecked: _pointer.map { $0 + bounds.lowerBound }, count: bounds.upperBound - bounds.lowerBound)
    }
    mutating func extracting(first maxLength: Int) -> MutableRawSpan { return extracting(0..<min(maxLength, _count)) }
    mutating func extracting(droppingFirst k: Int) -> MutableRawSpan { return extracting(min(k, _count)..<_count) }
    func withUnsafeBytes<E: Error, R: ~Copyable>(_ body: (UnsafeRawBufferPointer) throws(E) -> R) throws(E) -> R { return try bytes.withUnsafeBytes(body) }
    mutating func withUnsafeMutableBytes<E: Error, R: ~Copyable>(_ body: (UnsafeMutableRawBufferPointer) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeMutableRawBufferPointer(start: _pointer, count: _count))
    }
}

// Room that is being filled. What is in it goes with it, unless whoever lent the room took note of
// how much there is.
@frozen struct OutputSpan<Element: ~Copyable>: ~Copyable, @unchecked Sendable {
    let _pointer: UnsafeMutableRawPointer?
    let capacity: Int
    var _count: Int
    init() { _pointer = nil; capacity = 0; _count = 0 }
    init(buffer: UnsafeMutableBufferPointer<Element>, initializedCount: Int) {
        precondition(initializedCount >= 0 && initializedCount <= buffer.count, "OutputSpan count is not within capacity")
        _pointer = UnsafeMutableRawPointer(buffer.baseAddress)
        capacity = buffer.count
        _count = initializedCount
    }
    init(buffer: Slice<UnsafeMutableBufferPointer<Element>>, initializedCount: Int) {
        self.init(buffer: UnsafeMutableBufferPointer(rebasing: buffer), initializedCount: initializedCount)
    }
    deinit {
        var i = 0
        while i < _count { _destroy(_from + i * _stride(Element.self), Element.self); i += 1 }
    }
    @inline(__always) var _from: Int { return _bits(_pointer, Int.self) }
    @inline(__always) func _at(_ i: Int) -> Int { return _from + i * _stride(Element.self) }
    @inline(__always) var count: Int { return _count }
    var freeCapacity: Int { return capacity - _count }
    var isEmpty: Bool { return _count == 0 }
    var isFull: Bool { return _count == capacity }
    var indices: Range<Int> { return 0..<_count }
    var span: Span<Element> { return Span(_unchecked: _pointer.map { UnsafeRawPointer($0) }, count: _count) }
    var mutableSpan: MutableSpan<Element> { mutating get { return MutableSpan(_unchecked: _pointer, count: _count) } }
    subscript(position: Int) -> Element {
        unsafeAddress {
            precondition(position >= 0 && position < _count, "Index out of bounds")
            return UnsafePointer(_address: _at(position))
        }
        unsafeMutableAddress {
            precondition(position >= 0 && position < _count, "Index out of bounds")
            return UnsafeMutablePointer(_address: _at(position))
        }
    }
    subscript(unchecked position: Int) -> Element {
        unsafeAddress { return UnsafePointer(_address: _at(position)) }
        unsafeMutableAddress { return UnsafeMutablePointer(_address: _at(position)) }
    }
    mutating func append(_ value: consuming Element) {
        precondition(_count < capacity, "OutputSpan capacity overflow")
        _store(_at(_count), value)
        _count += 1
    }
    @discardableResult mutating func removeLast() -> Element {
        precondition(_count > 0, "OutputSpan underflow")
        _count -= 1
        return _take(_at(_count))
    }
    mutating func removeLast(_ k: Int) {
        precondition(k >= 0 && k <= _count, "OutputSpan underflow")
        var left = k
        while left > 0 { _count -= 1; _destroy(_at(_count), Element.self); left -= 1 }
    }
    mutating func removeAll() { removeLast(_count) }
    mutating func swapAt(_ i: Int, _ j: Int) { var all = mutableSpan; all.swapAt(i, j) }
    mutating func withUnsafeMutableBufferPointer<E: Error, R: ~Copyable>(_ body: (UnsafeMutableBufferPointer<Element>, inout Int) throws(E) -> R) throws(E) -> R {
        var n = _count
        defer {
            precondition(n >= 0 && n <= capacity, "OutputSpan capacity overflow")
            _count = n
        }
        return try body(UnsafeMutableBufferPointer(start: _bits(_pointer, UnsafeMutablePointer<Element>?.self), count: capacity), &n)
    }
    consuming func finalize(for buffer: UnsafeMutableBufferPointer<Element>) -> Int {
        precondition(buffer._from == _from && buffer.count == capacity, "OutputSpan identity mismatch")
        let n = _count
        _count = 0
        return n
    }
    consuming func finalize(for buffer: Slice<UnsafeMutableBufferPointer<Element>>) -> Int { return finalize(for: UnsafeMutableBufferPointer(rebasing: buffer)) }
}
extension OutputSpan where Element: Copyable {
    mutating func append(repeating repeatedValue: Element, count n: Int) {
        precondition(n <= capacity - _count, "OutputSpan capacity overflow")
        var left = n
        while left > 0 { append(repeatedValue); left -= 1 }
    }
    mutating func append(copying source: Span<Element>) {
        precondition(source.count <= capacity - _count, "OutputSpan capacity overflow")
        var i = 0
        while i < source.count { append(source[unchecked: i]); i += 1 }
    }
}
@frozen struct OutputRawSpan: ~Copyable, @unchecked Sendable {
    let _pointer: UnsafeMutableRawPointer?
    let capacity: Int
    var _count: Int
    init() { _pointer = nil; capacity = 0; _count = 0 }
    init(buffer: UnsafeMutableRawBufferPointer, initializedCount: Int) { _pointer = buffer.baseAddress; capacity = buffer.count; _count = initializedCount }
    @inline(__always) var _from: Int { return _bits(_pointer, Int.self) }
    var byteCount: Int { return _count }
    var freeCapacity: Int { return capacity - _count }
    var isEmpty: Bool { return _count == 0 }
    var isFull: Bool { return _count == capacity }
    var bytes: RawSpan { return RawSpan(_unchecked: _pointer.map { UnsafeRawPointer($0) }, count: _count) }
    var mutableBytes: MutableRawSpan { mutating get { return MutableRawSpan(_unchecked: _pointer, count: _count) } }
    mutating func append(_ value: UInt8) {
        precondition(_count < capacity, "OutputRawSpan capacity overflow")
        _store(_from + _count, value)
        _count += 1
    }
    mutating func append<T: BitwiseCopyable>(_ value: T, as type: T.Type) {
        precondition(_size(T.self) <= capacity - _count, "OutputRawSpan capacity overflow")
        _store(_from + _count, value)
        _count += _size(T.self)
    }
    mutating func append<T: BitwiseCopyable>(repeating value: T, count n: Int, as type: T.Type) {
        var left = n
        while left > 0 { append(value, as: type); left -= 1 }
    }
    @discardableResult mutating func removeLast() -> UInt8 {
        precondition(_count > 0, "OutputRawSpan underflow")
        _count -= 1
        return _load(_from + _count)
    }
    mutating func removeLast(_ k: Int) { precondition(k >= 0 && k <= _count, "OutputRawSpan underflow"); _count -= k }
    mutating func removeAll() { _count = 0 }
    mutating func withUnsafeMutableBytes<E: Error, R: ~Copyable>(_ body: (UnsafeMutableRawBufferPointer, inout Int) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeMutableRawBufferPointer(start: _pointer, count: capacity), &_count)
    }
    consuming func finalize(for buffer: UnsafeMutableRawBufferPointer) -> Int {
        precondition(buffer._from == _from && buffer.count == capacity, "OutputRawSpan identity mismatch")
        return _count
    }
}

func _overrideLifetime<T: ~Copyable & ~Escapable, U: ~Copyable & ~Escapable>(_ dependent: consuming T, borrowing source: borrowing U) -> T { return dependent }
func _overrideLifetime<T: ~Copyable & ~Escapable, U: ~Copyable & ~Escapable>(_ dependent: consuming T, copying source: borrowing U) -> T { return dependent }
func _overrideLifetime<T: ~Copyable & ~Escapable, U: ~Copyable & ~Escapable>(_ dependent: consuming T, mutating source: inout U) -> T { return dependent }

// ---- who lends theirs ----

extension Array: Iterable {
    typealias Failure = Never
    typealias BorrowingIterator = SpanIterator<Element>
    var span: Span<Element> { return Span(_unchecked: UnsafeRawPointer(_address: _base), count: count) }
    var mutableSpan: MutableSpan<Element> {
        mutating get { return withUnsafeMutableBufferPointer { MutableSpan(_unsafeElements: $0) } }
    }
    func makeBorrowingIterator() -> SpanIterator<Element> { return SpanIterator(span) }
    init<E: Error>(capacity: Int, initializingWith initializer: (inout OutputSpan<Element>) throws(E) -> Void) throws(E) {
        self.init()
        try append(addingCapacity: capacity, initializingWith: initializer)
    }
    mutating func append<E: Error>(addingCapacity n: Int, initializingWith initializer: (inout OutputSpan<Element>) throws(E) -> Void) throws(E) {
        let room = UnsafeMutableBufferPointer<Element>.allocate(capacity: n)
        var out = OutputSpan(buffer: room, initializedCount: 0)
        defer {
            let made = out.finalize(for: room)
            reserveCapacity(count + made)
            var i = 0
            while i < made { append(_take(room._from + i * _stride(Element.self))); i += 1 }
            room.deallocate()
        }
        try initializer(&out)
    }
}
extension ArraySlice: Iterable {
    typealias Failure = Never
    typealias BorrowingIterator = SpanIterator<Element>
    var span: Span<Element> { return withUnsafeBufferPointer { Span(_unsafeElements: $0) } }
    var mutableSpan: MutableSpan<Element> { mutating get { return withUnsafeMutableBufferPointer { MutableSpan(_unsafeElements: $0) } } }
    func makeBorrowingIterator() -> SpanIterator<Element> { return SpanIterator(span) }
}
extension UnsafeBufferPointer: Iterable {
    typealias Failure = Never
    typealias BorrowingIterator = SpanIterator<Element>
    var span: Span<Element> { return Span(_unsafeElements: self) }
    func makeBorrowingIterator() -> SpanIterator<Element> { return SpanIterator(span) }
}
extension UnsafeMutableBufferPointer: Iterable {
    typealias Failure = Never
    typealias BorrowingIterator = SpanIterator<Element>
    var span: Span<Element> { return Span(_unsafeElements: self) }
    var mutableSpan: MutableSpan<Element> { return MutableSpan(_unsafeElements: self) }
    func makeBorrowingIterator() -> SpanIterator<Element> { return SpanIterator(span) }
}
extension UnsafeRawBufferPointer { var bytes: RawSpan { return RawSpan(_unsafeBytes: self) } }
extension UnsafeMutableRawBufferPointer {
    var bytes: RawSpan { return RawSpan(_unsafeBytes: self) }
    var mutableBytes: MutableRawSpan { return MutableRawSpan(_unsafeBytes: self) }
}
