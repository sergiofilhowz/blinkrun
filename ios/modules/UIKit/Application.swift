import CoreGraphics
@_spi(Modules) import QuartzCore

@_foreign public nonisolated enum UIInterfaceOrientation: Int, Sendable { case unknown, portrait, portraitUpsideDown, landscapeLeft = 4, landscapeRight = 3; public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }; public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown } }
@_foreign public nonisolated struct UIInterfaceOrientationMask: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let portrait = Self(rawValue: 2), portraitUpsideDown = Self(rawValue: 4), landscapeRight = Self(rawValue: 8), landscapeLeft = Self(rawValue: 16), landscape: Self = [.landscapeLeft, .landscapeRight], all: Self = [.portrait, .landscape, .portraitUpsideDown], allButUpsideDown: Self = [.portrait, .landscape]
}
@_foreign public nonisolated enum UIStatusBarStyle: Int, Sendable { case `default`, lightContent, darkContent = 3 }

/// The iPhone of the test. One is made by the runner before the app starts.
public nonisolated struct Phone: Sendable {
    /// Apple's simulator gives the name it has itself.
    public var name = getenv("SIMULATOR_DEVICE_NAME").map { String(cString: $0) } ?? "iPhone", model = "iPhone", machine = "iPhone18,3", idiom = UIUserInterfaceIdiom.phone, system = "27.2", size = CGSize(width: 402, height: 874), scale: CGFloat = 3, frames = 120
    /// What the island and the home bar take.
    public var safeArea: UIEdgeInsets {
        let top = above, bar: CGFloat = top == 20 ? 0 : 34
        return isLying ? UIEdgeInsets(top: 0, left: top == 20 ? 0 : top, bottom: bar == 0 ? 0 : 20, right: top == 20 ? 0 : top) : UIEdgeInsets(top: top, left: 0, bottom: bar, right: 0)
    }
    public var statusBar: CGFloat { isLying ? 0 : above == 62 ? 54 : above }
    /// By how high a phone is: those with a button under the screen have neither notch nor bar.
    private var above: CGFloat { size.height < 2 * size.width ? 20 : [812: 50, 844: 47, 852: 59, 896: 48, 926: 47, 932: 59][size.height] ?? 62 }
    /// How round its glass is at the corners: what lies as far from two edges as its own corners need has corners around the same middle.
    public static let corner: CGFloat = 62
    public init() {}
    /// Another one for tests whose pictures were taken on it: `BLINKRUN_PHONE=375x667@2`, its points and its scale.
    nonisolated(unsafe) public static var current: Phone = {
        var phone = Phone()
        let n = (getenv("BLINKRUN_PHONE").map { String(cString: $0) } ?? "").split { $0 == "x" || $0 == "@" }.compactMap { Double(String($0)) }
        if n.count == 3 { (phone.size, phone.scale) = (CGSize(width: n[0], height: n[1]), CGFloat(n[2])) }
        return phone
    }()
}

@MainActor @preconcurrency public final class UIScreen: NSObject, UITraitEnvironment {
    public func traitCollectionDidChange(_ previous: UITraitCollection?) {}
    @objc(mainScreen) public static let main = UIScreen()
    public class var screens: [UIScreen] { [main] }
    public var bounds: CGRect { CGRect(origin: .zero, size: Phone.current.screen) }
    /// However the phone is turned, it is that of one that stands.
    public var nativeBounds: CGRect { CGRect(x: 0, y: 0, width: Phone.current.size.width * scale, height: Phone.current.size.height * scale) }
    public var scale: CGFloat { Phone.current.scale }
    public var nativeScale: CGFloat { scale }
    public var maximumFramesPerSecond: Int { Phone.current.frames }
    public var brightness: CGFloat = 0.5, isCaptured = false
    /// What the phone's settings say. An app that is opened in dark colours finds it so from its first line on.
    public var style = ProcessInfo.processInfo.environment["BLINKRUN_LOOK"] == "dark" ? UIUserInterfaceStyle.dark : .light {
        didSet {
            UITraitCollection.current = traitCollection
            if oldValue != style { for w in UIWindow.seen { w.traitsMayHaveChanged() } }
        }
    }
    /// How large people want their words. Tests ask for one as they do at Apple's, by an argument.
    @_spi(Modules) public var words = UserDefaults.standard.string(forKey: "UIPreferredContentSizeCategoryName").map { UIContentSizeCategory(rawValue: $0) } ?? ProcessInfo.processInfo.environment["BLINKRUN_TEXT"].flatMap { UIContentSizeCategory(short: $0) } ?? .large {
        didSet {
            guard oldValue != words else { return }
            UITraitCollection.current = traitCollection
            for w in UIWindow.seen { w.traitsMayHaveChanged() }
            NotificationCenter.default.post(name: UIContentSizeCategory.didChangeNotification, object: self, userInfo: [UIContentSizeCategory.newValueUserInfoKey: words.rawValue])
        }
    }
    private var made: UITraitCollection?
    /// What is the same for every phone here
    private static func rest(_ t: inout any UIMutableTraits) {
        (t.accessibilityContrast, t.legibilityWeight, t.userInterfaceLevel, t.listEnvironment, t.tabAccessoryEnvironment) = (.normal, .regular, .base, .none, .none)
        (t.displayGamut, t.forceTouchCapability, t.activeAppearance, t.sceneCaptureState, t.imageDynamicRange) = (.P3, .unavailable, .active, .inactive, .standard)
    }
    public var traitCollection: UITraitCollection {
        let tall = (Turning.wasLying ?? Phone.current.isLying) && Phone.current.idiom != .pad ? UIUserInterfaceSizeClass.compact : .regular
        if let made, made.userInterfaceStyle == style, made.verticalSizeClass == tall, made.preferredContentSizeCategory == words { return made }
        let new = UITraitCollection { $0.userInterfaceStyle = self.style; $0.displayScale = self.scale; $0.preferredContentSizeCategory = self.words; $0.horizontalSizeClass = Phone.current.idiom == .pad ? .regular : .compact; $0.verticalSizeClass = tall; $0[UITraitUserInterfaceIdiom.self] = Phone.current.idiom; $0.layoutDirection = UIApplication.way == .rightToLeft ? .rightToLeft : .leftToRight; Self.rest(&$0) }
        made = new
        return new
    }
    public var coordinateSpace: any UICoordinateSpace { ScreenSpace() }
    public var fixedCoordinateSpace: any UICoordinateSpace { ScreenSpace() }
    public func snapshotView(afterScreenUpdates: Bool) -> UIView { UIApplication.shared.keyWindow?.snapshotView(afterScreenUpdates: afterScreenUpdates) ?? UIView() }
}
private final class ScreenSpace: NSObject, UICoordinateSpace {
    var bounds: CGRect { UIScreen.main.bounds }
    func convert(_ p: CGPoint, to space: any UICoordinateSpace) -> CGPoint { (space as? UIView)?.convert(p, from: self) ?? p }
    func convert(_ p: CGPoint, from space: any UICoordinateSpace) -> CGPoint { (space as? UIView)?.convert(p, to: self) ?? p }
    func convert(_ r: CGRect, to space: any UICoordinateSpace) -> CGRect { (space as? UIView)?.convert(r, from: self) ?? r }
    func convert(_ r: CGRect, from space: any UICoordinateSpace) -> CGRect { (space as? UIView)?.convert(r, to: self) ?? r }
}

