// `.url()` in a regex, `URL.ParseStrategy` and `URL.FormatStyle`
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
func f5() {
    let places = ["https://a.b/c?d=e#f", "see https://a.b/c?d now", "see https://a.b.", "(https://a.b/c)", "http://a.b, x", "http://localhost:8080/x", "a.b/c", "www.a.com", "mailto:a@b.c", "ftp://a.b/", "https://u:p@a.b/", "https://a", "https://", "file:///a/b", "HTTP://A.B/C", "https://a.b/é", "https://a.b/c d", "https://[::1]/x", "https://a.b/%zz", "https://a.b/c\"d", "https://a.b:99999/", "//a.b/c", "https://a.b/c!", "https://a.b/c).", "https://a.b/c'd"]
    all("url", .url(), places)
    all("urlp", .url(port: .required), places)
    all("urlq", .url(path: .required, query: .required), places)
    all("urls", .url(scheme: .defaultValue("https"), host: .defaultValue("z.z")), ["a.b/c", "//a.b/c", "/c", "https://a.b"])
}
func u1() {
    let list = ["https://a.b/c/d?e=f&g=h#i", "http://u:p@a.b:8080/c%20d/", "https://a.b", "http://a.b:80/", "https://a.b:443/x", "ftp://a.b/", "mailto:a@b.c", "file:///tmp/a b", "https://www.a.b.c/", "https://m.a.b/x", "/only/path", "https://b\u{fc}cher.de/\u{e9}", "https://xn--bcher-kva.de/", "HTTP://A.B/", "https://[::1]:80/x"].compactMap { URL(string: $0) }
    for u in list {
        print(u, "|", u.formatted(), "|", u.formatted(.url), "|", URL.FormatStyle(scheme: .never, user: .always, password: .always, host: .always, port: .always, path: .never, query: .always, fragment: .always).format(u))
        print(" ", u.formatted(.url.scheme(.omitIfHTTPFamily).port(.always).query(.always)), "|", u.formatted(.url.host(.omitSpecificSubdomains(["www", "m"]))), "|", u.formatted(.url.host(.omitSpecificSubdomains(["www", "m"], includeMultiLevelSubdomains: true)).path(.omitWhen(.path, matches: ["/", "/x"])).user().password().fragment()))
    }
}
func u2() {
    for s in ["https://a.b/c?d", "a.b/c", " https://a.b", "https://a.b ", "", "x y", "https://a.b/\u{e9}", "//a.b", "mailto:a@b.c", "https://a.b/c d"] {
        do { print("parse", s, try URL(s, strategy: .url)) } catch { print("parse", s, "threw", error) }
        do { print("parse2", s, try URL.ParseStrategy(scheme: .defaultValue("http"), user: .optional, password: .optional, host: .optional, port: .defaultValue(81), path: .required, query: .optional, fragment: .optional).parse(s)) } catch { print("parse2", s, "threw", (error as NSError).code) }
    }
    print(URL.FormatStyle() == .url, (try? JSONEncoder().encode(URL.FormatStyle())).map { $0.count > 0 } as Any, type(of: URL.FormatStyle().parseStrategy))
}
f5(); u1(); u2()
