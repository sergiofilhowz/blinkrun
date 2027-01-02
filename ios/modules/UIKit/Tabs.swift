@_spi(Modules) import Foundation
import CoreGraphics

// A bar of tabs, and the controller that shows one of its screens over it. Measured on Apple's simulator (iOS 27.2).

@_foreign public nonisolated enum UIBarStyle: Int, Sendable { case `default`, black, blackTranslucent }
/// What a button of a bar and a tab have in common.
@MainActor @preconcurrency open class UIBarItem: NSObject, UIAccessibilityIdentification {
    public required init?(coder: NSCoder) { unready("something of a bar out of an archive") }
    public override init() { super.init() }
    open var title: String? { didSet { changed() } }
    open var image: UIImage? { didSet { changed() } }
    open var isEnabled = true { didSet { changed() } }
    open var tag = 0, landscapeImagePhone: UIImage?, largeContentSizeImage: UIImage?, imageInsets = UIEdgeInsets.zero, landscapeImagePhoneInsets = UIEdgeInsets.zero, largeContentSizeImageInsets = UIEdgeInsets.zero
    /// It is no view, but what shows it says these for it. Its own, so that a class may answer them by itself.
    open override var accessibilityLabel: String? { get { Told.of(self)?.label.now?.string ?? (self as? UIBarButtonItem)?.said ?? (self as? UITabBarItem)?.title } set { Told.say(self) { $0.label.said = newValue?.spoken } } }
    open override var accessibilityHint: String? { get { Told.of(self)?.hint.now?.string } set { Told.say(self) { $0.hint.said = newValue?.spoken } } }
    open override var accessibilityValue: String? { get { Told.of(self)?.value.now?.string } set { Told.say(self) { $0.value.said = newValue?.spoken } } }
    open var accessibilityIdentifier: String? { get { Told.of(self)?.name.now } set { Told.say(self) { $0.name.said = newValue } } }
    /// Whoever shows it looks again.
    var shows: [() -> Void] = []
    func changed() { shows.forEach { $0() } }
    var looks: [UIControl.State: [NSAttributedString.Key: Any]] = [:]
    open func setTitleTextAttributes(_ a: [NSAttributedString.Key: Any]?, for s: UIControl.State) { looks[s] = a; changed() }
    open func titleTextAttributes(for s: UIControl.State) -> [NSAttributedString.Key: Any]? { looks[s] }
}

@MainActor @preconcurrency open class UITabBarItem: UIBarItem {
    private static let names = ["More", "Favorites", "Featured", "Top Rated", "Recents", "Contacts", "History", "Bookmarks", "Search", "Downloads", "Most Recent", "Most Viewed"]
    private static let signs = ["ellipsis", "star.fill", "star.fill", "star.fill", "clock.fill", "person.crop.circle.fill", "clock.fill", "book.fill", "magnifyingglass", "square.and.arrow.down.fill", "clock.fill", "list.number"]
    @_foreign public nonisolated enum SystemItem: Int, Sendable { case more, favorites, featured, topRated, recents, contacts, history, bookmarks, search, downloads, mostRecent, mostViewed }
    /// What the system calls it
    let kind: SystemItem?
    public override init() { kind = nil; super.init() }
    public init(title: String?, image: UIImage?, tag: Int) { kind = nil; super.init(); (self.title, self.image, self.tag) = (title, image, tag) }
    public init(title: String?, image: UIImage?, selectedImage: UIImage?) { kind = nil; super.init(); (self.title, self.image, self.selectedImage) = (title, image, selectedImage) }
    public init(tabBarSystemItem k: SystemItem, tag: Int) { kind = k; super.init(); self.tag = tag; (title, image) = (String(system: Self.names[k.rawValue], as: "tab"), UIImage(systemName: Self.signs[k.rawValue])) }
    public required init?(coder: NSCoder) { kind = coder.nib?.tab; super.init(); if let k = kind { (title, image) = (String(system: Self.names[k.rawValue], as: "tab"), UIImage(systemName: Self.signs[k.rawValue])) }; coder.nib?.read(self) }
    open var selectedImage: UIImage? { didSet { changed() } }
    open var badgeValue: String? { didSet { changed() } }
    open var badgeColor: UIColor? { didSet { changed() } }
    open var titlePositionAdjustment = UIOffset.zero { didSet { changed() } }
    open var standardAppearance: UITabBarAppearance? { didSet { changed() } }
    open var scrollEdgeAppearance: UITabBarAppearance? { didSet { changed() } }
    open var isSpringLoaded = false
    private var badges: [UIControl.State: [NSAttributedString.Key: Any]] = [:]
    open func setBadgeTextAttributes(_ a: [NSAttributedString.Key: Any]?, for s: UIControl.State) { badges[s] = a; changed() }
    open func badgeTextAttributes(for s: UIControl.State) -> [NSAttributedString.Key: Any]? { badges[s] }
    var words: String { title ?? "" }
    /// A `UITab` stands in a bar with the filled one of its symbol, where there is one.
    var fills = false
    /// The picture, a symbol as large as those of tabs are.
    func picture(_ on: Bool) -> UIImage? {
        let own = (on ? selectedImage : nil) ?? image
        let it = own.flatMap { i in fills ? i.symbolName.flatMap { Symbol.isKnown($0 + ".fill") ? UIImage(systemName: $0 + ".fill")!.with(i.renderingMode, look: i.symbolLook) : nil } : nil } ?? own
        // Only the shape of a picture counts, unless it says otherwise.
        return it.map { $0.symbolName == nil ? $0.renderingMode == .automatic ? $0.seen(.current).withRenderingMode(.alwaysTemplate) : $0 : $0.symbolLook == Symbol.Look() ? $0.with(look: Phone.current.isLying ? Looks.tabPictureLying : Looks.tabPicture) : $0 }
    }
}

