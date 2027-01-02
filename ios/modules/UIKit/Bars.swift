@_spi(Modules) import Foundation
@_spi(Modules) import QuartzCore
import CoreGraphics

// The bars of UIKit: buttons on pieces of glass over the screen, a title between them, and a large one under them.

/// How high the bars are, and how much of the screen they keep for themselves. All of UIKit's ask here.
@_spi(Modules) @MainActor public enum BarSize {
    /// The phone lies on its side: bars are as wide as it, and lower.
    private static var lies: Bool { Phone.current.isLying }
    /// At the top: the row of buttons, a large title under it, the field of a search and its scopes
    static let top: CGFloat = 54, large: CGFloat = 52, field: CGFloat = 54, scopes: CGFloat = 36
    /// How large words and signs are for who reads other sizes: a bar stays as high, so they grow a little only, and never get smaller.
    public static func words(_ t: UITraitCollection) -> CGFloat { min(21, max(17, UIFont.TextStyle.body.points(t.preferredContentSizeCategory))) }
    /// Under a title that has a line under it both are smaller.
    public static func under(_ t: UITraitCollection) -> CGFloat { words(t) - 5 }
    /// The large title grows more, and its row with it: its letters stand 16 points over the end of that. Measured at all sizes.
    /// `full`: as far as the largest text of all, as SwiftUI's. Those of UIKit grow no more from the third of the accessibility sizes on.
    public static func title(_ t: UITraitCollection, full: Bool = false) -> CGFloat { points(.largeTitle, t, full) }
    public static func large(_ t: UITraitCollection, full: Bool = false) -> CGFloat { max(large, rise(title(t, full: full)) + 16, line(t, full).map { $0 + 4 } ?? 0) }
    /// How far under its upper end the title begins: lines that a language has higher take what is free there.
    public static func lead(_ t: UITraitCollection, full: Bool = false) -> CGFloat { let all = large(t, full: full); return min(all - 16 - rise(title(t, full: full)), line(t, full).map { max(0, all - 4 - $0) } ?? .infinity) }
    /// The line under a large title: how large its letters are, how much room it takes, where it begins under the upper end of the title, and where that begins then.
    public static func more(_ t: UITraitCollection, full: Bool = false) -> CGFloat { points(.caption2, t, full) }
    public static func moreRoom(_ t: UITraitCollection, full: Bool = false) -> CGFloat { 6 + (UIFont.systemFont(ofSize: more(t, full: full)).lineHeight * 3 - 0.01).rounded(.up) / 3 }
    public static func moreTop(_ t: UITraitCollection, full: Bool = false) -> CGFloat { rise(title(t, full: full)) + 6 }
    public static func leadOfTwo(_ t: UITraitCollection, full: Bool = false) -> CGFloat { large(t, full: full) + moreRoom(t, full: full) - 16 - rise(more(t, full: full)) - moreTop(t, full: full) }
    private static func points(_ s: UIFont.TextStyle, _ t: UITraitCollection, _ full: Bool) -> CGFloat { let c = t.preferredContentSizeCategory; return s.points(full || c.place < 9 ? c : .accessibilityExtraLarge) }
    /// How high letters of a size are over the line that they stand on, in whole pixels
    private static func rise(_ size: CGFloat) -> CGFloat { (UIFont.systemFont(ofSize: size).ascender * 3).rounded() / 3 }
    private static func line(_ t: UITraitCollection, _ full: Bool) -> CGFloat? { let size = title(t, full: full); return UIFont.room(.largeTitle, size: size) > 0 ? (UIFont.own(.largeTitle, .bold, size: size).lineHeight * 3).rounded(.up) / 3 : nil }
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
            if i.changesSelectionAsPrimaryAction, i.menu == nil { i.isSelected.toggle() }
            if let a = i.primaryAction { a.from = i; a.handler(a) } else if let m = i.menu { Menus.open(m, at: bounds, of: self, by: i, fixed: i.preferredMenuElementOrder == .fixed) }
            if let action = i.action { UIApplication.shared.sendAction(action, to: i.target, from: i, for: nil) }
        }, for: .primaryActionTriggered)
    }
    required init?(coder: NSCoder) { unready() }
    private var name: String? { item.accessibilityLabel }
    var isBack = false
    /// What the button that leads back has beside its picture: what the screen before gives an item or words of its own for. A picture goes before words.
    var place: (words: String?, image: UIImage?, item: UIBarButtonItem?)?
    /// There is no room for that beside the title.
    var isShort = false { didSet { if isShort != oldValue { setNeedsDisplay() } } }
    private var isLong: Bool { place != nil && !isShort }
    private var placed: (NSAttributedString, TextLines)? { isLong && place?.image == nil ? place?.words.map { let s = NSAttributedString(string: $0, attributes: [.font: font]); return (s, s.lines(font: font)) } : nil }
    private var pictured: (size: CGSize, lined: UIEdgeInsets)? { isLong ? place?.image.map { i in i.symbolName.map { let s = Symbol($0), l = look(.medium); return (s.size(l), s.insets(l)) } ?? (i.size, i.alignmentRectInsets) } : nil }
    /// Measured: 12 points to the picture, 6 between both and 17 at the end
    private static let before: CGFloat = 8, between: CGFloat = 6
    override var opensMenu: Bool { item.menu != nil && item.primaryAction == nil && item.action == nil && !isBack }
    /// What its bar says of buttons as they are now, and the picture that leads back
    var looks: (() -> UIBarButtonItemAppearance?)?, sign: UIImage?
    /// What holds for it in this state: what it says itself, what an app says once of all such items, and then what its bar says
    private func said(_ s: UIControl.State) -> [NSAttributedString.Key: Any] {
        func of(_ i: UIBarItem) -> [[NSAttributedString.Key: Any]] { [i.looks[s], s == .normal ? nil : i.looks[.normal]].compactMap { $0 } }
        let item = place?.item ?? item, all = of(item) + ItemStamps.said(item, in: self).flatMap(of) + (looks?()?.of(s).map(\.titleTextAttributes) ?? [])
        return all.reduce([:]) { $0.merging($1) { a, _ in a } }
    }
    private var state_: UIControl.State { !isEnabled ? .disabled : isHighlighted ? .highlighted : .normal }
    override var part: AskedPart? { item.customView == nil ? AskedPart(.button, [], frame: convert(isBack ? bounds.insetBy(dx: !isLong ? min(0, (bounds.width - bounds.height) / 2) : deep ? -4 : -5, dy: 0) : bounds.insetBy(dx: 0, dy: deep ? 4 : 5), to: nil), symbol: isBack ? "BackButton" : nil) : nil }
    override var standsFor: NSObject? { item.customView == nil ? item : nil }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { item.customView == nil ? (name, item.badge?.said, isEnabled ? .button : [.button, .notEnabled]) : nil }
    override var isHighlighted: Bool { didSet { if oldValue != isHighlighted { lift.press(isHighlighted); setNeedsDisplay(); superview?.setNeedsDisplay() } } }
    override func touchesBegan(_ t: Set<UITouch>, with event: UIEvent?) { if let one = t.first { lift.at = one.location(in: superview) }; super.touchesBegan(t, with: event) }
    /// What the system shows for its own.
    private var symbol: String? { item.symbol }
    var words: String? { item.words }
    /// It has a piece of glass of its own, in the tint.
    /// One that the system calls Done or Save is, but not one of a storyboard: that only is if its style says so.
    var isLoud: Bool { item.style == .done || item.style == .prominent }
    private var font: UIFont { said(state_)[.font] as? UIFont ?? .systemFont(ofSize: BarSize.words(traitCollection), weight: isLoud || place?.item.map { $0.style == .done || $0.style == .prominent } == true ? .semibold : .medium) }
    /// A sign is as large and as heavy as the words would be, and the one that leads back always semibold.
    private var look: Symbol.Look { look(isBack ? .semibold : (said(state_)[.font] as? UIFont).map { UIFont.Weight(rawValue: $0.weight) } ?? .medium) }
    private func look(_ w: UIFont.Weight) -> Symbol.Look { Symbol.Look(size: (said(state_)[.font] as? UIFont)?.pointSize ?? BarSize.words(traitCollection), weight: w.rawValue, scale: .large) }
    private var text: (NSAttributedString, TextLines)? { words.map { let s = NSAttributedString(string: $0, attributes: [.font: font]); return (s, s.lines(font: font)) } }
    var own: CGSize {
        if let v = item.customView {
            // As large as it wants to be, and as it stands where it wants nothing
            let s = v.frame(forAlignmentRect: CGRect(origin: .zero, size: v.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize))).size, b = v.bounds.size, r = CGSize(width: s.width > 0 ? s.width : b.width, height: s.height > 0 ? s.height : b.height)
            return r == .zero ? v.sizeThatFits(CGSize(width: 1000, height: 44)) : r
        }
        if let t = text {
            // Other words that it may have don't make it wider: measured.
            let px = max(1, traitCollection.displayScale)
            return CGSize(width: (t.1.size.width * px - 0.01).rounded(.up) / px, height: t.1.size.height)
        }
        if let p = pictured { let s = picture; return CGSize(width: Self.before + s.width + Self.between + p.size.width + 13, height: max(s.height, p.size.height)) }
        if let (_, l) = placed { let s = picture; return CGSize(width: Self.before + s.width + Self.between + (l.size.width * 3 - 0.01).rounded(.up) / 3 + 13, height: max(s.height, l.size.height)) }
        return picture
    }
    private var picture: CGSize {
        if let sign, sign.symbolName == nil || sign.symbolLook != Symbol.Look() { return sign.size }
        return (sign?.symbolName ?? symbol).map { Symbol($0).size(look) } ?? item.image?.size ?? .zero
    }
    private var lined: UIEdgeInsets {
        if let sign, sign.symbolName == nil || sign.symbolLook != Symbol.Look() { return sign.alignmentRectInsets }
        return (sign?.symbolName ?? symbol).map { Symbol($0).insets(look) } ?? item.image?.alignmentRectInsets ?? .zero
    }
    override func layoutSubviews() { super.layoutSubviews(); if let v = item.customView { let s = own; v.frame = CGRect(x: (bounds.width - s.width) / 2, y: (bounds.height - s.height) / 2, width: s.width, height: s.height) } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard item.customView == nil else { return }
        // On a tint words are white, whatever is said; on one that is off a colour pales as the system's own does.
        let color = words == nil || isLoud ? nil : said(state_)[.foregroundColor] as? UIColor, ink = color.map { let c = Looks.ink($0, traitCollection); return isEnabled ? c : c.copy(alpha: c.alpha * 0.33)! } ?? (!isEnabled ? Looks.offItemInk(loud: isLoud, dark: traitCollection.userInterfaceStyle == .dark) : isLoud || item.isSelected ? CGColor(gray: 1, alpha: 1) : Looks.ink(item.tintColor ?? .label, traitCollection)), s = self.own, faint: CGFloat = !isHighlighted || isLoud ? 1 : traitCollection.userInterfaceStyle == .dark ? 0.4 : 0.2
        var r = CGRect(x: ((bounds.width - s.width) / 2 * scale).rounded() / scale, y: ((bounds.height - s.height) / 2 * scale).rounded() / scale, width: s.width, height: s.height)
        // What a picture is lined up by is in the middle, and not all of it. An app's own insets only count across, and the other way round: measured.
        let beside = placed
        if isLong { let p = picture; r = CGRect(x: Self.before, y: ((bounds.height - p.height) / 2 * scale).rounded() / scale, width: p.width, height: p.height) }
        if text == nil, !isBack {
            let e = lined, own = item.imageInsets
            r.origin = CGPoint(x: ((bounds.width - s.width + e.left + e.right) / 2 * scale - 0.01).rounded() / scale - e.left + (own.right - own.left) / 2, y: ((bounds.height - s.height + e.top + e.bottom) / 2 * scale + 0.01).rounded() / scale - e.top)
        }
        list.save()
        list.transform(CGAffineTransform(translationX: -frame.minX, y: -frame.minY))
        lift.paint(piece, dark: traitCollection.userInterfaceStyle == .dark, tinted: isLoud, bar: true, held: isHighlighted, into: list) {
            list.transform(CGAffineTransform(translationX: frame.minX, y: frame.minY))
            if faint < 1 { list.layer(opacity: faint) }
            if item.isSelected, !isLoud { list.fill(Looks.capsule(bounds.insetBy(dx: 0, dy: deep ? 4 : 5)), .color(Looks.ink(item.tintColor ?? tintColor, traitCollection))) }
            let said = looks?()?.of(state_), moved = item.titlePositionAdjustment(for: .default).horizontal // on glass only across: measured
            if let i = item.backgroundImage(for: state_, barMetrics: .default) ?? item.backgroundImage(for: .normal, barMetrics: .default) ?? said?.compactMap(\.backgroundImage).first, i.size.width > 0 { i.write(into: list, in: CGRect(x: r.minX - 4, y: (bounds.height - i.size.height) / 2, width: r.width + 8, height: i.size.height), tint: nil) }
            if let (a, l) = text { a.write(l, at: CGPoint(x: r.midX - l.size.width / 2 + moved, y: r.minY), font: font, color: ink, into: list) }
            else if let sign, sign.symbolName == nil || sign.symbolLook != Symbol.Look() { if turns(sign) { list.mirror(in: r) }; sign.write(into: list, in: r, tint: ink); if turns(sign) { list.mirror(in: r) } }
            else if let symbol = sign?.symbolName ?? symbol { Symbol(symbol).write(into: list, in: r, look: look, .one(.color(ink)), turned: effectiveUserInterfaceLayoutDirection == .rightToLeft, moving: item.moving) }
            else if let i = item.image { if turns(i) { list.mirror(in: r) }; i.write(into: list, in: r, tint: ink, moving: item.moving); if turns(i) { list.mirror(in: r) } }
            if let (a, l) = beside { a.write(l, at: CGPoint(x: r.maxX + Self.between, y: ((bounds.height - l.size.height) / 2 * scale).rounded() / scale), font: font, color: (self.said(state_)[.foregroundColor] as? UIColor).map { Looks.ink($0, traitCollection) } ?? ink, into: list) }
            if let p = pictured, let i = place?.image {
                let b = CGRect(x: r.maxX + Self.between, y: ((bounds.height - p.size.height + p.lined.top + p.lined.bottom) / 2 * scale + 0.01).rounded() / scale - p.lined.top, width: p.size.width, height: p.size.height)
                if let n = i.symbolName { Symbol(n).write(into: list, in: b, look: look(.medium), .one(.color(ink)), turned: effectiveUserInterfaceLayoutDirection == .rightToLeft) } else { i.write(into: list, in: b, tint: ink) }
            }
            if faint < 1 { list.restore() }
            if let b = item.badge { mark(b, into: list) }
            list.transform(CGAffineTransform(translationX: -frame.minX, y: -frame.minY))
        }
        list.restore()
    }
    /// As the mark of a tab is, over its upper corner: it ends 7 further than the button, and less where others lie beside that. One without words is as large.
    private func mark(_ b: UIBarButtonItem.Badge, into list: DisplayList) {
        let t = traitCollection, f = b.font ?? .systemFont(ofSize: 12, weight: .medium), s = NSAttributedString(string: b.stringValue ?? "", attributes: [.font: f]), l = s.lines(font: f), w = b.stringValue == nil ? 18.333 : max(18.333, ((l.size.width + 8) * 3).rounded(.up) / 3)
        let end = bounds.width + (piece.width > bounds.width + 10 ? 3 : 7), turned = effectiveUserInterfaceLayoutDirection == .rightToLeft, r = CGRect(x: turned ? bounds.width - end : end - w, y: (deep ? 4 : 5) - 6.667, width: w, height: 18.333)
        list.fill(Looks.capsule(r), .color(Looks.ink(b.backgroundColor ?? .systemRed, t)))
        guard b.stringValue != nil else { return }
        s.write(l, at: CGPoint(x: r.midX - l.size.width / 2, y: r.midY - l.size.height / 2), font: f, color: Looks.ink(b.foregroundColor ?? .white, t), into: list)
    }
}
/// Those that lie on one piece of glass, or on none.
@MainActor struct BarPiece {
    var cells: [BarButton], frame = CGRect.zero
    /// What the app itself keeps free before it, besides what is between two of them
    var gap: CGFloat = 0
    private let lift = Looks.Lift()
    init(cells: [BarButton]) { self.cells = cells }
    var isLoud: Bool { cells.count == 1 && cells[0].isLoud }
    /// Whether another picture can lie beside them
    var takesMore: Bool { !isBare && !isLoud && cells.allSatisfy { $0.item.sharesBackground && ($0.words == nil || $0.item.customView != nil) } }
    /// It lies on no glass.
    var isBare: Bool { cells.count == 1 && cells[0].item.hidesSharedBackground }
    static func of(_ items: [UIBarButtonItem], deep: Bool) -> [BarPiece] {
        var out: [BarPiece] = [], open = false, gap: CGFloat = 0
        for i in items where !i.isHidden {
            if i.kind == .flexibleSpace || i.kind == .fixedSpace { open = false; if i.kind == .fixedSpace { gap += i.width }; continue }
            let b = BarButton(i, deep: deep)
            // Words lie by themselves, as what closes does, and pictures and the app's own views together.
            let alone = b.isLoud || i.kind == .close || i.hidesSharedBackground || !i.sharesBackground || b.words != nil && i.customView == nil
            if open, !alone { out[out.count - 1].cells.append(b) } else { out.append(BarPiece(cells: [b])); (out[out.count - 1].gap, gap) = (gap, 0) }
            open = !alone
        }
        return out
    }
    /// The room of a button: words have some on both sides, and at least 54 points at the top; a picture is no narrower than the glass is high.
    private func wide(_ b: BarButton, _ deep: Bool) -> CGFloat { let w = b.own.width; return b.item.width > 0 && b.item.customView == nil ? b.item.width : b.item.customView != nil ? max(deep ? 36 : 38, w) : cells.count > 1 ? max(deep ? 36 : 38, w + (deep ? 14.33 : 16.33)) : b.words != nil ? max(deep ? 54 : 0, w + (deep ? 24 : 22)) : max(deep ? 36 : 38, w) }
    func width(_ deep: Bool) -> CGFloat { cells.reduce(deep ? 8 : 10) { $0 + wide($1, deep) } + CGFloat(cells.count - 1) * (deep ? 16 : 14) }
    mutating func lay(_ x: CGFloat, _ y: CGFloat, deep: Bool) {
        var at = x + (deep ? 4 : 5)
        for c in cells { let w = wide(c, deep); c.frame = CGRect(x: at, y: y, width: w, height: deep ? 44 : 48); at += w + (deep ? 16 : 14) }
        frame = CGRect(x: x, y: y, width: width(deep), height: deep ? 44 : 48)
        for c in cells { (c.lift, c.piece) = (lift, frame) }
    }
    /// It was laid out from where words begin in `v`.
    mutating func settle(in v: UIView) {
        guard v.effectiveUserInterfaceLayoutDirection == .rightToLeft else { return }
        frame = v.mirrored(frame)
        for c in cells { (c.frame, c.piece) = (v.mirrored(c.frame), frame) }
    }
    func paint(_ v: UIView, into list: DisplayList) {
        if isBare { return }
        let dark = v.traitCollection.userInterfaceStyle == .dark
        lift.paint(frame, dark: dark, tinted: isLoud, bar: true, held: false, into: list) { Looks.glass(into: list, Looks.capsule(frame), tint: isLoud && cells[0].isEnabled ? Looks.ink(cells[0].item.tintColor ?? v.tintColor, v.traitCollection) : nil, off: isLoud && !cells[0].isEnabled, dark: dark) }
    }
}

