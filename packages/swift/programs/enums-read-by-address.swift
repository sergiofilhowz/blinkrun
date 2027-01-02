// What packages read of an enum where Apple's has it: by the address of its type, which case a value is of and what that holds.
import Foundation
private typealias Tag = @convention(c) (UnsafeRawPointer, UnsafeRawPointer) -> UInt32
private typealias Project = @convention(c) (UnsafeMutableRawPointer, UnsafeRawPointer) -> Void
private typealias Inject = @convention(c) (UnsafeMutableRawPointer, UInt32, UnsafeRawPointer) -> Void
@_silgen_name("swift_getTypeByMangledNameInContext")
private func typeBy(_ name: UnsafePointer<UInt8>, _ n: UInt, genericContext: UnsafeRawPointer?, genericArguments: UnsafeRawPointer?) -> Any.Type?
private func relative(_ p: UnsafeRawPointer) -> UnsafeRawPointer? { let n = Int(p.load(as: Int32.self)); return n == 0 ? nil : p + n }
private func length(_ p: UnsafePointer<UInt8>) -> UInt { var q = p; while q.pointee != 0 { q += q.pointee < 0x18 ? 5 : q.pointee < 0x20 ? 9 : 1 }; return UInt(q - p) }
private func look<E>(_ values: E...) {
    let p = unsafeBitCast(E.self as Any.Type, to: UnsafeRawPointer.self), table = p.load(fromByteOffset: -8, as: UnsafeRawPointer.self), told = p.load(fromByteOffset: 8, as: UnsafeRawPointer.self)
    print(E.self, p.load(as: UInt.self), table.load(fromByteOffset: 64, as: Int.self) == MemoryLayout<E>.size, table.load(fromByteOffset: 72, as: Int.self) == MemoryLayout<E>.stride)
    let fields = relative(told + 16)!, all = told.load(fromByteOffset: 20, as: UInt32.self) & 0xFFFFFF, size = Int(fields.load(fromByteOffset: 10, as: UInt16.self))
    print("holding", all, "empty", told.load(fromByteOffset: 24, as: UInt32.self), "generic", told.load(as: UInt32.self) & 0x80 != 0)
    for v in values {
        let tag = withUnsafePointer(to: v) { table.load(fromByteOffset: 88, as: Tag.self)($0, p) }
        let field = fields + 16 + Int(tag) * size, name = String(cString: relative(field + 8)!.assumingMemoryBound(to: CChar.self)), isBoxed = field.load(as: UInt32.self) & 1 == 1
        guard let n = relative(field + 4)?.assumingMemoryBound(to: UInt8.self) else { print(tag, name, "-"); continue }
        let type = typeBy(n, length(n), genericContext: told, genericArguments: p + 16)!
        var copy = v
        let held: Any = withUnsafeMutableBytes(of: &copy) { b in
            let at = b.baseAddress!
            table.load(fromByteOffset: 96, as: Project.self)(at, p)
            defer { table.load(fromByteOffset: 104, as: Inject.self)(at, tag, p) }
            func open<T>(_ t: T.Type) -> Any { isBoxed ? at.load(as: UnsafeRawPointer.self).advanced(by: 16).load(as: t) : at.load(as: t) }
            return _openExistential(type, do: open)
        }
        print(tag, name, isBoxed, type, held, "\(copy)" == "\(v)")
    }
}
private enum Plain { case a, b, c }
private enum Mixed { case none, text(String), number(Int), both(a: Int, b: String), other }
private indirect enum Tree { case leaf(Int), node(Tree, Tree), end }
private enum One<T> { case one(T), zero }
private enum Alone { case it(Double) }
private enum Named { case named(x: String, y: Int) }
func readsEnums() {
    look(Plain.a, .b, .c)
    look(Mixed.none, .text("t"), .number(4), .both(a: 1, b: "b"), .other)
    look(Tree.leaf(3), .node(.leaf(1), .end), .end)
    look(One.one("s"), .zero); look(One<Int>.one(5), .zero)
    look(Alone.it(1.5))
    look(Named.named(x: "x", y: 2))
    look(Int?.some(3), nil); look(String?.some("q"), nil)
    look(Result<Int, any Error>.success(7), .failure(CocoaError(.fileNoSuchFile)))
}
readsEnums()
