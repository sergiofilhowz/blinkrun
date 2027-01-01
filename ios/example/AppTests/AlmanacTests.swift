import XCTest

/// Dates in the calendars that aren't ours: their years and months, and how they are written.
final class AlmanacTests: XCTestCase {
    private func calendar(_ i: Calendar.Identifier) -> Calendar { var c = Calendar(identifier: i); c.timeZone = .gmt; return c }
    private func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ n: Int = 0) -> Date { calendar(.gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: n))! }

    func testADayInEachOfThem() {
        func parts(_ i: Calendar.Identifier) -> [Int] { let p = calendar(i).dateComponents([.era, .year, .month, .day], from: day(2023, 11, 14)); return [p.era!, p.year!, p.month!, p.day!] }
        XCTAssertEqual(parts(.buddhist), [0, 2566, 11, 14])
        XCTAssertEqual(parts(.japanese), [236, 5, 11, 14])
        XCTAssertEqual(parts(.republicOfChina), [1, 112, 11, 14])
        XCTAssertEqual(parts(.chinese), [78, 40, 10, 2])
        XCTAssertEqual(parts(.hebrew), [0, 5784, 3, 1])
        XCTAssertEqual(parts(.islamicUmmAlQura), [0, 1445, 4, 30])
        XCTAssertEqual(parts(.islamicCivil), [0, 1445, 5, 1])
        XCTAssertEqual(parts(.persian), [0, 1402, 8, 23])
        XCTAssertEqual(parts(.coptic), [1, 1740, 3, 4])
        XCTAssertEqual(parts(.ethiopicAmeteMihret), [1, 2016, 3, 4])
        XCTAssertEqual(parts(.indian), [0, 1945, 8, 23])
    }
    func testAndBack() {
        for i in [Calendar.Identifier.chinese, .hebrew, .islamicUmmAlQura, .persian, .coptic, .indian, .japanese] {
            let c = calendar(i)
            for k in stride(from: 0, to: 3000, by: 101) {
                let d = day(2018, 1, 1) + Double(k) * 86400, p = c.dateComponents([.era, .year, .month, .day], from: d)
                XCTAssertEqual(c.date(from: p), d, "\(i) \(p)")
            }
        }
    }
    /// 2023 has a second second month in China, and 5784 a first Adar.
    func testLeapMonths() {
        let china = calendar(.chinese), spring = china.dateComponents([.month, .day], from: day(2023, 4, 10))
        XCTAssertEqual([spring.month, spring.day], [2, 20])
        XCTAssertEqual(spring.isLeapMonth, true)
        let jews = calendar(.hebrew)
        XCTAssertEqual([day(2023, 2, 25), day(2024, 2, 25), day(2024, 3, 25)].map { jews.component(.month, from: $0) }, [7, 6, 7])
        XCTAssertEqual(jews.date(byAdding: .month, value: 1, to: day(2023, 2, 10)), day(2023, 3, 12))
    }
    func testWritten() {
        func said(_ i: Calendar.Identifier, _ id: String, _ date: DateFormatter.Style, _ time: DateFormatter.Style = .none) -> String {
            let f = DateFormatter(); f.locale = Locale(identifier: id); f.calendar = calendar(i); f.timeZone = .gmt; (f.dateStyle, f.timeStyle) = (date, time)
            return f.string(from: day(2023, 11, 14, 19, 13)).replacingOccurrences(of: "\u{202f}", with: " ")
        }
        XCTAssertEqual(said(.buddhist, "en_US", .long), "November 14, 2566 BE")
        XCTAssertEqual(said(.buddhist, "en_US", .long, .short), "November 14, 2566 BE at 7:13 PM")
        var s = Date.FormatStyle.dateTime.locale(Locale(identifier: "en_US")); s.calendar = calendar(.buddhist); s.timeZone = .gmt
        XCTAssertEqual(s.format(day(2023, 11, 14, 19, 13)).replacingOccurrences(of: "\u{202f}", with: " "), "11/14/2566 BE, 7:13 PM")
        XCTAssertEqual(said(.japanese, "ja_JP", .long), "令和5年11月14日")
        XCTAssertEqual(said(.hebrew, "en_US", .long), "1 Kislev 5784")
    }
}
