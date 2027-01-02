import CoreGraphics

// Phones that fold: what an app asks of the fold, and two screens that share one. This phone is flat, so nothing of it is ever reserved.

@MainActor @preconcurrency public final class UIHinge: NSObject {
    @_foreign("UIHingeStatus") public nonisolated enum Status: Int, Sendable { case unknown, closed, partiallyOpen, fullyOpen }
    public let angle: CGFloat, status: Status
    init(_ a: CGFloat, _ s: Status) { (angle, status) = (a, s) }
}
/// Tells of the hinge whenever it moves. Without one it has nothing to tell.
@MainActor @preconcurrency public final class UIHingeInteraction: Interaction {
    @MainActor @preconcurrency public final class Update: NSObject { public var hinge: UIHinge? { nil } }
    public var isEnabled = true
    private let told: (UIHingeInteraction, Update) -> Void
    public init(updateHandler: @escaping (UIHingeInteraction, Update) -> Void) { told = updateHandler; super.init() }
}

extension UIView {
    /// A part of it that the fold goes through, or that something of the phone hides
    public nonisolated struct ReservedRegion: Hashable, Sendable {
        public struct Kind: Hashable, Sendable { let n: Int; public static let occlusion = Self(n: 0), division = Self(n: 1) }
        public struct QueryOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let includeInactive = Self(rawValue: 1) }
        public let frame: CGRect, margins: UIEdgeInsets, kind: Kind, isActive: Bool
    }
    public func reservedRegions(kind: ReservedRegion.Kind, options: ReservedRegion.QueryOptions = []) -> [ReservedRegion] { [] }
}

// MARK: Two screens

public nonisolated struct UIOverlayArrangement: UIArrangementViewController.Arrangement {
    public nonisolated struct ViewProperties: Sendable { public var edge: NSDirectionalRectEdge = [] }
    var ways: UIAxis = .both, said: [UIArrangementViewController.ViewPlacement: ViewProperties] = [:]
    public init() {}
    public func axes(_ a: UIAxis) -> Self { var s = self; s.ways = a; return s }
    public var defaultViewProperties: ViewProperties { ViewProperties() }
    /// They say where a screen goes once the phone is folded.
    public mutating func setViewProperties(_ p: ViewProperties, for w: UIArrangementViewController.ViewPlacement) { said[w] = p }
}
public nonisolated struct UISplitArrangement: UIArrangementViewController.Arrangement {
    public nonisolated struct Dimension: Hashable, Sendable {
        enum Kind: Hashable { case automatic, intrinsic, absolute, fractional }
        let kind: Kind, n: CGFloat
        public static var automatic: Self { Self(kind: .automatic, n: 0) }
        public static var intrinsic: Self { Self(kind: .intrinsic, n: 0) }
        public static func absolute(_ n: CGFloat) -> Self { Self(kind: .absolute, n: n) }
        public static func fractional(_ n: CGFloat) -> Self { Self(kind: .fractional, n: n) }
    }
    public nonisolated struct DimensionRange: Hashable, Sendable { public var minimum = Dimension.automatic, preferred = Dimension.automatic, maximum = Dimension.automatic; public init() {} }
    public nonisolated struct ViewProperties: Sendable { public var width = DimensionRange(), height = DimensionRange() }
    var ways: UIAxis = .both, said: [UIArrangementViewController.ViewPlacement: ViewProperties] = [:]
    public init() {}
    public func axes(_ a: UIAxis) -> Self { var s = self; s.ways = a; return s }
    public var defaultViewProperties: ViewProperties { ViewProperties() }
    public mutating func setViewProperties(_ p: ViewProperties, for w: UIArrangementViewController.ViewPlacement) { said[w] = p }
}

