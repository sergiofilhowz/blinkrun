@_spi(Modules) import Foundation
@_spi(Modules) import QuartzCore
import CoreGraphics

// Menus: out of a button, after a long press on something, and the one of a selection, whose parts are next to one another.
// Each is over all else in its window, and there is no more than one.

@_spi(Modules) @MainActor public enum Menus {
    /// The one that is open.
    static weak var now: MenuStage?
    /// Whether a menu is open.
    public static var isOpen: Bool { now != nil }
    /// The whole of the one that is open again, by who made it of something that has changed since. What is open in it stays open.
    public static func renew(_ m: UIMenu) { now?.renews(m) }
    /// The menu of a selection is a list of all its words: the keys have no row over them as long as it is.
    fileprivate(set) static weak var list: MenuStage? { didSet { if oldValue !== list { Keyboard.update(again: true) } } }
    /// What was held gets the corners of all of them unless it has a shape of its own, and a ground only from an app that says one: else its shadow is that of
    /// what is seen of it. All in the places of its view.
    public struct Lifted {
        let path: CGPath?, ground: UIColor, shadow: CGPath?, round: CGFloat, hides: (Bool) -> Void
        public init(path: CGPath? = nil, ground: UIColor = .clear, shadow: CGPath? = nil, round: CGFloat = 15, hides: @escaping (Bool) -> Void) { (self.path, self.ground, self.shadow, self.round, self.hides) = (path, ground, shadow, round, hides) }
    }
    /// What an app shows over a menu in place of what was held, or alone where the menu has nothing in it.
    public struct Shown {
        let controller: UIViewController, size: CGSize?
        /// How large its view is: as it wants to be, in its own proportions where that is too much, and without a wish as wide as the screen. 300 is measured on one phone only.
        func page(in screen: CGSize) -> CGSize {
            let most = CGSize(width: screen.width, height: max(44, screen.height - 300))
            guard let size else { return most }
            let k = min(1, most.width / max(1, size.width), most.height / max(1, size.height))
            return CGSize(width: size.width * k, height: size.height * k)
        }
        /// A tap on it
        var tapped: (() -> Void)?
        public init(_ c: UIViewController, _ s: CGSize?) { (controller, size) = (c, s) }
    }
    /// So long a finger rests on a button that has nothing but a menu until that opens under it. Not measured.
    public static let rest = 0.15
    /// Opens a menu at a part of a view. What was held stays in the light, drawn by `lift` in the view's own places, and the rest of the
    /// screen gets darker. The rows of a menu that opens upwards begin at the bottom, unless their order is `fixed`.
    public static func open(_ m: UIMenu, at r: CGRect, of v: UIView, by who: AnyObject? = nil, fixed: Bool = false, margin: CGFloat = 8, under: Bool = false, lift: ((DisplayList, CGFloat) -> Void)? = nil, looks: Lifted? = nil, lifted: (() -> [NSObject])? = nil, shown: Shown? = nil, gone: (() -> Void)? = nil) {
        guard let w = v.window else { gone?(); return }
        close()
        let m = (who as? UIResponder).map { MenuMaker.kept(m, of: $0) } ?? m
        let s = MenuStage(m, v.convert(r, to: w), in: w)
        s.lifted = shown.map { one in { [one.controller.view] } } ?? lifted
        if let lift { let zero = v.convert(CGPoint.zero, to: w); s.looks = looks.map { ($0, zero) }; looks?.hides(true); s.lift = { list, scale in list.save(); list.transform(CGAffineTransform(translationX: zero.x, y: zero.y)); lift(list, scale); list.restore() } }
        // What it came out of isn't seen until it is gone.
        let away = lift == nil && who === v ? v.layer : nil
        away?.away = true
        (s.who, s.gone, s.fixed, s.margin, s.isUnder) = (who, gone, fixed, margin, under)
        now = s
        Keyboard.ducks = lift != nil
        Shells.hasEffects = true
        w.addSubview(s)
        // It appears where it is seen.
        s.shown = shown
        s.layoutIfNeeded()
        s.comes(out: away)
    }
    /// Something else that lies under what was held, as both are meant: where it is in the view, and how it is drawn in the view's places.
    public typealias Other = (own: Lifted, at: CGRect, lift: (DisplayList, CGFloat) -> Void, holds: () -> [NSObject])
    /// To the menu that was just opened over something in `v`
    public static func add(_ others: [Other], number: Int, of v: UIView) {
        guard let s = now, !others.isEmpty else { return }
        let zero = v.convert(CGPoint.zero, to: nil)
        for o in others { o.own.hides(true) }
        s.number = number
        s.others = others.map { o in (o.own, zero, v.convert(o.at, to: nil), { list, scale in list.save(); list.transform(CGAffineTransform(translationX: zero.x, y: zero.y)); o.lift(list, scale); list.restore() }, o.holds) }
    }
    /// The menu of a view that is held, which is lifted as the app says, and from where it says, and isn't where it was as long as it is there.
    /// Where others are chosen with it they lie under it, and a number says how many they are.
    static func open(_ m: UIMenu, of p: UITargetedPreview, with others: [UITargetedPreview], number: Int, by who: AnyObject?, gone: @escaping () -> Void) {
        let all = others.filter { $0.view.window != nil }
        open(m, of: p, by: who, shown: nil, gone: gone)
        guard let s = now, s.who === who, !all.isEmpty else { return }
        s.number = number
        s.others = all.map { p in
            let v = p.view, zero = v.convert(CGPoint.zero, to: nil), own = p.parameters.visiblePath?.cgPath
            v.layer.away = true
            return (Lifted(path: own, ground: p.parameters.backgroundColor ?? .clear, shadow: p.parameters.shadowPath?.cgPath) { [weak v] in v?.layer.away = $0 }, zero, v.convert(own?.boundingBoxOfPath ?? v.bounds, to: nil), { [weak v] list, scale in list.save(); list.transform(CGAffineTransform(translationX: zero.x, y: zero.y)); v?.layer.writeOwn(into: list, scale: scale); list.restore() }, { [weak v] in v.map { [$0] } ?? [] })
        }
    }
    static func open(_ m: UIMenu, of p: UITargetedPreview, by who: AnyObject?, shown: Shown?, gone: @escaping () -> Void) {
        let v = p.view, t = p.target, own = p.parameters.visiblePath?.cgPath, ground = p.parameters.backgroundColor ?? .clear, shade = p.parameters.shadowPath?.cgPath
        let hides = { [weak v] (away: Bool) -> Void in v?.layer.away = away }, lifted = { [weak v] () -> [NSObject] in shown.map { [$0.controller.view] } ?? v.map { [$0] } ?? [] }
        if v.window != nil, t.container === v.superview ?? v, t.center == v.center {
            open(m, at: own?.boundingBoxOfPath ?? v.bounds, of: v, by: who, lift: { [weak v] list, scale in v?.layer.writeOwn(into: list, scale: scale) }, looks: Lifted(path: own, ground: ground, shadow: shade, hides: hides), lifted: lifted, shown: shown, gone: gone)
        } else {
            // Somewhere else than the view is, which needn't be anywhere.
            var there = CGAffineTransform(translationX: -v.bounds.midX, y: -v.bounds.midY).concatenating(t.transform).concatenating(CGAffineTransform(translationX: t.center.x, y: t.center.y))
            let path = own?.copy(using: &there), place = there
            v.layoutIfNeeded()
            open(m, at: path?.boundingBoxOfPath ?? v.bounds.applying(place), of: t.container, by: who, lift: { list, scale in list.save(); list.transform(place); v.layer.writeOwn(into: list, scale: scale); list.restore() }, looks: Lifted(path: path, ground: ground, shadow: shade?.copy(using: &there), hides: hides), lifted: lifted, shown: shown, gone: gone)
        }
    }
    /// The menu of a selection: a row over the point, or under it where there is no room.
    public static func words(_ m: UIMenu, at r: CGRect, of v: UIView, by who: AnyObject?, over: Bool? = nil, gone: (() -> Void)? = nil) {
        guard let w = v.window else { gone?(); return }
        close()
        let s = MenuStage(m, v.convert(r, to: w), in: w, inRow: true)
        (s.who, s.gone, s.over) = (who, gone, over)
        now = s
        w.addSubview(s)
        s.layoutIfNeeded()
    }
    /// Where that row is, in its window.
    static var row: CGRect { now?.row ?? .zero }
    public static func later(_ title: String, _ symbol: String, _ what: String) -> UIMenuElement { UIAction(title: title, image: UIImage(systemName: symbol)) { _ in unready(what) as Void } }
    /// What the phone offers for words that are chosen, wherever they are
    public static var aboutWords: [[UIMenuElement]] { [[later(String(system: "Look Up"), "info.circle", "looking up a word"), later(String(system: "Translate"), "translate", "a translation"), later(String(system: "Search Web"), "magnifyingglass", "a search in the web for a word")], [later(String(system: "Share…"), "square.and.arrow.up", "sharing a word")]] }
    /// Groups of the menu of a selection, the first of which has what one does to the words.
    public static func inline(_ groups: [[UIMenuElement]]) -> [UIMenuElement] { let names: [UIMenu.Identifier] = [.standardEdit, .replace, .lookup, .share]; return groups.enumerated().filter { !$0.element.isEmpty }.map { UIMenu(identifier: $0.offset < 4 ? names[$0.offset] : nil, options: .displayInline, preferredElementSize: $0.offset == 0 ? .medium : .large, children: $0.element) } }
    /// A finger next to the row of a selection sends it away. Who only asks what is at a place doesn't.
    static func landed(_ p: CGPoint, in w: UIWindow) { if let s = now, s.window === w, s.cells?.frame.contains(s.convert(p, from: w)) == false { close() } }
    /// Whether that is a part of the menu that is open.
    static func holds(_ v: UIView) -> Bool { now.map { v.isDescendant(of: $0) } == true }
    public static func close() { guard let s = now else { return }; (now, list) = (nil, nil); Keyboard.ducks = false; s.leaves(); let f = s.gone; s.gone = nil; f?() }
}

