@_spi(Modules) import Foundation
import CoreGraphics

@_foreign public nonisolated enum UIKeyboardType: Int, Sendable { case `default`, asciiCapable, numbersAndPunctuation, URL, numberPad, phonePad, namePhonePad, emailAddress, decimalPad, twitter, webSearch, asciiCapableNumberPad }
@_foreign public nonisolated enum UIKeyboardAppearance: Int, Sendable { case `default`, dark, light; public static let alert = Self.dark }
@_foreign public nonisolated enum UIReturnKeyType: Int, Sendable { case `default`, go, google, join, next, route, search, send, yahoo, done, emergencyCall, `continue` }
@_foreign public nonisolated enum UITextAutocapitalizationType: Int, Sendable { case none, words, sentences, allCharacters }
@_foreign public nonisolated enum UITextAutocorrectionType: Int, Sendable { case `default`, no, yes }
@_foreign public nonisolated enum UITextSpellCheckingType: Int, Sendable { case `default`, no, yes }
@_foreign public nonisolated enum UITextSmartQuotesType: Int, Sendable { case `default`, no, yes }
@_foreign public nonisolated enum UITextSmartDashesType: Int, Sendable { case `default`, no, yes }
@_foreign public nonisolated enum UITextSmartInsertDeleteType: Int, Sendable { case `default`, no, yes }
@_foreign public nonisolated enum UITextInlinePredictionType: Int, Sendable { case `default`, no, yes }
@_foreign public nonisolated struct UITextContentType: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let URL = Self(rawValue: "url"), username = Self(rawValue: "username"), password = Self(rawValue: "password"), newPassword = Self(rawValue: "new-password"), oneTimeCode = Self(rawValue: "one-time-code"), emailAddress = Self(rawValue: "email"), name = Self(rawValue: "name")
    public static let givenName = Self(rawValue: "given-name"), familyName = Self(rawValue: "family-name"), middleName = Self(rawValue: "additional-name"), namePrefix = Self(rawValue: "honorifix-prefix"), nameSuffix = Self(rawValue: "honorifix-suffix"), nickname = Self(rawValue: "nickname"), jobTitle = Self(rawValue: "organization-title"), organizationName = Self(rawValue: "organization"), location = Self(rawValue: "location"), fullStreetAddress = Self(rawValue: "street-address"), streetAddressLine1 = Self(rawValue: "address-line1"), streetAddressLine2 = Self(rawValue: "address-line2"), addressCity = Self(rawValue: "address-level2"), addressState = Self(rawValue: "address-level1"), addressCityAndState = Self(rawValue: "address-level1+2"), sublocality = Self(rawValue: "address-level3"), countryName = Self(rawValue: "country-name"), postalCode = Self(rawValue: "postal-code"), telephoneNumber = Self(rawValue: "tel"), creditCardNumber = Self(rawValue: "cc-number"), creditCardName = Self(rawValue: "cc-name"), creditCardGivenName = Self(rawValue: "cc-given-name"), creditCardMiddleName = Self(rawValue: "cc-additional-name"), creditCardFamilyName = Self(rawValue: "cc-family-name"), creditCardSecurityCode = Self(rawValue: "cc-csc"), creditCardExpiration = Self(rawValue: "cc-exp"), creditCardExpirationMonth = Self(rawValue: "cc-exp-month"), creditCardExpirationYear = Self(rawValue: "cc-exp-year"), creditCardType = Self(rawValue: "cc-type"), birthdate = Self(rawValue: "bday"), birthdateDay = Self(rawValue: "bday-day"), birthdateMonth = Self(rawValue: "bday-month"), birthdateYear = Self(rawValue: "bday-year"), dateTime = Self(rawValue: "date-time"), flightNumber = Self(rawValue: "flight-number"), cellularEID = Self(rawValue: "cellular-eid"), cellularIMEI = Self(rawValue: "cellular-imei"), cellularIMEI1 = Self(rawValue: "cellular-imei1"), cellularIMEI2 = Self(rawValue: "cellular-imei2"), cellularNAL = Self(rawValue: "cellular-nal"), shipmentTrackingNumber = Self(rawValue: "shipment-tracking-number") }
@_foreign public nonisolated enum UIWritingToolsBehavior: Int, Sendable { case none = -1, `default`, complete, limited }
@_foreign public nonisolated enum UITextMathExpressionCompletionType: Int, Sendable { case `default`, no, yes }

@objc @MainActor @preconcurrency public protocol UITextInputTraits: NSObjectProtocol {
    var autocapitalizationType: UITextAutocapitalizationType { get set }
    var autocorrectionType: UITextAutocorrectionType { get set }
    var spellCheckingType: UITextSpellCheckingType { get set }
    var smartQuotesType: UITextSmartQuotesType { get set }
    var smartDashesType: UITextSmartDashesType { get set }
    var smartInsertDeleteType: UITextSmartInsertDeleteType { get set }
    var inlinePredictionType: UITextInlinePredictionType { get set }
    var keyboardType: UIKeyboardType { get set }
    var keyboardAppearance: UIKeyboardAppearance { get set }
    var returnKeyType: UIReturnKeyType { get set }
    var enablesReturnKeyAutomatically: Bool { get set }
    var isSecureTextEntry: Bool { get set }
    var textContentType: UITextContentType! { get set }
    @objc optional var passwordRules: UITextInputPasswordRules? { get set }
    @objc optional var writingToolsBehavior: UIWritingToolsBehavior { get set }
    @objc optional var allowedWritingToolsResultOptions: UIWritingToolsResultOptions { get set }
    @objc optional var mathExpressionCompletionType: UITextMathExpressionCompletionType { get set }
    @objc optional var grammarCheckingType: UITextGrammarCheckingType { get set }
    @objc optional var conversationContext: UIConversationContext? { get set }
    @objc optional var allowsNumberPadPopover: Bool { get set }
}
@_foreign public nonisolated enum UITextGrammarCheckingType: Int, Sendable { case `default`, no, yes }
/// One that says nothing of a trait has the usual one.
extension UITextInputTraits {
    public var autocapitalizationType: UITextAutocapitalizationType { get { .sentences } set {} }
    public var autocorrectionType: UITextAutocorrectionType { get { .default } set {} }
    public var spellCheckingType: UITextSpellCheckingType { get { .default } set {} }
    public var smartQuotesType: UITextSmartQuotesType { get { .default } set {} }
    public var smartDashesType: UITextSmartDashesType { get { .default } set {} }
    public var smartInsertDeleteType: UITextSmartInsertDeleteType { get { .default } set {} }
    public var inlinePredictionType: UITextInlinePredictionType { get { .default } set {} }
    public var keyboardType: UIKeyboardType { get { .default } set {} }
    public var keyboardAppearance: UIKeyboardAppearance { get { .default } set {} }
    public var returnKeyType: UIReturnKeyType { get { .default } set {} }
    public var enablesReturnKeyAutomatically: Bool { get { false } set {} }
    public var isSecureTextEntry: Bool { get { false } set {} }
    public var textContentType: UITextContentType! { get { nil } set {} }
}
/// Who writes with keys or puts words down with a finger is a person, and a text view asks its delegate first. A program that writes into it knows what it does.
@MainActor enum Writer {
    private(set) static var isPerson = false
    static func person(_ f: () -> Void) { let was = isPerson; isPerson = true; defer { isPerson = was }; f() }
    static func writes(_ s: String, in i: any UIKeyInput) { person { i.insertText(s) } }
    static func erases(in i: any UIKeyInput) { person { i.deleteBackward() } }
}
@MainActor @preconcurrency public protocol UIKeyInput: UITextInputTraits { var hasText: Bool { get }; func insertText(_ text: String); func deleteBackward() }

@_foreign public nonisolated enum UITextLayoutDirection: Int, Sendable { case right = 2, left, up, down }
@_foreign public nonisolated enum UITextStorageDirection: Int, Sendable { case forward, backward }
@_foreign public nonisolated struct UITextDirection: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static func storage(_ d: UITextStorageDirection) -> Self { Self(rawValue: d.rawValue) }; public static func layout(_ d: UITextLayoutDirection) -> Self { Self(rawValue: d.rawValue) } }
@_foreign public nonisolated enum UITextGranularity: Int, Sendable { case character, word, sentence, paragraph, line, document }
@MainActor @preconcurrency open class UITextPosition: NSObject { @MainActor public override init() { super.init() } }
@MainActor @preconcurrency open class UITextRange: NSObject { @MainActor public override init() { super.init() }; open var start: UITextPosition { UITextPosition() }; open var end: UITextPosition { UITextPosition() }; open var isEmpty: Bool { true } }
@MainActor @preconcurrency open class UITextSelectionRect: NSObject { @MainActor public override init() { super.init() }; open var transform: CGAffineTransform { .identity }; open var rect: CGRect { .zero }; open var writingDirection: NSWritingDirection { .natural }; open var containsStart: Bool { false }; open var containsEnd: Bool { false }; open var isVertical: Bool { false } }
@MainActor @preconcurrency public protocol UITextInputDelegate: AnyObject { func selectionWillChange(_ i: (any UITextInput)?); func selectionDidChange(_ i: (any UITextInput)?); func textWillChange(_ i: (any UITextInput)?); func textDidChange(_ i: (any UITextInput)?); func conversationContext(_ context: UIConversationContext?, didChange i: (any UITextInput)?) }
extension UITextInputDelegate { public func conversationContext(_ context: UIConversationContext?, didChange i: (any UITextInput)?) {} }
@MainActor @preconcurrency public protocol UITextInputTokenizer: NSObjectProtocol {
    func rangeEnclosingPosition(_ p: UITextPosition, with: UITextGranularity, inDirection: UITextDirection) -> UITextRange?
    func isPosition(_ p: UITextPosition, atBoundary: UITextGranularity, inDirection: UITextDirection) -> Bool
    func position(from: UITextPosition, toBoundary: UITextGranularity, inDirection: UITextDirection) -> UITextPosition?
    func isPosition(_ p: UITextPosition, withinTextUnit: UITextGranularity, inDirection: UITextDirection) -> Bool
}
/// The letters, words, sentences, lines and paragraphs of whatever somebody writes in.
@MainActor @preconcurrency open class UITextInputStringTokenizer: NSObject, UITextInputTokenizer {
    fileprivate weak var input: (UIResponder & UITextInput)?
    public init(textInput: UIResponder & UITextInput) { input = textInput; super.init() }
    fileprivate func forward(_ d: UITextDirection) -> Bool { d.rawValue == UITextStorageDirection.forward.rawValue || d.rawValue == UITextLayoutDirection.right.rawValue || d.rawValue == UITextLayoutDirection.down.rawValue }
    fileprivate func text(_ i: UIResponder & UITextInput) -> NSString { (i.textRange(from: i.beginningOfDocument, to: i.endOfDocument).flatMap { i.text(in: $0) } ?? "") as NSString }
    /// What of that kind the letter after a place is in, or the one before it. Between words there is none.
    private func around(_ p: UITextPosition, _ g: UITextGranularity, _ d: UITextDirection) -> (range: NSRange, at: Int)? {
        guard let input else { return nil }
        let s = text(input), at = input.offset(from: input.beginningOfDocument, to: p), onward = forward(d)
        switch g {
        case .document: return s.length > 0 && (onward ? at < s.length : at > 0) ? (NSRange(location: 0, length: s.length), at) : nil
        case .line:
            // The letters that stand as high as the one that is asked about.
            guard onward ? at < s.length : at > 0, let p = input.position(from: input.beginningOfDocument, offset: onward ? at : at - 1), case let y = input.caretRect(for: p).midY, var r = TextBits.around(s, at, .paragraph, forward: onward) else { return nil }
            func high(_ i: Int) -> CGFloat { input.position(from: input.beginningOfDocument, offset: i).map { input.caretRect(for: $0).midY } ?? y }
            let end = NSMaxRange(r)
            var (low, top) = (r.location, onward ? at : at - 1)
            while low < top { let mid = (low + top) / 2; if high(mid) >= y - 1 { top = mid } else { low = mid + 1 } }
            r.location = low
            var (a, b) = (onward ? at : at - 1, end)
            while a < b { let mid = (a + b) / 2; if high(mid) > y + 1 { b = mid } else { a = mid + 1 } }
            r.length = a - low
            return (r, at)
        default: return TextBits.around(s, at, g == .character ? .letter : g == .word ? .word : g == .sentence ? .sentence : .paragraph, forward: onward).map { ($0, at) }
        }
    }
    private func place(_ i: Int) -> UITextPosition? { input.flatMap { $0.position(from: $0.beginningOfDocument, offset: i) } }
    open func rangeEnclosingPosition(_ p: UITextPosition, with g: UITextGranularity, inDirection d: UITextDirection) -> UITextRange? {
        guard let r = around(p, g, d)?.range, let a = place(r.location), let b = place(NSMaxRange(r)) else { return nil }
        return input?.textRange(from: a, to: b)
    }
    /// The end of what is before the place, or the start of what is after it, seen in that direction.
    open func isPosition(_ p: UITextPosition, atBoundary g: UITextGranularity, inDirection d: UITextDirection) -> Bool {
        let onward = forward(d), back = UITextDirection(rawValue: onward ? UITextStorageDirection.backward.rawValue : UITextStorageDirection.forward.rawValue)
        return around(p, g, back).map { onward ? NSMaxRange($0.range) == $0.at : $0.range.location == $0.at } ?? false
    }
    open func isPosition(_ p: UITextPosition, withinTextUnit g: UITextGranularity, inDirection d: UITextDirection) -> Bool { around(p, g, d) != nil }
    /// The next start or end of one.
    open func position(from p: UITextPosition, toBoundary g: UITextGranularity, inDirection d: UITextDirection) -> UITextPosition? {
        guard let input else { return nil }
        let onward = forward(d), whole = input.offset(from: input.beginningOfDocument, to: input.endOfDocument)
        var at = input.offset(from: input.beginningOfDocument, to: p)
        if let one = around(p, g, d) { return place(onward ? NSMaxRange(one.range) : one.range.location) }
        // Between two of them, the near end of the next.
        while onward ? at < whole : at > 0 { at += onward ? 1 : -1; if let q = place(at), let one = around(q, g, d) { return place(onward ? one.range.location : NSMaxRange(one.range)) } }
        return at == input.offset(from: input.beginningOfDocument, to: p) ? nil : place(at)
    }
}
/// That of the system's own fields and text views. No part of a text has the line break that it ends in, and a place before that is in what it ends;
/// a word ends at a low line, and emoji are words.
final class _UITextInputControllerTokenizer: UITextInputStringTokenizer {
    /// What a place is in, or nothing, where the next end of one is, or start, and whether one ends there, or starts.
    private typealias Found = (range: NSRange?, next: Int?, isEdge: Bool)
    private func found(_ p: UITextPosition, _ g: UITextGranularity, _ d: UITextDirection) -> Found {
        guard let input else { return (nil, nil, false) }
        let s = text(input), i = input.offset(from: input.beginningOfDocument, to: p), n = s.length, onward = forward(d)
        func whole(_ r: NSRange, _ onward: Bool) -> Found { (r, onward ? NSMaxRange(r) : r.location, i == (onward ? NSMaxRange(r) : r.location)) }
        switch g {
        case .document: return whole(NSRange(location: 0, length: n), onward)
        case .character:
            // Going on, only a letter of several units has places in it.
            let some = onward && i < n ? s.letter(at: i) : !onward && i > 0 ? s.letter(at: i - 1) : nil, starts = i < n ? s.letter(at: i) : nil
            if onward { return (some.flatMap { i + 1 < NSMaxRange($0) ? $0 : nil }, some.map { NSMaxRange($0) }, i > 0 && starts.map { $0.location == i } ?? true) }
            return (some, some?.location, starts.map { $0.location == i && $0.length > 1 } ?? false)
        default: break
        }
        // The paragraph without its line break.
        func around(_ i: Int) -> (range: NSRange, isEnded: Bool) {
            guard n > 0, i < n || TextBits.ending(s, NSRange(location: 0, length: n)) == 0 else { return (NSRange(location: n, length: 0), false) }
            let r = s.paragraphRange(for: NSRange(location: min(i, n - 1), length: 0)), end = TextBits.ending(s, r)
            return (NSRange(location: r.location, length: r.length - end), end > 0)
        }
        let (own, isEnded) = around(i), end = NSMaxRange(own)
        switch g {
        case .paragraph: return onward && i == end && !isEnded ? (nil, nil, true) : whole(own, onward)
        case .line:
            func high(_ i: Int) -> CGFloat { input.position(from: input.beginningOfDocument, offset: i).map { input.caretRect(for: $0).midY } ?? 0 }
            /// The first place of some that stands lower than that.
            func first(_ a: Int, _ b: Int, below y: CGFloat) -> Int { var (a, b) = (a, b); while a < b { let mid = (a + b) / 2; if high(mid) > y { b = mid } else { a = mid + 1 } }; return a }
            let y = high(i), from = first(own.location, i, below: y - 1)
            return whole(NSRange(location: from, length: first(i, end, below: y + 1) - from), onward)
        case .sentence:
            var all = TextBits.all(s, s.paragraphRange(for: NSRange(location: own.location, length: 0)), .sentence).map { NSRange(location: $0.location, length: min(end, NSMaxRange($0)) - $0.location) }.filter { $0.length > 0 }
            if all.isEmpty { all = [own] }
            if onward {
                let one = all.first { NSLocationInRange(i, $0) } ?? (isEnded && i == end ? all.last : nil)
                return (one, one.map { NSMaxRange($0) }, all.contains { $0.length > 0 && NSMaxRange($0) == i })
            }
            let one = all.first { $0.location < i && i <= NSMaxRange($0) }
            return (one, one?.location ?? (i > 0 ? NSMaxRange(around(i - 1).range) : nil), all.contains { $0.location == i })
        default:
            let all = words(s, own), edge = all.contains { (onward ? NSMaxRange($0) : $0.location) == i }
            if let one = all.first(where: { onward ? NSLocationInRange(i, $0) : $0.location < i && i <= NSMaxRange($0) }) { return (one, onward ? NSMaxRange(one) : one.location, edge) }
            if let one = onward ? all.first(where: { $0.location > i }) : all.last(where: { NSMaxRange($0) < i }) { return (nil, onward ? one.location : NSMaxRange(one), edge) }
            // In one of the next paragraphs, or of those before.
            var at = onward ? end + 1 : own.location - 1
            while onward ? at < n : at >= 0 {
                let r = around(at).range
                if let one = onward ? words(s, r).first : words(s, r).last { return (nil, onward ? one.location : NSMaxRange(one), edge) }
                at = onward ? NSMaxRange(r) + 1 : r.location - 1
            }
            return (nil, nil, edge)
        }
    }
    private func words(_ s: NSString, _ r: NSRange) -> [NSRange] {
        guard r.length > 0 else { return [] }
        var all: [NSRange] = [], at = r.location
        func signs(to end: Int) {
            while at < end {
                let one = s.letter(at: at)
                if let c = s.substring(with: one).unicodeScalars.first, c.properties.isEmojiPresentation || one.length > 1 && c.properties.isEmoji && c.value > 0xFF { all.append(one) }
                at = NSMaxRange(one)
            }
        }
        for one in TextBits.all(s, r, .word) {
            signs(to: one.location)
            var from = one.location
            for i in one.location..<NSMaxRange(one) where s.character(at: i) == 0x5F { if i > from { all.append(NSRange(location: from, length: i - from)) }; from = i + 1 }
            if NSMaxRange(one) > from { all.append(NSRange(location: from, length: NSMaxRange(one) - from)) }
            at = NSMaxRange(one)
        }
        signs(to: NSMaxRange(r))
        return all
    }
    override func rangeEnclosingPosition(_ p: UITextPosition, with g: UITextGranularity, inDirection d: UITextDirection) -> UITextRange? {
        guard let input, let r = found(p, g, d).range, let a = input.position(from: input.beginningOfDocument, offset: r.location), let b = input.position(from: input.beginningOfDocument, offset: NSMaxRange(r)) else { return nil }
        return input.textRange(from: a, to: b)
    }
    override func isPosition(_ p: UITextPosition, atBoundary g: UITextGranularity, inDirection d: UITextDirection) -> Bool { found(p, g, d).isEdge }
    override func isPosition(_ p: UITextPosition, withinTextUnit g: UITextGranularity, inDirection d: UITextDirection) -> Bool { found(p, g, d).range != nil }
    override func position(from p: UITextPosition, toBoundary g: UITextGranularity, inDirection d: UITextDirection) -> UITextPosition? { input.flatMap { i in found(p, g, d).next.flatMap { i.position(from: i.beginningOfDocument, offset: $0) } } }
}
@objc @MainActor @preconcurrency public protocol UITextInput: UIKeyInput {
    func text(in range: UITextRange) -> String?
    func replace(_ range: UITextRange, withText text: String)
    var selectedTextRange: UITextRange? { get set }
    var markedTextRange: UITextRange? { get }
    var markedTextStyle: [NSAttributedString.Key: Any]? { get set }
    func setMarkedText(_ text: String?, selectedRange: NSRange)
    func setAttributedMarkedText(_ text: NSAttributedString?, selectedRange: NSRange)
    func unmarkText()
    var beginningOfDocument: UITextPosition { get }
    var endOfDocument: UITextPosition { get }
    func textRange(from: UITextPosition, to: UITextPosition) -> UITextRange?
    func position(from: UITextPosition, offset: Int) -> UITextPosition?
    func position(from: UITextPosition, in: UITextLayoutDirection, offset: Int) -> UITextPosition?
    func compare(_ a: UITextPosition, to b: UITextPosition) -> ComparisonResult
    func offset(from: UITextPosition, to: UITextPosition) -> Int
    var inputDelegate: (any UITextInputDelegate)? { get set }
    var tokenizer: any UITextInputTokenizer { get }
    func position(within: UITextRange, farthestIn: UITextLayoutDirection) -> UITextPosition?
    func characterRange(byExtending: UITextPosition, in: UITextLayoutDirection) -> UITextRange?
    func baseWritingDirection(for: UITextPosition, in: UITextStorageDirection) -> NSWritingDirection
    func setBaseWritingDirection(_ d: NSWritingDirection, for: UITextRange)
    func firstRect(for: UITextRange) -> CGRect
    func caretRect(for: UITextPosition) -> CGRect
    func selectionRects(for: UITextRange) -> [UITextSelectionRect]
    func closestPosition(to: CGPoint) -> UITextPosition?
    func closestPosition(to: CGPoint, within: UITextRange) -> UITextPosition?
    func characterRange(at: CGPoint) -> UITextRange?
    func shouldChangeText(in: UITextRange, replacementText: String) -> Bool
    var textInputView: UIView { get }
    func editMenu(for range: UITextRange, suggestedActions: [UIMenuElement]) -> UIMenu?
    @objc optional var isEditable: Bool { get }
    @objc optional var selectionAffinity: UITextStorageDirection { get set }
    @objc optional var unobscuredContentRect: CGRect { get }
    @objc optional func caretTransform(for: UITextPosition) -> CGAffineTransform
    @objc optional func textStyling(at: UITextPosition, in: UITextStorageDirection) -> [NSAttributedString.Key: Any]?
    @objc optional func position(within: UITextRange, atCharacterOffset: Int) -> UITextPosition?
    @objc optional func characterOffset(of: UITextPosition, within: UITextRange) -> Int
    // A finger that carries the caret, which is longer than the others then.
    @objc optional func beginFloatingCursor(at: CGPoint)
    @objc optional func updateFloatingCursor(at: CGPoint)
    @objc optional func endFloatingCursor()
    // Words with looks of their own
    @objc optional func attributedText(in: UITextRange) -> NSAttributedString
    @objc optional func insertAttributedText(_ text: NSAttributedString)
    @objc optional func replace(_ range: UITextRange, withAttributedText: NSAttributedString)
    @objc optional var supportsAdaptiveImageGlyph: Bool { get set }
    @objc optional func insert(_ glyph: NSAdaptiveImageGlyph, replacementRange: UITextRange)
    // What was spoken, or what the keyboard proposes
    @objc optional func insertText(_ text: String, alternatives: [String], style: UITextAlternativeStyle)
    @objc optional func insert(_ suggestion: UIInputSuggestion)
    @objc optional func dictationRecordingDidEnd()
    @objc optional func dictationRecognitionFailed()
    @objc optional func insertDictationResult(_ all: [UIDictationPhrase])
    @objc optional var insertDictationResultPlaceholder: Any { get }
    @objc optional func frame(forDictationResultPlaceholder: Any) -> CGRect
    @objc optional func removeDictationResultPlaceholder(_ one: Any, willInsertResult: Bool)
    // Room for words that are still to come
    @objc optional func insertTextPlaceholder(with size: CGSize) -> UITextPlaceholder
    @objc optional func remove(_ placeholder: UITextPlaceholder)
    @objc optional func willPresentEditMenu(animator: any UIEditMenuInteractionAnimating)
    @objc optional func willDismissEditMenu(animator: any UIEditMenuInteractionAnimating)
    @objc optional func willPresentWritingTools()
    @objc optional func didDismissWritingTools()
}
extension UITextInput {
    public func setAttributedMarkedText(_ text: NSAttributedString?, selectedRange r: NSRange) { setMarkedText(text?.string, selectedRange: r) }
    public func editMenu(for range: UITextRange, suggestedActions all: [UIMenuElement]) -> UIMenu? { UIMenu(children: all) }
    public func shouldChangeText(in: UITextRange, replacementText: String) -> Bool { true }
    public var textInputView: UIView { self as! UIView }
}
@MainActor @preconcurrency public final class UITextInputAssistantItem: NSObject { public var leadingBarButtonGroups: [UIBarButtonItemGroup] = [], trailingBarButtonGroups: [UIBarButtonItemGroup] = [], allowsHidingShortcuts = true }
@MainActor @preconcurrency public final class UIDictationPhrase: NSObject { public let text: String, alternativeInterpretations: [String]?; init(_ t: String) { (text, alternativeInterpretations) = (t, nil) } }
@MainActor @preconcurrency public protocol UIInputViewAudioFeedback: NSObjectProtocol { var enableInputClicksWhenVisible: Bool { get } }
extension UIInputViewAudioFeedback { public var enableInputClicksWhenVisible: Bool { false } }
@MainActor @preconcurrency open class UIInputView: UIView {
    @_foreign public nonisolated enum Style: Int, Sendable { case `default`, keyboard }
    public let inputViewStyle: Style
    open var allowsSelfSizing = false
    public init(frame: CGRect, inputViewStyle: Style) { self.inputViewStyle = inputViewStyle; super.init(frame: frame) }
    public required init?(coder: NSCoder) { inputViewStyle = .default; super.init(coder: coder) }
}
/// The old menu of a selection: what the app adds to it, for who can do it.
@MainActor @preconcurrency public final class UIMenuItem: NSObject { public var title: String, action: Selector; public init(title: String, action: Selector) { (self.title, self.action) = (title, action) } }
@MainActor @preconcurrency public final class UIMenuController: NSObject {
    @_foreign public nonisolated enum ArrowDirection: Int, Sendable { case `default`, up, down, left, right }
    public nonisolated static let willShowMenuNotification = Notification.Name("UIMenuControllerWillShowMenuNotification"), didShowMenuNotification = Notification.Name("UIMenuControllerDidShowMenuNotification")
    public nonisolated static let willHideMenuNotification = Notification.Name("UIMenuControllerWillHideMenuNotification"), didHideMenuNotification = Notification.Name("UIMenuControllerDidHideMenuNotification"), menuFrameDidChangeNotification = Notification.Name("UIMenuControllerMenuFrameDidChangeNotification")
    private static let one = UIMenuController()
    public class var shared: UIMenuController { one }
    public var menuItems: [UIMenuItem]?, arrowDirection = ArrowDirection.default
    public private(set) var isMenuVisible = false
    /// Where it is on the screen.
    public var menuFrame: CGRect { frame }
    private func tell(_ n: Notification.Name) { NotificationCenter.default.post(name: n, object: self) }
    public func showMenu(from v: UIView, rect: CGRect) { shows(v, rect, animated: true) }
    /// It is there as soon as it says that it will be, and what is told after that is told once it stands or is gone.
    private func shows(_ v: UIView, _ rect: CGRect, animated: Bool) {
        let own = (menuItems ?? []).filter { v.target(forAction: $0.action, withSender: self) != nil }.map { UICommand(title: $0.title, action: $0.action) }, all = UIEditMenuInteraction.usual(v) + own
        guard !all.isEmpty else { return }
        Menus.words(UIMenu(children: all), at: rect, of: v, by: v, over: arrowDirection == .down ? true : arrowDirection == .up ? false : nil) { [weak self] in
            guard let self, isMenuVisible else { return }
            tell(Self.willHideMenuNotification)
            (isMenuVisible, frame) = (false, .zero)
            later { $0.tell(Self.didHideMenuNotification) }
        }
        (isMenuVisible, isAtOnce, frame) = (true, !animated, Menus.row)
        tell(Self.willShowMenuNotification)
        later { if $0.isMenuVisible { $0.tell(Self.didShowMenuNotification) } }
    }
    private var frame = CGRect.zero, isAtOnce = false
    private func later(_ f: @escaping (UIMenuController) -> Void) { if isAtOnce { f(self) } else { Frame.after(0.25) { f(self) } } }
    private weak var place: UIView?
    private var spot = CGRect.zero
    /// Where it is to come, before it is shown
    public func setTargetRect(_ r: CGRect, in v: UIView) { (spot, place) = (r, v) }
    public func setMenuVisible(_ on: Bool, animated: Bool) { if on { if let place { shows(place, spot, animated: animated) } } else { isAtOnce = !animated; if isMenuVisible { Menus.close() } } }
    public func hideMenu(from: UIView) { hideMenu() }
    public func hideMenu() { setMenuVisible(false, animated: true) }
    public func update() {}
}
@MainActor @preconcurrency public final class UITextInputMode: NSObject, NSSecureCoding { public let primaryLanguage: String?; init(_ l: String) { primaryLanguage = l }
    public init?(coder c: NSCoder) { primaryLanguage = c.decodeObject(of: NSString.self, forKey: "primaryLanguage") as String? }
    public nonisolated static var supportsSecureCoding: Bool { true }
    public nonisolated func encode(with c: NSCoder) { c.encode(primaryLanguage, forKey: "primaryLanguage") }
    /// The keyboards that there are: that of the phone's language, and the English one and emoji beside one that isn't written with Latin letters.
    static let all: [UITextInputMode] = KeyTongue.modes.map { UITextInputMode($0) }
    public class var activeInputModes: [UITextInputMode] { all }
    /// The one that is used
    static var now: UITextInputMode? { all.count > 1 && Keyboard.isAway ? all[1] : all.first }
    public nonisolated static let currentInputModeDidChangeNotification = Notification.Name("UITextInputCurrentInputModeDidChangeNotification") }
