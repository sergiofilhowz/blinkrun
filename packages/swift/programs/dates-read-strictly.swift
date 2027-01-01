// Dates by a format read strictly and not, HTTP's dates, and what URL.FormatStyle and its strategies take.
import Foundation
import RegexBuilder
let gmt = TimeZone(identifier: "GMT")!, us = Locale(identifier: "en_US_POSIX")
func d(_ n: String, _ s: String, _ st: Date.ParseStrategy) { do { let v = try Date(s, strategy: st); print(n, "|", s, "|", v.formatted(.iso8601), v.timeIntervalSince1970) } catch { print(n, "|", s, "| refused") } }
func rx(_ n: String, _ s: String, _ st: Date.ParseStrategy) { let r = Regex { "<"; Capture { st }; ">" }; print("rx", n, "|", s, "|", s.firstMatch(of: r).map { $0.1.formatted(.iso8601) } ?? "none") }
func dates() {
    for lenient in [true, false] {
        let a = Date.ParseStrategy(format: "\(month: .abbreviated) \(day: .defaultDigits), \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)", locale: us, timeZone: gmt, isLenient: lenient)
        for s in ["Mar 9, 04:05", "Mar 9, 4:5", "mar 9, 04:05", "March 9, 04:05", "Mar  9, 04:05", " Mar 9, 04:05", "Mar 9, 04:05 ", "Mar 31, 24:05", "Feb 30, 04:05", "Mar 9 04:05", "Mar 09, 04:05"] { d("a\(lenient)", s, a); rx("a\(lenient)", "<\(s)>", a) }
        let b = Date.ParseStrategy(format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits)", locale: us, timeZone: gmt, isLenient: lenient)
        for s in ["2024-02-09", "24-02-09", "2024-2-9", "2024-13-09", "2024-02-30", "20240-02-09", "2024/02/09", "2024-02-09x", "2024 -02-09"] { d("b\(lenient)", s, b); rx("b\(lenient)", "<\(s)>", b) }
        let c = Date.ParseStrategy(format: "\(weekday: .abbreviated) \(year: .twoDigits) \(month: .wide) \(day: .twoDigits) \(hour: .defaultDigits(clock: .twelveHour, hourCycle: .oneBased)) \(dayPeriod: .standard(.abbreviated))", locale: us, timeZone: gmt, isLenient: lenient)
        for s in ["Fri 24 March 08 3 PM", "Mon 24 March 08 3 PM", "Fri 24 March 08 3 pm", "Fri 24 March 08 13 PM", "Fri 24 March 08 12 AM", "Fri 2024 March 08 3 PM"] { d("c\(lenient)", s, c); rx("c\(lenient)", "<\(s)>", c) }
    }
}
func web() {
    for s in ["Fri, 01 Jan 2027 00:00:00 GMT", "Fri, 1 Jan 2027 00:00:00 GMT", "Fri, 01 Jan 2027 0:00:00 GMT", "01 Jan 2027 00:00:00 GMT", "Mon, 01 Jan 2027 00:00:00 GMT", "fri, 01 jan 2027 00:00:00 GMT", "Fri, 01 Jan 27 00:00:00 GMT", "Fri, 01 Jan 2027 00:00:00 UTC", "Fri, 01 Jan 2027 00:00:00 +0000", "Fri, 01 Jan 2027 00:00 GMT", "Fri, 01 Jan 2027 00:00:60 GMT", "Fri, 01 Jan 2027 00:00:61 GMT", "Fri, 31 Feb 2027 00:00:00 GMT", "Friday, 01-Jan-27 00:00:00 GMT", "Fri Jan  1 00:00:00 2027", " Fri, 01 Jan 2027 00:00:00 GMT", "Fri, 01 Jan 2027 00:00:00 GMT ", "Fri,01 Jan 2027 00:00:00 GMT", "Fri, 01  Jan 2027 00:00:00 GMT", "Fri, 01 Jan 2027 24:00:00 GMT"] {
        do { print("http", s, "|", try Date(s, strategy: .http).timeIntervalSince1970) } catch { print("http", s, "| refused") }
    }
    print(Date(timeIntervalSince1970: 1.9).formatted(.http), Date(timeIntervalSince1970: -62_135_596_800).formatted(.http))
}
func urls() {
    let f = URL.FormatStyle()
    for s in ["https://u:p@a.b:8080/x/y?q=1#f", "a.b/c", "/c", "x:", "https:", "https://a.b", "https://a.b/", "ftp://a.b/c", "//a.b/c", "https:///c", "mailto:a@b.c", "file:///tmp/x", "http://a.b:80/"] {
        do { print("url", s, "|", try URL(s, strategy: f.parseStrategy)) } catch { print("url", s, "| refused") }
        do { print("default", s, "|", try URL(s, strategy: .url)) } catch { print("default", s, "| refused") }
    }
    let all = URL.ParseStrategy(scheme: .optional, user: .optional, password: .optional, host: .optional, port: .optional, path: .optional, query: .optional, fragment: .optional)
    for s in ["a.b/c", "/c", "x:", "", "?q", "#f", "a b", "//a.b", ":80", "u@h"] { do { print("all", s, "|", try URL(s, strategy: all)) } catch { print("all", s, "| refused") } }
    print(f.parseStrategy == URL.ParseStrategy(), f.parseStrategy == all, URL.ParseStrategy() == .url, f == .url, f.locale(Locale(identifier: "fr")) == f)
    print(f.scheme(.never).parseStrategy == f.parseStrategy, f.port(.always).parseStrategy == f.parseStrategy)
    let data = (try? JSONEncoder().encode(f.parseStrategy)).map { (try? JSONSerialization.jsonObject(with: $0)).map { "\($0)".count } as Any } as Any; print(data)
    let e = JSONEncoder(); e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    print(String(decoding: (try? e.encode(f.parseStrategy)) ?? Data(), as: UTF8.self)); print(String(decoding: (try? e.encode(URL.ParseStrategy.url)) ?? Data(), as: UTF8.self))
}
func go() { dates(); web(); urls() }
go()
