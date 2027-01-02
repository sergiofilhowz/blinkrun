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

/// How sure somebody is who wrote down what was said.
@_foreign public nonisolated enum UITextAlternativeStyle: Int, Sendable { case none, lowConfidence }
/// What a keyboard proposes for an answer. Nobody proposes anything here.
@MainActor @preconcurrency open class UIInputSuggestion: NSObject { override init() { super.init() } }
@MainActor @preconcurrency open class UISmartReplySuggestion: UIInputSuggestion { open var smartReply: String { "" } }
/// What a keyboard makes of words that look for photos. This one guesses no such thing, and so nobody gets one.
@MainActor @preconcurrency public final class UIPhotoSearchSuggestion: UIInputSuggestion { public let whoValues: [String] = [], whatValues: [String] = [], whereValues: [String] = [], whenValues: [String] = [] }
/// Room that a text keeps for words that are still to come.
@MainActor @preconcurrency open class UITextPlaceholder: NSObject {
    private final class Gap: NSTextAttachment { override func image(forBounds b: CGRect, textContainer: NSTextContainer?, characterIndex: Int) -> UIImage? { UIImage() } }
    let mark: NSTextAttachment
    private weak var text: UITextView?
    init(_ s: CGSize, in v: UITextView) {
        (mark, text) = (Gap(), v)
        super.init()
        mark.bounds = CGRect(x: 0, y: 0, width: s.width, height: s.height > 0 ? s.height : v.font?.capHeight ?? 0)
    }
    var range: NSRange? {
        guard let s = text?.textStorage else { return nil }
        var at: NSRange?
        s.enumerateAttribute(.attachment, in: NSRange(location: 0, length: s.length), options: []) { v, r, stop in if v as AnyObject? === mark { at = r; stop.pointee = true } }
        return at
    }
    open var rects: [UITextSelectionRect] { range.flatMap { r in text?.selectionRects(for: Span(r)) } ?? [] }
}
/// A picture that stands for a letter, made by the keyboard of a person who drew one. There is no such keyboard here; what somebody kept of one
/// can be carried along, not seen.
open nonisolated class NSAdaptiveImageGlyph: NSObject, CTAdaptiveImageProviding, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// Its picture, within the room that is offered and in its middle
    public func image(forProposedSize s: CGSize, scaleFactor k: CGFloat, imageOffset: UnsafeMutablePointer<CGPoint>, imageSize: UnsafeMutablePointer<CGSize>) -> CGImage? {
        guard let i = UIImage(data: imageContent)?.cgImage, i.width > 0, i.height > 0 else { return nil }
        let by = min(s.width / CGFloat(i.width), s.height / CGFloat(i.height)), size = CGSize(width: CGFloat(i.width) * by, height: CGFloat(i.height) * by)
        (imageSize.pointee, imageOffset.pointee) = (size, CGPoint(x: (s.width - size.width) / 2, y: (s.height - size.height) / 2))
        return i
    }
    open class var supportsSecureCoding: Bool { true }
    open class var contentType: UTType { .heic }
    public let imageContent: Data
    public init(imageContent: Data) { self.imageContent = imageContent; super.init() }
    public required init(coder c: NSCoder) { imageContent = c.decodeObject(of: [NSData.self], forKey: "imageContent") as? Data ?? Data(); super.init() }
    open func encode(with c: NSCoder) { c.encode(imageContent as NSData, forKey: "imageContent") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open var contentIdentifier: String { unready("the name of a picture that stands for a letter (NSAdaptiveImageGlyph)") }
    open var contentDescription: String { unready("the words for a picture that stands for a letter (NSAdaptiveImageGlyph)") }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSAdaptiveImageGlyph)?.imageContent == imageContent }
    open override var hash: Int { imageContent.hashValue }
}
extension NSAttributedString.Key { public static let adaptiveImageGlyph = NSAttributedString.Key("CTAdaptiveImageProvider"), textHighlightStyle = NSAttributedString.Key("NSTextHighlightStyle"), textHighlightColorScheme = NSAttributedString.Key("NSTextHighlightColorScheme") }
extension Notification.Name { public static let unsupportedAttributeAddedNotification = Notification.Name("NSTextContentStorageUnsupportedAttributeAddedNotification") }
extension NSAttributedString {
    @_foreign("NSTextHighlightStyle") public nonisolated struct TextHighlightStyle: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let `default` = Self(rawValue: "NSTextHighlightStyleDefault")
    }
    @_foreign("NSTextHighlightColorScheme") public nonisolated struct TextHighlightColorScheme: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let `default` = Self(rawValue: "NSTextHighlightColorSchemeDefault"), purple = Self(rawValue: "NSTextHighlightColorSchemePurple"), pink = Self(rawValue: "NSTextHighlightColorSchemePink")
        public static let orange = Self(rawValue: "NSTextHighlightColorSchemeOrange"), mint = Self(rawValue: "NSTextHighlightColorSchemeMint"), blue = Self(rawValue: "NSTextHighlightColorSchemeBlue")
    }
    @_foreign("NSTextLayoutSectionKey") public nonisolated struct TextLayoutSectionKey: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let orientation = Self(rawValue: "NSTextLayoutSectionOrientation"), range = Self(rawValue: "NSTextLayoutSectionRange")
    }
}
extension AttributedString {
    public struct AdaptiveImageGlyph: Hashable, Codable, Sendable {
        let own: NSAdaptiveImageGlyph
        public init(from d: any Decoder) throws { unready("an AdaptiveImageGlyph from an archive or JSON") }
        public func encode(to e: any Encoder) throws { unready("an AdaptiveImageGlyph in an archive or JSON") }
        public init(_ g: NSAdaptiveImageGlyph) { own = g }
        public init(imageContent: Data) { own = NSAdaptiveImageGlyph(imageContent: imageContent) }
        public var imageContent: Data { own.imageContent }
        public var contentIdentifier: String { own.contentIdentifier }
        public var contentDescription: String { own.contentDescription }
        public static var contentType: UTType { NSAdaptiveImageGlyph.contentType }
    }
}
extension NSAdaptiveImageGlyph { public convenience init(_ g: AttributedString.AdaptiveImageGlyph) { self.init(imageContent: g.imageContent) } }
extension NSAttributedString {
    public convenience init(adaptiveImageGlyph g: NSAdaptiveImageGlyph, attributes a: [NSAttributedString.Key: Any] = [:]) { self.init(string: "\u{FFFC}", attributes: a.merging([.adaptiveImageGlyph: g]) { $1 }) }
}

