@_spi(Modules) import Foundation
@_spi(Modules) import QuartzCore
import CoreGraphics

// What a collection is made of: cells, and what stands around them. In a list a cell has lines, and signs at its ends
// (`UICellAccessory`). The measures are those of Apple's simulator (iOS 27.2).

@MainActor @preconcurrency open class UICollectionReusableView: UIView {
    public internal(set) var reuseIdentifier: String?
    /// Which one of the collection it is, and how it was last told to look.
    weak var collection: UICollectionView?
    override var madeFor: UIView? { collection }
    var key: Kept?, look: UICollectionViewLayoutAttributes?
    /// Where it waits to be used again; over which others it is; whether its corners are round.
    var pool: String?, height = 0, isShaped = false, kind = UIListEnvironment.none
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); reuseIdentifier = coder.nib?.at["reuseIdentifier"] }
    open func prepareForReuse() {}
    open func apply(_ a: UICollectionViewLayoutAttributes) {}
    open func willTransition(from: UICollectionViewLayout, to: UICollectionViewLayout) {}
    open func didTransition(from: UICollectionViewLayout, to: UICollectionViewLayout) {}
    /// How large it wants to be, where the layout only guessed that.
    open func preferredLayoutAttributesFitting(_ a: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        guard a.guesses.wide || a.guesses.high, let s = fit(a) else { return a }
        let b = a.copy() as! UICollectionViewLayoutAttributes, k = max(1, traitCollection.displayScale)
        func snap(_ v: CGFloat) -> CGFloat { (v * k - 0.01).rounded(.up) / k }
        b.size = CGSize(width: a.guesses.wide ? snap(s.width) : a.size.width, height: a.guesses.high ? snap(s.height) : a.size.height)
        return b
    }
    /// Nil where nothing in it says anything of its size.
    func fit(_ a: UICollectionViewLayoutAttributes) -> CGSize? { fit(self, a) }
    /// Where its constraints leave it free it stays as large as it is.
    func fit(_ v: UIView, _ a: UICollectionViewLayoutAttributes) -> CGSize? {
        guard v is UIStackView || v.subviews.contains(where: { !$0.translatesAutoresizingMaskIntoConstraints }) else { return nil }
        return v.systemLayoutSizeFitting(a.size, withHorizontalFittingPriority: a.guesses.wide ? .fittingSizeLevel : .required, verticalFittingPriority: a.guesses.high ? .fittingSizeLevel : .required)
    }
    /// It is there again as something else.
    func begins() {}
}

