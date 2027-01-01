// `init(exactly:)` of whole numbers that no `Double` is, and literals that are more than there is.
func exactly<T: BinaryInteger>(_ x: T) { print(Double(exactly: x).map { "\($0)" } ?? "no", Float(exactly: x).map { "\($0)" } ?? "no", Float16(exactly: x).map { "\($0)" } ?? "no") }
exactly(Int.max)
exactly(Int.min)
exactly(Int.max - 1)
exactly(1 << 53)
exactly((1 << 53) + 1)
exactly(1 << 24)
exactly((1 << 24) + 1)
exactly(70000)
exactly(-3)
exactly(UInt64.max)
exactly(UInt64(1) << 63)
exactly(UInt8(255))
let large: Double = 1e400, small: Double = 1e-400, near: Double = 1.7976931348623159e308
print(large, -large, small, near, Double("1.7976931348623157e308")!, 1.7976931348623157e308 == Double.greatestFiniteMagnitude)
