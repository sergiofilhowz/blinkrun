// Capitals, folding, searching and ordering where a language has its own way with them, and decimals that go wrong: as an iPhone has it.
import Foundation

let places = ["en_US", "tr_TR", "lt_LT", "el_GR", "nl_NL", "hy_AM", ""].map { Locale(identifier: $0) }
func each(_ name: String, _ texts: [String], _ f: (String, Locale?) -> String) {
    print("==", name)
    for t in texts {
        let none = f(t, nil)
        print(t, "|", none, terminator: "")
        for p in places { let g = f(t, p); if g != none { print(" |", p.identifier.isEmpty ? "root" : p.identifier, g, terminator: "") } }
        print()
    }
}
let texts = ["istanbul ISTANBUL İstanbul ıstanbul", "ijsland IJSLAND bijou", "ὀδυσσεύς ὈΔΥΣΣΕΎΣ", "ο γάιδαρος ή το φεγγάρι", "αΐ μαΐου", "և Երևան", "Ì į\u{307}", "3rd foo_bar x2y don't", "ǆ ǅ Ǆ straße"]
each("upper", texts) { $0.uppercased(with: $1) }
each("lower", texts) { $0.lowercased(with: $1) }
each("title", texts) { $0.capitalized(with: $1) }
each("case", texts) { $0.folding(options: .caseInsensitive, locale: $1) }
each("case and marks", texts) { $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: $1) }
print(texts.map { $0.lowercased() + "; " + $0.capitalized })
print(texts.map { ($0 as NSString).lowercased + "; " + ($0 as NSString).capitalized })
let core = NSMutableString(string: "ὀδυσσεύς istanbul")
CFStringUppercase(core as CFMutableString, places[1] as CFLocale); print(core)

print("== searching")
for (a, b) in [("Istanbul", "istanbul"), ("İSTANBUL", "istanbul"), ("ISPARTA", "ısparta"), ("ı", "I"), ("i", "İ")] {
    print(b, "in", a, [String.CompareOptions.caseInsensitive, [.caseInsensitive, .diacriticInsensitive]].map { o in [nil, places[1]].map { a.range(of: b, options: o, range: nil, locale: $0) != nil } })
}
print("I".compare("ı", options: .caseInsensitive, range: nil, locale: places[1]).rawValue, "ß".compare("ss", options: .caseInsensitive, range: nil, locale: places[1]).rawValue, "２".compare("10", options: .numeric).rawValue, "２".compare("2", options: .numeric).rawValue)

print("== decimals")
let quiet = NSDecimalNumberHandler(roundingMode: .bankers, scale: 2, raiseOnExactness: false, raiseOnOverflow: false, raiseOnUnderflow: false, raiseOnDivideByZero: false)
print(NSDecimalNumber.one.dividing(by: .zero, withBehavior: quiet), NSDecimalNumber(string: "1").dividing(by: 8, withBehavior: quiet), NSDecimalNumber(string: "2").dividing(by: 3, withBehavior: nil))
final class Asked: NSObject, NSDecimalNumberBehaviors {
    func roundingMode() -> NSDecimalNumber.RoundingMode { .down }
    func scale() -> Int16 { 1 }
    func exceptionDuringOperation(_ op: Selector, error: NSDecimalNumber.CalculationError, leftOperand a: NSDecimalNumber, rightOperand b: NSDecimalNumber?) -> NSDecimalNumber? { print("asked", NSStringFromSelector(op), error.rawValue, a, b ?? "nothing"); return 42 }
}
NSDecimalNumber.defaultBehavior = Asked()
print(NSDecimalNumber(string: "1").dividing(by: .zero), NSDecimalNumber(string: "2").dividing(by: 3))
var x = Decimal(string: "1e127")!, y = Decimal(string: "1e-127")!, z = Decimal()
print(NSDecimalMultiply(&z, &x, &x, .plain).rawValue, z, NSDecimalMultiply(&z, &y, &y, .plain).rawValue, z, NSDecimalDivide(&z, &x, &y, .plain).rawValue, z)
var v = Decimal(string: "-1234567.891")!
print(NSDecimalString(&v, Locale(identifier: "de_DE")), (1234.5 as NSNumber).description(withLocale: Locale(identifier: "ar_EG")))

print("== what can't be read")
let n = NumberFormatter(); n.locale = places[0]; n.numberStyle = .decimal; n.minimum = 5; n.maximum = 10
for s in ["7", "4", "11", "abc", ""] { var o: AnyObject?, e: NSString?; print(s, n.getObjectValue(&o, for: s, errorDescription: &e), o ?? "nothing", e ?? "no fault") }
