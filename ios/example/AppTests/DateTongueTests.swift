@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest

/// Wheels and plates of dates in other languages than English, and what makes room for the letters of the app's own.
@MainActor final class DateTongueTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func shows(_ v: UIView, _ s: CGSize) {
        let c = UIViewController()
        v.frame = CGRect(origin: CGPoint(x: 0, y: 100), size: s)
        c.view.addSubview(v)
        window.rootViewController = c; window.isHidden = false; window.layoutIfNeeded()
    }
    /// The 14th of November 2023, at 22:13
    private func picker(_ m: UIDatePicker.Mode, _ l: String, _ s: UIDatePickerStyle = .wheels) -> UIDatePicker {
        let p = UIDatePicker()
        (p.datePickerMode, p.preferredDatePickerStyle, p.locale, p.timeZone, p.date) = (m, s, Locale(identifier: l), .gmt, Date(timeIntervalSince1970: 1_700_000_000))
        return p
    }
    private func wheels(_ m: UIDatePicker.Mode, _ l: String) -> [String] {
        shows(picker(m, l), CGSize(width: 402, height: 216))
        return Asked.tree().filter { $0.kind == .pickerWheel }.map { "\($0.value) \(Int($0.frame.width))" }
    }
    /// The widths are an iPhone's.
    func testWheelsOfADay() {
        XCTAssertEqual(wheels(.date, "en_US"), ["November 133", "14 49", "2023 75"])
        XCTAssertEqual(wheels(.date, "de_DE").map { $0.split(separator: " ")[0] }, ["14.", "November", "2023"])
        // The form that stands beside a day, which begins with a large letter here where nothing is before it.
        XCTAssertEqual(wheels(.date, "ru_RU").map { $0.split(separator: " ")[0] }, ["14", "Ноября", "2023"])
        XCTAssertEqual(wheels(.date, "ja_JP").map { $0.split(separator: " ")[0] }, ["2023年", "11月", "14日"])
        XCTAssertEqual(wheels(.date, "zh_Hans_CN")[1].split(separator: " ")[0], "11月")
        // What is only a word of the language isn't taken for a month.
        XCTAssertEqual(wheels(.date, "vi_VN"), ["14 49", "tháng 11 109", "2023 75"])
    }
    /// What a number counts is a word of the app's language, and not of the picker's.
    func testWheelsOfADayWithItsTime() {
        XCTAssertEqual(wheels(.dateAndTime, "en_US"), ["Tue, Nov 14 135", "10 o’clock 45", "13 minutes 50", "PM 51"])
        XCTAssertEqual(wheels(.dateAndTime, "de_DE"), ["Di., 14. Nov. 140", "22 o’clock 49", "13 minutes 50"])
        let wide = ["es_ES": 138, "fi_FI": 105, "fr_FR": 147, "hi_IN": 140, "pt_BR": 173, "ru_RU": 140, "th_TH": 162, "tr_TR": 137, "vi_VN": 169, "he_IL": 160, "it_IT": 138, "el_GR": 135, "sv_SE": 140, "da_DK": 142, "id_ID": 131, "nb_NO": 149, "pl_PL": 149]
        for (l, w) in wide { XCTAssertEqual(wheels(.dateAndTime, l).compactMap { Int($0.split(separator: " ").last!) }.max(), w, l) }
        // The half of the day is before the hour, or a time before its day.
        XCTAssertEqual(wheels(.dateAndTime, "ko_KR"), ["11월 14일, 화 131", "오후 57", "10 o’clock 45", "13 minutes 50"])
        XCTAssertEqual(wheels(.dateAndTime, "vi_VN").map { $0.split(separator: " ")[0] }, ["22", "13", "Thứ"])
        XCTAssertEqual(wheels(.dateAndTime, "ar_EG").map { String($0.reversed().drop { $0 != " " }.dropFirst().reversed()) }, ["ثلاثاء, ١٤ نوفمبر", "10 o’clock", "١٣ minutes", "م"])
    }
    /// One that was given a date counts how late it is there.
    func testWheelsOfATimer() {
        XCTAssertEqual(wheels(.countDownTimer, "en_US"), ["22 hours 80", "13 min 80"])
        XCTAssertEqual(wheels(.countDownTimer, "de_DE"), ["22 hours 80", "13 min 80"])
        let p = picker(.countDownTimer, "en_US")
        XCTAssertEqual(p.countDownDuration, 79_980)
        p.countDownDuration = 5400
        XCTAssertEqual(p.countDownDuration, 5400)
    }
    /// The app speaks another language while this goes on, as far as the room of its lines goes.
    private func speaking(_ l: String, _ go: () throws -> Void) rethrows { UIFont.speaks(l); defer { UIFont.speaks(nil) }; try go() }
    func testPlatesAreAsHighAsTheLettersNeed() {
        func high(_ m: UIDatePicker.Mode) -> CGFloat { picker(m, "en_US", .compact).sizeThatFits(CGSize(width: 402, height: 100)).height }
        XCTAssertEqual(high(.date), 103 / 3, accuracy: 0.01); XCTAssertEqual(high(.dateAndTime), 36)
        speaking("ar") { XCTAssertEqual(high(.date), 109 / 3, accuracy: 0.01); XCTAssertEqual(high(.dateAndTime), 38, accuracy: 0.01) }
        speaking("hi") { XCTAssertEqual(high(.date), 115 / 3, accuracy: 0.01); XCTAssertEqual(high(.dateAndTime), 40, accuracy: 0.01) }
    }
    /// An alert grows by what the lines do, and its title stands a little lower in that.
    func testAnAlert() throws {
        func title() throws -> (y: CGFloat, high: CGFloat, all: CGFloat) {
            let c = UIViewController(); window.rootViewController = c; window.isHidden = false
            let a = UIAlertController(title: "A", message: nil, preferredStyle: .alert); a.addAction(UIAlertAction(title: "Fine", style: .default))
            window.makeKeyAndVisible(); c.present(a, animated: false); RunLoop.main.run(until: .now + 0.05)
            defer { c.dismiss(animated: false); RunLoop.main.run(until: .now + 0.05) }
            let all = Asked.tree(), box = try XCTUnwrap(all.first { $0.kind == .alert }).frame, t = try XCTUnwrap(all.first { $0.kind == .staticText && $0.label == "A" }).frame
            return (t.minY - box.minY, t.height, box.height)
        }
        let own = try title()
        XCTAssertEqual(own.y, 65 / 3, accuracy: 0.01); XCTAssertEqual(own.all, 126, accuracy: 0.01)
        try speaking("ar") { let t = try title(); XCTAssertEqual(t.y, 23, accuracy: 0.01); XCTAssertEqual(t.high, 67 / 3, accuracy: 0.01); XCTAssertEqual(t.all, 128, accuracy: 0.01) }
        try speaking("th") { let t = try title(); XCTAssertEqual(t.y, 71 / 3, accuracy: 0.01); XCTAssertEqual(t.high, 73 / 3, accuracy: 0.01); XCTAssertEqual(t.all, 130, accuracy: 0.01) }
    }
    /// A month from right to left, in its digits: the week begins at the right, and its buttons are called the same everywhere.
    func testAMonthFromRightToLeft() throws {
        window.traitOverrides.layoutDirection = .rightToLeft
        shows(picker(.date, "ar_EG", .inline), CGSize(width: 402, height: 400))
        let all = Asked.tree(), one = try XCTUnwrap(all.last { $0.label == "١" && $0.kind == .staticText }).frame, two = try XCTUnwrap(all.last { $0.label == "٢" && $0.kind == .staticText }).frame
        XCTAssertLessThan(two.midX, one.midX)
        let names = Set(all.map(\.name))
        XCTAssertTrue(names.isSuperset(of: ["DatePicker.Show", "DatePicker.PreviousMonth", "DatePicker.NextMonth"]), "\(names)")
        func x(_ n: String) throws -> CGFloat { try XCTUnwrap(all.first { $0.name == n }).frame.midX }
        XCTAssertLessThan(try x("DatePicker.NextMonth"), try x("DatePicker.PreviousMonth"))
        XCTAssertLessThan(try x("DatePicker.PreviousMonth"), try x("DatePicker.Show"))
    }
    private final class Rows: NSObject, UITableViewDataSource {
        var index: [String]?
        func tableView(_ t: UITableView, numberOfRowsInSection: Int) -> Int { 1 }
        func tableView(_ t: UITableView, cellForRowAt: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = "Row"; return c }
        func tableView(_ t: UITableView, canMoveRowAt: IndexPath) -> Bool { true }
        func tableView(_ t: UITableView, moveRowAt: IndexPath, to: IndexPath) {}
        func sectionIndexTitles(for t: UITableView) -> [String]? { index }
    }
    /// A handle and the letters of an index leave the words of a row eight points, as a sign does; widths are an iPhone's.
    func testWhatIsBesideTheWordsOfARow() throws {
        func wide(_ index: [String]?, edits: Bool) throws -> CGFloat {
            let t = UITableView(), d = Rows()
            (t.dataSource, d.index, t.isEditing) = (d, index, edits)
            shows(t, CGSize(width: 402, height: 300))
            return try withExtendedLifetime(d) { try XCTUnwrap(Asked.tree().first { $0.kind == .staticText && $0.label == "Row" }).frame.width }
        }
        XCTAssertEqual(try wide(nil, edits: false), 366)
        XCTAssertEqual(try wide(["A", "B"], edits: false), 359)
        XCTAssertEqual(try wide(nil, edits: true), 287)
    }
    /// What changes a number is half of it each, also where it is drawn smaller than it is.
    func testAWideStepper() throws {
        let s = UIStepper()
        (s.value, s.stepValue) = (5, 1)
        let all = UIStackView(arrangedSubviews: [s])
        all.axis = .vertical
        shows(all, CGSize(width: 402, height: 32))
        XCTAssertEqual(Asked.tree().filter { ["Increment", "Decrement"].contains($0.label) }.map { [$0.frame.minX, $0.frame.width] }, [[0, 201], [201, 201]])
        let f = Finger(CGPoint(x: 100, y: 116), in: window); f.down(); f.up()
        XCTAssertEqual(s.value, 4)
    }
    /// As high in every language, and no wider than what it says and a little.
    func testAButtonThatPastes() {
        let b = UIPasteControl()
        XCTAssertEqual(b.intrinsicContentSize.width, 262 / 3, accuracy: 0.4)
        XCTAssertEqual(b.intrinsicContentSize.height, 103 / 3, accuracy: 0.01)
        speaking("ar") { XCTAssertEqual(UIPasteControl().intrinsicContentSize.height, 103 / 3, accuracy: 0.01) }
    }
    /// The name of a control and what is beside it keep others away as the control does, and words do so by how high the lines of the language are.
    func testWhatIsBetweenControls() throws {
        func tops(_ l: String?) throws -> [CGFloat] {
            UIFont.speaks(l)
            defer { UIFont.speaks(nil) }
            window.rootViewController = UIHostingController(rootView: VStack {
                Text("Word"); Toggle("A", isOn: .constant(true)); Toggle("B", isOn: .constant(true)); Stepper("C", value: .constant(1)); ColorPicker("D", selection: .constant(.red)); DatePicker("E", selection: .constant(.now))
                Color.red.frame(height: 10).accessibilityElement().accessibilityLabel("Plain"); Text("Last")
            })
            window.isHidden = false; window.layoutIfNeeded()
            let all = Asked.tree()
            func f(_ n: String, _ k: Kind) throws -> CGRect { try XCTUnwrap(all.first { $0.kind == k && $0.label == n }, n).frame }
            let word = try f("Word", .staticText), a = try f("A", .switch), b = try f("B", .switch), plain = try XCTUnwrap(all.first { $0.label == "Plain" }).frame, last = try f("Last", .staticText)
            return [a.minY - word.maxY, b.minY - a.maxY, last.minY - plain.maxY].map { ($0 * 3).rounded() / 3 }
        }
        // Where a word begins depends on what is before it, up to a pixel.
        for (l, all) in [(nil, [32 / 3, 8, 19 / 3]), ("ar", [38 / 3, 8, 23 / 3]), ("hi", [15, 8, 26 / 3])] as [(String?, [CGFloat])] {
            for (own, apples) in zip(try tops(l), all) { XCTAssertEqual(own, apples, accuracy: 0.34, l ?? "en") }
        }
    }
}
