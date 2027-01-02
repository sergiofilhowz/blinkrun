import CoreGraphics

// What the cells and headers of lists show, said as a value: `UIListContentConfiguration`, `UIBackgroundConfiguration` and the
// state that they follow. Measured on Apple's simulator (iOS 27.2).

@_foreign public nonisolated struct UIConfigurationStateCustomKey: NamedText, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ v: String) { rawValue = v }
}
@MainActor @preconcurrency public protocol UIConfigurationState {
    init(traitCollection: UITraitCollection)
    var traitCollection: UITraitCollection { get set }
    subscript(key: UIConfigurationStateCustomKey) -> AnyHashable? { get set }
}
/// What a view is in: pressed, chosen, off.
@MainActor @preconcurrency public struct UIViewConfigurationState: UIConfigurationState, @preconcurrency Hashable {
    public var traitCollection: UITraitCollection, isDisabled = false, isHighlighted = false, isSelected = false, isFocused = false, isPinned = false
    private var more: [UIConfigurationStateCustomKey: AnyHashable] = [:]
    public init(traitCollection t: UITraitCollection) { traitCollection = t }
    public subscript(key: UIConfigurationStateCustomKey) -> AnyHashable? { get { more[key] } set { more[key] = newValue } }
}
@MainActor @preconcurrency public struct UICellConfigurationState: UIConfigurationState, @preconcurrency Hashable {
    public nonisolated enum DragState: Sendable { case none, lifting, dragging }
    public nonisolated enum DropState: Sendable { case none, notTargeted, targeted }
    public var traitCollection: UITraitCollection, isDisabled = false, isHighlighted = false, isSelected = false, isFocused = false, isPinned = false
    public var isEditing = false, isExpanded = false, isSwiped = false, isReordering = false, cellDragState = DragState.none, cellDropState = DropState.none
    private var more: [UIConfigurationStateCustomKey: AnyHashable] = [:]
    public init(traitCollection t: UITraitCollection) { traitCollection = t }
    public subscript(key: UIConfigurationStateCustomKey) -> AnyHashable? { get { more[key] } set { more[key] = newValue } }
}
/// What the configurations of the system look at, in either kind of state.
@MainActor private struct Being {
    var off = false, down = false, on = false, edits = false, swiped = false, moves = false, traits: UITraitCollection
    init(_ s: any UIConfigurationState) {
        traits = s.traitCollection
        if let c = s as? UICellConfigurationState { (off, down, on, edits, swiped, moves) = (c.isDisabled, c.isHighlighted, c.isSelected, c.isEditing, c.isSwiped, c.isReordering); if c.cellDropState == .targeted { down = true } }
        else if let v = s as? UIViewConfigurationState { (off, down, on) = (v.isDisabled, v.isHighlighted, v.isSelected) }
    }
}

@MainActor @preconcurrency public protocol UIContentConfiguration { func makeContentView() -> UIView & UIContentView; func updated(for state: any UIConfigurationState) -> Self }
@MainActor @preconcurrency public protocol UIContentView: NSObjectProtocol { var configuration: any UIContentConfiguration { get set }; @_alwaysThere func supports(_ configuration: any UIContentConfiguration) -> Bool }
extension UIContentView { public func supports(_ c: any UIContentConfiguration) -> Bool { type(of: c) == type(of: configuration) } }

/// Makes one colour of another.
@_foreign public nonisolated struct UIConfigurationColorTransformer: @unchecked Sendable {
    public let transform: (UIColor) -> UIColor
    public init(_ t: @escaping (UIColor) -> UIColor) { transform = t }
    public func callAsFunction(_ c: UIColor) -> UIColor { transform(c) }
    public static let preferredTint = Self { _ in .tintColor }, grayscale = Self { c in let p = c.cgColor.rgba; return UIColor(white: 0.299 * p.0 + 0.587 * p.1 + 0.114 * p.2, alpha: p.3) }
    public static let monochromeTint = Self { c in .tintColor.withAlphaComponent(c.cgColor.alpha) }
}

// MARK: Text and picture

