import CoreGraphics

/// Views in a row or in a column. It says to `Ties` what it wants of them, with the weights that the phone's has for each, so that
/// what gives way when there is too much or too little room is the same.
@MainActor @preconcurrency open class UIStackView: UIView {
    open override class var requiresConstraintBasedLayout: Bool { true }
    @_foreign("UIStackViewDistribution") public nonisolated enum Distribution: Int, Sendable { case fill, fillEqually, fillProportionally, equalSpacing, equalCentering }
    @_foreign("UIStackViewAlignment") public nonisolated enum Alignment: Int, Sendable { case fill, leading, firstBaseline, center, trailing, lastBaseline; public static let top = Self.leading, bottom = Self.trailing }
    public class nonisolated var spacingUseDefault: CGFloat { CGFloat(Float.greatestFiniteMagnitude) }
    public class nonisolated var spacingUseSystem: CGFloat { 1.17549435e-38 }

    public private(set) var arrangedSubviews: [UIView] = []
    open var axis = NSLayoutConstraint.Axis.horizontal { didSet { if axis != oldValue { tiesChanged() } } }
    open var distribution = Distribution.fill { didSet { if distribution != oldValue { tiesChanged() } } }
    open var alignment = Alignment.fill { didSet { if alignment != oldValue { tiesChanged() } } }
    open var spacing: CGFloat = 0 { didSet { if spacing != oldValue { isPlain = true; tiesChanged() } } }
    /// The phone's takes `spacingUseSystem` after one view for the number that it is, which is next to nothing, once `spacing` is another.
    private var isPlain = false
    open var isBaselineRelativeArrangement = false { didSet { if isBaselineRelativeArrangement != oldValue { tiesChanged() } } }
    open var isLayoutMarginsRelativeArrangement = false { didSet { if isLayoutMarginsRelativeArrangement != oldValue { tiesChanged() } } }
    private var spaces: [(after: ObjectIdentifier, is: CGFloat)] = []

