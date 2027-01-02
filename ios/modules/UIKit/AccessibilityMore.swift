import CoreGraphics
@_spi(Modules) import Foundation

// What is said of an object by closures, each asked anew whenever somebody wants to know; and the settings and the news of
// VoiceOver & co. that apps ask for more seldom.

public typealias AXBoolReturnBlock = () -> Bool
public typealias AXVoidReturnBlock = () -> Void
public typealias AXStringReturnBlock = () -> String?
public typealias AXAttributedStringReturnBlock = () -> NSAttributedString?
public typealias AXArrayReturnBlock = () -> [Any]?
public typealias AXObjectReturnBlock = () -> Any?
public typealias AXPointReturnBlock = () -> CGPoint
public typealias AXRectReturnBlock = () -> CGRect
public typealias AXPathReturnBlock = () -> UIBezierPath?
public typealias AXTraitsReturnBlock = () -> UIAccessibilityTraits
public typealias AXContainerTypeReturnBlock = () -> UIAccessibilityContainerType
public typealias AXNavigationStyleReturnBlock = () -> UIAccessibilityNavigationStyle
public typealias AXTextualContextReturnBlock = () -> UIAccessibilityTextualContext?
public typealias AXExpandedStatusReturnBlock = () -> UIAccessibility.ExpandedStatus
public typealias AXCustomActionsReturnBlock = () -> [UIAccessibilityCustomAction]?
public typealias AXCustomRotorsReturnBlock = () -> [UIAccessibilityCustomRotor]?

extension UIResponder {
    /// What answers for a part, where nothing may be the answer
    private func answerer<T>(_ k: KeyPath<Told, Word<T>>) -> (() -> T?)? { heardAs?[keyPath: k].asked }
    /// The same where there is always one
    private func answerer<T>(_ k: KeyPath<Told, Word<T>>, or usual: T) -> (() -> T)? { heardAs?[keyPath: k].asked.map { f in { f() ?? usual } } }
    private func ask<T>(_ k: ReferenceWritableKeyPath<Told, Word<T>>, _ f: (() -> T?)?) { if heardAs == nil { if f == nil { return }; heardAs = Told() }; heardAs![keyPath: k].asked = f }
    private func act(_ f: (Told) -> Void) { if heardAs == nil { heardAs = Told() }; f(heardAs!) }

