@_spi(Modules) import Foundation
@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// Who does what with the sides of a list's rows (`RowSide`): what the modifiers say of them, and the fingers.

/// What the modifiers say can be done to a row.
@MainActor struct Deeds {
    var swipes: [(edge: HorizontalEdge, full: Bool, view: any View, node: Node, told: ((Bool) -> Void)?)] = [], delete: ((IndexSet) -> Void)?, move: ((IndexSet, Int) -> Void)?, inserts: Inserts?
    private var still = false, stays = false
    mutating func read(_ m: Marked) {
        switch m.name {
        case "swipeActions": if let n = m.node, let v = m.values[2] as? any View { swipes.insert((m.values[0] as! HorizontalEdge, m.values[1] as! Bool, v, n, m.values.count > 3 ? m.values[3] as? (Bool) -> Void : nil), at: 0) }
        case "onDelete": if delete == nil { delete = (m.values[0] as? RowDeed)?.delete }
        case "onMove": if move == nil { move = (m.values[0] as? RowDeed)?.move }
        case "onInsert": if inserts == nil { inserts = m.values[0] as? Inserts }
        case "deleteDisabled": if m.values[0] as? Bool == true { stays = true }
        case "moveDisabled": if m.values[0] as? Bool == true { still = true }
        default: break
        }
    }
    var deletes: Bool { delete != nil && !stays }
    var moves: Bool { move != nil && !still }
    func has(_ e: HorizontalEdge) -> Bool { swipes.contains { $0.edge == e } || e == .trailing && deletes }
}
struct RowDeed: Equatable {
    var delete: ((IndexSet) -> Void)?, move: ((IndexSet, Int) -> Void)?
    /// What they do is asked for when somebody does it.
    static func == (a: RowDeed, b: RowDeed) -> Bool { false }
}
extension Kept: DynamicViewContent where Content: DynamicViewContent { public var data: Content.Data { content.data } }
extension DynamicViewContent {
    public nonisolated func onDelete(perform f: ((IndexSet) -> Void)?) -> some DynamicViewContent { kept("onDelete", RowDeed(delete: f)) }
    public nonisolated func onMove(perform f: ((IndexSet, Int) -> Void)?) -> some DynamicViewContent { kept("onMove", RowDeed(move: f)) }
}
extension View {
    public nonisolated func deleteDisabled(_ b: Bool) -> some View { kept("deleteDisabled", b) }
    public nonisolated func moveDisabled(_ b: Bool) -> some View { kept("moveDisabled", b) }
}

/// The finger that moves rows aside.
final class SidePan: UIPanGestureRecognizer {
    var told: ((SidePan) -> Void)?
    override var holdsBack: Bool { false }
    override var state: State { didSet { if state != .possible, state != .failed { told?(self) } } }
}
/// The sides of a list's rows: one row at a time is open.
@MainActor final class Sides: NSObject, UIGestureRecognizerDelegate {
    private weak var list: ListNode?
    private(set) var all: [RowSide] = []
    let pan = SidePan(target: nil, action: nil)
    /// Fingers that the rows hear nothing of, and the button that one of them is on.
    private var mine: [ObjectIdentifier: (side: RowSide?, button: Int)] = [:]
    init(_ l: ListNode) {
        list = l
        super.init()
        pan.delegate = self
        pan.told = { [weak self] in self?.follow($0) }
        l.scroll?.addGestureRecognizer(pan)
    }
    func side(of row: RowBox) -> RowSide? { all.isEmpty ? nil : all.first { $0.key == row.key } }
    private func row(_ s: RowSide) -> RowBox? { list?.rows.first { $0.key == s.key } }
    private func row(at p: CGPoint) -> RowBox? { list?.rows.first { p.y >= $0.frame.minY && p.y < $0.frame.maxY } }
    private func paints() { list?.scroll?.setNeedsDisplay() }
    /// Those that are closed are gone.
    func settle() {
        let gone = all.filter { !$0.held && $0.aside.to == 0 && $0.aside.rests }
        guard !gone.isEmpty else { return }
        all.removeAll { s in gone.contains { $0 === s } }
        // The one who presses may still be asking its views.
        DispatchQueue.main.async { MainActor.assumeIsolated { gone.forEach { $0.isOpen = false; $0.end() } } }
    }
    func close(but one: RowSide? = nil) { for s in all where s !== one { s.held = false; s.aside.go(0); s.isOpen = false }; paints() }

