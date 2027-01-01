import Foundation

// How an app opens: what its Info.plist says of its scenes, who the delegates of those are, and in which order all of them hear of it.

@MainActor @preconcurrency public final class UISceneConfiguration: NSObject {
    public let name: String?, role: UISceneSession.Role
    public var delegateClass: AnyClass?, sceneClass: AnyClass?
    /// The storyboard that the scene begins in
    var board: String?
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
        (delegateClass, sceneClass, board) = (type("UISceneDelegateClassName"), type("UISceneClassName"), said?["UISceneStoryboardFile"] as? String)
    }
    static var manifest: [String: Any]? { Bundle.main.infoDictionary?["UIApplicationSceneManifest"] as? [String: Any] }
}
@MainActor @preconcurrency public final class UISceneSession: NSObject {
    @_foreign public nonisolated struct Role: Hashable, Sendable, RawRepresentable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let windowApplication = Self(rawValue: "UIWindowSceneSessionRoleApplication"), windowExternalDisplayNonInteractive = Self(rawValue: "UIWindowSceneSessionRoleExternalDisplayNonInteractive") }
    public let persistentIdentifier = UUID().uuidString, role = Role.windowApplication
    public internal(set) lazy var configuration = UISceneConfiguration(name: nil, sessionRole: .windowApplication)
    public weak var scene: UIScene?
    public var userInfo: [String: Any]?, stateRestorationActivity: NSUserActivity?
}
/// Apple's protocols have it as an optional member: a delegate has a window or not, which may be nil or not.
extension UIApplicationDelegate { public var window: UIWindow?? { Self.window(of: self) } }
extension UIWindowSceneDelegate { public var window: UIWindow?? { Self.window(of: self) } }
extension NSObjectProtocol {
    fileprivate static func window(of d: AnyObject) -> UIWindow?? { _message(d, "window", 1).map { $0(d, nil, nil) as? UIWindow } }
    /// Hands the window that UIKit made to a delegate that has a place for it.
    func keeps(_ w: UIWindow) { if let set = _message(self, "window", 2) { _ = set(self, w, nil) } }
}

/// What the app's icon offers under a long press. Nobody presses it here.
@MainActor @preconcurrency open class UIApplicationShortcutItem: NSObject {
    public fileprivate(set) var type: String, localizedTitle: String, localizedSubtitle: String?, icon: UIApplicationShortcutIcon?, userInfo: [String: any NSSecureCoding]?
    public init(type: String, localizedTitle: String, localizedSubtitle: String? = nil, icon: UIApplicationShortcutIcon? = nil, userInfo: [String: any NSSecureCoding]? = nil) { (self.type, self.localizedTitle, self.localizedSubtitle, self.icon, self.userInfo) = (type, localizedTitle, localizedSubtitle, icon, userInfo) }
}
@MainActor @preconcurrency public final class UIMutableApplicationShortcutItem: UIApplicationShortcutItem {
    public override var type: String { get { super.type } set { super.type = newValue } }
    public override var localizedTitle: String { get { super.localizedTitle } set { super.localizedTitle = newValue } }
}
@MainActor @preconcurrency public final class UIApplicationShortcutIcon: NSObject {
    let image: UIImage?
    public init(systemImageName n: String) { image = UIImage(systemName: n) }
    public init(templateImageName n: String) { image = UIImage(named: n) }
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
        startTypes()
        (app.applicationState, scene.activationState) = (.inactive, .unattached)
        var first = scenes ? nil : window(scene)
        _ = app.delegate?.application(app, willFinishLaunchingWithOptions: nil)
        _ = app.delegate?.application(app, didFinishLaunchingWithOptions: nil)
        center.post(name: didFinishLaunchingNotification, object: app)
        if scenes {
            let session = scene.session, how = app.delegate?.application(app, configurationForConnecting: session, options: options) ?? session.configuration
            session.configuration = how
            if let own = how.sceneClass as? UIWindowScene.Type { scene = own.init(session: session, connectionOptions: options); app.connectedScenes = [scene]; scene.activationState = .unattached }
            if let own = how.delegateClass as? NSObject.Type { scene.delegate = own.init() as? any UISceneDelegate }
            first = window(scene)
            scene.delegate?.scene(scene, willConnectTo: session, options: options)
            center.post(name: UIScene.willConnectNotification, object: scene)
        }
        scene.activationState = .foregroundInactive
        app.opened_ = first
        first?.makeKeyAndVisible()
        if scenes { scene.delegate?.sceneWillEnterForeground(scene); center.post(name: UIScene.willEnterForegroundNotification, object: scene) }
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
        open(scenes: UISceneConfiguration.manifest != nil) { scene in
            guard let board = shared.hasScenes ? scene.session.configuration.board : Bundle.main.infoDictionary?["UIMainStoryboardFile"] as? String else { return nil }
            return unready("the storyboard \(board), which the app begins in")
        }
    }
}
