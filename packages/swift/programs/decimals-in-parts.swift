// What a `Decimal` is made of, and what is said of one that isn't a number.
import Foundation

func parts() {
    for text in ["0", "1", "10", "-123456789012345678901234567890.5", "65536", "1.50"] {
        let d = Decimal(string: text)!
        print(d, d._mantissa, d._exponent, d._length, d._isNegative, d.floatingPointClass, d.significand, d.magnitude)
        let m = d._mantissa
        print(Decimal(_exponent: d._exponent, _length: d._length, _isNegative: 0, _isCompact: 0, _reserved: 0, _mantissa: m))
    }
    print(Decimal(_exponent: -1, _length: 1, _isNegative: 1, _isCompact: 1, _reserved: 0, _mantissa: (7, 9, 0, 0, 0, 0, 0, 0)))
    print(Decimal(_exponent: 0, _length: 0, _isNegative: 1, _isCompact: 0, _reserved: 0, _mantissa: (0, 0, 0, 0, 0, 0, 0, 0)))
    for n in [Decimal.nan, Decimal(Double.nan), Decimal.nan.magnitude] {
        print(n.isNaN, n.isZero, n.isFinite, n.isNormal, n.sign, n.exponent, n._length, n._isNegative, n.floatingPointClass, n.magnitude.isNaN, n.significand.isNaN, (-n).isNaN)
    }
    print(Decimal.zero.floatingPointClass, (-Decimal.zero).sign, Decimal(-3).floatingPointClass)
}
parts()
