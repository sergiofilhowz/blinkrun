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
    var kind = Word<UIAccessibilityContainerType>(), language = Word<String>(), spoken = Word<[NSAttributedString]>(), context = Word<UIAccessibilityTextualContext>(), style = Word<UIAccessibilityNavigationStyle>(), opened = Word<UIAccessibility.ExpandedStatus>()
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
    @MainActor public var isAccessibilityElement: Bool { get { if let heard { return heard.isAccessibilityElement }; return Told.of(self)?.isRead.now ?? (self is UIBarButtonItem) } set { if let heard { heard.isAccessibilityElement = newValue } else { Told.say(self) { $0.isRead.said = newValue } } } }
    @MainActor public var accessibilityLabel: String? { get { if let heard { return heard.accessibilityLabel }; if let i = self as? UIBarItem { return i.accessibilityLabel }; return Told.of(self)?.label.now?.string } set { if let heard { heard.accessibilityLabel = newValue } else if let i = self as? UIBarItem { i.accessibilityLabel = newValue } else { Told.say(self) { $0.label.said = newValue?.spoken } } } }
    @MainActor public var accessibilityAttributedLabel: NSAttributedString? { get { if let heard { return heard.accessibilityAttributedLabel }; return Told.of(self)?.label.now } set { if let heard { heard.accessibilityAttributedLabel = newValue } else { Told.say(self) { $0.label.said = newValue } } } }
    @MainActor public var accessibilityHint: String? { get { if let heard { return heard.accessibilityHint }; if let i = self as? UIBarItem { return i.accessibilityHint }; return Told.of(self)?.hint.now?.string } set { if let heard { heard.accessibilityHint = newValue } else if let i = self as? UIBarItem { i.accessibilityHint = newValue } else { Told.say(self) { $0.hint.said = newValue?.spoken } } } }
    @MainActor public var accessibilityAttributedHint: NSAttributedString? { get { if let heard { return heard.accessibilityAttributedHint }; return Told.of(self)?.hint.now } set { if let heard { heard.accessibilityAttributedHint = newValue } else { Told.say(self) { $0.hint.said = newValue } } } }
    @MainActor public var accessibilityValue: String? { get { if let heard { return heard.accessibilityValue }; if let i = self as? UIBarItem { return i.accessibilityValue }; return Told.of(self)?.value.now?.string } set { if let heard { heard.accessibilityValue = newValue } else if let i = self as? UIBarItem { i.accessibilityValue = newValue } else { Told.say(self) { $0.value.said = newValue?.spoken } } } }
    @MainActor public var accessibilityAttributedValue: NSAttributedString? { get { if let heard { return heard.accessibilityAttributedValue }; return Told.of(self)?.value.now } set { if let heard { heard.accessibilityAttributedValue = newValue } else { Told.say(self) { $0.value.said = newValue } } } }
    @MainActor public var accessibilityIdentifier: String? { heard?.accessibilityIdentifier }
    @MainActor public var accessibilityTraits: UIAccessibilityTraits { get { if let heard { return heard.accessibilityTraits }; return (Told.of(self)?.traits.now ?? []).union(self is UIBarButtonItem ? .button : []) } set { if let heard { heard.accessibilityTraits = newValue } else { Told.say(self) { $0.traits.said = newValue } } } }
    @MainActor public var accessibilityFrame: CGRect { get { if let heard { return heard.accessibilityFrame }; return Told.of(self)?.frame.now ?? .zero } set { if let heard { heard.accessibilityFrame = newValue } else { Told.say(self) { $0.frame.said = newValue } } } }
    @MainActor public var accessibilityActivationPoint: CGPoint { get { if let heard { return heard.accessibilityActivationPoint }; return Told.of(self)?.point.now ?? .zero } set { if let heard { heard.accessibilityActivationPoint = newValue } else { Told.say(self) { $0.point.said = newValue } } } }
    @MainActor public var accessibilityPath: UIBezierPath? { get { if let heard { return heard.accessibilityPath }; return Told.of(self)?.path.now } set { if let heard { heard.accessibilityPath = newValue } else { Told.say(self) { $0.path.said = newValue } } } }
    @MainActor public var accessibilityElements: [Any]? { get { if let heard { return heard.accessibilityElements }; return Told.of(self)?.elements.now } set { if let heard { heard.accessibilityElements = newValue } else { Told.say(self) { $0.elements.said = newValue } } } }
    @MainActor public var accessibilityHeaderElements: [Any]? { get { if let heard { return heard.accessibilityHeaderElements }; return Told.of(self)?.heads.now } set { if let heard { heard.accessibilityHeaderElements = newValue } else { Told.say(self) { $0.heads.said = newValue } } } }
    @MainActor public var automationElements: [Any]? { get { if let heard { return heard.automationElements }; return Told.of(self)?.tested.now } set { if let heard { heard.automationElements = newValue } else { Told.say(self) { $0.tested.said = newValue } } } }
    @MainActor public var accessibilityElementsHidden: Bool { get { if let heard { return heard.accessibilityElementsHidden }; return Told.of(self)?.isHidden.now ?? false } set { if let heard { heard.accessibilityElementsHidden = newValue } else { Told.say(self) { $0.isHidden.said = newValue } } } }
    @MainActor public var accessibilityViewIsModal: Bool { get { if let heard { return heard.accessibilityViewIsModal }; return Told.of(self)?.isModal.now ?? false } set { if let heard { heard.accessibilityViewIsModal = newValue } else { Told.say(self) { $0.isModal.said = newValue } } } }
    @MainActor public var shouldGroupAccessibilityChildren: Bool { get { if let heard { return heard.shouldGroupAccessibilityChildren }; return Told.of(self)?.isGroup.now ?? false } set { if let heard { heard.shouldGroupAccessibilityChildren = newValue } else { Told.say(self) { $0.isGroup.said = newValue } } } }
    @MainActor public var accessibilityRespondsToUserInteraction: Bool { get { if let heard { return heard.accessibilityRespondsToUserInteraction }; return Told.of(self)?.answers.now ?? true } set { if let heard { heard.accessibilityRespondsToUserInteraction = newValue } else { Told.say(self) { $0.answers.said = newValue } } } }
    @MainActor public var accessibilityContainerType: UIAccessibilityContainerType { get { if let heard { return heard.accessibilityContainerType }; return Told.of(self)?.kind.now ?? .none } set { if let heard { heard.accessibilityContainerType = newValue } else { Told.say(self) { $0.kind.said = newValue } } } }
    @MainActor public var accessibilityNavigationStyle: UIAccessibilityNavigationStyle { get { if let heard { return heard.accessibilityNavigationStyle }; return Told.of(self)?.style.now ?? .automatic } set { if let heard { heard.accessibilityNavigationStyle = newValue } else { Told.say(self) { $0.style.said = newValue } } } }
    @MainActor public var accessibilityExpandedStatus: UIAccessibility.ExpandedStatus { get { if let heard { return heard.accessibilityExpandedStatus }; return Told.of(self)?.opened.now ?? .unsupported } set { if let heard { heard.accessibilityExpandedStatus = newValue } else { Told.say(self) { $0.opened.said = newValue } } } }
    @MainActor public var accessibilityLanguage: String? { get { if let heard { return heard.accessibilityLanguage }; return Told.of(self)?.language.now } set { if let heard { heard.accessibilityLanguage = newValue } else { Told.say(self) { $0.language.said = newValue } } } }
    @MainActor public var accessibilityTextualContext: UIAccessibilityTextualContext? { get { if let heard { return heard.accessibilityTextualContext }; return Told.of(self)?.context.now } set { if let heard { heard.accessibilityTextualContext = newValue } else { Told.say(self) { $0.context.said = newValue } } } }
    @MainActor public var accessibilityCustomActions: [UIAccessibilityCustomAction]? { get { if let heard { return heard.accessibilityCustomActions }; return Told.of(self)?.actions.now } set { if let heard { heard.accessibilityCustomActions = newValue } else { Told.say(self) { $0.actions.said = newValue } } } }
    @MainActor public var accessibilityCustomRotors: [UIAccessibilityCustomRotor]? { get { if let heard { return heard.accessibilityCustomRotors }; return Told.of(self)?.rotors.now } set { if let heard { heard.accessibilityCustomRotors = newValue } else { Told.say(self) { $0.rotors.said = newValue } } } }
    @MainActor public var accessibilityAttributedUserInputLabels: [NSAttributedString]! { get { if let heard { return heard.accessibilityAttributedUserInputLabels }; return Told.of(self)?.spoken.now } set { if let heard { heard.accessibilityAttributedUserInputLabels = newValue } else { Told.say(self) { $0.spoken.said = newValue } } } }
    @MainActor public var accessibilityUserInputLabels: [String]! { get { if let heard { return heard.accessibilityUserInputLabels }; return Told.of(self)?.spoken.now?.map(\.string) } set { if let heard { heard.accessibilityUserInputLabels = newValue } else { Told.say(self) { $0.spoken.said = newValue?.map(\.spoken) } } } }
    @MainActor public func accessibilityElementCount() -> Int { heard?.accessibilityElementCount() ?? 0 }
    @MainActor public func accessibilityElement(at i: Int) -> Any? { heard?.accessibilityElement(at: i) }
    @MainActor public func index(ofAccessibilityElement e: Any) -> Int { heard?.index(ofAccessibilityElement: e) ?? NSNotFound }
    @MainActor @discardableResult public func accessibilityActivate() -> Bool { heard?.accessibilityActivate() ?? false }
    @MainActor public func accessibilityIncrement() { heard?.accessibilityIncrement() }
    @MainActor public func accessibilityDecrement() { heard?.accessibilityDecrement() }
    @MainActor @discardableResult public func accessibilityScroll(_ way: UIAccessibilityScrollDirection) -> Bool { heard?.accessibilityScroll(way) ?? false }
    @MainActor @discardableResult public func accessibilityPerformEscape() -> Bool { heard?.accessibilityPerformEscape() ?? false }
    @MainActor public func accessibilityElementDidBecomeFocused() { heard?.accessibilityElementDidBecomeFocused() }
    @MainActor public func accessibilityElementIsFocused() -> Bool { heard?.accessibilityElementIsFocused() ?? false }
}