@_foreign public nonisolated enum UIDeviceOrientation: Int, Sendable {
    case unknown, portrait, portraitUpsideDown, landscapeLeft, landscapeRight, faceUp, faceDown
    public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown }
    public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }
    public var isFlat: Bool { self == .faceUp || self == .faceDown }
    public var isValidInterfaceOrientation: Bool { isPortrait || isLandscape }
}
@MainActor @preconcurrency public final class UIDevice: NSObject {
    @_foreign public nonisolated enum BatteryState: Int, Sendable { case unknown, unplugged, charging, full }
    @objc(currentDevice) public static let current = UIDevice()
    public var name: String { Phone.current.name }
    public var model: String { Phone.current.model }
    public var localizedModel: String { Phone.current.model }
    public var systemName: String { Phone.current.idiom == .pad ? "iPadOS" : "iOS" }
    public var systemVersion: String { Phone.current.system }
    public var userInterfaceIdiom: UIUserInterfaceIdiom { Phone.current.idiom }
    public var identifierForVendor: UUID? { UUID(uuidString: "B1132C0E-0000-4000-8000-000000000001") }
    public var orientation: UIDeviceOrientation { Turning.held }
    /// A simulator has neither, and Apple's says so as well to whoever turns them on.
    public var isProximityMonitoringEnabled: Bool { get { false } set {} }
    public var isBatteryMonitoringEnabled: Bool { get { false } set {} }
    public var proximityState: Bool { false }
    public var batteryLevel: Float { -1 }
    public var batteryState: BatteryState { .unknown }
    public var isGeneratingDeviceOrientationNotifications: Bool { Turning.listeners > 0 }
    public func beginGeneratingDeviceOrientationNotifications() { Turning.listeners += 1 }
    public func endGeneratingDeviceOrientationNotifications() { Turning.listeners = max(0, Turning.listeners - 1) }
    public func playInputClick() {}
    public nonisolated static let orientationDidChangeNotification = Notification.Name("UIDeviceOrientationDidChangeNotification"), proximityStateDidChangeNotification = Notification.Name("UIDeviceProximityStateDidChangeNotification")
}

@_foreign public nonisolated struct UIBackgroundTaskIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let invalid = Self(rawValue: 0) }

