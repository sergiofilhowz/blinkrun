@_spi(Modules) import QuartzCore
import CoreGraphics

// The bars of UIKit: buttons on pieces of glass over the screen, a title between them, and a large one under them.

/// How high the bars are, and how much of the screen they keep for themselves. All of UIKit's ask here.
@MainActor enum BarSize {
    /// The phone lies on its side: bars are as wide as it, and lower.
    private static var lies: Bool { Phone.current.isLying }
    /// At the top: the row of buttons, a large title under it, the field of a search and its scopes
    static let top: CGFloat = 54, large: CGFloat = 52, field: CGFloat = 54, scopes: CGFloat = 36
    /// How far its buttons are from the sides, and how far the bar is from the upper end of the phone, if nothing is free there
    static var side: CGFloat { lies ? 38 : 16 }
    static var drop: CGFloat { lies ? 24 : 0 }
    /// Tools at the bottom: how high, how far over the end of the screen and over the keys they begin, and what stays free for them
    static var tools: CGFloat { lies ? 44 : 48 }
    static var toolsUp: CGFloat { lies ? 68 : 76 }
    static var toolsOverKeys: CGFloat { tools + 8 }
    static var toolsRoom: CGFloat { toolsUp + 10 }
    static var toolsSide: CGFloat { lies ? 38 : 28 }
    /// Their buttons are as in a bar at the top.
    static var toolsAreDeep: Bool { lies }
    /// The widest that a field alone among them gets, and one with a button that closes it
    static var fieldAlone: CGFloat { lies ? 440 : .infinity }
    static var fieldOpen: CGFloat { lies ? 594 : .infinity }
    /// Tabs at the bottom: how far they go over the safe area, and how high their glass is
    static var tabs: CGFloat { lies ? 44 : 49 }
    static var tabsGlass: CGFloat { lies ? 44 : 62 }
}
@_spi(Modules) extension DisplayList {
    /// What scrolled under a bar is seen as through milk, with a line where the bar ends. `over`: a dark bar is over a light page.
    public func scrolled(under r: CGRect, _ share: CGFloat, dark: Bool, over: Bool = false, scale: CGFloat) {
        let base: CGFloat = dark ? over ? 0.11 : 0.0446 : 0.73, slope: CGFloat = dark ? over ? 0.32 : 0.28 : 0.27
        backdrop([.blur(4 * share), .tone(ListTone(1 - 0.3 * share, [base * share, 1 - (1 - slope) * share, 0, 0]))], in: .rect(r))
        fill(.rect(CGRect(x: r.minX, y: r.maxY - 1 / scale, width: r.width, height: 1 / scale)), .color(CGColor(gray: dark ? 1 : 0, alpha: 0.1 * share)))
    }
}

@MainActor @preconcurrency open class UIBarAppearance: NSObject {
    enum Ground { case usual, clear, solid }
    var ground = Ground.usual
    open var backgroundColor: UIColor?, shadowColor: UIColor?, backgroundEffect: UIBlurEffect?
    public override init() { super.init() }
    public init(barAppearance: UIBarAppearance) { super.init(); (ground, backgroundColor, shadowColor, backgroundEffect) = (barAppearance.ground, barAppearance.backgroundColor, barAppearance.shadowColor, barAppearance.backgroundEffect) }
    /// Two that say the same are the same.
    open override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? UIBarAppearance, type(of: o) == type(of: self) else { return false }
        return o === self || ground == o.ground && backgroundColor == o.backgroundColor && shadowColor == o.shadowColor && backgroundEffect === o.backgroundEffect
    }
    open func configureWithDefaultBackground() { (ground, backgroundColor, shadowColor) = (.usual, nil, nil) }
    open func configureWithTransparentBackground() { (ground, backgroundColor, shadowColor) = (.clear, nil, nil) }
    open func configureWithOpaqueBackground() { (ground, backgroundColor, shadowColor) = (.solid, .systemBackground, nil) }
}
@MainActor @preconcurrency open class UINavigationBarAppearance: UIBarAppearance {
    open var titleTextAttributes: [NSAttributedString.Key: Any] = [:], largeTitleTextAttributes: [NSAttributedString.Key: Any] = [:]
    open override func isEqual(_ o: Any?) -> Bool { super.isEqual(o) && (o as? UINavigationBarAppearance).map { Stamps.same($0.titleTextAttributes, titleTextAttributes) && Stamps.same($0.largeTitleTextAttributes, largeTitleTextAttributes) } == true }
}
@MainActor @preconcurrency open class UIToolbarAppearance: UIBarAppearance {}

