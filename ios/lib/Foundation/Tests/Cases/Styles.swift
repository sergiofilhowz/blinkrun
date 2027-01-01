// `formatted` of dates, numbers and lists, and what reads them back.
let past = Date.now
let moments = [731_337_845.123456, 699_346_800, 725_846_399.999, -189_542_429.875].map { Date(timeIntervalSinceReferenceDate: $0) }
let places = ["en_US", "pt_BR", "en_GB", "de_DE", "fr_FR", "ja_JP", "es_ES", "en_US_POSIX", "ru_RU", "zh_Hans_CN"], utc = TimeZone(identifier: "UTC")!, york = TimeZone(identifier: "America/New_York")!
typealias Style = Date.FormatStyle
let plain = Style(timeZone: york)
let styles: [(String, Style)] = [
    ("day month", plain.day().month(.abbreviated)), ("clock", plain.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)), ("year", plain.month(.wide).day().year()), ("h", plain.hour()), ("h wide", plain.hour(.defaultDigits(amPM: .wide))), ("h narrow", plain.hour(.defaultDigits(amPM: .narrow))), ("hh", plain.hour(.twoDigits(amPM: .abbreviated))),
    ("h none", plain.hour(.defaultDigits(amPM: .omitted))), ("hm", plain.hour().minute()), ("hms", plain.hour().minute().second()), ("h2ms", plain.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits)), ("ms", plain.minute().second()), ("fraction", plain.minute().second().secondFraction(.fractional(3))), ("ms fraction", plain.second().secondFraction(.milliseconds(5))),
    ("weekday", plain.weekday()), ("weekday wide", plain.weekday(.wide)), ("weekday narrow", plain.weekday(.narrow)), ("weekday short", plain.weekday(.short)), ("weekday one", plain.weekday(.oneDigit)), ("weekday all", plain.weekday(.wide).day().month(.wide).year()), ("weekday time", plain.weekday(.abbreviated).hour().minute()),
    ("month 2", plain.month(.twoDigits)), ("month n", plain.month(.defaultDigits)), ("month narrow", plain.month(.narrow)), ("month year", plain.month(.wide).year()), ("numbers", plain.day(.twoDigits).month(.twoDigits).year(.twoDigits)), ("numbers 4", plain.day(.twoDigits).month(.twoDigits).year(.padded(4))), ("numbers 1", plain.day(.defaultDigits).month(.defaultDigits).year(.defaultDigits)), ("extended", plain.year(.extended())),
    ("quarter", plain.quarter()), ("quarter wide", plain.quarter(.wide).year()), ("quarter one", plain.quarter(.oneDigit)), ("week", plain.week()), ("week month", plain.week(.weekOfMonth)), ("day year", plain.dayOfYear()), ("day year 3", plain.dayOfYear(.threeDigits)), ("ordinal", plain.day(.ordinalOfDayInMonth)), ("era", plain.year().era()), ("era wide", plain.year().era(.wide)),
    ("zone", plain.timeZone()), ("zone long", plain.timeZone(.specificName(.long))), ("zone generic", plain.timeZone(.genericName(.long))), ("zone iso", plain.timeZone(.iso8601(.long))), ("zone iso short", plain.timeZone(.iso8601(.short))), ("zone gmt", plain.timeZone(.localizedGMT(.short))), ("zone gmt long", plain.timeZone(.localizedGMT(.long))), ("zone id", plain.timeZone(.identifier(.long))), ("zone time", plain.hour().minute().timeZone()),
    ("all", plain.year().month().day().hour().minute().second().weekday().timeZone()), ("same twice", plain.hour(.twoDigits(amPM: .omitted)).hour(.defaultDigits(amPM: .wide)))]