@objc @MainActor @preconcurrency public protocol UIApplicationDelegate: NSObjectProtocol {
    @objc optional var window: UIWindow? { get set }
    func application(_ a: UIApplication, willFinishLaunchingWithOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool
    func application(_ a: UIApplication, didFinishLaunchingWithOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool
    func application(_ a: UIApplication, supportedInterfaceOrientationsFor: UIWindow?) -> UIInterfaceOrientationMask
    func applicationDidReceiveMemoryWarning(_ a: UIApplication)
    func applicationWillTerminate(_ a: UIApplication)
    func applicationDidBecomeActive(_ a: UIApplication)
    func applicationWillResignActive(_ a: UIApplication)
    func applicationDidEnterBackground(_ a: UIApplication)
    func applicationWillEnterForeground(_ a: UIApplication)
    func application(_ a: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any]) -> Bool
    // The two that it was before: each is asked where the next isn't there.
    func application(_ a: UIApplication, open url: URL, sourceApplication: String?, annotation: Any) -> Bool
    func application(_ a: UIApplication, handleOpen url: URL) -> Bool
    func application(_ a: UIApplication, configurationForConnecting: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration
    func application(_ a: UIApplication, didFailToRegisterForRemoteNotificationsWithError: any Error)
    // What the system tells of here only if it is asked of it from outside, which nobody can yet
    func application(_ a: UIApplication, continue: NSUserActivity, restorationHandler: @escaping ([any UIUserActivityRestoring]?) -> Void) -> Bool
    func application(_ a: UIApplication, willContinueUserActivityWithType: String) -> Bool
    func application(_ a: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken: Data)
    func application(_ a: UIApplication, didReceiveRemoteNotification: [AnyHashable: Any], fetchCompletionHandler: @escaping (UIBackgroundFetchResult) -> Void)
    func application(_ a: UIApplication, performFetchWithCompletionHandler: @escaping (UIBackgroundFetchResult) -> Void)
    func application(_ a: UIApplication, handleEventsForBackgroundURLSession: String, completionHandler: @escaping () -> Void)
    func application(_ a: UIApplication, didDiscardSceneSessions: Set<UISceneSession>)
    func applicationSignificantTimeChange(_ a: UIApplication)
    func application(_ a: UIApplication, shouldSaveSecureApplicationState: NSCoder) -> Bool
    func application(_ a: UIApplication, shouldRestoreSecureApplicationState: NSCoder) -> Bool
    func application(_ a: UIApplication, viewControllerWithRestorationIdentifierPath: [String], coder: NSCoder) -> UIViewController?
    func application(_ a: UIApplication, willEncodeRestorableStateWith: NSCoder)
    func application(_ a: UIApplication, didDecodeRestorableStateWith: NSCoder)
    func application(_ a: UIApplication, handleWatchKitExtensionRequest: [AnyHashable: Any]?, reply: @escaping ([AnyHashable: Any]?) -> Void)
    func applicationShouldRequestHealthAuthorization(_ a: UIApplication)
    // Told of by nobody any more, or to whom has scenes: for apps that still have them.
    @objc optional func application(_ a: UIApplication, didRegister s: UIUserNotificationSettings)
    @objc optional func application(_ a: UIApplication, didReceive n: UILocalNotification)
    @objc optional func application(_ a: UIApplication, didReceiveRemoteNotification i: [AnyHashable: Any])
    @objc optional func application(_ a: UIApplication, handleActionWithIdentifier i: String?, for n: UILocalNotification, completionHandler: @escaping () -> Void)
    @objc optional func application(_ a: UIApplication, handleActionWithIdentifier i: String?, for n: UILocalNotification, withResponseInfo r: [AnyHashable: Any], completionHandler: @escaping () -> Void)
    @objc optional func application(_ a: UIApplication, handleActionWithIdentifier i: String?, forRemoteNotification n: [AnyHashable: Any], completionHandler: @escaping () -> Void)
    @objc optional func application(_ a: UIApplication, handleActionWithIdentifier i: String?, forRemoteNotification n: [AnyHashable: Any], withResponseInfo r: [AnyHashable: Any], completionHandler: @escaping () -> Void)
    @objc optional func application(_ a: UIApplication, willChangeStatusBarOrientation o: UIInterfaceOrientation, duration: TimeInterval)
    @objc optional func application(_ a: UIApplication, didChangeStatusBarOrientation o: UIInterfaceOrientation)
    @objc optional func application(_ a: UIApplication, willChangeStatusBarFrame r: CGRect)
    @objc optional func application(_ a: UIApplication, didChangeStatusBarFrame r: CGRect)
    func application(_ a: UIApplication, shouldAllowExtensionPointIdentifier: UIApplication.ExtensionPointIdentifier) -> Bool
    func applicationShouldAutomaticallyLocalizeKeyCommands(_ a: UIApplication) -> Bool
    func applicationProtectedDataDidBecomeAvailable(_ a: UIApplication)
    func applicationProtectedDataWillBecomeUnavailable(_ a: UIApplication)
}
@_foreign public nonisolated enum UIBackgroundFetchResult: UInt, Sendable { case newData, noData, failed }
/// What can be as it was when somebody went on with something elsewhere
@MainActor @preconcurrency public protocol UIUserActivityRestoring: NSObjectProtocol { func restoreUserActivityState(_ a: NSUserActivity) }
extension UIResponder: UIUserActivityRestoring { @objc open func restoreUserActivityState(_ a: NSUserActivity) {} }
extension UIApplicationDelegate {
    public func application(_ a: UIApplication, willFinishLaunchingWithOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { true }
    public func application(_ a: UIApplication, didFinishLaunchingWithOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { true }
    public func application(_ a: UIApplication, supportedInterfaceOrientationsFor: UIWindow?) -> UIInterfaceOrientationMask { Turning.said }
    public func applicationDidReceiveMemoryWarning(_ a: UIApplication) {}
    public func applicationWillTerminate(_ a: UIApplication) {}
    public func applicationDidBecomeActive(_ a: UIApplication) {}
    public func applicationWillResignActive(_ a: UIApplication) {}
    public func applicationDidEnterBackground(_ a: UIApplication) {}
    public func applicationWillEnterForeground(_ a: UIApplication) {}
    public func application(_ a: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any]) -> Bool { application(a, open: url, sourceApplication: options[.sourceApplication] as? String, annotation: options[.annotation] ?? [String: Any]()) }
    public func application(_ a: UIApplication, open url: URL, sourceApplication: String?, annotation: Any) -> Bool { application(a, handleOpen: url) }
    public func application(_ a: UIApplication, handleOpen url: URL) -> Bool { false }
    public func application(_ a: UIApplication, configurationForConnecting s: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration { s.configuration }
    public func application(_ a: UIApplication, didFailToRegisterForRemoteNotificationsWithError: any Error) {}
    public func application(_ a: UIApplication, continue: NSUserActivity, restorationHandler: @escaping ([any UIUserActivityRestoring]?) -> Void) -> Bool { false }
    public func application(_ a: UIApplication, willContinueUserActivityWithType: String) -> Bool { false }
    public func application(_ a: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken: Data) {}
    public func application(_ a: UIApplication, didReceiveRemoteNotification: [AnyHashable: Any], fetchCompletionHandler: @escaping (UIBackgroundFetchResult) -> Void) {}
    public func application(_ a: UIApplication, performFetchWithCompletionHandler: @escaping (UIBackgroundFetchResult) -> Void) {}
    public func application(_ a: UIApplication, handleEventsForBackgroundURLSession: String, completionHandler: @escaping () -> Void) {}
    public func application(_ a: UIApplication, didDiscardSceneSessions: Set<UISceneSession>) {}
    public func applicationSignificantTimeChange(_ a: UIApplication) {}
    public func application(_ a: UIApplication, shouldSaveSecureApplicationState: NSCoder) -> Bool { false }
    public func application(_ a: UIApplication, shouldRestoreSecureApplicationState: NSCoder) -> Bool { false }
    public func application(_ a: UIApplication, viewControllerWithRestorationIdentifierPath: [String], coder: NSCoder) -> UIViewController? { nil }
    public func application(_ a: UIApplication, willEncodeRestorableStateWith: NSCoder) {}
    public func application(_ a: UIApplication, didDecodeRestorableStateWith: NSCoder) {}
    public func application(_ a: UIApplication, handleWatchKitExtensionRequest: [AnyHashable: Any]?, reply: @escaping ([AnyHashable: Any]?) -> Void) {}
    public func applicationShouldRequestHealthAuthorization(_ a: UIApplication) {}
    public func application(_ a: UIApplication, shouldAllowExtensionPointIdentifier: UIApplication.ExtensionPointIdentifier) -> Bool { true }
    public func applicationShouldAutomaticallyLocalizeKeyCommands(_ a: UIApplication) -> Bool { true }
    public func applicationProtectedDataDidBecomeAvailable(_ a: UIApplication) {}
    public func applicationProtectedDataWillBecomeUnavailable(_ a: UIApplication) {}
}

@MainActor @preconcurrency open class UIApplication: UIResponder {
    /// What nobody in the windows knows of is asked of the app at last, and of its delegate.
    open override var next: UIResponder? { let d = delegate as? UIResponder; return d === self ? nil : d }
    @_foreign public nonisolated enum State: Int, Sendable { case active, inactive, background }
    @_foreign public nonisolated struct LaunchOptionsKey: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        private init(own: String) { rawValue = "UIApplicationLaunchOptions\(own)Key" }
        public static let url = Self(own: "URL"), sourceApplication = Self(own: "SourceApplication"), remoteNotification = Self(own: "RemoteNotification"), annotation = Self(own: "Annotation"), location = Self(own: "Location"), userActivityDictionary = Self(own: "UserActivityDictionary"), userActivityType = Self(own: "UserActivityType"), shortcutItem = Self(own: "ShortcutItem"), bluetoothCentrals = Self(own: "BluetoothCentrals"), bluetoothPeripherals = Self(own: "BluetoothPeripherals"), cloudKitShareMetadata = Self(own: "CloudKitShareMetadata")
    }
    @_foreign public nonisolated struct OpenURLOptionsKey: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let sourceApplication = Self(rawValue: "UIApplicationOpenURLOptionsSourceApplicationKey"), annotation = Self(rawValue: "UIApplicationOpenURLOptionsAnnotationKey"), openInPlace = Self(rawValue: "UIApplicationOpenURLOptionsOpenInPlaceKey") }
    @_foreign public nonisolated struct OpenExternalURLOptionsKey: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ raw: String) { rawValue = raw }; public static let universalLinksOnly = Self(rawValue: "UIApplicationOpenURLOptionUniversalLinksOnly") }
    /// What kind of one a `main.swift` asked for
    static var kind: UIApplication.Type = UIApplication.self
    @objc(sharedApplication) public static let shared: UIApplication = { let a = (kind as NSObject.Type).init() as! UIApplication; _hardware = { HardEvent.function($0) }; a.connectedScenes = [UIWindowScene(session: UISceneSession(), connectionOptions: UIScene.ConnectionOptions())]; return a }()
    /// What may also run beside an app asks for it by name. Without an app, as in tests that have none, it is nil.
    @discardableResult open nonisolated override class func perform(_ s: Selector!, with a: Any? = nil, with b: Any? = nil) -> Unmanaged<AnyObject>! {
        guard s.name == "sharedApplication" else { return super.perform(s, with: a, with: b) }
        return MainActor.assumeIsolated { shared.delegate == nil && shared.stateChanged == nil ? nil : Unmanaged.passUnretained(shared as AnyObject) }
    }
    open weak var delegate: (any UIApplicationDelegate)?
    /// Its own delegate, which nobody else holds.
    @_spi(Modules) public var own: (any UIApplicationDelegate)? { didSet { delegate = own } }
    /// The window that it opened with, which nobody else may hold.
    var opened_: UIWindow?
    /// Whether its scenes hear of what becomes of it, and not its delegate
    var hasScenes = true
    /// SwiftUI's scene hears of it here.
    @_spi(Modules) public var stateChanged: (() -> Void)?
    private var leaves = false
    open internal(set) var connectedScenes: Set<UIScene> = []
    open var openSessions: Set<UISceneSession> { Set(connectedScenes.map(\.session)) }
    /// What waits for an app with scenes to be in front, while it opens
    var opens: [() -> Void]?
    open var applicationState = State.active, isIdleTimerDisabled = false
    private var number = 0
    /// It is there a moment after it was said.
    open var applicationIconBadgeNumber: Int { get { number } set { DispatchQueue.main.async { MainActor.assumeIsolated { self.number = newValue } } } }
    open var windows: [UIWindow] { connectedScenes.flatMap { ($0 as? UIWindowScene)?.windows ?? [] } }
    open var keyWindow: UIWindow? { windows.first(where: \.isKeyWindow) }
    open var supportsMultipleScenes: Bool { Phone.current.idiom == .pad }
    open var preferredContentSizeCategory: UIContentSizeCategory { UIScreen.main.traitCollection.preferredContentSizeCategory }
    open var userInterfaceLayoutDirection: UIUserInterfaceLayoutDirection { Self.way }
    /// That of the language that the app speaks, or the one that Xcode's language "Right-to-Left" asks for.
    static let way: UIUserInterfaceLayoutDirection = UserDefaults.standard.bool(forKey: "NSForceRightToLeftWritingDirection") || Locale.Language(identifier: Bundle.main.preferredLocalizations.first ?? "en").characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    open var statusBarOrientation: UIInterfaceOrientation { Phone.way }
    /// What the app asked to open outside, in order.
    public private(set) var opened: [URL] = []
    /// What there is an app for, as on a simulator: Safari, Settings and the app itself. No Mail, and no Phone.
    open func canOpenURL(_ url: URL) -> Bool {
        let own = (Bundle.main.infoDictionary?["CFBundleURLTypes"] as? [[String: Any]] ?? []).flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        return (["http", "https", "app-settings"] + own).contains(url.scheme?.lowercased() ?? "")
    }
    open func open(_ url: URL, options: [OpenExternalURLOptionsKey: Any] = [:], completionHandler: ((Bool) -> Void)? = nil) { let can = goes(to: url, options); completionHandler?(can) }
    @discardableResult open func open(_ url: URL, options: [OpenExternalURLOptionsKey: Any] = [:]) async -> Bool { goes(to: url, options) }
    /// Only an app that has the link as its own takes one that is asked for so, and there is none here.
    private func goes(to url: URL, _ o: [OpenExternalURLOptionsKey: Any]) -> Bool { guard canOpenURL(url), o[.universalLinksOnly] as? Bool != true else { return false }; opened.append(url); OpenApp.tell("open", url.absoluteString); return true }
    private var tasks = 0
    /// How often it was asked to hear no finger, and hasn't been told otherwise since
    var deaf = 0
    open func beginBackgroundTask(withName: String? = nil, expirationHandler: (() -> Void)? = nil) -> UIBackgroundTaskIdentifier { tasks += 1; return UIBackgroundTaskIdentifier(rawValue: tasks) }
    open func beginBackgroundTask(expirationHandler: (() -> Void)? = nil) -> UIBackgroundTaskIdentifier { beginBackgroundTask(withName: nil, expirationHandler: expirationHandler) }
    open func endBackgroundTask(_ t: UIBackgroundTaskIdentifier) {}
    nonisolated open var backgroundTimeRemaining: TimeInterval { .greatestFiniteMagnitude }
    /// Nobody sends any to this phone, so an app hears what one without leave to receive them does.
    open func registerForRemoteNotifications() {
        DispatchQueue.main.async { [self] in delegate?.application(self, didFailToRegisterForRemoteNotificationsWithError: NSError(domain: NSCocoaErrorDomain, code: 3000, userInfo: [NSLocalizedDescriptionKey: "no valid “aps-environment” entitlement string found for application"])) }
    }
    open func sendEvent(_ event: UIEvent) { for one in windows { one.sendEvent(event) } }
    @discardableResult @objc(sendAction:to:from:forEvent:) open func sendAction(_ action: Selector, to target: Any?, from sender: Any?, for event: UIEvent?) -> Bool {
        guard let on = target ?? keyWindow?.first?.target(forAction: action, withSender: sender) else { return false }
        action.send(to: on as AnyObject, sender, event)
        return true
    }
    open func setAlternateIconName(_ n: String?) async throws { alternateIconName = n }
    open private(set) var alternateIconName: String?
    public nonisolated static let didBecomeActiveNotification = Notification.Name("UIApplicationDidBecomeActiveNotification"), willResignActiveNotification = Notification.Name("UIApplicationWillResignActiveNotification"), didEnterBackgroundNotification = Notification.Name("UIApplicationDidEnterBackgroundNotification"), willEnterForegroundNotification = Notification.Name("UIApplicationWillEnterForegroundNotification")
    public nonisolated static let didFinishLaunchingNotification = Notification.Name("UIApplicationDidFinishLaunchingNotification"), willTerminateNotification = Notification.Name("UIApplicationWillTerminateNotification"), didReceiveMemoryWarningNotification = Notification.Name("UIApplicationDidReceiveMemoryWarningNotification"), significantTimeChangeNotification = Notification.Name("UIApplicationSignificantTimeChangeNotification"), userDidTakeScreenshotNotification = Notification.Name("UIApplicationUserDidTakeScreenshotNotification")
    public nonisolated static let openSettingsURLString = "app-settings:", openNotificationSettingsURLString = "app-settings:notifications"
}
@MainActor @preconcurrency open class UISceneDestructionRequestOptions: NSObject {}
@MainActor @preconcurrency public protocol UISceneDelegate: NSObjectProtocol {
    func scene(_ s: UIScene, willConnectTo: UISceneSession, options: UIScene.ConnectionOptions)
    func sceneWillEnterForeground(_ s: UIScene)
    func sceneDidBecomeActive(_ s: UIScene)
    func sceneWillResignActive(_ s: UIScene)
    func sceneDidEnterBackground(_ s: UIScene)
    func sceneDidDisconnect(_ s: UIScene)
    func scene(_ s: UIScene, openURLContexts: Set<UIOpenURLContext>)
    func scene(_ s: UIScene, willContinueUserActivityWithType: String)
    func scene(_ s: UIScene, continue userActivity: NSUserActivity)
    func scene(_ s: UIScene, didFailToContinueUserActivityWithType: String, error: any Error)
    func stateRestorationActivity(for s: UIScene) -> NSUserActivity?
    func scene(_ s: UIScene, restoreInteractionStateWith: NSUserActivity)
    func scene(_ s: UIScene, didUpdate: NSUserActivity)
}
/// A link that somebody else has the app open.
@MainActor @preconcurrency public final class UIOpenURLContext: NSObject { public let url: URL, options = UIScene.OpenURLOptions(); init(_ u: URL) { url = u } }
extension UISceneDelegate {
    public func scene(_ s: UIScene, willConnectTo: UISceneSession, options: UIScene.ConnectionOptions) {}
    public func sceneWillEnterForeground(_ s: UIScene) {}
    public func sceneDidBecomeActive(_ s: UIScene) {}
    public func sceneWillResignActive(_ s: UIScene) {}
    public func sceneDidEnterBackground(_ s: UIScene) {}
    public func sceneDidDisconnect(_ s: UIScene) {}
    public func scene(_ s: UIScene, openURLContexts: Set<UIOpenURLContext>) {}
    public func scene(_ s: UIScene, willContinueUserActivityWithType: String) {}
    public func scene(_ s: UIScene, continue userActivity: NSUserActivity) {}
    public func scene(_ s: UIScene, didFailToContinueUserActivityWithType: String, error: any Error) {}
    public func stateRestorationActivity(for s: UIScene) -> NSUserActivity? { nil }
    public func scene(_ s: UIScene, restoreInteractionStateWith: NSUserActivity) {}
    public func scene(_ s: UIScene, didUpdate: NSUserActivity) {}
}
@objc @MainActor @preconcurrency public protocol UIWindowSceneDelegate: UISceneDelegate {
    @objc optional var window: UIWindow? { get set }
    func windowScene(_ s: UIWindowScene, didUpdateEffectiveGeometry: UIWindowScene.Geometry)
    func windowScene(_ s: UIWindowScene, performActionFor: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void)
    func supportedInterfaceOrientations(for s: UIWindowScene) -> UIInterfaceOrientationMask
    func preferredWindowingControlStyle(for s: UIWindowScene) -> UIWindowScene.WindowingControlStyle
}
extension UIWindowSceneDelegate {
    public func windowScene(_ s: UIWindowScene, didUpdateEffectiveGeometry: UIWindowScene.Geometry) {}
    public func windowScene(_ s: UIWindowScene, performActionFor: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {}
    /// As the app has it of itself
    public func supportedInterfaceOrientations(for s: UIWindowScene) -> UIInterfaceOrientationMask { let a = UIApplication.shared; return a.delegate?.application(a, supportedInterfaceOrientationsFor: s.keyWindow) ?? Turning.said }
    public func preferredWindowingControlStyle(for s: UIWindowScene) -> UIWindowScene.WindowingControlStyle { .automatic }
}

// MARK: An app that is open

extension UIApplication {
    /// The app is asked to open a link: the views that wait for one get it, and who it belongs to.
    @_spi(Fingers) public func take(_ url: URL) {
        go(away: false)
        func tell(_ v: UIView) -> Bool { v.takes(url) || v.subviews.contains(where: tell) }
        if UIWindow.seen.reversed().contains(where: tell) { return }
        if let scene = connectedScenes.first, let d = scene.delegate { d.scene(scene, openURLContexts: [UIOpenURLContext(url)]) } else { _ = delegate?.application(self, open: url, options: [:]) }
    }
    /// Leaves the app for the home screen, or comes back to it, by way of a state in between: that lasts as long as the app takes to
    /// shrink or to grow.
    func go(away: Bool) {
        guard leaves != away, let scene = connectedScenes.first as? UIWindowScene else { return }
        leaves = away
        // An app with scenes hears of it by its scenes.
        let alone = hasScenes ? nil : delegate
        func step(_ state: State, _ stage: UIScene.ActivationState, _ n: Notification.Name, _ m: Notification.Name) {
            (applicationState, scene.activationState) = (state, stage)
            NotificationCenter.default.post(name: m, object: scene)
            NotificationCenter.default.post(name: n, object: self)
            stateChanged?()
        }
        if away, applicationState == .active {
            scene.delegate?.sceneWillResignActive(scene); alone?.applicationWillResignActive(self)
            step(.inactive, .foregroundInactive, Self.willResignActiveNotification, UIScene.willDeactivateNotification)
        } else if !away, applicationState == .background {
            scene.delegate?.sceneWillEnterForeground(scene); alone?.applicationWillEnterForeground(self)
            step(.inactive, .foregroundInactive, Self.willEnterForegroundNotification, UIScene.willEnterForegroundNotification)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [self] in
            guard leaves == away, applicationState == .inactive, away || !Board.isAsking else { return }
            if away {
                scene.delegate?.sceneDidEnterBackground(scene); alone?.applicationDidEnterBackground(self)
                step(.background, .background, Self.didEnterBackgroundNotification, UIScene.didEnterBackgroundNotification)
            } else {
                scene.delegate?.sceneDidBecomeActive(scene); alone?.applicationDidBecomeActive(self)
                step(.active, .foregroundActive, Self.didBecomeActiveNotification, UIScene.didActivateNotification)
            }
        }
    }
}

@MainActor @preconcurrency open class UIScene: UIResponder {
    open override var next: UIResponder? { UIApplication.shared }
    @_foreign public nonisolated enum ActivationState: Int, Sendable { case unattached = -1, foregroundActive, foregroundInactive, background }
    @MainActor @preconcurrency public final class ConnectionOptions: NSObject { public internal(set) var urlContexts: Set<UIOpenURLContext> = [], userActivities: Set<NSUserActivity> = [], handoffUserActivityType: String?, sourceApplication: String?, shortcutItem: UIApplicationShortcutItem?, notificationResponse: UNNotificationResponse? }
    @MainActor @preconcurrency open class ActivationRequestOptions: NSObject { open var requestingScene: UIScene? }
    public let session: UISceneSession
    open var activationState = ActivationState.foregroundActive, title: String! = "", delegate: (any UISceneDelegate)?
    public init(session: UISceneSession, connectionOptions: ConnectionOptions) { self.session = session; super.init(); session.scene = self }
    public nonisolated static let willConnectNotification = Notification.Name("UISceneWillConnectNotification"), didDisconnectNotification = Notification.Name("UISceneDidDisconnectNotification"), didActivateNotification = Notification.Name("UISceneDidActivateNotification"), willDeactivateNotification = Notification.Name("UISceneWillDeactivateNotification"), willEnterForegroundNotification = Notification.Name("UISceneWillEnterForegroundNotification"), didEnterBackgroundNotification = Notification.Name("UISceneDidEnterBackgroundNotification")
}
@MainActor @preconcurrency public final class UIStatusBarManager: NSObject { public var statusBarFrame: CGRect { CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: isStatusBarHidden ? 0 : Phone.current.statusBar) }; public var isStatusBarHidden: Bool { Phone.current.isLying || UIApplication.shared.keyWindow?.hidesHour == true }; public var statusBarStyle: UIStatusBarStyle { UIApplication.shared.keyWindow?.hourStyle ?? .default } }
@MainActor @preconcurrency open class UIWindowScene: UIScene, UITraitEnvironment, UITraitChangeObservable {
    public class GeometryPreferences: NSObject { public final class iOS: GeometryPreferences { public var interfaceOrientations: UIInterfaceOrientationMask?; public override init() { super.init() }; public init(interfaceOrientations: UIInterfaceOrientationMask) { self.interfaceOrientations = interfaceOrientations; super.init() } } }
    public final class Geometry: NSObject { private let was: UIInterfaceOrientation?; init(_ w: UIInterfaceOrientation? = nil) { was = w }; public var interfaceOrientation: UIInterfaceOrientation { was ?? Phone.way }; public var coordinateSpace: any UICoordinateSpace { UIScreen.main.coordinateSpace }; public var isInteractivelyResizing: Bool { false } }
    public let screen = UIScreen.main, effectiveGeometry = Geometry(), statusBarManager: UIStatusBarManager? = UIStatusBarManager()
    /// Whoever made a window keeps it: one that nobody has is gone, here too.
    private struct There { weak var window: UIWindow? }
    private var there: [There] = []
    open var windows: [UIWindow] { there.compactMap(\.window) }
    func has(_ w: UIWindow, _ on: Bool) { there.removeAll { $0.window == nil || !on && $0.window === w }; if on, !windows.contains(w) { there.append(There(window: w)); _ = hearers } }
    open var keyWindow: UIWindow? { windows.first(where: \.isKeyWindow) }
    open var traitCollection: UITraitCollection { let all = (traitOverrides as! TraitChanges).all; return all.isEmpty ? screen.traitCollection : screen.traitCollection.modifyingTraits { t in for one in all.values { one(&t) } } }
    open lazy var traitOverrides: any UITraitOverrides = TraitChanges { [weak self] in self?.windows.forEach { $0.traitsTurn() } }
    private lazy var hearers = TraitHearers(traitCollection)
    func watch(_ w: TraitWatch) { hearers.add(w) }
    func unwatch(_ r: any UITraitChangeRegistration) { hearers.remove(r) }
    open func traitCollectionDidChange(_ previous: UITraitCollection?) {}
    /// One of its windows is about to be told.
    func hears() { hearers.tell(self, traitCollection) }
    open var coordinateSpace: any UICoordinateSpace { screen.coordinateSpace }
    open var interfaceOrientation: UIInterfaceOrientation { Phone.way }
    open var sizeRestrictions: UISceneSizeRestrictions? { nil }
    open func requestGeometryUpdate(_ p: GeometryPreferences, errorHandler: ((any Error) -> Void)? = nil) { if let p = p as? GeometryPreferences.iOS {
        guard let wanted = p.interfaceOrientations, let all = Turning.settle(wanted: wanted), let errorHandler else { return }
        let says = "None of the requested orientations are supported by the view controller. Requested: \(wanted.names); Supported: \(all.names)"
        DispatchQueue.main.async { errorHandler(UISceneError(.geometryRequestDenied, userInfo: [NSLocalizedDescriptionKey: says])) }
    } }
}
@MainActor @preconcurrency public final class UISceneSizeRestrictions: NSObject { public var minimumSize = CGSize.zero, maximumSize = CGSize.zero, allowsFullScreen = true }

