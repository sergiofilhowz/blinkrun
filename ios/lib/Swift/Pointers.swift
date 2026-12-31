// An address is one word. `nil` is 0.

protocol _Pointer: Hashable, Strideable, CustomDebugStringConvertible {
    var _address: Int { get }
    init(_address: Int)
}
extension _Pointer {
    init?(bitPattern: Int) { if bitPattern == 0 { return nil }; self.init(_address: bitPattern) }
    init?(bitPattern: UInt) { if bitPattern == 0 { return nil }; self.init(_address: Int(bitPattern: bitPattern)) }
    init(_ other: OpaquePointer) { self.init(_address: other._address) }
    init?(_ other: OpaquePointer?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    static func == (a: Self, b: Self) -> Bool { return a._address == b._address }
    static func < (a: Self, b: Self) -> Bool { return UInt(bitPattern: a._address) < UInt(bitPattern: b._address) }
    func hash(into hasher: inout Hasher) { hasher.combine(_address) }
    var debugDescription: String { return "0x" + _paddedHex(UInt64(UInt(bitPattern: _address)), 16) }
    var hashValue: Int { return _rawHashValue(seed: 0) }
}
func _paddedHex(_ x: UInt64, _ width: Int) -> String {
    let text = String(x, radix: 16)
    return String(repeating: "0", count: width - text.utf8.count) + text
}

@frozen @_native("ptr") struct OpaquePointer: _Pointer, CVarArg {
    typealias Stride = Int
    @_native("same_bits") init(_address: Int)
    @_native("same_bits") var _address: Int { get }
    init<T>(_ from: UnsafePointer<T>) { self.init(_address: from._address) }
    init?<T>(_ from: UnsafePointer<T>?) { guard let one = from else { return nil }; self.init(_address: one._address) }
    init<T>(_ from: UnsafeMutablePointer<T>) { self.init(_address: from._address) }
    init?<T>(_ from: UnsafeMutablePointer<T>?) { guard let one = from else { return nil }; self.init(_address: one._address) }
    init(_ from: UnsafeRawPointer) { self.init(_address: from._address) }
    init(_ from: UnsafeMutableRawPointer) { self.init(_address: from._address) }
    func distance(to other: OpaquePointer) -> Int { return other._address - _address }
    func advanced(by n: Int) -> OpaquePointer { return OpaquePointer(_address: _address + n) }
}
@frozen @_native("ptr") struct UnsafePointer<Pointee>: _Pointer, CVarArg {
    typealias Stride = Int
    @_native("same_bits") init(_address: Int)
    @_native("same_bits") var _address: Int { get }
    @inline(__always) init(_ other: UnsafePointer<Pointee>) { self = other }
    @inline(__always) init(_ other: UnsafeMutablePointer<Pointee>) { self.init(_address: other._address) }
    init?(_ other: UnsafePointer<Pointee>?) { guard let one = other else { return nil }; self = one }
    init?(_ other: UnsafeMutablePointer<Pointee>?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    @inline(__always) var pointee: Pointee { return _load(_address) }
    @inline(__always) subscript(i: Int) -> Pointee { return _load(_address + i * _stride(Pointee.self)) }
    func deallocate() { _free(_address) }
    @inline(__always) func distance(to other: UnsafePointer<Pointee>) -> Int { return (other._address - _address) / _stride(Pointee.self) }
    @inline(__always) func advanced(by n: Int) -> UnsafePointer<Pointee> { return UnsafePointer(_address: _address + n * _stride(Pointee.self)) }
    func withMemoryRebound<T, R>(to type: T.Type, capacity count: Int, _ body: (UnsafePointer<T>) throws -> R) rethrows -> R { return try body(UnsafePointer<T>(_address: _address)) }
    static func + (a: UnsafePointer<Pointee>, n: Int) -> UnsafePointer<Pointee> { return a.advanced(by: n) }
    static func - (a: UnsafePointer<Pointee>, n: Int) -> UnsafePointer<Pointee> { return a.advanced(by: 0 - n) }
    static func - (a: UnsafePointer<Pointee>, b: UnsafePointer<Pointee>) -> Int { return b.distance(to: a) }
    static func += (a: inout UnsafePointer<Pointee>, n: Int) { a = a.advanced(by: n) }
    static func -= (a: inout UnsafePointer<Pointee>, n: Int) { a = a.advanced(by: 0 - n) }
}
@frozen @_native("ptr") struct UnsafeMutablePointer<Pointee>: _Pointer, CVarArg {
    typealias Stride = Int
    @_native("same_bits") init(_address: Int)
    @_native("same_bits") var _address: Int { get }
    @inline(__always) init(_ other: UnsafeMutablePointer<Pointee>) { self = other }
    init?(_ other: UnsafeMutablePointer<Pointee>?) { guard let one = other else { return nil }; self = one }
    init(mutating other: UnsafePointer<Pointee>) { self.init(_address: other._address) }
    init?(mutating other: UnsafePointer<Pointee>?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    static func allocate(capacity count: Int) -> UnsafeMutablePointer<Pointee> { return UnsafeMutablePointer(_address: _alloc(count * _stride(Pointee.self))) }
    func deallocate() { _free(_address) }
    @inline(__always) var pointee: Pointee {
        get { return _load(_address) }
        nonmutating unsafeMutableAddress { return self }
    }
    @inline(__always) subscript(i: Int) -> Pointee {
        get { return _load(_address + i * _stride(Pointee.self)) }
        nonmutating unsafeMutableAddress { return UnsafeMutablePointer(_address: _address + i * _stride(Pointee.self)) }
    }
    func initialize(to value: Pointee) { _store(_address, value) }
    func initialize(repeating value: Pointee, count: Int) {
        var i = 0
        while i < count { _store(_address + i * _stride(Pointee.self), value); i += 1 }
    }
    func initialize(from source: UnsafePointer<Pointee>, count: Int) {
        var i = 0
        while i < count { _store(_address + i * _stride(Pointee.self), source[i]); i += 1 }
    }
    func update(repeating value: Pointee, count: Int) {
        var i = 0
        while i < count { self[i] = value; i += 1 }
    }
    func update(from source: UnsafePointer<Pointee>, count: Int) {
        if source._address >= _address {
            var i = 0
            while i < count { self[i] = source[i]; i += 1 }
        } else {
            var i = count
            while i > 0 { i -= 1; self[i] = source[i] }
        }
    }
    func assign(from source: UnsafePointer<Pointee>, count: Int) { update(from: source, count: count) }
    func moveInitialize(from source: UnsafeMutablePointer<Pointee>, count: Int) { _copyBytes(_address, source._address, count * _stride(Pointee.self)) }
    func move() -> Pointee { return _take(_address) }
    @discardableResult func deinitialize(count: Int) -> UnsafeMutableRawPointer {
        var i = 0
        while i < count { _destroy(_address + i * _stride(Pointee.self), Pointee.self); i += 1 }
        return UnsafeMutableRawPointer(_address: _address)
    }
    func withMemoryRebound<T, R>(to type: T.Type, capacity count: Int, _ body: (UnsafeMutablePointer<T>) throws -> R) rethrows -> R { return try body(UnsafeMutablePointer<T>(_address: _address)) }
    @inline(__always) func distance(to other: UnsafeMutablePointer<Pointee>) -> Int { return (other._address - _address) / _stride(Pointee.self) }
    @inline(__always) func advanced(by n: Int) -> UnsafeMutablePointer<Pointee> { return UnsafeMutablePointer(_address: _address + n * _stride(Pointee.self)) }
    static func + (a: UnsafeMutablePointer<Pointee>, n: Int) -> UnsafeMutablePointer<Pointee> { return a.advanced(by: n) }
    static func - (a: UnsafeMutablePointer<Pointee>, n: Int) -> UnsafeMutablePointer<Pointee> { return a.advanced(by: 0 - n) }
    static func - (a: UnsafeMutablePointer<Pointee>, b: UnsafeMutablePointer<Pointee>) -> Int { return b.distance(to: a) }
    static func += (a: inout UnsafeMutablePointer<Pointee>, n: Int) { a = a.advanced(by: n) }
    static func -= (a: inout UnsafeMutablePointer<Pointee>, n: Int) { a = a.advanced(by: 0 - n) }
}
typealias AutoreleasingUnsafeMutablePointer = UnsafeMutablePointer

@frozen @_native("ptr") struct UnsafeRawPointer: _Pointer {
    typealias Stride = Int
    @_native("same_bits") init(_address: Int)
    @_native("same_bits") var _address: Int { get }
    init(_ other: UnsafeRawPointer) { self = other }
    init(_ other: UnsafeMutableRawPointer) { self.init(_address: other._address) }
    init<T>(_ other: UnsafePointer<T>) { self.init(_address: other._address) }
    init<T>(_ other: UnsafeMutablePointer<T>) { self.init(_address: other._address) }
    init?(_ other: UnsafeRawPointer?) { guard let one = other else { return nil }; self = one }
    init?(_ other: UnsafeMutableRawPointer?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    init?<T>(_ other: UnsafePointer<T>?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    init?<T>(_ other: UnsafeMutablePointer<T>?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    func deallocate() { _free(_address) }
    func load<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return _load(_address + offset) }
    func loadUnaligned<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return _load(_address + offset) }
    func assumingMemoryBound<T>(to type: T.Type) -> UnsafePointer<T> { return UnsafePointer(_address: _address) }
    func bindMemory<T>(to type: T.Type, capacity count: Int) -> UnsafePointer<T> { return UnsafePointer(_address: _address) }
    func distance(to other: UnsafeRawPointer) -> Int { return other._address - _address }
    func advanced(by n: Int) -> UnsafeRawPointer { return UnsafeRawPointer(_address: _address + n) }
    static func + (a: UnsafeRawPointer, n: Int) -> UnsafeRawPointer { return a.advanced(by: n) }
    static func - (a: UnsafeRawPointer, n: Int) -> UnsafeRawPointer { return a.advanced(by: 0 - n) }
    static func - (a: UnsafeRawPointer, b: UnsafeRawPointer) -> Int { return a._address - b._address }
    static func += (a: inout UnsafeRawPointer, n: Int) { a = a.advanced(by: n) }
}
@frozen @_native("ptr") struct UnsafeMutableRawPointer: _Pointer {
    typealias Stride = Int
    @_native("same_bits") init(_address: Int)
    @_native("same_bits") var _address: Int { get }
    init(_ other: UnsafeMutableRawPointer) { self = other }
    init<T>(_ other: UnsafeMutablePointer<T>) { self.init(_address: other._address) }
    init(mutating other: UnsafeRawPointer) { self.init(_address: other._address) }
    init?(_ other: UnsafeMutableRawPointer?) { guard let one = other else { return nil }; self = one }
    init?<T>(_ other: UnsafeMutablePointer<T>?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    init?(mutating other: UnsafeRawPointer?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    static func allocate(byteCount: Int, alignment: Int) -> UnsafeMutableRawPointer { return UnsafeMutableRawPointer(_address: _alloc(byteCount)) }
    func deallocate() { _free(_address) }
    func load<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return _load(_address + offset) }
    func loadUnaligned<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return _load(_address + offset) }
    func storeBytes<T>(of value: T, toByteOffset offset: Int = 0, as type: T.Type) { _store(_address + offset, value) }
    func copyMemory(from source: UnsafeRawPointer, byteCount: Int) { _copyBytes(_address, source._address, byteCount) }
    func assumingMemoryBound<T>(to type: T.Type) -> UnsafeMutablePointer<T> { return UnsafeMutablePointer(_address: _address) }
    func bindMemory<T>(to type: T.Type, capacity count: Int) -> UnsafeMutablePointer<T> { return UnsafeMutablePointer(_address: _address) }
    @discardableResult func initializeMemory<T>(as type: T.Type, repeating value: T, count: Int) -> UnsafeMutablePointer<T> {
        let made = UnsafeMutablePointer<T>(_address: _address)
        made.initialize(repeating: value, count: count)
        return made
    }
    func distance(to other: UnsafeMutableRawPointer) -> Int { return other._address - _address }
    func advanced(by n: Int) -> UnsafeMutableRawPointer { return UnsafeMutableRawPointer(_address: _address + n) }
    static func + (a: UnsafeMutableRawPointer, n: Int) -> UnsafeMutableRawPointer { return a.advanced(by: n) }
    static func - (a: UnsafeMutableRawPointer, n: Int) -> UnsafeMutableRawPointer { return a.advanced(by: 0 - n) }
    static func - (a: UnsafeMutableRawPointer, b: UnsafeMutableRawPointer) -> Int { return a._address - b._address }
    static func += (a: inout UnsafeMutableRawPointer, n: Int) { a = a.advanced(by: n) }
}

@frozen struct UnsafeBufferPointer<Element>: RandomAccessCollection {
    typealias Index = Int
    typealias Indices = Range<Int>
    typealias SubSequence = Slice<UnsafeBufferPointer<Element>>
    let baseAddress: UnsafePointer<Element>?
    let count: Int
    init(start: UnsafePointer<Element>?, count: Int) { baseAddress = start; self.count = count }
    init(_ other: UnsafeMutableBufferPointer<Element>) { baseAddress = UnsafePointer(other.baseAddress); count = other.count }
    init(rebasing slice: Slice<UnsafeBufferPointer<Element>>) {
        baseAddress = slice.base.baseAddress.map { $0 + slice.startIndex }
        count = slice.endIndex - slice.startIndex
    }
    @inline(__always) var _from: Int { return _bits(baseAddress, Int.self) }
    var startIndex: Int { return 0 }
    @inline(__always) var endIndex: Int { return count }
    @inline(__always) subscript(i: Int) -> Element { return _load(_from + i * _stride(Element.self)) }
    func deallocate() { _free(_from) }
    func withMemoryRebound<T, R>(to type: T.Type, _ body: (UnsafeBufferPointer<T>) throws -> R) rethrows -> R {
        return try body(UnsafeBufferPointer<T>(start: _bits(baseAddress, UnsafePointer<T>?.self), count: count * _stride(Element.self) / _stride(T.self)))
    }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R? { return try body(self) }
}
@frozen struct UnsafeMutableBufferPointer<Element>: RandomAccessCollection, MutableCollection {
    typealias Index = Int
    typealias Indices = Range<Int>
    typealias SubSequence = Slice<UnsafeMutableBufferPointer<Element>>
    let baseAddress: UnsafeMutablePointer<Element>?
    let count: Int
    init(start: UnsafeMutablePointer<Element>?, count: Int) { baseAddress = start; self.count = count }
    init(mutating other: UnsafeBufferPointer<Element>) { baseAddress = UnsafeMutablePointer(mutating: other.baseAddress); count = other.count }
    init(rebasing slice: Slice<UnsafeMutableBufferPointer<Element>>) {
        baseAddress = slice.base.baseAddress.map { $0 + slice.startIndex }
        count = slice.endIndex - slice.startIndex
    }
    static func allocate(capacity count: Int) -> UnsafeMutableBufferPointer<Element> { return UnsafeMutableBufferPointer(start: UnsafeMutablePointer.allocate(capacity: count), count: count) }
    @inline(__always) var _from: Int { return _bits(baseAddress, Int.self) }
    var startIndex: Int { return 0 }
    @inline(__always) var endIndex: Int { return count }
    @inline(__always) subscript(i: Int) -> Element {
        get { return _load(_from + i * _stride(Element.self)) }
        nonmutating unsafeMutableAddress { return UnsafeMutablePointer(_address: _from + i * _stride(Element.self)) }
    }
    func deallocate() { _free(_from) }
    func initialize(repeating value: Element) { baseAddress?.initialize(repeating: value, count: count) }
    func update(repeating value: Element) { baseAddress?.update(repeating: value, count: count) }
    func initialize<S: Sequence>(from source: S) -> (S.Iterator, Int) where S.Element == Element {
        var it = source.makeIterator()
        var n = 0
        while n < count, let one = it.next() { _store(_from + n * _stride(Element.self), one); n += 1 }
        return (it, n)
    }
    @discardableResult func deinitialize() -> UnsafeMutableRawBufferPointer {
        baseAddress?.deinitialize(count: count)
        return UnsafeMutableRawBufferPointer(self)
    }
}
@frozen struct UnsafeRawBufferPointer: RandomAccessCollection {
    typealias Element = UInt8
    typealias Index = Int
    typealias Indices = Range<Int>
    typealias SubSequence = Slice<UnsafeRawBufferPointer>
    let baseAddress: UnsafeRawPointer?
    let count: Int
    init(start: UnsafeRawPointer?, count: Int) { baseAddress = start; self.count = count }
    init(_ other: UnsafeMutableRawBufferPointer) { baseAddress = UnsafeRawPointer(other.baseAddress); count = other.count }
    init(_ other: UnsafeRawBufferPointer) { self = other }
    init<T>(_ other: UnsafeBufferPointer<T>) { baseAddress = UnsafeRawPointer(other.baseAddress); count = other.count * _stride(T.self) }
    init<T>(_ other: UnsafeMutableBufferPointer<T>) { baseAddress = UnsafeRawPointer(other.baseAddress); count = other.count * _stride(T.self) }
    init(rebasing slice: Slice<UnsafeRawBufferPointer>) {
        baseAddress = slice.base.baseAddress.map { $0 + slice.startIndex }
        count = slice.endIndex - slice.startIndex
    }
    @inline(__always) var _from: Int { return _bits(baseAddress, Int.self) }
    var startIndex: Int { return 0 }
    @inline(__always) var endIndex: Int { return count }
    @inline(__always) subscript(i: Int) -> UInt8 { return _load(_from + i) }
    func load<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return _load(_from + offset) }
    func loadUnaligned<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return _load(_from + offset) }
    func bindMemory<T>(to type: T.Type) -> UnsafeBufferPointer<T> { return UnsafeBufferPointer(start: _bits(baseAddress, UnsafePointer<T>?.self), count: count / _stride(T.self)) }
    func assumingMemoryBound<T>(to type: T.Type) -> UnsafeBufferPointer<T> { return bindMemory(to: type) }
    func deallocate() { _free(_from) }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { return try body(bindMemory(to: UInt8.self)) }
}
@frozen struct UnsafeMutableRawBufferPointer: RandomAccessCollection, MutableCollection {
    typealias Element = UInt8
    typealias Index = Int
    typealias Indices = Range<Int>
    typealias SubSequence = Slice<UnsafeMutableRawBufferPointer>
    let baseAddress: UnsafeMutableRawPointer?
    let count: Int
    init(start: UnsafeMutableRawPointer?, count: Int) { baseAddress = start; self.count = count }
    init(_ other: UnsafeMutableRawBufferPointer) { self = other }
    init(mutating other: UnsafeRawBufferPointer) { baseAddress = UnsafeMutableRawPointer(mutating: other.baseAddress); count = other.count }
    init<T>(_ other: UnsafeMutableBufferPointer<T>) { baseAddress = UnsafeMutableRawPointer(other.baseAddress); count = other.count * _stride(T.self) }
    init(rebasing slice: Slice<UnsafeMutableRawBufferPointer>) {
        baseAddress = slice.base.baseAddress.map { $0 + slice.startIndex }
        count = slice.endIndex - slice.startIndex
    }
    static func allocate(byteCount: Int, alignment: Int) -> UnsafeMutableRawBufferPointer {
        return UnsafeMutableRawBufferPointer(start: UnsafeMutableRawPointer.allocate(byteCount: byteCount, alignment: alignment), count: byteCount)
    }
    @inline(__always) var _from: Int { return _bits(baseAddress, Int.self) }
    var startIndex: Int { return 0 }
    @inline(__always) var endIndex: Int { return count }
    @inline(__always) subscript(i: Int) -> UInt8 {
        get { return _load(_from + i) }
        nonmutating unsafeMutableAddress { return UnsafeMutablePointer(_address: _from + i) }
    }
    func load<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return _load(_from + offset) }
    func loadUnaligned<T>(fromByteOffset offset: Int = 0, as type: T.Type) -> T { return _load(_from + offset) }
    func storeBytes<T>(of value: T, toByteOffset offset: Int = 0, as type: T.Type) { _store(_from + offset, value) }
    func copyMemory(from source: UnsafeRawBufferPointer) { _copyBytes(_from, source._from, source.count) }
    func copyBytes<C: Collection>(from source: C) where C.Element == UInt8 {
        var i = 0
        for one in source { _store(_from + i, one); i += 1 }
    }
    func bindMemory<T>(to type: T.Type) -> UnsafeMutableBufferPointer<T> { return UnsafeMutableBufferPointer(start: _bits(baseAddress, UnsafeMutablePointer<T>?.self), count: count / _stride(T.self)) }
    func assumingMemoryBound<T>(to type: T.Type) -> UnsafeMutableBufferPointer<T> { return bindMemory(to: type) }
    func deallocate() { _free(_from) }
}
extension Sequence where Element == UInt8 {
    func _bytes() -> [UInt8] { return Array(self) }
}

func withUnsafePointer<T, R, E: Error>(to value: T, _ body: (UnsafePointer<T>) throws(E) -> R) throws(E) -> R {
    var kept = value
    return try body(UnsafePointer(_address: _address(&kept)))
}
func withUnsafePointer<T, R, E: Error>(to value: inout T, _ body: (UnsafePointer<T>) throws(E) -> R) throws(E) -> R {
    return try body(UnsafePointer(_address: _address(&value)))
}
func withUnsafeMutablePointer<T, R, E: Error>(to value: inout T, _ body: (UnsafeMutablePointer<T>) throws(E) -> R) throws(E) -> R {
    return try body(UnsafeMutablePointer(_address: _address(&value)))
}
func withUnsafeBytes<T, R, E: Error>(of value: T, _ body: (UnsafeRawBufferPointer) throws(E) -> R) throws(E) -> R {
    var kept = value
    return try body(UnsafeRawBufferPointer(start: UnsafeRawPointer(_address: _address(&kept)), count: _size(T.self)))
}
func withUnsafeBytes<T, R, E: Error>(of value: inout T, _ body: (UnsafeRawBufferPointer) throws(E) -> R) throws(E) -> R {
    return try body(UnsafeRawBufferPointer(start: UnsafeRawPointer(_address: _address(&value)), count: _size(T.self)))
}
func withUnsafeMutableBytes<T, R, E: Error>(of value: inout T, _ body: (UnsafeMutableRawBufferPointer) throws(E) -> R) throws(E) -> R {
    return try body(UnsafeMutableRawBufferPointer(start: UnsafeMutableRawPointer(_address: _address(&value)), count: _size(T.self)))
}
func withUnsafeTemporaryAllocation<T, R>(of type: T.Type, capacity: Int, _ body: (UnsafeMutableBufferPointer<T>) throws -> R) rethrows -> R {
    let all = UnsafeMutableBufferPointer<T>.allocate(capacity: capacity)
    defer { all.deallocate() }
    return try body(all)
}
func withUnsafeTemporaryAllocation<R>(byteCount: Int, alignment: Int, _ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R {
    let all = UnsafeMutableRawBufferPointer.allocate(byteCount: byteCount, alignment: alignment)
    defer { all.deallocate() }
    return try body(all)
}

class ManagedBuffer<Header, Element> {
    var header: Header
    var _room: Int
    init(_header: Header, _room: Int) { header = _header; self._room = _room; _elements = UnsafeMutablePointer.allocate(capacity: _room) }
    let _elements: UnsafeMutablePointer<Element>
    deinit { _elements.deallocate() }
    var capacity: Int { return _room }
    func withUnsafeMutablePointerToElements<R>(_ body: (UnsafeMutablePointer<Element>) throws -> R) rethrows -> R { return try body(_elements) }
    func withUnsafeMutablePointerToHeader<R>(_ body: (UnsafeMutablePointer<Header>) throws -> R) rethrows -> R { return try body(UnsafeMutablePointer(_address: _address(&header))) }
    func withUnsafeMutablePointers<R>(_ body: (UnsafeMutablePointer<Header>, UnsafeMutablePointer<Element>) throws -> R) rethrows -> R {
        return try body(UnsafeMutablePointer(_address: _address(&header)), _elements)
    }
}
