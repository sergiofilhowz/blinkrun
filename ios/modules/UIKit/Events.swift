import CoreGraphics

@_foreign public nonisolated struct UIKeyModifierFlags: OptionSet, Sendable, Hashable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let alphaShift = Self(rawValue: 1 << 16), shift = Self(rawValue: 1 << 17), control = Self(rawValue: 1 << 18), alternate = Self(rawValue: 1 << 19), command = Self(rawValue: 1 << 20), numericPad = Self(rawValue: 1 << 21)
}

/// A key by its place, as USB numbers them.
@_foreign public nonisolated struct UIKeyboardHIDUsage: RawRepresentable, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    private init(_ n: Int) { rawValue = n }
    public static let keyboardA = Self(4), keyboardB = Self(5), keyboardC = Self(6), keyboardD = Self(7), keyboardE = Self(8), keyboardF = Self(9), keyboardG = Self(10), keyboardH = Self(11), keyboardI = Self(12), keyboardJ = Self(13), keyboardK = Self(14), keyboardL = Self(15), keyboardM = Self(16)
    public static let keyboardN = Self(17), keyboardO = Self(18), keyboardP = Self(19), keyboardQ = Self(20), keyboardR = Self(21), keyboardS = Self(22), keyboardT = Self(23), keyboardU = Self(24), keyboardV = Self(25), keyboardW = Self(26), keyboardX = Self(27), keyboardY = Self(28), keyboardZ = Self(29)
    public static let keyboard1 = Self(30), keyboard2 = Self(31), keyboard3 = Self(32), keyboard4 = Self(33), keyboard5 = Self(34), keyboard6 = Self(35), keyboard7 = Self(36), keyboard8 = Self(37), keyboard9 = Self(38), keyboard0 = Self(39)
    public static let keyboardReturnOrEnter = Self(40), keyboardEscape = Self(41), keyboardDeleteOrBackspace = Self(42), keyboardTab = Self(43), keyboardSpacebar = Self(44), keyboardHyphen = Self(45), keyboardEqualSign = Self(46), keyboardOpenBracket = Self(47), keyboardCloseBracket = Self(48), keyboardBackslash = Self(49), keyboardNonUSPound = Self(50)
    public static let keyboardSemicolon = Self(51), keyboardQuote = Self(52), keyboardGraveAccentAndTilde = Self(53), keyboardComma = Self(54), keyboardPeriod = Self(55), keyboardSlash = Self(56), keyboardCapsLock = Self(57)
    public static let keyboardF1 = Self(58), keyboardF2 = Self(59), keyboardF3 = Self(60), keyboardF4 = Self(61), keyboardF5 = Self(62), keyboardF6 = Self(63), keyboardF7 = Self(64), keyboardF8 = Self(65), keyboardF9 = Self(66), keyboardF10 = Self(67), keyboardF11 = Self(68), keyboardF12 = Self(69)
    public static let keyboardErrorRollOver = Self(1), keyboardPOSTFail = Self(2), keyboardErrorUndefined = Self(3), keyboardAlternateErase = Self(153), keyboardSysReqOrAttention = Self(154), keyboardCancel = Self(155), keyboardClear = Self(156), keyboardPrior = Self(157)
    public static let keyboardReturn = Self(158), keyboardSeparator = Self(159), keyboardOut = Self(160), keyboardOper = Self(161), keyboardClearOrAgain = Self(162), keyboardCrSelOrProps = Self(163), keyboardExSel = Self(164), keyboard_Reserved = Self(65535)
    public static let keyboardInternational6 = Self(140), keyboardInternational7 = Self(141), keyboardInternational8 = Self(142), keyboardInternational9 = Self(143), keyboardLANG6 = Self(149), keyboardLANG7 = Self(150), keyboardLANG8 = Self(151), keyboardLANG9 = Self(152)
    /// The same keys by what is on them
    public static let keyboardHangul = Self(144), keyboardKanaSwitch = Self(144), keyboardHanja = Self(145), keyboardAlphanumericSwitch = Self(145), keyboardKatakana = Self(146), keyboardHiragana = Self(147), keyboardZenkakuHankakuKanji = Self(148)
    public static let keyboardInsert = Self(73), keyboardHome = Self(74), keyboardPageUp = Self(75), keyboardDeleteForward = Self(76), keyboardEnd = Self(77), keyboardPageDown = Self(78), keyboardRightArrow = Self(79), keyboardLeftArrow = Self(80), keyboardDownArrow = Self(81), keyboardUpArrow = Self(82)
    public static let keypadNumLock = Self(83), keypadSlash = Self(84), keypadAsterisk = Self(85), keypadHyphen = Self(86), keypadPlus = Self(87), keypadEnter = Self(88), keypad1 = Self(89), keypad2 = Self(90), keypad3 = Self(91), keypad4 = Self(92), keypad5 = Self(93), keypad6 = Self(94), keypad7 = Self(95), keypad8 = Self(96), keypad9 = Self(97), keypad0 = Self(98), keypadPeriod = Self(99)
    public static let keyboardPrintScreen = Self(70), keyboardScrollLock = Self(71), keyboardPause = Self(72), keyboardApplication = Self(101), keyboardPower = Self(102), keypadEqualSign = Self(103), keyboardF13 = Self(104), keyboardF14 = Self(105), keyboardF15 = Self(106), keyboardF16 = Self(107), keyboardF17 = Self(108), keyboardF18 = Self(109), keyboardF19 = Self(110), keyboardF20 = Self(111), keyboardF21 = Self(112), keyboardF22 = Self(113), keyboardF23 = Self(114), keyboardF24 = Self(115)
    public static let keyboardExecute = Self(116), keyboardHelp = Self(117), keyboardMenu = Self(118), keyboardSelect = Self(119), keyboardStop = Self(120), keyboardAgain = Self(121), keyboardUndo = Self(122), keyboardCut = Self(123), keyboardCopy = Self(124), keyboardPaste = Self(125), keyboardFind = Self(126), keyboardMute = Self(127), keyboardVolumeUp = Self(128), keyboardVolumeDown = Self(129), keyboardLockingCapsLock = Self(130), keyboardLockingNumLock = Self(131), keyboardLockingScrollLock = Self(132), keypadComma = Self(133), keypadEqualSignAS400 = Self(134)
    public static let keyboardInternational1 = Self(135), keyboardInternational2 = Self(136), keyboardInternational3 = Self(137), keyboardInternational4 = Self(138), keyboardInternational5 = Self(139), keyboardLANG1 = Self(144), keyboardLANG2 = Self(145), keyboardLANG3 = Self(146), keyboardLANG4 = Self(147), keyboardLANG5 = Self(148)
    public static let keyboardNonUSBackslash = Self(100), keyboardLeftControl = Self(224), keyboardLeftShift = Self(225), keyboardLeftAlt = Self(226), keyboardLeftGUI = Self(227), keyboardRightControl = Self(228), keyboardRightShift = Self(229), keyboardRightAlt = Self(230), keyboardRightGUI = Self(231)
}