@MainActor @preconcurrency open class UIWindow: UIView {
    @_foreign public nonisolated struct Level: Hashable, Comparable, Sendable, RawRepresentable {
        public let rawValue: CGFloat
        public init(rawValue: CGFloat) { self.rawValue = rawValue }
        public init(_ v: CGFloat) { rawValue = v }
        public static let normal = Self(0), statusBar = Self(1000), alert = Self(2000)
        public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
        public static func + (a: Self, b: CGFloat) -> Self { Self(a.rawValue + b) }
        public static func - (a: Self, b: CGFloat) -> Self { Self(a.rawValue - b) }
    }
    override func traitsMayHaveChanged(deep: Bool) { windowScene?.hears(); super.traitsMayHaveChanged(deep: deep) }
    deinit { DispatchQueue.main.async { MainActor.assumeIsolated { Keyboard.update() } } }
    weak var first: UIResponder? { didSet { if oldValue !== first { if first != nil { Keyboard.at = self }; Keyboard.update() } } }
    @_spi(Modules) public var holder: UIResponder? { first }
    open weak var windowScene: UIWindowScene? { didSet { if oldValue !== windowScene { oldValue?.has(self, false); clearChanged() }; windowScene?.has(self, true); screens() } }
    /// One of the system's own, which shows without a scene
    var isSystems: Bool { false }
    private func screens() { let can = windowScene != nil || isSystems, on = !isHidden && can; layer.isBehind = can && !on && (layer.isScreen || layer.isBehind); if layer.isScreen != on { layer.isScreen = on; setNeedsLayout() } }
    open var windowLevel = Level.normal
    open var screen: UIScreen { .main }
    open private(set) var isKeyWindow = false
    private lazy var undoing = UndoManager()
    /// The last in the chain: who has none of their own share the window's.
    open override var undoManager: UndoManager? { undoing }
    open var canBecomeKey: Bool { true }
    public override init(frame: CGRect) { super.init(frame: frame); isHidden = true }
    /// One of no size that was said is as large as the screen.
    public convenience init() { self.init(frame: UIScreen.main.bounds) }
    public init(windowScene: UIWindowScene) { super.init(frame: UIScreen.main.bounds); isHidden = true; self.windowScene = windowScene; windowScene.has(self, true) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open override var next: UIResponder? { windowScene ?? UIApplication.shared }
    open var rootViewController: UIViewController? {
        didSet {
            guard oldValue !== rootViewController else { return }
            let left = oldValue?.parts(false)
            oldValue?.viewIfLoaded?.removeFromSuperview()
            guard !isHidden else { left?(); return }
            let there = stands()
            tells { left?(); there?() }
        }
    }
    /// The root's view is made and put into the window once that is shown: measured.
    private func stands() -> (() -> Void)? {
        guard let root = rootViewController else { return nil }
        return root.coming(false) {
            let v = root.view!
            guard v.superview !== self else { return }
            guard !v.translatesAutoresizingMaskIntoConstraints else {
                v.frame = bounds
                v.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                return insertSubview(v, at: 0)
            }
            // One that goes by constraints alone is held at the window's edges by four of them, and lies as it did until they count.
            insertSubview(v, at: 0)
            NSLayoutConstraint.activate([v.topAnchor.constraint(equalTo: topAnchor), v.bottomAnchor.constraint(equalTo: bottomAnchor), v.leadingAnchor.constraint(equalTo: leadingAnchor), v.trailingAnchor.constraint(equalTo: trailingAnchor)])
        }
    }
    /// That its controller is there: once the app is in front while that opens, and after the frame at any other time.
    private func tells(_ there: @escaping () -> Void) { if UIApplication.shared.opens == nil { Frame.over(later: true, there) } else { UIApplication.shared.opens!.append(there) } }
    open override var isHidden: Bool {
        didSet {
            guard oldValue != isHidden else { return }
            // An app that knows nothing of scenes has one all the same, and its windows are in it.
            if !isHidden, windowScene == nil, !UIApplication.shared.hasScenes { windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene }
            // A window that hides tells its controllers nothing, and neither does one that shows again.
            if !isHidden { traitsMayHaveChanged(deep: false); if let there = stands() { tells(there) } }
            Self.shown = Self.shown.filter { $0.window != nil && $0.window !== self } + (isHidden ? [] : [Shown(window: self)])
            // What is laid out in one window may ask for a layout in another, which had its turn: all is in its place before anybody else has the thread.
            Frame.pass = { for n in 0..<100 { for one in Self.shown { if let w = one.window, n == 0 || w.layer.asksAgain { w.passes() } }; if !Self.shown.contains(where: { $0.window?.layer.asksAgain == true }) { break } } }
            screens()
            setNeedsLayout()
            if first != nil { Keyboard.update(again: true) }
        }
    }
    private struct Shown { weak var window: UIWindow? }
    /// The windows that show, each laid out in the frame's turn. None is kept by being here.
    private static var shown: [Shown] = []
    /// Those that can be seen, the lowest first. One without a scene is laid out as the others are, and nobody sees it: measured.
    static var seen: [UIWindow] { shown.compactMap(\.window).filter(\.layer.isScreen).enumerated().sorted { ($0.element.windowLevel.rawValue, $0.offset) < ($1.element.windowLevel.rawValue, $1.offset) }.map(\.element) }
    /// The highest one that takes a finger at a place of the screen, and where that is in a window: it may begin anywhere.
    @_spi(Fingers) public static func under(_ p: CGPoint) -> UIWindow? { seen.last { $0.hitTest($0.inside(p), with: nil) != nil } }
    func inside(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x - frame.minX, y: p.y - frame.minY) }
    /// Without a scene it never is the one that has the keys.
    open func makeKey() {
        guard canBecomeKey, !isKeyWindow, windowScene != nil else { return }
        for one in windowScene?.windows ?? [] where one !== self && one.isKeyWindow { one.resignKey() }
        isKeyWindow = true
        becomeKey()
        NotificationCenter.default.post(name: UIWindow.didBecomeKeyNotification, object: self)
    }
    open func makeKeyAndVisible() { isHidden = false; makeKey(); if windowScene != nil { Turning.settle(animated: false) } }
    open func becomeKey() {}
    open func resignKey() { isKeyWindow = false; NotificationCenter.default.post(name: UIWindow.didResignKeyNotification, object: self) }
    var ownHolds: [Any] = [], ownLate: [Any] = []
    open func sendEvent(_ event: UIEvent) { deliver(event) }
    /// As much of what the screen keeps clear at its edges as the window goes under. Without a scene it knows of none.
    open override var safeAreaInsets: UIEdgeInsets { keepsClear }
    private var keepsClear: UIEdgeInsets {
        guard windowScene != nil else { return .zero }
        let all = Phone.current.safeArea, screen = UIScreen.main.bounds
        // One that is larger than the screen either way keeps all of it clear, also at an edge that it doesn't come to.
        if frame.width > screen.width || frame.height > screen.height { return all }
        func part(_ n: CGFloat, _ off: CGFloat) -> CGFloat { max(0, min(n, n - off)) }
        return UIEdgeInsets(top: part(all.top, frame.minY), left: part(all.left, frame.minX), bottom: part(all.bottom, screen.maxY - frame.maxY), right: part(all.right, screen.maxX - frame.maxX))
    }
    override func handed(to v: UIView) -> UIEdgeInsets? { v.controller == nil ? safeAreaInsets : rootInsets }
    /// The view of a controller keeps clear of the top wherever the window lies, and of the hour's height even without a scene, also where
    /// an app's own window says that less is to be kept clear, as those do that make pictures of screens for tests: measured.
    var rootInsets: UIEdgeInsets {
        var s = safeAreaInsets
        // Until the app has come to its scene there is no hour for a window of none.
        let isEarly = windowScene == nil && UIApplication.shared.connectedScenes.contains { $0.activationState == .unattached }
        s.top = max(s.top, windowScene != nil ? Phone.current.safeArea.top : isEarly ? 0 : Phone.current.statusBar)
        return s
    }
    public nonisolated static let didBecomeKeyNotification = Notification.Name("UIWindowDidBecomeKeyNotification"), didResignKeyNotification = Notification.Name("UIWindowDidResignKeyNotification"), didBecomeVisibleNotification = Notification.Name("UIWindowDidBecomeVisibleNotification"), didBecomeHiddenNotification = Notification.Name("UIWindowDidBecomeHiddenNotification")
}
extension UIResponder {
    public nonisolated static let keyboardWillShowNotification = Notification.Name("UIKeyboardWillShowNotification"), keyboardDidShowNotification = Notification.Name("UIKeyboardDidShowNotification"), keyboardWillHideNotification = Notification.Name("UIKeyboardWillHideNotification"), keyboardDidHideNotification = Notification.Name("UIKeyboardDidHideNotification"), keyboardWillChangeFrameNotification = Notification.Name("UIKeyboardWillChangeFrameNotification"), keyboardDidChangeFrameNotification = Notification.Name("UIKeyboardDidChangeFrameNotification")
    public nonisolated static let keyboardFrameBeginUserInfoKey = "UIKeyboardFrameBeginUserInfoKey", keyboardFrameEndUserInfoKey = "UIKeyboardFrameEndUserInfoKey", keyboardAnimationDurationUserInfoKey = "UIKeyboardAnimationDurationUserInfoKey", keyboardAnimationCurveUserInfoKey = "UIKeyboardAnimationCurveUserInfoKey", keyboardIsLocalUserInfoKey = "UIKeyboardIsLocalUserInfoKey"
}

