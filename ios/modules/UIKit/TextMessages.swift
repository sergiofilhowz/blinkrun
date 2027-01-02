import Foundation

// The messages of iOS 26 that stand for the notifications of a text, of a field and of the keyboard: who it is about and the numbers are
// properties here.

extension UITextView {
    public struct TextDidBeginEditingMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UITextView
        public static var name: Notification.Name { UITextView.textDidBeginEditingNotification }
        public var textView: UITextView
        public init(textView: UITextView) { self.textView = textView }
        @MainActor public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UITextView).map { Self(textView: $0) } }
        @MainActor public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.textView) }
    }
    public struct TextDidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UITextView
        public static var name: Notification.Name { UITextView.textDidChangeNotification }
        public var textView: UITextView
        public init(textView: UITextView) { self.textView = textView }
        @MainActor public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UITextView).map { Self(textView: $0) } }
        @MainActor public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.textView) }
    }
    public struct TextDidEndEditingMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UITextView
        public static var name: Notification.Name { UITextView.textDidEndEditingNotification }
        public var textView: UITextView
        public init(textView: UITextView) { self.textView = textView }
        @MainActor public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UITextView).map { Self(textView: $0) } }
        @MainActor public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.textView) }
    }
}
extension UITextField {
    public struct TextDidBeginEditingMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UITextField
        public static var name: Notification.Name { UITextField.textDidBeginEditingNotification }
        public var textField: UITextField
        public init(textField: UITextField) { self.textField = textField }
        @MainActor public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UITextField).map { Self(textField: $0) } }
        @MainActor public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.textField) }
    }
    public struct TextDidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UITextField
        public static var name: Notification.Name { UITextField.textDidChangeNotification }
        public var textField: UITextField
        public init(textField: UITextField) { self.textField = textField }
        @MainActor public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UITextField).map { Self(textField: $0) } }
        @MainActor public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.textField) }
    }
    public struct TextDidEndEditingMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UITextField
        public static var name: Notification.Name { UITextField.textDidEndEditingNotification }
        public var reason: UITextField.DidEndEditingReason?, textField: UITextField
        public init(reason: UITextField.DidEndEditingReason?, textField: UITextField) { (self.reason, self.textField) = (reason, textField) }
        @MainActor public static func makeMessage(_ n: Notification) -> Self? { (n.object as? UITextField).map { Self(reason: (n.userInfo?[UITextField.didEndEditingReasonUserInfoKey] as? Int).flatMap(DidEndEditingReason.init(rawValue:)), textField: $0) } }
        @MainActor public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: m.textField, userInfo: m.reason.map { [UITextField.didEndEditingReasonUserInfoKey: $0.rawValue] }) }
    }
}
extension UITextInputMode {
    public struct CurrentInputModeDidChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UITextInputMode
        public static var name: Notification.Name { UITextInputMode.currentInputModeDidChangeNotification }
        public init() {}
        @MainActor public static func makeMessage(_ n: Notification) -> Self? { Self() }
        @MainActor public static func makeNotification(_ m: Self) -> Notification { Notification(name: name) }
    }
}

