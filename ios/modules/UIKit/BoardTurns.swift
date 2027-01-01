import CoreGraphics

/// What a file says of a view for some size classes only. The view hears of it when the phone is turned, or it gets another room on an iPad;
/// only what the file has otherwise for the new classes is set then, so what an app changed by itself stays.
@MainActor final class BoardTurn {
    private let raw: BoardNode
    /// Those in it in their order, with those that aren't there now, and what ties them
    private let parts: [(id: String, view: UIView)], ties: [(raw: BoardNode, tie: NSLayoutConstraint)]
    private var shown: UITraitCollection
    /// What a file leaves away because it is what every view has
    private static let usual = ["hidden": "NO", "alpha": "1", "spacing": "0", "numberOfLines": "1", "enabled": "YES", "constant": "0", "priority": "1000"]

    /// Nothing is kept of a view that is the same in every size.
    static func keep(_ v: UIView, _ raw: BoardNode, _ parts: [(id: String, view: UIView)], _ ties: [(raw: BoardNode, tie: NSLayoutConstraint)], _ t: UITraitCollection) {
        guard raw.turns || ties.contains(where: { $0.raw.turns }) else { return }
        let all = BoardTurn(raw, parts, ties, t)
        v.registerForTraitChanges([UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self]) { (v: UIView, _) in all.turned(v) }
    }
    private init(_ r: BoardNode, _ p: [(id: String, view: UIView)], _ k: [(raw: BoardNode, tie: NSLayoutConstraint)], _ t: UITraitCollection) { (raw, parts, ties, shown) = (r, p, k, t) }

    private func turned(_ v: UIView) {
        let t = v.traitCollection, (old, gone) = raw.settled(shown), (new, goes) = raw.settled(t)
        t.performAsCurrent { BoardCoder(raw.file, nil).again(v, new.other(than: old, Self.usual)) }
        var off: [NSLayoutConstraint] = [], on: [NSLayoutConstraint] = [], back: [UIView] = []
        for (i, one) in parts.enumerated() {
            if goes.contains(one.id), !gone.contains(one.id) { one.view.removeFromSuperview() }
            guard gone.contains(one.id), !goes.contains(one.id) else { continue }
            let at = parts[..<i].count { $0.view.superview === v }
            if let s = v as? UIStackView { s.insertArrangedSubview(one.view, at: min(at, s.arrangedSubviews.count)) } else { v.insertSubview(one.view, at: at) }
            back.append(one.view)
        }
        for (raw, k) in ties {
            let d = raw.settled(t).node.other(than: raw.settled(shown).node, Self.usual)
            if let c = d.number("constant") { k.constant = c }
            if let p = d.number("priority") { k.priority = UILayoutPriority(Float(p)) }
            if goes.contains(raw.id) { if !gone.contains(raw.id) { off.append(k) } }
            // Who went took its ties along.
            else if gone.contains(raw.id) || [k.firstItem, k.secondItem].contains(where: { i in NSLayoutConstraint.view(i).map { w in back.contains { w.isDescendant(of: $0) } } ?? false }) { on.append(k) }
        }
        shown = t
        NSLayoutConstraint.deactivate(off)
        NSLayoutConstraint.activate(on.filter { k in [k.firstItem, k.secondItem].allSatisfy { NSLayoutConstraint.view($0)?.isDescendant(of: v) ?? true } })
        v.setNeedsLayout()
    }
}
extension BoardCoder {
    /// Sets what `n` says of a view that is there already.
    fileprivate func again(_ v: UIView, _ n: BoardNode) {
        within(n, v) {
            dress(v, n)
            switch v {
            case let v as UILabel: dress(v, n)
            case let v as UIImageView: dress(v, n)
            case let v as UIStackView: dress(v, n)
            case let v as UIScrollView: dress(v, n)
            case let v as UIButton: if let f = font(n, "fontDescription") { v.titleLabel?.font = f }
            case let v as UITextField: if let f = font(n, "fontDescription") { v.font = f }
            default: break
            }
            tell(n)
        }
    }
}