@MainActor @preconcurrency open class UICollectionViewCell: UICollectionReusableView {
    @_foreign("UICollectionViewCellDragState") public nonisolated enum DragState: Int, Sendable { case none, lifting, dragging }
    /// Says when what is in it may need another size.
    final class Room: UIView { weak var cell: UICollectionViewCell?; override func grew() { cell?.sizes() } }
    private let room = Room()
    open var contentView: UIView { room }
    public override init(frame: CGRect) {
        super.init(frame: frame)
        room.cell = self
        room.frame = bounds
        addSubview(room)
        isOpaque = false
    }
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        room.cell = self
        room.frame = bounds
        addSubview(room)
        isOpaque = false
        coder.nib?.read(self)
    }
    /// What a tap on it leads to in a storyboard
    var leads: BoardSegue?

    // MARK: What it is in
    open var isSelected = false { didSet { if isSelected != oldValue { marked() } } }
    open var isHighlighted = false { didSet { if isHighlighted != oldValue { marked() } } }
    private func marked() { setNeedsUpdateConfiguration(); dress(); collection?.lines(around: self) }
    var isMarked: Bool { isSelected || isHighlighted }
    open var backgroundView: UIView? { didSet { guard backgroundView !== oldValue else { return }; oldValue?.removeFromSuperview(); if let backgroundView { insertSubview(backgroundView, at: 0) }; setNeedsLayout(); setNeedsDisplay() } }
    open var selectedBackgroundView: UIView? { didSet { if selectedBackgroundView !== oldValue { oldValue?.removeFromSuperview(); dress() } } }
    private func dress() {
        guard let v = selectedBackgroundView else { return }
        if isMarked { if v.superview == nil { insertSubview(v, at: backgroundView == nil ? 0 : 1) }; v.frame = bounds } else { v.removeFromSuperview() }
    }
    open var configurationState: UICellConfigurationState {
        // It may be asked before it is in the list.
        var t = traitCollection
        if let k = look?.row?.look.conf.appearance.kind, t.listEnvironment != k { t = t.modifyingTraits { $0.listEnvironment = k } }
        var s = UICellConfigurationState(traitCollection: t)
        (s.isSelected, s.isHighlighted, s.isEditing, s.isSwiped, s.isReordering, s.isDisabled) = (isSelected, isHighlighted, edits, isSwiped, isCarried, !isUserInteractionEnabled)
        (s.isExpanded, s.cellDragState, s.cellDropState) = (isOpen, drags, aimed)
        return s
    }
    /// The collection is edited; what is under it is shown.
    var edits = false { didSet { if edits != oldValue { setNeedsUpdateConfiguration(); setNeedsLayout() } } }
    var isOpen: Bool { false }

    // MARK: Configurations
    private var content: (any UIContentConfiguration)?
    /// As high as a row is at least that shows this
    private(set) var least: CGFloat = 0
    private(set) var shown: (UIView & UIContentView)?
    open var automaticallyUpdatesContentConfiguration = true, automaticallyUpdatesBackgroundConfiguration = true
    open var contentConfiguration: (any UIContentConfiguration)? {
        get { content }
        set { content = newValue; if let newValue { apply(newValue) } else { shown?.removeFromSuperview(); shown = nil; setNeedsLayout() } }
    }
    private func apply(_ c: any UIContentConfiguration) {
        let c = automaticallyUpdatesContentConfiguration ? c.updated(for: configurationState) : c
        least = (c as? UIListContentConfiguration)?.least(traitCollection) ?? 0
        if let shown, shown.supports(c) { shown.configuration = c } else {
            shown?.removeFromSuperview()
            let v = c.makeContentView()
            shown = v
            v.frame = contentView.bounds
            contentView.insertSubview(v, at: 0)
        }
        sizes()
        setNeedsLayout()
    }
    private var given: UIBackgroundConfiguration?
    /// An app said what is behind it, be that nothing.
    private(set) var ownGround = false
    open var backgroundConfiguration: UIBackgroundConfiguration? {
        get { ownGround ? given : backgroundColor == nil && backgroundView == nil ? usualGround : nil }
        set { (given, ownGround) = (newValue, true); if newValue != nil { backgroundColor = nil }; setNeedsDisplay(); setNeedsLayout() }
    }
    open func defaultBackgroundConfiguration() -> UIBackgroundConfiguration { usualGround ?? .clear() }
    var usualGround: UIBackgroundConfiguration? { nil }
    public typealias ConfigurationUpdateHandler = (UICollectionViewCell, UICellConfigurationState) -> Void
    open var configurationUpdateHandler: ConfigurationUpdateHandler? { didSet { setNeedsUpdateConfiguration() } }
    private var isStale = false
    open func setNeedsUpdateConfiguration() { isStale = true; setNeedsLayout(); setNeedsDisplay() }
    open func updateConfiguration(using s: UICellConfigurationState) { if automaticallyUpdatesContentConfiguration, let c = content { apply(c) }; setNeedsDisplay() }
    func update() {
        guard isStale else { return }
        isStale = false
        let s = configurationState
        hears(.configuration, { ($0 as! UICollectionViewCell).setNeedsUpdateConfiguration() }) { updateConfiguration(using: s); configurationUpdateHandler?(self, s) }
    }
    open override func traitCollectionDidChange(_ was: UITraitCollection?) { super.traitCollectionDidChange(was); setNeedsUpdateConfiguration() }
    open override var backgroundColor: UIColor? { didSet { setNeedsDisplay() } }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let g = backgroundConfiguration else { return }
        if isSwiped, !ownGround { return }
        var s = configurationState
        // While a finger moves it aside, the buttons' own ground is under it.
        s.isSwiped = false
        (automaticallyUpdatesBackgroundConfiguration ? g.updated(for: s) : g).write(into: list, bounds, self)
    }

    // MARK: Layout
    private var measures = false
    func sizes() { if !measures { collection?.grew(self) } }
    open override func invalidateIntrinsicContentSize() { super.invalidateIntrinsicContentSize(); sizes() }
    open override func layoutSubviews() {
        super.layoutSubviews()
        measures = true
        defer { measures = false }
        update()
        arrange(bounds.size)
        UIBackgroundConfiguration.stand(ownGround ? given : nil, in: self)
        backgroundView?.frame = bounds
        if let v = selectedBackgroundView, v.superview === self { v.frame = bounds }
        shown?.frame = contentView.bounds
        collection?.lines(of: self)
    }
    /// Puts the content, and what is at its ends, where they belong in this size.
    func arrange(_ size: CGSize) { let r = CGRect(origin: .zero, size: size); if contentView.frame != r { contentView.frame = r } }
    override func fit(_ a: UICollectionViewLayoutAttributes) -> CGSize? {
        measures = true
        defer { measures = false }
        update()
        if !a.guesses.wide, bounds.width != a.size.width { bounds.size.width = a.size.width }
        arrange(CGSize(width: a.size.width, height: bounds.height))
        // How far it is from the edges counts for what its margins are.
        if let shown, shown.frame != contentView.bounds { shown.frame = contentView.bounds }
        let w = contentView.bounds.width, out = a.size.width - w, b = a.copy() as! UICollectionViewLayoutAttributes
        b.size.width = w
        guard let s = shown.map({ v in v.systemLayoutSizeFitting(CGSize(width: w, height: a.size.height), withHorizontalFittingPriority: a.guesses.wide ? .fittingSizeLevel : .required, verticalFittingPriority: a.guesses.high ? .fittingSizeLevel : .required) }) ?? fit(contentView, b) else { return nil }
        return CGSize(width: s.width + out, height: s.height)
    }

    // MARK: In a list
    /// What the list says of it, and the lines over and under it
    var row: ListRow? { look?.row }
    private(set) var over: Hairline?, under: Hairline?
    var rowLine: UIView? { under }
    /// Where its line begins and ends: the same as its words.
    var lineEnds: (CGFloat, CGFloat) { let m = row?.edge ?? 16; return (m, m) }
    private func put(_ l: inout Hairline?, _ r: CGRect?, _ c: UIColor?, _ e: UIVisualEffect?) {
        guard let r else { l?.removeFromSuperview(); l = nil; return }
        if l == nil { l = Hairline(); addSubview(l!) }
        if l!.frame != r { l!.frame = r }
        if l!.color != c || l!.effect !== e { (l!.color, l!.effect) = (c ?? .separator, e); l!.setNeedsDisplay() }
    }
    func lines(over a: CGRect?, under b: CGRect?, _ c: UIColor? = nil, _ e: UIVisualEffect? = nil) { put(&over, a, c, e); put(&under, b, c, e) }
    /// It is under buttons that a finger uncovered; a finger carries it.
    var isSwiped = false { didSet { if isSwiped != oldValue { setNeedsUpdateConfiguration() } } }
    var swipeGround: CGColor? { ownGround ? nil : usualGround.map { Looks.ink($0.backgroundColor ?? .clear, traitCollection) } }
    var isCarried = false { didSet { if isCarried != oldValue { setNeedsUpdateConfiguration(); collection?.lines(around: self) } } }
    open func dragStateDidChange(_ s: DragState) {}
    /// It is on its way; something else is over the list, or would go into this one.
    var drags = UICellConfigurationState.DragState.none { didSet { if drags != oldValue { setNeedsUpdateConfiguration() } } }
    var aimed = UICellConfigurationState.DropState.none { didSet { if aimed != oldValue { setNeedsUpdateConfiguration() } } }
    override func begins() { isStale = true }

    // MARK: Who asks
    /// What is at its ends, for who asks what is on the screen
    var pieces: [NSObject] { [] }
    override open var part: AskedPart? {
        let by = collection?.sides?.aside(of: self).map { $0.side.right ? -$0.side.aside.to : $0.side.aside.to } ?? 0
        func ground(_ inside: [NSObject] = []) -> NSObject { AskedPiece(self, .other, bounds, in: inside) }
        var inside: [NSObject] = []
        if row != nil || backgroundConfiguration != nil {
            let g = backgroundConfiguration, now = g.map { automaticallyUpdatesBackgroundConfiguration ? $0.updated(for: configurationState) : $0 }
            if by != 0 { inside.append(ground()) }
            inside.append(ground(by != 0 || now.map { ($0.backgroundColor ?? .clear).cgColor.alpha > 0 || $0.customView != nil || $0.image != nil } == true ? [ground()] : []))
        }
        // The system's own content is all that there is of it, and where nobody put anything there is none.
        let content = shown as? UIListContentView ?? contentView
        if content !== contentView || !content.subviews.isEmpty || content.accessibilityIdentifier != nil { inside.append(content.part == nil ? AskedPiece(content, .other, nil, name: content.accessibilityIdentifier, content.bounds, in: content.subviews) : content) }
        inside += pieces
        var p = AskedPart(.cell, inside)
        p.aside = by
        return p
    }
    /// What it says of itself: all that its content says, when that is the system's.
    var says: String { name }
    open override var accessibilityLabel: String? { get { super.accessibilityLabel ?? (shown is UIListContentView ? says : nil) } set { super.accessibilityLabel = newValue } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { nil }
    open override var accessibilityTraits: UIAccessibilityTraits { get { var t = super.accessibilityTraits; if isSelected || isTicked { t.insert(.selected) }; return t } set { super.accessibilityTraits = newValue } }
    /// The first of its words
    var first: String { (shown as? UIListContentView).map { $0.says } ?? name }
    /// Its sign says that it is chosen.
    var isTicked: Bool { false }
    /// What is read of it: all its words.
    var name: String {
        func look(_ v: UIView) -> [String] { v.isHidden ? [] : v.isAccessibilityElement ? [v.accessibilityLabel].compactMap { $0 } : v.subviews.flatMap(look) }
        return super.accessibilityLabel ?? look(contentView).filter { !$0.isEmpty }.joined(separator: String(system: ", "))
    }
}
extension UICollectionViewCell: Face {}

