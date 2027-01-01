// Numbers, sums of money, shares and dates as parts of a regex: what each takes of a text, and where it gives up
import Foundation
import RegexBuilder
let us = Locale(identifier: "en_US"), de = Locale(identifier: "de_DE"), fr = Locale(identifier: "fr_FR"), gmt = TimeZone.gmt
func all<C: RegexComponent>(_ name: String, _ c: C, _ texts: [String]) {
    for s in texts {
        let m = s.firstMatch(of: c).map { m in "\(m.output) \(s.distance(from: s.startIndex, to: m.range.lowerBound))+\(s.distance(from: m.range.lowerBound, to: m.range.upperBound))" } ?? "-"
        let w = s.wholeMatch(of: c).map { "\($0.output)" } ?? "-"
        let p = (try? Regex { c }.prefixMatch(in: s)).flatMap { $0 }.map { "\($0.output)" } ?? "-"
        print(name, "'\(s)'", "|", m, "|", w, "|", p)
    }
}
func f1() {
    let numbers = ["12", " 12", "a 1,234 b", "1,234,5", "1,23", "12,345,678.90", "-5", "+5", "- 5", "5-", "5.", ".5", "5.5", "1e3", "1E3", "1 234", "(5)", "٣٤", "∞", "NaN", "x", "", "12 13", "9223372036854775808", "1,234.", "0012", "5%", "$5"]
    all("int", .localizedInteger(locale: us), numbers)
    all("dbl", .localizedDouble(locale: us), numbers)
    all("dec", .localizedDecimal(locale: us), numbers)
}
func f2() {
    let parts = ["5%", "5 %", "%5", "12.5%", "-5%", "5", "1,234% x", "a 7% 8%"]
    all("int%", .localizedIntegerPercentage(locale: us), parts)
    all("dbl%", .localizedDoublePercentage(locale: us), parts)
    let money = ["$5", "$ 5", "$1,234.50 now", "-$5", "$-5", "($5)", "5$", "USD 5", "US$5", "5", "$5.999", "€5", "$1,23", "pay $7.", "$.5", "$ "]
    all("cur", .localizedCurrency(code: "USD", locale: us), money)
    all("curi", .localizedIntegerCurrency(code: "USD", locale: us), money)
    all("de", .localizedDecimal(locale: de), ["1.234,5", "1,5", "1.5", "1.234.567", "12.34"])
    all("fr", .localizedDecimal(locale: fr), ["1 234,5", "1\u{202f}234,5", "1\u{a0}234,5", "1.5"])
    all("decur", .localizedCurrency(code: "EUR", locale: de), ["5 €", "5\u{a0}€", "1.234,50 € x", "€5", "5"])
}
func f3() {
    let days = ["3/9/2024", "03/09/2024", "on 3/9/24, x", "3/9/2024x", "13/9/2024", "3-9-2024", "3/9", "3/ 9/2024", " 3/9/2024", "2/30/2024", "3/9/2024 1:02 PM", "3/9/12345"]
    all("num", .date(.numeric, locale: us, timeZone: gmt), days)
    all("abb", .date(.abbreviated, locale: us, timeZone: gmt), ["Mar 9, 2024", "mar 9, 2024", "March 9, 2024", "Mar 9 2024", "x Mar 9, 2024.", "Mar  9, 2024", "Mar. 9, 2024"])
    all("long", .date(.long, locale: us, timeZone: gmt), ["March 9, 2024", "Mar 9, 2024", "March 09, 2024"])
    all("full", .date(.complete, locale: us, timeZone: gmt), ["Saturday, March 9, 2024", "Sunday, March 9, 2024", "Sat, March 9, 2024"])
    all("dt", .dateTime(date: .numeric, time: .shortened, locale: us, timeZone: gmt), ["3/9/2024, 1:02 PM", "3/9/2024, 1:02\u{202f}PM", "3/9/2024 1:02 PM", "3/9/2024, 13:02", "3/9/2024, 1:02 pm x"])
    all("dts", .dateTime(date: .abbreviated, time: .standard, locale: us, timeZone: TimeZone(secondsFromGMT: 3600)!), ["Mar 9, 2024 at 1:02:03 PM", "Mar 9, 2024, 1:02:03\u{202f}PM"])
    all("dep", .date(.numeric, locale: de, timeZone: gmt), ["9.3.2024", "09.03.2024", "09.03.24", "9/3/2024"])
    all("fix", .date(format: "\(day: .twoDigits)/\(month: .twoDigits)/\(year: .defaultDigits)", locale: us, timeZone: gmt), ["09/03/2024", "9/3/2024", "a 09/03/2024b", "09/13/2024", "09-03-2024"])
    all("fix2", .date(format: "\(month: .abbreviated) \(day: .defaultDigits), \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)", locale: us, timeZone: gmt), ["Mar 9, 04:05", "Mar 19, 4:5", "Mar 9 04:05"])
}
func f4() {
    let times = ["2024-03-09T10:20:30Z", "x2024-03-09T10:20:30Z.", "2024-03-09T10:20:30+01:00", "2024-03-09T10:20:30+0100", "2024-03-09T10:20:30", "2024-03-09", "2024-03-09 10:20:30Z", "20240309T102030Z", "2024-03-09T10:20:30.123Z", "2024-3-9T1:2:3Z", "2024-13-09T10:20:30Z", "2024-02-30T10:20:30Z", "2024-03-09T25:20:30Z"]
    all("iso", .iso8601, times)
    all("isoz", .iso8601WithTimeZone(), times)
    all("isozf", .iso8601WithTimeZone(includingFractionalSeconds: true, timeZoneSeparator: .colon), times)
    all("isot", .iso8601(timeZone: gmt), times)
    all("isotf", .iso8601(timeZone: gmt, includingFractionalSeconds: true, dateSeparator: .omitted, dateTimeSeparator: .space, timeSeparator: .omitted), times + ["20240309 102030.5", "20240309 102030"])
    all("isod", .iso8601Date(timeZone: gmt), times)
    all("isodo", .iso8601Date(timeZone: gmt, dateSeparator: .omitted), times)
    all("http", .http, ["Tue, 15 Nov 1994 08:12:31 GMT", "x Tue, 15 Nov 1994 08:12:31 GMT y", "Tue, 15 Nov 1994 08:12:31", "15 Nov 1994 08:12:31 GMT", "Mon, 15 Nov 1994 08:12:31 GMT", "Tue, 5 Nov 1994 8:12:31 GMT"])
}
func f6() {
    let r = Regex { Capture { OneOrMore(.word) }; OneOrMore(.whitespace); Capture(.date(.numeric, locale: us, timeZone: gmt)); OneOrMore(.whitespace); Capture { OneOrMore(.any, .reluctant) }; OneOrMore(.whitespace); Capture(.localizedCurrency(code: "USD", locale: us)) }
    for l in ["CREDIT    03/02/2022    Payroll from employer         $200.23", "DEBIT 3/3/2022 a 1 b  $1,000"] { print(l.firstMatch(of: r).map { "\($0.output)" } ?? "-") }
    print("1,2 3".matches(of: .localizedInteger(locale: us)).map(\.output), "a 1/2/2024 b 3/4/2024".ranges(of: .date(.numeric, locale: us, timeZone: gmt)).count, "x 5 y 6".replacing(.localizedInteger(locale: us), with: "n"))
    print(type(of: Regex { Capture(.iso8601); Optionally { Capture(.localizedDouble(locale: us)) } }))
    do { let m = try Regex { Capture(.iso8601, transform: { $0.timeIntervalSince1970 }) }.firstMatch(in: "2024-03-09T10:20:30Z"); print(m?.1 as Any) } catch { print("threw", error) }
    print("5 a".contains(.localizedInteger(locale: us)), "5 a".starts(with: .localizedInteger(locale: us)), "5 a 6".split(separator: .localizedInteger(locale: us)), "5 a".trimmingPrefix(.localizedInteger(locale: us)))
}
f1(); f2(); f3(); f4(); f6()
