import CoreGraphics

// A row of a table, and what stands over and under a section. The measures are those of Apple's simulator (iOS 27.2).

/// The thin lines of lists.
final class Hairline: UIView {
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { list.fill(.rect(bounds), .color(Looks.ink(.separator, traitCollection))) }
    override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false; isOpaque = false }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    override var part: AskedPart? { AskedPart(.other, []) }
}

@MainActor @preconcurrency open class UITableViewCell: UIView, UIGestureRecognizerDelegate {
    @_foreign public nonisolated enum CellStyle: Int, Sendable { case `default`, value1, value2, subtitle }
    @_foreign public nonisolated enum SelectionStyle: Int, Sendable { case none, blue, gray, `default` }
    @_foreign public nonisolated enum FocusStyle: Int, Sendable { case `default`, custom }
    @_foreign public nonisolated enum EditingStyle: Int, Sendable { case none, delete, insert }
    @_foreign public nonisolated enum AccessoryType: Int, Sendable { case none, disclosureIndicator, detailDisclosureButton, checkmark, detailButton }
    @_foreign("UITableViewCellDragState") public nonisolated enum DragState: Int, Sendable { case none, lifting, dragging }
    @_foreign public nonisolated struct StateMask: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let showingEditControl = Self(rawValue: 1), showingDeleteConfirmation = Self(rawValue: 2)
    }
    /// Says when what is in it may need another height.
    final class Room: UIView { weak var cell: UITableViewCell?; override func grew() { cell?.sizes() } }
    private let room = Room()
    public let reuseIdentifier: String?
    public var contentView: UIView { room }
    private let style: CellStyle
    public init(style: CellStyle, reuseIdentifier r: String?) {
        (self.style, reuseIdentifier) = (style, r)
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        room.cell = self
        room.frame = bounds
        addSubview(room)
        isOpaque = false
    }
    public override init(frame: CGRect) {
        (style, reuseIdentifier) = (.default, nil)
        super.init(frame: frame)
        room.cell = self
        room.frame = bounds
        addSubview(room)
        isOpaque = false
    }
    public required init?(coder: NSCoder) { unready("a cell out of a nib") }
    open func prepareForReuse() {}

    // MARK: Words and picture
    private var words: UILabel?, more: UILabel?, picture: UIImageView?
    private func label(_ size: CGFloat, _ c: UIColor, _ a: NSTextAlignment = .natural) -> UILabel {
        let l = UILabel()
        (l.font, l.textColor, l.textAlignment) = (.preferredFont(forTextStyle: size == 17 ? .body : size == 15 ? .subheadline : .footnote), c, a)
        contentView.addSubview(l)
        return l
    }
    public var textLabel: UILabel? {
        if words == nil, content == nil { words = style == .value2 ? label(13, .tintColor, .right) : label(17, .label) }
        return words
    }
    public var detailTextLabel: UILabel? {
        if more == nil, style != .default, content == nil { more = style == .value2 ? label(13, .label) : style == .value1 ? label(17, .secondaryLabel, .right) : label(15, .secondaryLabel) }
        return more
    }
    public var imageView: UIImageView? {
        if picture == nil, style != .value2, content == nil { let v = UIImageView(); contentView.addSubview(v); picture = v }
        return picture
    }
    open var indentationLevel = 0 { didSet { setNeedsLayout() } }
    open var indentationWidth: CGFloat = 10 { didSet { setNeedsLayout() } }

    // MARK: Configurations
    private var content: (any UIContentConfiguration)?, shown: (UIView & UIContentView)?
    open var automaticallyUpdatesContentConfiguration = true, automaticallyUpdatesBackgroundConfiguration = true
    open var contentConfiguration: (any UIContentConfiguration)? {
        get { content }
        set {
            content = newValue
            guard let newValue else { if let s = shown { s.removeFromSuperview(); shown = nil }; setNeedsLayout(); return }
            for v in [words, more, picture] as [UIView?] { v?.removeFromSuperview() }
            (words, more, picture) = (nil, nil, nil)
            apply(newValue)
        }
    }
    private func apply(_ c: any UIContentConfiguration) {
        let c = automaticallyUpdatesContentConfiguration ? c.updated(for: configurationState) : c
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
    open func defaultContentConfiguration() -> UIListContentConfiguration { switch style { case .default: .cell(); case .subtitle: .subtitleCell(); default: .valueCell() } }
    open func defaultBackgroundConfiguration() -> UIBackgroundConfiguration { .listCell().inList(grouped: isGrouped) }
    /// Nil where an app wants none of the system's.
    private var ground: UIBackgroundConfiguration?, ownGround = false
    open var backgroundConfiguration: UIBackgroundConfiguration? {
        get { ownGround ? ground : usesSystemGround ? defaultBackgroundConfiguration() : nil }
        set { (ground, ownGround) = (newValue, true); if newValue != nil { backgroundColor = nil }; setNeedsDisplay(); dress() }
    }
    private var usesSystemGround: Bool { backgroundColor == nil && backgroundView == nil }
    open var configurationState: UICellConfigurationState {
        var s = UICellConfigurationState(traitCollection: traitCollection)
        (s.isSelected, s.isHighlighted, s.isEditing, s.isSwiped, s.isReordering, s.isDisabled) = (isSelected, isHighlighted, isEditing, isSwiped, isCarried, !isUserInteractionEnabled)
        return s
    }
    public typealias ConfigurationUpdateHandler = (UITableViewCell, UICellConfigurationState) -> Void
    open var configurationUpdateHandler: ConfigurationUpdateHandler? { didSet { setNeedsUpdateConfiguration() } }
    private var isStale = false
    open func setNeedsUpdateConfiguration() { isStale = true; setNeedsLayout() }
    open func updateConfiguration(using s: UICellConfigurationState) {
        if automaticallyUpdatesContentConfiguration, let c = content { apply(c) }
        setNeedsDisplay()
        dress()
    }
    private func update() {
        guard isStale else { return }
        isStale = false
        let s = configurationState
        updateConfiguration(using: s)
        configurationUpdateHandler?(self, s)
    }
    open override func traitCollectionDidChange(_ was: UITraitCollection?) { super.traitCollectionDidChange(was); setNeedsUpdateConfiguration() }

    // MARK: What is behind it
    open var backgroundView: UIView? { didSet { swap(oldValue, backgroundView); setNeedsDisplay() } }
    open var selectedBackgroundView: UIView? { didSet { swap(oldValue, selectedBackgroundView); dress() } }
    open var multipleSelectionBackgroundView: UIView? { didSet { swap(oldValue, multipleSelectionBackgroundView); dress() } }
    private func swap(_ old: UIView?, _ new: UIView?) { old?.removeFromSuperview(); if new !== selectedBackgroundView, new !== multipleSelectionBackgroundView, let new { insertSubview(new, at: 0) }; setNeedsLayout() }
    open var selectionStyle = SelectionStyle.default { didSet { setNeedsDisplay() } }
    open var focusStyle = FocusStyle.default
    private var marks = (selected: false, down: false)
    open var isSelected: Bool { get { marks.selected } set { setSelected(newValue, animated: false) } }
    open var isHighlighted: Bool { get { marks.down } set { setHighlighted(newValue, animated: false) } }
    open func setSelected(_ s: Bool, animated: Bool) { guard s != marks.selected else { return }; marks.selected = s; marked(animated) }
    open func setHighlighted(_ h: Bool, animated: Bool) { guard h != marks.down else { return }; marks.down = h; marked(animated) }
    private func marked(_ animated: Bool) {
        setNeedsUpdateConfiguration()
        if animated, window != nil, !marks.selected, !marks.down, UIView.areAnimationsEnabled { let s = Chase(1, 14); fade = s; fade?.go(0) } else { fade = nil }
        for l in [words, more] { l?.isHighlighted = isMarked }
        picture?.isHighlighted = isMarked
        dress()
        table?.lines(around: self)
    }
    /// What is left of the colour of a row that was let go.
    private var fade: Chase?
    var isMarked: Bool { (marks.selected || marks.down) && selectionStyle != .none }
    private func dress() {
        let many = isEditing && manyBackground != nil, v = many ? manyBackground : selectedBackgroundView, other = many ? selectedBackgroundView : manyBackground
        other?.removeFromSuperview()
        guard let v else { return }
        if isMarked, v.superview == nil { insertSubview(v, at: backgroundView == nil ? 0 : 1); v.frame = bounds } else if !isMarked { v.removeFromSuperview() }
    }
    private var manyBackground: UIView? { table?.allowsMultipleSelectionDuringEditing == true || table?.allowsMultipleSelection == true ? multipleSelectionBackgroundView : nil }
    open override var backgroundColor: UIColor? { didSet { setNeedsDisplay() } }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let r = bounds, own = selectedBackgroundView != nil || manyBackground != nil
        if isSwiped, !ownGround, usesSystemGround { signs(into: list, scale); return }
        if let g = backgroundConfiguration {
            var s = configurationState
            (s.isSwiped, s.isSelected, s.isHighlighted) = (false, isMarked && !own, false)
            let now = ownGround && !automaticallyUpdatesBackgroundConfiguration ? g : g.updated(for: s)
            if let fade, fade.at > 0.004, !isMarked {
                g.write(into: list, r, self)
                s.isSelected = true
                list.layer(opacity: self.fade!.now())
                g.updated(for: s).write(into: list, r, self)
                list.restore()
            } else { now.write(into: list, r, self) }
        } else if isMarked, !own, backgroundView == nil || selectionStyle != .none { list.fill(.rect(r), .color(Looks.ink(.systemGray4, traitCollection))) }
        signs(into: list, scale)
    }

    // MARK: Ends
    open var accessoryType = AccessoryType.none { didSet { if accessoryType != oldValue { furnish() } } }
    open var editingAccessoryType = AccessoryType.none { didSet { if editingAccessoryType != oldValue { furnish() } } }
    open var accessoryView: UIView? { didSet { if accessoryView !== oldValue { furnish(old: oldValue) } } }
    open var editingAccessoryView: UIView? { didSet { if editingAccessoryView !== oldValue { furnish(old: oldValue) } } }
    /// The system's own: from the end to the start.
    private var ends: [EndSign] = []
    private func furnish(old: UIView? = nil) {
        old?.removeFromSuperview()
        let (own, other) = isEditing ? (editingAccessoryView, accessoryView) : (accessoryView, editingAccessoryView), type = isEditing ? editingAccessoryType : accessoryType
        if other !== own { other?.removeFromSuperview() }
        for e in ends { e.removeFromSuperview() }
        ends = []
        if let own { if own.superview !== self { addSubview(own) } } else {
            let kinds: [EndSign.Kind] = switch type { case .none: []; case .disclosureIndicator: [.chevron]; case .detailDisclosureButton: [.chevron, .info]; case .checkmark: [.check]; case .detailButton: [.info] }
            ends = kinds.map { EndSign($0, self) }
            for e in ends { addSubview(e) }
        }
        setNeedsLayout()
    }
    /// A chevron, a check mark, or the button that tells more.
    final class EndSign: UIView {
        enum Kind { case chevron, check, info }
        let kind: Kind
        private weak var cell: UITableViewCell?
        private let picture: UIImage
        private var isDown = false { didSet { alpha = isDown ? 0.3 : 1 } }
        init(_ k: Kind, _ c: UITableViewCell) {
            (kind, cell) = (k, c)
            switch k {
            case .chevron: picture = UIImage(systemName: "chevron.forward", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold))!
            case .check: picture = UIImage(systemName: "checkmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold))!
            case .info: picture = UIImage(systemName: "info.circle", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, scale: .large))!
            }
            super.init(frame: CGRect(origin: .zero, size: k == .chevron ? CGSize(width: 31 / 3.0, height: 14) : k == .check ? CGSize(width: 19, height: 52 / 3.0) : CGSize(width: 77 / 3.0, height: 77 / 3.0)))
            isOpaque = false
            isUserInteractionEnabled = k == .info
        }
        required init?(coder: NSCoder) { nil }
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
            let s = picture.size, r = CGRect(x: bounds.midX - s.width / 2, y: bounds.midY - s.height / 2, width: s.width, height: s.height), flip = effectiveUserInterfaceLayoutDirection == .rightToLeft && kind == .chevron
            if flip { list.save(); list.mirror(in: r) }
            seen { picture.write(into: list, in: r, tint: Looks.ink(kind == .chevron ? .tertiaryLabel : tintColor, traitCollection)) }
            if flip { list.restore() }
        }
        override func tintColorDidChange() { super.tintColorDidChange(); setNeedsDisplay() }
        override func point(inside p: CGPoint, with event: UIEvent?) -> Bool { bounds.insetBy(dx: -8, dy: -12).contains(p) }
        override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { isDown = true }
        override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { if let p = t.first?.location(in: self) { isDown = bounds.insetBy(dx: -40, dy: -40).contains(p) } }
        override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { isDown = false }
        override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { if isDown, let cell { cell.table?.asked(cell) }; isDown = false }
        override var part: AskedPart? { switch kind { case .info: AskedPart(.button, []); case .check: AskedPart(.button, [], symbol: "checkmark"); case .chevron: AskedPart(.button, [], symbol: "chevron.forward") } }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { switch kind { case .info: ("More Info", nil, .button); case .check: ("Selected", nil, .button); case .chevron: ("chevron", nil, .button) } }
    }

    // MARK: Editing
    private var edits = false
    open var isEditing: Bool { get { edits } set { setEditing(newValue, animated: false) } }
    open func setEditing(_ e: Bool, animated: Bool) {
        guard e != edits else { return }
        let m: StateMask = e ? .showingEditControl : []
        willTransition(to: m)
        edits = e
        furnish()
        setNeedsUpdateConfiguration()
        if animated, window != nil, UIView.areAnimationsEnabled {
            layoutIfNeeded()
            signPart.go(e ? 1 : 0)
        } else { signPart = Chase(e ? 1 : 0) }
        setNeedsDisplay()
        didTransition(to: m)
    }
    open func willTransition(to s: StateMask) {}
    open func didTransition(to s: StateMask) {}
    /// What the table says of its row: the sign at its start, whether it has a handle, whether it makes room for a sign it hasn't.
    private(set) var sign = EditingStyle.none
    var moves = false, indents = true, chooses = false
    open var editingStyle: EditingStyle { sign }
    open var shouldIndentWhileEditing = true { didSet { setNeedsLayout() } }
    open var showsReorderControl = false { didSet { setNeedsLayout(); setNeedsDisplay() } }
    open var showingDeleteConfirmation: Bool { isSwiped }
    func edit(_ s: EditingStyle, moves m: Bool, indents i: Bool, chooses c: Bool) {
        guard s != sign || m != moves || i != indents || c != chooses else { return }
        (sign, moves, indents, chooses) = (s, m, i, c)
        setNeedsLayout()
        setNeedsDisplay()
    }
    private var signPart = Chase(0)
    var hasHandle: Bool { edits && moves && (showsReorderControl || table?.isMovable == true) }
    private var start: CGFloat { edits && (chooses || sign != .none || indents) ? 44 : 0 }
    private var flips: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    /// Where the sign and the handle are.
    var signPlace: CGRect? { edits && (chooses || sign != .none) ? CGRect(x: flips ? bounds.width - 44.833 : 19.167, y: bounds.midY - 13, width: 25.667, height: 25.667) : nil }
    var handlePlace: CGRect? { hasHandle ? CGRect(x: flips ? 0 : bounds.width - 52, y: 0, width: 52, height: bounds.height) : nil }
    private func signs(into list: DisplayList, _ scale: CGFloat) {
        let k = signPart.now(), t = traitCollection
        guard k > 0.01 else { return }
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        let side: CGFloat = flips ? -1 : 1, mid = snap(bounds.midY)
        list.layer(opacity: k)
        if let s = signPlace {
            let at = CGPoint(x: s.midX - side * 44 * (1 - k), y: mid)
            if chooses { Looks.choice(into: list, at: at, on: isSelected, tint: Looks.ink(tintColor, t), t) } else if sign == .insert { Looks.plus(into: list, at: at, t) } else { Looks.minus(into: list, at: at, t) }
        }
        if hasHandle {
            let x = (flips ? 32.667 : bounds.width - 32.667) + side * 44 * (1 - k)
            Looks.handle(into: list, at: CGPoint(x: snap(x), y: mid), t)
            if !ends.isEmpty || (edits ? editingAccessoryView : accessoryView) != nil { list.fill(.rect(CGRect(x: snap(flips ? 55 : bounds.width - 55.667), y: 0, width: 1, height: bounds.height)), .color(Looks.ink(.separator, t))) }
        }
        list.restore()
    }
    /// It is under buttons that a finger uncovered; a finger carries it.
    var isSwiped = false { didSet { if isSwiped != oldValue { setNeedsUpdateConfiguration() } } }
    /// What the system puts under it, which goes with the row while the finger uncovers the buttons.
    var swipeGround: CGColor? { !ownGround && usesSystemGround ? Looks.ink(defaultBackgroundConfiguration().backgroundColor ?? .clear, traitCollection) : nil }
    var isCarried = false { didSet { if isCarried != oldValue { setNeedsUpdateConfiguration() } } }

    // MARK: Lines and layout
    weak var table: UITableView?
    private var isGrouped: Bool { table.map { $0.style != .plain } ?? false }
    private var inset: UIEdgeInsets?
    open var separatorInset: UIEdgeInsets {
        get { inset ?? table.map { t in t.isInsetGiven ? t.separatorInset : UIEdgeInsets(top: 0, left: t.style == .insetGrouped ? edits && start > 0 ? 16 : 20 : 20, bottom: 0, right: t.style == .insetGrouped ? 20 : 16) }.map { var e = $0; if let p = pictureEnd, table?.isInsetGiven != true { e.left = p }; return e } ?? UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 0) }
        set { inset = newValue; setNeedsLayout() }
    }
    /// Where the words begin that come after a picture
    private var pictureEnd: CGFloat? {
        if let p = picture, p.image != nil, let w = words { return w.frame.minX }
        if let c = shown as? UIListContentView, (content as? UIListContentConfiguration)?.image != nil { return c.textStart }
        return nil
    }
    private var over: Hairline?, under: Hairline?
    /// The lines that it has: one over the first of a section, and one under each.
    func lines(top: Bool, bottom: Bool, whole: Bool) {
        func put(_ l: inout Hairline?, _ on: Bool, _ r: @autoclosure () -> CGRect) {
            guard on else { l?.removeFromSuperview(); l = nil; return }
            if l == nil { l = Hairline(); addSubview(l!) }
            l!.frame = r()
        }
        let w = bounds.width, i = separatorInset, x = flips ? i.right : i.left, long = max(0, w - i.left - i.right)
        put(&over, top, CGRect(x: 0, y: 0, width: w, height: 1))
        put(&under, bottom, whole ? CGRect(x: 0, y: bounds.height - 1, width: w, height: 1) : CGRect(x: x, y: bounds.height - 1, width: long, height: 1))
    }
    /// The margins that the table has for its rows.
    private var side: CGFloat { table?.style == .insetGrouped ? 20 : 16 }
    open override var usualMargins: UIEdgeInsets { UIEdgeInsets(top: 15, left: side, bottom: 15, right: side) }
    open override func layoutSubviews() {
        super.layoutSubviews()
        measures = true
        defer { measures = false }
        update()
        arrange(bounds.size)
        backgroundView?.frame = bounds
        if let v = selectedBackgroundView, v.superview === self { v.frame = bounds }
        if let v = multipleSelectionBackgroundView, v.superview === self { v.frame = bounds }
        table?.lines(of: self)
    }
    /// Puts the content and what is at its ends where they belong in this size.
    private func arrange(_ size: CGSize) {
        let flip = flips, w = size.width, h = size.height, px = max(1, traitCollection.displayScale)
        func snap(_ v: CGFloat) -> CGFloat { (v * px - 0.01).rounded() / px }
        func put(_ v: UIView, _ r: CGRect) { let r = flip ? CGRect(x: w - r.maxX, y: r.minY, width: r.width, height: r.height) : r; if v.frame != r { v.frame = r } }
        var end = w - (hasHandle ? 56 : 0), held = false
        // Each has a column that is at least as wide as a symbol.
        var at = hasHandle ? w - 64 : w - 20
        if let v = edits ? editingAccessoryView : accessoryView, v.superview === self {
            let s = v.frame.size
            put(v, CGRect(x: at - s.width, y: snap((h - s.height) / 2), width: s.width, height: s.height))
            (end, held) = (at - s.width, true)
        }
        for e in ends {
            let s = e.bounds.size, room = e.kind == .chevron ? s.width : 24
            put(e, CGRect(x: at - room + (room - s.width) / 2, y: e.kind == .info ? snap((h - s.height) / 2 - 0.16) : snap((h - s.height) / 2), width: s.width, height: s.height))
            (end, held) = (at - room, true)
            at -= room + 8
        }
        let lead = start, m = side
        put(contentView, CGRect(x: lead, y: 0, width: max(0, end - lead), height: h))
        let margins = UIEdgeInsets(top: 15, left: flip ? held ? 8 : m : lead > 0 ? 16 : m, bottom: 15, right: flip ? lead > 0 ? 16 : m : held ? 8 : m)
        if contentView.layoutMargins != margins { contentView.layoutMargins = margins }
        if let shown { shown.frame = contentView.bounds; if (content as? UIListContentConfiguration)?.image != nil { shown.layoutIfNeeded() } } else { place(contentView.bounds.size, held) }
    }
    private func ceil(_ v: CGFloat) -> CGFloat { v.rounded(.up) }
    private func has(_ l: UILabel?) -> Bool { !(l?.text ?? "").isEmpty }
    /// The words and the picture of a cell of the old kind; how high it is for them.
    @discardableResult private func place(_ size: CGSize, _ held: Bool, only: Bool = false) -> CGFloat {
        guard words != nil || more != nil || picture != nil else { return 52 }
        let flip = flips, w = size.width, h = size.height
        func put(_ v: UIView?, _ r: CGRect) { guard !only, let v else { return }; let r = flip && r != .zero ? CGRect(x: w - r.maxX, y: r.minY, width: r.width, height: r.height) : r; if v.frame != r { v.frame = r } }
        let indent = CGFloat(indentationLevel) * indentationWidth, lead = (start > 0 ? 16 : 20) + indent, right = held ? 8 : side
        var x = lead, tall: CGFloat = 52
        if let p = picture {
            if let i = p.image {
                let s = p.intrinsicContentSize, symbol = i.symbolName != nil, left = (start > 0 ? 16 : side) + indent, at = symbol ? left + max(0, (24 - s.width) / 2) : left
                put(p, CGRect(x: at, y: (h - s.height) / 2 - (symbol ? 1 : 0), width: s.width, height: s.height))
                x = at + s.width + 16
                if !symbol { tall = max(tall, s.height + 1) }
            } else { put(p, .zero) }
        }
        let wide = max(0, w - x - right)
        func fit(_ l: UILabel?, _ w: CGFloat) -> CGSize { guard has(l) else { return .zero }; let s = l!.sizeThatFits(CGSize(width: w, height: 0)); return CGSize(width: min(s.width, w), height: s.height) }
        let a = fit(words, style == .value2 ? 91 : wide)
        switch style {
        case .default:
            put(words, CGRect(x: x, y: 0, width: wide, height: h))
            return max(tall, a.height > 24 ? a.height + 23.667 : 0)
        case .value1:
            let b = fit(more, max(0, wide - a.width - 6)), y = ceil((h - a.height) / 2)
            put(words, has(words) ? CGRect(x: x, y: y, width: a.width, height: a.height) : .zero)
            put(more, has(more) ? CGRect(x: w - right - b.width, y: has(words) ? y : ceil((h - b.height) / 2), width: b.width, height: b.height) : .zero)
            return max(tall, a.height > 24 ? a.height + 23.667 : 0)
        case .value2:
            let b = fit(more, max(0, w - x - 97 - right)), y = ceil((h - max(a.height, b.height)) / 2)
            put(words, has(words) ? CGRect(x: x, y: y, width: 91, height: a.height) : .zero)
            put(more, has(more) ? CGRect(x: x + 97, y: y, width: b.width, height: b.height) : .zero)
            return max(tall, max(a.height, b.height) > 24 ? max(a.height, b.height) + 19.333 : 0)
        case .subtitle:
            let b = fit(more, wide)
            guard has(more) else { put(words, CGRect(x: x, y: ceil((h - a.height) / 2), width: a.width, height: a.height)); put(more, .zero); return max(tall, a.height > 24 ? a.height + 23.667 : 0) }
            let all = a.height + 3 + b.height, y = ((h - all - 2.667) / 2).rounded()
            put(words, CGRect(x: x, y: y, width: a.width, height: a.height))
            put(more, CGRect(x: x, y: y + a.height + 3, width: b.width, height: b.height))
            return max(tall, ceil(all + 20))
        }
    }
    /// It is as high as its content in the width that the row has.
    open override func systemLayoutSizeFitting(_ target: CGSize, withHorizontalFittingPriority hp: UILayoutPriority, verticalFittingPriority vp: UILayoutPriority) -> CGSize {
        measures = true
        defer { measures = false }
        update()
        if bounds.width != target.width { bounds.size.width = target.width }
        arrange(CGSize(width: target.width, height: bounds.height))
        let wide = contentView.bounds.width
        if let shown {
            let s = shown.systemLayoutSizeFitting(CGSize(width: wide, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
            return CGSize(width: target.width, height: (shown is UIListContentView ? max(52, s.height) : s.height) + 1)
        }
        if contentView.subviews.contains(where: { !$0.translatesAutoresizingMaskIntoConstraints }) {
            let s = contentView.systemLayoutSizeFitting(CGSize(width: wide, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
            if s.height > 0 { return CGSize(width: target.width, height: s.height + 1) }
        }
        return CGSize(width: target.width, height: place(contentView.bounds.size, contentView.layoutMargins.right == 8, only: true))
    }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { systemLayoutSizeFitting(CGSize(width: s.width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel) }
    private var measures = false
    private func sizes() { if !measures, let table { table.grew(self) } }
    open override func invalidateIntrinsicContentSize() { super.invalidateIntrinsicContentSize(); sizes() }

    open func dragStateDidChange(_ s: DragState) {}
    open var userInteractionEnabledWhileDragging = false

    // MARK: Who asks
    override open var part: AskedPart? {
        var inside: [NSObject] = []
        if edits { inside += pieces() }
        inside += contentView.part == nil && contentView.accessibilityIdentifier == nil ? contentView.subviews as [NSObject] : [contentView]
        if let v = edits ? editingAccessoryView : accessoryView { inside.append(v) }
        inside += ends.reversed() as [NSObject]
        return AskedPart(.cell, inside)
    }
    private func pieces() -> [NSObject] {
        var all: [NSObject] = []
        let name = accessibilityLabel ?? words?.text ?? (content as? UIListContentConfiguration)?.text ?? ""
        if let s = signPlace { all.append(AskedPiece(self, chooses ? .other : .button, chooses ? nil : (sign == .insert ? "Insert " : "Remove ") + name, name: nil, s, selected: chooses && isSelected)) }
        if let h = handlePlace { all.append(AskedPiece(self, .button, "Reorder " + name, h)) }
        return all
    }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { nil }
    open override var accessibilityTraits: UIAccessibilityTraits { get { var t = super.accessibilityTraits; if isSelected { t.insert(.selected) }; return t } set { super.accessibilityTraits = newValue } }
}

extension Looks {
    /// Green and round, with a cross: puts a row in.
    static func plus(into list: DisplayList, at p: CGPoint, _ t: UITraitCollection) {
        list.fill(.path(CGPath(ellipseIn: CGRect(x: p.x - 10.833, y: p.y - 10.833, width: 21.667, height: 21.667), transform: nil)), .color(ink(.systemGreen, t)))
        for s in [CGSize(width: 11, height: 1.667), CGSize(width: 1.667, height: 11)] { list.fill(capsule(CGRect(x: p.x - s.width / 2, y: p.y - s.height / 2, width: s.width, height: s.height)), .color(CGColor(gray: 1, alpha: 1))) }
    }
    /// A ring, and a filled one with a check where the row is chosen.
    static func choice(into list: DisplayList, at p: CGPoint, on: Bool, tint: CGColor, _ t: UITraitCollection) {
        let name = on ? "checkmark.circle.fill" : "circle", look = Symbol.Look(size: 17, scale: .large), s = Symbol(name), size = s.size(look)
        s.write(into: list, in: CGRect(x: p.x - size.width / 2, y: p.y - size.height / 2, width: size.width, height: size.height), look: look, .color(on ? tint : ink(.tertiaryLabel, t)))
    }
}

// MARK: Over and under a section

@MainActor @preconcurrency open class UITableViewHeaderFooterView: UIView {
    public let reuseIdentifier: String?, contentView = UIView()
    public init(reuseIdentifier r: String?) {
        reuseIdentifier = r
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 28))
        addSubview(contentView)
        isOpaque = false
    }
    public required init?(coder: NSCoder) { unready("a header out of a nib") }
    open func prepareForReuse() {}
    weak var table: UITableView?
    /// Whether it is under the section, and whether the table made it, for a title.
    var isFoot = false, isOwn = false
    private var words: UILabel?, more: UILabel?
    public var textLabel: UILabel? {
        if words == nil, content == nil {
            let l = UILabel()
            (l.font, l.textColor, l.numberOfLines) = (isFoot ? .preferredFont(forTextStyle: .footnote) : .preferredFont(forTextStyle: .headline), .secondaryLabel, table?.style == .plain ? 1 : 0)
            contentView.addSubview(l)
            words = l
        }
        return words
    }
    public var detailTextLabel: UILabel? { if more == nil, content == nil { let l = UILabel(); (l.font, l.textColor) = (.preferredFont(forTextStyle: .footnote), .secondaryLabel); contentView.addSubview(l); more = l }; return more }
    open var backgroundView: UIView? { didSet { oldValue?.removeFromSuperview(); if let backgroundView { insertSubview(backgroundView, at: 0); setNeedsLayout() } } }
    private var content: (any UIContentConfiguration)?, shown: (UIView & UIContentView)?
    open var automaticallyUpdatesContentConfiguration = true, automaticallyUpdatesBackgroundConfiguration = true
    open var contentConfiguration: (any UIContentConfiguration)? {
        get { content }
        set {
            content = newValue
            guard let newValue else { shown?.removeFromSuperview(); shown = nil; return }
            words?.removeFromSuperview(); more?.removeFromSuperview()
            (words, more) = (nil, nil)
            let c = automaticallyUpdatesContentConfiguration ? newValue.updated(for: configurationState) : newValue
            if let shown, shown.supports(c) { shown.configuration = c } else { shown?.removeFromSuperview(); let v = c.makeContentView(); shown = v; contentView.addSubview(v) }
            setNeedsLayout()
        }
    }
    open var backgroundConfiguration: UIBackgroundConfiguration? { didSet { setNeedsDisplay() } }
    open var configurationState: UIViewConfigurationState { UIViewConfigurationState(traitCollection: traitCollection) }
    public typealias ConfigurationUpdateHandler = (UITableViewHeaderFooterView, UIViewConfigurationState) -> Void
    open var configurationUpdateHandler: ConfigurationUpdateHandler? { didSet { setNeedsUpdateConfiguration() } }
    private var isStale = false
    open func setNeedsUpdateConfiguration() { isStale = true; setNeedsLayout() }
    open func updateConfiguration(using s: UIViewConfigurationState) { if let content { contentConfiguration = content }; setNeedsDisplay() }
    open func defaultContentConfiguration() -> UIListContentConfiguration { isFoot ? .footer() : .header() }
    open func defaultBackgroundConfiguration() -> UIBackgroundConfiguration { table?.style == .plain ? .listPlainHeaderFooter() : .listGroupedHeaderFooter() }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { (automaticallyUpdatesBackgroundConfiguration ? backgroundConfiguration?.updated(for: configurationState) : backgroundConfiguration)?.write(into: list, bounds, self) }
    private var side: CGFloat { table?.style == .insetGrouped ? 20 : 16 }
    open override func layoutSubviews() {
        super.layoutSubviews()
        if isStale { isStale = false; let s = configurationState; updateConfiguration(using: s); configurationUpdateHandler?(self, s) }
        backgroundView?.frame = bounds
        arrange()
    }
    private func arrange() {
        let out: CGFloat = table?.style == .insetGrouped ? 16 : 0, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft, h = bounds.height
        contentView.frame = CGRect(x: out, y: 0, width: max(0, bounds.width - 2 * out), height: h)
        let m = UIEdgeInsets(top: 0, left: side, bottom: 0, right: side)
        if contentView.layoutMargins != m { contentView.layoutMargins = m }
        if let shown { shown.frame = contentView.bounds; return }
        let w = contentView.bounds.width
        guard let l = words, !(l.text ?? "").isEmpty else { return }
        // The words stand over the rows, and under them.
        var s = l.sizeThatFits(CGSize(width: w - 2 * side, height: 0))
        let plain = table?.style == .plain, high = plain ? s.height.rounded(.up) : s.height
        if plain { s.width.round(.up) }
        let y: CGFloat = plain ? isFoot ? 6 : 4 : isFoot ? 23 / 3.0 : h - 19 / 3.0 - high
        l.frame = CGRect(x: flip ? w - side - min(s.width, w - 2 * side) : side, y: y, width: min(s.width, w - 2 * side), height: high)
        if let more { let b = more.sizeThatFits(CGSize(width: w, height: 0)); more.frame = CGRect(x: w - side - b.width, y: l.frame.maxY - b.height, width: b.width, height: b.height) }
    }
    /// As high as its content, where that says how high it is.
    open override func systemLayoutSizeFitting(_ t: CGSize, withHorizontalFittingPriority: UILayoutPriority, verticalFittingPriority: UILayoutPriority) -> CGSize {
        if bounds.width != t.width { bounds.size.width = t.width }
        arrange()
        let wide = contentView.bounds.width
        if let shown { return CGSize(width: t.width, height: shown.systemLayoutSizeFitting(CGSize(width: wide, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height) }
        if contentView.subviews.contains(where: { !$0.translatesAutoresizingMaskIntoConstraints }) { return CGSize(width: t.width, height: contentView.systemLayoutSizeFitting(CGSize(width: wide, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height) }
        return CGSize(width: t.width, height: 0)
    }
    /// How high the words of one that the table makes are, in this width.
    func words(_ w: CGFloat) -> CGFloat { textLabel?.sizeThatFits(CGSize(width: w - 2 * side - (table?.style == .insetGrouped ? 32 : 0), height: 0)).height ?? 0 }
    override open var part: AskedPart? { AskedPart(.other, contentView.subviews as [NSObject]) }
}
