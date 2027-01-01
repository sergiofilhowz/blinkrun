import CoreGraphics

// Constraints between the edges of views. What is solved is what one pass can: an edge that follows one already known (of the
// view above, of a guide, of a view beside it), a length, a middle. A view that this doesn't place says so.

public nonisolated struct NSLayoutAttribute: Hashable, Sendable { let own: Int; public static let left = Self(own: 1), right = Self(own: 2), top = Self(own: 3), bottom = Self(own: 4), leading = Self(own: 5), trailing = Self(own: 6), width = Self(own: 7), height = Self(own: 8), centerX = Self(own: 9), centerY = Self(own: 10), notAnAttribute = Self(own: 0) }
@MainActor @preconcurrency open class NSLayoutAnchor<AnchorType: AnyObject>: NSObject {
    let item: NSObject, what: NSLayoutAttribute
    init(_ i: NSObject, _ w: NSLayoutAttribute) { (item, what) = (i, w) }
    private func bind(_ r: NSLayoutConstraint.Relation, _ o: NSLayoutAnchor?, _ c: CGFloat, _ m: CGFloat = 1) -> NSLayoutConstraint { NSLayoutConstraint(self.item, what, r, o?.item, o?.what ?? .notAnAttribute, m, c) }
    public func constraint(equalTo a: NSLayoutAnchor<AnchorType>, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.equal, a, c) }
    public func constraint(greaterThanOrEqualTo a: NSLayoutAnchor<AnchorType>, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.greaterThanOrEqual, a, c) }
    public func constraint(lessThanOrEqualTo a: NSLayoutAnchor<AnchorType>, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.lessThanOrEqual, a, c) }
    fileprivate func of(_ r: NSLayoutConstraint.Relation, _ o: NSLayoutAnchor?, _ c: CGFloat, _ m: CGFloat) -> NSLayoutConstraint { bind(r, o, c, m) }
}
@MainActor @preconcurrency public final class NSLayoutXAxisAnchor: NSLayoutAnchor<NSLayoutXAxisAnchor> {}
@MainActor @preconcurrency public final class NSLayoutYAxisAnchor: NSLayoutAnchor<NSLayoutYAxisAnchor> {}
@MainActor @preconcurrency public final class NSLayoutDimension: NSLayoutAnchor<NSLayoutDimension> {
    public func constraint(equalToConstant c: CGFloat) -> NSLayoutConstraint { of(.equal, nil, c, 0) }
    public func constraint(greaterThanOrEqualToConstant c: CGFloat) -> NSLayoutConstraint { of(.greaterThanOrEqual, nil, c, 0) }
    public func constraint(lessThanOrEqualToConstant c: CGFloat) -> NSLayoutConstraint { of(.lessThanOrEqual, nil, c, 0) }
    public func constraint(equalTo a: NSLayoutDimension, multiplier m: CGFloat, constant c: CGFloat = 0) -> NSLayoutConstraint { of(.equal, a, c, m) }
    public func constraint(lessThanOrEqualTo a: NSLayoutDimension, multiplier m: CGFloat, constant c: CGFloat = 0) -> NSLayoutConstraint { of(.lessThanOrEqual, a, c, m) }
}
@MainActor @preconcurrency open class NSLayoutConstraint: NSObject {
    public typealias Axis = NSLayoutAxis
    public typealias Attribute = NSLayoutAttribute
    public nonisolated enum Relation: Int, Sendable { case lessThanOrEqual = -1, equal, greaterThanOrEqual }
    public let firstAttribute: Attribute, secondAttribute: Attribute, relation: Relation, multiplier: CGFloat
    public private(set) weak var firstItem: AnyObject?, secondItem: AnyObject?
    open var constant: CGFloat { didSet { if constant != oldValue { owner?.superview?.setNeedsLayout() } } }
    open var priority = UILayoutPriority.required, identifier: String?
    init(_ a: NSObject, _ of: Attribute, _ r: Relation, _ b: NSObject?, _ to: Attribute, _ m: CGFloat, _ c: CGFloat) { (firstItem, firstAttribute, relation, secondItem, secondAttribute, multiplier, constant) = (a, of, r, b, to, m, c) }
    public convenience init(item a: Any, attribute: Attribute, relatedBy: Relation, toItem b: Any?, attribute to: Attribute, multiplier: CGFloat, constant: CGFloat) { self.init(a as! NSObject, attribute, relatedBy, b as? NSObject, to, multiplier, constant) }
    var owner: UIView? { firstItem as? UIView ?? (firstItem as? UILayoutGuide)?.owningView }
    open var isActive = false {
        didSet {
            guard isActive != oldValue, let owner else { return }
            if isActive { owner.held.append(self) } else { owner.held.removeAll { $0 === self } }
            owner.superview?.setNeedsLayout()
        }
    }
    public class func activate(_ c: [NSLayoutConstraint]) { for one in c { one.isActive = true } }
    public class func deactivate(_ c: [NSLayoutConstraint]) { for one in c { one.isActive = false } }
}
@MainActor @preconcurrency public final class UILayoutGuide: NSObject {
    public internal(set) weak var owningView: UIView?
    var frame: (UIView) -> CGRect = { $0.bounds }
    public var identifier = ""
    public override init() { super.init() }
    init(_ v: UIView, _ f: @escaping (UIView) -> CGRect) { (owningView, frame) = (v, f) }
    public var layoutFrame: CGRect { owningView.map(frame) ?? .zero }
    public var leadingAnchor: NSLayoutXAxisAnchor { .init(self, .leading) }
    public var trailingAnchor: NSLayoutXAxisAnchor { .init(self, .trailing) }
    public var leftAnchor: NSLayoutXAxisAnchor { .init(self, .left) }
    public var rightAnchor: NSLayoutXAxisAnchor { .init(self, .right) }
    public var topAnchor: NSLayoutYAxisAnchor { .init(self, .top) }
    public var bottomAnchor: NSLayoutYAxisAnchor { .init(self, .bottom) }
    public var centerXAnchor: NSLayoutXAxisAnchor { .init(self, .centerX) }
    public var centerYAnchor: NSLayoutYAxisAnchor { .init(self, .centerY) }
    public var widthAnchor: NSLayoutDimension { .init(self, .width) }
    public var heightAnchor: NSLayoutDimension { .init(self, .height) }
}
extension UIView {
    public var leadingAnchor: NSLayoutXAxisAnchor { .init(self, .leading) }
    public var trailingAnchor: NSLayoutXAxisAnchor { .init(self, .trailing) }
    public var leftAnchor: NSLayoutXAxisAnchor { .init(self, .left) }
    public var rightAnchor: NSLayoutXAxisAnchor { .init(self, .right) }
    public var topAnchor: NSLayoutYAxisAnchor { .init(self, .top) }
    public var bottomAnchor: NSLayoutYAxisAnchor { .init(self, .bottom) }
    public var centerXAnchor: NSLayoutXAxisAnchor { .init(self, .centerX) }
    public var centerYAnchor: NSLayoutYAxisAnchor { .init(self, .centerY) }
    public var widthAnchor: NSLayoutDimension { .init(self, .width) }
    public var heightAnchor: NSLayoutDimension { .init(self, .height) }
    /// What the keyboard covers, or the end of what is safe when there is none.
    public var keyboardLayoutGuide: UILayoutGuide {
        UILayoutGuide(self) { v in
            var y = v.bounds.maxY - v.safeAreaInsets.bottom
            if let w = v.window { y = min(y, v.convert(CGPoint(x: 0, y: Keyboard.top(in: w)), from: w).y) }
            return CGRect(x: v.bounds.minX, y: y, width: v.bounds.width, height: max(0, v.bounds.maxY - y))
        }
    }
    public var safeAreaLayoutGuide: UILayoutGuide { UILayoutGuide(self) { $0.bounds.inset(by: $0.safeAreaInsets) } }
    public var layoutMarginsGuide: UILayoutGuide { UILayoutGuide(self) { $0.bounds.inset(by: $0.layoutMargins) } }
    public var readableContentGuide: UILayoutGuide { layoutMarginsGuide }
    public var constraints: [NSLayoutConstraint] { held }
    public func addConstraint(_ c: NSLayoutConstraint) { c.isActive = true }
    public func addConstraints(_ c: [NSLayoutConstraint]) { NSLayoutConstraint.activate(c) }