@MainActor @preconcurrency open class UINavigationBar: UIView {
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    open var prefersLargeTitles = false { didSet { changed() } }
    private var through: Bool?
    /// Unless it is said, a picture that nothing is seen through makes it solid: what scrolls begins beneath it then.
    open var isTranslucent: Bool { get { through ?? !old.covers } set { if newValue != isTranslucent { superview?.setNeedsLayout() }; through = newValue; changed() } }
    /// Seen only on a bar that is not translucent: measured.
    open var barTintColor: UIColor? { didSet { changed() } }
    open var titleTextAttributes: [NSAttributedString.Key: Any]?, largeTitleTextAttributes: [NSAttributedString.Key: Any]?
    open var standardAppearance = UINavigationBarAppearance() { didSet { changed() } }
    open var scrollEdgeAppearance: UINavigationBarAppearance? { didSet { changed() } }
    open var compactAppearance: UINavigationBarAppearance? { didSet { changed() } }
    open var compactScrollEdgeAppearance: UINavigationBarAppearance? { didSet { changed() } }
    private var ownGround: UIColor?
    open override var backgroundColor: UIColor? { get { ownGround } set { ownGround = newValue; changed() } }
    /// What was said without an appearance
    var old = OldLook()
    /// How it is dressed once something is under it, and before: what the screen says itself, and then what the bar does.
    func look(scrolled: Bool) -> UINavigationBarAppearance {
        let low = traitCollection.verticalSizeClass == .compact, i = topItem?.more
        if !scrolled, let a = (low ? i?.lowEdge : nil) ?? i?.edge ?? (low ? compactScrollEdgeAppearance : nil) ?? scrollEdgeAppearance { return a }
        let own = (low ? i?.low : nil) ?? i?.standard ?? (low ? compactAppearance : nil)
        if scrolled { return own ?? (old.isEmpty && isTranslucent ? standardAppearance : old.dress(standardAppearance, tint: isTranslucent ? nil : barTintColor, solid: !isTranslucent, compact: low)) }
        // With nothing under it there is no ground, of whatever kind, if only the other is said: its words and buttons alone.
        let a = own ?? standardAppearance
        guard a.isDressed || a.shadowImage != nil || a.shadowColor != nil || old.back != nil else { return a }
        let b = a.copy()
        b.configureWithTransparentBackground()
        return own == nil ? old.sign(b) : b
    }
    open weak var delegate: (any UINavigationBarDelegate)? { willSet { if newValue != nil, stack != nil { fatalError("*** Terminating app due to uncaught exception 'NSInternalInconsistencyException', reason: 'Cannot manually set the delegate on a UINavigationBar managed by a controller.'") } } }
    open var items: [UINavigationItem]? = [] { didSet { changed() } }
    open var topItem: UINavigationItem? { items?.last }
    open override var accessibilityIdentifier: String? { get { super.accessibilityIdentifier ?? topItem?.title } set { super.accessibilityIdentifier = newValue } }
    open var backItem: UINavigationItem? { items.flatMap { $0.count > 1 ? $0[$0.count - 2] : nil } }
    open func setItems(_ all: [UINavigationItem]?, animated: Bool) { items = all }
    open func pushItem(_ i: UINavigationItem, animated: Bool) {
        guard delegate?.navigationBar(self, shouldPush: i) != false else { return }
        items = (items ?? []) + [i]
        delegate?.navigationBar(self, didPush: i)
    }
    @discardableResult open func popItem(animated: Bool) -> UINavigationItem? {
        guard let i = topItem, delegate?.navigationBar(self, shouldPop: i) != false else { return nil }
        items?.removeLast()
        delegate?.navigationBar(self, didPop: i)
        return i
    }
    weak var stack: UINavigationController?
    /// A search takes its room, though no item of it has the field.
    var isSought = false { didSet { if isSought != oldValue { changed() } } }
    var seeker: UISearchController? { topItem?.searchController }
    /// The field is under the title, and while one searches in its place.
    var isStacked: Bool { topItem?.isStacked == true }
    var isAway: Bool { isSought || !isStacked && searches && lowScopes == nil }
    /// The scopes of a search whose field is at the bottom stand here by themselves.
    private var lowScopes: UISegmentedControl? { searches && !isStacked ? seeker?.searchBar.lowScopes : nil }
    private var searches: Bool { seeker?.isActive == true && seeker?.hidesNavigationBarDuringPresentation == true }
    private var inPlace: Bool { isStacked && searches || lowScopes != nil }
    private var lead: [BarPiece] = [], trail: [BarPiece] = [], dressed = false, at: CGPoint?
    /// How much room its title has. One that is cut takes all of it.
    private var room = CGFloat.infinity
    static var high: CGFloat { BarSize.top }
    private var big: CGFloat { BarSize.large(traitCollection) }
    private var wordSize: UIContentSizeCategory?
    override func traitsMayHaveChanged(deep: Bool) {
        super.traitsMayHaveChanged(deep: deep)
        let now = traitCollection.preferredContentSizeCategory
        if let wordSize, wordSize != now { dressed = false; setNeedsLayout(); superview?.setNeedsLayout() }
        wordSize = now
    }
    /// The top controller's own title, when its item has none.
    private var title: String? { topItem?.title ?? stack?.line.last?.title }
    /// What an app asks stands over all else, which is that much further down.
    private var ask: CGFloat { topItem?.prompt?.isEmpty == false && !inPlace ? 34 : 0 }
    private var head: CGFloat { Self.high + ask }
    private var asks: (NSAttributedString, TextLines, CGRect)? {
        guard ask > 0, let t = topItem?.prompt else { return nil }
        let f = UIFont.own(.footnote), s = NSAttributedString(string: t, attributes: [.font: f]), l = s.lines(width: max(0, bounds.width - 32), atMost: 1, font: f), w = (l.size.width * 3).rounded(.up) / 3
        return (s, l, CGRect(x: ((bounds.width - w) / 2 * 3).rounded() / 3, y: 29 / 3, width: w, height: 47 / 3))
    }
    /// How high a large title is, with the line under it
    private var tall: CGFloat { big + (topItem?.more.map { $0.largeSubtitle ?? $0.subtitle ?? $0.richLargeUnder.map { String($0.characters) } ?? "" }?.isEmpty == false ? BarSize.moreRoom(traitCollection) : 0) }
    var isLarge: Bool {
        guard !inPlace, prefersLargeTitles, !isInRow, traitCollection.verticalSizeClass != .compact else { return false }
        // One that says nothing is as the one before it.
        return (items ?? []).last { $0.largeTitleDisplayMode != .automatic }?.largeTitleDisplayMode != .never
    }
    /// Its large title stands in the row of the buttons, and those are all at the far end. Beside one that leads back it is under that, as others are.
    private var isInRow: Bool { topItem?.largeTitleDisplayMode == .inline && !inPlace && prefersLargeTitles && title?.isEmpty == false && topItem?.titleView == nil && (items?.count ?? 0 < 2 || topItem?.hidesBackButton == true) && traitCollection.verticalSizeClass != .compact }
    /// Whether the large title is there, for who touches it or asks
    private var isHigh: Bool { isInRow ? !isOver : isLarge && up < tall - 10 }
    var full: CGFloat {
        let field = isStacked ? seeker?.searchBar.barHigh ?? 0 : lowScopes == nil ? 0 : BarSize.scopes
        return inPlace ? field : head + (isLarge ? tall : 0) + field
    }
    func changed() { dressed = false; setNeedsLayout(); stack?.viewIfLoaded?.setNeedsLayout() }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: s.width, height: stands) }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: stands) }

    // MARK: As what is under it is scrolled
    private(set) weak var page: UIScrollView?
    /// How far that is pulled further down than the bar is high: it goes with it.
    private(set) var over: CGFloat = 0
    /// What of it folds away: the field of a search first, and then a large title.
    private var folds: (field: CGFloat, title: CGFloat) {
        guard page != nil, !isAway, !inPlace else { return (0, 0) }
        return (isStacked && topItem?.hidesSearchBarWhenScrolling == true ? seeker?.searchBar.barHigh ?? 0 : 0, isLarge ? tall : 0)
    }
    /// How much of that is away. A screen begins without the field.
    private var folded: CGFloat { let f = folds; return min(topItem?.folded ?? f.field, f.field + f.title) }
    var gives: (folded: CGFloat, field: CGFloat) { (folded, folds.field) }
    /// How high it is now, and how much of the top of the screen is its own
    var stands: CGFloat { full - folded }
    func follows(_ s: UIScrollView?) {
        // After a search all of it is there.
        if isAway || inPlace { topItem?.folded = 0 }
        // What began under a large title goes on as it was until the bar is away.
        if isLarge || isHidden || s?.bar !== self { s?.isUnderLarge = isLarge && !isHidden }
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
        // One that has nothing to unfold stays where it is.
        over = by && most > 0 ? max(0, pull - full) : 0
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
    private var passed: CGFloat { up + max(0, page.map { $0.contentOffset.y + $0.adjustedContentInset.top } ?? 0) }
    private var gone: CGFloat { up + (page.map(hidden(of:)) ?? 0) }
    /// How far what is in a page has gone under the bar.
    private func hidden(of page: UIScrollView) -> CGFloat {
        // Where the app keeps what it scrolls out of the bars' way by itself, all that lies under this one counts, also at rest.
        let free = page.contentInsetAdjustmentBehavior == .never ? max(page.adjustedContentInset.top, convert(CGPoint(x: 0, y: head), to: page).y - page.bounds.minY) : page.adjustedContentInset.top
        return max(0, page.contentOffset.y + free)
    }
    /// What goes under the bar without being the page that it follows, as where another view lies lower than that: it has a veil all the same.
    var other: UIScrollView? {
        guard page == nil, let window, let v = stack?.topViewController?.viewIfLoaded, v.window === window else { return nil }
        let edge = convert(CGPoint(x: bounds.midX, y: head), to: window)
        func look(_ v: UIView) -> UIScrollView? {
            guard !v.isHidden, v.alpha > 0, v.convert(v.bounds, to: window).contains(edge) else { return nil }
            return v as? UIScrollView ?? v.subviews.reversed().lazy.compactMap(look).first
        }
        return look(v)
    }

    private func dress() {
        dressed = true
        let field = isStacked ? seeker?.searchBar : nil, scopes = lowScopes
        for v in subviews where v !== field && v !== naming && v !== scopes { v.removeFromSuperview() }
        if let scopes, scopes.superview !== self { addSubview(scopes) }
        if let field { field.place = .bar; if field.superview !== self { addSubview(field) } }
        guard let i = topItem, !inPlace else { (lead, trail) = ([], []); return }
        // Those that an app put in groups are on a piece of glass for each.
        // Those of one item each share theirs.
        func groups(_ all: [UIBarButtonItemGroup]) -> [BarPiece] {
            var out: [BarPiece] = [], few: [UIBarButtonItem] = []
            for g in all where !g.isHidden {
                g.shows = { [weak self] in self?.changed() }
                if g.barButtonItems.count == 1 { few += g.barButtonItems } else { out += BarPiece.of(few, deep: true) + BarPiece.of(g.barButtonItems, deep: true); few = [] }
            }
            return out + BarPiece.of(few, deep: true)
        }
        lead = i.more?.leading.map(groups) ?? BarPiece.of(i.leftBarButtonItems ?? [], deep: true)
        if (items?.count ?? 0) > 1, !i.hidesBackButton, lead.isEmpty || i.leftItemsSupplementBackButton {
            let own = UIBarButtonItem(image: UIImage(systemName: "chevron.backward"), style: .plain, target: nil, action: nil), b = BarButton(own, deep: true) { [weak self] in if let a = self?.topItem?.backAction { a.handler(a) } else { self?.goBack() } }
            b.sign = look(scrolled: false).back
            let given = backItem?.backBarButtonItem, says = given?.title.flatMap { $0.isEmpty ? nil : $0 }
            b.accessibilityLabel = says ?? (given?.image == nil ? nil : given?.accessibilityLabel) ?? backItem?.backButtonTitle ?? backItem?.title ?? stack.flatMap { s in let all = s.line; return all.count > 1 ? all[all.count - 2].title : nil } ?? String(system: "Back")
            b.isBack = true
            own.tintColor = given?.tintColor
            // An item of its own shows whatever is said of how it is to lead back; mere words do only where nothing is.
            if let given { if says != nil || given.image != nil { b.place = (says, given.image, given) } } else if let t = backItem?.backButtonTitle, !t.isEmpty, backItem?.backButtonDisplayMode == .default { b.place = (t, nil, nil) }
            lead.insert(BarPiece(cells: [b]), at: 0)
        }
        // The first is the one nearest to the edge.
        let pinned = i.pinnedTrailingGroup.map { [$0] } ?? []
        trail = i.more?.trailing.map { groups($0 + pinned) } ?? BarPiece.of((i.rightBarButtonItems ?? []).reversed(), deep: true) + groups(pinned)
        spills(i)
        if isInRow { (lead, trail) = ([], lead + trail) }
        for b in (i.leftBarButtonItems ?? []) + (i.rightBarButtonItems ?? []) { b.shows = [{ [weak self] in self?.changed() }] }
        for c in (lead + trail).flatMap(\.cells) {
            c.looks = { [weak self, weak c] in guard let self, let c else { return nil }; let a = look(scrolled: isOver); return c.isBack ? a.backButtonAppearance : c.isLoud ? a.prominentButtonAppearance : a.buttonAppearance }
            addSubview(c)
        }
        hint = i.titleView == nil && naming == nil && (i.titleMenuProvider != nil || i.renameDelegate != nil || i.documentProperties != nil) ? { let t = TitleTap(); t.bar = self; addSubview(t); return t }() : nil
        if let naming, naming.superview !== self { addSubview(naming) }
        if let v = i.titleView { if v is UISearchBar { insertSubview(v, at: 0) } else { addSubview(v) } }
    }
    /// What has no room is in a menu at the edge, and what was nearest to that goes first, unless something else is said to be needed less. What an app has for the middle has room there only on a larger screen.
    private func spills(_ i: UINavigationItem) {
        fitted = bounds.width
        let middle = (i.more?.center ?? []).filter { !$0.isHidden }
        var gone: [UIMenuElement] = middle.flatMap { g in g.menuRepresentation.map { [$0] } ?? g.barButtonItems.compactMap(\.menuRepresentation) }
        func dots() -> BarButton {
            let all = gone + (i.additionalOverflowItems.map { [$0] } ?? []), b = BarButton(UIBarButtonItem(image: UIImage(systemName: "ellipsis"), menu: UIMenu(children: all)), deep: true)
            (b.accessibilityLabel, b.accessibilityIdentifier) = ("More", "TopOverflowBarButtonItem")
            return b
        }
        func wide(_ p: [BarPiece]) -> CGFloat { p.reduce(0) { $0 + $1.width(true) + 12 } }
        // What the button that leads back says goes before any of the others does.
        if let b = lead.first?.cells.first, b.place != nil { b.isShort = true }
        let shares = !gone.isEmpty || i.additionalOverflowItems != nil
        if shares { if let last = trail.indices.last, trail[last].takesMore { trail[last].cells.append(dots()) } else { trail.append(BarPiece(cells: [dots()])) } }
        guard bounds.width > 0, !shares else { return }
        var left = trail
        while !left.isEmpty, 2 * BarSize.side - 12 + wide(lead) + wide(gone.isEmpty ? left : left + [BarPiece(cells: [dots()])]) > bounds.width {
            let least = left.flatMap(\.cells).map(\.item.visibilityPriority.rawValue).min(), p = left.lastIndex { $0.cells.contains { $0.item.visibilityPriority.rawValue == least } }!
            let c = left[p].cells.remove(at: left[p].cells.lastIndex { $0.item.visibilityPriority.rawValue == least }!)
            if left[p].cells.isEmpty { left.remove(at: p) }
            gone.append(c.item.menuRepresentation ?? UIAction(title: c.item.title ?? "") { _ in })
        }
        if !gone.isEmpty { trail = left + [BarPiece(cells: [dots()])] }
    }
    private var fitted: CGFloat = 0
    /// There is nothing in its row: no button, and no title, which may be under it.
    var isFree: Bool { !inPlace && lead.isEmpty && trail.isEmpty && naming == nil && topItem?.titleView == nil && (isHigh || title?.isEmpty != false) }
    override open var part: AskedPart? {
        var all: [NSObject] = (lead + trail).flatMap(\.cells).map { $0.item.customView ?? $0 }
        if let (s, _, r) = asks { all.append(AskedPiece(self, .staticText, s.string, r)) }
        if inPlace {} else if let naming { all.append(naming) } else if let v = topItem?.titleView { all.append(v) } else if let hint, !isHigh { all.append(hint) } else if let title = (isHigh ? topItem?.largeTitle : nil) ?? title, !title.isEmpty, at != nil || isHigh {
            let isBig = isHigh, inRow = isBig && isInRow ? rowWords() : nil, small = isBig ? nil : words(room)?.1.size, isCut = !isBig && words(room)?.1.truncated == true, s = isBig ? NSAttributedString(string: title, attributes: [.font: UIFont.own(.largeTitle, .bold, size: BarSize.title(traitCollection))]).size() : CGSize(width: isCut ? room : small?.width ?? 0, height: small?.height ?? 0)
            let r = inRow.map { mirrored(CGRect(x: 16, y: ask + 22 - ($0.1.size.height + ($0.under?.1.size.height ?? 0)) / 2, width: min(room, $0.1.size.width), height: $0.1.size.height)) } ?? (isBig ? mirrored(CGRect(x: 16, y: head + (tall > big ? BarSize.leadOfTwo(traitCollection) : BarSize.lead(traitCollection)) - up, width: s.width, height: s.height)) : CGRect(origin: at ?? .zero, size: s)), px = max(1, traitCollection.displayScale)
            // Whole pixels around it, as a label has
            let wide = (r.width * px).rounded(.up) / px, x = isBig || abs(r.minX * px - (r.minX * px).rounded()) < 0.01 ? r.minX : ((r.midX - wide / 2) * px + 0.01).rounded(.down) / px, top = (r.minY * px).rounded(.down) / px
            all.append(AskedPiece(self, .staticText, title, CGRect(x: x, y: top, width: wide, height: (r.maxY * px).rounded(.up) / px - top)))
            if let l = isBig ? bigUnder : under(room) {
                let p = inRow != nil ? CGPoint(x: 16, y: r.maxY) : isBig ? CGPoint(x: 16, y: head + big - 7 - up) : CGPoint(x: (at?.x ?? 0) + ((small?.width ?? 0) - l.1.size.width) / 2, y: (at?.y ?? 0) + s.height)
                all.append(AskedPiece(self, .staticText, l.0.string, isBig ? mirrored(CGRect(origin: p, size: l.1.size)) : CGRect(origin: p, size: l.1.size)))
            }
        }
        if isStacked, let b = seeker?.searchBar, !b.isHidden { all += b.subviews } else if let s = lowScopes { all.append(s) }
        return AskedPart(.navigationBar, all, byPlace: true, symbol: title ?? stack?.topViewController.map(Self.name) ?? "")
    }
    /// What a bar without a title is called: by the class of its screen, as far as "Controller".
    private static func name(_ c: UIViewController) -> String { let n = NSStringFromClass(type(of: c)); return n.range(of: "Controller").map { String(n[..<$0.lowerBound]) } ?? n }
    /// Something is under it.
    private var isOver: Bool { isLarge ? up > tall - 0.01 : gone > 0 }
    /// How the titles of the screen that is there change places.
    private var titles: (of: ObjectIdentifier, hand: Handover)?
    private func handover() -> Handover.Shares {
        guard isLarge || isInRow, let topItem else { titles = nil; return (1, 0) }
        if titles?.of != ObjectIdentifier(topItem) { titles = (ObjectIdentifier(topItem), Handover()) }
        return titles!.hand.at(isOver, moves: layer.isShown && UIView.areAnimationsEnabled)
    }
    /// What opens the menu of its title, and the field that the title is written in
    private var hint: TitleTap?, naming: TitleField?
    func renames() {
        guard naming == nil, let i = topItem, let d = i.renameDelegate, d.navigationItemShouldBeginRenaming(i) else { return }
        let old = title ?? "", (words, range) = d.navigationItem(i, willBeginRenamingWith: old, selectedRange: old.startIndex..<old.endIndex), f = TitleField(words, .systemFont(ofSize: 17, weight: .semibold))
        naming = f
        f.wrote = { [weak self, weak d] now in
            guard let self, let d else { return }
            naming?.removeFromSuperview()
            naming = nil
            if d.navigationItem(i, shouldEndRenamingWith: now) { i.title = now; d.navigationItem(i, didEndRenamingWith: now) }
            changed()
        }
        changed()
        layoutIfNeeded()
        f.becomeFirstResponder()
        if let a = f.position(from: f.beginningOfDocument, offset: words.distance(from: words.startIndex, to: range.lowerBound)), let b = f.position(from: f.beginningOfDocument, offset: words.distance(from: words.startIndex, to: range.upperBound)) { f.selectedTextRange = f.textRange(from: a, to: b) }
    }
    private func goBack() { if let stack { stack.goBack() } else { popItem(animated: true) } }
    open override func layoutSubviews() {
        super.layoutSubviews()
        if !dressed || fitted != bounds.width { dress() }
        var x = BarSize.side, right = bounds.width - BarSize.side
        // What leads back gives its words up before the title has less room than it wants.
        if let b = lead.first?.cells.first, b.place != nil {
            b.isShort = false
            let title = topItem?.titleView.map(\.bounds.width) ?? (isLarge && !isOver ? 0 : words()?.1.size.width ?? 0)
            b.isShort = title > right - x - (lead + trail).reduce(0) { $0 + $1.width(true) + 12 }
        }
        for i in lead.indices { lead[i].lay(x, ask, deep: true); x = lead[i].frame.maxX + 12 }
        for i in trail.indices.reversed() { right -= trail[i].width(true); trail[i].lay(right, ask, deep: true); right -= 12 }
        room = max(0, right - x)
        func middle(_ s: CGSize) -> CGPoint { var at = topItem?.more.map { $0.style != .navigator } == true ? x : bounds.midX - s.width / 2; if at < x || at + s.width > right { at = lead.isEmpty && !isInRow ? max(x, right - s.width) : x }; return CGPoint(x: at, y: ask + 22 - s.height / 2) }
        if isStacked, let b = seeker?.searchBar {
            let away = min(folded, folds.field), h = b.barHigh - away
            b.open_ = BarSize.field - min(away, BarSize.field)
            b.isHidden = h < 0.5
            // On the page itself it lies flat, as where nothing scrolls, and on glass once that is under it.
            if b.searchTextField.bed != .none { b.searchTextField.bed = !inPlace && (folds.field > 0 || isLarge && !isOver || page == nil) ? .flat : .glass }
            b.frame = CGRect(x: 0, y: stands + over - h, width: bounds.width, height: h)
        }
        lowScopes?.frame = CGRect(x: 16, y: 0, width: bounds.width - 32, height: BarSize.scopes)
        // A field of a search takes all of it, and reaches under it.
        if let b = topItem?.titleView as? UISearchBar, !inPlace { b.beside = (lead.isEmpty ? x : x - 4, trail.isEmpty ? bounds.width - right : bounds.width - right - 4); b.frame = CGRect(x: 0, y: ask, width: bounds.width, height: 64); at = nil }
        else if inPlace { at = nil } else if let naming { naming.frame = mirrored(CGRect(x: x, y: ask + 5, width: max(0, right - x), height: 34)); at = nil } else if let v = topItem?.titleView { let s = v.bounds.size == .zero ? v.sizeThatFits(CGSize(width: right - x, height: 44)) : v.bounds.size; v.frame = mirrored(CGRect(origin: middle(s), size: s)); at = nil } else if right - x >= 60, let l = words(right - x) {
            // With next to no room there is no title. Where that begins isn't measured: 54 are too few.
            // Where there is a line under it they stand as one, and a chevron stands after them.
            let u = under(right - x)?.1.size, more = hint == nil ? 0 : TitleTap.room, wide = max(hint == nil ? l.1.size.width : (l.1.size.width * 3 - 0.01).rounded(.up) / 3, u?.width ?? 0) + more, p = middle(CGSize(width: wide, height: l.1.size.height + (u?.height ?? 0)))
            at = mirrored(CGRect(origin: CGPoint(x: l.1.truncated ? x : p.x + (wide - more - l.1.size.width) / 2, y: p.y), size: l.1.size)).origin
            if let hint { hint.words = title ?? ""; hint.frame = mirrored(CGRect(x: p.x, y: p.y, width: wide, height: l.1.size.height)); hint.isHidden = (isLarge || isInRow) && !isOver }
        } else { at = nil }
        for i in lead.indices { lead[i].settle(in: self) }
        for i in trail.indices { trail[i].settle(in: self) }
    }
    /// The line under the title, and the one under a large title
    private func under(_ room: CGFloat) -> (NSAttributedString, TextLines, UIFont)? {
        guard let m = topItem?.more, let t = m.richUnder.map({ NSAttributedString($0) }) ?? m.subtitle.map({ NSAttributedString(string: $0) }), t.length > 0 else { return nil }
        return line(t, look(scrolled: isOver).subtitleTextAttributes, .own(.caption1, size: BarSize.under(traitCollection)), room)
    }
    private var bigUnder: (NSAttributedString, TextLines, UIFont)? {
        guard tall > big, let m = topItem?.more, let t = m.richLargeUnder.map({ NSAttributedString($0) }) ?? (m.largeSubtitle ?? m.subtitle).map({ NSAttributedString(string: $0) }) else { return nil }
        return line(t, look(scrolled: isOver).largeSubtitleTextAttributes, .own(.caption2, .medium, size: BarSize.more(traitCollection)), bounds.width - 32)
    }
    private func line(_ t: NSAttributedString, _ said: [NSAttributedString.Key: Any], _ f: UIFont, _ room: CGFloat) -> (NSAttributedString, TextLines, UIFont) {
        let f = said[.font] as? UIFont ?? f, s = NSMutableAttributedString(string: t.string, attributes: said.merging([.font: f, .foregroundColor: UIColor.secondaryLabel]) { a, _ in a })
        t.enumerateAttributes(in: NSRange(location: 0, length: t.length)) { a, r, _ in s.addAttributes(a, range: r) }
        return (s, s.lines(width: max(0, room), atMost: 1, font: f), f)
    }
    private func words(_ room: CGFloat = .infinity) -> (NSAttributedString, TextLines, UIFont)? {
        guard let title, !title.isEmpty else { return nil }
        let look = look(scrolled: isOver).titleTextAttributes.merging(titleTextAttributes ?? [:]) { a, _ in a }, f = look[.font] as? UIFont ?? .own(.headline, .semibold, size: topItem?.more.map { $0.subtitle ?? $0.richUnder.map { String($0.characters) } ?? "" }?.isEmpty == false ? BarSize.words(traitCollection) - 2 : BarSize.words(traitCollection))
        let s = NSMutableAttributedString(string: title, attributes: look.merging([.font: f]) { a, _ in a })
        if let rich = topItem?.attributedTitle { let t = NSAttributedString(rich); s.mutableString.setString(t.string); t.enumerateAttributes(in: NSRange(location: 0, length: t.length)) { a, r, _ in s.addAttributes(a, range: r) } }
        return (s, s.lines(width: max(0, room), atMost: 1, font: f), f)
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { paint(into: list, scale: scale, buttons: true) }
    /// Each piece of its buttons, where it is in the bar's superview.
    func buttons(_ scale: CGFloat) -> PageTurn.Buttons {
        (lead + trail).map { p in
            let plate = DisplayList(), sign = DisplayList()
            for l in [plate, sign] { l.transform(CGAffineTransform(translationX: frame.minX, y: frame.minY)) }
            p.paint(self, into: plate)
            for c in p.cells { sign.save(); sign.transform(CGAffineTransform(translationX: c.frame.minX, y: c.frame.minY)); c.layer.writeOwn(into: sign, scale: scale); sign.restore() }
            return PageTurn.Button(at: p.frame.offsetBy(dx: frame.minX, dy: frame.minY), plate: plate, sign: sign)
        }
    }
    /// Whether words stand large under the bar now.
    var hasLarge: Bool { (isLarge || isInRow) && !isOver && (topItem?.largeTitle ?? title)?.isEmpty == false }
    /// Those in the row of the buttons: smaller with a line under them, and as small as need be where there is no room.
    private func rowWords() -> (NSAttributedString, TextLines, UIFont, under: (NSAttributedString, TextLines, UIFont)?)? {
        guard let title = topItem?.largeTitle ?? title else { return nil }
        let said = look(scrolled: false).largeTitleTextAttributes.merging(largeTitleTextAttributes ?? [:]) { a, _ in a }, under = bigUnder, own = said[.font] as? UIFont ?? .own(.largeTitle, .bold, size: BarSize.title(traitCollection) * (under == nil ? 1 : 22 / 34))
        func made(_ f: UIFont) -> NSAttributedString { NSAttributedString(string: title, attributes: said.merging([.font: f]) { _, b in b }) }
        let all = made(own).lines(width: .infinity, atMost: 1, font: own).size.width, f = all > room + 0.34 ? own.withSize(own.pointSize * max(0.6, room / all)) : own, s = made(f)
        return (s, s.lines(width: room + 0.5, atMost: 1, font: f), f, under)
    }
    /// Those alone.
    func paintLarge(into list: DisplayList, scale: CGFloat) {
        let hand = handover()
        if isInRow {
            guard hand.large > 0, let (s, l, f, under) = rowWords() else { return }
            let y = ask + 22 - (l.size.height + (under?.1.size.height ?? 0)) / 2
            if hand.large < 1 { list.layer(opacity: hand.large) } else { list.save() }
            s.write(l, at: mirrored(CGRect(origin: CGPoint(x: 16, y: (y * scale).rounded() / scale), size: l.size)).origin, font: f, color: Looks.ink(.label, traitCollection), into: list)
            if let (s, u, f) = under { s.write(u, at: mirrored(CGRect(origin: CGPoint(x: 16, y: ((y + l.size.height) * scale).rounded() / scale), size: u.size)).origin, font: f, color: Looks.ink(.secondaryLabel, traitCollection), into: list) }
            return list.restore()
        }
        guard hand.large > 0, let title = topItem?.largeTitle ?? title else { return }
        let gone = (passed * scale).rounded() / scale, look = look(scrolled: isLarge ? hand.small > 0 : isOver), ink = Looks.ink(.label, traitCollection)
        let said = look.largeTitleTextAttributes.merging(largeTitleTextAttributes ?? [:]) { a, _ in a }, f = said[.font] as? UIFont ?? .own(.largeTitle, .bold, size: BarSize.title(traitCollection)), s = NSAttributedString(string: title, attributes: said.merging([.font: f]) { a, _ in a }), l = s.lines(width: bounds.width - 32, atMost: 1, font: f)
        if hand.large < 1 { list.layer(opacity: hand.large) } else { list.save() }
        // Under a ground of its own it is nowhere else. Without one it goes on under the buttons.
        if gone > 0, look.isDressed || ownGround != nil { list.clip(.rect(CGRect(x: 0, y: head, width: bounds.width, height: tall))) }
        s.write(l, at: mirrored(CGRect(origin: CGPoint(x: 16, y: head + (tall > big ? BarSize.leadOfTwo(traitCollection) : BarSize.lead(traitCollection)) - gone), size: l.size)).origin, font: f, color: ink, into: list)
        if let (s, l, f) = bigUnder { s.write(l, at: mirrored(CGRect(origin: CGPoint(x: 16, y: head + BarSize.leadOfTwo(traitCollection) + BarSize.moreTop(traitCollection) - gone), size: l.size)).origin, font: f, color: Looks.ink(.secondaryLabel, traitCollection), into: list) }
        list.restore()
    }
    func paint(into list: DisplayList, scale: CGFloat, buttons: Bool, large shows: Bool = true) {
        let dark = traitCollection.userInterfaceStyle == .dark, gone = (gone * scale).rounded() / scale, hand = handover(), over = convert(CGPoint.zero, to: window).y, safe = window?.safeAreaInsets.top ?? 0, r = CGRect(x: 0, y: -max(over, 0), width: bounds.width, height: max(over, 0) + head)
        let share = isLarge || isInRow ? hand.small : max(0, min(1, gone / 16)), other = other, veiled = other.map { max(0, min(1, hidden(of: $0) / 16)) } ?? share, look = look(scrolled: share > 0)
        // All that the bar is high, with a large title and what is under it.
        if look.isDressed || look.shadowImage != nil || look.shadowColor != nil { look.paint(into: list, CGRect(x: 0, y: -max(over, 0), width: bounds.width, height: max(over, 0) + max(head, stands + max(0, self.over))), traitCollection) }
        if look.isDressed {} else if veiled > 0, look.ground != .solid {
            // One with nothing in it is none.
            let bare = isFree && !isLarge && asks == nil, r = bare ? CGRect(x: r.minX, y: r.minY, width: r.width, height: min(r.height, safe)) : r
            list.veil((page ?? other)?.said(.top), under: r, veiled, dark: dark, by: bare ? nil : .bar, ground: (page ?? other ?? self).veilGround, safe: safe, scale: scale)
        }
        // Its own ground is over that.
        if let c = ownGround { list.fill(.rect(bounds), .color(Looks.ink(c, traitCollection))) }
        let ink = Looks.ink(.label, traitCollection)
        if let (s, l, r) = asks { s.write(l, at: r.origin, font: .own(.footnote), color: ink, into: list) }
        if shows { paintLarge(into: list, scale: scale) }
        if !buttons, let v = topItem?.titleView { list.save(); list.transform(CGAffineTransform(translationX: v.frame.minX, y: v.frame.minY)); v.layer.writeOwn(into: list, scale: scale); list.restore() }
        if buttons { for p in lead + trail { p.paint(self, into: list) } }
        if let at, let (s, l, f) = words(room) {
            Handover.small(hand.small, into: list) {
                s.write(l, at: CGPoint(x: (at.x * scale).rounded() / scale, y: (at.y * scale).rounded() / scale), font: f, color: ink, into: list)
                if let (a, u, f) = under(room) { a.write(u, at: CGPoint(x: ((at.x + (l.size.width - u.size.width) / 2) * scale).rounded() / scale, y: ((at.y + l.size.height) * scale).rounded() / scale), font: f, color: Looks.ink(.secondaryLabel, traitCollection), into: list) }
            }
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
        guard let a = scrolled ? b.standardAppearance : b.scrollEdgeAppearance else { return nil }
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
    open var barTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var standardAppearance = UIToolbarAppearance() { didSet { setNeedsDisplay() } }
    open var scrollEdgeAppearance: UIToolbarAppearance? { didSet { setNeedsDisplay() } }
    open var compactAppearance: UIToolbarAppearance? { didSet { setNeedsDisplay() } }
    open var compactScrollEdgeAppearance: UIToolbarAppearance? { didSet { setNeedsDisplay() } }
    open weak var delegate: (any UIToolbarDelegate)?
    open override var accessibilityIdentifier: String? { get { super.accessibilityIdentifier ?? "Toolbar" } set { super.accessibilityIdentifier = newValue } }
    /// Neither this nor a ground is to be seen: there are pieces of glass and no bar.
    open var barStyle = UIBarStyle.default
    private var ownGround: UIColor?
    open override var backgroundColor: UIColor? { get { ownGround } set { ownGround = newValue } }
    private var grounds: [Int: UIImage] = [:], lines: [Int: UIImage] = [:]
    open func setBackgroundImage(_ i: UIImage?, forToolbarPosition p: UIBarPosition, barMetrics m: UIBarMetrics) { grounds[m.rawValue] = i; setNeedsDisplay() }
    open func backgroundImage(forToolbarPosition p: UIBarPosition, barMetrics m: UIBarMetrics) -> UIImage? { grounds[m.rawValue] }
    open func setShadowImage(_ i: UIImage?, forToolbarPosition p: UIBarPosition) { lines[p.rawValue] = i; setNeedsDisplay() }
    open func shadowImage(forToolbarPosition p: UIBarPosition) -> UIImage? { lines[p.rawValue] }
    private var look: UIToolbarAppearance { (traitCollection.verticalSizeClass == .compact ? compactAppearance : nil) ?? standardAppearance }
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
        for c in pieces.compactMap({ $0 }).flatMap(\.cells) { c.looks = { [weak self, weak c] in guard let self, let c else { return nil }; return c.isLoud ? look.prominentButtonAppearance : look.buttonAppearance }; addSubview(c) }
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        if !dressed { dress() }
        let deep = BarSize.toolsAreDeep
        if let seat {
            // The field has all the room that the others leave.
            let all = pieces.count < 2 ? BarSize.fieldAlone : seeks ? BarSize.fieldOpen : .infinity, near: CGFloat = seeks && bounds.height == BarSize.tools && isOverKeys && !deep ? 8 : BarSize.toolsSide, side = max(near, (bounds.width - all) / 2), wide = pieces.compactMap { $0?.width(deep) }, tab: CGFloat = !isOverKeys && seat.bar.seeker?.isInTabs == true ? 60 : 0, rest = bounds.width - 2 * side - tab - wide.reduce(0, +) - 12 * CGFloat(wide.count)
            // Beside it may be the tab that somebody came from.
            var x = side + tab
            if pieces.isEmpty { seat.frame = CGRect(x: x, y: 0, width: bounds.width - 2 * side - tab, height: BarSize.tools) }
            for i in pieces.indices {
                if i == seatAt { seat.frame = CGRect(x: x, y: 0, width: max(0, rest), height: BarSize.tools); x = seat.frame.maxX + 12 } else if let w = pieces[i]?.width(deep) { pieces[i]!.lay(x, 0, deep: deep); x += w + 12 }
            }
            seat.frame = mirrored(seat.frame)
            for i in pieces.indices { pieces[i]?.settle(in: self) }
            seat.setNeedsLayout()
            return
        }
        func before(_ i: Int) -> CGFloat { guard i > 0, let p = pieces[i] else { return 0 }; return p.gap + (pieces[i - 1] == nil ? 0 : 12) }
        let taken = pieces.indices.reduce(0) { $0 + (pieces[$1]?.width(deep) ?? 0) + before($1) }, gaps = pieces.filter { $0 == nil }.count, side = superview is ToolGround ? BarSize.toolsSide : 16, one = gaps > 0 ? max(0, bounds.width - 2 * side - taken) / CGFloat(gaps) : 0
        var x = gaps > 0 ? side : bounds.midX - taken / 2
        for i in pieces.indices { if let w = pieces[i]?.width(deep) { x += before(i); pieces[i]!.lay(x, 0, deep: deep); x += w } else { x += one } }
        for i in pieces.indices { pieces[i]?.settle(in: self) }
    }
    /// It went up with the keys.
    var isOverKeys = false
    func changed() { dressed = false; setNeedsLayout() }
    override open var part: AskedPart? {
        // One of a stack is told as large as the screen.
        let low = superview is ToolGround, all = window.map { low ? convert($0.bounds, from: nil) : bounds } ?? bounds
        return AskedPart(.toolbar, Asked.isDeep ? [shelled(all, low)] : subviews, frame: convert(all, to: nil), symbol: "Toolbar")
    }
    /// What is between the bar and its buttons: the glass, the room of each on it, and what it is made of
    private func shelled(_ all: CGRect, _ low: Bool) -> NSObject {
        let top = low ? window?.safeAreaInsets.top ?? 0 : 0, beside: CGFloat = low ? 0 : 16
        let r = CGRect(x: all.minX + beside, y: all.minY + top, width: all.width - 2 * beside, height: all.height - top)
        func box(_ r: CGRect, _ inside: [NSObject]) -> AskedPiece { AskedPiece(self, .other, r, in: inside) }
        var on: [NSObject] = pieces.compactMap { $0 }.map { p in
            let side: CGFloat = p.frame.height == 44 ? 4 : 5
            return box(mirrored(p.frame), p.cells.map { c in
                let at = low ? c.part?.frame.map { convert($0, from: nil) } ?? c.frame : c.frame.insetBy(dx: 0, dy: 5)
                return box(c.frame.insetBy(dx: -side, dy: 0), [box(at, [box(at, [c.item.customView ?? c])])])
            })
        }
        if let seat, seat.superview === self, seat.bar.seeker?.isInTabs == true { return box(all, []) }
        if let seat, seat.superview === self { on.insert(box(seat.frame, [box(seat.frame, [seat])]), at: min(seatAt, on.count)) }
        return box(all, [box(r, [box(r, [box(CGRect(origin: r.origin, size: .zero), on)])])])
    }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { Asked.isOn ? (String(system: "Toolbar"), nil, []) : nil }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        // Measured: no ground and no line, whatever an appearance says.
        for case let p? in pieces { p.paint(self, into: list) }
    }
    open override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let v = super.hitTest(p, with: event); return v === self ? nil : v }
}