extension UIResponder { public var inputAssistantItem: UITextInputAssistantItem { UITextInputAssistantItem() } }

/// A place in one of the module's own texts, counted in UTF-16.
/// One that leans back is at the end of its line, and not at the start of the next, which is the same place in the text.
final class Place: UITextPosition { nonisolated let at: Int, leansBack: Bool; init(_ at: Int, leansBack: Bool = false) { (self.at, self.leansBack) = (at, leansBack); super.init() }; nonisolated override func isEqual(_ o: Any?) -> Bool { (o as? Place)?.at == at }; nonisolated override var hash: Int { at }; nonisolated override var description: String { "<_UITextKitTextPosition: \(whereabouts(self))> (\(at)F)" } }
final class Span: UITextRange {
    nonisolated let range: NSRange, leansBack: Bool
    init(_ r: NSRange, leansBack: Bool = false) { (range, self.leansBack) = (r, leansBack); super.init() }
    override var start: UITextPosition { Place(range.location, leansBack: leansBack) }
    override var end: UITextPosition { Place(NSMaxRange(range), leansBack: leansBack) }
    override var isEmpty: Bool { range.length == 0 }
    nonisolated override func isEqual(_ o: Any?) -> Bool { (o as? Span)?.range == range }
    nonisolated override var hash: Int { range.hashValue }
    nonisolated override var description: String { "<_UITextKitTextRange: \(whereabouts(self))> (\(range.location), \(range.length)) 1 textKit2 ranges" }
}

/// A piece of what is chosen.
private final class Picked: UITextSelectionRect {
    let own: CGRect, first: Bool, last: Bool, way: NSWritingDirection
    init(_ r: CGRect, first: Bool, last: Bool, _ way: NSWritingDirection = .natural) { (own, self.first, self.last, self.way) = (r, first, last, way); super.init() }
    override var writingDirection: NSWritingDirection { way }
    override var rect: CGRect { own }
    override var containsStart: Bool { first }
    override var containsEnd: Bool { last }
    nonisolated override var description: String { nonisolated(unsafe) let own = self; return MainActor.assumeIsolated { "<_UIMutableTextSelectionRect: \(whereabouts(own)); rect = \(NSCoder.string(for: own.own))>" } }
}

// MARK: The text view

