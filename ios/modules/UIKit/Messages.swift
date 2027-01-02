import CoreGraphics
import Foundation

// What UIKit tells by notifications, as messages that have a type: each names its notification, and is made of one.

/// It happened, and there is no more to say.
protocol Bare: NotificationCenter.MainActorMessage { init() }
extension Bare { public static func makeMessage(_ n: Notification) -> Self? { Self() } }
/// It happened to one thing, that the notification is from.
protocol OfOne: NotificationCenter.MainActorMessage { var from: Subject { get }; init(from: Subject) }
extension OfOne {
    public static func makeMessage(_ n: Notification) -> Self? { (n.object as? Subject).map { Self(from: $0) } }
    public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.from) }
}
/// What the keys do: from where they come, where they go and how.
struct Keys { var from: CGRect, to: CGRect, lasts: TimeInterval, curve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen }
protocol OfKeys: NotificationCenter.MainActorMessage where Subject == UIScreen { var all: Keys { get set }; init(_ k: Keys) }
extension OfKeys {
    public init(beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen) { self.init(Keys(from: beginFrame, to: endFrame, lasts: animationDuration, curve: animationCurve, isLocal: isLocal, screen: screen)) }
    public var beginFrame: CGRect { get { all.from } set { all.from = newValue } }
    public var endFrame: CGRect { get { all.to } set { all.to = newValue } }
    public var animationDuration: TimeInterval { get { all.lasts } set { all.lasts = newValue } }
    public var animationCurve: UIView.AnimationCurve { get { all.curve } set { all.curve = newValue } }
    public var isLocal: Bool { get { all.isLocal } set { all.isLocal = newValue } }
    public var screen: UIScreen { get { all.screen } set { all.screen = newValue } }
    public static func makeMessage(_ n: Notification) -> Self? {
        guard let i = n.userInfo, let from = i[UIResponder.keyboardFrameBeginUserInfoKey] as? NSValue, let to = i[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue else { return nil }
        return Self(Keys(from: from.cgRectValue, to: to.cgRectValue, lasts: i[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0, curve: (i[UIResponder.keyboardAnimationCurveUserInfoKey] as? Int).flatMap(UIView.AnimationCurve.init) ?? .easeInOut, isLocal: i[UIResponder.keyboardIsLocalUserInfoKey] as? Bool ?? true, screen: n.object as? UIScreen ?? .main))
    }
    public static func makeNotification(_ m: Self) -> Notification {
        Notification(name: name, object: m.screen, userInfo: [UIResponder.keyboardFrameBeginUserInfoKey: NSValue(cgRect: m.beginFrame), UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: m.endFrame), UIResponder.keyboardAnimationDurationUserInfoKey: NSNumber(value: m.animationDuration), UIResponder.keyboardAnimationCurveUserInfoKey: NSNumber(value: m.animationCurve.rawValue), UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: m.isLocal)])
    }
}