final class MenuStage: UIView {
    /// What it comes from, in the window.
    private var from: CGRect
    private let menu: UIMenu
    /// Where it is to be, if that doesn't follow from what it comes from.
    private var corner: CGPoint?
    private var panels: [MenuPanel] = [], cells: MenuCells?
    /// What the words are in is less wide than their glass: measured.
    var row: CGRect { cells.map { var r = $0.frame; r.size.width -= 8; return r } ?? .zero }
    /// Whether the row is wished over what it is for, or under it, where there is room.
    var over: Bool?
    var lift: ((DisplayList, CGFloat) -> Void)? { didSet { setNeedsDisplay(); setNeedsLayout() } }
    var looks: (own: Menus.Lifted, zero: CGPoint)?
    /// What is chosen with it and lies under it, each where it is in the window; and the number of them all.
    var others: [(own: Menus.Lifted, zero: CGPoint, from: CGRect, lift: (DisplayList, CGFloat) -> Void, holds: () -> [NSObject])] = [] { didSet { setNeedsDisplay() } }
    var number = 0
    /// How they lie on each other, the upper one first: turned by so much, and so far from it. Of one picture of Apple's with three; more than that aren't shown.
    private static let small: [(turn: CGFloat, by: CGPoint)] = [(0.0759, .zero), (-0.0697, CGPoint(x: 6.3, y: -2.35)), (0.0495, CGPoint(x: -2.4, y: 7.1))]
    /// Rows of a list, of a picture with two; the third is a guess.
    private static let wide: [(turn: CGFloat, by: CGPoint)] = [(-0.00325, .zero), (-0.0279, CGPoint(x: -5.75, y: -6.35)), (0.02, CGPoint(x: -2.4, y: 7.1))]
    private var fan: [(turn: CGFloat, by: CGPoint)] { from.width > 300 ? Self.wide : Self.small }
    /// What the app shows instead, on a plate with rounder corners than a lifted thing has
    var shown: Menus.Shown? { didSet { if let shown { shows(shown) } } }
    private var plate: UIView?
    private func shows(_ s: Menus.Shown) {
        let p = UIView(), c = s.controller, v = c.view!
        (p.clipsToBounds, p.layer.cornerRadius, p.layer.cornerCurve, p.isUserInteractionEnabled) = (true, 32, .continuous, false)
        insertSubview(p, at: 0)
        plate = p
        v.frame = CGRect(origin: .zero, size: s.page(in: bounds.size))
        p.addSubview(v)
        v.layoutIfNeeded()
        c.beginAppearanceTransition(true, animated: false)
        c.endAppearanceTransition()
    }
    /// What was held, for a test: it is there twice then.
    var lifted: (() -> [NSObject])?
    var gone: (() -> Void)?
    /// A tap on what is lifted
    var taken: (() -> Void)?
    weak var who: AnyObject?
    /// `isUnder`: it leaves what it is for in sight, as words of a text, and has its own beside them.
    var fixed = false, isUnder = false, margin: CGFloat = 8
    /// How far what was held had to move for the menu to have room.
    private var moved: CGFloat = 0
    init(_ m: UIMenu, _ from: CGRect, in w: UIWindow, inRow: Bool = false) {
        (self.from, menu) = (from, m)
        super.init(frame: w.bounds)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        held = w.resting.map { ($0, $0.location(in: nil), false) }
        if !held.isEmpty { DispatchQueue.main.async { [weak self, weak w] in MainActor.assumeIsolated { guard let self else { return }; w?.leave(to: self) } } }
        if inRow { let c = MenuCells(m, self); cells = c; addSubview(c) } else { add(MenuPanel(m, self)) }
    }
    required init?(coder: NSCoder) { unready() }
    /// Not the row of words over what somebody has chosen
    var isWhole: Bool { cells == nil }
    /// Whether it leaves nothing else to a finger and to who asks for elements. One out of a bar over the keys stands among those.
    var isAlone: Bool { isWhole && superview !== Keyboard.window }
    /// The rows of the one on top are the cells of a list as high as the screen.
    override var part: AskedPart? {
        if let cells { return AskedPart(.other, cells.asked) }
        guard let p = panels.last else { return nil }
        let r = p.over, whole = r.union(panels[0].over), cap = CGRect(x: r.minX, y: r.minY, width: r.width, height: 44)
        func box(_ r: CGRect, _ all: [NSObject] = []) -> NSObject { AskedPiece(self, .other, r, in: all) }
        let list = AskedPiece(self, .collectionView, CGRect(x: r.minX, y: r.minY, width: r.width, height: bounds.height), in: p.asked + bars(r))
        // The glass is views inside views too, which a test sees.
        let glass = box(r, [box(r, [box(r, [box(r, [box(r, [box(cap)])]), box(r, [box(cap)])])])])
        let plate = box(whole, [box(r, [box(r, [box(r), list]), glass])])
        return AskedPart(.other, lift == nil ? [box(bounds, [plate])] : [box(bounds), box(bounds, previews + [plate])])
    }
    private var previews: [NSObject] {
        let name = String(system: "Preview"), held = lifted?() ?? []
        if others.isEmpty { return [AskedPiece(self, .other, name, raised.offsetBy(dx: 0, dy: moved), in: held)] }
        var all: [NSObject] = [AskedPiece(self, .other, name, fanned(0, from), in: held)]
        for (i, o) in others.enumerated() where i + 1 < fan.count { all.append(AskedPiece(self, .other, name, fanned(i + 1, o.from), in: o.holds())) }
        let b = badge
        all.insert(AskedPiece(self, .other, b, in: [AskedPiece(self, .staticText, "\(number)", b.insetBy(dx: 6, dy: 0))]), at: min(2, all.count))
        return all
    }
    /// It scrolls, if there is more than it has room for, and has the bars of that, each of them twice. They stay out of its round corners.
    private func bars(_ r: CGRect) -> [NSObject] {
        // Those of one inside another are as long as the first menu's, and the one along the bottom keeps clear of the screen's corner.
        let r = CGRect(x: r.minX, y: r.minY, width: r.width, height: panels[0].over.height), clear = min(30, ((r.height - 4) / 2).rounded()), x = r.minX
        let full = panels.last.map { Int((($0.high - 0.5) / max(1, $0.over.height)).rounded(.up)) } ?? 1, said = { (n: Int) in ", " + String(system: "{0} pages", one: "{0} page", n) }, pages = said(full)
        func bar(_ n: String, _ at: CGRect, _ thumb: CGRect, _ share: CGFloat = 0) -> NSObject { AskedPiece(self, .other, n, value: String(systemPercent: n.hasPrefix(String(system: "Horizontal scroll bar")) && effectiveUserInterfaceLayoutDirection == .rightToLeft ? 100 : Int((share * 100).rounded())), at, in: [AskedPiece(self, .other, nil, thumb)]) }
        let back = effectiveUserInterfaceLayoutDirection == .rightToLeft, up = CGRect(x: x + r.width - (back ? 6 : 33), y: r.minY + clear, width: 30, height: r.height - 2 * clear), p = panels.last!, rest = p.high - p.over.height
        // The list goes on under the plate as far as the screen is high, which its bar counts.
        let long = max(36, ((up.height - 6) * min(1, bounds.height / (bounds.height + max(0, rest))) * 3).rounded() / 3), share = rest > 0.5 ? max(0, min(1, p.scrolled / rest)) : 0, side = max(x, 62), along = CGRect(x: side, y: r.maxY - clear - 33, width: min(x + r.width, bounds.width - 62) - side, height: 30)
        let both = { [bar(String(system: "Vertical scroll bar") + pages, up, CGRect(x: back ? up.minX : up.maxX - 3, y: up.minY + 3 + share * (up.height - 6 - long), width: 3, height: long), share), bar(String(system: "Horizontal scroll bar") + said(1), along, CGRect(x: along.minX + 3, y: along.maxY - 3, width: along.width - (rest > 5 ? 9 : 6), height: 3))] }
        return both() + both()
    }
    /// It grows out of what it comes from like a drop, and back into it. What it came out of isn't seen until then.
    fileprivate weak var source: CALayer?
    func comes(out of: CALayer?) {
        source = of
        if UIView.areAnimationsEnabled, lift == nil { panels.first?.grow(from, goes: false) } else { panels.first?.hints() }
    }
    func leaves() {
        isUserInteractionEnabled = false
        looks?.own.hides(false)
        for o in others { o.own.hides(false) }
        if let c = shown?.controller {
            c.beginAppearanceTransition(false, animated: false)
            c.endAppearanceTransition()
            // Its view is there until all is told that comes of it.
            isHidden = true
            return Frame.after(0.35) { [self] in removeFromSuperview() }
        }
        guard window != nil, UIView.areAnimationsEnabled, lift == nil, cells == nil, let first = panels.first else { source?.away = false; return removeFromSuperview() }
        for p in panels.dropFirst() { p.removeFromSuperview() }
        first.put(first.over, under: false)
        first.grow(from, goes: true)
        let s = source, back = Growth.back, slow = Frame.time
        Frame.after(back[0].at) {
            guard let s, s.away, Menus.now?.source !== s else { return }
            s.away = false
            // It comes to its place from where the drop was.
            let a = CAKeyframeAnimation(keyPath: "position"), o = CABasicAnimation(keyPath: "opacity"), long = back.last!.at
            a.values = back.map { CGPoint(x: $0.x, y: $0.y) }
            a.keyTimes = back.map { NSNumber(value: $0.at / long) }
            (a.isAdditive, a.duration, a.beginTime, a.fillMode) = (true, long, slow, .both)
            (o.fromValue, o.toValue, o.duration) = (0.3, 1, 0.05)
            s.add(a, forKey: "menu position")
            s.add(o, forKey: "menu opacity")
        }
        Frame.after(Growth.leaving.last!.at) { [self] in removeFromSuperview() }
    }
    private func add(_ p: MenuPanel) { panels.append(p); addSubview(p); setNeedsLayout(); asks(p) }

    // MARK: What is there later
    /// What came of the elements that are made when they are asked for, as long as this menu is open.
    private var late: [ObjectIdentifier: [UIMenuElement]] = [:], waits: Set<ObjectIdentifier> = []
    /// What stands for one of them, or none while it isn't there.
    func made(of d: UIDeferredMenuElement) -> [UIMenuElement]? { d.kept ?? late[ObjectIdentifier(d)] }
    private func asks(_ p: MenuPanel) {
        for d in p.late where waits.insert(ObjectIdentifier(d)).inserted {
            d.ask { [weak self] all in
                guard let self else { return }
                late[ObjectIdentifier(d)] = all
                renew { $0.late.contains { $0 === d } }
            }
        }
    }
    /// Makes those again in which something is another than it was.
    private func renew(_ which: (MenuPanel) -> Bool) {
        for (i, old) in panels.enumerated() where which(old) {
            // One that is still growing is ready first.
            if old.isGrowing { old.once { [weak self, weak old] in self?.renew { $0 === old } }; return }
            put(MenuPanel(old.menu, self, inside: old.isInside), for: i)
        }
    }
    private func put(_ new: MenuPanel, for i: Int) {
        let old = panels[i]
        insertSubview(new, belowSubview: old)
        new.opened = old.opened.flatMap { new.row(like: $0) }
        old.removeFromSuperview()
        panels[i] = new
        (new.turned, new.frame) = (old.turned, old.frame)
        setNeedsLayout()
        layoutIfNeeded()
        asks(new)
    }
    /// What an app makes of the menu that is seen: it takes its place.
    func changes(_ f: (UIMenu) -> UIMenu) { if let p = panels.last { put(MenuPanel(f(p.menu), self, inside: p.isInside), for: panels.count - 1) } }
    fileprivate func renews(_ new: UIMenu) {
        guard let first = panels.first else { return }
        if Self.alike(first.menu, new) { return Self.take(first.menu, new) }
        if let p = panels.first(where: \.isGrowing) { return p.once { [weak self] in self?.renews(new) } }
        func menus(_ m: UIMenu) -> [UIMenu] { m.children.flatMap { e in (e as? UIMenu).map { $0.options.contains(.displayInline) ? menus($0) : [$0] } ?? [] } }
        var now = new
        for (i, p) in panels.enumerated() {
            put(MenuPanel(now, self, inside: p.isInside), for: i)
            guard i + 1 < panels.count else { break }
            // The one that was open in it is the one at its place, or the one of its name.
            let was = menus(p.menu), at = was.firstIndex { $0 === panels[i + 1].menu }, all = menus(now), same = at.flatMap { $0 < all.count ? all[$0] : nil }
            let next = same?.title == panels[i + 1].menu.title ? same : all.first { $0.title == panels[i + 1].menu.title } ?? (all.count == was.count ? same : nil)
            guard let next, let row = panels[i].row(of: next) else { while panels.count > i + 1 { back() }; break }
            panels[i].opened = row
            now = next
        }
        setNeedsLayout()
    }
    /// Whether they look the same.
    private static func alike(_ a: UIMenuElement, _ b: UIMenuElement) -> Bool {
        func picture(_ a: UIImage?, _ b: UIImage?) -> Bool { a === b || a?.symbolName != nil && a?.symbolName == b?.symbolName || a?.cgImage != nil && a?.cgImage === b?.cgImage }
        guard type(of: a) == type(of: b), a.title == b.title, a.subtitle == b.subtitle, a.flags == b.flags, a.mark == b.mark, picture(a.image, b.image), a.accessibilityLabel == b.accessibilityLabel, a.accessibilityValue == b.accessibilityValue, a.accessibilityIdentifier == b.accessibilityIdentifier else { return false }
        if let a = a as? UIMenu, let b = b as? UIMenu { return a.options == b.options && a.preferredElementSize == b.preferredElementSize && a.children.count == b.children.count && zip(a.children, b.children).allSatisfy(alike) }
        return a is UIAction
    }
    /// What the other does, for one that looks the same.
    private static func take(_ a: UIMenuElement, _ b: UIMenuElement) {
        if let a = a as? UIAction, let b = b as? UIAction { a.handler = b.handler }
        if let a = a as? UIMenu, let b = b as? UIMenu { for (a, b) in zip(a.children, b.children) { take(a, b) } }
    }
    override func layoutSubviews() { super.layoutSubviews(); place() }
    override func keyboardMoved() { super.keyboardMoved(); setNeedsLayout() }

