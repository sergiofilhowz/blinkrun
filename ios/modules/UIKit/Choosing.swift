@_spi(Modules) import QuartzCore
import CoreGraphics
import Foundation

// What a finger does to text: a tap puts the caret at the end of a word that is nearest, two choose the word and three the
// paragraph; one that stays down takes the caret along; and what is chosen has a handle at both ends.

/// A view or a field of the system whose text can be chosen.
@MainActor protocol Choosable: UIView, UITextInput {
    var whole: NSString { get }
    var chosen: NSRange { get set }
    /// Whether there is a caret; and whether words can be chosen at all.
    var takesCaret: Bool { get }
    var takesChoice: Bool { get }
    func edge(_ i: Int) -> CGRect
    func parts(_ r: NSRange) -> [CGRect]
    func letters(_ r: NSRange, into list: DisplayList, scale: CGFloat)
    /// Chooses without a word to the app, which is told later, by `tells`.
    func moves(to r: NSRange)
    /// Puts some of its words at another place, also without a word to the app.
    func carry(_ r: NSRange, to i: Int)
    func tells(change: Bool)
    /// The app's say in the menu.
    func menu(_ usual: [UIMenuElement]) -> UIMenu?
}

@MainActor final class Choosing {
    private unowned let own: any Choosable
    private let tap = UITapGestureRecognizer(target: nil, action: nil), hold = UILongPressGestureRecognizer(target: nil, action: nil)
    /// The handles, over all that is in the window.
    private var ends: ChoiceEnds?, loupe: Loupe?
    /// The finger that is down is for a link, and not for the words.
    private var isItems = false
    private var isOpen = false, came: CFTimeInterval = 0, shut: CFTimeInterval = 0, drag: Dragging?
    init(_ v: any Choosable) {
        own = v
        for g in [tap, hold] { g.cancelsTouchesInView = false; v.addGestureRecognizer(g) }
        tap.ear = { [weak self] in self?.tapped() }
        hold.ear = { [weak self] in self?.holds() }
    }

    private func index(_ p: CGPoint) -> Int { (own.closestPosition(to: p) as? Place)?.at ?? 0 }
    private func isWord(_ i: Int) -> Bool {
        guard i >= 0, i < own.whole.length else { return false }
        let c = own.whole.character(at: i)
        // The halves of what lies outside of the first plane belong together, and so do accents and apostrophes with their letters.
        guard let u = Unicode.Scalar(c) else { return true }
        return u.properties.isAlphabetic || u.properties.numericType != nil || u.properties.generalCategory == .nonspacingMark || c == 0x27 || c == 0x2019
    }
    /// The word that a place is in or next to.
    func word(_ i: Int) -> NSRange {
        if own.isSecureTextEntry { return NSRange(location: 0, length: own.whole.length) }
        var a = i, b = i
        while isWord(a - 1) { a -= 1 }
        while isWord(b) { b += 1 }
        return NSRange(location: a, length: b - a)
    }
    /// Where the caret goes for a tap: to the nearest end of the word. A finger is taken to mean a place some points to the right of it.
    private func stop(_ at: CGPoint) -> Int {
        let p = CGPoint(x: at.x + 8, y: at.y)
        let i = index(p), w = word(i)
        guard w.length > 0 else { return i }
        let a = own.edge(w.location), b = own.edge(NSMaxRange(w))
        return abs(a.midY - b.midY) < 1 && abs(p.x - a.midX) < abs(p.x - b.midX) ? w.location : NSMaxRange(w)
    }

