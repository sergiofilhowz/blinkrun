import CoreGraphics

// Where constraints put views. All that hang together are worked out at once, from the view above them that has its own frame: what
// goes across first, as it says how many lines words take, and then what goes down.

/// Which line of a thing an attribute is of.
struct Side {
    enum Kind { case none, start, end, middle, length, first, last }
    let kind: Kind, axis: Int, inMargins: Bool
    private init(_ k: Kind, _ a: Int, _ m: Bool = false) { (kind, axis, inMargins) = (k, a, m) }
    init(_ a: NSLayoutAttribute, turned: Bool = false) {
        switch a {
        case .notAnAttribute: self.init(.none, 0)
        case .left: self.init(.start, 0)
        case .right: self.init(.end, 0)
        case .leading: self.init(turned ? .end : .start, 0)
        case .trailing: self.init(turned ? .start : .end, 0)
        case .top: self.init(.start, 1)
        case .bottom: self.init(.end, 1)
        case .width: self.init(.length, 0)
        case .height: self.init(.length, 1)
        case .centerX: self.init(.middle, 0)
        case .centerY: self.init(.middle, 1)
        case .firstBaseline: self.init(.first, 1)
        case .lastBaseline: self.init(.last, 1)
        case .leftMargin: self.init(.start, 0, true)
        case .rightMargin: self.init(.end, 0, true)
        case .leadingMargin: self.init(turned ? .end : .start, 0, true)
        case .trailingMargin: self.init(turned ? .start : .end, 0, true)
        case .topMargin: self.init(.start, 1, true)
        case .bottomMargin: self.init(.end, 1, true)
        case .centerXWithinMargins: self.init(.middle, 0, true)
        case .centerYWithinMargins: self.init(.middle, 1, true)
        }
    }
}

@MainActor final class Ties {
    /// A view, a guide or a gap. What isn't known of it is an unknown of the axis that it is of.
    private struct Item {
        weak var view: UIView?
        var guide: UILayoutGuide?
        /// By axis: where it starts and how long it is
        var at: [Sum], long: [Sum]
        /// What it scrolls in.
        var space: Int
        /// Its frame is its own, and nobody else's to say.
        var stands = false
        /// Of a scroll view: all that it shows
        var content = -1
        /// It has something to say of its size: whether that depends on how wide it is, and what it was.
        var wraps = false
    }
    /// What scrolls: which of the items, and what it scrolls in itself.
    private struct Space { let item: Int, up: Int }
    private struct Rule { let axis: Int, weight: Float, sum: Sum, equal: Bool, most: Bool, from: NSLayoutConstraint?; var own = false }

    /// A view was laid out after something around it had gone by edges that it now has others of.
    static var again = false
    private unowned let root: UIView
    /// Of a view that is asked how large it would be: to what it should come close.
    private let fit: (size: CGSize, across: Float, down: Float)?
    private(set) var size = CGSize.zero
    private var items: [Item] = [], spaces: [Space] = [], rules: [Rule] = [], list: [NSLayoutConstraint] = []
    private var solvers: [Simplex] = []
    /// How long each is that has a frame of its own. It is said last, and what was only bounded until then goes by that; where all
    /// together can't be, it is said first, for that frame is not what gives way.
    private var lengths: [(axis: Int, of: Sum, is: Double)] = [], isFirm = false
    private var others: [(tied: Tied, by: Ties, number: Int)] = []
    /// How wide each came out the first time, where that is asked for before it is known
    private var wides: [Double]?
    /// What of it goes by where something has scrolled to, and by the edges that the system says.
    private(set) var scrolled: [(view: UIScrollView, at: CGPoint)] = [], edges: [(guide: UILayoutGuide, was: UIEdgeInsets)] = [], margins: [(view: UIView, was: UIEdgeInsets)] = []

    init(_ v: UIView, fit f: (size: CGSize, across: Float, down: Float)? = nil) { (root, fit) = (v, f); solve(); if f != nil { done() } }
    private func done() { for o in others { (o.tied.counted, o.tied.number) = (o.by, o.number) }; others = [] }

    // MARK: What there is