/// Has one screen over another, or beside it: by how the phone stands.
@MainActor @preconcurrency open class UIArrangementViewController: UIViewController {
    public nonisolated protocol Arrangement: Sendable {
        associatedtype ViewProperties
        var defaultViewProperties: ViewProperties { get }
        mutating func setViewProperties(_ p: ViewProperties, for w: ViewPlacement)
    }
    public nonisolated struct ViewPlacement: Hashable, Sendable { let n: Int; public static let primary = Self(n: 0), secondary = Self(n: 1) }
    public nonisolated struct ViewState: Equatable, Sendable { public let isHidden: Bool, splitAxis: UIAxis, zIndex: Int }
    private var two: [ViewPlacement: UIViewController] = [:], how: any Arrangement = UIOverlayArrangement()
    public init() { super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public final func updateArrangement<A: Arrangement>(_ a: A, animated: Bool = false) { how = a; again(animated) }
    public final func viewController(for p: ViewPlacement) -> UIViewController? { two[p] }
    public final func placement(for c: UIViewController) -> ViewPlacement? { two.first { $0.value === c }?.key }
    public final func setViewController(_ c: UIViewController?, for p: ViewPlacement, animated: Bool = false) {
        guard two[p] !== c else { return }
        if let old = two[p] { old.willMove(toParent: nil); old.viewIfLoaded?.removeFromSuperview(); old.removeFromParent() }
        two[p] = c
        if let c { addChild(c); if isViewLoaded { puts(c, p) }; c.didMove(toParent: self) }
        again(animated)
    }
    private func puts(_ c: UIViewController, _ p: ViewPlacement) { if p == .secondary { view.insertSubview(c.view, at: 0) } else { view.addSubview(c.view) } }
    private func again(_ animated: Bool) { guard let v = viewIfLoaded else { return }; v.setNeedsLayout(); if animated, v.window != nil { UIView.animate(withDuration: 0.35) { v.layoutIfNeeded() } } }
    open override func viewDidLoad() { super.viewDidLoad(); for p in [ViewPlacement.secondary, .primary] { if let c = two[p] { puts(c, p) } } }
    /// Along which way they lie beside each other, if they do: a screen that lies has them side by side, and one that stands one over the other.
    private var line: UIAxis { guard let s = how as? UISplitArrangement, let b = viewIfLoaded?.bounds else { return [] }; let way: UIAxis = b.width > b.height ? .horizontal : .vertical; return s.ways.contains(way) ? way : [] }
    /// The second one isn't seen where they may not lie as the phone does.
    private var hides: Bool { guard let b = viewIfLoaded?.bounds else { return false }; return !((how as? UISplitArrangement)?.ways ?? (how as? UIOverlayArrangement)?.ways ?? .both).contains(b.width > b.height ? .horizontal : .vertical) }
    public final func state(for p: ViewPlacement) -> ViewState? { two[p].map { _ in ViewState(isHidden: p == .secondary && hides, splitAxis: line, zIndex: how is UIOverlayArrangement && p == .primary ? 1 : 0) } }
    open override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let b = view.bounds, way = line
        two[.secondary]?.view.isHidden = hides
        guard let s = how as? UISplitArrangement, way != [], let a = two[.primary], let z = two[.secondary] else { for c in two.values { c.view.frame = b }; return }
        let flat = way == .horizontal, all = flat ? b.width : b.height
        func wants(_ p: ViewPlacement) -> UISplitArrangement.DimensionRange { let v = s.said[p] ?? s.defaultViewProperties; return flat ? v.width : v.height }
        func size(_ d: UISplitArrangement.Dimension, _ c: UIViewController) -> CGFloat? {
            switch d.kind {
            case .automatic: return nil
            case .absolute: return d.n
            case .fractional: return all * d.n
            case .intrinsic: let n = c.view.systemLayoutSizeFitting(CGSize(width: flat ? UIView.layoutFittingCompressedSize.width : b.width, height: flat ? b.height : UIView.layoutFittingCompressedSize.height), withHorizontalFittingPriority: flat ? .fittingSizeLevel : .required, verticalFittingPriority: flat ? .required : .fittingSizeLevel); return flat ? n.width : n.height
            }
        }
        let p = wants(.primary), q = wants(.secondary)
        func kept(_ n: CGFloat, _ r: UISplitArrangement.DimensionRange, _ c: UIViewController) -> CGFloat { min(max(n, size(r.minimum, c) ?? 0), size(r.maximum, c) ?? all) }
        let first = kept(all - kept(all - (size(p.preferred, a) ?? size(q.preferred, z).map { all - $0 } ?? all / 2), q, z), p, a)
        let turned = flat && view.effectiveUserInterfaceLayoutDirection == .rightToLeft
        a.view.frame = flat ? CGRect(x: turned ? b.maxX - first : b.minX, y: b.minY, width: first, height: b.height) : CGRect(x: b.minX, y: b.minY, width: b.width, height: first)
        z.view.frame = flat ? CGRect(x: turned ? b.minX : b.minX + first, y: b.minY, width: all - first, height: b.height) : CGRect(x: b.minX, y: b.minY + first, width: b.width, height: all - first)
    }
}
extension UIArrangementViewController.Arrangement where Self == UIOverlayArrangement { public static var overlay: Self { Self() } }
extension UIArrangementViewController.Arrangement where Self == UISplitArrangement { public static var split: Self { Self() } }

// MARK: A bar that stands beside what it is for

@_foreign public nonisolated enum UIVerticalBarBehavior: Int, Sendable { case automatic, disabled }
@_foreign public nonisolated enum UIVerticalBarCompressionBehavior: Int, Sendable { case automatic, prefersBarItems, prefersTabBar }
extension UIViewController {
    public var arrangementViewController: UIArrangementViewController? { var c = parent; while let p = c, !(p is UIArrangementViewController) { c = p.parent }; return c as? UIArrangementViewController }
    @objc open var preferredVerticalBarBehavior: UIVerticalBarBehavior { .automatic }
    @objc open var childForPreferredVerticalBarBehavior: UIViewController? { nil }
    /// Only a phone that folds has such a bar.
    public func setNeedsUpdateOfVerticalBarConfiguration() {}
}
