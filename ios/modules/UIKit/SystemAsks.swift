import CoreGraphics
import Foundation

// What the phone itself asks over an app, such as whether it may use the camera. Apple's has another process show it; here it has a
// window over all others, which none of the app's own lists has. A test of the interface finds it in `com.apple.springboard`.

@MainActor enum Board {
    /// Over everything, the keys too.
    class Pane: UIWindow { override var isSystems: Bool { true }; override var canBecomeKey: Bool { false } }
    private struct Question { let what: String, title: String, message: String?, answers: [String], then: (Int) -> Void }
    private(set) static var pane: Pane?
    private static var waiting: [Question] = []
    static var isAsking: Bool { pane != nil }
    private static var asked = ""
    /// Who asks that, where it is the one that keeps the camera and the like
    static var service: String? { pane == nil ? nil : services[asked].map { "kTCCService" + $0 } }
    /// What a test finds one of its answers by
    static func mark(_ title: String) -> String? {
        service.map { $0 + (["Don’t Allow", "Ask App Not to Track"].contains(title) ? "-deny-button" : asked == "calendar-write" ? "-add-modify-added-button" : "-allow-button") }
    }
    private static let services = ["camera": "Camera", "microphone": "Microphone", "contacts": "AddressBook", "calendar": "Calendar", "calendar-write": "Calendar", "reminders": "Reminders", "photos": "Photos", "photos-add": "PhotosAdd", "speech": "SpeechRecognition", "tracking": "UserTracking", "media library": "MediaLibrary", "home": "Willow", "bluetooth": "BluetoothAlways", "motion": "Motion"]
    static var question: UIAlertController? { pane?.rootViewController?.presentedViewController as? UIAlertController }

    /// Only where somebody is there to answer: whoever looks at the app, or a test that has it open.
    static func start() {
        let around = ProcessInfo.processInfo.environment
        guard around["XCTestConfigurationFilePath"] == nil, ["asked", "live", "shot"].contains(around["BLINKRUN_STAGE"]) else { return }
        banners()
        _Permissions.show = { what, title, message, answers, then in
            DispatchQueue.main.async { MainActor.assumeIsolated { waiting.append(Question(what: what, title: title, message: message, answers: answers, then: then)); next() } }
        }
    }
    /// One after the other.
    private static func next() {
        guard pane == nil, !waiting.isEmpty else { return }
        let q = waiting.removeFirst(), w = Pane(frame: UIScreen.main.bounds), root = UIViewController(), a = UIAlertController(title: q.title, message: q.message, preferredStyle: .alert)
        w.windowLevel = UIWindow.Level(20_000_000)
        w.rootViewController = root
        w.isHidden = false
        (pane, asked) = (w, q.what)
        UIApplication.shared.covered(true)
        for (i, words) in q.answers.enumerated() {
            a.addAction(UIAlertAction(title: words, style: .default) { _ in
                w.isHidden = true
                pane = nil
                UIApplication.shared.covered(false)
                q.then(i)
                next()
            })
        }
        root.present(a, animated: true)
    }
}
extension UIAlertController {
    /// The answer of who only wants it gone: what takes all back, or else what is suggested, which is the last one.
    var leaves: UIAlertAction? { actions.first { $0.style == .cancel } ?? actions.last { $0.style == .default } ?? actions.first { $0.title?.contains("Don’t") == true || $0.title?.contains("Don't") == true || $0.title?.contains("Cancel") == true } }
}
extension UIApplication {
    /// Something of the phone's own lies over the app, or is gone again: it is still seen, but nobody can use it.
    func covered(_ on: Bool) {
        guard applicationState == (on ? .active : .inactive), let scene = connectedScenes.first as? UIWindowScene else { return }
        let alone = hasScenes ? nil : delegate
        if on { scene.delegate?.sceneWillResignActive(scene); alone?.applicationWillResignActive(self) } else { scene.delegate?.sceneDidBecomeActive(scene); alone?.applicationDidBecomeActive(self) }
        (applicationState, scene.activationState) = on ? (.inactive, .foregroundInactive) : (.active, .foregroundActive)
        NotificationCenter.default.post(name: on ? UIScene.willDeactivateNotification : UIScene.didActivateNotification, object: scene)
        NotificationCenter.default.post(name: on ? Self.willResignActiveNotification : Self.didBecomeActiveNotification, object: self)
        stateChanged?()
    }
}
