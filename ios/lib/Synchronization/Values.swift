// What is an atomic value, and with which bits.

extension FixedWidthInteger where Self: AtomicRepresentable, AtomicRepresentation == _Atomic8BitStorage {
    public static func encodeAtomicRepresentation(_ value: consuming Self) -> _Atomic8BitStorage { return _Atomic8BitStorage(bits: UInt8(truncatingIfNeeded: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic8BitStorage) -> Self { return Self(truncatingIfNeeded: storage.bits) }
}
extension FixedWidthInteger where Self: AtomicRepresentable, AtomicRepresentation == _Atomic16BitStorage {
    public static func encodeAtomicRepresentation(_ value: consuming Self) -> _Atomic16BitStorage { return _Atomic16BitStorage(bits: UInt16(truncatingIfNeeded: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic16BitStorage) -> Self { return Self(truncatingIfNeeded: storage.bits) }
}
extension FixedWidthInteger where Self: AtomicRepresentable, AtomicRepresentation == _Atomic32BitStorage {
    public static func encodeAtomicRepresentation(_ value: consuming Self) -> _Atomic32BitStorage { return _Atomic32BitStorage(bits: UInt32(truncatingIfNeeded: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic32BitStorage) -> Self { return Self(truncatingIfNeeded: storage.bits) }
}
extension FixedWidthInteger where Self: AtomicRepresentable, AtomicRepresentation == _Atomic64BitStorage {
    public static func encodeAtomicRepresentation(_ value: consuming Self) -> _Atomic64BitStorage { return _Atomic64BitStorage(bits: UInt64(truncatingIfNeeded: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> Self { return Self(truncatingIfNeeded: storage.bits) }
}
extension FixedWidthInteger where Self: AtomicRepresentable, AtomicRepresentation == _Atomic128BitStorage {
    public static func encodeAtomicRepresentation(_ value: consuming Self) -> _Atomic128BitStorage {
        return _Atomic128BitStorage(low: UInt64(truncatingIfNeeded: value), high: UInt64(truncatingIfNeeded: value >> 64))
    }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic128BitStorage) -> Self {
        return Self(truncatingIfNeeded: storage.high) << 64 | Self(truncatingIfNeeded: storage.low)
    }
}
extension Int8: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic8BitStorage }
extension UInt8: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic8BitStorage }
extension Int16: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic16BitStorage }
extension UInt16: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic16BitStorage }
extension Int32: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic32BitStorage }
extension UInt32: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic32BitStorage }
extension Int64: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic64BitStorage }
extension UInt64: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic64BitStorage }
extension Int: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic64BitStorage }
extension UInt: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic64BitStorage }
extension Int128: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic128BitStorage }
extension UInt128: AtomicRepresentable { public typealias AtomicRepresentation = _Atomic128BitStorage }

extension Bool: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic8BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming Bool) -> _Atomic8BitStorage { return _Atomic8BitStorage(bits: value ? 1 : 0) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic8BitStorage) -> Bool { return storage.bits != 0 }
}
extension Float: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic32BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming Float) -> _Atomic32BitStorage { return _Atomic32BitStorage(bits: value.bitPattern) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic32BitStorage) -> Float { return Float(bitPattern: storage.bits) }
}
extension Double: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic64BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming Double) -> _Atomic64BitStorage { return _Atomic64BitStorage(bits: value.bitPattern) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> Double { return Double(bitPattern: storage.bits) }
}
extension Duration: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic128BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming Duration) -> _Atomic128BitStorage { return Int128.encodeAtomicRepresentation(value.attoseconds) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic128BitStorage) -> Duration { return Duration(attoseconds: Int128.decodeAtomicRepresentation(storage)) }
}
extension Never: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic8BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming Never) -> _Atomic8BitStorage {}
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic8BitStorage) -> Never { fatalError() }
}

/// An enumeration or a structure of the program with a raw value needs no more than to say that it is one.
extension RawRepresentable where Self: AtomicRepresentable, RawValue: AtomicRepresentable {
    public typealias AtomicRepresentation = RawValue.AtomicRepresentation
    public static func encodeAtomicRepresentation(_ value: consuming Self) -> RawValue.AtomicRepresentation { return RawValue.encodeAtomicRepresentation(value.rawValue) }
    public static func decodeAtomicRepresentation(_ storage: consuming RawValue.AtomicRepresentation) -> Self { return Self(rawValue: RawValue.decodeAtomicRepresentation(storage))! }
}

