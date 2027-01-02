@_spi(Modules) import Accessibility
import CoreGraphics

@_foreign public nonisolated struct UIAccessibilityTraits: OptionSet, Sendable, Hashable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let none = Self([]), button = Self(rawValue: 1), link = Self(rawValue: 2), image = Self(rawValue: 4), selected = Self(rawValue: 8), playsSound = Self(rawValue: 16), keyboardKey = Self(rawValue: 32), staticText = Self(rawValue: 64), summaryElement = Self(rawValue: 128)
    public static let notEnabled = Self(rawValue: 256), updatesFrequently = Self(rawValue: 512), searchField = Self(rawValue: 1024), startsMediaSession = Self(rawValue: 2048), adjustable = Self(rawValue: 4096), allowsDirectInteraction = Self(rawValue: 8192), causesPageTurn = Self(rawValue: 16384), tabBar = Self(rawValue: 32768), header = Self(rawValue: 65536), toggleButton = Self(rawValue: 1 << 53)
}
@_foreign public nonisolated enum UIAccessibilityContainerType: Int, Sendable { case none, dataTable, list, landmark, semanticGroup }
@_foreign public nonisolated enum UIAccessibilityScrollDirection: Int, Sendable { case right = 1, left, up, down, next, previous }
@_foreign public nonisolated enum UIAccessibilityNavigationStyle: Int, Sendable { case automatic, separate, combined }
public protocol UIAccessibilityIdentification: NSObjectProtocol { @MainActor @preconcurrency var accessibilityIdentifier: String? { get set } }

/// One thing that an app says of an object: as it is, or what answers each time that somebody asks
struct Word<T> { var said: T?, asked: (() -> T?)?; var now: T? { if let asked { asked() } else { said } } }

/// What an app says of an object to those who hear the screen. Few are told anything, so the others don't have it.
final class Told {
    var label = Word<NSAttributedString>(), value = Word<NSAttributedString>(), hint = Word<NSAttributedString>(), name = Word<String>(), traits = Word<UIAccessibilityTraits>(), isRead = Word<Bool>()
    var elements = Word<[Any]>(), heads = Word<[Any]>(), tested = Word<[Any]>(), isHidden = Word<Bool>(), isModal = Word<Bool>(), isGroup = Word<Bool>(), answers = Word<Bool>()
    var actions = Word<[UIAccessibilityCustomAction]>(), rotors = Word<[UIAccessibilityCustomRotor]>(), frame = Word<CGRect>(), point = Word<CGPoint>(), path = Word<UIBezierPath>()
    var kind = Word<UIAccessibilityContainerType>(), language = Word<String>(), spoken = Word<[NSAttributedString]>(), context = Word<UIAccessibilityTextualContext>(), style = Word<UIAccessibilityNavigationStyle>(), opened = Word<UIAccessibility.ExpandedStatus>(), touches = Word<UIAccessibility.DirectTouchOptions>()
    var after = Word<Any>(), before = Word<Any>(), picked = Word<[UIAccessibilityLocationDescriptor]>(), dropped = Word<[UIAccessibilityLocationDescriptor]>()
    weak var writes: (any UITextInput)?
    var writesAsked: (() -> (any UITextInput)?)?
    var keepsColours = false, whenActed: (() -> Bool)?, up: (() -> Void)?, down: (() -> Void)?, escape: (() -> Bool)?, magic: (() -> Bool)?
    private nonisolated(unsafe) static let key = UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1)
    /// Of an object that is no responder: those keep it themselves.
    static func of(_ o: Any) -> Told? { objc_getAssociatedObject(o, key) as? Told }
    static func say(_ o: Any, _ f: (Told) -> Void) { let t = of(o) ?? Told(); f(t); objc_setAssociatedObject(o, key, t, .OBJC_ASSOCIATION_RETAIN) }
}
extension String { var spoken: NSAttributedString { NSAttributedString(string: self) } }
extension UIMenuElement: UIAccessibilityIdentification { public var accessibilityIdentifier: String? { get { Told.of(self)?.name.now } set { Told.say(self) { $0.name.said = newValue } } } }
extension UIAlertAction: UIAccessibilityIdentification { public var accessibilityIdentifier: String? { get { Told.of(self)?.name.now } set { Told.say(self) { $0.name.said = newValue } } } }