    /// Places the views in this one that go by constraints. Those that wait for another go after it.
    func placeByConstraints(loose: Set<NSLayoutAttribute> = []) {
        var waiting = subviews.filter { !$0.translatesAutoresizingMaskIntoConstraints }
        guard !waiting.isEmpty else { return }
        while !waiting.isEmpty {
            // One that is tied to another that waits, too, goes by what it says of its own size when nobody can go before it.
            var left = waiting.filter { one in !one.place(in: self, waiting: waiting, loose: loose, sure: true) }
            if left.count == waiting.count, let i = left.firstIndex(where: { $0.place(in: self, waiting: waiting, loose: loose, sure: false) }) { left.remove(at: i) }
            if left.count == waiting.count { unready("placing \(type(of: left[0])) by its constraints") as Void }
            waiting = left
        }
    }
    /// The smallest it can be around the views in it that go by constraints: each tells how far the edges it is tied to are from
    /// where it ends when it begins at the other one.
    func tightened(_ size: CGSize, _ wide: Bool, _ tall: Bool) -> CGSize {
        let was = bounds.size
        defer { bounds.size = was; setNeedsLayout() }
        var out = CGSize(width: wide ? size.width : 0, height: tall ? size.height : 0)
        // Twice: how tall a text is depends on how wide it may be.
        for across in [true, false] where !(across ? wide : tall) {
            bounds.size = CGSize(width: across ? 10_000 : out.width, height: 10_000)
            placeByConstraints(loose: across ? [.trailing, .right] : [.bottom])
            var most: CGFloat = 0
            for v in subviews where !v.translatesAutoresizingMaskIntoConstraints {
                for c in v.held + held where c.relation != .lessThanOrEqual || c.secondItem === self {
                    let (mine, its, k) = c.firstItem === v ? (c.firstAttribute, c.secondAttribute, -c.constant) : (c.secondAttribute, c.firstAttribute, c.constant)
                    let guide = (c.firstItem === v ? c.secondItem : c.firstItem) as? UILayoutGuide
                    guard c.firstItem === v && c.secondItem === self || c.secondItem === v && c.firstItem === self || guide?.owningView === self, mine == its else { continue }
                    let end: Set<NSLayoutAttribute> = across ? [.trailing, .right] : [.bottom]
                    let more = guide.map { g in across ? bounds.maxX - g.layoutFrame.maxX : bounds.maxY - g.layoutFrame.maxY } ?? 0
                    if end.contains(mine) { most = max(most, (across ? v.frame.maxX : v.frame.maxY) + k + more) }
                }
            }
            if across { out.width = most.rounded(.up) } else { out.height = most }
        }
        return out
    }
    private func place(in above: UIView, waiting: [UIView], loose: Set<NSLayoutAttribute>, sure: Bool) -> Bool {
        var known: [NSLayoutAttribute: CGFloat] = [:], blocked = false
        let rtl = above.effectiveUserInterfaceLayoutDirection == .rightToLeft
        func side(_ a: NSLayoutAttribute) -> NSLayoutAttribute { a == .leading ? rtl ? .right : .left : a == .trailing ? rtl ? .left : .right : a }
        func value(_ a: NSLayoutAttribute, _ r: CGRect) -> CGFloat { switch side(a) { case .left: r.minX; case .right: r.maxX; case .top: r.minY; case .bottom: r.maxY; case .width: r.width; case .height: r.height; case .centerX: r.midX; default: r.midY } }
        // Written on this view, or on the one beside or above and about this one.
        let own = held.map { ($0, false) } + ([above] + above.subviews).flatMap(\.held).filter { $0.secondItem === self && $0.firstItem !== self }.map { ($0, true) }
        for (c, turned) in own.sorted(by: { $0.0.priority.rawValue > $1.0.priority.rawValue }) where c.relation == .equal {
            let (mine, its, to) = turned ? (c.secondAttribute, c.firstAttribute, c.firstItem) : (c.firstAttribute, c.secondAttribute, c.secondItem)
            guard known[side(mine)] == nil else { continue }
            if loose.contains(mine), to === above || (to as? UILayoutGuide)?.owningView === above { continue }
            var at: CGFloat = 0
            if let to {
                if to === self { continue }
                let sizes = its == .width || its == .height
                if to === above { at = value(its, above.bounds) } else if let g = to as? UILayoutGuide, let v = g.owningView { if waiting.contains(v) { blocked = true; continue }; at = value(its, sizes ? g.layoutFrame : above.convert(g.layoutFrame, from: v)) }
                else if let v = to as? UIView { if waiting.contains(v) { blocked = true; continue }; at = value(its, sizes ? v.bounds : above.convert(v.bounds, from: v)) }
            }
            known[side(mine)] = turned ? (at - c.constant) / (c.multiplier == 0 ? 1 : c.multiplier) : at * c.multiplier + c.constant
        }
        let natural = intrinsicContentSize
        func line(_ a: NSLayoutAttribute, _ b: NSLayoutAttribute, _ mid: NSLayoutAttribute, _ size: NSLayoutAttribute, _ own: CGFloat) -> (CGFloat, CGFloat)? {
            if let x = known[a], let y = known[b] { return (x, max(0, y - x)) }
            guard let n = known[size] ?? (own >= 0 && !(sure && blocked) ? own : nil) else { return nil }
            if let x = known[a] { return (x, n) }
            if let y = known[b] { return (y - n, n) }
            return known[mid].map { ($0 - n / 2, n) }
        }
        guard let x = line(.left, .right, .centerX, .width, natural.width), let y = line(.top, .bottom, .centerY, .height, natural.height) else { return false }
        frame = CGRect(x: x.0, y: y.0, width: x.1, height: y.1)
        return true
    }
}

/// The parts of a window that something of the phone's is over: its safe area, with room for the corners in one direction or the other.
public nonisolated struct UIViewLayoutRegion: Sendable { public enum AdaptivityAxis: Sendable { case horizontal, vertical }; let corners: AdaptivityAxis?, margins: Bool; public static func safeArea(cornerAdaptation c: AdaptivityAxis? = nil) -> Self { Self(corners: c, margins: false) }; public static func margins(cornerAdaptation c: AdaptivityAxis? = nil) -> Self { Self(corners: c, margins: true) } }
extension UIView { public func edgeInsets(for r: UIViewLayoutRegion) -> UIEdgeInsets { r.margins ? layoutMargins : safeAreaInsets } }
