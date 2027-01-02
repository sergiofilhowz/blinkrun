@_spi(Modules) import Foundation
@_spi(Modules) import QuartzCore
import CoreGraphics

// Buttons, switches and what turns while one waits.

private extension UIButton.ButtonType {
    /// What the system's own are called
    var says: String? { switch self { case .detailDisclosure, .infoLight, .infoDark: "More Info"; case .contactAdd: "add"; case .close: "close"; default: nil } }
}
@MainActor @preconcurrency open class UIButton: UIControl, Springing {
    open var isSpringLoaded = false
    public func spring(at p: CGPoint) -> Sprung? { isSpringLoaded && isEnabled ? Sprung(self, .shade(self, bounds)) { [weak self] in self?.performPrimaryAction() } : nil }
    @_foreign("UIButtonType") public nonisolated enum ButtonType: Int, Sendable { case custom, system, detailDisclosure, infoLight, infoDark, contactAdd, close = 7; public static let roundedRect = Self.system }
    private var titles: [State: String] = [:], words: [State: NSAttributedString] = [:], images: [State: UIImage] = [:], grounds: [State: UIImage] = [:], colors: [State: UIColor] = [:], shades: [State: UIColor] = [:], sizes: [State: UIImage.SymbolConfiguration] = [:]
    private let plainLabel = UILabel(), plainImage = UIImageView()
    private var label: UILabel { look?.words ?? plainLabel }
    private var shown: UIImageView { look?.picture ?? plainImage }
    /// Those that are only a sign of the system's keep it to themselves.
    private var isSign: Bool { look == nil && [.detailDisclosure, .infoLight, .infoDark, .contactAdd].contains(buttonType) }
    open var titleLabel: UILabel? { places(); return isSign ? nil : label }
    open var imageView: UIImageView? { places(); return isSign ? nil : shown }
    /// Who asks for the words or the picture finds them where they belong, also before any layout: measured.
    private var placed: CGSize?, isPlacing = false
    private func places() { if let look { if !look.isDressed { look.dress() } } else if placed != bounds.size, !isPlacing { place() } }
    private func place() {
        isPlacing = true
        let c = bounds.inset(by: contentEdgeInsets)
        dress()
        shown.frame = imageRect(forContentRect: c)
        if label.superview != nil { label.frame = titleRect(forContentRect: c) }
        (placed, isPlacing) = (bounds.size, false)
    }
    open var menu: UIMenu? { didSet { if menu != nil { isContextMenuInteractionEnabled = true } } }
    open override var showsMenuAsPrimaryAction: Bool { didSet { if look != nil { changed() } } }
    open var buttonType = ButtonType.custom
    // Once a configuration says what it is like, that is all that counts.
    private var look: ButtonLook?, isStale = false, isUpdating = false
    public convenience init(configuration c: Configuration, primaryAction: UIAction? = nil) {
        self.init(type: .system, primaryAction: primaryAction)
        configuration = c
    }
    open var configuration: Configuration? {
        get { look?.said }
        set {
            guard let newValue else { if let look { look.gone(); self.look = nil; changed(); setNeedsDisplay() }; return }
            if let look, !isStale, look.said.looks(like: newValue) { return }
            if let look { look.said = newValue } else { look = ButtonLook(self, newValue); label.removeFromSuperview(); shown.removeFromSuperview() }
            if !isUpdating { isStale = true }
            changed()
            setNeedsDisplay()
        }
    }
    /// What was last said of this state by itself goes into the configuration.
    private var carried: (title: String?, image: UIImage?)
    private func carry() {
        guard let look else { return }
        if let t = currentTitle, !t.isEmpty, t != carried.title { look.said.title = t; carried.title = t }
        if let i = currentImage, i !== carried.image { look.said.image = i; carried.image = i }
    }
    open var automaticallyUpdatesConfiguration = true
    open var configurationUpdateHandler: ConfigurationUpdateHandler? { didSet { setNeedsUpdateConfiguration() } }
    open var role = Role.normal { didSet { if look != nil { setNeedsUpdateConfiguration() } } }
    open var changesSelectionAsPrimaryAction = false { didSet { if look != nil { changed() } } }
    private var textSize: UIContentSizeCategory?
    override func traitsMayHaveChanged(deep: Bool) {
        super.traitsMayHaveChanged(deep: deep)
        guard look != nil else { return }
        let now = traitCollection.preferredContentSizeCategory
        if now != textSize { let first = textSize == nil && now == .large; textSize = now; if !first { setNeedsUpdateConfiguration(); invalidateIntrinsicContentSize() } }
    }
    open func setNeedsUpdateConfiguration() { isStale = true; look?.changed(); setNeedsLayout(); setNeedsDisplay() }
    open func updateConfiguration() {}
    private func update() {
        guard isStale, !isUpdating else { return }
        (isStale, isUpdating) = (false, true)
        hears(.configuration, { ($0 as! UIButton).setNeedsUpdateConfiguration() }) { updateConfiguration(); configurationUpdateHandler?(self) }
        isUpdating = false
    }
    /// What it has on is made out as soon as it is somewhere.
    open override func didMoveToSuperview() { super.didMoveToSuperview(); if superview != nil, look != nil { update() } }
    open var subtitleLabel: UILabel? { look?.more }
    // How a button stands that no configuration was given
    open var contentEdgeInsets = UIEdgeInsets.zero { didSet { if contentEdgeInsets != oldValue { changed() } } }
    open var titleEdgeInsets = UIEdgeInsets.zero { didSet { if titleEdgeInsets != oldValue { placed = nil; setNeedsLayout() } } }
    open var imageEdgeInsets = UIEdgeInsets.zero { didSet { if imageEdgeInsets != oldValue { placed = nil; setNeedsLayout() } } }
    open var adjustsImageWhenHighlighted = true { didSet { setNeedsLayout(); setNeedsDisplay() } }
    open var adjustsImageWhenDisabled = true { didSet { setNeedsLayout(); setNeedsDisplay() } }
    open var showsTouchWhenHighlighted = false, reversesTitleShadowWhenHighlighted = false
    open var adjustsImageSizeForAccessibilityContentSizeCategory = false { didSet { if adjustsImageSizeForAccessibilityContentSizeCategory != oldValue { changed() } } }
    open var preferredMenuElementOrder = UIContextMenuConfiguration.ElementOrder.automatic
    // A phone has no pointer, and its buttons look as on a tablet.
    open var isPointerInteractionEnabled = false, pointerStyleProvider: PointerStyleProvider?
    public typealias PointerStyleProvider = UIButtonPointerStyleProvider
    open var preferredBehavioralStyle = UIBehavioralStyle.automatic
    open var behavioralStyle: UIBehavioralStyle { .pad }
    open var isHovered: Bool { false }
    open var isHeld: Bool { false }
    public override init(frame: CGRect) { super.init(frame: frame); plainLabel.font = .systemFont(ofSize: 18); (plainLabel.lineBreakMode, plainLabel.textAlignment) = (.byTruncatingMiddle, .left) }
    public required init?(coder: NSCoder) { super.init(coder: coder); if let b = coder.nib { takes(b.buttonType); b.read(self) } }
    public convenience init(type: ButtonType) { self.init(frame: .zero); takes(type) }
    private func takes(_ type: ButtonType) {
        buttonType = type
        if type != .custom { (adjustsImageWhenHighlighted, adjustsImageWhenDisabled) = (false, false) }
        if type != .custom { label.font = .systemFont(ofSize: 15) }
        switch type {
        case .detailDisclosure, .infoLight, .infoDark: images[.normal] = UIImage(systemName: "info.circle")
        case .contactAdd: images[.normal] = UIImage(systemName: "plus.circle")
        case .close: images[.normal] = UIImage(systemName: "xmark.circle.fill")
        default: return
        }
        shown.isNameless = true
    }
    public convenience init(type: ButtonType = .system, primaryAction: UIAction?) { self.init(type: type); if let primaryAction { does(primaryAction) } }
    override func does(_ a: UIAction) { titles[.normal] = a.title; images[.normal] = a.image; super.does(a) }
    /// What it says in each of its states, for an archive
    func writes(_ c: NSCoder) {
        if look != nil { unready("a button with a configuration in an archive") }
        func put(_ k: String, _ all: [State: some NSObject]) { if !all.isEmpty { c.encode(Dictionary(uniqueKeysWithValues: all.map { (NSNumber(value: $0.key.rawValue), $0.value as NSObject) }) as NSDictionary, forKey: k) } }
        c.encode(buttonType.rawValue, forKey: "UIButtonType")
        put("UITitles", titles.mapValues { $0 as NSString }); put("UIAttributedTitles", words); put("UIImages", images); put("UIBackgroundImages", grounds); put("UITitleColors", colors); put("UITitleShadowColors", shades)
        c.encode(plainLabel.font, forKey: "UIFont")
    }
    func reads(_ c: NSCoder) {
        func got<V: NSObject>(_ k: String, _ d: V.Type) -> [State: V] { Dictionary(uniqueKeysWithValues: (c.decodeObject(forKey: k) as? [NSNumber: NSObject] ?? [:]).compactMap { n, v in (v as? V).map { (State(rawValue: n.uintValue), $0) } }) }
        if let t = ButtonType(rawValue: c.decodeInteger(forKey: "UIButtonType")) { takes(t) }
        titles = got("UITitles", NSString.self).mapValues { $0 as String }
        (words, images, grounds, colors, shades) = (got("UIAttributedTitles", NSAttributedString.self), got("UIImages", UIImage.self), got("UIBackgroundImages", UIImage.self), got("UITitleColors", UIColor.self), got("UITitleShadowColors", UIColor.self))
        if let f = c.decodeObject(forKey: "UIFont") as? UIFont { plainLabel.font = f }
        changed()
    }
    private func changed() { carry(); placed = nil; if let look { isStale = isStale || !isUpdating; look.changed(); setNeedsDisplay() }; setNeedsLayout(); invalidateIntrinsicContentSize() }
    // A button of an app's may say all of these in each of its layouts: what is so already asks for none.
    open func setTitle(_ t: String?, for s: State) { if titles[s] != t { titles[s] = t; changed() } }
    open func setAttributedTitle(_ t: NSAttributedString?, for s: State) { if words[s] != t { words[s] = t.map { $0.copy() as! NSAttributedString }; changed() } }
    open func setImage(_ i: UIImage?, for s: State) { if images[s] != i { images[s] = i; changed() } }
    open func setBackgroundImage(_ i: UIImage?, for s: State) { grounds[s] = i; setNeedsDisplay() }
    open func setTitleColor(_ c: UIColor?, for s: State) { if colors[s] != c { colors[s] = c; changed() } }
    open func title(for s: State) -> String? { titles[s] ?? titles[.normal] }
    open func attributedTitle(for s: State) -> NSAttributedString? { words[s] ?? words[.normal] }
    open func image(for s: State) -> UIImage? { images[s] ?? images[.normal] }
    open func titleColor(for s: State) -> UIColor? { colors[s] ?? colors[.normal] ?? (buttonType == .custom ? .white : tintColor) }
    open func backgroundImage(for s: State) -> UIImage? { grounds[s] ?? grounds[.normal] }
    open func setTitleShadowColor(_ c: UIColor?, for s: State) { if shades[s] != c { shades[s] = c; changed() } }
    open func titleShadowColor(for s: State) -> UIColor? { shades[s] ?? shades[.normal] }
    open func setPreferredSymbolConfiguration(_ c: UIImage.SymbolConfiguration?, forImageIn s: State) { if sizes[s] != c { sizes[s] = c; changed() } }
    open func preferredSymbolConfigurationForImage(in s: State) -> UIImage.SymbolConfiguration? { sizes[s] ?? sizes[.normal] }
    open var currentPreferredSymbolConfiguration: UIImage.SymbolConfiguration? { preferredSymbolConfigurationForImage(in: state) }
    open var currentAttributedTitle: NSAttributedString? { attributedTitle(for: state) }
    open var currentBackgroundImage: UIImage? { backgroundImage(for: state) }
    open var currentTitleShadowColor: UIColor? { titleShadowColor(for: state) }
    open var currentTitleColor: UIColor { colors[state] ?? (isEnabled || buttonType == .custom ? colors[.normal] : nil) ?? (buttonType == .custom ? .white : isEnabled ? tintColor : .tertiaryLabel) }
    open var currentTitle: String? { title(for: state) }
    open var currentImage: UIImage? { image(for: state) }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (look?.said.title ?? currentTitle ?? attributedTitle(for: state)?.string ?? (buttonType.says.map { String(system: $0) } ?? currentImage?.accessibilityLabel ?? currentImage?.named?.name), look?.said.subtitle, ((isSelected ? [.button, .selected] : .button) as UIAccessibilityTraits).union(isEnabled ? [] : .notEnabled)) }

    open override var isEnabled: Bool { didSet { changed() } }
    open override var isHighlighted: Bool { didSet { if isHighlighted != oldValue { changed() } } }
    open override var isSelected: Bool { didSet { changed() } }
    /// How much of its looks the system's button keeps while it is pressed
    private var pale: CGFloat { isHighlighted && buttonType != .custom ? traitCollection.userInterfaceStyle == .dark ? 0.4 : 0.2 : 1 }
    /// Measured: the picture of any other is darker then, and half there while it is off.
    private var shade: CGFloat? { buttonType == .custom && isHighlighted && adjustsImageWhenHighlighted ? 0.533 : nil }
    private var fades: Bool { buttonType == .custom && !isEnabled && adjustsImageWhenDisabled }
    /// What the system's button has under its words while it is chosen: they are as what lies behind it then.
    private var isPicked: Bool { isSelected && buttonType == .system }
    /// Brings the label and the picture to what this state says.
    private func dress() {
        let titleLabel = label, imageView = shown
        let system = buttonType != .custom
        if let a = attributedTitle(for: state) { titleLabel.attributedText = a } else { titleLabel.text = currentTitle }
        titleLabel.textColor = isPicked && colors[state] == nil ? .systemBackground : currentTitleColor
        titleLabel.shadowColor = currentTitleShadowColor
        titleLabel.alpha = isPicked ? 1 : pale
        // The system's button prefers a symbol large, unless the app prefers something: what that leaves out is as usual.
        let wish = system ? currentPreferredSymbolConfiguration?.inOneWay ?? UIImage.SymbolConfiguration(scale: .large) : currentPreferredSymbolConfiguration
        imageView.image = currentImage.map { i in
            var i = system ? i.seen(traitCollection) : i
            if system, i.renderingMode == .automatic { i = i.withRenderingMode(.alwaysTemplate) }
            return wish.map { i.shown(by: $0) } ?? i
        }
        if adjustsImageSizeForAccessibilityContentSizeCategory { imageView.image = imageView.image?.grown(traitCollection) }
        imageView.tintColor = isPicked ? .systemBackground : system && !isEnabled ? .tertiaryLabel : tintColor
        imageView.alpha = isPicked ? 1 : fades ? 0.5 : pale
        imageView.shade = shade
        func put(_ v: UIView, _ shown: Bool) { if shown, v.superview == nil { v.isUserInteractionEnabled = false; addSubview(v) } else if !shown, v.superview != nil { v.removeFromSuperview() } }
        put(titleLabel, !(titleLabel.text ?? "").isEmpty)
        put(imageView, imageView.image != nil)
    }
    private func px(_ v: CGFloat) -> CGFloat { let px = traitCollection.displayScale > 0 ? traitCollection.displayScale : Phone.current.scale; return (v * px - 0.001).rounded(.up) / px }
    /// A title takes whole points: all of its lines, or what it is cut to where there is less room.
    private func title(_ room: CGFloat? = nil) -> CGSize {
        let l = label
        guard l.superview != nil else { return .zero }
        func whole(_ s: CGSize) -> CGSize { CGSize(width: (s.width - 0.001).rounded(.up), height: (s.height - 0.001).rounded(.up)) }
        let all = whole(l.numberOfLines == 1 && l.text?.contains("\n") == true && room == nil ? l.textRect(forBounds: CGRect(x: 0, y: 0, width: CGFloat.infinity, height: .infinity), limitedToNumberOfLines: 0).size : l.intrinsicContentSize)
        guard let room, all.width > room else { return all }
        if l.adjustsFontSizeToFitWidth, room > 0 { return l.shrunk(CGSize(width: room, height: max(1, bounds.height))) }
        let cut = l.numberOfLines == 1 ? CGSize(width: l.cut(to: room), height: all.height) : whole(l.sizeThatFits(CGSize(width: room, height: 0)))
        return CGSize(width: max(0, min(room, cut.width.rounded(.up))), height: cut.height)
    }
    /// Measured: for words with looks of their own a button is as high as their lines are, to the next px, though its label has whole points.
    private var linesHigh: CGFloat? {
        guard let a = attributedTitle(for: state), a.length > 0 else { return nil }
        let px = max(1, traitCollection.displayScale), all = CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        return (a.boundingRect(with: all, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).height * px).rounded() / px
    }
    private var picture: CGSize { shown.superview == nil ? .zero : shown.image!.size }
    open func backgroundRect(forBounds b: CGRect) -> CGRect { b }
    /// Words alone have some room over them and under them that nobody asked for.
    open func contentRect(forBounds b: CGRect) -> CGRect {
        dress()
        return contentEdgeInsets == .zero && shown.superview == nil && label.superview != nil ? b.insetBy(dx: 0, dy: min(6, b.height / 2)) : b.inset(by: contentEdgeInsets)
    }
    /// The picture comes before the title, each pushed by insets of its own: together they are in the middle of the room that each of them has.
    open func imageRect(forContentRect c: CGRect) -> CGRect { spots(c).image }
    open func titleRect(forContentRect c: CGRect) -> CGRect { spots(c).title }
    private func spots(_ c: CGRect) -> (image: CGRect, title: CGRect) {
        dress()
        let px = traitCollection.displayScale > 0 ? traitCollection.displayScale : Phone.current.scale, turned = effectiveUserInterfaceLayoutDirection == .rightToLeft, h = effectiveContentHorizontalAlignment, v = contentVerticalAlignment
        let ir = c.inset(by: imageEdgeInsets), tr = c.inset(by: titleEdgeInsets), i = CGSize(width: max(0, min(picture.width, ir.width)), height: max(0, min(picture.height, ir.height))), t = title(max(0, tr.width - min(picture.width, max(0, c.width))))
        // Measured: half a pixel goes up for the words, and down for the picture.
        func snap(_ x: CGFloat, _ up: Bool) -> CGFloat { (up ? (x * px).rounded(.toNearestOrAwayFromZero) : ((x * px) - 0.5 - 1e-6).rounded(.up)) / px }
        func spot(_ r: CGRect, _ s: CGSize, _ before: CGFloat, _ after: CGFloat, _ up: Bool) -> CGRect {
            var w = s.width, x: CGFloat
            let (before, after) = turned ? (after, before) : (before, after), all = before + w + after, free = max(0, r.width - all)
            switch h {
            case .left: x = before
            case .right: x = free + before
            case .fill: let k = all > 0 ? max(0, r.width) / all : 1; (x, w) = (before * k, w * k)
            default: x = free / 2 + before
            }
            let high = v == .fill ? max(0, r.height) : s.height, y = v == .top || v == .fill ? 0 : v == .bottom ? r.height - high : (r.height - high) / 2
            return CGRect(x: r.minX + snap(x, up), y: r.minY + snap(y, up), width: w, height: high)
        }
        return (spot(ir, i, 0, t.width, false), label.superview == nil ? .zero : spot(tr, t, i.width, 0, true))
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        update()
        if let look { return look.lay() }
        place()
    }
    open override var intrinsicContentSize: CGSize {
        update()
        if let look { return look.places(nil).size }
        dress()
        // Words alone have some room over them and under them, beside a picture they have none, nor over one.
        let i = picture, t = title(), e = contentEdgeInsets, font = label.font!, line = t.height > 0 ? linesHigh ?? t.height : font.lineHeight.rounded(.up), ground = currentBackgroundImage?.size ?? .zero
        var s = CGSize(width: i.width + t.width, height: line)
        if i.width > 0 {
            // A symbol stands on the line that the words stand on, whether there are any or not.
            if let low = shown.image!.baselineOffsetFromBottom { let px = max(1, traitCollection.displayScale); s.height = ((max(font.ascender, i.height - low) + max(line - font.ascender, low)) * px).rounded() / px } else { s.height = max(i.height, line) }
        } else { if e == .zero, ground == .zero { s.height += 12 }; if ground == .zero { s.width = max(30, s.width) } }
        return CGSize(width: max(ground.width, s.width + e.left + e.right), height: max(ground.height, s.height + e.top + e.bottom))
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { update(); return look?.places(nil, wide: size.width > 0 ? size.width : .infinity).size ?? intrinsicContentSize }
    open override func tintColorDidChange() { super.tintColorDidChange(); changed() }
    override var hasLine: Bool { true }
    override func line(last: Bool, wide: CGFloat?) -> (part: CGFloat, more: CGFloat) { label.font.middle(traitCollection.displayScale) }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { if let look { return look.paint(into: list) }; ground(into: list) }
    private func ground(into list: DisplayList) {
        if let i = currentBackgroundImage {
            let much = fades ? 0.5 : pale
            if let shade { list.layer(filters: [.colors(Looks.darker(shade))]) }
            seen { i.write(into: list, in: backgroundRect(forBounds: bounds), opacity: much) }
            if shade != nil { list.restore() }
        }
        // Around the words, or the picture if there are none
        guard isPicked, currentBackgroundImage == nil || isHighlighted else { return }
        let r = label.superview != nil ? label.frame.insetBy(dx: -14 / 3, dy: 0) : shown.superview != nil ? shown.frame.insetBy(dx: -5, dy: -13 / 3) : .null
        if !r.isNull { list.fill(.rounded(CGRect(x: r.minX, y: r.minY - 11 / 3, width: r.width, height: r.height + 25 / 3), 4, smooth: true), .color(tintColor.resolvedColor(with: traitCollection).cgColor.copy(alpha: isHighlighted ? 0.8 : 1)!)) }
    }
}
@MainActor @preconcurrency open class UIRefreshControl: UIControl {
    public private(set) var isRefreshing = false
    open var attributedTitle: NSAttributedString?
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { isRefreshing ? (String(system: "Refreshing content"), nil, []) : nil }
    /// The room that it takes at the top, and how far somebody pulls before it begins.
    static let room: CGFloat = 60, far: CGFloat = 172
    private var scroll: UIScrollView? { superview as? UIScrollView }
    /// Since when it turns, and since when it goes.
    private var began: CFTimeInterval?, gone: CFTimeInterval?
    open func beginRefreshing() { guard !isRefreshing else { return }; isRefreshing = true; (began, gone) = (Frame.time, nil); scroll?.setNeedsLayout() }
    open func endRefreshing() {
        guard isRefreshing else { return }
        isRefreshing = false
        gone = Frame.time
        guard let scroll else { return }
        scroll.setNeedsLayout()
        let top = -scroll.adjustedContentInset.top
        if !scroll.isTracking, scroll.contentOffset.y < top { scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: top), animated: true) }
    }
    /// Its eight petals come one by one as the content is pulled away from it. Then it turns, and they become one that goes around
    /// with the others fading behind it.
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let scroll else { return }
        var shares = [CGFloat](repeating: 0, count: 8), turn: CGFloat = 0, size: CGFloat = 1
        if let began, isRefreshing || gone != nil {
            let t = Frame.time - began, step = Int((t * 8).rounded(.down)), late = CGFloat(min(1, max(0, t - 0.1))), left = gone.map { CGFloat(max(0, 1 - pow((Frame.time - $0) / 0.17, 2))) } ?? 1
            guard left > 0 else { self.began = nil; return }
            let trail: [CGFloat] = [1, 0.14, 0.27, 0.41, 0.53, 0.65, 0.77, 0.88]
            for i in 0..<8 { shares[(i + step) % 8] = (1 + (trail[i] - 1) * late) * left }
            (turn, size) = (CGFloat(t) * .pi / 4 / 0.33, (0.35 + 0.65 * left) * (1 + 0.24 * CGFloat(max(0, 1 - t / 0.05))))
            Frame.moves = true
        } else {
            let pulled = bounds.height > 0 ? -scroll.adjustedContentInset.top - scroll.contentOffset.y : 0, x = max(0, min(1, (pulled - 11) / (Self.far - 11))), all = x * x * (3 - 2 * x)
            guard all > 0 else { return }
            for i in 0..<8 { shares[i] = all * max(0, 1 - CGFloat(i) * (1 - all)) }
        }
        let dark = traitCollection.userInterfaceStyle == .dark, ink = tint?.resolvedColor(with: traitCollection).cgColor ?? (dark ? CGColor(red: 0.837, green: 0.837, blue: 0.915, alpha: 0.6) : CGColor(red: 0.089, green: 0.089, blue: 0.102, alpha: 0.615))
        for (i, k) in shares.enumerated() where k > 0.004 {
            let a = CGFloat(i) * .pi / 4 - .pi / 2 + turn, p = CGMutablePath(), c = CGPoint(x: bounds.midX, y: bounds.midY)
            p.move(to: CGPoint(x: c.x + cos(a) * 7 * size, y: c.y + sin(a) * 7 * size))
            p.addLine(to: CGPoint(x: c.x + cos(a) * 13.17 * size, y: c.y + sin(a) * 13.17 * size))
            list.stroke(.path(p), .color(ink.copy(alpha: ink.alpha * k)!), ListLine(3.667 * size, cap: .round))
        }
    }
    private var tint: UIColor?
    open override var tintColor: UIColor! { get { super.tintColor } set { super.tintColor = newValue; tint = newValue } }
    /// Pulled far enough.
    func pulled() { beginRefreshing(); sendActions(for: .valueChanged) }
    /// At the top of what shows, over whatever is pulled down from it.
    func place(in v: UIScrollView, top: CGFloat) { let r = CGRect(x: v.bounds.minX, y: v.bounds.minY + top, width: v.bounds.width, height: Self.room); if frame != r { frame = r } }
}
@MainActor @preconcurrency open class UISwitch: UIControl {
    public override init(frame: CGRect) { super.init(frame: CGRect(origin: frame.origin, size: Looks.switchSize)) }
    /// It is as large as it is, whatever it is told.
    open override var frame: CGRect { get { super.frame } set { super.frame = CGRect(origin: newValue.origin, size: Looks.switchSize) } }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    open var isOn = false { didSet { if oldValue != isOn { swing = nil }; setNeedsDisplay() } }
    private var swing: Swing?
    open var onTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var thumbTintColor: UIColor? { didSet { setNeedsDisplay() } }
    @_foreign("UISwitchStyle") public nonisolated enum Style: Int, Sendable { case automatic, checkbox, sliding }
    open var preferredStyle = Style.automatic
    open var style: Style { .sliding }
    /// What only a checkbox shows, and pictures that no switch has shown since iOS 7
    open var title: String?, onImage: UIImage?, offImage: UIImage?
    open func setOn(_ on: Bool, animated: Bool) { guard on != isOn else { return }; isOn = on; if animated, window != nil, UIView.areAnimationsEnabled { swing = .toggle } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (sequence(first: self as UIView, next: \.superview).lazy.compactMap { ($0 as? UITableViewCell)?.title }.first, isOn ? "1" : "0", [.button, .toggleButton]) }
    /// It is always as large as it is.
    open override var intrinsicContentSize: CGSize { CGSize(width: 61, height: 28) }
    open override var alignmentRectInsets: UIEdgeInsets { UIEdgeInsets(top: 0, left: 0, bottom: 0, right: Looks.switchSize.width - 61) }
    override var usualHug: UILayoutPriority { .defaultHigh }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { Looks.switchSize }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let turned = effectiveUserInterfaceLayoutDirection == .rightToLeft
        if turned { list.save(); list.mirror(in: CGRect(origin: bounds.origin, size: Looks.switchSize)) }
        Looks.toggle(into: list, at: bounds.origin, on: isOn, swing, enabled: isEnabled, tint: onTintColor?.resolvedColor(with: traitCollection).cgColor, thumb: thumbTintColor?.resolvedColor(with: traitCollection).cgColor, traitCollection)
        if turned { list.restore() }
    }
}
@MainActor @preconcurrency open class UIActivityIndicatorView: UIView {
    @_foreign public nonisolated enum Style: Int, Sendable { case whiteLarge, white, gray, medium = 100, large }
    open var style = Style.medium { didSet { invalidateIntrinsicContentSize() } }
    open var hidesWhenStopped = true
    /// None is the usual one.
    open var color: UIColor! = .secondaryLabel { didSet { if color == nil { color = .secondaryLabel }; setNeedsDisplay() } }
    public private(set) var isAnimating = false
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (isAnimating ? String(system: "In progress") : String(system: "Progress halted"), isAnimating ? "1" : "0", []) }
    public init(style: Style) {
        self.style = style
        super.init(frame: .zero)
        // The old ones are a size and a colour.
        switch style { case .white, .whiteLarge: color = .white; case .gray: color = .gray; default: break }
    }
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init(coder: NSCoder) { super.init(coder: coder)!; coder.nib?.read(self) }
    open override var intrinsicContentSize: CGSize { let s: CGFloat = side ?? (isLarge ? 37 : 20); return CGSize(width: s, height: s) }
    /// How large it is where that isn't for its style to say, which goes on saying what its strokes are like
    var side: CGFloat? { didSet { if side != oldValue { invalidateIntrinsicContentSize(); setNeedsDisplay() } } }
    private var isLarge: Bool { style == .large || style == .whiteLarge }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let s = intrinsicContentSize
        if isAnimating || !hidesWhenStopped { Looks.spinner(into: list, in: CGRect(x: bounds.midX - s.width / 2, y: bounds.midY - s.height / 2, width: s.width, height: s.height), color.resolvedColor(with: traitCollection).cgColor, large: isLarge) }
    }
    open func startAnimating() { isAnimating = true; isHidden = false }
    open func stopAnimating() { isAnimating = false; isHidden = hidesWhenStopped }
}
public typealias UIButtonPointerStyleProvider = (_ button: UIButton, _ proposedEffect: UIPointerEffect, _ proposedShape: UIPointerShape) -> UIPointerStyle?
