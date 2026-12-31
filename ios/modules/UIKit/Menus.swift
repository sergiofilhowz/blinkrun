@_spi(Modules) import QuartzCore
import CoreGraphics

// Menus: out of a button, after a long press on something, and the one of a selection, whose parts are next to one another.
// Each is over all else in its window, and there is no more than one.

@_spi(Modules) @MainActor public enum Menus {
    /// The one that is open.
    static weak var now: MenuStage?
    /// Whether a menu is open.
    public static var isOpen: Bool { now != nil }
    /// Opens a menu at a part of a view. What was held stays in the light, drawn by `lift` in the view's own places, and the rest of the
    /// screen gets darker. The rows of a menu that opens upwards begin at the bottom, unless their order is `fixed`.
    public static func open(_ m: UIMenu, at r: CGRect, of v: UIView, by who: AnyObject? = nil, fixed: Bool = false, margin: CGFloat = 16, lift: ((DisplayList, CGFloat) -> Void)? = nil, gone: (() -> Void)? = nil) {
        guard let w = v.window else { gone?(); return }
        close()
        let s = MenuStage(m, v.convert(r, to: w), in: w)
        if let lift { let zero = v.convert(CGPoint.zero, to: w); s.lift = { list, scale in list.save(); list.transform(CGAffineTransform(translationX: zero.x, y: zero.y)); lift(list, scale); list.restore() } }
        // What it came out of isn't seen until it is gone.
        let away = lift == nil && who === v ? v.layer : nil
        away?.away = true
        (s.who, s.gone, s.fixed, s.margin) = (who, { away?.away = false; gone?() }, fixed, margin)
        now = s
        w.addSubview(s)
        s.layoutIfNeeded()
    }
    /// The menu of a selection: a row over the point, or under it where there is no room.
    static func words(_ m: UIMenu, at r: CGRect, of v: UIView, by who: AnyObject?, gone: (() -> Void)? = nil) {
        guard let w = v.window else { gone?(); return }
        close()
        let s = MenuStage(m, v.convert(r, to: w), in: w, inRow: true)
        (s.who, s.gone) = (who, gone)
        now = s
        w.addSubview(s)
        s.layoutIfNeeded()
    }
    public static func close() { guard let s = now else { return }; now = nil; s.removeFromSuperview(); let f = s.gone; s.gone = nil; f?() }
}

final class MenuStage: UIView {
    /// What it comes from, in the window.
    private let from: CGRect
    private var panels: [MenuPanel] = [], cells: MenuCells?
    var lift: ((DisplayList, CGFloat) -> Void)? { didSet { setNeedsDisplay(); setNeedsLayout() } }
    var gone: (() -> Void)?
    weak var who: AnyObject?
    var fixed = false, margin: CGFloat = 16
    /// How far what was held had to move for the menu to have room.
    private var moved: CGFloat = 0
    init(_ m: UIMenu, _ from: CGRect, in w: UIWindow, inRow: Bool = false) {
        self.from = from
        super.init(frame: w.bounds)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        if inRow { let c = MenuCells(m, self); cells = c; addSubview(c) } else { add(MenuPanel(m, self)) }
    }
    required init?(coder: NSCoder) { unready() }
    private func add(_ p: MenuPanel) { panels.append(p); addSubview(p); setNeedsLayout() }
    override func layoutSubviews() { super.layoutSubviews(); place() }
    override func keyboardMoved() { super.keyboardMoved(); setNeedsLayout() }