/// What the six of the keyboard have in common: where it was and is going, and how.
public protocol _KeyboardMessage: NotificationCenter.MainActorMessage where Subject == UIScreen {
    var beginFrame: CGRect { get }
    var endFrame: CGRect { get }
    var animationDuration: TimeInterval { get }
    var animationCurve: UIView.AnimationCurve { get }
    var isLocal: Bool { get }
    var screen: UIScreen { get }
    @MainActor init(beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen)
}
extension _KeyboardMessage {
    @MainActor public static func makeMessage(_ n: Notification) -> Self? {
        guard let all = n.userInfo, let screen = n.object as? UIScreen ?? Optional(.main) else { return nil }
        func rect(_ k: String) -> CGRect { (all[k] as? NSValue)?.cgRectValue ?? .zero }
        return Self(beginFrame: rect(UIResponder.keyboardFrameBeginUserInfoKey), endFrame: rect(UIResponder.keyboardFrameEndUserInfoKey), animationDuration: all[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0, animationCurve: (all[UIResponder.keyboardAnimationCurveUserInfoKey] as? Int).flatMap(UIView.AnimationCurve.init(rawValue:)) ?? .easeInOut, isLocal: all[UIResponder.keyboardIsLocalUserInfoKey] as? Bool ?? true, screen: screen)
    }
    @MainActor public static func makeNotification(_ m: Self) -> Notification {
        Notification(name: name, object: m.screen, userInfo: [UIResponder.keyboardFrameBeginUserInfoKey: NSValue(cgRect: m.beginFrame), UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: m.endFrame), UIResponder.keyboardAnimationDurationUserInfoKey: m.animationDuration, UIResponder.keyboardAnimationCurveUserInfoKey: m.animationCurve.rawValue, UIResponder.keyboardIsLocalUserInfoKey: m.isLocal])
    }
}
extension UIResponder {
    public struct KeyboardWillShowMessage: _KeyboardMessage {
        public static var name: Notification.Name { UIResponder.keyboardWillShowNotification }
        public var beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen
        public init(beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen) { (self.beginFrame, self.endFrame, self.animationDuration, self.animationCurve, self.isLocal, self.screen) = (beginFrame, endFrame, animationDuration, animationCurve, isLocal, screen) }
    }
    public struct KeyboardDidShowMessage: _KeyboardMessage {
        public static var name: Notification.Name { UIResponder.keyboardDidShowNotification }
        public var beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen
        public init(beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen) { (self.beginFrame, self.endFrame, self.animationDuration, self.animationCurve, self.isLocal, self.screen) = (beginFrame, endFrame, animationDuration, animationCurve, isLocal, screen) }
    }
    public struct KeyboardWillHideMessage: _KeyboardMessage {
        public static var name: Notification.Name { UIResponder.keyboardWillHideNotification }
        public var beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen
        public init(beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen) { (self.beginFrame, self.endFrame, self.animationDuration, self.animationCurve, self.isLocal, self.screen) = (beginFrame, endFrame, animationDuration, animationCurve, isLocal, screen) }
    }
    public struct KeyboardDidHideMessage: _KeyboardMessage {
        public static var name: Notification.Name { UIResponder.keyboardDidHideNotification }
        public var beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen
        public init(beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen) { (self.beginFrame, self.endFrame, self.animationDuration, self.animationCurve, self.isLocal, self.screen) = (beginFrame, endFrame, animationDuration, animationCurve, isLocal, screen) }
    }
    public struct KeyboardWillChangeFrameMessage: _KeyboardMessage {
        public static var name: Notification.Name { UIResponder.keyboardWillChangeFrameNotification }
        public var beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen
        public init(beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen) { (self.beginFrame, self.endFrame, self.animationDuration, self.animationCurve, self.isLocal, self.screen) = (beginFrame, endFrame, animationDuration, animationCurve, isLocal, screen) }
    }
    public struct KeyboardDidChangeFrameMessage: _KeyboardMessage {
        public static var name: Notification.Name { UIResponder.keyboardDidChangeFrameNotification }
        public var beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen
        public init(beginFrame: CGRect, endFrame: CGRect, animationDuration: TimeInterval, animationCurve: UIView.AnimationCurve, isLocal: Bool, screen: UIScreen) { (self.beginFrame, self.endFrame, self.animationDuration, self.animationCurve, self.isLocal, self.screen) = (beginFrame, endFrame, animationDuration, animationCurve, isLocal, screen) }
    }
}

extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardWillShowMessage> { public static var keyboardWillShow: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardDidShowMessage> { public static var keyboardDidShow: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardWillHideMessage> { public static var keyboardWillHide: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardDidHideMessage> { public static var keyboardDidHide: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardWillChangeFrameMessage> { public static var keyboardWillChangeFrame: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIResponder.KeyboardDidChangeFrameMessage> { public static var keyboardDidChangeFrame: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextView.TextDidBeginEditingMessage> { public static var textDidBeginEditing: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextView.TextDidChangeMessage> { public static var textDidChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextView.TextDidEndEditingMessage> { public static var textDidEndEditing: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextField.TextDidBeginEditingMessage> { public static var textDidBeginEditing: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextField.TextDidChangeMessage> { public static var textDidChange: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextField.TextDidEndEditingMessage> { public static var textDidEndEditing: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UITextInputMode.CurrentInputModeDidChangeMessage> { public static var currentInputModeDidChange: Self { .init() } }
