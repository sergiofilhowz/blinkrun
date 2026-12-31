import CoreGraphics

// Buttons, switches and what turns while one waits.

@MainActor @preconcurrency open class UIButton: UIControl {
    public nonisolated enum ButtonType: Int, Sendable { case custom, system, detailDisclosure, infoLight, infoDark, contactAdd, close = 7; public static let roundedRect = Self.system }
    private var titles: [State: String] = [:], words: [State: NSAttributedString] = [:], images: [State: UIImage] = [:], grounds: [State: UIImage] = [:], colors: [State: UIColor] = [:]
    public let titleLabel: UILabel? = UILabel(), imageView: UIImageView? = UIImageView()
    open var menu: UIMenu? { didSet { if menu != nil, let i = contextMenuInteraction, i.view == nil { addInteraction(i) } } }
    open var showsMenuAsPrimaryAction = false, buttonType = ButtonType.custom
    open var contentEdgeInsets = UIEdgeInsets.zero { didSet { changed() } }
    public override init(frame: CGRect) { super.init(frame: frame); titleLabel?.font = .systemFont(ofSize: 18) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(type: ButtonType) {
        self.init(frame: .zero)
        buttonType = type
        if type != .custom { titleLabel?.font = .systemFont(ofSize: 15) }
        switch type {
        case .detailDisclosure, .infoLight, .infoDark: images[.normal] = UIImage(systemName: "info.circle")
        case .contactAdd: images[.normal] = UIImage(systemName: "plus.circle")
        case .close: images[.normal] = UIImage(systemName: "xmark.circle.fill")
        default: break
        }
    }
    public convenience init(type: ButtonType = .system, primaryAction: UIAction?) { self.init(type: type); if let primaryAction { titles[.normal] = primaryAction.title; images[.normal] = primaryAction.image; addAction(primaryAction, for: .primaryActionTriggered) } }
    private func changed() { setNeedsLayout(); invalidateIntrinsicContentSize() }
    open func setTitle(_ t: String?, for s: State) { titles[s] = t; changed() }
    open func setAttributedTitle(_ t: NSAttributedString?, for s: State) { words[s] = t; changed() }
    open func setImage(_ i: UIImage?, for s: State) { images[s] = i; changed() }
    open func setBackgroundImage(_ i: UIImage?, for s: State) { grounds[s] = i; setNeedsDisplay() }
    open func setTitleColor(_ c: UIColor?, for s: State) { colors[s] = c; changed() }
    open func title(for s: State) -> String? { titles[s] ?? titles[.normal] }
    open func attributedTitle(for s: State) -> NSAttributedString? { words[s] ?? words[.normal] }
    open func image(for s: State) -> UIImage? { images[s] ?? images[.normal] }
    open func titleColor(for s: State) -> UIColor? { colors[s] ?? colors[.normal] }
    open var currentTitle: String? { title(for: state) }
    open var currentImage: UIImage? { image(for: state) }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (currentTitle ?? attributedTitle(for: state)?.string, nil, isEnabled ? .button : [.button, .notEnabled]) }

