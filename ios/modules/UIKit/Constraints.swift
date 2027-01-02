import CoreGraphics

// Constraints between the edges of views, and who keeps them. `Ties` works out what they come to.

@_foreign public nonisolated enum NSLayoutAttribute: Int, Sendable {
    case notAnAttribute, left, right, top, bottom, leading, trailing, width, height, centerX, centerY, lastBaseline, firstBaseline, leftMargin, rightMargin, topMargin, bottomMargin, leadingMargin, trailingMargin, centerXWithinMargins, centerYWithinMargins
    /// Where it is on the screen depends on the way one reads.
    var readsAlong: Bool { switch self { case .leading, .trailing, .leadingMargin, .trailingMargin: true; default: false } }
}
/// An anchor of whatever axis, by what it stands for
@MainActor private protocol Anchored: AnyObject { var item: AnyObject? { get }; var what: NSLayoutAttribute { get } }
/// How far it is from one anchor to another: as good as a width or a height, and less than nothing if the other comes first.
@MainActor final class AnchorGap: NSObject {
    private(set) weak var from: AnyObject?
    private(set) weak var to: AnyObject?
    let begins: NSLayoutAttribute, ends: NSLayoutAttribute
    fileprivate init(_ a: any Anchored, _ b: any Anchored) { (from, begins, to, ends) = (a.item, a.what, b.item, b.what) }
}
@objc @MainActor @preconcurrency open class NSLayoutAnchor<AnchorType: AnyObject>: NSObject, Anchored {
    let what: NSLayoutAttribute
    public private(set) weak var item: AnyObject?
    /// What it measures, if that is no view
    fileprivate let span: AnchorGap?
    public required convenience init?(coder: NSCoder) { unready("the edge of a view out of an archive") }
    init(_ i: AnyObject?, _ w: NSLayoutAttribute, _ s: AnchorGap? = nil) { (item, what, span) = (i, w, s) }
    /// Each time it is asked for it is another one. They are equal if they stand for the same.
    open override func isEqual(_ o: Any?) -> Bool { (o as? any Anchored).map { ($0 as AnyObject) === self || item != nil && $0.item === item && $0.what == what } ?? false }
    open override var hash: Int { (item.map { ObjectIdentifier($0).hashValue } ?? 0) ^ what.rawValue }
    fileprivate func bind(_ r: NSLayoutConstraint.Relation, _ o: NSLayoutAnchor?, _ c: CGFloat, _ m: CGFloat = 1) -> NSLayoutConstraint { let k = NSLayoutConstraint(item, what, r, o?.item, o?.what ?? .notAnAttribute, o == nil ? 0 : m, c); if span != nil || o?.span != nil { k.spans = (span, o?.span) }; return k }
    public func constraint(equalTo a: NSLayoutAnchor<AnchorType>, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.equal, a, c) }
    public func constraint(greaterThanOrEqualTo a: NSLayoutAnchor<AnchorType>, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.greaterThanOrEqual, a, c) }
    public func constraint(lessThanOrEqualTo a: NSLayoutAnchor<AnchorType>, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.lessThanOrEqual, a, c) }
    /// What the system leaves between two views.
    fileprivate static var space: CGFloat { 8 }
}
@MainActor @preconcurrency public final class NSLayoutXAxisAnchor: NSLayoutAnchor<NSLayoutXAxisAnchor> {
    public func anchorWithOffset(to a: NSLayoutXAxisAnchor) -> NSLayoutDimension { let s = AnchorGap(self, a); return NSLayoutDimension(s.from, .width, s) }
    public func constraint(equalToSystemSpacingAfter a: NSLayoutXAxisAnchor, multiplier m: CGFloat) -> NSLayoutConstraint { bind(.equal, a, Self.space * m) }
    public func constraint(greaterThanOrEqualToSystemSpacingAfter a: NSLayoutXAxisAnchor, multiplier m: CGFloat) -> NSLayoutConstraint { bind(.greaterThanOrEqual, a, Self.space * m) }
    public func constraint(lessThanOrEqualToSystemSpacingAfter a: NSLayoutXAxisAnchor, multiplier m: CGFloat) -> NSLayoutConstraint { bind(.lessThanOrEqual, a, Self.space * m) }
}
@MainActor @preconcurrency public final class NSLayoutYAxisAnchor: NSLayoutAnchor<NSLayoutYAxisAnchor> {
    private func below(_ r: NSLayoutConstraint.Relation, _ a: NSLayoutYAxisAnchor, _ m: CGFloat) -> NSLayoutConstraint { let k = bind(r, a, Self.space * m); k.lines = m; return k }
    public func anchorWithOffset(to a: NSLayoutYAxisAnchor) -> NSLayoutDimension { let s = AnchorGap(self, a); return NSLayoutDimension(s.from, .height, s) }
    public func constraint(equalToSystemSpacingBelow a: NSLayoutYAxisAnchor, multiplier m: CGFloat) -> NSLayoutConstraint { below(.equal, a, m) }
    public func constraint(greaterThanOrEqualToSystemSpacingBelow a: NSLayoutYAxisAnchor, multiplier m: CGFloat) -> NSLayoutConstraint { below(.greaterThanOrEqual, a, m) }
    public func constraint(lessThanOrEqualToSystemSpacingBelow a: NSLayoutYAxisAnchor, multiplier m: CGFloat) -> NSLayoutConstraint { below(.lessThanOrEqual, a, m) }
}
@MainActor @preconcurrency public final class NSLayoutDimension: NSLayoutAnchor<NSLayoutDimension> {
    public func constraint(equalToConstant c: CGFloat) -> NSLayoutConstraint { bind(.equal, nil, c) }
    public func constraint(greaterThanOrEqualToConstant c: CGFloat) -> NSLayoutConstraint { bind(.greaterThanOrEqual, nil, c) }
    public func constraint(lessThanOrEqualToConstant c: CGFloat) -> NSLayoutConstraint { bind(.lessThanOrEqual, nil, c) }
    public func constraint(equalTo a: NSLayoutDimension, multiplier m: CGFloat, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.equal, a, c, m) }
    public func constraint(greaterThanOrEqualTo a: NSLayoutDimension, multiplier m: CGFloat, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.greaterThanOrEqual, a, c, m) }
    public func constraint(lessThanOrEqualTo a: NSLayoutDimension, multiplier m: CGFloat, constant c: CGFloat = 0) -> NSLayoutConstraint { bind(.lessThanOrEqual, a, c, m) }
}
@MainActor @preconcurrency open class NSLayoutConstraint: NSObject {
    /// Which of all it was that were said. They are worked out in that order, by which goes what is left open.
    nonisolated(unsafe) static var said = 0
    var turn = 0
    public typealias Axis = NSLayoutAxis
    public typealias Attribute = NSLayoutAttribute
    @_foreign("NSLayoutRelation") public nonisolated enum Relation: Int, Sendable { case lessThanOrEqual = -1, equal, greaterThanOrEqual }
    public let firstAttribute: Attribute, secondAttribute: Attribute, relation: Relation, multiplier: CGFloat
    public private(set) weak var firstItem: AnyObject?
    public private(set) weak var secondItem: AnyObject?
    open var constant: CGFloat { get { lines.flatMap(spacing) ?? said } set { lines = nil; if said != newValue { said = newValue; holder?.tiesChanged() } } }
    private var said: CGFloat
    /// How many lines the first is below the second one, where the letters that stand on them say how far that is: also those that they get later.
    var lines: CGFloat?
    private func spacing(_ n: CGFloat) -> CGFloat? {
        func font(_ o: AnyObject?, _ a: Attribute) -> UIFont? {
            guard a == .firstBaseline || a == .lastBaseline else { return nil }
            return switch o { case let l as UILabel: l.font; case let f as UITextField: f.font; case let t as UITextView: t.font; case let b as UIButton: b.titleLabel?.font; default: nil }
        }
        // Measured: a line of the font, or from one font down to its letters' depth and up to the other's height; to an edge a tenth more than a line, and above a lower edge no more than what is left of that under the top of a capital.
        let one: CGFloat
        switch (font(secondItem, secondAttribute), font(firstItem, firstAttribute)) {
        case (nil, nil): return nil
        case (let a?, let b?): one = a == b ? a.lineHeight + a.leading : b.ascender - a.descender
        case (nil, let b?): one = b.lineHeight * 1.1
        case (let a?, nil): one = a.lineHeight * 1.1 - a.capHeight
        }
        let scale = UIScreen.main.scale
        return ((one * n * scale) - 0.001).rounded(.up) / scale
    }
    open var priority = UILayoutPriority.required { didSet { if priority != oldValue { holder?.tiesChanged() } } }
    open var identifier: String?
    /// What its ends measure, where that is no view
    fileprivate(set) var spans: (AnchorGap?, AnchorGap?)?
    /// All that it ties together
    var ends: [AnyObject] { (spans?.0.map { [$0.from, $0.to] } ?? [firstItem]).compactMap { $0 } + (spans?.1.map { [$0.from, $0.to] } ?? [secondItem]).compactMap { $0 } }
    open var firstAnchor: NSLayoutAnchor<AnyObject> { NSLayoutAnchor(firstItem, firstAttribute, spans?.0) }
    open var secondAnchor: NSLayoutAnchor<AnyObject>? { secondItem.map { NSLayoutAnchor($0, secondAttribute, spans?.1) } }
    /// The view that keeps it: the nearest that both ends are in, or are.
    private weak var holder: UIView?
    init(_ a: AnyObject?, _ of: Attribute, _ r: Relation, _ b: AnyObject?, _ to: Attribute, _ m: CGFloat, _ c: CGFloat) { (firstItem, firstAttribute, relation, secondItem, secondAttribute, multiplier, said) = (a, of, r, b, to, m, c) }
    public convenience override init() { self.init(nil, .notAnAttribute, .equal, nil, .notAnAttribute, 1, 0) }
    public convenience init(item a: Any, attribute: Attribute, relatedBy: Relation, toItem b: Any?, attribute to: Attribute, multiplier: CGFloat, constant: CGFloat) { self.init(a as AnyObject, attribute, relatedBy, b as AnyObject?, b == nil ? .notAnAttribute : to, b == nil ? 1 : multiplier, constant) }
    static func view(_ i: AnyObject?) -> UIView? { i as? UIView ?? (i as? UILayoutGuide)?.owningView }
    open var isActive = false {
        didSet {
            guard isActive != oldValue else { return }
            guard isActive else { holder?.drop(self); holder = nil; return }
            guard let a = Self.view(firstItem) else { isActive = false; return }
            let others = ends.dropFirst().compactMap(Self.view)
            guard let both = others.allSatisfy({ $0 === a }) ? a : sequence(first: a, next: \.superview).first(where: { up in others.allSatisfy { $0.isDescendant(of: up) } }) else {
                fatalError("Unable to activate constraint with anchors \(a) and \(others.first { !$0.isDescendant(of: a) }!) because they have no common ancestor.  Does the constraint or its anchors reference items in different view hierarchies?  That's illegal.")
            }
            holder = both
            both.keep(self)
        }
    }
    public class func activate(_ c: [NSLayoutConstraint]) { for one in c { one.isActive = true } }
    public class func deactivate(_ c: [NSLayoutConstraint]) { for one in c { one.isActive = false } }
    public class func constraints(withVisualFormat f: String, options: FormatOptions = [], metrics: [String: Any]?, views: [String: Any]) -> [NSLayoutConstraint] { VisualFormat.read(f, options, metrics, views) }
    @_foreign public nonisolated struct FormatOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let alignAllLeft = Self(rawValue: 2), alignAllRight = Self(rawValue: 4), alignAllTop = Self(rawValue: 8), alignAllBottom = Self(rawValue: 16), alignAllLeading = Self(rawValue: 32), alignAllTrailing = Self(rawValue: 64), alignAllCenterX = Self(rawValue: 512), alignAllCenterY = Self(rawValue: 1024), alignAllLastBaseline = Self(rawValue: 2048), alignAllFirstBaseline = Self(rawValue: 4096)
        public static let directionLeadingToTrailing = Self([]), directionLeftToRight = Self(rawValue: 1 << 16), directionRightToLeft = Self(rawValue: 2 << 16)
        public static let spacingEdgeToEdge = Self([]), spacingBaselineToBaseline = Self(rawValue: 1 << 19)
        public static let alignmentMask = Self(rawValue: 0xffff), directionMask = Self(rawValue: 3 << 16), spacingMask = Self(rawValue: 1 << 19)
    }
}
@MainActor @preconcurrency open class UILayoutGuide: NSObject {
    public required init?(coder: NSCoder) { unready("a guide of a layout out of an archive") }
    weak var owner: UIView?
    /// Who is said to own it has it from then on.
    public weak var owningView: UIView? { get { owner } set { if let v = newValue { v.addLayoutGuide(self) } else { owner?.removeLayoutGuide(self) } } }
    /// What the system says of its own; where the constraints put one of an app.
    let edges: ((UIView) -> UIEdgeInsets)?, scrolls: Scrolls?
    var place = CGRect.zero
    /// The two of a scroll view: what it shows in, and all that it shows.
    enum Scrolls { case frame, content }
    open var identifier = ""
    public override init() { (edges, scrolls) = (nil, nil); super.init() }
    init(_ v: UIView, _ s: Scrolls? = nil, _ f: @escaping (UIView) -> UIEdgeInsets) { (owner, edges, scrolls) = (v, f, s) }
    open var layoutFrame: CGRect {
        guard let v = owningView else { return .zero }
        if scrolls == .content { return CGRect(origin: .zero, size: (v as! UIScrollView).contentSize) }
        return edges.map { v.bounds.inset(by: $0(v)) } ?? place
    }
    open var leadingAnchor: NSLayoutXAxisAnchor { .init(self, .leading) }
    open var trailingAnchor: NSLayoutXAxisAnchor { .init(self, .trailing) }
    open var leftAnchor: NSLayoutXAxisAnchor { .init(self, .left) }
    open var rightAnchor: NSLayoutXAxisAnchor { .init(self, .right) }
    open var topAnchor: NSLayoutYAxisAnchor { .init(self, .top) }
    open var bottomAnchor: NSLayoutYAxisAnchor { .init(self, .bottom) }
    open var centerXAnchor: NSLayoutXAxisAnchor { .init(self, .centerX) }
    open var centerYAnchor: NSLayoutYAxisAnchor { .init(self, .centerY) }
    public var hasAmbiguousLayout: Bool { false }
    public func constraintsAffectingLayout(for axis: NSLayoutConstraint.Axis) -> [NSLayoutConstraint] { owningView.map { sequence(first: $0, next: \.superview).flatMap(\.constraints).filter { c in c.ends.contains { $0 === self } && Side(c.firstAttribute).axis == axis.rawValue } } ?? [] }
    open var widthAnchor: NSLayoutDimension { .init(self, .width) }
    open var heightAnchor: NSLayoutDimension { .init(self, .height) }
}

