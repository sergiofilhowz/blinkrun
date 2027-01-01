import Synchronization
func has<T: AtomicRepresentable>(_ t: T.Type) { print(t, terminator: " ") }
func may<T: AtomicOptionalRepresentable>(_ t: T.Type) { print(t, terminator: "? ") }
final class C {}
has(Int128.self); has(UInt128.self); has(Duration.self); has(Float.self); has(Double.self); has(WordPair.self); has(Bool.self)
has(UnsafeBufferPointer<Int>.self); has(UnsafeMutableBufferPointer<Int>.self); has(UnsafeRawBufferPointer.self); has(UnsafeMutableRawBufferPointer.self)
has(Never.self)
may(OpaquePointer.self); may(ObjectIdentifier.self); may(Unmanaged<C>.self); may(UnsafePointer<Int>.self); may(UnsafeMutableRawPointer.self)
print()
let big = Atomic(Int128(1) << 100)
print(big.add(1, ordering: .relaxed), big.bitwiseAnd(3, ordering: .relaxed).newValue, big.max(7, ordering: .relaxed))
print(Int.AtomicRepresentation.self, UInt8.AtomicRepresentation.self, Int128.AtomicRepresentation.self, Double.AtomicRepresentation.self, Int?.self)
print(WordPair(first: 1, second: 2) < WordPair(first: 1, second: 3), WordPair(first: 1, second: 2).hashValue == WordPair(first: 1, second: 2).hashValue)
print(Set([AtomicUpdateOrdering.relaxed, .relaxed, .acquiring]).count)
