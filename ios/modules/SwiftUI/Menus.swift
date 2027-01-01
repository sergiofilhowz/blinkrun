@_spi(Modules) import CoreGraphics
@_spi(Modules) import UIKit

// The views in a menu are never seen themselves: what they say goes into one of UIKit's.

/// What a view is in a menu; the views under it with these names are its title and what is in it.
enum MenuPart {
    /// Leads to another menu, or is a part of this one.
    case menu, small
    case toggle(Binding<Bool>), pick(now: AnyHashable, set: (AnyHashable) -> Void)
}
extension Node {
    /// The button that a menu came out of isn't seen until the menu is gone.
    var isAway: Bool { guard let away = MenuReader.away else { return false }; return ups().contains { $0 === away } }
    var inMenu: Bool { env.told["inMenu"] != nil }
    /// Opens a menu with these views over a part of the screen.
    func open(_ content: any View, fixed: Bool = false, lift: ((DisplayList, CGFloat) -> Void)? = nil) {
        guard let h = host, let me = self as? any Growing ?? ups().lazy.compactMap({ $0 as? any Growing }).first(where: { _ in true }) else { return }
        var e = env
        for name in ["inList", "inBar", "largeTitle", "drawer", "onGlass", "buttonStyle", "foregroundStyle", "labelStyle", "font"] { e[told: name] = nil }
        e[told: "inMenu"] = [true]
        // Growing something under it makes its boxes anew, which are nowhere yet.
        var at = reach(in: h.view)
        // One out of a bar comes from the glass that the button is on.
        let bar = boxes.first.flatMap { sequence(first: $0, next: \.over).lazy.compactMap { $0 as? ScreenBox }.first(where: { _ in true }) }, low = env.told("inBar") == ToolbarItemPlacement.Own.bottom
        if let r = bar?.glass(under: CGPoint(x: at.midX, y: at.midY)) { at = r }
        let own = me.growOther(nil, content, e), all = MenuReader.read(own)
        guard !all.isEmpty else { return own.end() }
        // What was chosen may still ask its views, after the menu is gone.
        if lift == nil { MenuReader.away = self }
        Menus.open(UIMenu(children: all), at: at, of: h.view, fixed: fixed, margin: low ? 28 : 16, lift: lift) { [weak self] in if MenuReader.away === self { MenuReader.away = nil }; DispatchQueue.main.async { MainActor.assumeIsolated { own.end() } } }
    }
}
@MainActor enum MenuReader {
    static weak var away: Node? { didSet { oldValue?.host?.redrawn(); away?.host?.redrawn() } }
    private enum Found { case one(UIMenuElement), line }
    static func read(_ n: Node) -> [UIMenuElement] {
        var all: [Found] = []
        look(n, &all)
        // A line parts what is before it from what comes after.
        var groups: [[UIMenuElement]] = [[]]
        for f in all { switch f { case .one(let e): groups[groups.count - 1].append(e); case .line: groups.append([]) } }
        groups.removeAll(where: \.isEmpty)
        return groups.count < 2 ? groups.first ?? [] : groups.map { UIMenu(options: .displayInline, children: $0) }
    }
    private static func look(_ n: Node, _ all: inout [Found]) {
        if let t = n as? any Told, t.toldName == "menuPart", let part = t.toldValues.first as? MenuPart {
            func under(_ name: String) -> Node? { var found: Node?; func f(_ n: Node) { if found != nil { return }; if let t = n as? any Told, t.toldName == name { found = n } else { n.kids.forEach(f) } }; n.kids.forEach(f); return found }
            let words = under("menuTitle").map(says) ?? (title: "", under: nil, image: nil), off: UIMenuElement.Attributes = n.env.isEnabled ? [] : .disabled
            switch part {
            case .menu: all.append(.one(UIMenu(title: words.title, subtitle: words.under, image: words.image, children: under("menuInside").map(read) ?? [])))
            case .small: all.append(.one(UIMenu(options: .displayInline, preferredElementSize: .medium, children: under("menuInside").map(read) ?? [])))
            case .toggle(let on): all.append(.one(UIAction(title: words.title, subtitle: words.under, image: words.image, attributes: off, state: on.wrappedValue ? .on : .off) { _ in on.wrappedValue.toggle() }))
            case .pick(let now, let set):
                var rows: [UIMenuElement] = []
                func tags(_ n: Node) {
                    if let t = n as? any Told, t.toldName == "tag", let v = t.toldValues.first as? AnyHashable ?? (t.toldValues.first as? any Hashable).map({ AnyHashable($0) }) { let w = says(n); rows.append(UIAction(title: w.title, subtitle: w.under, image: w.image, attributes: off, state: v == now ? .on : .off) { _ in set(v) }); return }
                    n.kids.forEach(tags)
                }
                if let i = under("menuInside") { tags(i) }
                all.append(.one(UIMenu(options: [.displayInline, .singleSelection], children: rows)))
            }
            return
        }
        if let p = n as? any Pressed {
            let w = says(n), role = p.role
            var a: UIMenuElement.Attributes = p.isOff ? .disabled : []
            if role == .destructive { a.insert(.destructive) }
            all.append(.one(UIAction(title: w.title, subtitle: w.under, image: w.image, attributes: a) { _ in p.fire() }))
            return
        }
        if let s = n as? any Parted {
            let head = s.head.map(says)
            all.append(.one(UIMenu(title: head?.title ?? "", options: .displayInline, children: s.inner.map(read) ?? [])))
            return
        }
        if let l = n as? any Leafy {
            if l.leaf is Divider { all.append(.line) } else if l.leaf is Text { let w = says(n); if !w.title.isEmpty { all.append(.one(UIAction(title: w.title, attributes: .disabled) { _ in })) } }
            return
        }
        n.kids.forEach { look($0, &all) }
    }
    /// The first words are the title, others the second line, and a picture stands before them.
    static func says(_ n: Node) -> (title: String, under: String?, image: UIImage?) {
        var words: [String] = [], image: UIImage?
        func look(_ b: Box) {
            if let t = b as? TextBox { let s = t.string.string.replacingOccurrences(of: "\u{FFFC}", with: ""); if !s.isEmpty { words.append(s) } }
            if let p = b as? PictureBox, image == nil { image = p.image.uiKit }
            b.inside.forEach(look)
        }
        n.boxes.forEach(look)
        return (words.first ?? "", words.count > 1 ? words.dropFirst().joined(separator: " ") : nil, image)
    }
}
extension Image {
    /// The same as UIKit has it.
    @MainActor var uiKit: UIImage? {
        switch own {
        case .ui(let i): i
        case .named(let n): UIImage(named: n)
        case .symbol(let n): UIImage(systemName: n)
        case .pixels(let i, let k): UIImage(cgImage: i, scale: k, orientation: .up)
        case .drawn: unready("a drawn picture in a menu")
        }
    }
}
/// Has a title of its own over what is in it.
@MainActor protocol Parted: Node { var head: Node? { get }; var inner: Node? { get } }
extension SectionNode: Parted { var head: Node? { kids.first }; var inner: Node? { kids.count > 1 ? kids[1] : nil } }

extension Menu: Made {
    func made(_ n: Node) -> some View {
        if n.inMenu { VStack { label.kept("menuTitle"); content.kept("menuInside") }.kept("menuPart", MenuPart.menu) }
        else { let c = content; apart(Button(action: { [weak n] in if let primary { primary() } else { n?.open(c) } }) { label }) }
    }
}
private func apart<L: View>(_ b: Button<L>) -> Button<L> { var b = b; b.isApart = true; return b }
extension ControlGroup: Made {
    func made(_ n: Node) -> some View { if n.inMenu { VStack { content.kept("menuInside") }.kept("menuPart", MenuPart.small) } else { HStack { content } } }
}
