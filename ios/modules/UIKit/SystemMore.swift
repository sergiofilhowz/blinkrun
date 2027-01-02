import CoreGraphics

// What few apps ask of the app, the screen, the device and the windows. A phone that is simulated has one screen, no battery and nobody who locks it.

@MainActor private enum AppMore {
    static var shakes = true, turns = false, remembered: [String: AnyObject] = [:], dims = false, overscan = UIScreen.OverscanCompensation.scale, subtitles: [ObjectIdentifier: String] = [:]
}
@_foreign public nonisolated enum UIBackgroundRefreshStatus: Int, Sendable { case restricted, denied, available }
extension UIApplication {
    public var isProtectedDataAvailable: Bool { true }
    public var applicationSupportsShakeToEdit: Bool { get { AppMore.shakes } set { AppMore.shakes = newValue } }
    public var supportsAlternateIcons: Bool { true }
    public var backgroundRefreshStatus: UIBackgroundRefreshStatus { .available }
    // The system sends none of these to an app in a simulator.
    public func beginReceivingRemoteControlEvents() {}
    public func endReceivingRemoteControlEvents() {}
    public func unregisterForRemoteNotifications() {}
    public var isRegisteredForRemoteNotifications: Bool { false }
    public func setMinimumBackgroundFetchInterval(_ t: TimeInterval) {}
    public class var backgroundFetchIntervalMinimum: TimeInterval { 0 }
    public class var backgroundFetchIntervalNever: TimeInterval { .greatestFiniteMagnitude }
    public var statusBarFrame: CGRect { CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: Phone.current.statusBar) }
    public var isStatusBarHidden: Bool { Phone.current.statusBar == 0 }
    /// It was a little wheel beside the clock once, and is nothing now.
    public var isNetworkActivityIndicatorVisible: Bool { get { AppMore.turns } set { AppMore.turns = newValue } }
    // Nothing of an app is kept for the next time that it opens.
    public func extendStateRestoration() {}
    public func completeStateRestoration() {}
    public func ignoreSnapshotOnNextApplicationLaunch() {}
    public class func registerObject(forStateRestoration o: any UIStateRestoring, restorationIdentifier: String) { AppMore.remembered[restorationIdentifier] = o }
    public nonisolated static let protectedDataDidBecomeAvailableNotification = Notification.Name("UIApplicationProtectedDataDidBecomeAvailable"), protectedDataWillBecomeUnavailableNotification = Notification.Name("UIApplicationProtectedDataWillBecomeUnavailable")
    public nonisolated static let backgroundRefreshStatusDidChangeNotification = Notification.Name("UIApplicationBackgroundRefreshStatusDidChangeNotification")
    public nonisolated static let willChangeStatusBarOrientationNotification = Notification.Name("UIApplicationWillChangeStatusBarOrientationNotification"), didChangeStatusBarOrientationNotification = Notification.Name("UIApplicationDidChangeStatusBarOrientationNotification"), statusBarOrientationUserInfoKey = "UIApplicationStatusBarOrientationUserInfoKey"
    public nonisolated static let willChangeStatusBarFrameNotification = Notification.Name("UIApplicationWillChangeStatusBarFrameNotification"), didChangeStatusBarFrameNotification = Notification.Name("UIApplicationDidChangeStatusBarFrameNotification")
    public class var openDefaultApplicationsSettingsURLString: String { "app-settings:default-applications" }
}
@MainActor @preconcurrency public protocol UIObjectRestoration { static func object(withRestorationIdentifierPath p: [String], coder: NSCoder) -> (any UIStateRestoring)? }
@MainActor @preconcurrency public protocol UIStateRestoring: NSObjectProtocol {
    var restorationParent: (any UIStateRestoring)? { get }
    var objectRestorationClass: (any UIObjectRestoration.Type)? { get }
    func encodeRestorableState(with c: NSCoder)
    func decodeRestorableState(with c: NSCoder)
    func applicationFinishedRestoringState()
}
extension UIStateRestoring {
    public var restorationParent: (any UIStateRestoring)? { nil }
    public var objectRestorationClass: (any UIObjectRestoration.Type)? { nil }
    public func encodeRestorableState(with c: NSCoder) {}
    public func decodeRestorableState(with c: NSCoder) {}
    public func applicationFinishedRestoringState() {}
}
@MainActor @preconcurrency public protocol UIViewControllerRestoration { static func viewController(withRestorationIdentifierPath p: [String], coder: NSCoder) -> UIViewController? }

