import CoreGraphics

// What few views are asked for. All of it is in one object, which a view has once it was told any of it.

@MainActor final class Rare {
    var least: UIContentSizeCategory?, most: UIContentSizeCategory?
    var corners: UICornerConfiguration?, motion: [UIMotionEffect] = [], hover: UIHoverStyle?
    var largeTitle: String?, largeImage: UIImage?, showsLarge = false, scalesLarge = false, largeInsets = UIEdgeInsets.zero
    /// What it took over from what is said of all of its kind
    var stamped: [Int: Any] = [:], named: [String: Any?] = [:]
    var touchOptions: UIAccessibility.DirectTouchOptions = []
    var restores: String?, group: String?, groupPriority = UIFocusGroupPriority.ignored
}
@_foreign public nonisolated struct UIFocusGroupPriority: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let ignored = Self(rawValue: 0), previouslyFocused = Self(rawValue: 1000), prioritized = Self(rawValue: 2000), currentlyFocused = Self(rawValue: Int.max) }

extension UIView {
    private func rarely<T>(_ k: ReferenceWritableKeyPath<Rare, T>, _ v: T) { if rare == nil { rare = Rare() }; rare![keyPath: k] = v }

    // MARK: How large words get in it
    public var minimumContentSizeCategory: UIContentSizeCategory? { get { rare?.least } set { rarely(\.least, newValue); traitsMayHaveChanged() } }
    public var maximumContentSizeCategory: UIContentSizeCategory? { get { rare?.most } set { rarely(\.most, newValue); traitsMayHaveChanged() } }
    public var appliedContentSizeCategoryLimitsDescription: String { sequence(first: self) { $0.superview }.filter { $0.rare?.least != nil || $0.rare?.most != nil }.map { "\(type(of: $0)): \($0.rare?.least?.rawValue ?? "-") to \($0.rare?.most?.rawValue ?? "-")" }.joined(separator: "\n") }

    // MARK: Corners
    /// How round its corners are, which may go by what it lies in
    public var cornerConfiguration: UICornerConfiguration? { get { rare?.corners } set { rarely(\.corners, newValue); layer.cornerCurve = .continuous; if newValue == nil { layer.corners = nil }; rounds() } }
    public func effectiveRadius(corner: UIRectCorner) -> CGFloat {
        let all = layer.corners ?? [CACornerMask.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMaxXMaxYCorner, .layerMinXMaxYCorner].map { layer.maskedCorners.contains($0) ? layer.cornerRadius : 0 }
        return all[corner.contains(.topLeft) ? 0 : corner.contains(.topRight) ? 1 : corner.contains(.bottomRight) ? 2 : 3]
    }
    /// Its corners again, as it has another size or place
    func rounds() {
        guard let c = rare?.corners else { return }
        let most = min(bounds.width, bounds.height) / 2
        if let n = c.capsule { layer.corners = [CGFloat](repeating: min(most, n), count: 4); return }
        let each = zip(c.each, [UIRectCorner.topLeft, .topRight, .bottomRight, .bottomLeft]).map { r, at in min(most, r.least.map { max($0, around(at)) } ?? r.fixed) }
        layer.corners = c.isUniform ? each.map { _ in each.max()! } : each
    }
    /// What the corner of what it lies in leaves for one of its own, as far as it is from there
    private func around(_ at: UIRectCorner) -> CGFloat { superview?.around(at, frame) ?? 0 }
    /// The same of a room in it, whose corners go by its own if it has round ones
    @_spi(Modules) public func around(_ at: UIRectCorner, _ r: CGRect) -> CGFloat {
        guard let up = sequence(first: self as UIView, next: \.superview).first(where: { $0.rare?.corners != nil || $0.layer.cornerRadius > 0 || $0.layer.corners != nil || $0 is UIWindow }) else { return 0 }
        let r = convert(r, to: up), b = up.bounds, outer = up is UIWindow && up.layer.cornerRadius == 0 && up.layer.corners == nil ? Phone.corner : up.effectiveRadius(corner: at)
        let left = at == .topLeft || at == .bottomLeft, top = at == .topLeft || at == .topRight
        return max(0, outer - max(left ? r.minX - b.minX : b.maxX - r.maxX, top ? r.minY - b.minY : b.maxY - r.maxY))
    }

    // MARK: For somebody who hears the screen, or sees it in other colours
    /// What stays as it is where the phone turns all colours round, as a photo does
    public var accessibilityDirectTouchOptions: UIAccessibility.DirectTouchOptions { get { rare?.touchOptions ?? [] } set { rarely(\.touchOptions, newValue) } }

