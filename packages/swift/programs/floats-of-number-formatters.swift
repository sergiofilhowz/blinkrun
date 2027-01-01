import Foundation
let en = Locale(identifier: "en_US")
for x in [Float(0.1), .pi, 16777216, 123456.789, .greatestFiniteMagnitude, 9.2e18, 9.3e18, -33554434, 8388608.5] {
  print(x.formatted(.number.locale(en).precision(.significantDigits(1...17))), x.formatted(.number.locale(en)), Double(x).formatted(.number.locale(en).precision(.significantDigits(1...17))))
  let g = NumberFormatter(); g.locale = en; g.numberStyle = .decimal; g.maximumFractionDigits = 20; print(g.string(from: NSNumber(value: x))!, g.string(from: NSNumber(value: Double(x)))!)
}
print(Float(0.1).formatted(.percent.locale(en)), Float(0.35).formatted(.currency(code: "USD").locale(en)))
for x in [Double(16777217), 1234567890123456789, 1e17, 0.1 + 0.2, 1.0 / 3, 123456789.123456789] { let g = NumberFormatter(); g.locale = en; g.numberStyle = .decimal; g.maximumFractionDigits = 20; print(g.string(from: NSNumber(value: x))!) }
