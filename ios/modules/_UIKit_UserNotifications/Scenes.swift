import UIKit
import UserNotifications

extension UNNotificationResponse { @MainActor public var targetScene: UIScene? { UIApplication.shared.connectedScenes.first } }