@MainActor @preconcurrency public protocol UITextViewDelegate: UIScrollViewDelegate {
    func textViewShouldBeginEditing(_ v: UITextView) -> Bool
    func textViewShouldEndEditing(_ v: UITextView) -> Bool
    func textViewDidBeginEditing(_ v: UITextView)
    func textViewDidEndEditing(_ v: UITextView)
    func textView(_ v: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool
    func textView(_ v: UITextView, shouldChangeTextInRanges ranges: [NSValue], replacementText text: String) -> Bool
    func textViewDidChange(_ v: UITextView)
    func textViewDidChangeSelection(_ v: UITextView)
    func textView(_ v: UITextView, editMenuForTextIn range: NSRange, suggestedActions: [UIMenuElement]) -> UIMenu?
    func textView(_ v: UITextView, editMenuForTextInRanges ranges: [NSValue], suggestedActions: [UIMenuElement]) -> UIMenu?
    func textView(_ v: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction) -> UIAction?
    func textView(_ v: UITextView, menuConfigurationFor textItem: UITextItem, defaultMenu: UIMenu) -> UITextItem.MenuConfiguration?
    func textView(_ v: UITextView, textItemMenuWillDisplayFor textItem: UITextItem, animator: any UIContextMenuInteractionAnimating)
    func textView(_ v: UITextView, textItemMenuWillEndFor textItem: UITextItem, animator: any UIContextMenuInteractionAnimating)
    func textView(_ v: UITextView, shouldInteractWith URL: URL, in characterRange: NSRange, interaction: UITextItemInteraction) -> Bool
    func textView(_ v: UITextView, shouldInteractWith textAttachment: NSTextAttachment, in characterRange: NSRange, interaction: UITextItemInteraction) -> Bool
    func textView(_ v: UITextView, willPresentEditMenuWith animator: any UIEditMenuInteractionAnimating)
    func textView(_ v: UITextView, willDismissEditMenuWith animator: any UIEditMenuInteractionAnimating)
    func textView(_ v: UITextView, insertInputSuggestion: UIInputSuggestion)
    // There are no writing tools here, and the panel for looks isn't drawn yet.
    func textViewWritingToolsWillBegin(_ v: UITextView)
    func textViewWritingToolsDidEnd(_ v: UITextView)
    func textView(_ v: UITextView, writingToolsIgnoredRangesInEnclosingRange: NSRange) -> [NSValue]
    func textView(_ v: UITextView, willBeginFormattingWith: UITextFormattingViewController)
    func textView(_ v: UITextView, didBeginFormattingWith: UITextFormattingViewController)
    func textView(_ v: UITextView, willEndFormattingWith: UITextFormattingViewController)
    func textView(_ v: UITextView, didEndFormattingWith: UITextFormattingViewController)
}
extension UITextViewDelegate {
    public func textViewShouldBeginEditing(_ v: UITextView) -> Bool { true }
    public func textViewShouldEndEditing(_ v: UITextView) -> Bool { true }
    public func textViewDidBeginEditing(_ v: UITextView) {}
    public func textViewDidEndEditing(_ v: UITextView) {}
    public func textView(_ v: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool { true }
    // Who has the newer ones isn't asked the older ones.
    public func textView(_ v: UITextView, shouldChangeTextInRanges ranges: [NSValue], replacementText text: String) -> Bool { textView(v, shouldChangeTextIn: ranges.first?.rangeValue ?? v.selectedRange, replacementText: text) }
    public func textViewDidChange(_ v: UITextView) {}
    public func textViewDidChangeSelection(_ v: UITextView) {}
    public func textView(_ v: UITextView, editMenuForTextIn range: NSRange, suggestedActions: [UIMenuElement]) -> UIMenu? { nil }
    public func textView(_ v: UITextView, editMenuForTextInRanges ranges: [NSValue], suggestedActions: [UIMenuElement]) -> UIMenu? { textView(v, editMenuForTextIn: ranges.first?.rangeValue ?? v.selectedRange, suggestedActions: suggestedActions) }
    public func textView(_ v: UITextView, primaryActionFor textItem: UITextItem, defaultAction a: UIAction) -> UIAction? { a }
    public func textView(_ v: UITextView, menuConfigurationFor textItem: UITextItem, defaultMenu m: UIMenu) -> UITextItem.MenuConfiguration? { .init(menu: m) }
    public func textView(_ v: UITextView, textItemMenuWillDisplayFor textItem: UITextItem, animator: any UIContextMenuInteractionAnimating) {}
    public func textView(_ v: UITextView, textItemMenuWillEndFor textItem: UITextItem, animator: any UIContextMenuInteractionAnimating) {}
    public func textView(_ v: UITextView, shouldInteractWith URL: URL, in characterRange: NSRange, interaction: UITextItemInteraction) -> Bool { true }
    public func textView(_ v: UITextView, shouldInteractWith textAttachment: NSTextAttachment, in characterRange: NSRange, interaction: UITextItemInteraction) -> Bool { true }
    public func textView(_ v: UITextView, willPresentEditMenuWith animator: any UIEditMenuInteractionAnimating) {}
    public func textView(_ v: UITextView, willDismissEditMenuWith animator: any UIEditMenuInteractionAnimating) {}
    public func textView(_ v: UITextView, insertInputSuggestion: UIInputSuggestion) {}
    public func textViewWritingToolsWillBegin(_ v: UITextView) {}
    public func textViewWritingToolsDidEnd(_ v: UITextView) {}
    public func textView(_ v: UITextView, writingToolsIgnoredRangesInEnclosingRange: NSRange) -> [NSValue] { [] }
    public func textView(_ v: UITextView, willBeginFormattingWith: UITextFormattingViewController) {}
    public func textView(_ v: UITextView, didBeginFormattingWith: UITextFormattingViewController) {}
    public func textView(_ v: UITextView, willEndFormattingWith: UITextFormattingViewController) {}
    public func textView(_ v: UITextView, didEndFormattingWith: UITextFormattingViewController) {}
}
@_foreign public nonisolated struct UIDataDetectorTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let phoneNumber = Self(rawValue: 1), link = Self(rawValue: 2), address = Self(rawValue: 4), calendarEvent = Self(rawValue: 8), shipmentTrackingNumber = Self(rawValue: 16), flightNumber = Self(rawValue: 32), lookupSuggestion = Self(rawValue: 64), money = Self(rawValue: 128), physicalValue = Self(rawValue: 256), all = Self(rawValue: .max) }

extension UIScrollView {
    /// Scrolls up or down as little as it takes to have all of that in sight.
    fileprivate func follow(_ c: CGRect, in s: UIScrollView? = nil, animated: Bool = false) {
        let s = s ?? self, i = s.adjustedContentInset, high = s.bounds.height, now = s.contentOffset.y
        var y = now
        if c.maxY > y + high - i.bottom { y = c.maxY + i.bottom - high }
        if c.minY < y + i.top { y = c.minY - i.top }
        let to = CGPoint(x: s.contentOffset.x, y: min(max((y * 3).rounded() / 3, -i.top), max(-i.top, s.contentSize.height + i.bottom - high)))
        if y != now, to.y != now { s.setContentOffset(to, animated: animated) }
    }
}
extension UIView {
    /// Those that it is in scroll until that is in sight.
    fileprivate func reveals(_ r: CGRect, animated: Bool = false) {
        for v in sequence(first: self, next: \.superview).dropFirst() { if let s = v as? UIScrollView, s.isScrollEnabled, !(s.revealsByItself && self is UITextField) { s.follow(convert(r, to: s), animated: animated) } }
    }
    /// Who got the focus is brought there once the keys are told of, when an app has made room for them.
    fileprivate func comesIntoSight(_ r: @escaping () -> CGRect?) {
        guard window != nil else { return }
        DispatchQueue.main.async { [weak self] in if let self, self.isFirstResponder, self.window != nil, let r = r() { self.reveals(r, animated: UIView.areAnimationsEnabled) } }
    }
}

/// The words, the lines, the caret and the calls to its delegate are real.
@MainActor @preconcurrency open class UITextView: UIScrollView, UITextInput, UITextDraggable, UITextDroppable, UITextPasteConfigurationSupporting {
    /// SwiftUI's field that grows is one of these.
    @_spi(Modules) public var isField = false
    /// And this is what it shows as long as nothing is in it.
    @_spi(Modules) public var prompt: NSAttributedString? { didSet { if prompt != oldValue { setNeedsDisplay() } } }
    public let textStorage: NSTextStorage, textContainer: NSTextContainer
    let laying: NSLayoutManager
    /// What the system's help with writing goes through; an app's own kind of text view may say which class that is. Nobody helps here.
    open private(set) lazy var writingToolsCoordinator: UIWritingToolsCoordinator = { let c = (subclassForWritingToolsCoordinator as! UIWritingToolsCoordinator.Type).init(delegate: nil); addInteraction(c); return c }()
    open var subclassForWritingToolsCoordinator: AnyClass { UIWritingToolsCoordinator.self }
    open var isWritingToolsActive: Bool { false }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (nil, textStorage.string, []) }
    open var dataDetectorTypes: UIDataDetectorTypes = [] { didSet { if oldValue != dataDetectorTypes { looksForData() } } }
    /// What was found last, and in which text
    var finds: (text: String, types: UIDataDetectorTypes, all: [(range: NSRange, url: URL, what: NSTextCheckingResult)])?, isFinding = false
    /// Where it is only read, each paragraph is found by itself.
    override open var part: AskedPart? {
        guard Asked.isOn, !isField, textStorage.length > 0 else { return super.part }
        let all = textStorage.string as NSString
        if isEditable {
            // Here a link is as high as what is chosen, and where its first line is.
            let links = linked(in: NSRange(location: 0, length: all.length)).compactMap { r in parts(r).first.map { AskedPiece(self, .link, all.substring(with: r), $0) } }
            return links.isEmpty ? super.part : AskedPart(nil, links)
        }
        var at = 0, pieces: [NSObject] = []
        while at < all.length {
            var end = 0, last = 0
            all.getParagraphStart(nil, end: &end, contentsEnd: &last, for: NSRange(location: at, length: 0))
            let own = NSRange(location: at, length: last - at), inset = textContainerInset
            if own.length > 0 {
                // A link over several lines is tapped on its first one.
                var links: [NSObject] = []
                for r in linked(in: own) { let places = rows(r); if let one = places.first { links.append(AskedPiece(self, .link, all.substring(with: r), places.reduce(.null) { $0.union($1) }, point: convert(CGPoint(x: one.midX, y: one.midY), to: nil))) } }
                pieces.append(AskedPiece(self, .textView, all.substring(with: own).replacingOccurrences(of: "\u{FFFC}", with: ""), laying.words(of: own).offsetBy(dx: inset.left, dy: inset.top), in: links))
            }
            at = end
        }
        return AskedPart(nil, pieces)
    }
    public init(frame: CGRect, textContainer given: NSTextContainer?) {
        textContainer = given ?? NSTextContainer(size: CGSize(width: frame.width, height: .greatestFiniteMagnitude))
        let own = textContainer.textLayoutManager, text = own?.textContentManager
        laying = own?.inner ?? textContainer.layoutManager ?? NSLayoutManager()
        textStorage = (text as? NSTextContentStorage)?.textStorage ?? laying.textStorage ?? NSTextStorage()
        super.init(frame: frame)
        begins()
    }
    private func begins() {
        backgroundColor = .systemBackground
        textContainer.widthTracksTextView = true
        if let own = textContainer.textLayoutManager, let text = own.textContentManager { newer = (own, text); seenBy(own.textViewportLayoutController) }
        else if textContainer.layoutManager == nil { laying.startsParagraphsApart = true; laying.addTextContainer(textContainer) }
        laying.writes = true
        textContainer.reshaped = { [weak self] in
            guard let self else { return }
            // Only the older layout knows tables.
            if laying.startsParagraphsApart, textStorage.editedRange.location != NSNotFound, textStorage.hasTable(in: textStorage.editedRange) { _ = layoutManager }
            // Who gives what somebody writes after another look writes on in it, if nothing else was said.
            if !isOwn, textStorage.editedMask == .editedAttributes, NSLocationInRange(picked.length > 0 ? picked.location : max(0, picked.location - 1), textStorage.editedRange) { learn() }
            looksForData()
            setNeedsLayout()
            setNeedsDisplay()
            // One that doesn't scroll is as high as its words, if nothing else says how high it is.
            if !isScrollEnabled { invalidateIntrinsicContentSize() }
        }
        if newer == nil, laying.textStorage == nil { textStorage.addLayoutManager(laying) }
        choosing = Choosing(self)
    }
    var choosing: Choosing!
    private(set) var newer: (layout: NSTextLayoutManager, text: NSTextContentManager)?
    /// The newer text layout, unless the older one was wanted or asked for.
    open var textLayoutManager: NSTextLayoutManager? {
        guard laying.startsParagraphsApart else { return nil }
        if let newer { return newer.layout }
        let m = NSTextLayoutManager(around: laying, textContainer), t = NSTextContentStorage()
        t.textStorage = textStorage
        t.addTextLayoutManager(m)
        seenBy(m.textViewportLayoutController)
        newer = (m, t)
        return m
    }
    /// Who asks for it has the older text layout from then on, as on a phone.
    open var layoutManager: NSLayoutManager {
        if laying.startsParagraphsApart {
            laying.startsParagraphsApart = false
            if let newer { newer.text.removeTextLayoutManager(newer.layout); textContainer.textLayoutManager = nil; laying.overlay = [] }
            newer = nil
            laying.invalidateLayout(forCharacterRange: NSRange(), actualCharacterRange: nil)
            setNeedsDisplay()
        }
        return laying
    }
    private var shownViews: [UIView] = []
    /// The views that stand in the text for attachments.
    private func placeViews() {
        guard NSTextAttachment.hasOwn || !shownViews.isEmpty, let m = textLayoutManager else { return }
        var all: [UIView] = []
        m.enumerateTextLayoutFragments(from: nil) { f in
            for p in f.textAttachmentViewProviders {
                guard let v = p.view else { continue }
                let at = f.frameForTextAttachment(at: p.location).offsetBy(dx: f.layoutFragmentFrame.minX + corner.x, dy: f.layoutFragmentFrame.minY + corner.y)
                if v.superview !== self { addSubview(v) }
                if v.frame != at { v.frame = at }
                all.append(v)
            }
            return true
        }
        for v in shownViews where !all.contains(where: { $0 === v }) { v.removeFromSuperview() }
        shownViews = all
    }
    public override convenience init(frame: CGRect) { self.init(frame: frame, textContainer: nil) }
    public convenience init(usingTextLayoutManager newer: Bool) { self.init(frame: .zero, textContainer: nil); laying.startsParagraphsApart = newer }
    public required init?(coder: NSCoder) {
        (textContainer, laying, textStorage) = (NSTextContainer(size: CGSize(width: 0, height: .greatestFiniteMagnitude)), NSLayoutManager(), NSTextStorage())
        super.init(coder: coder)
        begins()
        coder.nib?.read(self)
    }