@MainActor @preconcurrency public struct UIListContentConfiguration: UIContentConfiguration, @preconcurrency Hashable {
    @MainActor @preconcurrency public struct ImageProperties: @preconcurrency Hashable {
        public static let standardDimension: CGFloat = .greatestFiniteMagnitude
        public var preferredSymbolConfiguration: UIImage.SymbolConfiguration?, tintColor: UIColor?, tintColorTransformer: UIConfigurationColorTransformer?
        public var cornerRadius: CGFloat = 0, maximumSize = CGSize.zero, reservedLayoutSize = CGSize.zero, accessibilityIgnoresInvertColors = false, strokeColor: UIColor?, strokeColorTransformer: UIConfigurationColorTransformer?, strokeWidth: CGFloat = 0
        public func resolvedTintColor(for c: UIColor) -> UIColor { let t = tintColor ?? c; return tintColorTransformer?(t) ?? t }
        public func resolvedStrokeColor(for c: UIColor) -> UIColor { let t = strokeColor ?? c; return strokeColorTransformer?(t) ?? t }
        public static func == (a: Self, b: Self) -> Bool { a.preferredSymbolConfiguration === b.preferredSymbolConfiguration && a.tintColor == b.tintColor && a.cornerRadius == b.cornerRadius && a.maximumSize == b.maximumSize && a.reservedLayoutSize == b.reservedLayoutSize && a.strokeColor == b.strokeColor && a.strokeWidth == b.strokeWidth && (a.tintColorTransformer == nil) == (b.tintColorTransformer == nil) }
        public func hash(into h: inout Hasher) { h.combine(cornerRadius); h.combine(maximumSize.width); h.combine(reservedLayoutSize.width) }
    }
    @MainActor @preconcurrency public struct TextProperties: @preconcurrency Hashable {
        public nonisolated enum TextAlignment: Sendable { case natural, center, justified }
        public nonisolated enum TextTransform: Sendable { case none, uppercase, lowercase, capitalized }
        public var font: UIFont, color: UIColor, colorTransformer: UIConfigurationColorTransformer?
        public var alignment = TextAlignment.natural, lineBreakMode = NSLineBreakMode.byTruncatingTail, numberOfLines = 0, adjustsFontSizeToFitWidth = false, minimumScaleFactor: CGFloat = 0, allowsDefaultTighteningForTruncation = false, adjustsFontForContentSizeCategory = true, transform = TextTransform.none, showsExpansionTextWhenTruncated = false
        init(_ f: UIFont, _ c: UIColor) { (font, color) = (f, c) }
        public func resolvedColor() -> UIColor { colorTransformer?(color) ?? color }
        public static func == (a: Self, b: Self) -> Bool { a.font == b.font && a.color == b.color && a.alignment == b.alignment && a.lineBreakMode == b.lineBreakMode && a.numberOfLines == b.numberOfLines && a.adjustsFontSizeToFitWidth == b.adjustsFontSizeToFitWidth && a.minimumScaleFactor == b.minimumScaleFactor && a.transform == b.transform && (a.colorTransformer == nil) == (b.colorTransformer == nil) }
        public func hash(into h: inout Hasher) { h.combine(font.pointSize); h.combine(numberOfLines) }
    }
    public var image: UIImage?
    public var imageProperties: ImageProperties = { var p = ImageProperties(); p.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .large); return p }()
    public var text: String? { didSet { if text != nil { attributedText = nil } } }
    public var attributedText: NSAttributedString? { didSet { if attributedText != nil { text = nil } } }
    public var textProperties: TextProperties
    public var secondaryText: String? { didSet { if secondaryText != nil { secondaryAttributedText = nil } } }
    public var secondaryAttributedText: NSAttributedString? { didSet { if secondaryAttributedText != nil { secondaryText = nil } } }
    public var secondaryTextProperties: TextProperties
    public var axesPreservingSuperviewLayoutMargins = UIAxis.horizontal, directionalLayoutMargins = NSDirectionalEdgeInsets(top: 15, leading: 16, bottom: 15, trailing: 8), prefersSideBySideTextAndSecondaryText = false
    public var imageToTextPadding: CGFloat = 16, textToSecondaryTextHorizontalPadding: CGFloat = 8, textToSecondaryTextVerticalPadding: CGFloat = 4, alpha: CGFloat = 1
    /// Which of the system's it is: what it becomes in a state, and in which kind of list.
    private enum Role { case cell, value, side, head, sideHead, foot }
    private var role = Role.cell
    fileprivate var style: String { switch role { case .cell: textToSecondaryTextVerticalPadding == 0 ? "Subtitle Cell" : "Cell"; case .value: "Value Cell"; case .side: "Sidebar Cell"; case .head: "Header"; case .sideHead: "Sidebar Header"; case .foot: "Footer" } }
    /// How high a row is at least that shows it
    func least(_ t: UITraitCollection) -> CGFloat { switch role { case .cell, .value: let s = RowSizes(t); return s.isLarge ? 0 : s.one; case .side, .sideHead: return 44; case .head, .foot: return 0 } }
    /// How high a picture is that stands in the first line of large words: that goes by the phone, and not by where the words are.
    @MainActor fileprivate var lineHigh: CGFloat { UIFontMetrics(forTextStyle: role == .foot ? .footnote : .body).scaledValue(for: role == .foot ? 18 : 22, compatibleWith: UIScreen.main.traitCollection) - (role == .foot ? 2 : 0) }
    /// Pictures have a column of their own, so that the words of all rows begin at the same place.
    fileprivate var hasColumn: Bool { imageToTextPadding != 10 }
    private init(_ r: Role, _ text: TextProperties, _ more: TextProperties) { (role, textProperties, secondaryTextProperties) = (r, text, more) }

    private static func usual(_ s: UIFont.TextStyle, _ c: UIColor, _ w: UIFont.Weight? = nil) -> TextProperties { TextProperties(.of(s, w), c) }
    private static func edges(_ top: CGFloat, _ lead: CGFloat, _ bottom: CGFloat) -> NSDirectionalEdgeInsets { NSDirectionalEdgeInsets(top: top, leading: lead, bottom: bottom, trailing: 8) }
    public static func cell() -> Self { Self(.cell, usual(.body, .label), usual(.subheadline, .secondaryLabel)) }
    public static func subtitleCell() -> Self { var c = cell(); c.textToSecondaryTextVerticalPadding = 0; return c }
    public static func valueCell() -> Self { var c = Self(.value, usual(.body, .label), usual(.body, .secondaryLabel)); c.prefersSideBySideTextAndSecondaryText = true; return c }
    private static func head(_ a: TextProperties, _ b: TextProperties, _ e: NSDirectionalEdgeInsets, _ r: Role = .head) -> Self { var c = Self(r, a, b); c.directionalLayoutMargins = e; return c }
    public static func header() -> Self { let t = usual(.body, .secondaryLabel, .semibold); return head(t, t, edges(10, 8, 10)) }
    public static func footer() -> Self { let t = TextProperties(.of(.footnote, near: true), .secondaryLabel); return head(t, t, edges(8, 8, 6), .foot) }
    public static func plainHeader() -> Self { header() }
    public static func plainFooter() -> Self { footer() }
    public static func groupedHeader() -> Self { header() }
    public static func groupedFooter() -> Self { footer() }
    private static func loud(_ s: UIFont.TextStyle) -> Self { var c = head(usual(s, .label, .bold), usual(.subheadline, .secondaryLabel), edges(10, 3, 10)); c.directionalLayoutMargins.trailing = 3; return c }
    public static func prominentInsetGroupedHeader() -> Self { loud(.title3) }
    public static func extraProminentInsetGroupedHeader() -> Self { loud(.title2) }
    private static func side(_ r: Role, _ a: TextProperties, _ high: CGFloat) -> Self {
        func one(_ p: TextProperties) -> TextProperties { var p = p; (p.numberOfLines, p.adjustsFontSizeToFitWidth, p.minimumScaleFactor) = (1, true, 0.9); return p }
        var c = Self(r, one(a), one(usual(.footnote, .secondaryLabel)))
        (c.directionalLayoutMargins, c.imageToTextPadding) = (edges(high, 8, high), 10)
        return c
    }
    public static func sidebarCell() -> Self { side(.side, usual(.body, .label), 11) }
    public static func sidebarSubtitleCell() -> Self { var c = side(.side, usual(.body, .label), 4); c.textToSecondaryTextVerticalPadding = 0; return c }
    public static func accompaniedSidebarCell() -> Self { sidebarCell() }
    public static func accompaniedSidebarSubtitleCell() -> Self { sidebarSubtitleCell() }
    public static func sidebarHeader() -> Self { side(.sideHead, usual(.body, .secondaryLabel, .medium), 11) }
    /// What of it is still as the system gave it in `a` becomes that of `b`.
    private func turned(from a: Self, to b: Self) -> Self {
        func words(_ p: TextProperties, _ a: TextProperties, _ b: TextProperties) -> TextProperties { if p == a { return b }; var p = p; if p.font == a.font { p.font = b.font }; return p }
        var c = self
        c.role = b.role
        (c.textProperties, c.secondaryTextProperties) = (words(c.textProperties, a.textProperties, b.textProperties), words(c.secondaryTextProperties, a.secondaryTextProperties, b.secondaryTextProperties))
        if c.directionalLayoutMargins == a.directionalLayoutMargins { c.directionalLayoutMargins = b.directionalLayoutMargins }
        if c.imageToTextPadding == a.imageToTextPadding { c.imageToTextPadding = b.imageToTextPadding }
        if c.textToSecondaryTextVerticalPadding == a.textToSecondaryTextVerticalPadding { c.textToSecondaryTextVerticalPadding = b.textToSecondaryTextVerticalPadding }
        return c
    }

    public func makeContentView() -> UIView & UIContentView { UIListContentView(configuration: self) }
    public func updated(for state: any UIConfigurationState) -> Self {
        let s = Being(state), side = state.traitCollection.listEnvironment == .sidebar, asSide = side || state.traitCollection.listEnvironment == .sidebarPlain
        var c = self
        switch role {
        // In a list the margins are those of the row.
        case .cell, .value:
            if asSide, role == .cell { c = textToSecondaryTextVerticalPadding == 0 ? turned(from: .subtitleCell(), to: .sidebarSubtitleCell()) : turned(from: .cell(), to: .sidebarCell()) }
            else if c.directionalLayoutMargins == Self.edges(15, 16, 15) { c.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 15, leading: 0, bottom: 15, trailing: 0) }
        case .head where side: c = turned(from: .header(), to: .sidebarHeader())
        default: break
        }
        if s.off { c.textProperties.color = .tertiaryLabel; c.secondaryTextProperties.color = .quaternaryLabel; c.imageProperties.tintColor = .tertiaryLabel }
        else if s.on, c.role == .side, c.textProperties.font == UIFont.preferredFont(forTextStyle: .body) { c.textProperties.font = .systemFont(ofSize: c.textProperties.font.pointSize, weight: .medium) }
        return c
    }
    public static func == (a: Self, b: Self) -> Bool {
        a.image === b.image && a.imageProperties == b.imageProperties && a.text == b.text && a.attributedText == b.attributedText && a.textProperties == b.textProperties && a.secondaryText == b.secondaryText && a.secondaryAttributedText == b.secondaryAttributedText && a.secondaryTextProperties == b.secondaryTextProperties
            && a.axesPreservingSuperviewLayoutMargins == b.axesPreservingSuperviewLayoutMargins && a.directionalLayoutMargins == b.directionalLayoutMargins && a.prefersSideBySideTextAndSecondaryText == b.prefersSideBySideTextAndSecondaryText && a.imageToTextPadding == b.imageToTextPadding
            && a.textToSecondaryTextHorizontalPadding == b.textToSecondaryTextHorizontalPadding && a.textToSecondaryTextVerticalPadding == b.textToSecondaryTextVerticalPadding && a.alpha == b.alpha
    }
    public func hash(into h: inout Hasher) { h.combine(text); h.combine(secondaryText) }
}

