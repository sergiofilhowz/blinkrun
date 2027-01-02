import Foundation

// The system's help with writing, in a view of an app's own. There is none here, as on an iPhone that has no Apple Intelligence, and so it never asks the delegate for anything.

@_foreign public nonisolated struct UIWritingToolsResultOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let plainText = Self(rawValue: 1), richText = Self(rawValue: 2), list = Self(rawValue: 4), table = Self(rawValue: 8), presentationIntent = Self(rawValue: 16)
}
@MainActor @preconcurrency open class UIWritingToolsCoordinator: NSObject, UIInteraction {
    @_foreign public nonisolated enum State: Int, Sendable { case inactive, noninteractive, interactiveResting, interactiveStreaming }
    @_foreign public nonisolated enum TextUpdateReason: Int, Sendable { case typing, undoRedo }
    @_foreign public nonisolated enum TextReplacementReason: Int, Sendable { case interactive, noninteractive, temporary, accepted, rejected }
    @_foreign public nonisolated enum TextDecoration: Int, Sendable { case none, grammarUnderline }
    @_foreign public nonisolated enum ContextScope: Int, Sendable { case userSelection, fullDocument, visibleArea }
    @_foreign public nonisolated enum TextAnimation: Int, Sendable { case anticipate, remove, insert, anticipateInactive = 8, translate, indicateGrammar }
    public final class Context: NSObject {
        public let attributedString: NSAttributedString, range: NSRange, identifier = UUID()
        public var resolvedRange: NSRange { range }
        public init(attributedString: NSAttributedString, range: NSRange) { (self.attributedString, self.range) = (attributedString, range); super.init() }
    }
    public final class AnimationParameters: NSObject {
        public let duration = 0.0, delay = 0.0
        public var progressHandler: ((Float) -> Void)?, completionHandler: (() -> Void)?
    }
    @MainActor @preconcurrency public protocol Delegate: NSObjectProtocol {
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsContextsFor scope: ContextScope, completion: @escaping ([Context]) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, replace range: NSRange, in context: Context, proposedText: NSAttributedString, reason: TextReplacementReason, animationParameters: AnimationParameters?, completion: @escaping (NSAttributedString?) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, select ranges: [NSValue], in context: Context, completion: @escaping () -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsBoundingBezierPathsFor range: NSRange, in context: Context, completion: @escaping ([UIBezierPath]) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsUnderlinePathsFor range: NSRange, in context: Context, completion: @escaping ([UIBezierPath]) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, prepareFor animation: TextAnimation, for range: NSRange, in context: Context, completion: @escaping () -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsPreviewFor animation: TextAnimation, of range: NSRange, in context: Context, completion: @escaping (UITargetedPreview?) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsPreviewFor animation: TextAnimation, of range: NSRange, in context: Context, textDecoration: TextDecoration, completion: @escaping (UITargetedPreview?) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, willChangeTo state: State, completion: @escaping () -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsRangeInContextWithIdentifierFor point: CGPoint, completion: @escaping (NSRange, UUID) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsSingleContainerSubrangesOf range: NSRange, in context: Context, completion: @escaping ([NSValue]) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsDecorationContainerViewFor range: NSRange, in context: Context, completion: @escaping (UIView) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsGrammarResultsFor context: Context, completion: @escaping ([NSTextCheckingResult]) -> Void)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, setGrammarCheckingEnabled enabled: Bool)
        func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, finish animation: TextAnimation, for range: NSRange, in context: Context, completion: @escaping () -> Void)
    }
    open class var isWritingToolsAvailable: Bool { false }
    open weak var delegate: (any Delegate)?
    open private(set) weak var view: UIView?
    open weak var effectContainerView: UIView?, decorationContainerView: UIView?
    open var state: State { .inactive }
    open var preferredBehavior = UIWritingToolsBehavior.default, preferredResultOptions: UIWritingToolsResultOptions = [], includesTextListMarkers = false
    open var behavior: UIWritingToolsBehavior { .none }
    open var resultOptions: UIWritingToolsResultOptions { preferredResultOptions }
    public required init(delegate: (any Delegate)?) { self.delegate = delegate; super.init() }
    open func willMove(to v: UIView?) {}
    open func didMove(to v: UIView?) { view = v }
    open func stopWritingTools() {}
    open func updateRange(_ range: NSRange, with text: NSAttributedString, reason: TextUpdateReason, forContextWithIdentifier: UUID) {}
    open func updateForReflowedTextInContextWithIdentifier(_ id: UUID) {}
    /// Nobody finds faults of grammar here: there are none to show, and nothing that moves for them.
    open func showGrammarPresentation(for range: NSRange, in context: Context) -> Bool { false }
    open func startTextAnimation(_ a: TextAnimation, for range: NSRange, in context: Context, writingDirection: NSWritingDirection) -> UUID? { nil }
    open func cancelTextAnimations(identifiers: [UUID]) {}
}
/// What they only need who want to do more than put words in the place of others.
extension UIWritingToolsCoordinator.Delegate {
    public func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsPreviewFor animation: UIWritingToolsCoordinator.TextAnimation, of range: NSRange, in context: UIWritingToolsCoordinator.Context, textDecoration: UIWritingToolsCoordinator.TextDecoration, completion: @escaping (UITargetedPreview?) -> Void) { completion(nil) }
    public func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, willChangeTo state: UIWritingToolsCoordinator.State, completion: @escaping () -> Void) { completion() }
    public func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsRangeInContextWithIdentifierFor point: CGPoint, completion: @escaping (NSRange, UUID) -> Void) {}
    public func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsSingleContainerSubrangesOf range: NSRange, in context: UIWritingToolsCoordinator.Context, completion: @escaping ([NSValue]) -> Void) { completion([NSValue(range: range)]) }
    public func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsDecorationContainerViewFor range: NSRange, in context: UIWritingToolsCoordinator.Context, completion: @escaping (UIView) -> Void) { if let v = c.decorationContainerView ?? c.view { completion(v) } }
    public func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, requestsGrammarResultsFor context: UIWritingToolsCoordinator.Context, completion: @escaping ([NSTextCheckingResult]) -> Void) { completion([]) }
    public func writingToolsCoordinator(_ c: UIWritingToolsCoordinator, setGrammarCheckingEnabled enabled: Bool) {}
}
public nonisolated func UIWritingToolsCoordinatorTextAnimationDebugDescription(_ a: UIWritingToolsCoordinator.TextAnimation) -> String { "\(a)" }
extension NSAttributedString.Key {
    /// Words that they have to leave alone
    public nonisolated static let writingToolsExclusionAttributeName = NSAttributedString.Key("NSWritingToolsExclusion")
}
/// What was said before, for a keyboard that knows of it; no message comes here.
@MainActor @preconcurrency open class UIConversationContext: NSObject {
    open var threadIdentifier = "", entries: [Entry] = [], selfIdentifiers: Set<String> = [], responsePrimaryRecipientIdentifiers: Set<String> = [], participantNameByIdentifier: [String: PersonNameComponents] = [:]
    /// A message of it.
    @MainActor @preconcurrency open class Entry: NSObject { open var entryIdentifier = "", replyThreadIdentifier: String?, text = "", sentDate = Date(), senderIdentifier = "", primaryRecipientIdentifiers: Set<String> = [] }
}
/// Letters between people.
public final class UIMailConversationContext: UIConversationContext, @unchecked Sendable {
    public var responseSubject = "", responseSecondaryRecipientIdentifiers: Set<String> = [], responseHasCustomSignature = false
    public final class MailEntry: UIConversationContext.Entry, @unchecked Sendable {
        @_foreign public nonisolated enum Kind: Int, Sendable { case none, personal, promotion, social, transaction, news }
        public var kind = Kind.none, responseSecondaryRecipientIdentifiers: Set<String> = []
    }
}
/// Short messages.
public final class UIMessageConversationContext: UIConversationContext, @unchecked Sendable {
    public var isJunk = false
    public final class MessageEntry: UIConversationContext.Entry, @unchecked Sendable {
        @_foreign public nonisolated enum DataKind: Int, Sendable { case text, attachment, other }
        public var dataKind = DataKind.text, wasSentBySelf = false
    }
}
