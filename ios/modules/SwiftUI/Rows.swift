@_spi(Modules) import UIKit

// Lists and forms: rows on a ground of their own with lines between them, and what stands over and under a section.
// The measures are what Apple's simulator shows (iOS 27.2).

enum ListKind {
    /// Cards with round corners, rows from edge to edge without a ground, rows from edge to edge on a grey one, and those of a table.
    case cards, plain, whole, table
    init(_ style: Any?) { self = style is PlainListStyle || style is InsetListStyle ? .plain : style is GroupedListStyle ? .whole : style is TableLook ? .table : .cards }
    var side: CGFloat { self == .cards || self == .table ? 16 : 0 }
    var inset: CGFloat { switch self { case .cards: 20; case .table: 8; default: 16 } }
    /// Nothing lies under its rows but the screen.
    var isBare: Bool { self == .plain || self == .table }
    @MainActor var ground: UIColor { isBare ? .systemBackground : .systemGroupedBackground }
}

/// What is a list too, with more room for some controls.
final class ListNode: ScrollNode, Listing, Lazy, Settling {
    /// What the rows have at their sides, and the rows.
    private(set) lazy var sides = Sides(self)
    private(set) lazy var carry = Carry(self)
    /// What comes from elsewhere, between them
    private(set) lazy var gap = RowGap(self)
    /// The row that a finger carries to somewhere else.
    var given: ObjectIdentifier?
    /// Those that have a view, and how many there are with the others.
    private(set) var rows: [RowBox] = [] { didSet { byNode = nil } }
    private(set) var many = 0
    private(set) var edits = false
    override var opens: Bool { true }
    override var holds: Bool { true }
    override var hosts: Bool { true }
    private var byNode: [ObjectIdentifier: RowBox]?
    /// The row that a view is in: as long as any of that shows, all in it is there.
    func row(of n: Node) -> RowBox? {
        if byNode == nil { byNode = Dictionary(rows.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a }) }
        if let r = byNode![ObjectIdentifier(n)] { return r }
        for up in n.ups() { if up === self { return nil }; if let r = byNode![ObjectIdentifier(up)] { return r } }
        return nil
    }
    /// How much of the signs of an edited list shows.
    var signs = Chase(0)
    var lazyBox: Box? { boxes.first?.inside.first }
    var sleepers: (at: Int, all: [any Sleeper])?
    var lazyAxis: Axis { .vertical }
    var looked: Looked?
    /// What the screen keeps free at the sides of rows that go from edge to edge: it is in them, and not beside them.
    private(set) var keeps = EdgeInsets()
    override func keeps(_ left: CGFloat, _ right: CGFloat) -> Bool {
        let turned = env.layoutDirection == .rightToLeft
        keeps = look.side > 0 ? EdgeInsets() : EdgeInsets(top: 0, leading: turned ? right : left, bottom: 0, trailing: turned ? left : right)
        return look.side == 0
    }
    /// Right after a title its first section needs no room over it.
    private var look = ListKind.cards, tight = false
    /// What each section is made of, one under the other, and what the app keeps free around it
    private(set) var sections: [(boxes: [Box], free: EdgeInsets)] = []
    var isCards: Bool { look == .cards }
    /// Whether the header of a section of a table is over it, and not the names of the columns.
    func isUnderHead(_ r: RowBox) -> Bool { sections.dropFirst().contains { $0.boxes.first is PinBox && $0.boxes.dropFirst().first.map { inwards($0).contains { $0 === r } } == true } }
    /// What the rows lie on. Without rows the list is as white as the screen.
    private(set) var ground: UIColor? { didSet { lay(rows.isEmpty) } }
    private func lay(_ empty: Bool) { let c = ground == nil ? nil : empty ? UIColor.systemBackground : ground; if scroll?.backgroundColor != c { scroll?.backgroundColor = c } }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let now = ListKind(env.told["listStyle"]?.first), under = env.told["largeTitle"] != nil
        if now != look || under != tight { (look, tight) = (now, under); reshaped() }
        var inner = env
        inner[told: "inList"] = [look.side]
        inner[told: "inForm"] = v is any Filled ? [true] : nil
        inner[told: "listTint"] = env.told["tint"]
        let choice = (v as? any Choosing)?.choice
        inner[told: "chooses"] = choice.map { !$0.many } == true ? [true] : nil
        // Made anew each time, it may say what it said before, and the rows have nothing to do then.
        super.take(v, inner.kept(self.env))
        let hidden = (env.told("scrollContentBackground") as Visibility?) == .hidden
        ground = hidden || env.told["onGlass"] != nil ? nil : look.ground
        host?.watch(self)
        self.choice = choice
        _ = (sides, carry)
        again()
    }
    private(set) var choice: Choice?, chosen: Set<AnyHashable> = []
    /// The row that a finger is on, to choose it.
    private(set) var down: ObjectIdentifier?
    func press(_ k: ObjectIdentifier?) { if down != k { down = k; paints() } }
    private func paints() { host?.redrawn(); scroll?.setNeedsDisplay() }
    func choose(_ k: ObjectIdentifier) {
        if let row = rows.first(where: { $0.key == k }), let does = taps(row) { return does() }
        guard let choice, let v = rows.first(where: { $0.key == k })?.value else { return }
        var all = choice.now()
        if choice.many, edits { if all.remove(v) == nil { all.insert(v) } } else { all = [v] }
        choice.set(all)
        // Chosen again, it leads there again.
        if all == chosen { split?.chose(in: self) }
    }
    override func again() {
        var now = false
        reading {
            now = env.editMode?.wrappedValue.isEditing == true
            let all = choice?.now() ?? []
            if all != chosen { chosen = all; paints(); split?.stepped() }
        }
        guard now != edits else { return }
        // Of several, none is chosen once one begins or ends.
        if scroll?.window != nil, let choice, choice.many, !chosen.isEmpty { choice.set([]) }
        edits = now
        signs.go(now ? 1 : 0)
        sides.close()
        carry.end()
        reshaped()
    }
    func settle(_ h: Host) {
        rouse(h)
        slides()
        letters()
        sides.settle()
    }
    /// Those of its headers that stay in sight go where that is.
    func slides() { for one in (lazyBox as? LazyStack)?.pins ?? [] { one.slides() } }
    /// Where one section says its letter, all beside it are asked for theirs: once they have a view they don't rest again.
    private func letters() {
        guard index != nil else { return }
        for s in sleepers?.all ?? [] where !s.sleeping.isEmpty && s.lazyAbove === self && s.all.contains(where: { $0.boxes.contains { $0.section != nil } }) { s.wake(s.sleeping.flatMap { Array($0.from..<$0.from + $0.count) }) }
    }
    /// The letters at its side, each of which leads to a section that says it, and where those begin
    private(set) var index: SideIndex?
    private var marks: [(title: String, at: Box)] = []
    private func mark(_ all: [(String, Box)]) {
        marks = (env.told("indexVisibility") as Visibility?) == .hidden ? [] : all.map { (title: $0.0, at: $0.1) }
        let titles = marks.map(\.title)
        guard titles != index?.titles ?? [] else { return }
        index?.removeFromSuperview()
        index = titles.isEmpty ? nil : SideIndex(titles) { [weak self] _, i in if let self, marks.indices.contains(i) { show(marks[i].at.frame, .top) } }
        if let scroll { index?.stands(in: scroll) }
    }
    /// Rows that aren't in a section are one by themselves.
    override func content(_ all: [Box]) -> Box {
        var parts: [(header: [Box], rows: [Box], footer: [Box], env: EnvironmentValues?, said: [Box], late: LateBox?)] = []
        for b in all {
            // What is said of a section is said of each of its rows.
            if let s = b.section { parts.append((s.header, s.rows, s.footer, s.env, inwards(b), nil)) }
            else if let l = b.core as? LateBox, l.isOfSections { parts.append(([], [b], [], nil, [], l)) }
            else if let last = parts.last, last.env == nil, last.late == nil { parts[parts.count - 1].rows.append(b) } else { parts.append(([], [b], [], nil, [], nil)) }
        }
        // The names of a table's columns are over its first section, whatever that has there.
        if look == .table, parts.count > 1, parts[0].rows.isEmpty, parts[1].late == nil { parts[1].header = parts[0].header; parts.removeFirst() }
        let rooms = parts.map { SectionRoom($0.env ?? env, look) }
        /// Half of the room to the section before, or to the one after. One that says nothing takes what the other says.
        func half(_ n: Int, to m: Int, tied: Bool) -> CGFloat { (rooms[n].spacing ?? rooms[m].spacing ?? .default).half(tied: tied) }
        let kind = look, gap: CGFloat? = env.told("listRowSpacing")
        var out: [Box] = [], before: RowBox?, heads: [PinBox] = []
        var rows: [RowBox] = []
        var many = 0, marks: [(String, Box)] = [], sections: [(boxes: [Box], free: EdgeInsets)] = []
        defer { (self.rows, self.many, self.sections) = (rows, many, sections); mark(marks) }
        for (n, part) in parts.enumerated() {
            var begins: Box?
            let from = out.count
            defer { if let t = part.env?.told("sectionIndexLabel") as Text?, let begins { marks.append((t.words, begins)) } }
            // Of those that never showed a row is taken to be 52 points high, and what is over and under them 50, whatever the others are.
            if let late = part.late {
                func around(_ m: Int, _ tied: Bool) -> CGFloat { kind.isBare ? 0 : half(n, to: max(0, min(parts.count - 1, m)), tied: tied) }
                out.append(RunBox(late, late, .vertical, 0, self) { around(n - 1, $0.heads > 0) + 50 * ($0.heads + $0.feet) + 52 * $0.rows + around(n + 1, $0.feet > 0) })
                before = nil
                continue
            }
            let room = rooms[n], start = room.leading, end = room.trailing, l = start + kind.inset, t = end + kind.inset
            let isPlain = kind.isBare, above = isPlain ? 0 : room.top ?? (n == 0 ? tight || !part.header.isEmpty ? 0 : 35 : half(n, to: n - 1, tied: !part.header.isEmpty))
            let below = isPlain ? 0 : room.bottom ?? (n == parts.count - 1 ? part.footer.isEmpty ? 20 : 0 : half(n, to: n + 1, tied: !part.footer.isEmpty))
            /// The app's own number is around the section, and not a part of it.
            func free(_ m: Int) -> CGFloat { guard !isPlain, parts.indices.contains(m), case .custom(let n)? = (rooms[n].spacing ?? rooms[m].spacing)?.own else { return 0 }; return n / 2 }
            defer { sections.append((Array(out[from...]), EdgeInsets(top: isPlain ? 0 : room.top ?? free(n - 1), leading: start, bottom: isPlain ? 0 : room.bottom ?? free(n + 1), trailing: end))) }
            func spaced(_ b: Box, _ top: CGFloat, _ bottom: CGFloat) -> Box { top + bottom > 0 ? Padded(EdgeInsets(top: top, leading: 0, bottom: bottom, trailing: 0), b, self) : b }
            /// What is said of a section's rows is said of these two as well.
            func insets(_ b: Box, _ own: EdgeInsets) -> EdgeInsets {
                var own = own
                for case let m as Marked in part.said + inwards(b) where m.name == "listRowInsets" { own.take(m, start, end) }
                return own
            }
            for h in part.header {
                // How much of what is over it is no part of it
                let gap: CGFloat = kind == .plain ? n == 0 && tight ? 0 : 22 : kind == .table && n > 0 ? 26 : 0, room: CGFloat = kind == .table ? 11 : 10
                let own = HeadBox(RowRoom(insets(h, EdgeInsets(top: gap + room, leading: l, bottom: room, trailing: t)), Flexible(.init(most: .infinity), .init(), .leading, h, self), self), side: kind == .table ? 0 : start, gap: gap, self)
                var head: Box = own
                if isPlain { let one = PinBox(own, .vertical, isFoot: false, over: gap, self); heads.last?.after = one; heads.append(one); head = one }
                begins = begins ?? head
                out.append(spaced(head, above, part.rows.isEmpty && part.footer.isEmpty ? below : 0))
            }
            for (i, b) in part.rows.enumerated() {
                let row = RowBox(b, kind, first: i == 0 || gap ?? 0 > 0, last: i == part.rows.count - 1 || gap ?? 0 > 0, foot: !part.footer.isEmpty, said: part.said, self)
                // Those asleep are rows like the first of them.
                let late = b.core as? LateBox, all: Box = late.map { RunBox(row, $0, .vertical, gap ?? 0, self) { 52 * $0.all + ($0.all - 1) * (gap ?? 0) } } ?? row
                begins = begins ?? all
                if late == nil { rows.append(row) }
                many += late?.count ?? 1
                before?.next = row
                row.prior = before
                before = row
                let over: CGFloat = i > 0 ? gap ?? 0 : kind.isBare || !part.header.isEmpty ? 0 : above
                let under: CGFloat = i == part.rows.count - 1 && !kind.isBare && part.footer.isEmpty ? below : 0
                out.append(over + under + start + end > 0 ? Padded(EdgeInsets(top: over, leading: start, bottom: under, trailing: end), all, self) : all)
            }
            for f in part.footer { out.append(spaced(HeadBox(RowRoom(insets(f, EdgeInsets(top: 8, leading: l, bottom: 6, trailing: t)), Flexible(.init(most: .infinity), .init(), .leading, f, self), self), side: start, self), 0, below)) }
        }
        lay(out.isEmpty)
        return LazyStack(.vertical, HorizontalAlignment.leading.id, 0, out, [], heads: heads, self)
    }
}

