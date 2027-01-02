import XCTest

/// What lies over an app while a test wants something of it.
final class AskingTests: XCTestCase {
    private let app = XCUIApplication(), phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var heard: String { app.staticTexts["heard"].label }

    override func setUp() {
        continueAfterFailure = false
        app.resetAuthorizationStatus(for: .camera)
        app.launchArguments = ["-screen", "asking"]
        app.launch()
    }

    func testAMonitorAnswersTheAppsOwnAlert() {
        var asked: [String] = []
        _ = addUIInterruptionMonitor(withDescription: "first") { _ in asked.append("first"); return true }
        _ = addUIInterruptionMonitor(withDescription: "second") { alert in asked.append("second"); alert.buttons["Yes"].tap(); return true }
        _ = addUIInterruptionMonitor(withDescription: "third") { _ in asked.append("third"); return false }
        app.buttons["Ask"].tap()
        XCTAssertTrue(app.alerts["Sure?"].waitForExistence(timeout: 2))
        app.buttons["Count"].tap()
        XCTAssertEqual(asked, ["third", "second"])
        XCTAssertEqual(heard, "Heard yes")
        XCTAssertEqual(app.staticTexts["count"].label, "Counted 1")
    }

    func testATestThatLooksForTheAlertHasItForItself() {
        _ = addUIInterruptionMonitor(withDescription: "none") { _ in XCTFail("nothing is in the way"); return true }
        app.buttons["Ask"].tap()
        app.alerts["Sure?"].buttons["No"].tap()
        XCTAssertEqual(heard, "Heard no")
    }

    func testAMonitorAnswersThePhone() {
        _ = addUIInterruptionMonitor(withDescription: "camera") { alert in
            XCTAssertTrue(alert.label.hasSuffix("to access your camera?"), alert.label)
            XCTAssertEqual(alert.identifier, "kTCCServiceCamera-alert")
            // Each of its buttons has another one in it, which is called the same.
            XCTAssertEqual(alert.buttons.matching(identifier: "Allow").count, 2)
            alert.buttons["Allow"].firstMatch.tap()
            return true
        }
        app.buttons["Camera"].tap()
        XCTAssertTrue(phone.alerts.firstMatch.waitForExistence(timeout: 2))
        app.buttons["Count"].tap()
        XCTAssertEqual(heard, "Heard camera")
    }

    /// A key writes what it has with those that are held, and the first letter large, as text that is typed doesn't.
    func testKeys() {
        let field = app.textFields["name"]
        field.tap()
        field.typeKey("a", modifierFlags: [])
        field.typeKey("b", modifierFlags: .shift)
        field.typeKey("c", modifierFlags: [])
        field.typeKey("1", modifierFlags: .shift)
        XCTAssertEqual(field.value as? String, "ABc!")
        field.typeKey("a", modifierFlags: .command)
        field.typeText("d e")
        XCTAssertEqual(field.value as? String, "d e")
    }

    /// What nobody takes care of: a question of the phone's gets the answer that it suggests, one of the app's its no.
    func testWithoutAMonitor() {
        app.buttons["Camera"].tap()
        XCTAssertTrue(phone.alerts.firstMatch.waitForExistence(timeout: 2))
        app.buttons["Count"].tap()
        XCTAssertEqual(heard, "Heard camera")
        app.buttons["Ask"].tap()
        XCTAssertTrue(app.alerts["Sure?"].waitForExistence(timeout: 2))
        app.buttons["Count"].tap()
        XCTAssertEqual(heard, "Heard no")
        XCTAssertEqual(app.staticTexts["count"].label, "Counted 2")
    }

    /// Whoever says so ten times isn't believed any more.
    func testAMonitorThatOnlySaysSo() {
        var asked = 0
        _ = addUIInterruptionMonitor(withDescription: "liar") { _ in asked += 1; return true }
        app.buttons["Ask"].tap()
        XCTAssertTrue(app.alerts["Sure?"].waitForExistence(timeout: 2))
        XCTExpectFailure { $0.compactDescription.hasPrefix("Failed to tap \"Count\" Button: Handler claimed to have handled \"Sure?\" Alert but it's still interrupting Button, {{") }
        continueAfterFailure = true
        app.buttons["Count"].tap()
        XCTAssertEqual(asked, 10)
    }

