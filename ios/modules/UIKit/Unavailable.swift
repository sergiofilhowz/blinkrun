@_spi(Modules) import Foundation
import CoreGraphics

// What a screen shows where there is nothing to show: a picture, a title, words under it and up to two buttons, in the middle of it all.

@MainActor @preconcurrency public struct UIContentUnavailableConfiguration: UIContentConfiguration, @preconcurrency Hashable {
    public nonisolated enum Alignment: Sendable { case center, natural }
    @MainActor @preconcurrency public struct ImageProperties: @preconcurrency Hashable {
        public var preferredSymbolConfiguration: UIImage.SymbolConfiguration?, tintColor: UIColor?, cornerRadius: CGFloat = 0, maximumSize = CGSize.zero, accessibilityIgnoresInvertColors = false
        public static func == (a: Self, b: Self) -> Bool { a.preferredSymbolConfiguration === b.preferredSymbolConfiguration && a.tintColor == b.tintColor && a.cornerRadius == b.cornerRadius && a.maximumSize == b.maximumSize && a.accessibilityIgnoresInvertColors == b.accessibilityIgnoresInvertColors }
        public func hash(into h: inout Hasher) { h.combine(cornerRadius); h.combine(maximumSize.width) }
    }
    @MainActor @preconcurrency public struct TextProperties: @preconcurrency Hashable {
        public var font: UIFont, color: UIColor, lineBreakMode = NSLineBreakMode.byTruncatingTail, numberOfLines = 0, adjustsFontSizeToFitWidth = false, minimumScaleFactor: CGFloat = 0, allowsDefaultTighteningForTruncation = false
        init(_ f: UIFont, _ c: UIColor) { (font, color) = (f, c) }
        public static func == (a: Self, b: Self) -> Bool { a.font == b.font && a.color == b.color && a.lineBreakMode == b.lineBreakMode && a.numberOfLines == b.numberOfLines && a.adjustsFontSizeToFitWidth == b.adjustsFontSizeToFitWidth && a.minimumScaleFactor == b.minimumScaleFactor && a.allowsDefaultTighteningForTruncation == b.allowsDefaultTighteningForTruncation }
        public func hash(into h: inout Hasher) { h.combine(font.pointSize); h.combine(numberOfLines) }
    }
    @MainActor @preconcurrency public struct ButtonProperties: @preconcurrency Hashable {
        public var primaryAction: UIAction?, menu: UIMenu?, isEnabled = true, role = UIButton.Role.normal
        public static func == (a: Self, b: Self) -> Bool { a.primaryAction === b.primaryAction && a.menu === b.menu && a.isEnabled == b.isEnabled && a.role == b.role }
        public func hash(into h: inout Hasher) { h.combine(isEnabled) }
    }
    public var image: UIImage?, imageProperties = ImageProperties()
    public var text: String? { didSet { if text != nil { attributedText = nil } } }
    public var attributedText: NSAttributedString? { didSet { if attributedText != nil { text = nil } } }
    public var textProperties: TextProperties
    public var secondaryText: String? { didSet { if secondaryText != nil { secondaryAttributedText = nil } } }
    public var secondaryAttributedText: NSAttributedString? { didSet { if secondaryAttributedText != nil { secondaryText = nil } } }
    public var secondaryTextProperties: TextProperties
    public var button = UIButton.Configuration.plain(), buttonProperties = ButtonProperties(), secondaryButton = UIButton.Configuration.plain(), secondaryButtonProperties = ButtonProperties()
    public var alignment = Alignment.center, axesPreservingSuperviewLayoutMargins = UIAxis.horizontal, directionalLayoutMargins: NSDirectionalEdgeInsets
    public var imageToTextPadding: CGFloat = 15, textToSecondaryTextPadding: CGFloat = 3, textToButtonPadding: CGFloat = 20, buttonToSecondaryButtonPadding: CGFloat = 15
    public var background = UIBackgroundConfiguration.clear()
    /// It turns a wheel in place of a picture; what it says of a search goes by what is searched for.
    fileprivate var loads = false
    private var seeks = false, sought: String?
    private init() {
        let f = UIFont.preferredFont(forTextStyle: .title2), side: CGFloat = UITraitCollection.current.preferredContentSizeCategory.isAccessibilityCategory ? 16 : 32
        directionalLayoutMargins = NSDirectionalEdgeInsets(top: 16, leading: side, bottom: 16, trailing: side)
        imageProperties.tintColor = .secondaryLabel
        imageProperties.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: UIFontMetrics.default.scaledValue(for: 48))
        textProperties = TextProperties(f.fontDescriptor.withSymbolicTraits(.traitBold).map { UIFont(descriptor: $0, size: f.pointSize) } ?? f, .label)
        secondaryTextProperties = TextProperties(.preferredFont(forTextStyle: .subheadline), .secondaryLabel)
    }
    public static func empty() -> Self { Self() }
    public static func loading() -> Self {
        var c = Self()
        (c.loads, c.text, c.imageToTextPadding) = (true, String(system: "Loading…"), 8)
        c.imageProperties.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: UIFontMetrics.default.scaledValue(for: 32))
        c.textProperties = TextProperties(.preferredFont(forTextStyle: .subheadline), .secondaryLabel)
        return c
    }
    public static func search() -> Self {
        var c = Self()
        (c.seeks, c.image, c.text, c.secondaryText) = (true, UIImage(systemName: "magnifyingglass"), String(system: "No Results", as: "configuration"), String(system: "Check the spelling or try a new search."))
        return c
    }
    public func makeContentView() -> UIView & UIContentView { UIContentUnavailableView(configuration: self) }
    public func updated(for state: any UIConfigurationState) -> Self {
        guard seeks, let s = state as? UIContentUnavailableConfigurationState, text == String(system: "No Results", as: "configuration") || sought != nil && text == sought else { return self }
        var c = self
        let t = s.searchText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        c.sought = t.isEmpty ? nil : String(system: "No Results for “{0}”", t)
        c.text = c.sought ?? String(system: "No Results", as: "configuration")
        return c
    }
    private func same(_ b: Self) -> Bool { button == b.button && buttonProperties == b.buttonProperties && secondaryButton == b.secondaryButton && secondaryButtonProperties == b.secondaryButtonProperties && loads == b.loads && seeks == b.seeks && background == b.background }
    public static func == (a: Self, b: Self) -> Bool {
        a.image === b.image && a.imageProperties == b.imageProperties && a.text == b.text && a.attributedText == b.attributedText && a.textProperties == b.textProperties && a.secondaryText == b.secondaryText && a.secondaryAttributedText == b.secondaryAttributedText
            && a.secondaryTextProperties == b.secondaryTextProperties && a.alignment == b.alignment && a.axesPreservingSuperviewLayoutMargins == b.axesPreservingSuperviewLayoutMargins && a.directionalLayoutMargins == b.directionalLayoutMargins
            && a.imageToTextPadding == b.imageToTextPadding && a.textToSecondaryTextPadding == b.textToSecondaryTextPadding && a.textToButtonPadding == b.textToButtonPadding && a.buttonToSecondaryButtonPadding == b.buttonToSecondaryButtonPadding && a.same(b)
    }
    public func hash(into h: inout Hasher) { h.combine(text); h.combine(secondaryText) }
}
@MainActor @preconcurrency public struct UIContentUnavailableConfigurationState: UIConfigurationState, @preconcurrency Hashable {
    public var traitCollection: UITraitCollection, searchText: String?
    private var more: [UIConfigurationStateCustomKey: AnyHashable] = [:]
    public init(traitCollection t: UITraitCollection) { traitCollection = t }
    public subscript(key: UIConfigurationStateCustomKey) -> AnyHashable? { get { more[key] } set { more[key] = newValue } }
}