/// A button in a bar, or a view that the app put there.
final class BarButton: UIControl {
    let item: UIBarButtonItem
    private let deep: Bool
    /// The piece of glass that it is on, and where that is.
    fileprivate var lift = Looks.Lift(), piece = CGRect.zero
    init(_ i: UIBarButtonItem, deep: Bool, back: (() -> Void)? = nil) {
        (item, self.deep) = (i, deep)
        super.init(frame: .zero)
        if let v = i.customView { addSubview(v) }
        isEnabled = i.isEnabled
        addAction(UIAction { [weak self, weak i] _ in
            guard let self, let i else { return }
            if let back { return back() }
            if let a = i.primaryAction { a.from = i; a.handler(a) } else if let m = i.menu { Menus.open(m, at: bounds, of: self, by: i) }
            if let action = i.action { UIApplication.shared.sendAction(action, to: i.target, from: i, for: nil) }
        }, for: .primaryActionTriggered)
    }
    required init?(coder: NSCoder) { unready() }
    /// The system's own are called by what they do.
    private var name: String? {
        if let own = item.accessibilityLabel ?? words ?? item.image?.accessibilityLabel { return own }
        switch item.kind {
        case nil: return symbol.map(SymbolWords.low)
        case .trash?: return "Delete"
        case .done?: return "Done"
        case .cancel?: return "Cancel"
        case .stop?: return "Stop"
        default: return symbol.map(SymbolWords.of)
        }
    }
    var isBack = false
    override var part: AskedPart? { item.customView == nil ? AskedPart(.button, [], frame: convert(isBack ? bounds.insetBy(dx: min(0, (bounds.width - bounds.height) / 2), dy: 0) : bounds.insetBy(dx: 0, dy: deep ? 4 : 5), to: nil), symbol: isBack ? "BackButton" : item.accessibilityIdentifier) : nil }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { item.customView == nil ? (name, nil, isEnabled ? .button : [.button, .notEnabled]) : nil }
    override var isHighlighted: Bool { didSet { if oldValue != isHighlighted { lift.press(isHighlighted); setNeedsDisplay(); superview?.setNeedsDisplay() } } }
    override func touchesBegan(_ t: Set<UITouch>, with event: UIEvent?) { if let one = t.first { lift.at = one.location(in: superview) }; super.touchesBegan(t, with: event) }
    /// What the system shows for its own.
    private var symbol: String? {
        switch item.kind {
        case nil: item.image?.symbolName
        case .done?: "checkmark"
        case .cancel?, .stop?, .close?: "xmark"
        case .add?: "plus"
        case .compose?: "square.and.pencil"
        case .reply?: "arrowshape.turn.up.left"
        case .action?: "square.and.arrow.up"
        case .organize?: "folder"
        case .bookmarks?: "book"
        case .search?: "magnifyingglass"
        case .refresh?: "arrow.clockwise"
        case .camera?: "camera"
        case .trash?: "trash"
        case .play?: "play.fill"
        case .pause?: "pause.fill"
        case .rewind?: "backward.fill"
        case .fastForward?: "forward.fill"
        case .undo?: "arrow.uturn.backward"
        case .redo?: "arrow.uturn.forward"
        default: nil
        }
    }
    var words: String? { switch item.kind { case .edit?: "Edit"; case .save?: "Save"; case nil where item.image == nil: item.title; default: nil } }
    /// It has a piece of glass of its own, in the tint.
    var isLoud: Bool { item.style == .done || item.style == .prominent || item.kind == .done }
    private var font: UIFont { .systemFont(ofSize: 17, weight: isLoud ? .semibold : .medium) }
    private var look: Symbol.Look { Symbol.Look(size: 17, weight: UIFont.Weight.medium.rawValue, scale: .large) }
    private var text: (NSAttributedString, TextLines)? { words.map { let s = NSAttributedString(string: $0, attributes: [.font: font]); return (s, s.lines(font: font)) } }
    var own: CGSize {
        if let v = item.customView { let s = v.bounds.size; return s == .zero ? v.sizeThatFits(CGSize(width: 1000, height: 44)) : s }
        if let t = text { return t.1.size }
        return symbol.map { Symbol($0).size(look) } ?? item.image?.size ?? .zero
    }
    override func layoutSubviews() { super.layoutSubviews(); if let v = item.customView { let s = own; v.frame = CGRect(x: (bounds.width - s.width) / 2, y: (bounds.height - s.height) / 2, width: s.width, height: s.height) } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard item.customView == nil else { return }
        let ink = !isEnabled ? Looks.offItemInk(loud: isLoud, dark: traitCollection.userInterfaceStyle == .dark) : isLoud ? CGColor(gray: 1, alpha: 1) : Looks.ink(item.tintColor ?? .label, traitCollection), s = self.own, faint: CGFloat = !isHighlighted || isLoud ? 1 : traitCollection.userInterfaceStyle == .dark ? 0.4 : 0.2
        let r = CGRect(x: ((bounds.width - s.width) / 2 * scale).rounded() / scale, y: ((bounds.height - s.height) / 2 * scale).rounded() / scale, width: s.width, height: s.height)
        list.save()
        list.transform(CGAffineTransform(translationX: -frame.minX, y: -frame.minY))
        lift.paint(piece, dark: traitCollection.userInterfaceStyle == .dark, tinted: isLoud, bar: true, held: isHighlighted, into: list) {
            list.transform(CGAffineTransform(translationX: frame.minX, y: frame.minY))
            if faint < 1 { list.layer(opacity: faint) }
            if let (a, l) = text { a.write(l, at: r.origin, font: font, color: ink, into: list) }
            else if let symbol { Symbol(symbol).write(into: list, in: r, look: look, .one(.color(ink)), moving: item.moving) }
            else if let i = item.image { i.write(into: list, in: r, tint: ink, moving: item.moving) }
            if faint < 1 { list.restore() }
            list.transform(CGAffineTransform(translationX: -frame.minX, y: -frame.minY))
        }
        list.restore()
    }
}
/// Those that lie on one piece of glass, or on none.
@MainActor struct BarPiece {
    var cells: [BarButton], frame = CGRect.zero
    private let lift = Looks.Lift()
    init(cells: [BarButton]) { self.cells = cells }
    var isLoud: Bool { cells.count == 1 && cells[0].isLoud }
    static func of(_ items: [UIBarButtonItem], deep: Bool) -> [BarPiece] {
        var out: [BarPiece] = [], open = false
        for i in items where !i.isHidden {
            if i.kind == .flexibleSpace || i.kind == .fixedSpace { open = false; continue }
            let b = BarButton(i, deep: deep)
            if open, !b.isLoud { out[out.count - 1].cells.append(b) } else { out.append(BarPiece(cells: [b])) }
            open = !b.isLoud
        }
        return out
    }
    /// The room of a button: words have some on both sides, a picture is no narrower than the glass is high.
    private func wide(_ b: BarButton, _ deep: Bool) -> CGFloat { let w = b.own.width; return cells.count > 1 ? w + (deep ? 14.33 : 16.33) : b.words != nil ? w + (deep ? 24 : 22) : max(deep ? 36 : 38, w) }
    func width(_ deep: Bool) -> CGFloat { cells.reduce(deep ? 8 : 10) { $0 + wide($1, deep) } + CGFloat(cells.count - 1) * (deep ? 16 : 14) }
    mutating func lay(_ x: CGFloat, _ y: CGFloat, deep: Bool) {
        var at = x + (deep ? 4 : 5)
        for c in cells { let w = wide(c, deep); c.frame = CGRect(x: at, y: y, width: w, height: deep ? 44 : 48); at += w + (deep ? 16 : 14) }
        frame = CGRect(x: x, y: y, width: width(deep), height: deep ? 44 : 48)
        for c in cells { (c.lift, c.piece) = (lift, frame) }
    }
    func paint(_ v: UIView, into list: DisplayList) {
        let dark = v.traitCollection.userInterfaceStyle == .dark
        lift.paint(frame, dark: dark, tinted: isLoud, bar: true, held: false, into: list) { Looks.glass(into: list, Looks.capsule(frame), tint: isLoud && cells[0].isEnabled ? Looks.ink(cells[0].item.tintColor ?? v.tintColor, v.traitCollection) : nil, off: isLoud && !cells[0].isEnabled, dark: dark) }
    }
}