// MARK: What is at the ends of a cell in a list

/// What is as usual until an app says something: `$` is what it said.
@propertyWrapper public struct _Usual<V> {
    private let usual: V
    public var said: V?
    public init(_ u: V) { usual = u }
    public var wrappedValue: V { get { said ?? usual } set { said = newValue } }
    public var projectedValue: V? { said }
}
public struct UICellAccessory {
    public nonisolated enum DisplayedState: Sendable { case always, whenEditing, whenNotEditing }
    public nonisolated enum AccessoryType: Hashable, Sendable { case disclosureIndicator, outlineDisclosure, checkmark, delete, insert, reorder, multiselect, label, detail, popUpMenu, customView(UIView) }
    public nonisolated enum LayoutDimension: Hashable, Sendable { case actual, standard, custom(CGFloat) }
    public enum Placement {
        public typealias Position = ([UICellAccessory]) -> Int
        public static func position(before a: UICellAccessory) -> Position { { all in all.firstIndex { $0.accessoryType == a.accessoryType } ?? 0 } }
        public static func position(after a: UICellAccessory) -> Position { { all in all.lastIndex { $0.accessoryType == a.accessoryType }.map { $0 + 1 } ?? all.count } }
        case leading(displayed: DisplayedState = .always, at: Position = { $0.count }), trailing(displayed: DisplayedState = .always, at: Position = { _ in 0 })
    }
    public typealias ActionHandler = () -> Void
    public typealias MenuSelectedElementDidChangeHandler = (UIMenu) -> Void

