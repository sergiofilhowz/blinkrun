import CoreGraphics

// A button that says what it is like with a value: `UIButton.Configuration`. Where its picture, its title and the words under that
// are, and what each look of the system has for a ground in each state. Measured on Apple's simulator (iOS 27.2).

@_foreign public nonisolated struct UIConfigurationTextAttributesTransformer: @unchecked Sendable {
    public let transform: (AttributeContainer) -> AttributeContainer
    public init(_ t: @escaping (AttributeContainer) -> AttributeContainer) { transform = t }
    public func callAsFunction(_ c: AttributeContainer) -> AttributeContainer { transform(c) }
}

extension UIButton {
    @_foreign public nonisolated enum Role: Int, Sendable { case normal, primary, cancel, destructive }
    public typealias ConfigurationUpdateHandler = (UIButton) -> Void

    public struct Configuration: @preconcurrency Hashable {
        public nonisolated enum Size: Hashable, Sendable { case medium, small, mini, large }
        public nonisolated enum TitleAlignment: Hashable, Sendable { case automatic, leading, center, trailing }
        public nonisolated enum CornerStyle: Hashable, Sendable { case fixed, dynamic, small, medium, large, capsule }
        public nonisolated enum MacIdiomStyle: Hashable, Sendable { case automatic, bordered, borderless, borderlessTinted }
        public nonisolated enum Indicator: Hashable, Sendable { case automatic, none, popup }
        enum Look { case plain, gray, tinted, filled, glass, loudGlass, clearGlass, loudClearGlass; var isGlass: Bool { switch self { case .glass, .loudGlass, .clearGlass, .loudClearGlass: true; default: false } }; var isLoud: Bool { self == .filled || self == .loudGlass || self == .loudClearGlass } }

        // What it says
        private var words: String?, rich: AttributedString?, more: String?, richMore: AttributedString?
        public var title: String? { get { words } set { (words, rich) = (newValue, nil) } }
        public var attributedTitle: AttributedString? { get { rich ?? words.map { AttributedString($0) } } set { (words, rich) = (newValue.map { String($0.characters) }, newValue) } }
        public var subtitle: String? { get { more } set { (more, richMore) = (newValue, nil) } }
        public var attributedSubtitle: AttributedString? { get { richMore ?? more.map { AttributedString($0) } } set { (more, richMore) = (newValue.map { String($0.characters) }, newValue) } }
        public var titleTextAttributesTransformer: UIConfigurationTextAttributesTransformer?, subtitleTextAttributesTransformer: UIConfigurationTextAttributesTransformer?
        public var titleLineBreakMode = NSLineBreakMode.byWordWrapping, subtitleLineBreakMode = NSLineBreakMode.byWordWrapping
        /// How one symbol becomes the next
        public var symbolContentTransition: UISymbolContentTransition?
        /// As much room as the picture has at the least, along the way from it to the words: several buttons have theirs in one line.
        public var imageReservation: CGFloat = 0
        public var image: UIImage?, preferredSymbolConfigurationForImage: UIImage.SymbolConfiguration?, imageColorTransformer: UIConfigurationColorTransformer?
        public var showsActivityIndicator = false, activityIndicatorColorTransformer: UIConfigurationColorTransformer?
        public var indicator = Indicator.automatic, indicatorColorTransformer: UIConfigurationColorTransformer?

        // Where
        public var imagePlacement = NSDirectionalRectEdge.leading, imagePadding: CGFloat = 0, titlePadding: CGFloat = 1, titleAlignment = TitleAlignment.automatic
        private var ownRoom: NSDirectionalEdgeInsets?
        public var contentInsets: NSDirectionalEdgeInsets { get { ownRoom ?? usualRoom } set { ownRoom = newValue } }
        public mutating func setDefaultContentInsets() { ownRoom = nil }
        var usualRoom: NSDirectionalEdgeInsets { switch buttonSize { case .mini, .small: NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10); case .medium: NSDirectionalEdgeInsets(top: 7, leading: 12, bottom: 7, trailing: 12); case .large: NSDirectionalEdgeInsets(top: 15, leading: 20, bottom: 15, trailing: 20) } }