    func number(_ v: UIView) -> Int? { let t = v.tied; return t?.counted === self ? t!.number : nil }
    private func count(_ v: UIView, _ i: Item) -> Int {
        let t = v.needTied()
        // Somebody in the middle of it asked how large a part of it would be.
        if let other = t.counted, other !== self { others.append((t, other, t.number)) }
        (t.counted, t.number) = (self, items.count)
        items.append(i)
        return items.count - 1
    }
    /// Where it is counts from `up`, so that one of which nothing is said is at the start of that.
    private func open(in up: Int? = nil) -> (at: [Sum], long: [Sum]) {
        var at = [Sum(), Sum()]
        for a in 0...1 { let v = solvers[a].unknown(free: true); if let up, up >= 0 { at[a] = items[up].at[a] }; at[a].add(v, 1) }
        return (at, [Sum(solvers[0].unknown(free: false, length: true)), Sum(solvers[1].unknown(free: false, length: true))])
    }
    /// Something with no view: a guide, or the room between two views.
    func gap(_ guide: UILayoutGuide? = nil, in space: Int, of up: Int? = nil) -> Int { let o = open(in: up); items.append(Item(guide: guide, at: o.at, long: o.long, space: space)); return items.count - 1 }
    func space(of i: Int) -> Int { items[i].space }

    private func visit(_ v: UIView, _ i: Int) {
        var space = items[i].space
        if v is UIScrollView { spaces.append(Space(item: i, up: items[i].space)); space = spaces.count - 1 }
        for one in v.subviews {
            if !one.translatesAutoresizingMaskIntoConstraints {
                let o = open(in: v is UIScrollView ? nil : i)
                visit(one, count(one, Item(view: one, at: o.at, long: o.long, space: space)))
            } else if one.tied?.crossed ?? 0 > 0 || one.fillsWhatIsTied { visit(one, still(one, space)) }
        }
        if let t = v.tied {
            for g in t.guides { _ = gap(g, in: space, of: v is UIScrollView ? nil : i) }
            list += t.held
        }
    }
    private func own(_ size: CGSize) -> [Sum] {
        [size.width, size.height].enumerated().map { axis, n in
            if isFirm { return Sum(n) }
            let v = Sum(solvers[axis].unknown(free: false, length: true))
            lengths.append((axis, v, n))
            return v
        }
    }
    /// One that has a frame of its own, in the view that it is in.
    private func still(_ v: UIView, _ space: Int) -> Int {
        if v.fillsWhatIsTied, let up = v.superview, let n = number(up) { return count(v, Item(view: v, at: items[n].at, long: items[n].long, space: space, stands: true)) }
        let b = v.layer.bounds.size, p = v.layer.position, k = v.layer.anchorPoint
        var at = [Sum(p.x - k.x * b.width), Sum(p.y - k.y * b.height)]
        if let up = v.superview, !(up is UIScrollView), let n = number(up) { for a in 0...1 { at[a].add(items[n].at[a]); at[a].n -= a == 0 ? up.bounds.minX : up.bounds.minY } }
        return count(v, Item(view: v, at: at, long: own(b), space: space, stands: true))
    }
    private func item(of v: UIView) -> Int? {
        if let n = number(v) { return n }
        guard let up = v.superview, let n = item(of: up) else { return nil }
        return still(v, up is UIScrollView ? spaces.firstIndex { $0.item == n } ?? items[n].space : items[n].space)
    }
    /// The end of a constraint, and whether it is what a scroll view shows and not where it is.
    private func item(_ one: AnyObject?, other: AnyObject?, _ s: Side) -> (Int, UILayoutGuide?)? {
        if let g = one as? UILayoutGuide, let v = g.owningView {
            if g.edges == nil { return items.firstIndex { $0.guide === g }.map { ($0, nil) } }
            guard let n = item(of: v) else { return nil }
            return g.scrolls == .content ? (content(n), nil) : (n, g.scrolls == .frame ? nil : g)
        }
        guard let v = one as? UIView, let n = item(of: v) else { return nil }
        if v is UIScrollView, s.kind != .length, let in_ = NSLayoutConstraint.view(other), in_ !== v, in_.isDescendant(of: v) { return (content(n), nil) }
        return (n, nil)
    }
    /// All that a scroll view shows, which begins where what is in it does.
    private func content(_ i: Int) -> Int {
        if items[i].content >= 0 { return items[i].content }
        let o = open()
        items.append(Item(at: [Sum(), Sum()], long: o.long, space: spaces.firstIndex { $0.item == i } ?? 0))
        items[i].content = items.count - 1
        return items.count - 1
    }