    // MARK: The rooms that the system leaves in it
    public nonisolated struct LayoutRegion: Hashable, Sendable {
        /// Which way it gives way to the round corners, and to what the system has in them
        public enum AdaptivityAxis: Int, Sendable { case horizontal, vertical }
        enum Kind: Hashable, Sendable { case safe, margins, readable, bar }
        let kind: Kind, corner: AdaptivityAxis?
        public static func safeArea(cornerAdaptation c: AdaptivityAxis? = nil) -> Self { Self(kind: .safe, corner: c) }
        public static func margins(cornerAdaptation c: AdaptivityAxis? = nil) -> Self { Self(kind: .margins, corner: c) }
        public static func readableContent(cornerAdaptation c: AdaptivityAxis? = nil) -> Self { Self(kind: .readable, corner: c) }
        /// Where a bar of an app's own would stand, as high as the system's or as said
        public static func bar(onEdge e: UIRectEdge) -> Self { Self(kind: .bar, corner: nil) }
        public static func bar(onEdge e: UIRectEdge, extent: CGFloat) -> Self { Self(kind: .bar, corner: nil) }
        public static func bar(onEdge e: NSDirectionalRectEdge) -> Self { Self(kind: .bar, corner: nil) }
        public static func bar(onEdge e: NSDirectionalRectEdge, extent: CGFloat) -> Self { Self(kind: .bar, corner: nil) }
    }
    public func layoutGuide(for r: LayoutRegion) -> UILayoutGuide {
        switch (r.kind, r.corner) {
        case (.bar, _): unready("the place of a bar at an edge")
        case (.safe, nil): safeAreaLayoutGuide
        case (.margins, nil): layoutMarginsGuide
        case (.readable, nil): readableContentGuide
        case (let k, let c?): guide("UIView-\(k)-\(c)") { $0.edgeInsets(for: r) }
        }
    }
    public func edgeInsets(for r: LayoutRegion) -> UIEdgeInsets {
        let i: UIEdgeInsets
        switch r.kind {
        case .safe: i = safeAreaInsets
        case .margins: i = layoutMargins
        case .readable: let f = readableContentGuide.layoutFrame; i = UIEdgeInsets(top: f.minY - bounds.minY, left: f.minX - bounds.minX, bottom: bounds.maxY - f.maxY, right: bounds.maxX - f.maxX)
        case .bar: unready("the place of a bar at an edge")
        }
        guard let c = r.corner, window != nil else { return i }
        // Measured: what lies in a corner stays as far from its edge as the round of it goes in at its middle, with the radius that is left there, or that of half of the view.
        func deep(_ at: UIRectCorner) -> CGFloat { let s = traitCollection.displayScale; return (min(around(at, bounds), bounds.width / 2, bounds.height / 2) * (1 - 0.5.squareRoot()) * s).rounded() / s }
        let (tl, tr, bl, br) = (deep(.topLeft), deep(.topRight), deep(.bottomLeft), deep(.bottomRight)), s = safeAreaInsets
        var more = UIEdgeInsets.zero
        if c == .vertical { (more.top, more.bottom) = (max(0, max(tl, tr) - s.top), max(0, max(bl, br) - s.bottom)) } else { (more.left, more.right) = (max(0, max(tl, bl) - s.left), max(0, max(tr, br) - s.right)) }
        return UIEdgeInsets(top: i.top + more.top, left: i.left + more.left, bottom: i.bottom + more.bottom, right: i.right + more.right)
    }
    public func directionalEdgeInsets(for r: LayoutRegion) -> NSDirectionalEdgeInsets { let i = edgeInsets(for: r), turned = effectiveUserInterfaceLayoutDirection == .rightToLeft; return NSDirectionalEdgeInsets(top: i.top, leading: turned ? i.right : i.left, bottom: i.bottom, trailing: turned ? i.left : i.right) }

    // MARK: What moves with the phone: this one lies still
    public var motionEffects: [UIMotionEffect] { get { rare?.motion ?? [] } set { rarely(\.motion, newValue) } }
    public func addMotionEffect(_ m: UIMotionEffect) { rarely(\.motion, motionEffects + [m]) }
    public func removeMotionEffect(_ m: UIMotionEffect) { if rare != nil { rare!.motion.removeAll { $0 === m } } }

