@_exported import Foundation
@_exported import UIKit
@_exported import UserNotifications

// What an extension shows below a notification of its own. Nobody opens it here; a test can.

@_foreign public enum UNNotificationContentExtensionMediaPlayPauseButtonType: UInt, Sendable { case none, `default`, overlay }
@_foreign public enum UNNotificationContentExtensionResponseOption: UInt, Sendable { case doNotDismiss, dismiss, dismissAndForwardAction }
@objc @MainActor public protocol UNNotificationContentExtension: NSObjectProtocol {
    func didReceive(_ n: UNNotification)
    @objc optional func didReceive(_ r: UNNotificationResponse, completionHandler: @escaping (UNNotificationContentExtensionResponseOption) -> Void)
    @objc optional var mediaPlayPauseButtonType: UNNotificationContentExtensionMediaPlayPauseButtonType { get }
    @objc optional var mediaPlayPauseButtonFrame: CGRect { get }
    @objc optional var mediaPlayPauseButtonTintColor: UIColor { get }
    @objc optional func mediaPlay()
    @objc optional func mediaPause()
}
extension NSExtensionContext {
    public var notificationActions: [UNNotificationAction] { get { [] } set {} }
    public func mediaPlayingStarted() {}
    public func mediaPlayingPaused() {}
    public func performNotificationDefaultAction() {}
    public func dismissNotificationContentExtension() {}
}