@MainActor @preconcurrency open class UITabBarItemStateAppearance: NSObject {
    func says(as o: UITabBarItemStateAppearance) -> Bool { titlePositionAdjustment == o.titlePositionAdjustment && iconColor == o.iconColor && badgeBackgroundColor == o.badgeBackgroundColor && Stamps.same(titleTextAttributes, o.titleTextAttributes) && Stamps.same(badgeTextAttributes, o.badgeTextAttributes) }
    open var titleTextAttributes: [NSAttributedString.Key: Any] = [:], titlePositionAdjustment = UIOffset.zero, iconColor: UIColor?, badgePositionAdjustment = UIOffset.zero, badgeBackgroundColor: UIColor?, badgeTextAttributes: [NSAttributedString.Key: Any] = [:], badgeTitlePositionAdjustment = UIOffset.zero
    func take(_ o: UITabBarItemStateAppearance) { (titleTextAttributes, titlePositionAdjustment, iconColor, badgePositionAdjustment, badgeBackgroundColor, badgeTextAttributes, badgeTitlePositionAdjustment) = (o.titleTextAttributes, o.titlePositionAdjustment, o.iconColor, o.badgePositionAdjustment, o.badgeBackgroundColor, o.badgeTextAttributes, o.badgeTitlePositionAdjustment) }
}
@MainActor @preconcurrency open class UITabBarItemAppearance: NSObject {
    public required init(coder: NSCoder) { unready("how the tabs of a bar look out of an archive") }
    func says(as o: UITabBarItemAppearance) -> Bool { normal.says(as: o.normal) && selected.says(as: o.selected) && disabled.says(as: o.disabled) && focused.says(as: o.focused) }
    @_foreign public nonisolated enum Style: Int, Sendable { case stacked, inline, compactInline }
    public init(style: Style = .stacked) { super.init() }
    public convenience override init() { self.init(style: .stacked) }
    open func configureWithDefault(for s: Style) {}
    public let normal = UITabBarItemStateAppearance(), selected = UITabBarItemStateAppearance(), disabled = UITabBarItemStateAppearance(), focused = UITabBarItemStateAppearance()
    open override func isEqual(_ o: Any?) -> Bool { (o as? UITabBarItemAppearance).map { $0 === self || $0.says(as: self) } ?? false }
    open override var hash: Int { 1 }
    func take(_ o: UITabBarItemAppearance) { normal.take(o.normal); selected.take(o.selected); disabled.take(o.disabled); focused.take(o.focused) }
    var copied: UITabBarItemAppearance { copy(with: nil) as! UITabBarItemAppearance }
}
@MainActor @preconcurrency open class UITabBarAppearance: UIBarAppearance {
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? UITabBarAppearance, super.isEqual(o) else { return false }; return o === self || zip(all, o.all).allSatisfy { $0 === $1 || $0.says(as: $1) } && selectionIndicatorTintColor == o.selectionIndicatorTintColor && selectionIndicatorImage == o.selectionIndicatorImage && stackedItemPositioning == o.stackedItemPositioning && stackedItemWidth == o.stackedItemWidth && stackedItemSpacing == o.stackedItemSpacing }
    private var all: [UITabBarItemAppearance] { [stackedLayoutAppearance, inlineLayoutAppearance, compactInlineLayoutAppearance] }
    open var stackedLayoutAppearance = UITabBarItemAppearance(), inlineLayoutAppearance = UITabBarItemAppearance(style: .inline), compactInlineLayoutAppearance = UITabBarItemAppearance(style: .compactInline)
    open var selectionIndicatorTintColor: UIColor?, selectionIndicatorImage: UIImage?, stackedItemPositioning = UITabBar.ItemPositioning.automatic, stackedItemWidth: CGFloat = 0, stackedItemSpacing: CGFloat = 0
    override func take(_ o: UIBarAppearance) {
        super.take(o)
        guard let o = o as? UITabBarAppearance else { return }
        (stackedLayoutAppearance, inlineLayoutAppearance, compactInlineLayoutAppearance) = (o.stackedLayoutAppearance.copied, o.inlineLayoutAppearance.copied, o.compactInlineLayoutAppearance.copied)
        (selectionIndicatorTintColor, selectionIndicatorImage, stackedItemPositioning, stackedItemWidth, stackedItemSpacing) = (o.selectionIndicatorTintColor, o.selectionIndicatorImage, o.stackedItemPositioning, o.stackedItemWidth, o.stackedItemSpacing)
    }
}
@MainActor @preconcurrency public protocol UITabBarDelegate: NSObjectProtocol {
    func tabBar(_ b: UITabBar, didSelect i: UITabBarItem)
    func tabBar(_ b: UITabBar, willBeginCustomizing items: [UITabBarItem])
    func tabBar(_ b: UITabBar, didBeginCustomizing items: [UITabBarItem])
    func tabBar(_ b: UITabBar, willEndCustomizing items: [UITabBarItem], changed: Bool)
    func tabBar(_ b: UITabBar, didEndCustomizing items: [UITabBarItem], changed: Bool)
}
extension UITabBarDelegate {
    public func tabBar(_ b: UITabBar, didSelect i: UITabBarItem) {}
    public func tabBar(_ b: UITabBar, willBeginCustomizing items: [UITabBarItem]) {}
    public func tabBar(_ b: UITabBar, didBeginCustomizing items: [UITabBarItem]) {}
    public func tabBar(_ b: UITabBar, willEndCustomizing items: [UITabBarItem], changed: Bool) {}
    public func tabBar(_ b: UITabBar, didEndCustomizing items: [UITabBarItem], changed: Bool) {}
}

