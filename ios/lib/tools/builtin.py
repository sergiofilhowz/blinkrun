"""Writes ios/lib/Builtin/Builtin.swift: what a few packages take from the compiler itself.

All of Swift runs on one thread of the system, so an atomic operation is a plain one."""
import os

out = ['''// Written by tools/builtin.py: what a few packages take from the compiler itself. All of Swift runs on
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
''']
for n in (8, 16, 32, 64):
    out.append(f'''public struct Int{n} {{
    public var _bits: Swift.UInt{n}
    static func == (a: Int{n}, b: Int{n}) -> Swift.Bool {{ a._bits == b._bits }}
}}
public typealias Word = Int64
'''.replace('public typealias Word = Int64\n', 'public typealias Word = Int64\n' if n == 64 else ''))
    for t in [f'Int{n}', f'UInt{n}'] + (['Int', 'UInt'] if n == 64 else []):
        out.append(f'''extension Swift.{t} {{
    public init(_ x: Int{n}) {{ self = Swift.{t}(truncatingIfNeeded: x._bits) }}
    public var _value: Int{n} {{ Int{n}(_bits: Swift.UInt{n}(truncatingIfNeeded: self)) }}
}}
''')
for order in ('acquire', 'release', 'acqrel', 'seqcst'):
    out.append(f'@inline(__always) public func fence_{order}() {{}}\n')
for n in (8, 16, 32, 64, 128):
    t = f'Int{n}'
    at = f'p.assumingMemoryBound(to: {t}.self)'
    out.append('\n')
    for order in ('monotonic', 'acquire', 'seqcst'):
        out.append(f'@inline(__always) public func atomicload_{order}_{t}(_ p: RawPointer) -> {t} {{ {at}.pointee }}\n')
    for order in ('monotonic', 'release', 'seqcst'):
        out.append(f'@inline(__always) public func atomicstore_{order}_{t}(_ p: RawPointer, _ x: {t}) {{ {at}.pointee = x }}\n')
    for order in ('monotonic', 'acquire', 'release', 'acqrel', 'seqcst'):
        out.append(f'@inline(__always) public func atomicrmw_xchg_{order}_{t}(_ p: RawPointer, _ x: {t}) -> {t} {{ let at = {at}, old = at.pointee; at.pointee = x; return old }}\n')
        if n < 128:
            for name, how in (('add', 'old._bits &+ x._bits'), ('sub', 'old._bits &- x._bits'), ('and', 'old._bits & x._bits'), ('or', 'old._bits | x._bits'), ('xor', 'old._bits ^ x._bits')):
                out.append(f'@inline(__always) public func atomicrmw_{name}_{order}_{t}(_ p: RawPointer, _ x: {t}) -> {t} {{ let at = {at}, old = at.pointee; at.pointee = {t}(_bits: {how}); return old }}\n')
        for fails in ('monotonic', 'acquire', 'seqcst'):
            for weak in ('', '_weak'):
                out.append(f'@inline(__always) public func cmpxchg_{order}_{fails}{weak}_{t}(_ p: RawPointer, _ was: {t}, _ x: {t}) -> ({t}, Int1) {{ let at = {at}, old = at.pointee; if old == was {{ at.pointee = x; return (old, Int1(true)) }}; return (old, Int1(false)) }}\n')
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Builtin', 'Builtin.swift'), 'w').write(''.join(out))