// MARK: The screen

@MainActor @preconcurrency public final class UIScreenMode: NSObject { public var size: CGSize { UIScreen.main.nativeBounds.size }; public var pixelAspectRatio: CGFloat { 1 } }
extension UIScreen {
    @_foreign public nonisolated enum OverscanCompensation: Int, Sendable { case scale, insetBounds, none; public static let insetApplicationFrame = Self.none }
    @_foreign public nonisolated enum ReferenceDisplayModeStatus: Int, Sendable { case notSupported, notEnabled, limited, enabled }
    private static let mode = UIScreenMode()
    public var currentMode: UIScreenMode? { get { Self.mode } set {} }
    public var preferredMode: UIScreenMode? { Self.mode }
    public var availableModes: [UIScreenMode] { [Self.mode] }
    public var overscanCompensation: OverscanCompensation { get { AppMore.overscan } set { AppMore.overscan = newValue } }
    public var overscanCompensationInsets: UIEdgeInsets { .zero }
    public var mirrored: UIScreen? { nil }
    public var focusedView: UIView? { nil }
    public var focusedItem: (any UIFocusItem)? { nil }
    public var supportsFocus: Bool { false }
    public var wantsSoftwareDimming: Bool { get { AppMore.dims } set { AppMore.dims = newValue } }
    public var calibratedLatency: CFTimeInterval { 0 }
    public var potentialEDRHeadroom: CGFloat { 1 }
    public var currentEDRHeadroom: CGFloat { 1 }
    public var referenceDisplayModeStatus: ReferenceDisplayModeStatus { .notSupported }
    public func displayLink(withTarget t: Any, selector s: Selector) -> CADisplayLink? { CADisplayLink(target: t, selector: s) }
    public nonisolated static let brightnessDidChangeNotification = Notification.Name("UIScreenBrightnessDidChangeNotification"), capturedDidChangeNotification = Notification.Name("UIScreenCapturedDidChangeNotification"), modeDidChangeNotification = Notification.Name("UIScreenModeDidChangeNotification")
    public nonisolated static let didConnectNotification = Notification.Name("UIScreenDidConnectNotification"), didDisconnectNotification = Notification.Name("UIScreenDidDisconnectNotification"), referenceDisplayModeStatusDidChangeNotification = Notification.Name("UIScreenReferenceDisplayModeStatusDidChangeNotification")
}
extension UIDevice {
    public var isMultitaskingSupported: Bool { true }
    public nonisolated static let batteryLevelDidChangeNotification = Notification.Name("UIDeviceBatteryLevelDidChangeNotification"), batteryStateDidChangeNotification = Notification.Name("UIDeviceBatteryStateDidChangeNotification")
}

// MARK: Windows

@MainActor @preconcurrency public protocol UIScreenshotServiceDelegate: NSObjectProtocol { func screenshotService(_ s: UIScreenshotService, generatePDFRepresentationWithCompletion f: @escaping (Data?, Int, CGRect) -> Void) }
/// Nobody makes a picture of the screen from without.
@MainActor @preconcurrency public final class UIScreenshotService: NSObject {
    public weak var delegate: (any UIScreenshotServiceDelegate)?
    public private(set) weak var windowScene: UIWindowScene?
    init(_ s: UIWindowScene) { windowScene = s }
}
@MainActor @preconcurrency public final class UIPointerLockState: NSObject { public var isLocked: Bool { false }; public nonisolated static let didChangeNotification = Notification.Name("UIPointerLockStateDidChangeNotification"), sceneUserInfoKey = "UIPointerLockStateSceneUserInfoKey" }
@MainActor @preconcurrency public final class UISceneWindowingBehaviors: NSObject { public var isClosable = true, isMiniaturizable = true }
/// What few apps ask of a scene
@MainActor final class SceneMore {
    var service: UIScreenshotService?, pointer = UIPointerLockState(), behaviors = UISceneWindowingBehaviors(), subtitle = ""
    var conditions = UISceneActivationConditions(), ends: Set<UIScene.DestructionCondition> = [.systemDisconnection, .userInitiatedDismissal], guards = UIScene.SystemProtectionManager(), asks: UISceneClosureConfirmation?
    weak var shares: (any UIActivityItemsConfigurationProviding)?
    @MainActor static var all: [ObjectIdentifier: SceneMore] = [:]
    @MainActor static func of(_ s: UIScene) -> SceneMore { if let m = all[ObjectIdentifier(s)] { return m }; let m = SceneMore(); m.service = (s as? UIWindowScene).map(UIScreenshotService.init); all[ObjectIdentifier(s)] = m; return m }
}
extension UIWindowScene {
    public var screenshotService: UIScreenshotService? { SceneMore.of(self).service }
    public var pointerLockState: UIPointerLockState? { SceneMore.of(self).pointer }
    public var windowingBehaviors: UISceneWindowingBehaviors? { SceneMore.of(self).behaviors }
    public var subtitle: String { get { SceneMore.of(self).subtitle } set { SceneMore.of(self).subtitle = newValue } }
    public var isFullScreen: Bool { true }
    public var focusSystem: UIFocusSystem? { nil }
}
extension UIWindow { public var safeAreaAspectFitLayoutGuide: UILayoutGuide { guide("UIWindowSafeAreaAspectFitLayoutGuide") { $0.safeAreaInsets } } }