    public override init(frame: CGRect) { super.init(frame: frame) }
    public convenience init(arrangedSubviews v: [UIView]) { self.init(frame: .zero); for one in v { addArrangedSubview(one) } }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }

    open func addArrangedSubview(_ v: UIView) { insertArrangedSubview(v, at: arrangedSubviews.filter { $0 !== v }.count) }
    open func insertArrangedSubview(_ v: UIView, at i: Int) {
        arrangedSubviews.removeAll { $0 === v }
        precondition(i <= arrangedSubviews.count, "\(type(of: self)) insertArrangedSubview:atIndex: index \(i) out of bounds for arrangedSubviews of count \(arrangedSubviews.count)")
        arrangedSubviews.insert(v, at: i)
        v.translatesAutoresizingMaskIntoConstraints = false
        if v.superview !== self { addSubview(v) }
        isPlain = false
        tiesChanged()
    }
    open func removeArrangedSubview(_ v: UIView) { arrangedSubviews.removeAll { $0 === v }; spaces.removeAll { $0.after == ObjectIdentifier(v) }; tiesChanged() }
    open override func willRemoveSubview(_ v: UIView) { super.willRemoveSubview(v); if arrangedSubviews.contains(where: { $0 === v }) { removeArrangedSubview(v) } }
    open func setCustomSpacing(_ s: CGFloat, after v: UIView) {
        spaces.removeAll { $0.after == ObjectIdentifier(v) }
        isPlain = false
        if s != Self.spacingUseDefault { spaces.append((ObjectIdentifier(v), s)) }
        tiesChanged()
    }
    open func customSpacing(after v: UIView) -> CGFloat { spaces.first { $0.after == ObjectIdentifier(v) }?.is ?? Self.spacingUseDefault }

    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: UIView.noIntrinsicMetric) }
    override var usualMargins: NSDirectionalEdgeInsets { .zero }
    open override var forFirstBaselineLayout: UIView { lines(.firstBaseline) }
    open override var forLastBaselineLayout: UIView { lines(.lastBaseline) }
    /// Of a column the first or the last one has the line, of a row the highest.
    private func lines(_ a: NSLayoutAttribute) -> UIView {
        let all = arrangedSubviews.filter { !$0.isHidden }
        let one = axis == .vertical ? (a == .firstBaseline ? all.first : all.last) : all.max { a == .firstBaseline ? $0.frame.height < $1.frame.height : $0.frame.height <= $1.frame.height }
        guard let one else { return self }
        return a == .firstBaseline ? one.forFirstBaselineLayout : one.forLastBaselineLayout
    }

    private static let start = [Side(.leading), Side(.top)], end = [Side(.trailing), Side(.bottom)], middle = [Side(.centerX), Side(.centerY)], length = [Side(.width), Side(.height)], none = Side(.notAnAttribute)
    private func space(after v: UIView) -> CGFloat { let s = customSpacing(after: v); return s == Self.spacingUseDefault ? spacing == Self.spacingUseSystem ? 8 : spacing : s == Self.spacingUseSystem ? isPlain ? 0 : 8 : s }
    /// What it says of those in it in one direction; `me` is its own number.
    func tie(_ t: Ties, _ me: Int, _ a: Int) {
        let all = arrangedSubviews.compactMap { v in t.number(v).map { (view: v, n: $0) } }, seen = all.filter { !$0.view.isHidden }
        let turned = a == 0 && effectiveUserInterfaceLayoutDirection == .rightToLeft
        let start = turned ? Self.end[0] : Self.start[a], end = turned ? Self.start[0] : Self.end[a], middle = Self.middle[a], length = Self.length[a]
        let inside = isLayoutMarginsRelativeArrangement ? layoutMarginsGuide : nil
        func say(_ i: Int, _ s: Side, _ r: NSLayoutConstraint.Relation, _ j: Int, _ to: Side, _ m: Double = 1, _ c: Double = 0, _ p: Float = 1000) { t.tie(i, s, r, j, to, m, c, p, i == me ? inside : nil, j == me ? inside : nil) }
        func long(_ i: Int, _ r: NSLayoutConstraint.Relation, _ c: Double, _ p: Float) { t.tie(i, length, r, nil, Self.none, 0, c, p) }
        // At the start of it, or after something: to the right, or to the left where it reads that way.
        func follow(_ i: Int, _ r: NSLayoutConstraint.Relation, _ j: Int, _ c: Double, _ p: Float = 1000) { if turned { say(j, end, r, i, start, 1, c, p) } else { say(i, start, r, j, end, 1, c, p) } }
        guard a == axis.rawValue else { return across(t, me, a, all.map(\.n), seen.map(\.n), say, long, start, end) }
        if let first = seen.first, let last = seen.last {
            say(me, start, .equal, first.n, start)
            say(me, end, .equal, last.n, end)
        }
        for (i, one) in all.enumerated() where one.view.isHidden {
            long(one.n, .equal, 0, 999.999)
            if let before = all[..<i].last(where: { !$0.view.isHidden }) { follow(one.n, .equal, before.n, all[i...].contains { !$0.view.isHidden } ? space(after: before.view) / 2 : 0, 50) } else { say(one.n, start, .equal, me, start, 1, 0, 50) }
        }
        let pairs = Array(zip(seen, seen.dropFirst()))
        switch distribution {
        case .fill, .fillEqually, .fillProportionally:
            for (b, n) in pairs {
                if a == 1, isBaselineRelativeArrangement { t.tie(n.n, Side(.firstBaseline), .equal, b.n, Side(.lastBaseline), 1, space(after: b.view)) } else { follow(n.n, .equal, b.n, space(after: b.view)) }
            }
            if distribution == .fillEqually { for v in seen.dropFirst() { say(v.n, length, .equal, seen[0].n, length) } }
            guard distribution == .fillProportionally else { return }
            let sizes = seen.map { one in let s = one.view is UIStackView ? one.view.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize) : one.view.intrinsicContentSize; return a == 0 ? s.width : s.height }
            let sum = sizes.reduce(0) { $0 + max(0, $1) } + pairs.reduce(0) { $0 + space(after: $1.0.view) }
            for (k, v) in seen.enumerated() where sizes[k] >= 0 && sum > 0 { say(v.n, length, .equal, me, length, sizes[k] / sum, 0, 999 - Float(k)) }
        case .equalSpacing, .equalCentering:
            long(me, .equal, 0, 49)
            var gap: Int?
            for (b, n) in pairs {
                follow(n.n, .greaterThanOrEqual, b.n, space(after: b.view))
                let g = t.gap(in: t.space(of: b.n)), centers = distribution == .equalCentering
                say(g, start, .equal, b.n, centers ? middle : end)
                say(g, end, .equal, n.n, centers ? middle : start)
                if let gap { say(g, length, .equal, gap, length, 1, 0, centers ? 149 : 1000) }
                gap = gap ?? g
            }
        }
    }
    private func across(_ t: Ties, _ me: Int, _ a: Int, _ all: [Int], _ seen: [Int], _ say: (Int, Side, NSLayoutConstraint.Relation, Int, Side, Double, Double, Float) -> Void, _ long: (Int, NSLayoutConstraint.Relation, Double, Float) -> Void, _ start: Side, _ end: Side) {
        guard let first = all.first else { return }
        let middle = Self.middle[a]
        var how = alignment
        if a == 0, how == .firstBaseline || how == .lastBaseline { how = .leading }
        let line = how == .fill || how == .leading ? start : how == .center ? middle : how == .trailing ? end : Side(how == .firstBaseline ? .firstBaseline : .lastBaseline)
        // Only what has a line goes by it: all else begins, or ends, where the first of those does.
        let lasts = how == .lastBaseline, lined = how == .firstBaseline || lasts ? all.firstIndex { t.hasLine($0, last: lasts) } ?? 0 : 0
        for (i, v) in all.enumerated() where i != lined {
            let side = lined == 0 && how != .firstBaseline && !lasts || t.hasLine(v, last: lasts) ? line : lasts ? end : start
            if i < lined { say(v, side, .equal, all[lined], side, 1, 0, 1000) } else { say(all[lined], side, .equal, v, side, 1, 0, 1000) }
        }
        if how == .fill {
            for v in all.dropFirst() { say(first, end, .equal, v, end, 1, 0, 1000) }
            if seen.isEmpty { return }
            say(me, start, .equal, first, start, 1, 0, 1000)
            say(me, end, .equal, first, end, 1, 0, 1000)
            return
        }
        if seen.isEmpty { return }
        // What goes around all of them, as small as it can be
        let span = t.gap(in: t.space(of: first)), isTurned = start.kind == .end
        let inner = isTurned ? NSLayoutConstraint.Relation.greaterThanOrEqual : .lessThanOrEqual, outer = isTurned ? NSLayoutConstraint.Relation.lessThanOrEqual : .greaterThanOrEqual
        switch how {
        case .leading: say(me, start, .equal, first, start, 1, 0, 1000); say(me, end, .equal, span, end, 1, 0, 1000)
        case .trailing: say(me, start, .equal, span, start, 1, 0, 1000); say(me, end, .equal, first, end, 1, 0, 1000)
        case .center: say(me, start, .equal, span, start, 1, 0, 1000); say(me, end, .equal, span, end, 1, 0, 1000); say(me, middle, .equal, first, middle, 1, 0, 1000)
        case .firstBaseline: say(me, start, inner, first, start, 1, 0, 1000); say(me, end, .equal, span, end, 1, 0, 1000); long(me, .equal, 0, 49)
        default: say(me, start, .equal, span, start, 1, 0, 1000); say(me, end, outer, first, end, 1, 0, 1000); long(me, .equal, 0, 49)
        }
        for v in seen {
            if how == .leading { say(span, start, .equal, v, start, 1, 0, 999.5) } else { say(span, start, inner, v, start, 1, 0, 1000) }
            if how == .trailing { say(span, end, .equal, v, end, 1, 0, 999.5) } else { say(span, end, outer, v, end, 1, 0, 1000) }
            long(v, .equal, 0, 25)
        }
        long(span, .equal, 0, 51)
    }
}
