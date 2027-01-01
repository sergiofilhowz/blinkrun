// As swift-atomics does: the name that Synchronization has too, for the same types
public protocol CellValue { associatedtype AtomicRepresentation: CellStorage where AtomicRepresentation.Value == Self }
public protocol CellStorage { associatedtype Value; init(_ value: Value); var value: Value { get set } }
extension CellStorage { public mutating func swap(_ new: Value) -> Value { defer { value = new }; return value } }
extension Int: CellValue { public struct AtomicRepresentation: CellStorage { public typealias Value = Int; public var value: Int; public init(_ value: Int) { self.value = value } } }
extension Bool: CellValue { public struct AtomicRepresentation: CellStorage { public typealias Value = Bool; public var value: Bool; public init(_ value: Bool) { self.value = value } } }
public final class Cell<Value: CellValue> {
    var kept: Value.AtomicRepresentation
    public init(_ value: Value) { kept = .init(value) }
    public func swap(_ new: Value) -> Value { kept.swap(new) }
}
public protocol CellOptional: CellValue { associatedtype AtomicOptionalRepresentation: CellStorage where AtomicOptionalRepresentation.Value == AtomicRepresentation.Value? }
extension Optional: CellValue where Wrapped: CellOptional, Wrapped.AtomicRepresentation.Value == Wrapped { public typealias AtomicRepresentation = Wrapped.AtomicOptionalRepresentation }
extension UnsafeRawPointer: CellValue { public struct AtomicRepresentation: CellStorage { public typealias Value = UnsafeRawPointer; public var value: Value; public init(_ value: Value) { self.value = value } } }
extension UnsafeRawPointer: CellOptional { public struct AtomicOptionalRepresentation: CellStorage { public typealias Value = UnsafeRawPointer?; public var value: Value; public init(_ value: Value) { self.value = value } } }
public struct Place<Value: CellValue> where Value.AtomicRepresentation.Value == Value {
    public var at: UnsafeMutablePointer<Value.AtomicRepresentation>
    public init(at: UnsafeMutablePointer<Value.AtomicRepresentation>) { self.at = at }
}