extension UIAccessibility {
    public struct SwitchControlStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { switchControlStatusDidChangeNotification } }
    public struct ElementFocusedMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIAccessibility
        public var element: AnyObject?
        public init(element: AnyObject?) { self.element = element }
        public static var name: Foundation.Notification.Name { elementFocusedNotification }
        public static func makeMessage(_ n: Foundation.Notification) -> Self? { Self(element: n.userInfo?[focusedElementUserInfoKey].map { $0 as AnyObject }) }
        public static func makeNotification(_ m: Self) -> Foundation.Notification { Foundation.Notification(name: name, userInfo: m.element.map { [focusedElementUserInfoKey: $0] }) }
    }
    public struct ReduceTransparencyStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { reduceTransparencyStatusDidChangeNotification } }
    public struct AnnouncementDidFinishMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIAccessibility
        public var announcement: String, wasSuccessful: Bool
        public init(announcement: String, wasSuccessful: Bool) { (self.announcement, self.wasSuccessful) = (announcement, wasSuccessful) }
        public static var name: Foundation.Notification.Name { announcementDidFinishNotification }
        public static func makeMessage(_ n: Foundation.Notification) -> Self? {
            guard let s = n.userInfo?[announcementStringValueUserInfoKey] as? String, let done = n.userInfo?[announcementWasSuccessfulUserInfoKey] as? Bool else { return nil }
            return Self(announcement: s, wasSuccessful: done)
        }
        public static func makeNotification(_ m: Self) -> Foundation.Notification { Foundation.Notification(name: name, userInfo: [announcementStringValueUserInfoKey: m.announcement, announcementWasSuccessfulUserInfoKey: m.wasSuccessful]) }
    }
    public struct BoldTextStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { boldTextStatusDidChangeNotification } }
    public struct ClosedCaptioningStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { closedCaptioningStatusDidChangeNotification } }
    public struct DarkerSystemColorsStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { darkerSystemColorsStatusDidChangeNotification } }
    public struct GrayscaleStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { grayscaleStatusDidChangeNotification } }
    public struct InvertColorsStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { invertColorsStatusDidChangeNotification } }
    public struct AssistiveTouchStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { assistiveTouchStatusDidChangeNotification } }
    public struct GuidedAccessStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { guidedAccessStatusDidChangeNotification } }
    public struct MonoAudioStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { monoAudioStatusDidChangeNotification } }
    public struct SpeakScreenStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { speakScreenStatusDidChangeNotification } }
    public struct SpeakSelectionStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { speakSelectionStatusDidChangeNotification } }
    public struct HearingDevicePairedEarDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { hearingDevicePairedEarDidChangeNotification } }
    public struct ReduceMotionStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { reduceMotionStatusDidChangeNotification } }
    public struct ShakeToUndoDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { shakeToUndoDidChangeNotification } }
    public struct VoiceOverStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { voiceOverStatusDidChangeNotification } }
    public struct ButtonShapesEnabledStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { buttonShapesEnabledStatusDidChangeNotification } }
}
extension UIApplication {
    public struct DidFinishLaunchingMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { didFinishLaunchingNotification } }
    public struct DidBecomeActiveMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { didBecomeActiveNotification } }
    public struct DidEnterBackgroundMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { didEnterBackgroundNotification } }
    public struct WillEnterForegroundMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { willEnterForegroundNotification } }
    public struct WillResignActiveMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { willResignActiveNotification } }
    public struct WillTerminateMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { willTerminateNotification } }
    public struct DidReceiveMemoryWarningMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { didReceiveMemoryWarningNotification } }
    public struct SignificantTimeChangeMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { significantTimeChangeNotification } }
    public struct BackgroundRefreshStatusDidChangeMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { backgroundRefreshStatusDidChangeNotification } }
    public struct UserDidTakeScreenshotMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { userDidTakeScreenshotNotification } }
    public struct ProtectedDataDidBecomeAvailableMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { protectedDataDidBecomeAvailableNotification } }
    public struct ProtectedDataWillBecomeUnavailableMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { protectedDataWillBecomeUnavailableNotification } }
    public struct SystemPrefersReducedResourceUsageDidChangeMessage: Bare { public typealias Subject = UIApplication; public init() {}; public static var name: Notification.Name { systemPrefersReducedResourceUsageDidChangeNotification } }
}
extension UIContentSizeCategory {
    public struct DidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIScreen
        public var contentSize: String, screen: UIScreen
        public init(contentSize: String, screen: UIScreen) { (self.contentSize, self.screen) = (contentSize, screen) }
        public static var name: Notification.Name { didChangeNotification }
        public static func makeMessage(_ n: Notification) -> Self? { (n.userInfo?[newValueUserInfoKey] as? String).map { Self(contentSize: $0, screen: n.object as? UIScreen ?? .main) } }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.screen, userInfo: [newValueUserInfoKey: m.contentSize]) }
    }
}
extension UIDevice {
    public struct BatteryLevelDidChangeMessage: Bare { public typealias Subject = UIDevice; public init() {}; public static var name: Notification.Name { batteryLevelDidChangeNotification } }
    public struct BatteryStateDidChangeMessage: Bare { public typealias Subject = UIDevice; public init() {}; public static var name: Notification.Name { batteryStateDidChangeNotification } }
    public struct OrientationDidChangeMessage: Bare { public typealias Subject = UIDevice; public init() {}; public static var name: Notification.Name { orientationDidChangeNotification } }
    public struct ProximityStateDidChangeMessage: Bare { public typealias Subject = UIDevice; public init() {}; public static var name: Notification.Name { proximityStateDidChangeNotification } }
}
extension UIDocument {
    public struct StateChangedMessage: OfOne { public typealias Subject = UIDocument; public var document: UIDocument; var from: UIDocument { document }; public init(document o: UIDocument) { document = o }; init(from o: UIDocument) { document = o }; public static var name: Notification.Name { stateChangedNotification } }
    public struct DidMoveToWritableLocationMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIDocument
        public var document: UIDocument, oldURL: URL
        public init(document: UIDocument, oldURL: URL) { (self.document, self.oldURL) = (document, oldURL) }
        public static var name: Notification.Name { didMoveToWritableLocationNotification }
        public static func makeMessage(_ n: Notification) -> Self? { if let d = n.object as? UIDocument, let u = n.userInfo?[didMoveToWritableLocationOldURLKey] as? URL { Self(document: d, oldURL: u) } else { nil } }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.document, userInfo: [didMoveToWritableLocationOldURLKey: m.oldURL]) }
    }
}
extension UIPasteboard {
    public struct ChangedMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIPasteboard
        public var typesAdded: [String], typesRemoved: [String]
        public init(typesAdded: [String], typesRemoved: [String]) { (self.typesAdded, self.typesRemoved) = (typesAdded, typesRemoved) }
        public static var name: Notification.Name { changedNotification }
        public static func makeMessage(_ n: Notification) -> Self? { Self(typesAdded: n.userInfo?[changedTypesAddedUserInfoKey] as? [String] ?? [], typesRemoved: n.userInfo?[changedTypesRemovedUserInfoKey] as? [String] ?? []) }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, userInfo: [changedTypesAddedUserInfoKey: m.typesAdded, changedTypesRemovedUserInfoKey: m.typesRemoved]) }
    }
    public struct RemovedMessage: Bare { public typealias Subject = UIPasteboard; public init() {}; public static var name: Notification.Name { removedNotification } }
}
extension UIResponder {
    public struct KeyboardWillChangeFrameMessage: OfKeys { public typealias Subject = UIScreen; var all: Keys; init(_ k: Keys) { all = k }; public static var name: Notification.Name { UIResponder.keyboardWillChangeFrameNotification } }
    public struct KeyboardDidChangeFrameMessage: OfKeys { public typealias Subject = UIScreen; var all: Keys; init(_ k: Keys) { all = k }; public static var name: Notification.Name { UIResponder.keyboardDidChangeFrameNotification } }
    public struct KeyboardWillHideMessage: OfKeys { public typealias Subject = UIScreen; var all: Keys; init(_ k: Keys) { all = k }; public static var name: Notification.Name { UIResponder.keyboardWillHideNotification } }
    public struct KeyboardDidHideMessage: OfKeys { public typealias Subject = UIScreen; var all: Keys; init(_ k: Keys) { all = k }; public static var name: Notification.Name { UIResponder.keyboardDidHideNotification } }
    public struct KeyboardWillShowMessage: OfKeys { public typealias Subject = UIScreen; var all: Keys; init(_ k: Keys) { all = k }; public static var name: Notification.Name { UIResponder.keyboardWillShowNotification } }
    public struct KeyboardDidShowMessage: OfKeys { public typealias Subject = UIScreen; var all: Keys; init(_ k: Keys) { all = k }; public static var name: Notification.Name { UIResponder.keyboardDidShowNotification } }
}
extension UIScreen {
    public struct BrightnessDidChangeMessage: OfOne { public typealias Subject = UIScreen; public var screen: UIScreen; var from: UIScreen { screen }; public init(screen o: UIScreen) { screen = o }; init(from o: UIScreen) { screen = o }; public static var name: Notification.Name { brightnessDidChangeNotification } }
    public struct ModeDidChangeMessage: OfOne { public typealias Subject = UIScreen; public var screen: UIScreen; var from: UIScreen { screen }; public init(screen o: UIScreen) { screen = o }; init(from o: UIScreen) { screen = o }; public static var name: Notification.Name { modeDidChangeNotification } }
    public struct CapturedDidChangeMessage: OfOne { public typealias Subject = UIScreen; public var screen: UIScreen; var from: UIScreen { screen }; public init(screen o: UIScreen) { screen = o }; init(from o: UIScreen) { screen = o }; public static var name: Notification.Name { capturedDidChangeNotification } }
    public struct ReferenceDisplayModeStatusDidChangeMessage: OfOne { public typealias Subject = UIScreen; public var screen: UIScreen; var from: UIScreen { screen }; public init(screen o: UIScreen) { screen = o }; init(from o: UIScreen) { screen = o }; public static var name: Notification.Name { referenceDisplayModeStatusDidChangeNotification } }
}
extension UITableView {
    public struct SelectionDidChangeMessage: OfOne { public typealias Subject = UITableView; public var tableView: UITableView; var from: UITableView { tableView }; public init(tableView o: UITableView) { tableView = o }; init(from o: UITableView) { tableView = o }; public static var name: Notification.Name { selectionDidChangeNotification } }
}
extension UITextField {
    public struct TextDidBeginEditingMessage: OfOne { public typealias Subject = UITextField; public var textField: UITextField; var from: UITextField { textField }; public init(textField o: UITextField) { textField = o }; init(from o: UITextField) { textField = o }; public static var name: Notification.Name { textDidBeginEditingNotification } }
    public struct TextDidChangeMessage: OfOne { public typealias Subject = UITextField; public var textField: UITextField; var from: UITextField { textField }; public init(textField o: UITextField) { textField = o }; init(from o: UITextField) { textField = o }; public static var name: Notification.Name { textDidChangeNotification } }
    public struct TextDidEndEditingMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UITextField
        public var reason: DidEndEditingReason?, textField: UITextField
        public init(reason: DidEndEditingReason?, textField: UITextField) { (self.reason, self.textField) = (reason, textField) }
        public static var name: Notification.Name { textDidEndEditingNotification }
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UITextField).map { Self(reason: (n.userInfo?[didEndEditingReasonUserInfoKey] as? Int).flatMap(DidEndEditingReason.init), textField: $0) } }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.textField, userInfo: m.reason.map { [didEndEditingReasonUserInfoKey: $0.rawValue] }) }
    }
}
extension UITextInputMode {
    public struct CurrentInputModeDidChangeMessage: Bare { public typealias Subject = UITextInputMode; public init() {}; public static var name: Notification.Name { currentInputModeDidChangeNotification } }
}
extension UITextView {
    public struct TextDidBeginEditingMessage: OfOne { public typealias Subject = UITextView; public var textView: UITextView; var from: UITextView { textView }; public init(textView o: UITextView) { textView = o }; init(from o: UITextView) { textView = o }; public static var name: Notification.Name { textDidBeginEditingNotification } }
    public struct TextDidChangeMessage: OfOne { public typealias Subject = UITextView; public var textView: UITextView; var from: UITextView { textView }; public init(textView o: UITextView) { textView = o }; init(from o: UITextView) { textView = o }; public static var name: Notification.Name { textDidChangeNotification } }
    public struct TextDidEndEditingMessage: OfOne { public typealias Subject = UITextView; public var textView: UITextView; var from: UITextView { textView }; public init(textView o: UITextView) { textView = o }; init(from o: UITextView) { textView = o }; public static var name: Notification.Name { textDidEndEditingNotification } }
}
extension UIWindow {
    public struct DidBecomeVisibleMessage: OfOne { public typealias Subject = UIWindow; public var window: UIWindow; var from: UIWindow { window }; public init(window o: UIWindow) { window = o }; init(from o: UIWindow) { window = o }; public static var name: Notification.Name { didBecomeVisibleNotification } }
    public struct DidBecomeHiddenMessage: OfOne { public typealias Subject = UIWindow; public var window: UIWindow; var from: UIWindow { window }; public init(window o: UIWindow) { window = o }; init(from o: UIWindow) { window = o }; public static var name: Notification.Name { didBecomeHiddenNotification } }
    public struct DidBecomeKeyMessage: OfOne { public typealias Subject = UIWindow; public var window: UIWindow; var from: UIWindow { window }; public init(window o: UIWindow) { window = o }; init(from o: UIWindow) { window = o }; public static var name: Notification.Name { didBecomeKeyNotification } }
    public struct DidResignKeyMessage: OfOne { public typealias Subject = UIWindow; public var window: UIWindow; var from: UIWindow { window }; public init(window o: UIWindow) { window = o }; init(from o: UIWindow) { window = o }; public static var name: Notification.Name { didResignKeyNotification } }
}
extension UIViewController {
    public struct ShowDetailTargetDidChangeMessage: OfOne { public typealias Subject = UIViewController; public var viewController: UIViewController; var from: UIViewController { viewController }; public init(viewController o: UIViewController) { viewController = o }; init(from o: UIViewController) { viewController = o }; public static var name: Notification.Name { showDetailTargetDidChangeNotification } }
}
extension UIFocusSystem {
    public struct DidUpdateMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIFocusSystem
        public var updateContext: UIFocusUpdateContext?, animationCoordinator: UIFocusAnimationCoordinator?, focusSystem: UIFocusSystem
        public init(updateContext: UIFocusUpdateContext?, animationCoordinator: UIFocusAnimationCoordinator?, focusSystem: UIFocusSystem) { (self.updateContext, self.animationCoordinator, self.focusSystem) = (updateContext, animationCoordinator, focusSystem) }
        public static var name: Notification.Name { didUpdateNotification }
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UIFocusSystem).map { Self(updateContext: n.userInfo?[focusUpdateContextUserInfoKey] as? UIFocusUpdateContext, animationCoordinator: n.userInfo?[animationCoordinatorUserInfoKey] as? UIFocusAnimationCoordinator, focusSystem: $0) } }
    }
    public struct MovementDidFailMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIFocusSystem
        public var updateContext: UIFocusUpdateContext?, focusSystem: UIFocusSystem
        public init(updateContext: UIFocusUpdateContext?, focusSystem: UIFocusSystem) { (self.updateContext, self.focusSystem) = (updateContext, focusSystem) }
        public static var name: Notification.Name { movementDidFailNotification }
        public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UIFocusSystem).map { Self(updateContext: n.userInfo?[focusUpdateContextUserInfoKey] as? UIFocusUpdateContext, focusSystem: $0) } }
    }
}
extension UIPointerLockState {
    public struct DidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIPointerLockState
        public var scene: UIScene, pointerLockState: UIPointerLockState
        public init(scene: UIScene, pointerLockState: UIPointerLockState) { (self.scene, self.pointerLockState) = (scene, pointerLockState) }
        public static var name: Notification.Name { didChangeNotification }
        public static func makeMessage(_ n: Notification) -> Self? { if let p = n.object as? UIPointerLockState, let s = n.userInfo?[sceneUserInfoKey] as? UIScene { Self(scene: s, pointerLockState: p) } else { nil } }
    }
}
extension UIScene {
    public struct SystemProtectionDidChangeMessage: OfOne { public typealias Subject = UIScene; public var scene: UIScene; var from: UIScene { scene }; public init(scene o: UIScene) { scene = o }; init(from o: UIScene) { scene = o }; public static var name: Notification.Name { systemProtectionDidChangeNotification } }
    public struct WillConnectMessage: OfOne { public typealias Subject = UIScene; public var scene: UIScene; var from: UIScene { scene }; public init(scene o: UIScene) { scene = o }; init(from o: UIScene) { scene = o }; public static var name: Notification.Name { willConnectNotification } }
    public struct WillEnterForegroundMessage: OfOne { public typealias Subject = UIScene; public var scene: UIScene; var from: UIScene { scene }; public init(scene o: UIScene) { scene = o }; init(from o: UIScene) { scene = o }; public static var name: Notification.Name { willEnterForegroundNotification } }
    public struct DidActivateMessage: OfOne { public typealias Subject = UIScene; public var scene: UIScene; var from: UIScene { scene }; public init(scene o: UIScene) { scene = o }; init(from o: UIScene) { scene = o }; public static var name: Notification.Name { didActivateNotification } }
    public struct WillDeactivateMessage: OfOne { public typealias Subject = UIScene; public var scene: UIScene; var from: UIScene { scene }; public init(scene o: UIScene) { scene = o }; init(from o: UIScene) { scene = o }; public static var name: Notification.Name { willDeactivateNotification } }
    public struct DidEnterBackgroundMessage: OfOne { public typealias Subject = UIScene; public var scene: UIScene; var from: UIScene { scene }; public init(scene o: UIScene) { scene = o }; init(from o: UIScene) { scene = o }; public static var name: Notification.Name { didEnterBackgroundNotification } }
}