    func make(_ row: RowBox, _ edge: HorizontalEdge) -> RowSide? {
        var buttons: [RowSide.Button] = [], nodes: [Node] = [], full = true, hard = false
        for s in row.deeds.swipes where s.edge == edge {
            guard let me = s.node as? any Growing else { continue }
            var e = s.node.env
            for name in ["inList", "inForm", "buttonStyle", "foregroundStyle", "labelStyle", "font", "tint"] { e[told: name] = nil }
            let n = me.growOther(nil, s.view, e)
            full = full && s.full
            nodes.append(n)
            func look(_ k: Node, _ name: String?) { // `name`: what the app calls what is around it
                let name = (k as? any Told).flatMap { $0.toldName == "accessibilityIdentifier" ? $0.toldValues.first as? String : nil } ?? name
                guard let p = k as? any Pressed else { return k.kids.forEach { look($0, name) } }
                let says = MenuReader.says(p), tint = p.env.ownTint.flatMap { p.env.dye($0).color }, red = p.role == .destructive
                if buttons.isEmpty { hard = red }
                buttons.append(RowSide.Button(title: says.title, symbol: says.image?.symbolName.map { Symbol.isKnown($0 + ".fill") ? $0 + ".fill" : $0 }, ground: tint ?? Looks.ink(red ? .systemRed : .systemGray3, p.env.traits), name: name, press: { [weak p] in withAnimation(red ? .default : nil) { p?.fire() } }))
            }
            look(n, nil)
        }
        if edge == .trailing, buttons.isEmpty, row.deeds.deletes {
            hard = true
            buttons.append(RowSide.Button(title: String(system: "Delete"), symbol: "trash", ground: Looks.ink(.systemRed, row.env.traits), name: "", press: { [weak row] in row?.delete() }))
        }
        guard !buttons.isEmpty else { nodes.forEach { $0.end() }; return nil }
        let side = RowSide(row.key, right: (edge == .trailing) != row.turned, full: full, buttons) { nodes.forEach { $0.end() } }
        side.isTurned = row.turned
        side.isHard = hard
        let told = row.deeds.swipes.filter { $0.edge == edge }.compactMap(\.told)
        if !told.isEmpty { side.shows = { on in told.forEach { $0(on) } } }
        return side
    }
    /// Opens it by itself, as the sign of an edited row does.
    func open(_ row: RowBox) {
        guard let s = make(row, .trailing) else { return }
        close()
        s.attached = true
        s.aside.go(s.total(row.frame))
        s.aim(row.frame)
        all.append(s)
        s.isOpen = true
        paints()
    }