        // How it looks
        public var background: UIBackgroundConfiguration = { var b = UIBackgroundConfiguration.clear(); (b.strokeColor, b.strokeWidth) = (.clear, 1); return b }()
        public var cornerStyle = CornerStyle.dynamic { didSet { round(usualCorner(oldValue, buttonSize)) } }
        public var buttonSize = Size.medium { didSet { round(usualCorner(cornerStyle, oldValue)) } }
        public var macIdiomStyle = MacIdiomStyle.automatic
        /// How round it is when nobody says: what goes by the size of the words is rounder.
        func usualCorner(_ s: CornerStyle, _ z: Size) -> CGFloat { switch z { case .mini, .small: 14; case .medium: s == .dynamic ? 17 : 5.95; case .large: s == .dynamic ? 25 : 8.75 } }
        private mutating func round(_ old: CGFloat) { if background.cornerRadius == old { background.cornerRadius = usualCorner(cornerStyle, buttonSize) } }
        /// What its words have in this state
        var ink: UIColor?
        public var baseForegroundColor: UIColor?, baseBackgroundColor: UIColor?, automaticallyUpdateForSelection = true
        let look: Look
        private init(_ l: Look) { look = l; background.cornerRadius = 17; if l.isGlass { cornerStyle = .capsule } }
        public static func plain() -> Self { Self(.plain) }
        public static func gray() -> Self { Self(.gray) }
        public static func tinted() -> Self { Self(.tinted) }
        public static func filled() -> Self { Self(.filled) }
        public static func borderless() -> Self { Self(.plain) }
        public static func bordered() -> Self { Self(.gray) }
        public static func borderedTinted() -> Self { Self(.tinted) }
        public static func borderedProminent() -> Self { Self(.filled) }
        public static func glass() -> Self { Self(.glass) }
        public static func prominentGlass() -> Self { Self(.loudGlass) }
        public static func clearGlass() -> Self { Self(.clearGlass) }
        public static func prominentClearGlass() -> Self { Self(.loudClearGlass) }

        /// Nothing would look otherwise with that one. Of what an app's own functions make of it nobody knows.
        func looks(like b: Self) -> Bool {
            self == b && titleLineBreakMode == b.titleLineBreakMode && subtitleLineBreakMode == b.subtitleLineBreakMode && preferredSymbolConfigurationForImage == b.preferredSymbolConfigurationForImage && showsActivityIndicator == b.showsActivityIndicator && indicator == b.indicator && macIdiomStyle == b.macIdiomStyle
                && ![self, b].contains { $0.titleTextAttributesTransformer != nil || $0.subtitleTextAttributesTransformer != nil || $0.imageColorTransformer != nil || $0.activityIndicatorColorTransformer != nil || $0.indicatorColorTransformer != nil }
        }
        public static func == (a: Self, b: Self) -> Bool {
            a.look == b.look && a.attributedTitle == b.attributedTitle && a.attributedSubtitle == b.attributedSubtitle && a.image === b.image && a.background == b.background && a.cornerStyle == b.cornerStyle && a.buttonSize == b.buttonSize && a.contentInsets == b.contentInsets
                && a.imagePlacement == b.imagePlacement && a.imagePadding == b.imagePadding && a.imageReservation == b.imageReservation && a.symbolContentTransition === b.symbolContentTransition && a.titlePadding == b.titlePadding && a.titleAlignment == b.titleAlignment && a.baseForegroundColor == b.baseForegroundColor && a.baseBackgroundColor == b.baseBackgroundColor
                && a.showsActivityIndicator == b.showsActivityIndicator && a.indicator == b.indicator && a.titleLineBreakMode == b.titleLineBreakMode && a.preferredSymbolConfigurationForImage === b.preferredSymbolConfigurationForImage && a.automaticallyUpdateForSelection == b.automaticallyUpdateForSelection
        }
        public func hash(into h: inout Hasher) { h.combine(words); h.combine(more); h.combine(buttonSize) }
    }
}

// MARK: What it looks like in each state

