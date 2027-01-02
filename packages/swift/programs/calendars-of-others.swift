// Dates in calendars other than ours: how they are written and read back, what is added to them and found in them, and how long their years and months are.
import Foundation

let utc = TimeZone(identifier: "UTC")!
func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ n: Int = 0) -> Date { var c = Calendar(identifier: .gregorian); c.timeZone = utc; return c.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: n))! }
func number(_ d: Date?) -> String { d.map { "\(Int(($0.timeIntervalSinceReferenceDate / 86400).rounded(.down)))" } ?? "nil" }
func calendar(_ i: Calendar.Identifier, _ l: String = "en_US") -> Calendar { var c = Calendar(identifier: i); c.timeZone = utc; c.locale = Locale(identifier: l); return c }

print("== written, and read back")
let dates = [day(2026, 3, 9, 15, 7), day(2024, 3, 20, 12), day(1989, 1, 7)]
for (i, l) in [(Calendar.Identifier.buddhist, "th_TH"), (.chinese, "zh_CN"), (.chinese, "en_US"), (.coptic, "ar_EG"), (.ethiopicAmeteMihret, "am_ET"), (.hebrew, "he_IL"), (.hebrew, "en_US"), (.indian, "hi_IN"), (.islamicUmmAlQura, "ar_SA"),
    (.islamicCivil, "en_US"), (.japanese, "ja_JP"), (.japanese, "en_US"), (.persian, "fa_IR"), (.republicOfChina, "zh_TW")] {
    let f = DateFormatter()
    (f.locale, f.calendar, f.timeZone) = (Locale(identifier: l), calendar(i, l), utc)
    for s in [DateFormatter.Style.short, .medium, .full] { f.dateStyle = s; print(l, dates.map { f.string(from: $0) }.joined(separator: " | ")) }
    f.dateStyle = .medium
    if i != .republicOfChina { print(dates.map { number(f.date(from: f.string(from: $0))) }.joined(separator: " ")) }
    f.setLocalizedDateFormatFromTemplate("yMMMM")
    let x = Date.FormatStyle(date: .long, time: .shortened, locale: Locale(identifier: l), calendar: calendar(i, l), timeZone: utc), v = DateIntervalFormatter()
    (v.locale, v.calendar, v.timeZone, v.dateStyle, v.timeStyle) = (Locale(identifier: l), calendar(i, l), utc, .long, .none)
    print(f.string(from: dates[0]), "|", dates[0].formatted(x), "|", v.string(from: dates[0], to: dates[0] + 2 * 86400))
}

print("== counted")
for i in [Calendar.Identifier.buddhist, .chinese, .coptic, .hebrew, .indian, .islamicCivil, .islamicUmmAlQura, .japanese, .persian, .republicOfChina] {
    let c = calendar(i), d = day(2025, 8, 20), p = c.dateComponents([.era, .year, .month, .day, .isLeapMonth, .quarter, .weekOfYear, .dayOfYear], from: d)
    print(i, p.era!, p.year!, p.month!, p.isLeapMonth!, p.day!, p.quarter!, p.weekOfYear!, p.dayOfYear!, "|", number(c.date(byAdding: .month, value: 7, to: d)), number(c.date(byAdding: .year, value: -1, to: d)), number(c.date(byAdding: .month, value: 5, to: d, wrappingComponents: true)),
          "|", c.range(of: .day, in: .month, for: d)!, c.range(of: .day, in: .year, for: d)!, c.range(of: .month, in: .year, for: d)!, c.minimumRange(of: .day)!, c.maximumRange(of: .year)!,
          "|", [DateComponents(month: 1, day: 1), DateComponents(day: 1), DateComponents(month: 12, day: 30)].map { number(c.nextDate(after: d, matching: $0, matchingPolicy: .nextTime)) }.joined(separator: " "),
          "|", number(c.dateInterval(of: .era, for: d)?.start), number(c.dateInterval(of: .year, for: d)?.end), c.ordinality(of: .day, in: .era, for: d)!, c.ordinality(of: .month, in: .year, for: d)!)
}

print("== when the year of the moon begins")
print((2024...2031).map { y in number(calendar(.chinese).nextDate(after: day(y, 1, 10), matching: DateComponents(month: 1, day: 1), matchingPolicy: .nextTime)) }.joined(separator: " "))
print((1445...1450).map { y in number(calendar(.islamicUmmAlQura).date(from: DateComponents(year: y, month: 9, day: 1))) }.joined(separator: " "))

print("== digits of every script are read")
for (l, p, s) in [("ar_EG", "d MMMM y", "٩ مايو ٢٠٢٦"), ("fa_IR", "y/M/d", "۲۰۲۶/۵/۹"), ("en_US", "y-M-d", "２０２６-०५-٩")] {
    let f = DateFormatter()
    (f.locale, f.calendar, f.timeZone, f.dateFormat) = (Locale(identifier: l), calendar(.gregorian), utc, p)
    print(number(f.date(from: s)))
}
