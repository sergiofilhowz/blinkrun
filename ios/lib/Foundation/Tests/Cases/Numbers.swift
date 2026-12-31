// NumberFormatter, NSNumber, Decimal and their kin.
let us = Locale(identifier: "en_US")
let places = ["en_US", "pt_BR", "en_GB", "de_DE", "fr_FR", "ja_JP", "es_ES", "en_US_POSIX", "en_IN", "de_CH"]
let some: [NSNumber] = [0, 1, -1, 5, 0.5, 1.5, 2.5, -0.5, 0.05, 1234.5678, -1234.5678, 1234567, 12345678.9, 0.000123, 1e15, 1e20, -0.0, 99.995, 0.005, 42]
topic = "style "
let styles: [NumberFormatter.Style] = [.none, .decimal, .currency, .percent, .scientific, .currencyISOCode, .currencyPlural, .currencyAccounting]
for l in places { for st in styles {
    let f = NumberFormatter(); f.locale = Locale(identifier: l); f.numberStyle = st
    say("\(l) \(st.rawValue)", some.filter { st != .currencyPlural || $0.doubleValue < 1e18 }.map { f.string(from: $0) ?? "nil" })
} }
topic = "words "
let w = NumberFormatter(); w.locale = us; w.numberStyle = .spellOut
for n in [0, 1, 13, 20, 21, 99, 100, 101, 110, 999, 1000, 1001, 12_345, 100_000, 1_000_000, 1_234_567_890, -5, -1200] { say("\(n)", w.string(from: NSNumber(value: n))) }
let o = NumberFormatter(); o.locale = us; o.numberStyle = .ordinal
say("ordinals", [0, 1, 2, 3, 4, 11, 12, 13, 21, 22, 23, 101, 111, 112, 1001, 12345, -1].map { o.string(from: NSNumber(value: $0)) ?? "nil" })
topic = "what a style has "
for st in styles where st != .currencyPlural {
    let f = NumberFormatter(); f.locale = us; f.numberStyle = st
    say("\(st.rawValue) digits", [f.minimumIntegerDigits, f.maximumIntegerDigits, f.minimumFractionDigits, f.maximumFractionDigits, f.minimumSignificantDigits, f.maximumSignificantDigits, f.groupingSize, f.secondaryGroupingSize])
    say("\(st.rawValue) flags", [f.usesGroupingSeparator, f.usesSignificantDigits, f.alwaysShowsDecimalSeparator, f.isLenient, f.allowsFloats, f.generatesDecimalNumbers])
    say("\(st.rawValue) signs", [f.decimalSeparator, f.groupingSeparator, f.currencySymbol, f.currencyCode, f.percentSymbol, f.minusSign, f.plusSign, f.exponentSymbol, f.positivePrefix, f.positiveSuffix, f.negativePrefix, f.negativeSuffix, f.notANumberSymbol, f.positiveInfinitySymbol, f.negativeInfinitySymbol, f.perMillSymbol, f.currencyGroupingSeparator, f.currencyDecimalSeparator, f.internationalCurrencySymbol])
    say("\(st.rawValue) formats", [f.positiveFormat, f.negativeFormat])
    say("\(st.rawValue) more", [f.multiplier as Any, f.roundingMode.rawValue, f.formatWidth, f.paddingCharacter as Any, f.minimum as Any, f.maximum as Any, f.zeroSymbol as Any, f.nilSymbol])
}
topic = "said "
func with(_ name: String, _ st: NumberFormatter.Style = .decimal, _ f: (NumberFormatter) -> Void) {
    let n = NumberFormatter(); n.locale = us; n.numberStyle = st; f(n)
    say(name, some.map { n.string(from: $0) ?? "nil" })
}
with("2 places") { $0.minimumFractionDigits = 2; $0.maximumFractionDigits = 2 }
with("at most 1") { $0.maximumFractionDigits = 1 }
with("at most 0") { $0.maximumFractionDigits = 0 }
with("at least 1") { $0.minimumFractionDigits = 1 }
with("at least 4") { $0.minimumFractionDigits = 4 }
with("3 whole") { $0.minimumIntegerDigits = 3 }
with("at most 2 whole") { $0.maximumIntegerDigits = 2 }
with("no whole") { $0.minimumIntegerDigits = 0 }
with("none 2 places", .none) { $0.minimumFractionDigits = 2; $0.maximumFractionDigits = 2 }
with("none at most 2", .none) { $0.maximumFractionDigits = 2 }
with("none 1 whole", .none) { $0.minimumIntegerDigits = 1; $0.maximumFractionDigits = 1 }
with("none grouped", .none) { $0.usesGroupingSeparator = true; $0.groupingSize = 3 }
with("significant") { $0.usesSignificantDigits = true }
with("significant 3") { $0.maximumSignificantDigits = 3 }
with("significant 4 to 6") { $0.minimumSignificantDigits = 4; $0.maximumSignificantDigits = 6 }
with("no groups") { $0.usesGroupingSeparator = false }
with("groups of 4") { $0.groupingSize = 4 }
with("groups of 3 and 2") { $0.secondaryGroupingSize = 2 }
with("other signs") { $0.groupingSeparator = "_"; $0.decimalSeparator = "·"; $0.minusSign = "~" }
with("around") { $0.positivePrefix = "+"; $0.positiveSuffix = " kg"; $0.negativePrefix = "minus "; $0.negativeSuffix = "" }
with("always a point") { $0.alwaysShowsDecimalSeparator = true }
with("nothing") { $0.zeroSymbol = "nothing" }
with("times 10") { $0.multiplier = 10 }
with("step 0.25") { $0.roundingIncrement = 0.25 }
with("step 5") { $0.roundingIncrement = 5 }
with("wide") { $0.formatWidth = 12; $0.paddingCharacter = "*" }
with("wide after") { $0.formatWidth = 12; $0.paddingCharacter = "*"; $0.paddingPosition = .afterSuffix }
with("wide after the sign") { $0.formatWidth = 12; $0.paddingCharacter = "*"; $0.paddingPosition = .afterPrefix }
for (i, m) in [NumberFormatter.RoundingMode.ceiling, .floor, .down, .up, .halfEven, .halfDown, .halfUp].enumerated() { with("rounding \(i)") { $0.roundingMode = m; $0.maximumFractionDigits = 0 }; with("rounding \(i) 2") { $0.roundingMode = m; $0.maximumFractionDigits = 2 } }
with("euros", .currency) { $0.currencyCode = "EUR" }
with("yen", .currency) { $0.currencyCode = "JPY" }
with("reais in words", .currencyPlural) { $0.currencyCode = "BRL" }
with("own sign", .currency) { $0.currencySymbol = "¤¤" }
with("no sign", .currency) { $0.currencySymbol = "" }
with("whole dollars", .currency) { $0.maximumFractionDigits = 0 }
with("percent 1", .percent) { $0.maximumFractionDigits = 1 }
with("percent times 1", .percent) { $0.multiplier = 1 }
with("scientific 2", .scientific) { $0.maximumFractionDigits = 2 }
with("scientific small e", .scientific) { $0.exponentSymbol = "e" }
for p in ["0", "#", "#.##", "0.00", "#,##0.00", "#,##0.00;(#,##0.00)", "000", "0.0#", "$#,##0.00", "#,##0%", "0.###E0", "00.00E00", "##0.#####E0", "@@@", "@@##", "#,##,##0", "¤#,##0", "¤¤ #,##0", "'#'0", "0 'o''clock'", "+0;-0", "0.0 kg"] { with("format \(p)", .none) { $0.positiveFormat = p }; with("both \(p)", .none) { $0.format = p } }
do {
    let f = NumberFormatter(); f.locale = us; f.numberStyle = .decimal
    say("not a number", [f.string(from: NSNumber(value: Double.nan)), f.string(from: NSNumber(value: Double.infinity)), f.string(from: NSNumber(value: -Double.infinity)), f.string(for: "5"), f.string(for: 5), f.string(for: 2.5), f.string(for: Decimal(string: "12345.678")), f.string(for: true)])
    say("static", [NumberFormatter.localizedString(from: 1234.5, number: .decimal), NumberFormatter.localizedString(from: 0.5, number: .percent)])
    let c = f.copy() as! NumberFormatter; c.maximumFractionDigits = 0; say("copy", [f.string(from: 1.5), c.string(from: 1.5)])
}
topic = "NSNumber "
let all: [NSNumber] = [NSNumber(value: true), NSNumber(value: false), 0, 1, -1, 300, 1.5, -2.75, 0.1, 1e100, 1e-7, 123456789.125, NSNumber(value: Float(0.1)), NSNumber(value: Float(3.5)), NSNumber(value: Int8(-5)), NSNumber(value: UInt8(200)), NSNumber(value: Int16(-300)), NSNumber(value: UInt16(60000)), NSNumber(value: UInt32.max), NSNumber(value: Int.max), NSNumber(value: Int.min), NSNumber(value: UInt64.max), NSNumber(value: 3.0), NSNumber(value: 1e16), NSNumber(value: 1e21)]
for n in all {
    say("\(n) text", [n.stringValue, n.description, n.description(withLocale: Locale(identifier: "pt_BR")), String(cString: n.objCType)])
    say("\(n) values", n.boolValue)
    say("\(n) ints", [n.int8Value.description, n.uint8Value.description, n.int16Value.description, n.uint16Value.description, n.int32Value.description, n.uint32Value.description] + (abs(n.doubleValue) < 9e18 ? [n.int64Value.description, n.uint64Value.description, n.intValue.description] : []))
    say("\(n) reals", [n.doubleValue.description, n.floatValue.description, n.decimalValue.description])
    say("\(n) as", [n as? Int as Any, n as? Double as Any, n as? Bool as Any, n as? Float as Any, n as? UInt8 as Any, n as? Int64 as Any, n as? CGFloat as Any])
}
say("equal", [NSNumber(value: 1) == NSNumber(value: 1.0), NSNumber(value: true) == NSNumber(value: 1), NSNumber(value: 1).isEqual(to: NSNumber(value: 1.0)), NSNumber(value: 1).hash == NSNumber(value: 1.0).hash, NSNumber(value: 2).compare(3) == .orderedAscending, NSNumber(value: 2.5).compare(2) == .orderedDescending, NSNumber(value: 0.1) == NSNumber(value: Float(0.1))])
say("as Any", ["\(5 as Any as? NSNumber as Any)", "\(NSNumber(value: 5) as Any as? Int as Any)", "\(NSNumber(value: 5.5) as Any as? Int as Any)", "\(NSNumber(value: 1) as Any as? Bool as Any)", "\(NSNumber(value: 2) as Any as? Bool as Any)", "\(true as Any as? Int as Any)", "\(true as Any as? NSNumber as Any)", "\(NSNumber(value: true) as Any as? Int as Any)", "\(5 as Any as? Double as Any)"])
topic = "Decimal "
let ds = ["0", "1", "-1", "0.1", "0.2", "1.005", "123456789.123456789", "-0.00001", "99999999999999999999999999999999999999", "1e20", "1e-20", "3", "7", "2.50", "1e127", "-12.5"].map { Decimal(string: $0)! }
for a in ds {
    say("\(a)", ["\(a.isZero)", "\(a.isSignMinus)", "\(a.exponent)", "\(a.significand)", "\(a.magnitude)", "\((a as NSDecimalNumber).doubleValue)", "\((a as NSDecimalNumber).intValue)", "\((a as NSDecimalNumber).stringValue)", "\(-a)", "\(a.isFinite)", "\(a.isNaN)", "\(a.sign == .minus)"])
    for b in ds {
        var s = a + b; say("\(a) + \(b)", s); s = a - b; say("\(a) - \(b)", s); s = a * b; say("\(a) * \(b)", s)
        if !b.isZero { say("\(a) / \(b)", a / b) }
        say("\(a) < \(b)", [a < b, a == b, a > b])
    }
    for n in [0, 1, 2, 5, -2] { for (i, m) in [Decimal.RoundingMode.plain, .down, .up, .bankers].enumerated() { var x = a, r = Decimal(); NSDecimalRound(&r, &x, n, m); say("\(a) round \(n) \(i)", r) } }
}
say("from", [Decimal(5), Decimal(0.1), Decimal(1.0 / 3), Decimal(1e30), Decimal(-2.5), Decimal(UInt64.max), Decimal(Int.min), Decimal(123.456), Decimal(1e-10), Decimal(4.35), Decimal(100.0)])
say("literals", [1.1 as Decimal, 0.3 as Decimal, 5 as Decimal, -1.25 as Decimal, 123456789012345678 as Decimal])
say("power", [pow(Decimal(2), 10), pow(Decimal(string: "1.1")!, 5), pow(Decimal(10), -3), pow(Decimal(0), 0), pow(Decimal(-3), 3)])
say("ulp", [Decimal(5).ulp, Decimal(string: "0.25")!.ulp, Decimal(5).nextUp, Decimal(5).nextDown])
say("const", [Decimal.pi, Decimal.greatestFiniteMagnitude, Decimal.leastNonzeroMagnitude, Decimal.leastNormalMagnitude, Decimal.leastFiniteMagnitude, Decimal.nan, Decimal.zero])
say("sort", ds.sorted().map { "\($0)" })
say("hash", Set([Decimal(string: "1.0")!, Decimal(1), Decimal(string: "1.00")!]).count)
do {
    let a = NSDecimalNumber(string: "10.25"), b = NSDecimalNumber(string: "3")
    say("numbers", [a.adding(b), a.subtracting(b), a.multiplying(by: b), a.dividing(by: b), a.raising(toPower: 3), a.multiplying(byPowerOf10: -2), .one, .zero, .notANumber, .maximum, .minimum])
    let h = NSDecimalNumberHandler(roundingMode: .bankers, scale: 1, raiseOnExactness: false, raiseOnOverflow: false, raiseOnUnderflow: false, raiseOnDivideByZero: false)
    say("rounded", [a.rounding(accordingToBehavior: h), a.adding(b, withBehavior: h), a.compare(b) == .orderedDescending])
    say("numbers read", [NSDecimalNumber(string: "abc"), NSDecimalNumber(string: "1.5e3"), NSDecimalNumber(string: "1,5", locale: Locale(identifier: "pt_BR")), NSDecimalNumber(value: 0.1), NSDecimalNumber(mantissa: 1234, exponent: -2, isNegative: true), a.description(withLocale: Locale(identifier: "pt_BR"))])
    say("encoded", String(data: try! JSONEncoder().encode([Decimal(string: "1.10")!, Decimal(string: "12345678901234567890.5")!]), encoding: .utf8))
}
topic = "numbers in text "
say("formats", [String(format: "%@ %@", NSNumber(value: 5), NSNumber(value: 2.5)), String(format: "%d", 5), String(format: "%.2f", 2.345), String(describing: NSNumber(value: 1.0)), "\(NSNumber(value: Float(1.1)))"])
topic = "Decimal read "
for s in ["-$5", " ", "", "-", "+", "-∞", "- 5", "abc", "$5", "5", "5abc", ".", "-.", ".5", "5.", "1e3", "1e", "1e+", "e3", " 5", "5 ", "\t5", "+5", "--5", "1,5", "1.5.5", "0x10", "1e400", "1e-400", "1e127", "1e128", "1e-128", "1e-129", "٣", "NaN", "nan", "inf", "-0", "0.000", "1_000", "12345678901234567890123456789012345678901234567890", "0.12345678901234567890123456789012345678901234567890", "340282366920938463463374607431768211455", "340282366920938463463374607431768211456"] {
    say(s, [Decimal(string: s).map { "\($0)" } ?? "nil", Decimal(string: s, locale: Locale(identifier: "pt_BR")).map { "\($0)" } ?? "nil", "\(NSDecimalNumber(string: s))", "\(NSDecimalNumber(string: s, locale: Locale(identifier: "pt_BR")))"])
}
topic = "of a language "
for v in [1e15, 1e16, 9.9e16, 1e18, 0.1 + 0.2, 1.0 / 3, 1e-5, 0.00012345, 1.5e30, -1e17, 1e6, -0.0, 100.25, 1234567.891234567] { say("\(v)", [NSNumber(value: v).description(withLocale: Locale(identifier: "pt_BR")), "\(NSNumber(value: v).decimalValue)", String(format: "%.16g|%g|%.3f|%e|%.17g", locale: Locale(identifier: "pt_BR"), v, v, v, v, v)]) }
for l in ["en_US", "pt_BR", "de_CH", "en_IN", "en_US_POSIX"] {
    let l = Locale(identifier: l)
    say("whole \(l)", String(format: "%d|%5d|%05d|%.5d|%-8d|% d|%08d|%u|%ld", locale: l, 1234, 1234, -5, 1234, 1234, 1234, -1234, 1234, 12345678))
    say("reals \(l)", String(format: "%.2f|%8.2f|%08.2f|%-10.2f|%+.2f|% .1f|%f|%.0f", locale: l, 1234.567, 1234.567, 1234.567, 1234.567, 1234.567, 1234.567, 1234.567, 1234.567))
    say("others \(l)", String(format: "%.2e|%E|%.0e|%g|%G|%.3g|%.20f|%a|%@|%@|%x|%o|%.2f|%.2f", locale: l, 1234.567, 1234.567, 1234.567, 0.00001234, 1e30, 1234.567, 0.1, 1.5, 1234 as NSNumber, 12345.678 as NSNumber, 1234, 1234, Double.infinity, -0.001))
    say("rounded \(l)", String(format: "%.1f %.1f %.1f %.0f %.0f %.2f %.3f", locale: l, 0.25, 0.35, 0.05, 0.5, 1.5, 1.005, 2.0005))
}
