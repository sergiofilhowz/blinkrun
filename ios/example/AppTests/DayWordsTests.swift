import XCTest

/// Which days and times NSDataDetector finds in a text, in the languages that it reads on a phone of the United States.
final class DayWordsTests: XCTestCase {
    private let detector = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue), calendar = Calendar(identifier: .gregorian)
    /// What was found: its text, the days from today (or the day itself when it has a year), the time, and hours that it goes on for
    private func found(_ s: String) -> [String] {
        let today = calendar.startOfDay(for: Date()), f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        return detector.matches(in: s, range: NSRange(location: 0, length: s.utf16.count)).map { r in
            let d = r.date!, days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: d)).day!
            f.dateFormat = abs(days) < 40 ? "HH:mm" : "yyyy-MM-dd HH:mm"
            return (s as NSString).substring(with: r.range) + " > " + (abs(days) < 40 ? "\(days) " : "") + f.string(from: d) + (r.duration == 0 ? "" : " +\((r.duration / 3600).formatted())h")
        }
    }
    private func whole(_ s: String, _ means: String, line: UInt = #line) { XCTAssertEqual(found(s), ["\(s) > \(means)"], line: line) }

    func testFromToday() {
        whole("tomorrow", "1 12:00"); whole("the day before yesterday", "-2 12:00"); whole("tomorrow evening", "1 18:00"); whole("tonight", "0 19:00"); whole("tonight at 8", "0 20:00")
        whole("tomorrow at 5", "1 17:00"); whole("tomorrow at 8", "1 08:00"); whole("at 1 tomorrow", "1 13:00"); whole("tomorrow at midnight", "2 00:00"); whole("in 2 days at noon", "2 12:00"); whole("in two weeks", "14 12:00")
        whole("tomorrow from 9 to 5", "1 09:00 +8h"); whole("10pm-2am tomorrow", "1 22:00 +4h"); whole("tomorrow 5:30-6:30", "1 17:30 +1h")
        XCTAssertEqual(found("see you in 2 days."), ["in 2 days > 2 12:00"])
        for s in ["2 days ago", "in two days", "next week", "at 5", "noon", "24:00 tomorow", "John 3:16", "$ 3:16"] { XCTAssertEqual(found(s), [], s) }
    }
    func testWithAYear() {
        for s in ["March 5, 2024", "5 March 2024", "5th March, 2024", "3/5/2024", "3/5/24", "2024-03-05", "2024/3/5", "20240305", "05-Mar-24", "Mar 5 24", "Tue, 5 Mar 2024", "Tuesday, March 5, 2024", "5. März 2024", "5 de março de 2024", "5 mars 2024", "5 de marzo del 2024", "marzo 5, 2024", "5 marzo 2024"] { whole(s, "2024-03-05 12:00") }
        for s in ["March 5, 2024 at 5:30", "March 5, 2024, 17:30", "3/5/2024 5:30 PM", "2024-03-05T17:30", "2024-03-05 17:30:00", "5. März 2024 um 17:30 Uhr", "5 de março de 2024 às 17h30", "5 mars 2024 à 17 h 30", "5 de marzo de 2024 a las 17:30", "5 marzo 2024 alle 17:30"] { whole(s, "2024-03-05 17:30") }
        whole("13/5/2024", "2024-05-13 12:00"); whole("24/3/5", "2005-03-24 12:00"); whole("February 30, 2024", "2024-03-01 12:00")
        whole("March 5–7, 2024", "2024-03-05 12:00 +48h"); whole("5-7 March 2024", "2024-03-05 12:00 +48h"); whole("5 March - 7 April 2024", "2024-03-05 12:00 +792h"); whole("3/5/2024 5pm - 3/7/2024 6pm", "2024-03-05 17:00 +49h"); whole("du 5 mars au 7 avril 2024", "2024-03-05 12:00 +792h")
        XCTAssertEqual(found("March 5, 2150").count, 1); XCTAssertEqual(found("3/5/2150"), []); XCTAssertEqual(found("due 3/5/2024"), [])
        XCTAssertEqual(found("born 5/6/1980, in May"), ["5/6/1980 > 1980-05-06 12:00"])
    }
    func testWeekdays() {
        // From 1 to 7 days on; the next one is a week later if that is at most three days away.
        let now = calendar.component(.weekday, from: Date())
        for (i, names) in [("Sunday", "domingo", "Sonntag", "dimanche", "domenica"), ("Monday", "segunda-feira", "Montag", "lundi", "lunedì"), ("Tuesday", "terça-feira", "Dienstag", "mardi", "martedì"), ("Wednesday", "quarta-feira", "Mittwoch", "mercredi", "mercoledì"), ("Thursday", "quinta-feira", "Donnerstag", "jeudi", "giovedì"), ("Friday", "sexta-feira", "Freitag", "vendredi", "venerdì"), ("Saturday", "sábado", "Samstag", "samedi", "sabato")].enumerated() {
            let on = (i + 1 - now + 6) % 7 + 1, next = on <= 3 ? on + 7 : on
            whole(names.0, "\(on) 12:00"); whole("\(names.0) at 5", "\(on) 17:00"); whole("5pm on \(names.0)", "\(on) 17:00"); whole("next \(names.0)", "\(next) 12:00"); whole("last \(names.0)", "\(on - 14) 12:00")
            whole("\(names.1) às 17h", "\(on) 17:00"); whole("\(names.2) um 17 Uhr", "\(on) 17:00"); whole("nächsten \(names.2)", "\(next) 12:00"); whole("\(names.3) à 17h", "\(on) 17:00"); whole("\(names.4) alle 17", "\(on) 17:00"); whole("\(names.4) prossimo", "\(next) 12:00")
        }
        whole("Monday-Friday", "\((2 - now + 6) % 7 + 1) 12:00 +\(((6 - now + 6) % 7 - (2 - now + 6) % 7 + 7) % 7 * 24)h")
        for s in ["Mon", "on Sat", "segunda", "Mo", "ven", "sat down"] { XCTAssertEqual(found(s), [], s) }
    }
    func testOtherLanguages() {
        whole("hoje à noite", "0 19:00"); whole("depois de amanhã", "2 12:00"); whole("amanhã às 5 da tarde", "1 17:00"); whole("das 9h às 18h", "0 09:00 +9h")
        whole("übermorgen", "2 12:00"); whole("morgen früh", "1 09:00"); whole("morgen von 9 bis 18 Uhr", "1 09:00 +9h"); whole("17 Uhr 30", "0 17:30"); whole("in 2 Tagen", "2 12:00")
        whole("après-demain", "2 12:00"); whole("demain soir", "1 18:00"); whole("demain de 9h à 18h", "1 09:00 +9h"); whole("à 17h demain", "1 17:00"); whole("dans une semaine", "7 12:00")
        whole("pasado mañana", "2 12:00"); whole("mañana por la noche", "1 19:00"); whole("mañana a las 9 de la mañana", "1 09:00"); whole("dentro de 2 días", "2 12:00")
        whole("dopodomani", "2 12:00"); whole("stasera", "0 19:00"); whole("domani dalle 9 alle 18", "1 09:00 +9h")
        XCTAssertEqual(found("ce soir à 20h"), ["soir à 20h > 0 20:00"]); XCTAssertEqual(found("às 17h"), ["17h > 0 17:00"]); XCTAssertEqual(found("alle 17"), ["17 > 0 17:00"]); XCTAssertEqual(found("17h"), [])
    }
    func testWhatStandsAround() {
        XCTAssertEqual(found("(3/5/2024) and \"March 5, 2024\"."), ["3/5/2024 > 2024-03-05 12:00", "March 5, 2024 > 2024-03-05 12:00"])
        XCTAssertEqual(found("tomorrow's"), ["tomorrow > 1 12:00"]); XCTAssertEqual(found("tomorrow\n5pm"), ["tomorrow > 1 12:00", "5pm > 0 17:00"]); XCTAssertEqual(found("tomorrow, 5pm"), ["tomorrow, 5pm > 1 17:00"])
        for s in ["3/5/2024#", "v3/5/2024", "#tomorrow", "tomorrow-", "=5pm", "3/5/2024.b"] { XCTAssertEqual(found(s), [], s) }
    }
    func testZones() {
        for (s, id) in [("March 5, 2024 17:00 EST", "America/New_York"), ("5pm Pacific Time", "America/Los_Angeles"), ("17:00Z", "GMT"), ("5pm GMT+2", "GMT+0200"), ("17:00 +0530", "GMT+0530"), ("5pm London time", "Europe/London")] {
            let r = detector.firstMatch(in: s, range: NSRange(location: 0, length: s.utf16.count))
            XCTAssertEqual(r?.timeZone?.identifier, id, s); XCTAssertEqual(r?.range.length, s.utf16.count, s)
        }
        let r = detector.firstMatch(in: "March 5, 2024 17:00 EST", range: NSRange(location: 0, length: 23))
        XCTAssertEqual(r?.date, Date(timeIntervalSince1970: 1_709_676_000))
    }
}
