// What changes in one step. There is one thread, and a function of the library is never stopped for another stack's turn: to read and
// to write, one after the other, is one step. The orders say nothing here, and are taken as they come.

/// How a value is kept: as the bits of a word, which is what is compared (so that 0.0 isn't -0.0).
public protocol _AtomicStorage: BitwiseCopyable, Equatable, Sendable {}
public struct _Atomic8BitStorage: _AtomicStorage { var bits: UInt8 }
public struct _Atomic16BitStorage: _AtomicStorage { var bits: UInt16 }
public struct _Atomic32BitStorage: _AtomicStorage { var bits: UInt32 }
public struct _Atomic64BitStorage: _AtomicStorage { var bits: UInt64 }
public struct _Atomic128BitStorage: _AtomicStorage { var low: UInt64, high: UInt64 }

/// The bits are `_AtomicBits` and `_AtomicOptionalBits` here, and what Apple calls them stands for that: the package swift-atomics
/// gives the same types an `AtomicRepresentation` of its own, and the compiler knows one of a name.
public protocol AtomicRepresentable: ~Copyable {
    associatedtype _AtomicBits: _AtomicStorage
    static func encodeAtomicRepresentation(_ value: consuming Self) -> _AtomicBits
    static func decodeAtomicRepresentation(_ storage: consuming _AtomicBits) -> Self
}
extension AtomicRepresentable where Self: ~Copyable { public typealias AtomicRepresentation = _AtomicBits }
public protocol AtomicOptionalRepresentable: AtomicRepresentable {
    associatedtype _AtomicOptionalBits: _AtomicStorage
    static func encodeAtomicOptionalRepresentation(_ value: consuming Self?) -> _AtomicOptionalBits
    static func decodeAtomicOptionalRepresentation(_ representation: consuming _AtomicOptionalBits) -> Self?
}
extension AtomicOptionalRepresentable where Self: ~Copyable { public typealias AtomicOptionalRepresentation = _AtomicOptionalBits }

// MARK: The atomic

/// An object for the compiler, which has no structure that stays where it is.
private final class Place<Storage: _AtomicStorage> {
    var now: Storage
    init(_ now: Storage) { self.now = now }
}

@frozen public struct Atomic<Value: AtomicRepresentable & ~Copyable>: ~Copyable, @unchecked Sendable {
    private let place: Place<Value._AtomicBits>
    public init(_ initialValue: consuming Value) { place = Place(Value.encodeAtomicRepresentation(initialValue)) }

    public borrowing func load(ordering: AtomicLoadOrdering) -> Value { return Value.decodeAtomicRepresentation(place.now) }
    public borrowing func store(_ desired: consuming Value, ordering: AtomicStoreOrdering) { place.now = Value.encodeAtomicRepresentation(desired) }
    public borrowing func exchange(_ desired: consuming Value, ordering: AtomicUpdateOrdering) -> Value {
        // The bits first: the type may be the program's own, and what it does to make them isn't part of the step.
        let new = Value.encodeAtomicRepresentation(desired), old = place.now
        place.now = new
        return Value.decodeAtomicRepresentation(old)
    }
    public borrowing func compareExchange(expected: consuming Value, desired: consuming Value, successOrdering: AtomicUpdateOrdering, failureOrdering: AtomicLoadOrdering) -> (exchanged: Bool, original: Value) {
        let was = Value.encodeAtomicRepresentation(expected), new = Value.encodeAtomicRepresentation(desired), old = place.now
        if old == was { place.now = new }
        return (exchanged: old == was, original: Value.decodeAtomicRepresentation(old))
    }
    public borrowing func compareExchange(expected: consuming Value, desired: consuming Value, ordering: AtomicUpdateOrdering) -> (exchanged: Bool, original: Value) {
        return compareExchange(expected: expected, desired: desired, successOrdering: ordering, failureOrdering: .relaxed)
    }
    /// It may fail for nothing elsewhere; not here.
    public borrowing func weakCompareExchange(expected: consuming Value, desired: consuming Value, successOrdering: AtomicUpdateOrdering, failureOrdering: AtomicLoadOrdering) -> (exchanged: Bool, original: Value) {
        return compareExchange(expected: expected, desired: desired, successOrdering: successOrdering, failureOrdering: failureOrdering)
    }
    public borrowing func weakCompareExchange(expected: consuming Value, desired: consuming Value, ordering: AtomicUpdateOrdering) -> (exchanged: Bool, original: Value) {
        return compareExchange(expected: expected, desired: desired, successOrdering: ordering, failureOrdering: .relaxed)
    }
}