    /// What may be said of all of them
    private struct Said { var hidden: Bool?, wide: LayoutDimension?, tint: UIColor? }
    public struct DisclosureIndicatorOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor) = (h, w, tintColor) }
    }
    public struct OutlineDisclosureOptions {
        public nonisolated enum Style: Sendable { case automatic, header, cell }
        @_Usual(.automatic) public var style: Style
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?
        public init(style s: Style? = nil, isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil) { (_style.said, _isHidden.said, _reservedLayoutWidth.said, self.tintColor) = (s, h, w, tintColor) }
    }
    public struct CheckmarkOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor) = (h, w, tintColor) }
    }
    public struct DetailOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor) = (h, w, tintColor) }
    }
    public struct DeleteOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?, backgroundColor: UIColor?
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil, backgroundColor: UIColor? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor, self.backgroundColor) = (h, w, tintColor, backgroundColor) }
    }
    public struct InsertOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?, backgroundColor: UIColor?
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil, backgroundColor: UIColor? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor, self.backgroundColor) = (h, w, tintColor, backgroundColor) }
    }
    public struct MultiselectOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?, backgroundColor: UIColor?
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil, backgroundColor: UIColor? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor, self.backgroundColor) = (h, w, tintColor, backgroundColor) }
    }
    public struct ReorderOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?; @_Usual(true) public var showsVerticalSeparator: Bool
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil, showsVerticalSeparator l: Bool? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor, _showsVerticalSeparator.said) = (h, w, tintColor, l) }
    }
    public struct PopUpMenuOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor) = (h, w, tintColor) }
    }
    public struct LabelOptions {
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?; @_Usual(.preferredFont(forTextStyle: .body)) public var font: UIFont; @_Usual(true) public var adjustsFontForContentSizeCategory: Bool
        public init(isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil, font f: UIFont? = nil, adjustsFontForContentSizeCategory g: Bool? = nil) { (_isHidden.said, _reservedLayoutWidth.said, self.tintColor, _font.said, _adjustsFontForContentSizeCategory.said) = (h, w, tintColor, f, g) }
    }
    public struct CustomViewConfiguration {
        public var customView: UIView, placement: Placement
        @_Usual(false) public var isHidden: Bool; @_Usual(.standard) public var reservedLayoutWidth: LayoutDimension; public var tintColor: UIColor?; @_Usual(false) public var maintainsFixedSize: Bool
        public init(customView: UIView, placement: Placement, isHidden h: Bool? = nil, reservedLayoutWidth w: LayoutDimension? = nil, tintColor: UIColor? = nil, maintainsFixedSize m: Bool? = nil) { (self.customView, self.placement, _isHidden.said, _reservedLayoutWidth.said, self.tintColor, _maintainsFixedSize.said) = (customView, placement, h, w, tintColor, m) }
    }

    public let accessoryType: AccessoryType
    let displayed: DisplayedState
    private let said: Said
    /// More of some of them: what is behind a sign, the words of a label, an app's own view and its place, a menu
    var ground: UIColor?, text: String?, font: UIFont?, line: Bool?, view: UIView?, place: Placement?, menu: UIMenu?, isHead = false, isFixed = false, grows = true, pressed: (() -> Void)?, changed: MenuSelectedElementDidChangeHandler?
    private init(_ t: AccessoryType, _ d: DisplayedState, _ h: Bool?, _ w: LayoutDimension?, _ c: UIColor?) { (accessoryType, displayed, said) = (t, d, Said(hidden: h, wide: w, tint: c)) }
    var isHidden: Bool { said.hidden == true }
    var tint: UIColor? { said.tint }
    var wide: LayoutDimension? { said.wide }
    var isLeading: Bool { switch accessoryType { case .delete, .insert, .multiselect: true; case .customView: { if case .leading = place! { return true }; return false }(); default: false } }

    public static func disclosureIndicator(displayed d: DisplayedState = .always, options o: DisclosureIndicatorOptions = .init()) -> Self { Self(.disclosureIndicator, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor) }
    public static func outlineDisclosure(displayed d: DisplayedState = .always, options o: OutlineDisclosureOptions = .init(), actionHandler: (() -> Void)? = nil) -> Self { var a = Self(.outlineDisclosure, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor); (a.pressed, a.isHead) = (actionHandler, o.style == .header); return a }
    public static func checkmark(displayed d: DisplayedState = .always, options o: CheckmarkOptions = .init()) -> Self { Self(.checkmark, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor) }
    public static func detail(displayed d: DisplayedState = .always, options o: DetailOptions = .init(), actionHandler: (() -> Void)? = nil) -> Self { var a = Self(.detail, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor); a.pressed = actionHandler; return a }
    public static func delete(displayed d: DisplayedState = .whenEditing, options o: DeleteOptions = .init(), actionHandler: (() -> Void)? = nil) -> Self { var a = Self(.delete, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor); (a.pressed, a.ground) = (actionHandler, o.backgroundColor); return a }
    public static func insert(displayed d: DisplayedState = .whenEditing, options o: InsertOptions = .init(), actionHandler: (() -> Void)? = nil) -> Self { var a = Self(.insert, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor); (a.pressed, a.ground) = (actionHandler, o.backgroundColor); return a }
    public static func multiselect(displayed d: DisplayedState = .whenEditing, options o: MultiselectOptions = .init()) -> Self { var a = Self(.multiselect, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor); a.ground = o.backgroundColor; return a }
    public static func reorder(displayed d: DisplayedState = .whenEditing, options o: ReorderOptions = .init()) -> Self { var a = Self(.reorder, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor); a.line = o.$showsVerticalSeparator; return a }
    public static func label(text: String, displayed d: DisplayedState = .always, options o: LabelOptions = .init()) -> Self { var a = Self(.label, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor); (a.text, a.font) = (text, o.$font); a.grows = o.adjustsFontForContentSizeCategory; return a }
    public static func popUpMenu(_ m: UIMenu, displayed d: DisplayedState = .always, options o: PopUpMenuOptions = .init(), selectedElementDidChangeHandler: MenuSelectedElementDidChangeHandler? = nil) -> Self { var a = Self(.popUpMenu, d, o.$isHidden, o.$reservedLayoutWidth, o.tintColor); (a.menu, a.changed) = (m, selectedElementDidChangeHandler); return a }
    public static func customView(configuration c: CustomViewConfiguration) -> Self {
        let d: DisplayedState = switch c.placement { case .leading(let d, _): d; case .trailing(let d, _): d }
        var a = Self(.customView(c.customView), d, c.$isHidden, c.$reservedLayoutWidth, c.tintColor)
        (a.view, a.place, a.isFixed) = (c.customView, c.placement, c.maintainsFixedSize)
        return a
    }
}

