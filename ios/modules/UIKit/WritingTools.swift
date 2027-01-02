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
    @_foreign public nonisolated enum TextReplacementReason: Int, Sendable { case interactive, noninteractive }
    @_foreign public nonisolated enum ContextScope: Int, Sendable { case userSelection, fullDocument, visibleArea }
    @_foreign public nonisolated enum TextAnimation: Int, Sendable { case anticipate, remove, insert, anticipateInactive = 8, translate }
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
    public init(delegate: (any Delegate)?) { self.delegate = delegate; super.init() }
    open func willMove(to v: UIView?) {}
    open func didMove(to v: UIView?) { view = v }
    open func stopWritingTools() {}
    open func updateRange(_ range: NSRange, with text: NSAttributedString, reason: TextUpdateReason, forContextWithIdentifier: UUID) {}
    open func updateForReflowedTextInContextWithIdentifier(_ id: UUID) {}
}
extension NSAttributedString.Key {
    /// Words that they have to leave alone
    public nonisolated static let writingToolsExclusionAttributeName = NSAttributedString.Key("NSWritingToolsExclusion")
}
/// What was said before, for a keyboard that knows of it; no message comes here.
@MainActor @preconcurrency open class UIConversationContext: NSObject {
    open var threadIdentifier = "", entries: [Entry] = [], selfIdentifiers: Set<String> = [], responsePrimaryRecipientIdentifiers: Set<String> = [], participantNameByIdentifier: [String: PersonNameComponents] = [:], isJunk = false
    /// A message of it.
    @MainActor @preconcurrency open class Entry: NSObject { open var entryIdentifier = "", replyThreadIdentifier: String?, text = "", sentDate = Date(), senderIdentifier = "", primaryRecipientIdentifiers: Set<String> = [] }
}