/// What every object of an app answers to VoiceOver. Views and elements have these as their own, which a class may change.
extension NSObjectProtocol {
    @MainActor private var heard: UIResponder? { self as? UIResponder }
    @MainActor public var accessibilityIdentifier: String? { heard?.accessibilityIdentifier }
}
/// As a class of an app may say them otherwise.
extension NSObject {
    @MainActor @objc open var isAccessibilityElement: Bool { get { Told.of(self)?.isRead.now ?? (self is UIBarButtonItem) } set { Told.say(self) { $0.isRead.said = newValue } } }
    @MainActor @objc open var accessibilityLabel: String? { get { Told.of(self)?.label.now?.string } set { Told.say(self) { $0.label.said = newValue?.spoken } } }
    @MainActor @objc open var accessibilityAttributedLabel: NSAttributedString? { get { Told.of(self)?.label.now } set { Told.say(self) { $0.label.said = newValue } } }
    @MainActor @objc open var accessibilityHint: String? { get { Told.of(self)?.hint.now?.string } set { Told.say(self) { $0.hint.said = newValue?.spoken } } }
    @MainActor @objc open var accessibilityAttributedHint: NSAttributedString? { get { Told.of(self)?.hint.now } set { Told.say(self) { $0.hint.said = newValue } } }
    @MainActor @objc open var accessibilityValue: String? { get { Told.of(self)?.value.now?.string } set { Told.say(self) { $0.value.said = newValue?.spoken } } }
    @MainActor @objc open var accessibilityAttributedValue: NSAttributedString? { get { Told.of(self)?.value.now } set { Told.say(self) { $0.value.said = newValue } } }
    @MainActor @objc open var accessibilityTraits: UIAccessibilityTraits { get { (Told.of(self)?.traits.now ?? []).union(self is UIBarButtonItem ? .button : []) } set { Told.say(self) { $0.traits.said = newValue } } }
    @MainActor @objc open var accessibilityFrame: CGRect { get { Told.of(self)?.frame.now ?? .zero } set { Told.say(self) { $0.frame.said = newValue } } }
    @MainActor @objc open var accessibilityActivationPoint: CGPoint { get { Told.of(self)?.point.now ?? .zero } set { Told.say(self) { $0.point.said = newValue } } }
    @MainActor @objc open var accessibilityPath: UIBezierPath? { get { Told.of(self)?.path.now } set { Told.say(self) { $0.path.said = newValue } } }
    @MainActor @objc open var accessibilityElements: [Any]? { get { Told.of(self)?.elements.now } set { Told.say(self) { $0.elements.said = newValue } } }
    @MainActor @objc open var accessibilityHeaderElements: [Any]? { get { Told.of(self)?.heads.now } set { Told.say(self) { $0.heads.said = newValue } } }
    @MainActor @objc open var automationElements: [Any]? { get { Told.of(self)?.tested.now } set { Told.say(self) { $0.tested.said = newValue } } }
    @MainActor @objc open var accessibilityElementsHidden: Bool { get { Told.of(self)?.isHidden.now ?? false } set { Told.say(self) { $0.isHidden.said = newValue } } }
    @MainActor @objc open var accessibilityViewIsModal: Bool { get { Told.of(self)?.isModal.now ?? false } set { Told.say(self) { $0.isModal.said = newValue } } }
    @MainActor @objc open var shouldGroupAccessibilityChildren: Bool { get { Told.of(self)?.isGroup.now ?? false } set { Told.say(self) { $0.isGroup.said = newValue } } }
    @MainActor @objc open var accessibilityRespondsToUserInteraction: Bool { get { Told.of(self)?.answers.now ?? true } set { Told.say(self) { $0.answers.said = newValue } } }
    @MainActor @objc open var accessibilityContainerType: UIAccessibilityContainerType { get { Told.of(self)?.kind.now ?? .none } set { Told.say(self) { $0.kind.said = newValue } } }
    @MainActor @objc open var accessibilityNavigationStyle: UIAccessibilityNavigationStyle { get { Told.of(self)?.style.now ?? .automatic } set { Told.say(self) { $0.style.said = newValue } } }
    @MainActor @objc open var accessibilityExpandedStatus: UIAccessibility.ExpandedStatus { get { Told.of(self)?.opened.now ?? .unsupported } set { Told.say(self) { $0.opened.said = newValue } } }
    @MainActor @objc open var accessibilityLanguage: String? { get { Told.of(self)?.language.now } set { Told.say(self) { $0.language.said = newValue } } }
    @MainActor @objc open var accessibilityTextualContext: UIAccessibilityTextualContext? { get { Told.of(self)?.context.now } set { Told.say(self) { $0.context.said = newValue } } }
    @MainActor @objc open var accessibilityDirectTouchOptions: UIAccessibility.DirectTouchOptions { get { Told.of(self)?.touches.now ?? [] } set { Told.say(self) { $0.touches.said = newValue } } }
    @MainActor @objc open var accessibilityCustomActions: [UIAccessibilityCustomAction]? { get { Told.of(self)?.actions.now } set { Told.say(self) { $0.actions.said = newValue } } }
    @MainActor @objc open var accessibilityCustomRotors: [UIAccessibilityCustomRotor]? { get { Told.of(self)?.rotors.now } set { Told.say(self) { $0.rotors.said = newValue } } }
    @MainActor @objc open var accessibilityAttributedUserInputLabels: [NSAttributedString]! { get { Told.of(self)?.spoken.now } set { Told.say(self) { $0.spoken.said = newValue } } }
    @MainActor @objc open var accessibilityUserInputLabels: [String]! { get { Told.of(self)?.spoken.now?.map(\.string) } set { Told.say(self) { $0.spoken.said = newValue?.map(\.spoken) } } }
    @MainActor @objc open func accessibilityElementCount() -> Int { 0 }
    @MainActor @objc open func accessibilityElement(at i: Int) -> Any? { nil }
    @MainActor @objc open func index(ofAccessibilityElement e: Any) -> Int { NSNotFound }
    @MainActor @discardableResult @objc open func accessibilityActivate() -> Bool { false }
    @MainActor @objc open func accessibilityIncrement() {}
    @MainActor @objc open func accessibilityDecrement() {}
    @MainActor @discardableResult @objc open func accessibilityScroll(_ way: UIAccessibilityScrollDirection) -> Bool { false }
    @MainActor @discardableResult @objc open func accessibilityPerformEscape() -> Bool { false }
    @MainActor @objc open func accessibilityElementDidBecomeFocused() {}
    @MainActor @objc open func accessibilityElementIsFocused() -> Bool { false }
}