/// A sign at an end of a cell: a chevron, a check, a button, the handle that it is carried by.
final class CellSign: UIView {
    let what: UICellAccessory
    private weak var cell: UICollectionViewListCell?
    private var picture: UIImage?, sizes: RowSizes
    private var isDown = false { didSet { alpha = isDown ? 0.3 : 1 } }
    /// How far a chevron is turned, of an item whose own items are shown
    private var turn = Chase(0, 14)
    init(_ a: UICellAccessory, _ c: UICollectionViewListCell) {
        (what, cell) = (a, c)
        sizes = RowSizes(c.traitCollection)
        super.init(frame: CGRect(origin: .zero, size: Self.size(a, sizes)))
        picture = Self.symbol(a, sizes)
        if c.isOpen { turn = Chase(1, 14) }
        isOpaque = false
        isUserInteractionEnabled = ![.disclosureIndicator, .checkmark, .label, .reorder].contains(a.accessoryType)
    }
    required init?(coder: NSCoder) { nil }
    /// The symbol that it is, or for those that are drawn the one that they are as large as
    private static func symbol(_ a: UICellAccessory, _ s: RowSizes) -> UIImage? {
        let (name, look): (String, RowSizes.Sign)
        switch a.accessoryType {
        case .disclosureIndicator, .outlineDisclosure: (name, look) = ("chevron.forward", .chevron)
        case .popUpMenu: (name, look) = ("chevron.up.chevron.down", .chevron)
        case .checkmark: (name, look) = ("checkmark", .check)
        case .detail, .delete, .insert, .multiselect: (name, look) = ("info.circle", .info)
        case .reorder: (name, look) = ("line.3.horizontal", .info)
        case .label, .customView: return nil
        }
        return UIImage(systemName: name, withConfiguration: s.look(look))
    }
    static func size(_ a: UICellAccessory, _ sizes: RowSizes) -> CGSize {
        let own = symbol(a, sizes)?.size ?? .zero
        return switch a.accessoryType {
        case .disclosureIndicator, .popUpMenu: CGSize(width: sizes.chevron, height: sizes.chevron)
        case .outlineDisclosure: CGSize(width: max(44, sizes.chevron), height: max(44, sizes.chevron))
        case .checkmark, .detail, .delete, .insert, .multiselect: own
        case .reorder: CGSize(width: own.width, height: 44)
        case .label: { let f = font(a), s = NSAttributedString(string: a.text ?? "", attributes: [.font: f]).lines(font: f).size; return CGSize(width: (s.width * 3 - 0.01).rounded(.up) / 3, height: (s.height).rounded(.up)) }()
        case .customView: .zero
        }
    }
    /// As large as the words beside it
    func fit(_ now: RowSizes) {
        guard what.accessoryType != .label, !(sizes == now) else { return }
        sizes = now
        picture = Self.symbol(what, now)
        bounds.size = Self.size(what, now)
        setNeedsDisplay()
    }
    private static func font(_ a: UICellAccessory) -> UIFont { a.font ?? .preferredFont(forTextStyle: .body) }
    /// How much room it takes between the others
    static func room(_ a: UICellAccessory, _ size: CGSize, _ sizes: RowSizes) -> CGFloat {
        let column = sizes.isLarge ? 0 : sizes.column
        switch a.wide {
        case .custom(let w)?: return w
        case .standard?: return sizes.isLarge ? max(24, size.width) : column
        default: break
        }
        return switch a.accessoryType { case .disclosureIndicator, .outlineDisclosure, .popUpMenu: sizes.chevron; case .checkmark, .detail, .delete, .insert, .multiselect, .reorder: sizes.isLarge ? size.width : column; case .label, .customView: size.width }
    }
    func open(_ on: Bool, animated: Bool) { if animated { turn.go(on ? 1 : 0) } else { turn = Chase(on ? 1 : 0, 14) }; setNeedsDisplay() }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let mid = CGPoint(x: bounds.midX, y: bounds.midY), t = traitCollection, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let c = Looks.ink(what.tint ?? { switch what.accessoryType { case .disclosureIndicator, .popUpMenu: .tertiaryLabel; case .label: .secondaryLabel; default: tintColor } }(), t)
        switch what.accessoryType {
        case .delete: Looks.minus(into: list, at: mid, grown: bounds.width / 25.667, t)
        case .insert: Looks.plus(into: list, at: mid, grown: bounds.width / 25.667, t)
        case .multiselect: Looks.choice(into: list, at: mid, on: cell?.isSelected == true, tint: c, look: sizes.round, t)
        case .reorder: let k = bounds.width / 27; Looks.handle(into: list, at: CGPoint(x: mid.x, y: mid.y + 0.519 * k), wide: 21.49 * k, thick: 1.404 * k, apart: 4.776 * k, t)
        case .label: let f = Self.font(what), s = NSAttributedString(string: what.text ?? "", attributes: [.font: f]), l = s.lines(font: f); s.write(l, at: CGPoint(x: 0, y: (bounds.height - l.size.height) / 2), font: f, color: c, into: list)
        default:
            guard let picture else { return }
            let s = picture.size, r = CGRect(x: mid.x - s.width / 2, y: mid.y - s.height / 2, width: s.width, height: s.height), k = turn.now()
            list.save()
            if flip, what.accessoryType != .checkmark { list.mirror(in: r) }
            if k > 0 { list.transform(CGAffineTransform(translationX: mid.x, y: mid.y).rotated(by: k * .pi / 2).translatedBy(x: -mid.x, y: -mid.y)) }
            seen { picture.write(into: list, in: r, tint: c) }
            list.restore()
        }
    }
    override func tintColorDidChange() { super.tintColorDidChange(); setNeedsDisplay() }
    override func point(inside p: CGPoint, with event: UIEvent?) -> Bool { bounds.insetBy(dx: min(0, (bounds.width - 44) / 2), dy: min(0, (bounds.height - 44) / 2)).contains(p) }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { isDown = true }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { if let p = t.first?.location(in: self) { isDown = bounds.insetBy(dx: -40, dy: -40).contains(p) } }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { isDown = false }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { if isDown { cell?.pressed(self) }; isDown = false }
    /// It, as a test finds it: what is pressed has the words of the whole row.
    func piece(_ name: String) -> NSObject {
        let size = picture?.size ?? .zero, middle = CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2, width: size.width, height: size.height)
        func sign(_ n: String, _ r: CGRect, _ word: String? = nil) -> AskedPiece { AskedPiece(self, .image, word ?? SymbolWords.low(n), name: n, r) }
        func ring(_ n: String, _ word: String) -> AskedPiece { AskedPiece(self, .other, name, in: [sign(n, bounds, word)]) }
        switch what.accessoryType {
        case .disclosureIndicator: return AskedPiece(self, .other, nil, in: [sign("chevron.forward", middle)], enabled: false)
        case .checkmark: return sign("checkmark", bounds)
        case .detail: return ring("info.circle", "info")
        case .outlineDisclosure: return AskedPiece(self, .other, name, in: [sign("chevron.forward", cell?.isOpen == true ? CGRect(x: middle.midX - size.height / 2, y: middle.midY - size.width / 2, width: size.height, height: size.width) : middle)])
        case .popUpMenu: return AskedPiece(self, .button, name, in: [sign("chevron.up.chevron.down", middle)])
        case .label: return AskedPiece(self, .staticText, what.text)
        case .delete: return ring("minus.circle.fill", String(system: "remove"))
        case .insert: return ring("plus.circle.fill", String(system: "add"))
        case .multiselect: let on = cell?.isSelected == true; return AskedPiece(self, .other, name, in: [sign(on ? "checkmark.circle.fill" : "circle", bounds, on ? String(system: "selected") : String(system: "Circle"))], enabled: false, selected: on)
        case .reorder: return AskedPiece(self, .button, String(system: "Reorder {0}", cell?.first ?? ""), in: [AskedPiece(self, .image, String(system: "drag"), name: "line.horizontal.3", middle)])
        case .customView: return self
        }
    }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? {
        switch what.accessoryType {
        case .disclosureIndicator: ("chevron", nil, [.button, .notEnabled])
        case .checkmark: ("checkmark", nil, [.button, .notEnabled])
        case .detail: (String(system: "More Info"), nil, .button)
        case .outlineDisclosure: (cell?.isOpen == true ? String(system: "Collapse") : String(system: "Expand"), nil, .button)
        case .popUpMenu: ("Menu", nil, .button)
        case .label: (what.text, nil, .staticText)
        case .delete: (String(system: "Remove {0}", cell?.name ?? ""), nil, .button)
        case .insert: (String(system: "Insert {0}", cell?.name ?? ""), nil, .button)
        case .reorder: (String(system: "Reorder {0}", cell?.name ?? ""), nil, .button)
        default: nil
        }
    }
}

