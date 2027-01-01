import CoreGraphics
import Foundation

// What newer names have taken the place of, and apps still have: actions of a row, and what a hard press showed. No phone that is still made
// feels how hard somebody presses, and Apple's simulator says so, too.

/// One of the buttons behind a row, as it was before UIContextualAction
@MainActor @preconcurrency open class UITableViewRowAction: NSObject, NSCopying {
    @_foreign public nonisolated enum Style: Int, Sendable { case `default`, normal; public static let destructive = Self.default }
    public let style: Style
    open var title: String?, backgroundColor: UIColor?, backgroundEffect: UIVisualEffect?
    let handler: (UITableViewRowAction, IndexPath) -> Void
    public init(style: Style, title: String?, handler: @escaping (UITableViewRowAction, IndexPath) -> Void) { (self.style, self.title, self.handler) = (style, title, handler); super.init() }
    open func copy(with zone: NSZone? = nil) -> Any { let a = UITableViewRowAction(style: style, title: title, handler: handler); (a.backgroundColor, a.backgroundEffect) = (backgroundColor, backgroundEffect); return a }
    /// The row stays open until the app does something with the table.
    func newer(_ i: IndexPath) -> UIContextualAction {
        let a = UIContextualAction(style: style == .default ? .destructive : .normal, title: title) { [self] _, _, done in handler(self, i); done(false) }
        if let backgroundColor { a.backgroundColor = backgroundColor }
        return a
    }
}

@MainActor @preconcurrency public protocol UIViewControllerPreviewing: NSObjectProtocol {
    var previewingGestureRecognizerForFailureRelationship: UIGestureRecognizer { get }
    var delegate: any UIViewControllerPreviewingDelegate { get }
    var sourceView: UIView { get }
    var sourceRect: CGRect { get set }
}
@MainActor @preconcurrency public protocol UIViewControllerPreviewingDelegate: NSObjectProtocol {
    func previewingContext(_ c: any UIViewControllerPreviewing, viewControllerForLocation: CGPoint) -> UIViewController?
    func previewingContext(_ c: any UIViewControllerPreviewing, commit: UIViewController)
}
private final class Peek: NSObject, UIViewControllerPreviewing {
    let previewingGestureRecognizerForFailureRelationship = UIGestureRecognizer(), delegate: any UIViewControllerPreviewingDelegate, sourceView: UIView
    var sourceRect: CGRect
    init(_ d: any UIViewControllerPreviewingDelegate, _ v: UIView) { (delegate, sourceView, sourceRect) = (d, v, v.bounds) }
}
@MainActor @preconcurrency public protocol UIPreviewActionItem: NSObjectProtocol { var title: String { get } }
@MainActor @preconcurrency open class UIPreviewAction: NSObject, NSCopying, UIPreviewActionItem {
    @_foreign public nonisolated enum Style: Int, Sendable { case `default`, selected, destructive }
    public let title: String, handler: (any UIPreviewActionItem, UIViewController) -> Void
    let style: Style
    public init(title: String, style: Style, handler: @escaping (UIPreviewAction, UIViewController) -> Void) { (self.title, self.style, self.handler) = (title, style, { handler($0 as! UIPreviewAction, $1) }); super.init() }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
@MainActor @preconcurrency open class UIPreviewActionGroup: NSObject, NSCopying, UIPreviewActionItem {
    public let title: String
    let style: UIPreviewAction.Style, actions: [UIPreviewAction]
    public init(title: String, style: UIPreviewAction.Style, actions: [UIPreviewAction]) { (self.title, self.style, self.actions) = (title, style, actions); super.init() }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
extension UIViewController {
    @discardableResult public func registerForPreviewing(with d: any UIViewControllerPreviewingDelegate, sourceView v: UIView) -> any UIViewControllerPreviewing { Peek(d, v) }
    public func unregisterForPreviewing(withContext c: any UIViewControllerPreviewing) {}
}
@MainActor @preconcurrency public protocol UIPreviewInteractionDelegate: NSObjectProtocol {
    func previewInteractionShouldBegin(_ i: UIPreviewInteraction) -> Bool
    func previewInteraction(_ i: UIPreviewInteraction, didUpdatePreviewTransition: CGFloat, ended: Bool)
    func previewInteraction(_ i: UIPreviewInteraction, didUpdateCommitTransition: CGFloat, ended: Bool)
    func previewInteractionDidCancel(_ i: UIPreviewInteraction)
}
extension UIPreviewInteractionDelegate {
    public func previewInteractionShouldBegin(_ i: UIPreviewInteraction) -> Bool { true }
    public func previewInteraction(_ i: UIPreviewInteraction, didUpdateCommitTransition: CGFloat, ended: Bool) {}
}
@MainActor @preconcurrency open class UIPreviewInteraction: NSObject {
    public private(set) weak var view: UIView?
    open weak var delegate: (any UIPreviewInteractionDelegate)?
    public init(view v: UIView) { view = v; super.init() }
    open func location(in s: (any UICoordinateSpace)?) -> CGPoint { .zero }
    open func cancel() {}
}
