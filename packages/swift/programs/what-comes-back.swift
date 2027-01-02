// Calendar.RecurrenceRule gives the days that RFC 5545 itself has beside its examples (3.8.5.3).
import Foundation

typealias Rule = Calendar.RecurrenceRule
func calendar(first: Int = 1, least: Int = 1) -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "America/New_York")!; c.locale = Locale(identifier: "en_US_POSIX"); c.firstWeekday = first; c.minimumDaysInFirstWeek = least; return c }
let c = calendar(), says = DateFormatter()
says.locale = c.locale; says.timeZone = c.timeZone
func at(_ s: String) -> Date { says.dateFormat = "yyyy-MM-dd HH:mm"; return says.date(from: s.count > 10 ? s : s + " 09:00")! }
var wrong = 0
func check(_ why: String, _ from: String, _ r: Rule, _ want: String, _ form: String = "yyyy MMM d") {
    let n = want.split(separator: ",").count
    var got: [String] = []
    for d in r.recurrences(of: at(from)) { says.dateFormat = form; got.append(says.string(from: d)); if got.count == n + (r.end == .never ? 0 : 1) { break } }
    let text = got.joined(separator: ","), ok = text == want
    if !ok { wrong += 1 }
    print(ok ? "right \(why)" : "WRONG \(why)\n  \(text)\n  \(want)")
}
let september = "1997-09-02", days: [Locale.Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday], work = days.map { Rule.Weekday.every($0) }, whole = (work + [.every(.saturday), .every(.sunday)])
func year(_ y: Int, _ all: String) -> String { all.split(separator: ",").map { "\(y) \($0)" }.joined(separator: ",") }