@MainActor @preconcurrency open class UICollectionViewListCell: UICollectionViewCell {
    open func defaultContentConfiguration() -> UIListContentConfiguration {
        // What kind of list it is in makes of it what it is there.
        switch row { case let r? where r.role == .foot: .footer(); case let r? where r.role == .head || r.isHeadItem: .header(); default: .cell() }
    }
    override var usualMargins: NSDirectionalEdgeInsets { let e = row?.edge ?? 8; return NSDirectionalEdgeInsets(top: 0, leading: e, bottom: 0, trailing: e) }
    override var usualGround: UIBackgroundConfiguration? { let c = defaultBackgroundConfiguration(); return row == nil ? c : c.inList(configurationState.traitCollection.listEnvironment) }
    open override func defaultBackgroundConfiguration() -> UIBackgroundConfiguration {
        switch row { case let r? where r.role == .foot: .listFooter(); case let r? where r.role == .head || r.isHeadItem: .listHeader(); default: .listCell() }
    }
    open var indentationLevel = 0 { didSet { if indentationLevel != oldValue { moved() } } }
    private var ownIndent: CGFloat?
    open var indentationWidth: CGFloat { get { ownIndent ?? (row?.look.conf.appearance == .sidebar ? 20 : 10) } set { ownIndent = newValue; moved() } }
    open var indentsAccessories = true { didSet { moved() } }
    private func moved() { sizes(); setNeedsLayout() }
    private var indent: CGFloat { CGFloat(indentationLevel) * indentationWidth }