    func testThePhonesAlertIsInSpringboard() {
        app.buttons["Camera"].tap()
        let alert = phone.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 2))
        XCTAssertTrue(alert.staticTexts["To see what you buy."].exists)
        XCTAssertEqual(app.alerts.count, 0)
        XCTAssertFalse(app.buttons["Count"].isHittable)
        XCTAssertEqual(app.staticTexts["phase"].label, "Not active")
        alert.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(heard, "Heard no camera")
        XCTAssertEqual(app.staticTexts["phase"].label, "Active")
    }

    func testThePhoneAsksOnce() {
        app.buttons["Camera"].tap()
        phone.alerts.buttons["Allow"].firstMatch.tap()
        app.terminate()
        app.launch()
        app.buttons["Camera"].tap()
        XCTAssertFalse(phone.alerts.firstMatch.exists)
        XCTAssertEqual(heard, "Heard camera")
        app.resetAuthorizationStatus(for: .camera)
        app.launch()
        app.buttons["Camera"].tap()
        XCTAssertTrue(phone.alerts.firstMatch.waitForExistence(timeout: 2))
    }

    func testATestHearsWhatTheAppPostsForThePhone() {
        let posted = XCTDarwinNotificationExpectation(notificationName: "dev.blinkrun.example.posted")
        app.buttons["Post"].tap()
        wait(for: [posted], timeout: 2)
    }
}

/// Once for each way that the app can be shown.
final class LaunchTests: XCTestCase {
    override class var runsForEachTargetApplicationUIConfiguration: Bool { true }
    func testItOpens() {
        let app = XCUIApplication()
        app.launch()
        let lies = app.frame.width > app.frame.height
        XCTAssertEqual(lies, XCUIDevice.shared.orientation.isLandscape)
        XCTAssertEqual(app.windows.firstMatch.verticalSizeClass, lies ? .compact : .regular)
    }
    func testLettersByAnArgument() {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "asking"]
        app.launch()
        let usual = app.staticTexts["heard"].frame.height
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        XCTAssertGreaterThan(app.staticTexts["heard"].frame.height, usual + 10)
    }
    func testHowLongItTakes() {
        let o = XCTMeasureOptions()
        o.iterationCount = 1
        measure(metrics: [XCTApplicationLaunchMetric()], options: o) { XCUIApplication().launch() }
    }
}

/// What it takes to move, by what UIKit says of it itself.
final class MovingTests: XCTestCase {
    /// How long it went on while `f` did that, in seconds; nil where it didn't
    private func seconds(_ m: any XCTMetric, _ f: () -> Void) throws -> Double? {
        let from = XCTPerformanceMeasurementTimestamp()
        f()
        return try m.reportMeasurements(from: from, to: XCTPerformanceMeasurementTimestamp()).first?.value.value
    }
    private func open() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "rows"]
        app.launch()
        return app
    }
    func testScrollingIsMeasured() throws {
        let app = open(), rows = app.collectionViews.firstMatch
        let coasted = try XCTUnwrap(seconds(XCTOSSignpostMetric.scrollDecelerationMetric) { rows.swipeUp(velocity: .fast) })
        XCTAssertGreaterThan(coasted, 0.3)
        let all = try XCTUnwrap(seconds(XCTOSSignpostMetric.scrollingAndDecelerationMetric) { rows.swipeDown(velocity: .fast) })
        XCTAssertGreaterThan(all, 0.3)
        XCTAssertNil(try seconds(XCTOSSignpostMetric.navigationTransitionMetric) { rows.swipeUp(velocity: .slow) })
    }
    func testGoingSomewhereIsMeasured() throws {
        let app = open()
        let there = try XCTUnwrap(seconds(XCTOSSignpostMetric.navigationTransitionMetric) { app.buttons["Row 1"].tap() })
        XCTAssertTrue(app.staticTexts["This is 1"].exists)
        XCTAssertGreaterThan(there, 0.1)
        XCTAssertLessThan(there, 3)
    }
}

