import XCTest

/// What a test finds in a page, and does there. A page takes the time that it takes, and the tests of a class go one after the
/// other: so there is a class for each thing that is done.
class PageCase: XCTestCase {
    let app = XCUIApplication()
    var page: XCUIElement { app.webViews.firstMatch }

    override func setUp() { continueAfterFailure = false }
    func open(_ name: String, _ first: String, _ more: String...) {
        app.launchArguments = ["-screen", "page", "-page", name] + more
        app.launch()
        XCTAssertTrue(page.staticTexts[first].waitForExistence(timeout: 10))
    }
}

final class PageTests: PageCase {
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
        XCTAssertTrue(page.links["about it"].hasFocus)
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
}

final class PageChoiceTests: PageCase {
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
}

final class PageHeldTests: PageCase {
    func testALinkThatIsHeldHasAMenu() {
        open("holds", "said")
        page.links["Theirs"].press(forDuration: 1)
        XCTAssertTrue(app.buttons["Copy"].waitForExistence(timeout: 2))
        app.buttons["Open"].tap()
        XCTAssertTrue(page.staticTexts["Another page"].waitForExistence(timeout: 2))
    }
    func testAnAppMakesTheMenuOfALink() {
        open("holds", "said")
        page.links["Ours"].press(forDuration: 1)
        XCTAssertTrue(app.buttons["Ours of true"].waitForExistence(timeout: 2))
        app.buttons["Ours of true"].tap()
        let said = page.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'said' AND label CONTAINS 'comes' AND label CONTAINS 'ours' AND label CONTAINS 'ends'")).firstMatch
        XCTAssertTrue(said.waitForExistence(timeout: 2))
        XCTAssertFalse(page.staticTexts["The last page"].exists)
        // One that doesn't want a menu is a link like any other.
        page.links["Kept"].press(forDuration: 1)
        XCTAssertTrue(page.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'kept'")).firstMatch.waitForExistence(timeout: 2))
    }
    /// As large as its file says, not as the page shows it; in a frame too.
    func testAPictureThatIsHeldIsCopied() {
        open("holds", "said")
        page.images["Blue"].press(forDuration: 1)
        XCTAssertTrue(app.buttons["Save to Photos"].waitForExistence(timeout: 2))
        app.buttons["Copy"].tap()
        let said = { (t: String) in self.page.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", t)).firstMatch.waitForExistence(timeout: 2) }
        XCTAssertTrue(said("40 by 20 ends") || said("ends 40 by 20"))
        page.images["Inner"].press(forDuration: 1)
        XCTAssertTrue(app.buttons["Share…"].waitForExistence(timeout: 2))
        app.buttons["Copy"].tap()
        XCTAssertTrue(page.staticTexts.matching(NSPredicate(format: "label MATCHES '.*40 by 20.*40 by 20.*'")).firstMatch.waitForExistence(timeout: 2))
    }
}

final class PageWordTests: PageCase {
    func testAWordIsChosenAndCopied() {
        open("holds", "said")
        page.staticTexts["word"].press(forDuration: 1)
        XCTAssertTrue(app.menuItems["Copy"].waitForExistence(timeout: 2))
        app.menuItems["Copy"].tap()
        XCTAssertTrue(page.staticTexts["said copy"].waitForExistence(timeout: 2))
        page.textFields["Field"].press(forDuration: 1)
        XCTAssertTrue(app.menuItems["Paste"].waitForExistence(timeout: 2))
        app.menuItems["Paste"].tap()
        XCTAssertEqual(page.textFields["Field"].value as? String, "word")
    }
    func testWhatIsWrittenInAPageIsChosenAndCut() {
        open("holds", "said")
        let field = page.textFields["Field"]
        field.tap()
        // A text begins with a large letter, and only that.
        XCTAssertTrue(app.keyboards.keys["Q"].waitForExistence(timeout: 5))
        field.typeText("ab cd")
        XCTAssertTrue(app.keyboards.keys["q"].waitForExistence(timeout: 2))
        // A tap within a word goes to the end of it that is nearer.
        field.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 13, dy: 10)).tap()
        app.typeText("x")
        XCTAssertEqual(field.value as? String, "abx cd")
        field.press(forDuration: 1)
        XCTAssertTrue(app.menuItems["Select All"].waitForExistence(timeout: 2))
        app.menuItems["Select All"].tap()
        XCTAssertTrue(app.menuItems["Cut"].waitForExistence(timeout: 2))
        app.menuItems["Cut"].tap()
        XCTAssertEqual(field.value as? String ?? "", "")
        field.press(forDuration: 1)
        XCTAssertTrue(app.menuItems["Paste"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.menuItems["Select All"].exists)
    }
    func testAScriptWritesToThePasteboard() {
        open("holds", "said")
        page.links["Theirs"].tap()
        XCTAssertTrue(page.buttons["Write"].waitForExistence(timeout: 2))
        page.buttons["Write"].tap()
        XCTAssertTrue(page.staticTexts["written"].waitForExistence(timeout: 2))
        page.textFields["Field"].press(forDuration: 1)
        XCTAssertTrue(app.menuItems["Paste"].waitForExistence(timeout: 2))
        app.menuItems["Paste"].tap()
        XCTAssertEqual(page.textFields["Field"].value as? String, "from a script")
    }
}

final class PagePlayTests: PageCase {
    func testAFilmPlaysWhereItIs() {
        open("films", "said", "-inline", "YES")
        page.buttons["Play"].firstMatch.tap()
        XCTAssertTrue(page.staticTexts["said play"].waitForExistence(timeout: 2))
        XCTAssertTrue(page.buttons["Enter Full Screen"].exists && page.buttons["Mute"].exists && page.sliders["Current Time"].exists)
        page.buttons["Pause"].firstMatch.tap()
        XCTAssertTrue(page.staticTexts["said play pause"].waitForExistence(timeout: 2))
    }
    func testAFilmThatMayNotPlayWhereItIs() {
        open("films", "said")
        page.buttons["Play"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 5) || { app.tap(); return app.buttons["Close"].waitForExistence(timeout: 2) }())
        app.buttons["Close"].tap()
        XCTAssertTrue(page.staticTexts["said play beginfullscreen pause endfullscreen"].waitForExistence(timeout: 5))
    }
    func testAPartOfAPageFillsTheScreen() {
        open("films", "said")
        page.buttons["Fill"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.webViews.firstMatch.frame, app.frame)
        XCTAssertFalse(page.staticTexts["said"].exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(page.staticTexts["said filled true filled false"].waitForExistence(timeout: 5))
    }
}

final class PageBrowserTests: PageCase {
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

final class PageKeyTests: PageCase {
    /// The phone's own bar finds words in a page that SwiftUI shows, and what it goes to is above the keys.
    func testTheBarFindsWords() {
        let app = XCUIApplication(), page = app.webViews
        app.launchArguments = ["-screen", "finding"]
        app.launch()
        XCTAssertTrue(page.staticTexts["Nobody else"].waitForExistence(timeout: 10))
        app.buttons["Find"].tap()
        let field = app.searchFields["find.searchField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("fox")
        XCTAssertTrue(app.staticTexts["1 of 3"].waitForExistence(timeout: 5))
        app.buttons["Previous Result"].tap()
        XCTAssertTrue(app.staticTexts["3 of 3"].waitForExistence(timeout: 5))
        let last = page.staticTexts["The last"]
        for _ in 0 ..< 50 where last.frame.maxY > field.frame.minY { Thread.sleep(forTimeInterval: 0.1) }
        XCTAssertLessThan(last.frame.maxY, field.frame.minY)
        app.buttons["Close"].tap()
        // The app hears that it is gone.
        XCTAssertTrue(app.buttons["Find"].waitForExistence(timeout: 5))
    }

    /// A page makes room for the phone's keys: what is written into is over them, small letters are made larger, and the page hears how much of it is left.
    func testAPageHearsHowThePhoneIsHeld() {
        open("turned", "0; 402 x 874; high; true;")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(page.staticTexts["90; 402 x 874; wide; true; orientationchange, resize, visual"].waitForExistence(timeout: 5))
        // No size is another one, half round.
        XCUIDevice.shared.orientation = .landscapeRight
        XCTAssertTrue(page.staticTexts["-90; 402 x 874; wide; true; orientationchange, resize, visual, orientationchange"].waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(page.staticTexts["0; 402 x 874; high; true; orientationchange, resize, visual, orientationchange, orientationchange, resize, visual"].waitForExistence(timeout: 5))
    }
    func testFieldsAreOverTheKeys() {
        open("keys", "whole")
        func rests(_ e: XCUIElement, over keys: XCUIElement) {
            for _ in 0 ..< 50 where e.frame.maxY > keys.frame.minY { Thread.sleep(forTimeInterval: 0.1) }
            XCTAssertLessThan(e.frame.maxY, keys.frame.minY)
        }
        let low = page.textFields["Low"], small = page.textFields["Small"], grows = page.textViews["Grows"], done = app.toolbars.buttons["Done"], was = (low.frame, small.frame)
        low.tap()
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        rests(low, over: done)
        XCTAssertTrue(page.staticTexts["less"].waitForExistence(timeout: 5))
        XCTAssertEqual(low.frame.width, was.0.width, accuracy: 1)
        grows.tap()
        for _ in 0 ..< 10 { grows.typeText("more\n") }
        rests(grows, over: done)
        // Nothing stands before the caret of an empty line, as little as before.
        for _ in 0 ..< 4 { grows.typeText("\n") }
        rests(grows, over: done)
        done.tap()
        XCTAssertTrue(page.staticTexts["whole"].waitForExistence(timeout: 5))
        // One in a frame gets the keys too.
        let inner = page.textFields["Inner"]
        inner.tap()
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        rests(inner, over: done)
        inner.typeText("within")
        XCTAssertEqual(inner.value as? String, "within")
        done.tap()
        XCTAssertTrue(page.staticTexts["whole"].waitForExistence(timeout: 5))
        small.tap()
        XCTAssertTrue(page.staticTexts["less and larger"].waitForExistence(timeout: 5))
        XCTAssertEqual(small.frame.width, was.1.width * 1.6, accuracy: 2)
        app.toolbars.buttons["Previous"].tap()
        XCTAssertTrue(page.staticTexts["less"].waitForExistence(timeout: 5))
        app.typeText("up")
        XCTAssertEqual(low.value as? String, "up")
    }
}
