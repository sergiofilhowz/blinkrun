import Foundation
let d = -9999999991999999999999999.88888883433343439438493483483943948341
print(d)
let n = NSNumber(value: d)
print(n, n.stringValue, n.description, NSNumber(value: 1e22), NSNumber(value: 1.5e300), NSNumber(value: 0.1), NSNumber(value: 1e16), NSNumber(value: 123456789012345678.0), NSNumber(value: 5e-324), NSNumber(value: 1.0/3))
let m = NSNumber(value: -9.999999991999999e+24)
print(m, NSNumber(value: Float(0.1)), NSNumber(value: Float(1)/3), NSNumber(value: 2.2250738585072014e-308), NSNumber(value: 9.999999999999999e22), NSNumber(value: 4.35), NSNumber(value: 1.7976931348623157e308), NSNumber(value: 0.30000000000000004), NSNumber(value: 123456.789e10))
print(Decimal(string: "-9999999991999999999999999.88888883433343439438493483483943948341")!, NSDecimalNumber(string: "-9999999991999999999999999.8888888343334").stringValue)