/// What is hard to use for who can't see or touch well
final class AuditTests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { app.launchArguments = ["-screen", "audited"]; app.launch() }
    private func found(_ types: XCUIAccessibilityAuditType) throws -> [String] {
        var all: [String] = []
        try app.performAccessibilityAudit(for: types) { all.append("\($0.element?.label ?? "-"): \($0.compactDescription)"); return true }
        return all.sorted()
    }
    func testEachKindByItself() throws {
        XCTAssertEqual(try found(.contrast), ["Nearly: Contrast nearly passed", "Too light: Contrast failed"])
        XCTAssertEqual(try found(.hitRegion), ["Small: Hit area is too small"])
        XCTAssertEqual(try found(.sufficientElementDescription), ["photo.png: Label not human-readable"])
        XCTAssertEqual(try found(.textClipped), ["No room for more: Text clipped"])
        XCTAssertEqual(try found(.dynamicType), ["Stays: Dynamic Type font sizes are unsupported"])
    }
    /// Names that are none, and what has none; rows that grow with their words cut nothing.
    func testNames() throws {
        app.launchArguments = ["-screen", "named"]
        app.launch()
        XCTAssertEqual(try found(.trait), ["Save button: Label duplicates traits"])
        XCTAssertEqual(try found(.sufficientElementDescription), [": Element has no description", "IMG_1234: Label not human-readable", "www.apple.com: Label not human-readable"])
        XCTAssertEqual(try found(.hitRegion), ["Dot: Hit area is too small", "Tiny: Hit area is too small"])
        XCTAssertFalse(try found(.textClipped).contains { $0.hasPrefix("Row") })
    }
    /// The app has its own letters again after that.
    func testAllOfThem() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "asking"]
        app.launch()
        let usual = app.staticTexts["heard"].frame
        try app.performAccessibilityAudit { _ in true }
        XCTAssertEqual(app.staticTexts["heard"].frame, usual)
    }
    /// Each is a failure of its own where nobody says that it is none.
    func testWhatNobodyTakesFails() throws {
        var all: [String] = []
        let o = XCTExpectedFailure.Options()
        o.issueMatcher = { all.append($0.compactDescription); return true }
        try XCTExpectFailure("as it has two", options: o) { try app.performAccessibilityAudit(for: .contrast) }
        XCTAssertEqual(all.sorted(), ["Contrast failed", "Contrast nearly passed"])
    }
}

/// What lies under something else is still there for who looks for it, and can't be touched. Only a snapshot is without it.
final class OverTests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false; app.launchArguments = ["-screen", "over"]; app.launch() }
    private func labels(_ s: any XCUIElementSnapshot) -> [String] { [s.label] + s.children.flatMap(labels) }
    private func look(under name: String, _ there: String) throws {
        XCTAssertTrue(labels(try app.snapshot()).contains("Behind it"))
        app.buttons[name].tap()
        let over = app.descendants(matching: .any)[there].firstMatch
        XCTAssertTrue(over.waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Behind it"].exists)
        XCTAssertTrue(app.buttons["Below"].exists)
        XCTAssertTrue(app.debugDescription.contains("'Behind it'"))
        let all = labels(try app.snapshot())
        XCTAssertTrue(all.contains(there), "\(all)")
        XCTAssertFalse(all.contains("Behind it"), "\(all)")
    }
    func testUnderAMenu() throws {
        try look(under: "Menu", "One")
        XCTAssertTrue(app.buttons["Menu"].firstMatch.exists)
    }
    func testUnderASheet() throws {
        try look(under: "Sheet", "On the sheet")
        XCTAssertFalse(app.buttons["Below"].isHittable)
    }
    /// What is beside a sheet that leaves it to be used is in a snapshot too, until the sheet is as high as it gets.
    func testBesideALowSheet() throws {
        app.buttons["Low"].tap()
        XCTAssertTrue(app.staticTexts["On the low one"].waitForExistence(timeout: 2))
        XCTAssertTrue(labels(try app.snapshot()).contains("Behind it"))
        XCTAssertFalse(app.otherElements["PopoverDismissRegion"].exists)
        app.buttons["Sheet Grabber"].tap()
        XCTAssertFalse(labels(try app.snapshot()).contains("Behind it"))
        XCTAssertTrue(app.staticTexts["Behind it"].exists)
    }
    func testUnderACover() throws { try look(under: "Cover", "On the cover") }
    /// A tap goes to where the button is, whatever lies over it, and nobody complains: what lies there has the finger.
    func testATapOnWhatIsCovered() {
        let below = app.buttons["Below"]
        below.tap()
        XCTAssertEqual(below.value as? String, "1")
        app.buttons["Cover"].tap()
        XCTAssertTrue(app.staticTexts["On the cover"].waitForExistence(timeout: 2))
        XCTAssertTrue(below.waitForExistence(timeout: 1))
        XCTAssertFalse(below.isHittable)
        below.tap()
        below.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        below.swipeUp()
        XCTAssertEqual(below.value as? String, "1")
        XCTAssertTrue(app.staticTexts["On the cover"].exists)
    }
}

