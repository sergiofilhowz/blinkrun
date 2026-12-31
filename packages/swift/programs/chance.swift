struct Seeded: RandomNumberGenerator {
    var x: UInt64
    mutating func next() -> UInt64 { x = x &* 6364136223846793005 &+ 1442695040888963407; var z = x; z = (z ^ (z >> 30)) &* 0xbf58476d1ce4e5b9; z = (z ^ (z >> 27)) &* 0x94d049bb133111eb; return z ^ (z >> 31) }
}
var g = Seeded(x: 42)
print((0..<10).map { _ in Int.random(in: 0..<100, using: &g) })
print((0..<10).map { _ in Int.random(in: -5...5, using: &g) })
print((0..<5).map { _ in UInt8.random(in: .min ... .max, using: &g) })
print((0..<5).map { _ in Int64.random(in: .min ... .max, using: &g) })
print((0..<5).map { _ in Double.random(in: 0..<1, using: &g) })
print((0..<5).map { _ in Double.random(in: -3...12, using: &g) })
print((0..<5).map { _ in Float.random(in: 0...1, using: &g) }, Float.random(in: 0..<10, using: &g))
print((0..<20).map { _ in Bool.random(using: &g) ? 1 : 0 })
print(Array(0..<20).shuffled(using: &g), "abcdef".randomElement(using: &g)!, [1, 2, 3].randomElement(using: &g)!)
print(UInt32.random(in: 0..<4_000_000_000, using: &g), UInt64.random(in: 0..<UInt64.max, using: &g))
let zero = UInt128(g.next() & 0)
let a: UInt128 = 100_000_000_000_000_000_000_000_000_000_000_000_000, b: Int128 = -5
print(a, b, UInt128.max, Int128.min, Int128.max, a / 7, a % 7, a * 3, a / 12345678901234567890123, a % 12345678901234567890123)
print(UInt128(1) << 100, (a >> 50), a & 0xffff, ~a, b >> 1, b << 90, b * b, Int128(Int.min) * 4, b / 2, b % 2, abs(b))
print(String(a, radix: 16), String(b, radix: 2), UInt128("340282366920938463463374607431768211455")!, UInt128("340282366920938463463374607431768211456") as Any, Int128("-170141183460469231731687303715884105728")!, Int128("ff", radix: 16)!)
print(a.multipliedReportingOverflow(by: 10), a.addingReportingOverflow(a), UInt128(10).dividingFullWidth((3, 77)), a.multipliedFullWidth(by: a))
print(Double(a), Double(b), Float(a), Double(UInt128.max), UInt128(1e30), Int128(-1e20), Int(Int128(77)), UInt8(clamping: a), UInt8(truncatingIfNeeded: a), Int8(clamping: Int128(-1000)))
print(a.leadingZeroBitCount, a.trailingZeroBitCount, a.nonzeroBitCount, a.byteSwapped, a == 5, a > 5 as Int, b < 0, UInt128(exactly: -1) as Any, UInt128(exactly: 7.5) as Any, Int(exactly: a) as Any, UInt64(exactly: Int128(99)) as Any)
print(a.hashValue == (a + 0).hashValue, [a: 1][a]!, (0 as UInt128) &- 1 == .max, a.isMultiple(of: 10), Int128.max.words.count, a.magnitude, b.signum(), a.quotientAndRemainder(dividingBy: 1 << 64))
print(a.dividedReportingOverflow(by: zero).overflow, Int128.min.dividedReportingOverflow(by: b + 4), Int128.min.magnitude, Int128(-7).quotientAndRemainder(dividingBy: 2), Int128.max.multipliedFullWidth(by: -3))
var x: UInt128 = 5; x += 7; x *= 9; x -= 1; x /= 2; x <<= 70; x |= 1; print(x, "\(x)", x.description.count, (1...5 as ClosedRange<UInt128>).map { $0 * $0 })