@MainActor @preconcurrency open class UIAccessibilityElement: UIResponder, UIAccessibilityIdentification {
    open weak var accessibilityContainer: AnyObject?
    open var accessibilityFrameInContainerSpace = CGRect.zero
    public init(accessibilityContainer: Any) { self.accessibilityContainer = accessibilityContainer as AnyObject; super.init(); isAccessibilityElement = true }
    open override var accessibilityFrame: CGRect {
        get { hear(\.frame) ?? (accessibilityContainer as? UIView).flatMap { v in v.window.map { _ in v.convert(accessibilityFrameInContainerSpace, to: UIScreen.main.coordinateSpace) } } ?? accessibilityFrameInContainerSpace }
        set { say(\.frame, newValue) }
    }
}
@MainActor @preconcurrency open class UIAccessibilityCustomAction: NSObject {
    public typealias Handler = (UIAccessibilityCustomAction) -> Bool
    public class var editCategory: String { "UIAccessibilityCustomActionCategoryEdit" }
    open var attributedName: NSAttributedString, image: UIImage?, category: String?
    open var name: String { get { attributedName.string } set { attributedName = newValue.spoken } }
    open weak var target: AnyObject?
    open var selector: Selector, actionHandler: Handler?
    public init(attributedName n: NSAttributedString, image: UIImage? = nil, target: Any?, selector: Selector) { (attributedName, self.image, self.target, self.selector) = (n, image, target as AnyObject?, selector) }
    public init(attributedName n: NSAttributedString, image: UIImage? = nil, actionHandler: @escaping Handler) { (attributedName, self.image, self.actionHandler, selector) = (n, image, actionHandler, Selector("")) }
    public init(name: String, image: UIImage? = nil, target: Any?, selector: Selector) { (attributedName, self.image, self.target, self.selector) = (name.spoken, image, target as AnyObject?, selector) }
    public init(name: String, image: UIImage? = nil, actionHandler: Handler?) { (attributedName, self.image, self.actionHandler, selector) = (name.spoken, image, actionHandler, Selector("")) }
}