@MainActor @preconcurrency open class UIKey: NSObject {
    public required init?(coder: NSCoder) { unready("a key out of an archive") }
    private let own: (code: UIKeyboardHIDUsage, letters: String, plain: String, held: UIKeyModifierFlags)
    public init(keyCode: UIKeyboardHIDUsage, characters: String, charactersIgnoringModifiers: String, modifierFlags: UIKeyModifierFlags) { own = (keyCode, characters, charactersIgnoringModifiers, modifierFlags) }
    @MainActor public override convenience init() { self.init(keyCode: UIKeyboardHIDUsage(rawValue: 0), characters: "", charactersIgnoringModifiers: "", modifierFlags: []) }
    open var keyCode: UIKeyboardHIDUsage { own.code }
    open var characters: String { own.letters }
    open var charactersIgnoringModifiers: String { own.plain }
    open var modifierFlags: UIKeyModifierFlags { own.held }
}

@MainActor @preconcurrency open class UIEvent: NSObject {
    @_foreign("UIEventType") public enum EventType: Int, Sendable { case touches, motion, remoteControl, presses, scroll = 10, hover, transform = 14 }
    @_foreign("UIEventSubtype") public enum EventSubtype: Int, Sendable { case none, motionShake, remoteControlPlay = 100, remoteControlPause, remoteControlStop, remoteControlTogglePlayPause, remoteControlNextTrack, remoteControlPreviousTrack
        case remoteControlBeginSeekingBackward, remoteControlEndSeekingBackward, remoteControlBeginSeekingForward, remoteControlEndSeekingForward }
    @_foreign public struct ButtonMask: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let primary = Self(rawValue: 1), secondary = Self(rawValue: 2); public static func button(_ n: Int) -> Self { Self(rawValue: 1 << (n - 1)) } }
    var touches: Set<UITouch> = [], at = ProcessInfo.processInfo.systemUptime, held: UIKeyModifierFlags = [], buttons: ButtonMask = []
    @MainActor public override init() { super.init() }
    open var type: EventType { .touches }
    open var subtype: EventSubtype { .none }
    open var timestamp: TimeInterval { at }
    open var modifierFlags: UIKeyModifierFlags { held }
    open var buttonMask: ButtonMask { buttons }
    open var allTouches: Set<UITouch>? { touches }
    open func touches(for view: UIView) -> Set<UITouch>? { touches.filter { $0.view === view } }
    open func touches(for window: UIWindow) -> Set<UITouch>? { touches.filter { $0.window === window } }
    open func touches(for gesture: UIGestureRecognizer) -> Set<UITouch>? { touches.filter { $0.gestureRecognizers?.contains(gesture) ?? false } }
    open func coalescedTouches(for touch: UITouch) -> [UITouch]? { [touch] }
    open func predictedTouches(for touch: UITouch) -> [UITouch]? { [] }
}

@MainActor @preconcurrency open class UITouch: NSObject {
    @_foreign public enum Phase: Int, Sendable { case began, moved, stationary, ended, cancelled, regionEntered, regionMoved, regionExited }
    @_foreign("UITouchType") public enum TouchType: Int, Sendable { case direct, indirect, pencil, indirectPointer }
    var now = CGPoint.zero, before = CGPoint.zero, step = Phase.began, kind = TouchType.direct, taps = 1, time = ProcessInfo.processInfo.systemUptime, order = 0
    public internal(set) weak var on: UIView?
    /// The one that landed first is first.
    @_spi(Modules) public var _order: Int { order }
    var hears: [UIGestureRecognizer] = []
    /// The view that has heard of it and still has it
    weak var told: UIView?
    @MainActor public override init() { super.init() }
    open var phase: Phase { step }
    open var type: TouchType { kind }
    open var tapCount: Int { taps }
    open var timestamp: TimeInterval { time }
    open var view: UIView? { on }
    open var window: UIWindow? { on?.window }
    open var gestureRecognizers: [UIGestureRecognizer]? { hears }
    open var majorRadius: CGFloat { phase == .ended || phase == .cancelled ? 0 : 23.598 }
    open var force: CGFloat { 0 }
    open var maximumPossibleForce: CGFloat { 0 }
    open func location(in view: UIView?) -> CGPoint { view.map { $0.convert(now, from: nil) } ?? now }
    open func previousLocation(in view: UIView?) -> CGPoint { view.map { $0.convert(before, from: nil) } ?? before }
    open func preciseLocation(in view: UIView?) -> CGPoint { location(in: view) }
    open func precisePreviousLocation(in view: UIView?) -> CGPoint { previousLocation(in: view) }