    /// The text has the keyboard from now on.
    func comes() { came = CACurrentMediaTime(); shows() }
    func goes() { close(); shows() }
    private func tapped() {
        guard own.takesChoice, let f = tap.fingers.first else { return }
        // The button that clears it, or one of the app's beside the words, has the finger for itself.
        if let v = own.hitTest(f.location(in: own), with: nil), v !== own, v is UIControl { return }
        let p = f.location(in: own), had = own.isFirstResponder && CACurrentMediaTime() - came > 0.05
        switch f.tapCount {
        case 1:
            if let t = own as? UITextView, let i = t.item(at: p) { return t.takes(i) }
            guard own.takesCaret else { return own.chosen.length > 0 && inside(p) ? turn() : clear() }
            if !own.isFirstResponder, !own.becomeFirstResponder() { return }
            if had, own.chosen.length > 0, inside(p) { return turn() }
            let to = stop(p)
            if had, own.chosen.length == 0, own.chosen.location == to { return turn() }
            close()
            own.chosen = NSRange(location: to, length: 0)
        case 2: choose(word(index(p)))
        default: choose(own.whole.paragraphRange(for: NSRange(location: min(index(p), own.whole.length), length: 0)))
        }
    }
    private func inside(_ p: CGPoint) -> Bool { own.parts(own.chosen).contains { $0.contains(p) } }
    private func clear() { close(); own.chosen = NSRange(location: own.chosen.location, length: 0) }
    private func choose(_ r: NSRange) {
        guard own.isFirstResponder || own.becomeFirstResponder() else { return }
        if r.length > 0 { own.chosen = r }
        open()
    }
    private func holds() {
        guard own.takesChoice, let f = hold.fingers.first else { return }
        let p = f.location(in: own)
        if isItems { if hold.state != .changed { isItems = false }; return }
        if hold.state == .began, let t = own as? UITextView, let i = t.item(at: p) { isItems = true; return t.opens(i) }
        if hold.state == .began, own.isFirstResponder, own.chosen.length > 0, inside(p), let ends {
            // Near an end the finger has that, and elsewhere the words themselves, if the app gives them.
            if ends.takes(ends.convert(p, from: own)) { return }
            if let d = TextDrag.take(own) {
                close()
                // The finger is over for the text, which would have the keyboard again as it lifts.
                (drag, hold.cancelsTouchesInView) = (d, true)
                d.lift(at: f.location(in: nil))
                return
            }
        }
        if let d = drag {
            let at = f.location(in: nil)
            switch hold.state {
            case .changed: return d.go(to: at)
            case .ended: d.go(to: at); d.drop()
            default: d.cancel()
            }
            (drag, hold.cancelsTouchesInView) = (nil, false)
            return
        }
        if let ends, ends.isHeld { return hold.state == .changed ? ends.goes(ends.convert(p, from: own)) : ends.lets() }
        switch hold.state {
        case .began, .changed:
            guard own.isFirstResponder || own.becomeFirstResponder() else { return }
            close()
            if own.takesCaret { own.chosen = NSRange(location: index(p), length: 0) }
            else {
                let w = word(index(p)), was = own.chosen
                if hold.state == .began || was.length == 0 { own.chosen = w } else { let a = min(was.location, w.location); own.chosen = NSRange(location: a, length: max(NSMaxRange(w), hold.state == .began ? 0 : NSMaxRange(was)) - a) }
            }
            look(at: own.edge(index(p)), p)
        default:
            look(at: nil)
            open()
        }
    }
    /// The glass over the finger, at a line of the text; or none, as when the finger is far from that line.
    func look(at r: CGRect?, _ finger: CGPoint = .zero) {
        guard let r, let w = own.window, abs(finger.y - r.midY) < 31 else { loupe?.goes(); loupe = nil; return }
        let l = loupe ?? Loupe()
        if loupe == nil { loupe = l; w.addSubview(l); l.comes() }
        l.at = own.convert(CGPoint(x: finger.x, y: r.midY), to: w)
    }

    // MARK: The menu
    /// The finger that lands next to the menu has closed it already.
    private func turn() { if isOpen { close() } else if CACurrentMediaTime() - shut > 0.6 { open() } }
    func close() { if isOpen { isOpen = false; Menus.close() } }
    func open() {
        guard own.window != nil else { return }
        close()
        func can(_ title: String, _ symbol: String, _ s: Selector) -> UIMenuElement? { own.canPerformAction(s, withSender: nil) ? UICommand(title: title, image: UIImage(systemName: symbol), action: s) : nil }
        func later(_ title: String, _ symbol: String, _ what: String) -> UIMenuElement { UIAction(title: title, image: UIImage(systemName: symbol)) { _ in unready(what) as Void } }
        func inner(_ title: String, _ symbol: String, _ what: String) -> UIMenuElement { UIMenu(title: title, image: UIImage(systemName: symbol), children: [later(title, symbol, what)]) }
        let some = own.chosen.length > 0, word = some && own is UITextView && word(own.chosen.location) == own.chosen
        var edits = [can("Cut", "scissors", Selector("cut:")), can("Copy", "doc.on.doc", Selector("copy:"))]
        if UIPasteboard.general.hasStrings { edits.append(can("Paste", "doc.on.clipboard", Selector("paste:"))) }
        if !some { edits += [can("Select", "character.cursor.ibeam", Selector("select:")), can("Select All", "character.textbox", Selector("selectAll:"))] }
        var groups = [edits.compactMap { $0 }]
        if own.takesCaret { groups.append((word ? [inner("Replace…", "character.cursor.ibeam", "other words for a chosen one")] : []) + [inner("AutoFill", "rectangle.and.pencil.and.ellipsis", "filling in by the system")]) }
        if some {
            groups.append([later("Look Up", "info.circle", "looking up a word"), later("Translate", "translate", "a translation"), later("Search Web", "magnifyingglass", "a search in the web for a word")])
            groups.append([later("Share…", "square.and.arrow.up", "sharing a word")])
        }
        let all: [UIMenuElement] = groups.enumerated().filter { !$0.element.isEmpty }.map { UIMenu(options: .displayInline, preferredElementSize: $0.offset == 0 ? .medium : .large, children: $0.element) }
        guard let m = own.menu(all), !m.children.isEmpty else { return }
        var r = some ? own.parts(own.chosen).reduce(CGRect.null) { $0.union($1) } : own.edge(own.chosen.location)
        r = r.intersection(own.bounds)
        if r.isNull { return }
        isOpen = true
        Menus.words(m, at: r, of: own, by: own) { [weak self] in self?.isOpen = false; self?.shut = CACurrentMediaTime() }
    }