    /// What was held is a little larger than it was: ten points, or a part of its size if that is less.
    private var raised: CGRect {
        let k = 1 + min(0.15, 10 / max(1, from.width)), w = (from.width * k * 3).rounded(.up) / 3, h = (from.height * k * 3).rounded(.up) / 3
        return CGRect(x: ((from.midX - w / 2) * 3).rounded() / 3, y: ((from.midY - h / 2) * 3).rounded() / 3, width: w, height: h)
    }
    private func place() {
        let safe = window?.safeAreaInsets ?? .zero, all = CGRect(x: 0, y: safe.top, width: bounds.width, height: min(bounds.maxY - safe.bottom, Keyboard.top(in: window)) - safe.top)
        if let cells { return cells.place(from, in: all) }
        guard let first = panels.first else { return }
        let x = max(from.minX == 16 && from.minY == safe.top ? 43 / 3 : margin, min(bounds.width - margin - MenuPanel.wide, from.midX - MenuPanel.wide / 2)), high = min(first.high, all.height, MenuPanel.most)
        moved = 0
        var up = false
        var y = from.minY
        if lift != nil {
            y = raised.maxY + 16
            if y + high > all.maxY {
                if raised.minY - 16 - high >= all.minY { y = raised.minY - 16 - high; up = true } else { moved = all.maxY - high - y; y += moved }
            }
        } else if y + high > all.maxY { up = true; y = max(all.minY, min(from.maxY, all.maxY) - high) }
        first.turned = up && !fixed
        let last = panels.last!
        first.put(CGRect(x: x, y: y, width: MenuPanel.wide, height: high), under: panels.count > 1)
        // One inside another opens over the row that leads to it, and those below get smaller.
        for i in 1..<max(1, panels.count) {
            let p = panels[i], over = panels[i - 1], row = over.opened.map { over.place(of: $0) } ?? over.frame, h = min(p.high, all.height, MenuPanel.most)
            let at = max(all.minY, min(all.maxY - h, row.midY - MenuPanel.edge - MenuRow.high / 2 - 5 / 3))
            p.put(CGRect(x: x + 1 / 3, y: at, width: MenuPanel.wide, height: h), under: p !== last)
        }
        setNeedsDisplay()
    }
    func open(_ m: UIMenu, from row: MenuRow) { panels.last?.opened = row; add(MenuPanel(m, self, inside: true)) }
    func back() { guard panels.count > 1 else { return Menus.close() }; panels.removeLast().removeFromSuperview(); panels.last?.opened = nil; setNeedsLayout() }
    /// What was chosen happens once the menu is gone.
    func choose(_ e: UIMenuElement, _ row: MenuRow?) {
        if let m = e as? UIMenu, let row { return open(m, from: row) }
        let stays = (e as? UIAction)?.attributes.contains(.keepsMenuPresented) == true, who = who
        if !stays { Menus.close() }
        if let a = e as? UIAction { a.from = who; a.handler(a) }
        if let c = e as? UICommand, let action = c.action { UIApplication.shared.sendAction(action, to: nil, from: c, for: nil) }
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let lift else { return }
        list.fill(.rect(bounds), .color(CGColor(gray: 0, alpha: traitCollection.userInterfaceStyle == .dark ? 0.48 : 0.2)))
        let r = raised.offsetBy(dx: 0, dy: moved), shape = Outline.rounded(r, 14, smooth: true), k = r.width / max(1, from.width)
        list.shadow(shape, .zero, sigma: 20, CGColor(gray: 0, alpha: 0.3), hollow: true)
        list.save()
        list.clip(shape)
        list.transform(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: r.midX - from.midX * k, ty: r.midY - from.midY * k))
        lift(list, scale)
        list.restore()
    }
    /// A tap next to all of them sends them away; one on a menu that another covers leads back to it.
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) {
        guard let p = t.first?.location(in: self) else { return }
        if panels.count > 1, panels.dropLast().contains(where: { $0.frame.contains(p) }) { back() } else if panels.last?.frame.contains(p) != true, cells?.frame.contains(p) != true { Menus.close() }
    }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        // The menu of a selection takes no more than its own place: any other finger goes on to where it is, and the menu goes.
        if let cells { return cells.frame.contains(p) ? super.hitTest(p, with: event) : { Menus.close(); return nil }() }
        if let last = panels.last, last.frame.contains(p) { return super.hitTest(p, with: event) }
        return bounds.contains(p) ? self : nil
    }
}