extension Atomic where Value: FixedWidthInteger {
    private borrowing func change(_ by: (Value) -> Value) -> (oldValue: Value, newValue: Value) {
        let old = Value.decodeAtomicRepresentation(place.now), new = by(old)
        place.now = Value.encodeAtomicRepresentation(new)
        return (oldValue: old, newValue: new)
    }
    @discardableResult public borrowing func wrappingAdd(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { $0 &+ operand } }
    @discardableResult public borrowing func wrappingSubtract(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { $0 &- operand } }
    @discardableResult public borrowing func add(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { $0 + operand } }
    @discardableResult public borrowing func subtract(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { $0 - operand } }
    @discardableResult public borrowing func bitwiseAnd(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { $0 & operand } }
    @discardableResult public borrowing func bitwiseOr(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { $0 | operand } }
    @discardableResult public borrowing func bitwiseXor(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { $0 ^ operand } }
    @discardableResult public borrowing func min(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { Swift.min($0, operand) } }
    @discardableResult public borrowing func max(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) { return change { Swift.max($0, operand) } }
}
extension Atomic where Value == Bool {
    private borrowing func change(_ by: (Bool) -> Bool) -> (oldValue: Bool, newValue: Bool) {
        let old = place.now.bits != 0, new = by(old)
        place.now = Bool.encodeAtomicRepresentation(new)
        return (oldValue: old, newValue: new)
    }
    @discardableResult public borrowing func logicalAnd(_ operand: Bool, ordering: AtomicUpdateOrdering) -> (oldValue: Bool, newValue: Bool) { return change { $0 && operand } }
    @discardableResult public borrowing func logicalOr(_ operand: Bool, ordering: AtomicUpdateOrdering) -> (oldValue: Bool, newValue: Bool) { return change { $0 || operand } }
    @discardableResult public borrowing func logicalXor(_ operand: Bool, ordering: AtomicUpdateOrdering) -> (oldValue: Bool, newValue: Bool) { return change { $0 != operand } }
}

/// An object that is made once, by who comes first.
@frozen public struct AtomicLazyReference<Instance: AnyObject>: ~Copyable, @unchecked Sendable {
    private final class Kept { var one: Instance? }
    private let kept = Kept()
    public init() {}
    public borrowing func load() -> Instance? { return kept.one }
    @discardableResult public borrowing func storeIfNil(_ desired: consuming Instance) -> Instance {
        if let one = kept.one { return one }
        kept.one = desired
        return desired
    }
}

public func atomicMemoryFence(ordering: AtomicUpdateOrdering) {}

// MARK: The orders

@frozen public struct AtomicLoadOrdering: Hashable, Sendable, CustomStringConvertible {
    public let description: String
    public static let relaxed = Self(description: "relaxed"), acquiring = Self(description: "acquiring"), sequentiallyConsistent = Self(description: "sequentiallyConsistent")
}
@frozen public struct AtomicStoreOrdering: Hashable, Sendable, CustomStringConvertible {
    public let description: String
    public static let relaxed = Self(description: "relaxed"), releasing = Self(description: "releasing"), sequentiallyConsistent = Self(description: "sequentiallyConsistent")
}
@frozen public struct AtomicUpdateOrdering: Hashable, Sendable, CustomStringConvertible {
    public let description: String
    public static let relaxed = Self(description: "relaxed"), acquiring = Self(description: "acquiring"), releasing = Self(description: "releasing")
    public static let acquiringAndReleasing = Self(description: "acquiringAndReleasing"), sequentiallyConsistent = Self(description: "sequentiallyConsistent")
}