    /// What a pencil has: a finger stands straight up, and nothing of it is a guess that is told better later.
    @_foreign("UITouchProperties") public nonisolated struct Properties: OptionSet, Sendable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let force = Self(rawValue: 1), azimuth = Self(rawValue: 2), altitude = Self(rawValue: 4), location = Self(rawValue: 8), roll = Self(rawValue: 16)
    }
    open var estimatedProperties: Properties { [] }
    open var estimatedPropertiesExpectingUpdates: Properties { [] }
    open var estimationUpdateIndex: NSNumber? { nil }
    open var altitudeAngle: CGFloat { .pi / 2 }
    open func azimuthAngle(in view: UIView?) -> CGFloat { 0 }
    open func azimuthUnitVector(in view: UIView?) -> CGVector { .zero }
    open var rollAngle: CGFloat { 0 }
    open var majorRadiusTolerance: CGFloat { 0 }
}

@MainActor @preconcurrency open class UIPress: NSObject {
    @_foreign public enum Phase: Int, Sendable { case began, changed, stationary, ended, cancelled }
    @_foreign("UIPressType") public enum PressType: Int, Sendable { case upArrow, downArrow, leftArrow, rightArrow, select, menu, playPause, pageUp = 30, pageDown, tvRemoteOneTwoThree, tvRemoteFourColors }
    var step = Phase.began, own: UIKey?, time = ProcessInfo.processInfo.systemUptime
    @MainActor public override init() { super.init() }
    open var key: UIKey? { own }
    open var phase: Phase { step }
    open var type: PressType { .select }
    open var timestamp: TimeInterval { time }
    /// Who was the first to hear of it
    weak var at: UIResponder?
    open var responder: UIResponder? { at }
    open var window: UIWindow? { at.flatMap { sequence(first: $0, next: \.next).lazy.compactMap { ($0 as? UIView)?.window ?? $0 as? UIWindow }.first } }
    open var force: CGFloat { 0 }
    /// Nothing here knows a key by a gesture.
    open var gestureRecognizers: [UIGestureRecognizer]? { nil }
}
@MainActor @preconcurrency open class UIPressesEvent: UIEvent {
    var presses: Set<UIPress> = [], left: Set<UIPress> = []
    open override var type: EventType { .presses }
    open var allPresses: Set<UIPress> { presses }
    open func presses(for gesture: UIGestureRecognizer) -> Set<UIPress> { presses.filter { $0.gestureRecognizers?.contains(gesture) == true } }
}

@MainActor @preconcurrency open class UIResponder: NSObject, UIPasteConfigurationSupporting {
    @MainActor public override init() { super.init() }
    open var next: UIResponder? { nil }
    open var canBecomeFirstResponder: Bool { false }
    open var canResignFirstResponder: Bool { true }
    /// Who has the keyboard, in each window.
    var windowOfResponder: UIWindow? { sequence(first: self) { $0.next }.lazy.compactMap { $0 as? UIWindow }.first(where: { _ in true }) }
    open var isFirstResponder: Bool { windowOfResponder?.first === self }
    @discardableResult open func becomeFirstResponder() -> Bool {
        guard !isFirstResponder else { return true }
        guard canBecomeFirstResponder, let window = windowOfResponder else { return false }
        Keyboard.moves += 1
        defer { Keyboard.moves -= 1 }
        if let was = window.first { guard was.canResignFirstResponder, was.resignFirstResponder() else { return false } }
        window.first = self
        return true
    }
    /// Who doesn't have it has none to give.
    @discardableResult open func resignFirstResponder() -> Bool {
        guard isFirstResponder else { return false }
        guard canResignFirstResponder else { return false }
        if let w = windowOfResponder { Keyboard.left(by: self) { w.first = nil } }
        return true
    }
    open var inputView: UIView? { nil }
    open var inputAccessoryView: UIView? { nil }
    open var inputViewController: UIInputViewController? { nil }
    open var inputAccessoryViewController: UIInputViewController? { nil }
    open var textInputMode: UITextInputMode? { .now }
    open var textInputContextIdentifier: String? { nil }
    /// There is one keyboard here, so nothing is kept for it.
    open class func clearTextInputContextIdentifier(_ i: String) {}
    open func reloadInputViews() { if isFirstResponder { Keyboard.update(again: true) } }

