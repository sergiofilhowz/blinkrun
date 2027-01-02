import Foundation

// What asked questions before UIAlertController, and what an app told its user with before UserNotifications.

@_foreign public nonisolated enum UIAlertViewStyle: Int, Sendable { case `default`, secureTextInput, plainTextInput, loginAndPasswordInput }
@objc @MainActor @preconcurrency public protocol UIAlertViewDelegate: NSObjectProtocol {
    @objc optional func alertView(_ a: UIAlertView, clickedButtonAt i: Int)
    @objc optional func alertViewShouldEnableFirstOtherButton(_ a: UIAlertView) -> Bool
    @objc(willPresentAlertView:) optional func willPresent(_ a: UIAlertView)
    @objc(didPresentAlertView:) optional func didPresent(_ a: UIAlertView)
    @objc optional func alertView(_ a: UIAlertView, willDismissWithButtonIndex i: Int)
    @objc optional func alertView(_ a: UIAlertView, didDismissWithButtonIndex i: Int)
    @objc optional func alertViewCancel(_ a: UIAlertView)
}
/// An iPhone makes none any more: whoever asks for one is ended, with these words.
@MainActor @preconcurrency open class UIAlertView: UIView {
    private static func refuses() -> Never { _raise(NSExceptionName("NSObjectNotAvailableException"), "UIAlertView is deprecated and unavailable for UIScene based applications, please use UIAlertController!") }
    public override init(frame: CGRect) { Self.refuses() }
    public required init?(coder: NSCoder) { Self.refuses() }
    public convenience init(title: String?, message: String?, delegate: Any?, cancelButtonTitle: String?) { self.init(frame: .zero) }
    public convenience init(title: String, message: String, delegate: (any UIAlertViewDelegate)?, cancelButtonTitle: String?, otherButtonTitles first: String, _ more: String...) { self.init(frame: .zero) }
    open weak var delegate: AnyObject?
    open var alertViewStyle = UIAlertViewStyle.default, title = "", message: String?, cancelButtonIndex = -1
    open var isVisible: Bool { false }
    @discardableResult open func addButton(withTitle t: String?) -> Int { -1 }
    open var numberOfButtons: Int { 0 }
    open var firstOtherButtonIndex: Int { -1 }
    open func buttonTitle(at i: Int) -> String? { nil }
    open func textField(at i: Int) -> UITextField? { nil }
    open func show() {}
    open func dismiss(withClickedButtonIndex i: Int, animated: Bool) {}
}

@_foreign public nonisolated enum UIActionSheetStyle: Int, Sendable { case automatic = -1, `default`, blackTranslucent, blackOpaque }
@objc @MainActor @preconcurrency public protocol UIActionSheetDelegate: NSObjectProtocol {
    @objc optional func actionSheet(_ a: UIActionSheet, clickedButtonAt i: Int)
    @objc(willPresentActionSheet:) optional func willPresent(_ a: UIActionSheet)
    @objc(didPresentActionSheet:) optional func didPresent(_ a: UIActionSheet)
    @objc optional func actionSheet(_ a: UIActionSheet, willDismissWithButtonIndex i: Int)
    @objc optional func actionSheet(_ a: UIActionSheet, didDismissWithButtonIndex i: Int)
    @objc optional func actionSheetCancel(_ a: UIActionSheet)
}
/// This one can still be made. It says that it is there, and nothing is seen of it: measured.
@MainActor @preconcurrency open class UIActionSheet: UIView {
    open weak var delegate: (any UIActionSheetDelegate)?
    open var title = "", actionSheetStyle = UIActionSheetStyle.automatic, cancelButtonIndex = -1, destructiveButtonIndex = -1
    open private(set) var isVisible = false
    private var names: [String] = []
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(title: String?, delegate: (any UIActionSheetDelegate)?, cancelButtonTitle: String?, destructiveButtonTitle: String?) {
        self.init(frame: .zero)
        (self.title, self.delegate) = (title ?? "", delegate)
        if let d = destructiveButtonTitle { destructiveButtonIndex = addButton(withTitle: d) }
        if let c = cancelButtonTitle { cancelButtonIndex = addButton(withTitle: c) }
    }
    public convenience init(title: String?, delegate: (any UIActionSheetDelegate)?, cancelButtonTitle: String?, destructiveButtonTitle: String?, otherButtonTitles first: String, _ more: String...) {
        self.init(title: title, delegate: delegate, cancelButtonTitle: nil, destructiveButtonTitle: destructiveButtonTitle)
        for n in [first] + more { addButton(withTitle: n) }
        if let c = cancelButtonTitle { cancelButtonIndex = addButton(withTitle: c) }
    }
    @discardableResult open func addButton(withTitle t: String?) -> Int { names.append(t ?? ""); return names.count - 1 }
    open var numberOfButtons: Int { names.count }
    open var firstOtherButtonIndex: Int { -1 }
    open func buttonTitle(at i: Int) -> String? { names.indices.contains(i) ? names[i] : nil }
    open func show(in v: UIView) { guard !isVisible else { return }; isVisible = true; delegate?.willPresent?(self); delegate?.didPresent?(self) }
    open func show(from b: UITabBar) { show(in: b) }
    open func show(from b: UIToolbar) { show(in: b) }
    open func show(from i: UIBarButtonItem, animated: Bool) { show(in: self) }
    open func show(from r: CGRect, in v: UIView, animated: Bool) { show(in: v) }
    /// That these two are told then is as the documentation has it, and not measured yet.
    open func dismiss(withClickedButtonIndex i: Int, animated: Bool) { guard isVisible else { return }; delegate?.actionSheet?(self, willDismissWithButtonIndex: i); isVisible = false; delegate?.actionSheet?(self, didDismissWithButtonIndex: i) }
}

