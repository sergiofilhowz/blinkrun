// What `.attributed` of the format styles says of each piece of its text. All of it was compared with an iPhone's.
import Foundation

typealias Scope = AttributeScopes.FoundationAttributes
func told(_ s: AttributedString) -> String {
    s.runs.map { r in
        var all: [String] = []
        if let x = r[Scope.NumberFormatAttributes.NumberPartAttribute.self] { all.append("\(x)") }
        if let x = r[Scope.NumberFormatAttributes.SymbolAttribute.self] { all.append("\(x)") }
        if let x = r[Scope.DateFieldAttribute.self] { all.append("\(x)") }
        if let x = r[Scope.DurationFieldAttribute.self] { all.append("\(x)") }
        if let x = r[Scope.MeasurementAttribute.self] { all.append("\(x)") }
        if let x = r[Scope.ByteCountAttribute.self] { all.append(x == .value ? "value" : x == .actualByteCount ? "exact" : x == .spelledOutValue ? "spelled" : "unit") }
        if let x = r[Scope.PersonNameComponentAttribute.self] { all.append("\(x)") }
        return "[\(s[r.range].characters.map(String.init).joined())]\(all.joined(separator: "+"))"
    }.joined()
}
let day = Date(timeIntervalSince1970: 1_709_645_045.25), zone = TimeZone(identifier: "America/New_York")!
for l in ["en_US", "fr_FR", "ar_EG"].map(Locale.init(identifier:)) {
    print("==", l.identifier)
    print(told((-1234.5).formatted(.number.locale(l).attributed)))
    print(told((-1234.5).formatted(.currency(code: "EUR").locale(l).attributed)))
    print(told((-1234.5).formatted(.currency(code: "EUR").presentation(.fullName).locale(l).attributed)))
    print(told(0.12.formatted(.percent.locale(l).attributed)))
    print(told(Decimal(string: "-1234.50")!.formatted(.currency(code: "USD").locale(l).attributed)))
    print(told(day.formatted(Date.FormatStyle(date: .complete, time: .standard, locale: l, timeZone: zone).attributedStyle)))
    print(told(Duration.seconds(93784).formatted(.time(pattern: .hourMinuteSecond).locale(l).attributed)))
    print(told(Duration.seconds(93784).formatted(.units(allowed: [.days, .hours], width: .wide).locale(l).attributed)))
    print(told(Measurement(value: -2, unit: UnitLength.meters).formatted(.measurement(width: .wide, usage: .asProvided).locale(l).attributed)))
    print(told(Measurement(value: 1.83, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .personHeight).locale(l).attributed)))
    print(told(Int64(0).formatted(.byteCount(style: .file).locale(l).attributed)))
    print(told(Int64(1_234_567).formatted(.byteCount(style: .file, includesActualByteCount: true).locale(l).attributed)))
    var n = PersonNameComponents(); (n.givenName, n.familyName, n.nameSuffix) = ("Ana", "Souza", "Jr.")
    print(told(n.formatted(.name(style: .long).locale(l).attributed)), told(n.formatted(.name(style: .abbreviated).locale(l).attributed)))
}

// It is changed as any text is, and it can be written and read again.
var s = day.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, locale: Locale(identifier: "en_US"), timeZone: zone).attributedStyle)
s.replaceAttributes(AttributeContainer().dateField(.hour), with: AttributeContainer().languageIdentifier("fr"))
for r in s.runs where r.languageIdentifier != nil { print(String(s[r.range].characters), r.languageIdentifier!, r.dateField as Any) }
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
let written = try e.encode((-1.5).formatted(.currency(code: "EUR").locale(Locale(identifier: "en_US")).attributed))
print(String(decoding: written, as: UTF8.self))
print(told(try JSONDecoder().decode(AttributedString.self, from: written)))