    /// An app's own preview without a menu
    private var isBare: Bool { shown != nil && menu.children.isEmpty }
    /// What was held is a little larger than it was: its longer side by 26 points, or by a part of itself if that is less.
    private var raised: CGRect {
        if let shown {
            // In the middle of what was held, as far as the screen lets it, and made smaller if it is as wide as that; without a menu in the middle of the screen.
            let a = room, page = shown.page(in: bounds.size), k = min(1, (bounds.width - 32) / max(1, page.width)), (w, h) = (((page.width * k * 3).rounded(.up) / 3), (page.height * k * 3).rounded(.up) / 3), mid = isBare ? CGPoint(x: bounds.midX, y: bounds.midY) : CGPoint(x: from.midX, y: from.midY)
            return CGRect(x: max(16, min(bounds.width - 16 - w, ((mid.x - w / 2) * 3).rounded() / 3)), y: max(a.minY + 16, min(a.maxY - 16 - h, ((mid.y - h / 2) * 3).rounded() / 3)), width: w, height: h)
        }
        // It stays off the edges of the screen, which a row as wide as that is made smaller for.
        let (w, h) = { ($0.width, $0.height) }(larger(from)), a = room
        return CGRect(x: max(16, min(bounds.width - 16 - w, ((from.midX - w / 2) * 3 + 1e-4).rounded() / 3)), y: max(a.minY + 16, min(a.maxY - 16 - h, ((from.midY - h / 2) * 3 + 1e-4).rounded() / 3)), width: w, height: h)
    }
    private func larger(_ r: CGRect) -> CGSize { let k = min(1 + min(0.15, 26 / max(1, r.width, r.height)), max(0.1, (bounds.width - 32) / max(1, r.width))); return CGSize(width: (r.width * k * 3 - 1e-3).rounded(.up) / 3, height: (r.height * k * 3 - 1e-3).rounded(.up) / 3) }
    private var room: CGRect { let safe = window?.safeAreaInsets ?? .zero; return CGRect(x: 0, y: safe.top, width: bounds.width, height: max(min(bounds.maxY - safe.bottom, Keyboard.top(in: window)), window === Keyboard.window ? from.maxY : 0) - safe.top) }
    private func place() {
        let safe = window?.safeAreaInsets ?? .zero, all = room
        if let cells { return cells.place(from, in: all, wished: over) }
        guard let first = panels.first else { return }
        // In the middle of what is in the middle of the screen, else along the side of it that is farther from there.
        let most = bounds.width - margin - MenuPanel.wide, off = from.midX - bounds.midX
        var x = max(margin, min(most, abs(off) <= 20 ? ((from.midX - MenuPanel.wide / 2) * 3 + 1e-4).rounded() / 3 : off < 0 ? from.minX : from.maxX - MenuPanel.wide))
        let start = mirrored(from)
        if start.minX == 16 && start.minY == safe.top { x = mirrored(CGRect(x: 43 / 3, y: 0, width: MenuPanel.wide, height: 0)).minX }
        let high = min(first.high, all.height, MenuPanel.most)
        moved = 0
        var up = false
        var y = from.minY
        if lift != nil {
            // On the side with more room, but always under what the app shows; what reaches the edge of the screen has it at its own edge.
            // It is in the middle of what is in the middle of the screen, and else along the edge that leaves it room, as far as the screen lets it.
            let r = raised, top = all.minY + 16, end = all.maxY - 16
            if abs(off) <= 10 { x = ((r.midX - MenuPanel.wide / 2) * 3 + 1e-4).rounded() / 3 }
            else if from.minX < 16 { x = 16 } else if abs(r.midX - bounds.midX) > 10 { x = r.midX < bounds.midX ? min(r.minX, bounds.width - 16 - MenuPanel.wide) : max(16, r.maxX - MenuPanel.wide) }
            y = raised.maxY + 16
            if isBare {} else if shown == nil, r.minY - all.minY > all.maxY - r.maxY + 0.5, r.maxY + max(0, top - (r.minY - 16 - high)) <= end { y = max(top, r.minY - 16 - high); moved = y - (r.minY - 16 - high); up = true }
            else if y + high > end { moved = end - high - y; y += moved }
            if let plate, let shown, let v = plate.subviews.first {
                let page = shown.page(in: bounds.size), k = r.width / max(1, page.width)
                plate.frame = r.offsetBy(dx: 0, dy: moved)
                (v.bounds.size, v.center, v.transform) = (page, CGPoint(x: plate.bounds.midX, y: plate.bounds.midY), abs(k - 1) < 0.01 ? .identity : CGAffineTransform(scaleX: k, y: k))
            }
        } else if isUnder {
            x = max(16, min(bounds.width - 16 - MenuPanel.wide, from.midX < bounds.midX ? from.minX - 28.3 : from.maxX + 28.4 - MenuPanel.wide))
            up = from.midY > bounds.midY
            y = up ? max(all.minY, ((from.minY - 2.4 - high) * 3).rounded() / 3) : max(all.minY, min(((from.maxY + 2.4) * 3).rounded() / 3, all.maxY - high))
        } else if from.size == .zero {
            // Of a place alone: from there to the right and down, as far as there is room. Measured at one place.
            (x, y) = (max(16, min(bounds.width - 16 - MenuPanel.wide, from.minX)), max(all.minY, min(from.minY + 2 / 3, all.maxY - high)))
        } else if let corner {
            (x, y) = (corner.x, max(all.minY, min(corner.y, all.maxY - high)))
        } else {
            // From what is in the lower half it goes up, whether it needs that or not.
            let over = min(from.maxY, all.maxY) - all.minY
            up = from.midY > (Keyboard.top(in: window) < bounds.maxY ? all.midY : bounds.midY)
            y = ((up ? max(all.minY, all.minY + over - high) : min(y, all.maxY - high)) * 3 + 1e-4).rounded() / 3
        }
        first.isHidden = isBare
        first.turned = up && !fixed && lift == nil
        let last = panels.last!
        let part = (from.midX - x) / MenuPanel.wide, lean: CGFloat = part < 0.4 ? 0 : part > 0.6 ? 1 : 0.5
        // One that has no room over what it came from, and so covers it, begins where it began.
        first.put(CGRect(x: x, y: y, width: MenuPanel.wide, height: high), under: panels.count > 1, lean: lean, hangs: !first.turned || y + high > from.maxY + 1)
        // One inside another opens over the row that leads to it, and those below get smaller.
        for i in 1..<max(1, panels.count) {
            let p = panels[i], over = panels[i - 1], row = over.opened.map { over.place(of: $0) } ?? over.frame, h = min(p.high, all.height, MenuPanel.most)
            var at = max(all.minY, min(all.maxY - h, row.midY - MenuPanel.edge - MenuRow.high / 2 - 5 / 3))
            p.turned = first.turned
            // Of one that goes up, the lower edge stays over that of the one below.
            if first.turned { at = max(all.minY, min(at, over.over.maxY - 12 - h)) }
            p.put(CGRect(x: x, y: at, width: MenuPanel.wide, height: h), under: p !== last, lean: lean)
        }
        setNeedsDisplay()
    }
    /// The whole menu takes the place of the row of words. `at`: the arrow.
    func more(_ at: CGRect) {
        guard let c = cells else { return }
        corner = CGPoint(x: max(margin, min(bounds.width - margin - MenuPanel.wide, effectiveUserInterfaceLayoutDirection == .rightToLeft ? at.minX - 9 : at.maxX + 9 - MenuPanel.wide)), y: c.frame.minY - 1 / 3)
        (from, cells) = (at, nil)
        c.removeFromSuperview()
        add(MenuPanel(menu, self))
        layoutIfNeeded()
        comes(out: nil)
        Menus.list = self
    }
    func open(_ m: UIMenu, from row: MenuRow) { panels.last?.opened = row; add(MenuPanel(m, self, inside: true)) }
    func back() { guard panels.count > 1 else { return Menus.close() }; panels.removeLast().removeFromSuperview(); panels.last?.opened = nil; setNeedsLayout() }
    /// What was chosen happens once the menu is gone.
    func choose(_ e: UIMenuElement, _ row: MenuRow?) {
        if let m = e as? UIMenu { guard let row else { unready("what a menu in the row of a selection opens") }; return open(m, from: row) }
        let stays = e.flags.contains(.keepsMenuPresented), who = who
        e.of = who
        // Of a menu in which one alone is chosen, the one before isn't any more.
        if let all = panels.last.flatMap({ $0.menu.only(e) }) { for o in all { o.mark = o === e ? .on : .off } }
        if !stays { Menus.close() } else if panels.last?.late.isEmpty == true { renew { $0 === panels.last } }
        if let a = e as? UIAction { a.from = who; a.handler(a) }
        if let c = e as? SystemCommand { c.goes() }
        // From who the menu is of, if nobody that has the focus does it.
        if let c = e as? UICommand, let action = c.action { UIApplication.shared.sendAction(action, to: window?.first?.target(forAction: action, withSender: c) ?? (who as? UIResponder)?.target(forAction: action, withSender: c), from: c, for: nil) }
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let lift else { return }
        // Several are still seen where they are, faintly.
        for l in others.isEmpty ? [] : [lift] + others.map(\.lift) { list.layer(opacity: 0.5); l(list, scale); list.restore() }
        list.fill(.rect(bounds), .color(CGColor(gray: 0, alpha: traitCollection.userInterfaceStyle == .dark ? 0.48 : 0.2)))
        guard !others.isEmpty else { return paint(looks, from, raised.offsetBy(dx: 0, dy: moved), lift, into: list, scale) }
        let r = raised.offsetBy(dx: 0, dy: moved), all: [(looks: (own: Menus.Lifted, zero: CGPoint)?, from: CGRect, lift: (DisplayList, CGFloat) -> Void)] = [(looks, from, lift)] + others.map { (($0.own, $0.zero), $0.from, $0.lift) }
        for (i, o) in all.enumerated().reversed() where i < fan.count {
            let (turn, by) = fan[i], one = larger(o.from)
            list.save()
            list.transform(CGAffineTransform(translationX: r.midX + by.x, y: r.midY + by.y).rotated(by: turn))
            paint(o.looks, o.from, CGRect(x: -one.width / 2, y: -one.height / 2, width: one.width, height: one.height), o.lift, into: list, scale)
            list.restore()
        }
        let b = badge, mid = CGPoint(x: b.midX, y: b.midY), f = UIFont.systemFont(ofSize: 17), words = NSAttributedString(string: "\(number)", attributes: [.font: f]), l = words.lines(width: b.width, atMost: 1, font: f)
        list.shadow(.rounded(b, b.height / 2), .zero, sigma: 3, CGColor(gray: 0, alpha: 0.2))
        list.fill(.rounded(b, b.height / 2), .color(CGColor(gray: 1, alpha: 1)))
        list.fill(.rounded(b.insetBy(dx: 1, dy: 1), b.height / 2 - 1), .color(Looks.ink(.systemBlue, traitCollection)))
        words.write(l, at: CGPoint(x: mid.x - l.size.width / 2, y: mid.y - l.size.height / 2), font: f, color: CGColor(gray: 1, alpha: 1), into: list)
    }
    /// The number's place: the corner of the one on top
    private var badge: CGRect {
        let r = raised, turn = fan[0].turn, corner = CGPoint(x: r.width / 2, y: -r.height / 2).applying(CGAffineTransform(rotationAngle: turn)), f = UIFont.systemFont(ofSize: 17)
        let w = max(25, (("\(number)" as NSString).size(withAttributes: [.font: f]).width + 12).rounded(.up))
        return CGRect(x: r.midX + corner.x - w / 2, y: r.midY + moved + corner.y - 12.5, width: w, height: 25)
    }
    /// How the one at this place lies, as a test sees it
    private func fanned(_ i: Int, _ f: CGRect) -> CGRect { let (turn, by) = fan[i], s = larger(f), r = raised; return CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height).applying(CGAffineTransform(translationX: r.midX + by.x, y: r.midY + moved + by.y).rotated(by: turn)) }
    private func paint(_ looks: (own: Menus.Lifted, zero: CGPoint)?, _ from: CGRect, _ r: CGRect, _ lift: (DisplayList, CGFloat) -> Void, into list: DisplayList, _ scale: CGFloat) {
        let k = r.width / max(1, from.width), there = CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: r.midX - from.midX * k, ty: r.midY - from.midY * k)
        func placed(_ p: CGPath?) -> Outline? { looks.flatMap { l in p?.copy(using: [CGAffineTransform(translationX: l.zero.x, y: l.zero.y).concatenating(there)]) }.map { Outline.path($0) } }
        let shape = shown == nil ? placed(looks?.own.path) ?? .rounded(r, looks?.own.round ?? 15, smooth: true) : .rounded(r, 32, smooth: true), shade = CGColor(gray: 0, alpha: 0.3), ground = looks.map { Looks.ink($0.own.ground, traitCollection) }, isBare = shown == nil && (ground?.alpha ?? 0) < 1 && looks?.own.shadow == nil
        if isBare { list.layer(filters: [.shadow(.zero, 22, shade)]) } else { list.shadow(placed(looks?.own.shadow) ?? shape, .zero, sigma: 22, shade, hollow: looks?.own.shadow == nil) }
        if shown != nil { return }
        list.save()
        list.clip(shape)
        if let ground { list.fill(.rect(r), .color(ground)) }
        list.transform(there)
        lift(list, scale)
        list.restore()
        if isBare { list.restore() }
    }
    private var down: CGPoint?
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { down = t.first?.location(in: self) }
    /// A tap next to all of them sends them away; one on a menu that another covers leads back to it.
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) {
        guard let p = t.first?.location(in: self) else { return }
        // A finger that goes along over what the app shows does nothing.
        if let plate, let down, plate.frame.contains(down), hypot(p.x - down.x, p.y - down.y) > 10 { return }
        if let f = shown?.tapped, let plate, plate.frame.contains(p) { return f() }
        if let f = taken, raised.offsetBy(dx: 0, dy: moved).contains(p) { return f() }
        if panels.count > 1, panels.dropLast().contains(where: { $0.frame.contains(p) }) { back() } else if panels.last?.frame.contains(p) != true, cells?.frame.contains(p) != true { Menus.close() }
    }
    /// Fingers that were on the glass as it came, and where: they go on over its rows, and choose the one that they lift from.
    /// One that rests where it was does nothing, also if a row has come under it.
    private var held: [(touch: UITouch, from: CGPoint, slides: Bool)] = []
    private weak var under: UIControl?
    func has(_ t: UITouch) -> Bool { held.contains { $0.touch === t } }
    func follows(_ t: UITouch) {
        guard let i = held.firstIndex(where: { $0.touch === t }) else { return }
        let p = t.location(in: self), lifts = t.phase == .ended || t.phase == .cancelled
        if hypot(p.x - held[i].from.x, p.y - held[i].from.y) > 10 { held[i].slides = true }
        let row = held[i].slides && t.phase != .cancelled && (panels.last?.frame ?? cells?.frame)?.contains(p) == true ? sequence(first: super.hitTest(p, with: nil), next: { $0?.superview }).lazy.compactMap { $0 as? UIControl }.first { $0.isEnabled } : nil
        if row !== under { under?.isHighlighted = false; under = row; (row as? MenuRow)?.at = p; row?.isHighlighted = true }
        guard lifts else { return }
        held.remove(at: i)
        under = nil
        row?.isHighlighted = false
        row?.performPrimaryAction()
    }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        // On its way out it is in nobody's way.
        guard isUserInteractionEnabled else { return nil }
        // The menu of a selection takes no more than its own place: any other finger goes on to where it is, and the menu goes (see `landed`).
        if let cells { return cells.frame.contains(p) ? super.hitTest(p, with: event) : nil }
        if let last = panels.last, last.frame.contains(p) { return super.hitTest(p, with: event) }
        return bounds.contains(p) ? self : nil
    }
}