extension UIButton.Configuration {
    /// The same with the colours that it has in this state.
    public func updated(for b: UIButton) -> Self { b.automaticallyUpdatesConfiguration ? with(b.tintColor ?? .tintColor, off: !b.isEnabled, grey: b.tintAdjustmentMode == .dimmed, down: b.isHighlighted, on: b.isSelected && automaticallyUpdateForSelection) : self }
    /// `grey`: an alert or the like is over it. What lies on the tint is then as if it were off.
    func with(_ tint: UIColor, off: Bool = false, grey: Bool = false, down: Bool = false, on: Bool = false) -> Self {
        var c = self
        // One that is chosen is as the one that says more.
        let now: Look = on ? look == .plain || look == .gray ? .tinted : look == .tinted ? .filled : look == .glass ? .loudGlass : look == .clearGlass ? .loudClearGlass : look : look
        let base = baseBackgroundColor ?? tint, off = off || grey && baseBackgroundColor == nil && (now == .filled || now == .tinted)
        var front: UIColor, ground: UIColor?
        // Pressed, both are clearer in the light, and in the dark most are nearer to white.
        typealias Press = (UIColor, Bool) -> UIColor
        func clearer(_ k: CGFloat) -> Press { { c, _ in c.withAlphaComponent(c.cgColor.alpha * k) } }
        func lighter(_ k: CGFloat) -> Press { { c, dark in dark ? c.whiter(k) : c.withAlphaComponent(c.cgColor.alpha * 0.75) } }
        var press = (lighter(0.2), lighter(0.2))
        switch now {
        case .filled, .loudGlass, .loudClearGlass: (front, ground, press.0) = (baseForegroundColor ?? .white, base, clearer(0.75))
        case .tinted:
            (front, ground) = (baseForegroundColor ?? tint, UIColor { base.resolvedColor(with: $0).withAlphaComponent($0.userInterfaceStyle == .dark ? 0.25 : 0.18) })
            press = (lighter(0.1), { c, dark in c.withAlphaComponent(c.cgColor.alpha * (dark ? 0.7 : 0.65)) })
        case .gray:
            (front, ground) = (baseForegroundColor ?? .label, baseBackgroundColor ?? .secondarySystemFill)
            if baseBackgroundColor == nil { press.1 = { c, dark in c.withAlphaComponent(c.cgColor.alpha * (dark ? 1.275 : 0.75)) } }
        case .glass, .clearGlass: front = baseForegroundColor ?? .label
        case .plain: front = baseForegroundColor ?? tint
        }
        func pressed(_ c: UIColor, _ how: @escaping Press) -> UIColor { UIColor { how(c.resolvedColor(with: $0), $0.userInterfaceStyle == .dark) } }
        // The glass itself says that it is pressed.
        if look.isGlass, on, down, baseForegroundColor == nil, !look.isLoud { front = .label }
        c.ink = off ? .tertiaryLabel : down && !(look.isGlass && look.isLoud) ? pressed(front, press.0) : front
        if c.background.backgroundColor == .clear {
            c.background.backgroundColor = off ? now == .plain || now.isGlass ? .clear : .tertiarySystemFill : down && !now.isGlass ? ground.map { pressed($0, press.1) } ?? .clear : ground ?? .clear
        }
        return c
    }
    var hasGround: Bool { look != .plain }
    /// How round it is in this room.
    func corner(_ s: CGSize) -> CGFloat {
        switch cornerStyle {
        case .capsule: min(s.width, s.height) / 2
        case .fixed: background.cornerRadius
        case .dynamic: min(UIFontMetrics.default.scaledValue(for: background.cornerRadius), min(s.width, s.height) / 2)
        case .small: 10
        case .medium: 14
        case .large: 20
        }
    }
    /// As large as the text around it. In several lines its words stand closer than those of a label.
    private func font(_ s: UIFont.TextStyle, _ t: UITraitCollection) -> UIFont { let c = t.preferredContentSizeCategory; return UIFont.systemFont(ofSize: s.points(c)).leaded(s, c).spread(-2) }
    func titleFont(_ t: UITraitCollection) -> UIFont { font(buttonSize == .mini || buttonSize == .small ? .subheadline : .body, t) }
    func moreFont(_ t: UITraitCollection) -> UIFont { font(buttonSize == .mini || buttonSize == .small ? .caption1 : .footnote, t) }
    /// With the accessibility sizes there is more at its ends, unless an app says how much.
    func room(_ t: UITraitCollection) -> NSDirectionalEdgeInsets {
        if let ownRoom { return ownRoom }
        var e = usualRoom
        let more = CGFloat(max(0, t.preferredContentSizeCategory.place - 6)) * 2
        (e.leading, e.trailing) = (e.leading + more, e.trailing + more)
        return e
    }
}