@MainActor @preconcurrency open class UITabBar: UIView, Springing {
    open var isSpringLoaded = false
    @_foreign public nonisolated enum ItemPositioning: Int, Sendable { case automatic, fill, centered }
    private final class One: UIView {
        let item: UITabBarItem
        unowned let bar: UITabBar
        init(_ i: UITabBarItem, _ b: UITabBar) { (item, bar) = (i, b); super.init(frame: .zero); isUserInteractionEnabled = false }
        required init?(coder: NSCoder) { nil }
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { bar.paint(self, into: list, scale: scale) }
        override var standsFor: NSObject? { item }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (item.words, bar.isLittle ? String(system: "Collapsed") : item.badgeValue.map { n in Int(n).map { String(system: "{0} items", one: "{0} item", $0) } ?? n }, bar.selectedItem === item ? [.button, .selected] : .button) }
        override var part: AskedPart? {
            let p = item.picture(false).map { i -> NSObject in let lies = bounds.height < 50 && bounds.width != bounds.height; return AskedPiece(self, .image, i.symbolName.map(SymbolWords.low), name: i.symbolName ?? i.named?.name, Looks.place(i, middle: CGPoint(x: lies ? 6 + i.size.width / 2 : bounds.midX, y: lies || bounds.width == bounds.height ? bounds.midY : Looks.tabMiddle), scale: max(1, traitCollection.displayScale))) }
            return AskedPart(.button, p.map { [$0] } ?? [])
        }
    }
    private var ones: [One] = []
    open weak var delegate: (any UITabBarDelegate)?
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    private var own: [UITabBarItem]?
    open var items: [UITabBarItem]? { get { own } set { setItems(newValue, animated: false) } }
    open func setItems(_ all: [UITabBarItem]?, animated: Bool) {
        own = all
        ones.forEach { $0.removeFromSuperview() }
        ones = (all ?? []).map { i in
            let o = One(i, self)
            i.shows.append { [weak self, weak o] in o?.setNeedsDisplay(); self?.setNeedsLayout(); self?.setNeedsDisplay() }
            addSubview(o)
            return o
        }
        if let s = selectedItem, !(all ?? []).contains(s) { selectedItem = nil }
        setNeedsLayout()
        setNeedsDisplay()
    }
    open weak var selectedItem: UITabBarItem? { didSet { if oldValue !== selectedItem { goes(); ones.forEach { $0.setNeedsDisplay() }; setNeedsDisplay() } } }
    @discardableResult open func endCustomizing(animated: Bool) -> Bool { false }
    open func beginCustomizingItems(_ i: [UITabBarItem]) { unready("tabs that somebody puts in another order") }
    open var isCustomizing: Bool { false }
    open var barTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var unselectedItemTintColor: UIColor? { didSet { ones.forEach { $0.setNeedsDisplay() } } }
    private var through: Bool?
    /// A picture that one can't see through makes it one where nothing goes on below.
    open var isTranslucent: Bool { get { through ?? (backgroundImage?.coversAll != true) } set { if newValue != isTranslucent { superview?.setNeedsLayout() }; through = newValue } }
    open var barStyle = UIBarStyle.default, itemPositioning = ItemPositioning.automatic, itemWidth: CGFloat = 0, itemSpacing: CGFloat = 0
    open var backgroundImage: UIImage? { didSet { superview?.setNeedsLayout() } }
    open var shadowImage: UIImage?, selectionIndicatorImage: UIImage?
    /// What an app has said of it, if it has
    private var dressed: UITabBarAppearance?
    open var standardAppearance = UITabBarAppearance() { didSet { dressed = standardAppearance; ones.forEach { $0.setNeedsDisplay() }; setNeedsDisplay() } }
    open var scrollEdgeAppearance: UITabBarAppearance? { didSet { ones.forEach { $0.setNeedsDisplay() }; setNeedsDisplay() } }
    open override func tintColorDidChange() { super.tintColorDidChange(); ones.forEach { $0.setNeedsDisplay() } }

    // MARK: Where
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: s.width, height: BarSize.tabs + (window?.safeAreaInsets.bottom ?? 0)) }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: BarSize.tabs + (window?.safeAreaInsets.bottom ?? Phone.current.safeArea.bottom)) }
    /// The piece of glass; a view nobody sees has its place, so that it goes along with what moves the tabs.
    private var plate: CGRect { glass.frame }
    private lazy var glass: UIView = { let v = UIView(); (v.isHidden, v.isUserInteractionEnabled) = (true, false); addSubview(v); return v }()
    /// Small there is only the tab that shows, without its name; full the row is as wide as what an app has over it.
    /// The one that stands apart from the others, a circle at the end of the row. It has no name there, and nothing lies under it when it is the one that shows.
    weak var apart: UITabBarItem? { didSet { if apart !== oldValue { setNeedsLayout(); setNeedsDisplay(); ones.forEach { $0.setNeedsDisplay() } } } }
    private lazy var ring: UIView = { let v = UIView(); (v.isHidden, v.isUserInteractionEnabled) = (true, false); addSubview(v); return v }()
    private var inRow: [One] { ones.filter { $0.item !== apart } }
    /// While somebody searches in the one that stands apart the field has its place, and of the row there is the one that it came from.
    var before: UITabBarItem? { didSet { if before !== oldValue { setNeedsLayout(); setNeedsDisplay(); ones.forEach { $0.setNeedsDisplay() } } } }
    /// One is for searching, which has a room of its own even where it doesn't stand apart.
    var seeks = false
    fileprivate var isLittle: Bool { isSmall || before != nil }
    private var ringed: UITabBarItem? { before == nil ? apart : nil }
    /// The one that is left of the row while it is small
    private var least: One? { inRow.first { $0.item === before ?? selectedItem } ?? inRow.first }
    var isSmall = false { didSet { if isSmall != oldValue { setNeedsLayout(); setNeedsDisplay(); ones.forEach { $0.setNeedsDisplay() } } } }
    var isFull = false { didSet { if isFull != oldValue { setNeedsLayout() } } }
    /// It says that it is hidden as soon as it goes, and for a moment its glass is still seen, without what is on it.
    private var leaves = false { didSet { if leaves != oldValue { setNeedsLayout() } } }
    open override var isHidden: Bool { get { leaves || super.isHidden } set { leaves = false; super.isHidden = newValue } }
    /// Goes or comes back, with a screen that is pushed or popped or because the app says so, which then makes it see-through too: measured.
    fileprivate func goes(_ away: Bool, by screen: Bool, moves: Bool) {
        let moves = moves && window != nil && UIView.areAnimationsEnabled
        if away {
            guard moves, !isHidden else { isHidden = true; alpha = screen ? 1 : 0; return }
            leaves = true
            layoutIfNeeded()
            UIView.animate(springDuration: Self.fades, animations: { self.alpha = 0 }) { [weak self] _ in
                guard let self, leaves else { return }
                isHidden = true
                if screen { alpha = 1 }
            }
        } else {
            isHidden = false
            layoutIfNeeded()
            if moves, screen { UIView.performWithoutAnimation { alpha = 1; glass.alpha = 0 } }
            if moves { UIView.animate(springDuration: Self.fades) { self.alpha = 1; self.glass.alpha = 1 } } else { alpha = 1 }
        }
    }
    private static let fades = 0.207
    open override func layoutSubviews() {
        super.layoutSubviews()
        let lies = Phone.current.isLying, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft, row = inRow, aside = ones.first { $0.item === ringed }, edge: CGFloat = lies && aside != nil ? 38 : isLittle ? 28 : 21
        for o in ones { o.alpha = !leaves && (!isLittle || o === least || o === aside) ? 1 : 0 }
        if let aside {
            let wide = lies ? BarSize.tabsGlass : isLittle ? 48 : 62
            ring.frame = CGRect(x: flip ? edge : bounds.width - edge - wide, y: isLittle && !lies ? 7 : 0, width: wide, height: wide)
            aside.frame = ring.frame
        }
        if isLittle {
            glass.frame = CGRect(x: flip ? bounds.width - edge - 48 : edge, y: 7, width: 48, height: 48)
            for o in row { o.frame = glass.frame }
            return
        }
        // On its side each has a width of its own.
        let names = row.map(\.item.words), own = lies ? (wide: row.map { Looks.tab(lying: $0.item.words, $0.item.picture(false)?.size.width) }, over: -4) : aside != nil ? Looks.tabsBeside(names, full: isFull, in: bounds.width - 120) : isFull && row.count < 4 ? (wide: row.map { _ in (bounds.width - 50) / CGFloat(row.count) }, over: 0)
            : Looks.tabs(names, picture: row.map { $0.item.picture(false)?.size.width ?? 0 }.max() ?? 0, in: bounds.width - 50, font: look?.normal.titleTextAttributes[.font] as? UIFont)
        let (each, over) = own, px = max(1, traitCollection.displayScale)
        let wide = each.isEmpty ? 0 : each.reduce(8 + over) { $0 + $1 - over }
        glass.frame = CGRect(x: aside != nil ? flip ? bounds.width - edge - wide : edge : ((bounds.width - wide) / 2 * px).rounded() / px, y: 0, width: wide, height: BarSize.tabsGlass)
        var x = plate.minX + 4
        for (o, w) in flip ? Array(zip(row, each).reversed()) : Array(zip(row, each)) { o.frame = CGRect(x: x, y: 4, width: w, height: lies ? 36 : 54); x += w - over }
        if !moves { chase.put(at(selectedItem)) }
    }
    /// The plate under the tab that shows, on its way.
    private var chase = Chase(0, 16), held: Int?, lift = Looks.Lift()
    private var moves: Bool { !chase.rests }
    private func at(_ i: UITabBarItem?) -> CGFloat { ones.first { $0.item === i }?.frame.minX ?? 0 }
    private func goes() { if window != nil, UIView.areAnimationsEnabled { chase.go(at(selectedItem)) } else { chase.put(at(selectedItem)) } }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard !ones.isEmpty else { return }
        // Measured: no ground and no line, whatever an appearance says.
        let t = traitCollection, dark = t.userInterfaceStyle == .dark
        // On a ground of the app's own there is no glass, only the plate of the tab that shows.
        if backgroundColor == nil {
            let g = glass.layer.presentation() ?? glass.layer, comes = g.opacity < 1
            if comes { list.layer(opacity: CGFloat(g.opacity)); Frame.moves = true }
            Looks.glass(into: list, Looks.capsule(g.frame), dark: dark)
            if ringed != nil { Looks.glass(into: list, Looks.capsule(ring.frame), dark: dark) }
            if comes { list.restore() }
        }
        guard !isLittle, !leaves, let on = inRow.first(where: { $0.item === selectedItem }) else { return }
        Looks.tabOn(into: list, CGRect(x: chase.now(), y: 4, width: on.bounds.width, height: on.bounds.height), dark: dark)
        if moves { Frame.moves = true }
    }
    /// What an app has said of how it looks. The tab that shows says it for all of them, and what somebody says of single items counts only where nobody said anything of the whole.
    private var dress: UITabBarAppearance? { selectedItem?.scrollEdgeAppearance ?? selectedItem?.standardAppearance ?? scrollEdgeAppearance ?? dressed }
    private var look: UITabBarItemAppearance? { dress.map { Phone.current.isLying ? $0.compactInlineLayoutAppearance : $0.stackedLayoutAppearance } }
    private func paint(_ o: One, into list: DisplayList, scale: CGFloat) {
        let i = o.item, on = i === selectedItem, t = traitCollection, lies = Phone.current.isLying
        // Measured: on glass the chosen one has colours of an app's, its words that of its picture unless they say another, and so has one that is off. The others have the system's, and of their words' looks the font;
        // `unselectedItemTintColor` shows nothing, nor do an item's `imageInsets`.
        let look = look, s = look.map { on ? $0.selected : i.isEnabled ? $0.normal : $0.disabled }, state: UIControl.State = on ? .selected : i.isEnabled ? .normal : .disabled, isSaid = on || !i.isEnabled
        let said = s?.titleTextAttributes ?? i.looks[state] ?? [:], ink: UIColor = (isSaid ? s?.iconColor : nil) ?? (on ? tintColor : i.isEnabled ? .label : .label.withAlphaComponent(0.316))
        var badge = Looks.Badge(words: isLittle ? nil : i.badgeValue, ground: Looks.ink(s?.badgeBackgroundColor ?? (look == nil ? i.badgeColor : nil) ?? .systemRed, t))
        if look == nil, let own = i.badgeTextAttributes(for: state) ?? i.badgeTextAttributes(for: .normal) { (badge.font, badge.ink) = (own[.font] as? UIFont, (own[.foregroundColor] as? UIColor).map { Looks.ink($0, t) } ?? badge.ink) }
        // That of a bar with an appearance is a little larger, and goes the other way from what it is told from side to side.
        if let s { (badge.font, badge.ink, badge.by, badge.wordsBy) = (s.badgeTextAttributes[.font] as? UIFont ?? .systemFont(ofSize: lies ? 10 : 13), (s.badgeTextAttributes[.foregroundColor] as? UIColor).map { Looks.ink($0, t) } ?? badge.ink, UIOffset(horizontal: -s.badgePositionAdjustment.horizontal, vertical: s.badgePositionAdjustment.vertical), s.badgeTitlePositionAdjustment) }
        Looks.tab(into: list, in: o.bounds, i.picture(on), turned: o.turns(i.picture(on)), flip: o.effectiveUserInterfaceLayoutDirection == .rightToLeft, isLittle ? "" : i.words, badge: badge, on: on, ink: Looks.ink(ink, t), words: Looks.ink(isSaid ? said[.foregroundColor] as? UIColor ?? ink : ink, t), font: (said[.font] ?? look?.normal.titleTextAttributes[.font]) as? UIFont, by: s?.titlePositionAdjustment ?? i.titlePositionAdjustment, isRound: isLittle || i === ringed, scale: scale)
    }

    // MARK: Fingers
    private func one(_ p: CGPoint) -> Int? {
        if ringed != nil, ring.frame.contains(p) { return ones.firstIndex { $0.item === ringed } }
        if isLittle { return plate.contains(p) ? ones.firstIndex { $0 === least } : nil }
        return plate.insetBy(dx: 0, dy: -4).contains(p) ? inRow.min { abs($0.frame.midX - p.x) < abs($1.frame.midX - p.x) }.flatMap { o in ones.firstIndex { $0 === o } } : nil
    }
    open override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { held = t.first.flatMap { one($0.location(in: self)) } }
    open override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { if held != nil, let p = t.first?.location(in: self), let i = one(CGPoint(x: p.x, y: plate.midY)) { held = i } }
    open override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) {
        defer { held = nil }
        guard let held, ones.indices.contains(held), ones[held].item.isEnabled else { return }
        pressed(ones[held].item)
    }
    open override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { held = nil }
    /// For the controller that it belongs to, which has a say in it
    var asks: ((UITabBarItem) -> Bool)?
    public func spring(at p: CGPoint) -> Sprung? { one(p).flatMap { k in let i = ones[k].item; return i.isEnabled && (isSpringLoaded || i.isSpringLoaded) ? Sprung(i, .shade(self, ones[k].frame)) { [weak self] in self?.pressed(i) } : nil } }
    func pressed(_ i: UITabBarItem) { if asks?(i) ?? true { selectedItem = i; delegate?.tabBar(self, didSelect: i) } }
    /// What is under it gets the fingers that miss its glass.
    open override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { super.hitTest(p, with: event).flatMap { $0 === self && !plate.contains(p) && !(ringed != nil && ring.frame.contains(p)) ? nil : $0 } }
    override open var part: AskedPart? {
        let ones = isLittle ? least.map { [$0] } ?? [] : inRow, aside = self.ones.filter { $0.item === ringed }
        guard Asked.isDeep, !self.ones.isEmpty else { return AskedPart(.tabBar, ones + aside) }
        func box(_ r: CGRect, _ all: [NSObject]) -> NSObject { AskedPiece(self, .other, r, in: all) }
        return AskedPart(.tabBar, (ones.isEmpty ? [] : Shells.tabs(ones, ones.map(\.frame), on: ones.firstIndex { $0.item === selectedItem }, says: !isLittle && ones.contains { $0.item.badgeValue != nil }, box))
            + (aside.isEmpty && seeks ? [box(before == nil ? CGRect(x: bounds.width - 76, y: 7, width: 48, height: 48) : ring.frame, [])] : aside.map { box($0.frame, Shells.tabs([$0], [$0.frame], on: nil, box)) }))
    }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { Asked.isOn ? (String(system: "Tab Bar"), nil, []) : nil }
}