    @objc(touchesBegan:withEvent:) open func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { next?.touchesBegan(touches, with: event) }
    @objc(touchesMoved:withEvent:) open func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { next?.touchesMoved(touches, with: event) }
    @objc(touchesEnded:withEvent:) open func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { next?.touchesEnded(touches, with: event) }
    @objc(touchesCancelled:withEvent:) open func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { next?.touchesCancelled(touches, with: event) }
    open func touchesEstimatedPropertiesUpdated(_ touches: Set<UITouch>) { next?.touchesEstimatedPropertiesUpdated(touches) }
    open func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) { if let next { next.pressesBegan(presses, with: event) } else { event?.left = presses } }
    open func pressesChanged(_ presses: Set<UIPress>, with event: UIPressesEvent?) { next?.pressesChanged(presses, with: event) }
    open func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) { next?.pressesEnded(presses, with: event) }
    open func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) { next?.pressesCancelled(presses, with: event) }
    open func motionBegan(_ motion: UIEvent.EventSubtype, with event: UIEvent?) { next?.motionBegan(motion, with: event) }
    @objc(motionEnded:withEvent:) open func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) { next?.motionEnded(motion, with: event) }
    open func motionCancelled(_ motion: UIEvent.EventSubtype, with event: UIEvent?) { next?.motionCancelled(motion, with: event) }
    open func remoteControlReceived(with event: UIEvent?) { next?.remoteControlReceived(with: event) }
    /// Who fills in an element of a menu that is made by whoever has the focus
    open func provider(for deferredElement: UIDeferredMenuElement) -> UIDeferredMenuElement.Provider? { nil }

    open var keyCommands: [UIKeyCommand]? { nil }
    open var undoManager: UndoManager? { next?.undoManager }
    open var editingInteractionConfiguration: UIEditingInteractionConfiguration { .default }
    @_spi(Modules) public static let edits: Set<String> = ["cut:", "copy:", "paste:", "pasteAndMatchStyle:", "select:", "selectAll:", "delete:", "toggleBoldface:", "toggleItalics:", "toggleUnderline:", "pasteAndGo:", "pasteAndSearch:", "increaseSize:", "decreaseSize:", "makeTextWritingDirectionLeftToRight:", "makeTextWritingDirectionRightToLeft:", "find:", "findAndReplace:", "findNext:", "findPrevious:", "useSelectionForFind:", "duplicate:", "move:", "rename:", "export:", "print:", "alignCenter:", "alignJustified:", "alignLeft:", "alignRight:", "newFromPasteboard:", "performClose:", "toggleInspector:", "toggleSidebar:"]
    /// Those that Apple writes for all, though hardly anybody does them, and those that every view knows
    private static let common: Set<String> = ["showWritingTools:", "captureTextFromCamera:"], finds: Set<String> = ["find:", "findAndReplace:", "findNext:", "findPrevious:"]
    /// Whether this one takes the action itself: any that its class declares, and the standard ones only if another class than this has them.
    open func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        // A view finds only with what finds in it, whatever else is written for that.
        if let v = self as? UIView, UIResponder.finds.contains(action.name) { return v.interactions.contains { $0 is UIFindInteraction } }
        if let o = MenuMaker.offers, o.who === self, o.what.contains(action.name) { return true }
        guard let has = action._holder(in: self) else { return false }
        return has != UIResponder.self || !UIResponder.edits.contains(action.name) && !UIResponder.common.contains(action.name)
    }
    /// Apple declares those here and writes none of them.
    open override func responds(to s: Selector!) -> Bool { s != nil && UIResponder.edits.contains(s.name) && !(self is UIView && UIResponder.finds.contains(s.name)) && s._holder(in: self) == UIResponder.self ? false : super.responds(to: s) }
    open func target(forAction action: Selector, withSender sender: Any?) -> Any? { canPerformAction(action, withSender: sender) ? self : after?.target(forAction: action, withSender: sender) }
    /// Who is asked after it: not the screen under this one, if that doesn't want what others over it leave.
    private var after: UIResponder? { if let c = self as? UIViewController, let under = next as? UIViewController, c.parent !== under, !under.performsActionsWhilePresentingModally { under.next } else { next } }
    open func cut(_ sender: Any?) {}
    open func copy(_ sender: Any?) {}
    open func paste(_ sender: Any?) {}
    open func pasteAndMatchStyle(_ sender: Any?) {}
    /// What can be pasted into it and dropped on it, if the app says so
    open var pasteConfiguration: UIPasteConfiguration?
    open func canPaste(_ all: [NSItemProvider]) -> Bool { let ids = pasteConfiguration?.acceptableTypeIdentifiers ?? []; return all.contains { p in ids.contains { p.hasItemConformingToTypeIdentifier($0) } } }
    open func paste(itemProviders all: [NSItemProvider]) {}
    /// What it has to share: who has nothing says nothing.
    open var activityItemsConfiguration: (any UIActivityItemsConfigurationReading)? { get { shares } set { shares = newValue } }
    private lazy var shares: (any UIActivityItemsConfigurationReading)? = nil
    /// Words that the camera sees: here it sees none.
    open func captureTextFromCamera(_ sender: Any?) { unready("text from the camera") }
    open func select(_ sender: Any?) {}
    open func selectAll(_ sender: Any?) {}
    open func delete(_ sender: Any?) {}
    open func toggleBoldface(_ sender: Any?) {}
    open func toggleItalics(_ sender: Any?) {}
    open func toggleUnderline(_ sender: Any?) {}
    open func pasteAndGo(_ sender: Any?) {}
    open func pasteAndSearch(_ sender: Any?) {}
    open func find(_ sender: Any?) {}
    open func findNext(_ sender: Any?) {}
    open func findPrevious(_ sender: Any?) {}
    open func findAndReplace(_ sender: Any?) {}
    open func useSelectionForFind(_ sender: Any?) {}
    open func duplicate(_ sender: Any?) {}
    open func export(_ sender: Any?) {}
    open func move(_ sender: Any?) {}
    open func rename(_ sender: Any?) {}
    @objc(print:) open func printContent(_ sender: Any?) {}
    open func makeTextWritingDirectionLeftToRight(_ sender: Any?) {}
    open func makeTextWritingDirectionRightToLeft(_ sender: Any?) {}
    open func increaseSize(_ sender: Any?) {}
    open func decreaseSize(_ sender: Any?) {}
    open func alignCenter(_ sender: Any?) {}
    open func alignJustified(_ sender: Any?) {}
    open func alignLeft(_ sender: Any?) {}
    open func alignRight(_ sender: Any?) {}
    open func newFromPasteboard(_ sender: Any?) {}
    open func performClose(_ sender: Any?) {}
    open func showWritingTools(_ sender: Any) {}
    open func toggleInspector(_ sender: Any?) {}
    open func toggleSidebar(_ sender: Any?) {}
    /// Each of the looks that the chosen words have becomes another one.
    @objc(updateTextAttributesWithConversionHandler:) open func updateTextAttributes(conversionHandler: UITextAttributesConversionHandler) {}
    @objc(buildMenuWithBuilder:) open func buildMenu(with builder: any UIMenuBuilder) {}
    open func validate(_ command: UICommand) {}
    open func updateUserActivityState(_ activity: NSUserActivity) {}
    open var userActivity: NSUserActivity?

    // MARK: What VoiceOver hears of it
    /// What a test of the interface is told besides.
    @_spi(Modules) open var part: AskedPart? { nil }
    /// The item of a bar, or the action of a menu, that it stands for: what an app says of that holds for it.
    var standsFor: NSObject? { nil }
    /// A label, a field and a button are read without being asked to: what they say, until somebody says something else for them.
    var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { nil }
    final var heardAs: Told?
    final func hear<T>(_ k: KeyPath<Told, Word<T>>) -> T? { heardAs?[keyPath: k].now }
    final func say<T>(_ k: ReferenceWritableKeyPath<Told, Word<T>>, _ v: T?) { if heardAs == nil { if v == nil { return }; heardAs = Told() }; heardAs![keyPath: k].said = v }
    open override var isAccessibilityElement: Bool { get { hear(\.isRead) ?? (speech != nil) } set { say(\.isRead, newValue) } }
    open override var accessibilityLabel: String? { get { hear(\.label)?.string ?? standsFor?.accessibilityLabel ?? speech?.label } set { say(\.label, newValue?.spoken) } }
    open override var accessibilityAttributedLabel: NSAttributedString? { get { hear(\.label) ?? accessibilityLabel?.spoken } set { say(\.label, newValue) } }
    open override var accessibilityValue: String? { get { hear(\.value)?.string ?? standsFor?.accessibilityValue ?? speech?.value } set { say(\.value, newValue?.spoken) } }
    open override var accessibilityAttributedValue: NSAttributedString? { get { hear(\.value) ?? accessibilityValue?.spoken } set { say(\.value, newValue) } }
    open override var accessibilityHint: String? { get { hear(\.hint)?.string ?? standsFor?.accessibilityHint } set { say(\.hint, newValue?.spoken) } }
    open override var accessibilityAttributedHint: NSAttributedString? { get { hear(\.hint) ?? accessibilityHint?.spoken } set { say(\.hint, newValue) } }
    open var accessibilityIdentifier: String? { get { hear(\.name) ?? (standsFor as? any UIAccessibilityIdentification)?.accessibilityIdentifier } set { say(\.name, newValue) } }
    open override var accessibilityTraits: UIAccessibilityTraits { get { hear(\.traits) ?? standsFor.flatMap { Told.of($0)?.traits.now } ?? speech?.traits ?? [] } set { say(\.traits, newValue) } }
    open override var accessibilityFrame: CGRect { get { hear(\.frame) ?? .zero } set { say(\.frame, newValue) } }
    open override var accessibilityActivationPoint: CGPoint { get { hear(\.point) ?? CGPoint(x: accessibilityFrame.midX, y: accessibilityFrame.midY) } set { say(\.point, newValue) } }
    open override var accessibilityPath: UIBezierPath? { get { hear(\.path) } set { say(\.path, newValue) } }
    open override var accessibilityElements: [Any]? { get { hear(\.elements) } set { say(\.elements, newValue) } }
    open override var accessibilityHeaderElements: [Any]? { get { hear(\.heads) } set { say(\.heads, newValue) } }
    /// What tests find in it, where that isn't what is read
    open override var automationElements: [Any]? { get { hear(\.tested) } set { say(\.tested, newValue) } }
    open override var accessibilityElementsHidden: Bool { get { hear(\.isHidden) ?? false } set { say(\.isHidden, newValue) } }
    open override var accessibilityViewIsModal: Bool { get { hear(\.isModal) ?? false } set { say(\.isModal, newValue) } }
    open override var shouldGroupAccessibilityChildren: Bool { get { hear(\.isGroup) ?? false } set { say(\.isGroup, newValue) } }
    open override var accessibilityRespondsToUserInteraction: Bool { get { hear(\.answers) ?? true } set { say(\.answers, newValue) } }
    open override var accessibilityContainerType: UIAccessibilityContainerType { get { hear(\.kind) ?? .none } set { say(\.kind, newValue) } }
    open override var accessibilityNavigationStyle: UIAccessibilityNavigationStyle { get { hear(\.style) ?? .automatic } set { say(\.style, newValue) } }
    open override var accessibilityExpandedStatus: UIAccessibility.ExpandedStatus { get { hear(\.opened) ?? .unsupported } set { say(\.opened, newValue) } }
    open override var accessibilityLanguage: String? { get { hear(\.language) } set { say(\.language, newValue) } }
    open override var accessibilityDirectTouchOptions: UIAccessibility.DirectTouchOptions { get { hear(\.touches) ?? [] } set { say(\.touches, newValue) } }
    open override var accessibilityTextualContext: UIAccessibilityTextualContext? { get { hear(\.context) } set { say(\.context, newValue) } }
    open override var accessibilityCustomActions: [UIAccessibilityCustomAction]? { get { hear(\.actions) } set { say(\.actions, newValue) } }
    open override var accessibilityCustomRotors: [UIAccessibilityCustomRotor]? { get { hear(\.rotors) } set { say(\.rotors, newValue) } }
    open override var accessibilityAttributedUserInputLabels: [NSAttributedString]! { get { hear(\.spoken) } set { say(\.spoken, newValue) } }
    open override var accessibilityUserInputLabels: [String]! { get { hear(\.spoken)?.map(\.string) } set { say(\.spoken, newValue?.map(\.spoken)) } }
    open var accessibilityIgnoresInvertColors: Bool { get { heardAs?.keepsColours ?? false } set { if newValue || heardAs != nil { if heardAs == nil { heardAs = Told() }; heardAs!.keepsColours = newValue } } }
    open var accessibilityNextTextNavigationElement: Any? { get { hear(\.after) } set { say(\.after, newValue) } }
    open var accessibilityPreviousTextNavigationElement: Any? { get { hear(\.before) } set { say(\.before, newValue) } }
    open var accessibilityDragSourceDescriptors: [UIAccessibilityLocationDescriptor]? { get { hear(\.picked) } set { say(\.picked, newValue) } }
    open var accessibilityDropPointDescriptors: [UIAccessibilityLocationDescriptor]? { get { hear(\.dropped) } set { say(\.dropped, newValue) } }
    open var accessibilityTextInputResponder: (any UITextInput)? { get { heardAs.flatMap { $0.writesAsked?() ?? $0.writes } } set { if heardAs == nil { heardAs = Told() }; heardAs!.writes = newValue } }
    open func accessibilityZoomIn(at point: CGPoint) -> Bool { false }
    open func accessibilityZoomOut(at point: CGPoint) -> Bool { false }
    open override func accessibilityActivate() -> Bool { heardAs?.whenActed?() ?? false }
    open override func accessibilityIncrement() { heardAs?.up?() }
    open override func accessibilityDecrement() { heardAs?.down?() }
    open override func accessibilityScroll(_ way: UIAccessibilityScrollDirection) -> Bool { false }
    open override func accessibilityPerformEscape() -> Bool { heardAs?.escape?() ?? false }
    open func accessibilityPerformMagicTap() -> Bool { heardAs?.magic?() ?? false }
    open override func accessibilityElementCount() -> Int { accessibilityElements?.count ?? 0 }
    open override func accessibilityElement(at i: Int) -> Any? { accessibilityElements.flatMap { $0.indices.contains(i) ? $0[i] : nil } }
    open override func index(ofAccessibilityElement e: Any) -> Int { accessibilityElements?.firstIndex { $0 as AnyObject === e as AnyObject } ?? NSNotFound }
    open override func accessibilityElementDidBecomeFocused() {}
    open func accessibilityElementDidLoseFocus() {}
    open override func accessibilityElementIsFocused() -> Bool { false }
}

