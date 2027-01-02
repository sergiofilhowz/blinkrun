@_spi(Modules) import CoreGraphics
@_spi(Modules) import UIKit

// The views in a menu are never seen themselves: what they say goes into one of UIKit's.

/// What a view is in a menu; the views under it with these names are its title and what is in it.
enum MenuPart {
    /// Leads to another menu.
    case menu
    /// Several next to one another: pictures over words, small pictures, or what is to be told apart by its looks. Without a name nothing is over them.
    case strip(Strip, named: Bool)
    enum Strip { case medium, small, palette }
    /// What there is to pick are rows of this menu, a menu of its own under the title, or a palette.
    enum Picks { case rows, apart, palette }
    case toggle(Binding<Bool>), pick(now: [AnyHashable], as: Picks, set: (AnyHashable) -> Void, rows: @MainActor (Node) -> [(tag: AnyHashable, nodes: [Node])])
    /// A title with less and more under it, which leave the menu open. Nil is the end of the range.
    case step(less: (() -> Void)?, more: (() -> Void)?)
}
extension Node {
    /// The button that a menu came out of isn't seen until the menu is gone.
    var isAway: Bool { guard let away = MenuReader.away else { return false }; return ups().contains { $0 === away } }
    var inMenu: Bool { env.told["inMenu"] != nil }
    /// Opens a menu with these views over a part of the screen.
    /// `held`: what stays in the light, as a menu of something that was held is opened.
    func open(_ content: any View, fixed: Bool = false, held: (() -> Box?)? = nil, over: (any View)? = nil, at room: CGRect? = nil, others: [() -> RowBox?] = [], round: CGFloat? = nil) {
        guard let h = host else { return }
        // Growing something under it makes its boxes anew, which are nowhere yet.
        var at = held?().map { b in b.canvas?.view.convert(b.frame, to: h.view) ?? b.frame } ?? room ?? reach(in: h.view)
        // One out of a bar comes from the glass that the button is on.
        let bar = boxes.first.flatMap { sequence(first: $0, next: \.over).lazy.compactMap { $0 as? ScreenBox }.first(where: { _ in true }) }, low = env.told("inBar") == ToolbarItemPlacement.Own.bottom
        if let r = bar?.glass(under: CGPoint(x: at.midX, y: at.midY)) { at = r } else if held == nil { at.origin = CGPoint(x: (at.minX * 3 + 1e-4).rounded() / 3, y: (at.minY * 3 + 1e-4).rounded() / 3) }
        let own = growAny(nil, content, envInMenu), all = MenuReader.read(own)
        guard !all.isEmpty else { return own.end() }
        // What was chosen may still ask its views, after the menu is gone.
        if held == nil { MenuReader.away = self }
        let open = OpenMenu(own, self, held == nil ? content : nil)
        MenuReader.shown = open
        func lifts(_ held: @escaping () -> Box?) -> (DisplayList, CGFloat) -> Void { { list, scale in
            guard let b = held() else { return }
            // What is in a list lies where the list has come to.
            let zero = b.canvas?.view.convert(CGPoint.zero, to: h.view) ?? .zero, pen = Pen(list: list, scale: scale)
            list.save()
            list.transform(CGAffineTransform(translationX: zero.x, y: zero.y))
            MenuReader.isLifting = true
            if let r = b as? RowBox { r.face(pen, first: round == nil, last: round == nil, lined: false) } else { b.write(pen) }
            MenuReader.isLifting = false
            list.restore()
        } }
        let lift = held.map(lifts)
        // What UIKit knows of a place is where it is in pixels.
        let k = h.view.traitCollection.displayScale, low = low
        func snap(_ v: CGFloat) -> CGFloat { k > 0 ? (v * k + 1e-4).rounded() / k : v }
        let (x, y) = (snap(at.minX), snap(at.minY))
        // A button with room around its words is for the menu whole points high, and ends where it ends; its middle is as it was laid out.
        let isButton = lift == nil && over == nil && at.height > 21 && abs(at.height - at.height.rounded(.down) - 1 / 3) < 0.01
        let at = isButton ? CGRect(x: at.minX, y: snap(at.maxY - at.height.rounded(.down)), width: at.width, height: at.height.rounded(.down)) : CGRect(x: x, y: y, width: snap(at.maxX) - x, height: snap(at.maxY) - y)
        // What the app shows over it is a tree of its own, that knows what the view did.
        let plate = over.map { v in
            let c = UIHostingController(rootView: AnyView(v)), from = self.env
            c.tells = { e in
                let scheme = e.colorScheme
                e = from
                for name in ["inList", "inForm", "inStack", "oldStack", "column", "inBar", "largeTitle", "drawer", "onGlass", "onDrag"] { e[told: name] = nil }
                e.colorScheme = scheme
            }
            let s = c.sizeThatFits(in: CGSize(width: h.view.bounds.width - 32, height: h.view.bounds.height))
            return Menus.Shown(c, s)
        }
        Menus.open(UIMenu(children: all), at: at, of: h.view, fixed: fixed || env.menuOrder == .fixed, margin: low ? 28 : 8, lift: lift, looks: held.flatMap { $0() }.map { b in
            Menus.Lifted(path: b.shape(for: .contextMenuPreview), round: round ?? ((b as? RowBox)?.kind == .cards ? 26 : 15)) { [weak b, weak h] on in MenuReader.lifted = on ? b : nil; MenuReader.from = on && !(b is RowBox) ? b?.node : nil; MenuReader.row = on ? (b as? RowBox)?.key : nil; h?.redrawn(); b?.canvas?.view.setNeedsDisplay() }
        }, lifted: held.map { f in { f()?.carried() ?? [] } }, shown: plate) { [weak self] in if MenuReader.away === self { MenuReader.away = nil }; DispatchQueue.main.async { MainActor.assumeIsolated { open.end() } } }
        // Several that are meant lie on each other, and none of them looks chosen until it is over.
        let under = others.compactMap { f in f().map { ($0, f) } }
        guard let one = held?() as? RowBox, !under.isEmpty else { return }
        MenuReader.rows = Set(([one] + under.map(\.0)).map(\.key))
        Menus.add(under.map { b, f in
            (Menus.Lifted(round: round ?? 26) { [weak h] on in if !on { MenuReader.rows = [] }; h?.redrawn(); b.canvas?.view.setNeedsDisplay() }, b.canvas?.view.convert(b.frame, to: h.view) ?? b.frame, lifts { f() }, { f()?.carried() ?? [] })
        }, number: under.count + 1, of: h.view)
        h.redrawn(); one.canvas?.view.setNeedsDisplay()
    }
    fileprivate var envInMenu: EnvironmentValues {
        var e = env
        for name in ["inList", "inForm", "inBar", "largeTitle", "drawer", "onGlass", "buttonStyle", "foregroundStyle", "labelStyle", "font"] { e[told: name] = nil }
        e[told: "inMenu"] = [true]
        return e
    }
}
/// A menu that is open, with the views that it was read from.
@MainActor final class OpenMenu {
    private var own: Node
    private weak var of: Node?
    /// What was written in the `Menu` when it was last made; nil for the menu of something that was held, whose own modifier has it.
    private var content: (any View)?, isOver = false
    init(_ own: Node, _ of: Node, _ c: (any View)?) { (self.own, self.of, content) = (own, of, c) }
    func takes(_ c: any View, _ n: Node) { if n === of { content = c } }
    func isIn(_ h: Host) -> Bool { !isOver && of?.host === h }
    /// Reads them again, as something has changed, and shows what came of it.
    func again() {
        guard !isOver, let of, !of.gone else { return }
        if let v = content ?? (of as? any Told)?.toldValues.first as? any View { own = of.growAny(own, v, of.envInMenu) }
        Menus.renew(UIMenu(children: MenuReader.read(own)))
    }
    func end() { isOver = true; own.end() }
}
extension Marked {
    /// Opens the menu that it gives. In a list it is the whole row that is held.
    func menuOpens(_ row: RowBox?) -> () -> Void {
        let own = values[0] as! any View
        let over = values.count > 1 ? values[1] as? any View : nil
        return { [weak self, weak list = row?.node as? ListNode, key = row?.key] in
            guard let n = self?.node else { return }
            n.open(own, held: { [weak n] in key == nil ? n?.boxes.first : list?.rows.first { $0.key == key } }, over: over)
        }
    }
}
@MainActor enum MenuReader {
    /// What is lifted over a menu isn't seen where it was, but for its picture over the menu.
    static weak var lifted: Box?
    /// What a button is made of is made anew as the finger leaves it, while its menu is open: then it is the one of the same view.
    static weak var from: Node?
    /// A row may be made anew while its menu is open.
    static var row: AnyHashable?
    static func hides(_ b: Box) -> Bool { !isLifting && (b === lifted || from != nil && b.node === from && from?.boxes.first === b || (b as? RowBox).map { AnyHashable($0.key) == row || rows.contains($0.key) } == true) }
    /// Several that are meant together
    static var rows: Set<ObjectIdentifier> = []
    static var isLifting = false
    static weak var away: Node? { didSet { oldValue?.host?.redrawn(); away?.host?.redrawn() } }
    /// What is in the menu that is open
    static weak var shown: OpenMenu?
    /// Does what was chosen. A menu that stays open shows at once what came of it.
    private static func act(_ a: UIMenuElement.Attributes, _ n: Node, _ f: @escaping () -> Void) -> (UIAction) -> Void {
        guard a.contains(.keepsMenuPresented) else { return { _ in f() } }
        return { [weak h = n.host] _ in
            f()
            h?.settled { shown?.again() }
        }
    }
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
    /// What is on a palette leaves the menu open, as what is picked of one does.
    private static func stays(_ n: Node) -> UIMenuElement.Attributes { let how: MenuActionDismissBehavior? = n.env.told("menuStays"); return how == .disabled || onPalette && how != .enabled ? .keepsMenuPresented : [] }
    private static var onPalette = false
    /// A test finds one by the name of its picture too, unless it is one of several to choose from.
    private static func named(_ e: UIMenuElement) -> UIMenuElement { e.accessibilityIdentifier = e.image?.symbolName; return e }
    /// What an app calls the label of a button is what its row is called, before the name of a picture.
    private static func named(_ e: UIMenuElement, by n: Node) -> UIMenuElement {
        func said(_ n: Node) -> String? { if let t = n as? any Told, t.toldName == "accessibilityIdentifier", let s = t.toldValues.first as? String { return s }; for k in n.kids { if let s = said(k) { return s } }; return nil }
        e.accessibilityIdentifier = said(n) ?? e.image?.symbolName
        return e
    }
    /// What is picked of a palette stands on a ground, unless the app has it look otherwise.
    private static func dress(_ all: [UIMenuElement], _ n: Node) {
        guard let e = n.env[told: "paletteSelectionEffect"]?.first as? PaletteSelectionEffect, e != .automatic else { return }
        for case let a as UIAction in all {
            a.isBare = true
            if case .variant(let v) = e.own, let i = a.image, let name = i.symbolName, let new = UIImage(systemName: v.name(name)) { a.selectedImage = i.tint.map { new.withTintColor($0, renderingMode: .alwaysOriginal) } ?? new }
        }
    }
    private static func look(_ n: Node, _ all: inout [Found]) {
        if let t = n as? any Told, t.toldName == "menuPart", let part = t.toldValues.first as? MenuPart {
            func under(_ name: String) -> Node? { var found: Node?; func f(_ n: Node) { if found != nil { return }; if let t = n as? any Told, t.toldName == name { found = n } else { n.kids.forEach(f) } }; n.kids.forEach(f); return found }
            let words = under("menuTitle").map(says) ?? (title: "", under: nil, image: nil), off: UIMenuElement.Attributes = stays(n).union(n.env.isEnabled ? [] : .disabled)
            switch part {
            case .menu: all.append(.one(named(UIMenu(title: words.title, subtitle: words.under, image: words.image, children: under("menuInside").map(read) ?? []))))
            case .strip(let strip, let isNamed):
                onPalette = strip == .palette
                defer { onPalette = false }
                let inside = under("menuInside").map(read)?.map { $0.accessibilityIdentifier = nil; return $0 } ?? []
                if strip == .palette { dress(inside, n) }
                all.append(.one(UIMenu(title: isNamed ? words.title : "", options: strip == .palette ? [.displayInline, .displayAsPalette] : .displayInline, preferredElementSize: strip == .small ? .small : strip == .medium ? .medium : .automatic, children: inside)))
            case .toggle(let on): all.append(.one(named(UIAction(title: words.title, subtitle: words.under, image: words.image, attributes: off, state: on.wrappedValue ? .on : .off, handler: act(off, n) { on.wrappedValue.toggle() }))))
            case .pick(let now, let looks, let set, let of):
                var rows: [UIMenuElement] = []
                let kept = looks == .palette ? off.union(.keepsMenuPresented) : off
                for (v, nodes) in under("menuInside").map(of) ?? [] { let w = says(nodes, dyed: looks == .palette); rows.append(UIAction(title: w.title, subtitle: w.under, image: w.image, attributes: kept, state: !now.contains(v) ? .off : rows.contains(where: { ($0 as? UIAction)?.state == .on }) ? .mixed : .on, handler: act(kept, n) { set(v) })) }
                switch looks {
                case .rows: all.append(.one(UIMenu(options: [.displayInline, .singleSelection], children: rows)))
                case .apart: all.append(.one(named(UIMenu(title: words.title, subtitle: words.under, image: words.image, options: .singleSelection, children: rows))))
                // More than one may be tried: the menu stays.
                case .palette: dress(rows, n); all.append(.one(UIMenu(title: words.title, options: [.displayInline, .displayAsPalette, .singleSelection], children: rows)))
                }
            case .step(let less, let more):
                func one(_ name: String, _ says: String, _ f: (() -> Void)?) -> UIAction { let a = UIAction(title: "", image: UIImage(systemName: name), attributes: f == nil ? off.union([.keepsMenuPresented, .disabled]) : off.union(.keepsMenuPresented), handler: act(.keepsMenuPresented, n) { f?() }); a.accessibilityLabel = says; return a }
                all.append(.one(UIMenu(title: words.title, options: .displayInline, preferredElementSize: .small, children: [one("minus", "Decrement", less), one("plus", "Increment", more)])))
            }
            return
        }
        if let p = n as? any Pressed {
            let w = says(n), role = p.role
            var a: UIMenuElement.Attributes = stays(n).union(p.isOff ? .disabled : [])
            if role == .destructive { a.insert(.destructive) }
            all.append(.one(named(UIAction(title: w.title, subtitle: w.under, image: w.image, attributes: a, handler: act(a, n) { p.fire() }), by: n)))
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
        // What stands somewhere else
        if let t = n as? any Told, t.toldName == "shown" { if let of = (t.toldValues[0] as? WeakNode)?.node { look(of, &all) }; return }
        let first = all.count
        n.kids.forEach { look($0, &all) }
        // One of several: the others have room somewhere else.
        if let t = n as? any Told, t.toldName == "spilled", let k = t.toldValues[0] as? Int { let own = Array(all[first...]); all.removeSubrange(first...); if own.indices.contains(k) { all.append(own[k]) }; return }
        // What a bar has in its menu has no lines between its parts, and goes by no picture.
        if let t = n as? any Told, t.toldName == "ofBar" {
            all = all.filter { if case .line = $0 { false } else { true } }
            for case .one(let e) in all where e.accessibilityIdentifier == e.image?.symbolName { e.accessibilityIdentifier = nil }
            return
        }
        // What an app calls something is said of what it is a part of.
        if let t = n as? any Told, t.toldName.hasPrefix("accessibility"), let said = t.toldValues.first {
            for case .one(let e) in all[first...] {
                switch t.toldName {
                case "accessibilityIdentifier": e.accessibilityIdentifier = said as? String
                case "accessibilityLabel": if let w = said as? Text { e.accessibilityLabel = w.words }
                default: break // A value isn't told of a row: measured.
                }
            }
        }
    }
    /// The first words are the title, others the second line, and a picture stands before them.
    static func says(_ n: Node) -> (title: String, under: String?, image: UIImage?) { says([n]) }
    /// `dyed`: a picture has the tint that it was given, as only a palette shows it.
    static func says(_ all: [Node], dyed: Bool = false) -> (title: String, under: String?, image: UIImage?) {
        var words: [String] = [], image: UIImage?
        func look(_ b: Box) {
            if let t = b as? TextBox { let s = t.string.string.replacingOccurrences(of: "\u{FFFC}", with: ""); if !s.isEmpty { words.append(s) } }
            if let p = b as? PictureBox, image == nil { image = p.image.uiKit(p.env); if dyed, let c = p.env.ownTint.flatMap({ p.env.dye($0).color }) { image = image?.withTintColor(UIColor(cgColor: c), renderingMode: .alwaysOriginal) } }
            b.inside.forEach(look)
            // A label that only shows its picture says what it is called all the same.
            if words.isEmpty, let m = b as? Marked, m.name == "labelled", let t = m.values[0] as? Text { words.append(t.words) }
        }
        all.flatMap(\.boxes).forEach(look)
        return (words.first ?? "", words.count > 1 ? words.dropFirst().joined(separator: " ") : nil, image)
    }
}
extension Image {
    /// The same as UIKit has it.
    @MainActor func uiKit(_ e: EnvironmentValues) -> UIImage? {
        let i: UIImage? = switch own {
        case .ui(let i): i
        case .named: kept
        case .symbol(let n): UIImage(systemName: n)
        case .pixels(let i, let k): UIImage(cgImage: i, scale: k, orientation: .up)
        case .drawn: { let r = ImageRenderer(content: environment(\.colorScheme, e.colorScheme)); r.scale = e.displayScale; return r.uiImage }()
        }
        guard let mode: TemplateRenderingMode = look("renderingMode") else { return i }
        return i?.withRenderingMode(mode == .template ? .alwaysTemplate : .alwaysOriginal)
    }
}
/// Has a title of its own over what is in it.
@MainActor protocol Parted: Node { var head: Node? { get }; var inner: Node? { get } }
extension SectionNode: Parted { var head: Node? { kids.first }; var inner: Node? { kids.count > 1 ? kids[1] : nil } }

extension Menu: Made {
    func made(_ n: Node) -> some View {
        if n.inMenu { VStack { label.kept("menuTitle"); content.kept("menuInside") }.kept("menuPart", MenuPart.menu) }
        else if let s = n.env.told["menuStyle"]?.first as? any MenuStyle, !s.isOfSystem { AnyView(erased(s, MenuStyleConfiguration(label: Given(label), content: Given(content), primary: primary))) }
        else if let primary {
            // A tap does that, and who holds it gets the menu.
            let c = content, _ = MenuReader.shown?.takes(c, n)
            apart(Button(action: primary) { label }).kept("menuHeld", { [weak n] in n?.open(c) } as @MainActor () -> Void).kept("menu")
        } else { let c = content, _ = MenuReader.shown?.takes(c, n); apart(Button(action: { [weak n] in n?.open(c) }) { label }).forMenu.kept("menu") }
    }
    private func erased<S: MenuStyle>(_ s: S, _ c: MenuStyleConfiguration) -> any View { Styled(kind: "menuStyle", style: s) { $0.makeBody(configuration: c) } }
}
private func apart<L: View>(_ b: Button<L>) -> Button<L> { var b = b; b.isApart = true; return b }
