// Whole numbers of any size, as a program writes them.
struct Large: ExpressibleByIntegerLiteral {
    var words: [UInt], sign: Int, bits: Int, said: String
    init(integerLiteral n: StaticBigInt) {
        (words, sign, bits, said) = ((0...(n.bitWidth - 1) / 64).map { n[$0] }, n.signum(), n.bitWidth, n.debugDescription)
    }
}
func show(_ x: Large) { print(x.words.map { String($0, radix: 16) }, x.sign, x.bits, x.said) }
func writeLargeNumbers() {
    show(0)
    show(1)
    show(-1)
    show(255)
    show(-128)
    show(-129)
    show(9_223_372_036_854_775_807)
    show(9_223_372_036_854_775_808)
    show(-9_223_372_036_854_775_808)
    show(18_446_744_073_709_551_616)
    show(0x0001_0203_0405_0607_0809_0A0B_0C0D_0E0F_1011_1213_14)
    show(-0x1_0000_0000_0000_0000_0000_0000_0000_0000)
    show(340_282_366_920_938_463_463_374_607_431_768_211_456_000)
    let n: StaticBigInt = -5
    print(n[0] == UInt(bitPattern: -5), n[1] == .max, n[7] == .max, (+n).signum())
    let m: StaticBigInt = 0b101
    print(m[0], m[1], m.bitWidth, MemoryLayout<StaticBigInt>.size > 0)
}
writeLargeNumbers()