// MARK: The clipboard

public nonisolated final class UIPasteboard: NSObject, @unchecked Sendable {
    @_foreign public struct Name: NamedText, Hashable, Sendable { public let rawValue: String; public init(_ r: String) { rawValue = r }; public init(rawValue: String) { self.rawValue = rawValue }; public static let general = Self("com.apple.UIKit.pboard.general") }
    @_foreign("UIPasteboardOption") public struct OptionsKey: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue r: String) { rawValue = r }; public static let expirationDate = Self(rawValue: "expirationDate"), localOnly = Self(rawValue: "localOnly") }
    nonisolated(unsafe) private static var named: [Name: UIPasteboard] = [:]
    public static let general = UIPasteboard(.general)
    public let name: Name
    private init(_ name: Name) { self.name = name }
    public convenience init?(name: Name, create: Bool) { guard create || Self.named[name] != nil else { return nil }; self.init(name); kept = Self.named[name]?.all ?? []; changeCount = 2; Self.named[name] = self }
    public class func withUniqueName() -> UIPasteboard { let p = UIPasteboard(Name(UUID().uuidString)); p.changeCount = 2; named[p.name] = p; return p }
    public class func remove(withName n: Name) { named[n]?.items = []; named[n] = nil }
    /// Each thing with its types in the order in which they were given: the first says most of it.
    private typealias Thing = [(type: String, value: Any)]
    private var kept: [Thing] = [], until: Date?
    private var all: [Thing] { if let until, until <= Date() { (kept, self.until) = ([], nil) }; return kept }
    private func put(_ new: [Thing]) { (kept, until) = (new, nil); changeCount += 1; NotificationCenter.default.post(name: Self.changedNotification, object: self) }
    public private(set) var changeCount = 0
    public var items: [[String: Any]] {
        get { all.map { Dictionary($0.map { ($0.type, Self.read($0.value, $0.type)) }) { a, _ in a } } }
        set { put(newValue.map { $0.sorted { $0.key < $1.key }.map { ($0.key, $0.value) } }) }
    }
    public func setItems(_ all: [[String: Any]], options: [OptionsKey: Any] = [:]) { items = all; lasts(until: options[.expirationDate] as? Date) }
    /// There is nothing on it any more from then on, unless something else has been put there.
    func lasts(until d: Date?) { until = d }
    public func addItems(_ new: [[String: Any]]) { put(all + new.map { $0.sorted { $0.key < $1.key }.map { ($0.key, $0.value) } }) }
    public var numberOfItems: Int { all.count }
    public var types: [String] { all.first?.map(\.type) ?? [] }
    public func types(forItemSet s: IndexSet?) -> [[String]]? { at(s).map { $0.map(\.type) } }
    private func at(_ s: IndexSet?) -> [Thing] { (s ?? IndexSet(all.indices)).filter(all.indices.contains).map { all[$0] } }
    private static func of(_ t: String, _ one: Thing?) -> Any? { one?.first { $0.type == t }?.value }
    public func contains(pasteboardTypes types: [String]) -> Bool { all.contains { $0.contains { types.contains($0.type) } } }
    public func data(forPasteboardType t: String) -> Data? { Self.data(Self.of(t, all.first)) }
    public func value(forPasteboardType t: String) -> Any? { Self.of(t, all.first).map { Self.read($0, t) } }
    public func values(forPasteboardType t: String, inItemSet s: IndexSet?) -> [Any]? { at(s).map { one in Self.of(t, one).map { Self.read($0, t) } ?? NSNull() } }
    public func data(forPasteboardType t: String, inItemSet s: IndexSet?) -> [Data]? { at(s).compactMap { Self.data(Self.of(t, $0)) } }
    public func setData(_ d: Data, forPasteboardType t: String) { put([[(t, d)]]) }
    public func setValue(_ v: Any, forPasteboardType t: String) { put([[(t, v)]]) }
    /// What a provider has said it has is made once somebody reads it.
    private final class Promise {
        let provider: NSItemProvider, type: String
        init(_ p: NSItemProvider, _ t: String) { (provider, type) = (p, t) }
        private(set) lazy var data: Data? = {
            nonisolated(unsafe) var got: Data?
            let there = DispatchSemaphore(value: 0)
            provider.loadDataRepresentation(forTypeIdentifier: type) { d, _ in got = d; there.signal() }
            _ = there.wait(timeout: .now() + 5)
            return got
        }()
    }
    /// Bytes as the types that the phone knows are read: words, a link, a picture, a colour
    private static func read(_ v: Any, _ type: String) -> Any {
        guard let data = (v as? Promise).map({ $0.data ?? Data() }) ?? v as? Data else { return v }
        if type == "com.apple.uikit.color" { return (try? UIColor.object(withItemProviderData: data, typeIdentifier: type)) ?? data }
        if type == "com.apple.uikit.image" { return (try? UIImage.object(withItemProviderData: data, typeIdentifier: type)) ?? data }
        guard let t = UTType(type) else { return data }
        if t.conforms(to: .url) { return URL(string: String(decoding: data, as: UTF8.self)) ?? data }
        return t.conforms(to: .plainText) || t == .text ? String(decoding: data, as: UTF8.self) : t.conforms(to: .image) ? UIImage(data: data) ?? data : data
    }
    private static func data(_ v: Any?) -> Data? { (v as? Promise)?.data ?? v as? Data ?? (v as? UIImage)?.pngData() ?? (v as? String).map { Data($0.utf8) } ?? (v as? URL).map { Data($0.absoluteString.utf8) } }
    private static func isPicture(_ t: String) -> Bool { t == "com.apple.uikit.image" || UTType(t)?.conforms(to: .image) == true }
    private func has(_ kind: UTType) -> Bool { all.contains { $0.contains { kind == .image ? Self.isPicture($0.type) : UTType($0.type)?.conforms(to: kind) == true } } }
    private func every<T>(_ kind: UTType, _ make: (Any) -> T?) -> [T]? {
        let got = all.compactMap { one -> T? in
            // Of words that are there as plain ones too, those.
            let plain = kind == .text ? one.first { $0.type == UTType.utf8PlainText.identifier } ?? one.first { UTType($0.type)?.conforms(to: .plainText) == true } : nil
            return (plain ?? one.first { kind == .image ? Self.isPicture($0.type) : UTType($0.type)?.conforms(to: kind) == true }).flatMap { make(Self.read($0.value, $0.type)) }
        }
        return got.isEmpty ? nil : got
    }
    /// Words that are a link are one too, and a link and a place are words.
    private static func words(_ s: String) -> Thing {
        let link = URL(string: s).flatMap { ["http", "https"].contains($0.scheme?.lowercased() ?? "") && $0.host?.isEmpty == false ? $0 : nil }
        return [(UTType.utf8PlainText.identifier, s)] + (link.map { [(UTType.url.identifier, $0)] } ?? [])
    }
    public var strings: [String]? {
        get { every(.text) { $0 as? String ?? ($0 as? Data).map { String(decoding: $0, as: UTF8.self) } } }
        set { put((newValue ?? []).map(Self.words)) }
    }
    public var string: String? { get { strings?.first } set { strings = newValue.map { [$0] } } }
    public var urls: [URL]? {
        get { every(.url) { $0 as? URL ?? ($0 as? String).flatMap(URL.init(string:)) } }
        set { put((newValue ?? []).map { u in var t: Thing = [(UTType.url.identifier, u), (UTType.utf8PlainText.identifier, u.absoluteString)]; if u.isFileURL { t.insert((UTType.fileURL.identifier, u), at: 0) }; return t }) }
    }
    public var url: URL? { get { urls?.first } set { urls = newValue.map { [$0] } } }
    public var images: [UIImage]? { get { every(.image) { $0 as? UIImage ?? ($0 as? Data).flatMap { UIImage(data: $0) } } } set { put((newValue ?? []).map { i in ["com.apple.uikit.image", "public.png", "public.jpeg"].map { ($0, i) } }) } }
    public var image: UIImage? { get { images?.first } set { images = newValue.map { [$0] } } }
    public var hasStrings: Bool { has(.text) }
    public var hasURLs: Bool { has(.url) }
    public var hasImages: Bool { has(.image) }
    public var itemProviders: [NSItemProvider] {
        get { all.map { item in
            let p = NSItemProvider()
            for (type, value) in item {
                // One of its own writes itself as each of its types.
                p.registerDataRepresentation(forTypeIdentifier: type) { done in if let i = value as? UIImage { return i.loadData(withTypeIdentifier: type, forItemProviderCompletionHandler: done) }; if let c = value as? UIColor { return c.loadData(withTypeIdentifier: type, forItemProviderCompletionHandler: done) }; done(Self.data(value), nil); return nil }
            }
            return p
        } }
        set { put(newValue.map { p in p.registeredTypeIdentifiers.map { ($0, Promise(p, $0)) } }) }
    }
    public static let changedTypesAddedUserInfoKey = "UIPasteboardChangedTypesAddedKey", changedTypesRemovedUserInfoKey = "UIPasteboardChangedTypesRemovedKey"
    public static let changedNotification = Notification.Name("UIPasteboardChangedNotification"), removedNotification = Notification.Name("UIPasteboardRemovedNotification")
}

