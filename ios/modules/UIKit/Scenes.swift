@_spi(Modules) import UserNotifications

extension UNNotificationResponse {
    /// The scene that an app answers in: an iPhone has one.
    @MainActor public var targetScene: UIScene? { UIApplication.shared.connectedScenes.first }
}
import Foundation

// How an app opens: what its Info.plist says of its scenes, who the delegates of those are, and in which order all of them hear of it.

@MainActor @preconcurrency public final class UISceneConfiguration: NSObject, NSCopying {
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public private(set) var name: String?
    public let role: UISceneSession.Role
    /// One that was asked for without a name has none once it gets a delegate of the app's choice.
    public var delegateClass: AnyClass? { didSet { if isFirst { name = nil } } }
    public var sceneClass: AnyClass?
    private var isFirst = false
    /// The storyboard that the scene begins in
    public var storyboard: UIStoryboard?
    /// What the Info.plist has under this name. Without a name it's the first of that role.
    public init(name: String?, sessionRole: UISceneSession.Role) {
        let all = Self.manifest?["UISceneConfigurations"] as? [String: Any], own = all?[sessionRole.rawValue] as? [[String: Any]] ?? []
        let said = name == nil ? own.first : own.first { $0["UISceneConfigurationName"] as? String == name }
        (self.name, role) = (name ?? said?["UISceneConfigurationName"] as? String, sessionRole)
        super.init()
        let words = "\"\(name ?? "(no name)")\""
        if said == nil, name != nil { NSLog("%@", "[SceneConfiguration] Info.plist contained no UIScene configuration dictionary (looking for configuration named \(words))") }
        func type(_ key: String) -> AnyClass? {
            guard let n = said?[key] as? String else { return nil }
            if let found = NSClassFromString(n) { return found }
            NSLog("%@", "[SceneConfiguration] Info.plist configuration \(words) for \(sessionRole.rawValue) contained \(key) key, but could not load class with name \"\(n)\".")
            return nil
        }
        (delegateClass, sceneClass, storyboard) = (type("UISceneDelegateClassName"), type("UISceneClassName"), Self.board(said?["UISceneStoryboardFile"]))
        isFirst = name == nil
    }
    public convenience init(name: String?) { self.init(name: name, sessionRole: .windowApplication) }
    public convenience override init() { self.init(name: nil) }
    public convenience init?(coder: NSCoder) { unready("a scene's configuration out of an archive") }
    /// The storyboard of this name. An empty one is none: it stays behind where somebody took the storyboard out.
    static func board(_ name: Any?) -> UIStoryboard? { (name as? String).flatMap { $0.isEmpty ? nil : UIStoryboard(name: $0, bundle: nil) } }
    static var manifest: [String: Any]? { Bundle.main.infoDictionary?["UIApplicationSceneManifest"] as? [String: Any] }
}
@MainActor @preconcurrency public final class UISceneSession: NSObject {
    public init?(coder: NSCoder) { unready("a session of a scene out of an archive") }
    public override init() { super.init() }
    @_foreign public nonisolated struct Role: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let windowApplication = Self(rawValue: "UIWindowSceneSessionRoleApplication"), windowExternalDisplayNonInteractive = Self(rawValue: "UIWindowSceneSessionRoleExternalDisplayNonInteractive") }
    public let persistentIdentifier = UUID().uuidString, role = Role.windowApplication
    public internal(set) lazy var configuration = UISceneConfiguration(name: nil, sessionRole: .windowApplication)
    public weak var scene: UIScene?
    public var userInfo: [String: Any]?, stateRestorationActivity: NSUserActivity?
}
extension NSObjectProtocol {
    /// Hands the window that UIKit made to a delegate that has a place for it.
    func keeps(_ w: UIWindow) { if let set = _message(self, "window", 2) { _ = set(self, w, nil) } }
}

