import Foundation
import XCTest

/// Where the answer goes that a question gets from outside of its app.
@MainActor final class Answer {
    let app: XCUIApplication, name: String, folder: URL
    init(_ app: XCUIApplication, _ name: String, _ folder: URL) { (self.app, self.name, self.folder) = (app, name, folder) }

    func file(_ name: String) -> URL { folder.appendingPathComponent(name) }
    /// A line of the answer, in the file before this returns.
    func say(_ line: String) { add(line, to: "\(name).ask.txt") }
    private func add(_ line: String, to name: String) {
        let to = file(name)
        if !FileManager.default.fileExists(atPath: to.path) { _ = FileManager.default.createFile(atPath: to.path, contents: nil) }
        guard let f = try? FileHandle(forWritingTo: to) else { return }
        _ = try? f.seekToEnd()
        try? f.write(contentsOf: Data((line + "\n").utf8))
        try? f.close()
    }
    /// How a case went, for whoever puts the answer together.
    func note(_ line: String) { add(line, to: "asked.cases") }
    private func called(_ what: String) -> String { what.isEmpty ? name : "\(name)-\(what)" }
    /// The screen and the tree of its elements.
    func look(_ what: String = "") { picture(what); tree(what) }
    func picture(_ what: String = "") {
        do { try XCUIScreen.main.screenshot().pngRepresentation.write(to: file(called(what) + ".png")) } catch { say("no picture \(what): \(error)") }
    }
    func tree(_ what: String = "") {
        do {
            let all = try app.snapshot().dictionaryRepresentation
            try JSONSerialization.data(withJSONObject: plain(all), options: [.sortedKeys, .prettyPrinted]).write(to: file(called(what) + ".json"))
            try app.debugDescription.write(to: file(called(what) + ".tree"), atomically: true, encoding: .utf8)
        } catch { say("no tree \(what): \(error)") }
    }
    private func plain(_ v: Any) -> Any {
        if let d = v as? [String: Any] { return d.mapValues(plain) }
        if let d = v as? [XCUIElement.AttributeName: Any] { return Dictionary(uniqueKeysWithValues: d.map { ($0.key.rawValue, plain($0.value)) }) }
        if let a = v as? [Any] { return a.map(plain) }
        return v is NSNumber || v is NSString || v is NSNull ? v : "\(v)"
    }
}

#if BLINKRUN_IOS
private func attempt(_ work: () -> Void) -> Bool { work(); return true }
private func goOn(_ test: XCTestCase) {}
private func bePatient() {}
#else
@_silgen_name("asked_patience") private func bePatient()
@_silgen_name("asked_try") private func attempt(_ work: @convention(block) () -> Void) -> Bool
@_silgen_name("asked_go_on") private func goOn(_ test: XCTestCase)
#endif

/// One launch of a question's app and the cases that it goes through.
@MainActor struct Asking {
    /// `settle`: seconds until it's looked at; if nobody says so, as soon as nothing moves any more.
    struct Case { let name: String; var settle: Double?, limit = 60.0 }
    let question: String, bundle: String, cases: [Case]
    var arguments: [String] = [], dark = false, turn = ""
    /// Whether the app says itself when a case is over, and whether there is something to be looked at.
    var answers = false, shows = true

    private static var upright = false

