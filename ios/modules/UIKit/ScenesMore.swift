import CoreGraphics
import QuartzCore
@_spi(Modules) import UserNotifications
@_spi(Modules) import Foundation

// A phone shows an app in one window, and that stays: what asks for another gets Apple's own answer to that.

public let UISceneErrorDomain = "UISceneErrorDomain"
@_foreign public struct UISceneError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("UISceneErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = UISceneError; case multipleScenesNotSupported, requestDenied, geometryRequestUnsupported = 100, geometryRequestDenied }
    public static var _nsErrorDomain: String { UISceneErrorDomain }
    public static var errorDomain: String { UISceneErrorDomain }
    public static var multipleScenesNotSupported: Code { .multipleScenesNotSupported }
    public static var requestDenied: Code { .requestDenied }
    public static var geometryRequestUnsupported: Code { .geometryRequestUnsupported }
    public static var geometryRequestDenied: Code { .geometryRequestDenied }
}

/// Which scene is to come to the front, or what a new one is to show
public struct UISceneSessionActivationRequest: Hashable {
    public var role: UISceneSession.Role, session: UISceneSession?, userActivity: NSUserActivity?, options: UIScene.ActivationRequestOptions?
    public init(role: UISceneSession.Role = .windowApplication, userActivity: NSUserActivity? = nil, options: UIScene.ActivationRequestOptions? = nil) { (self.role, self.userActivity, self.options) = (role, userActivity, options) }
    @MainActor public init(session: UISceneSession, userActivity: NSUserActivity? = nil, options: UIScene.ActivationRequestOptions? = nil) { (role, self.session, self.userActivity, self.options) = (session.role, session, userActivity, options) }
}
extension UIApplication {
    private func refuses(_ f: ((any Error) -> Void)?) {
        if supportsMultipleScenes { unready("a second scene") }
        // Before the one who asks goes on
        f?(NSError(domain: UISceneErrorDomain, code: UISceneError.Code.multipleScenesNotSupported.rawValue, userInfo: [NSLocalizedDescriptionKey: "The current device does not support multiple scenes."]))
    }
    public func activateSceneSession(for r: UISceneSessionActivationRequest, errorHandler: ((any Error) -> Void)? = nil) { requestSceneSessionActivation(r.session, userActivity: r.userActivity, options: r.options, errorHandler: errorHandler) }
    /// The one scene is in front already: that it is asked for only brings it what is to be shown.
    public func requestSceneSessionActivation(_ s: UISceneSession?, userActivity: NSUserActivity?, options: UIScene.ActivationRequestOptions?, errorHandler: ((any Error) -> Void)? = nil) {
        guard let s, let scene = s.scene else { return refuses(errorHandler) }
        if let userActivity { scene.delegate?.scene(scene, continue: userActivity) }
    }
    public func requestSceneSessionDestruction(_ s: UISceneSession, options: UISceneDestructionRequestOptions?, errorHandler: ((any Error) -> Void)? = nil) { refuses(errorHandler) }
    /// The picture of a scene that the app's switcher has: nobody sees that here.
    public func requestSceneSessionRefresh(_ s: UISceneSession) {}
    public func setAlternateIconName(_ n: String?, completionHandler done: (@Sendable ((any Error)?) -> Void)? = nil) { Task { @MainActor in try? await setAlternateIconName(n); done?(nil) } }
    /// A phone with little left asks apps to do less. This one has enough.
    public var systemPrefersReducedResourceUsage: Bool { false }
    public class var systemPrefersReducedResourceUsageDidChangeNotification: Notification.Name { Notification.Name("UIApplicationSystemPrefersReducedResourceUsageDidChangeNotification") }