// MARK: The controller

@MainActor @preconcurrency public protocol UITabBarControllerDelegate: NSObjectProtocol {
    func tabBarController(_ t: UITabBarController, shouldSelect c: UIViewController) -> Bool
    func tabBarController(_ t: UITabBarController, didSelect c: UIViewController)
    func tabBarController(_ t: UITabBarController, shouldSelectTab tab: UITab) -> Bool
    func tabBarController(_ t: UITabBarController, didSelectTab tab: UITab, previousTab: UITab?)
    func tabBarControllerSupportedInterfaceOrientations(_ t: UITabBarController) -> UIInterfaceOrientationMask
    func tabBarController(_ t: UITabBarController, displayedViewControllersFor tab: UITab, proposedViewControllers: [UIViewController]) -> [UIViewController]
    func tabBarController(_ t: UITabBarController, animationControllerForTransitionFrom from: UIViewController, to: UIViewController) -> (any UIViewControllerAnimatedTransitioning)?
    func tabBarController(_ t: UITabBarController, interactionControllerFor a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)?
    func tabBarControllerPreferredInterfaceOrientationForPresentation(_ t: UITabBarController) -> UIInterfaceOrientation
    // Of tabs that somebody puts in another order, and of a sidebar
    func tabBarController(_ t: UITabBarController, willBeginCustomizing all: [UIViewController])
    func tabBarController(_ t: UITabBarController, willEndCustomizing all: [UIViewController], changed: Bool)
    func tabBarController(_ t: UITabBarController, didEndCustomizing all: [UIViewController], changed: Bool)
    func tabBarControllerWillBeginEditing(_ t: UITabBarController)
    func tabBarControllerDidEndEditing(_ t: UITabBarController)
    func tabBarController(_ t: UITabBarController, visibilityDidChangeFor tabs: [UITab])
    func tabBarController(_ t: UITabBarController, displayOrderDidChangeFor group: UITabGroup)
    func tabBarController(_ t: UITabBarController, tab: UITab, operationForAcceptingItemsFrom session: any UIDropSession) -> UIDropOperation
    func tabBarController(_ t: UITabBarController, tab: UITab, acceptItemsFrom session: any UIDropSession)
}
extension UITabBarControllerDelegate {
    public func tabBarController(_ t: UITabBarController, shouldSelect c: UIViewController) -> Bool { true }
    public func tabBarController(_ t: UITabBarController, didSelect c: UIViewController) {}
    public func tabBarController(_ t: UITabBarController, shouldSelectTab tab: UITab) -> Bool { true }
    public func tabBarController(_ t: UITabBarController, didSelectTab tab: UITab, previousTab: UITab?) {}
    public func tabBarControllerSupportedInterfaceOrientations(_ t: UITabBarController) -> UIInterfaceOrientationMask { .allButUpsideDown }
    public func tabBarController(_ t: UITabBarController, displayedViewControllersFor tab: UITab, proposedViewControllers p: [UIViewController]) -> [UIViewController] { p }
    public func tabBarController(_ t: UITabBarController, animationControllerForTransitionFrom from: UIViewController, to: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { nil }
    public func tabBarController(_ t: UITabBarController, interactionControllerFor a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)? { nil }
    public func tabBarControllerPreferredInterfaceOrientationForPresentation(_ t: UITabBarController) -> UIInterfaceOrientation { .portrait }
    public func tabBarController(_ t: UITabBarController, willBeginCustomizing all: [UIViewController]) {}
    public func tabBarController(_ t: UITabBarController, willEndCustomizing all: [UIViewController], changed: Bool) {}
    public func tabBarController(_ t: UITabBarController, didEndCustomizing all: [UIViewController], changed: Bool) {}
    public func tabBarControllerWillBeginEditing(_ t: UITabBarController) {}
    public func tabBarControllerDidEndEditing(_ t: UITabBarController) {}
    public func tabBarController(_ t: UITabBarController, visibilityDidChangeFor tabs: [UITab]) {}
    public func tabBarController(_ t: UITabBarController, displayOrderDidChangeFor group: UITabGroup) {}
    public func tabBarController(_ t: UITabBarController, tab: UITab, operationForAcceptingItemsFrom session: any UIDropSession) -> UIDropOperation { .cancel }
    public func tabBarController(_ t: UITabBarController, tab: UITab, acceptItemsFrom session: any UIDropSession) {}
}
/// A tab that makes its screen when it is asked for.
@MainActor @preconcurrency open class UITab: NSObject {
    public let identifier: String
    let make: ((UITab) -> UIViewController)?
    public init(title: String, image: UIImage?, identifier: String, viewControllerProvider: ((UITab) -> UIViewController)? = nil) { (self.identifier, make, self.title, self.image) = (identifier, viewControllerProvider, title, image); super.init() }
    open var title: String { didSet { dress() } }
    open var image: UIImage? { didSet { dress() } }
    /// Another picture while it is the one that shows
    open var selectedImage: UIImage? { didSet { dress() } }
    open var subtitle: String?, userInfo: Any?, isHidden = false, allowsHiding = false, isHiddenByDefault = false
    open var preferredPlacement = Placement.automatic { didSet { if preferredPlacement != oldValue { tabBarController?.placed() } } }
    /// The group that it is in
    public internal(set) weak var parent: UITabGroup?
    open var badgeValue: String? { didSet { dress() } }
    open var isEnabled = true { didSet { dress() } }
    public internal(set) weak var tabBarController: UITabBarController?
    /// What shows when it is chosen
    var stands: UIViewController? { viewController }
    private var made: UIViewController?
    open var viewController: UIViewController? { if made == nil { made = make?(self); dress() }; return made }
    let item = UITabBarItem()
    private func dress() { (item.title, item.image, item.selectedImage, item.badgeValue, item.isEnabled) = (title, image, selectedImage, badgeValue, isEnabled); made?.tabBarItem = item }
    func dressed() -> UITabBarItem { item.fills = true; dress(); return item }
}
@MainActor @preconcurrency open class UISearchTab: UITab {
    public class var identifier: String { "com.apple.UIKit.Search" }
    /// Its field has the keys as soon as somebody chooses it, and who cancels is back at the tab before.
    open var automaticallyActivatesSearch = false { didSet { if automaticallyActivatesSearch != oldValue { tabBarController?.placed() } } }
    /// It is pinned: the last one in the bar.
    public override init(title: String = String(system: "Search", as: "tab"), image: UIImage? = UIImage(systemName: "magnifyingglass"), identifier: String = "com.apple.UIKit.Search", viewControllerProvider: ((UITab) -> UIViewController)? = nil) { super.init(title: title, image: image, identifier: identifier, viewControllerProvider: viewControllerProvider); preferredPlacement = .pinned }
}

@MainActor @preconcurrency open class UITabBarController: UIViewController, UITabBarDelegate {
    @_foreign public nonisolated enum Mode: Int, Sendable { case automatic, tabBar, tabSidebar }
    @_foreign public nonisolated enum MinimizeBehavior: Int, Sendable { case automatic, never, onScrollDown, onScrollUp }
    public override init(nibName: String?, bundle: Bundle?) { super.init(nibName: nibName, bundle: bundle) }
    public convenience init(tabs: [UITab]) { self.init(nibName: nil, bundle: nil); self.tabs = tabs }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    open internal(set) lazy var tabBar: UITabBar = takes(UITabBar())
    func takes(_ b: UITabBar) -> UITabBar { b.delegate = self; b.asks = { [weak self] in self?.may($0) ?? true }; return b }
    open weak var delegate: (any UITabBarControllerDelegate)?
    private var all: [UIViewController] = [], own: [UITab] = [], now = NSNotFound, isGiven = false
    /// On a phone those that say that they are hidden are there too. Where an app says which ones a narrow screen has, the others come last, without a place in the bar.
    private var shown: [UITab] = []
    /// The names of those that a narrow screen has
    open var compactTabIdentifiers: [String]? { didSet { placed() } }
    private var left = 0
    private func lines() {
        let all = compactTabIdentifiers.map { n in n.compactMap { n in own.first { $0.identifier == n } } } ?? own
        left = own.count - all.count
        // Pinned ones stand last in the bar, also where the others go on under "More".
        let pins = all.filter { $0.preferredPlacement == .pinned }, loose = all.filter { $0.preferredPlacement != .pinned }, room = max(0, (all.count > 5 ? 4 : all.count) - pins.count)
        shown = loose.prefix(room) + pins + loose.dropFirst(room) + own.filter { t in !all.contains { $0 === t } }
    }
    func has(_ t: UITab) -> Bool { let top = sequence(first: t, next: { $0.parent }).reversed()[0]; return shown.prefix(count).contains { $0 === top } }
    func placed() { let was = shown.indices.contains(now) ? shown[now] : nil; lines(); if let was, let i = shown.firstIndex(where: { $0 === was }) { now = i }; dress() }