// MARK: Controllers

/// How much of the screen the bars at its top and its bottom take, as it was asked before views knew it
@MainActor @preconcurrency public protocol UILayoutSupport: NSObjectProtocol { var length: CGFloat { get }; var topAnchor: NSLayoutYAxisAnchor { get }; var bottomAnchor: NSLayoutYAxisAnchor { get }; var heightAnchor: NSLayoutDimension { get } }
private final class BarRoom: NSObject, UILayoutSupport {
    let guide: UILayoutGuide
    private let high: () -> CGFloat
    init(_ g: UILayoutGuide, _ h: @escaping () -> CGFloat) { (guide, high) = (g, h) }
    var length: CGFloat { high() }
    var topAnchor: NSLayoutYAxisAnchor { guide.topAnchor }
    var bottomAnchor: NSLayoutYAxisAnchor { guide.bottomAnchor }
    var heightAnchor: NSLayoutDimension { guide.heightAnchor }
}
extension UIViewController {
    public var topLayoutGuide: any UILayoutSupport { let v = view!; return BarRoom(v.guide("_UIViewControllerTop") { UIEdgeInsets(top: 0, left: 0, bottom: $0.bounds.height - $0.safeAreaInsets.top, right: 0) }) { v.safeAreaInsets.top } }
    public var bottomLayoutGuide: any UILayoutSupport { let v = view!; return BarRoom(v.guide("_UIViewControllerBottom") { UIEdgeInsets(top: $0.bounds.height - $0.safeAreaInsets.bottom, left: 0, bottom: 0, right: 0) }) { v.safeAreaInsets.bottom } }
    /// One child in the place of another
    public func transition(from a: UIViewController, to b: UIViewController, duration d: TimeInterval, options o: UIView.AnimationOptions = [], animations: (() -> Void)? = nil, completion: ((Bool) -> Void)? = nil) {
        guard let room = a.view.superview else { return }
        let moves = d > 0, left = seen ? a.parts(moves) : {}
        var there: () -> Void = {}
        func swap() { there = seen ? b.coming(moves) { room.addSubview(b.view) } : { room.addSubview(b.view); return {} }() }
        func over(_ f: Bool) { a.viewIfLoaded?.removeFromSuperview(); there(); left(); completion?(f) }
        if o.rawValue >> 20 & 7 != 0 { UIView.transition(with: room, duration: d, options: o, animations: { swap(); animations?() }, completion: over) } else { swap(); UIView.animate(withDuration: d, delay: 0, options: o, animations: animations ?? {}, completion: over) }
    }
    public var preferredUserInterfaceStyle: UIUserInterfaceStyle { .unspecified }
    public var extensionContext: NSExtensionContext? { nil }
}
extension UIViewController: UIStateRestoring {}
/// What an extension of another app speaks to. An app that is opened by itself has none.
open class NSExtensionContext: NSObject {
    open var inputItems: [Any] { [] }
    open func completeRequest(returningItems: [Any]?, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
    open func cancelRequest(withError e: any Error) {}
    open func open(_ u: URL, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
}
