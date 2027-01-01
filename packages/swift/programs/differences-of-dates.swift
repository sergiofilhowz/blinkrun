// What is between two dates when more than one unit for the same thing is asked for, and dates from the milliseconds of a day
import Foundation
func differencesOfDates() {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Rome")!; c.locale = Locale(identifier: "it_IT")
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH:mm:ss"; f.timeZone = c.timeZone
    let a = f.date(from: "2017-07-22 00:00:00")!, b = f.date(from: "2018-08-23 10:50:20")!
    let units: [(String, Calendar.Component)] = [("era", .era), ("year", .year), ("yearForWeek", .yearForWeekOfYear), ("quarter", .quarter), ("month", .month), ("week", .weekOfYear), ("weekOfMonth", .weekOfMonth), ("weekday", .weekday), ("ordinal", .weekdayOrdinal), ("day", .day), ("dayOfYear", .dayOfYear), ("hour", .hour), ("minute", .minute)]
    func say(_ of: [Calendar.Component], _ from: Date, _ to: Date) -> String {
        let d = c.dateComponents(Set(of), from: from, to: to)
        return units.compactMap { name, u in d.value(for: u).map { "\(name) \($0)" } }.joined(separator: ", ") + (d.calendar == nil ? "" : ", calendar") + (d.timeZone == nil ? "" : ", zone")
    }
    let all: [Calendar.Component] = units.map { $0.1 }
    print(say(all + [.calendar, .timeZone], a, b))
    print(say(all, b, a))
    print(say(all.filter { $0 != .dayOfYear }, a, b))
    for (name, u) in units { print(name, "|", say([u], a, b), "|", say([.year, u], a, b), "|", say([.month, u, .hour], a, b), "|", say([u, .day], a, b)) }
    print(say([.weekday, .weekdayOrdinal], a, b), "|", say([.weekOfYear, .weekOfMonth, .day], a, b), "|", say([.quarter, .month], a, b), "|", say([.year, .yearForWeekOfYear, .weekOfYear], a, b))
    for (name, u) in units {
        let places: [String] = units.map { other, w in c.ordinality(of: u, in: w, for: b).map { "\(other) \($0)" } ?? "\(other) -" }
        print(name, "in", places.joined(separator: ", "))
    }
    let g = DateFormatter()
    g.locale = Locale(identifier: "fr_FR"); g.timeZone = TimeZone(identifier: "Europe/Paris")
    for (p, s) in [("h:mm A", "1:20 48055000"), ("h:mm:ss A", "1:20:55 48055000"), ("HH:mm A", "13:20 48055000"), ("HH:mm A", "10:20 48055000"), ("A", "48055000"), ("AAAAAAAA", "48055123"), ("A", "99999999"), ("yyyy-MM-dd A", "2020-02-03 48055000"), ("A HH", "48055000 11"), ("h:mm a", "1:20 PM")] {
        g.dateFormat = p
        print(p, s, g.date(from: s).map { "\($0.timeIntervalSince1970)" } ?? "nil")
    }
}
differencesOfDates()