@MainActor @preconcurrency open class UIListContentView: UIView, UIContentView {
    private var own: UIListContentConfiguration
    private let words = UILabel(), more = UILabel(), picture = UIImageView()
    public init(configuration c: UIListContentConfiguration) { own = c; super.init(frame: .zero); preservesSuperviewLayoutMargins = true; show() }
    public required init?(coder: NSCoder) { unready("a view out of a nib") }
    open var configuration: any UIContentConfiguration { get { own } set { guard let c = newValue as? UIListContentConfiguration else { return }; if c != own { own = c; show() } } }
    open func supports(_ c: any UIContentConfiguration) -> Bool { c is UIListContentConfiguration }

    private func put(_ v: UIView, _ on: Bool) { if on, v.superview == nil { addSubview(v) } else if !on, v.superview != nil { v.removeFromSuperview() } }
    private func show() {
        // Large words have the picture in their first line.
        let now = traitCollection
        size = now.preferredContentSizeCategory
        inLine = own.image != nil && now.preferredContentSizeCategory.isAccessibilityCategory && !((own.text ?? own.attributedText?.string ?? "").isEmpty)
        func say(_ l: UILabel, _ t: String?, _ rich: NSAttributedString?, _ p: UIListContentConfiguration.TextProperties) {
            l.font = p.adjustsFontForContentSizeCategory ? p.font.again(now) ?? p.font : p.font
            l.adjustsFontForContentSizeCategory = p.adjustsFontForContentSizeCategory
            l.textColor = p.resolvedColor()
            l.numberOfLines = p.numberOfLines
            l.lineBreakMode = p.lineBreakMode
            l.textAlignment = p.alignment == .center ? .center : p.alignment == .justified ? .justified : .natural
            (l.adjustsFontSizeToFitWidth, l.minimumScaleFactor) = (p.adjustsFontSizeToFitWidth, p.minimumScaleFactor)
            if let rich { l.attributedText = rich } else {
                l.attributedText = nil
                l.text = t.map { switch p.transform { case .none: $0; case .uppercase: $0.uppercased(); case .lowercase: $0.lowercased(); case .capitalized: $0.capitalized } }
            }
            put(l, !(rich?.string ?? t ?? "").isEmpty)
        }
        say(words, own.text, own.attributedText, own.textProperties)
        say(more, own.secondaryText, own.secondaryAttributedText, own.secondaryTextProperties)
        let p = own.imageProperties
        picture.image = own.image
        picture.preferredSymbolConfiguration = p.preferredSymbolConfiguration
        words.lead = inLine ? small().width + own.imageToTextPadding : 0
        picture.tintColor = p.tintColor == nil && p.tintColorTransformer == nil ? nil : p.resolvedTintColor(for: tintColor)
        (picture.layer.cornerRadius, picture.clipsToBounds, picture.contentMode) = (p.cornerRadius, p.cornerRadius > 0, .scaleToFill)
        put(picture, own.image != nil)
        for v in [words, more, picture] as [UIView] { v.alpha = own.alpha }
        setNeedsLayout()
        invalidateIntrinsicContentSize()
    }
    var says: String { words.text ?? own.text ?? "" }
    /// The room over its words and under them, wherever it is
    var high: (CGFloat, CGFloat) { (own.directionalLayoutMargins.top, own.directionalLayoutMargins.bottom) }
    override var usualMargins: NSDirectionalEdgeInsets { own.directionalLayoutMargins }
    /// Those of its configuration, and what isn't clear of it besides.
    open override var layoutMargins: UIEdgeInsets {
        get {
            var e = super.layoutMargins
            if let s = superview, own.axesPreservingSuperviewLayoutMargins.contains(.horizontal) { let o = s.layoutMargins; (e.left, e.right) = (max(e.left, o.left - frame.minX), max(e.right, o.right - (s.bounds.width - frame.maxX))) }
            return e
        }
        set { super.layoutMargins = newValue }
    }
    open override func safeAreaInsetsDidChange() { super.safeAreaInsetsDidChange(); setNeedsLayout(); invalidateIntrinsicContentSize(); superview?.grew() }
    private var inLine = false, size: UIContentSizeCategory?
    /// As high as a line of the usual size
    private func small() -> CGSize {
        let s = picture.whole, high = own.lineHigh, k = s.height > high ? high / s.height : 1
        return CGSize(width: (s.width * k * 3).rounded(.up) / 3, height: s.height * k)
    }
    /// Where each is in this width, and how high all is.
    private func places(_ width: CGFloat) -> (image: CGRect, text: CGRect, more: CGRect, high: CGFloat) {
        let e = layoutMargins, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft, lead = flip ? e.right : e.left
        var x = lead, image = CGRect.zero, column: CGFloat = 0
        if picture.superview != nil, !inLine {
            var s = picture.whole
            let most = own.imageProperties.maximumSize, k = min(most.width > 0 ? most.width / max(s.width, 0.001) : 1, most.height > 0 ? most.height / max(s.height, 0.001) : 1, 1), room = own.imageProperties.reservedLayoutSize, standard = UIListContentConfiguration.ImageProperties.standardDimension, usual = RowSizes(traitCollection).column
            s = CGSize(width: s.width * k, height: s.height * k)
            column = room.width == standard || room.width == 0 && own.hasColumn && picture.image?.symbolName != nil ? max(usual, usual == 0 ? s.width : 0) : max(room.width, s.width)
            image = CGRect(x: x + (column - s.width) / 2, y: 0, width: s.width, height: s.height)
            x += column + own.imageToTextPadding
        }
        let right = flip ? e.left : e.right, wide = max(0, width - x - right)
        var a = words.superview == nil ? CGSize.zero : words.sizeThatFits(CGSize(width: wide, height: 0)), b = more.superview == nil ? CGSize.zero : more.sizeThatFits(CGSize(width: wide, height: 0)), text: CGRect, second: CGRect, high: CGFloat
        (a.width, b.width) = (min(a.width, wide), min(b.width, wide))
        let one = words.superview == nil ? 0 : words.font.lineHeight * 1.5
        if own.prefersSideBySideTextAndSecondaryText, !traitCollection.preferredContentSizeCategory.isAccessibilityCategory, a.width > 0, b.width > 0, a.width + own.textToSecondaryTextHorizontalPadding + b.width <= wide, a.height < one {
            high = max(a.height, b.height)
            text = CGRect(x: x, y: (high - a.height) / 2, width: a.width, height: a.height)
            second = CGRect(x: width - right - b.width, y: (high - b.height) / 2, width: b.width, height: b.height)
        } else {
            let gap = a.height > 0 && b.height > 0 ? own.textToSecondaryTextVerticalPadding : 0
            high = a.height + gap + b.height
            text = CGRect(x: x, y: 0, width: a.width, height: a.height)
            second = CGRect(x: x, y: a.height + gap, width: b.width, height: b.height)
            if own.textProperties.alignment == .center { text.origin.x = x + (wide - a.width) / 2 }
            if own.secondaryTextProperties.alignment == .center { second.origin.x = x + (wide - b.width) / 2 }
        }
        let all = max(high, min(image.height, high > 0 && picture.image?.symbolName != nil ? high : .infinity)) + e.top + e.bottom
        image.origin.y = (all - e.top - e.bottom - image.height) / 2 + e.top
        let down = (all - e.top - e.bottom - high) / 2 + e.top
        (text.origin.y, second.origin.y) = (text.minY + down, second.minY + down)
        if inLine { let s = small(), line = words.font.lineHeight; image = CGRect(x: x, y: text.minY + (line - s.height) / 2, width: s.width, height: s.height) }
        if flip { for k in 0..<3 { func f(_ r: inout CGRect) { r.origin.x = width - r.maxX }; if k == 0 { f(&image) } else if k == 1 { f(&text) } else { f(&second) } } }
        return (image, text, second, all)
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        let p = places(bounds.width), down = (bounds.height - p.high) / 2, px = max(1, traitCollection.displayScale), at = convert(CGPoint.zero, to: nil)
        // Whole px of the screen
        func snap(_ r: CGRect, _ up: CGFloat = 0.01) -> CGRect { CGRect(x: ((r.minX + at.x) * px + 0.01).rounded() / px - at.x, y: ((r.minY + down + at.y) * px + up).rounded() / px - at.y, width: r.width, height: r.height) }
        var text = p.text
        // Words alone in too little room are cut off; the room around them stays.
        let over = more.superview == nil && picture.superview == nil ? max(0, p.high - bounds.height) : 0
        if over > 0 { (text.origin.y, text.size.height) = (text.minY + over / 2, max(0, text.height - over)) }
        if words.clipsToBounds != (over > 0) { words.clipsToBounds = over > 0 }
        (picture.frame, words.frame, more.frame) = (snap(p.image), snap(text), snap(p.more))
    }
    override func traitsMayHaveChanged(deep: Bool) { super.traitsMayHaveChanged(deep: deep); if words.superview != nil, size != traitCollection.preferredContentSizeCategory { show() } }
    open override func layoutMarginsDidChange() { super.layoutMarginsDidChange(); setNeedsLayout() }
    /// No lower than a row of its kind, with all that isn't clear of it
    private func tall(_ width: CGFloat) -> CGFloat { max(own.least(traitCollection), places(width).high) }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: tall(bounds.width > 0 ? bounds.width : 320)) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: s.width, height: tall(s.width)) }
    open override func systemLayoutSizeFitting(_ target: CGSize, withHorizontalFittingPriority h: UILayoutPriority, verticalFittingPriority v: UILayoutPriority) -> CGSize { CGSize(width: target.width, height: tall(target.width)) }
    /// Where the line under the cell begins
    var textStart: CGFloat? { words.superview != nil ? (effectiveUserInterfaceLayoutDirection == .rightToLeft ? bounds.width - words.frame.maxX : words.frame.minX) : nil }
    private func edges(of v: UIView) -> UILayoutGuide? {
        guard v.superview != nil else { return nil }
        let g = UILayoutGuide()
        addLayoutGuide(g)
        NSLayoutConstraint.activate([g.leftAnchor.constraint(equalTo: v.leftAnchor), g.rightAnchor.constraint(equalTo: v.rightAnchor), g.topAnchor.constraint(equalTo: v.topAnchor), g.bottomAnchor.constraint(equalTo: v.bottomAnchor)])
        return g
    }
    public private(set) lazy var textLayoutGuide: UILayoutGuide? = edges(of: words)
    public private(set) lazy var secondaryTextLayoutGuide: UILayoutGuide? = edges(of: more)
    public private(set) lazy var imageLayoutGuide: UILayoutGuide? = edges(of: picture)
}

