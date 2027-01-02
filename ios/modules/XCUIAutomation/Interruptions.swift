import Foundation

// What lies over an app and waits for an answer: a question of the phone's, or an alert of the app that a test didn't look for. Who has
// said that he looks after such things is asked first; what nobody wants is answered as the phone's owner would who just wants it gone.

@MainActor enum Monitors {
    final class One {
        let token = NSUUID(), said: String, answers: (XCUIElement) -> Bool
        weak var test: XCTestCase?
        init(_ t: XCTestCase, _ s: String, _ f: @escaping (XCUIElement) -> Bool) { (test, said, answers) = (t, s, f) }
    }
    private static var all: [One] = []
    /// One of them is at work, that deep in the steps of the test: what it touches is what lies over the rest. Where the test ended meanwhile, it
    /// is no more.
    private static var on: Int?
    static func add(_ one: One) { all.removeAll { $0.test == nil }; all.append(one) }
    static func remove(_ one: any NSObjectProtocol) { all.removeAll { $0.token === one } }

    /// Has what lies over an element answered. Whether there was something
    static func clear(_ e: XCUIElement, _ s: Seen) throws -> Bool {
        _step("Check for interrupting elements affecting \(s.words)")
        // A finger that is for the whole app goes to what lies over it.
        let depth = XCTContext._deeper(0)
        guard on.map({ depth <= $0 }) ?? true, s.elementType != .application else { return false }
        on = depth
        defer { on = nil }
        var any = false
        // One question may come after the other.
        while let it = e.app.over(s) {
            any = true
            if it.whose !== e.app { XCTContext._deeper(1); it.whose.settle(); XCTContext._deeper(-1) }
            let all = Way.below(.app, .alert), way = it.name.isEmpty || it.name.utf16.count > 128 ? Way.first(all) : .named(all, .any, it.name)
            let words = it.name.isEmpty ? "Alert" : "\"\(it.name)\" Alert", whose = "\(words) from \(it.whose)", alert = XCUIElement(it.whose, way, words)
            _step("Found 1 interrupting element:") { _step("Find the \(words)") }
            _step(whose, flat: true)
            var turn = 0, isLeft = false
            while true {
                turn += 1
                if turn > 1 { _step("Find the \(words)") }
                let isGone = _step("Invoking UI interruption monitors for \(whose)") {
                    let mine = Self.all.filter { $0.test === _testNow }
                    if !mine.reversed().contains(where: { one in _step("Invoking \(one.said)", flat: true); XCTContext._deeper(1); defer { XCTContext._deeper(-1) }; return one.answers(alert) }), !usual(it, alert, way) {
                        // Nothing in it makes it go, and the test goes on as if it weren't there.
                        _step("No monitors handled UI interruption, checking to see if element still exists...", flat: true)
                        XCTContext._deeper(1); _step("Checking existence of `\(words)`"); XCTContext._deeper(-1)
                        _step("Did not handle the interruption, but will attempt to continue…", flat: true)
                        isLeft = true
                        return true
                    }
                    _step("Verifying handling...")
                    let isGone = e.app.over(s).map { $0.name != it.name } ?? true
                    if !isGone { _step("Failed to handle interruption") }
                    return isGone
                }
                if isLeft { return any }
                if isGone { _step("Confirmed successful handling of interrupting element", flat: true); break }
                if turn == 10 { throw Trouble(.covered, "Handler claimed to have handled \(words) but it's still interrupting \(s.line())") }
            }
        }
        return any
    }
    /// What nobody looks after: a question of the app's is answered with its no, one of the phone's with what it suggests.
    private static func usual(_ it: XCUIApplication.Over, _ alert: XCUIElement, _ way: Way) -> Bool {
        let no = "Button (Elements matching predicate 'userTestingAttributes CONTAINS \"cancel-button\"')", words = it.isNo ? no : "\"\(it.answer)\" Button"
        _step("Find the \(alert)")
        _step("Checking existence of `\(no)`")
        if !it.isNo { _step("Get all elements bound by accessibility element for: Elements matching predicate 'userTestingAttributes CONTAINS \"default-button\"'") }
        if it.answer.isEmpty {
            _step("Checking existence of `Button (Elements matching predicate 'label CONTAINS[d] \"Don’t\" OR label CONTAINS \"Cancel\"')`")
            _step("Default interruption handler not attempting to dismiss alert: unable to find any qualified button in \(alert.debugDescription).", flat: true)
            return false
        }
        _step("Checking existence of `\(words)`")
        _step("Default interruption handler attempting to dismiss alert by tapping \(words).", flat: true)
        XCUIElement(it.whose, .first(.named(.below(way, .button), .any, it.answer)), words).tap()
        XCUIElement(it.whose, way, it.isNamed ? alert.words : "Alert").waitForNonExistence(timeout: 1)
        return true
    }
}
extension XCTestCase {
    /// Of a question that lies over what a test wants to touch: the last one added is asked first, until one says that it took care of it.
    public func addUIInterruptionMonitor(withDescription d: String, handler: @escaping (XCUIElement) -> Bool) -> any NSObjectProtocol {
        let one = Monitors.One(self, d, handler)
        Monitors.add(one)
        return one.token
    }
    public func removeUIInterruptionMonitor(_ m: any NSObjectProtocol) { Monitors.remove(m) }
}

// MARK: What the phone's owner has said

@_foreign("XCUIProtectedResource") public enum XCUIProtectedResource: Int, Sendable {
    case contacts = 1, calendar, reminders, photos, microphone, camera, mediaLibrary, homeKit, focus
    case systemRootDirectory = 0x4000_0000, userDesktopDirectory, userDownloadsDirectory, userDocumentsDirectory, networkVolumes, removableVolumes, appleEvents
    case bluetooth = -0x4000_0000, keyboardNetwork = -0x4000_0001, location = -0x4000_0002, health = -0x4000_0003, userTracking = -0x4000_0004, localNetwork = -0x4000_0005
    /// What `_Permissions` has it as
    var name: String {
        switch self {
        case .contacts: "contacts"; case .calendar: "calendar"; case .reminders: "reminders"; case .photos: "photos"; case .microphone: "microphone"; case .camera: "camera"; case .mediaLibrary: "media library"; case .homeKit: "home"; case .focus: "focus"
        case .bluetooth: "bluetooth"; case .keyboardNetwork: "keyboard network"; case .location: "location"; case .health: "health"; case .userTracking: "tracking"; case .localNetwork: "local network"
        default: "something of a Mac"
        }
    }
}
extension XCUIApplication {
    /// The app asks again. One that is open is ended, as the phone does it with an app whose rights change.
    public func resetAuthorizationStatus(for resource: XCUIProtectedResource) {
        guard isOwn else { unready("the permissions of another app than the one under test: \(name)") }
        if state != .notRunning { end() }
        _Permissions.forget(resource.name, home: NSHomeDirectory() + "/app")
    }
}