extension UIApplication {
    /// Opens the app: its delegate hears of it, its scene gets its own delegate and the window that `window` makes, and it goes on for
    /// as long as the process does. Under tests it goes back to them. `scenes`: whether it has any, which a delegate of an app without
    /// them hears in place of.
    @_spi(Modules) public static func open(scenes: Bool = true, _ window: (UIWindowScene) -> UIWindow?) {
        let app = shared, options = UIScene.ConnectionOptions(), center = NotificationCenter.default
        var scene = app.connectedScenes.first as! UIWindowScene
        app.hasScenes = scenes
        UITraitCollection.current = UIScreen.main.traitCollection
        OpenApp.launch()
        startTypes()
        Board.start()
        UNUserNotificationCenter.isAway = { MainActor.assumeIsolated { UIApplication.shared.applicationState == .background } }
        // One with scenes is behind until the first of them is in front, and has none while it is launched.
        (app.applicationState, scene.activationState) = (scenes ? .background : .inactive, .unattached)
        if scenes { (app.connectedScenes, app.opens) = ([], []) }
        var first = scenes ? nil : window(scene)
        _ = app.delegate?.application(app, willFinishLaunchingWithOptions: nil)
        _ = app.delegate?.application(app, didFinishLaunchingWithOptions: nil)
        MenuMaker.buildsBar()
        center.post(name: didFinishLaunchingNotification, object: app)
        if scenes {
            let session = scene.session, how = app.delegate?.application(app, configurationForConnecting: session, options: options) ?? session.configuration
            session.configuration = how
            if let own = how.sceneClass as? UIWindowScene.Type { scene = own.init(session: session, connectionOptions: options); scene.activationState = .unattached }
            app.connectedScenes = [scene]
            if let own = how.delegateClass as? NSObject.Type { scene.delegate = own.init() as? any UISceneDelegate }
            first = window(scene)
            scene.delegate?.scene(scene, willConnectTo: session, options: options)
            center.post(name: UIScene.willConnectNotification, object: scene)
        }
        app.opened_ = first
        first?.makeKeyAndVisible()
        if scenes {
            scene.delegate?.sceneWillEnterForeground(scene)
            (app.applicationState, scene.activationState) = (.inactive, .foregroundInactive)
            center.post(name: UIScene.willEnterForegroundNotification, object: scene)
            center.post(name: willEnterForegroundNotification, object: app)
            let all = app.opens ?? []
            app.opens = nil
            // Who appears has been laid out: measured.
            UIWindow.seen.forEach { $0.layoutIfNeeded() }
            for one in all { one() }
        } else { scene.activationState = .foregroundInactive }
        (app.applicationState, scene.activationState) = (.active, .foregroundActive)
        if scenes { scene.delegate?.sceneDidBecomeActive(scene); center.post(name: UIScene.didActivateNotification, object: scene) } else { app.delegate?.applicationDidBecomeActive(app) }
        center.post(name: didBecomeActiveNotification, object: app)
        // The first screen: what was asked for once it shows is done, too.
        for _ in 0..<3 { _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.01)) }
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        OpenApp.go()
    }
    /// An app whose `@main` is its delegate: what opens one calls this. It begins in the storyboard that its Info.plist names, if any, and
    /// has scenes if that says so.
    public static func open(_ own: any UIApplicationDelegate) {
        shared.own = own
        // One that says what its scenes are has them, whatever its Info.plist says: measured. Older SDKs let apps be without, and there are many of them still.
        var says = Says(own)
        let scenes = UISceneConfiguration.manifest != nil || says.has("application:configurationForConnecting:options:")
        if !scenes { NSLog("%@", "blinkrun opens this app, and an iPhone won't: UIScene life cycle is required for apps built with the SDK of iOS 27") }
        open(scenes: scenes) { scene in
            // An app's own, where its Info.plist says nothing of scenes.
            let board = shared.hasScenes ? scene.session.configuration.storyboard : UISceneConfiguration.board(Bundle.main.infoDictionary?["UIMainStoryboardFile"])
            guard let board else { return nil }
            let window = UIWindow(windowScene: scene)
            if shared.hasScenes { scene.delegate?.keeps(window) } else { own.keeps(window) }
            window.rootViewController = board.instantiateInitialViewController()
            return window
        }
    }
}
/// What a `main.swift` opens its app with. Here it comes back in a program that runs tests, which goes on with them.
@MainActor @discardableResult public func UIApplicationMain(_ argc: Int32, _ argv: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>, _ principal: String?, _ delegate: String?) -> Int32 {
    func kind(_ n: String, _ word: String) -> NSObject.Type { NSClassFromString(n) as? NSObject.Type ?? { fatalError("*** Terminating app due to uncaught exception 'NSInternalInconsistencyException', reason: 'Unable to instantiate the UIApplication \(word) instance. No class named \(n) is loaded.'") }() }
    if let principal, let k = kind(principal, "subclass") as? UIApplication.Type { UIApplication.kind = k }
    let own = delegate.flatMap { kind($0, "delegate").init() as? any UIApplicationDelegate }
    UIApplication.open(own ?? (UIApplication.shared as? any UIApplicationDelegate) ?? Nobody())
    return 0
}
private final class Nobody: NSObject, UIApplicationDelegate {}
extension UIApplicationDelegate {
    /// What `@main` calls
    public static func main() { UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Self.self)) }
}