@MainActor @preconcurrency open class UIContentUnavailableView: UIView, UIContentView {
    private var own: UIContentUnavailableConfiguration
    private let scroll = Inner(), words = UILabel(), more = UILabel(), picture = UIImageView(), wheel = UIActivityIndicatorView(style: .medium)
    private var buttons: [UIButton?] = [nil, nil]
    /// Which VoiceOver and tests hear of only where it scrolls
    private final class Inner: UIScrollView { override var part: AskedPart? { isScrollEnabled ? super.part : nil } }
    public init(configuration c: UIContentUnavailableConfiguration) {
        own = c
        super.init(frame: .zero)
        scroll.contentInsetAdjustmentBehavior = .never
        addSubview(scroll)
        show()
    }
    public required init?(coder: NSCoder) { unready("a view out of a nib") }
    open var configuration: any UIContentConfiguration { get { own } set { guard let c = newValue as? UIContentUnavailableConfiguration else { return }; if c != own { own = c; show() } } }
    open func supports(_ c: any UIContentConfiguration) -> Bool { c is UIContentUnavailableConfiguration }
    /// Whether it scrolls where there isn't room for it
    open var isScrollEnabled = false { didSet { setNeedsLayout() } }
    private func put(_ v: UIView, _ on: Bool) { if on, v.superview == nil { scroll.addSubview(v) } else if !on, v.superview != nil { v.removeFromSuperview() } }
    private func show() {
        func say(_ l: UILabel, _ t: String?, _ rich: NSAttributedString?, _ p: UIContentUnavailableConfiguration.TextProperties) {
            (l.font, l.textColor, l.numberOfLines, l.lineBreakMode, l.textAlignment) = (p.font, p.color, p.numberOfLines, p.lineBreakMode, own.alignment == .center ? .center : .natural)
            (l.adjustsFontSizeToFitWidth, l.minimumScaleFactor, l.allowsDefaultTighteningForTruncation, l.adjustsFontForContentSizeCategory) = (p.adjustsFontSizeToFitWidth, p.minimumScaleFactor, p.allowsDefaultTighteningForTruncation, true)
            if let rich { l.attributedText = rich } else { l.attributedText = nil; l.text = t }
            put(l, !(rich?.string ?? t ?? "").isEmpty)
        }
        let p = own.imageProperties
        (picture.image, picture.preferredSymbolConfiguration, picture.tintColor) = (own.image, p.preferredSymbolConfiguration, p.tintColor)
        (picture.layer.cornerRadius, picture.clipsToBounds, picture.contentMode) = (p.cornerRadius, p.cornerRadius > 0, .scaleToFill)
        put(picture, own.image != nil && !own.loads)
        put(wheel, own.loads)
        if own.loads { wheel.side = p.preferredSymbolConfiguration.flatMap { $0.pointSize > 0 ? $0.pointSize : nil }; wheel.color = p.tintColor; wheel.startAnimating() }
        say(words, own.text, own.attributedText, own.textProperties)
        say(more, own.secondaryText, own.secondaryAttributedText, own.secondaryTextProperties)
        for (i, (c, p)) in [(own.button, own.buttonProperties), (own.secondaryButton, own.secondaryButtonProperties)].enumerated() {
            guard c.title?.isEmpty == false || c.attributedTitle != nil || c.image != nil || c.showsActivityIndicator else { buttons[i]?.removeFromSuperview(); buttons[i] = nil; continue }
            let b = buttons[i] ?? UIButton(configuration: c)
            b.configuration = c
            for a in [UIControl.Event.primaryActionTriggered] { b.enumerateEventHandlers { act, _, e, _ in if e == a, let act { b.removeAction(act, for: a) } } }
            if let a = p.primaryAction { b.addAction(a, for: .primaryActionTriggered) }
            (b.menu, b.showsMenuAsPrimaryAction, b.isEnabled, b.role) = (p.menu, p.menu != nil && p.primaryAction == nil, p.isEnabled, p.role)
            buttons[i] = b
            put(b, true)
        }
        setNeedsLayout()
        setNeedsDisplay()
        invalidateIntrinsicContentSize()
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { own.background.write(into: list, bounds, self) }
    private func margins(placed: Bool = false) -> UIEdgeInsets {
        let m = own.directionalLayoutMargins, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        var e = UIEdgeInsets(top: m.top, left: flip ? m.trailing : m.leading, bottom: m.bottom, right: flip ? m.leading : m.trailing)
        let s = safeAreaInsets, kept = own.axesPreservingSuperviewLayoutMargins
        (e.top, e.bottom, e.left, e.right) = (e.top + s.top, e.bottom + s.bottom, e.left + s.left, e.right + s.right)
        if placed, let over = superview {
            let m = over.layoutMargins
            if kept.contains(.horizontal) { (e.left, e.right) = (max(e.left, m.left - frame.minX), max(e.right, m.right - (over.bounds.width - frame.maxX))) }
            if kept.contains(.vertical) { (e.top, e.bottom) = (max(e.top, m.top - frame.minY), max(e.bottom, m.bottom - (over.bounds.height - frame.maxY))) }
        }
        return e
    }
    /// Each that is there, how large it is, and the room before it: to the words of a button, if nothing is seen around them.
    private func parts(_ room: CGFloat) -> [(view: UIView, size: CGSize, gap: CGFloat)] {
        var out: [(view: UIView, size: CGSize, gap: CGFloat)] = []
        func add(_ v: UIView, _ s: CGSize, _ gap: CGFloat) { out.append((v, s, out.isEmpty ? 0 : gap)) }
        if wheel.superview != nil { add(wheel, wheel.intrinsicContentSize, 0) }
        if picture.superview != nil {
            var s = picture.whole
            // Each way for itself: what is too large is pressed into it.
            let most = own.imageProperties.maximumSize
            (s.width, s.height) = (min(s.width, most.width > 0 ? most.width : .infinity, room), min(s.height, most.height > 0 ? most.height : .infinity))
            add(picture, s, 0)
        }
        func text(_ l: UILabel, _ gap: CGFloat) { if l.superview != nil { let s = l.textRect(forBounds: CGRect(x: 0, y: 0, width: room, height: 1e5), limitedToNumberOfLines: l.numberOfLines).size; add(l, CGSize(width: min(room, s.width), height: s.height), gap) } }
        text(words, own.imageToTextPadding)
        text(more, words.superview == nil ? own.imageToTextPadding : own.textToSecondaryTextPadding)
        for (i, b) in buttons.enumerated() { if let b { let s = b.intrinsicContentSize; add(b, CGSize(width: min(room, s.width), height: s.height), (i == 1 && buttons[0] != nil ? own.buttonToSecondaryButtonPadding : own.textToButtonPadding) - bare(b).top) } }
        return out
    }
    /// The room around the words of a button that has no ground
    private func bare(_ v: UIView) -> NSDirectionalEdgeInsets { guard let c = (v as? UIButton)?.configuration, !c.hasGround else { return .zero }; return c.room(traitCollection) }
    private func high(_ all: [(view: UIView, size: CGSize, gap: CGFloat)]) -> CGFloat { all.reduce(0) { $0 + $1.size.height + $1.gap } - (all.last.map { bare($0.view).bottom } ?? 0) }
    open override func layoutSubviews() {
        super.layoutSubviews()
        scroll.frame = bounds
        let e = margins(placed: true), room = max(0, bounds.width - e.left - e.right), all = parts(room), high = high(all), px = max(1, traitCollection.displayScale)
        let free = bounds.height - e.top - e.bottom, natural = own.alignment == .natural, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        /// Whole pixels, and none of it cut off
        func snap(_ r: CGRect) -> CGRect { let x = (r.minX * px + 0.01).rounded(.down) / px, y = (r.minY * px + 0.01).rounded(.down) / px; return CGRect(x: x, y: y, width: (r.maxX * px - 0.01).rounded(.up) / px - x, height: (r.maxY * px - 0.01).rounded(.up) / px - y) }
        var y = e.top + max(0, (free - high) / 2)
        for p in all {
            y += p.gap
            let x = natural ? flip ? bounds.width - e.right - p.size.width : e.left : e.left + (room - p.size.width) / 2
            p.view.frame = snap(CGRect(x: x, y: y, width: p.size.width, height: p.size.height))
            y += p.size.height
        }
        scroll.isScrollEnabled = isScrollEnabled && high > free
        scroll.contentSize = CGSize(width: bounds.width, height: max(bounds.height, y + e.bottom))
    }
    open override var intrinsicContentSize: CGSize { let e = margins(), all = parts(.infinity); return CGSize(width: (all.map(\.size.width).max() ?? 0) + e.left + e.right, height: high(all) + e.top + e.bottom) }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { let e = margins(), all = parts(max(0, (size.width > 0 ? size.width : 1e5) - e.left - e.right)); return CGSize(width: (all.map(\.size.width).max() ?? 0) + e.left + e.right, height: high(all) + e.top + e.bottom) }
    open override func systemLayoutSizeFitting(_ t: CGSize, withHorizontalFittingPriority: UILayoutPriority, verticalFittingPriority: UILayoutPriority) -> CGSize {
        let e = margins(), w = t.width > 0 ? t.width : 1e5
        return CGSize(width: t.width > 0 ? t.width : intrinsicContentSize.width, height: high(parts(max(0, w - e.left - e.right))) + e.top + e.bottom)
    }
}

// MARK: Of a screen

/// What a screen shows when there is nothing in it, over its view
@MainActor final class Blank {
    var given: (any UIContentConfiguration)?, shown: (UIView & UIContentView)?, isStale = true
}
extension UIViewController {
    public var contentUnavailableConfiguration: (any UIContentConfiguration)? {
        get { blank?.given }
        set {
            if newValue == nil, blank == nil { return }
            let b = blank ?? Blank()
            blank = b
            b.given = newValue
            viewIfLoaded?.setNeedsLayout()
        }
    }
    public var contentUnavailableConfigurationState: UIContentUnavailableConfigurationState {
        var s = UIContentUnavailableConfigurationState(traitCollection: traitCollection)
        if navigationController != nil, let c = navigationItem.searchController, c.isActive { s.searchText = c.searchBar.text }
        return s
    }
    public func setNeedsUpdateContentUnavailableConfiguration() { let b = blank ?? Blank(); blank = b; b.isStale = true; viewIfLoaded?.setNeedsLayout() }
    /// Brought up to date as the view is laid out, and put where it can be seen of a view that scrolls
    func blanks() {
        guard let b = blank, let view = viewIfLoaded else { return }
        if b.isStale {
            b.isStale = false
            let s = contentUnavailableConfigurationState
            view.hears(.blank, { ($0.controller)?.setNeedsUpdateContentUnavailableConfiguration() }) { updateContentUnavailableConfiguration(using: s) }
        }
        guard let c = b.given?.updated(for: contentUnavailableConfigurationState) else { b.shown?.removeFromSuperview(); b.shown = nil; return }
        if let v = b.shown, v.supports(c) { v.configuration = c } else { b.shown?.removeFromSuperview(); let v = c.makeContentView(); b.shown = v; view.addSubview(v) }
        b.shown!.frame = view.bounds
        if view.subviews.last !== b.shown { view.bringSubviewToFront(b.shown!) }
    }
}