    // MARK: For words so large that a bar has no room for them
    public var showsLargeContentViewer: Bool { get { rare?.showsLarge ?? false } set { rarely(\.showsLarge, newValue) } }
    public var largeContentTitle: String? { get { rare?.largeTitle } set { rarely(\.largeTitle, newValue) } }
    public var largeContentImage: UIImage? { get { rare?.largeImage } set { rarely(\.largeImage, newValue) } }
    public var scalesLargeContentImage: Bool { get { rare?.scalesLarge ?? false } set { rarely(\.scalesLarge, newValue) } }
    public var largeContentImageInsets: UIEdgeInsets { get { rare?.largeInsets ?? .zero } set { rarely(\.largeInsets, newValue) } }

    // MARK: For others than fingers
    public var hoverStyle: UIHoverStyle? { get { rare?.hover } set { rarely(\.hover, newValue) } }
    public var focusGroupIdentifier: String? { get { rare?.group } set { rarely(\.group, newValue) } }
    public var focusGroupPriority: UIFocusGroupPriority { get { rare?.groupPriority ?? .ignored } set { rarely(\.groupPriority, newValue) } }
    public var restorationIdentifier: String? { get { rare?.restores } set { rarely(\.restores, newValue) } }
    public var maskView: UIView? { get { mask } set { mask = newValue } }

    /// A point of it that stays where it is as it turns or grows. Another one leaves the middle, and so moves the view.
    public var anchorPoint: CGPoint { get { layer.anchorPoint } set { layer.anchorPoint = newValue } }
    /// What lies in it of the screen, as a picture whose middle stretches
    public func resizableSnapshotView(from r: CGRect, afterScreenUpdates: Bool, withCapInsets c: UIEdgeInsets) -> UIView? {
        guard !r.isEmpty, !bounds.isEmpty else { return nil }
        let k = window?.screen.scale ?? UIScreen.main.scale
        guard let part = picture(scale: k).cropping(to: CGRect(x: (r.minX - bounds.minX) * k, y: (r.minY - bounds.minY) * k, width: r.width * k, height: r.height * k)) else { return nil }
        let i = UIImage(cgImage: part, scale: k, orientation: .up), v = UIImageView(image: c == .zero ? i : i.resizableImage(withCapInsets: c, resizingMode: .stretch))
        v.frame = CGRect(origin: .zero, size: r.size)
        return v
    }
    /// What changed of the traits is told at once.
    public func updateTraitsIfNeeded() { traitsMayHaveChanged() }
}
extension UIViewController { public func updateTraitsIfNeeded() { viewIfLoaded?.traitsMayHaveChanged() } }

// MARK: Corners

public nonisolated struct UICornerRadius: Hashable, Sendable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    /// A radius, or the least one of a corner that goes by what it lies in
    let fixed: CGFloat, least: CGFloat?
    private init(_ f: CGFloat, _ l: CGFloat?) { (fixed, least) = (f, l) }
    public init(floatLiteral v: Double) { self.init(CGFloat(v), nil) }
    public init(integerLiteral v: Int) { self.init(CGFloat(v), nil) }
    public static func fixed(_ r: CGFloat) -> Self { Self(r, nil) }
    public static func containerConcentric(minimum: CGFloat? = nil) -> Self { Self(0, minimum ?? 0) }
}
public nonisolated struct UICornerConfiguration: Hashable, Sendable {
    /// From the top left one clockwise; or as round as its height allows, up to so much
    let each: [UICornerRadius], capsule: CGFloat?, isUniform: Bool
    private init(_ e: [UICornerRadius], capsule: CGFloat? = nil, uniform: Bool = false) { (each, self.capsule, isUniform) = (e, capsule, uniform) }
    public static func capsule(maximumRadius m: CGFloat? = nil) -> Self { Self([], capsule: m ?? .infinity) }
    public static func corners(radius r: UICornerRadius) -> Self { Self([r, r, r, r]) }
    public static func uniformCorners(radius r: UICornerRadius) -> Self { Self([r, r, r, r], uniform: true) }
    public static func corners(topLeftRadius a: UICornerRadius? = nil, topRightRadius b: UICornerRadius? = nil, bottomLeftRadius c: UICornerRadius? = nil, bottomRightRadius d: UICornerRadius? = nil) -> Self { Self([a ?? 0, b ?? 0, d ?? 0, c ?? 0]) }
    public static func uniformEdges(leftRadius l: UICornerRadius, rightRadius r: UICornerRadius) -> Self { Self([l, r, r, l]) }
    public static func uniformEdges(topRadius t: UICornerRadius, bottomRadius b: UICornerRadius) -> Self { Self([t, t, b, b]) }
    public static func uniformTopRadius(_ t: UICornerRadius, bottomLeftRadius l: UICornerRadius? = nil, bottomRightRadius r: UICornerRadius? = nil) -> Self { Self([t, t, r ?? 0, l ?? 0]) }
    public static func uniformBottomRadius(_ b: UICornerRadius, topLeftRadius l: UICornerRadius? = nil, topRightRadius r: UICornerRadius? = nil) -> Self { Self([l ?? 0, r ?? 0, b, b]) }
    public static func uniformLeftRadius(_ l: UICornerRadius, topRightRadius t: UICornerRadius? = nil, bottomRightRadius b: UICornerRadius? = nil) -> Self { Self([l, t ?? 0, b ?? 0, l]) }
    public static func uniformRightRadius(_ r: UICornerRadius, topLeftRadius t: UICornerRadius? = nil, bottomLeftRadius b: UICornerRadius? = nil) -> Self { Self([t ?? 0, r, r, b ?? 0]) }
}