/// Two words that change together
@frozen public struct WordPair: Hashable, Comparable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    public var first: UInt, second: UInt
    public init(first: UInt, second: UInt) {
        self.first = first
        self.second = second
    }
    public static func < (a: WordPair, b: WordPair) -> Bool { return a.first == b.first ? a.second < b.second : a.first < b.first }
    public var description: String { return "WordPair(first: \(first), second: \(second))" }
    public var debugDescription: String { return description }
}
extension WordPair: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic128BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming WordPair) -> _Atomic128BitStorage { return _Atomic128BitStorage(low: UInt64(value.first), high: UInt64(value.second)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic128BitStorage) -> WordPair { return WordPair(first: UInt(storage.low), second: UInt(storage.high)) }
}

// MARK: Places, which may be none: 0

private func word(_ n: Int) -> _Atomic64BitStorage { return _Atomic64BitStorage(bits: UInt64(bitPattern: Int64(n))) }
private func number(_ s: _Atomic64BitStorage) -> Int { return Int(Int64(bitPattern: s.bits)) }
extension UnsafePointer: AtomicRepresentable, AtomicOptionalRepresentable {
    public typealias AtomicRepresentation = _Atomic64BitStorage
    public typealias AtomicOptionalRepresentation = _Atomic64BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming UnsafePointer<Pointee>) -> _Atomic64BitStorage { return word(Int(bitPattern: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> UnsafePointer<Pointee> { return UnsafePointer<Pointee>(bitPattern: number(storage))! }
    public static func encodeAtomicOptionalRepresentation(_ value: consuming UnsafePointer<Pointee>?) -> _Atomic64BitStorage { return word(value.map { Int(bitPattern: $0) } ?? 0) }
    public static func decodeAtomicOptionalRepresentation(_ representation: consuming _Atomic64BitStorage) -> UnsafePointer<Pointee>? { return UnsafePointer<Pointee>(bitPattern: number(representation)) }
}
extension UnsafeMutablePointer: AtomicRepresentable, AtomicOptionalRepresentable {
    public typealias AtomicRepresentation = _Atomic64BitStorage
    public typealias AtomicOptionalRepresentation = _Atomic64BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming UnsafeMutablePointer<Pointee>) -> _Atomic64BitStorage { return word(Int(bitPattern: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> UnsafeMutablePointer<Pointee> { return UnsafeMutablePointer<Pointee>(bitPattern: number(storage))! }
    public static func encodeAtomicOptionalRepresentation(_ value: consuming UnsafeMutablePointer<Pointee>?) -> _Atomic64BitStorage { return word(value.map { Int(bitPattern: $0) } ?? 0) }
    public static func decodeAtomicOptionalRepresentation(_ representation: consuming _Atomic64BitStorage) -> UnsafeMutablePointer<Pointee>? { return UnsafeMutablePointer<Pointee>(bitPattern: number(representation)) }
}
extension UnsafeRawPointer: AtomicRepresentable, AtomicOptionalRepresentable {
    public typealias AtomicRepresentation = _Atomic64BitStorage
    public typealias AtomicOptionalRepresentation = _Atomic64BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming UnsafeRawPointer) -> _Atomic64BitStorage { return word(Int(bitPattern: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> UnsafeRawPointer { return UnsafeRawPointer(bitPattern: number(storage))! }
    public static func encodeAtomicOptionalRepresentation(_ value: consuming UnsafeRawPointer?) -> _Atomic64BitStorage { return word(value.map { Int(bitPattern: $0) } ?? 0) }
    public static func decodeAtomicOptionalRepresentation(_ representation: consuming _Atomic64BitStorage) -> UnsafeRawPointer? { return UnsafeRawPointer(bitPattern: number(representation)) }
}
extension UnsafeMutableRawPointer: AtomicRepresentable, AtomicOptionalRepresentable {
    public typealias AtomicRepresentation = _Atomic64BitStorage
    public typealias AtomicOptionalRepresentation = _Atomic64BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming UnsafeMutableRawPointer) -> _Atomic64BitStorage { return word(Int(bitPattern: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> UnsafeMutableRawPointer { return UnsafeMutableRawPointer(bitPattern: number(storage))! }
    public static func encodeAtomicOptionalRepresentation(_ value: consuming UnsafeMutableRawPointer?) -> _Atomic64BitStorage { return word(value.map { Int(bitPattern: $0) } ?? 0) }
    public static func decodeAtomicOptionalRepresentation(_ representation: consuming _Atomic64BitStorage) -> UnsafeMutableRawPointer? { return UnsafeMutableRawPointer(bitPattern: number(representation)) }
}
extension OpaquePointer: AtomicRepresentable, AtomicOptionalRepresentable {
    public typealias AtomicRepresentation = _Atomic64BitStorage
    public typealias AtomicOptionalRepresentation = _Atomic64BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming OpaquePointer) -> _Atomic64BitStorage { return word(Int(bitPattern: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> OpaquePointer { return OpaquePointer(bitPattern: number(storage))! }
    public static func encodeAtomicOptionalRepresentation(_ value: consuming OpaquePointer?) -> _Atomic64BitStorage { return word(value.map { Int(bitPattern: $0) } ?? 0) }
    public static func decodeAtomicOptionalRepresentation(_ representation: consuming _Atomic64BitStorage) -> OpaquePointer? { return OpaquePointer(bitPattern: number(representation)) }
}
extension ObjectIdentifier: AtomicRepresentable, AtomicOptionalRepresentable {
    public typealias AtomicRepresentation = _Atomic64BitStorage
    public typealias AtomicOptionalRepresentation = _Atomic64BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming ObjectIdentifier) -> _Atomic64BitStorage { return word(Int(bitPattern: value)) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> ObjectIdentifier { return unsafeBitCast(number(storage), to: ObjectIdentifier.self) }
    public static func encodeAtomicOptionalRepresentation(_ value: consuming ObjectIdentifier?) -> _Atomic64BitStorage { return word(value.map { Int(bitPattern: $0) } ?? 0) }
    public static func decodeAtomicOptionalRepresentation(_ representation: consuming _Atomic64BitStorage) -> ObjectIdentifier? { return number(representation) == 0 ? nil : unsafeBitCast(number(representation), to: ObjectIdentifier.self) }
}
extension Unmanaged: AtomicRepresentable, AtomicOptionalRepresentable {
    public typealias AtomicRepresentation = _Atomic64BitStorage
    public typealias AtomicOptionalRepresentation = _Atomic64BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming Unmanaged<Instance>) -> _Atomic64BitStorage { return word(Int(bitPattern: value.toOpaque())) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic64BitStorage) -> Unmanaged<Instance> { return Unmanaged.fromOpaque(UnsafeRawPointer(bitPattern: number(storage))!) }
    public static func encodeAtomicOptionalRepresentation(_ value: consuming Unmanaged<Instance>?) -> _Atomic64BitStorage { return word(value.map { Int(bitPattern: $0.toOpaque()) } ?? 0) }
    public static func decodeAtomicOptionalRepresentation(_ representation: consuming _Atomic64BitStorage) -> Unmanaged<Instance>? { return UnsafeRawPointer(bitPattern: number(representation)).map { Unmanaged.fromOpaque($0) } }
}
extension Optional: AtomicRepresentable where Wrapped: AtomicOptionalRepresentable {
    public typealias AtomicRepresentation = Wrapped.AtomicOptionalRepresentation
    public static func encodeAtomicRepresentation(_ value: consuming Wrapped?) -> Wrapped.AtomicOptionalRepresentation { return Wrapped.encodeAtomicOptionalRepresentation(value) }
    public static func decodeAtomicRepresentation(_ storage: consuming Wrapped.AtomicOptionalRepresentation) -> Wrapped? { return Wrapped.decodeAtomicOptionalRepresentation(storage) }
}

private func pair(_ base: Int, _ count: Int) -> _Atomic128BitStorage { return _Atomic128BitStorage(low: UInt64(bitPattern: Int64(base)), high: UInt64(bitPattern: Int64(count))) }
extension UnsafeBufferPointer: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic128BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming UnsafeBufferPointer<Element>) -> _Atomic128BitStorage { return pair(Int(bitPattern: value.baseAddress), value.count) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic128BitStorage) -> UnsafeBufferPointer<Element> {
        return UnsafeBufferPointer<Element>(start: UnsafePointer<Element>(bitPattern: UInt(storage.low)), count: Int(storage.high))
    }
}
extension UnsafeMutableBufferPointer: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic128BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming UnsafeMutableBufferPointer<Element>) -> _Atomic128BitStorage { return pair(Int(bitPattern: value.baseAddress), value.count) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic128BitStorage) -> UnsafeMutableBufferPointer<Element> {
        return UnsafeMutableBufferPointer<Element>(start: UnsafeMutablePointer<Element>(bitPattern: UInt(storage.low)), count: Int(storage.high))
    }
}
extension UnsafeRawBufferPointer: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic128BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming UnsafeRawBufferPointer) -> _Atomic128BitStorage { return pair(Int(bitPattern: value.baseAddress), value.count) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic128BitStorage) -> UnsafeRawBufferPointer {
        return UnsafeRawBufferPointer(start: UnsafeRawPointer(bitPattern: UInt(storage.low)), count: Int(storage.high))
    }
}
extension UnsafeMutableRawBufferPointer: AtomicRepresentable {
    public typealias AtomicRepresentation = _Atomic128BitStorage
    public static func encodeAtomicRepresentation(_ value: consuming UnsafeMutableRawBufferPointer) -> _Atomic128BitStorage { return pair(Int(bitPattern: value.baseAddress), value.count) }
    public static func decodeAtomicRepresentation(_ storage: consuming _Atomic128BitStorage) -> UnsafeMutableRawBufferPointer {
        return UnsafeMutableRawBufferPointer(start: UnsafeMutableRawPointer(bitPattern: UInt(storage.low)), count: Int(storage.high))
    }
}