// MARK: Where its parts are

/// What a button has on while a configuration says what it is like.
@MainActor final class ButtonLook {
    private unowned let button: UIButton
    var said: UIButton.Configuration { didSet { changed() } }
    /// With what this state makes of it
    private var now: UIButton.Configuration?
    var seen: UIButton.Configuration { if let now { return now }; let c = button.automaticallyUpdatesConfiguration ? said.updated(for: button) : said.with(button.tintColor ?? .tintColor, grey: button.tintAdjustmentMode == .dimmed); now = c; return c }
    let words = UILabel(), more = UILabel(), picture = UIImageView(), mark = UIImageView()
    private var spinner: UIActivityIndicatorView?
    init(_ b: UIButton, _ c: UIButton.Configuration) { (button, said) = (b, c); for v in [words, more, picture, mark] as [UIView] { v.isUserInteractionEnabled = false } }

    func changed() { (now, isDressed) = (nil, false) }
    /// Whether the labels say what is said now
    private(set) var isDressed = false
    private func put(_ v: UIView, _ on: Bool) { if on, v.superview == nil { button.addSubview(v) } else if !on, v.superview != nil { v.removeFromSuperview() } }
    func gone() { for v in [words, more, picture, mark, spinner].compactMap({ $0 as UIView? }) { v.removeFromSuperview() } }
    private func say(_ l: UILabel, _ t: AttributedString?, _ font: UIFont, _ c: UIColor, _ turn: UIConfigurationTextAttributesTransformer?, _ how: NSLineBreakMode) {
        var t = t
        if t?.characters.isEmpty == true { t = nil }
        l.font = font
        l.textColor = c
        if let t {
            l.lineBreakMode = how
            l.numberOfLines = how == .byWordWrapping || how == .byCharWrapping ? 0 : 1
            let rich = NSMutableAttributedString(t), all = NSRange(location: 0, length: rich.length)
            var usual = AttributeContainer([.font: font, .foregroundColor: c])
            if let turn { usual = turn(usual) }
            let base = [NSAttributedString.Key: Any](usual)
            rich.enumerateAttributes(in: all) { a, r, _ in for (k, v) in base where a[k] == nil { rich.addAttribute(k, value: v, range: r) } }
            l.attributedText = rich
        } else { l.text = nil }
        put(l, t != nil)
    }
    /// Brings the labels and the picture to what is said.
    func dress() {
        isDressed = true
        let c = seen, ink = c.ink ?? .label, traits = button.traitCollection, big = c.titleFont(traits)
        say(words, c.attributedTitle ?? button.title(for: button.state).map { AttributedString($0) }, big, ink, c.titleTextAttributesTransformer, c.titleLineBreakMode)
        say(more, c.attributedSubtitle, c.moreFont(traits), ink, c.subtitleTextAttributesTransformer, c.subtitleLineBreakMode)
        let i = c.showsActivityIndicator ? nil : c.image ?? button.image(for: button.state)
        let next = i.map { i -> UIImage in
            guard i.symbolName != nil else { return i }
            let t = i.renderingMode == .automatic ? i.withRenderingMode(.alwaysTemplate) : i
            return t.shown(by: UIImage.SymbolConfiguration(pointSize: big.pointSize, scale: .large).applying(c.preferredSymbolConfigurationForImage))
        }
        if let t = c.symbolContentTransition, let next, next.symbolName != nil, let was = picture.image?.symbolName, was != next.symbolName, picture.window != nil { t.go(picture, next) } else if picture.image !== next { picture.image = next }
        picture.tintColor = c.imageColorTransformer?(ink) ?? ink
        put(picture, i != nil)
        if c.showsActivityIndicator {
            if spinner == nil { spinner = UIActivityIndicatorView(style: .medium); spinner!.isUserInteractionEnabled = false }
            spinner!.color = c.activityIndicatorColorTransformer?(ink) ?? ink
            if !spinner!.isAnimating { spinner!.startAnimating() }
            put(spinner!, true)
        } else if let s = spinner { s.removeFromSuperview(); spinner = nil }
        let pops = c.indicator == .popup || c.indicator == .automatic && button.showsMenuAsPrimaryAction && button.changesSelectionAsPrimaryAction
        if pops { let l = Symbol.Look(size: traits.preferredContentSizeCategory == .large ? 13 : UIFont.TextStyle.body.points(traits.preferredContentSizeCategory) * 13 / 17, weight: 0.23); if mark.image?.symbolLook != l { mark.image = UIImage(systemName: "chevron.up.chevron.down")?.with(look: l).withRenderingMode(.alwaysTemplate) } }
        mark.tintColor = c.indicatorColorTransformer?(ink) ?? ink
        put(mark, pops)
    }
    /// What the picture is lined up by: a symbol stands over and under the line of the words that it goes with.
    private var around: UIEdgeInsets { picture.image.flatMap { i in i.symbolName.map { Symbol($0).insets(i.symbolLook) } } ?? .zero }