    /// None where an app gave tabs
    open var viewControllers: [UIViewController]? { get { isGiven ? all : nil } set { setViewControllers(newValue, animated: false) } }
    open func setViewControllers(_ c: [UIViewController]?, animated: Bool) {
        let was = selectedViewController
        if overMore != nil { more.viewControllers = Array(more.viewControllers.prefix(1)) }
        (own, shown, left, isGiven) = ([], [], 0, c != nil)
        all = c ?? []
        customizableViewControllers = all
        for one in all where one.parent !== self { takesIn(one); one.didMove(toParent: self) }
        now = all.isEmpty ? NSNotFound : was.flatMap { all.firstIndex(of: $0) } ?? 0
        inMore = false
        controller(now)?.loadViewIfNeeded()
        dress()
        for one in children where !all.contains(one) && one !== more && one !== seat?.shown { one.leaves() }
    }
    open var tabs: [UITab] {
        get { own }
        set { setTabs(newValue, animated: false) }
    }
    open func setTabs(_ t: [UITab], animated: Bool) {
        let was = selectedTab
        if overMore != nil { more.viewControllers = Array(more.viewControllers.prefix(1)) }
        for one in own { one.tabBarController = nil }
        own = t
        (all, isGiven) = ([], false)
        for one in t { one.tabBarController = self }
        lines()
        // It is the first of those that it was given that shows at first, wherever that is in the bar.
        now = shown.isEmpty ? NSNotFound : was.flatMap { w in shown.firstIndex { $0 === w } } ?? shown.firstIndex { $0 === t[0] } ?? 0
        inMore = false
        controller(now)?.loadViewIfNeeded()
        dress()
        // The first one is chosen by itself, and that is told.
        if was == nil, let t = selectedTab { delegate?.tabBarController(self, didSelectTab: t, previousTab: nil) }
    }
    func again() { dress() }
    open func tab(forIdentifier n: String) -> UITab? { own.lazy.compactMap { $0.named(n) }.first }
    open var selectedTab: UITab? {
        get { shown.indices.contains(place) ? shown[place].leaf : nil }
        set {
            guard let new = newValue, new !== selectedTab, let top = sequence(first: new, next: { $0.parent }).first(where: { t in shown.contains { $0 === t } }), let i = shown.firstIndex(where: { $0 === top }) else { return }
            let was = selectedTab
            top.leads(to: new)
            if i != place { place = i } else { said = { [weak self] in if let self { delegate?.tabBarController(self, didSelectTab: new, previousTab: was) } }; shows() }
        }
    }
    /// Said to whoever chose a tab once its screen comes and the one before goes.
    private var said: (() -> Void)?

