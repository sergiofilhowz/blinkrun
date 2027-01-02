@_spi(Modules) import QuartzCore
import CoreGraphics

// What fingers do with the rows of a table, or of a collection that looks like one: they move a row aside and press the buttons
// under it, and carry a row to another place.

@MainActor @preconcurrency open class UIContextualAction: NSObject {
    @_foreign public nonisolated enum Style: Int, Sendable { case normal, destructive }
    public typealias Handler = (UIContextualAction, UIView, @escaping (Bool) -> Void) -> Void
    public let style: Style, handler: Handler
    open var title: String?, image: UIImage?, backgroundColor: UIColor!
    public init(style: Style, title: String?, handler: @escaping Handler) { (self.style, self.title, self.handler) = (style, title, handler); super.init(); backgroundColor = style == .destructive ? .systemRed : .systemGray3 }
}
@MainActor @preconcurrency open class UISwipeActionsConfiguration: NSObject {
    public let actions: [UIContextualAction]
    open var performsFirstActionWithFullSwipe = true
    public init(actions: [UIContextualAction]) { self.actions = actions }
}

/// A row as fingers see it.
@MainActor protocol Face: UIView { var isSwiped: Bool { get set }; var isCarried: Bool { get set }; var swipeGround: CGColor? { get }; var rowLine: UIView? { get } }
extension UITableViewCell: Face {}
/// Who has rows that fingers can do something with.
@MainActor protocol Rowed: UIScrollView {
    func rowPath(at p: CGPoint) -> IndexPath?
    func rowFace(_ i: IndexPath) -> (any Face)?
    func rowPath(of v: UIView) -> IndexPath?
    /// What a finger uncovers at an end of it
    func rowActions(_ i: IndexPath, leading: Bool) -> UISwipeActionsConfiguration?
    func rowSwipes(_ i: IndexPath, began: Bool)
    var rowsAreEdited: Bool { get }
    func rowMoves(_ i: IndexPath, at p: CGPoint) -> Bool
    /// Where it may go that is over this place; nil: back to where it was.
    /// Where one that is taken along would go, and what is left of that once the app is asked
    func rowFinds(_ from: IndexPath, over p: CGPoint, now: IndexPath) -> IndexPath
    func rowAsks(_ from: IndexPath, _ goal: IndexPath, now: IndexPath) -> IndexPath
    /// The others make room for it.
    func rowsPart(_ from: IndexPath, to: IndexPath)
    /// It is let go over the last place.
    func rowDrops(_ from: IndexPath, to: IndexPath?)
}

