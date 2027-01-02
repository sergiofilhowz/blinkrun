// Dates as text and back, by formatters and by format styles.
let moments = [0.0, 731_337_845.123456, 699_346_800, 725_846_399.999, 762_220_800, -189_542_429.875, 1_254_939_013.5, 2_343_108_891.5, 730_123_456].map { Date(timeIntervalSinceReferenceDate: $0) }
let places = ["en_US", "en_US_POSIX", "pt_BR", "en_GB", "pt_PT", "es_ES", "de_DE", "fr_FR", "it_IT", "ja_JP", "zh_Hans_CN", "ko_KR", "nl_NL", "ru_RU", "sv_SE", "pl_PL", "en", "en_CA"]
let zones = ["UTC", "America/Sao_Paulo", "Europe/Lisbon", "Asia/Kolkata", "America/New_York"].map { TimeZone(identifier: $0)! }
func maker(_ locale: String, _ zone: TimeZone) -> DateFormatter { let f = DateFormatter(); f.locale = Locale(identifier: locale); f.timeZone = zone; return f }
for (i, l) in places.enumerated() {
    let f = maker(l, zones[i % zones.count]); topic = "style \(l) "
    for d: DateFormatter.Style in [.none, .short, .medium, .long, .full] { for t: DateFormatter.Style in [.none, .short, .medium, .long, .full] {
        f.dateStyle = d; f.timeStyle = t; say("\(d.rawValue)\(t.rawValue)", [f.dateFormat as Any, f.string(from: moments[(i + Int(d.rawValue)) % moments.count])])
    } }
    f.dateStyle = .medium; f.timeStyle = .short; f.doesRelativeDateFormatting = true; /* in the afternoon, whenever it is run */ var there = Calendar(identifier: .gregorian); there.timeZone = f.timeZone; let three = there.startOfDay(for: Date()) + 15 * 3600; say("relative", [f.string(from: three), f.string(from: three - 86400), f.string(from: three + 86400)].map { $0.prefix { !$0.isNumber } })
    for t in ["MMM d, yyyy", "MMMd", "yMMMd", "jmm", "Hm", "hm", "EEEMMMd", "yMMMM", "EEEEMMMMd", "yyyyMMdd", "MMMdjmm", "jj", "ms", "Hms", "yQQQ", "E", "MMMM", "d", "yMd", "EEEMMMdjmm", "yMMMEd", "GyMMMd", "Md", "MEd", "ahmm"] { say("template \(t)", DateFormatter.dateFormat(fromTemplate: t, options: 0, locale: f.locale)) }
}
topic = "pattern "
for (i, p) in ["yyyyMMdd-HHmmss", "HH:mm:ss", "yyyy-MM-dd", "yyyy-MM-dd'T'HH:mm:ss.SSSZ", "yyyy-MM-dd'T'HH:mm:ssXXXXX", "EEE, MMM d yyyy · HH:mm", "MMM d 'at' HH:mm", "yyyy:MM:dd HH:mm:ss", "yyyyMMddHHmm.ss", "G GGGG GGGGG", "y yy yyy yyyy yyyyy", "Y YY YYYY w ww W", "M MM MMM MMMM MMMMM", "L LL LLL LLLL LLLLL", "d dd D DDD F", "E EE EEE EEEE EEEEE EEEEEE", "e ee eee eeee eeeee eeeeee", "c ccc cccc ccccc cccccc", "a aa aaaa aaaaa", "h hh H HH K KK k kk", "m mm s ss", "S SS SSS SSSS SSSSSS SSSSSSSSS", "A", "z zz zzz zzzz", "Z ZZ ZZZ ZZZZ ZZZZZ", "O OOOO", "v vvvv", "VV VVV VVVV", "X XX XXX XXXX XXXXX", "x xx xxx xxxx xxxxx", "q qq qqq qqqq", "Q QQ QQQ QQQQ", "'o''clock' h 'o''clock'", "''", "u uuuu", "b bbbb B BBBB", "yyyy年M月d日", "EEEE, d 'de' MMMM 'de' y"].enumerated() {
    for (k, l) in ["en_US_POSIX", "pt_BR", "en_US", "ja_JP"].enumerated() where (k < 2 || i > 8) && !(p.hasPrefix("v") || p.hasPrefix("V") && k % 2 == 1) {
        let f = maker(l, zones[(i + k) % zones.count]); f.dateFormat = p; say("\(p) \(l)", moments.prefix(5).map { f.string(from: $0) })
    }
}
topic = "read "
for (p, l, texts) in [("yyyy-MM-dd", "en_US_POSIX", ["2024-02-30", "2024-2-3", "24-02-03", "2024-02-03x", " 2024-02-03", "2024/02/03", "", "abc", "2024-13-01", "20240-01-01", "-2024-01-01"]),
    ("yyyy-MM-dd HH:mm:ss", "en_US_POSIX", ["2024-03-10 02:30:00", "2024-03-10  02:30:00", "2024-03-10 24:00:00", "2024-03-10 2:3:4", "2024-03-10T02:30:00", "2024-03-10 02:30:60"]),
    ("yyyyMMdd-HHmmss", "en_US_POSIX", ["20240310-023000", "2024031-023000", "20240310023000"]), ("HH:mm", "en_US_POSIX", ["12:34", "24:00", "7:5", "12:34 PM"]), ("hh:mm a", "en_US_POSIX", ["12:34 PM", "12:34 am", "12:34PM", "13:00 PM", "1:00 p.m."]),
    ("h:mm a", "en_US", ["12:34 PM", "12:34\u{202F}PM", "3:04 pm"]), ("EEE, dd MMM yyyy HH:mm:ss zzz", "en_US_POSIX", ["Tue, 05 Mar 2024 14:07:09 GMT", "Tue, 05 Mar 2024 14:07:09 EST", "Mon, 05 Mar 2024 14:07:09 +0300", "tue, 5 mar 2024 14:07:09 PST"]),
    ("yyyy-MM-dd'T'HH:mm:ss.SSSZ", "en_US_POSIX", ["2024-03-05T14:07:09.123+0000", "2024-03-05T14:07:09.123Z", "2024-03-05T14:07:09.123-03:00", "2024-03-05T14:07:09.1+0000", "2024-03-05T14:07:09+0000"]), ("yyyy-MM-dd'T'HH:mm:ssXXXXX", "en_US_POSIX", ["2024-03-05T14:07:09Z", "2024-03-05T14:07:09-03:00", "2024-03-05T14:07:09+0530"]),
    ("d 'de' MMMM 'de' yyyy", "pt_BR", ["5 de março de 2024", "5 de marco de 2024", "05 de Março de 2024"]), ("MMM d, yyyy", "en_US", ["Mar 5, 2024", "March 5, 2024", "mar 5, 2024", "Mar 5 2024"]), ("yy", "en_US_POSIX", ["24", "99", "2024", "5"]), ("dd/MM/yyyy", "pt_BR", ["05/03/2024", "5/3/2024", "05-03-2024"]), ("yyyy", "en_US_POSIX", ["2024", "24", "0"]), ("D yyyy", "en_US_POSIX", ["60 2024"]), ("ww YYYY", "en_US_POSIX", ["10 2024"])] {
    let f = maker(l, zones[4]); f.dateFormat = p
    for s in texts { say("\(p) \(s)", f.date(from: s).map { $0.timeIntervalSinceReferenceDate }) }
    f.isLenient = true; for s in texts.prefix(3) { say("lenient \(p) \(s)", f.date(from: s).map { $0.timeIntervalSinceReferenceDate }) }
}
topic = "names "
let f = maker("pt_BR", zones[1]); say("all", [f.monthSymbols as Any, f.shortWeekdaySymbols as Any, f.amSymbol as Any, f.pmSymbol as Any, f.quarterSymbols as Any, f.eraSymbols as Any, f.standaloneMonthSymbols as Any]); f.setLocalizedDateFormatFromTemplate("MMMd"); say("template", f.dateFormat); f.amSymbol = "x"; f.pmSymbol = "y"; f.dateFormat = "a"; say("own", f.string(from: moments[1]))
let g = maker("en_US_POSIX", zones[0]); g.dateFormat = "yy-MM-dd"; g.defaultDate = moments[1]; say("default", g.date(from: "24-05-06") as Any); g.dateFormat = "HH:mm"; say("default time", g.date(from: "05:06") as Any); g.defaultDate = nil; say("no default", g.date(from: "05:06") as Any)
topic = "iso "
for (i, o) in ([[.withInternetDateTime], [.withInternetDateTime, .withFractionalSeconds], [.withFullDate], [.withFullTime], [.withYear, .withMonth], [.withYear, .withWeekOfYear, .withDay], [.withYear, .withDay], [.withFullDate, .withTime, .withColonSeparatorInTime], [.withFullDate, .withTime, .withSpaceBetweenDateAndTime, .withTimeZone], [.withYear, .withMonth, .withDay, .withTime, .withTimeZone], [.withInternetDateTime, .withColonSeparatorInTimeZone], [.withDashSeparatorInDate, .withFullDate]] as [ISO8601DateFormatter.Options]).enumerated() {
    let f = ISO8601DateFormatter(); f.formatOptions = o; if i % 2 == 1 { f.timeZone = zones[3] }; say("\(o.rawValue)", moments.map { f.string(from: $0) }); say("\(o.rawValue) back", moments.map { f.date(from: f.string(from: $0)).map { $0.timeIntervalSinceReferenceDate } as Any })
}
let iso = ISO8601DateFormatter(), part = ISO8601DateFormatter(); part.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; say("options", iso.formatOptions.rawValue)
for s in ["2024-03-05T14:07:09Z", "2024-03-05T14:07:09.123Z", "2024-03-05T14:07:09+01:00", "2024-03-05T14:07:09+0100", "2024-03-05 14:07:09Z", "2024-03-05T14:07:09", "20240305T140709Z", "2024-03-05", "2024-02-30T00:00:00Z", "2024-03-05T24:00:00Z", "2024-03-05T14:07:60Z", " 2024-03-05T14:07:09Z", "2024-03-05T14:07:09Zx", "2024-03-05t14:07:09z", "2024-03-05T14:07:09.123456789Z", "2024-03-05T14:07:09-00:00", "2024-3-5T1:2:3Z", "+2024-03-05T14:07:09Z", "2024-03-05T14:07:09.Z"] {
    say(s, [iso.date(from: s), part.date(from: s), try? Date(s, strategy: .iso8601), try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(s)].map { $0.map { "\($0.timeIntervalSinceReferenceDate)" } ?? "nil" })
}
say("styles", [moments[1].formatted(.iso8601), moments[1].ISO8601Format(), moments[1].ISO8601Format(.iso8601(timeZone: zones[3], includingFractionalSeconds: true)), moments[1].formatted(.iso8601.year().month().day()), moments[1].formatted(.iso8601.year().weekOfYear().day()), moments[1].formatted(.iso8601.time(includingFractionalSeconds: true)), moments[1].formatted(.iso8601.year().month().day().dateSeparator(.omitted).time(includingFractionalSeconds: false).timeSeparator(.omitted)), moments[1].formatted(.iso8601.year().month().day().dateTimeSeparator(.space).time(includingFractionalSeconds: false))])
