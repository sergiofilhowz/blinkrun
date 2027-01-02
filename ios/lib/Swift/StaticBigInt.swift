// A whole number of any size, as it is written in a program

@frozen struct StaticBigInt: ExpressibleByIntegerLiteral, _ExpressibleByBuiltinIntegerLiteral, CustomDebugStringConvertible, Sendable {
    // Its words, the lowest first, and how many bits it needs, with one for the sign
    let _at: Int
    let bitWidth: Int
    init(integerLiteral value: StaticBigInt) { self = value }
    /// The `i`-th word of it. Those above the last one are all of its sign.
    subscript(i: Int) -> UInt {
        precondition(i >= 0, "Negative word index")
        if i * UInt.bitWidth < bitWidth { return _load(_at + i * 8) }
        return _isNegative ? .max : 0
    }
    private var _isNegative: Bool { return Int(bitPattern: _load(_at + (bitWidth - 1) / 64 * 8) as UInt) < 0 }
    func signum() -> Int { return _isNegative ? -1 : bitWidth == 1 ? 0 : 1 }
    static prefix func + (x: StaticBigInt) -> StaticBigInt { return x }
    var debugDescription: String {
        // How large it is, in hexadecimal
        var digits: [UInt8] = [], carry = _isNegative
        for i in 0...bitWidth / 4 {
            var d = UInt8(truncatingIfNeeded: self[i / 16] >> UInt(i % 16 * 4)) & 15
            if _isNegative {
                d = 15 - d
                if carry { carry = d == 15; d = (d + 1) & 15 }
            }
            digits.append(d < 10 ? 48 + d : 55 + d)
        }
        while digits.count > 1, digits.last == 48 { digits.removeLast() }
        return (_isNegative ? "-0x" : "+0x") + String(decoding: digits.reversed(), as: UTF8.self)
    }
}