/// One menu: rows on a plate of glass.
final class MenuPanel: UIView {
    static let wide: CGFloat = 250, most: CGFloat = 520, edge: CGFloat = 10, under: CGFloat = 0.972
    private enum Part { case row(UIMenuElement), title(String, top: Bool), line, cells([UIMenuElement]), head(String) }
    private unowned let stage: MenuStage
    private let room = UIScrollView(), marked: Bool
    private var parts: [(part: Part, view: UIView?, high: CGFloat)] = [], isUnder = false
    /// The row that leads to the menu over this one.
    weak var opened: MenuRow?
    let high: CGFloat
    /// Over what it comes from, its rows go up from there: the first is the nearest.
    var turned = false { didSet { if oldValue != turned { setNeedsLayout() } } }
    init(_ m: UIMenu, _ s: MenuStage, inside: Bool = false) {
        stage = s
        var all: [Part] = []
        func line() { if let last = all.last { if case .line = last { return }; all.append(.line) } }
        func gather(_ m: UIMenu) {
            for e in m.children {
                guard let one = e as? UIMenu, one.options.contains(.displayInline) else { if !e.isGone { all.append(.row(e)) }; continue }
                if one.children.allSatisfy(\.isGone) { continue }
                line()
                if !one.title.isEmpty { all.append(.title(one.title, top: false)) }
                if one.preferredElementSize == .small || one.preferredElementSize == .medium { all.append(.cells(one.children.filter { !$0.isGone })) } else { gather(one) }
                line()
            }
        }
        if inside { all = [.head(m.title), .line] } else if !m.title.isEmpty { all = [.title(m.title, top: true)] }
        gather(m)
        if case .line? = all.last { all.removeLast() }
        marked = all.contains { if case .row(let e) = $0 { return e.isOn }; return false }
        var y = 2 * Self.edge, isHead = false
        for p in all {
            let v: UIView?, h: CGFloat
            switch p {
            case .row(let e): let r = MenuRow(e, s, marked: marked); (v, h) = (r, r.fit(Self.wide))
            case .head(let t): let r = MenuRow(head: t, s); (v, h) = (r, r.fit(Self.wide))
            case .title(let t, let top): let l = MenuTitle(t, top: top, left: marked ? 43 : 28); (v, h) = (l, l.fit(Self.wide))
            case .cells(let all): (v, h) = (MenuTiles(all, s), 57)
            case .line: (v, h) = (nil, isHead ? 20 : 21)
            }
            if case .head = p { isHead = true } else { isHead = false }
            parts.append((p, v, h))
            y += h
        }
        high = y
        super.init(frame: .zero)
        room.showsVerticalScrollIndicator = false
        room.layer.masksToBounds = true
        addSubview(room)
        for p in parts { if let v = p.view { room.addSubview(v) } }
    }
    required init?(coder: NSCoder) { unready() }
    /// Puts it there; one that another covers is a little smaller, and pale.
    func put(_ r: CGRect, under: Bool) {
        let k = under ? Self.under : 1
        frame = CGRect(x: r.midX - r.width * k / 2, y: r.minY, width: r.width * k, height: r.height * k)
        isUnder = under
        room.transform = .identity
        room.frame = CGRect(origin: .zero, size: r.size)
        room.transform = CGAffineTransform(scaleX: k, y: k)
        room.center = CGPoint(x: bounds.midX, y: bounds.midY)
        room.alpha = under ? 0.5 : 1
        (room.layer.cornerRadius, room.layer.cornerCurve) = (min(34, r.height / 2), .continuous)
        room.isScrollEnabled = high > r.height + 0.5
        room.contentSize = CGSize(width: r.width, height: high)
        var y = Self.edge
        lines = []
        for p in turned ? parts.reversed() : parts {
            if let v = p.view { v.frame = CGRect(x: 0, y: y, width: r.width, height: p.high) } else { lines.append(y + 10) }
            y += p.high
        }
        setNeedsDisplay()
    }
    private var lines: [CGFloat] = []
    /// Where a row is on the stage, when nothing covers it.
    func place(of row: MenuRow) -> CGRect { stage.convert(row.bounds, from: row) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let dark = traitCollection.userInterfaceStyle == .dark, r = min(34, bounds.height / 2)
        Looks.glass(into: list, .rounded(bounds, r, smooth: true), as: .menu, dark: dark)
        guard !lines.isEmpty else { return }
        let k = isUnder ? Self.under : 1, ink = CGColor(gray: dark ? 1 : 0, alpha: 0.08 * (isUnder ? 0.5 : 1))
        list.save()
        list.clip(.rounded(bounds, r, smooth: true))
        list.transform(CGAffineTransform(scaleX: k, y: k))
        for y in lines { list.fill(.rect(CGRect(x: 24, y: y - room.contentOffset.y, width: Self.wide - 48, height: 1)), .color(ink)) }
        list.restore()
    }
}
extension UIMenuElement {
    var flags: Attributes { (self as? UIAction)?.attributes ?? (self as? UICommand)?.attributes ?? [] }
    var isGone: Bool { flags.contains(.hidden) }
    var isOff: Bool { flags.contains(.disabled) }
    var isOn: Bool { mark != .off }
    var mark: State { (self as? UIAction)?.state ?? (self as? UICommand)?.state ?? .off }
    var isRed: Bool { flags.contains(.destructive) || (self as? UIMenu)?.options.contains(.destructive) == true }
}
extension Looks {
    /// A symbol with its middle there, as near to a whole pixel as it goes.
    static func symbol(_ name: String, _ size: CGFloat, _ weight: UIFont.Weight, at p: CGPoint, _ ink: CGColor, into list: DisplayList, scale: CGFloat) {
        let s = Symbol(name), look = Symbol.Look(size: size, weight: weight.rawValue), z = s.size(look)
        s.write(into: list, in: CGRect(x: ((p.x - z.width / 2) * scale).rounded() / scale, y: ((p.y - z.height / 2) * scale).rounded() / scale, width: z.width, height: z.height), look: look, .color(ink))
    }
    /// Words and pictures in a menu.
    static func menuInk(_ e: UIMenuElement?, _ t: UITraitCollection) -> CGColor {
        let dark = t.userInterfaceStyle == .dark
        if e?.isOff == true { return ink(.tertiaryLabel, t) }
        if e?.isRed == true { return ink(.systemRed, t) }
        return CGColor(gray: dark ? 1 : 0, alpha: 0.96)
    }
}

