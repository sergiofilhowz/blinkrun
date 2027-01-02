import CoreGraphics
import Foundation

// What belongs to writing beside the fields themselves: a controller whose view stands in for the keys, and what it has to do with the text;
// rules for passwords, words that a person has of their own, other readings of a word.

@MainActor @preconcurrency open class UITextInputPasswordRules: NSObject, NSCopying, NSSecureCoding {
    public nonisolated static var supportsSecureCoding: Bool { true }
    public nonisolated let passwordRulesDescriptor: String
    public init(descriptor d: String) { passwordRulesDescriptor = d; super.init() }
    public nonisolated required init?(coder c: NSCoder) { passwordRulesDescriptor = c.decodeObject(forKey: "descriptor") as? String ?? ""; super.init() }
    public nonisolated func encode(with c: NSCoder) { c.encode(passwordRulesDescriptor, forKey: "descriptor") }
    open nonisolated func copy(with zone: NSZone? = nil) -> Any { self }
}
@MainActor @preconcurrency open class UILexiconEntry: NSObject, NSCopying { public let documentText: String, userInput: String; init(_ d: String, _ u: String) { (documentText, userInput) = (d, u) }; open func copy(with zone: NSZone? = nil) -> Any { self } }
/// Names and abbreviations that somebody has on their phone. This one has none.
@MainActor @preconcurrency open class UILexicon: NSObject, NSCopying { public let entries: [UILexiconEntry] = []; open func copy(with zone: NSZone? = nil) -> Any { self } }
public final class UITextAlternatives: NSObject, Sendable {
    public let primaryString: String, alternativeStrings: [String]
    public init(primaryString p: String, alternativeStrings a: [String]) { (primaryString, alternativeStrings) = (p, a); super.init() }
}

/// The text that the keys of an app write into, as much as they see of it
@MainActor @preconcurrency public protocol UITextDocumentProxy: UIKeyInput {
    var documentContextBeforeInput: String? { get }
    var documentContextAfterInput: String? { get }
    var selectedText: String? { get }
    var documentInputMode: UITextInputMode? { get }
    var documentIdentifier: UUID { get }
    func adjustTextPosition(byCharacterOffset: Int)
    func setMarkedText(_ text: String, selectedRange: NSRange)
    func unmarkText()
}
private final class Written: NSObject, UITextDocumentProxy {
    let documentIdentifier = UUID()
    private var keys: (any UIKeyInput)? { UIWindow.seen.lazy.compactMap(\.first).first as? any UIKeyInput }
    private var text: (any UITextInput)? { keys as? any UITextInput }
    var hasText: Bool { keys?.hasText ?? false }
    func insertText(_ s: String) { keys?.insertText(s) }
    func deleteBackward() { keys?.deleteBackward() }
    private func part(_ f: (any UITextInput, UITextRange) -> UITextRange?) -> String? { guard let t = text, let r = t.selectedTextRange, let some = f(t, r), let s = t.text(in: some), !s.isEmpty else { return nil }; return s }
    var documentContextBeforeInput: String? { part { $0.textRange(from: $0.beginningOfDocument, to: $1.start) } }
    var documentContextAfterInput: String? { part { $0.textRange(from: $1.end, to: $0.endOfDocument) } }
    var selectedText: String? { part { $1 } }
    var documentInputMode: UITextInputMode? { UITextInputMode.activeInputModes.first }
    func adjustTextPosition(byCharacterOffset n: Int) {
        guard let t = text, let r = t.selectedTextRange else { return }
        let to = t.position(from: n < 0 ? r.start : r.end, offset: n) ?? (n < 0 ? t.beginningOfDocument : t.endOfDocument)
        t.selectedTextRange = t.textRange(from: to, to: to)
    }
    func setMarkedText(_ s: String, selectedRange r: NSRange) { text?.setMarkedText(s, selectedRange: r) }
    func unmarkText() { text?.unmarkText() }
}
/// Its view takes the place of the keys for who names it as its `inputViewController`.
@MainActor @preconcurrency open class UIInputViewController: UIViewController, UITextInputDelegate {
    open override var inputView: UIInputView? { get { viewIfLoaded as? UIInputView } set { view = newValue } }
    open override func loadView() { view = UIInputView(frame: .zero, inputViewStyle: .keyboard) }
    private let written = Written()
    open var textDocumentProxy: any UITextDocumentProxy { written }
    open var primaryLanguage: String?, hasDictationKey = false
    open var hasFullAccess: Bool { true }
    open var needsInputModeSwitchKey: Bool { false }
    open func dismissKeyboard() { UIWindow.seen.forEach { _ = $0.endEditing(true) } }
    open func advanceToNextInputMode() {}
    open func handleInputModeList(from v: UIView, with e: UIEvent) {}
    open func requestSupplementaryLexicon(completion: @escaping (UILexicon) -> Void) { DispatchQueue.main.async { completion(UILexicon()) } }
    open func selectionWillChange(_ i: (any UITextInput)?) {}
    open func selectionDidChange(_ i: (any UITextInput)?) {}
    open func textWillChange(_ i: (any UITextInput)?) {}
    open func textDidChange(_ i: (any UITextInput)?) {}
}

/// Which way a word was written; nobody says another here.
@MainActor @preconcurrency open class UITextInputContext: NSObject {
    public class func current() -> UITextInputContext { UITextInputContext() }
    open var isPencilInputExpected = false, isDictationInputExpected = false, isHardwareKeyboardInputExpected = false
}

@_foreign public nonisolated struct UIWritingToolsResultOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let plainText = Self(rawValue: 1), richText = Self(rawValue: 2), list = Self(rawValue: 4), table = Self(rawValue: 8), presentationIntent = Self(rawValue: 16) }
/// What a field gives away of itself, to be as it was later
struct TextState { let at: [Int]?, holds: Bool }
