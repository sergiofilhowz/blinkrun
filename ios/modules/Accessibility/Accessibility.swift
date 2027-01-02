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
public class AccessibilitySettings {
    @_foreign("AXSettingsFeature") public enum Feature: Int, Sendable { case personalVoiceAllowAppsToRequestToUse = 1, allowAppsToAddAudioToCalls, assistiveTouch, assistiveTouchDevices, dwellControl, captionStyles }
    public init() {}
    public static var animatedImagesEnabled: Bool { true }
    public static var prefersHorizontalTextLayout: Bool { false }
    public static var prefersNonBlinkingTextInsertionIndicator: Bool { false }
    public static var isAssistiveAccessEnabled: Bool { false }
    public static var showBordersEnabled: Bool { false }
    public static var prefersActionSliderAlternative: Bool { false }
    public static var isReduceHighlightingEffectsEnabled: Bool { false }
    /// Somebody who helps asks for the words of an app: here only a test.
    @_spi(Modules) nonisolated(unsafe) public static var isAsked = false
    public static var isApplicationAccessibilityEnabled: Bool { isAsked }
    public static func openSettings(for feature: Feature) async throws { unready("the app Settings") }
    public static func canOpenSettings(for feature: Feature) -> Bool { true }

    public static var animatedImagesEnabledDidChangeNotification: Notification.Name { .AXAnimatedImagesEnabledDidChange }
    public static var prefersHorizontalTextLayoutDidChangeNotification: Notification.Name { .AXPrefersHorizontalTextLayoutDidChange }
    public static let prefersNonBlinkingTextInsertionIndicatorDidChangeNotification = NSNotification.Name("AXPrefersNonBlinkingTextInsertionIndicatorDidChangeNotification"), showBordersEnabledStatusDidChangeNotification = NSNotification.Name("AXShowBordersEnabledStatusDidChangeNotification")
    public static let prefersActionSliderAlternativeDidChangeNotification = NSNotification.Name("AXPrefersActionSliderAlternativeDidChangeNotification"), reduceHighlightingEffectsEnabledDidChangeNotification = NSNotification.Name("AXReduceHighlightingEffectsEnabledDidChangeNotification")
    public static let applicationAccessibilityEnabledDidChangeNotification = NSNotification.Name("AXApplicationAccessibilityEnabledDidChangeNotification")
    /// The same for who listens with a closure that knows what it is given
    public struct ApplicationAccessibilityEnabledDidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = AccessibilitySettings
        public static var name: Notification.Name { AccessibilitySettings.applicationAccessibilityEnabledDidChangeNotification }
        public init() {}
        public static func makeMessage(_ notification: Notification) -> Self? { Self() }
        public static func makeNotification(_ message: Self) -> Notification { Notification(name: name) }
    }
}
extension Notification.Name {
    public static let AXAnimatedImagesEnabledDidChange = Self("com.apple.accessibility.reduce.motion.autoplay.animated.images.status"), AXPrefersHorizontalTextLayoutDidChange = Self("AXPrefersHorizontalTextLayoutDidChangeNotification")
}
public func AXAnimatedImagesEnabled() -> Bool { AccessibilitySettings.animatedImagesEnabled }
public func AXPrefersHorizontalTextLayout() -> Bool { AccessibilitySettings.prefersHorizontalTextLayout }
