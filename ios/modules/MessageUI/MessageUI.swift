@_exported import UIKit

// Mail and messages from inside an app. There is no account for mail on a fresh simulator, and no messages can be sent from it.

public let MFMailComposeErrorDomain = "MFMailComposeErrorDomain"
public struct MFMailComposeError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; @_foreign("MFMailComposeErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = MFMailComposeError; case saveFailed, sendFailed }; public static var errorDomain: String { MFMailComposeErrorDomain } }
@_foreign public enum MFMailComposeResult: Int, Sendable { case cancelled, saved, sent, failed }
@_foreign public enum MessageComposeResult: Int, Sendable { case cancelled, sent, failed }
public let MFMessageComposeViewControllerAttachmentURL = "MFMessageComposeViewControllerAttachmentURL", MFMessageComposeViewControllerAttachmentAlternateFilename = "MFMessageComposeViewControllerAttachmentAlternateFilename"
extension Notification.Name { public static let MFMessageComposeViewControllerTextMessageAvailabilityDidChange = Notification.Name("MFMessageComposeViewControllerTextMessageAvailabilityDidChangeNotification") }
@objc @MainActor public protocol MFMailComposeViewControllerDelegate: NSObjectProtocol { @objc optional func mailComposeController(_ c: MFMailComposeViewController, didFinishWith: MFMailComposeResult, error: (any Error)?) }
@MainActor @preconcurrency open class MFMailComposeViewController: UINavigationController {
    open class func canSendMail() -> Bool { false }
    open weak var mailComposeDelegate: (any MFMailComposeViewControllerDelegate)?
    public init() { super.init(rootViewController: UIViewController()); _noted("MessageUI: a letter is written, though canSendMail() is false: nothing of it is shown or sent") }
    public override init(nibName: String?, bundle: Bundle?) { super.init(nibName: nibName, bundle: bundle) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open func setSubject(_ s: String) {}
    open func setToRecipients(_ r: [String]?) {}
    open func setCcRecipients(_ r: [String]?) {}
    open func setBccRecipients(_ r: [String]?) {}
    open func setMessageBody(_ b: String, isHTML: Bool) {}
    open func addAttachmentData(_ d: Data, mimeType: String, fileName: String) {}
    open func setPreferredSendingEmailAddress(_ a: String) {}
}
@MainActor @preconcurrency public protocol MFMessageComposeViewControllerDelegate: NSObjectProtocol { func messageComposeViewController(_ c: MFMessageComposeViewController, didFinishWith: MessageComposeResult) }
@MainActor @preconcurrency open class MFMessageComposeViewController: UINavigationController {
    open class func canSendText() -> Bool { false }
    open class func canSendSubject() -> Bool { false }
    open class func canSendAttachments() -> Bool { false }
    open class func isSupportedAttachmentUTI(_ s: String) -> Bool { false }
    open weak var messageComposeDelegate: (any MFMessageComposeViewControllerDelegate)?
    open var recipients: [String]?, body: String?, subject: String?
    open private(set) var attachments: [[AnyHashable: Any]]?
    public init() { super.init(rootViewController: UIViewController()); _noted("MessageUI: a message is written, though canSendText() is false: nothing of it is shown or sent") }
    public override init(nibName: String?, bundle: Bundle?) { super.init(nibName: nibName, bundle: bundle) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open func disableUserAttachments() {}
    open func addAttachmentURL(_ u: URL, withAlternateFilename n: String?) -> Bool { false }
    open func addAttachmentData(_ d: Data, typeIdentifier: String, filename: String) -> Bool { false }
}