    func run(_ test: XCTestCase, _ ask: ((XCUIApplication, Answer) throws -> Void)?) throws {
        test.continueAfterFailure = true
        bePatient()
        let device = XCUIDevice.shared
        #if BLINKRUN_IOS
        if dark { device.appearance = .dark }  // at Apple's it comes too late: round.py does it from outside
        #endif
        switch turn {
        case "left": device.orientation = .landscapeLeft
        case "right": device.orientation = .landscapeRight
        default:
            #if !BLINKRUN_IOS
            if !Self.upright { device.orientation = .portrait }  // other tests may have left it on its side, which it doesn't tell
            Self.upright = true
            #endif
        }
        defer {
            #if BLINKRUN_IOS
            if dark { device.appearance = .light }
            #endif
            if !turn.isEmpty { device.orientation = .portrait }
        }
        // Whoever crashes or hangs takes nobody along: the app opens again for those after it.
        var left = cases[...]
        while !left.isEmpty { left = try go(test, left, ask) }
    }
    /// A question of the system that the app before this one left open lies over every other app too, and none gets active under it.
    private func clear(_ test: XCTestCase) {
        #if !BLINKRUN_IOS
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<4 {
            var told = ""
            _ = attempt {
                let alert = system.alerts.firstMatch
                guard alert.exists else { return }
                told = alert.label
                let no = alert.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@ OR label IN %@", "Don", "Ask App Not", ["Cancel", "Not Now", "OK", "Close"])).firstMatch
                (no.exists ? no : alert.buttons.firstMatch).tap()
            }
            goOn(test)
            if told.isEmpty { return }
            print("asked: '\(told)' was still on the screen and is closed now")
            Thread.sleep(forTimeInterval: 0.6)
        }
        #endif
    }
    private func go(_ test: XCTestCase, _ cases: ArraySlice<Case>, _ ask: ((XCUIApplication, Answer) throws -> Void)?) throws -> ArraySlice<Case> {
        let root = ProcessInfo.processInfo.environment["ASK_OUT"] ?? NSTemporaryDirectory(), files = FileManager.default
        let folder = URL(fileURLWithPath: root).appendingPathComponent(question), open = folder.appendingPathComponent("asked.go")
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        try? files.removeItem(at: open)
        let app = XCUIApplication(bundleIdentifier: bundle)
        app.launchEnvironment = ["ASK_CASES": cases.map(\.name).joined(separator: ","), "ASK_OUT": root]
        #if BLINKRUN_IOS
        app.launchEnvironment["BLINKRUN_HOUR"] = "9:41"
        #endif
        app.launchArguments = arguments
        clear(test)
        defer { app.terminate() }
        app.launch()
        try Data().write(to: open)
        for (i, c) in zip(cases.indices, cases) {
            let answer = Answer(app, c.name, folder), began = Date()
            func went(_ how: String) { answer.note("\(c.name): \(how), \(Int(Date().timeIntervalSince(began) * 1000)) ms") }
            func give(_ wrong: String) -> ArraySlice<Case> {
                answer.say(wrong)
                went(wrong)
                goOn(test)
                _ = attempt { XCTFail("\(c.name): \(wrong)") }
                goOn(test)
                return cases[(i + 1)...]
            }
            if shows || ask != nil, i > cases.startIndex, let wrong = wait(for: folder.appendingPathComponent("\(c.name).shown"), app, until: began.addingTimeInterval(20), 20) { return give(wrong) }
            if let ask {
                still(c.settle)
                let whole = attempt { do { try ask(app, answer) } catch { answer.say("thrown: \(error)"); XCTFail("\(c.name): ask threw: \(error)") } }
                if !whole { return give("XCTest stopped it, tests.txt says why") }
            }
            if answers, let wrong = wait(for: folder.appendingPathComponent("\(c.name).done"), app, until: began.addingTimeInterval(c.limit), c.limit) { return give(wrong) }
            if ask == nil, shows { still(c.settle); answer.look() }
            went("answered")
            try Data().write(to: folder.appendingPathComponent("\(c.name).over"))
        }
        if app.state == .notRunning { Answer(app, cases.last!.name, folder).say("the app is gone") }
        return []
    }
    private func still(_ seconds: Double?) {
        if let seconds { return Thread.sleep(forTimeInterval: seconds) }
        guard shows else { return }
        let end = Date(timeIntervalSinceNow: 1.5)
        Thread.sleep(forTimeInterval: 0.5)
        var last = XCUIScreen.main.screenshot().pngRepresentation
        while Date() < end {
            Thread.sleep(forTimeInterval: 0.1)
            let now = XCUIScreen.main.screenshot().pngRepresentation
            if now == last { return }
            last = now
        }
    }
    /// What went wrong, if it did.
    private func wait(for sign: URL, _ app: XCUIApplication, until end: Date, _ seconds: Double) -> String? {
        var turns = 0
        while !FileManager.default.fileExists(atPath: sign.path) {
            turns += 1
            if turns % 20 == 0, app.state == .notRunning { return "the app is gone" }
            if Date() > end { return "not over after \(Int(seconds)) s" }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))  // not a sleep: that the app is gone is heard here
        }
        return nil
    }
}