/// What a view has to do with constraints. One that has nothing to do with them has none of it.
@MainActor final class Tied {
    var held: [NSLayoutConstraint] = [], guides: [UILayoutGuide] = []
    /// The system's guides, by what they are
    var own: [(name: String, guide: UILayoutGuide)] = []
    /// How many constraints have one end in it and the other outside of it
    var crossed = 0
    /// How many that are kept further up end at it
    var ends = 0
    /// What is free at its edges, where somebody said so: by sides, or by the way it reads.
    var margins: UIEdgeInsets?, ways: NSDirectionalEdgeInsets?
    /// What bars that no view has leave of it, where it is among SwiftUI's
    var clear: UIEdgeInsets?
    var hugs: [UILayoutPriority?] = [nil, nil], resists: [UILayoutPriority?] = [nil, nil]
    /// For the views in it: what was worked out, whether that is so no longer, and those that are to go to another place.
    var ties: Ties?, isOld = false, waiting: [UIView] = []
    /// Where constraints want it, until the view it is in is laid out.
    var place: CGRect?
    /// Who counted it last, and as which.
    weak var counted: Ties?
    var number = 0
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
    public var firstBaselineAnchor: NSLayoutYAxisAnchor { .init(self, .firstBaseline) }
    public var lastBaselineAnchor: NSLayoutYAxisAnchor { .init(self, .lastBaseline) }

