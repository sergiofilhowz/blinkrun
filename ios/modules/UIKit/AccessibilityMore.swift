import CoreGraphics
@_spi(Modules) import Foundation

// What is said of an object by closures, each asked anew whenever somebody wants to know; and the settings and the news of
// VoiceOver & co. that apps ask for more seldom.

@MainActor public typealias AXStringReturnBlock = () -> String?
@MainActor public typealias AXAttributedStringReturnBlock = () -> NSAttributedString?
@MainActor public typealias AXStringArrayReturnBlock = () -> [String]?
@MainActor public typealias AXAttributedStringArrayReturnBlock = () -> [NSAttributedString]?
@MainActor public typealias AXArrayReturnBlock = () -> [Any]?
@MainActor public typealias AXObjectReturnBlock = () -> Any?
@MainActor public typealias AXBoolReturnBlock = () -> Bool
@MainActor public typealias AXVoidReturnBlock = () -> Void
@MainActor public typealias AXRectReturnBlock = () -> CGRect
@MainActor public typealias AXPointReturnBlock = () -> CGPoint
@MainActor public typealias AXPathReturnBlock = () -> UIBezierPath?
@MainActor public typealias AXTraitsReturnBlock = () -> UIAccessibilityTraits
@MainActor public typealias AXContainerTypeReturnBlock = () -> UIAccessibilityContainerType
@MainActor public typealias AXNavigationStyleReturnBlock = () -> UIAccessibilityNavigationStyle
@MainActor public typealias AXTextualContextReturnBlock = () -> UIAccessibilityTextualContext?
@MainActor public typealias AXCustomActionsReturnBlock = () -> [UIAccessibilityCustomAction]?
@MainActor public typealias AXCustomRotorsReturnBlock = () -> [UIAccessibilityCustomRotor]?
@MainActor public typealias AXUITextInputReturnBlock = () -> (any UITextInput)?

/// Every object of an app may be asked, and told; one that is no view keeps it beside itself.
extension NSObjectProtocol {
    @MainActor private var ears: Told? { if let r = self as? UIResponder { r.heardAs } else { Told.of(self) } }
    /// What answers for a part, where nothing may be the answer
    @MainActor private func answerer<T>(_ k: KeyPath<Told, Word<T>>) -> (() -> T?)? { ears?[keyPath: k].asked }
    /// The same where there is always one
    @MainActor private func answerer<T>(_ k: KeyPath<Told, Word<T>>, or usual: T) -> (() -> T)? { ears?[keyPath: k].asked.map { f in { f() ?? usual } } }
    @MainActor private func ask<T>(_ k: ReferenceWritableKeyPath<Told, Word<T>>, _ f: (() -> T?)?) { if f != nil || ears != nil { act { $0[keyPath: k].asked = f } } }
    @MainActor private func act(_ f: (Told) -> Void) { if let r = self as? UIResponder { if r.heardAs == nil { r.heardAs = Told() }; f(r.heardAs!) } else { Told.say(self, f) } }

