// Written by tools/builtin.py: what a few packages take from the compiler itself. All of Swift runs on
// one thread of the system, so an atomic operation is a plain one.

public typealias RawPointer = UnsafeMutableRawPointer
public struct Int1 { public var _bit: Swift.Bool; init(_ bit: Swift.Bool) { _bit = bit } }
public struct Int128 {
    public var _low: Swift.UInt64, _high: Swift.UInt64
    static func == (a: Int128, b: Int128) -> Swift.Bool { a._low == b._low && a._high == b._high }
}
extension Swift.Bool {
    public init(_ x: Int1) { self = x._bit }
    public var _value: Int1 { Int1(self) }
}
extension Swift.UnsafePointer {
    public init(_ x: RawPointer) { self.init(x.assumingMemoryBound(to: Pointee.self)) }
    public var _rawValue: RawPointer { RawPointer(mutating: UnsafeRawPointer(self)) }
}
extension Swift.UnsafeMutablePointer {
    public init(_ x: RawPointer) { self = x.assumingMemoryBound(to: Pointee.self) }
    public var _rawValue: RawPointer { RawPointer(self) }
}
extension Swift.UnsafeRawPointer { public var _rawValue: RawPointer { RawPointer(mutating: self) } }
extension Swift.UnsafeMutableRawPointer { public var _rawValue: RawPointer { self } }
public func unprotectedAddressOf<T>(_ x: inout T) -> RawPointer { withUnsafeMutablePointer(to: &x) { RawPointer($0) } }
public func addressof<T>(_ x: inout T) -> RawPointer { withUnsafeMutablePointer(to: &x) { RawPointer($0) } }
public func borrowAt<T>(_ x: RawPointer) -> T { x.load(as: T.self) }
public func bridgeToRawPointer(_ x: AnyObject) -> RawPointer { Unmanaged.passUnretained(x).toOpaque() }
public func bridgeFromRawPointer<T: AnyObject>(_ x: RawPointer) -> T { Unmanaged<T>.fromOpaque(x).takeUnretainedValue() }
public func cmp_eq_RawPointer(_ a: RawPointer, _ b: RawPointer) -> Int1 { Int1(a == b) }
public func int_prefetch_RawPointer(_ x: RawPointer, _ a: Int32, _ b: Int32, _ c: Int32) {}
public func bindMemory(_ x: RawPointer, _ n: Int64, _ type: Any.Type) -> Int64 { Int64(_bits: 0) }
public func rebindMemory(_ x: RawPointer, _ was: Int64) {}
public struct Int8 {
    public var _bits: Swift.UInt8
    static func == (a: Int8, b: Int8) -> Swift.Bool { a._bits == b._bits }
}
extension Swift.Int8 {
    public init(_ x: Int8) { self = Swift.Int8(truncatingIfNeeded: x._bits) }
    public var _value: Int8 { Int8(_bits: Swift.UInt8(truncatingIfNeeded: self)) }
}
extension Swift.UInt8 {
    public init(_ x: Int8) { self = Swift.UInt8(truncatingIfNeeded: x._bits) }
    public var _value: Int8 { Int8(_bits: Swift.UInt8(truncatingIfNeeded: self)) }
}
public struct Int16 {
    public var _bits: Swift.UInt16
    static func == (a: Int16, b: Int16) -> Swift.Bool { a._bits == b._bits }
}
extension Swift.Int16 {
    public init(_ x: Int16) { self = Swift.Int16(truncatingIfNeeded: x._bits) }
    public var _value: Int16 { Int16(_bits: Swift.UInt16(truncatingIfNeeded: self)) }
}
extension Swift.UInt16 {
    public init(_ x: Int16) { self = Swift.UInt16(truncatingIfNeeded: x._bits) }
    public var _value: Int16 { Int16(_bits: Swift.UInt16(truncatingIfNeeded: self)) }
}
public struct Int32 {
    public var _bits: Swift.UInt32
    static func == (a: Int32, b: Int32) -> Swift.Bool { a._bits == b._bits }
}
extension Swift.Int32 {
    public init(_ x: Int32) { self = Swift.Int32(truncatingIfNeeded: x._bits) }
    public var _value: Int32 { Int32(_bits: Swift.UInt32(truncatingIfNeeded: self)) }
}
extension Swift.UInt32 {
    public init(_ x: Int32) { self = Swift.UInt32(truncatingIfNeeded: x._bits) }
    public var _value: Int32 { Int32(_bits: Swift.UInt32(truncatingIfNeeded: self)) }
}
public struct Int64 {
    public var _bits: Swift.UInt64
    static func == (a: Int64, b: Int64) -> Swift.Bool { a._bits == b._bits }
}
public typealias Word = Int64
extension Swift.Int64 {
    public init(_ x: Int64) { self = Swift.Int64(truncatingIfNeeded: x._bits) }
    public var _value: Int64 { Int64(_bits: Swift.UInt64(truncatingIfNeeded: self)) }
}
extension Swift.UInt64 {
    public init(_ x: Int64) { self = Swift.UInt64(truncatingIfNeeded: x._bits) }
    public var _value: Int64 { Int64(_bits: Swift.UInt64(truncatingIfNeeded: self)) }
}
extension Swift.Int {
    public init(_ x: Int64) { self = Swift.Int(truncatingIfNeeded: x._bits) }
    public var _value: Int64 { Int64(_bits: Swift.UInt64(truncatingIfNeeded: self)) }
}
extension Swift.UInt {
    public init(_ x: Int64) { self = Swift.UInt(truncatingIfNeeded: x._bits) }
    public var _value: Int64 { Int64(_bits: Swift.UInt64(truncatingIfNeeded: self)) }
}
@inline(__always) public func fence_acquire() {}
@inline(__always) public func fence_release() {}
@inline(__always) public func fence_acqrel() {}
@inline(__always) public func fence_seqcst() {}

