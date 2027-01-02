import CoreGraphics
import Foundation

// The focus that a keyboard or a remote moves from view to view. A finger moves none, so on this phone nothing of it ever happens: an app's
// own answers are never asked for, as at Apple's simulator without a keyboard that goes through all controls.

@_foreign public nonisolated struct UIFocusHeading: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let up = Self(rawValue: 1), down = Self(rawValue: 2), left = Self(rawValue: 4), right = Self(rawValue: 8), next = Self(rawValue: 16), previous = Self(rawValue: 32), first = Self(rawValue: 64), last = Self(rawValue: 128)
}
@MainActor @preconcurrency open class UIFocusUpdateContext: NSObject {
    public internal(set) weak var previouslyFocusedItem: (any UIFocusItem)?, nextFocusedItem: (any UIFocusItem)?
    open var previouslyFocusedView: UIView? { previouslyFocusedItem as? UIView }
    open var nextFocusedView: UIView? { nextFocusedItem as? UIView }
    public internal(set) var focusHeading: UIFocusHeading = []
}
@MainActor @preconcurrency open class UITableViewFocusUpdateContext: UIFocusUpdateContext { public internal(set) var previouslyFocusedIndexPath: IndexPath?, nextFocusedIndexPath: IndexPath? }
@MainActor @preconcurrency open class UICollectionViewFocusUpdateContext: UIFocusUpdateContext { public internal(set) var previouslyFocusedIndexPath: IndexPath?, nextFocusedIndexPath: IndexPath? }
@MainActor @preconcurrency public protocol UIFocusAnimationContext: NSObjectProtocol { var duration: TimeInterval { get } }
@MainActor @preconcurrency open class UIFocusAnimationCoordinator: NSObject {
    private final class Short: NSObject, UIFocusAnimationContext { var duration: TimeInterval { 0.25 } }
    open func addCoordinatedAnimations(_ a: (() -> Void)?, completion: (() -> Void)? = nil) { UIView.animate(withDuration: 0.25) { a?() } completion: { _ in completion?() } }
    open func addCoordinatedFocusingAnimations(_ a: ((any UIFocusAnimationContext) -> Void)?, completion: (() -> Void)? = nil) { addCoordinatedAnimations({ a?(Short()) }, completion: completion) }
    open func addCoordinatedUnfocusingAnimations(_ a: ((any UIFocusAnimationContext) -> Void)?, completion: (() -> Void)? = nil) { addCoordinatedAnimations({ a?(Short()) }, completion: completion) }
}
@MainActor @preconcurrency open class UIFocusMovementHint: NSObject, NSCopying {
    public let movementDirection = CGVector.zero, perspectiveTransform = CATransform3DIdentity, rotation = CGVector.zero, translation = CGVector.zero, interactionTransform = CATransform3DIdentity
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
/// A place that takes the focus for others
@MainActor @preconcurrency open class UIFocusGuide: UILayoutGuide {
    /// Who is asked in its place
    open var isEnabled = true, preferredFocusEnvironments: [any UIFocusEnvironment]! = []
    open weak var preferredFocusedView: UIView?
}
@MainActor @preconcurrency open class UIFocusHaloEffect: UIFocusEffect {
    let path: UIBezierPath?
    open weak var referenceView: UIView?, containerView: UIView?
    open var position = Position.automatic
    @_foreign public nonisolated enum Position: Int, Sendable { case automatic, outside, inside }
    public override init() { path = nil; super.init() }
    public init(path p: UIBezierPath) { path = p; super.init() }
    public init(rect r: CGRect) { path = UIBezierPath(rect: r); super.init() }
    public init(roundedRect r: CGRect, cornerRadius c: CGFloat, curve: CALayerCornerCurve) { path = UIBezierPath(roundedRect: r, cornerRadius: c); super.init() }
}
@MainActor @preconcurrency public protocol UIFocusItemScrollableContainer: UIFocusItemContainer { var contentOffset: CGPoint { get set }; var contentSize: CGSize { get }; var visibleSize: CGSize { get } }
extension UIScrollView: UIFocusItemScrollableContainer { public var visibleSize: CGSize { bounds.size } }
@MainActor @preconcurrency open class UIFocusDebugger: NSObject {
    private final class Words: NSObject, UIFocusDebuggerOutput { let words: String; init(_ s: String) { words = s }; override var description: String { words } }
    open class func help() -> any UIFocusDebuggerOutput { Words("Nothing on this phone moves a focus.") }
    open class func status() -> any UIFocusDebuggerOutput { Words("No focused item was found.") }
    open class func checkFocusability(for e: any UIFocusEnvironment) -> any UIFocusDebuggerOutput { Words("Nothing on this phone moves a focus.") }
    open class func focusGroups(for e: any UIFocusEnvironment) -> any UIFocusDebuggerOutput { Words("Nothing on this phone moves a focus.") }
    open class func preferredFocusEnvironments(for e: any UIFocusEnvironment) -> any UIFocusDebuggerOutput { Words("Nothing on this phone moves a focus.") }
    open class func simulateFocusUpdateRequest(from e: any UIFocusEnvironment) -> any UIFocusDebuggerOutput { Words("Nothing on this phone moves a focus.") }
}
public protocol UIFocusDebuggerOutput: NSObjectProtocol {}
@_foreign public nonisolated struct UIFocusSoundIdentifier: Hashable, RawRepresentable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ raw: String) { rawValue = raw }; public static let none = Self(rawValue: "none"), `default` = Self(rawValue: "default") }
extension UIFocusSystem {
    public class func environment(_ e: any UIFocusEnvironment, contains o: any UIFocusEnvironment) -> Bool { e.contains(o) }
    public class func register(_ sound: URL, forSoundIdentifier: UIFocusSoundIdentifier) {}
}
@_foreign public nonisolated enum UIFocusItemDeferralMode: Int, Sendable { case automatic, always, never }
