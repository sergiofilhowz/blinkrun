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
    func successor() -> Self { return advanced(by: 1) }
    func predecessor() -> Self { return advanced(by: 0 - 1) }
    static func == (a: Self, b: Self) -> Bool { return a._address == b._address }
    static func < (a: Self, b: Self) -> Bool { return UInt(bitPattern: a._address) < UInt(bitPattern: b._address) }
    // Where two of different types point to (SE-0334)
    @_disfavoredOverload static func == <Other: _Pointer>(a: Self, b: Other) -> Bool { return a._address == b._address }
    @_disfavoredOverload static func != <Other: _Pointer>(a: Self, b: Other) -> Bool { return a._address != b._address }
    @_disfavoredOverload static func < <Other: _Pointer>(a: Self, b: Other) -> Bool { return UInt(bitPattern: a._address) < UInt(bitPattern: b._address) }
    @_disfavoredOverload static func <= <Other: _Pointer>(a: Self, b: Other) -> Bool { return UInt(bitPattern: a._address) <= UInt(bitPattern: b._address) }
    @_disfavoredOverload static func > <Other: _Pointer>(a: Self, b: Other) -> Bool { return UInt(bitPattern: a._address) > UInt(bitPattern: b._address) }
    @_disfavoredOverload static func >= <Other: _Pointer>(a: Self, b: Other) -> Bool { return UInt(bitPattern: a._address) >= UInt(bitPattern: b._address) }
    func hash(into hasher: inout Hasher) { hasher.combine(_address) }
    var debugDescription: String { return "0x" + _paddedHex(UInt64(UInt(bitPattern: _address)), 16) }
    var hashValue: Int { return _rawHashValue(seed: 0) }
    var _varArg: (Int, UInt64) { return (0, UInt64(bitPattern: Int64(_address))) }
}
@_native("rt.inside_any") func _insideAny(_ at: Int) -> Int
/// Apple's `Any` begins with the value where it has the room, three words: there it is for who reads it as what it holds.
@inline(__always) func _rebound<A, B>(_ at: Int, _ from: A.Type, _ to: B.Type) -> Int {
    return A.self == Any.self && B.self != Any.self && MemoryLayout<B>.size <= 24 ? _insideAny(at) : at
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
    init?(_ from: UnsafeRawPointer?) { guard let one = from else { return nil }; self.init(_address: one._address) }
    init?(_ from: UnsafeMutableRawPointer?) { guard let one = from else { return nil }; self.init(_address: one._address) }
    func distance(to other: OpaquePointer) -> Int { return other._address - _address }
    func advanced(by n: Int) -> OpaquePointer { return OpaquePointer(_address: _address + n) }
}
// A `va_list` of C's is where its next word is, and each argument has a word of its own.
@frozen @_native("ptr") struct CVaListPointer: CustomDebugStringConvertible {
    @_native("same_bits") init(_address: Int)
    @_native("same_bits") var _address: Int { get }
    var debugDescription: String { return "0x" + _paddedHex(UInt64(UInt(bitPattern: _address)), 16) }
}
func withVaList<R>(_ args: [CVarArg], _ body: (CVaListPointer) -> R) -> R {
    return args.map { $0._varArg.1 }.withUnsafeBufferPointer { body(CVaListPointer(_address: $0.baseAddress?._address ?? 0)) }
}
// For who wants one to live on: until a pool ends, or a loop goes round.
func getVaList(_ args: [CVarArg]) -> CVaListPointer {
    let words = _Words(args.map { $0._varArg.1 })
    _Lent.add(words)
    return CVaListPointer(_address: words.at._address)
}
final class _Words {
    let at: UnsafeMutablePointer<UInt64>
    init(_ all: [UInt64]) {
        at = .allocate(capacity: all.count + 1)
        for i in 0..<all.count { at[i] = all[i] }
    }
    deinit { at.deallocate() }
}
@frozen @_native("ptr") struct UnsafePointer<Pointee>: _Pointer, CVarArg {
    typealias Stride = Int
    @_native("same_bits") init(_address: Int)
    @_native("same_bits") var _address: Int { get }
    @inline(__always) init(_ other: UnsafePointer<Pointee>) { self = other }
    @inline(__always) init(_ other: UnsafeMutablePointer<Pointee>) { self.init(_address: other._address) }
    init?(_ other: UnsafePointer<Pointee>?) { guard let one = other else { return nil }; self = one }
    init?(_ other: UnsafeMutablePointer<Pointee>?) { guard let one = other else { return nil }; self.init(_address: one._address) }
    @inline(__always) var pointee: Pointee {
        get { return _load(_address) }
        unsafeAddress { return self }
    }
    @inline(__always) subscript(i: Int) -> Pointee {
        get { return _load(_address + i * _stride(Pointee.self)) }
        unsafeAddress { return self + i }
    }
    func deallocate() { _free(_address) }
    @inline(__always) func distance(to other: UnsafePointer<Pointee>) -> Int { return (other._address - _address) / _stride(Pointee.self) }
    @inline(__always) func advanced(by n: Int) -> UnsafePointer<Pointee> { return UnsafePointer(_address: _address + n * _stride(Pointee.self)) }
    func withMemoryRebound<T, R>(to type: T.Type, capacity count: Int, _ body: (UnsafePointer<T>) throws -> R) rethrows -> R { return try body(UnsafePointer<T>(_address: _rebound(_address, Pointee.self, type))) }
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
    func initialize(to value: consuming Pointee) { _store(_address, value) }
    func initialize(repeating value: Pointee, count: Int) {
        if count > 32, _isPlain(Pointee.self) {
            // What is written is copied after itself, twice as much each time, but no more at once than what stays near the processor.
            let all = count * _stride(Pointee.self)
            var done = 16 * _stride(Pointee.self), i = 0
            while i < 16 { _store(_address + i * _stride(Pointee.self), value); i += 1 }
            while done < all {
                let more = Swift.min(done, all - done, 1 << 15)
                _copyBytes(_address + done, _address, more)
                done += more
            }
            return
        }
        var i = 0
        while i < count { _store(_address + i * _stride(Pointee.self), value); i += 1 }
    }
    func initialize(from source: UnsafePointer<Pointee>, count: Int) {
        if count > 0, _isPlain(Pointee.self) { return _copyBytes(_address, source._address, count * _stride(Pointee.self)) }
        var i = 0
        while i < count { _store(_address + i * _stride(Pointee.self), source[i]); i += 1 }
    }
    func update(repeating value: Pointee, count: Int) {
        if _isPlain(Pointee.self) { return initialize(repeating: value, count: count) }
        var i = 0
        while i < count { self[i] = value; i += 1 }
    }
    func update(from source: UnsafePointer<Pointee>, count: Int) {
        if count > 0, _isPlain(Pointee.self) { return _copyBytes(_address, source._address, count * _stride(Pointee.self)) }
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

// Where a method of Objective-C puts an object that it gives back besides its result
@frozen @_native("ptr") struct AutoreleasingUnsafeMutablePointer<Pointee>: _Pointer {
    typealias Stride = Int
    @_native("same_bits") init(_address: Int)
    @_native("same_bits") var _address: Int { get }
    init<U>(_ from: UnsafeMutablePointer<U>) { self.init(_address: from._address) }
    init?<U>(_ from: UnsafeMutablePointer<U>?) { guard let one = from else { return nil }; self.init(_address: one._address) }
    var pointee: Pointee {
        get { return _load(_address) }
        nonmutating set { UnsafeMutablePointer<Pointee>(_address: _address).pointee = newValue }
    }
    subscript(i: Int) -> Pointee { return UnsafeMutablePointer<Pointee>(_address: _address)[i] }
    @inline(__always) func distance(to other: AutoreleasingUnsafeMutablePointer<Pointee>) -> Int { return (other._address - _address) / _stride(Pointee.self) }
    @inline(__always) func advanced(by n: Int) -> AutoreleasingUnsafeMutablePointer<Pointee> { return AutoreleasingUnsafeMutablePointer(_address: _address + n * _stride(Pointee.self)) }
}
extension UnsafeMutableRawPointer {
    init<T>(_ other: AutoreleasingUnsafeMutablePointer<T>) { self.init(_address: other._address) }
    init?<T>(_ other: AutoreleasingUnsafeMutablePointer<T>?) { guard let one = other else { return nil }; self.init(_address: one._address) }
}
extension UnsafeRawPointer {
    init<T>(_ other: AutoreleasingUnsafeMutablePointer<T>) { self.init(_address: other._address) }
    init?<T>(_ other: AutoreleasingUnsafeMutablePointer<T>?) { guard let one = other else { return nil }; self.init(_address: one._address) }
}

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
        if source.withContiguousStorageIfAvailable({ if $0.count > 0 { _copyBytes(_from, $0._from, $0.count) } }) != nil { return }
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
    if _isSole(T.self) { return try body(UnsafePointer(_address: _place(value))) }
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
func withUnsafeTemporaryAllocation<T, R, E: Error>(of type: T.Type, capacity: Int, _ body: (UnsafeMutableBufferPointer<T>) throws(E) -> R) throws(E) -> R {
    let all = UnsafeMutableBufferPointer<T>.allocate(capacity: capacity)
    defer { all.deallocate() }
    return try body(all)
}
func withUnsafeTemporaryAllocation<R, E: Error>(byteCount: Int, alignment: Int, _ body: (UnsafeMutableRawBufferPointer) throws(E) -> R) throws(E) -> R {
    let all = UnsafeMutableRawBufferPointer.allocate(byteCount: byteCount, alignment: alignment)
    defer { all.deallocate() }
    return try body(all)
}

// An object with a header and, after it, room for elements. Whoever makes one fills it and empties it.
class ManagedBuffer<Header, Element> {
    final var header: Header
    init(_doNotCallMe: ()) { fatalError("Only initialize these by calling create") }
    class func create(minimumCapacity: Int, makingHeaderWith factory: (ManagedBuffer<Header, Element>) throws -> Header) rethrows -> ManagedBuffer<Header, Element> {
        let kind: ManagedBuffer<Header, Element>.Type = self
        let made = _object(kind, minimumCapacity * _stride(Element.self))
        _store(_address(&made.header), try factory(made))
        return made
    }
    final var capacity: Int { return _stride(Element.self) == 0 ? Int.max : _room(self) / _stride(Element.self) }
    final func withUnsafeMutablePointerToElements<E: Error, R>(_ body: (UnsafeMutablePointer<Element>) throws(E) -> R) throws(E) -> R { return try body(UnsafeMutablePointer(_address: _tail(self))) }
    final func withUnsafeMutablePointerToHeader<E: Error, R>(_ body: (UnsafeMutablePointer<Header>) throws(E) -> R) throws(E) -> R { return try body(UnsafeMutablePointer(_address: _address(&header))) }
    final func withUnsafeMutablePointers<E: Error, R>(_ body: (UnsafeMutablePointer<Header>, UnsafeMutablePointer<Element>) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeMutablePointer(_address: _address(&header)), UnsafeMutablePointer(_address: _tail(self)))
    }
}
// The same, of an object of any class without fields of its own.
@frozen struct ManagedBufferPointer<Header, Element>: Equatable {
    var _object: AnyObject
    init(bufferClass: AnyClass, minimumCapacity: Int, makingHeaderWith factory: (_ buffer: AnyObject, _ capacity: (AnyObject) -> Int) throws -> Header) rethrows {
        self.init(bufferClass: bufferClass, minimumCapacity: minimumCapacity)
        _store(_header, try factory(_object) { _ in capacity })
    }
    init(bufferClass: AnyClass, minimumCapacity: Int) {
        _object = _objectOf(bufferClass, ManagedBufferPointer<Header, Element>._head + minimumCapacity * _stride(Element.self))
    }
    init(unsafeBufferObject buffer: AnyObject) { _object = buffer }
    static var _head: Int { return (_size(Header.self) + 15) & ~15 }
    var _header: Int { return _bits(_object, Int.self) + 16 }
    var _elements: Int { return _header + ManagedBufferPointer<Header, Element>._head }
    var header: Header {
        unsafeAddress { return UnsafePointer(_address: _header) }
        nonmutating unsafeMutableAddress { return UnsafeMutablePointer(_address: _header) }
    }
    var buffer: AnyObject { return _object }
    var capacity: Int {
        return _stride(Element.self) == 0 ? Int.max : (_roomOf(_object) - ManagedBufferPointer<Header, Element>._head) / _stride(Element.self)
    }
    func withUnsafeMutablePointerToHeader<E: Error, R>(_ body: (UnsafeMutablePointer<Header>) throws(E) -> R) throws(E) -> R { return try body(UnsafeMutablePointer(_address: _header)) }
    func withUnsafeMutablePointerToElements<E: Error, R>(_ body: (UnsafeMutablePointer<Element>) throws(E) -> R) throws(E) -> R { return try body(UnsafeMutablePointer(_address: _elements)) }
    func withUnsafeMutablePointers<E: Error, R>(_ body: (UnsafeMutablePointer<Header>, UnsafeMutablePointer<Element>) throws(E) -> R) throws(E) -> R {
        return try body(UnsafeMutablePointer(_address: _header), UnsafeMutablePointer(_address: _elements))
    }
    mutating func isUniqueReference() -> Bool { return _isUnique(&_object) }
    static func == (a: ManagedBufferPointer<Header, Element>, b: ManagedBufferPointer<Header, Element>) -> Bool { return a._object === b._object }
}

// ---- what is moved, and what begins to be ----

extension UnsafeMutablePointer {
    func moveUpdate(from source: UnsafeMutablePointer<Pointee>, count: Int) {
        deinitialize(count: count)
        moveInitialize(from: source, count: count)
    }
}
extension UnsafeMutableBufferPointer {
    subscript(bounds: Range<Int>) -> Slice<UnsafeMutableBufferPointer<Element>> {
        get { return Slice(base: self, bounds: bounds) }
        nonmutating set {
            var at = bounds.lowerBound
            for one in newValue { self[at] = one; at += 1 }
        }
    }
    func initializeElement(at i: Int, to value: consuming Element) { _store(_from + i * _stride(Element.self), value) }
    func deinitializeElement(at i: Int) { _destroy(_from + i * _stride(Element.self), Element.self) }
    func moveElement(from i: Int) -> Element { return _take(_from + i * _stride(Element.self)) }
    @discardableResult func initialize<C: Collection>(fromContentsOf source: C) -> Int where C.Element == Element {
        var n = 0
        for one in source {
            precondition(n < count, "buffer cannot contain every element from source.")
            _store(_from + n * _stride(Element.self), one)
            n += 1
        }
        return n
    }
    @discardableResult func initialize(fromContentsOf source: Span<Element>) -> Int {
        precondition(source.count <= count, "buffer cannot contain every element from source.")
        var n = 0
        while n < source.count { _store(_from + n * _stride(Element.self), source[unchecked: n]); n += 1 }
        return n
    }
    func update<S: Sequence>(from source: S) -> (unwritten: S.Iterator, index: Int) where S.Element == Element {
        var it = source.makeIterator()
        var n = 0
        while n < count, let one = it.next() { self[n] = one; n += 1 }
        return (it, n)
    }
    @discardableResult func update<C: Collection>(fromContentsOf source: C) -> Int where C.Element == Element {
        var n = 0
        for one in source { self[n] = one; n += 1 }
        return n
    }
    @discardableResult func moveInitialize(fromContentsOf source: UnsafeMutableBufferPointer<Element>) -> Int {
        precondition(source.count <= count, "buffer cannot contain every element from source.")
        _copyBytes(_from, source._from, source.count * _stride(Element.self))
        return source.count
    }
    @discardableResult func moveInitialize(fromContentsOf source: Slice<UnsafeMutableBufferPointer<Element>>) -> Int {
        return moveInitialize(fromContentsOf: UnsafeMutableBufferPointer(rebasing: source))
    }
    @discardableResult func moveUpdate(fromContentsOf source: UnsafeMutableBufferPointer<Element>) -> Int {
        precondition(source.count <= count, "buffer cannot contain every element from source.")
        if source.count > 0 { baseAddress!.moveUpdate(from: source.baseAddress!, count: source.count) }
        return source.count
    }
    func withMemoryRebound<T, R>(to type: T.Type, _ body: (UnsafeMutableBufferPointer<T>) throws -> R) rethrows -> R {
        return try body(UnsafeMutableBufferPointer<T>(start: _bits(baseAddress, UnsafeMutablePointer<T>?.self), count: count * _stride(Element.self) / _stride(T.self)))
    }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R? { return try body(UnsafeBufferPointer(self)) }
    mutating func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R? {
        var all = self
        return try body(&all)
    }
    func extracting(_ bounds: Range<Int>) -> UnsafeMutableBufferPointer<Element> {
        precondition(bounds.lowerBound >= 0 && bounds.upperBound <= count, "Index out of range")
        return UnsafeMutableBufferPointer(start: baseAddress.map { $0 + bounds.lowerBound }, count: bounds.upperBound - bounds.lowerBound)
    }
    func extracting(_ bounds: some RangeExpression<Int>) -> UnsafeMutableBufferPointer<Element> { return extracting(bounds.relative(to: 0..<count)) }
    func extracting(_: UnboundedRange) -> UnsafeMutableBufferPointer<Element> { return self }
}
extension UnsafeBufferPointer {
    func extracting(_ bounds: Range<Int>) -> UnsafeBufferPointer<Element> {
        precondition(bounds.lowerBound >= 0 && bounds.upperBound <= count, "Index out of range")
        return UnsafeBufferPointer(start: baseAddress.map { $0 + bounds.lowerBound }, count: bounds.upperBound - bounds.lowerBound)
    }
    func extracting(_ bounds: some RangeExpression<Int>) -> UnsafeBufferPointer<Element> { return extracting(bounds.relative(to: 0..<count)) }
    func extracting(_: UnboundedRange) -> UnsafeBufferPointer<Element> { return self }
}
extension UnsafeMutableRawBufferPointer {
    subscript(bounds: Range<Int>) -> Slice<UnsafeMutableRawBufferPointer> {
        get { return Slice(base: self, bounds: bounds) }
        nonmutating set {
            var at = bounds.lowerBound
            for one in newValue { self[at] = one; at += 1 }
        }
    }
    @discardableResult func initializeMemory<T>(as type: T.Type, repeating value: T) -> UnsafeMutableBufferPointer<T> {
        let all = bindMemory(to: type)
        all.initialize(repeating: value)
        return all
    }
    func withMemoryRebound<T, R>(to type: T.Type, _ body: (UnsafeMutableBufferPointer<T>) throws -> R) rethrows -> R { return try body(bindMemory(to: type)) }
    func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { return try body(UnsafeBufferPointer(bindMemory(to: UInt8.self))) }
}
extension UnsafeRawBufferPointer {
    func withMemoryRebound<T, R>(to type: T.Type, _ body: (UnsafeBufferPointer<T>) throws -> R) rethrows -> R { return try body(bindMemory(to: type)) }
}
extension UnsafeRawPointer {
    func withMemoryRebound<T, R>(to type: T.Type, capacity count: Int, _ body: (UnsafePointer<T>) throws -> R) rethrows -> R { return try body(UnsafePointer<T>(_address: _address)) }
    func alignedUp<T>(for type: T.Type) -> UnsafeRawPointer { return alignedUp(toMultipleOf: _align(type)) }
    func alignedDown<T>(for type: T.Type) -> UnsafeRawPointer { return alignedDown(toMultipleOf: _align(type)) }
    func alignedUp(toMultipleOf alignment: Int) -> UnsafeRawPointer { return UnsafeRawPointer(_address: (_address + alignment - 1) & ~(alignment - 1)) }
    func alignedDown(toMultipleOf alignment: Int) -> UnsafeRawPointer { return UnsafeRawPointer(_address: _address & ~(alignment - 1)) }
}
extension UnsafeMutableRawPointer {
    func withMemoryRebound<T, R>(to type: T.Type, capacity count: Int, _ body: (UnsafeMutablePointer<T>) throws -> R) rethrows -> R { return try body(UnsafeMutablePointer<T>(_address: _address)) }
    func initializeMemory<T>(as type: T.Type, to value: T) -> UnsafeMutablePointer<T> { return initializeMemory(as: type, repeating: value, count: 1) }
    func initializeMemory<T>(as type: T.Type, from source: UnsafePointer<T>, count: Int) -> UnsafeMutablePointer<T> {
        let made = UnsafeMutablePointer<T>(_address: _address)
        made.initialize(from: source, count: count)
        return made
    }
    func moveInitializeMemory<T>(as type: T.Type, from source: UnsafeMutablePointer<T>, count: Int) -> UnsafeMutablePointer<T> {
        let made = UnsafeMutablePointer<T>(_address: _address)
        made.moveInitialize(from: source, count: count)
        return made
    }
    func alignedUp<T>(for type: T.Type) -> UnsafeMutableRawPointer { return alignedUp(toMultipleOf: _align(type)) }
    func alignedDown<T>(for type: T.Type) -> UnsafeMutableRawPointer { return alignedDown(toMultipleOf: _align(type)) }
    func alignedUp(toMultipleOf alignment: Int) -> UnsafeMutableRawPointer { return UnsafeMutableRawPointer(_address: (_address + alignment - 1) & ~(alignment - 1)) }
    func alignedDown(toMultipleOf alignment: Int) -> UnsafeMutableRawPointer { return UnsafeMutableRawPointer(_address: _address & ~(alignment - 1)) }
}