@MainActor @preconcurrency open class UINavigationBar: UIView {
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    open var prefersLargeTitles = false { didSet { changed() } }
    open var isTranslucent = true { didSet { if isTranslucent != oldValue { superview?.setNeedsLayout() } } }
    open var barStyle = UIBarStyle.default { didSet { overrideUserInterfaceStyle = barStyle == .black ? .dark : .unspecified } }
    open var barTintColor: UIColor?, titleTextAttributes: [NSAttributedString.Key: Any]?, largeTitleTextAttributes: [NSAttributedString.Key: Any]?
    open var standardAppearance = UINavigationBarAppearance(), scrollEdgeAppearance: UINavigationBarAppearance?, compactAppearance: UINavigationBarAppearance?
    /// What holds now: what the topmost item says, or else the bar
    private var usual: UINavigationBarAppearance { topItem?.standardAppearance ?? standardAppearance }
    private var edge: UINavigationBarAppearance { topItem?.scrollEdgeAppearance ?? scrollEdgeAppearance ?? usual }
    /// How far the page is under it
    private var under: CGFloat { gone - (isLarge ? isStacked && folds.field == 0 ? Self.tall : 36 : 0) }
    open private(set) var items: [UINavigationItem]? = []
    open var topItem: UINavigationItem? { items?.last }
    open var backItem: UINavigationItem? { items.flatMap { $0.count > 1 ? $0[$0.count - 2] : nil } }
    open func setItems(_ all: [UINavigationItem]?, animated: Bool) { items = all; changed() }
    open func pushItem(_ i: UINavigationItem, animated: Bool) { items = (items ?? []) + [i]; changed() }
    @discardableResult open func popItem(animated: Bool) -> UINavigationItem? { let i = items?.popLast(); changed(); return i }
    weak var stack: UINavigationController?
    /// A search takes its room, though no item of it has the field.
    var isSought = false { didSet { if isSought != oldValue { changed() } } }
    private var seeker: UISearchController? { topItem?.searchController }
    /// The field is under the title, and while one searches in its place.
    var isStacked: Bool { topItem?.isStacked == true }
    var isAway: Bool { isSought || !isStacked && searches }
    private var searches: Bool { seeker?.isActive == true && seeker?.hidesNavigationBarDuringPresentation == true }
    private var inPlace: Bool { isStacked && searches }
    private var lead: [BarPiece] = [], trail: [BarPiece] = [], dressed = false, at: CGPoint?
    static var high: CGFloat { BarSize.top }
    static var tall: CGFloat { BarSize.large }
    /// The top controller's own title, when its item has none.
    private var title: String? { topItem?.title ?? stack?.line.last?.title }
    var isLarge: Bool { !inPlace && prefersLargeTitles && traitCollection.verticalSizeClass != .compact && (topItem?.largeTitleDisplayMode ?? .automatic) != .never && (topItem?.largeTitleDisplayMode == .always || (items?.count ?? 0) < 2 || stack == nil) }
    var full: CGFloat {
        let field = isStacked ? seeker?.searchBar.barHigh ?? 0 : 0
        return inPlace ? field : Self.high + (isLarge ? Self.tall : 0) + field
    }
    func changed() { dressed = false; setNeedsLayout(); stack?.viewIfLoaded?.setNeedsLayout() }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: s.width, height: stands) }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: stands) }

    // MARK: As what is under it is scrolled
    private weak var page: UIScrollView?
    /// How far that is pulled further down than the bar is high: it goes with it.
    private(set) var over: CGFloat = 0
    /// What of it folds away: the field of a search first, and then a large title.
    private var folds: (field: CGFloat, title: CGFloat) {
        guard page != nil, !isAway, !inPlace else { return (0, 0) }
        return (isStacked && topItem?.hidesSearchBarWhenScrolling == true ? seeker?.searchBar.barHigh ?? 0 : 0, isLarge ? Self.tall : 0)
    }
    /// How much of that is away. A screen begins without the field.
    private var folded: CGFloat { let f = folds; return min(topItem?.folded ?? f.field, f.field + f.title) }
    var gives: (folded: CGFloat, field: CGFloat) { (folded, folds.field) }
    /// How high it is now, and how much of the top of the screen is its own
    var stands: CGFloat { full - folded }
    func follows(_ s: UIScrollView?) {
        // After a search all of it is there.
        if isAway || inPlace { topItem?.folded = 0 }
        guard page !== s else { return }
        if page?.bar === self { page?.bar = nil }
        (page, over) = (s, 0)
        s?.bar = self
        page?.loose.top = folds.field + folds.title - folded
    }
    /// It gets lower with it, and higher again, as long as a finger has it. Where an app puts it somewhere, with a motion or without, a large title
    /// is there or not: it goes once its room is used up, and is back when the page begins lower than the bar ends. The field opens with a motion.
    func scrolled(_ s: UIScrollView) {
        guard s === page else { return }
        let f = folds, most = f.field + f.title, was = folded, wasOver = over, by = s.going == .held || s.going == .coasts, isUnder = s.contentInsetAdjustmentBehavior != .never && s.safeAreaInsets.top > 0
        let under = s.contentOffset.y + s.adjustedContentInset.top, pull = (isUnder || !by ? full - was : full) - under
        var to = max(0, min(full - pull, most))
        if !by {
            let isGone = f.title > 0 && (was > most - 0.5 ? under > -0.1 : pull <= full - most)
            to = isGone ? most : pull >= full ? 0 : s.going == .glides ? min(to, f.field) : f.field
        }
        over = by ? max(0, pull - full) : 0
        guard to != was || over != wasOver else { return }
        topItem?.folded = to
        s.loose.top = isUnder ? most - to : 0
        stack?.folds()
        setNeedsLayout()
    }
    /// What begins further down than the bar ends, as with more room over it than the bar's, begins without a large title.
    func begins() {
        guard let page, folds.title > 0, folded < folds.field + folds.title else { return }
        topItem?.folded = folds.field + folds.title
        page.loose.top = 0
        stack?.folds()
        setNeedsLayout()
    }
    /// Nothing comes to rest with a part of it half away.
    func lands(_ y: CGFloat, _ s: UIScrollView) -> CGFloat {
        let f = folds, a = -s.adjustedContentInset.top - folded, b = a + f.field, c = b + f.title
        for (a, b) in [(a, b), (b, c)] where y > a && y < b { return y < (a + b) / 2 ? a : b }
        return y
    }
    /// How much of a large title is away, or how far it is pulled down with the page; and how far that has gone under the bar.
    private var up: CGFloat { over > 0 ? -over : max(0, folded - folds.field) }
    private var gone: CGFloat { up + max(0, page.map { $0.contentOffset.y + $0.adjustedContentInset.top } ?? 0) }

    private func dress() {
        dressed = true
        let field = isStacked ? seeker?.searchBar : nil
        for v in subviews where v !== field { v.removeFromSuperview() }
        if let field { field.place = .bar; if field.superview !== self { addSubview(field) } }
        guard let i = topItem, !inPlace else { (lead, trail) = ([], []); return }
        lead = BarPiece.of(i.leftBarButtonItems ?? [], deep: true)
        if (items?.count ?? 0) > 1, !i.hidesBackButton, lead.isEmpty || i.leftItemsSupplementBackButton {
            let own = UIBarButtonItem(image: UIImage(systemName: "chevron.left"), style: .plain, target: nil, action: nil), b = BarButton(own, deep: true) { [weak self] in self?.goBack() }
            b.accessibilityLabel = backItem?.backBarButtonItem?.title ?? backItem?.backButtonTitle ?? backItem?.title ?? stack.flatMap { s in let all = s.line; return all.count > 1 ? all[all.count - 2].title : nil } ?? "Back"
            b.isBack = true
            lead.insert(BarPiece(cells: [b]), at: 0)
        }
        // The first is the one nearest to the edge.
        trail = BarPiece.of((i.rightBarButtonItems ?? []).reversed(), deep: true)
        for b in (i.leftBarButtonItems ?? []) + (i.rightBarButtonItems ?? []) { b.shows = [{ [weak self] in self?.changed() }] }
        for p in lead + trail { p.cells.forEach(addSubview) }
        if let v = i.titleView { if v is UISearchBar { insertSubview(v, at: 0) } else { addSubview(v) } }
    }
    override open var part: AskedPart? {
        var all: [NSObject] = (lead + trail).flatMap(\.cells)
        if inPlace {} else if let v = topItem?.titleView { all.append(v) } else if let title, !title.isEmpty {
            let big = isLarge && up < Self.tall - 10, s = big ? NSAttributedString(string: title, attributes: [.font: UIFont.systemFont(ofSize: 34, weight: .bold)]).size() : words()?.1.size ?? .zero
            let r = big ? CGRect(x: 16, y: Self.high + 3.67 - up, width: s.width, height: s.height) : CGRect(origin: at ?? .zero, size: s), px = max(1, traitCollection.displayScale)
            // Whole pixels around it, as a label has
            let wide = (r.width * px).rounded(.up) / px, x = big ? r.minX : ((r.midX - wide / 2) * px + 0.01).rounded(.down) / px, top = (r.minY * px).rounded(.down) / px
            all.append(AskedPiece(self, .staticText, title, CGRect(x: x, y: top, width: wide, height: (r.maxY * px).rounded(.up) / px - top)))
        }
        if isStacked, let b = seeker?.searchBar, !b.isHidden { all += b.subviews }
        return AskedPart(.navigationBar, all, byPlace: true, symbol: title ?? "")
    }
    private func goBack() { if let stack { stack.goBack() } else { popItem(animated: true) } }
    open override func layoutSubviews() {
        super.layoutSubviews()
        if !dressed { dress() }
        var x = BarSize.side, right = bounds.width - BarSize.side
        for i in lead.indices { lead[i].lay(x, 0, deep: true); x = lead[i].frame.maxX + 12 }
        for i in trail.indices.reversed() { right -= trail[i].width(true); trail[i].lay(right, 0, deep: true); right -= 12 }
        func middle(_ s: CGSize) -> CGPoint { var at = bounds.midX - s.width / 2; if at < x || at + s.width > right { at = lead.isEmpty ? max(x, right - s.width) : x }; return CGPoint(x: at, y: 22 - s.height / 2) }
        if isStacked, let b = seeker?.searchBar {
            let away = min(folded, folds.field), h = b.barHigh - away
            b.open_ = BarSize.field - min(away, BarSize.field)
            b.isHidden = h < 0.5
            // On the page itself it lies flat, and on glass once that is under it.
            if b.searchTextField.bed != .none { b.searchTextField.bed = !inPlace && (folds.field > 0 || isLarge && up < 36) ? .flat : .glass }
            b.frame = CGRect(x: 0, y: stands + over - h, width: bounds.width, height: h)
        }
        // A field of a search takes all of it, and reaches under it.
        if let b = topItem?.titleView as? UISearchBar, !inPlace { b.beside = (lead.isEmpty ? x : x - 4, trail.isEmpty ? bounds.width - right : bounds.width - right - 4); b.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 64); at = nil }
        else if inPlace { at = nil } else if let v = topItem?.titleView { let s = v.bounds.size == .zero ? v.sizeThatFits(CGSize(width: right - x, height: 44)) : v.bounds.size; v.frame = CGRect(origin: middle(s), size: s); at = nil } else if let l = words(right - x) { at = middle(l.1.size) } else { at = nil }
    }
    private func words(_ room: CGFloat = .infinity) -> (NSAttributedString, TextLines, UIFont)? {
        guard let title, !title.isEmpty else { return nil }
        let look = (under > 0 ? usual : edge).titleTextAttributes.merging(titleTextAttributes ?? [:]) { a, _ in a }, f = look[.font] as? UIFont ?? .systemFont(ofSize: 17, weight: .semibold), s = NSAttributedString(string: title, attributes: look.merging([.font: f]) { a, _ in a })
        return (s, s.lines(width: max(0, room), atMost: 1, font: f), f)
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { paint(into: list, scale: scale, buttons: true) }
    /// Each piece of its buttons, where it is in the bar's superview.
    func buttons(_ scale: CGFloat) -> PageTurn.Buttons {
        (lead + trail).map { p in
            let plate = DisplayList(), sign = DisplayList()
            for l in [plate, sign] { l.transform(CGAffineTransform(translationX: frame.minX, y: frame.minY)) }
            if p.cells.first?.item.customView == nil { p.paint(self, into: plate) }
            for c in p.cells { sign.save(); sign.transform(CGAffineTransform(translationX: c.frame.minX, y: c.frame.minY)); c.layer.writeOwn(into: sign, scale: scale); sign.restore() }
            return PageTurn.Button(at: p.frame.offsetBy(dx: frame.minX, dy: frame.minY), plate: plate, sign: sign)
        }
    }
    func paint(into list: DisplayList, scale: CGFloat, buttons: Bool) {
        let dark = traitCollection.userInterfaceStyle == .dark, gone = (gone * scale).rounded() / scale, up = (up * scale).rounded() / scale, large = isLarge, over = convert(CGPoint.zero, to: window).y, r = CGRect(x: -2, y: -max(over, 0) - 2, width: bounds.width + 4, height: max(over, 0) + 2 + Self.high)
        let share = max(0, min(1, (gone - (large ? isStacked && folds.field == 0 ? Self.tall : 36 : 0)) / 16)), look = share > 0 ? usual : edge
        if look.ground == .solid || look.backgroundColor != nil { list.fill(.rect(r), .color(Looks.ink(look.backgroundColor ?? .systemBackground, traitCollection))) }
        else if share > 0, look.ground == .usual { list.scrolled(under: r, share, dark: dark, scale: scale) }
        let ink = Looks.ink(.label, traitCollection)
        if large, up < Self.tall, let title {
            let said = look.largeTitleTextAttributes.merging(largeTitleTextAttributes ?? [:]) { a, _ in a }, f = said[.font] as? UIFont ?? .systemFont(ofSize: 34, weight: .bold), s = NSAttributedString(string: title, attributes: said.merging([.font: f]) { a, _ in a }), l = s.lines(width: bounds.width - 32, atMost: 1, font: f)
            list.save()
            if up > 0 { list.clip(.rect(CGRect(x: 0, y: Self.high, width: bounds.width, height: Self.tall))) }
            s.write(l, at: CGPoint(x: 16, y: Self.high + 3.67 - up), font: f, color: ink, into: list)
            list.restore()
        }
        if !buttons, let v = topItem?.titleView { list.save(); list.transform(CGAffineTransform(translationX: v.frame.minX, y: v.frame.minY)); v.layer.writeOwn(into: list, scale: scale); list.restore() }
        if buttons { for p in lead + trail where p.cells.first?.item.customView == nil { p.paint(self, into: list) } }
        if let at, let (s, l, f) = words(bounds.width - 32) {
            let share = large ? max(0, min(1, (up - 36) / 16)) : 1
            if share > 0 { list.layer(opacity: share); s.write(l, at: CGPoint(x: (at.x * scale).rounded() / scale, y: (at.y * scale).rounded() / scale), font: f, color: ink, into: list); list.restore() }
        }
    }
    /// What scrolls under it gets the fingers that miss its buttons.
    open override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let v = super.hitTest(p, with: event); return v === self ? nil : v }

    // MARK: For a bar that SwiftUI draws: what the app said of all of them at once
    @_spi(Modules) public static func words(large: Bool) -> [NSAttributedString.Key: Any] {
        guard let b = Stamps.said(UINavigationBar.self) else { return [:] }
        return large ? b.standardAppearance.largeTitleTextAttributes.merging(b.largeTitleTextAttributes ?? [:]) { a, _ in a } : b.standardAppearance.titleTextAttributes.merging(b.titleTextAttributes ?? [:]) { a, _ in a }
    }
    /// What lies under it: a colour, or nothing at all. Nil leaves it as the system has it.
    @_spi(Modules) public static func ground(scrolled: Bool, _ t: UITraitCollection) -> CGColor?? {
        guard let b = Stamps.said(UINavigationBar.self) else { return nil }
        let a = scrolled ? b.standardAppearance : b.scrollEdgeAppearance ?? b.standardAppearance
        if a.ground == .solid || a.backgroundColor != nil { return .some(Looks.ink(a.backgroundColor ?? .systemBackground, t)) }
        return a.ground == .clear ? .some(nil) : nil
    }
}

