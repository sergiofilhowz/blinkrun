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
public final class UNNotificationSound: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static let `default` = UNNotificationSound("default"), defaultCritical = UNNotificationSound("critical"), defaultRingtone = UNNotificationSound("ringtone")
    let name: String
    init(_ n: String) { name = n }
    public convenience init(named n: UNNotificationSoundName) { self.init(n.rawValue) }
    // How loud one is is for who hears it: nothing is heard here.
    public static func criticalSoundNamed(_ n: UNNotificationSoundName) -> UNNotificationSound { UNNotificationSound(named: n) }
    public static func criticalSoundNamed(_ n: UNNotificationSoundName, withAudioVolume: Float) -> UNNotificationSound { UNNotificationSound(named: n) }
    public static func defaultCriticalSound(withAudioVolume: Float) -> UNNotificationSound { defaultCritical }
    public static func ringtoneSoundNamed(_ n: UNNotificationSoundName) -> UNNotificationSound { UNNotificationSound(named: n) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(name, forKey: "name") }
    public convenience init?(coder c: NSCoder) { self.init(c.words("name") ?? "default") }
    public override func isEqual(_ o: Any?) -> Bool { (o as? UNNotificationSound)?.name == name }
    public override var hash: Int { name.hashValue }
}
extension NSCoder {
    fileprivate func words(_ k: String) -> String? { decodeObject(of: NSString.self, forKey: k) as String? }
    fileprivate func one<T: NSObject & NSCoding>(_ t: T.Type, _ k: String) -> T? { decodeObject(of: t, forKey: k) }
    fileprivate func all<T: NSObject & NSCoding>(_ t: T.Type, _ k: String) -> [T] { decodeObject(of: [NSArray.self, t], forKey: k) as? [T] ?? [] }
}
@_foreign public struct UNNotificationSoundName: NamedText, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue } }
open class UNNotificationContent: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    public fileprivate(set) var title = "", subtitle = "", body = "", userInfo: [AnyHashable: Any] = [:], categoryIdentifier = "", threadIdentifier = "", sound: UNNotificationSound?, badge: NSNumber?, interruptionLevel = UNNotificationInterruptionLevel.active, relevanceScore = 0.0, targetContentIdentifier: String?, summaryArgument = "", summaryArgumentCount = 0, launchImageName = "", filterCriteria: String?, attachments: [UNNotificationAttachment] = []
    public override init() { super.init() }
    fileprivate func fill(_ c: UNNotificationContent) { (c.title, c.subtitle, c.body, c.userInfo, c.categoryIdentifier, c.threadIdentifier, c.sound, c.badge, c.interruptionLevel, c.relevanceScore, c.targetContentIdentifier, c.attachments, c.summaryArgument, c.summaryArgumentCount, c.launchImageName, c.filterCriteria) = (title, subtitle, body, userInfo, categoryIdentifier, threadIdentifier, sound, badge, interruptionLevel, relevanceScore, targetContentIdentifier, attachments, summaryArgument, summaryArgumentCount, launchImageName, filterCriteria) }
    public func copy(with: NSZone? = nil) -> Any { let c = UNNotificationContent(); fill(c); return c }
    public func mutableCopy(with: NSZone? = nil) -> Any { let c = UNMutableNotificationContent(); fill(c); return c }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) {
        for (k, v) in [("title", title), ("subtitle", subtitle), ("body", body), ("category", categoryIdentifier), ("thread", threadIdentifier), ("target", targetContentIdentifier), ("summary", summaryArgument), ("image", launchImageName), ("filter", filterCriteria)] as [(String, String?)] { c.encode(v, forKey: k) }
        c.encode(userInfo as NSDictionary, forKey: "info"); c.encode(sound, forKey: "sound"); c.encode(badge, forKey: "badge"); c.encode(Int(interruptionLevel.rawValue), forKey: "level"); c.encode(relevanceScore, forKey: "score"); c.encode(summaryArgumentCount, forKey: "count"); c.encode(attachments as NSArray, forKey: "attachments")
    }
    public required init?(coder c: NSCoder) {
        super.init()
        (title, subtitle, body, categoryIdentifier, threadIdentifier, targetContentIdentifier) = (c.words("title") ?? "", c.words("subtitle") ?? "", c.words("body") ?? "", c.words("category") ?? "", c.words("thread") ?? "", c.words("target"))
        (summaryArgument, launchImageName, filterCriteria, summaryArgumentCount) = (c.words("summary") ?? "", c.words("image") ?? "", c.words("filter"), c.decodeInteger(forKey: "count"))
        userInfo = c.decodeObject(of: [NSDictionary.self, NSArray.self, NSString.self, NSNumber.self, NSData.self, NSDate.self, NSURL.self], forKey: "info") as? [AnyHashable: Any] ?? [:]
        (sound, badge, interruptionLevel, relevanceScore, attachments) = (c.one(UNNotificationSound.self, "sound"), c.one(NSNumber.self, "badge"), UNNotificationInterruptionLevel(rawValue: UInt(c.decodeInteger(forKey: "level"))) ?? .active, c.decodeDouble(forKey: "score"), c.all(UNNotificationAttachment.self, "attachments"))
    }
    /// What an intent says of a message or a call: who it is from. Apple's own intents are all that it takes.
    public func updating(from p: any UNNotificationContentProviding) throws -> UNNotificationContent {
        guard NSStringFromClass(type(of: p)).hasPrefix("IN") || p is UNNotificationAttributedMessageContext else { throw UNError(.contentProvidingObjectNotAllowed) }
        return copy() as! UNNotificationContent
    }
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
    public override var launchImageName: String { get { super.launchImageName } set { super.launchImageName = newValue } }
    public override var filterCriteria: String? { get { super.filterCriteria } set { super.filterCriteria = newValue } }
    public override var summaryArgument: String { get { super.summaryArgument } set { super.summaryArgument = newValue } }
    public override var summaryArgumentCount: Int { get { super.summaryArgumentCount } set { super.summaryArgumentCount = newValue } }
    public override var attachments: [UNNotificationAttachment] { get { super.attachments } set { super.attachments = newValue } }
}
public protocol UNNotificationContentProviding: NSObjectProtocol {}
/// The letters of a message with their looks
public final class UNNotificationAttributedMessageContext: NSObject, UNNotificationContentProviding, @unchecked Sendable { @_spi(Modules) public init(_: Void) {} }

