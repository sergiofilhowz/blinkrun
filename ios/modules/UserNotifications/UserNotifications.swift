@_exported import Foundation

// Notifications, as a list that is really kept: asked for, waiting, delivered, removed. A test says what the person answers.

@_foreign public struct UNAuthorizationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), alert = Self(rawValue: 4), carPlay = Self(rawValue: 8), criticalAlert = Self(rawValue: 16), providesAppNotificationSettings = Self(rawValue: 32), provisional = Self(rawValue: 64), announcement = Self(rawValue: 128), timeSensitive = Self(rawValue: 256) }
@_foreign public enum UNAuthorizationStatus: Int, Sendable { case notDetermined, denied, authorized, provisional, ephemeral }
@_foreign public enum UNNotificationSetting: Int, Sendable { case notSupported, disabled, enabled }
@_foreign public enum UNShowPreviewsSetting: Int, Sendable { case always, whenAuthenticated, never }
@_foreign public enum UNAlertStyle: Int, Sendable { case none, banner, alert }
@_foreign public enum UNNotificationInterruptionLevel: UInt, Sendable { case passive, active, timeSensitive, critical }
@_foreign public struct UNNotificationPresentationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), alert = Self(rawValue: 4), list = Self(rawValue: 8), banner = Self(rawValue: 16) }
@_foreign public struct UNNotificationActionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let authenticationRequired = Self(rawValue: 1), destructive = Self(rawValue: 2), foreground = Self(rawValue: 4) }
@_foreign public struct UNNotificationCategoryOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let customDismissAction = Self(rawValue: 1), allowInCarPlay = Self(rawValue: 2), hiddenPreviewsShowTitle = Self(rawValue: 4), hiddenPreviewsShowSubtitle = Self(rawValue: 8) }
public let UNNotificationDefaultActionIdentifier = "com.apple.UNNotificationDefaultActionIdentifier", UNNotificationDismissActionIdentifier = "com.apple.UNNotificationDismissActionIdentifier"
public final class UNNotificationSound: NSObject, @unchecked Sendable { public static let `default` = UNNotificationSound("default"), defaultCritical = UNNotificationSound("critical"); let name: String; init(_ n: String) { name = n }; public convenience init(named n: UNNotificationSoundName) { self.init(n.rawValue) }; public override func isEqual(_ o: Any?) -> Bool { (o as? UNNotificationSound)?.name == name }; public override var hash: Int { name.hashValue } }
@_foreign public struct UNNotificationSoundName: NamedText, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue } }
open class UNNotificationContent: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
    public fileprivate(set) var title = "", subtitle = "", body = "", userInfo: [AnyHashable: Any] = [:], categoryIdentifier = "", threadIdentifier = "", sound: UNNotificationSound?, badge: NSNumber?, interruptionLevel = UNNotificationInterruptionLevel.active, relevanceScore = 0.0, targetContentIdentifier: String?, summaryArgument = "", attachments: [UNNotificationAttachment] = []
    public override init() { super.init() }
    fileprivate func fill(_ c: UNNotificationContent) { (c.title, c.subtitle, c.body, c.userInfo, c.categoryIdentifier, c.threadIdentifier, c.sound, c.badge, c.interruptionLevel, c.relevanceScore, c.targetContentIdentifier, c.attachments) = (title, subtitle, body, userInfo, categoryIdentifier, threadIdentifier, sound, badge, interruptionLevel, relevanceScore, targetContentIdentifier, attachments) }
    public func copy(with: NSZone? = nil) -> Any { let c = UNNotificationContent(); fill(c); return c }
    public func mutableCopy(with: NSZone? = nil) -> Any { let c = UNMutableNotificationContent(); fill(c); return c }
}
public final class UNMutableNotificationContent: UNNotificationContent, @unchecked Sendable {
    public override var title: String { get { super.title } set { super.title = newValue } }
    public override var subtitle: String { get { super.subtitle } set { super.subtitle = newValue } }
    public override var body: String { get { super.body } set { super.body = newValue } }
    public override var userInfo: [AnyHashable: Any] { get { super.userInfo } set { super.userInfo = newValue } }
    public override var categoryIdentifier: String { get { super.categoryIdentifier } set { super.categoryIdentifier = newValue } }
    public override var threadIdentifier: String { get { super.threadIdentifier } set { super.threadIdentifier = newValue } }
    public override var sound: UNNotificationSound? { get { super.sound } set { super.sound = newValue } }
    public override var badge: NSNumber? { get { super.badge } set { super.badge = newValue } }
    public override var interruptionLevel: UNNotificationInterruptionLevel { get { super.interruptionLevel } set { super.interruptionLevel = newValue } }
    public override var relevanceScore: Double { get { super.relevanceScore } set { super.relevanceScore = newValue } }
    public override var targetContentIdentifier: String? { get { super.targetContentIdentifier } set { super.targetContentIdentifier = newValue } }
    public override var attachments: [UNNotificationAttachment] { get { super.attachments } set { super.attachments = newValue } }
}
public final class UNNotificationAttachment: NSObject, @unchecked Sendable { public let identifier: String, url: URL; public init(identifier: String, url: URL, options: [AnyHashable: Any]? = nil) throws { (self.identifier, self.url) = (identifier, url) } }
open class UNNotificationTrigger: NSObject, @unchecked Sendable { public let repeats: Bool; init(_ r: Bool) { repeats = r } }
public final class UNTimeIntervalNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
    public let timeInterval: TimeInterval
    public init(timeInterval t: TimeInterval, repeats: Bool) {
        if t <= 0 { fatalError("time interval must be greater than 0") }
        if repeats, t < 60 { fatalError("time interval must be at least 60 if repeating") }
        timeInterval = t
        super.init(repeats)
    }
    public func nextTriggerDate() -> Date? { Date(timeIntervalSinceNow: timeInterval) }
}
public final class UNCalendarNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
    public let dateComponents: DateComponents
    public init(dateMatching d: DateComponents, repeats: Bool) { dateComponents = d; super.init(repeats) }
    public func nextTriggerDate() -> Date? { next(after: Date()) }
    fileprivate func next(after d: Date) -> Date? { (dateComponents.calendar ?? .current).nextDate(after: d, matching: dateComponents, matchingPolicy: .nextTime) }
}
/// What comes from afar, which nothing does here.
public final class UNPushNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {}
public final class UNNotificationRequest: NSObject, @unchecked Sendable { public let identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?; public init(identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?) { (self.identifier, self.content, self.trigger) = (identifier, content.copy() as! UNNotificationContent, trigger) } }
public final class UNNotification: NSObject, @unchecked Sendable { public let date: Date, request: UNNotificationRequest; public init(date: Date = Date(), request: UNNotificationRequest) { (self.date, self.request) = (date, request) } }
open class UNNotificationResponse: NSObject, @unchecked Sendable { public let notification: UNNotification, actionIdentifier: String; public init(notification: UNNotification, actionIdentifier: String = UNNotificationDefaultActionIdentifier) { (self.notification, self.actionIdentifier) = (notification, actionIdentifier) } }
open class UNTextInputNotificationResponse: UNNotificationResponse, @unchecked Sendable { public let userText: String; public init(notification n: UNNotification, actionIdentifier a: String, userText t: String) { userText = t; super.init(notification: n, actionIdentifier: a) } }
public final class UNNotificationActionIcon: NSObject, @unchecked Sendable { let name: String; public init(systemImageName: String) { name = systemImageName }; public init(templateImageName: String) { name = templateImageName } }
open class UNNotificationAction: NSObject, @unchecked Sendable { public let identifier: String, title: String, options: UNNotificationActionOptions, icon: UNNotificationActionIcon?; public init(identifier: String, title: String, options: UNNotificationActionOptions = [], icon: UNNotificationActionIcon? = nil) { (self.identifier, self.title, self.options, self.icon) = (identifier, title, options, icon) } }
public final class UNTextInputNotificationAction: UNNotificationAction, @unchecked Sendable {
    public let textInputButtonTitle: String, textInputPlaceholder: String
    public init(identifier: String, title: String, options: UNNotificationActionOptions = [], icon: UNNotificationActionIcon? = nil, textInputButtonTitle b: String, textInputPlaceholder p: String) { (textInputButtonTitle, textInputPlaceholder) = (b, p); super.init(identifier: identifier, title: title, options: options, icon: icon) }
}
public let UNErrorDomain = "UNErrorDomain"
public final class UNNotificationCategory: NSObject, @unchecked Sendable { public let identifier: String, actions: [UNNotificationAction], intentIdentifiers: [String], hiddenPreviewsBodyPlaceholder: String, options: UNNotificationCategoryOptions; public init(identifier: String, actions: [UNNotificationAction], intentIdentifiers: [String], hiddenPreviewsBodyPlaceholder: String? = nil, options: UNNotificationCategoryOptions = []) { (self.identifier, self.actions, self.intentIdentifiers, self.hiddenPreviewsBodyPlaceholder, self.options) = (identifier, actions, intentIdentifiers, hiddenPreviewsBodyPlaceholder ?? "", options) }; public override func isEqual(_ o: Any?) -> Bool { (o as? UNNotificationCategory)?.identifier == identifier }; public override var hash: Int { identifier.hashValue } }
public final class UNNotificationSettings: NSObject, @unchecked Sendable { public let authorizationStatus: UNAuthorizationStatus; init(_ s: UNAuthorizationStatus) { authorizationStatus = s }; private var on: UNNotificationSetting { authorizationStatus == .authorized ? .enabled : .disabled }; public var alertSetting: UNNotificationSetting { on }; public var soundSetting: UNNotificationSetting { on }; public var badgeSetting: UNNotificationSetting { on }; public var notificationCenterSetting: UNNotificationSetting { on }; public var lockScreenSetting: UNNotificationSetting { on }; public var showPreviewsSetting: UNShowPreviewsSetting { .always }; public var timeSensitiveSetting: UNNotificationSetting { .notSupported }; public var alertStyle: UNAlertStyle { authorizationStatus == .authorized ? .banner : .none } }
/// Apple's has each of the first two once, and an app writes it in the way it likes: with a handler, or as an async function.
public protocol UNUserNotificationCenterDelegate: NSObjectProtocol, Sendable {
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent: UNNotification, withCompletionHandler: @escaping (UNNotificationPresentationOptions) -> Void)
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent: UNNotification) async -> UNNotificationPresentationOptions
    func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive: UNNotificationResponse, withCompletionHandler: @escaping () -> Void)
    func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive: UNNotificationResponse) async
    func userNotificationCenter(_ c: UNUserNotificationCenter, openSettingsFor: UNNotification?)
}
extension UNUserNotificationCenterDelegate {
    public func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification, withCompletionHandler f: @escaping (UNNotificationPresentationOptions) -> Void) { let f = Held(f); Task { f.it(await userNotificationCenter(c, willPresent: n)) } }
    public func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent: UNNotification) async -> UNNotificationPresentationOptions { [] }
    public func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse, withCompletionHandler f: @escaping () -> Void) { let f = Held(f); Task { await userNotificationCenter(c, didReceive: r); f.it() } }
    public func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive: UNNotificationResponse) async {}
    public func userNotificationCenter(_ c: UNUserNotificationCenter, openSettingsFor: UNNotification?) {}
}
private struct Held<F>: @unchecked Sendable { let it: F; init(_ f: F) { it = f } }
public final class UNUserNotificationCenter: NSObject, @unchecked Sendable {
    private static let one = UNUserNotificationCenter()
    public class func current() -> UNUserNotificationCenter { one }
    /// What the person says when asked.
    public var answer = true
    public weak var delegate: (any UNUserNotificationCenterDelegate)?
    private let lock = NSLock()
    private var quiet = false
    private var status: UNAuthorizationStatus { switch _Permissions.status("notifications") { case .undetermined: quiet ? .provisional : .notDetermined; case .denied: .denied; case .granted: .authorized } }
    private var delivered: [UNNotification] = [], pending: [UNNotificationRequest] = [], categories: Set<UNNotificationCategory> = []
    public func notificationSettings() async -> UNNotificationSettings { UNNotificationSettings(lock.withLock { status }) }
    public func getNotificationSettings(completionHandler: @escaping @Sendable (UNNotificationSettings) -> Void) { completionHandler(UNNotificationSettings(lock.withLock { status })) }
    @discardableResult public func requestAuthorization(options: UNAuthorizationOptions = []) async throws -> Bool { await withCheckedContinuation { c in requestAuthorization(options: options) { yes, _ in c.resume(returning: yes) } } }
    public func requestAuthorization(options: UNAuthorizationOptions = [], completionHandler f: @escaping @Sendable (Bool, (any Error)?) -> Void) {
        // Quiet ones need nobody's leave.
        if options.contains(.provisional), status == .notDetermined { quiet = true; return f(true, nil) }
        _Permissions.ask("notifications", "Would Like to Send You Notifications", "Notifications may include alerts, sounds, and icon badges. These can be configured in Settings.", otherwise: answer) { f($0, nil) }
    }
    public func setNotificationCategories(_ c: Set<UNNotificationCategory>) { lock.withLock { categories = c } }
    public func notificationCategories() async -> Set<UNNotificationCategory> { lock.withLock { categories } }
    /// Whether nobody has the app before their eyes: then a notification is the phone's to show, and only kept here.
    nonisolated(unsafe) @_spi(Modules) public static var isAway: () -> Bool = { false }
    /// Puts a banner over the app, where somebody looks at it, and says so if it was touched.
    nonisolated(unsafe) @_spi(Modules) public static var shows: (UNNotification, @escaping () -> Void) -> Void = { _, _ in }
    public func add(_ r: UNNotificationRequest, withCompletionHandler done: (@Sendable ((any Error)?) -> Void)? = nil) {
        // One without a trigger comes at once, and it's only then that the one who adds it goes on.
        if r.trigger == nil { lock.withLock { drop([r.identifier]) }; let done = done.map { f in { f(nil) } }; return DispatchQueue.main.async { self.deliver(r, done) } } else { lock.withLock { drop([r.identifier]); pending.append(r); wait(for: r, after: Date()) } }
        done?(nil)
    }
    /// The alarm of each one that waits
    private var alarms: [String: DispatchWorkItem] = [:]
    private func drop(_ i: [String]) { pending.removeAll { i.contains($0.identifier) }; for one in i { alarms.removeValue(forKey: one)?.cancel() } }
    private func wait(for r: UNNotificationRequest, after d: Date) {
        let at: Date? = switch r.trigger { case let t as UNTimeIntervalNotificationTrigger: d.addingTimeInterval(t.timeInterval); case let t as UNCalendarNotificationTrigger: t.next(after: d); default: nil }
        // One whose time never comes waits forever.
        guard let at else { return }
        let rings = DispatchWorkItem { [self] in
            lock.withLock { if r.trigger?.repeats == true { wait(for: r, after: at) } else { drop([r.identifier]) } }
            deliver(r)
        }
        alarms[r.identifier] = rings
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, at.timeIntervalSinceNow), execute: rings)
    }
    /// Somebody touched it: then it isn't kept any longer.
    private func chosen(_ n: UNNotification) {
        lock.withLock { delivered.removeAll { $0 === n } }
        delegate?.userNotificationCenter(self, didReceive: UNNotificationResponse(notification: n, actionIdentifier: UNNotificationDefaultActionIdentifier)) {}
    }
    /// Its time has come. While the app is open it says itself what becomes of it, and one that doesn't say has nothing shown.
    private func deliver(_ r: UNNotificationRequest, _ done: (@Sendable () -> Void)? = nil) {
        guard lock.withLock({ [.authorized, .provisional].contains(status) }) else { done?(); return }
        let n = UNNotification(request: r)
        func keep() { lock.withLock { delivered.removeAll { $0.request.identifier == r.identifier }; delivered.append(n) } }
        if Self.isAway() { keep(); done?(); return }
        guard let d = delegate else { done?(); return }
        let done = Held(done)
        d.userNotificationCenter(self, willPresent: n) { o in
            if !o.isDisjoint(with: [.banner, .list, .alert]) { keep() }
            if !o.isDisjoint(with: [.banner, .alert]) { Self.shows(n) { self.chosen(n) } }
            done.it?()
        }
    }
    public func add(_ r: UNNotificationRequest) async throws { add(r, withCompletionHandler: nil) }
    public func deliveredNotifications() async -> [UNNotification] { lock.withLock { delivered } }
    public func pendingNotificationRequests() async -> [UNNotificationRequest] { lock.withLock { pending } }
    public func removeDeliveredNotifications(withIdentifiers i: [String]) { lock.withLock { delivered.removeAll { i.contains($0.request.identifier) } } }
    public func removePendingNotificationRequests(withIdentifiers i: [String]) { lock.withLock { drop(i) } }
    public func removeAllDeliveredNotifications() { lock.withLock { delivered = [] } }
    public func removeAllPendingNotificationRequests() { lock.withLock { drop(pending.map(\.identifier)) } }
    public func setBadgeCount(_ n: Int) async throws {}
    public func setBadgeCount(_ n: Int, withCompletionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { f?(nil) }
    public func getNotificationCategories(completionHandler: @escaping @Sendable (Set<UNNotificationCategory>) -> Void) { completionHandler(lock.withLock { categories }) }
    public func getDeliveredNotifications(completionHandler: @escaping @Sendable ([UNNotification]) -> Void) { completionHandler(lock.withLock { delivered }) }
    public func getPendingNotificationRequests(completionHandler: @escaping @Sendable ([UNNotificationRequest]) -> Void) { completionHandler(lock.withLock { pending }) }
    public var supportsContentExtensions: Bool { true }
}
