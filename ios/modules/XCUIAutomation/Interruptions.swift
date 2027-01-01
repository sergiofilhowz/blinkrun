import Foundation

// What lies over an app and waits for an answer: a question of the phone's, or an alert of the app that a test didn't look for. Who has
// said that he looks after such things is asked first; what nobody wants is answered as the phone's owner would who just wants it gone.

@MainActor enum Monitors {
    final class One: NSObject {
        let said: String, answers: (XCUIElement) -> Bool
        weak var test: XCTestCase?
        init(_ t: XCTestCase, _ s: String, _ f: @escaping (XCUIElement) -> Bool) { (test, said, answers) = (t, s, f) }
    }
    private static var all: [One] = []
    /// One of them is at work: what it touches is what lies over the rest.
    private static var isOn = false
    static func add(_ one: One) { all.removeAll { $0.test == nil }; all.append(one) }
    static func remove(_ one: any NSObjectProtocol) { all.removeAll { $0 === one } }

    /// Has what lies over an element answered. Whether there was something
    static func clear(_ e: XCUIElement, _ s: Seen) -> Bool {
        guard !isOn else { return false }
        isOn = true
        defer { isOn = false }
        return _step("Check for interrupting elements affecting \(e)") {
            var any = false
            // One question may come after the other.
            for _ in 0..<5 {
                guard let (whose, name, way) = e.app.over(s) else { break }
                any = true
                let alert = whose.alerts[name], mine = all.filter { $0.test === _testNow }
                _step("Found 1 interrupting element:") { _step("\(alert) from Application '\(whose.name)'") }
                let did = !mine.isEmpty && _step("Invoking UI interruption monitors for \(alert)") {
                    mine.reversed().contains { one in _step("Invoking UI interruption monitor \"\(one.said)\"") { one.answers(alert) } }
                }
                if did {
                    e.app.settle()
                    // Who says that it is gone is believed.
                    if let (_, now, _) = e.app.over(s), now == name { break }
                } else {
                    _step("No UI interruption monitor took \(alert), it is answered with \"\(way)\"") { alert.buttons[way].tap() }
                }
            }
            return any
        }
    }
}
extension XCTestCase {
    /// Of a question that lies over what a test wants to touch: the last one added is asked first, until one says that it took care of it.
    public func addUIInterruptionMonitor(withDescription d: String, handler: @escaping (XCUIElement) -> Bool) -> any NSObjectProtocol {
        let one = Monitors.One(self, d, handler)
        Monitors.add(one)
        return one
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
        _step("Reset authorization status for \(resource.name) of \(name)") {
            let was = state != .notRunning
            if was { terminate() }
            _Permissions.forget(resource.name, home: NSHomeDirectory() + "/app")
        }
    }
}
