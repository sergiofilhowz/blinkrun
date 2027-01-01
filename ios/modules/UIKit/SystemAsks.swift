import CoreGraphics
import Foundation

// What the phone itself asks over an app, such as whether it may use the camera. Apple's has another process show it; here it has a
// window over all others, which none of the app's own lists has. A test of the interface finds it in `com.apple.springboard`.

@MainActor enum Board {
    /// Over everything, the keys too.
    final class Pane: UIWindow { override var canBecomeKey: Bool { false } }
    private struct Question { let title: String, message: String?, answers: [String], then: (Int) -> Void }
    private(set) static var pane: Pane?
    private static var waiting: [Question] = []
    static var isAsking: Bool { pane != nil }
    static var question: UIAlertController? { pane?.rootViewController?.presentedViewController as? UIAlertController }

    /// Only where somebody is there to answer: whoever looks at the app, or a test that has it open.
    static func start() {
        let around = ProcessInfo.processInfo.environment
        guard around["XCTestConfigurationFilePath"] == nil, ["asked", "live", "shot"].contains(around["BLINKRUN_STAGE"]) else { return }
        _Permissions.show = { title, message, answers, then in
            DispatchQueue.main.async { MainActor.assumeIsolated { waiting.append(Question(title: title, message: message, answers: answers, then: then)); next() } }
        }
    }
    /// One after the other.
    private static func next() {
        guard pane == nil, !waiting.isEmpty else { return }
        let q = waiting.removeFirst(), w = Pane(frame: UIScreen.main.bounds), root = UIViewController(), a = UIAlertController(title: q.title, message: q.message, preferredStyle: .alert)
        w.windowLevel = UIWindow.Level(20_000_000)
        w.rootViewController = root
        w.isHidden = false
        pane = w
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
    /// The answer of who only wants it gone: what takes all back, the phone's own no, or else the first one.
    var leaves: UIAlertAction? { actions.first { $0.style == .cancel } ?? actions.first { $0.title == "Don’t Allow" } ?? actions.first }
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