/// How a menu grows out of a button and goes back into it, as measured on Apple's: parts of the way at some moments, and evenly between them.
struct Growth {
    struct Step { let at: Double, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, bend: CGFloat, glass: CGFloat, ink: CGFloat, blur: CGFloat, size: CGFloat }
    private static func s(_ at: Double, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ bend: CGFloat, _ glass: CGFloat, _ ink: CGFloat, _ blur: CGFloat, _ size: CGFloat) -> Step { Step(at: at, x: x, y: y, w: w, h: h, bend: bend, glass: glass, ink: ink, blur: blur, size: size) }
    /// `x` and `y`: how far its middle is, and it goes too far down at first; `w` and `h`: its size;
    /// `bend`: how much of a drop it still is; then how much there is of the glass and the words, how far these are blurred, and their size.
    static let coming = [
        s(0, 0, 0, 0, 0, 1, 0, 0, 4, 1.2), s(0.038, 0.04, 0, 0.013, 0, 1, 0.15, 0, 4, 1.2), s(0.053, 0.067, 0.15, 0.047, 0, 1, 0.25, 0, 4, 1.2), s(0.07, 0.22, 0.44, 0.16, 0.25, 1, 0.35, 0, 4, 1.2),
        s(0.082, 0.52, 0.92, 0.434, 0.658, 1, 0.45, 0, 4, 1.2), s(0.098, 0.635, 1.1, 0.565, 0.826, 1, 0.5, 0, 4, 1.2), s(0.133, 0.735, 1.23, 0.68, 0.945, 1, 0.7, 0.05, 4, 1.2), s(0.15, 0.818, 1.29, 0.77, 1.017, 1, 0.8, 0.12, 4, 1.2),
        s(0.167, 0.885, 1.33, 0.843, 1.035, 1, 0.9, 0.25, 3.5, 1.2), s(0.183, 0.933, 1.33, 0.9, 1.035, 1, 0.95, 0.5, 2.5, 1.19), s(0.2, 0.973, 1.31, 0.94, 1.017, 1, 1, 0.7, 1.5, 1.18), s(0.217, 0.996, 1.28, 0.97, 0.995, 0.9, 1, 0.85, 0.7, 1.16),
        s(0.232, 1.014, 1.23, 0.989, 1, 0.7, 1, 0.95, 0.3, 1.145), s(0.248, 1.024, 1.17, 1.012, 1.005, 0.5, 1, 1, 0, 1.129), s(0.263, 1.027, 1.12, 1.025, 1.005, 0.33, 1, 1, 0, 1.095), s(0.28, 1.027, 1.08, 1.028, 1.005, 0.2, 1, 1, 0, 1.065),
        s(0.297, 1.027, 1.043, 1.028, 1.005, 0.1, 1, 1, 0, 1.045), s(0.313, 1.024, 1.032, 1.025, 1.005, 0, 1, 1, 0, 1.026), s(0.33, 1.02, 1.006, 1.022, 1.004, 0, 1, 1, 0, 1.012), s(0.363, 1.014, 0.995, 1.014, 1.003, 0, 1, 1, 0, 1.002),
        s(0.397, 1.006, 0.99, 1.008, 1, 0, 1, 1, 0, 1), s(0.43, 1.003, 0.993, 1.003, 1, 0, 1, 1, 0, 1), s(0.46, 1, 1, 1, 1, 0, 1, 1, 0, 1)]
    static let leaving = [
        s(0, 1, 1, 1, 1, 0, 1, 1, 0, 1), s(0.015, 0.99, 1.158, 0.98, 0.995, 0.15, 1, 0.9, 0.5, 1.01), s(0.025, 0.92, 1.283, 0.89, 1.005, 0.4, 0.95, 0.75, 1, 1.03), s(0.038, 0.76, 1.24, 0.667, 0.96, 0.7, 0.9, 0.4, 2, 1.05), s(0.072, 0.58, 1.04, 0.42, 0.75, 1, 0.7, 0, 4, 1.05),
        s(0.103, 0.5, 0.89, 0.3, 0.64, 1, 0.6, 0, 4, 1.05), s(0.122, 0.415, 0.71, 0.195, 0.565, 1, 0.5, 0, 4, 1.05), s(0.137, 0.35, 0.553, 0.1, 0.47, 1, 0.4, 0, 4, 1.05), s(0.153, 0.27, 0.41, 0.04, 0.39, 1, 0.3, 0, 4, 1.05), s(0.173, 0.17, 0.28, -0.015, 0.31, 1, 0.25, 0, 4, 1.05),
        s(0.203, 0.035, 0.08, -0.07, 0.15, 1, 0.15, 0, 4, 1.05), s(0.233, 0.02, -0.066, -0.04, 0.01, 1, 0.1, 0, 4, 1.05), s(0.268, 0.005, -0.08, -0.02, 0, 1, 0.05, 0, 4, 1.05), s(0.3, 0, -0.06, 0, 0, 1, 0, 0, 4, 1.05)]
    /// How far from its place a button is when it is seen again.
    static let back: [(at: Double, x: CGFloat, y: CGFloat)] = [(0.137, 10, -8.8), (0.173, 8, -8.3), (0.203, 5, -7.5), (0.233, 2.5, -6), (0.268, 1, -4.2), (0.3, 0.3, -3.3), (0.335, 0, -2), (0.37, 0, -1), (0.43, 0, 0)]
    static func at(_ t: Double, _ all: [Step]) -> Step {
        guard let i = all.firstIndex(where: { $0.at > t }) else { return all.last! }
        guard i > 0 else { return all[0] }
        let a = all[i - 1], b = all[i], k = CGFloat((t - a.at) / (b.at - a.at))
        func mix(_ x: CGFloat, _ y: CGFloat) -> CGFloat { x + (y - x) * k }
        return s(t, mix(a.x, b.x), mix(a.y, b.y), mix(a.w, b.w), mix(a.h, b.h), mix(a.bend, b.bend), mix(a.glass, b.glass), mix(a.ink, b.ink), mix(a.blur, b.blur), mix(a.size, b.size))
    }
}
/// One menu: rows on a plate of glass.
final class MenuPanel: UIView {
    static let wide: CGFloat = 250, most: CGFloat = 520, edge: CGFloat = 10, under: CGFloat = 0.972
    private enum Part { case row(UIMenuElement), title(String, top: Bool), document(UIDocumentProperties), name(String), line, gap, cells([UIMenuElement], MenuTiles.Kind), near, head(UIMenu) }
    private unowned let stage: MenuStage
    private let room = Room(), marked: Bool
    private final class Room: UIScrollView { var scrolls: (() -> Void)?; override func layoutSubviews() { super.layoutSubviews(); scrolls?() } }
    /// How far it has been scrolled
    var scrolled: CGFloat { room.contentOffset.y }
    let menu: UIMenu, isInside: Bool
    /// What it asks for and doesn't have yet.
    private(set) var late: [UIDeferredMenuElement] = []
    private var parts: [(part: Part, view: UIView?, high: CGFloat)] = [], isUnder = false
    /// The row that leads to the menu over this one.
    weak var opened: MenuRow?
    let high: CGFloat
    /// Over what it comes from, its rows go up from there: the first is the nearest.
    var turned = false { didSet { if oldValue != turned { setNeedsLayout() } } }
    init(_ m: UIMenu, _ s: MenuStage, inside: Bool = false) {
        (stage, menu, isInside) = (s, m, inside)
        var all: [Part] = [], late: [UIDeferredMenuElement] = []
        func line() {
            switch all.last {
            case nil, .line?, .gap?, .title(_, top: true)?, .document?: break
            case .cells(_, .palette)?: all.append(.gap)
            default: all.append(.line)
            }
        }
        func gather(_ m: UIMenu) {
            for e in m.children {
                if let n = e as? MenuName { all += [.name(n.title), .line]; continue }
                if let d = e as? UIDeferredMenuElement {
                    if let there = s.made(of: d) { gather(UIMenu(children: there)) } else { late.append(d); all.append(.row(d)) }
                    continue
                }
                guard let one = e as? UIMenu, one.options.contains(.displayInline) else { if !e.isGone { all.append(.row(e)) }; continue }
                if one.children.allSatisfy(\.isGone) { continue }
                let k = MenuTiles.Kind(one)
                // Nothing but room is over a palette.
                line()
                if k == .palette, case .line? = all.last { all[all.count - 1] = .gap }
                if !one.title.isEmpty { all.append(.title(one.title, top: false)) }
                if let k {
                    let seen = one.children.filter { !$0.isGone }, next = k == .palette ? seen.count : k == .medium ? 3 : 4
                    all.append(.cells(Array(seen.prefix(next)), k))
                    // Those that there is no room for are rows under them.
                    if seen.count > next { all.append(.near); all += seen[next...].map { .row($0) } }
                } else { gather(one) }
                line()
            }
        }
        if inside { all = [.head(m), .line] } else if let d = m.head { all = [.document(d)] } else if !m.title.isEmpty { all = [.title(m.title, top: true)] }
        gather(m)
        switch all.last { case .line?, .gap?: all.removeLast(); default: break }
        marked = all.contains { if case .row(let e) = $0 { return e.isOn }; return false }
        let nests = all.contains { if case .row(let e) = $0 { return e is UIMenu }; return false }
        // Where more than half of the rows between two lines have a picture, the words of the others stand under those of these.
        var aligned = Array(repeating: false, count: all.count), i = 0
        while i < all.count {
            var k = i, rows = 0, pictures = 0
            while k < all.count, case .row(let e) = all[k] { rows += 1; if e.seen != nil { pictures += 1 }; k += 1 }
            for n in i..<k { aligned[n] = 2 * pictures > rows }
            i = k + 1
        }
        var y = 2 * Self.edge, isHead = false
        for (n, p) in all.enumerated() {
            let v: UIView?, h: CGFloat
            switch p {
            case .row(let e): let r = MenuRow(e, s, marked: marked, aligned: aligned[n]); (v, h) = (r, r.fit(Self.wide))
            case .head(let m): let r = MenuRow(head: m, s); (v, h) = (r, r.fit(Self.wide))
            case .title(let t, let top): let l = MenuTitle(t, top: top, left: marked ? 43 : 28, right: nests ? 40 : 28); (v, h) = (l, l.fit(Self.wide))
            case .cells(let all, let k): let t = MenuTiles(all, k, s); (v, h) = (t, t.high)
            case .document(let d): (v, h) = (DocumentHead(d), DocumentHead.high)
            case .name(let n): (v, h) = (MenuNameHead(n), MenuNameHead.high)
            case .gap: (v, h) = (nil, 20)
            case .near: (v, h) = (nil, 10)
            case .line: (v, h) = (nil, isHead ? 20 : 21)
            }
            if case .head = p { isHead = true } else { isHead = false }
            parts.append((p, v, h))
            y += h
        }
        (high, self.late) = (y, late)
        super.init(frame: .zero)
        // Its bar keeps out of the round corners.
        room.verticalScrollIndicatorInsets = UIEdgeInsets(top: 30, left: 0, bottom: 30, right: 0)
        room.layer.masksToBounds = true
        addSubview(room)
        for p in parts.reversed() { if let v = p.view { room.addSubview(v) } }
        room.scrolls = { [weak self] in self?.stays() }
    }
    required init?(coder: NSCoder) { unready() }
    /// The title of all of it stays at the top while the rows go by under it.
    private func stays() {
        guard case .title(_, top: true)? = parts.first?.part, let t = parts[0].view as? MenuTitle else { return }
        let y = max(0, room.contentOffset.y)
        if t.frame.minY != y + Self.edge { t.frame.origin.y = y + Self.edge }
        if t.covers != (y > 0.3) { t.covers = y > 0.3 }
    }
    /// While it grows or goes: what out of, and whether back into it.
    private var growth: (swing: Swing, from: CGRect, goes: Bool)?
    var isGrowing: Bool { growth?.goes == false }
    func once(_ f: @escaping () -> Void) { growth?.swing.after(f) }
    /// The row of this one for the same element as that of another.
    func row(of e: UIMenuElement) -> MenuRow? { parts.lazy.compactMap { $0.view as? MenuRow }.first { $0.standsFor === e } }
    func row(like r: MenuRow) -> MenuRow? { parts.lazy.compactMap { $0.view as? MenuRow }.first { $0.stands(for: r) } }
    /// What doesn't fit says so once.
    func hints() { if high > over.height + 0.5 { room.flashScrollIndicators() } }
    func grow(_ r: CGRect, goes: Bool) {
        growth = (.menu, r, goes)
        room.layer.away = true
        setNeedsDisplay()
        if !goes { growth!.swing.after { [weak self] in guard let self, growth?.goes == false else { return }; growth = nil; room.layer.away = false; setNeedsDisplay(); hints() } }
    }
    private func paint(_ g: (swing: Swing, from: CGRect, goes: Bool), into list: DisplayList, dark: Bool, scale: CGFloat) {
        let s = Growth.at(g.swing.time, g.goes ? Growth.leaving : Growth.coming), r = g.from.offsetBy(dx: -frame.minX, dy: -frame.minY), small = CGSize(width: max(36, r.width / 2), height: min(36, max(24, r.height)))
        let w = small.width + (bounds.width - small.width) * s.w, h = small.height + (bounds.height - small.height) * s.h
        let x = r.midX + (bounds.midX - r.midX) * s.x, y = r.midY + (bounds.midY - r.midY) * s.y
        let drop = CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), end = min(32, min(w, h) / 2), shape = Outline.rounded(drop, end + (min(w, h) / 2 - end) * s.bend, smooth: true)
        if s.glass > 0 {
            list.layer(opacity: s.glass)
            Looks.glass(into: list, shape, dark: dark)
            list.restore()
        }
        guard s.ink > 0 else { return }
        list.save()
        list.clip(shape)
        // Its words take their light from the glass once they are all there.
        let parts = s.ink < 1 || s.blur > 0
        if parts { list.layer(opacity: s.ink, filters: s.blur > 0 ? [.blur(s.blur)] : []) }
        list.transform(CGAffineTransform(a: s.size, b: 0, c: 0, d: s.size, tx: x - bounds.midX * s.size, ty: y - bounds.midY * s.size))
        paintLines(into: list, dark: dark)
        room.layer.writeOwn(into: list, scale: scale)
        if parts { list.restore() }
        list.restore()
    }
    /// Where it is when no other covers it.
    private(set) var over = CGRect.zero
    /// Lines and titles are between its cells, as in any list: from the top to the bottom, and those of one place from one side to the other.
    fileprivate var asked: [NSObject] {
        var all: [(CGRect, NSObject)] = []
        func put(_ k: Kind, _ r: CGRect, _ inside: [NSObject] = []) { all.append((r, AskedPiece(room, k, r, in: inside))) }
        func box(_ r: CGRect) -> NSObject { AskedPiece(room, .other, r, in: []) }
        let wide = room.contentSize.width, leads = parts.contains { ($0.view as? MenuRow)?.leadsBack == true }
        for (i, y) in lines.enumerated() where !(leads && i == 0) { put(.other, CGRect(x: 24, y: y, width: wide - 48, height: 1)) }
        for p in parts {
            guard let v = p.view else { continue }
            let f = v.frame
            switch v {
            case let r as MenuRow where r.leadsBack:
                let head = CGRect(x: 0, y: 0, width: wide, height: f.maxY + 10), line = CGRect(x: 24, y: f.maxY + 10, width: wide - 48, height: 1)
                put(.other, head, [box(head), r, AskedPiece(room, .other, line, in: [box(line)])])
            case is MenuRow: put(.cell, f, [v])
            case let t as MenuTitle: let r = CGRect(x: 0, y: f.minY - 10, width: wide, height: t.words.height + 24.667); put(.other, r, [box(r), AskedPiece(room, .staticText, t.accessibilityLabel, t.mirrored(t.words).offsetBy(dx: 0, dy: f.minY))])
            case let t as MenuTiles: for (r, o) in t.asked { all.append((r.offsetBy(dx: f.minX, dy: f.minY), o)) }
            default: all.append((f, v))
            }
        }
        // The list makes those that are seen, and is as high as the screen.
        let seen = CGRect(x: 0, y: room.contentOffset.y, width: wide, height: stage.bounds.height)
        all.removeAll { !$0.0.intersects(seen) }
        let back = effectiveUserInterfaceLayoutDirection == .rightToLeft
        return all.sorted { a, b in abs(a.0.minY - b.0.minY) < 8 ? back ? a.0.maxX > b.0.maxX : a.0.minX < b.0.minX : a.0.minY < b.0.minY }.map(\.1)
    }
    /// Puts it there; one that another covers is a little smaller, and pale. `lean`: which side of it stays where it is, that over what it came from
    func put(_ r: CGRect, under: Bool, lean: CGFloat = 0.5, hangs: Bool? = nil) {
        over = r
        let k = under ? Self.under : 1
        frame = CGRect(x: r.minX + r.width * (1 - k) * lean, y: hangs ?? !turned ? r.minY : ((r.maxY - r.height * k) * 3).rounded() / 3, width: r.width * k, height: r.height * k)
        isUnder = under
        room.transform = .identity
        room.frame = CGRect(origin: .zero, size: r.size)
        room.transform = CGAffineTransform(scaleX: k, y: k)
        room.center = CGPoint(x: bounds.midX, y: bounds.midY)
        room.alpha = under ? 0.5 : 1
        (room.layer.cornerRadius, room.layer.cornerCurve) = (min(32, r.height / 2), .continuous)
        room.isScrollEnabled = high > r.height + 0.5
        room.showsVerticalScrollIndicator = !under
        room.contentSize = CGSize(width: r.width, height: high)
        // It begins at the end that is near to what it came from.
        if turned, !isPut, room.isScrollEnabled { room.contentOffset.y = high - r.height }
        isPut = true
        var y = Self.edge
        lines = []
        for p in turned ? upward : parts {
            if let v = p.view { v.frame = CGRect(x: 0, y: y, width: r.width, height: p.high) } else if case .line = p.part { lines.append(y + 10) }
            y += p.high
        }
        setNeedsDisplay()
    }
    /// The other way around, but for the titles: each stays over what it is the title of, and the one that leads back over all.
    private var upward: [(part: Part, view: UIView?, high: CGFloat)] {
        var first = isInside ? 2 : 0
        switch parts.first?.part { case .title(_, top: true)?, .document?: first = 1; case .name?: first = 2; default: break }
        var all: [(part: Part, view: UIView?, high: CGFloat)] = [], group = all
        for p in parts.dropFirst(first) {
            switch p.part {
            case .line, .gap: (all, group) = ([p] + group + all, [])
            case .title: group.insert(p, at: 0)
            // Those that stand side by side come first also so, and what of them has no room there follows as it was given.
            case _ where group.contains { if case .cells = $0.part { return true }; return false }: group.append(p)
            default: if case .title? = group.first?.part { group.insert(p, at: 1) } else { group.insert(p, at: 0) }
            }
        }
        return parts.prefix(first) + group + all
    }
    private var lines: [CGFloat] = [], isPut = false
    private let glow = Looks.Glow(0.155, spread: 92)
    fileprivate func touched(_ p: CGPoint?) { glow.show(p, on: self, min(32, bounds.height / 2)) }
    /// Where a row is on the stage, when nothing covers it.
    func place(of row: MenuRow) -> CGRect { stage.convert(row.bounds, from: row) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let dark = traitCollection.userInterfaceStyle == .dark, r = min(32, bounds.height / 2)
        if let growth { return paint(growth, into: list, dark: dark, scale: scale) }
        Looks.glass(into: list, .rounded(bounds, r, smooth: true), dark: dark)
        paintLines(into: list, dark: dark)
    }
    private func paintLines(into list: DisplayList, dark: Bool) {
        guard !lines.isEmpty else { return }
        let r = min(32, bounds.height / 2)
        let k = isUnder ? Self.under : 1, ink = CGColor(gray: dark ? 1 : 0, alpha: 0.08 * (isUnder ? 0.5 : 1))
        list.save()
        list.clip(.rounded(bounds, r, smooth: true))
        list.transform(CGAffineTransform(scaleX: k, y: k))
        let covered = (parts.first?.view as? MenuTitle).map { $0.covers ? $0.frame.height : -10 } ?? -10
        for y in lines where y - room.contentOffset.y > covered { list.fill(.rect(CGRect(x: 24, y: y - room.contentOffset.y, width: Self.wide - 48, height: 1)), .color(ink)) }
        list.restore()
    }
}
extension UIMenuElement {
    var flags: Attributes { (self as? UIAction)?.attributes ?? (self as? UICommand)?.attributes ?? [] }
    var isGone: Bool { flags.contains(.hidden) }
    var isOff: Bool { flags.contains(.disabled) }
    var isOn: Bool { mark != .off }
    var mark: State {
        get { (self as? UIAction)?.state ?? (self as? UICommand)?.state ?? .off }
        set { (self as? UIAction)?.state = newValue; (self as? UICommand)?.state = newValue }
    }
    var isRed: Bool { flags.contains(.destructive) || (self as? UIMenu)?.options.contains(.destructive) == true }
}
extension Looks {
    /// A symbol with its middle there, as near to a whole pixel as it goes.
    static func symbol(_ name: String, _ size: CGFloat, _ weight: UIFont.Weight, _ grade: Symbol.Scale = .medium, at p: CGPoint, _ ink: CGColor, turned: Bool = false, into list: DisplayList, scale: CGFloat) {
        let s = Symbol(name), look = Symbol.Look(size: size, weight: weight.rawValue, scale: grade), z = s.size(look)
        s.write(into: list, in: CGRect(x: ((p.x - z.width / 2) * scale).rounded() / scale, y: ((p.y - z.height / 2) * scale).rounded() / scale, width: z.width, height: z.height), look: look, .color(ink), turned: turned)
    }
    /// A picture of an app's in a row, no larger than 36 x 30: in the ink of the words if it is only a shape.
    static func menu(_ e: UIMenuElement?, _ t: UITraitCollection, _ i: UIImage, at p: CGPoint, into list: DisplayList, scale: CGFloat) {
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        let s = i.size, k = min(1, 36 / max(1, s.width), 30 / max(1, s.height)), r = CGRect(x: snap(p.x - s.width * k / 2), y: snap(p.y - s.height * k / 2), width: s.width * k, height: s.height * k)
        if i.renderingMode == .alwaysTemplate { menu(e, t, into: list) { i.write(into: list, in: r, tint: $0) } } else { i.write(into: list, in: r) }
    }
    /// Draws words or a picture of a menu, or its soft words, as a second line has them. What is soft or can't be chosen takes light
    /// from what is behind the glass, or gives it some in the dark, by the same for every colour; the red lets a little of it through.
    static func menu(_ e: UIMenuElement?, soft: Bool = false, _ t: UITraitCollection, into list: DisplayList, _ draw: (CGColor) -> Void) {
        let dark = t.userInterfaceStyle == .dark, off = e?.isOff == true || e is UIDeferredMenuElement
        if off || soft { lit(soft ? dark ? 0.302 : 0.4 : dark ? 0.2 : 0.3, dark: dark, into: list, draw) }
        else if e?.isRed != true { draw(CGColor(gray: dark ? 1 : 0, alpha: 0.96)) }
        else if dark {
            if list.isApart { return draw(CGColor(srgbRed: 1, green: 100 / 255, blue: 104 / 255, alpha: 1)) }
            draw(CGColor(gray: 0, alpha: 0.74))
            list.layer(blend: .plusLighter)
            draw(CGColor(srgbRed: 1, green: 74 / 255, blue: 76 / 255, alpha: 1))
            list.restore()
        } else { draw(CGColor(srgbRed: 1, green: 31 / 255, blue: 36 / 255, alpha: 0.89)) }
    }
}