/// A row with a mark, a picture, a title and a second line, or the title of a menu inside another, which leads back.
final class MenuRow: UIControl {
    static let high: CGFloat = 42, font = UIFont.systemFont(ofSize: 17), small = UIFont.systemFont(ofSize: 13)
    private unowned let stage: MenuStage
    private let own: UIMenuElement?, title: String, marked: Bool
    init(_ e: UIMenuElement, _ s: MenuStage, marked: Bool) {
        (own, title, stage, self.marked) = (e, e.title, s, marked)
        super.init(frame: .zero)
        isEnabled = !e.isOff
        addAction(UIAction { [weak self] _ in guard let self else { return }; stage.choose(e, self) }, for: .primaryActionTriggered)
    }
    init(head: String, _ s: MenuStage) {
        (own, title, stage, marked) = (nil, head, s, false)
        super.init(frame: .zero)
        addAction(UIAction { [weak s] _ in s?.back() }, for: .primaryActionTriggered)
    }
    required init?(coder: NSCoder) { unready() }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? {
        var t: UIAccessibilityTraits = .button
        if own?.isOn == true { t.insert(.selected) }
        if !isEnabled { t.insert(.notEnabled) }
        return (title, own?.subtitle, t)
    }
    override var isHighlighted: Bool { didSet { if oldValue != isHighlighted { setNeedsDisplay() } } }
    private var left: CGFloat { marked ? 43 : 28 }
    private var texts: [(NSAttributedString, TextLines, UIFont)] {
        let f = own == nil ? UIFont.systemFont(ofSize: 17, weight: .semibold) : Self.font, room = MenuPanel.wide - 28 - left - (own?.image == nil ? 0 : 36) - (own is UIMenu || own == nil ? 26 : 0)
        var all = [(title, f)]
        if let s = own?.subtitle, !s.isEmpty { all.append((s, Self.small)) }
        return all.map { s, f in let a = NSAttributedString(string: s, attributes: [.font: f]); return (a, a.lines(width: room, atMost: 2, font: f), f) }
    }
    /// Between a title and the second line there is a little room.
    private static let gap: CGFloat = 2.667
    func fit(_ w: CGFloat) -> CGFloat { let t = texts; return max(Self.high, (t.reduce(21.667 + (t.count > 1 ? Self.gap : 0)) { $0 + $1.1.size.height }).rounded()) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let ink = Looks.menuInk(own, traitCollection), texts = texts, mid = bounds.midY
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        if isHighlighted { list.fill(.rounded(bounds.insetBy(dx: 10, dy: 0), 24, smooth: true), .color(CGColor(gray: traitCollection.userInterfaceStyle == .dark ? 1 : 0, alpha: 0.08))) }
        var x = left
        if let own, own.isOn { Looks.symbol(own.mark == .mixed ? "minus" : "checkmark", 13.4, .semibold, at: CGPoint(x: 27.667, y: mid + 1 / 6), ink, into: list, scale: scale) }
        if let i = own?.image {
            if let n = i.symbolName { Looks.symbol(n, 17, .regular, at: CGPoint(x: x + 12, y: mid), ink, into: list, scale: scale) }
            else { let s = i.size, k = min(1, 24 / max(s.width, s.height)); i.write(into: list, in: CGRect(x: snap(x + 12 - s.width * k / 2), y: snap(mid - s.height * k / 2), width: s.width * k, height: s.height * k)) }
            x += 36
        }
        var y: CGFloat = 32 / 3
        for (i, (s, l, f)) in texts.enumerated() {
            s.write(l, at: CGPoint(x: x, y: y), font: f, color: i == 0 ? ink : Looks.ink(.secondaryLabel, traitCollection), into: list)
            y += l.size.height + Self.gap
        }
        if own is UIMenu { Looks.symbol("chevron.right", 11.4, .semibold, at: CGPoint(x: bounds.maxX - 31, y: mid), ink, into: list, scale: scale) }
        if own == nil { Looks.symbol("chevron.down", 11.4, .semibold, at: CGPoint(x: bounds.maxX - 31, y: mid), ink, into: list, scale: scale) }
    }
}
/// What a part of a menu is about.
private final class MenuTitle: UIView {
    private let own: String, font = UIFont.systemFont(ofSize: 13, weight: .medium), top: Bool, left: CGFloat
    init(_ s: String, top: Bool, left: CGFloat) { (own, self.top, self.left) = (s, top, left); super.init(frame: .zero); isUserInteractionEnabled = false }
    required init?(coder: NSCoder) { unready() }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (own, nil, [.staticText, .header]) }
    private var text: (NSAttributedString, TextLines) { let a = NSAttributedString(string: own, attributes: [.font: font]); return (a, a.lines(width: MenuPanel.wide - left - 40, atMost: 2, font: font)) }
    /// The title of the whole menu has more room over it than that of a part.
    func fit(_ w: CGFloat) -> CGFloat { text.1.size.height + (top ? 24.667 : 12.667) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { let (a, l) = text; a.write(l, at: CGPoint(x: left, y: top ? 10 : 5 / 3), font: font, color: Looks.ink(.secondaryLabel, traitCollection), into: list) }
}
/// Several next to one another, a picture over a word.
private final class MenuTiles: UIView {
    private let all: [MenuTile]
    init(_ e: [UIMenuElement], _ s: MenuStage) { all = e.map { MenuTile($0, s) }; super.init(frame: .zero); all.forEach(addSubview) }
    required init?(coder: NSCoder) { unready() }
    override func layoutSubviews() { super.layoutSubviews(); let w = (bounds.width - 16) / CGFloat(max(1, all.count)); for (i, v) in all.enumerated() { v.frame = CGRect(x: 8 + CGFloat(i) * w, y: 0, width: w, height: bounds.height) } }
}
private final class MenuTile: UIControl {
    private let own: UIMenuElement
    init(_ e: UIMenuElement, _ s: MenuStage) { own = e; super.init(frame: .zero); isEnabled = !e.isOff; addAction(UIAction { [weak s] _ in s?.choose(e, nil) }, for: .primaryActionTriggered) }
    required init?(coder: NSCoder) { unready() }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (own.title, nil, isEnabled ? .button : [.button, .notEnabled]) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let ink = Looks.menuInk(own, traitCollection), f = UIFont.systemFont(ofSize: 12, weight: .medium), s = NSAttributedString(string: own.title, attributes: [.font: f]), l = s.lines(width: bounds.width - 8, atMost: 1, font: f)
        if let n = own.image?.symbolName { Looks.symbol(n, 17, .regular, at: CGPoint(x: bounds.midX, y: 18.167), ink, into: list, scale: scale) }
        s.write(l, at: CGPoint(x: ((bounds.midX - l.size.width / 2) * scale).rounded() / scale, y: 34.333), font: f, color: ink, into: list)
    }
}