@MainActor @preconcurrency open class UIAccessibilityElement: UIResponder, UIAccessibilityIdentification {
    open weak var accessibilityContainer: AnyObject?
    open var accessibilityFrameInContainerSpace = CGRect.zero
    public init(accessibilityContainer: Any) { self.accessibilityContainer = accessibilityContainer as AnyObject; super.init(); isAccessibilityElement = true }
    private var given: CGRect?
    open override var accessibilityFrame: CGRect {
        get { given ?? (accessibilityContainer as? UIView).flatMap { v in v.window.map { _ in v.convert(accessibilityFrameInContainerSpace, to: UIScreen.main.coordinateSpace) } } ?? accessibilityFrameInContainerSpace }
        set { given = newValue }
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
    @_foreign("UIAccessibilityNotifications") public nonisolated struct Notification: Hashable, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let screenChanged = Self(rawValue: 1000), layoutChanged = Self(rawValue: 1001), announcement = Self(rawValue: 1008), pageScrolled = Self(rawValue: 1009), pauseAssistiveTechnology = Self(rawValue: 1010), resumeAssistiveTechnology = Self(rawValue: 1011)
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
    public nonisolated static let voiceOverStatusDidChangeNotification = Foundation.Notification.Name("UIAccessibilityVoiceOverStatusDidChangeNotification"), reduceMotionStatusDidChangeNotification = Foundation.Notification.Name("UIAccessibilityReduceMotionStatusDidChangeNotification")
    public nonisolated static let elementFocusedNotification = Foundation.Notification.Name("UIAccessibilityElementFocusedNotification"), announcementDidFinishNotification = Foundation.Notification.Name("UIAccessibilityAnnouncementDidFinishNotification"), boldTextStatusDidChangeNotification = Foundation.Notification.Name("UIAccessibilityBoldTextStatusDidChangeNotification")
    public nonisolated static let focusedElementUserInfoKey = "UIAccessibilityFocusedElementKey", unfocusedElementUserInfoKey = "UIAccessibilityUnfocusedElementKey", assistiveTechnologyUserInfoKey = "UIAccessibilityAssistiveTechnologyKey", announcementStringValueUserInfoKey = "UIAccessibilityAnnouncementKeyStringValue", announcementWasSuccessfulUserInfoKey = "UIAccessibilityAnnouncementKeyWasSuccessful"
}
extension NSAttributedString.Key {
    public nonisolated static let accessibilitySpeechQueueAnnouncement = Self(rawValue: "UIAccessibilitySpeechAttributeQueueAnnouncement"), accessibilitySpeechLanguage = Self(rawValue: "UIAccessibilitySpeechAttributeLanguage"), accessibilitySpeechPunctuation = Self(rawValue: "UIAccessibilitySpeechAttributePunctuation"), accessibilitySpeechAnnouncementPriority = Self(rawValue: "UIAccessibilitySpeechAttributeAnnouncementPriority")
    public nonisolated static let accessibilitySpeechPitch = Self(rawValue: "UIAccessibilitySpeechAttributePitch"), accessibilitySpeechIPANotation = Self(rawValue: "UIAccessibilitySpeechAttributeIPANotation"), accessibilitySpeechSpellOut = Self(rawValue: "UIAccessibilitySpeechAttributeSpellOut")
    public nonisolated static let accessibilityTextHeadingLevel = Self(rawValue: "UIAccessibilityTextAttributeHeadingLevel"), accessibilityTextCustom = Self(rawValue: "UIAccessibilityTextAttributeCustom"), accessibilityTextualContext = Self(rawValue: "UIAccessibilityTextAttributeContext")
}

@_foreign public nonisolated struct UIAccessibilityTextualContext: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ raw: String) { rawValue = raw }; public static let wordProcessing = Self(rawValue: "wordProcessing"), narrative = Self(rawValue: "narrative"), messaging = Self(rawValue: "messaging"), spreadsheet = Self(rawValue: "spreadsheet"), fileSystem = Self(rawValue: "fileSystem"), sourceCode = Self(rawValue: "sourceCode"), console = Self(rawValue: "console") }
/// Read line by line, as a page of a book.
public protocol UIAccessibilityReadingContent { func accessibilityLineNumber(for p: CGPoint) -> Int; func accessibilityContent(forLineNumber: Int) -> String?; func accessibilityFrame(forLineNumber: Int) -> CGRect; func accessibilityPageContent() -> String?; func accessibilityAttributedContent(forLineNumber: Int) -> NSAttributedString?; func accessibilityAttributedPageContent() -> NSAttributedString? }
extension UIAccessibilityReadingContent { public func accessibilityAttributedContent(forLineNumber n: Int) -> NSAttributedString? { accessibilityContent(forLineNumber: n).map { NSAttributedString(string: $0) } }; public func accessibilityAttributedPageContent() -> NSAttributedString? { accessibilityPageContent().map { NSAttributedString(string: $0) } } }
extension UIColor {
    /// What somebody who hears the screen is told of it, by its hue and how light and how grey it is.
    public var accessibilityName: String {
        var (h, s, b, a) = (CGFloat.zero, CGFloat.zero, CGFloat.zero, CGFloat.zero)
        getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        if a == 0 { return String(system: "transparent") }
        // How light it looks, over black: what Apple's says changes at whole parts of it, and at whole degrees of the hue.
        var (r, g, u) = (CGFloat.zero, CGFloat.zero, CGFloat.zero)
        getRed(&r, green: &g, blue: &u, alpha: &a)
        let light = (0.2126 * r + 0.7152 * g + 0.0722 * u) * a + 1e-9
        if light < 0.01 { return String(system: "black") }
        if light > 0.9900001 { return String(system: "white") }
        let shade = light < 0.1 ? "very dark " : light < 0.35 ? "dark " : light >= 0.9 ? "very light " : light > 0.8001 ? "light " : ""
        if s <= 0.0501 { return String(system: shade + "gray") }
        let much = s <= 0.2001 ? "pastel " : s < 0.8999 || light < 0.6 ? "" : light < 0.7 ? "bright " : "vibrant "
        let names: [(CGFloat, String)] = [(10, "red"), (15, "vermilion"), (20, "red orange"), (39, light < 0.54 ? "brown" : "orange"), (43, "yellow orange"), (55, "amber"), (62, "yellow"), (70, "chartreuse"), (87, "yellow green"), (136, "green"), (154, "spring green"), (168, "blue green"), (180, "cyan"), (203, "teal"), (219, "azure"), (240, "blue"), (264, "indigo"), (288, "purple"), (309, "magenta"), (325, "pink magenta"), (330, "magenta pink"), (335, "pink"), (339, "red pink"), (344, "crimson")]
        return String(system: shade + much + (names.first { h * 360 < $0.0 + 0.5 }?.1 ?? "red"))
    }
}
extension UIAccessibility { @_foreign("UIAccessibilityDirectTouchOptions") public nonisolated struct DirectTouchOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let silentOnTouch = Self(rawValue: 1), requiresActivation = Self(rawValue: 2) } }