    struct Places { var size = CGSize.zero, picture = CGRect.zero, words = CGRect.zero, more = CGRect.zero, mark = CGRect.zero }
    /// Where each part is in a room, or in as much as it needs.
    func places(_ room: CGSize?, wide most: CGFloat = .infinity) -> Places {
        dress()
        let c = seen, px = max(1, button.traitCollection.displayScale)
        var p = Places(), e = c.room(button.traitCollection)
        let edge = c.imagePlacement, beside = !edge.contains(.top) && !edge.contains(.bottom), has = picture.superview != nil || spinner != nil
        let a = around, line = (c.titleFont(button.traitCollection).lineHeight * px).rounded(.up) / px, full = spinner != nil ? CGSize(width: line, height: line) : has ? picture.image!.size : .zero, own = CGSize(width: full.width, height: full.height - a.top - a.bottom)
        let least = has && c.imageReservation > 0 ? picture.image?.symbolName == nil ? c.imageReservation : UIFontMetrics.default.scaledValue(for: c.imageReservation, compatibleWith: button.traitCollection) : 0
        let part = beside ? CGSize(width: max(own.width, least), height: own.height) : CGSize(width: own.width, height: max(own.height, least))
        let sign = mark.superview == nil ? CGSize.zero : mark.image!.size, signRoom = sign == .zero ? 0 : sign.width + 4
        let limit = (room?.width ?? most) - e.leading - e.trailing - signRoom, gap = has && (words.superview != nil || more.superview != nil) ? c.imagePadding : 0
        let left = beside ? limit - part.width - gap : limit
        func size(_ l: UILabel) -> CGSize { guard l.superview != nil else { return .zero }; let s = l.sizeThatFits(CGSize(width: left > 0 ? left : 0, height: 0)); return left > 0 ? CGSize(width: min(s.width, left), height: s.height) : s }
        let t = size(words), m = size(more), between = t.height > 0 && m.height > 0 ? c.titlePadding : 0
        let text = CGSize(width: max(t.width, m.width), height: t.height + between + m.height)
        let inner = beside ? CGSize(width: part.width + gap + text.width, height: max(part.height, text.height)) : CGSize(width: max(part.width, text.width), height: part.height + gap + text.height)
        // A tall symbol doesn't stand out of it over the line that it goes with.
        if beside, has { e.top = max(e.top, a.top - (inner.height - own.height) / 2) }
        // A capsule with nothing but a picture in it is round: about a symbol as high as its line, unless that is wider, and about other pictures as large as they and their insets want.
        if c.cornerStyle == .capsule, has, text == .zero, signRoom == 0 {
            let high = inner.height + e.top + e.bottom, isSymbol = spinner == nil && picture.image?.symbolName != nil, side = isSymbol ? max(high, inner.width) : max(high, inner.width + e.leading + e.trailing)
            (e.leading, e.trailing) = ((side - inner.width) / 2, (side - inner.width) / 2)
            if !isSymbol { e.top += (side - high) / 2; e.bottom += (side - high) / 2 }
        }
        p.size = CGSize(width: inner.width + signRoom + e.leading + e.trailing, height: inner.height + e.top + e.bottom)
        let all = room ?? p.size
        let flip = button.effectiveUserInterfaceLayoutDirection == .rightToLeft
        // The whole lies in the room as the control says.
        var x = e.leading, y = e.top, free = all.width - p.size.width
        let down = all.height - p.size.height
        switch button.contentHorizontalAlignment { case .center: x += free / 2; case .right: x += flip ? 0 : free; case .left: x += flip ? free : 0; case .trailing: x += free; default: break }
        switch button.contentVerticalAlignment { case .center, .fill: y += down / 2; case .bottom: y += down; default: break }
        if button.contentHorizontalAlignment != .fill { free = 0 }
        (x, y) = ((x * px - 0.01).rounded() / px, (y * px - 0.01).rounded() / px)
        let align: UIButton.Configuration.TitleAlignment = c.titleAlignment != .automatic ? c.titleAlignment : !beside ? .center : edge.contains(.trailing) ? .trailing : .leading
        var textAt = CGPoint(x: x, y: y + (inner.height - text.height) / 2), pictureAt = CGPoint(x: x, y: y + (inner.height - part.height) / 2)
        if beside { if edge.contains(.trailing) { pictureAt.x = x + text.width + gap + free } else { textAt.x = x + part.width + gap + (has ? free : 0) } } else {
            (textAt.x, pictureAt.x) = (x + (inner.width - text.width) / 2, x + (inner.width - part.width) / 2)
            if edge.contains(.top) { (pictureAt.y, textAt.y) = (y, y + part.height + gap) } else { (textAt.y, pictureAt.y) = (y, y + text.height + gap) }
        }
        func lie(_ s: CGSize) -> CGFloat { align == .leading ? 0 : align == .trailing ? text.width - s.width : (text.width - s.width) / 2 }
        // Half a px goes back.
        func snap(_ r: CGRect) -> CGRect { let x = flip ? all.width - r.maxX : r.minX; return CGRect(x: (x * px - 0.01).rounded() / px, y: (r.minY * px - 0.01).rounded() / px, width: r.width, height: r.height) }
        p.words = snap(CGRect(x: textAt.x + lie(t), y: textAt.y, width: t.width, height: t.height))
        p.more = snap(CGRect(x: textAt.x + lie(m), y: textAt.y + t.height + between, width: m.width, height: m.height))
        p.picture = snap(CGRect(x: pictureAt.x + (part.width - own.width) / 2, y: pictureAt.y + (part.height - own.height) / 2 - a.top, width: full.width, height: full.height))
        // It stands at the end, wherever the words are.
        p.mark = snap(CGRect(x: all.width - e.trailing - sign.width, y: y + (inner.height - sign.height) / 2, width: sign.width, height: sign.height))
        words.textAlignment = c.titleAlignment == .automatic && (!has || more.superview == nil) ? .natural : align == .center ? .center : (align == .trailing) != flip ? .right : .left
        more.textAlignment = words.textAlignment
        return p
    }
    func lay() {
        let p = places(button.bounds.size)
        var g = seen.background
        g.cornerRadius = seen.corner(button.bounds.size)
        UIBackgroundConfiguration.stand(g, in: button)
        for (v, r) in [(words, p.words), (more, p.more), (picture, p.picture), (spinner, p.picture), (mark, p.mark)] as [(UIView?, CGRect)] { if let v, v.superview != nil, v.frame != r { v.frame = r } }
    }
    /// Its ground, under the words
    func paint(into list: DisplayList) {
        let c = seen, t = button.traitCollection, r = button.bounds
        guard r.width > 0, r.height > 0 else { return }
        if c.look.isGlass {
            let ground = c.background.backgroundColor.map { Looks.ink($0, t) }, loud = c.look == .loudGlass || c.look == .loudClearGlass
            Looks.glass(into: list, .rounded(r, c.corner(r.size), smooth: true), clear: c.look == .clearGlass || c.look == .loudClearGlass, tint: ground.flatMap { $0.alpha > 0 ? $0 : nil }, off: loud && !button.isEnabled, dark: t.userInterfaceStyle == .dark)
            return
        }
        var g = c.background
        g.cornerRadius = c.corner(r.size)
        g.write(into: list, r, button)
    }
}
extension UIColor {
    fileprivate func whiter(_ k: CGFloat) -> UIColor {
        var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        getRed(&r, green: &g, blue: &b, alpha: &a)
        func up(_ v: CGFloat) -> CGFloat { v + (1 - v) * k }
        return UIColor(red: up(r), green: up(g), blue: up(b), alpha: a)
    }
}