    // MARK: Accessories
    open var accessories: [UICellAccessory] = [] { didSet { furnish() } }
    private(set) var signs: [(a: UICellAccessory, view: UIView)] = []
    private var isNew = true
    override var edits: Bool { didSet { if edits != oldValue { furnish() } } }
    private func isSeen(_ a: UICellAccessory) -> Bool { switch a.displayed { case .always: true; case .whenEditing: edits; case .whenNotEditing: !edits } }
    private func furnish() {
        var all = accessories.filter { isSeen($0) && $0.view == nil }
        // An app's own go where it says, among those at the same end.
        for a in accessories where a.view != nil && isSeen(a) {
            let mine = all.filter { $0.isLeading == a.isLeading }, at: Int = switch a.place! { case .leading(_, let at): at(mine); case .trailing(_, let at): at(mine) }
            let k = max(0, min(mine.count, at)), others = all.filter { $0.isLeading != a.isLeading }
            all = others + mine[..<k] + [a] + mine[k...]
        }
        // What takes a row away comes first, then the ring of those that are chosen.
        func rank(_ a: UICellAccessory) -> Int { switch a.accessoryType { case .delete, .insert: 0; case .multiselect: 1; default: 2 } }
        all = all.enumerated().sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }.map(\.element)
        let old = signs
        signs = all.map { a in
            if let v = a.view { return (a, v) }
            if let same = old.first(where: { $0.a.accessoryType == a.accessoryType && a.accessoryType != .label && a.pressed == nil && a.tint == nil && a.menu == nil })?.view { return (a, same) }
            return (a, CellSign(a, self))
        }
        for o in old where !signs.contains(where: { $0.view === o.view }) { o.view.removeFromSuperview() }
        for s in signs { if s.view.superview !== self { addSubview(s.view) }; s.view.isHidden = s.a.isHidden; if let c = s.a.tint { s.view.tintColor = c } }
        sizes()
        setNeedsLayout()
    }
    func again() { furnish() }
    override var isOpen: Bool { collection?.isOpen(self) ?? false }
    func opens(animated: Bool) { for s in signs where s.a.accessoryType == .outlineDisclosure { (s.view as? CellSign)?.open(isOpen, animated: animated) }; setNeedsUpdateConfiguration() }
    func pressed(_ s: CellSign) {
        if let p = s.what.pressed { return p() }
        switch s.what.accessoryType {
        case .outlineDisclosure: collection?.toggle(self)
        case .delete: collection?.reveal(self)
        case .multiselect: collection?.ring(self)
        case .popUpMenu: if let m = s.what.menu { Menus.open(m, at: s.bounds, of: s, by: s) }
        default: break
        }
    }

    private var flips: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    /// What is beside the safe part of the screen, for one that goes from edge to edge
    private var sides: (CGFloat, CGFloat) { guard let c = collection, row?.isWhole == true else { return (0, 0) }; let s = c.safeAreaInsets; return flips ? (s.right, s.left) : (s.left, s.right) }
    private var rule: Hairline?
    var handlePlace: CGRect? { signs.first { $0.a.accessoryType == .reorder && !$0.a.isHidden }.map { s in let r = s.view.frame; return CGRect(x: r.minX - 8.5, y: 0, width: 52, height: bounds.height) } }
    override func arrange(_ size: CGSize) {
        let w = size.width, h = size.height, px = max(1, traitCollection.displayScale), edge = row?.edge ?? 8, flip = flips
        func middle(_ own: CGFloat) -> CGFloat { ((h - own) / 2 * px + (own == 44 ? 0.01 : -0.01)).rounded() / px }
        let sizes = RowSizes(traitCollection)
        for s in signs { (s.view as? CellSign)?.fit(sizes) }
        func put(_ v: UIView, _ r: CGRect) { let r = flip ? CGRect(x: w - r.maxX, y: r.minY, width: r.width, height: r.height) : r; if v.frame != r { v.frame = r } }
        // All of it is in what of the screen is safe, and the cell goes on to the edges.
        let (near, far) = sides, all = w - far
        var start = near + (indentsAccessories ? indent : 0), end = all, x = start + edge, led = false
        for s in signs where s.a.isLeading {
            let own = s.a.view.map { $0.bounds.size == .zero || $0 is UIControl || $0 is UILabel ? $0.sizeThatFits(.zero) : $0.bounds.size } ?? s.view.bounds.size, room = s.a.view != nil && s.a.wide == nil ? max(24, own.width) : CellSign.room(s.a, own, sizes)
            put(s.view, CGRect(x: x + (room - own.width) / 2, y: middle(own.height), width: own.width, height: own.height))
            x += room + 16
            led = true
        }
        if led { start = x - 16 }
        if !indentsAccessories { start += indent }
        var at = all - edge
        let back = signs.filter { !$0.a.isLeading }
        var line: CGRect?
        // The handle is at the very end, whatever else there is.
        for s in back.filter({ $0.a.accessoryType == .reorder }) + back.reversed().filter({ $0.a.accessoryType != .reorder }) {
            let own = s.a.view.map { $0.bounds.size == .zero || $0 is UIControl || $0 is UILabel ? $0.sizeThatFits(.zero) : $0.bounds.size } ?? s.view.bounds.size, room = CellSign.room(s.a, own, sizes)
            let r = CGRect(x: at - room + (room - own.width) / 2, y: own.height > h ? 0 : middle(own.height), width: own.width, height: min(h, own.height))
            put(s.view, r)
            end = at - room
            at = end - 8
            if s.a.accessoryType == .reorder, s.a.line ?? (back.count > 1) { line = CGRect(x: at - 1, y: 0, width: 1, height: h); at -= 9 }
        }
        if let line { if rule == nil { rule = Hairline(); addSubview(rule!) }; put(rule!, line) } else if let r = rule { r.removeFromSuperview(); rule = nil }
        put(contentView, CGRect(x: start, y: 0, width: max(0, end - start), height: h))
        // The words begin where those of all rows do, as long as it isn't moved in farther than that.
        let lead = led ? 16 : max(0, edge + near - start), own = (shown as? UIListContentView)?.high ?? (8, 8), m = UIEdgeInsets(top: own.0, left: flip ? end < all ? 8 : edge : lead, bottom: own.1, right: flip ? lead : end < all ? 8 : edge)
        if contentView.layoutMargins != m { contentView.layoutMargins = m }
    }
    override func fit(_ a: UICollectionViewLayoutAttributes) -> CGSize? {
        // What it shows says how high it is at least, and no row is without a height.
        guard let s = super.fit(a) else { return CGSize(width: a.size.width, height: max(row?.look.isSide == true ? 44 : 52, a.size.height)) }
        return CGSize(width: s.width, height: max(shown is UIListContentView ? least : 0, s.height))
    }

    // MARK: Its line
    private var ruled: (guide: UILayoutGuide, lead: NSLayoutConstraint, trail: NSLayoutConstraint)?
    /// Where the line is. An app may tie it to something else; until then it begins where the words do.
    public var separatorLayoutGuide: UILayoutGuide {
        if let ruled { return ruled.guide }
        let g = UILayoutGuide(), ends = usualEnds
        addLayoutGuide(g)
        let all = [g.leadingAnchor.constraint(equalTo: leadingAnchor, constant: ends.0), g.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -ends.1), g.bottomAnchor.constraint(equalTo: bottomAnchor), g.heightAnchor.constraint(equalToConstant: 1 / max(1, traitCollection.displayScale))]
        for c in all { c.priority = UILayoutPriority(1) }
        NSLayoutConstraint.activate(all)
        ruled = (g, all[0], all[1])
        // It is there at once, where it would be by itself.
        let h = all[3].constant, flip = flips
        g.place = CGRect(x: flip ? ends.1 : ends.0, y: bounds.height - h, width: max(0, bounds.width - ends.0 - ends.1), height: h)
        return g
    }
    override var lineEnds: (CGFloat, CGFloat) {
        let ends = usualEnds
        guard let ruled else { return ends }
        if ruled.lead.constant != ends.0 { ruled.lead.constant = ends.0 }
        if ruled.trail.constant != -ends.1 { ruled.trail.constant = -ends.1 }
        let r = ruled.guide.layoutFrame
        return r.width > 0 ? flips ? (bounds.width - r.maxX, r.minX) : (r.minX, bounds.width - r.maxX) : ends
    }
    private var usualEnds: (CGFloat, CGFloat) {
        let m = row?.edge ?? 16, off = flips ? bounds.width - contentView.frame.maxX : contentView.frame.minX
        let words = (shown as? UIListContentView).flatMap { c in c.layoutIfNeeded(); return c.textStart.map { $0 + off } } ?? off + (flips ? contentView.layoutMargins.right : contentView.layoutMargins.left)
        // Nothing is under the last row of a card, and its line would go to the card's end.
        let whole = row.map { r in r.role != .cell || r.isLast && (r.look.isCards || r.look.conf.appearance == .grouped || r.look.conf.appearance == .sidebar) } ?? false
        return (words, whole ? 0 : m + sides.1)
    }
    override var isTicked: Bool { signs.contains { $0.a.accessoryType == .checkmark && !$0.a.isHidden } }
    override var says: String { signs.lazy.compactMap { s in s.a.isHidden ? nil : s.a.accessoryType == .delete ? "Remove {0}" : s.a.accessoryType == .insert ? "Insert {0}" : nil }.first.map { String(system: $0, name) } ?? name }
    /// The handle first, then what is at the ends, and what can be pressed there once more.
    override var pieces: [NSObject] {
        let all = signs.filter { !$0.a.isHidden }, kinds: [UICellAccessory.AccessoryType] = [.delete, .insert, .outlineDisclosure], twice = all.filter { kinds.contains($0.a.accessoryType) }
        return (all.filter { $0.a.accessoryType == .reorder } + all.filter { $0.a.accessoryType != .reorder } + twice).compactMap { s in (s.view as? CellSign).map { $0.piece(says) } ?? s.view }
    }
    override open var part: AskedPart? {
        var p = super.part
        // A finger that is sent to a row goes to its sign.
        if edits, let s = signs.first(where: { $0.a.accessoryType == .delete || $0.a.accessoryType == .insert })?.view { p?.point = s.convert(CGPoint(x: s.bounds.midX, y: s.bounds.midY), to: nil) }
        return p
    }
}
