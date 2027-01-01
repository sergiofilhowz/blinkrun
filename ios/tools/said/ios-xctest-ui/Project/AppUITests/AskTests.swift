import XCTest

final class WInterruptTests: Base {
    private var springboard: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.springboard") }
    private func heard() -> String { app.staticTexts["heard"].label + ", " + app.staticTexts["said"].label }
    private func watch(_ name: String, _ press: String?) {
        _ = addUIInterruptionMonitor(withDescription: name) { e in
            say("monitor \(name): \(e.elementType.rawValue) '\(e.label)' | \(e) | buttons \(e.buttons.allElementsBoundByIndex.map(\.label)) texts \(e.staticTexts.allElementsBoundByIndex.map(\.label))")
            guard let press, e.buttons[press].exists else { return false }
            e.buttons[press].tap()
            return true
        }
    }
    private func interrupt() { app.buttons["Later"].tap(); sleep(2) }
    func testOwnAlertWithAMonitor() { open(); watch("first", nil); watch("second", "Yes"); interrupt(); app.buttons["Say"].tap(); say("then \(heard())") }
    func testOwnAlertWithoutOne() { open(); interrupt(); app.buttons["Say"].tap(); say("then \(heard())") }
    func testOwnAlertThatNobodyWants() { open(); watch("one", nil); watch("two", nil); interrupt(); app.buttons["Say"].tap(); say("then \(heard())") }
    func testOwnAlertThatIsSaidToBeGone() { open(); _ = addUIInterruptionMonitor(withDescription: "liar") { _ in say("liar called"); return true }; interrupt(); app.buttons["Say"].tap(); say("then \(heard())") }
    func testOwnAlertIsRead() { open(); watch("reader", "Yes"); interrupt(); say("read \(app.staticTexts["said"].exists) \(app.buttons["Say"].isHittable)"); say("alert \(app.alerts.firstMatch.label)"); app.alerts.buttons["No"].tap(); say("then \(heard())") }
    func testOwnAlertAndThePhone() { open(); watch("phone", "Yes"); interrupt(); app.tap(); say("then \(heard())") }
    func testOwnAlertAndASwipe() { open(); watch("swipe", "Yes"); interrupt(); app.swipeUp(); say("then \(heard())") }
    func testMonitorThatIsGone() { open(); let m = addUIInterruptionMonitor(withDescription: "gone") { _ in say("gone called"); return true }; say("token \(type(of: m))"); removeUIInterruptionMonitor(m); interrupt(); app.buttons["Say"].tap(); say("then \(heard())") }
    func testACameraWithAMonitor() {
        app.resetAuthorizationStatus(for: .camera)
        open(); watch("camera", "Allow"); watch("camera, OK", "OK")
        app.buttons["Camera"].tap(); sleep(2)
        say("springboard \(springboard.alerts.count) app \(app.alerts.count)")
        app.buttons["Say"].tap()
        say("then \(heard())")
    }
    func testACameraWithoutOne() { app.resetAuthorizationStatus(for: .camera); open(); app.buttons["Camera"].tap(); sleep(2); app.buttons["Say"].tap(); say("then \(heard())") }
    func testAMicrophoneBySpringboard() {
        open()
        app.resetAuthorizationStatus(for: .microphone)
        say("state after the reset \(app.state.rawValue)")
        open()
        app.buttons["Microphone"].tap()
        let a = springboard.alerts.firstMatch
        say("there \(a.waitForExistence(timeout: 5)) '\(a.label)' buttons \(a.buttons.allElementsBoundByIndex.map(\.label)) texts \(a.staticTexts.allElementsBoundByIndex.map(\.label)) frame \(a.frame)")
        say("tree \(plain(a.debugDescription))")
        say("app behind: exists \(app.buttons["Say"].exists) hittable \(app.buttons["Say"].isHittable) state \(app.state.rawValue)")
        a.buttons.element(boundBy: 0).tap()
        say("then \(heard())")
        app.buttons["Microphone"].tap()
        sleep(1)
        say("again: alerts \(springboard.alerts.count) \(heard())")
    }
    func testNotifications() {
        open()
        app.buttons["Notify"].tap()
        let a = springboard.alerts.firstMatch
        say("there \(a.waitForExistence(timeout: 5)) '\(a.label)' buttons \(a.buttons.allElementsBoundByIndex.map { "\($0.label) \($0.frame)" }) texts \(a.staticTexts.allElementsBoundByIndex.map { "\($0.label) \($0.frame)" }) frame \(a.frame)")
        if a.exists { let p = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); p.name = "permission"; p.lifetime = .keepAlways; add(p); a.buttons["Allow"].tap() }
        say("then \(heard())")
    }
}
final class XActivityTests: Base {
    func testEverything() {
        open()
        app.buttons["Say"].tap(); app.buttons["Say"].doubleTap(); app.buttons["Say"].press(forDuration: 0.3)
        app.swipeUp(); app.swipeLeft(velocity: .slow); app.switches["Light"].firstMatch.tap()
        app.buttons["Say"].coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 3, dy: 3)).tap()
        app.textFields["name"].tap(); app.textFields["name"].typeText("Hi")
        app.pinch(withScale: 1.5, velocity: 2); app.rotate(0.3, withVelocity: 2); app.twoFingerTap(); app.tap(withNumberOfTaps: 2, numberOfTouches: 1)
        app.buttons["Say"].press(forDuration: 0.2, thenDragTo: app.buttons["Later"])
        _ = app.buttons["Say"].exists; _ = app.buttons.count; _ = app.buttons["Say"].isHittable; _ = app.buttons["Say"].frame
        XCTContext.runActivity(named: "A step of its own") { a in app.buttons["Say"].tap(); a.add(XCTAttachment(string: "a note")) }
        _ = app.screenshot(); _ = app.buttons["Say"].screenshot(); _ = XCUIScreen.main.screenshot()
        XCUIDevice.shared.orientation = .landscapeLeft; XCUIDevice.shared.orientation = .portrait
        XCUIDevice.shared.press(.home); app.activate(); app.terminate()
    }
    func testFails() { open(); app.buttons["Say"].tap(); XCTFail("by hand"); app.buttons["Say"].tap() }
    func testStops() { continueAfterFailure = false; open(); XCTFail("by hand"); app.buttons["Say"].tap() }
}
final class YAuditTests: Base {
    private func audit(_ screen: String, _ types: XCUIAccessibilityAuditType, _ name: String) {
        open(screen)
        timed("audit \(screen) \(name)") {
            do { try app.performAccessibilityAudit(for: types) { i in say("audit \(screen) \(name): \(i.auditType.rawValue) '\(i.compactDescription)' | '\(i.detailedDescription)' | \(i.element.map { "\($0) id '\($0.identifier)' label '\($0.label)' \($0.frame)" } ?? "nil") | \(plain(i.description))"); return true } } catch { let n = error as NSError; say("audit \(screen) \(name) threw \(n.domain) \(n.code) \(n.localizedDescription)") }
        }
    }
    func testContrast() { audit("audit", .contrast, "contrast"); audit("words", .contrast, "contrast"); audit("home", .contrast, "contrast") }
    func testHitRegion() { audit("audit", .hitRegion, "hit region"); audit("words", .hitRegion, "hit region"); audit("home", .hitRegion, "hit region") }
    func testDescription() { audit("audit", .sufficientElementDescription, "description"); audit("words", .sufficientElementDescription, "description") }
    func testDetection() { audit("audit", .elementDetection, "detection"); audit("words", .elementDetection, "detection") }
    func testDynamicType() { audit("audit", .dynamicType, "dynamic type"); audit("words", .dynamicType, "dynamic type"); audit("home", .dynamicType, "dynamic type") }
    func testTextClipped() { audit("audit", .textClipped, "clipped"); audit("words", .textClipped, "clipped") }
    func testTrait() { audit("audit", .trait, "trait"); audit("words", .trait, "trait") }
    func testWithoutAHandler() throws { open("audit"); try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription]); say("after the audit") }
    func testWithoutAHandlerThatStops() throws { continueAfterFailure = false; open("audit"); try app.performAccessibilityAudit(for: .hitRegion); say("after the audit") }
    func testSomeIgnored() throws { open("audit"); try app.performAccessibilityAudit(for: .hitRegion) { $0.element?.label != "Square 10" } }
    func testAllOfHome() throws { open(); try app.performAccessibilityAudit() }
}