    open var mode = Mode.automatic
    open var tabBarMinimizeBehavior = MinimizeBehavior.automatic { didSet { folds.how = tabBarMinimizeBehavior; if folds.shrinks { Self.someShrinks = true } else { folds.small(false) } } }
    /// Whether any bar gets small as somebody scrolls
    static var someShrinks = false
    lazy var folds = TabFold(self)
    open var bottomAccessory: UITabAccessory? { get { accessory } set { setBottomAccessory(newValue, animated: false) } }
    private var accessory: UITabAccessory?
    open func setBottomAccessory(_ a: UITabAccessory?, animated: Bool) { guard a !== accessory else { return }; accessory = a; tabBar.isFull = a != nil; seat?.dresses(a, animated) }
    /// On a phone there is none to see.
    open private(set) lazy var sidebar = Sidebar(self)
    open var customizationIdentifier: String?, customizableViewControllers: [UIViewController]?
    open var isTabBarHidden: Bool { get { hides } set { setTabBarHidden(newValue, animated: false) } }
    private var hides = false
    /// A screen that was pushed doesn't want the bar: that leaves the room when the screen has heard that it appears, and hides at once if it moves,
    /// otherwise when the screen is there. It is back as soon as that is gone. What the app says of the bar in between stays.
    fileprivate private(set) var isPushedAway = false
    fileprivate private(set) var isGone = false
    fileprivate var wantsAway: Bool { ((inMore ? more : controller(now)) as? UINavigationController)?.viewControllers.contains(where: \.wantsNoBar) == true }
    /// Whether the screens on top now want another room than is there
    var turnsBar: Bool { isPushedAway != wantsAway }
    /// Whether it changed anything
    func clears() -> Bool { guard turnsBar else { return false }; isPushedAway.toggle(); seat?.clears(); return true }
    func hidesBar(_ moves: Bool) { guard isGone != isPushedAway else { return }; isGone = isPushedAway; if hides { tabBar.alpha = 1 } else { tabBar.goes(isGone, by: true, moves: moves) } }
    private func seeks(_ t: UITab, from was: UITab?) {
        guard let s = t as? UISearchTab, s.automaticallyActivatesSearch, let c = s.viewController, let seeker = ((c as? UINavigationController)?.topViewController ?? c).navigationItem.searchController else { return }
        seeker.whenOver = { [weak self, weak was, weak t] c in
            guard let self else { return }
            (tabBar.before, sought) = (nil, nil)
            if let was, selectedTab === t { selectedTab = was }
        }
        DispatchQueue.main.async { [self] in
            guard selectedTab === t else { return }
            (sought, tabBar.before) = (seeker, was.flatMap { w in shown.first { $0.leaf === w } }?.item ?? moreItem)
            seeker.isActive = true
            seeker.searchBar.searchTextField.becomeFirstResponder()
        }
    }
    /// The search that has the place of the row
    private(set) weak var sought: UISearchController?
    /// The screens have their new room at once.
    open func setTabBarHidden(_ h: Bool, animated: Bool) {
        guard h != hides else { return }
        hides = h
        if !isPushedAway { tabBar.goes(h, by: false, moves: animated) }
        seat?.clears()
        viewIfLoaded?.layoutIfNeeded()
    }