for l in places {
    let locale = Locale(identifier: l); topic = "date \(l) "
    for (i, (name, s)) in styles.enumerated() { say(name, s.locale(locale).format(moments[i % 3])) }
    for (i, d) in [Style.DateStyle.omitted, .numeric, .abbreviated, .long, .complete].enumerated() { for (k, t) in [Style.TimeStyle.omitted, .shortened, .standard, .complete].enumerated() where i + k > 0 { say("\(i)\(k)", Style(date: d, time: t, locale: locale, calendar: Calendar(identifier: .gregorian), timeZone: york).format(moments[(i + k) % 3])) } }
    say("plain", moments[0].formatted(Style(locale: locale, timeZone: utc)))
}
topic = "date "
say("of", moments.map { $0.formatted(date: .abbreviated, time: .shortened) }); say("as is", moments.map { $0.formatted() }); say("numeric", moments.map { $0.formatted(date: .numeric, time: .omitted) }); say("time", moments.map { $0.formatted(.dateTime.hour().minute()) })
say("context", [Style(locale: Locale(identifier: "pt_BR"), timeZone: utc, capitalizationContext: .beginningOfSentence).month(.wide).format(moments[0]), Style(locale: Locale(identifier: "pt_BR"), timeZone: utc, capitalizationContext: .standalone).month(.wide).format(moments[0])])
say("equal", [Style().day().month() == Style().month().day(), Style().day() == Style().day(.twoDigits)])
topic = "date read "
for (s, l, f) in [("Mar 5, 2024", "en_US", plain.month().day().year()), ("3/5/2024, 2:07 PM", "en_US", Style(date: .numeric, time: .shortened)), ("3/5/2024, 2:07\u{202F}PM", "en_US", Style(date: .numeric, time: .shortened)), ("5 de março de 2024", "pt_BR", plain.month(.wide).day().year()), ("March 5", "en_US", plain.month(.wide).day()), ("x", "en_US", plain.year()), ("2024", "en_US", plain.year()), ("14:07", "pt_BR", plain.hour().minute()), ("Mar 5, 2024 and more", "en_US", plain.month().day().year())] {
    trying("\(l) \(s)") { say("\(l) \(s)", try Date(s, strategy: f.locale(Locale(identifier: l)).parseStrategy).timeIntervalSinceReferenceDate) }
}
let strategy = Date.ParseStrategy(format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)", locale: Locale(identifier: "en_US_POSIX"), timeZone: utc)
for s in ["2024-03-05 14:07", "2024-03-05", "24-3-5 1:2", "2024-13-05 14:07"] { do { say("own \(s)", try Date(s, strategy: strategy).timeIntervalSinceReferenceDate) } catch { say("own \(s)", ["\((error as NSError).domain)", "\((error as NSError).code)"]) } }
say("verbatim", moments[0].formatted(Date.VerbatimFormatStyle(format: "\(day: .twoDigits)/\(month: .abbreviated)/\(year: .defaultDigits) at \(hour: .defaultDigits(clock: .twelveHour, hourCycle: .oneBased)) \(dayPeriod: .standard(.abbreviated))", locale: Locale(identifier: "en_US"), timeZone: utc, calendar: Calendar(identifier: .gregorian))))
topic = "relative "
// Whole days, months and years from now: what time it is now changes nothing.
func later(_ unit: Calendar.Component, _ n: Int) -> Double { let now = Date(); return Calendar.current.date(byAdding: unit, value: n, to: now)!.timeIntervalSince(now) }
let away: [Double] = [-1, -59, -61, 90, -3600, 7300, -86400, 259200, -604800, later(.month, 2), later(.year, -1), later(.year, 3)]
for l in places.prefix(7) { for (k, u) in [Date.RelativeFormatStyle.UnitsStyle.abbreviated, .narrow, .wide, .spellOut].enumerated() { for (j, p) in [Date.RelativeFormatStyle.Presentation.numeric, .named].enumerated() {
    var s = Date.RelativeFormatStyle(presentation: p, unitsStyle: u, locale: Locale(identifier: l)); s.capitalizationContext = .unknown
    if k == 3 && l != "en_US" { continue }
    say("\(l) \(k)\(j)", away.map { (t: Double) -> String in s.format(Date() + t) })
} } }
topic = "number "
let numbers = [0, 1, -1, 7.5, 1234.5678, -0.004, 1_234_567, 12345678.9, 0.5, 1.5, 2.5, 1e15, 1e21, 0.000012345, 99.995, -1234.5, .infinity, .nan]
let forms: [(String, FloatingPointFormatStyle<Double>)] = [("as is", .number), ("no group", .number.grouping(.never)), ("2", .number.precision(.fractionLength(2))), ("0...1", .number.precision(.fractionLength(0...1))), ("sig 3", .number.precision(.significantDigits(3))), ("sig 2...4", .number.precision(.significantDigits(2...4))), ("int 3", .number.precision(.integerLength(3))), ("int frac", .number.precision(.integerAndFractionLength(integer: 2, fraction: 1))),
    ("sign", .number.sign(strategy: .always())), ("sign no 0", .number.sign(strategy: .always(includingZero: false))), ("sign never", .number.sign(strategy: .never)), ("point", .number.decimalSeparator(strategy: .always)), ("compact", .number.notation(.compactName)), ("compact 1", .number.notation(.compactName).precision(.fractionLength(1))), ("science", .number.notation(.scientific)), ("science 2", .number.notation(.scientific).precision(.fractionLength(2))),
    ("scale", .number.scale(100)), ("up", .number.rounded(rule: .up)), ("down 0.5", .number.rounded(rule: .down, increment: 0.5)), ("near 10", .number.rounded(rule: .toNearestOrAwayFromZero, increment: 10)), ("even 0", .number.rounded(rule: .toNearestOrEven).precision(.fractionLength(0)))]