public let UNNotificationAttachmentOptionsTypeHintKey = "UNNotificationAttachmentOptionsTypeHintKey", UNNotificationAttachmentOptionsThumbnailHiddenKey = "UNNotificationAttachmentOptionsThumbnailHiddenKey", UNNotificationAttachmentOptionsThumbnailClippingRectKey = "UNNotificationAttachmentOptionsThumbnailClippingRectKey", UNNotificationAttachmentOptionsThumbnailTimeKey = "UNNotificationAttachmentOptionsThumbnailTimeKey"
public final class UNNotificationAttachment: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let identifier: String, url: URL, type: String
    private static let kinds = ["png": "public.png", "jpg": "public.jpeg", "jpeg": "public.jpeg", "gif": "com.compuserve.gif", "aiff": "public.aiff-audio", "aif": "public.aiff-audio", "wav": "com.microsoft.waveform-audio", "mp3": "public.mp3", "m4a": "public.mpeg-4-audio", "mpg": "public.mpeg", "mpeg": "public.mpeg", "mp4": "public.mpeg-4", "avi": "public.avi", "mov": "com.apple.quicktime-movie"]
    public init(identifier i: String, url u: URL, options: [AnyHashable: Any]? = nil) throws {
        guard u.isFileURL, FileManager.default.fileExists(atPath: u.path) else { throw UNError(.attachmentInvalidURL) }
        guard let t = options?[UNNotificationAttachmentOptionsTypeHintKey] as? String ?? Self.kinds[u.pathExtension.lowercased()] else { throw UNError(.attachmentUnrecognizedType) }
        (identifier, url, type) = (i.isEmpty ? UUID().uuidString : i, u, t)
    }
    private init(_ i: String, _ u: URL, _ t: String) { (identifier, url, type) = (i, u, t) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(identifier, forKey: "identifier"); c.encode(url as NSURL, forKey: "url"); c.encode(type, forKey: "type") }
    public convenience init?(coder c: NSCoder) { guard let u = c.decodeObject(of: NSURL.self, forKey: "url") else { return nil }; self.init(c.words("identifier") ?? "", u as URL, c.words("type") ?? "") }
    public override func isEqual(_ o: Any?) -> Bool { (o as? UNNotificationAttachment).map { $0.identifier == identifier && $0.url == url } ?? false }
    public override var hash: Int { identifier.hashValue }
}
open class UNNotificationTrigger: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let repeats: Bool
    @_spi(Modules) public init(_ r: Bool) { repeats = r }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(repeats, forKey: "repeats") }
    public required init?(coder c: NSCoder) { repeats = c.decodeBool(forKey: "repeats") }
}
/// One that no clock rings: it says itself when it is time.
@_spi(Modules) public protocol WatchingTrigger: UNNotificationTrigger { func watch(_ rings: @escaping () -> Void) }
public final class UNTimeIntervalNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
    public let timeInterval: TimeInterval
    public init(timeInterval t: TimeInterval, repeats: Bool) {
        if t <= 0 { fatalError("time interval must be greater than 0") }
        if repeats, t < 60 { fatalError("time interval must be at least 60 if repeating") }
        timeInterval = t
        super.init(repeats)
    }
    public func nextTriggerDate() -> Date? { Date(timeIntervalSinceNow: timeInterval) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(timeInterval, forKey: "interval") }
    public required init?(coder c: NSCoder) { timeInterval = c.decodeDouble(forKey: "interval"); super.init(coder: c) }
}
public final class UNCalendarNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
    public let dateComponents: DateComponents
    public init(dateMatching d: DateComponents, repeats: Bool) { dateComponents = d; super.init(repeats) }
    public convenience init(dateMatchingComponents d: DateComponents, repeats: Bool) { self.init(dateMatching: d, repeats: repeats) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(try? JSONEncoder().encode(dateComponents), forKey: "components") }
    public required init?(coder c: NSCoder) { dateComponents = (c.decodeObject(of: NSData.self, forKey: "components") as Data?).flatMap { try? JSONDecoder().decode(DateComponents.self, from: $0) } ?? DateComponents(); super.init(coder: c) }
    public func nextTriggerDate() -> Date? { next(after: Date()) }
    fileprivate func next(after d: Date) -> Date? { (dateComponents.calendar ?? .current).nextDate(after: d, matching: dateComponents, matchingPolicy: .nextTime) }
}
/// What comes from afar, which nothing does here.
public final class UNPushNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {}
public final class UNNotificationRequest: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?
    public init(identifier i: String, content c: UNNotificationContent, trigger t: UNNotificationTrigger?) { (identifier, content, trigger) = (i, c.copy() as! UNNotificationContent, t) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(identifier, forKey: "identifier"); c.encode(content, forKey: "content"); c.encode(trigger, forKey: "trigger") }
    public convenience init?(coder c: NSCoder) { guard let i = c.words("identifier"), let n = c.one(UNNotificationContent.self, "content") else { return nil }; self.init(identifier: i, content: n, trigger: c.decodeObject(of: [UNTimeIntervalNotificationTrigger.self, UNCalendarNotificationTrigger.self, UNPushNotificationTrigger.self, UNNotificationTrigger.self], forKey: "trigger") as? UNNotificationTrigger) }
}
public final class UNNotification: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let date: Date, request: UNNotificationRequest
    public init(date: Date = Date(), request: UNNotificationRequest) { (self.date, self.request) = (date, request) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(date as NSDate, forKey: "date"); c.encode(request, forKey: "request") }
    public convenience init?(coder c: NSCoder) { guard let r = c.one(UNNotificationRequest.self, "request") else { return nil }; self.init(date: (c.one(NSDate.self, "date") as Date?) ?? Date(), request: r) }
}
open class UNNotificationResponse: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let notification: UNNotification, actionIdentifier: String
    public init(notification: UNNotification, actionIdentifier: String = UNNotificationDefaultActionIdentifier) { (self.notification, self.actionIdentifier) = (notification, actionIdentifier) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(notification, forKey: "notification"); c.encode(actionIdentifier, forKey: "action") }
    public required init?(coder c: NSCoder) { guard let n = c.one(UNNotification.self, "notification") else { return nil }; (notification, actionIdentifier) = (n, c.words("action") ?? "") }
}
open class UNTextInputNotificationResponse: UNNotificationResponse, @unchecked Sendable {
    public let userText: String
    public init(notification n: UNNotification, actionIdentifier a: String, userText t: String) { userText = t; super.init(notification: n, actionIdentifier: a) }
    open override func encode(with c: NSCoder) { super.encode(with: c); c.encode(userText, forKey: "text") }
    public required init?(coder c: NSCoder) { userText = c.words("text") ?? ""; super.init(coder: c) }
}
public final class UNNotificationActionIcon: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let name: String, ofSystem: Bool
    private init(_ n: String, _ s: Bool) { (name, ofSystem) = (n, s) }
    public convenience init(systemImageName: String) { self.init(systemImageName, true) }
    public convenience init(templateImageName: String) { self.init(templateImageName, false) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(name, forKey: "name"); c.encode(ofSystem, forKey: "system") }
    public convenience init?(coder c: NSCoder) { guard let n = c.words("name") else { return nil }; self.init(n, c.decodeBool(forKey: "system")) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? UNNotificationActionIcon).map { $0.name == name && $0.ofSystem == ofSystem } ?? false }
    public override var hash: Int { name.hashValue }
}
open class UNNotificationAction: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let identifier: String, title: String, options: UNNotificationActionOptions, icon: UNNotificationActionIcon?
    public init(identifier: String, title: String, options: UNNotificationActionOptions = [], icon: UNNotificationActionIcon? = nil) { (self.identifier, self.title, self.options, self.icon) = (identifier, title, options, icon) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(identifier, forKey: "identifier"); c.encode(title, forKey: "title"); c.encode(Int(options.rawValue), forKey: "options"); c.encode(icon, forKey: "icon") }
    public required init?(coder c: NSCoder) { (identifier, title, options, icon) = (c.words("identifier") ?? "", c.words("title") ?? "", UNNotificationActionOptions(rawValue: UInt(c.decodeInteger(forKey: "options"))), c.one(UNNotificationActionIcon.self, "icon")) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? UNNotificationAction).map { $0.identifier == identifier && $0.title == title && $0.options == options && $0.icon == icon } ?? false }
    open override var hash: Int { identifier.hashValue }
}
public final class UNTextInputNotificationAction: UNNotificationAction, @unchecked Sendable {
    public let textInputButtonTitle: String, textInputPlaceholder: String
    public init(identifier: String, title: String, options: UNNotificationActionOptions = [], icon: UNNotificationActionIcon? = nil, textInputButtonTitle b: String, textInputPlaceholder p: String) { (textInputButtonTitle, textInputPlaceholder) = (b, p); super.init(identifier: identifier, title: title, options: options, icon: icon) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(textInputButtonTitle, forKey: "button"); c.encode(textInputPlaceholder, forKey: "placeholder") }
    public required init?(coder c: NSCoder) { (textInputButtonTitle, textInputPlaceholder) = (c.words("button") ?? "", c.words("placeholder") ?? ""); super.init(coder: c) }
}
public let UNErrorDomain = "UNErrorDomain"
public struct UNError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("UNErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = UNError
        case notificationsNotAllowed = 1, attachmentInvalidURL = 100, attachmentUnrecognizedType, attachmentInvalidFileSize, attachmentNotInDataStore, attachmentMoveIntoDataStoreFailed, attachmentCorrupt, notificationInvalidNoDate = 1400, notificationInvalidNoContent, contentProvidingObjectNotAllowed = 1500, contentProvidingInvalid, badgeInputInvalid = 1600
    }
    public init(_ c: Code, userInfo: [String: Any] = [:]) {
        let words = switch c { case .notificationsNotAllowed: "Notifications are not allowed for this application"; case .attachmentInvalidURL: "Invalid attachment file URL"; case .attachmentUnrecognizedType: "Unrecognized attachment file type"; default: "The operation couldn’t be completed. (UNErrorDomain error \(c.rawValue).)" }
        self.init(_nsError: NSError(domain: Self.errorDomain, code: c.rawValue, userInfo: [NSLocalizedDescriptionKey: words].merging(userInfo) { $1 }))
    }
    public static var errorDomain: String { UNErrorDomain }
    public static let notificationsNotAllowed = Code.notificationsNotAllowed, attachmentInvalidURL = Code.attachmentInvalidURL, attachmentUnrecognizedType = Code.attachmentUnrecognizedType, attachmentInvalidFileSize = Code.attachmentInvalidFileSize, attachmentNotInDataStore = Code.attachmentNotInDataStore, attachmentMoveIntoDataStoreFailed = Code.attachmentMoveIntoDataStoreFailed, attachmentCorrupt = Code.attachmentCorrupt, notificationInvalidNoDate = Code.notificationInvalidNoDate, notificationInvalidNoContent = Code.notificationInvalidNoContent, contentProvidingObjectNotAllowed = Code.contentProvidingObjectNotAllowed, contentProvidingInvalid = Code.contentProvidingInvalid, badgeInputInvalid = Code.badgeInputInvalid
}
public final class UNNotificationCategory: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let identifier: String, actions: [UNNotificationAction], intentIdentifiers: [String], hiddenPreviewsBodyPlaceholder: String, categorySummaryFormat: String, options: UNNotificationCategoryOptions
    public init(identifier i: String, actions a: [UNNotificationAction], intentIdentifiers n: [String], hiddenPreviewsBodyPlaceholder h: String?, categorySummaryFormat s: String?, options o: UNNotificationCategoryOptions = []) { (identifier, actions, intentIdentifiers, hiddenPreviewsBodyPlaceholder, categorySummaryFormat, options) = (i, a, n, h ?? "", s ?? "", o) }
    public convenience init(identifier: String, actions: [UNNotificationAction], intentIdentifiers: [String], hiddenPreviewsBodyPlaceholder: String? = nil, options: UNNotificationCategoryOptions = []) { self.init(identifier: identifier, actions: actions, intentIdentifiers: intentIdentifiers, hiddenPreviewsBodyPlaceholder: hiddenPreviewsBodyPlaceholder, categorySummaryFormat: nil, options: options) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(identifier, forKey: "identifier"); c.encode(actions as NSArray, forKey: "actions"); c.encode(intentIdentifiers as NSArray, forKey: "intents"); c.encode(hiddenPreviewsBodyPlaceholder, forKey: "hidden"); c.encode(categorySummaryFormat, forKey: "summary"); c.encode(Int(options.rawValue), forKey: "options") }
    public convenience init?(coder c: NSCoder) { self.init(identifier: c.words("identifier") ?? "", actions: c.decodeObject(of: [NSArray.self, UNNotificationAction.self, UNTextInputNotificationAction.self], forKey: "actions") as? [UNNotificationAction] ?? [], intentIdentifiers: c.all(NSString.self, "intents").map { $0 as String }, hiddenPreviewsBodyPlaceholder: c.words("hidden"), categorySummaryFormat: c.words("summary"), options: UNNotificationCategoryOptions(rawValue: UInt(c.decodeInteger(forKey: "options")))) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? UNNotificationCategory)?.identifier == identifier }
    public override var hash: Int { identifier.hashValue }
}
public final class UNNotificationSettings: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable { public let authorizationStatus: UNAuthorizationStatus; init(_ s: UNAuthorizationStatus) { authorizationStatus = s }; private var on: UNNotificationSetting { authorizationStatus == .authorized ? .enabled : .disabled }; public var alertSetting: UNNotificationSetting { on }; public var soundSetting: UNNotificationSetting { on }; public var badgeSetting: UNNotificationSetting { on }; public var notificationCenterSetting: UNNotificationSetting { on }; public var lockScreenSetting: UNNotificationSetting { on }; public var showPreviewsSetting: UNShowPreviewsSetting { .always }; public var timeSensitiveSetting: UNNotificationSetting { .notSupported }; public var alertStyle: UNAlertStyle { authorizationStatus == .authorized ? .banner : .none } }
extension UNNotificationSettings {
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(authorizationStatus.rawValue, forKey: "status") }
    public convenience init?(coder c: NSCoder) { self.init(UNAuthorizationStatus(rawValue: c.decodeInteger(forKey: "status")) ?? .notDetermined) }
    // What takes an entitlement, a car or an earphone that reads aloud
    public var carPlaySetting: UNNotificationSetting { .notSupported }
    public var criticalAlertSetting: UNNotificationSetting { .notSupported }
    public var announcementSetting: UNNotificationSetting { .notSupported }
    public var directMessagesSetting: UNNotificationSetting { .notSupported }
    public var scheduledDeliverySetting: UNNotificationSetting { .disabled }
    public var providesAppNotificationSettings: Bool { false }
}
/// What the phone starts for a push before it shows it. Nothing is pushed here; a test can call it.
open class UNNotificationServiceExtension: NSObject {
    public override init() {}
    open func didReceive(_ request: UNNotificationRequest, withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) { contentHandler(request.content) }
    open func serviceExtensionTimeWillExpire() {}
}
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
        if let t = r.trigger as? any WatchingTrigger { return t.watch { [weak self] in guard let self, lock.withLock({ self.pending.contains { $0 === r } }) else { return }; if !t.repeats { lock.withLock { self.drop([r.identifier]) } }; deliver(r) } }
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
