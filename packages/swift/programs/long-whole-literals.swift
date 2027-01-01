// A whole number that is written for a `Double` is rounded once, however many digits it has.
let a: Double = 1152921504606846976, b: Double = 9007199254740993, c: Double = 123456789012345678901234567890, d: Float = 16777217, e: Double = -18446744073709551615
print(a == 0x1p60, a, b, c, d, e)
let f: Double = 1_000_000_000_000_000_000_000, g: Double = 30856775814913672, h: Double = 0x1000000000000000, i: Double = 0xFFFF_FFFF_FFFF_FFFF, j: Float = 9223372036854775807
print(f, g, h, i, j, -9223372036854775808 as Double)
