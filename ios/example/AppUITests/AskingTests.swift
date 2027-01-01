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
            XCTAssertTrue(alert.label.contains("Camera"))
            alert.buttons["Allow"].tap()
            return true
        }
        app.buttons["Camera"].tap()
        XCTAssertTrue(phone.alerts.firstMatch.waitForExistence(timeout: 2))
        app.buttons["Count"].tap()
        XCTAssertEqual(heard, "Heard camera")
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
        phone.alerts.buttons["Allow"].tap()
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
        XCTAssertEqual(app.staticTexts.firstMatch.verticalSizeClass, lies ? .compact : .regular)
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