// MARK: Words to the user

public nonisolated let UILocalNotificationDefaultSoundName = "UILocalNotificationDefaultSoundName"
public nonisolated let UIUserNotificationTextInputActionButtonTitleKey = "UIUserNotificationTextInputActionButtonTitleKey", UIUserNotificationActionResponseTypedTextKey = "UIUserNotificationActionResponseTypedTextKey"
@_foreign public nonisolated enum UIUserNotificationActivationMode: UInt, Sendable { case foreground, background }
@_foreign public nonisolated enum UIUserNotificationActionContext: UInt, Sendable { case `default`, minimal }
@_foreign public nonisolated enum UIUserNotificationActionBehavior: UInt, Sendable { case `default`, textInput }
@_foreign public nonisolated struct UIUserNotificationType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), alert = Self(rawValue: 4) }
@_foreign public nonisolated struct UIRemoteNotificationType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), alert = Self(rawValue: 4), newsstandContentAvailability = Self(rawValue: 8) }
@MainActor @preconcurrency open class UIUserNotificationAction: NSObject {
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    open fileprivate(set) var identifier: String?, title: String?, activationMode = UIUserNotificationActivationMode.foreground, isAuthenticationRequired = false, isDestructive = false, behavior = UIUserNotificationActionBehavior.default, parameters: [AnyHashable: Any] = [:]
}
@MainActor @preconcurrency open class UIMutableUserNotificationAction: UIUserNotificationAction {
    open override var identifier: String? { get { super.identifier } set { super.identifier = newValue } }
    open override var title: String? { get { super.title } set { super.title = newValue } }
    open override var activationMode: UIUserNotificationActivationMode { get { super.activationMode } set { super.activationMode = newValue } }
    open override var isAuthenticationRequired: Bool { get { super.isAuthenticationRequired } set { super.isAuthenticationRequired = newValue } }
    open override var isDestructive: Bool { get { super.isDestructive } set { super.isDestructive = newValue } }
    open override var behavior: UIUserNotificationActionBehavior { get { super.behavior } set { super.behavior = newValue } }
    open override var parameters: [AnyHashable: Any] { get { super.parameters } set { super.parameters = newValue } }
}
@MainActor @preconcurrency open class UIUserNotificationCategory: NSObject {
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    open fileprivate(set) var identifier: String?
    fileprivate var all: [UIUserNotificationActionContext: [UIUserNotificationAction]] = [:]
    open func actions(for c: UIUserNotificationActionContext) -> [UIUserNotificationAction]? { all[c] }
}
@MainActor @preconcurrency open class UIMutableUserNotificationCategory: UIUserNotificationCategory {
    open override var identifier: String? { get { super.identifier } set { super.identifier = newValue } }
    open func setActions(_ a: [UIUserNotificationAction]?, for c: UIUserNotificationActionContext) { all[c] = a }
}
@MainActor @preconcurrency open class UIUserNotificationSettings: NSObject {
    public let types: UIUserNotificationType, categories: Set<UIUserNotificationCategory>?
    public init(types: UIUserNotificationType, categories: Set<UIUserNotificationCategory>?) { (self.types, self.categories) = (types, categories) }
}
@MainActor @preconcurrency open class UILocalNotification: NSObject {
    open var fireDate: Date?, timeZone: TimeZone?, repeatInterval: NSCalendar.Unit = [], repeatCalendar: Calendar?, regionTriggersOnce = true
    open var alertBody: String?, alertAction: String?, alertTitle: String?, hasAction = true, alertLaunchImage: String?, category: String?, applicationIconBadgeNumber = 0, soundName: String?, userInfo: [AnyHashable: Any]?
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init() }
}
extension UIApplication {
    private static func newer(_ s: String) { unready("\(s) of before UserNotifications: use UNUserNotificationCenter") as Void }
    public func registerUserNotificationSettings(_ s: UIUserNotificationSettings) { Self.newer("registerUserNotificationSettings") }
    public var currentUserNotificationSettings: UIUserNotificationSettings? { Self.newer("currentUserNotificationSettings"); return nil }
    public func scheduleLocalNotification(_ n: UILocalNotification) { Self.newer("scheduleLocalNotification") }
    public func presentLocalNotificationNow(_ n: UILocalNotification) { Self.newer("presentLocalNotificationNow") }
    // Where none can be, none is waiting.
    public func cancelLocalNotification(_ n: UILocalNotification) {}
    public func cancelAllLocalNotifications() {}
    public var scheduledLocalNotifications: [UILocalNotification]? { get { [] } set { for n in newValue ?? [] { scheduleLocalNotification(n) } } }
    public func registerForRemoteNotifications(matching t: UIRemoteNotificationType) { registerForRemoteNotifications() }
    public func enabledRemoteNotificationTypes() -> UIRemoteNotificationType { [] }
}
extension UIApplication.LaunchOptionsKey { public static let localNotification = Self(rawValue: "UIApplicationLaunchOptionsLocalNotificationKey"), newsstandDownloads = Self(rawValue: "UIApplicationLaunchOptionsNewsstandDownloadsKey") }
