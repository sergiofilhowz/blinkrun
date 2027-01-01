import CoreGraphics

@MainActor @preconcurrency public protocol UIGestureRecognizerDelegate: NSObjectProtocol {
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive press: UIPress) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool
}
extension UIGestureRecognizerDelegate {
    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { true }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { false }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool { false }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool { false }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { true }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive press: UIPress) -> Bool { true }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool { true }
}

@MainActor @preconcurrency open class UIGestureRecognizer: NSObject {
    @_foreign public nonisolated enum State: Int, Sendable { case possible, began, changed, ended, cancelled, failed; public static let recognized = State.ended }
    private final class Told { weak var target: AnyObject?; let action: Selector; init(_ t: AnyObject?, _ a: Selector) { (target, action) = (t, a) } }
    private var told: [Told] = []
    weak var on: UIView?
    /// Told like a target, for the module's own.
    var ear: (() -> Void)?
    var fingers: [UITouch] = [], mustFail: [UIGestureRecognizer] = [], later: Timer?

    public init(target: Any?, action: Selector?) { super.init(); if let target, let action { addTarget(target, action: action) } }
    @MainActor public override convenience init() { self.init(target: nil, action: nil) }
    open func addTarget(_ target: Any, action: Selector) { told.append(Told(target as AnyObject, action)) }
    open func removeTarget(_ target: Any?, action: Selector?) { told.removeAll { (target == nil || $0.target === target as AnyObject?) && (action == nil || $0.action == action) } }
    /// Ended and failed ones go back to the beginning once the ones they told are done.
    open var state = State.possible {
        didSet {
            changed(\UIGestureRecognizer.state, from: oldValue, to: state)
            guard state != .possible, state != .failed, oldValue != state || state == .changed else { return }
            for one in told { if let target = one.target { one.action.send(to: target, self) } }
            ear?()
        }
    }
    open weak var delegate: (any UIGestureRecognizerDelegate)?
    open var isEnabled = true { didSet { if !isEnabled, [.began, .changed].contains(state) { state = .cancelled; reset() } } }
    open var view: UIView? { on }
    open var cancelsTouchesInView = true, delaysTouchesBegan = false, delaysTouchesEnded = true, requiresExclusiveTouchType = true, name: String?
    open var allowedTouchTypes: [NSNumber] = [0, 1, 2, 3], allowedPressTypes: [NSNumber] = []
    open func require(toFail other: UIGestureRecognizer) { mustFail.append(other) }
    open var numberOfTouches: Int { fingers.count }
    open func location(in view: UIView?) -> CGPoint {
        guard !fingers.isEmpty else { return .zero }
        let all = fingers.map { $0.location(in: view) }
        return CGPoint(x: all.map(\.x).reduce(0, +) / CGFloat(all.count), y: all.map(\.y).reduce(0, +) / CGFloat(all.count))
    }
    open func location(ofTouch i: Int, in view: UIView?) -> CGPoint { fingers[i].location(in: view) }
    open var modifierFlags: UIKeyModifierFlags { [] }
    open var buttonMask: UIEvent.ButtonMask { [] }

    // For a subclass
    open func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {}
    open func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {}
    open func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {}
    open func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {}
    open func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent) {}
    open func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent) {}
    open func reset() {}
    open func ignore(_ touch: UITouch, for event: UIEvent) { fingers.removeAll { $0 === touch } }
    open func canPrevent(_ other: UIGestureRecognizer) -> Bool { true }
    open func canBePrevented(by other: UIGestureRecognizer) -> Bool { true }
    open func shouldRequireFailure(of other: UIGestureRecognizer) -> Bool { false }
    open func shouldBeRequiredToFail(by other: UIGestureRecognizer) -> Bool { false }
    open func shouldReceive(_ event: UIEvent) -> Bool { true }
}

@MainActor @preconcurrency open class UITapGestureRecognizer: UIGestureRecognizer {
    open var numberOfTapsRequired = 1, numberOfTouchesRequired = 1, buttonMaskRequired: UIEvent.ButtonMask = .primary
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
}
@MainActor @preconcurrency open class UILongPressGestureRecognizer: UIGestureRecognizer {
    open var minimumPressDuration: TimeInterval = 0.5, allowableMovement: CGFloat = 10, numberOfTapsRequired = 0, numberOfTouchesRequired = 1
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
}
@_foreign public nonisolated struct UIScrollTypeMask: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let discrete = Self(rawValue: 1), continuous = Self(rawValue: 2), all: Self = [.discrete, .continuous] }
@MainActor @preconcurrency open class UIPanGestureRecognizer: UIGestureRecognizer {
    open var minimumNumberOfTouches = 1, maximumNumberOfTouches = Int.max, allowedScrollTypesMask: UIScrollTypeMask = []
    var moved = CGPoint.zero, speed = CGPoint.zero, last = CGPoint.zero
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    open func translation(in view: UIView?) -> CGPoint { moved }
    open func setTranslation(_ p: CGPoint, in view: UIView?) { moved = p }
    open func velocity(in view: UIView?) -> CGPoint { speed }
    private var before = CGPoint.zero, step = CGPoint.zero, seen = CGPoint.zero, time: TimeInterval = 0
    /// When the finger had gone ten points. In a sheet it takes two pictures more until somebody has it, and it goes on from
    /// where the finger was in the one before: a sheet and what scrolls in it find out between them whose it is.
    private var far: TimeInterval?
    func isLate(_ away: CGFloat, _ t: TimeInterval) -> Bool {
        if far == nil, away >= 10 { far = t }
        return far.map { t - $0 < 0.03 } ?? true
    }
    func starts(_ p: CGPoint, _ t: TimeInterval) { (speed, before, step, seen, time, far) = (.zero, .zero, .zero, p, t, nil) }
    /// As fast as its last step, by a fifth, and for the rest as the one before.
    func sees(_ p: CGPoint, _ t: TimeInterval) {
        // What comes at the same moment is the same step.
        guard t - time > 0.004 else { return }
        let now = CGPoint(x: (p.x - seen.x) / (t - time), y: (p.y - seen.y) / (t - time)), was = step == .zero ? now : step
        before = speed == .zero ? now : speed
        speed = CGPoint(x: 0.2 * now.x + 0.8 * was.x, y: 0.2 * now.y + 0.8 * was.y)
        (step, seen, time) = (now, p, t)
    }
    /// The speed that it leaves something with: that of its last steps, also where it has rested since.
    func left() -> CGPoint { CGPoint(x: 0.25 * speed.x + 0.75 * before.x, y: 0.25 * speed.y + 0.75 * before.y) }
}
@MainActor @preconcurrency open class UIScreenEdgePanGestureRecognizer: UIPanGestureRecognizer { open var edges: UIRectEdge = [] }
@MainActor @preconcurrency open class UIPinchGestureRecognizer: UIGestureRecognizer {
    open var scale: CGFloat = 1
    open var velocity: CGFloat { 0 }
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
}
@MainActor @preconcurrency open class UIRotationGestureRecognizer: UIGestureRecognizer { open var rotation: CGFloat = 0; open var velocity: CGFloat { 0 } }
@MainActor @preconcurrency open class UISwipeGestureRecognizer: UIGestureRecognizer {
    @_foreign public nonisolated struct Direction: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let right = Self(rawValue: 1), left = Self(rawValue: 2), up = Self(rawValue: 4), down = Self(rawValue: 8) }
    open var direction = Direction.right, numberOfTouchesRequired = 1
}
@MainActor @preconcurrency open class UIHoverGestureRecognizer: UIGestureRecognizer {
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    open var zOffset: CGFloat { 0 }
}
