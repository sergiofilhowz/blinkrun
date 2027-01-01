import XCTest

final class ULifeTests: Base {
    func testLife() {
        say("state at first \(app.state.rawValue)")
        open()
        say("state open \(app.state.rawValue) said \(app.staticTexts["said"].label)")
        XCUIDevice.shared.press(.home)
        say("state after home \(app.state.rawValue)")
        say("waits for background \(app.wait(for: .runningBackground, timeout: 3)) or suspended \(app.state.rawValue)")
        app.activate()
        say("state after activate \(app.state.rawValue)")
        app.terminate()
        say("state after terminate \(app.state.rawValue) exists \(app.exists)")
        app.activate()
        say("state after activate again \(app.state.rawValue)")
    }
    func testOfWhatIsNotOpen() { app.terminate(); app.buttons["Say"].tap(); say("after") }
    func testCountOfWhatIsNotOpen() { app.terminate(); say("count \(app.buttons.count) exists \(app.buttons["Say"].exists)") }
    func testStranger() { let a = XCUIApplication(bundleIdentifier: "dev.nobody.here"); say("state \(a.state.rawValue)"); a.launch(); say("after") }
    func testSettings() { let a = XCUIApplication(bundleIdentifier: "com.apple.Preferences"); a.launch(); say("settings \(a.state.rawValue) \(a.label)"); a.terminate() }
    func testHomeScreen() {
        open()
        let s = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        say("springboard \(s.state.rawValue) label '\(s.label)' alerts \(s.alerts.count) icons \(s.icons.count > 0) buttons \(s.buttons.count) status bars \(s.statusBars.count)")
        XCUIDevice.shared.press(.home)
        say("icon of it \(s.icons["App"].waitForExistence(timeout: 2))")
    }
    func testURLs() {
        open()
        app.open(URL(string: "probe://one")!)
        say("heard \(app.staticTexts["heard"].label)")
        XCUIDevice.shared.system.open(URL(string: "probe://two")!)
        say("heard \(app.staticTexts["heard"].label) alerts \(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.count)")
    }
    func testCrash() { open(); app.buttons["Crash"].tap(); say("after the crash \(app.state.rawValue)"); app.buttons["Say"].tap(); say("after the tap") }
    func testLaunchedTwice() { open(); app.buttons["Say"].tap(); app.launch(); say("said \(app.staticTexts["said"].label)") }
}
final class ULaunchTests: Base {
    override class var runsForEachTargetApplicationUIConfiguration: Bool { true }
    func testLaunch() { open(); say("launch \(name) orientation \(XCUIDevice.shared.orientation.rawValue) appearance \(XCUIDevice.shared.appearance.rawValue) frame \(app.frame)"); let a = XCTAttachment(screenshot: app.screenshot()); a.name = "Launch Screen"; a.lifetime = .keepAlways; add(a) }
}
final class UDeviceTests: Base {
    func testDevice() {
        let d = XCUIDevice.shared
        say("buttons \([XCUIDevice.Button.home, .action, .camera].map { d.hasHardwareButton($0) }) pointer \(d.supportsPointerInteraction) hinge \(d.hinge == nil ? "nil" : "there") location \(d.location == nil ? "nil" : "there") appearance \(d.appearance.rawValue) orientation \(d.orientation.rawValue)")
        say("siri \(plain(d.siriService.debugDescription)) | system \(plain(d.system.description)) | device \(plain(d.description)) | screens \(XCUIScreen.screens.count) \(plain(XCUIScreen.main.description))")
        if #available(iOS 27.0, *) { say("voice over \(d.voiceOverService.isEnabled) \(plain("\(d.voiceOverService)"))") }
        open()
        d.appearance = .dark
        say("dark \(d.appearance.rawValue)")
        d.appearance = .light
        let s = app.screenshot()
        say("screenshot \(s.image.size) \(s.image.scale) \(plain(s.description)) element \(app.buttons["Say"].screenshot().image.size) frame \(app.buttons["Say"].frame) screen \(XCUIScreen.main.screenshot().image.size)")
        say("of a picture: \(XCTAttachment(screenshot: s).uniformTypeIdentifier) \(XCTAttachment(screenshot: s).name ?? "nil") \(XCTAttachment(screenshot: s, quality: .low).uniformTypeIdentifier)")
    }
    func testKeys() {
        func say(_ n: String, _ k: XCUIKeyboardKey) { AppUITests.say("key \(n) \(k.rawValue.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: " "))") }
        say("F1", .F1); say("F12", .F12); say("F13", .F13); say("F14", .F14); say("F15", .F15); say("F16", .F16); say("F17", .F17); say("F18", .F18); say("F19", .F19)
        say("delete", .delete); say("return", .return); say("enter", .enter); say("tab", .tab); say("space", .space); say("escape", .escape); say("up", .upArrow); say("forwardDelete", .forwardDelete); say("home", .home); say("end", .end); say("pageUp", .pageUp); say("pageDown", .pageDown); say("clear", .clear); say("help", .help); say("capsLock", .capsLock); say("shift", .shift); say("control", .control); say("option", .option); say("command", .command); say("rightShift", .rightShift); say("rightControl", .rightControl); say("rightOption", .rightOption); say("rightCommand", .rightCommand); say("secondaryFn", .secondaryFn)
        AppUITests.say("modifiers \([XCUIElement.KeyModifierFlags.capsLock, .shift, .control, .option, .command, .function, .alphaShift, .alternate].map(\.rawValue)) velocities \(XCUIGestureVelocity.default.rawValue) \(XCUIGestureVelocity.slow.rawValue) \(XCUIGestureVelocity.fast.rawValue)")
        AppUITests.say("resources \([XCUIProtectedResource.contacts, .calendar, .reminders, .photos, .microphone, .camera, .mediaLibrary, .homeKit, .focus, .localNetwork, .bluetooth, .keyboardNetwork, .location, .health, .userTracking].map(\.rawValue)) audits \([XCUIAccessibilityAuditType.contrast, .elementDetection, .hitRegion, .sufficientElementDescription, .dynamicType, .textClipped, .trait, .all].map(\.rawValue))")
    }
    func testSizes() {
        open()
        func tell(_ when: String) throws {
            say("\(when): app \(app.horizontalSizeClass.rawValue) \(app.verticalSizeClass.rawValue) window \(app.windows.firstMatch.horizontalSizeClass.rawValue) \(app.windows.firstMatch.verticalSizeClass.rawValue) button \(app.buttons["Say"].horizontalSizeClass.rawValue) \(app.buttons["Say"].verticalSizeClass.rawValue)")
            let s = try app.buttons["Say"].snapshot()
            say("\(when): snapshot \(s.horizontalSizeClass.rawValue) \(s.verticalSizeClass.rawValue) \(s.dictionaryRepresentation.map { "\($0.key.rawValue): \($0.value)" }.sorted().joined(separator: ", "))")
        }
        XCTAssertNoThrow(try tell("upright"))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertNoThrow(try tell("turned"))
        XCUIDevice.shared.orientation = .portrait
    }
}
final class UMeasureTests: Base {
    private var once: XCTMeasureOptions { let o = XCTMeasureOptions(); o.iterationCount = 1; return o }
    func testLaunchPerformance() { measure(metrics: [XCTApplicationLaunchMetric()], options: once) { XCUIApplication().launch() } }
    func testLaunchUntilResponsive() { measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)], options: once) { XCUIApplication().launch() } }
    func testLaunchMetricWithoutALaunch() { measure(metrics: [XCTApplicationLaunchMetric()], options: once) { } }
    func testOfTheApp() { open(); measure(metrics: [XCTCPUMetric(application: app), XCTMemoryMetric(application: app), XCTStorageMetric(application: app), XCTClockMetric()], options: once) { app.buttons["Say"].tap() } }
    func testSignposts() { open(); measure(metrics: [XCTOSSignpostMetric(subsystem: "dev.blinkrun.probe", category: "work", name: "say")], options: once) { app.buttons["Say"].tap() } }
    func testScrolling() { open("list"); let o = once; o.invocationOptions = [.manuallyStop]; measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric, XCTHitchMetric(application: app)], options: o) { app.collectionViews.firstMatch.swipeUp(velocity: .fast); stopMeasuring(); app.collectionViews.firstMatch.swipeDown(velocity: .fast) } }
    func testNavigation() { open("words"); measure(metrics: [XCTOSSignpostMetric.navigationTransitionMetric, XCTOSSignpostMetric.customNavigationTransitionMetric], options: once) { app.buttons["Do it"].tap() } }
}
