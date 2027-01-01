// The vectors of numbers: how large they are, what is done to each, masks, halves, other numbers.
func l<T>(_ t: T.Type) { print(T.self, MemoryLayout<T>.size, MemoryLayout<T>.stride, MemoryLayout<T>.alignment) }
l(SIMD2<Float>.self); l(SIMD3<Float>.self); l(SIMD4<Float>.self); l(SIMD4<Double>.self); l(SIMD3<Double>.self); l(SIMD8<Double>.self)
l(SIMD64<UInt8>.self); l(SIMD64<Int64>.self); l(SIMD2<UInt8>.self); l(SIMD3<UInt8>.self); l(SIMDMask<SIMD4<Int32>>.self); l(SIMD2<Int>?.self)
struct Vertex { var at: SIMD2<Float>; var size: SIMD2<Float>; var color: SIMD4<Float>; var kind: UInt8 }
l(Vertex.self)
print(MemoryLayout<Vertex>.offset(of: \.color)!, MemoryLayout<Vertex>.offset(of: \.kind)!)

let a = SIMD4<Float>(1, 2, 3, 4), b = SIMD4<Float>(repeating: 0.5)
print(a + b, a - b, a * b, a / b, -a, a * 2, 3 * a, a + 1, 1 / a)
print(a.sum(), a.min(), a.max(), a.squareRoot(), (a / 3).rounded(.up), a.addingProduct(a, 2))
var c = a
c += b; c *= 2; c.x = 9; c[3] = -1
print(c, c.x, c.y, c.z, c.w, c[1], c.lowHalf, c.highHalf, c.evenHalf, c.oddHalf)
print(a .< b, a .>= 2, a .== a, 3 .> a, any(a .> 3), all(a .> 0))
print(a.replacing(with: 0, where: a .> 2), a.clamped(lowerBound: b, upperBound: SIMD4(repeating: 2.5)))
print(pointwiseMin(a, SIMD4(4, 3, 2, 1)), pointwiseMax(a, SIMD4(4, 3, 2, 1)))
let m = a .> 1, n = a .< 4
print(m .& n, m .| n, m .^ n, .!m, m .& true)
print(a == a, a != b, a.hashValue == SIMD4<Float>(1, 2, 3, 4).hashValue)

let i: SIMD3<Int32> = [1, -2, 3]
print(i &+ 1, i &* i, i &- SIMD3(1, 1, 1), i / 2, i % 2, i & 1, i | 8, ~i, i &<< 2, i &>> 1, i.wrappedSum(), i.leadingZeroBitCount, i.nonzeroBitCount)
print(SIMD3<Float>(i), SIMD3<Int>(truncatingIfNeeded: i), SIMD3<UInt8>(clamping: i), SIMD3<Int>(SIMD3<Double>(1.5, -2.5, 3.9)), SIMD3<Int>(SIMD3<Double>(1.5, -2.5, 3.9), rounding: .toNearestOrEven))
print(SIMD3(SIMD2<Double>(1, 2), 3), SIMD4(SIMD3<Double>(1, 2, 3), 4), SIMD4(lowHalf: SIMD2<Int>(1, 2), highHalf: SIMD2(3, 4)))
print(a[SIMD2<Int>(3, 0)], a[SIMD4<UInt8>(3, 2, 1, 0)], SIMD2<Int>.zero, SIMD2<Int>.one, SIMD2<Double>.zero, SIMD2<Double>.one, SIMD3<Int>())
var e = SIMD8<Int16>(1, 2, 3, 4, 5, 6, 7, 8)
e[5] = 60; e.lowHalf = SIMD4(repeating: 9)
print(e, e.highHalf, e.evenHalf, e.wrappedSum(), e.scalarCount, SIMD8<Int16>.scalarCount, e.indices)
let big = SIMD64<UInt8>((0..<64).map { UInt8($0) })
print(big[63], (big &+ big)[40], (big .> 60).scalarCount, SIMD32<Int>((0..<32).map { $0 * $0 }).max())
print((1...8).map { SIMD8<Float>(repeating: 0.1).addingProduct(Float($0), SIMD8(1, 2, 3, 4, 5, 6, 7, 8)).sum() })
print([SIMD2<Int>(1, 2): "x"][SIMD2(1, 2)]!, SIMD2(1.5, 2.5), SIMD2(1, 2))
debugPrint(SIMD2<Float>(1, 2))
let three = [SIMD3<Float>(1, 2, 3), SIMD3<Float>(4, 5, 6)]
three.withUnsafeBytes { print($0.count, $0.load(fromByteOffset: 16, as: Float.self), $0.load(fromByteOffset: 24, as: Float.self)) }
func length<T: SIMD>(_ v: T) -> T.Scalar where T.Scalar: FloatingPoint { (v * v).sum().squareRoot() }
print(length(SIMD2<Double>(3, 4)), length(a))
