// printing, reflection, conversions, arithmetic
struct A { let x = 1; var s = "q"; var o: Int? = nil; var n: [A] = [] }
enum E { case a, b(Int), c(x: Int, y: String), d(A?) }
class K { var v = 1 }
print(A(), A(s: "w", o: 3, n: [A()]))
print(E.a, E.b(3), E.c(x: 1, y: "z"), E.d(nil), E.d(A()))
debugPrint("hi\n", 1.0, [1: "a"], A(), Optional("x") as Any, separator: "|", terminator: "$\n")
print([Optional(1), nil], ["a": 1.5], (1, b: "x"), 1...3, 1..<4, Set([5]), Character("z"), "é" as Character)
print(type(of: 1), type(of: [1: "a"]), type(of: A()), type(of: K()), type(of: { (x: Int) -> String in "" }), type(of: (1, "a")), type(of: Optional(1)), type(of: E.a))
print(String(describing: A.self), String(reflecting: A.self), String(describing: E.b(1)), String(reflecting: "q\"uote"))
let m = Mirror(reflecting: A(s: "m")); for c in m.children { print(c.label ?? "-", c.value) }
print(m.displayStyle as Any, Mirror(reflecting: (1, 2)).children.map { $0.label ?? "nil" })
dump([1, 2]); dump(A(s: "d"))
print(Int("42") as Any, Int("x") as Any, Int("-7")!, Int("ff", radix: 16)!, Double("1e3")!, Double("abc") as Any, Int8("200") as Any, Bool("true")!)
print(Int(3.99), Int(-3.99), Int(exactly: 3.5) as Any, UInt8(truncatingIfNeeded: 300), Int8(clamping: 300), UInt8(clamping: -5), Int32(bitPattern: 0xFFFF_FFFF))
print(7 / 2, -7 / 2, 7 % 3, -7 % 3, 7.0 / 2, 7.5.truncatingRemainder(dividingBy: 2), (-7).quotientAndRemainder(dividingBy: 2), 2 << 5, -16 >> 2, 0xFF & 0x0F, 5 ^ 1, ~5)
print(Int.max, Int.min, UInt64.max, Int.max &+ 1, Int8.max.addingReportingOverflow(1), 200.multipliedReportingOverflow(by: 3), (5).isMultiple(of: 5))
print(0.1 + 0.2, 1e100, 1e-7, 123456789.125, 1.0 / 3, Float(1) / 3, 100000000000000000.0, 1e16, 5e-324, Double.infinity, -Double.infinity, Double.nan, -0.0)
print(2.5.rounded(), 3.5.rounded(), (-2.5).rounded(), 2.5.rounded(.toNearestOrEven), 2.1.rounded(.up), 2.9.rounded(.down), (-2.9).rounded(.towardZero))
print(Double.pi, 4.0.squareRoot(), abs(-3), max(1, 2, 3), min(2.5, 1), Double(7), Float(0.1), Double(Float(0.1)), 3.0.isZero, Double.nan == .nan, (1.0).nextUp)
print(12.leadingZeroBitCount, 12.trailingZeroBitCount, 255.nonzeroBitCount, 0x1234.byteSwapped, (10).signum(), (-4).magnitude, UInt8(250) &+ 10)
print(String(255, radix: 2), String(255, radix: 16, uppercase: true), "\(1_000_000)", 0b101, 0o17, 1.5e3)
print(1 < 2 && 2 < 3, !true || false, (1, "a") < (1, "b"), (2, 0) == (2, 0), "a" < "b", [1, 2] == [1, 2], [1, 2].lexicographicallyPrecedes([1, 3]))
let big: UInt64 = 0xFFFF_FFFF_FFFF_FFFF; print(big, big >> 60, Int64(truncatingIfNeeded: big), big.multipliedFullWidth(by: 3))
let x: Double = 3; let i: CGFloatish = 2; print(x * i); typealias CGFloatish = Double
print((1...5).reduce(1, *), stride(from: 0, to: 1, by: 0.25).map { $0 }, stride(from: 10, through: 0, by: -5).map { $0 }, (1...3).contains(2), (1..<10).clamped(to: 3..<20))
var h1 = Hasher(); h1.combine(1); var h2 = Hasher(); h2.combine(1); print(h1.finalize() == h2.finalize(), 1.hashValue == 1.hashValue)
print([3, 1, 2].description, "a\tb".debugDescription, "\u{1F600}".unicodeScalars.map { $0.value }, "\u{7}".debugDescription)
print(Int.random(in: 3...3), [1].randomElement()!, Bool.random() || true, (0..<5).shuffled().sorted())
print(MemoryLayout<Int>.size, MemoryLayout<A>.stride, MemoryLayout<Int8?>.size, MemoryLayout<(Int8, Int)>.stride, MemoryLayout<K>.size, MemoryLayout<E>.size)
print("\(A.self) \(Int?.self) \([String: [Int]].self) \((Int, String).self) \(((Int) -> Void).self) \(Any.self) \((any Error).self)")