    public var isAccessibilityElementBlock: AXBoolReturnBlock? { get { answerer(\.isRead, or: false) } set { ask(\.isRead, newValue.map { f in { f() } }) } }
    public var accessibilityLabelBlock: AXStringReturnBlock? { get { answerer(\.label).map { f in { f()?.string } } } set { ask(\.label, newValue.map { f in { f()?.spoken } }) } }
    public var accessibilityValueBlock: AXStringReturnBlock? { get { answerer(\.value).map { f in { f()?.string } } } set { ask(\.value, newValue.map { f in { f()?.spoken } }) } }
    public var accessibilityHintBlock: AXStringReturnBlock? { get { answerer(\.hint).map { f in { f()?.string } } } set { ask(\.hint, newValue.map { f in { f()?.spoken } }) } }
    public var accessibilityAttributedLabelBlock: AXAttributedStringReturnBlock? { get { answerer(\.label) } set { ask(\.label, newValue) } }
    public var accessibilityAttributedValueBlock: AXAttributedStringReturnBlock? { get { answerer(\.value) } set { ask(\.value, newValue) } }
    public var accessibilityAttributedHintBlock: AXAttributedStringReturnBlock? { get { answerer(\.hint) } set { ask(\.hint, newValue) } }
    public var accessibilityIdentifierBlock: AXStringReturnBlock? { get { answerer(\.name) } set { ask(\.name, newValue) } }
    public var accessibilityLanguageBlock: AXStringReturnBlock? { get { answerer(\.language) } set { ask(\.language, newValue) } }
    public var accessibilityTraitsBlock: AXTraitsReturnBlock? { get { answerer(\.traits, or: .none) } set { ask(\.traits, newValue.map { f in { f() } }) } }
    public var accessibilityTextualContextBlock: AXTextualContextReturnBlock? { get { answerer(\.context) } set { ask(\.context, newValue) } }
    public var accessibilityUserInputLabelsBlock: AXArrayReturnBlock? { get { answerer(\.spoken).map { f in { f()?.map(\.string) } } } set { ask(\.spoken, newValue.map { f in { (f() as? [String])?.map(\.spoken) } }) } }
    public var accessibilityAttributedUserInputLabelsBlock: AXArrayReturnBlock? { get { answerer(\.spoken).map { f in { f() } } } set { ask(\.spoken, newValue.map { f in { f() as? [NSAttributedString] } }) } }
    public var accessibilityElementsBlock: AXArrayReturnBlock? { get { answerer(\.elements) } set { ask(\.elements, newValue) } }
    public var accessibilityHeaderElementsBlock: AXArrayReturnBlock? { get { answerer(\.heads) } set { ask(\.heads, newValue) } }
    public var automationElementsBlock: AXArrayReturnBlock? { get { answerer(\.tested) } set { ask(\.tested, newValue) } }
    public var accessibilityElementsHiddenBlock: AXBoolReturnBlock? { get { answerer(\.isHidden, or: false) } set { ask(\.isHidden, newValue.map { f in { f() } }) } }
    public var accessibilityViewIsModalBlock: AXBoolReturnBlock? { get { answerer(\.isModal, or: false) } set { ask(\.isModal, newValue.map { f in { f() } }) } }
    public var accessibilityShouldGroupAccessibilityChildrenBlock: AXBoolReturnBlock? { get { answerer(\.isGroup, or: false) } set { ask(\.isGroup, newValue.map { f in { f() } }) } }
    public var accessibilityRespondsToUserInteractionBlock: AXBoolReturnBlock? { get { answerer(\.answers, or: true) } set { ask(\.answers, newValue.map { f in { f() } }) } }
    public var accessibilityContainerTypeBlock: AXContainerTypeReturnBlock? { get { answerer(\.kind, or: .none) } set { ask(\.kind, newValue.map { f in { f() } }) } }
    public var accessibilityNavigationStyleBlock: AXNavigationStyleReturnBlock? { get { answerer(\.style, or: .automatic) } set { ask(\.style, newValue.map { f in { f() } }) } }
    public var accessibilityExpandedStatusBlock: AXExpandedStatusReturnBlock? { get { answerer(\.opened, or: .unsupported) } set { ask(\.opened, newValue.map { f in { f() } }) } }
    public var accessibilityFrameBlock: AXRectReturnBlock? { get { answerer(\.frame, or: .zero) } set { ask(\.frame, newValue.map { f in { f() } }) } }
    public var accessibilityActivationPointBlock: AXPointReturnBlock? { get { answerer(\.point, or: .zero) } set { ask(\.point, newValue.map { f in { f() } }) } }
    public var accessibilityPathBlock: AXPathReturnBlock? { get { answerer(\.path) } set { ask(\.path, newValue) } }
    public var accessibilityCustomActionsBlock: AXCustomActionsReturnBlock? { get { answerer(\.actions) } set { ask(\.actions, newValue) } }
    public var accessibilityCustomRotorsBlock: AXCustomRotorsReturnBlock? { get { answerer(\.rotors) } set { ask(\.rotors, newValue) } }
    public var accessibilityActivateBlock: AXBoolReturnBlock? { get { heardAs?.whenActed } set { act { $0.whenActed = newValue } } }
    public var accessibilityIncrementBlock: AXVoidReturnBlock? { get { heardAs?.up } set { act { $0.up = newValue } } }
    public var accessibilityDecrementBlock: AXVoidReturnBlock? { get { heardAs?.down } set { act { $0.down = newValue } } }
    public var accessibilityPerformEscapeBlock: AXBoolReturnBlock? { get { heardAs?.escape } set { act { $0.escape = newValue } } }
    public var accessibilityMagicTapBlock: AXBoolReturnBlock? { get { heardAs?.magic } set { act { $0.magic = newValue } } }
}

// MARK: Settings

extension UIAccessibility {
    @MainActor @preconcurrency public static var isGrayscaleEnabled: Bool { false }
    /// More contrast, which the phone's settings turn on
    @MainActor @preconcurrency public static var isDarkerSystemColorsEnabled: Bool { UIScreen.main.traitCollection.accessibilityContrast == .high }
    @MainActor @preconcurrency public static var isMonoAudioEnabled: Bool { false }
    @MainActor @preconcurrency public static var isClosedCaptioningEnabled: Bool { false }
    @MainActor @preconcurrency public static var isVideoAutoplayEnabled: Bool { true }
    @MainActor @preconcurrency public static var isSpeakSelectionEnabled: Bool { false }
    @MainActor @preconcurrency public static var isAssistiveTouchRunning: Bool { false }

