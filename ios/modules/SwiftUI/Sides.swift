@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// What a row of a list has at its sides: the buttons that a swipe uncovers and, while the list is edited, the sign that takes the
// row away and the handle that moves it. Measured on Apple's simulator (iOS 27.2).

/// A number on its way to another, by the spring that rows move by. It may be sent elsewhere at any moment, and keeps its speed.
struct Chase {
    private let k: CGFloat
    private(set) var at: CGFloat, to: CGFloat
    private var speed: CGFloat = 0, time = 0.0
    init(_ v: CGFloat, _ k: CGFloat = 12.566) { (at, to, self.k) = (v, v, k) }
    /// There at once: a finger has it.
    mutating func put(_ v: CGFloat) { (at, to, speed) = (v, v, 0) }
    mutating func go(_ v: CGFloat, speed s: CGFloat? = nil) { _ = now(); to = v; if let s { speed = s } }
    var rests: Bool { at == to && speed == 0 }
    mutating func now() -> CGFloat {
        let t = Frame.time, dt = CGFloat(max(0, t - time))
        time = t
        guard !rests else { return at }
        let off = at - to, push = speed + k * off, left = exp(-k * dt)
        (at, speed) = (to + (off + push * dt) * left, (speed - k * push * dt) * left)
        if abs(at - to) < 0.002, abs(speed) < 0.05 { (at, speed) = (to, 0) } else { Frame.moves = true }
        return at
    }
}

