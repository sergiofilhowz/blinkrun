@_exported import Foundation

/// What an app says to who listens. Each one is kept, in order, for a test to read.
public protocol AccessibilityNotificationPosting { func post() }
public enum AccessibilityNotification {
    public struct Said: Sendable { public let kind: String, words: String }
    private static let lock = NSLock()
    nonisolated(unsafe) private static var said: [Said] = []
    public static var posted: [Said] { lock.withLock { said } }
    static func keep(_ k: String, _ w: String) { lock.withLock { said.append(Said(kind: k, words: w)) } }
    public struct Announcement { let words: String; public init(_ s: String) { words = s }; public init(_ s: AttributedString) { words = String(s.characters) }; public func post() { AccessibilityNotification.keep("announcement", words) } }
    public struct ScreenChanged { let to: Any?; public init(_ to: Any? = nil) { self.to = to }; public func post() { AccessibilityNotification.keep("screenChanged", "") } }
    public struct LayoutChanged { let to: Any?; public init(_ to: Any? = nil) { self.to = to }; public func post() { AccessibilityNotification.keep("layoutChanged", "") } }
    public struct PageScrolled { let words: String; public init(_ s: String) { words = s }; public func post() { AccessibilityNotification.keep("pageScrolled", words) } }
}

/// What people choose for everything they use, as somebody has it who never went there.
public enum AccessibilitySettings {
    public static var animatedImagesEnabled: Bool { true }
    public static let animatedImagesEnabledDidChangeNotification = Notification.Name.AXAnimatedImagesEnabledDidChange
    public static var prefersHorizontalTextLayout: Bool { false }
    public static let prefersHorizontalTextLayoutDidChangeNotification = Notification.Name.AXPrefersHorizontalTextLayoutDidChange
    public static var isAssistiveAccessEnabled: Bool { false }
}
extension Notification.Name {
    public static let AXAnimatedImagesEnabledDidChange = Self("com.apple.accessibility.reduce.motion.autoplay.animated.images.status"), AXPrefersHorizontalTextLayoutDidChange = Self("AXPrefersHorizontalTextLayoutDidChangeNotification")
}
public func AXAnimatedImagesEnabled() -> Bool { AccessibilitySettings.animatedImagesEnabled }
public func AXPrefersHorizontalTextLayout() -> Bool { AccessibilitySettings.prefersHorizontalTextLayout }