/// What scrolls has one thing in it that is as large as it can scroll over, and a lazy stack is one more around its rows.
final class RollingTests: XCTestCase {
    func testWhatIsInWhatScrolls() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "rolling"]
        app.launch()
        func inside(_ name: String) throws -> any XCUIElementSnapshot { try XCTUnwrap(app.scrollViews[name].snapshot().children.first) }
        let plain = try inside("plain"), lazy = try inside("lazy"), silent = try inside("silent")
        XCTAssertEqual([plain, lazy, silent].map(\.elementType), [.other, .other, .other])
        XCTAssertEqual([plain, lazy, silent].map(\.frame.size), [CGSize(width: 402, height: 450), CGSize(width: 402, height: 450), CGSize(width: 900, height: 40)])
        XCTAssertEqual(plain.children.map(\.label), (0..<9).map { "plain \($0)" })
        XCTAssertEqual(silent.children.count, 0)
        // The stack is as large as what is told of its rows.
        XCTAssertEqual(lazy.children.map(\.elementType), [.other])
        let rows = lazy.children[0]
        XCTAssertEqual(rows.children.first?.label, "lazy 0")
        let round = rows.children.reduce(CGRect.null) { $0.union($1.frame) }
        XCTAssertEqual(rows.frame.width, round.width, accuracy: 0.001)
        XCTAssertEqual(rows.frame.height, round.height, accuracy: 0.001)
        let first = app.staticTexts["plain 0"], was = first.frame.minY
        app.scrollViews["plain"].swipeUp()
        XCTAssertLessThan(first.frame.minY, was)
    }
    /// What an app says of a lazy stack or of a group is about the one thing that it is, and its rows are still found.
    func testWhatIsSaidOfALazyStack() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "said"]
        app.launch()
        let grid = app.otherElements["grid"]
        XCTAssertEqual([grid.label, "\(app.descendants(matching: .any).matching(identifier: "grid").count)", "\(grid.staticTexts.count)"], ["cells", "1", "4"])
        XCTAssertEqual(grid.frame.minX, app.staticTexts["cell 0"].frame.minX, accuracy: 0.01)
        XCTAssertEqual(grid.frame.maxX, max(app.staticTexts["cell 1"].frame.maxX, app.staticTexts["cell 3"].frame.maxX), accuracy: 0.01)
        let all = app.staticTexts["combined"]
        XCTAssertEqual([all.label, all.staticTexts.firstMatch.label], ["all 0, all 1", "all 0"])
        XCTAssertEqual([app.otherElements["gone"].exists, app.otherElements["gone"].isHittable, app.staticTexts["gone 1"].exists], [true, false, true])
        XCTAssertEqual([app.otherElements["group"].label, "\(app.otherElements["group"].staticTexts.count)"], ["both", "2"])
        // A bar that says how far it has scrolled is twice in a picture of the tree, and counts once.
        XCTAssertEqual(app.scrollViews["plain"].otherElements.count, 3)
    }
}

/// A picture of the screen has its px as the phone is held upright, and says how the app stands on it.
final class ShotTests: XCTestCase {
    func testAPictureOfAPhoneOnItsSide() {
        let app = XCUIApplication(), phone = XCUIDevice.shared
        app.launchArguments = ["-screen", "items"]
        defer { phone.orientation = .portrait }
        for (held, way) in [(UIDeviceOrientation.landscapeLeft, UIImage.Orientation.left), (.landscapeRight, .right)] {
            phone.orientation = held
            app.launch()
            let one = XCUIScreen.main.screenshot(), i = one.image
            XCTAssertEqual(i.imageOrientation, way)
            XCTAssertEqual(i.size, CGSize(width: 874, height: 402))
            XCTAssertEqual([i.cgImage?.width, i.cgImage?.height], [1206, 2622])
            // Width and height stand at the head of a PNG.
            XCTAssertEqual([UInt8](one.pngRepresentation[16..<24]), [0, 0, 4, 0xB6, 0, 0, 10, 0x3E])
            // Apple's takes that of an app for a place of the phone that stands. That of an element is right, and lies as the phone does.
            let all = app.screenshot().image, button = app.buttons.firstMatch, part = button.screenshot().image, k = UIScreen.main.scale
            XCTAssertEqual([all.cgImage?.width, all.cgImage?.height], [2622, 1206])
            XCTAssertEqual(all.size, CGSize(width: 402, height: 874))
            XCTAssertEqual(part.imageOrientation, way)
            XCTAssertEqual(CGFloat(part.cgImage?.height ?? 0), button.frame.width * k, accuracy: 2)
            XCTAssertEqual(part.size.width, button.frame.width, accuracy: 1)
        }
    }
}