/// Lies over a row that is moved aside, and shows it so, with its buttons.
final class Aside: UIView {
    let side: RowSide, cell: any Face, path: IndexPath
    weak var all: Asides?
    /// Somebody was told that it is open.
    var isTold = false
    private var on: Int?
    init(_ s: RowSide, _ c: any Face, _ i: IndexPath) {
        (side, cell, path) = (s, c, i)
        super.init(frame: c.frame)
        (isOpaque, clipsToBounds) = (false, true)
        (layer.cornerRadius, layer.maskedCorners, layer.cornerCurve) = (c.layer.cornerRadius, c.layer.maskedCorners, c.layer.cornerCurve)
    }
    required init?(coder: NSCoder) { nil }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        side.paint(bounds, ground: cell.swipeGround, into: list, scale: scale, traitCollection) { cell.layer.layoutIfNeeded(); cell.layer.writeOwn(into: list, scale: scale) }
        // Its line goes with it, and isn't round at the end.
        if let l = cell.rowLine { l.layer.away = true; (l as? Hairline)?.write(into: list, CGRect(x: l.frame.minX + (side.right ? -1 : 1) * side.aside.at, y: bounds.maxY - 1 / max(1, scale), width: l.frame.width, height: 1 / max(1, scale))) }
        if !side.held, side.aside.to == 0, side.aside.rests { DispatchQueue.main.async { MainActor.assumeIsolated { self.all?.settle() } } }
    }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { on = t.first.flatMap { side.button(at: $0.location(in: self), bounds) } }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { if let on { if let p = t.first?.location(in: self), side.button(at: p, bounds) == on { all?.press(self, on) } } else { all?.close() }; on = nil }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { on = nil }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) {}
    /// The buttons, for who asks what is on the screen
    var pieces: [NSObject] {
        guard side.aside.to > 0 else { return [] }
        let places = side.places(bounds), words = side.titles(bounds)
        return places.indices.map { i in let b = side.buttons[i]; return AskedPiece(self, .button, b.title, places[i], in: b.title.isEmpty ? [] : [AskedPiece(self, .staticText, b.title, words[i])]) }
    }
}
extension Aside {
    /// The same as a collection has them: each in the room that it was given.
    func tree(in v: UIView) -> NSObject? {
        guard side.aside.to > 0 else { return nil }
        let places = side.places(bounds), words = side.titles(bounds), whole = places.reduce(places[0]) { $0.union($1) }
        let all = CGRect(x: side.right ? whole.minX - 10 : 0, y: 0, width: side.right ? bounds.maxX - whole.minX + 10 : whole.maxX + 10, height: bounds.height)
        let slots = places.indices.map { i in let b = side.buttons[i], r = places[i]; return AskedPiece(self, .other, CGRect(x: r.minX, y: 0, width: r.width, height: bounds.height), in: [AskedPiece(self, .button, b.title, r, in: b.title.isEmpty ? [] : [AskedPiece(self, .staticText, b.title, words[i])])]) }
        return AskedPiece(self, .other, bounds, in: [AskedPiece(self, .other, all, in: [AskedPiece(self, .other, all, in: side.right ? slots.reversed() : slots)])])
    }
}
final class RowPan: UIPanGestureRecognizer {
    var told: ((RowPan) -> Void)?
    override var holdsBack: Bool { false }
    override var state: State { didSet { if state != .possible, state != .failed { told?(self) } } }
}
/// The rows that are moved aside: one at a time is open.
@MainActor final class Asides: NSObject, UIGestureRecognizerDelegate {
    private unowned let table: any Rowed
    private(set) var all: [Aside] = []
    private let pan = RowPan(target: nil, action: nil)
    init(_ t: any Rowed) {
        table = t
        super.init()
        pan.delegate = self
        pan.told = { [weak self] in self?.follow($0) }
        t.addGestureRecognizer(pan)
    }
    var open: Aside? { all.first { $0.side.aside.to > 0 } }
    func aside(of c: UIView) -> Aside? { all.first { $0.cell === c } }
    private func make(_ i: IndexPath, _ cell: any Face, leading: Bool) -> Aside? {
        guard let c = table.rowActions(i, leading: leading), !c.actions.isEmpty else { return nil }
        let t = table.traitCollection, flip = table.effectiveUserInterfaceLayoutDirection == .rightToLeft
        var mine: Aside?
        let buttons = c.actions.map { a in
            RowSide.Button(title: a.title ?? "", symbol: a.image?.symbolName, picture: a.image?.symbolName == nil ? a.image : nil, ground: Looks.ink(a.backgroundColor ?? .systemGray3, t), press: { [weak self] in
                a.handler(a, mine ?? cell) { _ in DispatchQueue.main.async { MainActor.assumeIsolated { if let one = mine { self?.shut(one) } } } }
            })
        }
        let side = RowSide(ObjectIdentifier(cell), right: leading == flip, full: c.performsFirstActionWithFullSwipe, buttons) { mine = nil }
        (side.isOfTable, side.isTurned) = (true, flip)
        side.isHard = c.actions.first?.style == .destructive
        let one = Aside(side, cell, i)
        one.all = self
        mine = one
        (cell.superview ?? table).insertSubview(one, aboveSubview: cell)
        cell.isSwiped = true
        cell.layer.away = true
        all.append(one)
        close(but: one)
        tell(one, true)
        return one
    }
    /// Opens the one at the end by itself, as the sign of an edited row does.
    func reveal(_ i: IndexPath) {
        guard let cell = table.rowFace(i) else { return }
        close()
        settle()
        guard let one = make(i, cell, leading: false) else { return }
        one.side.attached = true
        one.side.aside.go(one.side.total(one.bounds))
        one.side.aim(one.bounds)
        one.setNeedsDisplay()
    }
    private func tell(_ one: Aside, _ began: Bool) { if one.isTold != began { one.isTold = began; table.rowSwipes(table.rowPath(of: one.cell) ?? one.path, began: began) } }
    func shut(_ one: Aside) { tell(one, false); one.side.held = false; one.side.aside.go(0); one.side.aim(one.bounds); one.setNeedsDisplay() }
    func close(but keep: Aside? = nil) { for one in all where one !== keep { shut(one) } }
    /// Those that are closed are gone.
    func settle() { for one in all where !one.side.held && one.side.aside.to == 0 && one.side.aside.rests { end(one) } }
    private func end(_ one: Aside) {
        all.removeAll { $0 === one }
        one.removeFromSuperview()
        one.cell.layer.away = false
        one.cell.rowLine?.layer.away = false
        one.cell.isSwiped = false
        tell(one, false)
        one.side.end()
    }
    /// The row is used for something else.
    func drop(_ c: UIView) { if let one = aside(of: c) { end(one) } }
    func press(_ one: Aside, _ i: Int) { one.side.buttons[i].press(); one.setNeedsDisplay() }

    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        let d = pan.whole, at = pan.location(in: table), p = CGPoint(x: at.x - d.x, y: at.y - d.y)
        guard abs(d.x) > abs(d.y), let i = table.rowPath(at: p), let cell = table.rowFace(i) else { return false }
        for one in all { _ = one.side.aside.now() }
        settle()
        if let one = aside(of: cell) { one.side.from = one.side.aside.now(); one.side.held = true; tell(one, true); return true }
        let flip = table.effectiveUserInterfaceLayoutDirection == .rightToLeft
        guard !table.rowsAreEdited, let one = make(i, cell, leading: (d.x > 0) != flip) else { return false }
        one.side.held = true
        return true
    }
    private func follow(_ g: RowPan) {
        guard let one = all.first(where: { $0.side.held }) else { return }
        // A closed row leaves out the first points of the finger's way.
        let s = one.side, r = one.bounds, way: CGFloat = s.right ? -1 : 1, d = max(0, s.from + g.whole.x * way - (s.from > 0 ? 0 : 25))
        s.finger(at: g.location(in: nil).x, of: table.window?.bounds.width ?? r.width)
        switch g.state {
        case .began, .changed:
            s.attached = false
            s.aside.put(d)
        default:
            let speed = g.velocity(in: table).x * way, all = s.total(r), goes = s.presses(r)
            s.held = false
            if g.state == .ended, goes { s.aside.go(r.width + 10, speed: max(0, speed)); press(one, 0) }
            else { let stays = g.state == .ended && d + speed * 0.1 > all / 2; s.aside.go(stays ? all : 0, speed: speed); if !stays { tell(one, false) } }
        }
        s.aim(r)
        one.setNeedsDisplay()
    }
}

