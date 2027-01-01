// `Float16`: each value there is, as a text and as a `Float`, and what comes of two of them
import Foundation
struct Sum { var h: UInt64 = 0xcbf29ce484222325
    mutating func add(_ b: UInt64) { h = (h ^ b) &* 0x100000001b3 }
    mutating func add(_ s: String) { for b in s.utf8 { add(UInt64(b)) } }
    var text: String { String(h, radix: 16) } }
func has<T>(_ t: T.Type) -> [Bool] { [t is any CVarArg.Type, t is any Codable.Type, t is any LosslessStringConvertible.Type, t is any SIMDScalar.Type, t is any TextOutputStreamable.Type, t is any CustomReflectable.Type, t is any CustomDebugStringConvertible.Type] }
print(has(Float16.self), has(Float.self))
var texts = Sum(), wide = Sum(), parts = Sum(), back = Sum()
for i in 0...UInt16.max {
    let x = Float16(bitPattern: i)
    texts.add(x.description); wide.add(UInt64(Float(x).isNaN ? 1 : Float(x).bitPattern)); back.add(UInt64(x.isNaN ? 1 : Float16(x.description)!.bitPattern))
    if !x.isNaN {
        parts.add(UInt64(x.exponentBitPattern)); parts.add(UInt64(bitPattern: Int64(x.exponent))); parts.add(UInt64(x.significand.bitPattern)); parts.add(UInt64(x.ulp.isNaN ? 1 : x.ulp.bitPattern)); parts.add(UInt64(x.nextUp.bitPattern))
        parts.add(UInt64(x.rounded().bitPattern)); parts.add(UInt64(x.squareRoot().isNaN ? 1 : x.squareRoot().bitPattern)); parts.add(x.sign == .minus ? 1 : 0); parts.add(UInt64(bitPattern: Int64(x.significandWidth))); parts.add("\(x.floatingPointClass)")
    }
}
print(texts.text, wide.text, parts.text, back.text)
// Pairs, by a walk over the bits
var made = Sum(), a: UInt16 = 1, b: UInt16 = 0x3c00
for _ in 0..<60_000 {
    a = a &* 25173 &+ 13849; b = b &* 31821 &+ 13849
    let x = Float16(bitPattern: a), y = Float16(bitPattern: b), z = Float16(bitPattern: a ^ b)
    for r in [x + y, x - y, x * y, x / y, x.addingProduct(y, z), .minimum(x, y), x.truncatingRemainder(dividingBy: y), x.remainder(dividingBy: y)] { made.add(r.isNaN ? 1 : UInt64(r.bitPattern)) }
    made.add((x < y ? 1 : 0) + (x == y ? 2 : 0) + (x <= y ? 4 : 0) + (x != y ? 8 : 0))
}
print(made.text)
// From wider numbers, rounded once
var from = Sum(), d = 1.0
for i in 0..<40_000 {
    d = (d * 1.0009765625 + Double(i) * 1e-9).truncatingRemainder(dividingBy: 70_000); let f = Float(d)
    for r in [Float16(d), Float16(f), Float16(1 / d), Float16(-d * 1e-6), Float16(i * 3), Float16(UInt8(truncatingIfNeeded: i))] { from.add(UInt64(r.bitPattern)) }
}
print(from.text)
print(Float16(1.00048828125), Float16(1.0004882812500002), Float16(1.0014648437499998), Float16(1.00146484375), Float16(65519.99), Float16(65520 as Double), Float16(2.98e-8), Float16(2.99e-8), Float16(-0.0))
print(Float16.greatestFiniteMagnitude, Float16.leastNormalMagnitude, Float16.leastNonzeroMagnitude, Float16.ulpOfOne, Float16.pi, Float16.infinity, -Float16.nan, Float16.significandBitCount, Float16.exponentBitCount, Float16.radix)
let lit: Float16 = 0.1, whole: Float16 = 3, big: Float16 = 65504, neg: Float16 = -2.5; print(lit, whole, big, neg, lit + whole, -lit, abs(neg), big * 2, 1 / lit, [lit, 2, 0.5].reduce(0, +))
print(MemoryLayout<Float16>.size, MemoryLayout<Float16>.stride, MemoryLayout<Float16?>.size, MemoryLayout<(Float16, UInt8)>.size, MemoryLayout<SIMD4<Float16>>.size)
print(Int(neg), Int8(exactly: whole) as Any, Int(exactly: lit) as Any, UInt16(big), Double(lit), Float(lit), Float16(exactly: 0.1) as Any, Float16(exactly: 0.5) as Any, Float16(exactly: 2049) as Any, CGFloat(Float(lit)))
print(Float16("1.5") as Any, Float16("x") as Any, Float16("1e9") as Any, Float16("nan") as Any, "\(lit)", String(describing: [lit]), lit.hashValue == (0.1 as Float16).hashValue, Set<Float16>([0, -0.0, 1]).count)
func twice<T: BinaryFloatingPoint>(_ x: T) -> T { x * 2 }
func convert<A: BinaryFloatingPoint, B: BinaryFloatingPoint>(_ x: A, to: B.Type) -> B { B(x) }
func total<T: Numeric>(_ all: [T]) -> T { all.reduce(0, +) }
print(twice(lit), convert(lit, to: Double.self), convert(0.3, to: Float16.self), convert(lit, to: Float16.self), total([lit, whole]), twice(whole) as Any)
print(AnyHashable(whole) == AnyHashable(3.0), AnyHashable(whole) == AnyHashable(3), (whole as Any) as? Float16 as Any, (whole as Any) as? Double as Any)
print(SIMD4<Float16>(1, 2, 3, 4) * 0.5, (SIMD4<Float16>(1, 2, 3, 4) + 1).sum(), stride(from: whole, to: 5, by: 0.5).map { $0 }, (0...whole).contains(2.5), lit.advanced(by: 1), lit.distance(to: 1))
let text = String(data: try JSONEncoder().encode([whole, 0.5]), encoding: .utf8)!; print(text, try JSONDecoder().decode([Float16].self, from: Data("[1.5,2]".utf8)))
var v = whole; v += 1; v *= 2; v /= 3; v -= 0.5; v.round(.up); v.negate(); print(v, v.magnitude, v.sign, Float16(sign: .minus, exponent: 2, significand: 1.5), Float16(signOf: -1, magnitudeOf: 4), v.binade)
print(Float16.random(in: 0..<1) < 1, max(lit, whole), min(lit, whole), whole.isEqual(to: 3), sqrt(big), floor(neg), whole.bitPattern, [3, 1, 2].map(Float16.init).sorted())
// What `.twice` is a member of is said by one of the types that a real number is made of
protocol Doubled: BinaryFloatingPoint { static func twice(_ x: Self) -> Self }
extension Float: Doubled { static func twice(_ x: Float) -> Float { x * 2 } }
extension Float16: Doubled { static func twice(_ x: Float16) -> Float16 { Float16(.twice(Float(x))) } }
print(Float16.twice(3), Double(.twice(1.5 as Float)), Float(Float16(0.1)), Double(Float(0.1)), Float(CGFloat(0.1)), CGFloat(Float16(2.5)), Float16(Float(65519)), Float16(Float(65520)), Float(1e300))