/// A row with a mark, a picture, a title and a second line, or the title of a menu inside another, which leads back.
final class MenuRow: UIControl {
    static let high: CGFloat = 42, font = UIFont.systemFont(ofSize: 17), small = UIFont.systemFont(ofSize: 13)
    private unowned let stage: MenuStage
    private let own: UIMenuElement?, title: String, marked: Bool, aligned: Bool
    /// The picture of the menu that it is the head of
    private var picture: UIImage?
    private var image: UIImage? { own?.seen ?? picture }
    static func words(_ title: String, _ under: String?) -> String { [title, under ?? ""].filter { !$0.isEmpty }.joined(separator: String(system: ", ")) }
    init(_ e: UIMenuElement, _ s: MenuStage, marked: Bool, aligned: Bool = false) {
        (own, title, stage, self.marked, self.aligned) = (e, e.title, s, marked, aligned)
        super.init(frame: .zero)
        isEnabled = !e.isOff
        addAction(UIAction { [weak self] _ in guard let self else { return }; stage.choose(e, self) }, for: .primaryActionTriggered)
        if e is UIDeferredMenuElement { isEnabled = false; let w = UIActivityIndicatorView(style: .medium); wheel = w; w.startAnimating(); addSubview(w) }
    }
    init(head m: UIMenu, _ s: MenuStage) {
        (own, title, stage, marked, aligned) = (nil, m.title, s, false, false)
        picture = m.seen
        super.init(frame: .zero)
        addAction(UIAction { [weak s] _ in s?.back() }, for: .primaryActionTriggered)
    }
    required init?(coder: NSCoder) { unready() }
    /// What turns while nobody knows yet what is to be there.
    private var wheel: UIActivityIndicatorView?
    override func layoutSubviews() { super.layoutSubviews(); if let wheel { wheel.frame = mirrored(CGRect(x: left + 2, y: bounds.midY - 10, width: 20, height: 20)) } }
    func stands(for r: MenuRow) -> Bool { own != nil && own === r.own }
    override var standsFor: NSObject? { own }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? {
        var t: UIAccessibilityTraits = .button
        if own?.mark == .on { t.insert(.selected) }
        if !isEnabled { t.insert(.notEnabled) }
        return (Self.words(title, own?.subtitle), nil, t)
    }
    var leadsBack: Bool { own == nil }
    /// So far from where words begin
    private func across(_ x: CGFloat) -> CGFloat { mirrored(CGRect(x: x, y: 0, width: 0, height: 0)).minX }
    /// A picture has the middle of its letters, not its own, a little under the middle of the row.
    private func spot(_ n: String, _ size: CGFloat, _ weight: UIFont.Weight, _ x: CGFloat) -> CGRect { mirrored(Self.spot(n, size, weight, CGPoint(x: x, y: bounds.midY))) }
    static func spot(_ n: String, _ size: CGFloat, _ weight: UIFont.Weight, _ at: CGPoint) -> CGRect {
        let l = Symbol.Look(size: size, weight: weight.rawValue), s = Symbol(n).size(l), e = Symbol(n).insets(l)
        return CGRect(x: ((at.x - s.width / 2) * 3 - 0.01).rounded(.up) / 3, y: at.y + 1 / 6 + (e.bottom - e.top) / 2 - s.height / 2, width: s.width, height: s.height)
    }
    override var part: AskedPart? {
        var all: [NSObject] = []
        func add(_ n: String, _ label: String?, _ r: CGRect) { all.append(AskedPiece(self, .image, label, name: n, r)) }
        func picture(_ n: String, _ label: String?, _ size: CGSize, _ x: CGFloat) { all.append(AskedPiece(self, .image, label, name: n, mirrored(CGRect(x: x - size.width / 2, y: bounds.midY - size.height / 2, width: size.width, height: size.height)))) }
        if let own, own.isOn { let n = own.mark == .mixed ? "minus" : "checkmark"; add(n, SymbolWords.low(n), spot(n, 12, .semibold, 27.667)) }
        func shows(_ more: CGFloat) { if let n = image?.symbolName { add(n, SymbolWords.low(n), spot(n, 17, .regular, left + 12).insetBy(dx: -more / 2, dy: -more / 2)) } }
        // That of a head is there twice, the first a little larger.
        if leadsBack { shows(1 / 3) }
        if own is UIMenu { picture("chevron.forward", String(system: "Forward"), CGSize(width: 9.333, height: 12.667), bounds.maxX - 31) }
        if leadsBack { picture("chevron.forward", String(system: "Forward"), CGSize(width: 12.667, height: 9.333), bounds.maxX - 31) }
        shows(0)
        return AskedPart(.button, all, symbol: nil)
    }
    override var isHighlighted: Bool {
        didSet {
            guard oldValue != isHighlighted else { return }
            setNeedsDisplay()
            nearest(MenuPanel.self)?.touched(isHighlighted ? at : nil)
            if let own { own.highlightStateUpdateHandler?(own, isHighlighted) }
        }
    }
    /// Where the finger came down, in the window.
    fileprivate var at = CGPoint.zero
    override func touchesBegan(_ t: Set<UITouch>, with event: UIEvent?) { if let one = t.first { at = one.location(in: nil) }; super.touchesBegan(t, with: event) }
    private var left: CGFloat { marked ? 43 : 28 }
    /// How far its words are from there: there may be a picture before them, or one before those of its neighbours.
    private var indent: CGFloat { image == nil && !aligned ? 0 : 36 }
    private var texts: [(NSAttributedString, TextLines, UIFont)] {
        let f = own == nil ? UIFont.systemFont(ofSize: 17, weight: .semibold) : Self.font, room = MenuPanel.wide - 28 - left - indent - (own is UIMenu || own == nil ? 26 : 0)
        var all = [(title, f)]
        if let s = own?.subtitle, !s.isEmpty { all.append((s, Self.small)) }
        return all.map { s, f in let a = NSAttributedString(string: s, attributes: [.font: f]); return (a, a.lines(width: room, atMost: 2, font: f), f) }
    }
    /// Between a title and the second line there is a little room.
    private static let gap: CGFloat = 2.667
    func fit(_ w: CGFloat) -> CGFloat { let t = texts; return max(Self.high, (t.reduce(21.667 + (t.count > 1 ? Self.gap : 0)) { $0 + $1.1.size.height }).rounded()) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let texts = texts, mid = bounds.midY
        if isHighlighted { list.fill(.rounded(bounds.insetBy(dx: 10, dy: 0), 24, smooth: true), .color(traitCollection.userInterfaceStyle == .dark ? CGColor(gray: 1, alpha: 0.15) : CGColor(gray: 0, alpha: 0.107))) }
        let image = image, x = left + (own is UIDeferredMenuElement ? 36 : indent)
        if let image, image.symbolName == nil {
            let at = CGPoint(x: across(x - 24), y: mid), back = turns(image), room = CGRect(x: at.x - 18, y: at.y - 15, width: 36, height: 30)
            if back { list.mirror(in: room) }
            Looks.menu(own, traitCollection, image, at: at, into: list, scale: scale)
            if back { list.mirror(in: room) }
        }
        Looks.menu(own, traitCollection, into: list) { ink in
            func symbol(_ n: String, _ size: CGFloat, _ weight: UIFont.Weight, _ x: CGFloat, _ y: CGFloat = mid, turned: Bool = false) { Looks.symbol(n, size, weight, at: CGPoint(x: x, y: y), ink, turned: turned, into: list, scale: scale) }
            func placed(_ n: String, _ size: CGFloat, _ weight: UIFont.Weight, _ x: CGFloat, turned: Bool = false) { let r = spot(n, size, weight, x); symbol(n, size, weight, r.midX, r.midY, turned: turned) }
            if let own, own.isOn { placed(own.mark == .mixed ? "minus" : "checkmark", 12, .semibold, 27.667) }
            if let n = image?.symbolName { placed(n, 17, own == nil ? .semibold : .regular, x - 24, turned: turns(image)) }
            if let (s, l, f) = texts.first { s.write(l, at: mirrored(CGRect(origin: CGPoint(x: x, y: 32 / 3), size: l.size)).origin, font: f, color: ink, into: list) }
            if own is UIMenu { symbol(across(0) > 0 ? "chevron.left" : "chevron.right", 11.4, .heavy, across(bounds.maxX - 31)) }
            if own == nil { symbol("chevron.down", 11.8, .heavy, across(bounds.maxX - 31), mid + 5 / 6) }
        }
        if texts.count > 1 {
            let (s, l, f) = texts[1], y = 32 / 3 + texts[0].1.size.height + Self.gap
            Looks.menu(own, soft: true, traitCollection, into: list) { s.write(l, at: mirrored(CGRect(origin: CGPoint(x: x, y: y), size: l.size)).origin, font: f, color: $0, into: list) }
        }
    }
}
/// What a part of a menu is about.
private final class MenuTitle: UIView {
    private let own: String, font = UIFont.systemFont(ofSize: 13, weight: .medium), top: Bool, left: CGFloat, right: CGFloat
    /// Where a menu opens out of a row, the arrow's room is kept free.
    init(_ s: String, top: Bool, left: CGFloat, right: CGFloat) { (own, self.top, self.left, self.right) = (s, top, left, right); super.init(frame: .zero); isUserInteractionEnabled = false }
    required init?(coder: NSCoder) { unready() }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (own, nil, [.staticText, .header]) }
    private var text: (NSAttributedString, TextLines) { let a = NSAttributedString(string: own, attributes: [.font: font]); return (a, a.lines(width: MenuPanel.wide - left - right, atMost: 2, font: font)) }
    /// Where a test finds its words, lower than they are
    var words: CGRect { CGRect(x: left, y: top ? 10 : 2, width: MenuPanel.wide - left - right, height: (text.1.size.height * 3).rounded(.up) / 3) }
    /// The title of the whole menu has more room over it than that of a part.
    func fit(_ w: CGFloat) -> CGFloat { words.height + (top ? 24.667 : 12.667) }
    /// Rows are under it: they are blurred there, and it ends with a line.
    var covers = false { didSet { setNeedsDisplay() } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let (a, l) = text
        if covers {
            let r = CGRect(x: 0, y: -MenuPanel.edge, width: bounds.width, height: bounds.height), dark = traitCollection.userInterfaceStyle == .dark
            list.backdrop([.blur(5), .tone(ListTone(1, dark ? [0.09, 0.35, 0, 0] : [0.7, 0.3, 0, 0]))], in: .rect(r))
            list.fill(.rect(CGRect(x: 0, y: r.maxY - 1 / 3, width: r.width, height: 1 / 3)), .color(CGColor(gray: dark ? 1 : 0, alpha: 0.1)))
        }
        Looks.menu(nil, soft: true, traitCollection, into: list) { a.write(l, at: mirrored(CGRect(origin: CGPoint(x: left, y: top ? 10 : 5 / 3), size: l.size)).origin, font: font, color: $0, into: list) }
    }
}
/// Several next to one another: a picture over a word, only pictures where they are small, and those of a palette, which are to be told apart
/// by what they look like.
private final class MenuTiles: UIView {
    enum Kind {
        case medium, small, palette
        @MainActor init?(_ m: UIMenu) {
            if m.options.contains(.displayAsPalette) { self = .palette } else if m.preferredElementSize == .small { self = .small } else if m.preferredElementSize == .medium { self = .medium } else { return nil }
        }
    }
    private let all: [MenuTile], kind: Kind
    /// Of a palette only six are seen at once: the others come with a finger.
    private let strip: UIScrollView?
    init(_ e: [UIMenuElement], _ k: Kind, _ s: MenuStage) {
        kind = k
        all = e.map { MenuTile($0, k, s) }
        strip = k == .palette && e.count > Self.most ? UIScrollView() : nil
        super.init(frame: .zero)
        if let strip { strip.clipsToBounds = false; strip.showsHorizontalScrollIndicator = false; strip.showsVerticalScrollIndicator = false; strip.contentInsetAdjustmentBehavior = .never; addSubview(strip) }
        for v in all { (strip ?? self).addSubview(v) }
    }
    private static let most = 6
    required init?(coder: NSCoder) { unready() }
    var high: CGFloat { switch kind { case .medium: 57; case .small: 95 / 3; case .palette: 34 } }
    override func layoutSubviews() {
        super.layoutSubviews()
        let (edge, w) = measures
        if let strip, strip.frame != bounds { strip.frame = bounds; strip.contentSize = CGSize(width: 2 * edge + CGFloat(all.count) * w, height: bounds.height); if effectiveUserInterfaceLayoutDirection == .rightToLeft { strip.contentOffset.x = strip.contentSize.width - bounds.width } }
        let whole = strip.map { CGRect(origin: .zero, size: $0.contentSize) } ?? bounds
        for (i, v) in all.enumerated() { v.frame = mirrored(CGRect(x: edge + CGFloat(i) * w, y: 0, width: i == all.count - 1 && kind != .palette ? bounds.width - 2 * edge - CGFloat(i) * w : w, height: bounds.height), in: whole) }
    }
    /// Few of a palette have as much room between them as at the sides, and more of them stand closer.
    private var measures: (edge: CGFloat, wide: CGFloat) {
        let w = bounds.width, n = CGFloat(max(1, min(all.count, kind == .palette ? Self.most : all.count)))
        guard kind == .palette else { return (8, ((w - 16) / n * 3).rounded(.down) / 3) }
        let one = n < 4 ? (w / (n + 1) * 3).rounded() / 3 : n < 5 ? (w - 70 / 3) / 4 : n < 6 ? (w - 110 / 3) / 5 : 38
        return ((((w - n * one) / 2) * 3 + 0.01).rounded() / 3, one)
    }
    /// A palette is a list of its own, which goes to the side.
    fileprivate var asked: [(CGRect, NSObject)] {
        let off = strip?.contentOffset.x ?? 0, edge = measures.edge, all = all.filter { $0.frame.maxX > off && $0.frame.minX < off + bounds.width }.map { v in let r = v.frame.insetBy(dx: 0, dy: -10).offsetBy(dx: -off, dy: 0); return (r, AskedPiece(self, .cell, nil, r, in: [v] + (v.back.map { [AskedPiece(v, .other, $0, in: [])] } ?? []), selected: v.back != nil)) }
        guard kind == .palette, let a = all.first else { return all }
        let r = CGRect(x: edge, y: a.0.minY, width: CGFloat(min(self.all.count, Self.most)) * a.0.width, height: a.0.height)
        return [(r, AskedPiece(self, .scrollView, r, in: all.map(\.1)))]
    }
    /// A finger may come down in the room over and under them too.
    override func point(inside p: CGPoint, with event: UIEvent?) -> Bool { bounds.insetBy(dx: 0, dy: -10).contains(p) }
}
private final class MenuTile: UIControl {
    private let own: UIMenuElement, kind: MenuTiles.Kind
    init(_ e: UIMenuElement, _ k: MenuTiles.Kind, _ s: MenuStage) { (own, kind) = (e, k); super.init(frame: .zero); isEnabled = !e.isOff; addAction(UIAction { [weak s] _ in s?.choose(e, nil) }, for: .primaryActionTriggered) }
    required init?(coder: NSCoder) { unready() }
    override func point(inside p: CGPoint, with event: UIEvent?) -> Bool { bounds.insetBy(dx: 0, dy: -10).contains(p) }
    override var standsFor: NSObject? { own }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? {
        var t: UIAccessibilityTraits = .button
        if own.isOn { t.insert(.selected) }
        if !isEnabled { t.insert(.notEnabled) }
        return (MenuRow.words(own.title, own.subtitle), nil, t)
    }
    /// The middle of its picture; of a small one the picture is as wide as there is room for it.
    private var middle: CGPoint { CGPoint(x: bounds.midX, y: kind == .medium ? 18 : bounds.midY) }
    private func spot(_ n: String) -> CGRect {
        var r = MenuRow.spot(n, 17, .regular, middle)
        if kind != .medium { r.origin.y = ((convert(r.origin, to: nil).y + 0.01) * 3).rounded(.down) / 3 - convert(CGPoint.zero, to: nil).y }
        return r
    }
    /// What is behind one that is chosen
    var back: CGRect? {
        guard own.isOn, !own.isBare else { return nil }
        return switch kind { case .palette: CGRect(x: ((bounds.midX - 19) * 3).rounded() / 3, y: -2, width: 38, height: 38); case .small, .medium: bounds.insetBy(dx: 2, dy: 0) }
    }
    override var part: AskedPart? {
        var all: [NSObject] = []
        if let n = own.seen?.symbolName {
            var r = spot(n)
            if kind == .small { (r.origin.x, r.size.width) = (10, bounds.width - 20) }
            all = [AskedPiece(self, .image, SymbolWords.low(n), name: n, r)]
        }
        return AskedPart(.button, all, frame: convert(bounds.insetBy(dx: 0, dy: -10), to: nil), symbol: nil)
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let words = kind != .medium, f = words ? UIFont.systemFont(ofSize: 17) : UIFont.systemFont(ofSize: 12, weight: .medium), s = NSAttributedString(string: own.title, attributes: [.font: f]), m = middle
        let image = own.seen
        if let back { list.fill(kind != .small ? .rounded(back, kind == .medium ? 22 : 8, smooth: true) : Looks.capsule(back), .color(traitCollection.userInterfaceStyle == .dark ? CGColor(gray: 1, alpha: 0.15) : CGColor(gray: 0, alpha: 0.122))) }
        if let image, image.symbolName == nil {
            Looks.menu(own, traitCollection, image, at: CGPoint(x: m.x, y: kind == .medium ? m.y : spot("circle").midY), into: list, scale: scale)
        }
        Looks.menu(own, traitCollection, into: list) { ink in
            if let n = image?.symbolName { let r = spot(n); Looks.symbol(n, 17, .regular, at: CGPoint(x: r.midX, y: r.midY), image!.renderingMode == .alwaysOriginal ? image!.tint?.resolvedColor(with: traitCollection).cgColor ?? ink : ink, turned: turns(image), into: list, scale: scale) }
            guard kind == .medium || image == nil else { return }
            let l = s.lines(width: bounds.width - 8, atMost: 1, font: f)
            s.write(l, at: CGPoint(x: ((bounds.midX - l.size.width / 2) * scale).rounded() / scale, y: words || image == nil ? bounds.midY - l.size.height / 2 : 35), font: f, color: ink, into: list)
        }
    }
}

