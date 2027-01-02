import CoreGraphics

// What a pencil writes into fields, and what a pointer chooses by drawing a frame. A phone knows neither, so nobody is ever asked.

@MainActor @preconcurrency public protocol UIScribbleInteractionDelegate: NSObjectProtocol {
    func scribbleInteraction(_ interaction: UIScribbleInteraction, shouldBeginAt location: CGPoint) -> Bool
    func scribbleInteractionShouldDelayFocus(_ interaction: UIScribbleInteraction) -> Bool
    func scribbleInteractionWillBeginWriting(_ interaction: UIScribbleInteraction)
    func scribbleInteractionDidFinishWriting(_ interaction: UIScribbleInteraction)
}
extension UIScribbleInteractionDelegate {
    public func scribbleInteraction(_ interaction: UIScribbleInteraction, shouldBeginAt location: CGPoint) -> Bool { true }
    public func scribbleInteractionShouldDelayFocus(_ interaction: UIScribbleInteraction) -> Bool { false }
    public func scribbleInteractionWillBeginWriting(_ interaction: UIScribbleInteraction) {}
    public func scribbleInteractionDidFinishWriting(_ interaction: UIScribbleInteraction) {}
}
@MainActor @preconcurrency public final class UIScribbleInteraction: Interaction {
    public private(set) weak var delegate: (any UIScribbleInteractionDelegate)?
    public init(delegate d: any UIScribbleInteractionDelegate) { delegate = d; super.init() }
    public var isHandlingWriting: Bool { false }
    public class var isPencilInputExpected: Bool { false }
}

/// Places that become fields once somebody writes there
@MainActor @preconcurrency public protocol UIIndirectScribbleInteractionDelegate: NSObjectProtocol {
    associatedtype ElementIdentifier: Hashable = String
    func indirectScribbleInteraction(_ interaction: any UIInteraction, requestElementsIn rect: CGRect, completion: @escaping ([ElementIdentifier]) -> Void)
    func indirectScribbleInteraction(_ interaction: any UIInteraction, isElementFocused elementIdentifier: ElementIdentifier) -> Bool
    func indirectScribbleInteraction(_ interaction: any UIInteraction, frameForElement elementIdentifier: ElementIdentifier) -> CGRect
    func indirectScribbleInteraction(_ interaction: any UIInteraction, focusElementIfNeeded elementIdentifier: ElementIdentifier, referencePoint focusReferencePoint: CGPoint, completion: @escaping ((any UIResponder & UITextInput)?) -> Void)
    func indirectScribbleInteraction(_ interaction: any UIInteraction, shouldDelayFocusForElement elementIdentifier: ElementIdentifier) -> Bool
    func indirectScribbleInteraction(_ interaction: any UIInteraction, willBeginWritingInElement elementIdentifier: ElementIdentifier)
    func indirectScribbleInteraction(_ interaction: any UIInteraction, didFinishWritingInElement elementIdentifier: ElementIdentifier)
}
extension UIIndirectScribbleInteractionDelegate {
    public func indirectScribbleInteraction(_ interaction: any UIInteraction, shouldDelayFocusForElement elementIdentifier: ElementIdentifier) -> Bool { false }
    public func indirectScribbleInteraction(_ interaction: any UIInteraction, willBeginWritingInElement elementIdentifier: ElementIdentifier) {}
    public func indirectScribbleInteraction(_ interaction: any UIInteraction, didFinishWritingInElement elementIdentifier: ElementIdentifier) {}
}
@MainActor @preconcurrency public final class UIIndirectScribbleInteraction<Delegate: UIIndirectScribbleInteractionDelegate>: Interaction {
    public private(set) weak var delegate: Delegate?
    public var isHandlingWriting: Bool { false }
    public init(delegate d: Delegate) { delegate = d; super.init() }
}

/// A frame that a pointer draws around what is to be chosen
@MainActor @preconcurrency public final class UIBandSelectionInteraction: Interaction {
    @_foreign public nonisolated enum State: Int, Sendable { case possible, began, selecting, ended }
    private let tells: (UIBandSelectionInteraction) -> Void
    public init(selectionHandler: @escaping (UIBandSelectionInteraction) -> Void) { tells = selectionHandler; super.init() }
    public convenience init(_ selectionHandler: @escaping (UIBandSelectionInteraction) -> Void) { self.init(selectionHandler: selectionHandler) }
    public var isEnabled = true, shouldBeginHandler: ((UIBandSelectionInteraction, CGPoint) -> Bool)?
    public var state: State { .possible }
    public var selectionRect: CGRect? { nil }
    public var initialModifierFlags: UIKeyModifierFlags { [] }
}