// How each is called where somebody hears of it
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.SwitchControlStatusDidChangeMessage> { public static var switchControlStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ElementFocusedMessage> { public static var elementFocused: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ReduceTransparencyStatusDidChangeMessage> { public static var reduceTransparencyStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.AnnouncementDidFinishMessage> { public static var announcementDidFinish: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.BoldTextStatusDidChangeMessage> { public static var boldTextStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ClosedCaptioningStatusDidChangeMessage> { public static var closedCaptioningStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.DarkerSystemColorsStatusDidChangeMessage> { public static var darkerSystemColorsStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.GrayscaleStatusDidChangeMessage> { public static var grayscaleStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.InvertColorsStatusDidChangeMessage> { public static var invertColorsStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.AssistiveTouchStatusDidChangeMessage> { public static var assistiveTouchStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.GuidedAccessStatusDidChangeMessage> { public static var guidedAccessStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.MonoAudioStatusDidChangeMessage> { public static var monoAudioStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.SpeakScreenStatusDidChangeMessage> { public static var speakScreenStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.SpeakSelectionStatusDidChangeMessage> { public static var speakSelectionStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.HearingDevicePairedEarDidChangeMessage> { public static var hearingDevicePairedEarDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ReduceMotionStatusDidChangeMessage> { public static var reduceMotionStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ShakeToUndoDidChangeMessage> { public static var shakeToUndoDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.VoiceOverStatusDidChangeMessage> { public static var voiceOverStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ButtonShapesEnabledStatusDidChangeMessage> { public static var buttonShapesEnabledStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.DidFinishLaunchingMessage> { public static var didFinishLaunching: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.DidBecomeActiveMessage> { public static var didBecomeActive: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.DidEnterBackgroundMessage> { public static var didEnterBackground: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.WillEnterForegroundMessage> { public static var willEnterForeground: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.WillResignActiveMessage> { public static var willResignActive: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.WillTerminateMessage> { public static var willTerminate: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.DidReceiveMemoryWarningMessage> { public static var didReceiveMemoryWarning: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.SignificantTimeChangeMessage> { public static var significantTimeChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.BackgroundRefreshStatusDidChangeMessage> { public static var backgroundRefreshStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.UserDidTakeScreenshotMessage> { public static var userDidTakeScreenshot: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.ProtectedDataDidBecomeAvailableMessage> { public static var protectedDataDidBecomeAvailable: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.ProtectedDataWillBecomeUnavailableMessage> { public static var protectedDataWillBecomeUnavailable: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIContentSizeCategory.DidChangeMessage> { public static var contentSizeCategoryDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIDevice.BatteryLevelDidChangeMessage> { public static var batteryLevelDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIDevice.BatteryStateDidChangeMessage> { public static var batteryStateDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIDevice.OrientationDidChangeMessage> { public static var orientationDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIDevice.ProximityStateDidChangeMessage> { public static var proximityStateDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIDocument.StateChangedMessage> { public static var stateChanged: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIPasteboard.ChangedMessage> { public static var changed: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIPasteboard.RemovedMessage> { public static var removed: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardWillChangeFrameMessage> { public static var keyboardWillChangeFrame: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardDidChangeFrameMessage> { public static var keyboardDidChangeFrame: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardWillHideMessage> { public static var keyboardWillHide: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardDidHideMessage> { public static var keyboardDidHide: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardWillShowMessage> { public static var keyboardWillShow: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardDidShowMessage> { public static var keyboardDidShow: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScreen.BrightnessDidChangeMessage> { public static var brightnessDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScreen.ModeDidChangeMessage> { public static var modeDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScreen.CapturedDidChangeMessage> { public static var capturedDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScreen.ReferenceDisplayModeStatusDidChangeMessage> { public static var referenceDisplayModeStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITableView.SelectionDidChangeMessage> { public static var selectionDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextField.TextDidBeginEditingMessage> { public static var textDidBeginEditing: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextField.TextDidChangeMessage> { public static var textDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextField.TextDidEndEditingMessage> { public static var textDidEndEditing: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextInputMode.CurrentInputModeDidChangeMessage> { public static var currentInputModeDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextView.TextDidBeginEditingMessage> { public static var textDidBeginEditing: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextView.TextDidChangeMessage> { public static var textDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextView.TextDidEndEditingMessage> { public static var textDidEndEditing: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIWindow.DidBecomeVisibleMessage> { public static var didBecomeVisible: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIWindow.DidBecomeHiddenMessage> { public static var didBecomeHidden: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIWindow.DidBecomeKeyMessage> { public static var didBecomeKey: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIWindow.DidResignKeyMessage> { public static var didResignKey: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIViewController.ShowDetailTargetDidChangeMessage> { public static var showDetailTargetDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIFocusSystem.DidUpdateMessage> { public static var didUpdate: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIFocusSystem.MovementDidFailMessage> { public static var movementDidFail: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIPointerLockState.DidChangeMessage> { public static var didChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScene.SystemProtectionDidChangeMessage> { public static var systemProtectionDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScene.WillConnectMessage> { public static var willConnect: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScene.WillEnterForegroundMessage> { public static var willEnterForeground: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScene.DidActivateMessage> { public static var didActivate: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScene.WillDeactivateMessage> { public static var willDeactivate: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIScene.DidEnterBackgroundMessage> { public static var didEnterBackground: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIDocument.DidMoveToWritableLocationMessage> { public static var didMoveToWritableLocation: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.SystemPrefersReducedResourceUsageDidChangeMessage> { public static var systemPrefersReducedResourceUsageDidChange: Self { Self() } }