/// Looks changed a little, as a keyboard or a menu does it
extension [NSAttributedString.Key: Any] {
    private var face: UIFont { self[.font] as? UIFont ?? .systemFont(ofSize: 17) }
    private var paragraph: NSMutableParagraphStyle { (self[.paragraphStyle] as? NSParagraphStyle ?? .default).mutableCopy() as! NSMutableParagraphStyle }
    func with(_ k: NSAttributedString.Key, _ v: Any) -> Self { var a = self; a[k] = v; return a }
    func hasTrait(_ t: UIFontDescriptor.SymbolicTraits) -> Bool { face.fontDescriptor.symbolicTraits.contains(t) }
    func withTrait(_ t: UIFontDescriptor.SymbolicTraits, _ on: Bool) -> Self {
        let f = face, d = f.fontDescriptor
        return with(.font, (f.isSystem ? d.own(signs: (on ? d.symbolicTraits.union(t) : d.symbolicTraits.subtracting(t)).rawValue, turning: t.rawValue) : d.withSymbolicTraits(on ? d.symbolicTraits.union(t) : d.symbolicTraits.subtracting(t))).map { UIFont(descriptor: $0, size: f.pointSize) } ?? f)
    }
    var isUnderlined: Bool { (self[.underlineStyle] as? Int ?? 0) != 0 }
    func underlined(_ on: Bool) -> Self { with(.underlineStyle, on ? 1 : 0) }
    func sized(_ k: CGFloat) -> Self { let f = face; return with(.font, f.withSize(f.pointSize * k)) }
    func aligned(_ a: NSTextAlignment) -> Self { let p = paragraph; p.alignment = a; return with(.paragraphStyle, p) }
    func turned(_ d: NSWritingDirection) -> Self { let p = paragraph; p.baseWritingDirection = d; return with(.paragraphStyle, p) }
}
extension NSMutableAttributedString {
    /// Each piece of other looks gets those made of its own.
    func setAttributes(of r: NSRange, _ f: ([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]) {
        var all: [(NSRange, [NSAttributedString.Key: Any])] = []
        enumerateAttributes(in: r) { a, r, _ in all.append((r, a)) }
        beginEditing()
        for (r, a) in all { setAttributes(f(a), range: r) }
        endEditing()
    }
}

extension UITextInput {
    /// A caret leans to what comes, but for one at the end of a line that goes on in the next.
    var usualAffinity: UITextStorageDirection {
        guard let r = selectedTextRange, compare(r.end, to: endOfDocument) != .orderedSame, tokenizer.isPosition(r.end, atBoundary: .line, inDirection: UITextDirection(rawValue: 0)), !tokenizer.isPosition(r.end, atBoundary: .paragraph, inDirection: UITextDirection(rawValue: 1)) else { return .forward }
        return .backward
    }
    func place(in r: UITextRange, _ n: Int) -> UITextPosition? { position(from: r.start, offset: n).flatMap { compare($0, to: r.end) == .orderedDescending || compare($0, to: r.start) == .orderedAscending ? nil : $0 } }
    /// The caret goes to the letter that is closest to where a finger has carried it.
    func carryCaret(_ c: CGRect, by d: CGPoint) {
        guard let to = closestPosition(to: CGPoint(x: c.midX + d.x, y: c.midY + d.y)) else { return }
        selectedTextRange = textRange(from: to, to: to)
    }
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

/// What a field gives away of itself, to be as it was later
struct TextState { let at: [Int]?, holds: Bool }

/// What else may have been said where a word stands
final class NSTextAlternatives: NSObject {
    let primaryString: String, alternativeStrings: [String]
    init(primaryString: String, alternativeStrings: [String]) { (self.primaryString, self.alternativeStrings) = (primaryString, alternativeStrings) }
    override var description: String { "<NSTextAlternatives: \(ObjectIdentifier(self))> primary <\(primaryString)> alternatives \(alternativeStrings as NSArray)" }
}