@MainActor @preconcurrency open class UIToolbar: UIView {
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    open var items: [UIBarButtonItem]? { didSet { dressed = false; setNeedsLayout() } }
    open func setItems(_ all: [UIBarButtonItem]?, animated: Bool) { items = all }
    open var isTranslucent = true { didSet { if isTranslucent != oldValue { superview?.setNeedsLayout() } } }
    open var barStyle = UIBarStyle.default { didSet { overrideUserInterfaceStyle = barStyle == .black ? .dark : .unspecified } }
    open var barTintColor: UIColor?, standardAppearance = UIToolbarAppearance(), scrollEdgeAppearance: UIToolbarAppearance?
    private var pieces: [BarPiece?] = [], dressed = false
    /// The field of a search, and which of the pieces it stands for. While one searches there is nothing else.
    var seat: LowSeat? { didSet { if seat !== oldValue { oldValue?.removeFromSuperview(); dressed = false; setNeedsLayout() } } }
    private var seatAt = 0
    private var seeks: Bool { seat?.bar.seeker?.isActive == true }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: s.width, height: BarSize.tools) }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: BarSize.tools) }
    private func dress() {
        dressed = true
        for v in subviews where v !== seat { v.removeFromSuperview() }
        pieces = []
        if let seat, seat.superview !== self { addSubview(seat) }
        guard !seeks else { return }
        // Those between two gaps are on one piece of glass.
        var run: [UIBarButtonItem] = []
        func close() { if !run.isEmpty { pieces += BarPiece.of(run, deep: false).map { $0 }; run = [] } }
        for i in items ?? [] { i.shows = [{ [weak self] in self?.dressed = false; self?.setNeedsLayout() }] }
        var found = false
        for i in items ?? [] where !i.isHidden { if i.isSeat { close(); (seatAt, found) = (pieces.count, true); pieces.append(nil) } else if i.kind == .flexibleSpace { close(); pieces.append(nil) } else { run.append(i) } }
        close()
        if !found { seatAt = pieces.count; if seat != nil { pieces.append(nil) } }
        for p in pieces { p?.cells.forEach(addSubview) }
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        if !dressed { dress() }
        let deep = BarSize.toolsAreDeep
        if let seat {
            // The field has all the room that the others leave.
            let all = pieces.count < 2 ? BarSize.fieldAlone : seeks ? BarSize.fieldOpen : .infinity, near: CGFloat = seeks && bounds.height == BarSize.tools && isOverKeys && !deep ? 8 : BarSize.toolsSide, side = max(near, (bounds.width - all) / 2), wide = pieces.compactMap { $0?.width(deep) }, rest = bounds.width - 2 * side - wide.reduce(0, +) - 12 * CGFloat(wide.count)
            var x = side
            if pieces.isEmpty { seat.frame = CGRect(x: x, y: 0, width: bounds.width - 2 * side, height: BarSize.tools) }
            for i in pieces.indices {
                if i == seatAt { seat.frame = CGRect(x: x, y: 0, width: max(0, rest), height: BarSize.tools); x = seat.frame.maxX + 12 } else if let w = pieces[i]?.width(deep) { pieces[i]!.lay(x, 0, deep: deep); x += w + 12 }
            }
            seat.setNeedsLayout()
            return
        }
        let taken = pieces.reduce(0) { $0 + ($1?.width(deep) ?? 0) }, gaps = pieces.filter { $0 == nil }.count, side = BarSize.toolsSide, one = gaps > 0 ? max(0, bounds.width - 2 * side - taken) / CGFloat(gaps) : 0
        var x = gaps > 0 ? side : bounds.midX - (taken + 12 * CGFloat(max(0, pieces.count - 1))) / 2
        for i in pieces.indices { if let w = pieces[i]?.width(deep) { pieces[i]!.lay(x, 0, deep: deep); x += w + (gaps > 0 ? 0 : 12) } else { x += one } }
    }
    /// It went up with the keys.
    var isOverKeys = false
    func changed() { dressed = false; setNeedsLayout() }
    override open var part: AskedPart? { AskedPart(.toolbar, subviews, frame: window?.bounds, symbol: "Toolbar") }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { Asked.isOn ? ("Toolbar", nil, []) : nil }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { for case let p? in pieces where p.cells.first?.item.customView == nil { p.paint(self, into: list) } }
    open override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let v = super.hitTest(p, with: event); return v === self ? nil : v }
}