final class RowGrip: UILongPressGestureRecognizer {
    var told: ((RowGrip) -> Void)?
    override var state: State { didSet { if state != .possible, state != .failed { told?(self) } } }
}
/// A row on its way to another place, held by its handle.
@MainActor final class Carrier: NSObject, UIGestureRecognizerDelegate {
    private unowned let table: any Rowed
    private let grip = RowGrip(target: nil, action: nil)
    private(set) var from: IndexPath?, to = IndexPath(row: 0, section: 0)
    private var cell: (any Face)?, hold: CGFloat = 0, finger: CGFloat = 0, beats: Timer?, beaten = 0.0
    init(_ t: any Rowed) {
        table = t
        super.init()
        grip.minimumPressDuration = 0
        grip.delegate = self
        grip.told = { [weak self] in self?.follow($0) }
        t.addGestureRecognizer(grip)
    }
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        let p = g.location(in: table)
        return from == nil && table.rowPath(at: p).map { table.rowMoves($0, at: p) } == true
    }
    private func follow(_ g: RowGrip) {
        let p = g.location(in: table)
        finger = p.y - table.contentOffset.y
        switch g.state {
        case .began:
            guard let i = table.rowPath(at: p), let c = table.rowFace(i) else { return }
            take(i, c, at: p.y)
        case .changed: move(); hurry()
        default: drop(g.state == .ended)
        }
    }
    private func take(_ i: IndexPath, _ c: any Face, at y: CGFloat) {
        (from, to, cell, hold) = (i, i, c, y - c.frame.minY)
        c.superview?.bringSubviewToFront(c)
        c.isCarried = true
        (c.layer.shadowOffset, c.layer.shadowRadius, c.layer.shadowColor) = (CGSize(width: 0, height: 2), 10, CGColor(gray: 0, alpha: 1))
        UIView.animate(withDuration: 0.2) { c.layer.shadowOpacity = 0.15 }
    }
    /// It goes with the finger, and belongs to the place that its middle is over.
    private func move() {
        guard let from, let cell else { return }
        cell.frame.origin.y = finger + table.contentOffset.y - hold
        let found = table.rowFinds(from, over: CGPoint(x: cell.frame.midX, y: cell.frame.midY), now: to), goal = found == to ? to : table.rowAsks(from, found, now: to)
        guard goal != to else { return }
        to = goal
        table.rowsPart(from, to: goal)
    }
    private func drop(_ stays: Bool) {
        beats?.invalidate(); beats = nil
        guard let from, let cell else { return }
        let goal = stays ? to : nil
        (self.from, self.cell) = (nil, nil)
        table.rowDrops(from, to: goal)
        UIView.animate(withDuration: 0.2, animations: { cell.layer.shadowOpacity = 0 }) { _ in cell.isCarried = false }
    }
    /// Near an end of what is seen the rows go by, the faster the nearer.
    private var rush: CGFloat {
        let i = table.adjustedContentInset, top = i.top + 68 - finger, bottom = finger - (table.bounds.height - i.bottom - 68)
        func speed(_ d: CGFloat) -> CGFloat { let k = min(1, 12 * d / table.bounds.height); return 1200 * k * k }
        return bottom > 0 ? speed(bottom) : top > 0 ? -speed(top) : 0
    }
    private func hurry() {
        guard rush != 0 else { beats?.invalidate(); beats = nil; return }
        guard beats == nil else { return }
        beaten = Frame.time
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] t in MainActor.assumeIsolated { if let self, self.beats === t { self.beat() } else { t.invalidate() } } }
        beats = t
        RunLoop.main.add(t, forMode: .common)
    }
    private func beat() {
        let now = Frame.time, by = rush * CGFloat(max(0, min(0.1, now - beaten))), e = table.ends.y
        beaten = now
        let y = max(e.lowerBound, min(e.upperBound, table.contentOffset.y + by))
        guard by != 0, y != table.contentOffset.y else { return hurry() }
        table.contentOffset.y = y
        table.layoutIfNeeded()
        move()
    }
}