    func guide(_ name: String, _ s: UILayoutGuide.Scrolls? = nil, of kind: UILayoutGuide.Type = UILayoutGuide.self, _ f: @escaping (UIView) -> UIEdgeInsets = { _ in .zero }) -> UILayoutGuide {
        let t = needTied()
        if let g = t.own.first(where: { $0.name == name })?.guide { return g }
        let g = kind == UIKeyboardLayoutGuide.self ? UIKeyboardLayoutGuide(self, s, f) : kind == ShapedGuide.self ? ShapedGuide(self, s, f) : UILayoutGuide(self, s, f)
        g.identifier = name
        t.own.append((name, g))
        return g
    }
    /// What the keyboard covers, or the end of what is safe when there is none.
    public var keyboardLayoutGuide: UIKeyboardLayoutGuide {
        guide("UIViewKeyboardLayoutGuide", of: UIKeyboardLayoutGuide.self) { v in
            var y = v.bounds.maxY - (v.keyboardLayoutGuide.usesBottomSafeArea ? v.safeAreaInsets.bottom : 0)
            if let w = v.window { y = min(y, v.convert(CGPoint(x: 0, y: Keyboard.top(in: w)), from: w).y) }
            return UIEdgeInsets(top: y - v.bounds.minY, left: 0, bottom: min(0, v.bounds.maxY - y), right: 0)
        } as! UIKeyboardLayoutGuide
    }
    /// So much over the keys a finger on a list in it takes hold of them already.
    var keysPadding: CGFloat { (tied?.own.first { $0.name == "UIViewKeyboardLayoutGuide" }?.guide as? UIKeyboardLayoutGuide)?.keyboardDismissPadding ?? 0 }
    public var safeAreaLayoutGuide: UILayoutGuide { guide("UIViewSafeAreaLayoutGuide") { $0.safeAreaInsets } }
    public var layoutMarginsGuide: UILayoutGuide { guide("UIViewLayoutMarginsGuide") { $0.layoutMargins } }
    public var readableContentGuide: UILayoutGuide { guide("UIViewReadableContentGuide") { $0.layoutMargins } }
    public var layoutGuides: [UILayoutGuide] { tied?.guides ?? [] }
    public func addLayoutGuide(_ g: UILayoutGuide) { g.owner?.removeLayoutGuide(g); needTied().guides.append(g); g.owner = self; tiesChanged() }
    public func removeLayoutGuide(_ g: UILayoutGuide) { tied?.guides.removeAll { $0 === g }; letGo { $0 === g }; if g.owner === self { g.owner = nil }; tiesChanged() }

