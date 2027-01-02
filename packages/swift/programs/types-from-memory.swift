// Types read from memory as packages do it, and functions of Swift's runtime that are called by their name
import Foundation
nonisolated(unsafe) var only = ""
func tell(_ s: String) { print(s) }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { tell("thrown \(error)") } } }
struct P { var a = 1; let b = "x"; var c: [Int] = [] }
struct Nested { struct In<T, U> { var t: T; let u: [U] } }
final class O { var n = 1; deinit { tell("gone \(n)") } }
enum E { case none, one(Int), two(a: Int, String), three(label: [Int]), last; indirect case deep(E, Int) }
enum H { case none, one(O), two(a: Int, String), last }
indirect enum Tree { case leaf, node(Tree, Tree), value(Int) }
enum G<T> { case some(T), other }
enum N: String { case a, b, c }
protocol Q1 {}; protocol Q2: AnyObject {}
class A { var x = 1; let y = "s" }; final class B: A { var z = 2.5 }
func raw(_ t: Any.Type) -> UnsafeRawPointer { unsafeBitCast(t, to: UnsafeRawPointer.self) }
@_silgen_name("swift_getTypeByMangledNameInContext")
private func typeOf(_ name: UnsafePointer<UInt8>, _ nameLength: UInt, genericContext: UnsafeRawPointer?, genericArguments: UnsafeRawPointer?) -> Any.Type?
extension UnsafeRawPointer {
    func rel() -> UnsafeRawPointer { self + Int(load(as: Int32.self)) }
    var text: String { String(cString: assumingMemoryBound(to: CChar.self)) }
    /// As long as a mangled name is, whatever it refers to
    var long: UInt { var n = 0; while true { switch load(fromByteOffset: n, as: UInt8.self) { case 0: return UInt(n); case 1...0x17: n += 5; case 0x18...0x1f: n += 9; default: n += 1 } } }
}
func fields(_ t: Any.Type, _ descriptor: Int = 8, _ arguments: Int = 16) {
    let m = raw(t), d = m.load(fromByteOffset: descriptor, as: UnsafeRawPointer.self), flags = d.load(as: UInt32.self)
    tell("\((d + 8).rel().text) in \((d + 4).rel().load(as: UInt32.self) & 0x1f == 0 ? ((d + 4).rel() + 8).rel().text == (String(reflecting: P.self).split(separator: ".").first.map(String.init) ?? "") ? "the module" : "another" : "a type") kind \(flags & 0x1f) generic \(flags & 0x80 != 0) \(flags & 0x1f == 16 ? "" : "\(d.load(fromByteOffset: 20, as: UInt32.self) & 0xffffff) \(d.load(fromByteOffset: 24, as: UInt32.self))")")
    let f = (d + 16).rel(), n = f.load(fromByteOffset: 12, as: UInt32.self), size = Int(f.load(fromByteOffset: 10, as: UInt16.self)); tell("fields \(n) of \(size), kind \(f.load(fromByteOffset: 8, as: UInt16.self))")
    for i in 0..<Int(n) {
        let r = f + 16 + i * size, has = (r + 4).load(as: Int32.self) != 0, name = has ? (r + 4).rel() : r
        let type = has ? typeOf(name.assumingMemoryBound(to: UInt8.self), name.long, genericContext: d, genericArguments: flags & 0x80 != 0 ? m + arguments : nil) : nil
        tell("  \(r.load(as: UInt32.self)) \((r + 8).rel().text) \(type.map { String(describing: $0) } ?? "nothing")")
    }
}
typealias Get = @convention(c) (UnsafeRawPointer, UnsafeRawPointer) -> UInt32
typealias Put = @convention(c) (UnsafeMutableRawPointer, UInt32, UnsafeRawPointer) -> Void
typealias Open = @convention(c) (UnsafeMutableRawPointer, UnsafeRawPointer) -> Void
typealias Copy = @convention(c) (UnsafeMutableRawPointer, UnsafeRawPointer, UnsafeRawPointer) -> UnsafeMutableRawPointer
func ways<T>(_: T.Type) -> (UnsafeRawPointer, UnsafeRawPointer) { let m = unsafeBitCast(T.self, to: UnsafeRawPointer.self); return (m, m.load(fromByteOffset: -8, as: UnsafeRawPointer.self)) }
func tag<T>(_ x: T) -> UInt32 { let (m, w) = ways(T.self); return withUnsafePointer(to: x) { w.load(fromByteOffset: 88, as: Get.self)($0, m) } }
func put<T>(_ x: T, _ n: UInt32) -> T { let (m, w) = ways(T.self); var x = x; w.load(fromByteOffset: 104, as: Put.self)(&x, n, m); return x }
func held<T, V>(_ x: T, _: V.Type, boxed: Bool = false) -> V {
    let (m, w) = ways(T.self); var x = x; let n = tag(x)
    return withUnsafeMutableBytes(of: &x) { b in let p = b.baseAddress!; w.load(fromByteOffset: 96, as: Open.self)(p, m); defer { w.load(fromByteOffset: 104, as: Put.self)(p, n, m) }; return boxed ? p.load(as: UnsafeRawPointer.self).advanced(by: 16).load(as: V.self) : p.load(as: V.self) }
}
@_silgen_name("swift_reflectionMirror_recursiveCount") func count(_: Any.Type) -> Int
@_silgen_name("swift_reflectionMirror_recursiveChildOffset") func offset(_: Any.Type, index: Int) -> Int
struct Field { var name: UnsafePointer<CChar>?; var free: (@convention(c) (UnsafePointer<CChar>?) -> Void)?; var strong = false; var isVar = false }
@_silgen_name("swift_reflectionMirror_recursiveChildMetadata") func child(_: Any.Type, index: Int, fieldMetadata: UnsafeMutablePointer<Field>) -> Any.Type
@_silgen_name("swift_isClassType") func isClass(_: Any.Type) -> Bool
func asks() async throws {
    await part("kinds") {
        let all: [Any.Type] = [P.self, E.self, Int?.self, (Int, String).self, Any.self, (() -> Void).self, P.Type.self, Int.self, String.self, [Int].self, G<Int>.self, (any Q1).self, Any.Type.self, (any Q1.Type).self, Bool.self, URL.self, UnsafeRawPointer.self, Void.self, Result<Int, any Error>.self]
        for t in all { tell("\(t) \(raw(t).load(as: Int.self))") }; tell("\(raw(A.self).load(as: Int.self) > 0x7ff) \(isClass(A.self)) \(isClass(P.self)) \(isClass(NSObject.self))")
    }
    await part("structs") { fields(P.self); fields(URLRequest.self == URLRequest.self ? CGPoint.self : P.self); let m = raw(P.self), d = m.load(fromByteOffset: 8, as: UnsafeRawPointer.self), at = Int(d.load(fromByteOffset: 24, as: UInt32.self)); tell("\((0..<3).map { m.load(fromByteOffset: 8 * at + 4 * $0, as: UInt32.self) })") }
    await part("enums") { for t in [E.self, H.self, Tree.self, N.self, Int?.self, Bool?.self] as [Any.Type] { fields(t) } }
    await part("generic") { fields(G<Double>.self); fields(Nested.In<Int, [String]>.self); let m = raw(Nested.In<Int, [String]>.self); tell("\(m.load(fromByteOffset: 16, as: Any.Type.self)) \(m.load(fromByteOffset: 24, as: Any.Type.self))") }
    await part("tags") {
        tell("\([E.none, .one(1), .two(a: 1, "x"), .three(label: []), .last, .deep(.none, 2)].map { tag($0) }) \([Tree.leaf, .node(.leaf, .leaf), .value(1)].map { tag($0) }) \([N.a, .b, .c].map { tag($0) }) \([nil, 1].map { tag($0) }) \([nil, O()].map { tag($0) }) \([nil, true].map { tag($0) }) \(tag(Bool??.some(nil)))")
        tell("\(tag(Result<Int, any Error>.success(1))) \(tag(Result<Int, any Error>.failure(CancellationError())))")
    }
    await part("puts") { tell("\(put(N.a, 2)) \(put(5 as Int?, 1) as Any) \(held(E.one(7), Int.self)) \(held(E.two(a: 4, "four"), (Int, String).self)) \(held(Tree.value(9), Int.self, boxed: true)) \(held("text" as String?, String.self)) \(held(E.deep(.one(3), 5), (E, Int).self, boxed: true))") }
    await part("moves") {
        var a = [O()]; a[0].n = 7; let (m, w) = ways([O].self), to = UnsafeMutableRawPointer.allocate(byteCount: 8, alignment: 8)
        _ = withUnsafePointer(to: a) { w.load(fromByteOffset: 16, as: Copy.self)(to, $0, m) }; a = []; tell("held \(to.load(as: [O].self)[0].n)"); w.load(fromByteOffset: 8, as: Open.self)(to, m); tell("after")
        for t in [Int.self, P.self, [O].self, UInt8.self, O.self, String.self, (Int, UInt8).self, CGRect.self] as [Any.Type] { let w = raw(t).load(fromByteOffset: -8, as: UnsafeRawPointer.self), f = w.load(fromByteOffset: 80, as: UInt32.self); tell("\(t) \(w.load(fromByteOffset: 64, as: Int.self)) \(w.load(fromByteOffset: 72, as: Int.self)) align \(f & 0xff) plain \(f & 0x10000 == 0) far \(f & 0x20000 != 0) enum \(f & 0x200000 != 0)") }
    }
    await part("tuples") { for t in [(Int, String).self, (a: Int, b: UInt8, Double).self, Void.self] as [Any.Type] { let m = raw(t), n = m.load(fromByteOffset: 8, as: Int.self); tell("\(n) \(m.load(fromByteOffset: 16, as: UnsafeRawPointer?.self)?.text ?? "none") \((0..<n).map { "\(m.load(fromByteOffset: 24 + 16 * $0, as: Any.Type.self)) \(m.load(fromByteOffset: 32 + 16 * $0, as: UInt32.self))" })") } }
    await part("anys") { for t in [Any.self, AnyObject.self, (any Q1).self, (any Q2).self, (any Error).self, (any Q1 & Q2).self] as [Any.Type] { let m = raw(t); tell("\(t) \(String(m.load(fromByteOffset: 8, as: UInt32.self), radix: 16)) \(m.load(fromByteOffset: 12, as: UInt32.self))") } }
    await part("functions") { for t in [(() -> Void).self, ((Int, String) -> Bool).self, (() throws -> Int).self, (() async -> Int).self, (@Sendable () -> Void).self, (@convention(c) (Int) -> Int).self, ((inout Int) -> Void).self] as [Any.Type] { let m = raw(t), f = m.load(fromByteOffset: 8, as: Int.self); tell("\(String(f, radix: 16)) \(m.load(fromByteOffset: 16, as: Any.Type.self)) \((0..<(f & 0xffff)).map { m.load(fromByteOffset: 24 + 8 * $0, as: Any.Type.self) })") } }
    await part("classes") {
        fields(B.self, 64, 80); fields(A.self, 64, 80); let b = raw(B.self); tell("\(b.load(fromByteOffset: 8, as: Any.Type?.self) as Any) \(b.load(fromByteOffset: 48, as: UInt32.self))"); let d = b.load(fromByteOffset: 64, as: UnsafeRawPointer.self), at = Int(d.load(fromByteOffset: 40, as: UInt32.self)), o = B()
        tell("\(Unmanaged.passUnretained(o).toOpaque().load(fromByteOffset: b.load(fromByteOffset: 8 * at, as: Int.self), as: Double.self))")
    }
    await part("mirror") { for t in [B.self, P.self, (a: Int, String).self, E.self] as [Any.Type] { tell("\(t)"); for i in 0..<count(t) { var f = Field(); let c = child(t, index: i, fieldMetadata: &f); tell("  \(f.name.map { String(cString: $0) } ?? "nil") \(c) \(offset(t, index: i)) \(f.strong) \(f.isVar)"); f.free?(f.name) } } }
    await part("back") { tell("\(unsafeBitCast(raw(P.self), to: Any.Type.self)) \(unsafeBitCast(P.self, to: UnsafeRawPointer.self) == raw(P.self)) \(unsafeBitCast(raw(B.self), to: AnyClass.self)) \(unsafeBitCast(nil as Any.Type?, to: UnsafeRawPointer?.self) as Any)") }
}
func question() async throws { try await asks() }
try await question()