// MARK: The controllers of one screen after another

@MainActor @preconcurrency public protocol UINavigationControllerDelegate: NSObjectProtocol {
    func navigationController(_ n: UINavigationController, willShow c: UIViewController, animated: Bool)
    func navigationController(_ n: UINavigationController, didShow c: UIViewController, animated: Bool)
    func navigationControllerSupportedInterfaceOrientations(_ n: UINavigationController) -> UIInterfaceOrientationMask
    func navigationControllerPreferredInterfaceOrientationForPresentation(_ n: UINavigationController) -> UIInterfaceOrientation
    func navigationController(_ n: UINavigationController, animationControllerFor o: UINavigationController.Operation, from: UIViewController, to: UIViewController) -> (any UIViewControllerAnimatedTransitioning)?
    func navigationController(_ n: UINavigationController, interactionControllerFor a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)?
}
extension UINavigationControllerDelegate {
    public func navigationController(_ n: UINavigationController, animationControllerFor o: UINavigationController.Operation, from: UIViewController, to: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { nil }
    public func navigationController(_ n: UINavigationController, interactionControllerFor a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)? { nil }
    public func navigationController(_ n: UINavigationController, willShow c: UIViewController, animated: Bool) {}
    public func navigationController(_ n: UINavigationController, didShow c: UIViewController, animated: Bool) {}
    public func navigationControllerSupportedInterfaceOrientations(_ n: UINavigationController) -> UIInterfaceOrientationMask { .allButUpsideDown }
    public func navigationControllerPreferredInterfaceOrientationForPresentation(_ n: UINavigationController) -> UIInterfaceOrientation { .portrait }
}
@MainActor @preconcurrency open class UINavigationController: UIViewController {
    @_foreign public nonisolated enum Operation: Int, Sendable { case none, push, pop }
    private var all: [UIViewController] = [] {
        didSet {
            let v = viewIfLoaded as? Screens
            for c in oldValue where !all.contains(c) { if let s = c.seeks { UIView.performWithoutAnimation { s.ends() } }; c.willMove(toParent: nil); c.moving = false; if v?.shown !== c { c.viewIfLoaded?.removeFromSuperview(); c.moved() } }
            for c in all where c.parent !== self { takesIn(c); c.moving = true; if c !== all.last { c.moved() } }
            // The next layout shows who is the last then.
            if let v { v.isDue = true; v.setNeedsLayout() }
            if let outer { outer.names() }
        }
    }
    /// One stack within another, as the columns of a UISplitViewController are on a phone: there is only the bar of the outer one, which has
    /// the names of all.
    var outer: UINavigationController? { parent as? UINavigationController }
    var outermost: UINavigationController { outer?.outermost ?? self }
    /// All screens, those of the stacks in it too
    var line: [UIViewController] { all.flatMap { ($0 as? UINavigationController)?.line ?? [$0] } }
    private func names() { if let outer { outer.names() } else if isViewLoaded { navigationBar.setItems(line.map(\.navigationItem), animated: false) } }
    fileprivate func goBack() { if let n = all.last as? UINavigationController, n.all.count > 1 { n.goBack() } else { popViewController(animated: true) } }
    /// Whose columns they are
    weak var columns: UISplitViewController?
    /// One that was given no name has that of its first screen.
    open override var title: String? { get { super.title ?? all.first?.title } set { super.title = newValue } }
    open override func show(_ c: UIViewController, sender: Any?) { pushViewController(c, animated: true) }
    override var tellsFirst: Bool { true }
    open var viewControllers: [UIViewController] { get { all } set { all = newValue } }
    open func setViewControllers(_ c: [UIViewController], animated: Bool) { turn(animated, back: c.count < all.count) { all = c } }
    open weak var delegate: (any UINavigationControllerDelegate)?
    open override var supportedInterfaceOrientations: UIInterfaceOrientationMask { delegate?.navigationControllerSupportedInterfaceOrientations(self) ?? super.supportedInterfaceOrientations }
    open var topViewController: UIViewController? { all.last }
    open var visibleViewController: UIViewController? { presentedViewController ?? (topViewController as? UINavigationController)?.visibleViewController ?? topViewController }
    public internal(set) var navigationBar = UINavigationBar(), toolbar: UIToolbar! = UIToolbar()
    final var hands: BarHands?
    open var isNavigationBarHidden: Bool { get { hidesBar || navigationBar.isSought } set { hidesBar = newValue } }
    private var hidesBar = false { didSet { viewIfLoaded?.setNeedsLayout() } }
    open func setNavigationBarHidden(_ h: Bool, animated: Bool) { if h != isNavigationBarHidden { slides(animated, navigationBar) { isNavigationBarHidden = h } } }
    open var isToolbarHidden = true { didSet { viewIfLoaded?.setNeedsLayout() } }
    open func setToolbarHidden(_ h: Bool, animated: Bool) { if h != isToolbarHidden { slides(animated, toolbar) { isToolbarHidden = h } } }
    /// A bar goes out at its end of the screen, or comes from there, and the screen gets its room meanwhile.
    private func slides(_ animated: Bool, _ bar: UIView, _ change: () -> Void) {
        guard animated, outer == nil, let v = viewIfLoaded as? Screens, v.window != nil, UIView.areAnimationsEnabled else { return change() }
        v.layoutIfNeeded()
        change()
        v.slides(bar)
    }
    public init(navigationBarClass b: AnyClass?, toolbarClass t: AnyClass?) {
        super.init(nibName: nil, bundle: nil)
        if let b = b as? UINavigationBar.Type { navigationBar = b.init(frame: .zero) }
        if let t = t as? UIToolbar.Type { toolbar = t.init(frame: .zero) }
    }
    /// A finger from the edge draws the upper screen away, and one from anywhere if nothing under it wants it.
    open var interactivePopGestureRecognizer: UIGestureRecognizer? { loadViewIfNeeded(); return (viewIfLoaded as? Screens)?.finger.edge }
    open var interactiveContentPopGestureRecognizer: UIGestureRecognizer? { loadViewIfNeeded(); return (viewIfLoaded as? Screens)?.finger.inside }
    public init(rootViewController c: UIViewController) { super.init(nibName: nil, bundle: nil); pushViewController(c, animated: false) }
    public override init(nibName: String?, bundle: Bundle?) { super.init(nibName: nibName, bundle: bundle) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    open override func loadView() { navigationBar.stack = self; view = Screens(self) }
    open func pushViewController(_ c: UIViewController, animated: Bool) { turn(animated, back: false) { all.append(c) } }
    /// Keeps how it looks before another controller comes.
    private func turn(_ animated: Bool, back: Bool, _ change: () -> Void) {
        let v = viewIfLoaded as? Screens, was = all
        v?.stops()
        if animated { v?.keep(back: back) }
        else { v?.host.kept = nil }
        change()
        // Who moves them is asked at once, and what goes along can be said from now on.
        if animated, let v, v.host.kept != nil, let from = v.shown, let to = all.last, from !== to {
            let pull = v.host.kept!.pull
            if pull == nil, let mover = delegate?.navigationController(self, animationControllerFor: back ? .pop : .push, from: from, to: to) { v.asks(mover, from, to, was) }
            else { going = Coordinator(v.host, lasts: 0.35, from: from, to: to, pull: pull, after: going) }
        }
        columns?.turned(back: back)
    }
    @discardableResult open func popViewController(animated: Bool) -> UIViewController? { guard all.count > 1 else { return nil }; var last: UIViewController?; turn(animated, back: true) { last = all.removeLast() }; return last }
    @discardableResult open func popToRootViewController(animated: Bool) -> [UIViewController]? { guard all.count > 1 else { return nil }; let gone = Array(all.dropFirst()); turn(animated, back: true) { all = [all[0]] }; return gone }
    @discardableResult open func popToViewController(_ c: UIViewController, animated: Bool) -> [UIViewController]? { guard let i = all.firstIndex(of: c) else { return nil }; let gone = Array(all.dropFirst(i + 1)); turn(animated, back: true) { all = Array(all.prefix(i + 1)) }; return gone }
    /// Its screen is made with its first layout: one that another was pushed over before that isn't made at all.
    open override func viewDidLoad() { super.viewDidLoad(); if let v = viewIfLoaded as? Screens { names(); v.isDue = true; v.setNeedsLayout() } }
    fileprivate func folds() { (viewIfLoaded as? Screens)?.folds() }
    func seat(of c: UIViewController) -> UIView? { (viewIfLoaded as? Screens)?.seat(of: c) }
    /// The upper one is under a finger from here on, which may let it come back.
    fileprivate func draws() { all.removeLast() }
    fileprivate func comesBack(all: [UIViewController]) { self.all = all; names() }
    fileprivate func comesBack(_ c: UIViewController) { all.append(c); names() }
    fileprivate func show() { guard let v = viewIfLoaded as? Screens else { return }; v.isDue = false; names(); v.show(topViewController) }

    /// The controller's view with the bars over it.
    private final class Screens: UIView {
        private unowned let own: UINavigationController
        private let room = Panel()
        private(set) weak var shown: UIViewController?
        /// Another one is to be shown with the next layout.
        var isDue = false
        init(_ c: UINavigationController) { own = c; super.init(frame: UIScreen.main.bounds); addSubview(room); addSubview(c.navigationBar); addSubview(c.toolbar); _ = finger }
        required init?(coder: NSCoder) { unready() }
        /// The bar at the bottom is there even if nobody sees it.
        override var part: AskedPart? { AskedPart(.other, (own.isNavigationBarHidden || own.navigationBar.isAway || own.outer != nil ? [] : [own.navigationBar]) + [room] + (own.outer != nil && own.toolbar.isHidden ? [] : [own.toolbar.isHidden ? AskedPiece(self, .toolbar, "Toolbar", name: "Toolbar") : own.toolbar])) }
        /// How it looked until now; and while one screen makes room for the other.
        var kept: PageTurn?
        private var turn: PageTurn?, turns = 0
        /// Who has the bar makes one go and the other come.
        var host: Screens { (own.outer?.viewIfLoaded as? Screens)?.host ?? self }
        func keep(back: Bool, _ pull: PagePull? = nil) {
            guard shown != nil, window != nil, UIView.areAnimationsEnabled else { return }
            let host = host
            if host !== self { return host.keep(back: back, pull) }
            layoutIfNeeded()
            let k = traitCollection.displayScale
            seen { kept = PageTurn(page: page(k), buttons: own.isNavigationBarHidden ? [] : own.navigationBar.buttons(k), back: back, pull: pull) }
        }
        private(set) lazy var finger = PageFinger(on: self) { [weak self] in self?.may($0) == true } begins: { [weak self] in self?.draws() }
        private var pull: (by: PagePull, over: (Bool) -> Void)?
        /// Whether a finger there may draw the upper screen away: where a button leads back.
        private func may(_ p: CGPoint) -> Bool {
            guard own.viewControllers.count > 1, pull == nil, host.turn?.isMoving != true, let i = own.line.last?.navigationItem else { return false }
            return !i.hidesBackButton && (i.leftItemsSupplementBackButton || (i.leftBarButtonItems ?? []).isEmpty)
        }
        private func draws() -> PagePull? {
            guard own.viewControllers.count > 1, pull == nil else { return nil }
            let p = PagePull { [weak self] in self?.host.setNeedsDisplay() } over: { [weak self] in self?.ends($0) }
            keep(back: true, p)
            guard host.kept != nil else { return nil }
            pull = (p, { _ in })
            own.draws()
            own.show()
            return p
        }
        private func ends(_ away: Bool) { guard let p = pull else { return }; pull = nil; p.over(away) }
        /// The app goes somewhere else while a finger has one of its screens: that screen is where the finger leads to.
        func stops() { guard let p = pull else { return }; p.by.stops(); ends(p.by.goes ?? true) }
        override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { stops() } }
        private func page(_ scale: CGFloat) -> DisplayList {
            let list = DisplayList(), bar = own.navigationBar
            room.layer.writeOwn(into: list, scale: scale)
            if !bar.isHidden { list.transform(CGAffineTransform(translationX: 0, y: bar.frame.minY)); bar.paint(into: list, scale: scale, buttons: false) }
            return list
        }
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
            guard let turn else { return }
            // The time is over, and the word of it is yet to come.
            guard turn.isMoving else {
                list.append(page(scale))
                if !own.isNavigationBarHidden { for b in own.navigationBar.buttons(scale) { list.append(b.plate); list.append(b.sign) } }
                return
            }
            turn.look(into: list, bounds, ground: Looks.ink(.systemBackground, traitCollection), scale: scale, buttons: own.isNavigationBarHidden ? [] : own.navigationBar.buttons(scale)) { list.append(page(scale)) }
        }
        func show(_ c: UIViewController?) {
            if let p = ownPass, let c, c === p.to, shown !== c { ownPass = nil; host.kept = nil; return passes(p.passing, c, p.before) }
            ownPass = nil
            let host = host, turn = host.kept, moves = turn != nil
            host.kept = nil
            guard shown !== c else { return }
            // A bar of tabs may make room, or come back.
            own.tabBarController?.viewIfLoaded?.setNeedsLayout()
            // It is made before the other one is told.
            c?.loadViewIfNeeded()
            let was = shown, pass = turn.map { own.going ?? Coordinator(host, lasts: 0.35, from: was, to: c, pull: $0.pull) }
            own.going = pass
            let left = was?.parts(moves), told = own.seen
            was?.navigationItem.searchController?.goes()
            was?.navigationItem.places(false)
            shown = c
            lay()
            var there: (() -> Void)?
            if let c {
                c.view.frame = place(c)
                c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                if told { there = c.coming(moves) { own.delegate?.navigationController(own, willShow: c, animated: moves); room.addSubview(c.view); was?.leavesItsPlace() }; c.givesFocusBack() } else { room.addSubview(c.view) }
                c.navigationItem.searchController?.isBack()
            }
            if was?.viewIfLoaded?.superview === room { was?.leavesItsPlace() }
            func done() {
                left?()
                if was?.moving == false { was?.moved() }
                // The first one is there when the stack itself is.
                if was == nil, let there, own.arriving != nil { own.arriving!.append(there) } else { there?() }
                if let c, told { own.delegate?.navigationController(own, didShow: c, animated: moves) }
            }
            /// The finger let it come back: all is as it was.
            func comesBack() {
                guard let was, let c else { return }
                was.moving = nil
                let left = c.parts(true)
                c.leavesItsPlace()
                shown = was
                isDue = false
                own.comesBack(was)
                lay()
                let there = was.coming(true) { room.addSubview(was.view) }
                left()
                there()
            }
            let ends = host.run(turn, pass) { away in
                if let pass, own.going === pass { own.going = nil }
                if away { done() } else { comesBack() }
                pass?.ends()
            }
            // Who let the stack go as a finger had it hears nothing more; otherwise it is there until the end.
            if turn?.pull != nil { pull?.over = { [weak own] away in guard let own else { return }; ends(away); if away { own.columns?.turned(back: true) } } } else if let turn { turn.after { [own] in _ = own; ends(true) } } else { ends(true) }
        }
        /// How the app itself wants the next one to come, and who was there before it
        private var ownPass: (passing: Passing, to: UIViewController, before: [UIViewController])?
        func asks(_ mover: any UIViewControllerAnimatedTransitioning, _ from: UIViewController, _ to: UIViewController, _ before: [UIViewController]) {
            own.passing?.completeTransition(true)
            host.kept = nil
            let p = Passing(in: room, from: from, to: to, mover: mover, hand: own.delegate?.navigationController(own, interactionControllerFor: mover), known: true)
            ownPass = (p, to, before)
            own.passing = p
        }
        /// As the app itself moves them. A hand may let the old one come back.
        private func passes(_ p: Passing, _ c: UIViewController, _ before: [UIViewController]) {
            guard let was = shown else { return }
            own.tabBarController?.viewIfLoaded?.setNeedsLayout()
            c.loadViewIfNeeded()
            var there: (() -> Void)?
            let left = was.parts(true)
            was.navigationItem.searchController?.goes()
            was.navigationItem.places(false)
            p.views = (was.view, c.view)
            p.stands = { [unowned self] who, first in who === c ? first ? .zero : place(c) : first ? place(was) : .zero }
            p.over = { [weak self, weak own] ok in
                guard let self, let own else { return }
                let stays = ok ? c : was
                if !ok { c.parts(true)() }
                for v in room.subviews where v !== stays.viewIfLoaded { v.removeFromSuperview() }
                if ok {
                    c.view.frame = place(c)
                    if c.view.superview !== room { room.addSubview(c.view) }
                    left()
                    if was.moving == false { was.moved() }
                    there?()
                } else {
                    was.moving = nil
                    shown = was
                    was.view.frame = place(was)
                    own.comesBack(all: before)
                    isDue = false
                    was.coming(true) { if was.view.superview !== room { room.addSubview(was.view) } }()
                    own.delegate?.navigationController(own, willShow: was, animated: true)
                }
                own.delegate?.navigationController(own, didShow: stays, animated: true)
                own.passing = nil
                lay()
            }
            shown = c
            UIView.transition(with: own.navigationBar, duration: p.transitionDuration, options: .transitionCrossDissolve) { self.lay() }
            c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            there = c.coming(true) { own.delegate?.navigationController(own, willShow: c, animated: true); p.begins(); room.layoutIfNeeded() }
            c.navigationItem.searchController?.isBack()
        }
        /// One makes room for the other, if it is to be seen. What it gives is called when that is over.
        private func run(_ turn: PageTurn?, _ pass: Coordinator?, _ over: @escaping (Bool) -> Void) -> (Bool) -> Void {
            (self.turn, turns) = (turn, turns + 1)
            turn?.marks()
            (room.layer.away, own.navigationBar.layer.away) = (turn != nil, turn != nil)
            setNeedsDisplay()
            if let pass { UIView.animate(withDuration: PageTurn.lasts, delay: 0, options: .curveEaseInOut, animations: pass.goesAlong) }
            turn?.pull?.hears = { [weak pass] in pass?.letsGo($0) }
            let mine = turns
            return { [weak self] away in
                over(away)
                guard let self, self.turns == mine else { return }
                self.turn = nil
                (self.room.layer.away, self.own.navigationBar.layer.away) = (false, false)
                self.setNeedsDisplay()
            }
        }
        override func keyboardMoved() { super.keyboardMoved(); if own.toolbar.seat != nil { setNeedsLayout() } }
        /// Where the results of a search go, over the screen and under the bars
        func seat(of c: UIViewController) -> UIView? { c === shown ? room : nil }
        override func layoutSubviews() {
            super.layoutSubviews()
            if isDue { own.show() } else { lay() }
        }
        /// What its bars leave of the screen
        private var clear: UIEdgeInsets {
            var i = safeAreaInsets
            if hasBar, !own.navigationBar.isAway { i.top = max(safeAreaInsets.top + roomOverBar, BarSize.drop) + own.navigationBar.stands }
            // A bar without anything in it takes no room from what goes on under it.
            if hasTools { i.bottom = BarSize.toolsRoom }
            return i
        }
        private var hasBar: Bool { !own.isNavigationBarHidden && own.outer == nil }
        private var hasTools: Bool { own.toolbar.seat != nil || !own.isToolbarHidden && own.toolbar.items?.isEmpty == false }
        /// Where the view of a screen goes: up to the bars, if it doesn't go on under them
        private func place(_ c: UIViewController) -> CGRect {
            var r = room.bounds
            let free = clear
            if hasBar, !c.goesUnder(.top, clear: own.navigationBar.isTranslucent) { r.origin.y = free.top; r.size.height -= free.top }
            if !own.isToolbarHidden, !c.goesUnder(.bottom, clear: own.toolbar.isTranslucent) { r.size.height -= hasTools ? free.bottom : BarSize.tools }
            return r
        }
        /// The bar that is on its way in or out
        private var slider: UIView?, slid = 0
        func slides(_ bar: UIView) {
            let first = bar.isHidden
            (slider, slid) = (bar, slid + 1)
            let mine = slid
            if first { UIView.performWithoutAnimation { lay(); bar.frame.origin.y = out(bar) } }
            UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 1, initialSpringVelocity: 0) { self.setNeedsLayout(); self.layoutIfNeeded() } completion: { [weak self] _ in
                guard let self, self.slid == mine else { return }
                self.slider = nil
                self.lay()
            }
        }
        private func out(_ bar: UIView) -> CGFloat { bar === own.toolbar ? bounds.height : -bar.frame.height }
        /// The bar got lower, or higher.
        func folds() {
            let bar = own.navigationBar
            bar.frame.size.height = bar.stands + bar.over
            room.safe = clear
            if let c = shown, !c.goesUnder(.top, clear: bar.isTranslucent) { c.viewIfLoaded?.frame = place(c) }
        }
        /// Only what lies lowest counts.
        private func first(_ v: UIView) -> UIScrollView? { var at: UIView? = v; while let one = at { if let s = one as? UIScrollView { return s }; at = one.subviews.first }; return nil }
        private func lay() {
            let safe = safeAreaInsets, bar = own.navigationBar, low = own.toolbar!
            if window != nil { shown?.navigationItem.places(true) }
            let item = own.outer == nil ? own.line.last?.navigationItem : nil, seeker = item?.isStacked == false && item?.isSqueezed == false ? item?.searchController : nil, away = bar.isAway
            bar.isHidden = !hasBar && slider !== bar
            seeker?.searchBar.place = .low
            low.seat = seeker?.seat
            low.isHidden = own.isToolbarHidden && low.seat == nil && slider !== low
            if !own.isToolbarHidden || slider !== low { low.items = own.isToolbarHidden ? nil : own.topViewController?.toolbarItems }
            bar.follows(own.outer == nil ? own.line.last.flatMap { c in c.contentScrollView(for: .top) ?? c.viewIfLoaded.flatMap(first) } : nil)
            bar.frame = CGRect(x: 0, y: max(safe.top + roomOverBar, BarSize.drop), width: bounds.width, height: away ? 0 : bar.stands + bar.over)
            if (bar.alpha == 0) != away {
                bar.alpha = away ? 0 : 1
                // It goes up as it fades.
                if Motion.now != nil { let up = CGPoint(x: 0, y: -UINavigationBar.tall); Swing.sheet.move(bar.layer, "position", away ? .zero : up, away ? up : .zero, adds: true) }
            }
            // The field goes up with the keys.
            let keys = window.map { convert(CGPoint(x: 0, y: Keyboard.top(in: $0)), from: $0).y } ?? bounds.height
            low.isOverKeys = seeker?.isActive == true && keys < bounds.height
            low.frame = CGRect(x: 0, y: low.isOverKeys ? keys - BarSize.toolsOverKeys : bounds.height - BarSize.toolsUp, width: bounds.width, height: BarSize.tools)
            if own.outer == nil, !hasBar { bar.frame.origin.y = out(bar) }
            if slider === low, own.isToolbarHidden, low.seat == nil { low.frame.origin.y = out(low) }
            room.frame = bounds
            room.safe = clear
            if let c = shown { c.viewIfLoaded?.frame = place(c) }
        }
        override func traitCollectionDidChange(_ t: UITraitCollection?) { super.traitCollectionDidChange(t); own.hands?.turned() }
    }
}