/// What has a toolbar at its lower end
@MainActor protocol ToolGround: UIView {}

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
            for c in oldValue where !all.contains(c) {
                if let s = c.seeks { UIView.performWithoutAnimation { s.ends() } }
                c.willMove(toParent: nil)
                c.moving = false
                // One that goes at once has no stack any more when it hears that; one that moves away has it until it is away.
                if v?.shown !== c { c.viewIfLoaded?.removeFromSuperview(); c.moved() } else if v?.host.kept == nil { v?.last = c; c.quits() }
            }
            for c in all where c.parent !== self { c.wantsNoBar = c.hidesBottomBarWhenPushed && c !== all.first; takesIn(c); c.moving = true; if c !== all.last { c.moved() } }
            // The next layout shows who is the last then.
            if let v { v.isDue = true; v.setNeedsLayout() }
            if let outer { outer.names() }
            // Where nobody sees it there is no screen that hears of it first.
            if v?.window == nil, let t = tabBarController { _ = t.clears(); t.hidesBar(false) }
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
    open func setViewControllers(_ c: [UIViewController], animated: Bool) { turn(animated, back: c.count < all.count, to: c.last) { all = c } }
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
    /// The bar at the top goes up with a finger. Once it is let go it is `slides` that has it.
    func lifts(by d: CGFloat) { isNavigationBarHidden = true; (viewIfLoaded as? Screens)?.lifts(by: d) }
    func drops(back: Bool) { isNavigationBarHidden = !back; (viewIfLoaded as? Screens)?.slides(navigationBar, byHand: true) }
    /// By a tap, a quick finger or the keys
    func hides(_ h: Bool) { slides(true, navigationBar, byHand: true) { isNavigationBarHidden = h } }
    /// A bar goes out at its end of the screen, or comes from there, and the screen gets its room meanwhile.
    private func slides(_ animated: Bool, _ bar: UIView, byHand: Bool = false, _ change: () -> Void) {
        guard animated, outer == nil, let v = viewIfLoaded as? Screens, v.window != nil, UIView.areAnimationsEnabled else { return change() }
        v.layoutIfNeeded()
        change()
        v.slides(bar, byHand: byHand)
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
    open override func loadView() { navigationBar.stack = self; view = Screens(self).follows() }
    open func pushViewController(_ c: UIViewController, animated: Bool) { turn(animated, back: false, to: c) { all.append(c) } }
    /// Keeps how it looks before another controller comes.
    private func turn(_ animated: Bool, back: Bool, to next: UIViewController? = nil, _ change: () -> Void) {
        let v = viewIfLoaded as? Screens, was = all
        v?.stops()
        if animated { v?.keep(back: back, next: next) }
        else { v?.host.kept = nil }
        change()
        // Who moves them is asked at once, and what goes along can be said from now on.
        if animated, let v, v.host.kept != nil, let from = v.shown, let to = all.last, from !== to {
            let pull = v.host.kept!.pull
            if pull == nil, let mover = delegate?.navigationController(self, animationControllerFor: back ? .pop : .push, from: from, to: to) { v.asks(mover, from, to, was) }
            else { going = Coordinator(v.host, lasts: 0.35, from: from, to: to, pull: pull, after: going) }
        }
        columns?.turned(back: back)
        // A bar of tabs that goes or comes without a motion does so before the app goes on, and the screens hear all of it: measured.
        if !animated, viewIfLoaded?.window != nil, let t = tabBarController, t.turnsBar { viewIfLoaded?.layoutIfNeeded() }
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
    private final class Screens: UIView, ToolGround {
        private unowned let own: UINavigationController
        private let room = Panel()
        private(set) weak var shown: UIViewController?
        /// It has no stack any more, and hears with the next layout that it goes.
        fileprivate var last: UIViewController?
        /// Another one is to be shown with the next layout.
        var isDue = false
        init(_ c: UINavigationController) { own = c; super.init(frame: UIScreen.main.bounds); addSubview(room); addSubview(c.navigationBar); addSubview(c.toolbar); _ = finger }
        required init?(coder: NSCoder) { unready() }
        /// The bar at the bottom is there even if nobody sees it.
        override var part: AskedPart? {
            func box(_ inside: [NSObject] = []) -> AskedPiece { AskedPiece(self, .other, bounds, in: inside) }
            var all: [NSObject] = [Asked.isDeep && own.outer == nil ? box([room]) : room]
            if !own.isNavigationBarHidden, !own.navigationBar.isAway, own.outer == nil { all.insert(own.navigationBar, at: 0) }
            if !own.toolbar.isHidden { all.append(own.toolbar) } else if own.outer == nil { all.append(AskedPiece(self, .toolbar, String(system: "Toolbar"), name: "Toolbar", in: Asked.isDeep ? [box()] : [])) }
            return AskedPart(.other, all)
        }
        /// How it looked until now; and while one screen makes room for the other.
        var kept: PageTurn?
        private var turn: PageTurn?, turns = 0
        /// Who has the bar makes one go and the other come.
        var host: Screens { (own.outer?.viewIfLoaded as? Screens)?.host ?? self }
        func keep(back: Bool, _ pull: PagePull? = nil, next: UIViewController? = nil) {
            guard let shown, window != nil, UIView.areAnimationsEnabled else { return }
            let host = host
            if host !== self { return host.keep(back: back, pull, next: next) }
            layoutIfNeeded()
            // One that grows out of a view of this one: that isn't in the picture of the screen.
            let k = traitCollection.displayScale, grows = back || pull != nil ? nil : next.flatMap { n in n.preferredTransition?.source(on: shown, of: n) }, zoom = grows.map { PageTurn.Zoom($0, in: self, scale: k) }
            grows?.view.layer.away = true
            seen { kept = PageTurn(page: page(k), buttons: own.isNavigationBarHidden ? [] : own.navigationBar.buttons(k), back: back, pull: pull); kept?.wasLarge = own.navigationBar.hasLarge }
            grows?.view.layer.away = false
            kept?.zoom = zoom
        }
        private(set) lazy var finger: PageFinger = {
            let f = PageFinger(on: self) { [weak self] in self?.may($0) == true } zooms: { [weak self] in self?.own.all.last?.zooms == true } begins: { [weak self] in self?.draws($0) }
            f.asks = { [weak self] in self?.own.all.last?.mayGoBack(at: $0, $1, $2) ?? $2 }
            return f
        }()
        private var pull: (by: PagePull, over: (Bool) -> Void)?
        /// Whether a finger there may draw the upper screen away: where a button leads back.
        private func may(_ p: CGPoint) -> Bool {
            guard own.viewControllers.count > 1, pull == nil, host.turn?.isMoving != true, let i = own.line.last?.navigationItem else { return false }
            return !i.hidesBackButton && (i.leftItemsSupplementBackButton || (i.leftBarButtonItems ?? []).isEmpty)
        }
        private func draws(_ grip: PagePull.Grip?) -> PagePull? {
            guard own.viewControllers.count > 1, pull == nil else { return nil }
            let p = PagePull(width: bounds.width, grip: grip) { [weak self] in self?.host.setNeedsDisplay() } over: { [weak self] in self?.ends($0) }
            keep(back: true, p)
            guard host.kept != nil else { return nil }
            pull = (p, { _ in })
            // The next layout shows who is there then, and that is when they hear of it.
            own.draws()
            return p
        }
        private func ends(_ away: Bool) {
            if pull != nil, isDue { own.show() }
            guard let p = pull else { return }
            pull = nil
            p.over(away)
        }
        /// The app goes somewhere else while a finger has one of its screens: that screen is where the finger leads to.
        func stops() { guard let p = pull else { return }; p.by.stops(); ends(p.by.goes ?? true) }
        override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { stops() } }
        private func page(_ scale: CGFloat, large: Bool = true) -> DisplayList {
            let list = DisplayList(), bar = own.navigationBar
            room.layer.writeOwn(into: list, scale: scale)
            if !bar.isHidden { list.transform(CGAffineTransform(translationX: 0, y: bar.frame.minY)); bar.paint(into: list, scale: scale, buttons: false, large: large) }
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
            // A large title that a finger leads back to is where it belongs from the start, over both screens, unless the upper one has one too.
            let bar = own.navigationBar, stands = turn.pull != nil && turn.back && !turn.wasLarge && !turn.isZoom && !bar.isHidden && bar.hasLarge
            turn.look(into: list, bounds, ground: Looks.ink(.systemBackground, traitCollection), scale: scale, turned: effectiveUserInterfaceLayoutDirection == .rightToLeft, buttons: own.isNavigationBarHidden ? [] : bar.buttons(scale)) { list.append(page(scale, large: !stands)) }
            guard stands, let pull = turn.pull else { return }
            list.layer(opacity: pull.goes == false ? max(0, min(1, pull.part * 4)) : 1)
            list.transform(CGAffineTransform(translationX: 0, y: bar.frame.minY))
            bar.paintLarge(into: list, scale: scale)
            list.restore()
        }
        func show(_ c: UIViewController?) {
            if let p = ownPass, let c, c === p.to, shown !== c { ownPass = nil; host.kept = nil; return passes(p.passing, c, p.before) }
            ownPass = nil
            let host = host, moves = host.kept != nil
            var turn = host.kept
            host.kept = nil
            defer { last = nil }
            guard shown !== c else { return }
            // A bar of tabs may make room, or come back.
            let tabs = own.tabBarController
            tabs?.viewIfLoaded?.setNeedsLayout()
            // It is made before the other one is told.
            c?.loadViewIfNeeded()
            let was = shown, k = traitCollection.displayScale
            var hidden: CALayer?
            let pass = turn.map { own.going ?? Coordinator(host, lasts: 0.35, from: was, to: c, pull: $0.pull) }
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
                if told { there = c.coming(moves) { own.delegate?.navigationController(own, willShow: c, animated: moves); if moves { was?.isLeaving = true; if tabs?.clears() == true { lay() }; tabs?.hidesBar(true) }; room.addSubview(c.view); was?.leavesItsPlace() }; c.givesFocusBack() } else { room.addSubview(c.view) }
                c.navigationItem.searchController?.isBack()
                // A stack offers the focus to who is on top, when nobody has it.
                if let t = there { there = { t(); if c.canBecomeFirstResponder, let w = c.viewIfLoaded?.window, w.first == nil { c.becomeFirstResponder() } } }
            }
            if was?.viewIfLoaded?.superview === room { was?.leavesItsPlace() }
            if tabs?.clears() == true { lay() }
            func done() {
                was?.isLeaving = false
                // Who is away has no stack any more, and hears of that last.
                if was?.moving == false { was?.quits() }
                left?()
                if was?.moving == false { was?.moved() }
                // The first one is there when the stack itself is.
                if was == nil, let there, own.arriving != nil { own.arriving!.append(there) } else { there?() }
                tabs?.hidesBar(false)
                if let c, told { own.delegate?.navigationController(own, didShow: c, animated: moves) }
            }
            /// The finger let it come back: all is as it was.
            func comesBack() {
                guard let was, let c else { return }
                (was.moving, was.isLeaving) = (true, false)
                own.comesBack(was)
                _ = tabs?.clears()
                tabs?.hidesBar(true)
                let left = c.parts(true)
                c.leavesItsPlace()
                shown = was
                isDue = false
                lay()
                left()
                was.stays = true
                was.coming(true) { room.addSubview(was.view) }()
                (was.moving, was.stays) = (nil, false)
                own.delegate?.navigationController(own, willShow: was, animated: true)
                own.delegate?.navigationController(own, didShow: was, animated: true)
            }
            if let t = turn, t.back, t.pull == nil || t.pull!.grip != nil, let was, let c, was.preferredTransition != nil {
                layoutIfNeeded()
                if let s = was.preferredTransition?.source(on: c, of: was) { turn!.zoom = PageTurn.Zoom(s, in: host, scale: k); hidden = s.view.layer; hidden?.away = true }
            }
            if turn != nil { c?.appears() }
            let ends = host.run(turn, pass) { away in
                hidden?.away = false
                // Who is there now, or gone, can still ask what it was.
                pass?.arrives()
                if away { done() } else { comesBack() }
                if let pass, self.own.going === pass { self.own.going = nil }
                pass?.ends()
            }
            // Who let the stack go as a finger had it hears nothing more; otherwise it is there until the end.
            if turn?.pull != nil { pull?.over = { [weak own] away in guard let own else { return }; ends(away); if away { own.columns?.turned(back: true) } } } else if let turn { turn.after(in: self) { [own] in _ = own; ends(true) } } else { ends(true) }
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
                    was.coming(true) { if was.view.superview !== self.room { self.room.addSubview(was.view) } }()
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
            if let pass { Swing.page.motion.run(pass.goesAlong, nil) }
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
            // The field that has the place of the tabs takes what these do. A bar without anything in it takes no room from what goes on under it. A screen that ends over the tools keeps what they take besides the phone's own room.
            if own.toolbar.seat?.bar.seeker?.isInTabs == true {} else if overKeys > 0 { i.bottom = overKeys } else if hasTools { i.bottom = BarSize.toolsRoom + (shown.map { $0.goesUnder(.bottom, clear: own.toolbar.isTranslucent) ? 0 : BarSize.tools - safeAreaInsets.bottom } ?? 0) }
            return i
        }
        /// What a field over the keys takes of the screen with them
        private var overKeys: CGFloat = 0
        private var hasBar: Bool { !own.isNavigationBarHidden && own.outer == nil }
        private var hasTools: Bool { own.toolbar.seat != nil || !own.isToolbarHidden && own.toolbar.items?.isEmpty == false }
        /// Where the view of a screen goes: up to the bars, if it doesn't go on under them
        private func place(_ c: UIViewController) -> CGRect {
            var r = room.bounds
            let free = clear
            if hasBar, !c.goesUnder(.top, clear: own.navigationBar.isTranslucent) { r.origin.y = free.top; r.size.height -= free.top }
            return CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height - cut(c))
        }
        /// What is taken from its lower end: the height of the tools, and the tabs around the stack, whose own view goes on under them.
        private func cut(_ c: UIViewController) -> CGFloat {
            var all: CGFloat = 0
            if !own.isToolbarHidden, !c.goesUnder(.bottom, clear: own.toolbar.isTranslucent) { all += BarSize.tools }
            if let t = own.parent as? UITabBarController, t.hasBar, !c.goesUnder(.bottom, clear: t.tabBar.isTranslucent) { all += safeAreaInsets.bottom }
            return all
        }
        /// The bar that is on its way in or out
        private var slider: UIView?, slid = 0
        /// How far up a finger has taken the one at the top, which counts as gone by then
        private var lifted: CGFloat?
        func lifts(by d: CGFloat) {
            if lifted == nil { slid += 1 }
            (slider, lifted) = (own.navigationBar, min(0, d))
            lay()
        }
        /// By an app's word it goes in `hideShowBarDuration`, slow at both ends. After a finger and with the keys it has the spring of the keys, and the further it has to go the longer it takes: all measured.
        func slides(_ bar: UIView, byHand: Bool) {
            let first = bar.isHidden, all = bar === own.toolbar ? 0 : max(safeAreaInsets.top, BarSize.drop) + bar.frame.height
            lifted = nil
            (slider, slid) = (bar, slid + 1)
            let mine = slid
            if first { UIView.performWithoutAnimation { lay(); bar.frame.origin.y = out(bar) } }
            let go = { self.setNeedsLayout(); self.layoutIfNeeded() }, ends = { [weak self] (_: Bool) in
                guard let self, self.slid == mine else { return }
                self.slider = nil
                self.lay()
            }
            guard byHand else { return UIView.animate(withDuration: UINavigationController.hideShowBarDuration, animations: go, completion: ends) }
            let part = first || all == 0 ? 1 : max(0.1, min(1, (own.isNavigationBarHidden ? bar.frame.maxY : all - bar.frame.maxY) / all))
            UIView.animate(springDuration: 2 * .pi / 23.559 * part, bounce: 0, animations: go, completion: ends)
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
                if Motion.now != nil { let up = CGPoint(x: 0, y: -BarSize.large(bar.traitCollection)); Swing.sheet.move(bar.layer, "position", away ? .zero : up, away ? up : .zero, adds: true) }
            }
            // The field goes up with the keys.
            let keys = window.map { convert(CGPoint(x: 0, y: Keyboard.top(in: $0)), from: $0).y } ?? bounds.height
            low.isOverKeys = seeker?.isActive == true && keys < bounds.height
            overKeys = low.isOverKeys ? bounds.height - keys + BarSize.toolsOverKeys + 10 : 0
            low.frame = CGRect(x: 0, y: low.isOverKeys ? keys - BarSize.toolsOverKeys : bounds.height - BarSize.toolsUp, width: bounds.width, height: BarSize.tools)
            if own.outer == nil, !hasBar { bar.frame.origin.y = lifted.map { bar.frame.minY + $0 } ?? out(bar) }
            if slider === low, own.isToolbarHidden, low.seat == nil { low.frame.origin.y = out(low) }
            room.frame = bounds
            room.safe = clear
            if let c = shown { c.viewIfLoaded?.frame = place(c) }
        }
        override func traitCollectionDidChange(_ t: UITraitCollection?) { super.traitCollectionDidChange(t); own.hands?.turned() }
    }
}
extension UIBarButtonItem {
    /// The system's own are called by what they do.
    var said: String? {
        if let own = words ?? title.flatMap({ $0.isEmpty ? nil : $0 }) ?? image?.accessibilityLabel, !own.isEmpty { return own }
        switch kind {
        case nil: return symbol.map(SymbolWords.low)
        case .trash?: return String(system: "Delete", as: "button")
        case .done?: return String(system: "Done")
        case .cancel?: return String(system: "Cancel")
        case .stop?: return String(system: "Stop")
        case .organize?: return String(system: "Organize")
        case .bookmarks?: return String(system: "Bookmarks")
        case .search?: return String(system: "Search", as: "button")
        case .rewind?: return String(system: "Rewind")
        case .fastForward?: return String(system: "Fast forward")
        case .undo?: return String(system: "undo")
        case .redo?: return String(system: "redo")
        case .close?: return String(system: "close")
        default: return symbol.map(SymbolWords.button)
        }
    }
    var symbol: String? {
        switch kind {
        case nil: image?.symbolName
        case .done?: "checkmark"
        case .cancel?, .close?: "xmark"
        case .stop?: "stop.fill"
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
    var words: String? { switch kind { case .edit?: String(system: "Edit"); case .save?: String(system: "Save"); case nil where image == nil: title; default: nil } }
}