    public var constraints: [NSLayoutConstraint] { tied?.held ?? [] }
    public func addConstraint(_ c: NSLayoutConstraint) { c.isActive = true }
    public func addConstraints(_ c: [NSLayoutConstraint]) { NSLayoutConstraint.activate(c) }
    public func removeConstraint(_ c: NSLayoutConstraint) { c.isActive = false }
    public func removeConstraints(_ c: [NSLayoutConstraint]) { NSLayoutConstraint.deactivate(c) }
    /// More than one place would do for it. Nobody is told here which.
    public var hasAmbiguousLayout: Bool { translatesAutoresizingMaskIntoConstraints ? false : ground.solved()?.isOpen(self) ?? false }
    public func exerciseAmbiguityInLayout() { if hasAmbiguousLayout { unready("the other places that a view may have whose constraints leave them open") } }
    public func constraintsAffectingLayout(for axis: NSLayoutConstraint.Axis) -> [NSLayoutConstraint] { sequence(first: self, next: \.superview).flatMap(\.constraints).filter { c in c.ends.contains { $0 === self } && Side(c.firstAttribute).axis == axis.rawValue } }

    func needTied() -> Tied { if let tied { return tied }; let t = Tied(); tied = t; return t }
    /// The view from which the places of those in this one are worked out: the nearest that has its own frame by itself and nothing in it tied to what is outside.
    var ground: UIView { var v = self; while let up = v.superview, !v.translatesAutoresizingMaskIntoConstraints || v.tied?.crossed ?? 0 > 0 || v.fillsWhatIsTied { v = up }; return v }
    /// What is in an effect's view is all of it, so that what it holds says how large the effect is.
    var fillsWhatIsTied: Bool { guard let up = superview as? UIVisualEffectView, up.contentView === self else { return false }; return !up.translatesAutoresizingMaskIntoConstraints }
    /// Something that the places of the views in this one come from is another.
    func tiesChanged() { let g = ground; g.needTied().isOld = true; g.setNeedsLayout(); g.grew() }