    open override var isEnabled: Bool { didSet { changed() } }
    open override var isHighlighted: Bool { didSet { if isHighlighted != oldValue { changed() } } }
    open override var isSelected: Bool { didSet { changed() } }
    /// Brings the label and the picture to what this state says.
    private func dress() {
        guard let titleLabel, let imageView else { return }
        let system = buttonType != .custom, own = colors[state] ?? (isEnabled || !system ? colors[.normal] : nil)
        if let a = attributedTitle(for: state) { titleLabel.attributedText = a } else if titleLabel.text != currentTitle || titleLabel.attributedText != nil { titleLabel.attributedText = nil; titleLabel.text = currentTitle }
        titleLabel.textColor = own ?? (system ? (isEnabled ? tintColor : .tertiaryLabel) : .white)
        titleLabel.alpha = isHighlighted && system ? 0.2 : 1
        // The system's button shows a symbol large, unless the app said how.
        func large(_ i: UIImage) -> UIImage { let i = i.renderingMode == .automatic ? i.withRenderingMode(.alwaysTemplate) : i; return i.symbolName != nil && i.symbolLook == Symbol.Look() ? i.with(look: Symbol.Look(scale: .large)) : i }
        imageView.image = system ? currentImage.map(large) : currentImage
        imageView.tintColor = system && !isEnabled ? .tertiaryLabel : tintColor
        imageView.alpha = isHighlighted && system ? 0.2 : 1
        imageView.contentMode = .center
        for (v, shown) in [(titleLabel as UIView, !(titleLabel.text ?? titleLabel.attributedText?.string ?? "").isEmpty), (imageView, imageView.image != nil)] {
            if shown, v.superview == nil { v.isUserInteractionEnabled = false; addSubview(v) } else if !shown, v.superview != nil { v.removeFromSuperview() }
        }
    }
    private func parts() -> (image: CGSize, title: CGSize) { dress(); return (imageView?.superview == nil ? .zero : imageView!.image!.size, titleLabel?.superview == nil ? .zero : titleLabel!.intrinsicContentSize) }
    /// The picture before the title, both in the middle.
    open override func layoutSubviews() {
        super.layoutSubviews()
        let (i, t) = parts(), room = bounds.inset(by: contentEdgeInsets), w = min(t.width, max(0, room.width - i.width)), px = traitCollection.displayScale > 0 ? traitCollection.displayScale : 3
        func snap(_ v: CGFloat) -> CGFloat { (v * px).rounded() / px }
        let left = room.midX - (i.width + w) / 2
        imageView?.frame = CGRect(x: snap(left), y: snap(room.midY - i.height / 2), width: i.width, height: i.height)
        titleLabel?.frame = CGRect(x: snap(left + i.width), y: snap(room.midY - t.height / 2), width: w, height: t.height)
    }
    open override var intrinsicContentSize: CGSize {
        let (i, t) = parts(), e = contentEdgeInsets, high = max(i.height, t.height + (t.height > 0 ? 12 : 0))
        return CGSize(width: max(t.width > 0 ? 30 : 0, i.width + t.width) + e.left + e.right, height: high + e.top + e.bottom)
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { if let i = grounds[state] ?? grounds[.normal] { seen { i.write(into: list, in: bounds) } } }
}
@MainActor @preconcurrency open class UIRefreshControl: UIControl {
    public private(set) var isRefreshing = false
    open func beginRefreshing() { isRefreshing = true }
    open func endRefreshing() { isRefreshing = false }
}
@MainActor @preconcurrency open class UISwitch: UIControl {
    open var isOn = false { didSet { if oldValue != isOn { swing = nil }; setNeedsDisplay() } }
    private var swing: Swing?
    open var onTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var thumbTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open func setOn(_ on: Bool, animated: Bool) { guard on != isOn else { return }; isOn = on; if animated, window != nil, UIView.areAnimationsEnabled { swing = .toggle } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (nil, isOn ? "1" : "0", [.button, .toggleButton]) }
    /// It is always as large as it is.
    open override var intrinsicContentSize: CGSize { CGSize(width: 61, height: 28) }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { Looks.switchSize }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { Looks.toggle(into: list, at: bounds.origin, on: isOn, swing, enabled: isEnabled, tint: onTintColor?.resolvedColor(with: traitCollection).cgColor, thumb: thumbTintColor?.resolvedColor(with: traitCollection).cgColor, traitCollection) }
}
@MainActor @preconcurrency open class UIActivityIndicatorView: UIView {
    public nonisolated enum Style: Int, Sendable { case medium = 100, large }
    open var style = Style.medium { didSet { invalidateIntrinsicContentSize() } }
    open var hidesWhenStopped = true, color: UIColor! = .secondaryLabel
    public private(set) var isAnimating = false
    public init(style: Style) { self.style = style; super.init(frame: .zero) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open override var intrinsicContentSize: CGSize { style == .large ? CGSize(width: 37, height: 37) : CGSize(width: 20, height: 20) }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let s = intrinsicContentSize
        if isAnimating || !hidesWhenStopped { Looks.spinner(into: list, in: CGRect(x: bounds.midX - s.width / 2, y: bounds.midY - s.height / 2, width: s.width, height: s.height), color.resolvedColor(with: traitCollection).cgColor) }
    }
    open func startAnimating() { isAnimating = true; isHidden = false }
    open func stopAnimating() { isAnimating = false; isHidden = hidesWhenStopped }
}