    // MARK: Which one shows
    private var count: Int { own.isEmpty ? all.count : shown.count - left }
    /// The last of five tabs leads to those that have no room.
    private var most: Int { count > 5 ? 4 : count }
    private lazy var more: UINavigationController = { let n = UINavigationController(rootViewController: MoreTabs(self)); n.title = String(system: "More", as: "tab"); return n }()
    open var moreNavigationController: UINavigationController { more }
    private func controller(_ i: Int) -> UIViewController? { own.isEmpty ? all.indices.contains(i) ? all[i] : nil : shown.indices.contains(i) ? shown[i].stands : nil }
    fileprivate var rest: [UIViewController] { (most..<max(most, count)).compactMap(controller) }
    private var inMore = false
    /// The one that lies over their list
    private var overMore: UIViewController? { more.viewControllers.count > 1 ? more.viewControllers[1] : nil }
    /// It counts the tabs as they were given.
    open var selectedIndex: Int {
        get { let i = place; return shown.indices.contains(i) ? own.firstIndex { $0 === shown[i] } ?? i : i }
        set { place = own.indices.contains(newValue) ? shown.firstIndex { $0 === own[newValue] } ?? newValue : newValue }
    }
    /// Which one shows of those in the bar and those that have no room in it
    private var place: Int {
        get { inMore ? overMore.flatMap { c in (most..<count).first { controller($0) === c } } ?? NSNotFound : now }
        set {
            guard newValue >= 0, newValue < count + left, newValue != place else { return }
            let was = selectedTab
            inMore = newValue >= most && newValue < count
            folds.small(false)
            if inMore { if let c = controller(newValue) { more.viewControllers = Array(more.viewControllers.prefix(1)) + [c] } } else { now = newValue }
            if !own.isEmpty, let t = shown.indices.contains(newValue) ? shown[newValue].leaf : nil { said = { [weak self] in if let self { delegate?.tabBarController(self, didSelectTab: t, previousTab: was); seeks(t, from: was) } } }
            shows()
        }
    }
    fileprivate func comesBack(to c: UIViewController) { guard let i = (0..<count).first(where: { controller($0) === c }) else { return }; (inMore, now) = (i >= most, i < most ? i : now); tabBar.selectedItem = inMore ? moreItem : item(now) }
    open var selectedViewController: UIViewController? {
        get { inMore ? overMore ?? more : count + left == 0 ? seat?.shown : controller(now) }
        set { if newValue === more, count > 5 { inMore = true; shows() } else if let i = (0..<count).first(where: { controller($0) === newValue }) { place = i } }
    }
    private func item(_ i: Int) -> UITabBarItem { own.isEmpty ? all[i].tabBarItem : shown[i].dressed() }
    private let moreItem = UITabBarItem(tabBarSystemItem: .more, tag: 0)
    /// The one that stands out of the others, if an app named one
    var standsOut: String? { didSet { if standsOut != oldValue { dress() } } }
    /// Who names none has the tab stand apart whose search begins by itself.
    private var apart: UITab? { let all = shown.prefix(most); return standsOut.flatMap { n in all.first { $0.identifier == n } } ?? all.first { ($0 as? UISearchTab)?.automaticallyActivatesSearch == true } }
    private func dress() {
        tabBar.setItems((0..<most).map(item) + (count > 5 ? [moreItem] : []), animated: false)
        (tabBar.apart, tabBar.seeks) = (own.isEmpty ? nil : apart?.item, shown.contains { $0 is UISearchTab })
        more.viewControllers.first?.viewIfLoaded?.setNeedsLayout()
        shows()
    }
    private var seat: Seat? { viewIfLoaded as? Seat }
    var hasBar: Bool { seat?.hasBar ?? false }
    private func shows() {
        tabBar.selectedItem = inMore ? moreItem : now < most ? item(now) : nil
        let told = said
        said = nil
        // Without any tab the last one stays.
        if count + left > 0, let seat { seat.show(inMore ? more : controller(now), first: !inMore, told) } else { told?() }
        _ = clears()
        hidesBar(false)
    }
    private func may(_ i: UITabBarItem) -> Bool {
        guard let at = tabBar.items?.firstIndex(where: { $0 === i }) else { return false }
        if i === moreItem { return delegate?.tabBarController(self, shouldSelect: more) ?? true }
        if let t = own.isEmpty ? nil : shown[at] { return delegate?.tabBarController(self, shouldSelectTab: t) ?? true }
        return delegate?.tabBarController(self, shouldSelect: all[at]) ?? true
    }
    open func tabBar(_ b: UITabBar, didSelect i: UITabBarItem) {
        // Back from a search to where it came from
        if b.before != nil, let s = sought { b.selectedItem = item(now); return s.isActive = false }
        guard let at = b.items?.firstIndex(where: { $0 === i }) else { return }
        let same = i === moreItem ? inMore : !inMore && at == now
        if same, folds.isSmall { return folds.pressed() }
        if i === moreItem { inMore = true; shows() } else { place = at }
        if same { top() }
        if same, !inMore, let t = selectedTab { delegate?.tabBarController(self, didSelectTab: t, previousTab: t) }
        if own.isEmpty || i === moreItem, let c = inMore ? more : selectedViewController { delegate?.tabBarController(self, didSelect: c) }
    }
    /// The tab that shows is pressed again: back to the first screen of it, or to the top of that.
    private func top() {
        guard let c = inMore ? more : selectedViewController else { return }
        if let n = c as? UINavigationController, n.viewControllers.count > 1 { n.popToRootViewController(animated: true); return }
        func first(_ v: UIView) -> UIScrollView? { if let s = v as? UIScrollView, s.scrollsToTop { return s }; return v.subviews.lazy.compactMap(first).first }
        c.viewIfLoaded.flatMap(first)?.goesToTop()
    }
    open override func loadView() { view = Seat(self).follows() }
    open override func viewDidLoad() { super.viewDidLoad(); shows() }
    open override var childForStatusBarStyle: UIViewController? { selectedViewController }
    open override var childForStatusBarHidden: UIViewController? { selectedViewController }

