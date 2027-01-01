@_alignment(16) struct Two { var a: UInt = 1, b: UInt = 2 }
@_alignment(8) struct Small { var a: UInt8 = 1 }
struct In { var x: UInt8 = 3; var two = Two(); var s = Small() }
final class Has { var x: UInt8 = 3; var two = Two() }
print(MemoryLayout<Two>.alignment, MemoryLayout<Two>.stride, MemoryLayout<Small>.size, MemoryLayout<Small>.stride, MemoryLayout<In>.size, MemoryLayout<In>.stride, MemoryLayout<[Two]>.size)
var i = In(), many = [Two(), Two(a: 3)], h = Has(), boxed: Any = Two(a: 5)
func at<T>(_ x: inout T) -> Bool { withUnsafePointer(to: &x) { UInt(bitPattern: $0) % UInt(MemoryLayout<T>.alignment) == 0 } }
print(at(&i.two), at(&many[1]), at(&h.two), many[1].a, i.two.b, (boxed as! Two).a, i.s.a, h.two.b)
func deep(_ n: Int) -> Bool { var t = Two(); let ok = at(&t); return n == 0 ? ok : ok && deep(n - 1) }
print(deep(5))
var o: Two? = Two(a: 9); print(o!.a, MemoryLayout<Two?>.size)