/// What the modifiers say can be done to a row.
@MainActor struct Deeds {
    var swipes: [(edge: HorizontalEdge, full: Bool, view: any View, node: Node)] = [], delete: ((IndexSet) -> Void)?, move: ((IndexSet, Int) -> Void)?
    private var still = false, stays = false
    mutating func read(_ m: Marked) {
        switch m.name {
        case "swipeActions": if let n = m.node, let v = m.values[2] as? any View { swipes.insert((m.values[0] as! HorizontalEdge, m.values[1] as! Bool, v, n), at: 0) }
        case "onDelete": if delete == nil { delete = (m.values[0] as? RowDeed)?.delete }
        case "onMove": if move == nil { move = (m.values[0] as? RowDeed)?.move }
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

/// The buttons at one end of a row that is moved aside.
@MainActor final class RowSide {
    struct Button { let title: String, symbol: String?, ground: CGColor, press: () -> Void }
    static let font = UIFont.systemFont(ofSize: 13)
    let key: ObjectIdentifier, right: Bool, full: Bool, buttons: [Button]
    /// The views that the buttons are of, for as long as somebody may press one.
    private let nodes: [Node]
    /// How far the row is aside; how much it looks like one that is; whether the first button is about to be pressed by the swipe alone.
    var aside = Chase(0), loose = Chase(0), loud = Chase(0)
    private var sizes: [Chase], shares: [Chase]
    var held = false, from: CGFloat = 0
    /// The buttons come out from under the row, and not by themselves.
    var attached = false
    init(_ key: ObjectIdentifier, right: Bool, full: Bool, _ b: [Button], _ n: [Node]) {
        (self.key, self.right, self.full, buttons, nodes) = (key, right, full, b, n)
        sizes = b.map { _ in Chase(0) }
        shares = b.map { _ in Chase(1) }
        loose.go(1)
    }
    func end() { nodes.forEach { $0.end() } }

    /// All have a picture and a title.
    private var isFull: Bool { buttons.allSatisfy { $0.symbol != nil && !$0.title.isEmpty } }
    /// In a row with some room, the title stands under the picture then.
    private func isTall(_ r: CGRect) -> Bool { r.height > 60 && isFull }
    /// How wide all are then, by the longest title.
    private var broad: CGFloat { buttons.reduce(60) { max($0, words($1).1.size.width) } }
    private func words(_ b: Button) -> (NSAttributedString, TextLines) { let s = NSAttributedString(string: b.title, attributes: [.font: Self.font]); return (s, s.lines(font: Self.font)) }
    private static let look = Symbol.Look(size: 13), large = Symbol.Look(size: 17.5, weight: 0.23)
    private func width(_ b: Button, _ r: CGRect) -> CGFloat {
        if isTall(r) { return broad }
        if b.title.isEmpty { return 60 }
        let w = words(b).1.size.width, p = b.symbol.map { Symbol($0).size(Self.look).width } ?? 0
        return max(44, (isFull ? 28.333 : 24) + w + p + (p > 0 ? 5 : 0))
    }
    /// How far aside the row is when it stays open.
    func total(_ r: CGRect) -> CGFloat { buttons.reduce(10.333) { $0 + width($1, r) + 10 } }
    /// From here on, letting go presses the first.
    func far(_ r: CGRect) -> CGFloat { max(total(r) + 50, r.width * 0.9) }

    var closes: Bool { !held && aside.to == 0 }
    /// Says where all of it goes, once the row does.
    func aim(_ r: CGRect) {
        let d = aside.to, all = total(r)
        var near: CGFloat = 10.333
        for (i, b) in buttons.enumerated() {
            let w = width(b, r), room = (d - near - 30) / (w - 20)
            near += w + 10
            // Held, each grows once the row makes room for it, and isn't seen before it is a third as large as it gets.
            sizes[i].go(held ? room < 0.333 ? 0 : min(1, room) : d > 0 ? 1 : 0)
            // While the first stretches, the others are paler.
            shares[i].go(i > 0 && d > all + 0.5 ? 0.67 - 0.41 * min(1, (d - all) / (r.width - all)) : 1)
        }
        loud.go(full && d >= far(r) ? 1 : 0)
    }

    /// Where the buttons are, the first at the edge.
    func places(_ r: CGRect) -> [CGRect] {
        let all = total(r), d = aside.at, more = max(0, d - all)
        var x: CGFloat = 10.333, out: [CGRect] = []
        for (i, b) in buttons.enumerated() {
            let w = width(b, r) + (i == 0 ? more : 0), at = x + (attached ? min(0, d - all) : 0)
            out.append(CGRect(x: right ? r.maxX - at - w : r.minX + at, y: r.minY + 4, width: w, height: r.height - 8))
            x += w + 10
        }
        return out
    }
    func button(at p: CGPoint, _ r: CGRect) -> Int? { places(r).firstIndex { $0.insetBy(dx: -5, dy: -4).contains(p) } }

    /// The row, moved aside, and the buttons.
    func paint(_ r: CGRect, ground: CGColor?, dark: Bool, _ pen: Pen, _ e: EnvironmentValues, _ body: (Pen) -> Void) {
        let d = aside.now(), q = min(1, loose.now(), held || d >= total(r) ? 1 : d / 40), list = pen.list, far = loud.now(), all = total(r)
        for (i, place) in places(r).enumerated() {
            let b = buttons[i], tall = isTall(r)
            // Held, each grows once the row makes room for it; by itself, all of them with the row.
            // On its way back it takes them along.
            let part = attached ? 1 : closes ? min(sizes[i].now(), d / all) : sizes[i].now(), share = attached ? max(0, min(1, d / all)) : part
            guard part > 0.01 else { continue }
            let middle = CGPoint(x: place.midX, y: place.midY)
            list.layer(opacity: share * (i > 0 ? shares[i].now() : 1))
            list.transform(CGAffineTransform(a: part, b: 0, c: 0, d: part, tx: middle.x * (1 - part), ty: middle.y * (1 - part)))
            let (s, l) = words(b), high = (broad / 1.5).rounded(.down), look = tall || b.title.isEmpty ? Self.large : Self.look
            // Both together are in the middle of the row.
            let plate = tall ? CGRect(x: place.minX, y: place.midY - (high + 4.333 + l.size.height) / 2, width: place.width, height: high) : place, round = isFull ? plate.height / 2 : min(16, plate.height / 2)
            list.fill(tall ? Looks.capsule(pen.snap(plate)) : .rounded(pen.snap(plate), [round, round, round, round], smooth: true), .color(b.ground))
            let symbol = b.symbol.map { Symbol($0) }, size = symbol?.size(look) ?? .zero, white = CGColor(gray: 1, alpha: 1)
            if tall {
                if let symbol { symbol.write(into: list, in: CGRect(origin: CGPoint(x: pen.snap(plate.midX - size.width / 2), y: pen.snap(plate.midY - size.height / 2 - 0.667)), size: size), look: look, .color(white)) }
                s.write(l, at: CGPoint(x: plate.midX - l.size.width / 2, y: plate.maxY + 3.667), font: Self.font, color: Looks.ink(.secondaryLabel, e.traits), into: list)
            } else {
                let w = size.width + (b.title.isEmpty ? 0 : l.size.width + (symbol == nil ? 0 : 5)), mid = place.midX - w / 2, end = right ? place.minX + 16 : place.maxX - 16 - w
                var x = i == 0 ? mid + (end - mid) * far : mid
                if let symbol { symbol.write(into: list, in: CGRect(origin: CGPoint(x: pen.snap(x), y: pen.snap(place.midY - size.height / 2 - 0.667)), size: size), look: look, .color(white)); x += size.width + 5 }
                s.write(l, at: CGPoint(x: x, y: place.midY - l.size.height / 2 - 0.667), font: Self.font, color: white, into: list)
            }
            list.restore()
        }
        // The end that comes off the edge is round.
        let n = min(26, r.height / 2) * q, own = r.offsetBy(dx: right ? -d : d, dy: 0), ends: [CGFloat] = right ? [0, n, n, 0] : [n, 0, 0, n]
        list.save()
        list.clip(.rounded(pen.snap(own), ends, smooth: true))
        if let ground { list.fill(.rect(pen.snap(own)), .color(ground)) }
        list.fill(.rect(pen.snap(own)), .color(dark ? CGColor(srgbRed: 44 / 255, green: 44 / 255, blue: 46 / 255, alpha: q) : CGColor(srgbRed: 229 / 255, green: 229 / 255, blue: 234 / 255, alpha: q)))
        list.transform(CGAffineTransform(translationX: right ? -d : d, y: 0))
        body(pen)
        list.restore()
    }
}

/// The finger that moves rows aside.
final class SidePan: UIPanGestureRecognizer {
    var told: ((SidePan) -> Void)?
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
        DispatchQueue.main.async { MainActor.assumeIsolated { gone.forEach { $0.end() } } }
    }
    func close(but one: RowSide? = nil) { for s in all where s !== one { s.held = false; s.aside.go(0) }; paints() }

    func make(_ row: RowBox, _ edge: HorizontalEdge) -> RowSide? {
        var buttons: [RowSide.Button] = [], nodes: [Node] = [], full = true
        for s in row.deeds.swipes where s.edge == edge {
            guard let me = s.node as? any Growing else { continue }
            var e = s.node.env
            for name in ["inList", "buttonStyle", "foregroundStyle", "labelStyle", "font", "tint"] { e[told: name] = nil }
            let n = me.growOther(nil, s.view, e)
            full = full && s.full
            nodes.append(n)
            n.each { k in
                guard let p = k as? any Pressed else { return }
                let says = MenuReader.says(p), tint = p.env.ownTint.flatMap { p.env.dye($0).color }, red = p.role == .destructive
                buttons.append(RowSide.Button(title: says.title, symbol: says.image?.symbolName.map { Symbol.isKnown($0 + ".fill") ? $0 + ".fill" : $0 }, ground: tint ?? Looks.ink(red ? .systemRed : .systemGray3, p.env.traits), press: { [weak p] in withAnimation(red ? .default : nil) { p?.fire() } }))
            }
        }
        if edge == .trailing, buttons.isEmpty, row.deeds.deletes {
            buttons.append(RowSide.Button(title: "Delete", symbol: "trash", ground: Looks.ink(.systemRed, row.env.traits), press: { [weak row] in row?.delete() }))
        }
        guard !buttons.isEmpty else { nodes.forEach { $0.end() }; return nil }
        return RowSide(row.key, right: (edge == .trailing) != row.turned, full: full, buttons, nodes)
    }
    /// Opens it by itself, as the sign of an edited row does.
    func open(_ row: RowBox) {
        guard let s = make(row, .trailing) else { return }
        close()
        s.attached = true
        s.aside.go(s.total(row.frame))
        s.aim(row.frame)
        all.append(s)
        paints()
    }

    // MARK: Fingers

    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let list, let v = list.scroll, g === pan, list.env.isEnabled else { return false }
        let d = pan.translation(in: v), at = pan.location(in: v), p = CGPoint(x: at.x - d.x, y: at.y - d.y)
        guard abs(d.x) > abs(d.y), list.host?.drags(hypot(d.x, d.y)) != true, let row = row(at: p) else { return false }
        // One that came to rest since the last picture is gone too.
        for s in all { _ = s.aside.now() }
        settle()
        if let s = side(of: row) { s.from = s.aside.now(); s.held = true; return true }
        guard !list.edits, let s = make(row, (d.x < 0) != row.turned ? .trailing : .leading) else { return false }
        close()
        all.append(s)
        s.held = true
        return true
    }
    private func follow(_ g: SidePan) {
        guard let s = all.first(where: { $0.held }), let row = row(s), let v = list?.scroll else { return }
        // A closed row leaves out the first points of the finger's way.
        let r = row.frame, way: CGFloat = s.right ? -1 : 1, d = max(0, s.from + g.translation(in: v).x * way - (s.from > 0 ? 0 : 25))
        switch g.state {
        case .began, .changed:
            s.attached = false
            s.aside.put(d)
        default:
            let speed = g.velocity(in: v).x * way, all = s.total(r)
            s.held = false
            if g.state == .ended, s.full, d >= s.far(r) {
                s.aside.go(r.width + 10, speed: max(0, speed))
                press(s, 0)
            } else { s.aside.go(g.state == .ended && d + speed * 0.1 > all / 2 ? all : 0, speed: speed) }
        }
        s.aim(r)
        paints()
    }
    /// One that stays although it was to be deleted is back where it was.
    private func press(_ s: RowSide, _ i: Int) {
        let was = list?.rows.count
        s.buttons[i].press()
        paints()
        list?.host?.settled { [weak self, weak s] in
            guard let self, let s, self.row(s) != nil, self.list?.rows.count == was else { return }
            s.aside.go(0)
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
public struct EditButton: View {
    public nonisolated init() {}
    public var body: some View { EditSwitch() }
}
private struct EditSwitch: Made {
    func made(_ n: Node) -> some View {
        let mode = n.env.editMode, on = mode?.wrappedValue.isEditing == true, sign = on && n.env.told["inBar"] != nil
        Button(role: sign ? .confirm : nil, action: { withAnimation { mode?.wrappedValue = on ? .inactive : .active } }) { if sign { Image(systemName: "checkmark").accessibilityLabel("Done") } else { Text(on ? "Done" : "Edit") } }
    }
}
extension Looks {
    /// Red and round, with a line across: takes a row away.
    static func minus(into list: DisplayList, at p: CGPoint, _ t: UITraitCollection) {
        list.fill(.path(CGPath(ellipseIn: CGRect(x: p.x - 10.833, y: p.y - 10.833, width: 21.667, height: 21.667), transform: nil)), .color(ink(.systemRed, t)))
        list.fill(capsule(CGRect(x: p.x - 5.5, y: p.y - 0.833, width: 11, height: 1.667)), .color(CGColor(gray: 1, alpha: 1)))
    }
    /// Three lines, to hold a row by.
    static func handle(into list: DisplayList, at p: CGPoint, _ t: UITraitCollection) {
        for i in -1...1 { list.fill(.rect(CGRect(x: p.x - 10.667, y: p.y + CGFloat(i) * 4.667 - 0.667, width: 21.333, height: 1.333)), .color(ink(.tertiaryLabel, t))) }
    }
}

// What `onDelete` and `onMove` are answered with.
extension RangeReplaceableCollection where Self: MutableCollection, Index == Int {
    public mutating func remove(atOffsets all: IndexSet) { for i in all.reversed() { remove(at: index(startIndex, offsetBy: i)) } }
}
extension MutableCollection where Self: RangeReplaceableCollection, Index == Int {
    /// The place they go to is counted with all of them still where they were.
    public mutating func move(fromOffsets all: IndexSet, toOffset to: Int) {
        let taken = all.map { self[startIndex + $0] }, before = all.filter { $0 < to }.count
        for i in all.reversed() { remove(at: startIndex + i) }
        insert(contentsOf: taken, at: startIndex + to - before)
    }
}