    /// The view of the tab that shows, with the bar over it.
    /// One tab in the place of another, as the app itself moves them: nobody can go along with it, measured.
    fileprivate var shift: Passing?
    private final class Seat: UIView {
        private unowned let own: UITabBarController
        private let room = Panel()
        private var plate: TabAccessoryPlate?
        private(set) weak var shown: UIViewController?
        init(_ c: UITabBarController) { own = c; super.init(frame: UIScreen.main.bounds); addSubview(room); addSubview(c.tabBar); dresses(c.accessory, false) }
        /// What an app has over the tabs comes or goes.
        func dresses(_ a: UITabAccessory?, _ moves: Bool) {
            let old = plate
            plate = a.map { TabAccessoryPlate($0.contentView) }
            if let p = plate { insertSubview(p, belowSubview: own.tabBar) }
            guard moves, window != nil else { old?.removeFromSuperview(); setNeedsLayout(); return }
            plate?.frame = over
            plate?.alpha = 0
            UIView.animate(springDuration: 0.35) { self.plate?.alpha = 1; old?.alpha = 0; self.lay(); self.layoutIfNeeded() } completion: { _ in old?.removeFromSuperview() }
        }
        /// Over the tabs, or beside the one that shows while they are small
        private var over: CGRect {
            let end = bounds.height, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
            if hasBar, own.tabBar.isSmall { let more: CGFloat = own.tabBar.apart == nil ? 0 : 62; return CGRect(x: flip ? 28 + more : 90, y: end - BarSize.tabs - safeAreaInsets.bottom + 7, width: max(0, bounds.width - 118 - more), height: 48) }
            return CGRect(x: 21, y: end - (hasBar ? BarSize.tabs + safeAreaInsets.bottom + 56 : 62), width: max(0, bounds.width - 42), height: 48)
        }
        required init?(coder: NSCoder) { unready() }
        override var part: AskedPart? {
            guard Asked.isDeep else { return super.part }
            func box(_ r: CGRect, _ all: [NSObject]) -> NSObject { AskedPiece(self, .other, r, in: all) }
            // What an app has over the tabs is with them: before them, or after the one that is left while they are small.
            let bar = own.tabBar, more: [NSObject] = bar.isHidden ? [] : plate.map { p in [box(p.frame, [p.content])] } ?? [], small = bar.isSmall
            if let s = own.sought, s.seat.window != nil {
                let r = s.seat.convert(s.seat.bounds, to: self), from = min(r.minY, bar.frame.minY)
                return AskedPart(.other, [box(bounds, [room]), Shells.row([s.seat] + more + [bar], CGRect(x: 0, y: from, width: bounds.width, height: bounds.height - from), bounds, high: bar.frame.height, box)])
            }
            return AskedPart(.other, subviews.compactMap { $0 === room ? box(bounds, [$0]) : $0 === bar && !$0.isHidden ? Shells.row(small ? [$0] + more : more + [$0], $0.frame, bounds, over: plate != nil, isSmall: small, box) : $0 === plate && !more.isEmpty ? nil : $0 })
        }
        /// `first`: the new one is told before the one that goes.
        func show(_ c: UIViewController?, first: Bool, _ told: (() -> Void)?) {
            guard shown !== c || c?.viewIfLoaded?.superview !== room else { told?(); return }
            let was = shown
            shown = c
            lay()
            if let was, let c, own.seen, window != nil, let mover = own.delegate?.tabBarController(own, animationControllerForTransitionFrom: was, to: c) { return passes(was, c, mover, told) }
            var left: (() -> Void)?, there: (() -> Void)?
            func goes() { if left == nil { left = was?.parts(false) }; was?.viewIfLoaded?.removeFromSuperview() }
            if !first { goes() }
            if let c {
                if c.parent == nil { own.takesIn(c); c.didMove(toParent: own) }
                c.view.frame = place(c)
                c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                if own.seen { there = c.coming(false) { if first { left = was?.parts(false) }; room.addSubview(c.view) } } else { room.addSubview(c.view) }
            }
            if first { goes() }
            told?()
            // Both are told when the new one is laid out.
            if own.arriving != nil, let there { left?(); own.arriving!.append(there) } else if own.seen, window != nil { Frame.over { left?(); there?() } } else { left?(); there?() }
        }
        /// As the app itself moves them. A hand may let the old one come back.
        private func passes(_ was: UIViewController, _ c: UIViewController, _ mover: any UIViewControllerAnimatedTransitioning, _ told: (() -> Void)?) {
            own.shift?.completeTransition(true)
            let p = Passing(in: room, from: was, to: c, mover: mover, hand: own.delegate?.tabBarController(own, interactionControllerFor: mover), known: true)
            own.shift = p
            told?()
            Frame.first { [weak self, weak own] in
                guard let self, let own, own.shift === p else { return }
                var left: (() -> Void)?, there: (() -> Void)?
                p.views = (was.view, c.view)
                p.stands = { [unowned self] who, first in who === c ? first ? .zero : self.place(c) : first ? self.place(was) : .zero }
                p.over = { [weak self, weak own] ok in
                    guard let self, let own else { return }
                    let stays = ok ? c : was
                    if !ok { c.parts(true)() }
                    for v in room.subviews where v !== stays.viewIfLoaded { v.removeFromSuperview() }
                    if ok {
                        c.view.frame = place(c)
                        if c.view.superview !== room { room.addSubview(c.view) }
                        there?(); left?()
                    } else {
                        shown = was
                        own.comesBack(to: was)
                        was.view.frame = place(was)
                        was.coming(true) { if was.view.superview !== self.room { self.room.addSubview(was.view) } }()
                    }
                    own.shift = nil
                }
                c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                there = c.coming(true) { left = was.parts(true); p.begins(); self.room.layoutIfNeeded() }
            }
        }
        /// Whether a screen that was pushed doesn't want the bar
        private var away: Bool { own.hides || own.isPushedAway }
        /// What its bar leaves of the screen
        private var clear: UIEdgeInsets { var i = safeAreaInsets; if hasBar, own.tabBar.isTranslucent || shown?.goesUnder(.bottom, clear: false) != true { i.bottom = high }; if plate != nil, !(hasBar && own.tabBar.isSmall) { i.bottom = hasBar ? i.bottom + 56 : 62 }; return i }
        /// As high where it ends above the screen's edge as it is there, and whatever a window of the app's own says is clear: measured.
        private var high: CGFloat { BarSize.tabs + Phone.current.safeArea.bottom }
        var hasBar: Bool { !away && (own.isGone || !own.tabBar.isHidden) }
        /// Where the view of a screen goes: up to the bar, if it doesn't go on under it
        private func place(_ c: UIViewController) -> CGRect {
            var r = room.bounds
            // A stack goes on under it, and ends its own screens there.
            if hasBar, !(c is UINavigationController), !c.goesUnder(.bottom, clear: own.tabBar.isTranslucent) { r.size.height -= clear.bottom }
            return r
        }
        override func layoutSubviews() { super.layoutSubviews(); lay() }
        func clears() { setNeedsLayout(); if window != nil { lay() } }
        private func lay() {
            own.tabBar.frame = CGRect(x: 0, y: bounds.height - high, width: bounds.width, height: high)
            if let plate { plate.frame = over; plate.stands = hasBar && own.tabBar.isSmall ? .inline : .regular }
            room.frame = bounds
            room.safe = clear
            if let c = shown { c.viewIfLoaded?.frame = place(c) }
        }
    }
}
/// The list of the tabs that have no room.
@_spi(Modules) public final class MoreTabs: UITableViewController {
    private let all: () -> [UITabBarItem], pick: (Int) -> Void
    private var canMove: () -> Bool = { false }
    public init(_ all: @escaping () -> [UITabBarItem], _ pick: @escaping (Int) -> Void) { (self.all, self.pick) = (all, pick); super.init(style: .plain); title = String(system: "More", as: "tab") }
    fileprivate convenience init(_ t: UITabBarController) {
        self.init({ [weak t] in t?.rest.map { $0.tabBarItem! } ?? [] }) { [weak t] in if let t { t.moreNavigationController.pushViewController(t.rest[$0], animated: true) } }
        canMove = { [weak t] in t?.customizableViewControllers?.isEmpty == false }
    }
    /// Their pictures take the same room, that of the widest. What a badge says is at the end.
    private final class Row: UITableViewCell {
        var wide: CGFloat = 0
        override func layoutSubviews() {
            super.layoutSubviews()
            guard let t = textLabel else { return }
            if let i = imageView, wide > 0 { i.frame = CGRect(x: 15, y: ((contentView.bounds.height - i.frame.height) / 2 * 3).rounded() / 3, width: wide, height: i.frame.height) }
            let end = detailTextLabel.map { $0.text == nil ? t.frame.maxX : $0.frame.minX - 8 } ?? t.frame.maxX
            t.frame = CGRect(x: 30 + wide, y: 0, width: end - 30 - wide, height: contentView.bounds.height)
            // It says itself where its line begins, and doesn't think of a phone on its side: nor does the one on an iPhone.
            separatorInset = UIEdgeInsets(top: 0, left: 30 + wide, bottom: 0, right: 16 + (table?.free.right ?? 0))
        }
    }
    func dress() {
        navigationItem.rightBarButtonItem = canMove() ? UIBarButtonItem(systemItem: .edit, primaryAction: UIAction { _ in unready("tabs that somebody puts in another order") }) : nil
    }
    required init?(coder: NSCoder) { nil }
    public override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); dress(); tableView.reloadData() }
    public override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { all().count }
    public override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let all = all(), item = all[i.row], c = Row(style: item.badgeValue == nil ? .default : .value1, reuseIdentifier: nil)
        c.textLabel?.text = item.words
        c.detailTextLabel?.text = item.badgeValue
        c.accessibilityValue = item.badgeValue
        c.imageView?.image = item.image
        c.wide = all.compactMap { $0.image?.size.width }.max() ?? 0
        c.accessoryType = .disclosureIndicator
        return c
    }
    public override func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) { pick(i.row) }
}
extension UIViewController {
    public var tabBarController: UITabBarController? { sequence(first: self) { $0.parent }.lazy.compactMap { $0 as? UITabBarController }.first { _ in true } }
    public var tab: UITab? { tabBarController?.tabs.first { $0.item === tabBarItem } }
}
