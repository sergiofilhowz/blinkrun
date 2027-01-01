// As many elements as its type says, where the value itself is.

@_native("slots") struct _Slots<let count: Int, Element: ~Copyable>: ~Copyable {}
extension _Slots: Copyable where Element: Copyable {}
// (What Apple's say of it)
extension _Slots: CustomStringConvertible { var description: String { return "(Unknown)" } }

/// Room for a value in the function that asks: its address.
@_native("hollow") func _hollow<T>(_ type: T.Type) -> Int

@frozen struct InlineArray<let count: Int, Element: ~Copyable>: ~Copyable {
    typealias Index = Int
    var _storage: _Slots<count, Element>

    /// `fill` puts all the elements where it is told, or lets go of those that it has made and throws.
    @inline(__always) init<E: Error>(_filled fill: (Int) throws(E) -> Void) throws(E) {
        let at = _hollow(_Slots<count, Element>.self)
        try fill(at)
        _storage = _take(at)
    }
    init<E: Error>(_ body: (Int) throws(E) -> Element) throws(E) {
        try self.init(_filled: { (at: Int) throws(E) in
            var i = 0
            do {
                while i < Self.count { _store(at + i * _stride(Element.self), try body(i)); i += 1 }
            } catch {
                Self._end(at, i)
                throw error
            }
        })
    }
    init<E: Error>(first: consuming Element, next: (borrowing Element) throws(E) -> Element) throws(E) {
        var one: Element? = consume first
        try self.init(_filled: { (at: Int) throws(E) in
            if Self.count == 0 { return }
            _store(at, one.take()!)
            var i = 1
            do {
                while i < Self.count {
                    let here = at + i * _stride(Element.self)
                    _store(here, try next(UnsafePointer<Element>(_address: here - _stride(Element.self)).pointee))
                    i += 1
                }
            } catch {
                Self._end(at, i)
                throw error
            }
        })
    }
    init<E: Error>(initializingWith initializer: (inout OutputSpan<Element>) throws(E) -> Void) throws(E) {
        try self.init(_filled: { (at: Int) throws(E) in
            let all = UnsafeMutableBufferPointer<Element>(start: UnsafeMutablePointer(_address: at), count: Self.count)
            var some = OutputSpan<Element>(buffer: all, initializedCount: 0)
            try initializer(&some)
            let made = some.finalize(for: all)
            precondition(made == Self.count, "InlineArray initialization underflow")
        })
    }

    @inline(__always) var count: Int { return Self.count }
    static func _end(_ at: Int, _ made: Int) {
        var i = 0
        while i < made { _destroy(at + i * _stride(Element.self), Element.self); i += 1 }
    }
    var isEmpty: Bool { return Self.count == 0 }
    var indices: Range<Int> { return 0..<Self.count }
    var startIndex: Int { return 0 }
    var endIndex: Int { return Self.count }
    borrowing func index(after i: Int) -> Int { return i + 1 }
    borrowing func index(before i: Int) -> Int { return i - 1 }

    subscript(i: Int) -> Element {
        unsafeAddress {
            precondition(i >= 0 && i < Self.count, "Index out of bounds")
            return UnsafePointer(_address: _place(_storage) + i * _stride(Element.self))
        }
        unsafeMutableAddress {
            precondition(i >= 0 && i < Self.count, "Index out of bounds")
            return UnsafeMutablePointer(_address: _address(&_storage) + i * _stride(Element.self))
        }
    }
    subscript(unchecked i: Int) -> Element {
        unsafeAddress { return UnsafePointer(_address: _place(_storage) + i * _stride(Element.self)) }
        unsafeMutableAddress { return UnsafeMutablePointer(_address: _address(&_storage) + i * _stride(Element.self)) }
    }
    mutating func swapAt(_ i: Int, _ j: Int) {
        precondition(i >= 0 && i < Self.count && j >= 0 && j < Self.count, "Index out of bounds")
        if i == j { return }
        let at = _address(&_storage), a = at + i * _stride(Element.self), b = at + j * _stride(Element.self)
        let one: Element = _take(a), other: Element = _take(b)
        _store(a, other)
        _store(b, one)
    }
    var span: Span<Element> { return Span(_unchecked: UnsafeRawPointer(_address: _place(_storage)), count: Self.count) }
    var mutableSpan: MutableSpan<Element> {
        mutating get { return MutableSpan(_unchecked: UnsafeMutableRawPointer(_address: _address(&_storage)), count: Self.count) }
    }
}
extension InlineArray: Copyable where Element: Copyable {}
extension InlineArray: BitwiseCopyable where Element: BitwiseCopyable {}
extension InlineArray: @unchecked Sendable where Element: Sendable {}
extension InlineArray where Element: Copyable {
    init(repeating value: Element) {
        self.init(_filled: { (at: Int) in
            var i = 0
            while i < Self.count { _store(at + i * _stride(Element.self), value); i += 1 }
        })
    }
}
extension InlineArray: Iterable where Element: ~Copyable {
    typealias Failure = Never
    typealias BorrowingIterator = SpanIterator<Element>
    func makeBorrowingIterator() -> SpanIterator<Element> { return SpanIterator(span) }
}