    // MARK: The handles
    /// Puts them there, or takes them away, by what is chosen now.
    func shows() {
        guard own.isFirstResponder, own.takesChoice, own.chosen.length > 0 || ends?.isHeld == true, let w = own.window else { ends?.removeFromSuperview(); ends = nil; return }
        if let ends { return ends.setNeedsDisplay() }
        let e = ChoiceEnds(own, self)
        ends = e
        e.frame = w.bounds
        w.addSubview(e)
    }
}

/// A line and a dot at both ends of what is chosen, which a finger can take.
final class ChoiceEnds: UIView {
    private unowned let own: any Choosable, by: Choosing
    /// The size of a dot, and how far its middle is from the line.
    private static let round: CGFloat = 16.5, off: CGFloat = 5.08
    init(_ v: any Choosable, _ c: Choosing) { (own, by) = (v, c); super.init(frame: .zero); isOpaque = false; autoresizingMask = [.flexibleWidth, .flexibleHeight] }
    required init?(coder: NSCoder) { unready() }
    /// The lines in this view's space: none for an end that has scrolled out of sight.
    private var lines: (CGRect?, CGRect?) {
        let all = own.parts(own.chosen), room = own.bounds.insetBy(dx: -2, dy: -2)
        func line(_ r: CGRect?, _ x: (CGRect) -> CGFloat) -> CGRect? { guard let r else { return nil }; let l = CGRect(x: x(r), y: r.minY, width: 2, height: r.height); return room.contains(CGPoint(x: l.midX, y: l.midY)) ? own.convert(l, to: self) : nil }
        return (line(all.first) { $0.minX }, line(all.last) { $0.maxX - 1 })
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let ink = Looks.handleInk(own), (a, b) = lines
        func end(_ at: CGRect, _ y: CGFloat) {
            let r = CGRect(x: (at.minX * scale).rounded() / scale, y: at.minY, width: at.width, height: at.height)
            let dot = Outline.ellipse(CGRect(x: r.midX - Self.round / 2, y: y - Self.round / 2, width: Self.round, height: Self.round))
            list.shadow(dot, CGSize(width: 0, height: 2), sigma: 8, CGColor(gray: 0, alpha: 0.28), hollow: false)
            list.fill(Looks.capsule(r), .color(ink))
            list.fill(dot, .color(ink))
        }
        if let a { end(a, a.minY - Self.off) }
        if let b { end(b, b.maxY + Self.off) }
    }
    private var grip: Grip?
    /// The end that stays, and how far the finger is from the one that it took.
    private struct Grip { let stays: Int, by: CGPoint, was: NSRange; var moves = false }
    var isHeld: Bool { grip != nil }
    private func near(_ p: CGPoint, _ most: CGFloat = 22) -> Grip? {
        let (a, b) = lines, all = [(true, a.map { CGPoint(x: $0.midX, y: $0.minY - Self.off) }, a), (false, b.map { CGPoint(x: $0.midX, y: $0.maxY + Self.off) }, b)]
        let best = all.compactMap { one in one.1.map { (first: one.0, far: hypot($0.x - p.x, $0.y - p.y), line: one.2!) } }.filter { $0.far <= most }.min { $0.far < $1.far }
        return best.map { Grip(stays: $0.first ? NSMaxRange(own.chosen) : own.chosen.location, by: CGPoint(x: $0.line.midX - p.x, y: $0.line.midY - p.y), was: own.chosen) }
    }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { near(p) == nil ? nil : self }
    /// A finger that holds on to what is chosen has an end that is near it.
    func takes(_ p: CGPoint) -> Bool { grip = near(p, 30); return isHeld }
    func goes(_ p: CGPoint) {
        guard let grip else { return }
        // The menu goes once the finger does.
        if !grip.moves { self.grip!.moves = true; by.close() }
        let to = own.convert(CGPoint(x: p.x + grip.by.x, y: p.y + grip.by.y), from: self), i = (own.closestPosition(to: to) as? Place)?.at ?? 0
        // It may pass the other end, which is the first one then, and for a moment nothing is chosen.
        own.moves(to: NSRange(location: min(i, grip.stays), length: abs(i - grip.stays)))
        by.look(at: own.edge(i), own.convert(p, from: self))
        setNeedsDisplay()
    }
    /// The app hears of what is chosen once the finger has let go.
    func lets(opens: Bool = true) {
        guard let g = grip else { return }
        grip = nil
        by.look(at: nil)
        if own.chosen != g.was { own.tells(change: false) }
        if opens, g.moves { by.open() }
        by.shows()
    }
    override func touchesBegan(_ t: Set<UITouch>, with event: UIEvent?) { if let p = t.first?.location(in: self) { grip = near(p) } }
    override func touchesMoved(_ t: Set<UITouch>, with event: UIEvent?) { if let p = t.first?.location(in: self) { goes(p) } }
    override func touchesEnded(_ t: Set<UITouch>, with event: UIEvent?) { lets() }
    override func touchesCancelled(_ t: Set<UITouch>, with event: UIEvent?) { lets(opens: false) }
}