// MARK: What is under it

/// The shadow of a ground. At first it has a colour and nothing else, so nobody sees it.
@MainActor @preconcurrency public struct UIShadowProperties: @preconcurrency Hashable {
    public var color = UIColor.black, colorTransformer: UIConfigurationColorTransformer?, opacity: CGFloat = 0, radius: CGFloat = 0, offset = CGSize.zero, path: UIBezierPath?
    init() {}
    public func resolvedColor() -> UIColor { colorTransformer?(color) ?? color }
    public static func == (a: Self, b: Self) -> Bool { a.color == b.color && a.opacity == b.opacity && a.radius == b.radius && a.offset == b.offset && a.path == b.path && (a.colorTransformer == nil) == (b.colorTransformer == nil) }
    public func hash(into h: inout Hasher) { h.combine(opacity); h.combine(radius) }
    /// Only around the shape: what lies under it stays clear even where the ground has no colour.
    func write(into list: DisplayList, _ shape: Outline, _ r: CGRect, _ t: UITraitCollection) {
        guard opacity > 0 else { return }
        let c = Looks.ink(resolvedColor(), t), ink = c.copy(alpha: c.alpha * opacity) ?? c
        if let path { list.shadow(.path(path.cgPath.copy(using: [CGAffineTransform(translationX: r.minX, y: r.minY)]) ?? path.cgPath), offset, sigma: radius, ink) } else { list.shadow(shape, offset, sigma: radius, ink, hollow: true) }
    }
}
@MainActor @preconcurrency public struct UIBackgroundConfiguration: @preconcurrency Hashable {
    public var customView: UIView?, cornerRadius: CGFloat = 0, backgroundInsets = NSDirectionalEdgeInsets.zero, edgesAddingLayoutMarginsToBackgroundInsets: NSDirectionalRectEdge = []
    public var backgroundColor: UIColor?, backgroundColorTransformer: UIConfigurationColorTransformer?, visualEffect: UIVisualEffect?, image: UIImage?, imageContentMode = UIView.ContentMode.scaleToFill
    public var strokeColor: UIColor?, strokeColorTransformer: UIConfigurationColorTransformer?, strokeWidth: CGFloat = 0, strokeOutset: CGFloat = 0, shadowProperties = UIShadowProperties()
    private enum Role { case none, cell, plain, grouped, head, side, button }
    private var role = Role.none
    fileprivate var style: String { switch role { case .none: "Custom"; case .cell: "List Cell"; case .plain: "List Plain Cell"; case .grouped: "List Grouped Cell"; case .head: "List Header Footer"; case .side: "List Sidebar Cell"; case .button: "Button" } }
    fileprivate var isColored: Bool { backgroundColor != usual }
    /// The colour it has as long as an app gives it none.
    private var usual: UIColor?
    private init(_ r: Role, _ c: UIColor?, corner: CGFloat = 0) { (role, backgroundColor, usual, cornerRadius) = (r, c, c, corner) }
    public static func clear() -> Self { Self(.none, .clear) }
    /// In a list it is as the list's own are; by itself as in a plain one.
    public static func listCell() -> Self { Self(.cell, .systemBackground) }
    public static func listPlainCell() -> Self { Self(.plain, .systemBackground) }
    public static func listGroupedCell() -> Self { Self(.grouped, .secondarySystemGroupedBackground) }
    public static func listHeader() -> Self { Self(.head, .clear) }
    public static func listFooter() -> Self { Self(.head, .clear) }
    public static func listPlainHeaderFooter() -> Self { Self(.head, .clear) }
    public static func listGroupedHeaderFooter() -> Self { Self(.head, .clear, corner: 26) }
    public static func listSidebarCell() -> Self { Self(.side, .clear, corner: 26) }
    public static func listSidebarHeader() -> Self { Self(.head, .clear, corner: 26) }
    public static func listAccompaniedSidebarCell() -> Self { Self(.side, .clear, corner: 26) }
    /// What one that any list may have is in this one
    func inList(_ k: UIListEnvironment) -> Self {
        guard role == .cell, backgroundColor == usual else { return self }
        var c = self
        switch k {
        case .grouped, .insetGrouped: c.backgroundColor = .secondarySystemGroupedBackground
        case .sidebar, .sidebarPlain: c.backgroundColor = .clear; c.role = .side; if cornerRadius == 0 { c.cornerRadius = 26 }
        default: c.backgroundColor = .systemBackground
        }
        c.usual = c.backgroundColor
        return c
    }
    public func resolvedBackgroundColor(for tint: UIColor) -> UIColor { let c = backgroundColor ?? tint; return backgroundColorTransformer?(c) ?? c }
    public func resolvedStrokeColor(for tint: UIColor) -> UIColor { let c = strokeColor ?? tint; return strokeColorTransformer?(c) ?? c }
    public func updated(for state: any UIConfigurationState) -> Self {
        let s = Being(state)
        var c = inList(s.traits.listEnvironment)
        let side = c.role == .side, usual = c.usual
        guard [.cell, .plain, .grouped, .side].contains(c.role), c.backgroundColor == usual else { return c }
        if s.moves { c.backgroundColor = side ? .secondarySystemBackground.withAlphaComponent(0.8) : usual?.withAlphaComponent(0.8) }
        else if s.swiped { (c.backgroundColor, c.cornerRadius) = (.systemGray5, 26) }
        else if s.on || s.down && !side { c.backgroundColor = side ? .tertiarySystemFill : .systemGray4 }
        return c
    }
    public static func == (a: Self, b: Self) -> Bool {
        a.customView === b.customView && a.cornerRadius == b.cornerRadius && a.backgroundInsets == b.backgroundInsets && a.backgroundColor == b.backgroundColor && a.visualEffect === b.visualEffect && a.image === b.image && a.strokeColor == b.strokeColor && a.strokeWidth == b.strokeWidth && a.strokeOutset == b.strokeOutset
            && a.edgesAddingLayoutMarginsToBackgroundInsets == b.edgesAddingLayoutMarginsToBackgroundInsets && (a.backgroundColorTransformer == nil) == (b.backgroundColorTransformer == nil) && a.shadowProperties == b.shadowProperties
    }
    public func hash(into h: inout Hasher) { h.combine(cornerRadius); h.combine(strokeWidth) }
    /// Where it is behind a view of this size
    private func room(_ whole: CGRect, _ v: UIView) -> CGRect {
        let m = v.directionalLayoutMargins, add = edgesAddingLayoutMarginsToBackgroundInsets, i = backgroundInsets, flip = v.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let lead = i.leading + (add.contains(.leading) ? m.leading : 0), trail = i.trailing + (add.contains(.trailing) ? m.trailing : 0)
        return whole.inset(by: UIEdgeInsets(top: i.top + (add.contains(.top) ? m.top : 0), left: flip ? trail : lead, bottom: i.bottom + (add.contains(.bottom) ? m.bottom : 0), right: flip ? lead : trail))
    }
    /// What an app's own view for it stands in, round where it is to be
    private final class Behind: UIView {}
    /// Puts the app's own view for it behind all that is in `v`, or takes away the one that was there.
    static func stand(_ g: Self?, in v: UIView) {
        var b = v.subviews.first as? Behind
        guard let g, let own = g.customView else { b?.removeFromSuperview(); return }
        if b == nil { b = Behind(); b!.isUserInteractionEnabled = false }
        // It stays there when others are put behind everything later.
        if v.subviews.first !== b { v.insertSubview(b!, at: 0) }
        if own.superview !== b { b!.subviews.forEach { $0.removeFromSuperview() }; b!.addSubview(own) }
        let r = g.room(v.bounds, v)
        if b!.frame != r { b!.frame = r }
        if own.frame != b!.bounds { own.frame = b!.bounds }
        (b!.layer.cornerRadius, b!.layer.cornerCurve, b!.clipsToBounds) = (g.cornerRadius, .continuous, g.cornerRadius > 0)
        // An edge of its own goes around the corners too.
        if g.cornerRadius > 0 { (own.layer.cornerRadius, own.layer.cornerCurve) = (g.cornerRadius, .continuous) }
    }
    /// Writes its colour, picture and edge into what a view paints.
    func write(into list: DisplayList, _ whole: CGRect, _ v: UIView) {
        let r = room(whole, v), n = min(cornerRadius, r.width / 2, r.height / 2), t = v.traitCollection
        func shape(_ r: CGRect, _ n: CGFloat) -> Outline { n > 0 ? .rounded(r, n, smooth: true) : .rect(r) }
        shadowProperties.write(into: list, shape(r, n), r, t)
        // Glass has no corners here but the glass' own, which are none, and there is nothing that could be vibrant.
        if let e = visualEffect, !(e is UIVibrancyEffect) { e.draw(into: list, e is UIGlassEffect ? .rect(r) : shape(r, n), t) }
        let c = Looks.ink(resolvedBackgroundColor(for: v.tintColor), t)
        if c.alpha > 0 { list.fill(shape(r, n), .color(c)) }
        if let image { list.save(); list.clip(shape(r, n)); image.write(into: list, in: imageContentMode.place(image.size, in: r), tint: Looks.ink(v.tintColor, t)); list.restore() }
        if strokeWidth > 0 { let o = strokeOutset - strokeWidth / 2, edge = r.insetBy(dx: -o, dy: -o); list.stroke(shape(edge, max(0, n + o)), .color(Looks.ink(resolvedStrokeColor(for: v.tintColor), t)), ListLine(strokeWidth)) }
    }
}