    @_foreign("UIAccessibilityZoomType") public nonisolated enum ZoomType: Int, Sendable { case insertionPoint }
    /// The magnifying glass over the whole screen follows what an app works on. Nobody has one here.
    @MainActor @preconcurrency public static func zoomFocusChanged(zoomType: ZoomType, toFrame: CGRect, in view: UIView) {}
    /// Three fingers are the magnifying glass's: it may ask somebody which of both is meant.
    @MainActor @preconcurrency public static func registerGestureConflictWithZoom() {}

    @_foreign("UIAccessibilityExpandedStatus") public nonisolated enum ExpandedStatus: Int, Sendable { case unsupported, expanded, collapsed }

    public nonisolated static let guidedAccessErrorDomain = "UIAccessibilityGuidedAccessErrorDomain"
    @_foreign("UIGuidedAccessError") public struct GuidedAccessError: _BridgedStoredNSError, @unchecked Sendable {
        public let _nsError: NSError
        public init(_nsError e: NSError) { _nsError = e }
        @_foreign("UIGuidedAccessErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = GuidedAccessError; case permissionDenied, failed = 0x7fff_ffff_ffff_ffff }
        public static var _nsErrorDomain: String { guidedAccessErrorDomain }
        public static var errorDomain: String { guidedAccessErrorDomain }
        public static var permissionDenied: Code { .permissionDenied }
        public static var failed: Code { .failed }
    }
}
extension UIAccessibility.AssistiveTechnologyIdentifier { public static let notificationSwitchControl = Self(rawValue: "UIAccessibilityNotificationSwitchControlIdentifier") }
extension UIAccessibilityTraits { public static let supportsZoom = Self(rawValue: 1 << 17) }
/// How much a thing that is said matters among others
@_foreign public nonisolated struct UIAccessibilityPriority: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let high = Self(rawValue: "UIAccessibilityPriorityHigh"), `default` = Self(rawValue: "UIAccessibilityPriorityDefault"), low = Self(rawValue: "UIAccessibilityPriorityLow")
}

// MARK: Its news

extension UIAccessibility {
    private nonisolated static func news(_ s: String) -> Foundation.Notification.Name { Foundation.Notification.Name("UIAccessibility" + s + "Notification") }
    public nonisolated static let switchControlStatusDidChangeNotification = news("SwitchControlStatusDidChange"), assistiveTouchStatusDidChangeNotification = news("AssistiveTouchStatusDidChange"), videoAutoplayStatusDidChangeNotification = news("VideoAutoplayStatusDidChange")
    public nonisolated static let closedCaptioningStatusDidChangeNotification = news("ClosedCaptioningStatusDidChange"), prefersCrossFadeTransitionsStatusDidChange = news("PrefersCrossFadeTransitionsStatusDidChange"), differentiateWithoutColorDidChangeNotification = news("ShouldDifferentiateWithoutColorDidChange")
    public nonisolated static let grayscaleStatusDidChangeNotification = news("GrayscaleStatusDidChange"), guidedAccessStatusDidChangeNotification = news("GuidedAccessStatusDidChange"), hearingDevicePairedEarDidChangeNotification = news("HearingDevicePairedEarDidChange")
    public nonisolated static let darkerSystemColorsStatusDidChangeNotification = news("DarkerSystemColorsStatusDidChange"), invertColorsStatusDidChangeNotification = news("InvertColorsStatusDidChange"), monoAudioStatusDidChangeNotification = news("MonoAudioStatusDidChange")
    public nonisolated static let onOffSwitchLabelsDidChangeNotification = news("OnOffSwitchLabelsDidChange"), reduceTransparencyStatusDidChangeNotification = news("ReduceTransparencyStatusDidChange"), shakeToUndoDidChangeNotification = news("ShakeToUndoDidChange")
    public nonisolated static let speakScreenStatusDidChangeNotification = news("SpeakScreenStatusDidChange"), speakSelectionStatusDidChangeNotification = news("SpeakSelectionStatusDidChange"), buttonShapesEnabledStatusDidChangeNotification = news("ButtonShapesEnabledStatusDidChange")
}

// MARK: What lists and wheels are asked

/// What is said of where a scrolled view stands, in place of its own words
@MainActor @preconcurrency public protocol UIScrollViewAccessibilityDelegate: UIScrollViewDelegate {
    func accessibilityScrollStatus(for scrollView: UIScrollView) -> String?
    func accessibilityAttributedScrollStatus(for scrollView: UIScrollView) -> NSAttributedString?
}
extension UIScrollViewAccessibilityDelegate {
    public func accessibilityScrollStatus(for scrollView: UIScrollView) -> String? { nil }
    public func accessibilityAttributedScrollStatus(for scrollView: UIScrollView) -> NSAttributedString? { nil }
}
