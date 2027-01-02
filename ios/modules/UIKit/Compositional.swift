@_spi(Modules) import QuartzCore
import CoreGraphics

// How what an app says of sections, groups and items (`LayoutSpecs.swift`) becomes places. A group is worked out once where all of a
// section are alike, and only for those that are seen where they aren't: of the others no more is known than how long they are.
// Measured on Apple's simulator (iOS 27.2).

@MainActor @preconcurrency open class UICollectionViewCompositionalLayoutConfiguration: NSObject, NSCopying {
    open var scrollDirection = UICollectionView.ScrollDirection.vertical, interSectionSpacing: CGFloat = 0, contentInsetsReference = UIContentInsetsReference.safeArea
    open var boundarySupplementaryItems: [NSCollectionLayoutBoundarySupplementaryItem] = []
    public override init() { super.init() }
    open func copy(with zone: NSZone? = nil) -> Any {
        let c = type(of: self).init()
        (c.scrollDirection, c.interSectionSpacing, c.contentInsetsReference, c.boundarySupplementaryItems) = (scrollDirection, interSectionSpacing, contentInsetsReference, boundarySupplementaryItems)
        return c
    }
}
public typealias UICollectionViewCompositionalLayoutSectionProvider = (Int, any NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection?

/// The cells of one group: where each is in it, and what hangs on them.
struct Cluster {
    struct Piece { var r: CGRect, z: Int, n: Int, guesses: (wide: Bool, high: Bool) }
    struct Badge { let item: NSCollectionLayoutSupplementaryItem; var r: CGRect, n: Int, ofGroup = false }
    var pieces: [Piece] = [], badges: [Badge] = [], size = CGSize.zero
    /// As far as its content goes, along it and across it
    var ends = CGSize.zero
}

/// One section, laid out as long as what is said of it stays the same.
@MainActor final class Laid {
    let said: NSCollectionLayoutSection, count: Int, number: Int, up: Bool, aside: Bool, room: CGSize, box: CGSize
    let edge: UIEdgeInsets, out: (CGFloat, CGFloat), scale: CGFloat, traits: UITraitCollection
    /// Where it begins, and the room over it that isn't any header's
    var top: CGFloat = 0
    private let pad: CGFloat
    /// How many cells a group has, how long groups are, and the one that all are like
    private var per = 1, whole = Cluster(), starts: [Int] = [], last = Cluster()
    private(set) var groups = Heights(0, each: 0)
    /// The size of some is only known once they were asked; the number of cells in a group is that of no other.
    private(set) var guesses = false
    private var varies = false
    var sizes: [Int: CGSize] = [:], ends: [Int: CGSize] = [:]
    /// As large as the largest that said so, where all groups are to be alike
    private var most = CGSize.zero
    private var wide: Bool { said.group.layoutSize.widthDimension.isUniformAcrossSiblings }
    private var tall: Bool { said.group.layoutSize.heightDimension.isUniformAcrossSiblings }
    private var before: CGFloat = 0, after: CGFloat = 0, high: CGFloat = 0
    private(set) var long: CGFloat = 0
    /// Of a list: what is after its first row, which is its header, and after its last one
    private var rest: CGFloat { guard let l = said.list, l.conf.appearance == .sidebarPlain, l.conf.headerMode == .firstItemInSection else { return 0 }; return 8 }

    /// `safe`: what of the sides isn't to be used. Left is where one begins to read: the collection turns all of it over.
    init(_ s: NSCollectionLayoutSection, _ n: Int, count c: Int, up u: Bool, in r: CGSize, safe: UIEdgeInsets, scale k: CGFloat, _ t: UITraitCollection, keeps old: ([Int: CGSize], [Int: CGSize])?) {
        (said, number, count, up, scale, traits, box) = (s, n, c, u, k, t, r)
        aside = s.orthogonalScrollingBehavior != .none
        let i = s.contentInsets
        edge = UIEdgeInsets(top: i.top + safe.top, left: i.leading + safe.left, bottom: i.bottom + safe.bottom, right: i.trailing + safe.right)
        out = s.list != nil ? (0, 0) : u ? (safe.left, safe.right) : (safe.top, safe.bottom)
        pad = s.list?.pad ?? 0
        // The way that it is scrolled has all of the room; the other what the insets leave of it.
        room = u != aside ? CGSize(width: max(0, r.width - edge.left - edge.right), height: r.height) : CGSize(width: r.width, height: max(0, r.height - (u ? 0 : edge.top + edge.bottom)))
        if let old { (sizes, ends) = old; if wide || tall { most = sizes.values.reduce(.zero) { CGSize(width: max($0.width, $1.width), height: max($0.height, $1.height)) } } }
        solve()
    }

    // MARK: A group
    private func snap(_ v: CGFloat) -> CGFloat { (v * scale + 0.5001).rounded(.down) / scale }
    /// `first`: which of the section's cells is its first; `from`: how many of them may be in it.
    private func lay(_ g: NSCollectionLayoutGroup, _ size: CGSize, first: Int) -> Cluster {
        let i = g.contentInsets, main = g.isAcross, e = UIEdgeInsets(top: i.top, left: i.leading, bottom: i.bottom, right: i.trailing), inner = CGSize(width: max(0, size.width - e.left - e.right), height: max(0, size.height - e.top - e.bottom))
        var out = Cluster()
        out.size = size
        if case .own(let p) = g.way {
            for (n, c) in p(Around(size, g.contentInsets, traits)).enumerated() { out.pieces.append(.init(r: c.frame, z: c.zIndex, n: n, guesses: (false, false))) }
            out.ends = size
            return out
        }
        func m(_ s: CGSize) -> CGFloat { main ? s.width : s.height }
        func c(_ s: CGSize) -> CGFloat { main ? s.height : s.width }
        func d(_ i: NSCollectionLayoutItem, _ along: Bool) -> NSCollectionLayoutDimension { main == along ? i.layoutSize.widthDimension : i.layoutSize.heightDimension }
        func sides(_ i: NSCollectionLayoutItem, _ along: Bool) -> (NSCollectionLayoutSpacing?, NSCollectionLayoutSpacing?) { let e = i.edgeSpacing; return main == along ? (e?.leading, e?.trailing) : (e?.top, e?.bottom) }
        func fixed(_ s: (NSCollectionLayoutSpacing?, NSCollectionLayoutSpacing?)) -> CGFloat { (s.0?.spacing ?? 0) + (s.1?.spacing ?? 0) }
        let gap = g.interItemSpacing?.spacing ?? 0, all = m(inner), isPart = main ? { (x: NSCollectionLayoutDimension) in x.isFractionalWidth } : { (x: NSCollectionLayoutDimension) in x.isFractionalHeight }
        guard !g.subitems.isEmpty else { return out }
        /// An item, or a group in it, in this much room
        func one(_ i: NSCollectionLayoutItem, _ room: CGSize, _ n: Int) -> (CGSize, Cluster?) {
            var s = i.layoutSize.size(in: room)
            if let sub = i as? NSCollectionLayoutGroup { let l = lay(sub, s, first: n); if sub.layoutSize.widthDimension.isGuess { s.width = l.size.width }; if sub.layoutSize.heightDimension.isGuess { s.height = l.size.height }; return (s, l) }
            if let own = sizes[n] { if i.layoutSize.widthDimension.isGuess { s.width = own.width }; if i.layoutSize.heightDimension.isGuess { s.height = own.height } }
            return (s, nil)
        }
        func room(_ n: Int) -> CGSize { let a = max(0, all - gap * CGFloat(n - 1)); return main ? CGSize(width: a, height: inner.height) : CGSize(width: inner.width, height: a) }
        var items: [(i: NSCollectionLayoutItem, size: CGSize, sub: Cluster?, n: Int)] = [], n = 0
        switch g.way {
        case .times(let k): for _ in 0..<max(1, k) { let (s, l) = one(g.subitems[0], room(k), first + n); items.append((g.subitems[0], s, l, n)); n += l?.pieces.count ?? 1 }
        case .evenly(let k):
            let r = room(k), each = (m(r) / CGFloat(max(1, k)) * scale + 0.01).rounded(.down) / scale
            for _ in 0..<max(1, k) { var (s, l) = one(g.subitems[0], r, first + n); if main { s.width = each } else { s.height = each }; if let sub = g.subitems[0] as? NSCollectionLayoutGroup { l = lay(sub, s, first: first + n) }; items.append((g.subitems[0], s, l, n)); n += l?.pieces.count ?? 1 }
        default:
            // As many as there is room for, one after another and again from the first; once each where the room itself is a guess.
            var used: CGFloat = 0, parts: CGFloat = 0, k = 0, picks: [NSCollectionLayoutItem] = [], at = 0
            let loose = d(g, true).isGuess
            while at < 10000 {
                let i = g.subitems[at % g.subitems.count], x = d(i, true), (s, l) = one(i, inner, first + k), part = isPart(x) ? x.dimension : 0
                let own = (part > 0 ? 0 : m(s)) + fixed(sides(i, true)), gaps = gap * CGFloat(at)
                if at > 0, loose ? at >= g.subitems.count : used + own + gaps + (parts + part) * (all - gaps) > all + 0.01 { break }
                picks.append(i)
                (used, parts) = (used + own, parts + part)
                k += l?.pieces.count ?? 1
                at += 1
                if first + k >= count, guesses, varies { break }
            }
            let r = room(picks.count)
            for i in picks { let (s, l) = one(i, r, first + n); items.append((i, s, l, n)); n += l?.pieces.count ?? 1 }
        }
        // Those that are to be alike are as large as the largest.
        for along in [true, false] where items.contains(where: { d($0.i, along).isUniformAcrossSiblings }) {
            let all = along == main ? wide && g === said.group ? most.width : 0 : tall && g === said.group ? most.height : 0, most = items.reduce(all) { d($1.i, along).isUniformAcrossSiblings ? max($0, along ? m($1.size) : c($1.size)) : $0 }
            for k in items.indices where d(items[k].i, along).isUniformAcrossSiblings { if along == main { items[k].size.width = most } else { items[k].size.height = most } }
        }
        // What is left goes to what may be longer.
        let sum = items.reduce(0) { $0 + m($1.size) + fixed(sides($1.i, true)) } + gap * CGFloat(items.count - 1)
        let springs = (g.interItemSpacing?.isFlexible == true ? items.count - 1 : 0) + items.reduce(0) { let s = sides($1.i, true); return $0 + (s.0?.isFlexible == true ? 1 : 0) + (s.1?.isFlexible == true ? 1 : 0) }
        let more = springs > 0 && !d(g, true).isGuess ? max(0, all - sum) / CGFloat(springs) : 0
        let tall = items.reduce(0) { max($0, c($1.size) + fixed(sides($1.i, false))) }, across = d(g, false).isGuess ? tall : c(inner)
        func own(_ s: NSCollectionLayoutSpacing?) -> CGFloat { (s?.spacing ?? 0) + (s?.isFlexible == true ? more : 0) }
        var x: CGFloat = 0
        for (k, one) in items.enumerated() {
            if k > 0 { x += own(g.interItemSpacing) }
            let a = sides(one.i, true), b = sides(one.i, false), free = max(0, across - c(one.size) - fixed(b)), both = (b.0?.isFlexible == true ? 1 : 0) + (b.1?.isFlexible == true ? 1 : 0)
            x += own(a.0)
            let y = (b.0?.spacing ?? 0) + (b.0?.isFlexible == true ? free / CGFloat(both) : 0), e = e
            let r = CGRect(origin: main ? CGPoint(x: e.left + x, y: e.top + y) : CGPoint(x: e.left + y, y: e.top + x), size: one.size)
            if let sub = one.sub {
                out.pieces += sub.pieces.map { var p = $0; p.r.origin.x += r.minX; p.r.origin.y += r.minY; p.n += one.n; return p }
                out.badges += sub.badges.map { var p = $0; p.r.origin.x += r.minX; p.r.origin.y += r.minY; p.n += one.n; return p }
            } else {
                let i = one.i.contentInsets, f = CGRect(x: r.minX + i.leading, y: r.minY + i.top, width: max(0, r.width - i.leading - i.trailing), height: max(0, r.height - i.top - i.bottom))
                out.pieces.append(.init(r: f, z: 0, n: one.n, guesses: (one.i.layoutSize.widthDimension.isGuess, one.i.layoutSize.heightDimension.isGuess)))
            }
            for b in one.i.supplementaryItems { out.badges.append(.init(item: b, r: Self.hang(b, on: r), n: one.n)) }
            x += m(one.size) + own(a.1)
        }
        if g.layoutSize.widthDimension.isGuess { out.size.width = (main ? x : tall) + e.left + e.right }
        if g.layoutSize.heightDimension.isGuess { out.size.height = (main ? tall : x) + e.top + e.bottom }
        for b in g.supplementaryItems { out.badges.append(.init(item: b, r: Self.hang(b, on: CGRect(origin: .zero, size: out.size)), n: 0, ofGroup: true)) }
        out.ends = main ? CGSize(width: x, height: tall) : CGSize(width: tall, height: x)
        return out
    }
    /// Where something is that is tied to a point of `r` by a point of its own.
    private static func hang(_ b: NSCollectionLayoutSupplementaryItem, on r: CGRect) -> CGRect {
        let s = b.layoutSize.size(in: r.size), to = b.containerAnchor.point(r), own = (b.itemAnchor ?? NSCollectionLayoutAnchor(edges: b.containerAnchor.edges)).point(CGRect(origin: .zero, size: s)), a = b.containerAnchor.moved(s), c = b.itemAnchor?.moved(s) ?? .zero, i = b.contentInsets
        let f = CGRect(x: to.x - own.x + a.x + c.x, y: to.y - own.y + a.y + c.y, width: s.width, height: s.height)
        return CGRect(x: f.minX + i.leading, y: f.minY + i.top, width: max(0, f.width - i.leading - i.trailing), height: max(0, f.height - i.top - i.bottom))
    }
    /// The first `n` cells of a group that isn't full: it is as much shorter as its content is, and has no room around that.
    private func cut(_ c: Cluster, _ n: Int) -> Cluster {
        guard n < c.pieces.count else { return c }
        var out = c
        out.pieces = Array(c.pieces.prefix(n))
        out.badges = c.badges.filter { $0.n < n }
        func ends(_ p: [Cluster.Piece]) -> CGSize { p.reduce(.zero) { CGSize(width: max($0.width, $1.r.maxX), height: max($0.height, $1.r.maxY)) } }
        let a = ends(c.pieces), b = ends(out.pieces), i = said.group.contentInsets
        out.size = isAcross ? CGSize(width: c.size.width, height: c.size.height - (a.height - b.height) - i.top - i.bottom) : CGSize(width: c.size.width - (a.width - b.width) - i.leading - i.trailing, height: c.size.height)
        return out
    }
    /// Groups are under each other, and not beside each other.
    private var isAcross: Bool { up != aside }

    // MARK: All of it
    private func asks(_ i: NSCollectionLayoutItem) -> Bool { let s = i.layoutSize; return s.widthDimension.isGuess || s.heightDimension.isGuess || (i as? NSCollectionLayoutGroup)?.subitems.contains(where: asks) == true }
    /// How many cells fit depends on how large each turns out to be.
    private func wavers(_ g: NSCollectionLayoutGroup) -> Bool {
        if case .fills = g.way, !(g.isAcross ? g.layoutSize.widthDimension : g.layoutSize.heightDimension).isGuess, g.subitems.contains(where: { (g.isAcross ? $0.layoutSize.widthDimension : $0.layoutSize.heightDimension).isGuess }) { return true }
        return g.subitems.contains { ($0 as? NSCollectionLayoutGroup).map(wavers) == true }
    }
    private var spaces: (lead: CGFloat, trail: CGFloat, left: CGFloat) {
        let e = said.group.edgeSpacing, a = isAcross ? (e?.top, e?.bottom, e?.leading) : (e?.leading, e?.trailing, e?.top)
        return (a.0?.spacing ?? 0, a.1?.spacing ?? 0, a.2?.spacing ?? 0)
    }
    private func along(_ s: CGSize) -> CGFloat { isAcross ? s.height : s.width }
    private func length(_ c: Cluster, _ g: Int) -> CGFloat { let s = spaces; return along(c.size) + s.lead + s.trail + said.interGroupSpacing + (g == 0 ? rest : 0) }
    private func solve() {
        let g = said.group, size = g.layoutSize.size(in: room)
        guesses = asks(g)
        varies = guesses && wavers(g)
        guard count > 0 else { (groups, high, whole) = (Heights(0, each: 0), 0, Cluster()); return measure() }
        if varies {
            starts = []
            var i = 0, all: [CGFloat] = []
            high = 0
            while i < count { let c = lay(g, size, first: i), n = max(1, min(count - i, c.pieces.count)), l = cut(c, n); starts.append(i); all.append(length(l, starts.count - 1)); high = max(high, isAcross ? l.size.width : l.size.height); i += n }
            groups = Heights(all.count, each: size.height)
            for (k, v) in all.enumerated() { groups.set(k, v) }
            return measure()
        }
        // As long as it is thought: what is known of some of its cells comes after.
        let known = sizes
        sizes = [:]
        whole = lay(g, size, first: 0)
        sizes = known
        per = max(1, whole.pieces.count)
        let n = (count + per - 1) / per
        groups = Heights(n, each: length(whole, 1))
        high = isAcross ? whole.size.width : whole.size.height
        if rest > 0 { groups.set(0, length(whole, 0)) }
        if count % per != 0 { last = cut(whole, count % per); groups.set(n - 1, length(last, n - 1)) }
        if guesses { for k in Set(sizes.keys.filter { $0 < count }.map { $0 / per }) { again(k) } }
        measure()
    }
    /// A group whose cells said how large they are
    private func again(_ k: Int) { let c = cluster(k); groups.set(k, length(c, k)); high = max(high, isAcross ? c.size.width : c.size.height) }
    func set(_ all: [(Int, CGSize)]) {
        for (i, s) in all { sizes[i] = s }
        if wide || tall { let m = sizes.values.reduce(.zero) { CGSize(width: max($0.width, $1.width), height: max($0.height, $1.height)) }; if m != most { most = m; return solve() } }
        if varies { return solve() }
        for k in Set(all.map { $0.0 / per }) { again(k) }
        measure()
    }
    private func cells(_ g: Int) -> Range<Int> { varies ? starts[g]..<(g + 1 < starts.count ? starts[g + 1] : count) : g * per..<min(count, (g + 1) * per) }
    private func cluster(_ g: Int) -> Cluster {
        let r = cells(g)
        if !guesses { return r.count < per ? last : whole }
        return cut(lay(said.group, said.group.layoutSize.size(in: room), first: r.lowerBound), r.count)
    }
    /// How long all groups are
    private var inner: CGFloat { groups.count == 0 ? 0 : groups.all - said.interGroupSpacing }
    /// Across the way that the collection is scrolled: how long it is there
    private var deep: CGFloat { aside ? high + spaces.left : inner }
    private func measure() {
        let (a, b) = up ? (edge.top, edge.bottom) : (edge.left, edge.right), middle = count == 0 ? 0 : deep
        (before, after) = (0, 0)
        for (n, i) in said.boundarySupplementaryItems.enumerated() where i.extendsBoundary {
            guard let head = head(i) else { continue }
            let s = size(n), l = up ? s.height : s.width, o = up ? i.offset.y : i.offset.x
            if head { before = max(before, l - o) } else { after = max(after, l + o) }
        }
        long = pad + before + a + middle + b + after
    }
    /// Before the cells or after them, along the way that is scrolled
    private func head(_ i: NSCollectionLayoutBoundarySupplementaryItem) -> Bool? { up ? i.isHead : i.alignment == .leading ? true : i.alignment == .trailing ? false : nil }
    private func size(_ n: Int) -> CGSize {
        let i = said.boundarySupplementaryItems[n], (a, b) = sides
        var s = i.layoutSize.size(in: up ? CGSize(width: b - a, height: box.height) : CGSize(width: box.width, height: b - a))
        if let own = ends[n] { if i.layoutSize.widthDimension.isGuess { s.width = own.width }; if i.layoutSize.heightDimension.isGuess { s.height = own.height } }
        return s
    }
    /// From where to where headers go
    private var sides: (CGFloat, CGFloat) { said.supplementariesFollowContentInsets ? up ? (edge.left, box.width - edge.right) : (edge.top, box.height - edge.bottom) : up ? (out.0, box.width - out.1) : (out.0, box.height - out.1) }
    var endsCount: Int { said.boundarySupplementaryItems.count }

    // MARK: Places
    /// Where the cells begin
    private var origin: CGPoint { let t = top + pad + before; return up ? CGPoint(x: edge.left, y: t + edge.top) : CGPoint(x: t + edge.left, y: edge.top) }
    /// The groups that may be seen between these, along the way that they follow each other
    private func seen(_ a: CGFloat, _ b: CGFloat) -> Range<Int> {
        guard groups.count > 0, b > 0, a < groups.all else { return 0..<0 }
        let first = groups.row(at: max(0, a))
        var end = first
        var y = groups.y(first)
        while end < groups.count, y < b { y += groups.high(end); end += 1 }
        return first..<max(first, end)
    }
    private func place(_ g: Int) -> CGPoint { let o = origin, s = spaces, y = groups.y(g) + s.lead; return isAcross ? CGPoint(x: o.x + s.left, y: o.y + y) : CGPoint(x: o.x + y, y: o.y + s.left) }
    /// The cells of some groups, and what hangs on them
    func write(_ r: CGRect, _ l: UICollectionViewCompositionalLayout, _ all: inout [UICollectionViewLayoutAttributes]) {
        let o = origin, (a, b) = isAcross ? (r.minY - o.y, r.maxY - o.y) : (r.minX - o.x, r.maxX - o.x)
        // What hangs on a cell may be seen where the cell isn't.
        for g in seen(a - reach, b + reach) { write(g, cells(g), l, &all) { $0.intersects(r) } }
    }
    private lazy var reach: CGFloat = !guesses && whole.badges.isEmpty ? 0 : whole.badges.reduce(0) { max($0, $1.r.width, $1.r.height) }
    private func write(_ g: Int, _ which: Range<Int>, _ l: UICollectionViewCompositionalLayout, _ all: inout [UICollectionViewLayoutAttributes], _ seen: (CGRect) -> Bool) {
        let c = cluster(g), p = place(g), first = cells(g).lowerBound
        func at(_ r: CGRect) -> CGRect { CGRect(x: snap(p.x + r.minX), y: snap(p.y + r.minY), width: r.width, height: r.height) }
        for one in c.pieces where which.contains(first + one.n) {
            var r = at(one.r)
            if let list = said.list, list.conf.headerMode == .firstItemInSection, list.conf.appearance == .sidebarPlain, first + one.n == 0 { r.origin.x = 0; r.size.width = box.width }
            guard seen(r) else { continue }
            let a = l.cell(IndexPath(item: first + one.n, section: number), r)
            (a.zIndex, a.guesses, a.aisle) = (one.z + cellZ, one.guesses, aside ? number : nil)
            if let list = said.list { a.row = list.row(first + one.n, of: count) }
            all.append(a)
        }
        for b in c.badges where which.contains(first + b.n) {
            let r = at(b.r)
            guard seen(r) else { continue }
            let a = l.extra(b.item.elementKind, IndexPath(item: b.ofGroup ? g : first + b.n, section: number), r)
            (a.zIndex, a.aisle) = (b.item.zIndex, aside ? number : nil)
            all.append(a)
        }
    }
    private var cellZ: Int { said.list != nil ? 10 : said.decorationItems.map { $0.zIndex + 1 }.max() ?? 0 }
    func item(_ i: Int, _ l: UICollectionViewCompositionalLayout) -> UICollectionViewLayoutAttributes? {
        guard i >= 0, i < count else { return nil }
        var g = i / per, all: [UICollectionViewLayoutAttributes] = []
        if varies { var (a, b) = (0, starts.count); while a < b { let m = (a + b) / 2; if starts[m] <= i { a = m + 1 } else { b = m } }; g = a - 1 }
        write(g, i..<i + 1, l, &all) { _ in true }
        return all.first { $0.representedElementCategory == .cell }
    }
    func badge(_ k: String, _ i: Int, _ l: UICollectionViewCompositionalLayout) -> UICollectionViewLayoutAttributes? {
        guard i >= 0, i < count else { return nil }
        var all: [UICollectionViewLayoutAttributes] = []
        if said.group.supplementaryItems.contains(where: { $0.elementKind == k }) { guard i < groups.count else { return nil }; write(i, cells(i), l, &all) { _ in true }; return all.first { $0.representedElementKind == k } }
        write(varies ? max(0, (starts.firstIndex { $0 > i } ?? starts.count) - 1) : i / per, i..<i + 1, l, &all) { _ in true }
        return all.first { $0.representedElementKind == k }
    }
    /// A header, a footer, or what is at a side; `from`, `to`: what is seen, for those that stay there.
    func end(_ n: Int, _ l: UICollectionViewCompositionalLayout, from: CGFloat, to: CGFloat, seen: Range<CGFloat>) -> UICollectionViewLayoutAttributes {
        let i = said.boundarySupplementaryItems[n], s = size(n), (a, b) = sides, t = top + pad, end = top + long - after
        let w = up ? s.width : s.height, h = up ? s.height : s.width, ox = up ? i.offset.x : i.offset.y, oy = up ? i.offset.y : i.offset.x
        let names: (Bool, Bool) = up ? ([.topLeading, .leading, .bottomLeading].contains(i.alignment), [.topTrailing, .trailing, .bottomTrailing].contains(i.alignment)) : ([.top, .topLeading, .topTrailing].contains(i.alignment), [.bottom, .bottomLeading, .bottomTrailing].contains(i.alignment))
        let x = (names.0 ? a : names.1 ? b - w : a + (b - a - w) / 2) + ox
        var y: CGFloat, z = i.zIndex
        if let head = head(i) {
            y = head ? i.extendsBoundary ? t + before - h + oy : t + oy : i.extendsBoundary ? end + oy : end - h + oy
            if i.pinToVisibleBounds {
                // It stays in sight for as long as anything of its section is, be it under a bar.
                guard top < seen.upperBound, top + long > seen.lowerBound else { return made(n, x, y, w, h, z, l) }
                // That of a list goes over its own footer, until the next one pushes it.
                let next = said.list == nil ? nil : l.start(after: number)
                if head, let next, next <= from { return made(n, x, y, w, h, z, l) }
                let over = next ?? said.boundarySupplementaryItems.enumerated().reduce(top + long) { self.head($1.element) == false && $1.element.extendsBoundary ? min($0, end) : $0 }
                let under = said.boundarySupplementaryItems.contains { self.head($0) == true && $0.extendsBoundary } ? t + before : t
                y = head ? max(y, min(from, over - h)) : min(y, max(to - h, under))
                // The last one of a collection that doesn't reach the end of what is seen is as much higher as it is high.
                if !head, l.ends(before: to, number) { y = end - h + oy }
                z += 1_000_000_000
            }
        } else { let c = t + before; y = c + (end - c - h) / 2 + oy }
        return made(n, x, y, w, h, z, l)
    }
    private func made(_ n: Int, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ z: Int, _ l: UICollectionViewCompositionalLayout) -> UICollectionViewLayoutAttributes {
        let i = said.boundarySupplementaryItems[n], e = i.contentInsets, r = up ? CGRect(x: x, y: y, width: w, height: h) : CGRect(x: y, y: x, width: h, height: w)
        let m = l.extra(i.elementKind, IndexPath(item: 0, section: number), CGRect(x: snap(r.minX + e.leading), y: snap(r.minY + e.top), width: max(0, r.width - e.leading - e.trailing), height: max(0, r.height - e.top - e.bottom)))
        (m.zIndex, m.guesses) = (z, (i.layoutSize.widthDimension.isGuess, i.layoutSize.heightDimension.isGuess))
        if let list = said.list { m.row = list.end(head: self.head(i) != false) }
        return m
    }
    func which(_ k: String) -> Int? { said.boundarySupplementaryItems.firstIndex { $0.elementKind == k } }
    func plate(_ n: Int, _ l: UICollectionViewCompositionalLayout) -> UICollectionViewLayoutAttributes {
        let i = said.decorationItems[n], e = i.contentInsets, r = up ? CGRect(x: 0, y: top, width: box.width, height: long) : CGRect(x: top, y: 0, width: long, height: box.height)
        let y = snap(r.minY + e.top), x = snap(r.minX + e.leading), a = l.plate(i.elementKind, IndexPath(item: 0, section: number), CGRect(x: x, y: y, width: max(0, snap(r.maxX - e.trailing) - x), height: max(0, snap(r.maxY - e.bottom) - y)))
        a.zIndex = i.zIndex
        return a
    }
    /// The part of it that is scrolled by itself
    var aisle: AisleShape? {
        guard aside, up, count > 0 else { return nil }
        let o = origin, s = spaces, w = max(0, box.width - edge.left - edge.right), all = inner, one = along(whole.size)
        var i = UIEdgeInsets(top: 0, left: -edge.left, bottom: 0, right: edge.right)
        if said.orthogonalScrollingBehavior == .groupPagingCentered {
            let end = groups.high(groups.count - 1) - said.interGroupSpacing
            i = UIEdgeInsets(top: 0, left: (box.width - one) / 2 - 2 * edge.left, bottom: 0, right: 0)
            i.right = edge.left + all - end - ((box.width - end) / 2 - edge.left) + w - all
        }
        return AisleShape(frame: CGRect(x: o.x, y: snap(o.y), width: w, height: high + s.left), size: CGSize(width: all, height: high + s.left), insets: i, groups: groups, lead: edge.left, behavior: said.orthogonalScrollingBehavior, bounce: said.orthogonalScrollingProperties)
    }
}

@MainActor @preconcurrency open class UICollectionViewCompositionalLayout: UICollectionViewLayout, Watched {
    private let one: NSCollectionLayoutSection?, asks: UICollectionViewCompositionalLayoutSectionProvider?
    open var configuration: UICollectionViewCompositionalLayoutConfiguration { didSet { isSaid = false; invalidateLayout() } }
    private var laid: [Laid] = [], all: CGFloat = 0, box = CGSize.zero, before: CGFloat = 0, after: CGFloat = 0, ends: [Int: CGSize] = [:]
    /// What the app said of the sections still holds.
    private var isSaid = false
    private var wishes: [UICollectionViewLayoutAttributes] = []
    public init(section s: NSCollectionLayoutSection) { (one, asks, configuration) = (s, nil, .init()); super.init() }
    public init(section s: NSCollectionLayoutSection, configuration c: UICollectionViewCompositionalLayoutConfiguration) { (one, asks, configuration) = (s, nil, c); super.init() }
    public init(sectionProvider p: @escaping UICollectionViewCompositionalLayoutSectionProvider) { (one, asks, configuration) = (nil, p, .init()); super.init() }
    public init(sectionProvider p: @escaping UICollectionViewCompositionalLayoutSectionProvider, configuration c: UICollectionViewCompositionalLayoutConfiguration) { (one, asks, configuration) = (nil, p, c); super.init() }
    public required init?(coder: NSCoder) { unready("a layout out of a nib") }
    private var up: Bool { configuration.scrollDirection == .vertical }
    open override var flipsHorizontallyInOppositeLayoutDirection: Bool { true }
    override var asksCells: Bool { false }
    override var mainWay: NSLayoutConstraint.Axis? { up ? .vertical : .horizontal }
    override var holdsPlace: Bool { true }
    override var usesMargins: Bool { true }
    private var listGround: UIColor?
    override var ground: UIColor? { listGround }
    private var listKind = UIListEnvironment.none
    /// What lies under a whole section of a list, which a test finds: that of the first and the last goes on far out of sight.
    func plate(_ i: Int) -> CGRect? {
        guard laid.indices.contains(i), let k = laid[i].said.list, let v = collectionView else { return nil }
        let out: CGFloat = k.conf.appearance == .plain || k.conf.appearance == .grouped ? 0 : 16, far = 2 * v.bounds.height, a = i == 0 ? laid[i].top - far : laid[i].top, b = laid[i].top + laid[i].long + (i == laid.count - 1 ? far : 0)
        return CGRect(x: -out, y: a, width: v.bounds.width + 2 * out, height: b - a)
    }
    override var kind: UIListEnvironment { listKind }

    /// All sections are lists of one look.
    public class func list(using c: UICollectionLayoutListConfiguration) -> UICollectionViewCompositionalLayout {
        let l = UICollectionViewCompositionalLayout { _, e in NSCollectionLayoutSection.list(using: c, layoutEnvironment: e) }
        (l.listGround, l.listKind) = (c.ground, c.appearance.kind)
        return l
    }

    open override func invalidateLayout(with c: UICollectionViewLayoutInvalidationContext) {
        if c.wishes.isEmpty { if !c.isScroll { isSaid = false } } else { wishes += c.wishes }
        super.invalidateLayout(with: c)
    }
    open override func prepare() {
        super.prepare()
        guard let v = collectionView else { return }
        if !isSaid || box != v.bounds.size { isSaid = true; read(v) }
        if !wishes.isEmpty {
            var some: [Int: [(Int, CGSize)]] = [:]
            for w in wishes {
                let i = w.indexPath
                if i.count == 1 { if let n = configuration.boundarySupplementaryItems.firstIndex(where: { $0.elementKind == w.representedElementKind }) { ends[n] = w.size }; continue }
                guard laid.indices.contains(i.section) else { continue }
                if w.representedElementCategory == .cell { some[i.section, default: []].append((i.item, w.size)) } else if let n = laid[i.section].which(w.representedElementKind!) { laid[i.section].ends[n] = w.size; some[i.section] = some[i.section] ?? [] }
            }
            for (s, all) in some { laid[s].set(all) }
            wishes = []
        }
        stack()
    }
    var hasLists: Bool { laid.contains { $0.said.list != nil } }
    private func read(_ v: UICollectionView) {
        let isSame = box == v.bounds.size
        box = v.bounds.size
        let n = v.numberOfSections, t = v.traitCollection, old = laid, scale = max(1, t.displayScale)
        laid = (0..<n).map { s in
            guard let said = one ?? asks?(s, Around(box, .zero, t, section: s, of: n, under: v.isUnderLarge)) else { fatalError("Invalid section definition. Please specify a valid section definition when content is to be rendered for a section. This is a client error.") }
            let how = said.contentInsetsReference == .automatic ? configuration.contentInsetsReference : said.contentInsetsReference, a = v.safeAreaInsets, m = v.layoutMargins
            var safe: UIEdgeInsets = switch how {
            case .none: .zero
            case .layoutMargins, .readableContent: up ? UIEdgeInsets(top: 0, left: m.left, bottom: 0, right: m.right) : UIEdgeInsets(top: m.top, left: 0, bottom: m.bottom, right: 0)
            default: up ? UIEdgeInsets(top: 0, left: a.left, bottom: 0, right: a.right) : UIEdgeInsets(top: a.top, left: 0, bottom: a.bottom, right: 0)
            }
            if v.layer.isMirrored { (safe.left, safe.right) = (safe.right, safe.left) }
            return Laid(said, s, count: v.numberOfItems(inSection: s), up: up, in: box, safe: safe, scale: scale, t, keeps: !isSame ? nil : kept[s] ?? (old.indices.contains(s) && old[s].count == v.numberOfItems(inSection: s) ? (old[s].sizes, old[s].ends) : nil))
        }
        kept = [:]
        let lists = laid.compactMap(\.said.list)
        if asks != nil, listGround == nil, !lists.isEmpty, lists.count == laid.count, lists.allSatisfy({ $0.conf.ground == lists[0].conf.ground }) { v.backgroundColor = lists[0].conf.ground }
    }
    /// Sections under each other, between what stands around all of them
    private func stack() {
        (before, after) = (0, 0)
        for (n, i) in configuration.boundarySupplementaryItems.enumerated() where i.extendsBoundary { let s = size(n), l = up ? s.height : s.width; if i.isHead == true || i.alignment == .leading { before = max(before, l - (up ? i.offset.y : i.offset.x)) } else { after = max(after, l + (up ? i.offset.y : i.offset.x)) } }
        var y = before
        for (n, s) in laid.enumerated() { if n > 0 { y += configuration.interSectionSpacing }; s.top = y; y += s.long }
        all = y + after
    }
    fileprivate func start(after s: Int) -> CGFloat? { laid.indices.contains(s + 1) ? laid[s + 1].top + laid[s + 1].pad : nil }
    fileprivate func ends(before y: CGFloat, _ s: Int) -> Bool { all < y && s == laid.count - 1 }
    private func size(_ n: Int) -> CGSize {
        let i = configuration.boundarySupplementaryItems[n].layoutSize
        var s = i.size(in: box)
        if let own = ends[n] { if i.widthDimension.isGuess { s.width = own.width }; if i.heightDimension.isGuess { s.height = own.height } }
        return s
    }
    private func around(_ n: Int, _ v: UICollectionView) -> UICollectionViewLayoutAttributes {
        let i = configuration.boundarySupplementaryItems[n], s = size(n), e = v.adjustedContentInset, head = i.isHead == true || i.alignment == .leading
        var r = CGRect(origin: i.offset, size: s)
        if up { r.origin.x += [.topLeading, .leading, .bottomLeading].contains(i.alignment) ? 0 : [.topTrailing, .trailing, .bottomTrailing].contains(i.alignment) ? box.width - s.width : (box.width - s.width) / 2; r.origin.y += head ? before - s.height : all - after } else { r.origin.x += head ? before - s.width : all - after }
        if i.pinToVisibleBounds, up { r.origin.y = head ? max(r.minY, v.bounds.minY + e.top) : min(r.minY, v.bounds.maxY - e.bottom - s.height) }
        let a = extra(i.elementKind, IndexPath(index: 0), r)
        (a.zIndex, a.guesses) = (i.zIndex + (i.pinToVisibleBounds ? 1_000_000_000 : 0), (i.layoutSize.widthDimension.isGuess, i.layoutSize.heightDimension.isGuess))
        return a
    }
    open override var collectionViewContentSize: CGSize { up ? CGSize(width: box.width, height: all) : CGSize(width: all, height: box.height) }

    // MARK: What is where
    private func sight(_ v: UICollectionView) -> (CGFloat, CGFloat, Range<CGFloat>) { let e = v.adjustedContentInset, b = v.bounds; return up ? (b.minY + e.top, b.maxY - e.bottom, b.minY..<b.maxY) : (b.minX + e.left, b.maxX - e.right, b.minX..<b.maxX) }
    /// A section that is scrolled by itself is looked at where it is scrolled to.
    private func shift(_ s: Laid, _ v: UICollectionView) -> CGFloat { guard s.aside, let x = v.aisleOffset(s.number) ?? s.aisle.map({ -$0.insets.left }) else { return 0 }; return x - s.edge.left }
    open override func layoutAttributesForElements(in r: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard let v = collectionView else { return nil }
        let (a, b) = up ? (r.minY, r.maxY) : (r.minX, r.maxX), (from, to, all) = sight(v)
        var (x, y) = (0, laid.count), out: [UICollectionViewLayoutAttributes] = []
        while x < y { let m = (x + y) / 2; if laid[m].top + laid[m].long < a { x = m + 1 } else { y = m } }
        for n in configuration.boundarySupplementaryItems.indices { let e = around(n, v); if e.frame.intersects(r) { out.append(e) } }
        while x < laid.count, laid[x].top <= b {
            let s = laid[x]
            for n in s.said.decorationItems.indices { let p = s.plate(n, self); if p.frame.intersects(r) { out.append(p) } }
            for n in 0..<s.endsCount { let e = s.end(n, self, from: from, to: to, seen: all); if e.frame.intersects(r) { out.append(e) } }
            var mine: [UICollectionViewLayoutAttributes] = []
            // What a group has beyond the edges isn't there, but for a section that is scrolled that way.
            s.write(s.aside ? r.offsetBy(dx: shift(s, v), dy: 0) : r.intersection(CGRect(origin: .zero, size: collectionViewContentSize)), self, &mine)
            if let told = s.said.visibleItemsInvalidationHandler { told(mine, CGPoint(x: s.aside ? shift(s, v) + s.edge.left : v.contentOffset.x, y: s.aside ? 0 : v.contentOffset.y), Around(box, .zero, v.traitCollection, section: x, of: laid.count)) }
            out += mine
            x += 1
        }
        return out
    }
    func watched(_ all: [UICollectionViewLayoutAttributes]) {}
    open override func layoutAttributesForItem(at i: IndexPath) -> UICollectionViewLayoutAttributes? { laid.indices.contains(i.section) ? laid[i.section].item(i.item, self) : nil }
    open override func layoutAttributesForSupplementaryView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? {
        guard let v = collectionView else { return nil }
        if i.count == 1 { return configuration.boundarySupplementaryItems.firstIndex { $0.elementKind == k }.map { around($0, v) } }
        guard laid.indices.contains(i.section) else { return nil }
        let (from, to, all) = sight(v), s = laid[i.section]
        return s.which(k).map { s.end($0, self, from: from, to: to, seen: all) } ?? s.badge(k, i.item, self)
    }
    open override func layoutAttributesForDecorationView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { laid.indices.contains(i.section) ? laid[i.section].said.decorationItems.firstIndex { $0.elementKind == k }.map { laid[i.section].plate($0, self) } : nil }
    override func aisle(_ s: Int) -> AisleShape? { laid.indices.contains(s) ? laid[s].aisle : nil }
    override func floats(_ s: Int) -> CGFloat { guard up, laid.indices.contains(s) else { return 0 }; let l = laid[s]; return l.said.boundarySupplementaryItems.indices.reduce(0) { n, k in let i = l.said.boundarySupplementaryItems[k]; return i.pinToVisibleBounds && i.isHead == true ? max(n, l.end(k, self, from: 0, to: 0, seen: 0..<0).size.height) : n } }

    // MARK: What is old
    private var isPinned: Bool { laid.contains { $0.said.visibleItemsInvalidationHandler != nil || $0.said.boundarySupplementaryItems.contains(where: \.pinToVisibleBounds) } || configuration.boundarySupplementaryItems.contains(where: \.pinToVisibleBounds) }
    open override func shouldInvalidateLayout(forBoundsChange new: CGRect) -> Bool { new.size != box }
    open override func invalidationContext(forBoundsChange new: CGRect) -> UICollectionViewLayoutInvalidationContext { let c = super.invalidationContext(forBoundsChange: new); c.isScroll = new.size == box; return c }
    open override func shouldInvalidateLayout(forPreferredLayoutAttributes p: UICollectionViewLayoutAttributes, withOriginalAttributes o: UICollectionViewLayoutAttributes) -> Bool { p.size != o.size }
    /// What cells said of themselves goes with them.
    override func moved(by way: Passage?) {
        guard let way else { laid = []; ends = [:]; return }
        let old = laid
        laid = []
        guard !old.isEmpty else { return }
        kept = [:]
        for (s, l) in old.enumerated() {
            for (i, size) in l.sizes { if let t = way.to(IndexPath(item: i, section: s)) { kept[t.section, default: ([:], [:])].0[t.item] = size } }
            if !way.goneParts.contains(s), let t = way.parts.to(s) { kept[t, default: ([:], [:])].1 = l.ends }
        }
        isSaid = false
    }
    private var kept: [Int: ([Int: CGSize], [Int: CGSize])] = [:]
}

// MARK: Lists

public struct UIListSeparatorConfiguration: Hashable, @unchecked Sendable {
    public nonisolated enum Visibility: Sendable { case automatic, visible, hidden }
    public static let automaticInsets = NSDirectionalEdgeInsets(top: .greatestFiniteMagnitude, leading: .greatestFiniteMagnitude, bottom: .greatestFiniteMagnitude, trailing: .greatestFiniteMagnitude)
    public var topSeparatorVisibility = Visibility.automatic, bottomSeparatorVisibility = Visibility.automatic, topSeparatorInsets = Self.automaticInsets, bottomSeparatorInsets = Self.automaticInsets, color = UIColor.separator, multipleSelectionColor = UIColor.separator
    public init(listAppearance: UICollectionLayoutListConfiguration.Appearance) {}
    public var visualEffect: UIVisualEffect?
}
@MainActor @preconcurrency public struct UICollectionLayoutListConfiguration {
    public nonisolated enum Appearance: Sendable { case plain, grouped, insetGrouped, sidebar, sidebarPlain; var kind: UIListEnvironment { switch self { case .plain: .plain; case .grouped: .grouped; case .insetGrouped: .insetGrouped; case .sidebar: .sidebar; case .sidebarPlain: .sidebarPlain } } }
    public nonisolated enum HeaderMode: Sendable { case none, supplementary, firstItemInSection }
    public nonisolated enum FooterMode: Sendable { case none, supplementary }
    public typealias SwipeActionsConfigurationProvider = (IndexPath) -> UISwipeActionsConfiguration?
    public typealias ItemSeparatorHandler = (IndexPath, UIListSeparatorConfiguration) -> UIListSeparatorConfiguration
    public let appearance: Appearance
    public var showsSeparators: Bool, separatorConfiguration: UIListSeparatorConfiguration, itemSeparatorHandler: ItemSeparatorHandler?, backgroundColor: UIColor?
    public var leadingSwipeActionsConfigurationProvider: SwipeActionsConfigurationProvider?, trailingSwipeActionsConfigurationProvider: SwipeActionsConfigurationProvider?
    /// What of a list is only as wide as its words
    public struct ContentHuggingElements: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let supplementaryHeader = Self(rawValue: 1) }
    public var contentHuggingElements: ContentHuggingElements = [] { didSet { if !contentHuggingElements.isEmpty { unready("headers that are only as wide as their words: contentHuggingElements") as Void } } }
    public var headerMode = HeaderMode.none, footerMode = FooterMode.none, headerTopPadding: CGFloat?
    public init(appearance a: Appearance) { (appearance, showsSeparators, separatorConfiguration) = (a, a != .sidebar, UIListSeparatorConfiguration(listAppearance: a)) }
    /// What is behind all rows
    var ground: UIColor { backgroundColor ?? { switch appearance { case .plain, .sidebarPlain: .systemBackground; case .grouped, .insetGrouped: .systemGroupedBackground; case .sidebar: .secondarySystemBackground } }() }
}
/// What the rows of a section have in common
@MainActor final class ListLook {
    /// `hasRoom`: it is the first, and a large title leaves enough over it.
    let conf: UICollectionLayoutListConfiguration, isLastSection: Bool, hasRoom: Bool
    init(_ c: UICollectionLayoutListConfiguration, last: Bool, hasRoom r: Bool) { (conf, isLastSection, hasRoom) = (c, last, r) }
    var isCards: Bool { conf.appearance == .insetGrouped }
    var isSide: Bool { conf.appearance == .sidebar || conf.appearance == .sidebarPlain }
    /// The room over its header
    var pad: CGFloat { conf.headerMode == .none ? 0 : conf.headerTopPadding ?? (!hasRoom && (conf.appearance == .plain || conf.appearance == .sidebarPlain) ? 22 : 0) }
    func row(_ i: Int, of n: Int) -> ListRow { let head = conf.headerMode == .firstItemInSection; return ListRow(look: self, role: .cell, isHeadItem: head && i == 0, isFirst: i == (head ? 1 : 0), isLast: i == n - 1) }
    func end(head: Bool) -> ListRow { ListRow(look: self, role: head ? .head : .foot, isHeadItem: false, isFirst: false, isLast: false) }
}
/// Which one of a list's rows something is
struct ListRow: Equatable {
    enum Role { case cell, head, foot }
    let look: ListLook, role: Role, isHeadItem: Bool, isFirst: Bool, isLast: Bool
    static func == (a: Self, b: Self) -> Bool { a.look === b.look && a.role == b.role && a.isHeadItem == b.isHeadItem && a.isFirst == b.isFirst && a.isLast == b.isLast }
    /// Where its words begin that nothing stands before, and as much from its end
    @MainActor var edge: CGFloat { switch look.conf.appearance { case .insetGrouped: 20; case .sidebarPlain: role == .cell && !isHeadItem ? 8 : 24; default: 16 } }
    /// It goes from edge to edge, whatever part of the screen is safe.
    @MainActor var isWhole: Bool { switch look.conf.appearance { case .plain, .grouped: true; case .sidebarPlain: role != .cell; default: false } }
    /// The line over it or under it: whether it is there, and how far it is from the edges
    @MainActor func line(_ i: IndexPath, _ c: UICollectionViewCell, over: Bool) -> (Bool, NSDirectionalEdgeInsets) {
        let conf = look.conf
        guard conf.showsSeparators, role == .cell else { return (false, .zero) }
        let s = conf.itemSeparatorHandler?(i, conf.separatorConfiguration) ?? conf.separatorConfiguration, how = over ? s.topSeparatorVisibility : s.bottomSeparatorVisibility, own = over ? s.topSeparatorInsets : s.bottomSeparatorInsets, auto = UIListSeparatorConfiguration.automaticInsets
        var on = !isHeadItem, whole = false
        switch conf.appearance {
        case .grouped: on = on && (!over || isFirst); whole = over ? isFirst : isLast
        case .insetGrouped: on = on && !over && !isLast
        case .sidebarPlain: on = on && !over
        default: on = on && !over && !(isLast && (conf.footerMode == .supplementary || conf.headerMode != .none && !look.isLastSection))
        }
        if how != .automatic { on = how == .visible }
        let ends = c.lineEnds
        return (on, NSDirectionalEdgeInsets(top: 0, leading: whole ? 0 : own.leading == auto.leading ? ends.0 : max(ends.0, min(own.leading, ends.0)), bottom: 0, trailing: whole && own.trailing == auto.trailing ? 0 : own.trailing == auto.trailing ? ends.1 : own.trailing))
    }
}
extension NSCollectionLayoutSection {
    public class func list(using c: UICollectionLayoutListConfiguration, layoutEnvironment e: any NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let at = e as? Around, first = at.map { $0.section == 0 } ?? true, last = at.map { $0.section == $0.of - 1 } ?? true, side = c.appearance == .sidebar || c.appearance == .sidebarPlain, whole = NSCollectionLayoutDimension.fractionalWidth(1)
        func size(_ h: CGFloat) -> NSCollectionLayoutSize { NSCollectionLayoutSize(widthDimension: whole, heightDimension: .estimated(h)) }
        let s = NSCollectionLayoutSection(group: .horizontal(layoutSize: size(side ? 44 : 52), subitems: [NSCollectionLayoutItem(layoutSize: size(side ? 44 : 52))]))
        let hasRoom = first && at?.isUnderLarge == true, look = ListLook(c, last: last, hasRoom: hasRoom), edge: CGFloat = c.appearance == .plain || c.appearance == .grouped ? 0 : 16, headed = c.headerMode != .none, footed = c.footerMode == .supplementary
        (s.list, s.contentInsetsReference) = (look, edge > 0 ? .safeArea : .none)
        switch c.appearance {
        case .grouped, .insetGrouped: s.contentInsets = NSDirectionalEdgeInsets(top: headed || hasRoom ? 0 : first ? 35 : 17.5, leading: edge, bottom: footed ? 0 : last ? 20 : 17.5, trailing: edge)
        case .sidebar: s.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: edge, bottom: footed ? 0 : 10, trailing: edge)
        case .sidebarPlain: s.contentInsets = NSDirectionalEdgeInsets(top: c.headerMode == .supplementary || footed && !headed ? 8 : 0, leading: edge, bottom: headed || footed ? 8 : 0, trailing: edge)
        case .plain: break
        }
        let pins = c.appearance == .plain || c.appearance == .sidebarPlain
        func end(_ k: String, _ a: NSRectAlignment, _ h: CGFloat) -> NSCollectionLayoutBoundarySupplementaryItem { let i = NSCollectionLayoutBoundarySupplementaryItem(layoutSize: size(h), elementKind: k, alignment: a); (i.zIndex, i.pinToVisibleBounds) = (200, pins); return i }
        if c.headerMode == .supplementary { s.boundarySupplementaryItems.append(end(UICollectionView.elementKindSectionHeader, .top, c.appearance == .sidebar ? 44 : 121 / 3.0)) }
        if footed { s.boundarySupplementaryItems.append(end(UICollectionView.elementKindSectionFooter, .bottom, 89 / 3.0)) }
        if c.appearance == .sidebarPlain { s.supplementariesFollowContentInsets = false }
        return s
    }
}
extension UICollectionViewLayoutAttributes: NSCollectionLayoutVisibleItem { public var name: String { representedElementKind ?? "UICollectionElementKindCell" } }