// MARK: As they are printed

/// Words of an app are shown by their ends only, as in all that an iPhone writes down.
private func hidden(_ s: String) -> String { let n = s.count; return "'\(n > 1 ? "\(s.first!)...\(s.last!)" : s)' (length = \(n))" }
private func short(_ x: CGFloat) -> String { String(format: "%g", Double(x)) }
private func short(_ e: NSDirectionalEdgeInsets) -> String { "{" + [e.top, e.leading, e.bottom, e.trailing].map { short($0) }.joined(separator: ", ") + "}" }
/// `name = value` of what there is, one after the other
private func said(_ kind: String, _ h: Int, _ all: [String?]) -> String { "<\(kind): 0x\(String(UInt(bitPattern: h) & 0xffff_ffff_fff0, radix: 16)); " + all.compactMap { $0 }.joined(separator: "; ") + ">" }

extension UIViewConfigurationState: @preconcurrency CustomStringConvertible {
    public var description: String { said("UIViewConfigurationState", hashValue, ["traitCollection = \(traitCollection)", isDisabled ? "Disabled" : nil, isHighlighted ? "Highlighted" : nil, isSelected ? "Selected" : nil, isFocused ? "Focused" : nil, isPinned ? "Pinned" : nil]) }
}
extension UICellConfigurationState: @preconcurrency CustomStringConvertible {
    public var description: String {
        said("UICellConfigurationState", hashValue, ["traitCollection = \(traitCollection)", isDisabled ? "Disabled" : nil, isHighlighted ? "Highlighted" : nil, isSelected ? "Selected" : nil, isFocused ? "Focused" : nil, isPinned ? "Pinned" : nil,
            isEditing ? "Editing" : nil, isExpanded ? "Expanded" : nil, isSwiped ? "Swiped" : nil, isReordering ? "Reordering" : nil])
    }
}
extension UIListContentConfiguration: @preconcurrency CustomStringConvertible {
    public var description: String {
        said("UIListContentConfiguration", hashValue, [image.map { "image = \($0)" }, (text ?? attributedText?.string).map { "text = " + hidden($0) }, (secondaryText ?? secondaryAttributedText?.string).map { "secondaryText = " + hidden($0) }, "Base Style = \(style)",
            "directionalLayoutMargins = " + short(directionalLayoutMargins), "axesPreservingSuperviewLayoutMargins = [\([axesPreservingSuperviewLayoutMargins.contains(.horizontal) ? "Horizontal" : nil, axesPreservingSuperviewLayoutMargins.contains(.vertical) ? "Vertical" : nil].compactMap { $0 }.joined(separator: ", "))]",
            "imageToTextPadding = " + short(imageToTextPadding), "textToSecondaryTextVerticalPadding = " + short(textToSecondaryTextVerticalPadding)])
    }
}
extension UIShadowProperties: @preconcurrency CustomStringConvertible { public var description: String { "UIShadowProperties(color = \(color);; opacity = \(opacity); radius = \(radius); offset = \(offset))" } }
extension UIBackgroundConfiguration: @preconcurrency CustomStringConvertible {
    public var description: String {
        said("UIBackgroundConfiguration", hashValue, ["Base Style = \(style)", customView.map { "customView = \($0)" }, cornerRadius != 0 ? "cornerRadius = " + short(cornerRadius) : nil, backgroundInsets != .zero ? "backgroundInsets = " + short(backgroundInsets) : nil,
            isColored ? backgroundColor.map { "backgroundColor = \($0)" } : nil, visualEffect.map { "visualEffect = \($0)" }, image.map { "image = \($0)" }, strokeColor.map { "strokeColor = \($0)" }, strokeWidth != 0 ? "strokeWidth = " + short(strokeWidth) : nil, strokeOutset != 0 ? "strokeOutset = " + short(strokeOutset) : nil])
    }
}
extension UIListSeparatorConfiguration: CustomStringConvertible {
    public var description: String {
        func way(_ v: Visibility) -> String { switch v { case .automatic: "auto"; case .visible: "visible"; case .hidden: "hidden" } }
        func far(_ x: CGFloat) -> String { x == Self.automaticInsets.leading ? "auto" : short(x) }
        return "<UIListSeparatorConfiguration 0x\(String(UInt(bitPattern: hashValue) & 0xffff_ffff_fff0, radix: 16)) visibility: {top: \(way(topSeparatorVisibility)), bottom: \(way(bottomSeparatorVisibility))}, bottom insets: {l: \(far(bottomSeparatorInsets.leading)), t: \(far(bottomSeparatorInsets.trailing))}>"
    }
}
extension UICornerRadius: CustomStringConvertible {
    fileprivate var words: String { least.map { ".containerConcentric(minimumRadius: \($0))" } ?? ".fixed(radius: \(fixed))" }
    public var description: String { "UICornerRadius" + words }
}
extension UICornerConfiguration: CustomStringConvertible {
    public var description: String {
        // Ours go round: an iPhone's are the upper ones and then the lower.
        let all = zip(["topLeftRadius", "topRightRadius", "bottomLeftRadius", "bottomRightRadius"], [0, 1, 3, 2]).map { k, i in "\(k): " + (each.isEmpty ? ".capsule" : each[i].words) }
        return "UICornerConfiguration(" + all.joined(separator: ", ") + ")"
    }
}
extension UICornerCurve: CustomStringConvertible { public var description: String { switch self { case .automatic: "automatic"; case .circular: "circular"; case .continuous: "continuous" } } }
extension UIShape: CustomStringConvertible { public var description: String { "UIShape." + words } }