/// The names of the actions that the system sends. Every responder has them; only the ones that edit do something.
@MainActor @preconcurrency public protocol UIResponderStandardEditActions: AnyObject {
    @objc optional func cut(_ sender: Any?)
    @objc optional func copy(_ sender: Any?)
    @objc optional func paste(_ sender: Any?)
    @objc optional func pasteAndMatchStyle(_ sender: Any?)
    @objc optional func pasteAndGo(_ sender: Any?)
    @objc optional func pasteAndSearch(_ sender: Any?)
    @objc optional func select(_ sender: Any?)
    @objc optional func selectAll(_ sender: Any?)
    @objc optional func delete(_ sender: Any?)
    @objc optional func find(_ sender: Any?)
    @objc optional func findNext(_ sender: Any?)
    @objc optional func findPrevious(_ sender: Any?)
    @objc optional func findAndReplace(_ sender: Any?)
    @objc optional func useSelectionForFind(_ sender: Any?)
    @objc optional func duplicate(_ sender: Any?)
    @objc optional func export(_ sender: Any?)
    @objc optional func move(_ sender: Any?)
    @objc optional func rename(_ sender: Any?)
    @objc(print:) optional func printContent(_ sender: Any?)
    @objc optional func toggleBoldface(_ sender: Any?)
    @objc optional func toggleItalics(_ sender: Any?)
    @objc optional func toggleUnderline(_ sender: Any?)
    @objc optional func makeTextWritingDirectionLeftToRight(_ sender: Any?)
    @objc optional func makeTextWritingDirectionRightToLeft(_ sender: Any?)
    @objc optional func increaseSize(_ sender: Any?)
    @objc optional func decreaseSize(_ sender: Any?)
    @objc optional func alignCenter(_ sender: Any?)
    @objc optional func alignJustified(_ sender: Any?)
    @objc optional func alignLeft(_ sender: Any?)
    @objc optional func alignRight(_ sender: Any?)
    @objc optional func newFromPasteboard(_ sender: Any?)
    @objc optional func performClose(_ sender: Any?)
    @objc optional func toggleInspector(_ sender: Any?)
    @objc optional func toggleSidebar(_ sender: Any?)
    @objc optional func showWritingTools(_ sender: Any)
    @objc(updateTextAttributesWithConversionHandler:) optional func updateTextAttributes(conversionHandler: UITextAttributesConversionHandler)
}
public typealias UITextAttributesConversionHandler = ([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]
extension UIResponder: UIResponderStandardEditActions {}
@_foreign public nonisolated enum UIEditingInteractionConfiguration: Int, Sendable { case none, `default` }

// MARK: Commands and menus

@MainActor @preconcurrency open class UIMenuElement: NSObject, NSCopying {
    @_foreign public enum ImageVisibility: Int, Sendable { case automatic, visible, hidden }
    @_foreign public enum State: Int, Sendable { case off, on, mixed }
    @_foreign public enum RepeatBehavior: Int, Sendable { case automatic, repeatable, nonRepeatable }
    @_foreign public struct Attributes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let disabled = Self(rawValue: 1), destructive = Self(rawValue: 2), hidden = Self(rawValue: 4), keepsMenuPresented = Self(rawValue: 8) }
    open var title: String, image: UIImage?, subtitle: String?
    /// Whether its picture is seen in a menu: here they are unless it is said that they aren't.
    open var preferredImageVisibility = ImageVisibility.automatic
    /// Hears that the finger came to it, and that it went on.
    open var highlightStateUpdateHandler: ((UIMenuElement, Bool) -> Void)?
    /// What the menu belongs to, while the element does what it does
    weak var of: AnyObject?
    /// In a palette nothing is behind it while it is on.
    @_spi(Modules) public var isBare = false
    init(_ title: String, _ image: UIImage?) { (self.title, self.image) = (title, image) }
    public func copy(with zone: NSZone? = nil) -> Any { let m = twin(); (m.title, m.image, m.subtitle, m.preferredImageVisibility, m.isBare, m.kin) = (title, image, subtitle, preferredImageVisibility, isBare, kin); return m }
    /// What a copy has from the one that it was made of: they are equal as long as neither is changed.
    private var kin = NSObject()
    open override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? UIMenuElement, o !== self else { return o as AnyObject? === self }
        return o.kin === kin && o.title == title && o.subtitle == subtitle && o.image == image && o.looks == looks
    }
    open override var hash: Int { ObjectIdentifier(kin).hashValue }
    fileprivate var looks: [AnyHashable?] { [] }
    /// Another one that does the same, whose looks can be changed by themselves
    func twin() -> UIMenuElement { self }
    public required init?(coder: NSCoder) { unready("an element of a menu out of an archive") }
}
@MainActor @preconcurrency open class UIMenu: UIMenuElement {
    @_foreign public struct Identifier: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(_ raw: String) { rawValue = raw }
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let file = Self("com.apple.menu.file"), edit = Self("com.apple.menu.edit"), view = Self("com.apple.menu.view"), window = Self("com.apple.menu.window"), help = Self("com.apple.menu.help"), format = Self("com.apple.menu.format"), standardEdit = Self("com.apple.menu.standard-edit"), lookup = Self("com.apple.menu.lookup"), share = Self("com.apple.menu.share"), find = Self("com.apple.menu.find"), replace = Self("com.apple.menu.replace"), learn = Self("com.apple.menu.learn"), autoFill = Self("com.apple.menu.autofill")
        public static let application = Self("com.apple.menu.application"), about = Self("com.apple.menu.about"), preferences = Self("com.apple.menu.preferences"), services = Self("com.apple.menu.services"), hide = Self("com.apple.menu.hide"), quit = Self("com.apple.menu.quit"), newItem = Self("com.apple.menu.new-item"), open = Self("com.apple.menu.open"), close = Self("com.apple.menu.close"), print = Self("com.apple.menu.print"), document = Self("com.apple.menu.document"), undoRedo = Self("com.apple.menu.undo-redo"), textStyle = Self("com.apple.menu.text-style"), spelling = Self("com.apple.menu.spelling"), speech = Self("com.apple.command.speech"), font = Self("com.apple.menu.font"), textSize = Self("com.apple.menu.text-size"), textColor = Self("com.apple.menu.text-color"), text = Self("com.apple.menu.text"), writingDirection = Self("com.apple.menu.writing-direction"), alignment = Self("com.apple.menu.alignment"), toolbar = Self("com.apple.menu.toolbar"), sidebar = Self("com.apple.menu.sidebar")
        public static let openRecent = Self("com.apple.menu.open-recent"), findPanel = Self("com.apple.menu.find-panel"), spellingPanel = Self("com.apple.menu.spelling-panel"), spellingOptions = Self("com.apple.menu.spelling-options"), substitutions = Self("com.apple.menu.substitutions"), substitutionsPanel = Self("com.apple.menu.substitutions-panel"), substitutionOptions = Self("com.apple.menu.substitution-options"), transformations = Self("com.apple.menu.transformations"), textStylePasteboard = Self("com.apple.menu.text-style-pasteboard"), fullscreen = Self("com.apple.menu.fullscreen"), minimizeAndZoom = Self("com.apple.menu.minimize-and-zoom"), bringAllToFront = Self("com.apple.menu.bring-all-to-front"), root = Self("com.apple.menu.root")
    }
    @_foreign public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let displayInline = Self(rawValue: 1), destructive = Self(rawValue: 2), singleSelection = Self(rawValue: 32), displayAsPalette = Self(rawValue: 128) }
    @_foreign public enum ElementSize: Int, Sendable { case small, medium, large, automatic = -1 }
    public let children: [UIMenuElement], options: Options, identifier: Identifier
    public required init?(coder: NSCoder) { unready("an element of a menu out of an archive") }
    open var preferredElementSize = ElementSize.automatic, displayPreferences: UIMenuDisplayPreferences?
    /// The document over its rows, in the menu of a screen's title
    final var head: UIDocumentProperties?
    public convenience init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, preferredImageVisibility: ImageVisibility, identifier: Identifier? = nil, options: Options = [], preferredElementSize: ElementSize = .automatic, children: [UIMenuElement] = []) {
        self.init(title: title, subtitle: subtitle, image: image, identifier: identifier, options: options, preferredElementSize: preferredElementSize, children: children)
        self.preferredImageVisibility = preferredImageVisibility
    }
    public convenience init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, identifier: Identifier? = nil, options: Options = [], preferredElementSize: ElementSize, children: [UIMenuElement] = []) {
        self.init(title: title, subtitle: subtitle, image: image, identifier: identifier, options: options, children: children)
        self.preferredElementSize = preferredElementSize
    }
    public init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, identifier: Identifier? = nil, options: Options = [], children: [UIMenuElement] = []) {
        (self.children, self.options, self.identifier) = (children, options, identifier ?? Identifier("com.apple.menu.dynamic." + UUID().uuidString))
        super.init(title, image)
        self.subtitle = subtitle
    }
    override func twin() -> UIMenuElement { replacingChildren(children) }
    open func replacingChildren(_ all: [UIMenuElement]) -> UIMenu { let m = UIMenu(title: title, subtitle: subtitle, image: image, identifier: identifier, options: options, children: all); (m.preferredElementSize, m.displayPreferences, m.preferredImageVisibility, m.head) = (preferredElementSize, displayPreferences, preferredImageVisibility, head); return m }
}
@MainActor @preconcurrency open class UIAction: UIMenuElement, UIMenuLeaf {
    @_foreign public struct Identifier: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(_ raw: String) { rawValue = raw }
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let paste = Self("com.apple.action.paste"), pasteAndMatchStyle = Self("com.apple.action.pasteAndMatchStyle"), pasteAndGo = Self("com.apple.action.pasteAndGo"), pasteAndSearch = Self("com.apple.action.pasteAndSearch"), newFromPasteboard = Self("com.apple.action.newFromPasteboard")
    }
    public internal(set) var handler: (UIAction) -> Void
    fileprivate override var looks: [AnyHashable?] { [attributes.rawValue, state, discoverabilityTitle, selectedImage] }
    public let identifier: Identifier
    open var attributes: Attributes, state: State, discoverabilityTitle: String?, selectedImage: UIImage?, repeatBehavior = RepeatBehavior.automatic
    public internal(set) weak var from: AnyObject?
    public required init?(coder: NSCoder) { unready("an element of a menu out of an archive") }
    public var sender: Any? { from }
    override func twin() -> UIMenuElement { let a = UIAction(title: title, identifier: identifier, discoverabilityTitle: discoverabilityTitle, attributes: attributes, state: state, handler: handler); (a.selectedImage, a.repeatBehavior) = (selectedImage, repeatBehavior); return a }
    public init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, selectedImage: UIImage? = nil, preferredImageVisibility: ImageVisibility = .automatic, identifier: Identifier? = nil, discoverabilityTitle: String? = nil, attributes: Attributes = [], state: State = .off, handler: @escaping UIActionHandler) {
        self.selectedImage = selectedImage
        (self.handler, self.identifier, self.attributes, self.state, self.discoverabilityTitle) = (handler, identifier ?? Identifier("com.apple.action.dynamic." + UUID().uuidString), attributes, state, discoverabilityTitle)
        super.init(title, image)
        (self.subtitle, self.preferredImageVisibility) = (subtitle, preferredImageVisibility)
    }
}
@MainActor @preconcurrency open class UICommand: UIMenuElement, UIMenuLeaf {
    public let action: Selector, propertyList: Any?
    open var attributes: Attributes = [], state = State.off, discoverabilityTitle: String?, selectedImage: UIImage?, repeatBehavior = RepeatBehavior.automatic
    open internal(set) var alternates: [UICommandAlternate] = []
    /// The same command, in a class of its own if it has one
    func bare(_ a: Selector) -> UICommand { UICommand(title: title, action: a, propertyList: propertyList) }
    override func twin() -> UIMenuElement { let c = bare(action); (c.attributes, c.state, c.discoverabilityTitle, c.selectedImage, c.repeatBehavior, c.alternates) = (attributes, state, discoverabilityTitle, selectedImage, repeatBehavior, alternates); return c }
    public required init?(coder: NSCoder) { unready("an element of a menu out of an archive") }
    public init(title: String = "", image: UIImage? = nil, action: Selector, propertyList: Any? = nil) { (self.action, self.propertyList) = (action, propertyList); super.init(title, image) }
}
@MainActor @preconcurrency open class UIKeyCommand: UICommand {
    public let input: String?, modifierFlags: UIKeyModifierFlags
    /// The same, but that it may be missing: so it is declared for this kind alone.
    @_nonoverride open var action: Selector? { super.action }
    open var wantsPriorityOverSystemBehavior = false, allowsAutomaticLocalization = true, allowsAutomaticMirroring = true
    override func bare(_ a: Selector) -> UICommand {
        let c = UIKeyCommand(title: title, action: a, input: input ?? "", modifierFlags: modifierFlags, propertyList: propertyList)
        (c.wantsPriorityOverSystemBehavior, c.allowsAutomaticLocalization, c.allowsAutomaticMirroring) = (wantsPriorityOverSystemBehavior, allowsAutomaticLocalization, allowsAutomaticMirroring)
        return c
    }
    public init(title: String = "", image: UIImage? = nil, action: Selector, input: String, modifierFlags: UIKeyModifierFlags = [], propertyList: Any? = nil, discoverabilityTitle: String? = nil, attributes: Attributes = [], state: State = .off) {
        (self.input, self.modifierFlags) = (input, modifierFlags)
        super.init(title: title, image: image, action: action, propertyList: propertyList)
        (self.discoverabilityTitle, self.attributes, self.state) = (discoverabilityTitle, attributes, state)
    }
    public required init?(coder: NSCoder) { unready("a command out of an archive") }
    public convenience init() { self.init(action: Selector(""), input: "") }
    public convenience init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, selectedImage: UIImage? = nil, preferredImageVisibility: ImageVisibility = .automatic, action: Selector, input: String, modifierFlags: UIKeyModifierFlags = [], propertyList: Any? = nil, alternates: [UICommandAlternate], discoverabilityTitle: String? = nil, attributes: Attributes = [], state: State = .off) {
        self.init(title: title, image: image, action: action, input: input, modifierFlags: modifierFlags, propertyList: propertyList, discoverabilityTitle: discoverabilityTitle, attributes: attributes, state: state)
        (self.subtitle, self.selectedImage, self.preferredImageVisibility, self.alternates) = (subtitle, selectedImage, preferredImageVisibility, alternates)
    }
    public convenience init(input: String, modifierFlags: UIKeyModifierFlags, action: Selector) { self.init(title: "", action: action, input: input, modifierFlags: modifierFlags) }
    public nonisolated static let inputUpArrow = "UIKeyInputUpArrow", inputDownArrow = "UIKeyInputDownArrow", inputLeftArrow = "UIKeyInputLeftArrow", inputRightArrow = "UIKeyInputRightArrow", inputEscape = "UIKeyInputEscape"
    public nonisolated static let inputPageUp = "UIKeyInputPageUp", inputPageDown = "UIKeyInputPageDown", inputHome = "UIKeyInputHome", inputEnd = "UIKeyInputEnd", inputDelete = "\u{8}"
    public nonisolated static let f1 = "UIKeyInputF1", f2 = "UIKeyInputF2", f3 = "UIKeyInputF3", f4 = "UIKeyInputF4", f5 = "UIKeyInputF5", f6 = "UIKeyInputF6", f7 = "UIKeyInputF7", f8 = "UIKeyInputF8", f9 = "UIKeyInputF9", f10 = "UIKeyInputF10", f11 = "UIKeyInputF11", f12 = "UIKeyInputF12"
}