// MARK: Taps of the motor: felt by nobody

@MainActor @preconcurrency open class UIFeedbackGenerator: Interaction { public override init() { super.init() }; public init(view: UIView) { super.init() }; open func prepare() {} }
public typealias UIGraphicsDrawingActions = (UIGraphicsRendererContext) -> Void
@MainActor @preconcurrency open class UIImpactFeedbackGenerator: UIFeedbackGenerator {
    @_foreign("UIImpactFeedbackStyle") public nonisolated enum FeedbackStyle: Int, Sendable { case light, medium, heavy, soft, rigid }
    public let style: FeedbackStyle
    public init(style: FeedbackStyle = .medium) { self.style = style; super.init() }
    public init(style: FeedbackStyle = .medium, view: UIView) { self.style = style; super.init(view: view) }
    open func impactOccurred() {}
    open func impactOccurred(intensity: CGFloat) {}
    open func impactOccurred(at: CGPoint) {}
    open func impactOccurred(intensity: CGFloat, at location: CGPoint) {}
}
@MainActor @preconcurrency open class UISelectionFeedbackGenerator: UIFeedbackGenerator { open func selectionChanged() {}; open func selectionChanged(at location: CGPoint) {} }
@MainActor @preconcurrency open class UINotificationFeedbackGenerator: UIFeedbackGenerator { @_foreign("UINotificationFeedbackType") public nonisolated enum FeedbackType: Int, Sendable { case success, warning, error }; open func notificationOccurred(_ t: FeedbackType) {}; open func notificationOccurred(_ t: FeedbackType, at location: CGPoint) {} }
