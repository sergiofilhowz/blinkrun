import Intents
@_spi(Modules) import UserNotifications

// Who a message or a call is from, for the notification that tells of it.

extension INSendMessageIntent: UNNotificationContentProviding {}
extension INStartCallIntent: UNNotificationContentProviding {}
extension UNNotificationAttributedMessageContext {
    public convenience init(sendMessageIntent: INSendMessageIntent, attributedContent: NSAttributedString) { self.init(()) }
}