/// VoiceOver's settings and what an app tells it. A test turns the settings with `UIAccessibility.settings`.
@_foreign public enum UIAccessibility {
    @_foreign("UIAccessibilityNotifications") public nonisolated struct Notification: RawRepresentable, Hashable, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let screenChanged = Self(rawValue: 1000), layoutChanged = Self(rawValue: 1001), announcement = Self(rawValue: 1008), pageScrolled = Self(rawValue: 1009), pauseAssistiveTechnology = Self(rawValue: 1033), resumeAssistiveTechnology = Self(rawValue: 1034)
    }
    public nonisolated struct Settings: Sendable { public var switchLabels = false, buttonShapes = false, shakeToUndo = true, voiceOver = false, reduceMotion = false, boldText = false, reduceTransparency = false, switchControl = false, differentiate = false, invert = false }
    public static var settings = Settings()
    public private(set) static var posted: [(notification: Notification, argument: Any?)] = []
    @MainActor @preconcurrency public static func post(notification: Notification, argument: Any?) { posted.append((notification, argument)) }
    @MainActor @preconcurrency public static var isVoiceOverRunning: Bool { settings.voiceOver }
    @MainActor @preconcurrency public static var isReduceMotionEnabled: Bool { settings.reduceMotion }
    @MainActor @preconcurrency public static var isBoldTextEnabled: Bool { settings.boldText }
    @MainActor @preconcurrency public static var isReduceTransparencyEnabled: Bool { settings.reduceTransparency }
    @MainActor @preconcurrency public static var isSwitchControlRunning: Bool { settings.switchControl }
    @MainActor @preconcurrency public static var isInvertColorsEnabled: Bool { settings.invert }
    @MainActor @preconcurrency public static var shouldDifferentiateWithoutColor: Bool { settings.differentiate }
    @MainActor @preconcurrency public static var prefersCrossFadeTransitions: Bool { false }
    @MainActor @preconcurrency public static var isSpeakScreenEnabled: Bool { false }
    @MainActor @preconcurrency public static var isOnOffSwitchLabelsEnabled: Bool { settings.switchLabels }
    @MainActor @preconcurrency public static var buttonShapesEnabled: Bool { settings.buttonShapes }
    @MainActor @preconcurrency public static var isShakeToUndoEnabled: Bool { settings.shakeToUndo }
    @MainActor @preconcurrency public static var prefersActionSliderAlternative: Bool { false }
    @MainActor @preconcurrency public static var hearingDevicePairedEar: HearingDeviceEar { [] }
    @_foreign("UIAccessibilityHearingDeviceEar") public nonisolated struct HearingDeviceEar: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let left = Self(rawValue: 2), right = Self(rawValue: 4), both: Self = [.left, .right] }
    @MainActor @preconcurrency public static var isGuidedAccessEnabled: Bool { false }
    @MainActor @preconcurrency public static func focusedElement(using: AssistiveTechnologyIdentifier?) -> Any? { nil }
    @MainActor @preconcurrency public static func convertToScreenCoordinates(_ r: CGRect, in view: UIView) -> CGRect { view.convert(r, to: UIScreen.main.coordinateSpace) }
    @MainActor @preconcurrency public static func convertToScreenCoordinates(_ p: UIBezierPath, in view: UIView) -> UIBezierPath {
        let o = view.convert(CGPoint.zero, to: UIScreen.main.coordinateSpace), x = view.convert(CGPoint(x: 1, y: 0), to: UIScreen.main.coordinateSpace), y = view.convert(CGPoint(x: 0, y: 1), to: UIScreen.main.coordinateSpace), to = p.copy() as! UIBezierPath
        to.apply(CGAffineTransform(a: x.x - o.x, b: x.y - o.y, c: y.x - o.x, d: y.y - o.y, tx: o.x, ty: o.y))
        return to
    }
    @_foreign public nonisolated struct AssistiveTechnologyIdentifier: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ raw: String) { rawValue = raw }; public static let notificationVoiceOver = Self(rawValue: "UIAccessibilityNotificationVoiceOverIdentifier") }
    public nonisolated static let voiceOverStatusDidChangeNotification = Foundation.Notification.Name("UIAccessibilityVoiceOverTouchStatusChanged"), reduceMotionStatusDidChangeNotification = Foundation.Notification.Name("UIAccessibilityReduceMotionStatusDidChangeNotification")
    public nonisolated static let elementFocusedNotification = Foundation.Notification.Name("UIAccessibilityElementFocusedNotification"), announcementDidFinishNotification = Foundation.Notification.Name("UIAccessibilityAnnouncementDidFinishNotification"), boldTextStatusDidChangeNotification = Foundation.Notification.Name("UIAccessibilityBoldTextStatusDidChangeNotification")
    public nonisolated static let focusedElementUserInfoKey = "UIAccessibilityFocusedElementKey", unfocusedElementUserInfoKey = "UIAccessibilityUnfocusedElementKey", assistiveTechnologyUserInfoKey = "UIAccessibilityAssistiveTechnologyKey", announcementStringValueUserInfoKey = "UIAccessibilityAnnouncementKeyStringValue", announcementWasSuccessfulUserInfoKey = "UIAccessibilityAnnouncementKeyWasSuccessful"
}
extension NSAttributedString.Key {
    public nonisolated static let accessibilitySpeechQueueAnnouncement = Self(rawValue: "UIAccessibilitySpeechAttributeQueueAnnouncement"), accessibilitySpeechLanguage = Self(rawValue: "UIAccessibilitySpeechAttributeLanguage"), accessibilitySpeechPunctuation = Self(rawValue: "UIAccessibilitySpeechAttributePunctuation"), accessibilitySpeechAnnouncementPriority = Self(rawValue: "UIAccessibilitySpeechAttributeAnnouncementPriority")
    public nonisolated static let accessibilitySpeechPitch = Self(rawValue: "UIAccessibilitySpeechAttributePitch"), accessibilitySpeechIPANotation = Self(rawValue: "UIAccessibilitySpeechAttributeIPANotation"), accessibilitySpeechSpellOut = Self(rawValue: "UIAccessibilitySpeechAttributeSpellOut")
    public nonisolated static let accessibilityTextHeadingLevel = Self(rawValue: "UIAccessibilityTextAttributeHeadingLevel"), accessibilityTextCustom = Self(rawValue: "UIAccessibilityTextAttributeCustom"), accessibilityTextualContext = Self(rawValue: "UIAccessibilityTextAttributeContext"), UIAccessibilityTextAttributeContext = accessibilityTextualContext
}