    public nonisolated enum Category: Int, Sendable { case webBrowser = 1 }
    public struct CategoryDefaultError: _BridgedStoredNSError, @unchecked Sendable {
        public let _nsError: NSError
        public init(_nsError e: NSError) { _nsError = e }
        @_foreign("UIApplicationCategoryDefaultErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CategoryDefaultError; case rateLimited = 1 }
        public static var _nsErrorDomain: String { "UIApplicationCategoryDefaultErrorDomain" }
        public static var errorDomain: String { _nsErrorDomain }
        public static var rateLimited: Code { .rateLimited }
        public static let retryAvailableDateErrorKey = "UIApplicationCategoryDefaultRetryAvailabilityDateErrorKey", statusLastProvidedDateErrorKey = "UIApplicationCategoryDefaultStatusLastProvidedDateErrorKey"
    }
    /// An app that can't be a browser is refused, as an iPhone refuses it. Here none can.
    public nonisolated func isDefault(_ c: Category) throws -> Bool { throw NSError(domain: NSOSStatusErrorDomain, code: -50, userInfo: [NSDebugDescriptionErrorKey: "App not a candidate for this category, so will never be the default"]) }

    @_foreign("UIApplicationExtensionPointIdentifier") public nonisolated struct ExtensionPointIdentifier: Hashable, Sendable, RawRepresentable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let keyboard = Self(rawValue: "com.apple.keyboard-service") }
    public class var stateRestorationBundleVersionKey: String { "UIApplicationStateRestorationBundleVersion" }
    public class var stateRestorationSystemVersionKey: String { "UIApplicationStateRestorationSystemVersion" }
    public class var stateRestorationTimestampKey: String { "UIApplicationStateRestorationTimestamp" }
    public class var stateRestorationUserInterfaceIdiomKey: String { "UIApplicationStateRestorationUserInterfaceIdiom" }
    public class var stateRestorationViewControllerStoryboardKey: String { "UIStateRestorationViewControllerStoryboard" }
    public class var invalidInterfaceOrientationException: NSExceptionName { NSExceptionName("UIApplicationInvalidInterfaceOrientationException") }
}
extension UIApplication.OpenExternalURLOptionsKey { public static let eventAttribution = Self(rawValue: "UIApplicationOpenExternalURLOptionsEventAttributionKey") }

// MARK: A scene

/// Which scene of several is to hear of something, by the name of what that is about. With one it is that one.
@MainActor @preconcurrency open class UISceneActivationConditions: NSObject {
    open var canActivateForTargetContentIdentifierPredicate = NSPredicate(value: true), prefersToActivateForTargetContentIdentifierPredicate = NSPredicate(value: false)
    public override init() { super.init() }
    public required init?(coder: NSCoder) { unready("a scene's conditions out of an archive") }
}
extension UIScene {
    public struct DestructionCondition: Hashable, Sendable {
        let n: Int
        public static let systemDisconnection = Self(n: 0), userInitiatedDismissal = Self(n: 1)
    }
    @MainActor @preconcurrency public final class OpenExternalURLOptions: NSObject { public var universalLinksOnly = false, eventAttribution: UIEventAttribution? }
    @MainActor @preconcurrency public final class OpenURLOptions: NSObject {
        public internal(set) var sourceApplication: String?, annotation: Any?, eventAttribution: UIEventAttribution?, openInPlace = false
    }
    /// Somebody may have to show his face before the app is seen. Nobody has set it so here.
    @MainActor @preconcurrency public final class SystemProtectionManager: NSObject { public var isUserAuthenticationEnabled: Bool { false } }
    public class var systemProtectionDidChangeNotification: Notification.Name { Notification.Name("UISceneSystemProtectionDidChangeNotification") }
    public var activationConditions: UISceneActivationConditions { get { SceneMore.of(self).conditions } set { SceneMore.of(self).conditions = newValue } }
    /// What ends it: a phone closes its one scene only together with the app.
    public var destructionConditions: Set<DestructionCondition> { get { SceneMore.of(self).ends } set { SceneMore.of(self).ends = newValue } }
    public var systemProtectionManager: SystemProtectionManager? { SceneMore.of(self).guards }
    public func open(_ url: URL, options: OpenExternalURLOptions?, completionHandler: ((Bool) -> Void)? = nil) { UIApplication.shared.open(url, options: options?.universalLinksOnly == true ? [.universalLinksOnly: true] : [:], completionHandler: completionHandler) }
}
extension UIScene.ConnectionOptions {
    public var sceneAccessoryUserInfo: Any? { nil }
}
extension UISceneSession.Role {
    public static let windowAssistiveAccessApplication = Self(rawValue: "UIWindowSceneSessionRoleAssistiveAccessApplication"), windowCameraCaptureAccessory = Self(rawValue: "UIWindowSceneSessionRoleCameraCaptureAccessory")
    public static let CPTemplateApplicationDashboardSceneSessionRoleApplication = Self(rawValue: "CPTemplateApplicationDashboardSceneSessionRoleApplication"), CPTemplateApplicationInstrumentClusterSceneSessionRoleApplication = Self(rawValue: "CPTemplateApplicationInstrumentClusterSceneSessionRoleApplication")
}

