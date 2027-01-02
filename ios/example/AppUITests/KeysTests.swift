import XCTest

/// The keyboard has the keys of the language that the phone speaks, where Apple's simulator has them.
final class KeysTests: XCTestCase {
    private func launched(_ language: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "worded", "-AppleLanguages", "(\(language))"]
        app.launch()
        app.searchFields.firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        return app
    }
    private func type(_ keys: [String], _ app: XCUIApplication) { for k in keys { app.keyboards.keys[k].tap() } }
    private func written(_ app: XCUIApplication) -> String? { app.searchFields.firstMatch.value as? String }

    func testArabicOnes() {
        let app = launched("ar"), keys = app.keyboards
        // From left to right as on the keys of a table, eleven in a row; the signs over letters have their own.
        XCTAssertEqual(keys.keys["ض"].frame.minX, 4.67, accuracy: 0.5)
        XCTAssertEqual(keys.keys["ج"].frame.maxX, 399.67, accuracy: 0.5)
        XCTAssertTrue(keys.buttons["\u{64B}"].exists)
        XCTAssertFalse(keys.buttons["shift"].exists)
        type(["س", "ل", "ا", "م"], app)
        XCTAssertEqual(written(app), "سلام")
        // The one that takes away is at the right all the same.
        XCTAssertGreaterThan(keys.keys["delete"].frame.minX, keys.keys["ى"].frame.maxX)
        keys.keys["delete"].tap()
        XCTAssertEqual(written(app), "سلا")
        keys.keys["more"].firstMatch.tap()
        type(["١", "؟"], app)
        XCTAssertEqual(written(app), "سلا١؟")
    }
    /// A key that is held down offers what is akin to its letter, the letter itself first.
    func testWhatAKeyOffers() {
        let app = launched("ar"), key = app.keyboards.keys["ب"]
        let from = key.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 1, thenDragTo: from.withOffset(CGVector(dx: 34, dy: -40)))
        XCTAssertEqual(written(app), "پ")
    }
    /// The globe goes to the English keyboard that is beside one without Latin letters, and back.
    func testTheGlobe() {
        let app = launched("he"), globe = app.buttons["Next keyboard"]
        XCTAssertTrue(app.keyboards.keys["ש"].exists)
        // The one that takes away is in the first row of these.
        XCTAssertEqual(app.keyboards.keys["delete"].frame.minY, app.keyboards.keys["ק"].frame.minY, accuracy: 2)
        globe.tap()
        XCTAssertTrue(app.keyboards.keys["q"].exists || app.keyboards.keys["Q"].exists)
        XCTAssertFalse(app.keyboards.keys["ש"].exists)
        globe.tap()
        type(["ש", "ל"], app)
        XCTAssertEqual(written(app), "של")
    }
    /// The row of words over what is chosen begins at the right, too, and is as high as the language's letters need.
    func testTheWordsOverAChoice() {
        let app = launched("ar")
        type(["س", "ل"], app)
        app.searchFields.firstMatch.press(forDuration: 1)
        let one = app.menuItems["تحديد"].frame, all = app.menuItems["تحديد الكل"].frame
        XCTAssertGreaterThan(one.minX, all.minX)
        XCTAssertEqual(one.height, 46)
    }
    func testWhereLatinLettersStand() {
        var app = launched("fr")
        XCTAssertLessThan(app.keyboards.keys["A"].frame.minX, app.keyboards.keys["Z"].frame.minX)
        XCTAssertEqual(app.keyboards.keys["A"].frame.minY, app.keyboards.keys["Z"].frame.minY)
        XCTAssertFalse(app.buttons["Next keyboard"].exists)
        app = launched("de")
        XCTAssertTrue(app.keyboards.keys["Ü"].exists)
        XCTAssertLessThan(app.keyboards.keys["Y"].frame.minX, app.keyboards.keys["X"].frame.minX)
    }
}