@inline(__always) public func atomicload_monotonic_Int8(_ p: RawPointer) -> Int8 { p.assumingMemoryBound(to: Int8.self).pointee }
@inline(__always) public func atomicload_acquire_Int8(_ p: RawPointer) -> Int8 { p.assumingMemoryBound(to: Int8.self).pointee }
@inline(__always) public func atomicload_seqcst_Int8(_ p: RawPointer) -> Int8 { p.assumingMemoryBound(to: Int8.self).pointee }
@inline(__always) public func atomicstore_monotonic_Int8(_ p: RawPointer, _ x: Int8) { p.assumingMemoryBound(to: Int8.self).pointee = x }
@inline(__always) public func atomicstore_release_Int8(_ p: RawPointer, _ x: Int8) { p.assumingMemoryBound(to: Int8.self).pointee = x }
@inline(__always) public func atomicstore_seqcst_Int8(_ p: RawPointer, _ x: Int8) { p.assumingMemoryBound(to: Int8.self).pointee = x }
@inline(__always) public func atomicrmw_xchg_monotonic_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_monotonic_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_monotonic_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_monotonic_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_monotonic_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_monotonic_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_monotonic_monotonic_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_monotonic_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acquire_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_acquire_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_acquire_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_acquire_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_acquire_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_acquire_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_acquire_monotonic_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_monotonic_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_release_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_release_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_release_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_release_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_release_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_release_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_release_monotonic_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_monotonic_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acqrel_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_acqrel_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_acqrel_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_acqrel_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_acqrel_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_acqrel_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_acqrel_monotonic_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_monotonic_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_seqcst_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_seqcst_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_seqcst_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_seqcst_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_seqcst_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_seqcst_Int8(_ p: RawPointer, _ x: Int8) -> Int8 { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; at.pointee = Int8(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_seqcst_monotonic_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_monotonic_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_weak_Int8(_ p: RawPointer, _ was: Int8, _ x: Int8) -> (Int8, Int1) { let at = p.assumingMemoryBound(to: Int8.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }

@inline(__always) public func atomicload_monotonic_Int16(_ p: RawPointer) -> Int16 { p.assumingMemoryBound(to: Int16.self).pointee }
@inline(__always) public func atomicload_acquire_Int16(_ p: RawPointer) -> Int16 { p.assumingMemoryBound(to: Int16.self).pointee }
@inline(__always) public func atomicload_seqcst_Int16(_ p: RawPointer) -> Int16 { p.assumingMemoryBound(to: Int16.self).pointee }
@inline(__always) public func atomicstore_monotonic_Int16(_ p: RawPointer, _ x: Int16) { p.assumingMemoryBound(to: Int16.self).pointee = x }
@inline(__always) public func atomicstore_release_Int16(_ p: RawPointer, _ x: Int16) { p.assumingMemoryBound(to: Int16.self).pointee = x }
@inline(__always) public func atomicstore_seqcst_Int16(_ p: RawPointer, _ x: Int16) { p.assumingMemoryBound(to: Int16.self).pointee = x }
@inline(__always) public func atomicrmw_xchg_monotonic_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_monotonic_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_monotonic_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_monotonic_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_monotonic_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_monotonic_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_monotonic_monotonic_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_monotonic_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acquire_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_acquire_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_acquire_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_acquire_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_acquire_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_acquire_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_acquire_monotonic_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_monotonic_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_release_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_release_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_release_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_release_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_release_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_release_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_release_monotonic_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_monotonic_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acqrel_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_acqrel_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_acqrel_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_acqrel_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_acqrel_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_acqrel_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_acqrel_monotonic_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_monotonic_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_seqcst_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_seqcst_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_seqcst_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_seqcst_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_seqcst_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_seqcst_Int16(_ p: RawPointer, _ x: Int16) -> Int16 { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; at.pointee = Int16(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_seqcst_monotonic_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_monotonic_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_weak_Int16(_ p: RawPointer, _ was: Int16, _ x: Int16) -> (Int16, Int1) { let at = p.assumingMemoryBound(to: Int16.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }

@inline(__always) public func atomicload_monotonic_Int32(_ p: RawPointer) -> Int32 { p.assumingMemoryBound(to: Int32.self).pointee }
@inline(__always) public func atomicload_acquire_Int32(_ p: RawPointer) -> Int32 { p.assumingMemoryBound(to: Int32.self).pointee }
@inline(__always) public func atomicload_seqcst_Int32(_ p: RawPointer) -> Int32 { p.assumingMemoryBound(to: Int32.self).pointee }
@inline(__always) public func atomicstore_monotonic_Int32(_ p: RawPointer, _ x: Int32) { p.assumingMemoryBound(to: Int32.self).pointee = x }
@inline(__always) public func atomicstore_release_Int32(_ p: RawPointer, _ x: Int32) { p.assumingMemoryBound(to: Int32.self).pointee = x }
@inline(__always) public func atomicstore_seqcst_Int32(_ p: RawPointer, _ x: Int32) { p.assumingMemoryBound(to: Int32.self).pointee = x }
@inline(__always) public func atomicrmw_xchg_monotonic_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_monotonic_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_monotonic_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_monotonic_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_monotonic_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_monotonic_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_monotonic_monotonic_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_monotonic_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acquire_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_acquire_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_acquire_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_acquire_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_acquire_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_acquire_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_acquire_monotonic_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_monotonic_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_release_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_release_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_release_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_release_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_release_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_release_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_release_monotonic_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_monotonic_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acqrel_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_acqrel_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_acqrel_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_acqrel_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_acqrel_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_acqrel_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_acqrel_monotonic_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_monotonic_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_seqcst_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_seqcst_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_seqcst_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_seqcst_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_seqcst_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_seqcst_Int32(_ p: RawPointer, _ x: Int32) -> Int32 { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; at.pointee = Int32(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_seqcst_monotonic_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_monotonic_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_weak_Int32(_ p: RawPointer, _ was: Int32, _ x: Int32) -> (Int32, Int1) { let at = p.assumingMemoryBound(to: Int32.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }

@inline(__always) public func atomicload_monotonic_Int64(_ p: RawPointer) -> Int64 { p.assumingMemoryBound(to: Int64.self).pointee }
@inline(__always) public func atomicload_acquire_Int64(_ p: RawPointer) -> Int64 { p.assumingMemoryBound(to: Int64.self).pointee }
@inline(__always) public func atomicload_seqcst_Int64(_ p: RawPointer) -> Int64 { p.assumingMemoryBound(to: Int64.self).pointee }
@inline(__always) public func atomicstore_monotonic_Int64(_ p: RawPointer, _ x: Int64) { p.assumingMemoryBound(to: Int64.self).pointee = x }
@inline(__always) public func atomicstore_release_Int64(_ p: RawPointer, _ x: Int64) { p.assumingMemoryBound(to: Int64.self).pointee = x }
@inline(__always) public func atomicstore_seqcst_Int64(_ p: RawPointer, _ x: Int64) { p.assumingMemoryBound(to: Int64.self).pointee = x }
@inline(__always) public func atomicrmw_xchg_monotonic_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_monotonic_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_monotonic_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_monotonic_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_monotonic_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_monotonic_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_monotonic_monotonic_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_monotonic_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acquire_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_acquire_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_acquire_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_acquire_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_acquire_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_acquire_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_acquire_monotonic_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_monotonic_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_release_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_release_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_release_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_release_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_release_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_release_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_release_monotonic_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_monotonic_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acqrel_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_acqrel_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_acqrel_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_acqrel_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_acqrel_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_acqrel_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_acqrel_monotonic_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_monotonic_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_seqcst_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func atomicrmw_add_seqcst_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &+ x._bits); return old }
@inline(__always) public func atomicrmw_sub_seqcst_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits &- x._bits); return old }
@inline(__always) public func atomicrmw_and_seqcst_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits & x._bits); return old }
@inline(__always) public func atomicrmw_or_seqcst_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits | x._bits); return old }
@inline(__always) public func atomicrmw_xor_seqcst_Int64(_ p: RawPointer, _ x: Int64) -> Int64 { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; at.pointee = Int64(_bits: old._bits ^ x._bits); return old }
@inline(__always) public func cmpxchg_seqcst_monotonic_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_monotonic_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_weak_Int64(_ p: RawPointer, _ was: Int64, _ x: Int64) -> (Int64, Int1) { let at = p.assumingMemoryBound(to: Int64.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }

@inline(__always) public func atomicload_monotonic_Int128(_ p: RawPointer) -> Int128 { p.assumingMemoryBound(to: Int128.self).pointee }
@inline(__always) public func atomicload_acquire_Int128(_ p: RawPointer) -> Int128 { p.assumingMemoryBound(to: Int128.self).pointee }
@inline(__always) public func atomicload_seqcst_Int128(_ p: RawPointer) -> Int128 { p.assumingMemoryBound(to: Int128.self).pointee }
@inline(__always) public func atomicstore_monotonic_Int128(_ p: RawPointer, _ x: Int128) { p.assumingMemoryBound(to: Int128.self).pointee = x }
@inline(__always) public func atomicstore_release_Int128(_ p: RawPointer, _ x: Int128) { p.assumingMemoryBound(to: Int128.self).pointee = x }
@inline(__always) public func atomicstore_seqcst_Int128(_ p: RawPointer, _ x: Int128) { p.assumingMemoryBound(to: Int128.self).pointee = x }
@inline(__always) public func atomicrmw_xchg_monotonic_Int128(_ p: RawPointer, _ x: Int128) -> Int128 { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func cmpxchg_monotonic_monotonic_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_monotonic_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_acquire_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_monotonic_seqcst_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acquire_Int128(_ p: RawPointer, _ x: Int128) -> Int128 { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func cmpxchg_acquire_monotonic_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_monotonic_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_acquire_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acquire_seqcst_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_release_Int128(_ p: RawPointer, _ x: Int128) -> Int128 { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func cmpxchg_release_monotonic_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_monotonic_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_acquire_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_release_seqcst_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_acqrel_Int128(_ p: RawPointer, _ x: Int128) -> Int128 { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func cmpxchg_acqrel_monotonic_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_monotonic_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_acquire_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_acqrel_seqcst_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func atomicrmw_xchg_seqcst_Int128(_ p: RawPointer, _ x: Int128) -> Int128 { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; at.pointee = x; return old }
@inline(__always) public func cmpxchg_seqcst_monotonic_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_monotonic_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_acquire_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
@inline(__always) public func cmpxchg_seqcst_seqcst_weak_Int128(_ p: RawPointer, _ was: Int128, _ x: Int128) -> (Int128, Int1) { let at = p.assumingMemoryBound(to: Int128.self), old = at.pointee; if old == was { at.pointee = x; return (old, Int1(true)) }; return (old, Int1(false)) }