/// The menu of a selection.
final class MenuCells: UIView {
    private let all: [MenuCell]
    init(_ m: UIMenu, _ s: MenuStage) {
        func flat(_ m: UIMenu) -> [UIMenuElement] { m.children.flatMap { e -> [UIMenuElement] in if let i = e as? UIMenu, i.options.contains(.displayInline) { return flat(i) }; return e.isGone ? [] : [e] } }
        all = flat(m).map { MenuCell($0, s) }
        super.init(frame: .zero)
        all.forEach(addSubview)
    }
    required init?(coder: NSCoder) { unready() }
    func place(_ from: CGRect, in room: CGRect) {
        let wide = all.reduce(8) { $0 + $1.wide } + CGFloat(max(0, all.count - 1)), high: CGFloat = 44
        if wide > room.width - 16 { unready("a menu of a selection that is wider than the screen") as Void }
        // Under a point, and over a piece of text.
        let over = from.minY - 16 - high, y = !from.isEmpty && over >= room.minY ? over : from.maxY + 15
        let x = max(room.minX + 8, min(room.maxX - 8 - wide, from.midX - wide / 2 + 4))
        frame = CGRect(x: (x * 3).rounded() / 3, y: (y * 3).rounded() / 3, width: wide, height: high)
        var at: CGFloat = 4
        for c in all { c.frame = CGRect(x: at, y: 0, width: c.wide, height: high); at += c.wide + 1 }
        setNeedsDisplay()
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let dark = traitCollection.userInterfaceStyle == .dark
        Looks.glass(into: list, Looks.capsule(bounds), dark: dark)
        for c in all.dropLast() { list.fill(.rect(CGRect(x: c.frame.maxX, y: 13, width: 1, height: 18)), .color(CGColor(gray: dark ? 1 : 0, alpha: dark ? 0.13 : 0.1))) }
    }
}
private final class MenuCell: UIControl {
    private static let font = UIFont.systemFont(ofSize: 15)
    private let own: UIMenuElement, text: NSAttributedString, lines: TextLines
    var wide: CGFloat { (own.title.isEmpty ? 24 : lines.size.width) + 32 }
    init(_ e: UIMenuElement, _ s: MenuStage) {
        (own, text) = (e, NSAttributedString(string: e.title, attributes: [.font: Self.font]))
        lines = text.lines(font: Self.font)
        super.init(frame: .zero)
        isEnabled = !e.isOff
        addAction(UIAction { [weak s] _ in s?.choose(e, nil) }, for: .primaryActionTriggered)
    }
    required init?(coder: NSCoder) { unready() }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (own.title, nil, isEnabled ? .button : [.button, .notEnabled]) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let ink = Looks.menuInk(own, traitCollection)
        if own.title.isEmpty, let n = own.image?.symbolName { return Looks.symbol(n, 17, .regular, at: CGPoint(x: bounds.midX, y: bounds.midY), ink, into: list, scale: scale) }
        text.write(lines, at: CGPoint(x: 16, y: 13), font: Self.font, color: ink, into: list)
    }
}