    // MARK: Fingers

    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let list, let v = list.scroll, g === pan, list.env.isEnabled else { return false }
        let d = pan.whole, at = pan.location(in: v), p = CGPoint(x: at.x - d.x, y: at.y - d.y)
        guard abs(d.x) > abs(d.y), list.host?.drags(hypot(d.x, d.y)) != true, let row = row(at: p) else { return false }
        // One that came to rest since the last picture is gone too.
        for s in all { _ = s.aside.now() }
        settle()
        if let s = side(of: row) { s.from = s.aside.now(); s.held = true; return true }
        guard !list.edits, let s = make(row, (d.x < 0) != row.turned ? .trailing : .leading) else { return false }
        close()
        all.append(s)
        s.isOpen = true
        s.held = true
        return true
    }
    private func follow(_ g: SidePan) {
        guard let s = all.first(where: { $0.held }), let row = row(s), let v = list?.scroll else { return }
        // A closed row leaves out the first points of the finger's way.
        let r = row.frame, way: CGFloat = s.right ? -1 : 1, d = max(0, s.from + g.whole.x * way - (s.from > 0 ? 0 : 25))
        s.finger(at: g.location(in: nil).x, of: v.window?.bounds.width ?? r.width)
        switch g.state {
        case .began, .changed:
            s.attached = false
            s.follow(d, r)
        default:
            let speed = g.velocity(in: v).x * way, all = s.total(r), goes = s.presses(r)
            s.held = false
            if g.state == .ended, goes {
                s.aside.go(r.width + 10, speed: max(0, speed))
                press(s, 0)
            } else { s.aside.go(g.state == .ended && d + speed * 0.1 > all / 2 ? all : 0, speed: speed); s.isOpen = s.aside.to > 0 }
        }
        s.aim(r)
        paints()
    }
    /// One that stays although it was to be deleted is back where it was.
    private func press(_ s: RowSide, _ i: Int) {
        let was = list?.many
        s.buttons[i].press()
        paints()
        list?.host?.settled { [weak self, weak s] in
            guard let self, let s, self.row(s) != nil, self.list?.many == was else { return }
            s.aside.go(0)
            s.isOpen = false
            self.paints()
        }
    }
    /// Whether a finger is here for a side, and not for what is in the rows.
    func takes(_ f: UITouch, _ v: UIView) -> Bool {
        let id = ObjectIdentifier(f), p = f.location(in: v)
        switch f.phase {
        case .began:
            if let s = all.first(where: { $0.aside.to > 0 && !$0.held }), let row = row(s) {
                if row.frame.contains(p), let i = s.button(at: p, row.frame) { mine[id] = (s, i) } else { mine[id] = (nil, 0); close() }
                return true
            }
            guard list?.edits == true, let row = row(at: p), let sign = row.sign, sign.insetBy(dx: -12, dy: -15).contains(p) else { return false }
            mine[id] = (nil, 0)
            open(row)
            return true
        case .ended, .cancelled:
            guard let m = mine.removeValue(forKey: id) else { return false }
            if f.phase == .ended, let s = m.side, let row = row(s), s.button(at: p, row.frame) == m.button { press(s, m.button) }
            return true
        default: return mine[id] != nil
        }
    }
}

// MARK: Edited lists

/// Makes what is around it be edited, and ends that.
nonisolated public struct EditButton: View {
    public nonisolated init() {}
    public var body: some View { EditSwitch() }
}
private struct EditSwitch: Made {
    func made(_ n: Node) -> some View {
        let mode = n.env.editMode, on = mode?.wrappedValue.isEditing == true, sign = on && n.env.told["inBar"] != nil
        Button(role: sign ? .confirm : nil, action: { withAnimation { mode?.wrappedValue = on ? .inactive : .active } }) { if sign { Image(systemName: "checkmark").accessibilityLabel(String(system: "Done")).accessibilityRemoveTraits(.isSelected) } else { Text(on ? String(system: "Done") : String(system: "Edit", as: "button")) } }.kept("edits")
    }
}
// What `onDelete` and `onMove` are answered with.
extension RangeReplaceableCollection {
    public mutating func remove(atOffsets all: IndexSet) { for i in all.reversed() { remove(at: index(startIndex, offsetBy: i)) } }
}
extension MutableCollection {
    /// The place they go to is counted with all of them still where they were.
    public mutating func move(fromOffsets all: IndexSet, toOffset to: Int) {
        var before: [Element] = [], taken: [Element] = [], after: [Element] = [], at = 0, place = startIndex
        for x in self { if all.contains(at) { taken.append(x) } else if at < to { before.append(x) } else { after.append(x) }; at += 1 }
        precondition(to <= at && (all.last ?? -1) < at, "Index out of range")
        for x in before + taken + after { self[place] = x; formIndex(after: &place) }
    }
}
