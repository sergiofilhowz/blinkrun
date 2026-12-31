@_spi(Modules) import UIKit

// Lists and forms: rows on a ground of their own with lines between them, and what stands over and under a section.
// The measures are what Apple's simulator shows (iOS 27.2).

enum ListKind {
    /// Cards with round corners, rows from edge to edge without a ground, rows from edge to edge on a grey one.
    case cards, plain, whole
    init(_ style: Any?) { self = style is PlainListStyle || style is InsetListStyle ? .plain : style is GroupedListStyle ? .whole : .cards }
    var side: CGFloat { self == .cards ? 16 : 0 }
    var inset: CGFloat { self == .cards ? 20 : 16 }
    @MainActor var ground: UIColor { self == .plain ? .systemBackground : .systemGroupedBackground }
}

final class ListNode: ScrollNode, Listing, Lazy, Settling {
    var lazyBox: Box? { boxes.first?.inside.first }
    var lazyAxis: Axis { .vertical }
    private var look = ListKind.cards
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let now = ListKind(env.told["listStyle"]?.first)
        if now != look { look = now; reshaped() }
        var inner = env
        inner[told: "inList"] = [look.side]
        super.take(v, inner)
        let hidden = (env.told("scrollContentBackground") as Visibility?) == .hidden
        scroll?.backgroundColor = hidden || env.told["onGlass"] != nil ? nil : look.ground
        host?.watch(self)
    }
    func settle(_ h: Host) { rouse(h) }
    /// Rows that aren't in a section are one by themselves.
    override func content(_ all: [Box]) -> Box {
        var parts: [(header: [Box], rows: [Box], footer: [Box], loose: Bool)] = []
        for b in all {
            if let s = b.section { parts.append((s.header, s.rows, s.footer, false)) }
            else if parts.last?.loose == true { parts[parts.count - 1].rows.append(b) } else { parts.append(([], [b], [], true)) }
        }
        let kind = look, gap: CGFloat? = env.told("listRowSpacing"), x = kind.side + kind.inset
        var out: [Box] = [], before: RowBox?
        for (n, part) in parts.enumerated() {
            for h in part.header { out.append(Padded(EdgeInsets(top: kind == .plain ? 32 : 10, leading: x, bottom: 10, trailing: x), Flexible(.init(most: .infinity), .init(), .leading, h, self), self)) }
            for (i, b) in part.rows.enumerated() {
                let row = RowBox(b, kind, first: i == 0 || gap ?? 0 > 0, last: i == part.rows.count - 1 || gap ?? 0 > 0, foot: !part.footer.isEmpty, self)
                before?.next = row
                before = row
                let over: CGFloat = i > 0 ? gap ?? 0 : kind == .plain || !part.header.isEmpty ? 0 : n == 0 ? (env.told["largeTitle"] != nil ? 0 : 35) : 17.5
                let under: CGFloat = i == part.rows.count - 1 && kind != .plain && part.footer.isEmpty ? 17.5 : 0
                out.append(over + under + kind.side > 0 ? Padded(EdgeInsets(top: over, leading: kind.side, bottom: under, trailing: kind.side), row, self) : row)
            }
            for f in part.footer { out.append(Padded(EdgeInsets(top: 8, leading: x, bottom: 6, trailing: x), Flexible(.init(most: .infinity), .init(), .leading, f, self), self)) }
        }
        return LazyStack(.vertical, HorizontalAlignment.leading.id, 0, out, self)
    }
}

/// A row: no shorter than a finger needs, with its ground and the line under it.
final class RowBox: Around {
    let kind: ListKind, first: Bool, last: Bool, foot: Bool
    weak var next: RowBox?
    private let insets: EdgeInsets
    /// What `listRowBackground` gave.
    private var under: [Box]?
    /// The edges without a line.
    private var bare: VerticalEdge.Set = []
    init(_ b: Box, _ kind: ListKind, first: Bool, last: Bool, foot: Bool, _ n: Node) {
        (self.kind, self.first, self.last, self.foot) = (kind, first, last, foot)
        var own = EdgeInsets(top: 15, leading: kind.inset, bottom: 15, trailing: kind.inset)
        for one in sequence(first: b, next: { ($0 as? Around)?.own }) {
            if let m = one as? Marked {
                if m.name == "listRowInsets", let i = m.values[0] as? EdgeInsets { own = i }
                if m.name == "listRowSeparator", let v = m.values[0] as? Visibility, let e = m.values[1] as? VerticalEdge.Set { if v == .hidden { bare.formUnion(e) } }
            }
            if under == nil, let l = one as? Layered, (l.node as? any Told)?.toldName == "listRowBackground" { under = l.other }
        }
        insets = own
        super.init(Flexible(.init(most: .infinity), .init(least: n.env.defaultMinListRowHeight), .leading, Padded(own, b, n), n), n)
    }
    /// It stands on whole px, and so does what is in it.
    override func place(_ g: Ground) {
        let k = max(1, env.displayScale)
        own.put(CGPoint(x: frame.minX, y: (frame.minY * k).rounded() / k), proposal, g, by: self)
        for one in under ?? [] { one.put(frame.origin, ProposedViewSize(frame.size), g, by: self) }
    }
    /// Where its line starts: under the first words.
    private var text: CGFloat {
        func look(_ b: Box) -> CGFloat? { if b is TextBox || b is HostedBox { return b.frame.minX }; for one in b.inside { if let x = look(one) { return x } }; return nil }
        return look(own) ?? frame.minX + insets.leading
    }
    /// The finger is on it.
    private var isDown: Bool {
        func look(_ b: Box) -> Bool { if let p = b as? PressBox { return p.isRow && p.pressed?.isDown == true }; return b.inside.contains(where: look) }
        return look(own)
    }
    func look(_ pen: Pen) {
        let e = env, isDown = isDown, r = pen.snap(frame), list = pen.list, round = kind == .cards && (first || last)
        if round { list.save(); list.clip(.rounded(r, [first ? 26 : 0, first ? 26 : 0, last ? 26 : 0, last ? 26 : 0], smooth: false)) }
        if let under { for one in under { one.write(pen) } } else if kind != .plain { pen.one { $0.list.fill(.rect(r), .color(e.told["onGlass"] != nil ? CGColor(gray: e.colorScheme == .dark ? 1 : 0, alpha: 0.066) : Looks.ink(.secondarySystemGroupedBackground, e.traits))) } }
        if isDown { pen.one { $0.list.fill(.rect(r), .color(Looks.ink(.systemGray4, e.traits))) } }
        own.write(pen)
        let ink = Ink.color(Looks.ink(.separator, e.traits))
        func line(_ from: CGFloat, _ to: CGFloat, _ y: CGFloat) { pen.one { p in p.list.fill(.rect(p.snap(CGRect(x: from, y: y, width: to - from, height: 1))), ink) } }
        if kind == .whole, first, !bare.contains(.top) { line(r.minX, r.maxX, r.minY) }
        if !isDown, !bare.contains(.bottom), !(next?.bare.contains(.top) ?? false && !last) {
            if !last || kind == .plain { line(turned ? r.minX + insets.trailing : text, turned ? r.maxX - insets.leading : r.maxX - (kind == .cards ? insets.trailing : 16), r.maxY - 1) }
            else if kind == .whole { line(foot ? text : r.minX, r.maxX, r.maxY - 1) }
        }
        if round { list.restore() }
    }
}