    fileprivate func cross(_ c: NSLayoutConstraint, _ n: Int) {
        useRules()
        let ends = c.ends
        for end in ends {
            let one = NSLayoutConstraint.view(end), isGuide = end is UILayoutGuide
            if let one, one !== self { one.needTied().ends += n }
            // A guide of a view's own is as good as its edges, but one that an app added lies in it.
            var v = isGuide && one?.tied?.guides.contains { g in ends.contains { $0 === g } } == true ? one : one === self ? self : one?.superview
            while let up = v, up !== self { up.needTied().crossed += n; v = up.superview }
        }
    }
    fileprivate func keep(_ c: NSLayoutConstraint) { NSLayoutConstraint.said += 1; c.turn = NSLayoutConstraint.said; needTied().held.append(c); cross(c, 1); tiesChanged() }
    fileprivate func drop(_ c: NSLayoutConstraint) { tied?.held.removeAll { $0 === c }; tiesChanged(); cross(c, -1) }
    /// Ends the constraints with something that isn't here any more.
    fileprivate func letGo(_ gone: (AnyObject) -> Bool) { for c in sequence(first: self, next: \.superview).flatMap(\.constraints) where c.ends.contains(where: gone) { c.isActive = false } }
    /// It goes out of the view it is in: what ties it, or something in it, to what stays is over.
    func untie() {
        guard let up = superview, tied != nil || !translatesAutoresizingMaskIntoConstraints else { return }
        up.letGo { one in NSLayoutConstraint.view(one)?.isDescendant(of: self) == true }
        if !translatesAutoresizingMaskIntoConstraints { up.tiesChanged() }
    }
}

