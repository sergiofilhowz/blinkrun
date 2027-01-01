import Foundation
let en = Locale(identifier: "en_US")
let g = NumberFormatter(); g.locale = en; g.numberStyle = .decimal; g.maximumFractionDigits = 20
for x in [Float(1.23456789e9), 1.23456789e10, 1.23456789e12, 1.23456789e14, 1.23456789e15, 1.23456789e16, 1.23456789e17, 1.23456789e18, 1.23456789e19] { print("f", g.string(from: NSNumber(value: x))!) }
for x in [1.23456789012345678e9, 1.23456789012345678e14, 1.23456789012345678e15, 1.23456789012345678e16, 1.23456789012345678e18, 1.23456789012345678e19, 12345678901234567, 0.12345678901234567, 1.5e-7, 2.675, 1.005, 9007199254740993, 999999999999999.9, 99999999999999.95, 0.99999999999999999, 4.35] { print("d", g.string(from: NSNumber(value: x))!) }
g.maximumFractionDigits = 2
for x in [2.675, 1.005, 0.125, 0.375, 1.115, 4.35, 8.345, 0.285, 1.0049999999999999] { print(x, g.string(from: NSNumber(value: x))!, terminator: " "); g.roundingMode = .halfUp; print(g.string(from: NSNumber(value: x))!); g.roundingMode = .halfEven }
for x in [Float(2.675), 1.005, 0.1, 4.35] { print(g.string(from: NSNumber(value: x))!) }
let s = NumberFormatter(); s.locale = en; s.numberStyle = .decimal; s.usesSignificantDigits = true; s.maximumSignificantDigits = 17; print(s.string(for: 0.1 + 0.2)!, s.string(for: 1.0 / 3)!, s.string(for: 1234567890123456789)!)
let p = NumberFormatter(); p.locale = en; p.numberStyle = .percent; p.maximumFractionDigits = 20; print(p.string(for: 0.1 + 0.2)!, p.string(for: 0.07)!, p.string(for: 1.1)!, p.string(for: 0.285)!)
let c = NumberFormatter(); c.locale = en; c.numberStyle = .currency; print(c.string(for: 1.005)!, c.string(for: 1234567.895)!, c.string(for: 2.675)!)
let n = NumberFormatter(); n.locale = en; n.maximumFractionDigits = 20; print(n.string(for: 0.1 + 0.2)!, n.string(for: 1e21)!, n.string(for: 1.23456789012345678e19)!)
let m = NumberFormatter(); m.locale = en; m.multiplier = 3; m.maximumFractionDigits = 20; print(m.string(for: 1.0 / 3)!, m.string(for: 0.1)!)