// MARK: Motion, hover, large words

@MainActor @preconcurrency open class UIMotionEffect: NSObject { public override init() { super.init() }; open func keyPathsAndRelativeValues(forViewerOffset o: UIOffset) -> [String: Any]? { nil } }
@MainActor @preconcurrency open class UIInterpolatingMotionEffect: UIMotionEffect {
    @_foreign("UIInterpolatingMotionEffectType") public nonisolated enum EffectType: Int, Sendable { case tiltAlongHorizontalAxis, tiltAlongVerticalAxis }
    public let keyPath: String, type: EffectType
    open var minimumRelativeValue: Any?, maximumRelativeValue: Any?
    public init(keyPath k: String, type t: EffectType) { (keyPath, type) = (k, t); super.init() }
    open override func keyPathsAndRelativeValues(forViewerOffset o: UIOffset) -> [String: Any]? {
        guard let a = number(minimumRelativeValue), let b = number(maximumRelativeValue) else { return nil }
        let at = Double(type == .tiltAlongHorizontalAxis ? o.horizontal : o.vertical)
        return [keyPath: NSNumber(value: a + (b - a) * (at + 1) / 2)]
    }
}
@MainActor @preconcurrency open class UIMotionEffectGroup: UIMotionEffect {
    open var motionEffects: [UIMotionEffect]?
    open override func keyPathsAndRelativeValues(forViewerOffset o: UIOffset) -> [String: Any]? { motionEffects?.reduce(into: [:]) { $0.merge($1.keyPathsAndRelativeValues(forViewerOffset: o) ?? [:]) { a, _ in a } } }
}
@MainActor @preconcurrency public final class UIHoverStyle: NSObject {
    public var effect: (any UIHoverEffect)?, shape: UIShape?, isEnabled = true
    public init(effect e: (any UIHoverEffect)? = UIHoverAutomaticEffect(), shape s: UIShape? = nil) { (effect, shape) = (e, s) }
    public convenience init(shape s: UIShape?) { self.init(effect: UIHoverAutomaticEffect(), shape: s) }
    public class func automatic() -> UIHoverStyle { UIHoverStyle() }
}
public nonisolated protocol UIHoverEffect: Sendable {}
public nonisolated struct UIHoverAutomaticEffect: UIHoverEffect { public init() {} }
public nonisolated struct UIHoverHighlightEffect: UIHoverEffect { public init() {} }
public nonisolated struct UIHoverLiftEffect: UIHoverEffect { public init() {} }
extension UIHoverEffect where Self == UIHoverAutomaticEffect { public static var automatic: Self { Self() } }
extension UIHoverEffect where Self == UIHoverHighlightEffect { public static var highlight: Self { Self() } }
extension UIHoverEffect where Self == UIHoverLiftEffect { public static var lift: Self { Self() } }
@MainActor @preconcurrency public struct UIShape {
    let path: (CGRect) -> UIBezierPath
    public static func fixedRect(_ r: CGRect, cornerRadius c: CGFloat = 0) -> UIShape { UIShape { _ in UIBezierPath(roundedRect: r, cornerRadius: c) } }
    public static func rect(cornerRadius c: CGFloat = 0) -> UIShape { UIShape { UIBezierPath(roundedRect: $0, cornerRadius: c) } }
    public static var rect: UIShape { UIShape { UIBezierPath(rect: $0) } }
    public static var capsule: UIShape { UIShape { UIBezierPath(roundedRect: $0, cornerRadius: min($0.width, $0.height) / 2) } }
    public static var circle: UIShape { UIShape { r in let n = min(r.width, r.height); return UIBezierPath(ovalIn: CGRect(x: r.midX - n / 2, y: r.midY - n / 2, width: n, height: n)) } }
    public static func path(_ p: UIBezierPath) -> UIShape { UIShape { _ in p } }
}
/// Shows what a finger holds in large, where words are as large as for those who see badly. It isn't shown here.
@MainActor @preconcurrency public final class UILargeContentViewerInteraction: Interaction {
    public weak var delegate: (any UILargeContentViewerInteractionDelegate)?
    public let gestureRecognizerForExclusionRelationship: UIGestureRecognizer = UILongPressGestureRecognizer(target: nil, action: nil)
    public init(delegate: (any UILargeContentViewerInteractionDelegate)?) { self.delegate = delegate; super.init() }
    public override init() { super.init() }
    public static var isEnabled: Bool { UIScreen.main.traitCollection.preferredContentSizeCategory.isAccessibilityCategory }
    public static let enabledStatusDidChangeNotification = Notification.Name("UILargeContentViewerInteractionEnabledStatusDidChangeNotification")
}
@MainActor @preconcurrency public protocol UILargeContentViewerItem: NSObjectProtocol { var showsLargeContentViewer: Bool { get }; var largeContentTitle: String? { get }; var largeContentImage: UIImage? { get }; var scalesLargeContentImage: Bool { get }; var largeContentImageInsets: UIEdgeInsets { get } }
@MainActor @preconcurrency public protocol UILargeContentViewerInteractionDelegate: NSObjectProtocol {
    func largeContentViewerInteraction(_ i: UILargeContentViewerInteraction, didEndOn item: (any UILargeContentViewerItem)?, at p: CGPoint)
    func largeContentViewerInteraction(_ i: UILargeContentViewerInteraction, itemAt p: CGPoint) -> (any UILargeContentViewerItem)?
}
extension UILargeContentViewerInteractionDelegate {
    public func largeContentViewerInteraction(_ i: UILargeContentViewerInteraction, didEndOn item: (any UILargeContentViewerItem)?, at p: CGPoint) {}
    public func largeContentViewerInteraction(_ i: UILargeContentViewerInteraction, itemAt p: CGPoint) -> (any UILargeContentViewerItem)? { nil }
}
extension UIView: UILargeContentViewerItem {}