check("ten days", september, .daily(calendar: c, end: .afterOccurrences(10)), year(1997, (2...11).map { "Sep \($0)" }.joined(separator: ",")))
check("every other day", september, .daily(calendar: c, interval: 2), year(1997, "Sep 2,Sep 4,Sep 6,Sep 8"))
check("every ten days, five times", september, .daily(calendar: c, interval: 10, end: .afterOccurrences(5)), year(1997, "Sep 2,Sep 12,Sep 22,Oct 2,Oct 12"))
check("each day of January", "1998-01-01", .yearly(calendar: c, end: .afterDate(at("2000-01-31")), months: [1], weekdays: whole), [1998, 1999, 2000].map { y in year(y, (1...31).map { "Jan \($0)" }.joined(separator: ",")) }.joined(separator: ","))
check("each day of January, by days", "1998-01-01", .daily(calendar: c, end: .afterDate(at("2000-01-31")), months: [1]), [1998, 1999, 2000].map { y in year(y, (1...31).map { "Jan \($0)" }.joined(separator: ",")) }.joined(separator: ","))
check("ten weeks", september, .weekly(calendar: c, end: .afterOccurrences(10)), year(1997, "Sep 2,Sep 9,Sep 16,Sep 23,Sep 30,Oct 7,Oct 14,Oct 21,Oct 28,Nov 4"))
check("Tuesday and Thursday", september, .weekly(calendar: c, end: .afterDate(at("1997-10-07 00:00")), weekdays: [.every(.tuesday), .every(.thursday)]), year(1997, "Sep 2,Sep 4,Sep 9,Sep 11,Sep 16,Sep 18,Sep 23,Sep 25,Sep 30,Oct 2"))
check("every other week, three days", "1997-09-01", .weekly(calendar: c, interval: 2, end: .afterDate(at("1997-12-24 00:00")), weekdays: [.every(.monday), .every(.wednesday), .every(.friday)]), year(1997, "Sep 1,Sep 3,Sep 5,Sep 15,Sep 17,Sep 19,Sep 29,Oct 1,Oct 3,Oct 13,Oct 15,Oct 17,Oct 27,Oct 29,Oct 31,Nov 10,Nov 12,Nov 14,Nov 24,Nov 26,Nov 28,Dec 8,Dec 10,Dec 12,Dec 22"))
check("the first Friday", "1997-09-05", .monthly(calendar: c, end: .afterOccurrences(10), weekdays: [.nth(1, .friday)]), year(1997, "Sep 5,Oct 3,Nov 7,Dec 5") + "," + year(1998, "Jan 2,Feb 6,Mar 6,Apr 3,May 1,Jun 5"))
check("every other month, the first and last Sunday", "1997-09-07", .monthly(calendar: c, interval: 2, end: .afterOccurrences(10), weekdays: [.nth(1, .sunday), .nth(-1, .sunday)]), year(1997, "Sep 7,Sep 28,Nov 2,Nov 30") + "," + year(1998, "Jan 4,Jan 25,Mar 1,Mar 29,May 3,May 31"))
check("the last Monday but one", "1997-09-22", .monthly(calendar: c, end: .afterOccurrences(6), weekdays: [.nth(-2, .monday)]), year(1997, "Sep 22,Oct 20,Nov 17,Dec 22") + "," + year(1998, "Jan 19,Feb 16"))
check("the last day but two", "1997-09-28", .monthly(calendar: c, daysOfTheMonth: [-3]), year(1997, "Sep 28,Oct 29,Nov 28,Dec 29") + "," + year(1998, "Jan 29,Feb 26"))
check("the 2nd and the 15th", september, .monthly(calendar: c, end: .afterOccurrences(10), daysOfTheMonth: [2, 15]), year(1997, "Sep 2,Sep 15,Oct 2,Oct 15,Nov 2,Nov 15,Dec 2,Dec 15") + "," + year(1998, "Jan 2,Jan 15"))
check("the first and the last day", "1997-09-30", .monthly(calendar: c, end: .afterOccurrences(10), daysOfTheMonth: [1, -1]), year(1997, "Sep 30,Oct 1,Oct 31,Nov 1,Nov 30,Dec 1,Dec 31") + "," + year(1998, "Jan 1,Jan 31,Feb 1"))
check("every 18 months, the 10th to the 15th", "1997-09-10", .monthly(calendar: c, interval: 18, end: .afterOccurrences(10), daysOfTheMonth: [10, 11, 12, 13, 14, 15]), year(1997, "Sep 10,Sep 11,Sep 12,Sep 13,Sep 14,Sep 15") + "," + year(1999, "Mar 10,Mar 11,Mar 12,Mar 13"))
check("every other month, each Tuesday", september, .monthly(calendar: c, interval: 2, weekdays: [.every(.tuesday)]), year(1997, "Sep 2,Sep 9,Sep 16,Sep 23,Sep 30,Nov 4,Nov 11,Nov 18,Nov 25") + "," + year(1998, "Jan 6,Jan 13,Jan 20,Jan 27,Mar 3,Mar 10,Mar 17,Mar 24,Mar 31"))
check("June and July", "1997-06-10", .yearly(calendar: c, end: .afterOccurrences(10), months: [6, 7]), (1997...2001).map { "\($0) Jun 10,\($0) Jul 10" }.joined(separator: ","))
check("every other year, three months", "1997-03-10", .yearly(calendar: c, interval: 2, end: .afterOccurrences(10), months: [1, 2, 3]), "1997 Mar 10,1999 Jan 10,1999 Feb 10,1999 Mar 10,2001 Jan 10,2001 Feb 10,2001 Mar 10,2003 Jan 10,2003 Feb 10,2003 Mar 10")
check("every third year, by days of the year", "1997-01-01", .yearly(calendar: c, interval: 3, end: .afterOccurrences(10), daysOfTheYear: [1, 100, 200]), "1997 Jan 1,1997 Apr 10,1997 Jul 19,2000 Jan 1,2000 Apr 9,2000 Jul 18,2003 Jan 1,2003 Apr 10,2003 Jul 19,2006 Jan 1")
check("the 20th Monday", "1997-05-19", .yearly(calendar: c, weekdays: [.nth(20, .monday)]), "1997 May 19,1998 May 18,1999 May 17")
check("Monday of week 20", "1997-05-12", .yearly(calendar: calendar(first: 2, least: 4), weeks: [20], weekdays: [.every(.monday)]), "1997 May 12,1998 May 11,1999 May 17")
check("each Thursday of March", "1997-03-13", .yearly(calendar: c, months: [3], weekdays: [.every(.thursday)]), year(1997, "Mar 13,Mar 20,Mar 27") + "," + year(1998, "Mar 5,Mar 12,Mar 19,Mar 26") + "," + year(1999, "Mar 4,Mar 11,Mar 18,Mar 25"))
check("Friday the 13th", "1997-09-03", .monthly(calendar: c, daysOfTheMonth: [13], weekdays: [.every(.friday)]), "1998 Feb 13,1998 Mar 13,1998 Nov 13,1999 Aug 13,2000 Oct 13")
check("the Saturday after the first Sunday", "1997-09-13", .monthly(calendar: c, daysOfTheMonth: [7, 8, 9, 10, 11, 12, 13], weekdays: [.every(.saturday)]), year(1997, "Sep 13,Oct 11,Nov 8,Dec 13") + "," + year(1998, "Jan 10,Feb 7,Mar 7,Apr 11,May 9,Jun 13"))
check("the day of an election", "1996-11-05", .yearly(calendar: c, interval: 4, months: [11], daysOfTheMonth: [2, 3, 4, 5, 6, 7, 8], weekdays: [.every(.tuesday)]), "1996 Nov 5,2000 Nov 7,2004 Nov 2")
check("the third of three weekdays", "1997-09-04", .monthly(calendar: c, end: .afterOccurrences(3), weekdays: [.every(.tuesday), .every(.wednesday), .every(.thursday)], setPositions: [3]), "1997 Sep 4,1997 Oct 7,1997 Nov 6")
check("the last day of work but one", "1997-09-29", .monthly(calendar: c, weekdays: work, setPositions: [-2]), year(1997, "Sep 29,Oct 30,Nov 27,Dec 30") + "," + year(1998, "Jan 29,Feb 26,Mar 30"))
check("every three hours", september, .hourly(calendar: c, interval: 3, end: .afterDate(at("1997-09-02 17:00"))), "9:00,12:00,15:00", "H:mm")
check("every 15 minutes", september, .minutely(calendar: c, interval: 15, end: .afterOccurrences(6)), "9:00,9:15,9:30,9:45,10:00,10:15", "H:mm")
check("every hour and a half", september, .minutely(calendar: c, interval: 90, end: .afterOccurrences(4)), "9:00,10:30,12:00,13:30", "H:mm")
let twenty = (2...3).flatMap { d in (9...16).flatMap { h in ["00", "20", "40"].map { "\(d) \(h):\($0)" } } }.joined(separator: ",")
check("every 20 minutes of the day", september, .daily(calendar: c, hours: Array(9...16), minutes: [0, 20, 40]), twenty, "d H:mm")
check("every 20 minutes of the day, by minutes", september, .minutely(calendar: c, interval: 20, hours: Array(9...16)), twenty, "d H:mm")
check("weeks from Monday", "1997-08-05", .weekly(calendar: calendar(first: 2), interval: 2, end: .afterOccurrences(4), weekdays: [.every(.tuesday), .every(.sunday)]), year(1997, "Aug 5,Aug 10,Aug 19,Aug 24"))
check("weeks from Sunday", "1997-08-05", .weekly(calendar: c, interval: 2, end: .afterOccurrences(4), weekdays: [.every(.tuesday), .every(.sunday)]), year(1997, "Aug 5,Aug 17,Aug 19,Aug 31"))
check("a day that February hasn't", "2007-01-15", .monthly(calendar: c, end: .afterOccurrences(5), daysOfTheMonth: [15, 30]), year(2007, "Jan 15,Jan 30,Feb 15,Mar 15,Mar 30"))

// A part of them: only what is in it counts, as an iPhone counts.
let some = Rule.daily(calendar: c, end: .afterOccurrences(5)).recurrences(of: at(september), in: at("1997-09-04 00:00")..<at("1997-09-20"))
says.dateFormat = "MMM d"
print(some.map(says.string(from:)), wrong)
