import Foundation
import XCTest

/// Where the answer goes that a question gets from outside of its app.
@MainActor final class Answer {
    let app: XCUIApplication, name: String, folder: URL
    init(_ app: XCUIApplication, _ name: String, _ folder: URL) { (self.app, self.name, self.folder) = (app, name, folder) }

    func file(_ name: String) -> URL { folder.appendingPathComponent(name) }
    /// A line of the answer, in the file before this returns.
    func say(_ line: String) {
        let to = file("\(name).ask.txt")
        if !FileManager.default.fileExists(atPath: to.path) { _ = FileManager.default.createFile(atPath: to.path, contents: nil) }
        guard let f = try? FileHandle(forWritingTo: to) else { return }
        _ = try? f.seekToEnd()
        try? f.write(contentsOf: Data((line + "\n").utf8))
        try? f.close()
    }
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

/// One case of a question, from before its app opens until it's gone.
@MainActor struct Asking {
    let question: String, bundle: String, name: String
    var arguments: [String] = [], dark = false, turn = "", settle = 1.5, limit = 60.0
    /// Whether the app has a `question()`, and whether there is something to be looked at.
    var answers = false, shows = true

    func run(_ test: XCTestCase, _ ask: ((XCUIApplication, Answer) throws -> Void)?) throws {
        test.continueAfterFailure = true
        let root = ProcessInfo.processInfo.environment["ASK_OUT"] ?? NSTemporaryDirectory()
        let folder = URL(fileURLWithPath: root).appendingPathComponent(question)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let device = XCUIDevice.shared
        if dark { device.appearance = .dark }
        if turn == "left" { device.orientation = .landscapeLeft } else if turn == "right" { device.orientation = .landscapeRight }
        let app = XCUIApplication(bundleIdentifier: bundle), answer = Answer(app, name, folder)
        app.launchEnvironment = ["ASK_CASE": name, "ASK_OUT": root]
        app.launchArguments = arguments
        #if BLINKRUN_IOS
        app.launchEnvironment["BLINKRUN_HOUR"] = "9:41"
        #endif
        defer {
            app.terminate()
            if dark { device.appearance = .light }
            if !turn.isEmpty { device.orientation = .portrait }
        }
        let end = Date(timeIntervalSinceNow: limit)
        app.launch()
        Thread.sleep(forTimeInterval: settle)
        if let ask {
            do { try ask(app, answer) } catch { answer.say("thrown: \(error)"); XCTFail("ask threw: \(error)") }
            wait(answer, until: end)
        } else {
            wait(answer, until: end)
            if shows { answer.look() }
        }
        if app.state == .notRunning { answer.say("the app is gone") }
    }
    private func wait(_ answer: Answer, until end: Date) {
        let sign = answer.file("\(name).done")
        var turns = 0
        while answers, !FileManager.default.fileExists(atPath: sign.path) {
            turns += 1
            if turns % 10 == 0, answer.app.state == .notRunning { return }
            if Date() > end { answer.say("question() wasn't over after \(Int(limit)) s"); XCTFail("question() wasn't over after \(Int(limit)) s"); return }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))  // not a sleep: that the app is gone is heard here
        }
        try? FileManager.default.removeItem(at: sign)
    }
}