/// The glass over a finger that looks for a place: what is under it, a little larger.
final class Loupe: UIView {
    private static let size = CGSize(width: 116, height: 85.33), k: CGFloat = 1.24
    /// The finger, as high as the line that it shows, in the window.
    var at = CGPoint.zero { didSet { place() } }
    /// How much of it is there: it grows out of the line, and goes back into it a little faster.
    private var share = Chase(0, 14), left: Double?
    init() { super.init(frame: .zero); isOpaque = false; isUserInteractionEnabled = false }
    required init?(coder: NSCoder) { unready() }
    func comes() { if UIView.areAnimationsEnabled { share.go(1) } else { share.put(1) } }
    func goes() {
        guard window != nil, UIView.areAnimationsEnabled else { return removeFromSuperview() }
        (left, share) = (Frame.time, Chase(share.at))
        setNeedsDisplay()
        Frame.after(0.135) { [self] in removeFromSuperview() }
    }
    private func place() {
        // All of it stays on the screen.
        let most = window?.bounds.width ?? 0, half = Self.size.width / 2 + 7, x = most > 2 * half ? max(half, min(at.x, most - half)) : at.x
        frame = CGRect(x: x - Self.size.width / 2, y: at.y - 75 - Self.size.height / 2, width: Self.size.width, height: Self.size.height)
        setNeedsDisplay()
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let window else { return }
        var n = share.now()
        if let left { Frame.moves = true; n *= max(0, 1 - pow(CGFloat(Frame.time - left) / 0.135, 1.6)) }
        guard n > 0.01 else { return }
        let dark = traitCollection.userInterfaceStyle == .dark, shape = Outline.rounded(bounds, 40, smooth: true), k = Self.k
        if n < 1 {
            list.layer(opacity: min(1, n * 1.3))
            list.transform(CGAffineTransform(a: n, b: 0, c: 0, d: n, tx: bounds.midX * (1 - n), ty: bounds.midY + 75 * (1 - n) - bounds.midY * n))
        }
        defer { if n < 1 { list.restore() } }
        list.shadow(shape, CGSize(width: 0, height: 8), sigma: 10, CGColor(gray: 0, alpha: 0.12), hollow: true)
        list.save()
        list.clip(shape)
        list.fill(.rect(bounds), .color(Looks.ink(.systemBackground, traitCollection)))
        list.transform(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: bounds.midX - frame.midX * k, ty: bounds.midY - at.y * k))
        // The window as it is but for this.
        layer.away = true
        window.layer.writeOwn(into: list, scale: scale * k)
        layer.away = false
        list.restore()
        Looks.lens(into: list, shape, dark: dark)
    }
}
