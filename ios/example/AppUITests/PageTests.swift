import XCTest

/// What a test finds in a page, and does there.
final class PageTests: XCTestCase {
    private let app = XCUIApplication()
    private var page: XCUIElement { app.webViews.firstMatch }

    override func setUp() { continueAfterFailure = false }
    private func open(_ name: String, _ first: String) {
        app.launchArguments = ["-screen", "page", "-page", name]
        app.launch()
        XCTAssertTrue(page.staticTexts[first].waitForExistence(timeout: 10))
    }

    func testAFormIsFilledIn() {
        open("form", "Who are you?")
        let name = page.textFields["Name"]
        XCTAssertEqual(name.placeholderValue, "Anybody")
        name.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        name.typeText("Ana")
        XCTAssertEqual(name.value as? String, "Ana")
        XCTAssertTrue(page.secureTextFields["Secret"].exists)
        let agree = page.switches["I agree"]
        XCTAssertEqual(agree.value as? String, "0")
        agree.tap()
        XCTAssertEqual(agree.value as? String, "1")
        page.buttons["Send"].tap()
        XCTAssertTrue(page.staticTexts["Ana true"].waitForExistence(timeout: 2))
    }

    func testALinkIsFollowed() {
        open("form", "Who are you?")
        page.links["about it"].tap()
        XCTAssertTrue(page.staticTexts["Another page"].waitForExistence(timeout: 5))
        XCTAssertFalse(page.links["about it"].exists)
    }

    func testWhatIsFarBelowIsScrolledTo() {
        open("form", "Who are you?")
        let far = page.buttons["Far below"]
        XCTAssertTrue(far.exists)
        XCTAssertFalse(far.isHittable)
        far.tap()
        XCTAssertTrue(page.buttons["Found"].waitForExistence(timeout: 2))
    }

    /// A swipe goes as far as what it is on is high, and a line of text is too low for one.
    private func drag(_ name: String, _ x: CGFloat, _ y: CGFloat) {
        let from = page.staticTexts[name].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0, thenDragTo: from.withOffset(CGVector(dx: x, dy: y)))
    }

    func testAFingerMovesThePartThatIsUnderIt() {
        open("parts", "Plain")
        let first = page.staticTexts["Row 0"].frame.minY, plain = page.staticTexts["Plain"].frame.minY
        drag("Row 4", 0, -120)
        XCTAssertTrue(page.staticTexts["list true"].waitForExistence(timeout: 2))
        XCTAssertLessThan(page.staticTexts["Row 0"].frame.minY, first - 100)
        drag("Wide", -100, 0)
        XCTAssertTrue(page.staticTexts["row true"].waitForExistence(timeout: 2))
        XCTAssertEqual(page.staticTexts["Plain"].frame.minY, plain)
        XCTAssertFalse(page.staticTexts["page true"].exists)
        // What is under a finger is what the page shows there.
        let row = page.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Row'")).allElementsBoundByIndex.first { $0.isHittable }
        row?.tap()
        XCTAssertTrue(page.staticTexts["Chosen"].waitForExistence(timeout: 2))
    }

    func testAPageKeepsTheFingersThatItWants() {
        open("parts", "Plain")
        drag("Pad", 0, -60)
        XCTAssertTrue(page.staticTexts["moved"].waitForExistence(timeout: 2))
        drag("Kept", 0, -60)
        XCTAssertFalse(page.staticTexts["page true"].exists)
        drag("Plain", 0, -60)
        XCTAssertTrue(page.staticTexts["page true"].waitForExistence(timeout: 2))
    }

    func testPagesArePulledInFromTheEdges() {
        open("form", "Who are you?")
        page.links["about it"].tap()
        XCTAssertTrue(page.staticTexts["Another page"].waitForExistence(timeout: 2))
        page.links["On"].tap()
        XCTAssertTrue(page.staticTexts["The last page"].waitForExistence(timeout: 2))
        func pulls(_ from: CGFloat, _ to: CGFloat) { app.coordinate(withNormalizedOffset: CGVector(dx: from, dy: 0.5)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: to, dy: 0.5))) }
        // Not far enough
        pulls(0.005, 0.15)
        XCTAssertTrue(page.staticTexts["The last page"].exists)
        pulls(0.005, 0.9)
        XCTAssertTrue(page.staticTexts["Another page"].waitForExistence(timeout: 2))
        pulls(0.995, 0.1)
        XCTAssertTrue(page.staticTexts["The last page"].waitForExistence(timeout: 2))
    }
    func testThePhoneShowsWhatThereIsToChoose() {
        open("choices", "Choices")
        page.buttons["Fruit"].tap()
        XCTAssertTrue(app.buttons["Cherry"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["Pear"].isEnabled)
        app.buttons["Cherry"].tap()
        XCTAssertTrue(page.staticTexts["fruit input fruit change Cherry fruit blur"].waitForExistence(timeout: 2))
    }
    func testSeveralOptionsAreChosenOneAfterAnother() {
        open("choices", "Choices")
        page.descendants(matching: .any)["Many"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Two"].waitForExistence(timeout: 2))
        app.buttons["Two"].tap()
        app.buttons["Three"].tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        XCTAssertTrue(page.staticTexts["many input many change Two many input many change Two,Three many blur"].waitForExistence(timeout: 2))
    }
    func testFilesAreTakenFromWhereThePhoneHasThem() {
        open("choices", "Choices")
        page.descendants(matching: .any)["File"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Choose File"].waitForExistence(timeout: 2))
        // Plain text is no picture.
        XCTAssertFalse(app.buttons["Photo Library"].exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        XCTAssertTrue(page.staticTexts["file blur"].waitForExistence(timeout: 2))
    }
    func testADayIsChosenInAPicker() {
        open("choices", "Choices")
        page.descendants(matching: .any)["Day"].firstMatch.tap()
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 2))
        app.datePickers.buttons["Friday, March 12"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(page.staticTexts["day input day change 2027-03-12 day blur"].waitForExistence(timeout: 2))
    }

    private func browses(_ button: String) {
        app.launchArguments = ["-screen", "browsing"]
        app.launch()
        app.buttons[button].tap()
    }
    func testSafariOverTheApp() {
        browses("Read")
        XCTAssertTrue(page.staticTexts["Who are you?"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Reload"].exists && app.buttons["Open in Safari"].isEnabled && !app.buttons["Back"].isEnabled)
        page.links["Next"].tap()
        XCTAssertTrue(page.staticTexts["The next page"].waitForExistence(timeout: 5))
        app.buttons["Back"].tap()
        XCTAssertTrue(page.staticTexts["Who are you?"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["loaded true, finished"].waitForExistence(timeout: 5))
    }
    func testSomebodySignsInOnAPage() {
        browses("Sign in")
        let asked = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        XCTAssertTrue(asked.waitForExistence(timeout: 5))
        XCTAssertTrue(asked.label.hasSuffix("Wants to Use “127.0.0.1” to Sign In"))
        asked.buttons["Continue"].tap()
        XCTAssertTrue(page.links["It is me"].waitForExistence(timeout: 10))
        page.links["It is me"].tap()
        XCTAssertTrue(app.staticTexts["example-app://back?code=7"].waitForExistence(timeout: 5))
    }
    func testSomebodyGoesAwayInsteadOfSigningIn() {
        browses("Sign in alone")
        XCTAssertTrue(page.links["It is me"].waitForExistence(timeout: 10))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["canceled"].waitForExistence(timeout: 5))
    }
}