    // MARK: What is said

    private func add(_ i: Int, _ s: Side, _ g: UILayoutGuide?, _ k: Double, into sum: inout Sum) {
        let a = s.axis, one = items[i]
        var before = 0.0, after = 0.0
        if s.inMargins, let m = one.view?.layoutMargins { (before, after) = a == 0 ? (m.left, m.right) : (m.top, m.bottom); if let v = one.view, v.preservesSuperviewLayoutMargins, !margins.contains(where: { $0.view === v }) { margins.append((v, m)) } }
        if let g, let v = one.view, let e = g.edges?(v) { (before, after) = a == 0 ? (e.left, e.right) : (e.top, e.bottom); if !edges.contains(where: { $0.guide === g }) { edges.append((g, e)) } }
        switch s.kind {
        case .none: break
        case .start: sum.add(one.at[a], times: k); sum.n += k * before
        case .end: sum.add(one.at[a], times: k); sum.add(one.long[a], times: k); sum.n -= k * after
        case .middle: sum.add(one.at[a], times: k); sum.add(one.long[a], times: k / 2); sum.n += k * (before - after) / 2
        case .length: sum.add(one.long[a], times: k); sum.n -= k * (before + after)
        case .first, .last:
            guard let v = one.view else { sum.add(one.at[a], times: k); if s.kind == .last { sum.add(one.long[a], times: k) }; return }
            let on = s.kind == .first ? v.forFirstBaselineLayout : v.forLastBaselineLayout
            if on !== v, let n = number(on) { return add(n, s, nil, k, into: &sum) }
            // One that nobody ties is where its frame has it.
            if on !== v, on.isDescendant(of: v) { let l = on.line(last: s.kind == .last, wide: nil), r = on.convert(on.bounds, to: v); sum.add(one.at[a], times: k); sum.n += k * (r.minY + l.part * r.height + l.more); return }
            let line = v.line(last: s.kind == .last, wide: one.wraps ? wide(i) : nil)
            sum.add(one.at[a], times: k); sum.add(one.long[a], times: k * line.part); sum.n += k * line.more
        }
    }
    /// Whether a view has words, or one in it that stands for it has.
    func hasLine(_ i: Int, last: Bool) -> Bool { items[i].view.map { (last ? $0.forLastBaselineLayout : $0.forFirstBaselineLayout).hasLine } == true }
    /// Takes a place out of something that scrolls, until both are in the same.
    private func lift(_ sum: inout Sum, _ a: Int, _ k: Double, from: Int, to: Int) {
        var at = from
        while at != to, at >= 0 {
            let s = spaces[at], v = items[s.item].view as! UIScrollView
            sum.add(items[s.item].at[a], times: k)
            sum.n -= k * (a == 0 ? v.bounds.minX : v.bounds.minY)
            if !scrolled.contains(where: { $0.view === v }) { scrolled.append((v, v.bounds.origin)) }
            at = s.up
        }
    }
    private func common(_ a: Int, _ b: Int) -> Int { var all: Set<Int> = [-1], at = a; while at >= 0 { all.insert(at); at = spaces[at].up }; at = b; while !all.contains(at) { at = spaces[at].up }; return at }
    func tie(_ i: Int, _ s: Side, _ r: NSLayoutConstraint.Relation, _ j: Int?, _ to: Side, _ m: Double = 1, _ c: Double = 0, _ p: Float = 1000, _ gi: UILayoutGuide? = nil, _ gj: UILayoutGuide? = nil, from: NSLayoutConstraint? = nil) {
        var sum = Sum(-c)
        let places = s.kind != .length, same = j.map { common(items[i].space, items[$0].space) } ?? items[i].space
        add(i, s, gi, 1, into: &sum)
        if places { lift(&sum, s.axis, 1, from: items[i].space, to: same) }
        if let j { add(j, to, gj, -m, into: &sum); if places { lift(&sum, s.axis, -m, from: items[j].space, to: same) } }
        if r == .lessThanOrEqual { sum.scale(-1) }
        rules.append(Rule(axis: s.axis, weight: p, sum: sum, equal: r == .equal, most: r == .lessThanOrEqual, from: from))
    }
    private func tie(_ c: NSLayoutConstraint, _ axis: Int) {
        let turned = (root === c.firstItem ? root : NSLayoutConstraint.view(c.firstItem)?.superview ?? root).effectiveUserInterfaceLayoutDirection == .rightToLeft
        let s = Side(c.firstAttribute, turned: turned), t = Side(c.secondAttribute, turned: turned)
        if c.spans != nil { if s.axis == axis { far(c, turned) }; return }
        guard s.axis == axis, let (i, gi) = item(c.firstItem, other: c.secondItem, s) else { return }
        // Where it reads from the right, farther on is farther to the left.
        let flips = turned && (c.firstAttribute.readsAlong || c.secondAttribute.readsAlong), r = !flips || c.relation == .equal ? c.relation : c.relation == .lessThanOrEqual ? .greaterThanOrEqual : .lessThanOrEqual, far = flips ? -c.constant : c.constant
        if c.secondAttribute == .notAnAttribute { return tie(i, s, r, nil, t, 0, far, c.priority.rawValue, gi, from: c) }
        // One that is gone says nothing any more.
        guard let (j, gj) = item(c.secondItem, other: c.firstItem, t) else { return }
        tie(i, s, r, j, t, c.multiplier, far, c.priority.rawValue, gi, gj, from: c)
    }
    /// One that measures how far it is from one place to another.
    private func far(_ c: NSLayoutConstraint, _ turned: Bool) {
        typealias Place = (i: Int, side: Side, guide: UILayoutGuide?, times: Double)
        func places(_ span: AnchorGap?, _ one: AnyObject?, _ a: NSLayoutAttribute, _ k: Double) -> [Place]? {
            guard let span else { let s = Side(a, turned: turned); return item(one, other: nil, s).map { [($0.0, s, $0.1, k)] } }
            let from = Side(span.begins, turned: turned), to = Side(span.ends, turned: turned), k = turned && (span.begins.readsAlong || span.ends.readsAlong) ? -k : k
            guard let a = item(span.from, other: span.to, from), let b = item(span.to, other: span.from, to) else { return nil }
            return [(b.0, to, b.1, k), (a.0, from, a.1, -k)]
        }
        guard var all = places(c.spans?.0, c.firstItem, c.firstAttribute, 1) else { return }
        if c.secondAttribute != .notAnAttribute { guard let more = places(c.spans?.1, c.secondItem, c.secondAttribute, -c.multiplier) else { return }; all += more }
        var sum = Sum(-c.constant)
        let those = all.filter { $0.side.kind != .length }, same = those.dropFirst().reduce(those.first.map { items[$0.i].space } ?? -1) { common($0, items[$1.i].space) }
        for p in all {
            add(p.i, p.side, p.guide, p.times, into: &sum)
            if p.side.kind != .length { lift(&sum, p.side.axis, p.times, from: items[p.i].space, to: same) }
        }
        if c.relation == .lessThanOrEqual { sum.scale(-1) }
        rules.append(Rule(axis: Side(c.firstAttribute).axis, weight: c.priority.rawValue, sum: sum, equal: c.relation == .equal, most: c.relation == .lessThanOrEqual, from: c))
    }
    private func wide(_ i: Int) -> Double { wides?[i] ?? 0 }
    /// What a view says of its own size
    private func own(_ i: Int, _ axis: Int) {
        guard let v = items[i].view, !items[i].stands else { return }
        let wraps = v.wrapsWords
        items[i].wraps = wraps
        v.roomGiven = wide(i)
        let n = v.intrinsicContentSize, own = axis == 0 ? n.width : n.height
        v.roomGiven = nil
        guard own >= 0, let way = NSLayoutAxis(rawValue: axis) else { return }
        let size = Side(axis == 0 ? .width : .height)
        tie(i, size, .lessThanOrEqual, nil, Side(.notAnAttribute), 0, own, v.contentHuggingPriority(for: way).rawValue)
        tie(i, size, .greaterThanOrEqual, nil, Side(.notAnAttribute), 0, own, v.contentCompressionResistancePriority(for: way).rawValue)
    }
    /// All there are, those first of whose length a constraint speaks, in that order: where two hold on to theirs as much as each
    /// other, it is the first that gives way, whichever was put in its view before.
    private func spoken(of axis: Int) -> [Int] {
        var firsts: [Int] = [], seen = [Bool](repeating: false, count: items.count)
        let whose = Dictionary(items.indices.compactMap { i in items[i].long[axis].parts.first.map { ($0.of, i) } }, uniquingKeysWith: { a, _ in a })
        for r in rules where r.axis == axis { for p in r.sum.parts { if let i = whose[p.of], !seen[i] { seen[i] = true; firsts.append(i) } } }
        return firsts + items.indices.filter { !seen[$0] }
    }
    private func build(_ axis: Int) {
        list.sort { $0.turn < $1.turn }
        for c in list { tie(c, axis) }
        for i in spoken(of: axis) {
            let n = rules.count
            own(i, axis)
            for k in n..<rules.count { rules[k].own = true }
            (items[i].view as? UIStackView)?.tie(self, i, axis)
        }
        if let fit {
            let (to, weight) = axis == 0 ? (fit.size.width, fit.across) : (fit.size.height, fit.down)
            tie(0, Side(axis == 0 ? .width : .height), .equal, nil, Side(.notAnAttribute), 0, to, weight)
            // Before all that it says itself
            rules.insert(rules.removeLast(), at: 0)
        }
    }

