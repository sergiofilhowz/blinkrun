// When two DateComponents are equal: what a calendar beside them says, and what a difference between two dates has
import Foundation
func partsThatAreEqual() {
    let of: [Calendar.Component] = [.nanosecond, .second, .minute, .hour, .day, .month, .year, .yearForWeekOfYear, .weekOfYear, .weekday, .quarter, .weekdayOrdinal, .weekOfMonth, .era]
    func zeros() -> DateComponents { var d = DateComponents(); for c in of { d.setValue(0, for: c) }; return d }
    var hour = zeros(); hour.hour = 1
    let all: Set<Calendar.Component> = Set(of).union([.calendar, .timeZone]), without = Set(of)
    var local = Calendar.current, greek = Calendar(identifier: .gregorian), auto = Calendar.autoupdatingCurrent
    local.timeZone = TimeZone.current; greek.locale = Locale(identifier: "el"); auto.locale = Locale.autoupdatingCurrent
    for (name, now) in [("whole", Date(timeIntervalSinceReferenceDate: 788_000_000)), ("parts", Date(timeIntervalSinceReferenceDate: 788_000_000.123456)), ("now", Date())] {
        for c in [local, greek, auto] {
            let a = c.dateComponents(all, from: now, to: now.addingTimeInterval(3600)), b = c.dateComponents(without, from: now, to: now.addingTimeInterval(3600))
            print("\(name) \(c.identifier) \(a == hour) \(b == hour) \(a == b) \(a.calendar == nil) \(a.timeZone == nil) \(a.isLeapMonth as Any) \(b.isLeapMonth as Any) \(a.nanosecond as Any) \(a.second as Any) \(a.hour as Any)")
        }
    }
    let x = DateComponents(year: 2027), y = DateComponents(calendar: greek, year: 2027), z = DateComponents(timeZone: .gmt, year: 2027)
    var u = x, v = x, w = x
    u.isLeapMonth = false; v.month = nil; w.month = Int.max
    var s = x; s.setValue(nil, for: .year)
    var t = x; t.isLeapMonth = true; var r = y; r.calendar = nil
    print("\(x == y) \(x == z) \(x == u) \(x == v) \(x == w) \(x == t) \(x == r) \(s == DateComponents()) \(y == DateComponents(calendar: local, year: 2027))")
    print("\(x.hashValue == r.hashValue) \(x.hashValue == u.hashValue) \(Set([x, y, z, u, v, r]).count) \(w.month as Any) \(u.isLeapMonth as Any) \(x.isLeapMonth as Any)")
    print("\((x as NSDateComponents).isEqual(u as NSDateComponents)) \((x as NSDateComponents).isEqual(y as NSDateComponents)) \((a() as NSDateComponents) == (b() as NSDateComponents))")
    func a() -> DateComponents { local.dateComponents(all, from: Date(timeIntervalSinceReferenceDate: 0), to: Date(timeIntervalSinceReferenceDate: 60)) }
    func b() -> DateComponents { local.dateComponents(without, from: Date(timeIntervalSinceReferenceDate: 0), to: Date(timeIntervalSinceReferenceDate: 60)) }
}
partsThatAreEqual()
