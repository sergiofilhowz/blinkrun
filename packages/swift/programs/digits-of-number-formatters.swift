import Foundation
let en = Locale(identifier: "en_US")
let g = NumberFormatter(); g.locale = en; g.numberStyle = .decimal; g.maximumFractionDigits = 20
func seven(_ x: Float) -> Bool { g.string(from: NSNumber(value: x))!.filter { $0.isNumber }.reversed().drop { $0 == "0" }.count <= 7 }
var lo = Float(1.23456789e16), hi = Float(1.23456789e17)
while lo.nextUp < hi { let m = (lo + hi) / 2; if m == lo || m == hi { break }; if seven(m) { lo = m } else { hi = m } }
print(lo, hi, Double(lo), Double(hi))
for x in [Float(1234567.5), 1234567.25, 12345678, 99999990, 0.5, 1e-5, 1.5e-10, 1234567.125, 123456.5, 2.5, 1048576.5] { print(x, g.string(from: NSNumber(value: x))!) }
let s = NumberFormatter(); s.locale = en; s.numberStyle = .decimal; s.usesSignificantDigits = true; s.maximumSignificantDigits = 20
for x in [Float(0.1), 16777216, 1234567.5, 2.5e10, 3.4e38, 123456789, 1.23456789e17] { print(x, s.string(from: NSNumber(value: x))!) }
for m in 14...18 { s.maximumSignificantDigits = m; print(m, s.string(from: 0.30000000000000004)!, s.string(from: 1234567.8912345678)!, s.string(from: NSNumber(value: 1e22 / 3))!) }
g.multiplier = 1; print(g.string(from: NSNumber(value: 0.1 + 0.2))!); g.multiplier = nil
g.roundingMode = .down; print(g.string(from: NSNumber(value: 0.1 + 0.2))!, g.string(from: NSNumber(value: 1234567890123456789.0))!, g.string(from: NSNumber(value: 1.99999999999999999))!, g.string(from: NSNumber(value: 1.9999999999999998))!)
g.roundingMode = .up; print(g.string(from: NSNumber(value: 0.1 + 0.2))!, g.string(from: NSNumber(value: 1234567890123456789.0))!, g.string(from: NSNumber(value: 1.0000000000000002))!)
g.roundingMode = .ceiling; print(g.string(from: NSNumber(value: 0.1 + 0.2))!); g.maximumFractionDigits = 2; print(g.string(from: NSNumber(value: 0.1 + 0.2))!, g.string(from: NSNumber(value: 0.3))!)
g.roundingMode = .halfEven; g.maximumFractionDigits = 0; print(g.string(from: NSNumber(value: 0.49999999999999994))!, g.string(from: NSNumber(value: 2.5000000000000004))!, g.string(from: NSNumber(value: 2.50000000000001))!)
