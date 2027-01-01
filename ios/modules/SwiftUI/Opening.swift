@_spi(Modules) import UIKit

// An app of SwiftUI as it opens: `App.main` makes it, gives it a window with its first scene in it, and goes on for as long as
// the process does. Under tests it goes back to them once the first screen shows, as they run inside the app on an iPhone.

extension App {
    public static func main() {
        let app = Self.init()
        UIApplication.open { scene in
            let window = UIWindow(windowScene: scene)
            window.rootViewController = UIHostingController(rootView: Opened(app: app))
            return window
        }
    }
}
/// The app as a view: what its first scene shows.
struct Opened<A: App>: Basic, Grown {
    let app: A
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { OpenedNode<A>(Self.self, up, host, env) }
}
final class OpenedNode<A: App>: OneNode {
    private var app: A?, slots: [AnyObject?] = []
    override func take(_ v: Any, _ env: EnvironmentValues) {
        if app == nil { UIApplication.shared.stateChanged = { [weak self] in self?.again(); self?.host?.view.setNeedsLayout() } }
        app = app ?? (v as! Opened<A>).app; self.env = env; waiting = false; again()
    }
    override func again() {
        guard var one = app else { return }
        env.scenePhase = switch UIApplication.shared.applicationState { case .active: .active; case .inactive: .inactive; case .background: .background }
        let scene = ask(&one, &slots) { $0.body }
        app = one
        kid = grow(kid, Staged(scene: scene), env, self)
    }
    override func ended() { app = nil; slots = [] }
}
/// A scene as a view. A phone shows one window: of several scenes, the first.
struct Staged<S: Scene>: Basic, Grown {
    let scene: S
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { StagedNode<S>(Self.self, up, host, env) }
}
@MainActor protocol Staging { var shown: any View { get } }
extension WindowGroup: Staging { var shown: any View { content() } }
extension KeptScene: Staging { var shown: any View { over(AnyView(Staged(scene: own))) } }
final class StagedNode<S: Scene>: OneNode {
    private var scene: S?, slots: [AnyObject?] = []
    override func take(_ v: Any, _ env: EnvironmentValues) { scene = (v as! Staged<S>).scene; self.env = env; waiting = false; again() }
    override func again() {
        guard var one = scene else { return }
        let view: any View = ask(&one, &slots) { s in
            if let own = s as? any Staging { return own.shown }
            func open<B: Scene>(_ b: B) -> any View { Staged(scene: b) }
            return open(s.body)
        }
        scene = one
        kid = growAny(kid, view, env)
    }
    override func ended() { scene = nil; slots = [] }
}
