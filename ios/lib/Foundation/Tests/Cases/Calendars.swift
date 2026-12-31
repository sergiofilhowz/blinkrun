let cs: [Calendar.Component] = [.era,.year,.month,.day,.hour,.minute,.second,.weekday,.weekdayOrdinal,.quarter,.weekOfMonth,.weekOfYear,.yearForWeekOfYear,.nanosecond,.dayOfYear]
func t(_ d: Date?) -> String { d.map { "\($0.timeIntervalSinceReferenceDate)" } ?? "nil" }
func parts(_ c: DateComponents) -> String { cs.compactMap { k in c.value(for: k).map { "\(k)=\($0)" } }.joined(separator: " ") + (c.isLeapMonth.map { " leap=\($0)" } ?? "") }
func calendar(_ id: Calendar.Identifier, _ zone: String, _ locale: String? = nil, first: Int? = nil, least: Int? = nil) -> Calendar { var c = Calendar(identifier: id); c.timeZone = TimeZone(identifier: zone)!; if let locale { c.locale = Locale(identifier: locale) }; if let first { c.firstWeekday = first }; if let least { c.minimumDaysInFirstWeek = least }; return c }
let kinds = [calendar(.gregorian, "America/New_York"), calendar(.iso8601, "Europe/Lisbon"), calendar(.gregorian, "GMT", "pt_BR"), calendar(.gregorian, "Australia/Lord_Howe", first: 2, least: 4), calendar(.gregorian, "America/Sao_Paulo", "de_DE")]
for (i, c) in kinds.enumerated() {
    topic = "\(i) "
    say("week", [c.firstWeekday, c.minimumDaysInFirstWeek]); say("zone", c.timeZone.identifier); say("locale", c.locale?.identifier)
    say("symbols", [c.monthSymbols, c.shortMonthSymbols, c.veryShortMonthSymbols, c.standaloneMonthSymbols, c.weekdaySymbols, c.shortWeekdaySymbols, c.veryShortWeekdaySymbols, c.shortStandaloneWeekdaySymbols, c.quarterSymbols, c.shortQuarterSymbols, c.eraSymbols, c.longEraSymbols, [c.amSymbol, c.pmSymbol]])
    for x in cs { say("range \(x)", [c.minimumRange(of: x) as Any, c.maximumRange(of: x) as Any]) }
}
var any = Seeded(s: 4242)
var moments = [0.0, 731_337_845.123456, 699_346_800, 731_437_200, 725_846_399.999, -31_000_000_000, -13_000_000_000, 7e8, 762_220_800, 730_969_200, 730_969_199, 762_418_800, 752_209_200, 752_212_800]
for _ in 0..<60 { moments.append((Double.random(in: -3e9...3e9, using: &any) * 8).rounded() / 8) }
for (i, c) in kinds.enumerated() {
    for (j, m) in moments.enumerated() where i < 2 || j % 3 == 0 {
        let d = Date(timeIntervalSinceReferenceDate: m); topic = "\(i) \(m) "
        let p = c.dateComponents(Set(cs), from: d); say("parts", parts(p))
        say("back", [t(c.date(from: c.dateComponents([.era, .year, .month, .day, .hour, .minute, .second, .nanosecond], from: d))), t(c.date(from: c.dateComponents([.yearForWeekOfYear, .weekOfYear, .weekday], from: d))), t(c.date(from: c.dateComponents([.year, .month], from: d))), t(c.date(from: c.dateComponents([.year, .month, .weekday, .weekdayOrdinal], from: d))), t(c.date(from: c.dateComponents([.year, .dayOfYear], from: d)))])
        say("start", [t(c.startOfDay(for: d))]); say("day", ["\(c.isDateInWeekend(d))", t(c.dateIntervalOfWeekend(containing: d)?.start), t(c.nextWeekend(startingAfter: d)?.start)])
        for x in cs where x != .nanosecond { say("in \(x)", [t(c.dateInterval(of: x, for: d)?.start), "\(c.dateInterval(of: x, for: d)?.duration ?? -1)"]) }
        if j % 4 == 0 { for a in cs { say("of \(a)", cs.filter { ![.yearForWeekOfYear, .weekdayOrdinal, .weekday, .dayOfYear, .nanosecond].contains($0) && !([.weekday, .weekdayOrdinal, .weekOfYear, .weekOfMonth].contains(a) && $0 == .era) }.map { "\($0):" + (c.range(of: a, in: $0, for: d).map { "\($0)" } ?? "-") + "," + (c.ordinality(of: a, in: $0, for: d).map { "\($0)" } ?? "-") }.joined(separator: " ")) } }
        let steps: [Calendar.Component] = [.year, .month, .day, .hour, .minute, .second, .weekOfYear, .weekOfMonth, .weekday, .quarter, .weekdayOrdinal, .yearForWeekOfYear, .nanosecond, .era, .dayOfYear]
        let n = Int.random(in: -40...40, using: &any)
        say("add \(n)", steps.map { "\($0):" + t(c.date(byAdding: $0, value: n, to: d)) }); say("wrap \(n)", steps.map { $0 == .era ? "" : "\($0):" + t(c.date(byAdding: $0, value: n, to: d, wrappingComponents: true)) })
        say("add more", [t(c.date(byAdding: DateComponents(year: 1, month: -n, day: n), to: d)), t(c.date(byAdding: DateComponents(month: 1, day: -1, hour: 25), to: d)), t(c.date(byAdding: DateComponents(day: 1, weekOfYear: 2), to: d))])
        let o = Date(timeIntervalSinceReferenceDate: moments[(j + 7) % moments.count])
        for set: Set<Calendar.Component> in [[.day], [.year, .month, .day], [.hour, .minute], [.month], [.weekOfYear, .day], [.year, .weekOfYear, .hour, .second], [.quarter], [.yearForWeekOfYear], [.weekday], [.era, .year]] { say("between \(set.map { "\($0)" }.sorted())", parts(c.dateComponents(set, from: d, to: o))) }
        say("compare", cs.filter { ![.nanosecond, .quarter, .weekdayOrdinal].contains($0) }.map { "\($0):\(c.compare(d, to: o, toGranularity: $0).rawValue)\(c.isDate(d, equalTo: d + 3000, toGranularity: $0))" })
        // Before standard time the offsets have seconds, that Apple's leaves in the hour that it finds.
        if m > -2.7e9 { say("set", [t(c.date(bySettingHour: 9, minute: 30, second: 0, of: d)), t(c.date(bySettingHour: 2, minute: 30, second: 0, of: d)), t(c.date(bySetting: .day, value: 15, of: d)), t(c.date(bySetting: .hour, value: 3, of: d)), t(c.date(bySetting: .weekday, value: 2, of: d))]) }
        // With ISO 8601 a month that has no 31 sends Apple's to the next January.
        if m > -2.7e9 { say("next", [t(c.nextDate(after: d, matching: DateComponents(hour: 2, minute: 30), matchingPolicy: .nextTime)), i == 1 ? "" : t(c.nextDate(after: d, matching: DateComponents(day: 31), matchingPolicy: .strict)), t(c.nextDate(after: d, matching: DateComponents(month: 2, day: 29), matchingPolicy: .nextTime)), t(c.nextDate(after: d, matching: DateComponents(weekday: 3), matchingPolicy: .nextTime, direction: .backward)), t(c.nextDate(after: d, matching: DateComponents(minute: 15), matchingPolicy: .nextTime)), t(c.nextDate(after: d, matching: DateComponents(hour: 1, minute: 30), matchingPolicy: .nextTime, repeatedTimePolicy: .last)), t(c.nextDate(after: d, matching: DateComponents(hour: 2), matchingPolicy: .previousTimePreservingSmallerComponents))]) }
        if j < 8 { var all: [String] = []; c.enumerateDates(startingAfter: d, matching: DateComponents(hour: 0, weekday: 1), matchingPolicy: .nextTime) { d, exact, stop in all.append(t(d) + "\(exact)"); if all.count == 5 { stop = true } }; say("walk", all) }
    }
}
let c = kinds[0]
topic = "backward "
for m in [731_337_845.5, 731_307_600, 731_394_000, 731_746_800, 731_739_600, 730_969_200, 762_152_400] {
    // Backwards by month or by week, Apple's finds what doesn't match: those aren't asked.
    for p in [DateComponents(weekday: 3), DateComponents(weekday: 4), DateComponents(hour: 18), DateComponents(hour: 19), DateComponents(hour: 20), DateComponents(minute: 4), DateComponents(minute: 3), DateComponents(second: 5), DateComponents(day: 5), DateComponents(day: 6), DateComponents(month: 3), DateComponents(month: 2), DateComponents(hour: 0), DateComponents(hour: 19, minute: 4), DateComponents(hour: 19, minute: 5), DateComponents(hour: 9, weekday: 3), DateComponents(hour: 21, weekday: 3), DateComponents(day: 5, hour: 3), DateComponents(month: 3, day: 5), DateComponents(month: 3, weekday: 3), DateComponents(weekOfYear: 10), DateComponents(day: 29, weekday: 5), DateComponents(year: 2024), DateComponents(year: 2023, month: 5), DateComponents(weekday: 2, weekdayOrdinal: 1), DateComponents(nanosecond: 0), DateComponents(second: 0)] {
        let d = Date(timeIntervalSinceReferenceDate: m)
        func all(_ way: Calendar.SearchDirection) -> [String] { var out: [String] = []; c.enumerateDates(startingAfter: d, matching: p, matchingPolicy: .nextTime, direction: way) { d, e, stop in out.append(t(d)); stop = out.count == 3 }; return out }
        say("\(m) \(parts(p))", [p.month != nil && p.day == nil || p.weekOfYear != nil || p.weekdayOrdinal != nil || p.day == 29 ? [] : all(.backward), all(.forward)])
    }
}
topic = "from "
for p in [DateComponents(year: 2024, month: 13, day: 1), DateComponents(year: 2024, month: 2, day: 30), DateComponents(year: 2024, month: 3, day: 10, hour: 2, minute: 30), DateComponents(year: 2024, month: 11, day: 3, hour: 1, minute: 30), DateComponents(year: 2023, month: 2, day: 29, hour: 25), DateComponents(year: 0, month: 1), DateComponents(year: -5), DateComponents(month: 5), DateComponents(day: 3), DateComponents(hour: 5), DateComponents(year: 1582, month: 10, day: 10), DateComponents(weekday: 2, weekOfYear: 1, yearForWeekOfYear: 2025), DateComponents(year: 2024, weekday: 2, weekdayOrdinal: 3), DateComponents(year: 2024, month: 5, weekday: 2, weekdayOrdinal: -1), DateComponents(), DateComponents(timeZone: TimeZone(identifier: "Asia/Tokyo"), year: 2024, month: 1, day: 1), DateComponents(year: 2024, month: 1, day: 1, nanosecond: 500_000_000), DateComponents(year: 2024, quarter: 2), DateComponents(era: 0, year: 5), DateComponents(year: 2024, month: 5, weekOfMonth: 2), DateComponents(year: 2024, month: 5, weekday: 4, weekOfMonth: 2), DateComponents(year: 10000), DateComponents(year: 2024, month: -1, day: -1), DateComponents(year: 2024, day: 60), DateComponents(year: 2024, month: 5, day: 5, weekday: 1)] { say(parts(p), [t(c.date(from: p)), t(kinds[1].date(from: p)), "\(p.isValidDate(in: c))"]) }
topic = "described "
say("parts", DateComponents(year: 5, hour: 3)); say("calendar", c.dateComponents([.year, .month], from: moments.first.map { Date(timeIntervalSinceReferenceDate: $0) }!)); say("interval", DateInterval(start: Date(timeIntervalSince1970: 0), duration: 60)); say("date", Date(timeIntervalSince1970: 1.5)); say("old", Date(timeIntervalSince1970: -99_999_999_999)); say("far", [Date.distantPast, Date.distantFuture])
say("in", parts(c.dateComponents(in: TimeZone(identifier: "Asia/Tokyo")!, from: Date(timeIntervalSince1970: 0)))); say("today", [c.isDateInToday(Date()), c.isDateInYesterday(Date()), c.isDateInTomorrow(Date() + 86400)]); say("same", [c == kinds[0], c == kinds[1], Calendar(identifier: .gregorian) == Calendar(identifier: .gregorian)])
let v = DateInterval(start: Date(timeIntervalSince1970: 0), duration: 60), w = DateInterval(start: Date(timeIntervalSince1970: 60), duration: 60)
say("intervals", [v.intersects(w), v.contains(w.start), v < w, v.intersection(with: w) as Any, v.intersection(with: DateInterval(start: w.end, duration: 1)) as Any])
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
trying("coded") { String(decoding: try e.encode(DateComponents(year: 2024, month: 5)), as: UTF8.self) }; trying("calendar coded") { String(decoding: try e.encode(calendar(.iso8601, "Asia/Tokyo", "en_US")), as: UTF8.self) }
trying("read") { parts(try JSONDecoder().decode(DateComponents.self, from: Data("{\"year\":3,\"day\":4}".utf8))) }
say("dates", c.dates(byAdding: .month, value: 1, startingAt: Date(timeIntervalSince1970: 1_706_659_200), in: Date(timeIntervalSince1970: 0)..<Date(timeIntervalSince1970: 1_722_470_400)).map { t($0) })
say("dates matching", Array(c.dates(byMatching: DateComponents(hour: 12, weekday: 6), startingAt: Date(timeIntervalSince1970: 1_706_659_200)).prefix(3)).map { t($0) })