// MARK: A scene with windows

/// Where a new window goes beside those that are there
@MainActor @preconcurrency public protocol UIWindowScenePlacement: Hashable {}
@MainActor @preconcurrency public struct UIWindowSceneStandardPlacement: UIWindowScenePlacement { public init() {} }
@MainActor @preconcurrency public struct UIWindowSceneProminentPlacement: UIWindowScenePlacement { public init() {} }
@MainActor @preconcurrency public struct UIWindowScenePushPlacement: UIWindowScenePlacement { let onto: UISceneSession; public init(target: UISceneSession) { onto = target } }
extension UIWindowScenePlacement where Self == UIWindowSceneStandardPlacement { public static func standard() -> Self { Self() } }
extension UIWindowScenePlacement where Self == UIWindowSceneProminentPlacement { public static func prominent() -> Self { Self() } }
extension UIWindowScenePlacement where Self == UIWindowScenePushPlacement { public static func push(onto: UISceneSession) -> Self { Self(target: onto) } }

@MainActor @preconcurrency open class UIWindowSceneDestructionRequestOptions: UISceneDestructionRequestOptions { open var windowDismissalAnimation = UIWindowScene.DismissalAnimation.standard }
/// What is asked before a button closes a window. A phone has no such button.
@MainActor @preconcurrency open class UISceneClosureConfirmation: NSObject {
    public let title: String?, message: String?, actions: [UIAlertAction]
    public init(title: String?, message: String?, actions: [UIAlertAction]) { (self.title, self.message, self.actions) = (title, message, actions); super.init() }
    public required init?(coder: NSCoder) { unready("a question before a window closes out of an archive") }
}
extension UIWindowScene {
    @_foreign("UIWindowSceneDismissalAnimation") public nonisolated enum DismissalAnimation: Int, Sendable { case standard = 1, commit, decline }
    @MainActor @preconcurrency public final class ActivationRequestOptions: UIScene.ActivationRequestOptions { public var placement: (any UIWindowScenePlacement)? }
    /// How the buttons stand that a window of an iPad has
    @MainActor @preconcurrency public final class WindowingControlStyle: NSObject { public static let automatic = WindowingControlStyle(), minimal = WindowingControlStyle(), unified = WindowingControlStyle() }
    @MainActor @preconcurrency open class ActivationConfiguration: NSObject {
        public let userActivity: NSUserActivity
        open var options: ActivationRequestOptions?, preview: UITargetedPreview?
        public init(userActivity: NSUserActivity, options: ActivationRequestOptions? = nil, preview: UITargetedPreview? = nil) { (self.userActivity, self.options, self.preview) = (userActivity, options, preview); super.init() }
    }
    /// Opens something in a window of its own. Where there is only one window it is what the app has in its place, and nothing without that.
    @MainActor @preconcurrency open class ActivationAction: UIAction {
        public typealias ConfigurationProvider = (ActivationAction) -> ActivationConfiguration?
        private var makes: ConfigurationProvider?
        public convenience init(title: String? = nil, subtitle: String? = nil, image: UIImage? = nil, identifier: UIAction.Identifier? = nil, discoverabilityTitle: String? = nil, attributes: UIMenuElement.Attributes = [], alternate: UIAction? = nil, _ configuration: @escaping ConfigurationProvider) {
            let single = !UIApplication.shared.supportsMultipleScenes, other = single ? alternate : nil
            self.init(title: other?.title ?? title ?? String(system: "Open in New Window"), subtitle: other == nil ? subtitle : other!.subtitle, image: other == nil ? image : other!.image, identifier: identifier, discoverabilityTitle: other == nil ? discoverabilityTitle : other!.discoverabilityTitle, attributes: other?.attributes ?? (single ? attributes.union(.hidden) : attributes), state: other?.state ?? .off) { a in
                if let other { return other.handler(other) }
                guard let a = a as? ActivationAction, let c = a.makes?(a) else { return }
                UIApplication.shared.requestSceneSessionActivation(nil, userActivity: c.userActivity, options: c.options)
            }
            makes = configuration
        }
    }
    /// Two fingers that spread open a window of its own, where there can be more than one.
    @MainActor @preconcurrency public final class ActivationInteraction: Interaction {
        public typealias ConfigurationProvider = (ActivationInteraction, CGPoint) -> ActivationConfiguration?
        private let makes: ConfigurationProvider, fails: (any Error) -> Void
        public init(_ configurationProvider: @escaping ConfigurationProvider, errorHandler: @escaping (any Error) -> Void) { (makes, fails) = (configurationProvider, errorHandler); super.init() }
        public convenience init(configurationProvider: @escaping ConfigurationProvider, errorHandler: @escaping (any Error) -> Void) { self.init(configurationProvider, errorHandler: errorHandler) }
    }
    public var closureConfirmation: UISceneClosureConfirmation? { get { SceneMore.of(self).asks } set { SceneMore.of(self).asks = newValue } }
    /// What somebody who tells the phone to share "this" means. Nobody speaks to this one.
    public weak var activityItemsConfigurationSource: (any UIActivityItemsConfigurationProviding)? { get { SceneMore.of(self).shares } set { SceneMore.of(self).shares = newValue } }
    public func displayLink(target: Any, selector s: Selector) -> CADisplayLink? { screen.displayLink(withTarget: target, selector: s) }
    public func displayLink(action f: @escaping @Sendable (CADisplayLink) -> Void) -> CADisplayLink? { screen.displayLink(withTarget: Beat(f), selector: #selector(Beat.beats(_:))) }
}
private final class Beat: NSObject { let f: @Sendable (CADisplayLink) -> Void; init(_ g: @escaping @Sendable (CADisplayLink) -> Void) { f = g }; @objc func beats(_ l: CADisplayLink) { f(l) } }
extension UIWindowScene.Geometry { public var isInterfaceOrientationLocked: Bool { Turning.stays } }
@MainActor @preconcurrency public protocol UIActivityItemsConfigurationProviding: AnyObject { var activityItemsConfiguration: (any UIActivityItemsConfigurationReading)? { get } }

// MARK: What a second screen shows, or the one beside a camera

@MainActor @preconcurrency open class UISceneAccessory: NSObject {
    let how: UISceneConfiguration, info: Any?
    public required init(how c: UISceneConfiguration, info i: Any?) { (how, info) = (c, i); super.init() }
    public class func cameraCapture(sceneConfiguration c: UISceneConfiguration) -> Self { Self(how: c, info: nil) }
    public class func cameraCapture(sceneConfiguration c: UISceneConfiguration, userInfo i: Any) -> Self { Self(how: c, info: i) }
    public class func externalNonInteractive(sceneConfiguration c: UISceneConfiguration) -> Self { Self(how: c, info: nil) }
    public class func externalNonInteractive(sceneConfiguration c: UISceneConfiguration, userInfo i: Any) -> Self { Self(how: c, info: i) }
}
/// This phone has no second screen, so there never is a place for it.
@MainActor @preconcurrency public final class UISceneAccessoryRegistration: NSObject { public var isAvailable: Bool { false }; public var isEnabled = true }
extension UIViewController {
    public func registerSceneAccessory(_ a: UISceneAccessory) -> UISceneAccessoryRegistration { UISceneAccessoryRegistration() }
    public func unregisterSceneAccessory(_ r: UISceneAccessoryRegistration) {}
}

extension UIViewController { public nonisolated class var showDetailTargetDidChangeNotification: Notification.Name { Notification.Name("UIViewControllerShowDetailTargetDidChangeNotification") } }