for (k, l) in places.enumerated() { for (name, s) in forms where k < 4 || name.count < 6 || name.hasPrefix("comp") { say("\(l) \(name)", numbers.map { s.locale(Locale(identifier: l)).format($0) }) } }
topic = "integer "
for l in places { let locale = Locale(identifier: l); say(l, [0, 5, -12, 999, 1000, 9999, 12345, 1_234_567, .max, .min].map { $0.formatted(.number.locale(locale)) }); say("\(l) compact", [999, 1000, 1500, 15_000, 999_999, 1_200_000, 5_000_000_000, 7_000_000_000_000].map { $0.formatted(.number.notation(.compactName).locale(locale)) }) }
say("as is", [1234567.formatted(), Int8(-5).formatted(), UInt64.max.formatted(), 12.formatted(.number.precision(.integerLength(4))), 1234.formatted(.number.grouping(.automatic)), 1234.formatted(.number.scale(0.1)), 5.formatted(.number.sign(strategy: .always()))])
topic = "percent "
for l in places { let locale = Locale(identifier: l); say(l, ([0.0, 0.5, 1, -0.123, 12.3456, 0.00012] as [Double]).map { $0.formatted(.percent.locale(locale)) } + ([5, 100] as [Int]).map { $0.formatted(.percent.locale(locale)) } + [(0.4567 as Double).formatted(.percent.precision(.fractionLength(1)).locale(locale))]) }
topic = "money "
for l in places { let locale = Locale(identifier: l); for c in ["USD", "BRL", "EUR", "JPY", "KWD"] { say("\(l) \(c)", ([0.0, 1234.5, -5.678] as [Double]).map { $0.formatted(.currency(code: c).locale(locale)) } + [12.formatted(.currency(code: c).locale(locale)), 5.formatted(.currency(code: c).presentation(.isoCode).locale(locale)), 5.formatted(.currency(code: c).presentation(.narrow).locale(locale)), 5.formatted(.currency(code: c).precision(.fractionLength(0)).locale(locale)), (-5.0).formatted(.currency(code: c).sign(strategy: .accounting).locale(locale))]) } }
topic = "decimal "
for l in places.prefix(3) { let locale = Locale(identifier: l); say(l, ["0", "1234567.891", "-0.00000001", "12345678901234567890.123456789"].map { Decimal(string: $0)!.formatted(.number.locale(locale)) } + [Decimal(5).formatted(.percent.locale(locale)), Decimal(string: "5.5")!.formatted(.currency(code: "USD").locale(locale))]) }
topic = "number read "
for (s, l) in [("1,234.5", "en_US"), ("1.234,5", "pt_BR"), ("1.234,5", "en_US"), ("-5", "en_US"), ("5%", "en_US"), ("", "en_US"), ("abc", "en_US"), ("12abc", "en_US"), (" 12", "en_US"), ("1e3", "en_US"), ("+7", "en_US"), ("1 234,5", "fr_FR"), ("∞", "en_US")] {
    let locale = Locale(identifier: l)
    trying("\(l) \(s)") { say("\(l) \(s)", try Double(s, format: .number.locale(locale))) }; trying("int \(l) \(s)") { say("int \(l) \(s)", try Int(s, format: .number.locale(locale))) }; trying("percent \(l) \(s)") { say("percent \(l) \(s)", try Double(s, format: .percent.locale(locale))) }
}
topic = "list "
for l in places { let locale = Locale(identifier: l); for (j, t) in [ListFormatStyle<StringStyle, [String]>.ListType.and, .or].enumerated() { for (k, w) in [ListFormatStyle<StringStyle, [String]>.Width.standard, .short, .narrow].enumerated() { say("\(l) \(j)\(k)", [[], ["a"], ["a", "b"], ["a", "b", "c"], ["a", "b", "c", "d"], ["uno", "iglesia"], ["ocho", "ocho"]].map { $0.formatted(.list(type: t, width: w).locale(locale)) }) } } }
say("of numbers", [1, 2, 3].formatted(.list(memberStyle: .number, type: .and)))
topic = "bytes "
for l in places.prefix(5) { for (k, s) in [ByteCountFormatStyle.Style.file, .memory, .decimal, .binary].enumerated() { say("\(l) \(k)", [0, 1, 999, 1000, 1024, 1536, 1_234_567, 5_000_000_000, -2048].map { Int64($0).formatted(.byteCount(style: s).locale(Locale(identifier: l))) }) } }
say("units", [Int64(1_234_567).formatted(.byteCount(style: .file, allowedUnits: [.kb])), Int64(0).formatted(.byteCount(style: .file, spellsOutZero: false)), Int64(1_234_567).formatted(.byteCount(style: .file, includesActualByteCount: true))])