/// The menu of a selection: as many of its words as there is room for, and an arrow to all of them where there are more.
final class MenuCells: UIView {
    private let all: [MenuCell], arrow = UIControl()
    private var shown: [MenuCell] = [], round = CGRect.zero
    init(_ m: UIMenu, _ s: MenuStage) {
        func flat(_ m: UIMenu) -> [UIMenuElement] { m.children.flatMap { e -> [UIMenuElement] in if let i = e as? UIMenu, i.options.contains(.displayInline) { return flat(i) }; return e.isGone ? [] : [e] } }
        all = flat(m).map { MenuCell($0, s) }
        super.init(frame: .zero)
        all.forEach(addSubview)
        arrow.accessibilityLabel = String(system: "Forward")
        arrow.addAction(UIAction { [weak self, weak s] _ in if let self, let s { s.more(convert(round, to: s)) } }, for: .primaryActionTriggered)
    }
    required init?(coder: NSCoder) { unready() }
    /// A test finds its words, and a button at each end to go on, whether there is more or not.
    var asked: [NSObject] {
        func page(_ name: String, _ x: CGFloat) -> NSObject { AskedPiece(self, .button, name, CGRect(x: x, y: bounds.midY - 18, width: 36, height: 36)) }
        // They stand at both ends of the words, the one that goes on a little over them where there are more.
        let names = [String(system: "Previous Page"), String(system: "Next Page")], over: CGFloat = arrow.superview == nil ? 0 : 2, ends = (shown.map(\.frame.minX).min() ?? 4, shown.map(\.frame.maxX).max() ?? bounds.width - 4)
        let pages = [page(names[isBack ? 1 : 0], ends.0 - 35 + (isBack ? over : 0)), page(names[isBack ? 0 : 1], ends.1 - (isBack ? 0 : over))]
        guard Asked.isDeep else { return [AskedPiece(self, .collectionView, bounds, in: shown.map(\.asked))] + pages }
        // Between two of them is a line, and what they are in is less wide than their glass.
        func box(_ r: CGRect, _ all: [NSObject] = []) -> NSObject { AskedPiece(self, .other, r, in: all) }
        let less = CGRect(x: 0, y: 0, width: bounds.width - 8, height: bounds.height)
        let words = shown.enumerated().flatMap { i, c in let x = edge(c); return (i == 0 ? [] : [box(CGRect(x: x, y: 0, width: 1, height: bounds.height), [box(CGRect(x: x, y: 13, width: 1, height: bounds.height - 26))])]) + [c.asked] }
        let own = box(less, [box(less.offsetBy(dx: 4, dy: 0), [AskedPiece(self, .collectionView, bounds, in: words)])] + pages + [box(.zero, [box(.zero)])])
        return [box(less, [box(bounds, [own, Shells.glass(bounds) { AskedPiece(self, .other, $0, in: $1) }])])]
    }
    private var isBack: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    /// The line before one of them
    private func edge(_ c: MenuCell) -> CGFloat { isBack ? c.frame.maxX - 1 : c.frame.minX }
    func place(_ from: CGRect, in room: CGRect, wished: Bool?) {
        let most = room.width - 32, high = MenuCell.font.lineHeight.rounded() + 26, size: CGFloat = 36
        func wide(_ n: Int) -> CGFloat { let w = all[0..<n].reduce(8) { $0 + $1.wide }; return n < all.count ? (w + size - 2.01).rounded(.up) : w }
        let n = (1...max(1, all.count)).last { $0 <= all.count && wide($0) <= most } ?? min(1, all.count), w = wide(n)
        shown = Array(all[0..<n])
        // Under what is in the upper half of the screen, and over the rest.
        let over = min(from.minY - 16, room.maxY) - high, under = from.maxY + 15, up = under + high > room.maxY || (wished ?? (from.midY > (superview?.bounds.midY ?? 0))) && over >= room.minY
        let x = max(room.minX + 16, min(room.maxX - 16 - w, from.midX - w / 2 + 4))
        frame = CGRect(x: (x * 3).rounded() / 3, y: ((up ? over : under) * 3).rounded() / 3, width: w, height: high)
        var at: CGFloat = 4
        for (i, c) in all.enumerated() { c.isHidden = i >= n; if i < n { let end = at + c.wide; c.frame = mirrored(CGRect(x: at, y: 0, width: end - at, height: high)); at = end } }
        round = mirrored(CGRect(x: w - 13 / 3 - size, y: (high - size) / 2, width: size, height: size))
        arrow.frame = round
        if n < all.count { addSubview(arrow) } else { arrow.removeFromSuperview() }
        setNeedsDisplay()
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let dark = traitCollection.userInterfaceStyle == .dark
        Looks.glass(into: list, Looks.capsule(bounds), dark: dark)
        for c in shown.dropFirst() { list.fill(.rect(CGRect(x: edge(c), y: 13, width: 1, height: bounds.height - 26)), .color(CGColor(gray: dark ? 1 : 0, alpha: dark ? 0.13 : 0.1))) }
        guard arrow.superview != nil else { return }
        list.fill(.ellipse(round), .color(CGColor(gray: dark ? 1 : 0, alpha: dark ? 0.052 : 0.041)))
        Looks.menu(nil, traitCollection, into: list) { Looks.symbol(isBack ? "chevron.left" : "chevron.right", MenuCell.font.pointSize, .semibold, at: CGPoint(x: round.midX + (isBack ? -1 : 1), y: round.midY), $0, into: list, scale: scale) }
    }
}
private final class MenuCell: UIControl {
    static let font = UIFont.own(.subheadline)
    private let own: UIMenuElement, text: NSAttributedString, lines: TextLines
    var wide: CGFloat { (own.title.isEmpty ? 24 : (lines.size.width * 3 - 0.001).rounded(.up) / 3) + 32 }
    init(_ e: UIMenuElement, _ s: MenuStage) {
        (own, text) = (e, NSAttributedString(string: e.title, attributes: [.font: Self.font]))
        lines = text.lines(font: Self.font)
        super.init(frame: .zero)
        isEnabled = !e.isOff
        addAction(UIAction { [weak s] _ in s?.choose(e, nil) }, for: .primaryActionTriggered)
    }
    required init?(coder: NSCoder) { unready() }
    override var standsFor: NSObject? { own }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (own.title, nil, isEnabled ? .button : [.button, .notEnabled]) }
    var asked: NSObject {
        let r = CGRect(x: 16, y: 13, width: bounds.width - 32, height: bounds.height - 26)
        var words = own.title.isEmpty ? [] : [AskedPiece(self, .staticText, own.title, r)]
        // The one that pastes is the system's own button, whose picture is there without a width.
        if !words.isEmpty, (own as? UICommand)?.action == Selector("paste:"), let i = UIImage(systemName: "document.on.clipboard") {
            words.insert(AskedPiece(self, .image, i.accessibilityLabel, name: i.accessibilityIdentifier, CGRect(x: 16, y: bounds.midY - 32 / 3.0, width: 0, height: 64 / 3.0)), at: 0)
        }
        return AskedPiece(self, .menuItem, own.title, bounds, in: words.isEmpty || !Asked.isDeep ? words : [AskedPiece(self, .other, r, in: words)], enabled: isEnabled)
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        Looks.menu(own, traitCollection, into: list) { ink in
            if own.title.isEmpty, let n = own.image?.symbolName { Looks.symbol(n, 17, .regular, at: CGPoint(x: bounds.midX, y: bounds.midY), ink, into: list, scale: scale) }
            else { text.write(lines, at: CGPoint(x: 16, y: 13), font: Self.font, color: ink, into: list) }
        }
    }
}