/// A box and those in it that are around the same.
@MainActor func inwards(_ b: Box) -> [Box] { Array(sequence(first: b, next: { ($0 as? Around)?.own })) }
extension EdgeInsets {
    /// What `listRowInsets` says, from where the row begins and ends
    @MainActor mutating func take(_ m: Marked, _ start: CGFloat = 0, _ end: CGFloat = 0) {
        if let i = m.values[0] as? EdgeInsets { self = EdgeInsets(top: i.top, leading: i.leading + start, bottom: i.bottom, trailing: i.trailing + end) }
        else if m.values.count == 2, let e = m.values[0] as? Edge.Set, let by = m.values[1] as? CGFloat { set(e, by); if e.contains(.leading) { leading += start }; if e.contains(.trailing) { trailing += end } }
    }
}
/// Room around what is in a list, and more of it where rows that go from edge to edge lie beside what the screen keeps free.
final class RowRoom: Padded {
    override var by: EdgeInsets {
        guard let e = (node as? ListNode)?.keeps, e.leading + e.trailing > 0 else { return given }
        return EdgeInsets(top: given.top, leading: given.leading + e.leading, bottom: given.bottom, trailing: given.trailing + e.trailing)
    }
}
/// A row: no shorter than a finger needs, with its ground and the line under it.
final class RowBox: Around {
    let kind: ListKind, first: Bool, last: Bool, foot: Bool
    weak var next: RowBox?, prior: RowBox?
    private let own_: EdgeInsets
    private var insets: EdgeInsets {
        guard let e = list?.keeps, e.leading + e.trailing > 0 else { return own_ }
        return EdgeInsets(top: own_.top, leading: own_.leading + e.leading, bottom: own_.bottom, trailing: own_.trailing + e.trailing)
    }
    /// What `listRowBackground` gave.
    private(set) var under: [Box]?
    /// The edges without a line, and lines of a colour of their own.
    /// Lines that it is without, and those that it has whatever the next row says
    private var bare: VerticalEdge.Set = [], lit: VerticalEdge.Set = [], dyed: (top: Color?, bottom: Color?) = (nil, nil)
    /// What a finger can do to it, and which of the rows it is, however often its box is made.
    private(set) var deeds = Deeds()
    let key: ObjectIdentifier
    let of: Box
    private var list: ListNode? { node as? ListNode }
    /// The sign that takes it away, and the handle.
    private let deletes: Bool, moves: Bool
    /// What is chosen with it, and whether a finger can do that now. While the list is edited a circle shows it.
    private(set) lazy var value: AnyHashable? = (list?.choice).flatMap { value($0) }
    private let asks: Bool
    var isOpen: Bool { guard let list, list.choice != nil, !isFixed, leads || list.edits || buttons.allSatisfy({ $0.env.told["buttonStyle"]?.first is RowButtonStyle }) else { return false }; return value != nil }
    /// A button of the app's in it is pressed and nothing is chosen, where a link chooses what it stands for.
    private var leads: Bool { sequence(first: of, next: { ($0 as? Around)?.own }).contains { ($0 as? Marked)?.name == "leads" } }
    private lazy var isFixed = says("selectionDisabled", true)
    var isChosen: Bool { guard let list, !list.chosen.isEmpty, let value, !MenuReader.rows.contains(key) else { return false }; return list.chosen.contains(value) }
    init(_ b: Box, _ kind: ListKind, first: Bool, last: Bool, foot: Bool, said: [Box] = [], _ n: Node) {
        (self.kind, self.first, self.last, self.foot) = (kind, first, last, foot)
        let high: CGFloat = kind == .table ? 11 : 15
        var own = EdgeInsets(top: high, leading: kind.inset, bottom: high, trailing: kind.inset)
        let inner = inwards(b)
        // Who is nearer to the row has the last word.
        for one in said + inner {
            if let l = one as? Layered, let t = l.node as? any Told, t.toldName == "listRowBackground" {
                // `nil`: as it is where nobody says anything
                under = (t.toldValues[0] as? any OptionalProtocol_).map { $0.some == nil } == true ? nil : l.ofRows[ObjectIdentifier(b)] ?? l.other
            }
            guard let m = one as? Marked else { continue }
            switch m.name {
            case "listRowInsets": own.take(m)
            case "listRowSeparator": if let v = m.values[0] as? Visibility, let e = m.values[1] as? VerticalEdge.Set { if v == .hidden { bare.formUnion(e); lit.subtract(e) } else { bare.subtract(e); if v == .visible { lit.formUnion(e) } } }
            case "listSectionSeparator": if let v = m.values[0] as? Visibility, let e = m.values[1] as? VerticalEdge.Set, v == .hidden { if first, e.contains(.top) { bare.insert(.top) }; if last, e.contains(.bottom) { bare.insert(.bottom) } }
            case "listRowSeparatorTint": if let e = m.values[1] as? VerticalEdge.Set { let c = m.values[0] as? Color; if e.contains(.top) { dyed.top = c }; if e.contains(.bottom) { dyed.bottom = c } }
            case "listSectionSeparatorTint": if let e = m.values[1] as? VerticalEdge.Set { let c = m.values[0] as? Color; if first, e.contains(.top) { dyed.top = c }; if last, e.contains(.bottom) { dyed.bottom = c } }
            default: break
            }
        }
        for case let m as Marked in said + inner { deeds.read(m) }
        own_ = own
        of = b
        // What a `ForEach` made for it, or the view itself: as far up as there is nothing but this row.
        var from = sequence(first: b, next: { ($0 as? Around)?.own }).reversed().first?.node
        while let one = from, let up = one.up, up !== n, !(up is any Named), up.kids.count < 2 { from = up }
        key = ObjectIdentifier(from ?? n)
        let edits = (n as? ListNode)?.edits == true
        asks = edits && (n as? ListNode)?.choice?.many == true
        (deletes, moves) = (edits && deeds.deletes && !asks, edits && deeds.moves)
        if deletes || asks { own.leading += kind == .table ? 36 : 40 }
        if moves { own.trailing += 32 }
        super.init(Flexible(.init(most: .infinity), .init(least: n.env.leastRow), .leading, RowRoom(own, b, n), n), n)
    }
    /// It is as wide as the list, and what needs more room than that goes out at both sides.
    override func measure(_ p: ProposedViewSize) -> CGSize { var s = super.measure(p); if let w = p.width, w.isFinite { s.width = min(s.width, w) }; return s }
    /// It stands on whole px, and so does what is in it.
    override func place(_ g: Ground) {
        let k = max(1, env.displayScale)
        own.put(CGPoint(x: frame.minX - max(0, own.size(proposal).width - frame.width) / 2, y: (frame.minY * k + 1e-4).rounded() / k), proposal, g, by: self)
        let q = ProposedViewSize(frame.size)
        for one in under ?? [] { let d = aligned(one.dimensions(q), frame.size, .center); one.put(CGPoint(x: frame.minX + d.x, y: frame.minY + d.y), q, g, by: self) }
    }
    /// Where something in it says that its line begins or ends
    private func said(_ g: HorizontalAlignment) -> CGFloat? { own.line(g.id, proposal).map { turned ? own.frame.maxX - $0 : own.frame.minX + $0 } }
    /// Where its line starts: under the first words, on the side that one reads from.
    private var text: CGFloat {
        if let x = said(.listRowSeparatorLeading) { return x }
        func look(_ b: Box) -> CGFloat? {
            if b is TextBox || b is HostedBox { return turned ? b.frame.maxX : b.frame.minX }
            // The words on the parts of a control are its own.
            if let m = b as? Marked, m.name == "kind", m.values.first as? Kind == .segmentedControl { return nil }
            for one in b.inside { if let x = look(one) { return x } }
            return nil
        }
        // While rows are chosen it goes on under the circle where one reads from the right, as at Apple's.
        if turned, asks || deletes { return frame.maxX - 16 }
        return look(own) ?? (turned ? frame.maxX - insets.leading : frame.minX + insets.leading)
    }
    /// The buttons that it is: those with no style of their own, also where they can't be seen. They all hear a finger on any part of it.
    var buttons: [PressBox] {
        func look(_ b: Box) -> [PressBox] { if let p = b as? PressBox { return p.isRow && p.env.isEnabled && p.pressed?.isOff == false ? [p] : [] }; return b.inside.flatMap(look) }
        return look(own)
    }
    /// What a finger uncovered at an end of it
    var side: RowSide? { list?.sides.side(of: self) }
    /// The first menu of something in it
    var menu: Marked? {
        func look(_ b: Box) -> Marked? { if let m = b as? Marked, m.name == "contextMenu", m.env.isEnabled { return m }; return b.inside.lazy.compactMap(look).first }
        return look(own)
    }
    /// The finger is on it, or where it leads to lies over it.
    /// One with a ground of the app's own keeps that.
    private var isLit: Bool { mark > 0 }
    private var mark: CGFloat {
        func look(_ b: Box) -> CGFloat { if let p = b as? PressBox { return p.showsRow ? p.pressed?.mark ?? 0 : 0 }; return b.inside.reduce(0) { max($0, look($1)) } }
        return under != nil ? 0 : isChosen || list?.down == key ? 1 : look(own)
    }
    /// Where the circle is that says whether it is chosen.
    var circle: CGPoint? { let x = insets.leading + (kind == .table ? 14 : 12.167); return asks ? CGPoint(x: turned ? frame.maxX - x : frame.minX + x, y: frame.midY) : nil }
    /// Where the sign is that takes it away.
    var sign: CGRect? { deletes ? CGRect(x: turned ? frame.maxX - insets.leading - 23 : frame.minX + insets.leading + 1.333, y: frame.midY - 10.833, width: 21.667, height: 21.667) : nil }
    /// Where the handle is that it is carried by.
    var handle: CGRect? { moves ? CGRect(x: turned ? frame.minX + insets.trailing + 1.357 : frame.maxX - insets.trailing - 22.807, y: frame.midY - 5.473, width: 21.45, height: 10.946) : nil }
    func says(_ name: String, _ v: Bool? = nil) -> Bool {
        func look(_ b: Box) -> Bool { if let m = b as? Marked, m.name == name { return v == nil || m.values[0] as? Bool == v }; return b.inside.contains(where: look) }
        return look(own)
    }
    func delete() { if let f = deeds.delete, let i = place?.at { withAnimation { f(IndexSet(integer: i)) } } }
    private func signs(_ pen: Pen) {
        guard let list, deletes || moves || asks else { return }
        let part = list.signs.now(), k: CGFloat = turned ? -1 : 1, mid = pen.snap(frame.midY)
        pen.list.layer(opacity: part)
        if let sign { Looks.minus(into: pen.list, at: CGPoint(x: sign.midX - k * 40 * (1 - part), y: mid), env.traits) }
        if let circle { Looks.choice(into: pen.list, at: CGPoint(x: circle.x - k * 40 * (1 - part), y: mid), on: isChosen, tint: Looks.ink(UIColor(cgColor: env.tintInk), env.traits), isOnTint: kind == .table, env.traits) }
        if let handle { let x = handle.midX + k * 40 * (1 - part); Looks.handle(into: pen.list, at: CGPoint(x: x, y: mid), env.traits) }
        pen.list.restore()
    }
    func look(_ pen: Pen) {
        // What a finger carries elsewhere is half as strong here.
        let given = list?.given == key
        if given { pen.list.layer(opacity: 0.5) }
        if let c = list?.carry, c.isOn { c.look(self, pen) } else { face(pen, first: first, last: last, lined: true) }
        if given { pen.list.restore() }
    }
    /// Whether the list takes something between its rows
    var isOfInserts: Bool { list?.rows.contains { $0.deeds.inserts != nil } == true }
    /// Whether a modifier is around all of it.
    func wears(_ m: Marked) -> Bool { sequence(first: of, next: { ($0 as? Around)?.own }).contains { $0 === m } }
    /// Itself, as the first or the last of its section, and with the line under it.
    func face(_ pen: Pen, first: Bool, last: Bool, lined: Bool) {
        let side = list?.sides.side(of: self), e = env, mark = side == nil ? mark : 0, isLit = mark > 0, r = pen.snap(frame), list = pen.list, round = kind == .cards && (first || last)
        if round { list.save(); list.clip(.rounded(r, [first ? 26 : 0, first ? 26 : 0, last ? 26 : 0, last ? 26 : 0], smooth: true)) }
        if let side {
            let card = Looks.ink(kind.isBare ? .systemBackground : .secondarySystemGroupedBackground, e.traits)
            pen.list.save()
            pen.list.clip(.rect(r))
            side.paint(r, ground: under == nil ? card : nil, into: pen.list, scale: pen.scale, e.traits) { for one in under ?? [] { one.write(pen) }; own.write(pen); signs(pen) }
            pen.list.restore()
            if round { list.restore() }
            return
        }
        // Rows from edge to edge show what reaches out of them, but for where the next one lies.
        if let under { for one in under { one.write(pen) } } else if kind == .plain { if let p = prior, p.own.reach.maxY > frame.minY + 0.5 { pen.one { $0.list.fill(.rect(r), .color(Looks.ink(.systemBackground, e.traits))) } } } else if !kind.isBare { pen.one { $0.list.fill(.rect(r), .color(e.told["onGlass"] != nil ? CGColor(gray: e.colorScheme == .dark ? 1 : 0, alpha: 0.066) : Looks.ink(.secondarySystemGroupedBackground, e.traits))) } }
        if isLit {
            // The chosen ones of a table are as bright as what can be touched.
            let faint = mark < 1
            if faint { list.layer(opacity: mark) }
            if kind == .table {
                // Those one under the other have one plate.
                let up: CGFloat = !first && joins(prior) ? 0 : 26, down: CGFloat = !last && joins(next) ? 0 : 26
                pen.one { $0.list.fill(.rounded(r, [up, up, down, down], smooth: true), .color(isChosen ? e.tintInk : Looks.ink(.systemGray4, e.traits))) }
            } else { pen.one { $0.list.fill(.rect(r), .color(Looks.ink(.systemGray4, e.traits))) } }
            if faint { list.restore() }
        }
        // A card shows nothing beyond its edges. Of a table, those columns that it has no room for go on at its sides.
        if kind == .cards || kind == .table { list.save(); list.clip(.rect(kind == .table ? r.insetBy(dx: -kind.side, dy: 0) : r)); own.write(pen); list.restore() } else { own.write(pen) }
        signs(pen)
        let ink = Ink.color(kind == .table && isChosen ? CGColor(gray: 1, alpha: 0.2) : Looks.ink(.separator, e.traits))
        // Between two rows a colour of the one under it counts where the one over it has none.
        let under_ = (dyed.bottom ?? (last ? nil : next?.dyed.top)).flatMap { e.dye(AnyShapeStyle($0)).color }.map { Ink.color($0) } ?? ink
        if lined { for l in lines(r, first: first, last: last) { pen.one { p in p.list.fill(.rect(p.snap(l)), l.minY == r.minY ? ink : under_) } } }
        if round { list.restore() }
    }
    /// Both are chosen, in a table.
    private func joins(_ b: RowBox?) -> Bool { kind == .table && isChosen && b?.isChosen == true }
    private var isVeryFirst: Bool { first && env.told["inStack"] != nil && list?.sections.first?.boxes.first === self }
    /// The lines over and under it, where it lies there. To a test a row that goes back to its place is there already.
    func lines(_ r: CGRect, first: Bool, last: Bool, told: Bool = false) -> [CGRect] {
        var all: [CGRect] = []
        func isAside(_ b: RowBox) -> Bool { b.side.map { !told || $0.aside.to > 0 } ?? false }
        // One that was moved aside has none.
        if isAside(self) { return all }
        func line(_ from: CGFloat, _ to: CGFloat, _ y: CGFloat) { all.append(CGRect(x: from, y: y, width: to - from, height: 1)) }
        if kind == .whole, first, !bare.contains(.top) { line(r.minX, r.maxX, r.minY) }
        // Under a bar a plain list has one over its very first row.
        // `listRowInsets` don't move the end of a line, nor does the handle of a row that can be carried.
        let gap = (kind.side > 0 ? kind.inset : 16) + (self.list?.keeps.trailing ?? 0)
        let end = said(.listRowSeparatorTrailing) ?? (turned ? r.minX + gap : r.maxX - gap)
        if kind == .plain ? isVeryFirst : kind == .table && first && self.list?.isUnderHead(self) == true, !isLit, !bare.contains(.top) { line(turned ? end : text, turned ? text : end, r.minY) }
        // The line goes with what is next to it too.
        let open = next.map { $0.isLit || isAside($0) } ?? false
        if !isLit && !open || !last && joins(next), !bare.contains(.bottom), lit.contains(.bottom) || last || next?.bare.contains(.top) != true {
            if !last || kind.isBare { line(turned ? end : text, turned ? text : end, r.maxY - 1) }
            else if kind == .whole { line(foot && !turned ? text : r.minX, foot && turned ? text : r.maxX, r.maxY - 1) }
        }
        return all
    }
}