    // MARK: What it comes to

    private func settle(_ axis: Int) -> Bool {
        let with = solvers[axis]
        var gone: [NSLayoutConstraint] = []
        for r in rules.filter { $0.weight >= 1000 && !$0.own } + rules.filter { $0.weight >= 1000 && $0.own }.reversed() { if !with.require(r.sum, equal: r.equal, most: r.most), fit == nil, let c = r.from { gone.append(c) } }
        for one in lengths where solvers[one.axis] === with { var s = one.of; s.n -= one.is; if !with.require(s, equal: true) { return false } }
        for c in gone { Ties.broken(c, in: root) }
        var rest = rules.filter { $0.weight < 1000 }
        rules = []
        while let most = rest.map(\.weight).max() {
            with.wish(rest.filter { $0.weight == most }.map { ($0.sum, $0.equal, $0.most) })
            rest.removeAll { $0.weight == most }
        }
        with.decide()
        return true
    }
    private func solve() {
        if !tried() { isFirm = true; _ = tried() }
    }
    private func tried() -> Bool {
        wides = nil
        // Something that is as high as it is wide has both directions in one.
        let b = root.bounds
        func begin(_ one: Bool) {
            (items, spaces, rules, list, scrolled, edges, lengths, margins) = ([], [], [], [], [], [], [], [])
            let s = Simplex()
            solvers = [s, one ? s : Simplex()]
            if fit != nil { let o = open(); visit(root, count(root, Item(view: root, at: [Sum(), Sum()], long: o.long, space: -1))) }
            else { visit(root, count(root, Item(view: root, at: [Sum(b.minX), Sum(b.minY)], long: own(b.size), space: -1, stands: true))) }
        }
        size = b.size
        begin(false)
        // Something that is as high as it is wide has both directions in one. And words are first as wide as they would be on one
        // line; then they break in the width that they got, and are as wide as their longest line.
        let both = list.contains { $0.secondAttribute != .notAnAttribute && Side($0.firstAttribute).axis != Side($0.secondAttribute).axis }
        if both { begin(true) }
        for turn in 0...1 {
            build(0)
            if both { build(1) }
            guard settle(0) else { return false }
            guard turn == 0, items.contains(where: \.wraps) else { break }
            let all = items.map { solvers[0].value($0.long[0]) }
            begin(both)
            wides = all
        }
        if both { return true }
        build(1)
        return settle(1)
    }
    /// How large the view is that was asked.
    var fitting: CGSize { CGSize(width: solvers[0].value(items[0].long[0]), height: solvers[1].value(items[0].long[1])) }
    func isOpen(_ v: UIView) -> Bool { false }
    /// Tells each view where it is to go, and the one it is in to lay it out.
    func tell() {
        let k = max(1, root.traitCollection.displayScale)
        /// A half goes up, also one that a sum has left a hair too small: two edges 30 apart stay so.
        func snap(_ v: CGFloat) -> CGFloat { (v * k + 1e-6).rounded() / k }
        /// Its edges are on pixels, and not where it is in another, or its size.
        func edges(_ i: Int, _ a: Int, _ before: CGFloat = 0, _ after: CGFloat = 0) -> (CGFloat, CGFloat) { let at = solvers[a].value(items[i].at[a]); return (snap(at - before), snap(at + solvers[a].value(items[i].long[a]) + after)) }
        func size(_ i: Int) -> CGSize { CGSize(width: snap(solvers[0].value(items[i].long[0])), height: snap(solvers[1].value(items[i].long[1]))) }
        func rect(_ i: Int, in up: UIView, _ e: UIEdgeInsets) -> CGRect {
            let x = edges(i, 0, e.left, e.right), y = edges(i, 1, e.top, e.bottom), b = up.bounds
            var r = CGRect(x: x.0, y: y.0, width: snap(x.1 - x.0), height: snap(y.1 - y.0))
            if !(up is UIScrollView), let n = number(up), n > 0 { r.origin.x += b.minX - edges(n, 0).0; r.origin.y += b.minY - edges(n, 1).0 }
            return r
        }
        for i in items.indices {
            let one = items[i]
            if let v = one.view, let up = v.superview, !one.stands {
                let r = rect(i, in: up, v.alignmentRectInsets), b = v.layer.bounds.size, p = v.layer.position, a = v.layer.anchorPoint
                if abs(p.x - a.x * b.width - r.minX) < 1e-6, abs(p.y - a.y * b.height - r.minY) < 1e-6, b == r.size { v.tied!.place = nil } else {
                    v.tied!.place = r
                    up.needTied().waiting.append(v)
                    up.setNeedsLayout()
                }
            } else if let g = one.guide, let v = g.owningView { g.place = rect(i, in: v, .zero) }
            // How large a text is its view knows by itself.
            if one.content >= 0, let s = one.view as? UIScrollView, !(s is UITextView) { let n = size(one.content); if s.contentSize != n { s.contentSize = n; s.setNeedsLayout() } }
        }
    }
    /// What was true when it was worked out isn't any more.
    var isStale: Bool { size != root.bounds.size || scrolled.contains { $0.view.bounds.origin != $0.at } || margins.contains { $0.view.layoutMargins != $0.was } || edges.contains { one in one.guide.owningView.map { one.guide.edges!($0) != one.was } ?? false } }
    private static func broken(_ c: NSLayoutConstraint, in v: UIView) {
        func name(_ o: AnyObject?) -> String { o.map { "\(type(of: $0))" } ?? "nil" }
        FileHandle.standardError.write(Data("[LayoutConstraints] Unable to simultaneously satisfy constraints. Will attempt to recover by breaking constraint \(c.identifier ?? "") \(name(c.firstItem)).\(c.firstAttribute) \(c.relation == .equal ? "==" : c.relation == .lessThanOrEqual ? "<=" : ">=") \(name(c.secondItem)).\(c.secondAttribute) * \(c.multiplier) + \(c.constant)\n".utf8))
    }
}
extension UIView {
    /// What is worked out for the views in this one, which is the ground of it, as it is now.
    func solved() -> Ties? {
        guard let t = tied else { return nil }
        if t.isOld || t.ties?.isStale == true {
            t.isOld = false
            bringRules()
            let all = Ties(self)
            t.ties = all
            all.tell()
        }
        return t.ties
    }
}