@_foreign public nonisolated struct UIAccessibilityTextualContext: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ raw: String) { rawValue = raw }; public static let wordProcessing = Self(rawValue: "UIAccessibilityTextualContextWordProcessing"), narrative = Self(rawValue: "UIAccessibilityTextualContextNarrative"), messaging = Self(rawValue: "UIAccessibilityTextualContextMessaging"), spreadsheet = Self(rawValue: "UIAccessibilityTextualContextSpreadsheet"), fileSystem = Self(rawValue: "UIAccessibilityTextualContextFileSystem"), sourceCode = Self(rawValue: "UIAccessibilityTextualContextSourceCode"), console = Self(rawValue: "UIAccessibilityTextualContextConsole") }
/// Read line by line, as a page of a book.
public protocol UIAccessibilityReadingContent { func accessibilityLineNumber(for p: CGPoint) -> Int; func accessibilityContent(forLineNumber: Int) -> String?; func accessibilityFrame(forLineNumber: Int) -> CGRect; func accessibilityPageContent() -> String?; func accessibilityAttributedContent(forLineNumber: Int) -> NSAttributedString?; func accessibilityAttributedPageContent() -> NSAttributedString? }
extension UIAccessibilityReadingContent { public func accessibilityAttributedContent(forLineNumber n: Int) -> NSAttributedString? { accessibilityContent(forLineNumber: n).map { NSAttributedString(string: $0) } }; public func accessibilityAttributedPageContent() -> NSAttributedString? { accessibilityPageContent().map { NSAttributedString(string: $0) } } }
extension UIColor {
    /// What somebody who hears the screen is told of it, by its hue and how light and how grey it is.
    public var accessibilityName: String {
        var (r, g, b, a) = (CGFloat.zero, CGFloat.zero, CGFloat.zero, CGFloat.zero)
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return _color(r, g, b, a)
    }
}
extension UIAccessibility { @_foreign("UIAccessibilityDirectTouchOptions") public nonisolated struct DirectTouchOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let silentOnTouch = Self(rawValue: 1), requiresActivation = Self(rawValue: 2) } }