// MARK: Where the keyboard is

/// A guide whose constraints may hold only while it is near an edge, or away from it
@MainActor @preconcurrency open class UITrackingLayoutGuide: UILayoutGuide {
    private var near: [UInt: [NSLayoutConstraint]] = [:], away: [UInt: [NSLayoutConstraint]] = [:]
    /// Keys that stand below
    var edgesNear: NSDirectionalRectEdge { .bottom }
    open func setConstraints(_ c: [NSLayoutConstraint], activeWhenNearEdge e: NSDirectionalRectEdge) { near[e.rawValue]?.forEach { $0.isActive = false }; near[e.rawValue] = c; tracks() }
    open func setConstraints(_ c: [NSLayoutConstraint], activeWhenAwayFrom e: NSDirectionalRectEdge) { away[e.rawValue]?.forEach { $0.isActive = false }; away[e.rawValue] = c; tracks() }
    open func constraints(activeWhenNearEdge e: NSDirectionalRectEdge) -> [NSLayoutConstraint] { near[e.rawValue] ?? [] }
    open func constraints(activeWhenAwayFrom e: NSDirectionalRectEdge) -> [NSLayoutConstraint] { away[e.rawValue] ?? [] }
    open func removeAllTrackedConstraints() { for all in [near, away] { for c in all.values.joined() { c.isActive = false } }; (near, away) = ([:], [:]) }
    private func tracks() {
        for (e, all) in near { for c in all { c.isActive = edgesNear.rawValue & e == e } }
        for (e, all) in away { for c in all { c.isActive = edgesNear.rawValue & e == 0 } }
    }
}
@MainActor @preconcurrency open class UIKeyboardLayoutGuide: UITrackingLayoutGuide {
    /// Whether it ends where it is safe while there are no keys, or at the edge of the view
    open var usesBottomSafeArea = true { didSet { if usesBottomSafeArea != oldValue { owningView?.keyboardMoved(); owningView?.tiesChanged() } } }
    /// Keys of a phone don't leave the bottom. A finger that pulls them down takes hold so much above them.
    open var followsUndockedKeyboard = false, keyboardDismissPadding: CGFloat = 0
}
