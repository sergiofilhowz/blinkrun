// What an app's extension is given and gives back. An app that is opened by itself has none.

public let NSExtensionItemAttributedTitleKey = "NSExtensionItemAttributedTitleKey", NSExtensionItemAttributedContentTextKey = "NSExtensionItemAttributedContentTextKey", NSExtensionItemAttachmentsKey = "NSExtensionItemAttachmentsKey"
public let NSExtensionItemsAndErrorsKey = "NSExtensionItemsAndErrorsKey", NSItemProviderPreferredImageSizeKey = "NSItemProviderPreferredImageSizeKey"
public let NSExtensionJavaScriptPreprocessingResultsKey = "NSExtensionJavaScriptPreprocessingResultsKey", NSExtensionJavaScriptFinalizeArgumentKey = "NSExtensionJavaScriptFinalizeArgumentKey"

/// Something that is shared, with its words and what is attached to it, which are in `userInfo` too
open class NSExtensionItem: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open var userInfo: [AnyHashable: Any]?
    public override init() {}
    private func put(_ k: String, _ v: Any?) { if v != nil || userInfo != nil { var all = userInfo ?? [:]; all[k] = v; userInfo = all } }
    open var attributedTitle: NSAttributedString? { get { userInfo?[NSExtensionItemAttributedTitleKey] as? NSAttributedString } set { put(NSExtensionItemAttributedTitleKey, newValue) } }
    open var attributedContentText: NSAttributedString? { get { userInfo?[NSExtensionItemAttributedContentTextKey] as? NSAttributedString } set { put(NSExtensionItemAttributedContentTextKey, newValue) } }
    open var attachments: [NSItemProvider]? { get { userInfo?[NSExtensionItemAttachmentsKey] as? [NSItemProvider] } set { put(NSExtensionItemAttachmentsKey, newValue) } }
    public func copy(with zone: NSZone? = nil) -> Any { let o = NSExtensionItem(); o.userInfo = userInfo; return o }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder: NSCoder) { userInfo = coder.decodeObject(forKey: "userInfo") as? [AnyHashable: Any] }
    open func encode(with c: NSCoder) { c.encode(userInfo as Any?, forKey: "userInfo") }
}

/// Who answers an extension's call
@_foreign public protocol NSExtensionRequestHandling: NSObjectProtocol { func beginRequest(with context: NSExtensionContext) }
/// What an extension of another app speaks to.
open class NSExtensionContext: NSObject, @unchecked Sendable {
    open var inputItems: [Any] { [] }
    open func completeRequest(returningItems: [Any]?, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
    open func cancelRequest(withError e: any Error) {}
    open func open(_ u: URL, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }

    public struct DidBecomeActiveMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = NSExtensionContext; public static var name: Notification.Name { .NSExtensionHostDidBecomeActive }; public init() {} }
    public struct WillResignActiveMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = NSExtensionContext; public static var name: Notification.Name { .NSExtensionHostWillResignActive }; public init() {} }
    public struct DidEnterBackgroundMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = NSExtensionContext; public static var name: Notification.Name { .NSExtensionHostDidEnterBackground }; public init() {} }
    public struct WillEnterForegroundMessage: NotificationCenter.MainActorMessage, BareMessage { public typealias Subject = NSExtensionContext; public static var name: Notification.Name { .NSExtensionHostWillEnterForeground }; public init() {} }
}
extension NSNotification.Name {
    public static let NSExtensionHostDidBecomeActive = Self("NSExtensionHostDidBecomeActiveNotification"), NSExtensionHostWillResignActive = Self("NSExtensionHostWillResignActiveNotification")
    public static let NSExtensionHostDidEnterBackground = Self("NSExtensionHostDidEnterBackgroundNotification"), NSExtensionHostWillEnterForeground = Self("NSExtensionHostWillEnterForegroundNotification")
}
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<NSExtensionContext.DidBecomeActiveMessage> { public static var didBecomeActive: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<NSExtensionContext.WillResignActiveMessage> { public static var willResignActive: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<NSExtensionContext.DidEnterBackgroundMessage> { public static var didEnterBackground: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<NSExtensionContext.WillEnterForegroundMessage> { public static var willEnterForeground: Self { .init() } }