    private(set) weak var told: (any UITextViewDelegate)?
    open override var delegate: (any UITextViewDelegate)? { get { told } set { told = newValue; super.delegate = newValue } }
    private var marked: NSRange?, held = NSRange(location: 0, length: 0)
    /// What is chosen: the same letters by number when the app changes the text in its storage, and no more than there are.
    private var picked: NSRange {
        get { let n = textStorage.length; if NSMaxRange(held) > n { held = NSRange(location: min(held.location, n), length: max(0, min(held.length, n - held.location))) }; return held }
        set { held = newValue }
    }
    /// What stood where somebody is putting letters together: all of that is undone at once.
    private var beneath: NSAttributedString?
    open var text: String! {
        get { textStorage.string }
        set {
            var a = typingAttributes
            if newValue?.isEmpty == false, a[.foregroundColor] == nil { a[.foregroundColor] = UIColor.label }
            takes(NSAttributedString(string: newValue ?? "", attributes: a))
            if textStorage.length > 0 { typing = a }
            if _isWatched(self), bounds.width > 0 { measured() }
        }
    }
    open var attributedText: NSAttributedString! {
        get { NSAttributedString(attributedString: textStorage) }
        set { if newValue == nil, textStorage.length == 0 { saysNothing() }; takes(newValue ?? NSAttributedString(string: "")) }
    }
    private func saysNothing() { textStorage.edited([.editedCharacters, .editedAttributes], range: NSRange(location: 0, length: 0), changeInLength: 0) }
    /// Other words for all of them. One writes on after the last of them, and where there are none any more as the first of the old ones looked.
    private func takes(_ t: NSAttributedString) {
        let was = picked, now = NSRange(location: t.length, length: 0)
        if t.length == 0, textStorage.length > 0, was != now { held = now; marked = nil; learn() }
        // The same in place of the same is no change, of which nobody hears.
        if !textStorage.isEqual(to: t) {
            textStorage.beginEditing()
            textStorage.replaceCharacters(in: NSRange(location: 0, length: textStorage.length), with: t)
            if t.length == 0 { saysNothing() }
            textStorage.endEditing()
        }
        (marked, beneath) = (nil, nil)
        changes.removeAllActions()
        step = nil
        held = was
        if was != now { inputDelegate?.selectionWillChange(self); held = now; learn(); inputDelegate?.selectionDidChange(self); choosing.shows(); tells(change: false) }
        if _isWatched(self), bounds.width > 0 { measured() }
        if laying.startsParagraphsApart { laying.laysAtOnce() }
    }
    private func relook(_ k: NSAttributedString.Key, _ v: Any?) {
        let all = NSRange(location: 0, length: textStorage.length)
        // All of it has that already: no layout for it.
        if let v = v as? NSObject, typing[k] as? NSObject == v {
            var r = NSRange()
            if all.length == 0 || textStorage.attribute(k, at: 0, longestEffectiveRange: &r, in: all) as? NSObject == v && r == all { return }
        }
        if let v { textStorage.addAttribute(k, value: v, range: all) } else { textStorage.removeAttribute(k, range: all) }; typing[k] = v
    }
    /// The view's own looks are those that one writes with.
    open var font: UIFont? { get { typing[.font] as? UIFont } set { relook(.font, newValue) } }
    open var textColor: UIColor? { get { typing[.foregroundColor] as? UIColor } set { relook(.foregroundColor, newValue) } }
    open var textAlignment: NSTextAlignment {
        get { (typing[.paragraphStyle] as? NSParagraphStyle)?.alignment ?? .natural }
        set {
            func turned(_ p: Any?) -> NSParagraphStyle { let p = (p as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle(); p.alignment = newValue; return p }
            var all: [(NSRange, NSParagraphStyle)] = []
            textStorage.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: textStorage.length)) { p, r, _ in all.append((r, turned(p))) }
            textStorage.beginEditing()
            for (r, p) in all { textStorage.addAttribute(.paragraphStyle, value: p, range: r) }
            textStorage.endEditing()
            typing[.paragraphStyle] = turned(typing[.paragraphStyle])
        }
    }
    private var typing: [NSAttributedString.Key: Any] = [.foregroundColor: UIColor.label], isOwn = false
    /// What somebody says of them holds until the caret goes elsewhere.
    open var typingAttributes: [NSAttributedString.Key: Any] { get { typing } set { (typing, isOwn) = (newValue, true) } }
    /// What is written looks as what it comes after, or as what it takes the place of.
    private func learn() {
        guard marked == nil, textStorage.length > 0 else { return }
        // At the start of a paragraph one writes as what follows.
        let before = max(0, picked.location - 1), starts = picked.location < textStorage.length && [10, 13, 0x2029].contains((textStorage.string as NSString).character(at: before))
        var a = textStorage.attributes(at: picked.length > 0 || starts ? picked.location : before, effectiveRange: nil)
        a[.attachment] = nil
        (typing, isOwn) = (a, false)
    }
    private var ownLinks: [NSAttributedString.Key: Any]?, ownMarks: [NSAttributedString.Key: Any]?
    /// How links look, whatever is said of them in the text: as what can be tapped, if the app doesn't say it.
    open var linkTextAttributes: [NSAttributedString.Key: Any]! { get { ownLinks ?? [.foregroundColor: tintColor!] } set { ownLinks = newValue; laying.links = linkTextAttributes; setNeedsDisplay() } }
    open var textContainerInset = UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0), allowsEditingTextAttributes = false, usesStandardTextScaling = false
    /// All of it is chosen, and it has the keys, as soon as it says so and is on a screen; a finger chooses all of it again. What is written first takes its place.
    open var clearsOnInsertion = false { didSet { if clearsOnInsertion != oldValue { clears() } } }
    private func clears() { if clearsOnInsertion, window != nil { selectAll(nil); becomeFirstResponder() } }
    open override func didMoveToWindow() { super.didMoveToWindow(); clears() }
    @_foreign public nonisolated enum BorderStyle: Int, Sendable { case none; @available(iOS, unavailable) case roundedRect }
    open var isFindInteractionEnabled = false { didSet {
        guard isFindInteractionEnabled != oldValue else { return }
        if isFindInteractionEnabled { let i = UIFindInteraction(sessionDelegate: self); findInteraction = i; addInteraction(i) } else if let i = findInteraction { findInteraction = nil; removeInteraction(i) }
    } }
    open private(set) var findInteraction: UIFindInteraction?
    /// What a search has found in it, and which of them it is at; and whether that may be only looked at.
    final var found: [(range: NSRange, isNow: Bool)] = []
    @_spi(Modules) public final var keepsWords = false
    /// A phone has no other.
    open var borderStyle = BorderStyle.none
    open var adjustsFontForContentSizeCategory = false { didSet { grow() } }
    private func grow() {
        guard adjustsFontForContentSizeCategory else { return }
        var all: [(NSRange, UIFont)] = []
        textStorage.enumerateAttribute(.font, in: NSRange(location: 0, length: textStorage.length)) { f, r, _ in if let f = (f as? UIFont)?.again(traitCollection) { all.append((r, f)) } }
        for (r, f) in all { textStorage.addAttribute(.font, value: f, range: r) }
        if let f = font?.again(traitCollection) { typing[.font] = f }
    }
    override func traitsMayHaveChanged(deep: Bool) {
        super.traitsMayHaveChanged(deep: deep)
        grow()
        let own = traitCollection.resolvesNaturalAlignmentWithBaseWritingDirection
        if own != sides { sides = own; textLayoutManager?.resolvesNaturalAlignmentWithBaseWritingDirection = own }
    }
    /// Whether each paragraph begins at the side that its own words do, as the surroundings say.
    private var sides = true
    open var isEditable = true { didSet { if isEditable != oldValue { looksForData() } } }
    open var isSelectable = true { didSet { if isSelectable != oldValue { looksForData() } } }
    private var ownInput: UIView?, ownBar: UIView?
    open override var inputView: UIView? { get { ownInput } set { ownInput = newValue } }
    open override var inputAccessoryView: UIView? { get { ownBar } set { ownBar = newValue } }
    open var selectedRange: NSRange { get { picked } set { if isLent { return }; let whole = textStorage.length, at = min(max(0, newValue.location), whole); move(to: NSRange(location: at, length: min(newValue.length, whole - at))) } }
    private func move(to r: NSRange) { if r != picked { moves(to: r); tells(change: false) } }
    func moves(to r: NSRange) { guard r != picked else { return }; if (r.length == 0) != (caret != nil) { setNeedsLayout() }; (leans, step) = (nil, nil); inputDelegate?.selectionWillChange(self); picked = r; learn(); inputDelegate?.selectionDidChange(self); choosing.shows() }
    func tells(change: Bool) { if change { said() } else { told?.textViewDidChangeSelection(self) } }
    /// The lines go by the view's width, and its content is as tall as they are.
    open override func layoutSubviews() {
        super.layoutSubviews()
        fit()
        measured()
        // Who waits for the end of laying out hears of it now, and not once the view is drawn.
        if !isScrollEnabled, laying.delegate != nil { laying.ensureLayout(for: textContainer) }
        placeViews()
        standCaret()
        laysViewport()
        // The caret stays in sight when there is less room, as when the keyboard comes.
        let now = (size: bounds.size, inset: adjustedContentInset)
        defer { shownIn = now }
        if isFirstResponder, isEditable, isScrollEnabled, let was = shownIn, zip([was.size.width, was.size.height, was.inset.top, was.inset.bottom], [now.size.width, now.size.height, now.inset.top, now.inset.bottom]).contains(where: { abs($0 - $1) > 0.01 }) {
            // What was scrolled for want of room goes back once there is room for it.
            let most = max(-now.inset.top, contentSize.height + now.inset.bottom - bounds.height)
            if contentOffset.y > most { contentOffset.y = most }
            showCaret()
        }
    }
    private var shownIn: (size: CGSize, inset: UIEdgeInsets)?
    /// The caret is part of what the text view draws. A view stands where it is, for who looks for one.
    private var caret: CaretPlace?
    private func standCaret() {
        guard isFirstResponder, isEditable, picked.length == 0 else { caret?.removeFromSuperview(); caret = nil; return }
        if caret == nil { let c = CaretPlace(); caret = c; addSubview(c) }
        moveCaret()
    }
    private func moveCaret() {
        guard let caret else { return }
        let r = edge(picked.location), now = CGRect(x: r.minX - 1, y: r.minY, width: 2, height: r.height)
        if caret.frame != now { caret.frame = now }
    }
    /// Scrolls as little as it takes to have all of the caret in sight; a view that doesn't scroll is brought there by those around it.
    private func showCaret() {
        guard window != nil, bounds.height > 0 else { return }
        let c = caretRect(for: Place(NSMaxRange(picked)))
        guard !isScrollEnabled else { return follow(c, in: self) }
        if !isField { reveals(lineOfCaret) }
    }
    /// The line that the caret is in, with a little room over and under it; the last one, as long as nothing is in it, has that of the text too.
    private var lineOfCaret: CGRect {
        let at = NSMaxRange(picked), r = spot(at), isNew = at == (text as NSString).length && at > 0 && (text as NSString).character(at: at - 1) == 10
        return CGRect(x: r.minX, y: r.minY - 4, width: 2, height: r.height + 8 + (isNew ? textContainerInset.bottom : 0))
    }
    private var measuring = false
    /// Whoever asks how large the content is has it with the words that there are now, laid out again or not.
    open override var contentSize: CGSize { get { if window != nil, bounds.width > 0 { measured() }; return super.contentSize } set { super.contentSize = newValue } }
    private func measured() {
        guard !measuring else { return }
        guard isScrollEnabled else { if super.contentSize != bounds.size { super.contentSize = bounds.size }; return }
        measuring = true
        defer { measuring = false }
        let h = laying.usedRect(for: textContainer).maxY + textContainerInset.top + textContainerInset.bottom, s = CGSize(width: bounds.width, height: h.rounded(.up))
        if super.contentSize != s { super.contentSize = s }
    }
    open override var isScrollEnabled: Bool { didSet { if isScrollEnabled != oldValue { clipsToBounds = isScrollEnabled; fit(); invalidateIntrinsicContentSize(); setNeedsLayout() } } }
    /// The text has the room that the view has: without an end below where it scrolls, and else as high as the view, which leaves out what doesn't fit.
    private func fit() {
        if textContainer.heightTracksTextView == isScrollEnabled { textContainer.heightTracksTextView = !isScrollEnabled; if isScrollEnabled { textContainer.size.height = .greatestFiniteMagnitude } }
        var s = textContainer.size
        if textContainer.widthTracksTextView, s.width != max(0, bounds.width - textContainerInset.left - textContainerInset.right) { s = CGSize(width: max(0, bounds.width - textContainerInset.left - textContainerInset.right), height: .greatestFiniteMagnitude) }
        if !isScrollEnabled { s.height = max(0, bounds.height - textContainerInset.top - textContainerInset.bottom) }
        if textContainer.size != s { textContainer.size = s }
    }
    private var corner: CGPoint { CGPoint(x: textContainerInset.left, y: textContainerInset.top - laying.head) }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        fit()
        let holes = found.isEmpty ? [] : found.flatMap { parts($0.range) }.filter { $0.intersects(bounds) }.map { $0.insetBy(dx: -2 / 3.0, dy: 0) }, isDark = traitCollection.userInterfaceStyle == .dark
        for r in holes { list.fill(.rounded(r, 5.5), .color(UIColor(white: isDark ? 0.2 : 1, alpha: 1).cgColor)) }
        if isFirstResponder, picked.length > 0, !choosing.isQuiet {
            // One shape, since the pieces of two lines touch.
            let p = CGMutablePath()
            for r in parts(picked) { p.addRect(r) }
            list.fill(.path(p), .color(Looks.choice(self)))
        }
        (laying.links, laying.marks) = (linkTextAttributes, markedLetters())
        if textStorage.length == 0, let prompt, prompt.length > 0 {
            let f = font ?? .systemFont(ofSize: 17)
            // However long it is, it has one line.
            seen { prompt.write(prompt.lines(width: textContainer.size.width, atMost: 1, font: f), at: CGPoint(x: textContainerInset.left, y: textContainerInset.top), font: f, color: Looks.ink(.placeholderText, traitCollection), into: list) }
        }
        let all = laying.glyphRange(forBoundingRect: bounds.offsetBy(dx: -corner.x, dy: -corner.y), in: textContainer)
        if all.length > 0 {
            // By the layout manager, which may be an app's own.
            let ctx = CGContext(marksIn: bounds.size)
            seen {
                UIGraphicsPushContext(ctx)
                let before = NSTextAttachment.drawnIn
                NSTextAttachment.drawnIn = textContainer
                defer { NSTextAttachment.drawnIn = before }
                if let m = newer?.layout, m.isDrawnByFragments { m.draw(all, at: corner, in: ctx) } else {
                    marks(all, at: corner)
                    laying.drawBackground(forGlyphRange: all, at: corner)
                    laying.drawGlyphs(forGlyphRange: all, at: corner)
                }
                UIGraphicsPopContext()
            }
            ctx.write(into: list)
        }
        if !found.isEmpty { veil(holes, isDark, into: list) }
        if isFirstResponder, isEditable, picked.length == 0 { moveCaret(); Looks.caret(into: list, in: edge(picked.location), of: self) }
    }
    /// While words are found all else is darker, and the one that it is at stands over it in yellow.
    private func veil(_ holes: [CGRect], _ isDark: Bool, into list: DisplayList) {
        list.layer()
        list.fill(.rect(bounds), .color(UIColor(white: 0, alpha: isDark ? 0.48 : 0.2).cgColor))
        for r in holes { list.fill(.rounded(r, 5.5), .color(.black), blend: .destinationOut) }
        list.restore()
        for one in found where one.isNow {
            for r in parts(one.range) where r.intersects(bounds) {
                let r = r.insetBy(dx: -4, dy: -3), ground = Outline.rounded(r, 6)
                list.shadow(ground, .zero, sigma: 6, UIColor(white: 0, alpha: 0.15).cgColor)
                list.fill(ground, .color(UIColor(displayP3Red: 1, green: 221 / 255.0, blue: 0, alpha: 1).cgColor))
            }
            let ctx = CGContext(marksIn: bounds.size), was = laying.marks
            laying.marks = was + [(one.range, [.foregroundColor: UIColor.black])]
            seen { UIGraphicsPushContext(ctx); laying.drawGlyphs(forGlyphRange: one.range, at: corner); UIGraphicsPopContext() }
            laying.marks = was
            list.layer(opacity: 0.75)
            ctx.write(into: list)
            list.restore()
        }
    }
    // MARK: Words marked as with a pen
    /// How those look that have no colours by name
    open var textHighlightAttributes: [NSAttributedString.Key: Any]! { get { ownMarks ?? [.foregroundColor: tintColor!, NSAttributedString.Key("NSTextHighlightOutlineColor"): UIColor.secondarySystemFill] } set { ownMarks = newValue; setNeedsDisplay() } }
    /// All of them that can be seen, in one.
    open func drawTextHighlightBackground(for r: NSTextRange, origin: CGPoint) {
        guard let ctx = UIGraphicsGetCurrentContext(), let a = r.location as? Mark, let b = r.endLocation as? Mark else { return }
        ground(NSRange(location: a.at, length: b.at - a.at), at: origin, in: ctx)
    }
    private func marks(_ g: NSRange, at corner: CGPoint) {
        let r = NSIntersectionRange(laying.characterRange(forGlyphRange: g, actualGlyphRange: nil), NSRange(location: 0, length: textStorage.length))
        var any = false
        textStorage.enumerateAttribute(.textHighlightStyle, in: r, options: []) { v, _, stop in if v != nil { any = true; stop.pointee = true } }
        if any, let one = NSTextRange(location: Mark(r.location), end: Mark(NSMaxRange(r))) { drawTextHighlightBackground(for: one, origin: corner) }
    }
    /// Some of its letters alone, where they are.
    func letters(_ r: NSRange, into list: DisplayList, scale: CGFloat) {
        let ctx = CGContext(marksIn: bounds.size)
        seen {
            UIGraphicsPushContext(ctx)
            laying.drawGlyphs(forGlyphRange: laying.glyphRange(forCharacterRange: r, actualCharacterRange: nil), at: corner)
            UIGraphicsPopContext()
        }
        ctx.write(into: list)
    }
    open func scrollRangeToVisible(_ r: NSRange) {
        layoutIfNeeded()
        let one = laying.boundingRect(forGlyphRange: r, in: textContainer), line = (r.length == 0 ? laying.caret(r.location) : one).offsetBy(dx: corner.x, dy: corner.y), i = adjustedContentInset
        let top = contentOffset.y + i.top, bottom = contentOffset.y + bounds.height - i.bottom
        // To whole px, as all that is scrolled.
        let k = max(1, traitCollection.displayScale)
        func goes(_ y: CGFloat) { contentOffset.y = (y * k).rounded() / k }
        if line.minY < top { goes(max(-i.top, line.minY - i.top)) } else if line.maxY > bottom { goes(min(max(-i.top, contentSize.height + i.bottom - bounds.height), line.maxY + i.bottom - bounds.height)) }
    }

    private lazy var changes = { let c = Changes(); c.of = self; return c }()
    /// What goes back with one step leaves all chosen that came back.
    private final class Changes: UndoManager {
        weak var of: UITextView?
        override func undoNestedGroup() {
            of?.back = nil
            if let of { of.looksOnce { super.undoNestedGroup() } } else { super.undoNestedGroup() }
            if let of, let (r, n) = of.back, n > 1 { of.move(to: r) }
            of?.back = nil
        }
    }
    private var back: (range: NSRange, count: Int)?
    /// The last letters that were written one after the other, or taken away: they go back all at once.
    private final class Step { var old: NSAttributedString, new: NSRange; init(_ o: NSAttributedString, _ n: NSRange) { (old, new) = (o, n) } }
    private var step: Step?
    open override var undoManager: UndoManager? { changes }
    open override var canBecomeFirstResponder: Bool { (isEditable || isSelectable) && isUserInteractionEnabled }
    @discardableResult open override func becomeFirstResponder() -> Bool {
        if isFirstResponder { return true }
        if isEditable, told?.textViewShouldBeginEditing(self) == false { return false }
        guard super.becomeFirstResponder() else { return false }
        choosing.comes()
        setNeedsLayout()
        if !isScrollEnabled, !isField { comesIntoSight { [weak self] in self?.lineOfCaret } }
        if isEditable { told?.textViewDidBeginEditing(self); NotificationCenter.default.post(name: UITextView.textDidBeginEditingNotification, object: self) }
        return true
    }
    @discardableResult open override func resignFirstResponder() -> Bool {
        guard isFirstResponder else { return true }
        if isEditable, told?.textViewShouldEndEditing(self) == false { return false }
        guard super.resignFirstResponder() else { return false }
        choosing.goes()
        setNeedsLayout()
        if isEditable { told?.textViewDidEndEditing(self); NotificationCenter.default.post(name: UITextView.textDidEndEditingNotification, object: self) }
        return true
    }

    // MARK: Typing
    /// The app is asked of what was `chosen`, also where a blank goes with it.
    private func put(_ s: String, in r: NSRange, chosen: NSRange? = nil, asking: Bool = true, looks: NSAttributedString? = nil, bare: Bool = false, marks: Bool = false, typed: Bool = false) {
        if asking, !typed || Writer.isPerson, told?.textView(self, shouldChangeTextInRanges: [NSValue(range: chosen ?? r)], replacementText: s) == false { return }
        if let marked, marked != r { unmarkText() }
        // A menu that is open goes as soon as somebody writes.
        choosing.close()
        let was = picked, old = beneath ?? textStorage.attributedSubstring(from: r), new = NSRange(location: r.location, length: s.utf16.count), words = NSMutableAttributedString(string: s, attributes: bare ? [:] : typingAttributes)
        looks?.enumerateAttributes(in: NSRange(location: 0, length: new.length)) { a, r, _ in words.addAttributes(a, range: r) }
        inputDelegate?.textWillChange(self)
        textStorage.replaceCharacters(in: r, with: words)
        inputDelegate?.textDidChange(self)
        (marked, beneath) = marks && new.length > 0 ? (new, old) : (nil, nil)
        let last = step
        if marked == nil, old.length + new.length > 0 {
            if typed, let last, old.length == 0, last.new.length > 0, r.location == NSMaxRange(last.new) { last.new.length += new.length }
            else if typed, let last, new.length == 0, last.new.length == 0, NSMaxRange(r) == last.new.location {
                let all = NSMutableAttributedString(attributedString: old); all.append(last.old)
                (last.old, last.new.location) = (all, r.location)
            } else {
                let now = Step(old, new)
                changes.registerUndo(withTarget: self) { $0.restore(now.old, in: now.new) }
                step = typed ? now : nil
            }
        }
        let kept = step, to = NSRange(location: NSMaxRange(new), length: 0)
        // At the end of the words it went back with them, and that is told too.
        moves(to: to)
        if to != was { tells(change: false) }
        step = kept
        said()
        if laying.startsParagraphsApart { laying.laysAtOnce() }
        if isFirstResponder { showCaret() }
    }
    private func restore(_ t: NSAttributedString, in r: NSRange) {
        let isBack = changes.isUndoing
        step = nil
        guard NSMaxRange(r) <= textStorage.length, told?.textView(self, shouldChangeTextInRanges: [NSValue(range: r)], replacementText: t.string) != false else { return }
        let old = textStorage.attributedSubstring(from: r), new = NSRange(location: r.location, length: t.length)
        textStorage.replaceCharacters(in: r, with: t)
        changes.registerUndo(withTarget: self) { $0.restore(old, in: new) }
        // What comes back is chosen, and after what is done again one writes on.
        moves(to: isBack ? new : NSRange(location: NSMaxRange(new), length: 0))
        tells(change: false); tells(change: false)
        if isBack {
            let was = back.map { one in one.range.location >= NSMaxRange(r) ? NSRange(location: one.range.location + new.length - r.length, length: one.range.length) : one.range }
            back = (was.map { NSUnionRange($0, new) } ?? new, (back?.count ?? 0) + 1)
        }
        said()
    }
    /// They take their looks along.
    func carry(_ r: NSRange, to i: Int) {
        let words = textStorage.attributedSubstring(from: r), new = NSRange(location: i > r.location ? i - r.length : i, length: r.length)
        inputDelegate?.textWillChange(self)
        textStorage.beginEditing()
        textStorage.deleteCharacters(in: r)
        textStorage.insert(words, at: new.location)
        textStorage.endEditing()
        inputDelegate?.textDidChange(self)
        changes.registerUndo(withTarget: self) { $0.carry(new, to: i > r.location ? r.location : NSMaxRange(r)); $0.tells(change: false); $0.said() }
        moves(to: NSRange(location: NSMaxRange(new), length: 0))
        setNeedsLayout()
    }
    private func said() { setNeedsLayout(); told?.textViewDidChange(self); NotificationCenter.default.post(name: UITextView.textDidChangeNotification, object: self); findsAnew() }
    /// Where somebody looks for words, those of another text are others. Of several changes in a row only the last one counts.
    private var looks = (holds: 0, again: false)
    private func findsAnew() { if looks.holds > 0 { looks.again = true } else { findInteraction?.changed() } }
    final func looksOnce(_ f: () -> Void) {
        looks.holds += 1
        f()
        looks.holds -= 1
        if looks.holds == 0, looks.again { looks.again = false; findsAnew() }
    }
    open var hasText: Bool { textStorage.length > 0 }
    open func insertText(_ s: String) { put(s, in: marked ?? picked, typed: true) }
    /// What a key takes that isn't chosen
    func erases(_ r: NSRange, apart: Bool) { put("", in: apart ? alone(r, whatever: true) : r, typed: true) }
    open func deleteBackward() {
        if let marked { return put("", in: marked, typed: true) }
        guard picked.length == 0 else { return put("", in: alone(picked), chosen: picked, typed: true) }
        guard picked.location > 0 else { return }
        put("", in: (textStorage.string as NSString).deleted(at: picked.location - 1), typed: true)
    }
    open override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        // Who isn't being written in does none of it but to find.
        switch action.name {
        case "copy:": isFirstResponder && picked.length > 0
        case "cut:": isFirstResponder && picked.length > 0 && isEditable
        case "paste:", "pasteAndMatchStyle:": isFirstResponder && isEditable && isSelectable && UIPasteboard.general.numberOfItems > 0
        case "select:", "selectAll:": isFirstResponder && isEditable && hasText && picked.length == 0
        case "find:", "findNext:", "findPrevious:": findInteraction != nil
        case "findAndReplace:": findInteraction != nil && isEditable
        case "useSelectionForFind:": findInteraction != nil && picked.length > 0
        case "toggleBoldface:", "toggleItalics:", "toggleUnderline:", "increaseSize:", "decreaseSize:", "alignLeft:", "alignCenter:", "alignRight:", "alignJustified:": isFirstResponder && isEditable && isSelectable && allowsEditingTextAttributes
        // Nobody writes from the right with the keyboards that there are.
        case "makeTextWritingDirectionLeftToRight:", "makeTextWritingDirectionRightToLeft:": false
        default: super.canPerformAction(action, withSender: sender)
        }
    }
    /// New looks for what is chosen, or for all of its paragraphs, and for what is written next: undone it goes back under this name.
    private func alter(_ name: String, paragraphs: Bool = false, _ f: ([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]) {
        let r = paragraphs ? (textStorage.string as NSString).paragraphRange(for: picked) : picked, next = f(typingAttributes)
        recast(r, f)
        changes.setActionName(String(system: name))
        typingAttributes = next
    }
    /// The last of the chosen letters says whether all get it or lose it, and what is written next goes by itself.
    private func toggle(_ name: String, _ has: ([NSAttributedString.Key: Any]) -> Bool, _ f: ([NSAttributedString.Key: Any], Bool) -> [NSAttributedString.Key: Any]) {
        let gets = picked.length > 0 && !has(textStorage.attributes(at: NSMaxRange(picked) - 1, effectiveRange: nil)), next = f(typingAttributes, !has(typingAttributes))
        alter(name) { f($0, gets) }
        typingAttributes = next
    }
    private func toggle(_ name: String, _ t: UIFontDescriptor.SymbolicTraits) { toggle(name, { $0.hasTrait(t) }) { $0.withTrait(t, $1) } }
    open override func toggleBoldface(_ sender: Any?) { toggle("Bold", .traitBold) }
    open override func toggleItalics(_ sender: Any?) { toggle("Italic", .traitItalic) }
    open override func toggleUnderline(_ sender: Any?) { toggle("Underline", { $0.isUnderlined }) { $0.underlined($1) } }
    open override func increaseSize(_ sender: Any?) { alter("Bigger") { $0.sized(1.16) } }
    open override func decreaseSize(_ sender: Any?) { alter("Smaller") { $0.sized(1 / 1.16) } }
    open override func alignLeft(_ sender: Any?) { alter("Align Left", paragraphs: true) { $0.aligned(.left) } }
    open override func alignCenter(_ sender: Any?) { alter("Center", paragraphs: true) { $0.aligned(.center) } }
    open override func alignRight(_ sender: Any?) { alter("Align Right", paragraphs: true) { $0.aligned(.right) } }
    open override func alignJustified(_ sender: Any?) { alter("Justify", paragraphs: true) { $0.aligned(.justified) } }
    /// Which way one writes isn't a change of the text: nobody hears of it, and it can't be undone.
    private func turn(_ d: NSWritingDirection) {
        let r = (textStorage.string as NSString).paragraphRange(for: picked), next = typingAttributes.turned(d)
        textStorage.setAttributes(of: r) { $0.turned(d) }
        typingAttributes = next
        setNeedsLayout()
    }
    open override func makeTextWritingDirectionLeftToRight(_ sender: Any?) { turn(.leftToRight) }
    open override func makeTextWritingDirectionRightToLeft(_ sender: Any?) { turn(.rightToLeft) }
    /// The words alone, as one writes here.
    open override func pasteAndMatchStyle(_ sender: Any?) { if isEditable, let all = UIPasteboard.general.strings, !all.isEmpty { pastes(apart(all, at: picked).all) } }
    open override func find(_ sender: Any?) { findInteraction?.presentFindNavigator(showingReplace: false) }
    open override func findAndReplace(_ sender: Any?) { findInteraction?.presentFindNavigator(showingReplace: true) }
    open override func findNext(_ sender: Any?) { findInteraction?.findNext() }
    open override func findPrevious(_ sender: Any?) { findInteraction?.findPrevious() }
    open override func useSelectionForFind(_ sender: Any?) { if picked.length > 0 { findInteraction?.searchText = (text as NSString).substring(with: picked) } }
    open override func copy(_ sender: Any?) { if picked.length > 0 { UIPasteboard.general.string = (text as NSString).substring(with: picked) } }
    open override func cut(_ sender: Any?) { copy(sender); if isEditable { put("", in: alone(picked), chosen: picked) } }
    open override func paste(_ sender: Any?) { if isEditable, let all = UIPasteboard.general.strings, !all.isEmpty { pastes(apart(all, at: picked).all) } }
    /// Words that come from elsewhere: the delegate is asked, and they go back by themselves.
    func pastes(_ s: String) { put(s, in: marked ?? picked) }
    // Chosen in the menu, that one comes back.
    open override func selectAll(_ sender: Any?) { selectedRange = NSRange(location: 0, length: textStorage.length); if sender is UICommand { choosing.open() } }
    open override func select(_ sender: Any?) { move(to: choosing.word(picked.location)); if sender is UICommand { choosing.open() } }

    // MARK: As the keyboard sees it
    open weak var inputDelegate: (any UITextInputDelegate)?
    open lazy var tokenizer: any UITextInputTokenizer = _UITextInputControllerTokenizer(textInput: self)
    open var textInputView: UIView { self }
    private func at(_ p: UITextPosition) -> Int { (p as! Place).at }
    private func range(_ r: UITextRange) -> NSRange { (r as? Span)?.range ?? NSRange(location: at(r.start), length: at(r.end) - at(r.start)) }
    open func text(in r: UITextRange) -> String? { (text as NSString).substring(with: range(r)) }
    open func replace(_ r: UITextRange, withText s: String) { put(s, in: range(r), asking: false) }
    open var selectedTextRange: UITextRange? { get { Span(picked, leansBack: picked.length == 0 && leans == .backward) } set { if let newValue { selectedRange = range(newValue) } } }
    open var markedTextRange: UITextRange? { marked.map { Span($0) } }
    open var markedTextStyle: [NSAttributedString.Key: Any]?
    open func setMarkedText(_ s: String?, selectedRange inside: NSRange) { mark(s ?? "", nil, inside) }
    open func setAttributedMarkedText(_ s: NSAttributedString?, selectedRange inside: NSRange) { mark(s?.string ?? "", s, inside) }
    private func mark(_ s: String, _ looks: NSAttributedString?, _ inside: NSRange) {
        let r = marked ?? picked
        put(s, in: r, looks: looks, marks: true)
        if marked != nil || s.isEmpty { move(to: NSRange(location: r.location + inside.location, length: inside.length)) }
    }
    open func unmarkText() {
        guard let new = marked, let old = beneath else { return }
        (marked, beneath) = (nil, nil)
        changes.registerUndo(withTarget: self) { $0.restore(old, in: new) }
    }
    /// Of views that share a layout the first one answers for all of the text, and the others know no place in it.
    private var isLent: Bool { laying.textContainers.count > 1 && laying.textContainers[0] !== textContainer }
    open var beginningOfDocument: UITextPosition { Place(0) }
    open var endOfDocument: UITextPosition { Place(isLent ? 0 : textStorage.length) }
    open func textRange(from a: UITextPosition, to b: UITextPosition) -> UITextRange? { isLent ? nil : Span(NSRange(location: min(at(a), at(b)), length: abs(at(b) - at(a)))) }
    open func position(from p: UITextPosition, offset: Int) -> UITextPosition? { let to = at(p) + offset; return !isLent && (0...textStorage.length).contains(to) ? Place(to) : nil }
    /// To the right is on in a paragraph that goes to the right, and back in one that goes to the left; by whole letters.
    open func position(from p: UITextPosition, in d: UITextLayoutDirection, offset: Int) -> UITextPosition? {
        guard d == .right || d == .left else { return beside(p, d == .down ? offset : -offset) }
        let s = text as NSString, onward = isOnward(p, d) == (offset >= 0)
        var i = at(p)
        for _ in 0..<abs(offset) {
            guard onward ? i < s.length : i > 0 else { return nil }
            let one = s.letter(at: onward ? i : i - 1)
            i = onward ? NSMaxRange(one) : one.location
        }
        return Place(i)
    }
    private func isOnward(_ p: UITextPosition, _ d: UITextLayoutDirection) -> Bool { d == .down || d != .up && (d == .right) != laying.isLeftward(paragraphAt: min(at(p), max(0, textStorage.length - 1))) }
    /// The place under this one, or over it, so many lines away.
    private func beside(_ p: UITextPosition, _ lines: Int) -> UITextPosition? { let c = caretRect(for: p), y = c.midY + CGFloat(lines) * c.height; return y < 0 ? beginningOfDocument : y > laying.usedRect(for: textContainer).maxY + corner.y ? endOfDocument : closestPosition(to: CGPoint(x: c.minX, y: y)) }
    open func compare(_ a: UITextPosition, to b: UITextPosition) -> ComparisonResult { at(a) < at(b) ? .orderedAscending : at(a) > at(b) ? .orderedDescending : .orderedSame }
    open func offset(from a: UITextPosition, to b: UITextPosition) -> Int { at(b) - at(a) }
    open func position(within r: UITextRange, farthestIn d: UITextLayoutDirection) -> UITextPosition? { isOnward(r.start, d) ? r.end : r.start }
    open func characterRange(byExtending p: UITextPosition, in d: UITextLayoutDirection) -> UITextRange? { textRange(from: p, to: isOnward(p, d) ? endOfDocument : beginningOfDocument) }
    open func baseWritingDirection(for p: UITextPosition, in d: UITextStorageDirection) -> NSWritingDirection { let i = d == .backward ? at(p) - 1 : at(p); return i >= 0 && i < textStorage.length ? (textStorage.attribute(.paragraphStyle, at: i, effectiveRange: nil) as? NSParagraphStyle)?.baseWritingDirection ?? .natural : .natural }
    /// Of the paragraphs that a range is in.
    open func setBaseWritingDirection(_ d: NSWritingDirection, for r: UITextRange) {
        let all = (text as NSString).paragraphRange(for: range(r))
        guard all.length > 0 else { return }
        textStorage.enumerateAttribute(.paragraphStyle, in: all) { v, part, _ in let p = (v as? NSParagraphStyle ?? .default).mutableCopy() as! NSMutableParagraphStyle; p.baseWritingDirection = d; textStorage.addAttribute(.paragraphStyle, value: p, range: part) }
        setNeedsLayout()
        setNeedsDisplay()
    }
    /// Whole letters: one that the range ends in isn't there, and one that it begins in is.
    /// The letter at a place with its marks, and the consonants that a sign between them makes one in the scripts of India.
    private static func joined(_ s: NSString, _ i: Int) -> NSRange {
        func joins(_ i: Int) -> Bool { i > 0 && i < s.length && [0x94D, 0x9CD, 0xACD, 0xB4D, 0xC4D, 0xD4D].contains(s.character(at: i - 1)) && s.character(at: i) >> 7 == s.character(at: i - 1) >> 7 }
        var r = s.letter(at: i)
        while joins(r.location) { r = NSUnionRange(s.letter(at: r.location - 1), r) }
        while joins(NSMaxRange(r)) { r = NSUnionRange(r, s.letter(at: NSMaxRange(r))) }
        return r
    }
    private func pieces(_ r: UITextRange) -> [CGRect] {
        fit()
        let s = text as NSString, whole = range(r)
        func begin(_ i: Int) -> Int { i < s.length ? s.letter(at: i).location : i }
        var all = NSRange(location: begin(whole.location), length: 0)
        all.length = begin(NSMaxRange(whole)) - all.location
        // The older layout takes all of the letters that are joined where it begins and where it ends.
        if !laying.startsParagraphsApart, whole.length > 0 { all = NSUnionRange(Self.joined(s, whole.location), Self.joined(s, NSMaxRange(whole) - 1)) }
        let a = all.location
        guard all.length > 0 else { return [] }
        var out: [CGRect] = []
        // Those in another view's container are told as they stand there.
        for c in laying.textContainers { laying.enumerateEnclosingRects(forGlyphRange: all, withinSelectedGlyphRange: all, in: c) { one, _ in out.append(one.offsetBy(dx: self.corner.x, dy: self.corner.y)) } }
        guard !laying.startsParagraphsApart, laying.isLeftward(paragraphAt: a) else { return out }
        // The older layout has those of a line as they are read.
        return out.enumerated().sorted { $0.element.minY != $1.element.minY ? $0.offset < $1.offset : $0.element.minX > $1.element.minX }.map(\.element)
    }
    open func firstRect(for r: UITextRange) -> CGRect { r.isEmpty ? caretRect(for: r.start) : shown(pieces(r)).first ?? .null }
    /// Where the next letter goes, as its line is laid out.
    fileprivate func spot(_ i: Int) -> CGRect { fit(); return (textStorage.length == 0 ? bare : laying.caret(i)).offsetBy(dx: corner.x, dy: corner.y) }
    /// The end of the line before a place, where that is the start of one that it goes on in.
    private func endOfLine(_ i: Int) -> CGRect {
        let r = spot(i)
        guard i > 0, i < textStorage.length, (text as NSString).character(at: i - 1) != 10 else { return r }
        let before = spot(i - 1)
        guard before.minY < r.minY - 1, let end = pieces(Span(NSRange(location: i - 1, length: 1))).first?.maxX else { return r }
        return CGRect(x: min(end, textContainer.size.width - textContainer.lineFragmentPadding + corner.x), y: before.minY, width: before.width, height: before.height)
    }
    /// Where the first letter will go, and as high as that will be.
    private var bare: CGRect {
        let pad = textContainer.lineFragmentPadding, room = max(0, textContainer.size.width - 2 * pad), l = NSAttributedString(string: "x", attributes: typing).lines(font: typing[.font] as? UIFont ?? .bare)
        guard let one = l.lines.first else { return laying.caret(0) }
        let p = typing[.paragraphStyle] as? NSParagraphStyle, side = p?.alignment ?? .natural, isEndless = room <= 0 || room > 1e6
        return CGRect(x: pad + (side == .left || side == .justified || isEndless ? p?.firstLineHeadIndent ?? 0 : side == .center ? room / 2 : side == .right || effectiveUserInterfaceLayoutDirection == .rightToLeft ? room : p?.firstLineHeadIndent ?? 0), y: 0, width: 2, height: one.ascent + one.descent + one.named)
    }
    /// A place that isn't laid out, because the view is too low for it.
    private func isHidden(_ i: Int) -> Bool { !laying.isWhole && i >= NSMaxRange(laying.glyphRange(for: laying.textContainers.last ?? textContainer)) }
    /// The caret is as thick as two points, in the middle of where the letter goes, and a point higher than its line at both ends.
    open func caretRect(for p: UITextPosition) -> CGRect { if isLent { return .zero }; let r = (p as? Place)?.leansBack == true ? endOfLine(at(p)) : spot(at(p)); return isHidden(at(p)) ? CGRect(x: 0, y: -1, width: laying.startsParagraphsApart ? 0 : 2, height: px(5.0 / 3)) : CGRect(x: isField ? max(0, px(r.minX - 1)) : px(r.minX - 1), y: px(r.minY - 1), width: 2, height: px(r.height + 1.99, .down)) }
    /// What is chosen, as an app is told of it: on whole px, and a little over the first of its lines and under the last.
    private func shown(_ all: [CGRect]) -> [CGRect] {
        guard let first = all.first?.minY, let last = all.last?.minY else { return [] }
        return all.map { r in let top = px(r.minY) - (r.minY == first ? 1 : 0); return CGRect(x: px(r.minX), y: top, width: px(r.maxX) - px(r.minX), height: px(r.maxY) + (r.minY == last ? 2.0 / 3 : 0) - top) }
    }
    /// The start is at the side of its line where its paragraph begins, and the end at the other side of its own. The older layout has both as
    /// pieces of their own, which have no width.
    open func selectionRects(for r: UITextRange) -> [UITextSelectionRect] {
        let all = r.isEmpty ? [] : shown(pieces(r)), from = at(r.start), to = at(r.end)
        guard let top = all.first?.minY, let low = all.last?.minY else { return r.isEmpty ? [] : [Picked(.null, first: false, last: false, .leftToRight)] }
        guard laying.startsParagraphsApart else {
            func edge(_ i: Int, _ off: CGFloat, first: Bool) -> Picked { let c = spot(i); return Picked(CGRect(x: px(c.minX) + off, y: px(c.minY - 1), width: 0, height: px(max(c.height, laying.height(at: i, whole: first)) + 2, .down)), first: first, last: !first, .leftToRight) }
            return all.map { Picked($0, first: false, last: false, .leftToRight) } + [edge(from, -2.0 / 3, first: true), edge(to, 1.0 / 3, first: false)]
        }
        func isLeftward(_ i: Int) -> Bool { laying.isLeftward(paragraphAt: i) }
        let firsts = all.indices.filter { all[$0].minY == top }, lasts = all.indices.filter { all[$0].minY == low }, start = isLeftward(from) ? firsts.last : firsts.first, end = isLeftward(to - 1) ? lasts.first : lasts.last
        return all.enumerated().map { Picked($1, first: $0 == start, last: $0 == end, isLeftward(from) ? .rightToLeft : .leftToRight) }
    }
    open func closestPosition(to p: CGPoint) -> UITextPosition? { if isLent { return nil }; fit(); return Place(laying.closest(CGPoint(x: p.x - corner.x, y: p.y - corner.y), in: textContainer)) }
    open func closestPosition(to p: CGPoint, within r: UITextRange) -> UITextPosition? { closestPosition(to: p).map { Place(min(max(at($0), at(r.start)), at(r.end))) } }
    open func characterRange(at p: CGPoint) -> UITextRange? {
        // The one before the place that is closest: measured.
        guard hasText, let to = closestPosition(to: p), at(to) > 0 else { return nil }
        return Span((text as NSString).letter(at: at(to) - 1))
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { fits(size) }
    /// What it asks for itself among constraints isn't what an app's own `sizeThatFits` says.
    private func fits(_ size: CGSize) -> CGSize {
        let i = textContainerInset, was = textContainer.size, wide = size.width > 0 && size.width < 1e6 ? max(0, size.width - i.left - i.right) : .greatestFiniteMagnitude
        // What is laid out already, and whole, needn't be again.
        if was.width != wide || was.height < 1e6 && !laying.isWhole { textContainer.size = CGSize(width: wide, height: .greatestFiniteMagnitude) }
        defer { if textContainer.size != was { textContainer.size = was } }
        let used = laying.usedRect(for: textContainer), px = traitCollection.displayScale > 0 ? traitCollection.displayScale : Phone.current.scale
        // The older way to lay out text doesn't count what a shape has free above the first line.
        let high = textStorage.length == 0 ? font.map { $0.lineHeight + (laying.usesFontLeading ? max(0, $0.leading) : 0) } ?? used.height : laying.startsParagraphsApart ? used.maxY : used.height
        return CGSize(width: textStorage.length == 0 ? 0 : ((min(used.width, textContainer.size.width) + i.left + i.right) * px - 0.001).rounded(.up) / px + 0, height: ((high + i.top + i.bottom) * px - 0.001).rounded(.up) / px)
    }
    open override var intrinsicContentSize: CGSize { isScrollEnabled ? CGSize(width: UIView.noIntrinsicMetric, height: UIView.noIntrinsicMetric) : fits(CGSize(width: room ?? laid ?? 0, height: 0)) }
    private var room: CGFloat?
    /// The width that it was given last by what ties it, for which it says its size from then on.
    private var laid: CGFloat?
    override var roomGiven: CGFloat? { get { room } set { if let newValue { laid = newValue }; room = newValue } }
    override var wrapsWords: Bool { !isScrollEnabled }

    open var conversationContext: UIConversationContext?, allowsNumberPadPopover = true, grammarCheckingType = UITextGrammarCheckingType.default

    // MARK: What else a keyboard, a finger or an app asks of it
    open var selectionAffinity: UITextStorageDirection { get { leans ?? usualAffinity } set { leans = newValue } }
    fileprivate var leans: UITextStorageDirection? { didSet { if leans != oldValue { setNeedsDisplay() } } }
    open func caretTransform(for: UITextPosition) -> CGAffineTransform { .identity }
    private var floats: (finger: CGPoint, caret: CGRect)?
    open func beginFloatingCursor(at p: CGPoint) { floats = selectedTextRange.map { (p, caretRect(for: $0.start)) } }
    open func updateFloatingCursor(at p: CGPoint) { if let floats { carryCaret(floats.caret, by: CGPoint(x: p.x - floats.finger.x, y: p.y - floats.finger.y)) } }
    open func endFloatingCursor() { floats = nil }
    /// What else may have been said stays with the words.
    open func insertText(_ s: String, alternatives: [String], style: UITextAlternativeStyle) {
        put(s, in: marked ?? picked, asking: false, looks: NSAttributedString(string: s, attributes: [NSAttributedString.Key("NSTextAlternatives"): NSTextAlternatives(primaryString: s, alternativeStrings: alternatives)]))
    }
    open func insertDictationResult(_ all: [UIDictationPhrase]) { insertText(all.map(\.text).joined()) }
    open func willPresentWritingTools() {}
    open func didDismissWritingTools() {}
    open func willPresentEditMenu(animator a: any UIEditMenuInteractionAnimating) { told?.textView(self, willPresentEditMenuWith: a) }
    open func willDismissEditMenu(animator a: any UIEditMenuInteractionAnimating) { told?.textView(self, willDismissEditMenuWith: a) }
    open func insert(_ s: UIInputSuggestion) { told?.textView(self, insertInputSuggestion: s) }
    open func textStyling(at p: UITextPosition, in d: UITextStorageDirection) -> [NSAttributedString.Key: Any]? {
        let n = textStorage.length, i = d == .backward ? at(p) - 1 : at(p)
        return (n == 0 ? typing : textStorage.attributes(at: min(max(0, i), n - 1), effectiveRange: nil)).filter { [.font, .foregroundColor, .backgroundColor].contains($0.key) }
    }
    open func attributedText(in r: UITextRange) -> NSAttributedString { textStorage.attributedSubstring(from: range(r)) }
    open func insertAttributedText(_ s: NSAttributedString) { put(s.string, in: marked ?? picked, asking: false, looks: s) }
    /// What is put in place of words keeps to its own looks, and has none that it doesn't say.
    open func replace(_ r: UITextRange, withAttributedText s: NSAttributedString) { put(s.string, in: range(r), asking: false, looks: s, bare: true) }
    open func insert(_ g: NSAdaptiveImageGlyph, replacementRange r: UITextRange) { replace(r, withAttributedText: NSAttributedString(adaptiveImageGlyph: g, attributes: typingAttributes)) }
    /// Room for words to come is a picture of nothing, in the line or, if it says how high it is, a paragraph of its own.
    open func insertTextPlaceholder(with s: CGSize) -> UITextPlaceholder {
        let one = UITextPlaceholder(s, in: self), r = picked, mark = NSMutableAttributedString(attachment: one.mark)
        mark.addAttributes(typingAttributes, range: NSRange(location: 0, length: 1))
        inputDelegate?.textWillChange(self)
        textStorage.replaceCharacters(in: r, with: mark)
        inputDelegate?.textDidChange(self)
        move(to: NSRange(location: r.location + 1, length: 0))
        setNeedsLayout()
        return one
    }
    open func remove(_ one: UITextPlaceholder) {
        guard let r = one.range else { return }
        inputDelegate?.textWillChange(self)
        textStorage.deleteCharacters(in: r)
        inputDelegate?.textDidChange(self)
        move(to: NSRange(location: r.location, length: 0))
        setNeedsLayout()
    }
    /// Several at once aren't chosen here: only what begins where another ends can be.
    open var selectedRanges: [NSRange] {
        get { [selectedRange] }
        set {
            let all = newValue.sorted { $0.location < $1.location }
            guard var one = all.first else { return }
            for r in all.dropFirst() { if r.location <= NSMaxRange(one) { one = NSUnionRange(one, r) } else { unready("several pieces of a text chosen at once") as Void } }
            selectedRange = one
        }
    }
    open var textFormattingConfiguration: UITextFormattingViewController.Configuration? = .init()
    /// Nothing is spoken here; a view of an app's own may ask for the room all the same.
    open var insertDictationResultPlaceholder: Any { insertTextPlaceholder(with: CGSize(width: (font?.lineHeight ?? 20) * 2, height: 0)) }
    open func frame(forDictationResultPlaceholder p: Any) -> CGRect { (p as? UITextPlaceholder)?.rects.first?.rect ?? .zero }
    open func removeDictationResultPlaceholder(_ p: Any, willInsertResult: Bool) { if let p = p as? UITextPlaceholder { remove(p) } }
    open func dictationRecordingDidEnd() {}
    open func dictationRecognitionFailed() {}
    /// New looks for what is chosen: a caret has none, and what is written next stays as it was.
    open override func updateTextAttributes(conversionHandler f: ([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]) {
        guard picked.length > 0 else { return }
        let next = typingAttributes
        recast(picked, f)
        typingAttributes = next
    }
    private func recast(_ r: NSRange, _ f: ([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]) {
        let was = textStorage.attributedSubstring(from: r)
        textStorage.setAttributes(of: r, f)
        recalls(was, typingAttributes, r.location)
        said()
    }
    /// An app is asked before the looks go back, as if nothing were written where the caret is.
    private func recalls(_ was: NSAttributedString, _ typed: [NSAttributedString.Key: Any], _ i: Int) {
        let chosen = picked
        changes.registerUndo(withTarget: self) {
            guard $0.told?.textView($0, shouldChangeTextInRanges: [NSValue(range: chosen)], replacementText: "") != false else { return }
            let r = NSRange(location: i, length: was.length), now = $0.textStorage.attributedSubstring(from: r), next = $0.typingAttributes
            $0.textStorage.replaceCharacters(in: r, with: was)
            $0.recalls(now, next, i)
            $0.moves(to: chosen)
            $0.typingAttributes = typed
            $0.tells(change: false)
            $0.said()
        }
    }
    /// An attachment keeps its view as long as it is, whatever the text does.
    open func register(_ p: UITextAttachmentViewProviderReusePolicy, forTextAttachmentViewProviderType: AnyClass) {}
    open var writingToolsBehavior = UIWritingToolsBehavior.default, mathExpressionCompletionType = UITextMathExpressionCompletionType.default
    /// Pictures that stand as letters go where words may have looks of their own.
    open var supportsAdaptiveImageGlyph: Bool { get { takesGlyphs ?? allowsEditingTextAttributes } set { takesGlyphs = newValue } }
    private var takesGlyphs: Bool?
    open var allowedWritingToolsResultOptions: UIWritingToolsResultOptions = [], passwordRules: UITextInputPasswordRules?
    /// Where it was and what was chosen in it, to be put back
    open var interactionState: Any { get { TextState(at: selectedTextRange.map { [offset(from: beginningOfDocument, to: $0.start), offset(from: beginningOfDocument, to: $0.end)] }, holds: isFirstResponder) } set { guard let s = newValue as? TextState else { return }; if let a = s.at, let b = position(from: beginningOfDocument, offset: a[0]), let c = position(from: beginningOfDocument, offset: a[1]) { selectedTextRange = textRange(from: b, to: c) }; if s.holds { becomeFirstResponder() } } }
    open var autocapitalizationType = UITextAutocapitalizationType.sentences, autocorrectionType = UITextAutocorrectionType.default, spellCheckingType = UITextSpellCheckingType.default, smartQuotesType = UITextSmartQuotesType.default, smartDashesType = UITextSmartDashesType.default, smartInsertDeleteType = UITextSmartInsertDeleteType.default, inlinePredictionType = UITextInlinePredictionType.default
    open var keyboardType = UIKeyboardType.default, keyboardAppearance = UIKeyboardAppearance.default, returnKeyType = UIReturnKeyType.default, enablesReturnKeyAutomatically = false, isSecureTextEntry = false, textContentType: UITextContentType!
    open weak var textDragDelegate: (any UITextDragDelegate)?, textDropDelegate: (any UITextDropDelegate)?, pasteDelegate: (any UITextPasteDelegate)?
    open var textDragInteraction: UIDragInteraction? { nil }
    open var textDropInteraction: UIDropInteraction? { nil }
    open var isTextDragActive: Bool { Dragging.now?.words?.own === self }
    open var isTextDropActive: Bool { TextDrop.over === self }
    open var textDragOptions: UITextDragOptions = [] { didSet { if textDragOptions.contains(.stripTextColorFromPreviews) { unready("words that are carried without their colours") as Void } } }
    public nonisolated static let textDidBeginEditingNotification = Notification.Name("UITextViewTextDidBeginEditingNotification"), textDidChangeNotification = Notification.Name("UITextViewTextDidChangeNotification"), textDidEndEditingNotification = Notification.Name("UITextViewTextDidEndEditingNotification")
}

// MARK: The field of one line

@MainActor @preconcurrency public protocol UITextFieldDelegate: NSObjectProtocol {
    func textFieldShouldBeginEditing(_ f: UITextField) -> Bool
    func textFieldDidBeginEditing(_ f: UITextField)
    func textFieldShouldEndEditing(_ f: UITextField) -> Bool
    func textFieldDidEndEditing(_ f: UITextField)
    func textFieldDidEndEditing(_ f: UITextField, reason: UITextField.DidEndEditingReason)
    func textField(_ f: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool
    func textField(_ f: UITextField, shouldChangeCharactersInRanges ranges: [NSValue], replacementString string: String) -> Bool
    func textFieldDidChangeSelection(_ f: UITextField)
    func textFieldShouldClear(_ f: UITextField) -> Bool
    func textFieldShouldReturn(_ f: UITextField) -> Bool
    func textField(_ f: UITextField, editMenuForCharactersIn range: NSRange, suggestedActions: [UIMenuElement]) -> UIMenu?
    func textField(_ f: UITextField, editMenuForCharactersInRanges ranges: [NSValue], suggestedActions: [UIMenuElement]) -> UIMenu?
    func textField(_ f: UITextField, willPresentEditMenuWith animator: any UIEditMenuInteractionAnimating)
    func textField(_ f: UITextField, willDismissEditMenuWith animator: any UIEditMenuInteractionAnimating)
    func textField(_ f: UITextField, insertInputSuggestion: UIInputSuggestion)
}
extension UITextFieldDelegate {
    public func textFieldShouldBeginEditing(_ f: UITextField) -> Bool { true }
    public func textFieldDidBeginEditing(_ f: UITextField) {}
    public func textFieldShouldEndEditing(_ f: UITextField) -> Bool { true }
    public func textFieldDidEndEditing(_ f: UITextField) {}
    /// Who has this one isn't asked the other.
    public func textFieldDidEndEditing(_ f: UITextField, reason: UITextField.DidEndEditingReason) { textFieldDidEndEditing(f) }
    public func textField(_ f: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool { true }
    public func textField(_ f: UITextField, shouldChangeCharactersInRanges ranges: [NSValue], replacementString string: String) -> Bool { ranges.first.map { textField(f, shouldChangeCharactersIn: $0.rangeValue, replacementString: string) } ?? true }
    public func textFieldDidChangeSelection(_ f: UITextField) {}
    public func textField(_ f: UITextField, willPresentEditMenuWith animator: any UIEditMenuInteractionAnimating) {}
    public func textField(_ f: UITextField, willDismissEditMenuWith animator: any UIEditMenuInteractionAnimating) {}
    public func textField(_ f: UITextField, insertInputSuggestion: UIInputSuggestion) {}
    public func textFieldShouldClear(_ f: UITextField) -> Bool { true }
    public func textFieldShouldReturn(_ f: UITextField) -> Bool { true }
    public func textField(_ f: UITextField, editMenuForCharactersIn range: NSRange, suggestedActions: [UIMenuElement]) -> UIMenu? { nil }
    public func textField(_ f: UITextField, editMenuForCharactersInRanges ranges: [NSValue], suggestedActions: [UIMenuElement]) -> UIMenu? { ranges.first.flatMap { textField(f, editMenuForCharactersIn: $0.rangeValue, suggestedActions: suggestedActions) } }
}
@MainActor @preconcurrency open class UITextField: UIControl, UITextInput, UITextDraggable, UITextDroppable, UITextPasteConfigurationSupporting {
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    @_foreign("UITextBorderStyle") public nonisolated enum BorderStyle: Int, Sendable { case none, line, bezel, roundedRect }
    @_foreign public nonisolated enum ViewMode: Int, Sendable { case never, whileEditing, unlessEditing, always }
    @_foreign("UITextFieldDidEndEditingReason") public nonisolated enum DidEndEditingReason: Int, Sendable { case committed }
    open weak var delegate: (any UITextFieldDelegate)?
    private var words = "", marked: NSRange?, picked = NSRange(location: 0, length: 0)
    open var text: String? { get { plain } set { looks = nil; holds(newValue ?? "") } }
    private func holds(_ s: String) { words = String(repeating: "\u{FFFC}", count: heads.count) + s; marked = nil; redo(); move(to: NSRange(location: words.utf16.count, length: 0)); follows() }
    /// What stands before all letters, one letter each, and isn't told of: the tokens of a search field.
    private(set) final var heads: [NSTextAttachment] = []
    private var plain: String { heads.isEmpty ? words : (words as NSString).substring(from: heads.count) }
    final func holds(_ all: [NSTextAttachment]) { let s = plain; heads = all; holds(s) }
    /// They don't go by the key that takes letters away.
    var keepsHeads: Bool { false }
    /// The same words with what some of them look like by themselves; nothing if they all look as the field says.
    private var looks: NSMutableAttributedString?
    open var attributedText: NSAttributedString? {
        get { var a = defaultTextAttributes; if looks == nil { a[.paragraphStyle] = others[.paragraphStyle] ?? (textAlignment == .natural ? nil : a[.paragraphStyle]) }; let t = NSMutableAttributedString(string: plain, attributes: a); looks?.enumerateAttributes(in: NSRange(location: 0, length: t.length)) { a, r, _ in t.addAttributes(a, range: r) }; return t }
        set { looks = newValue.flatMap { $0.length == 0 ? nil : NSMutableAttributedString(attributedString: $0) }; holds(newValue?.string ?? "") }
    }
    private func relook(_ k: NSAttributedString.Key, _ v: Any?) { if let looks, let v { looks.addAttribute(k, value: v, range: NSRange(location: 0, length: looks.length)) }; typing?[k] = v; redo() }
    /// Its words as they were laid out last, which a caret asks for many times.
    private var laid: (words: String, secret: Bool, width: CGFloat, text: NSAttributedString, lines: TextLines, short: TextLines?)?
    private func redo() { laid = nil; setNeedsLayout(); setNeedsDisplay() }
    /// What all words look like besides the font, the colour and the side.
    private var others: [NSAttributedString.Key: Any] = [:]
    open var defaultTextAttributes: [NSAttributedString.Key: Any] {
        get {
            var a = others
            (a[.font], a[.foregroundColor]) = (looks == nil ? font : ownFont, ownColor)
            let p = (a[.paragraphStyle] as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
            p.alignment = textAlignment
            a[.paragraphStyle] = p
            return a
        }
        set {
            if let f = newValue[.font] as? UIFont { font = f }
            if let c = newValue[.foregroundColor] as? UIColor { textColor = c }
            if let p = newValue[.paragraphStyle] as? NSParagraphStyle { textAlignment = p.alignment }
            others = newValue.filter { $0.key != .font && $0.key != .foregroundColor }
            for (k, v) in others { relook(k, v) }
        }
    }
    /// What somebody said of them holds until the caret goes elsewhere. Else one writes as what is before it looks.
    private var typing: [NSAttributedString.Key: Any]?
    open var typingAttributes: [NSAttributedString.Key: Any]? {
        get {
            if let typing { return typing }
            guard let looks, looks.length == words.utf16.count, looks.length > 0 else { return defaultTextAttributes }
            return defaultTextAttributes.merging(looks.attributes(at: picked.length > 0 ? picked.location : max(0, picked.location - 1), effectiveRange: nil)) { $1 }
        }
        set { typing = newValue }
    }
    /// What the whole field says, and of words that look by themselves what the first of them does.
    private var ownFont: UIFont? = .systemFont(ofSize: 17), ownColor: UIColor? = .label
    private func first(_ k: NSAttributedString.Key) -> Any? { looks.flatMap { $0.length > 0 ? $0.attribute(k, at: 0, effectiveRange: nil) : nil } }
    /// The one that the app said. Words that were made smaller to fit tell of the smaller one.
    private var givenFont: UIFont? { first(.font) as? UIFont ?? ownFont }
    private var isFitting = false
    open var font: UIFont? {
        get {
            guard adjustsFontSizeToFitWidth, !isFitting, !words.isEmpty, !isSecureTextEntry, bounds.width > 0 else { return givenFont }
            isFitting = true
            defer { isFitting = false }
            return laying().text.attribute(.font, at: 0, effectiveRange: nil) as? UIFont
        }
        set { ownFont = newValue; relook(.font, newValue) }
    }
    open var textColor: UIColor? { get { first(.foregroundColor) as? UIColor ?? ownColor } set { ownColor = newValue; relook(.foregroundColor, newValue) } }
    open var adjustsFontSizeToFitWidth = false { didSet { redo() } }
    open var minimumFontSize: CGFloat = 0 { didSet { redo() } }
    /// The same words, with a look of their own or without.
    open var placeholder: String? { get { holder?.string } set { (holder, isPlainHolder) = (newValue.map { NSAttributedString(string: $0) }, true) } }
    open var attributedPlaceholder: NSAttributedString? {
        get {
            guard isPlainHolder, let holder else { return holder }
            let p = NSMutableParagraphStyle()
            (p.alignment, p.lineBreakMode) = (textAlignment, .byTruncatingTail)
            return NSAttributedString(string: holder.string, attributes: [.font: font ?? .systemFont(ofSize: 17), .foregroundColor: UIColor.placeholderText, .paragraphStyle: p, .shadow: NSShadow()])
        }
        set { (holder, isPlainHolder) = (newValue, false) }
    }
    private var holder: NSAttributedString?, isPlainHolder = false
    /// Of words that look by themselves it is the side of the first of them.
    open var textAlignment: NSTextAlignment {
        get { (first(.paragraphStyle) as? NSParagraphStyle)?.alignment ?? ownSide }
        set {
            ownSide = newValue
            if let looks { looks.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: looks.length)) { p, r, _ in if let p = (p as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle { p.alignment = newValue; looks.addAttribute(.paragraphStyle, value: p, range: r) } } }
            redo()
        }
    }
    private var ownSide = NSTextAlignment.natural
    open var clearsOnBeginEditing = false, allowsEditingTextAttributes = false
    /// Before it has the keys it means nothing: whoever taps puts the caret somewhere, and writes on from there.
    open var clearsOnInsertion = false { didSet { if clearsOnInsertion, !oldValue, isFirstResponder { selectAll(nil) } } }
    open var borderStyle = BorderStyle.none { didSet { if borderStyle != oldValue { grounds(); setNeedsDisplay() } } }
    /// Some words as they look: a secret as its points, and smaller where they may be and have no room.
    private func dressed(_ shown: String, _ room: CGFloat? = nil) -> NSAttributedString {
        var a = others
        a[.font] = givenFont ?? .systemFont(ofSize: 17)
        a[.paragraphStyle] = nil
        let t = NSMutableAttributedString(string: isSecureTextEntry ? String(repeating: "\u{2022}", count: shown.count) : shown, attributes: a), all = NSRange(location: 0, length: t.length)
        if !isSecureTextEntry, let looks, looks.length == t.length { looks.enumerateAttributes(in: all) { a, r, _ in t.addAttributes(a, range: r) }; t.removeAttribute(.paragraphStyle, range: all) }
        for (i, one) in heads.enumerated() where i < t.length { t.addAttribute(.attachment, value: one, range: NSRange(location: i, length: 1)) }
        guard adjustsFontSizeToFitWidth, let room, room > 0, t.length > 0 else { return t }
        // Whole points smaller, until 12 are left beside the words: measured. Never smaller than it may be.
        let own = (givenFont ?? .systemFont(ofSize: 17)).pointSize, least = min(own, max(1, minimumFontSize))
        var fonts: [(NSRange, UIFont)] = [], size = own
        t.enumerateAttribute(.font, in: all) { f, r, _ in fonts.append((r, f as! UIFont)) }
        while size > least, t.lines(font: givenFont ?? .systemFont(ofSize: 17)).size.width.rounded(.up) + 12 >= room {
            size = max(least, size.rounded(.up) - 1)
            for (r, f) in fonts { t.addAttribute(.font, value: f.withSize(f.pointSize * size / own), range: r) }
        }
        return t
    }
    /// How far words that are longer than their room are pushed to the left while somebody writes, so that the caret is seen.
    private var push: CGFloat = 0
    /// While a finger on it is what begins the writing
    final var stays = false
    private func follows() {
        if stays { return }
        let was = push, room = box.width
        defer { if push != was { setNeedsDisplay(); choosing.shows() }; beds() }
        guard isEditing, room > 0, !words.isEmpty else { return push = 0 }
        push = 0
        let whole = (isSecureTextEntry ? Self.dot.step * (font?.pointSize ?? 17) * CGFloat(words.count) : lines().size.width) + 2
        guard whole > room else { return }
        let at = pen(NSMaxRange(picked)) - box.minX
        push = max(0, min(whole - room, at < was ? at : at + 2 > was + room ? at + 2 - room : was))
    }
    open var adjustsFontForContentSizeCategory = false { didSet { grow() } }
    private func grow() { if adjustsFontForContentSizeCategory, let f = givenFont?.again(traitCollection) { font = f } }
    override func traitsMayHaveChanged(deep: Bool) { super.traitsMayHaveChanged(deep: deep); grow() }
    override var hasLine: Bool { true }
    override func line(last: Bool, wide: CGFloat?) -> (part: CGFloat, more: CGFloat) { (font ?? .systemFont(ofSize: 17)).middle(traitCollection.displayScale) }
    open var clearButtonMode = ViewMode.never, leftView: UIView?, leftViewMode = ViewMode.never, rightView: UIView?, rightViewMode = ViewMode.never
    private var ownInput: UIView?, ownBar: UIView?
    open override var inputView: UIView? { get { ownInput } set { ownInput = newValue } }
    open override var inputAccessoryView: UIView? { get { ownBar } set { ownBar = newValue } }
    open var isEditing: Bool { isFirstResponder }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (nil, plain.isEmpty ? placeholder ?? attributedPlaceholder?.string : plain, []) }
    private lazy var choosing = Choosing(self)
    /// Fingers are listened to from the moment it is seen.
    open override func didMoveToWindow() { super.didMoveToWindow(); if window != nil { choosing.shows() } }
    private func move(to r: NSRange) { if r != picked { moves(to: r); tells(change: false) } }
    func moves(to r: NSRange) { guard r != picked else { return }; inputDelegate?.selectionWillChange(self); (picked, typing) = (r, nil); follows(); inputDelegate?.selectionDidChange(self); choosing.shows() }
    func tells(change: Bool) { if change { changedByHand() } else { delegate?.textFieldDidChangeSelection(self) } }
    open override var canBecomeFirstResponder: Bool { isEnabled && isUserInteractionEnabled }
    @discardableResult open override func becomeFirstResponder() -> Bool {
        if isFirstResponder { return true }
        guard delegate?.textFieldShouldBeginEditing(self) != false, super.becomeFirstResponder() else { return false }
        if clearsOnBeginEditing, !words.isEmpty, delegate?.textFieldShouldClear(self) != false { text = "" }
        // A finger finds the caret at the end and takes it from there, which is told of before anything begins.
        if stays { moves(to: NSRange(location: words.utf16.count, length: 0)); tells(change: false) }
        follows()
        choosing.comes()
        setNeedsLayout()
        sendActions(for: .editingDidBegin)
        delegate?.textFieldDidBeginEditing(self)
        NotificationCenter.default.post(name: UITextField.textDidBeginEditingNotification, object: self)
        comesIntoSight { [weak self] in self?.bounds }
        return true
    }
    @discardableResult open override func resignFirstResponder() -> Bool {
        guard isFirstResponder else { return true }
        guard delegate?.textFieldShouldEndEditing(self) != false, super.resignFirstResponder() else { return false }
        follows()
        choosing.goes()
        setNeedsLayout()
        sendActions(for: .editingDidEnd)
        delegate?.textFieldDidEndEditing(self, reason: .committed)
        NotificationCenter.default.post(name: UITextField.textDidEndEditingNotification, object: self, userInfo: [UITextField.didEndEditingReasonUserInfoKey: DidEndEditingReason.committed.rawValue])
        Keyboard.gives()
        return true
    }
    func may(_ s: String, in r: NSRange) -> Bool { delegate?.textField(self, shouldChangeCharactersInRanges: [NSValue(range: r)], replacementString: s) != false }
    /// Other words are in it, and the app has to hear of them.
    func changedByHand() { sendActions(for: .editingChanged); NotificationCenter.default.post(name: UITextField.textDidChangeNotification, object: self) }
    private func put(_ s: String, in r: NSRange, chosen: NSRange? = nil, asking: Bool = true, typed: Bool = false) {
        // Letters stand after all tokens, wherever the caret is among them.
        if !s.isEmpty, r.location < heads.count {
            let last = max(NSMaxRange(r), heads.count)
            for i in (r.location..<min(heads.count, NSMaxRange(r))).reversed() { heads.remove(at: i); words = (words as NSString).replacingCharacters(in: NSRange(location: i, length: 1), with: "") }
            looks = nil
            let end = last - r.length, n = heads.count
            return put(s, in: NSRange(location: n, length: max(0, end - n)), asking: asking, typed: typed)
        }
        let n = heads.count, gone = r.location < n ? r.location..<min(n, NSMaxRange(r)) : n..<n, told = chosen ?? r
        // An app counts from its first letter. What its own code types it isn't asked about, but what that cuts and pastes.
        if asking, !typed || Writer.isPerson, !may(s, in: NSRange(location: max(0, told.location - n), length: told.length - gone.count)) { return }
        // A menu that is open goes as soon as somebody writes.
        choosing.close()
        inputDelegate?.textWillChange(self)
        if typing != nil || looks?.length == words.utf16.count {
            let all = looks?.length == words.utf16.count ? looks! : NSMutableAttributedString(string: words, attributes: defaultTextAttributes)
            all.replaceCharacters(in: r, with: NSAttributedString(string: s, attributes: typingAttributes))
            looks = all
        }
        words = (words as NSString).replacingCharacters(in: r, with: s)
        heads.removeSubrange(gone)
        redo()
        move(to: NSRange(location: r.location + s.utf16.count, length: 0))
        inputDelegate?.textDidChange(self)
        changedByHand()
    }
    func carry(_ r: NSRange, to i: Int) {
        let some = (words as NSString).substring(with: r), at = i > r.location ? i - r.length : i
        inputDelegate?.textWillChange(self)
        words = ((words as NSString).replacingCharacters(in: r, with: "") as NSString).replacingCharacters(in: NSRange(location: at, length: 0), with: some)
        if let looks, looks.length == words.utf16.count { let one = looks.attributedSubstring(from: r); looks.deleteCharacters(in: r); looks.insert(one, at: at) }
        redo()
        inputDelegate?.textDidChange(self)
        moves(to: NSRange(location: at + r.length, length: 0))
    }
    /// Who listens for its end by the return key has it end with that.
    private func returns() { let ends = allControlEvents.contains(.editingDidEndOnExit); sendActions(for: .editingDidEndOnExit); sendActions(for: .primaryActionTriggered); if ends { resignFirstResponder() } }
    open var hasText: Bool { !words.isEmpty }
    open func insertText(_ s: String) {
        if s == "\n" { if delegate?.textFieldShouldReturn(self) != false { returns() }; return }
        let r = marked ?? picked
        marked = nil
        put(s, in: r, typed: true)
    }
    /// What a key takes that isn't chosen
    func erases(_ r: NSRange, apart: Bool) { put("", in: apart ? alone(r, whatever: true) : r, typed: true) }
    open func deleteBackward() {
        if let r = marked { marked = nil; return put("", in: r, typed: true) }
        guard picked.length == 0 else { return put("", in: picked, typed: true) }
        guard picked.location > 0 else { return }
        // A token is chosen first, and goes with the next.
        if picked.location <= heads.count { if !keepsHeads { move(to: NSRange(location: picked.location - 1, length: 1)) }; return }
        put("", in: (words as NSString).deleted(at: picked.location - 1), typed: true)
    }
    open override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        switch action.name {
        case "copy:", "cut:": isFirstResponder && picked.length > 0 && !isSecureTextEntry
        case "paste:", "pasteAndMatchStyle:": isFirstResponder && UIPasteboard.general.hasStrings
        case "selectAll:": isFirstResponder && hasText && picked.length == 0
        case "select:": isFirstResponder && hasText && picked.length == 0 && !isSecureTextEntry
        case "toggleBoldface:", "toggleItalics:", "toggleUnderline:", "increaseSize:", "decreaseSize:", "alignLeft:", "alignCenter:", "alignRight:", "alignJustified:": isFirstResponder && allowsEditingTextAttributes
        case "makeTextWritingDirectionLeftToRight:", "makeTextWritingDirectionRightToLeft:": false
        default: super.canPerformAction(action, withSender: sender)
        }
    }
    open override func copy(_ sender: Any?) { if picked.length > 0 { UIPasteboard.general.string = text(in: Span(picked)) } }
    open override func cut(_ sender: Any?) { copy(sender); put("", in: alone(picked), chosen: picked) }
    open override func paste(_ sender: Any?) { if let all = UIPasteboard.general.strings, !all.isEmpty { insertText(apart(all, at: picked).all.replacingOccurrences(of: "\n", with: " ")) } }
    /// The words of a field look alike, so that new looks are for what is written next, which its app hears of.
    private func alter(_ tells: Bool = true, _ f: ([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]) { typing = f(typingAttributes ?? [:]); if tells { changedByHand() } }
    open override func pasteAndMatchStyle(_ sender: Any?) { paste(sender) }
    open override func toggleBoldface(_ sender: Any?) { alter { $0.withTrait(.traitBold, !$0.hasTrait(.traitBold)) } }
    open override func toggleItalics(_ sender: Any?) { alter { $0.withTrait(.traitItalic, !$0.hasTrait(.traitItalic)) } }
    open override func toggleUnderline(_ sender: Any?) { alter { $0.underlined(!$0.isUnderlined) } }
    open override func increaseSize(_ sender: Any?) { if allowsEditingTextAttributes { alter { $0.sized(1.16) } } }
    open override func decreaseSize(_ sender: Any?) { if allowsEditingTextAttributes { alter { $0.sized(1 / 1.16) } } }
    open override func makeTextWritingDirectionLeftToRight(_ sender: Any?) { alter(false) { $0.turned(.leftToRight) } }
    open override func makeTextWritingDirectionRightToLeft(_ sender: Any?) { alter(false) { $0.turned(.rightToLeft) } }
    open override func selectAll(_ sender: Any?) { move(to: NSRange(location: 0, length: words.utf16.count)); if sender is UICommand { choosing.open() } }
    open override func select(_ sender: Any?) { move(to: choosing.word(picked.location)); if sender is UICommand { choosing.open() } }

    open weak var inputDelegate: (any UITextInputDelegate)?
    open lazy var tokenizer: any UITextInputTokenizer = _UITextInputControllerTokenizer(textInput: self)
    private func at(_ p: UITextPosition) -> Int { (p as! Place).at }
    private func range(_ r: UITextRange) -> NSRange { (r as? Span)?.range ?? NSRange(location: at(r.start), length: at(r.end) - at(r.start)) }
    open func text(in r: UITextRange) -> String? { let r = range(r), a = max(r.location, heads.count); return (words as NSString).substring(with: NSRange(location: a, length: max(0, NSMaxRange(r) - a))) }
    open func replace(_ r: UITextRange, withText s: String) { put(s, in: range(r), asking: false) }
    open var selectedTextRange: UITextRange? { get { Span(picked) } set { if let newValue { move(to: range(newValue)) } } }
    open var markedTextRange: UITextRange? { marked.map { Span($0) } }
    open var markedTextStyle: [NSAttributedString.Key: Any]?
    open func setMarkedText(_ s: String?, selectedRange inside: NSRange) {
        let r = marked ?? picked, s = s ?? ""
        put(s, in: r)
        marked = s.isEmpty ? nil : NSRange(location: r.location, length: s.utf16.count)
        move(to: NSRange(location: r.location + inside.location, length: inside.length))
    }
    open func unmarkText() { marked = nil }
    open var beginningOfDocument: UITextPosition { Place(0) }
    open var endOfDocument: UITextPosition { Place(words.utf16.count) }
    open func textRange(from a: UITextPosition, to b: UITextPosition) -> UITextRange? { Span(NSRange(location: min(at(a), at(b)), length: abs(at(b) - at(a)))) }
    open func position(from p: UITextPosition, offset: Int) -> UITextPosition? { let to = at(p) + offset; return (0...words.utf16.count).contains(to) ? Place(to) : nil }
    open func position(from p: UITextPosition, in d: UITextLayoutDirection, offset: Int) -> UITextPosition? { position(from: p, offset: d == .right || d == .down ? offset : -offset) }
    open func compare(_ a: UITextPosition, to b: UITextPosition) -> ComparisonResult { at(a) < at(b) ? .orderedAscending : at(a) > at(b) ? .orderedDescending : .orderedSame }
    open func offset(from a: UITextPosition, to b: UITextPosition) -> Int { at(b) - at(a) }
    open func position(within r: UITextRange, farthestIn d: UITextLayoutDirection) -> UITextPosition? { d == .left || d == .up ? r.start : r.end }
    open func characterRange(byExtending p: UITextPosition, in d: UITextLayoutDirection) -> UITextRange? { textRange(from: p, to: d == .left || d == .up ? beginningOfDocument : endOfDocument) }
    open func baseWritingDirection(for: UITextPosition, in: UITextStorageDirection) -> NSWritingDirection { .natural }
    open func setBaseWritingDirection(_ d: NSWritingDirection, for: UITextRange) {}
    private var box: CGRect { isEditing ? editingRect(forBounds: bounds) : textRect(forBounds: bounds) }
    /// Where nobody writes, words without room end in dots.
    private func lines() -> TextLines {
        let all = laying()
        guard !isEditing, let laid, all.lines.size.width > laid.width + 0.01 else { return all.lines }
        if let l = laid.short { return l }
        let l = all.text.lines(width: laid.width, atMost: 1, font: givenFont ?? .systemFont(ofSize: 17)) { $0.isLabel = true }
        self.laid?.short = l
        return l
    }
    private func laying() -> (text: NSAttributedString, lines: TextLines) {
        let room = box.width
        if let laid, laid.words == words, laid.secret == isSecureTextEntry, laid.width == room { return (laid.text, laid.lines) }
        let t = dressed(words, room), l = t.lines(font: givenFont ?? .systemFont(ofSize: 17))
        laid = (words, isSecureTextEntry, room, t, l, nil)
        return (t, l)
    }
    /// The points of a secret are larger than the letter, and as far from one another.
    private static let dot: (size: CGFloat, step: CGFloat, start: CGFloat) = (0.431, 0.603, 0.098)
    private func pen(_ i: Int) -> CGFloat {
        if isSecureTextEntry { let step = Self.dot.step * (font?.pointSize ?? 17), rest = max(0, box.width - step * CGFloat(words.count)); return box.minX - push + (textAlignment == .center ? rest / 2 : textAlignment == .right ? rest : 0) + step * CGFloat((words as NSString).substring(to: min(i, words.utf16.count)).count) }
        let l = lines(), rest = max(0, box.width - l.size.width)
        // What the dots stand for ends where they do.
        return box.minX - push + rest * side(l) + (l.lines.first.map { l.size.width < laying().lines.size.width && i >= $0.range.upperBound ? l.size.width : l.caret(min(i, $0.range.upperBound), in: $0) } ?? 0)
    }
    /// Where its line is, from 0 at the left to 1 at the right. What is read from the right stands there, and while there is nothing in it, all where the app is.
    private func side(_ l: TextLines) -> CGFloat {
        switch textAlignment {
        case .center: 0.5
        case .right: 1
        case .natural: words.isEmpty && effectiveUserInterfaceLayoutDirection == .rightToLeft || l.ways != nil && l.ways!.level(ofParagraphAt: 0) & 1 == 1 ? 1 : 0
        default: 0
        }
    }
    /// The parts of what is chosen, which are more than one where some of it is read from the right.
    final func spans(_ a: Int, _ b: Int) -> [CGRect] {
        let all = isSecureTextEntry ? [] : lines().parts(a..<b), own = rect(a, b)
        guard !all.isEmpty else { return [own] }
        let l = lines(), from = box.minX - push + max(0, box.width - l.size.width) * side(l)
        var out: [CGRect] = []
        for p in all.sorted(by: { $0.from < $1.from }) {
            if let last = out.last, from + p.from <= last.maxX + 0.01 { out[out.count - 1].size.width = max(last.maxX, from + p.to) - last.minX } else { out.append(CGRect(x: from + p.from, y: own.minY, width: p.to - p.from, height: own.height)) }
        }
        return out
    }
    /// How high its line is: of letters in several sizes as high as the largest. It begins where the line of the first ones would if they were alone: measured.
    private var high: CGFloat {
        var (up, down) = (font?.ascender ?? 0, -(font?.descender ?? 0))
        if let looks, !isSecureTextEntry, looks.length > 0 { laying().text.enumerateAttribute(.font, in: NSRange(location: 0, length: laying().text.length)) { f, _, _ in if let f = f as? UIFont { (up, down) = (max(up, f.ascender), max(down, -f.descender)) } } }
        return up + down
    }
    fileprivate func rect(_ a: Int, _ b: Int) -> CGRect {
        let more = max(0, font?.leading ?? 0), from = box.midY - ((font?.lineHeight ?? 0) + more) / 2, x = pen(a), y = (from + 0.01).rounded(.down)
        return CGRect(x: x, y: y, width: a == b ? 2 : pen(b) - x, height: (from + high + more - 0.01).rounded(.up) - y)
    }
    /// The view that its words lie in: as large as the room for them, and while somebody writes as long as they are. Who asks where the caret or the words are hears it in its space.
    private var bedding: UIView?
    open var textInputView: UIView { if bedding == nil { let v = UIView(); v.isUserInteractionEnabled = false; insertSubview(v, at: 0); bedding = v }; beds(); return bedding! }
    private func beds() { if let bedding { let b = box, r = CGRect(x: b.minX - push, y: b.minY, width: isEditing && push > 0 ? max(b.width, (isSecureTextEntry ? pen(words.utf16.count) - pen(0) : lines().size.width) + 2) : b.width, height: b.height); if bedding.frame != r { bedding.frame = r } } }
    private var corner: CGPoint { CGPoint(x: box.minX - push, y: box.minY) }
    open func firstRect(for r: UITextRange) -> CGRect { r.isEmpty ? empty(at(r.start)) : shown(at(r.start), at(r.end)).first ?? .null }
    /// Nothing chosen, which is as high as the letters are.
    private func empty(_ i: Int) -> CGRect { let c = caretRect(for: Place(i)); return CGRect(x: max(0, px(pen(i) - corner.x)), y: c.minY + 1, width: 0, height: px(font?.lineHeight ?? 0)) }
    open func caretRect(for p: UITextPosition) -> CGRect {
        CGRect(x: max(0, px(pen(at(p)) - corner.x - 1)), y: px(box.midY - (font?.lineHeight ?? 0) / 2 - 1) - corner.y, width: 2, height: isSecureTextEntry ? font?.lineHeight ?? 0 : px(high + 2, .down))
    }
    private func shown(_ a: Int, _ b: Int) -> [CGRect] {
        let top = caretRect(for: Place(a)).minY, end = px(top + 1 + high) + 2.0 / 3
        return spans(a, b).map { CGRect(x: px($0.minX - corner.x), y: top, width: px($0.maxX) - px($0.minX), height: end - top) }
    }
    open func selectionRects(for r: UITextRange) -> [UITextSelectionRect] { let all = r.isEmpty ? [empty(at(r.start))] : shown(at(r.start), at(r.end)); return all.enumerated().map { Picked($1, first: $0 == 0, last: $0 == all.count - 1) } }
    open func closestPosition(to p: CGPoint) -> UITextPosition? { Place(index(CGPoint(x: p.x + corner.x, y: p.y + corner.y))) }
    open func closestPosition(to p: CGPoint, within r: UITextRange) -> UITextPosition? { closestPosition(to: p).map { Place(min(max(at($0), at(r.start)), at(r.end))) } }
    /// The letter before the place that is closest, and under the line the last one.
    open func characterRange(at p: CGPoint) -> UITextRange? {
        let i = p.y > box.height ? words.utf16.count : at(closestPosition(to: p)!)
        return i == 0 ? nil : Span((words as NSString).letter(at: i - 1))
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize {
        let f = givenFont ?? .systemFont(ofSize: 17), px = traitCollection.displayScale > 0 ? traitCollection.displayScale : Phone.current.scale
        func whole(_ s: String) -> String { s.contains("\n") ? s.replacingOccurrences(of: "\n", with: " ") : s }
        func wide(_ t: NSAttributedString, _ step: CGFloat) -> CGFloat { (t.lines(font: f).whole.width * step - 0.002).rounded(.up) / step }
        // In whole points, a prompt and words that say how they look in whole px. It has room for its prompt also when there are words in it.
        var w = words.isEmpty ? 0 : wide(dressed(whole(words)), looks == nil || givenFont?.lineHeight != self.high ? 1 : px)
        if let p = placeholder, !p.isEmpty { w = max(w, wide(NSAttributedString(string: whole(p), attributes: [.font: f]), px)) } else if words.isEmpty { w = wide(NSAttributedString(string: " ", attributes: [.font: f]), 1) }
        let line = looks == nil ? f.lineHeight : max(f.lineHeight, self.high)
        // Apple's at the twelve sizes of text: a line in whole pixels and a little more, whatever room its style wants between lines. With nothing in it, it isn't lower than 22, nor than what it asks for.
        let high = words.isEmpty ? empty : adjustsFontSizeToFitWidth ? line.rounded(.up) : (line * px - 0.002).rounded(.up) / px + (isSecureTextEntry ? 0 : 5 / 3.0)
        // And what it leaves free around words in a room of 100 points, also by an app's own function, and as much again for its border.
        let room = textRect(forBounds: CGRect(x: 0, y: 0, width: 100, height: 100)), more: CGFloat = borderStyle == .none ? 0 : borderStyle == .bezel ? 5 : 4
        return CGSize(width: w + 100 - room.width + 2 * side, height: max(borderStyle == .roundedRect ? 34 : 0, high + 100 - room.height + more))
    }
    /// How high it is with nothing in it.
    @_spi(Modules) public var empty: CGFloat {
        let own = (font?.lineHeight ?? 0).rounded(.up), px = traitCollection.displayScale > 0 ? traitCollection.displayScale : Phone.current.scale
        guard let p = attributedPlaceholder, p.length > 0 else { return isSecureTextEntry ? own : max(22, own) }
        return max(isSecureTextEntry ? own : max(22, own), ((p.attribute(.font, at: 0, effectiveRange: nil) as? UIFont ?? font ?? .systemFont(ofSize: 17)).lineHeight * px - 0.002).rounded(.up) / px)
    }
    open override var intrinsicContentSize: CGSize { sizeThatFits(.zero) }
    open func borderRect(forBounds r: CGRect) -> CGRect { r }
    open func textRect(forBounds r: CGRect) -> CGRect { inner(r) }
    open func editingRect(forBounds r: CGRect) -> CGRect { inner(r) }
    /// As high as the prompt's line, in the middle of the room for words.
    open func placeholderRect(forBounds r: CGRect) -> CGRect {
        let t = textRect(forBounds: r), h = attributedPlaceholder.map { $0.length == 0 ? 0 : px(($0.attribute(.font, at: 0, effectiveRange: nil) as? UIFont ?? givenFont ?? .systemFont(ofSize: 17)).lineHeight) } ?? 0
        return CGRect(x: t.minX, y: px(t.midY - h / 2), width: t.width, height: h)
    }
    /// As wide as its picture, 19 points before it is there.
    private var wipeSide: CGFloat { wipe != nil ? Symbol("xmark.circle.fill").size(Symbol.Look(size: givenFont?.pointSize ?? 17)).width : 19 }
    private func wipeRoom(_ r: CGRect) -> CGRect { let s = wipeSide; return CGRect(x: r.maxX - 5 - s, y: r.midY - s / 2, width: s, height: s) }
    /// On whole points: measured.
    private func wipeRect(_ r: CGRect) -> CGRect { let w = wipeRoom(r); return mirrored(CGRect(x: (w.minX + 0.01).rounded(), y: (w.minY + 0.01).rounded(), width: w.width, height: w.height), in: r) }
    open func clearButtonRect(forBounds r: CGRect) -> CGRect { wipeRect(r) }
    /// As large as it would like to be; only what has no wish keeps the size that it was given.
    private func wish(_ v: UIView?) -> CGSize { v?.systemLayoutSizeFitting(.zero) ?? .zero }
    open func leftViewRect(forBounds r: CGRect) -> CGRect { let s = wish(leftView); return mirrored(CGRect(x: r.minX, y: r.midY - s.height / 2, width: s.width, height: s.height), in: r) }
    open func rightViewRect(forBounds r: CGRect) -> CGRect { let s = wish(rightView); return mirrored(CGRect(x: r.maxX - s.width, y: r.midY - s.height / 2, width: s.width, height: s.height), in: r) }
    func shows(_ m: ViewMode) -> Bool { m == .always || m == (isEditing ? .whileEditing : .unlessEditing) }
    @_spi(Modules) public var vibrance: CGFloat?
    /// A view of the app at the same end stands in its place.
    var clears: Bool { shows(clearButtonMode) && !words.isEmpty && isEnabled && !(rightView != nil && shows(rightViewMode)) }
    override open var part: AskedPart? { clears ? AskedPart(nil, [AskedPiece(self, .button, String(system: "Clear text"), clearButtonRect(forBounds: bounds))]) : super.part }
    private var side: CGFloat { switch borderStyle { case .none: 0; case .line: 2; case .bezel, .roundedRect: 7 } }
    /// The room of the words, between what stands beside them, and a little under the upper border and over the lower one.
    func inner(_ r: CGRect) -> CGRect {
        var (left, right) = (r.minX + side, r.maxX - side)
        if leftView != nil, shows(leftViewMode) { left = mirrored(leftViewRect(forBounds: r), in: r).maxX + side }
        if rightView != nil, shows(rightViewMode) { right = mirrored(rightViewRect(forBounds: r), in: r).minX } else if clears { let own = clearButtonRect(forBounds: r); right = (own == wipeRect(r) ? wipeRoom(r) : mirrored(own, in: r)).minX - 3 - side }
        let (top, low): (CGFloat, CGFloat) = switch borderStyle { case .none: (0, 0); case .line, .roundedRect: (2, 2); case .bezel: (4, 1) }
        return mirrored(CGRect(x: left, y: r.minY + top, width: max(0, right - left), height: max(0, r.height - top - low)), in: r)
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        follows()
        beds()
        for (v, mode, r) in [(leftView, leftViewMode, leftViewRect(forBounds: bounds)), (rightView, rightViewMode, rightViewRect(forBounds: bounds))] {
            guard let v else { continue }
            if shows(mode) { if v.superview !== self { addSubview(v) }; v.frame = r } else if v.superview === self { v.removeFromSuperview() }
        }
        if clears {
            let b = wipe ?? { let b = Wipe(wipeLook.0, wipeLook.1) { [weak self] in self?.wiped() }; addSubview(b); wipe = b; return b }()
            b.frame = clearButtonRect(forBounds: bounds)
        } else if let b = wipe { b.removeFromSuperview(); wipe = nil }
    }
    private(set) var wipe: Wipe?
    /// Its circle is as wide as the letters are high. It takes a fifth of the light, as the border does.
    var wipeLook: (Symbol.Look, UIColor) { (Symbol.Look(size: font?.pointSize ?? 17), UIColor { UIColor(white: $0.userInterfaceStyle == .dark ? 1 : 0, alpha: 0.2) }) }
    private func wiped() {
        guard delegate?.textFieldShouldClear(self) != false else { return }
        inputDelegate?.textWillChange(self)
        empties()
        inputDelegate?.textDidChange(self)
        changedByHand()
        if !isFirstResponder { becomeFirstResponder() }
    }
    func empties() { (heads, looks) = ([], nil); holds("") }
    /// Pictures of the app's own in place of the border, which the round one doesn't let through
    open var background: UIImage? { didSet { setNeedsDisplay(); invalidateIntrinsicContentSize() } }
    open var disabledBackground: UIImage? { didSet { setNeedsDisplay() } }
    /// The round border is filled with its colour, instead of all of its rectangle.
    override func grounds() { if borderStyle == .roundedRect { layer.backgroundColor = nil; setNeedsDisplay() } else { super.grounds() } }
    /// What is under its words
    func bed(into list: DisplayList) {
        let t = traitCollection, r = borderRect(forBounds: bounds)
        func ink(_ c: UIColor, _ share: CGFloat = 1) -> CGColor { Looks.ink(c, t, share) }
        // A picture stands in for the border, but not for the round one. The one of a field that is off needs the other to be there.
        if borderStyle != .roundedRect, let p = background { return (isEnabled ? p : disabledBackground ?? p).write(into: list, in: r, tint: ink(tintColor)) }
        switch borderStyle {
        case .none: break
        case .roundedRect: Looks.field(into: list, in: r, enabled: isEnabled, ground: backgroundColor.map { ink($0) }, t)
        case .line: list.stroke(.rect(r.insetBy(dx: 0.5, dy: 0.5)), .color(ink(.label)), ListLine(1))
        case .bezel:
            // As if it were cut into the ground: a second line at the top and on the left.
            let p = CGMutablePath()
            p.move(to: CGPoint(x: r.minX + 1.5, y: r.maxY - 1)); p.addLine(to: CGPoint(x: r.minX + 1.5, y: r.minY + 1.5)); p.addLine(to: CGPoint(x: r.maxX - 1, y: r.minY + 1.5))
            list.stroke(.path(p), .color(CGColor(gray: t.userInterfaceStyle == .dark ? 1 : 0, alpha: 1.0 / 3)), ListLine(1))
            list.stroke(.rect(r.insetBy(dx: 0.5, dy: 0.5)), .color(CGColor(gray: 0.5, alpha: 1)), ListLine(1))
        }
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let t = traitCollection
        func ink(_ c: UIColor, _ share: CGFloat = 1) -> CGColor { Looks.ink(c, t, share) }
        bed(into: list)
        let box = box, empty = words.isEmpty
        list.save()
        list.clip(.rect(wide(empty ? placeholderRect(forBounds: bounds).union(box) : box)))
        defer { list.restore() }
        if isEditing, NSMaxRange(picked) > heads.count, picked.length > 0 { let a = max(picked.location, heads.count); for r in parts(NSRange(location: a, length: NSMaxRange(picked) - a)) { list.fill(.rect(r), .color(Looks.choice(self))) } }
        letters(into: list, scale: scale)
        if isEditing, picked.length == 0 { Looks.caret(into: list, in: edge(picked.location), of: self) }
    }
    /// Letters may stand out at the sides by a little, above and below as far as they go.
    private func wide(_ r: CGRect) -> CGRect { r.insetBy(dx: -1, dy: -1000) }
    /// Some of its letters alone, where they are.
    func letters(_ r: NSRange, into list: DisplayList, scale: CGFloat) {
        list.save()
        let p = CGMutablePath()
        for one in parts(r) { p.addRect(one.insetBy(dx: -1, dy: -4)) }
        list.clip(.path(p))
        list.clip(.rect(wide(box)))
        letters(into: list, scale: scale)
        list.restore()
    }
    /// By the two functions that an app may have of its own; the points of a secret have none.
    private func letters(into list: DisplayList, scale: CGFloat) {
        if isSecureTextEntry, !words.isEmpty { return letters(into: list, in: box, scale: scale) }
        let ctx = CGContext(marksIn: bounds.size)
        UIGraphicsPushContext(ctx)
        if words.isEmpty { drawPlaceholder(in: placeholderRect(forBounds: bounds)) } else { drawText(in: box) }
        UIGraphicsPopContext()
        ctx.write(into: list)
    }
    open func drawText(in r: CGRect) { if !words.isEmpty { drawLetters(r) } }
    open func drawPlaceholder(in r: CGRect) { if words.isEmpty { drawLetters(r) } }
    private func drawLetters(_ r: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let list = DisplayList()
        letters(into: list, in: r, scale: max(1, traitCollection.displayScale))
        ctx.add(.list(list))
    }
    private func letters(into list: DisplayList, in box: CGRect, scale: CGFloat) {
        let t = traitCollection, font = font ?? .systemFont(ofSize: 17), empty = words.isEmpty
        func ink(_ c: UIColor, _ share: CGFloat = 1) -> CGColor { Looks.ink(c, t, share) }
        let shown = empty ? holder ?? NSAttributedString() : laying().text
        if isSecureTextEntry, !empty {
            let size = font.pointSize, d = Self.dot.size * size
            for i in 0..<words.count { list.fill(.ellipse(CGRect(x: ((pen(0) + (CGFloat(i) * Self.dot.step + Self.dot.start) * size) * scale).rounded() / scale, y: ((box.midY - d / 2) * scale).rounded() / scale, width: d, height: d)), .color(ink(textColor ?? .label))) }
        } else if shown.length > 0 {
            var l = empty ? shown.lines(font: font) : lines()
            // A prompt without room ends in dots, as words do where nobody writes.
            if empty ? l.size.width > box.width + 0.01 : !isEditing && box.width != laid?.width && l.size.width > box.width + 0.01 { l = shown.lines(width: box.width, atMost: 1, font: font) { $0.isLabel = true } }
            let rest = box.width - l.size.width, x = max(0, rest) * side(l) - (empty ? 0 : push), one = l.lines.first, high = looks != nil && !empty ? font.lineHeight : (one?.ascent ?? 0) + (one?.descent ?? 0)
            // The letters are in the middle; what a line has besides them is under it, and so is what some of them have more than the first.
            let y = ((box.midY - high / 2) * scale).rounded() / scale - (one.map { $0.baseline - $0.ascent } ?? 0)
            // Words that don't begin at the side begin at the px before: measured.
            let from = ((box.minX + x) * scale + 0.01).rounded(.down) / scale
            // As with a label on glass.
            if empty, let vibrance { Looks.lit(vibrance, dark: t.userInterfaceStyle == .dark, into: list) { shown.write(l, at: CGPoint(x: from, y: y), font: font, color: $0, into: list) } }
            else { seen { shown.write(l, at: CGPoint(x: from, y: y), font: font, color: empty ? ink(.placeholderText) : ink(textColor ?? .label), into: list) } }
        }
    }

    open var conversationContext: UIConversationContext?, allowsNumberPadPopover = true, grammarCheckingType = UITextGrammarCheckingType.default

    // MARK: What else a keyboard, a finger or an app asks of it
    open var selectionAffinity: UITextStorageDirection { get { leans ?? usualAffinity } set { leans = newValue } }
    fileprivate var leans: UITextStorageDirection? { didSet { if leans != oldValue { setNeedsDisplay() } } }
    open func caretTransform(for: UITextPosition) -> CGAffineTransform { .identity }
    private var floats: (finger: CGPoint, caret: CGRect)?
    open func beginFloatingCursor(at p: CGPoint) { floats = selectedTextRange.map { (p, caretRect(for: $0.start)) } }
    open func updateFloatingCursor(at p: CGPoint) { if let floats { carryCaret(floats.caret, by: CGPoint(x: p.x - floats.finger.x, y: p.y - floats.finger.y)) } }
    open func endFloatingCursor() { floats = nil }
    open func insertText(_ s: String, alternatives: [String], style: UITextAlternativeStyle) { insertText(s) }
    open func insertDictationResult(_ all: [UIDictationPhrase]) { insertText(all.map(\.text).joined()) }
    open func willPresentWritingTools() {}
    open func didDismissWritingTools() {}
    open func willPresentEditMenu(animator a: any UIEditMenuInteractionAnimating) { delegate?.textField(self, willPresentEditMenuWith: a) }
    open func willDismissEditMenu(animator a: any UIEditMenuInteractionAnimating) { delegate?.textField(self, willDismissEditMenuWith: a) }
    open func insert(_ s: UIInputSuggestion) { delegate?.textField(self, insertInputSuggestion: s) }
    open func textStyling(at p: UITextPosition, in d: UITextStorageDirection) -> [NSAttributedString.Key: Any]? { (typing ?? defaultTextAttributes).filter { [.font, .foregroundColor, .backgroundColor].contains($0.key) } }
    open func attributedText(in r: UITextRange) -> NSAttributedString { attributedText?.attributedSubstring(from: range(r)) ?? NSAttributedString() }
    var isEditable: Bool { true }
    /// A field has one look for all its words.
    open func insertAttributedText(_ s: NSAttributedString) { insertText(s.string) }
    open func replace(_ r: UITextRange, withAttributedText s: NSAttributedString) { replace(r, withText: s.string) }
    open var writingToolsBehavior = UIWritingToolsBehavior.default, mathExpressionCompletionType = UITextMathExpressionCompletionType.default
    open var allowedWritingToolsResultOptions: UIWritingToolsResultOptions = [], supportsAdaptiveImageGlyph = false, passwordRules: UITextInputPasswordRules?
    /// Where it was and what was chosen in it, to be put back
    open var interactionState: Any { get { TextState(at: selectedTextRange.map { [offset(from: beginningOfDocument, to: $0.start), offset(from: beginningOfDocument, to: $0.end)] }, holds: isFirstResponder) } set { guard let s = newValue as? TextState else { return }; if let a = s.at, let b = position(from: beginningOfDocument, offset: a[0]), let c = position(from: beginningOfDocument, offset: a[1]) { selectedTextRange = textRange(from: b, to: c) }; if s.holds { becomeFirstResponder() } } }
    open var autocapitalizationType = UITextAutocapitalizationType.sentences, autocorrectionType = UITextAutocorrectionType.default, spellCheckingType = UITextSpellCheckingType.default, smartQuotesType = UITextSmartQuotesType.default, smartDashesType = UITextSmartDashesType.default, smartInsertDeleteType = UITextSmartInsertDeleteType.default, inlinePredictionType = UITextInlinePredictionType.default
    open var keyboardType = UIKeyboardType.default, keyboardAppearance = UIKeyboardAppearance.default, returnKeyType = UIReturnKeyType.default, enablesReturnKeyAutomatically = false, isSecureTextEntry = false, textContentType: UITextContentType!
    open weak var textDragDelegate: (any UITextDragDelegate)?, textDropDelegate: (any UITextDropDelegate)?, pasteDelegate: (any UITextPasteDelegate)?
    open var textDragInteraction: UIDragInteraction? { nil }
    open var textDropInteraction: UIDropInteraction? { nil }
    open var isTextDragActive: Bool { Dragging.now?.words?.own === self }
    open var isTextDropActive: Bool { TextDrop.over === self }
    open var textDragOptions: UITextDragOptions = [] { didSet { if textDragOptions.contains(.stripTextColorFromPreviews) { unready("words that are carried without their colours") as Void } } }
    public nonisolated static let textDidBeginEditingNotification = Notification.Name("UITextFieldTextDidBeginEditingNotification"), textDidChangeNotification = Notification.Name("UITextFieldTextDidChangeNotification"), textDidEndEditingNotification = Notification.Name("UITextFieldTextDidEndEditingNotification"), didEndEditingReasonUserInfoKey = "UITextFieldEndEditingReasonKey"
}

extension UIView { func px(_ v: CGFloat, _ way: FloatingPointRoundingRule = .toNearestOrAwayFromZero) -> CGFloat { let k = max(1, traitCollection.displayScale); return (v * k).rounded(way) / k } }
extension UITextView: Choosable {
    var whole: NSString { textStorage.string as NSString }
    var chosen: NSRange { get { picked } set { move(to: newValue) } }
    var takesCaret: Bool { isEditable }
    var takesChoice: Bool { isSelectable || isEditable }
    func edge(_ i: Int) -> CGRect { tall(leans == .backward && i == picked.location && picked.length == 0 ? endOfLine(i) : spot(i)) }
    func parts(_ r: NSRange) -> [CGRect] { r.length > 0 ? pieces(Span(r)).map(tall) : [] }
    /// What is seen of a line's caret and ground goes a little over it and under it: a twentieth of the letters' size.
    private func tall(_ r: CGRect) -> CGRect {
        let k = max(1, traitCollection.displayScale), more = 0.0504 * (font?.pointSize ?? 17), top = ((r.minY - more) * k).rounded() / k
        return CGRect(x: r.minX, y: top, width: r.width, height: ((r.maxY + more) * k).rounded() / k - top)
    }
    func menuComes(_ a: any UIEditMenuInteractionAnimating) { willPresentEditMenu(animator: a) }
    func menuGoes(_ a: any UIEditMenuInteractionAnimating) { willDismissEditMenu(animator: a) }
    func menu(_ usual: [UIMenuElement]) -> UIMenu? { told?.textView(self, editMenuForTextInRanges: [NSValue(range: picked)], suggestedActions: usual) ?? UIMenu(children: usual) }
}
/// Empties a field.
final class Wipe: UIControl {
    private let look: Symbol.Look, ink: UIColor
    init(_ l: Symbol.Look, _ c: UIColor, _ tap: @escaping () -> Void) { (look, ink) = (l, c); super.init(frame: .zero); addAction(UIAction { _ in tap() }, for: .primaryActionTriggered) }
    required init?(coder: NSCoder) { nil }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let m = Symbol("xmark.circle.fill"), s = m.size(look)
        m.write(into: list, in: CGRect(x: ((bounds.width - s.width) / 2 * scale).rounded() / scale, y: ((bounds.height - s.height) / 2 * scale).rounded() / scale, width: s.width, height: s.height), look: look, .color(Looks.ink(ink, traitCollection)))
    }
    override var part: AskedPart? { AskedPart(.button, []) }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (String(system: "Clear text"), nil, .button) }
    /// A finger doesn't have to hit it that well.
    override func point(inside p: CGPoint, with event: UIEvent?) -> Bool { bounds.insetBy(dx: -8, dy: -12).contains(p) }
}
extension UITextField: Choosable {
    var whole: NSString { words as NSString }
    var chosen: NSRange { get { picked } set { move(to: newValue) } }
    var takesCaret: Bool { true }
    var takesChoice: Bool { isEnabled }
    /// For a place in the field itself
    func index(_ p: CGPoint) -> Int { (0...words.utf16.count).min { abs(pen($0) - p.x) < abs(pen($1) - p.x) } ?? 0 }
    func edge(_ i: Int) -> CGRect { rect(i, i).offsetBy(dx: 1, dy: 0) }
    func parts(_ r: NSRange) -> [CGRect] {
        let end = NSMaxRange(r), all = r.length > 0 ? spans(r.location, end) : []
        // Tokens are chosen by their plates.
        if r.length > 0, end <= heads.count, let last = heads[end - 1] as? TokenMark { return all.map { CGRect(x: $0.minX + TokenMark.before, y: px($0.midY - TokenMark.high / 2, .down), width: $0.width - TokenMark.before - last.after(end - 1), height: TokenMark.high) } }
        return all.map { $0.offsetBy(dx: 1, dy: 0) }
    }
    func menuComes(_ a: any UIEditMenuInteractionAnimating) { willPresentEditMenu(animator: a) }
    func menuGoes(_ a: any UIEditMenuInteractionAnimating) { willDismissEditMenu(animator: a) }
    func menu(_ usual: [UIMenuElement]) -> UIMenu? { delegate?.textField(self, editMenuForCharactersInRanges: [NSValue(range: picked)], suggestedActions: usual) ?? UIMenu(children: usual) }
}

/// How much of the caret is seen. It is whole for half a second after it came somewhere, then goes in steps and comes back, once a
/// second. That is for somebody who looks at the app while it runs; in a picture and in a test it is always there.
@_spi(Modules) @MainActor public enum Blink {
    public static var isOn = false
    private static var last: (view: ObjectIdentifier, at: CGRect)?, since = 0.0, asked = 0.0
    private static let steps: [(until: Double, seen: CGFloat)] = [(0.5375, 1), (0.575, 0.75), (0.6125, 0.5), (0.65, 0.25), (0.8875, 0), (0.925, 0.25), (0.9625, 0.5), (1, 0.75)]
    /// It is whole again for half a second.
    static func again(_ v: UIView) { if last?.view == ObjectIdentifier(v) { last = nil } }
    static func seen(_ v: UIView, _ r: CGRect) -> CGFloat {
        guard isOn else { return 1 }
        let now = Frame.time, id = ObjectIdentifier(v)
        if last?.view != id || last?.at != r { (last, since) = ((id, r), now) }
        let t = (now - since).truncatingRemainder(dividingBy: 1), step = steps.first { t < $0.until } ?? steps[0], left = max(0.001, step.until - t)
        // Nothing else may happen until the next step.
        if asked <= now { asked = now + left; Frame.after(left) {} }
        return step.seen
    }
}
/// The caret, as whoever draws it.
final class CaretPlace: UIView, UITextCursorView {
    var isBlinking = true
    func resetBlinkAnimation() { superview.map { Blink.again($0) } }
    init() { super.init(frame: .zero); (isOpaque, isUserInteractionEnabled) = (false, false) }
    required init?(coder: NSCoder) { super.init(coder: coder) }
}
@MainActor @preconcurrency public protocol UITextCursorView: UIView { var isBlinking: Bool { get set }; func resetBlinkAnimation() }