    @MainActor public var isAccessibilityElementBlock: AXBoolReturnBlock? { get { answerer(\.isRead, or: false) } set { ask(\.isRead, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityLabelBlock: AXStringReturnBlock? { get { answerer(\.label).map { f in { f()?.string } } } set { ask(\.label, newValue.map { f in { f()?.spoken } }) } }
    @MainActor public var accessibilityValueBlock: AXStringReturnBlock? { get { answerer(\.value).map { f in { f()?.string } } } set { ask(\.value, newValue.map { f in { f()?.spoken } }) } }
    @MainActor public var accessibilityHintBlock: AXStringReturnBlock? { get { answerer(\.hint).map { f in { f()?.string } } } set { ask(\.hint, newValue.map { f in { f()?.spoken } }) } }
    @MainActor public var accessibilityAttributedLabelBlock: AXAttributedStringReturnBlock? { get { answerer(\.label) } set { ask(\.label, newValue) } }
    @MainActor public var accessibilityAttributedValueBlock: AXAttributedStringReturnBlock? { get { answerer(\.value) } set { ask(\.value, newValue) } }
    @MainActor public var accessibilityAttributedHintBlock: AXAttributedStringReturnBlock? { get { answerer(\.hint) } set { ask(\.hint, newValue) } }
    @MainActor public var accessibilityIdentifierBlock: AXStringReturnBlock? { get { answerer(\.name) } set { ask(\.name, newValue) } }
    @MainActor public var accessibilityLanguageBlock: AXStringReturnBlock? { get { answerer(\.language) } set { ask(\.language, newValue) } }
    @MainActor public var accessibilityTraitsBlock: AXTraitsReturnBlock? { get { answerer(\.traits, or: .none) } set { ask(\.traits, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityTextualContextBlock: AXTextualContextReturnBlock? { get { answerer(\.context) } set { ask(\.context, newValue) } }
    @MainActor public var accessibilityUserInputLabelsBlock: AXStringArrayReturnBlock? { get { answerer(\.spoken).map { f in { f()?.map(\.string) } } } set { ask(\.spoken, newValue.map { f in { (f() as? [String])?.map(\.spoken) } }) } }
    @MainActor public var accessibilityAttributedUserInputLabelsBlock: AXAttributedStringArrayReturnBlock? { get { answerer(\.spoken).map { f in { f() } } } set { ask(\.spoken, newValue.map { f in { f() as? [NSAttributedString] } }) } }
    @MainActor public var accessibilityElementsBlock: AXArrayReturnBlock? { get { answerer(\.elements) } set { ask(\.elements, newValue) } }
    @MainActor public var accessibilityHeaderElementsBlock: AXArrayReturnBlock? { get { answerer(\.heads) } set { ask(\.heads, newValue) } }
    @MainActor public var automationElementsBlock: AXArrayReturnBlock? { get { answerer(\.tested) } set { ask(\.tested, newValue) } }
    @MainActor public var accessibilityElementsHiddenBlock: AXBoolReturnBlock? { get { answerer(\.isHidden, or: false) } set { ask(\.isHidden, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityViewIsModalBlock: AXBoolReturnBlock? { get { answerer(\.isModal, or: false) } set { ask(\.isModal, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityShouldGroupAccessibilityChildrenBlock: AXBoolReturnBlock? { get { answerer(\.isGroup, or: false) } set { ask(\.isGroup, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityRespondsToUserInteractionBlock: AXBoolReturnBlock? { get { answerer(\.answers, or: true) } set { ask(\.answers, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityContainerTypeBlock: AXContainerTypeReturnBlock? { get { answerer(\.kind, or: .none) } set { ask(\.kind, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityNavigationStyleBlock: AXNavigationStyleReturnBlock? { get { answerer(\.style, or: .automatic) } set { ask(\.style, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityExpandedStatusBlock: (@MainActor @Sendable () -> UIAccessibility.ExpandedStatus)? { get { answerer(\.opened, or: .unsupported) } set { ask(\.opened, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityFrameBlock: AXRectReturnBlock? { get { answerer(\.frame, or: .zero) } set { ask(\.frame, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityActivationPointBlock: AXPointReturnBlock? { get { answerer(\.point, or: .zero) } set { ask(\.point, newValue.map { f in { f() } }) } }
    @MainActor public var accessibilityPathBlock: AXPathReturnBlock? { get { answerer(\.path) } set { ask(\.path, newValue) } }
    @MainActor public var accessibilityCustomActionsBlock: AXCustomActionsReturnBlock? { get { answerer(\.actions) } set { ask(\.actions, newValue) } }
    @MainActor public var accessibilityCustomRotorsBlock: AXCustomRotorsReturnBlock? { get { answerer(\.rotors) } set { ask(\.rotors, newValue) } }
    @MainActor public var accessibilityActivateBlock: AXBoolReturnBlock? { get { ears?.whenActed } set { act { $0.whenActed = newValue } } }
    @MainActor public var accessibilityIncrementBlock: AXVoidReturnBlock? { get { ears?.up } set { act { $0.up = newValue } } }
    @MainActor public var accessibilityDecrementBlock: AXVoidReturnBlock? { get { ears?.down } set { act { $0.down = newValue } } }
    @MainActor public var accessibilityPerformEscapeBlock: AXBoolReturnBlock? { get { ears?.escape } set { act { $0.escape = newValue } } }
    @MainActor public var accessibilityMagicTapBlock: AXBoolReturnBlock? { get { ears?.magic } set { act { $0.magic = newValue } } }
    @MainActor public var accessibilityNextTextNavigationElementBlock: AXObjectReturnBlock? { get { answerer(\.after) } set { ask(\.after, newValue) } }
    @MainActor public var accessibilityPreviousTextNavigationElementBlock: AXObjectReturnBlock? { get { answerer(\.before) } set { ask(\.before, newValue) } }
    @MainActor public var accessibilityTextInputResponderBlock: AXUITextInputReturnBlock? { get { ears?.writesAsked } set { act { $0.writesAsked = newValue } } }
    @MainActor public var accessibilityNextTextNavigationElement: Any? { get { if let r = self as? UIResponder { return r.accessibilityNextTextNavigationElement }; return ears?.after.now } set { if let r = self as? UIResponder { r.accessibilityNextTextNavigationElement = newValue } else { act { $0.after.said = newValue } } } }
    @MainActor public var accessibilityPreviousTextNavigationElement: Any? { get { if let r = self as? UIResponder { return r.accessibilityPreviousTextNavigationElement }; return ears?.before.now } set { if let r = self as? UIResponder { r.accessibilityPreviousTextNavigationElement = newValue } else { act { $0.before.said = newValue } } } }
    @MainActor public var accessibilityDragSourceDescriptors: [UIAccessibilityLocationDescriptor]? { get { if let r = self as? UIResponder { return r.accessibilityDragSourceDescriptors }; return ears?.picked.now } set { if let r = self as? UIResponder { r.accessibilityDragSourceDescriptors = newValue } else { act { $0.picked.said = newValue } } } }
    @MainActor public var accessibilityDropPointDescriptors: [UIAccessibilityLocationDescriptor]? { get { if let r = self as? UIResponder { return r.accessibilityDropPointDescriptors }; return ears?.dropped.now } set { if let r = self as? UIResponder { r.accessibilityDropPointDescriptors = newValue } else { act { $0.dropped.said = newValue } } } }
    @MainActor public var accessibilityTextInputResponder: (any UITextInput)? { get { if let r = self as? UIResponder { return r.accessibilityTextInputResponder }; return ears.flatMap { $0.writesAsked?() ?? $0.writes } } set { if let r = self as? UIResponder { r.accessibilityTextInputResponder = newValue } else { act { $0.writes = newValue } } } }
    // Nobody who helps ever stands on anything here, or asks for it to be larger.
    @MainActor public func accessibilityAssistiveTechnologyFocusedIdentifiers() -> Set<UIAccessibility.AssistiveTechnologyIdentifier>? { nil }
    @MainActor public func accessibilityZoomIn(at point: CGPoint) -> Bool { (self as? UIResponder)?.accessibilityZoomIn(at: point) ?? false }
    @MainActor public func accessibilityZoomOut(at point: CGPoint) -> Bool { (self as? UIResponder)?.accessibilityZoomOut(at: point) ?? false }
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

    public nonisolated static let guidedAccessErrorDomain = "UIGuidedAccessErrorDomain"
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
extension UIAccessibilityTraits { public static let supportsZoom = Self(rawValue: 1 << 46) }
/// How much a thing that is said matters among others
@_foreign public nonisolated struct UIAccessibilityPriority: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let high = Self(rawValue: "UIAccessibilityPriorityHigh"), `default` = Self(rawValue: "UIAccessibilityPriorityDefault"), low = Self(rawValue: "UIAccessibilityPriorityLow")
}

// MARK: Its news

extension UIAccessibility {
    // Some are still called what they were at first.
    private nonisolated static func old(_ s: String) -> Foundation.Notification.Name { Foundation.Notification.Name("UIAccessibility" + s + "Changed") }
    private nonisolated static func news(_ s: String) -> Foundation.Notification.Name { Foundation.Notification.Name("UIAccessibility" + s + "Notification") }
    public nonisolated static let switchControlStatusDidChangeNotification = news("SwitchControlStatusDidChange"), assistiveTouchStatusDidChangeNotification = news("AssistiveTouchStatusDidChange"), videoAutoplayStatusDidChangeNotification = news("VideoAutoplayStatusDidChange")
    public nonisolated static let closedCaptioningStatusDidChangeNotification = old("ClosedCaptioning"), prefersCrossFadeTransitionsStatusDidChange = news("PrefersCrossFadeTransitionsStatusDidChange"), differentiateWithoutColorDidChangeNotification = news("ShouldDifferentiateWithoutColorDidChange")
    public nonisolated static let grayscaleStatusDidChangeNotification = news("GrayscaleStatusDidChange"), guidedAccessStatusDidChangeNotification = old("GuidedAccessState"), hearingDevicePairedEarDidChangeNotification = news("HearingDevicePairedEarDidChange")
    public nonisolated static let darkerSystemColorsStatusDidChangeNotification = news("DarkerSystemColorsStatusDidChange"), invertColorsStatusDidChangeNotification = old("InvertColors"), monoAudioStatusDidChangeNotification = old("MonoAudioStatus")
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
