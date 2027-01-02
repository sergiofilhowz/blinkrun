@_spi(Modules) import Foundation
import CoreGraphics

// A row of a table, and what stands over and under a section. The measures are those of Apple's simulator (iOS 27.2).

/// The thin lines of lists.
final class Hairline: UIView {
    var color = UIColor.separator, effect: UIVisualEffect?
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { write(into: list, bounds) }
    /// Made of what is below it, where the app wants that.
    func write(into list: DisplayList, _ r: CGRect) { if let effect { effect.draw(into: list, .rect(r), traitCollection) } else { list.fill(.rect(r), .color(Looks.ink(color, traitCollection))) } }
    override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false; isOpaque = false }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    override var part: AskedPart? { AskedPart(.other, []) }
}

/// What is in a cell and says where the line under it begins
@_spi(Modules) @MainActor public protocol LineStarts: UIView { var lineStart: CGFloat? { get } }
@MainActor @preconcurrency open class UITableViewCell: UIView, UIGestureRecognizerDelegate {
    @_foreign("UITableViewCellSeparatorStyle") public nonisolated enum SeparatorStyle: Int, Sendable { case none, singleLine, singleLineEtched }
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
    final class ContentView: UIView { weak var cell: UITableViewCell?; override func grew() { cell?.sizes() } }
    private let room = ContentView()
    public internal(set) var reuseIdentifier: String?
    public var contentView: UIView { room }
    private let style: CellStyle
    /// What a tap on it, or on the button at its end, leads to in a storyboard
    var leads: BoardSegue?, asks: BoardSegue?
    public init(style: CellStyle, reuseIdentifier r: String?) {
        (self.style, reuseIdentifier) = (style, r)
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        room.cell = self
        room.frame = bounds
        addSubview(room)
        isOpaque = false
    }
    public override convenience init(frame: CGRect) { self.init(style: .default, reuseIdentifier: nil); self.frame = frame }
    public required init?(coder: NSCoder) {
        (style, reuseIdentifier) = (coder.nib?.cellStyle ?? .default, coder.nib?.at["reuseIdentifier"])
        super.init(coder: coder)
        room.cell = self
        room.frame = bounds
        addSubview(room)
        isOpaque = false
        coder.nib?.read(self)
    }
    func takes(_ w: UILabel?, _ m: UILabel?, _ p: UIImageView?) { (words, more, picture) = (w, m, p); if style == .value2, !stacks { w?.textAlignment = .right } }
    open func prepareForReuse() {}

    // MARK: Words and picture
    private var words: UILabel?, more: UILabel?, picture: UIImageView?
    /// On a phone with an accessibility size what it says takes the lines that it needs, and what is else beside each other is one under the other. In a view that is alone in having such a size it isn't so.
    /// The picture stands in the first line of the words.
    private var isInLine = false, inLine = CGRect.zero
    private let stacks = UIScreen.main.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
    private func label(_ size: CGFloat, _ c: UIColor, _ a: NSTextAlignment = .natural) -> UILabel {
        let l = UILabel()
        (l.font, l.textColor, l.textAlignment) = (.preferredFont(forTextStyle: size == 17 ? .body : size == 15 ? .subheadline : .footnote), c, stacks ? .natural : a)
        l.isOfCell = true
        if stacks { l.numberOfLines = 0 }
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
    open func defaultBackgroundConfiguration() -> UIBackgroundConfiguration { .listCell().inList(isGrouped ? .grouped : .plain) }
    /// Nil where an app wants none of the system's.
    private var given: UIBackgroundConfiguration?, ownGround = false
    open var backgroundConfiguration: UIBackgroundConfiguration? {
        get { ownGround ? given : usesSystemGround ? defaultBackgroundConfiguration() : nil }
        set { (given, ownGround) = (newValue, true); if newValue != nil { backgroundColor = nil }; setNeedsDisplay(); setNeedsLayout(); dress() }
    }
    private var usesSystemGround: Bool { backgroundColor == nil && backgroundView == nil }
    open var configurationState: UICellConfigurationState {
        var s = UICellConfigurationState(traitCollection: traitCollection)
        (s.isSelected, s.isHighlighted, s.isEditing, s.isSwiped, s.isReordering, s.isDisabled) = (isSelected, isHighlighted, isEditing, isSwiped, isCarried, !isUserInteractionEnabled)
        (s.cellDragState, s.cellDropState) = (drags, aimed)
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
        hears(.configuration, { ($0 as! UITableViewCell).setNeedsUpdateConfiguration() }) { updateConfiguration(using: s); configurationUpdateHandler?(self, s) }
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
        if let own { if own.superview !== self { addSubview(own); newcomers.append(own) } } else {
            let kinds: [RowSizes.Sign] = switch type { case .none: []; case .disclosureIndicator: [.chevron]; case .detailDisclosureButton: [.chevron, .info]; case .checkmark: [.check]; case .detailButton: [.info] }
            ends = kinds.map { EndSign($0, self) }
            for e in ends { addSubview(e) }
            newcomers += ends
        }
        setNeedsLayout()
    }
    /// What has just come to its end: it is at its place at once, also while all else goes to another.
    private var newcomers: [UIView] = []
    /// A chevron, a check mark, or the button that tells more.
    final class EndSign: UIView {
        let kind: RowSizes.Sign
        private weak var cell: UITableViewCell?
        private var picture = UIImage(), sizes: RowSizes?
        private var isDown = false { didSet { alpha = isDown ? 0.3 : 1 } }
        init(_ k: RowSizes.Sign, _ c: UITableViewCell) {
            (kind, cell) = (k, c)
            super.init(frame: .zero)
            fit(RowSizes(c.traitCollection))
            isOpaque = false
            isUserInteractionEnabled = k == .info
        }
        required init?(coder: NSCoder) { nil }
        /// As large as the text around it
        func fit(_ now: RowSizes) {
            if let sizes, sizes == now { return }
            sizes = now
            picture = UIImage(systemName: kind == .chevron ? "chevron.forward" : kind == .check ? "checkmark" : "info.circle", withConfiguration: now.look(kind))!
            bounds.size = picture.size
            setNeedsDisplay()
        }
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
        override var part: AskedPart? { switch kind { case .info: AskedPart(.button, []); case .check, .chevron: AskedPart(.button, []) } }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { switch kind { case .info: (String(system: "More Info"), nil, .button); case .check: ("checkmark", nil, [.button, .notEnabled]); case .chevron: ("chevron", nil, [.button, .notEnabled]) } }
    }

    // MARK: Editing
    private var edits = false
    open var isEditing: Bool { get { edits } set { setEditing(newValue, animated: false) } }
    open func setEditing(_ e: Bool, animated: Bool) {
        guard e != edits else { return }
        let moves = animated && window != nil && UIView.areAnimationsEnabled
        if moves { layoutIfNeeded() }
        let m: StateMask = e ? .showingEditControl : []
        willTransition(to: m)
        edits = e
        furnish()
        setNeedsUpdateConfiguration()
        if moves {
            signPart.go(e ? 1 : 0)
            UIView.animate(springDuration: 0.3, bounce: 0) { layoutIfNeeded() }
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
    private var indent: CGFloat { CGFloat(indentationLevel) * indentationWidth }
    /// Measured: on a phone that lies on its side all begins four points nearer to what is kept clear than to the edge of one that stands.
    private var start: CGFloat { edits && (chooses || sign != .none || indents) ? 20 + (chooses || sign != .none ? RowSizes(traitCollection).room : RowSizes(traitCollection).empty) - near : 0 }
    /// What of that lies within the content: nothing, unless the table says that its content goes to the edge. What is in it is where it would be all the same.
    private var within: (lead: CGFloat, end: CGFloat) { table?.insetsContentViewsToSafeArea == false ? clear : (0, 0) }
    private var near: CGFloat { table?.style != .insetGrouped && clear.lead > 0 ? 4 : 0 }
    private var flips: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    /// What it leaves free where its content starts, and where it ends.
    private var clear: (lead: CGFloat, end: CGFloat) { let e = table?.free ?? (0, 0); return flips ? (e.right, e.left) : (e.left, e.right) }
    /// Where the sign and the handle are.
    var signPlace: CGRect? { edits && (chooses || sign != .none) ? {
        let z = RowSizes(traitCollection), s = z.ring, x = clear.lead - near + 20 + (z.room - s) / 2 + indent
        return CGRect(x: flips ? bounds.width - x - s : x, y: bounds.midY - s / 2 - 1 / 6, width: s, height: s)
    }() : nil }
    var handlePlace: CGRect? { hasHandle ? { let w = 25 + RowSizes(traitCollection).handle; return CGRect(x: flips ? clear.end : bounds.width - clear.end - w, y: 0, width: w, height: bounds.height) }() : nil }
    private func signs(into list: DisplayList, _ scale: CGFloat) {
        let k = signPart.now(), t = traitCollection, z = RowSizes(t)
        guard k > 0.01 else { return }
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        let side: CGFloat = flips ? -1 : 1, mid = snap(bounds.midY)
        list.layer(opacity: k)
        if let s = signPlace {
            let at = CGPoint(x: s.midX - side * 44 * (1 - k), y: mid)
            if chooses { Looks.choice(into: list, at: at, on: isSelected, tint: Looks.ink(tintColor, t), look: z.round, t) } else if sign == .insert { Looks.plus(into: list, at: at, grown: s.width / 25.667, t) } else { Looks.minus(into: list, at: at, grown: s.width / 25.667, t) }
        }
        if hasHandle {
            let free = clear.end, g = z.handle / 27, off = 20 + 13.573 * g, x = (flips ? free + off : bounds.width - free - off) + side * 44 * (1 - k)
            Looks.handle(into: list, at: CGPoint(x: x, y: mid + 0.519 * g), wide: 21.49 * g, thick: 1.404 * g, apart: 4.776 * g, t)
            if !ends.isEmpty || (edits ? editingAccessoryView : accessoryView) != nil { list.fill(.rect(CGRect(x: flips ? free + z.handle + 28 : bounds.width - free - z.handle - 29, y: 0, width: 1, height: bounds.height)), .color(Looks.ink(.separator, t))) }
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
    override var madeFor: UIView? { table }
    private var isGrouped: Bool { table.map { $0.style != .plain } ?? false }
    private var inset: UIEdgeInsets?
    /// In groups that are edited the line begins with the words where one reads from the right, and further out where one reads from the left: both measured.
    open var separatorInset: UIEdgeInsets {
        get { edges ?? table.map { t in UIEdgeInsets(top: 0, left: t.style == .insetGrouped ? edits && start > 0 ? flips ? 16 + start + indent : 16 : 20 : 20, bottom: 0, right: t.style == .insetGrouped ? 20 : max(16, t.sideRoom)) }.map { var e = $0; e.left = pictureEnd ?? e.left - near + clear.lead; e.right += clear.end; return e } ?? fresh }
        // A cell may say it in each of its layouts.
        set { if inset != newValue { inset = newValue; setNeedsLayout() } }
    }
    /// What the app gave it or its table, and that from its edges: its words begin there too, or after its picture.
    private var told: UIEdgeInsets? { inset ?? (table?.isInsetGiven == true ? table!.separatorInset : nil) }
    private var edges: UIEdgeInsets? { told.map { i in
        guard let table, table.separatorInsetReference == .fromAutomaticInsets else { return i }
        let m: CGFloat = table.style == .insetGrouped ? 20 : 16
        return UIEdgeInsets(top: i.top, left: i.left + m + clear.lead, bottom: i.bottom, right: i.right + m + clear.end)
    } }
    /// Of one that is being made for a table: who changes only its left gets the table's right and eight points more. Measured.
    private var fresh: UIEdgeInsets { let i = UITableView.asking?.separatorInset ?? .zero; return UIEdgeInsets(top: 0, left: i.left + 8, bottom: 0, right: i.right + 8) }
    /// Where the words begin that come after a picture.
    private var pictureEnd: CGFloat? {
        let off = flips ? bounds.width - contentView.frame.maxX : contentView.frame.minX
        if let p = picture, p.image != nil, let w = words { if isInLine { return 15 }; return off + (flips ? contentView.bounds.width - w.frame.maxX : w.frame.minX) }
        if let c = shown as? UIListContentView, let l = content as? UIListContentConfiguration {
            if l.image != nil, let x = c.textStart { return off + x }
            // The words of a cell that is edited have moved, and with them the line of one that has a content.
            if start > 0 { return off + 16 + indent }
        }
        if let x = (shown as? any LineStarts)?.lineStart { return off + x }
        return nil
    }
    private(set) var over: Hairline?, under: Hairline?
    var rowLine: UIView? { under }
    /// The lines that it has: one over the first of a section, and one under each.
    func lines(top: Bool, bottom: Bool, whole: Bool) {
        func put(_ l: inout Hairline?, _ on: Bool, _ r: @autoclosure () -> CGRect) {
            guard on else { l?.removeFromSuperview(); l = nil; return }
            if l == nil { l = Hairline(); addSubview(l!) }
            l!.frame = r()
            // Without a colour there is none to see.
            let c = table.map { $0.separatorColor ?? .clear } ?? .separator, e = table?.separatorEffect
            if l!.color != c || l!.effect !== e { (l!.color, l!.effect) = (c, e); l!.setNeedsDisplay() }
        }
        put(&over, top, table?.style == .plain ? CGRect(origin: CGPoint(x: line.minX, y: 0), size: line.size) : CGRect(x: 0, y: 0, width: bounds.width, height: 1))
        put(&under, bottom, whole ? CGRect(x: 0, y: bounds.height - 1, width: bounds.width, height: 1) : line)
    }
    private var line: CGRect { let i = separatorInset; return CGRect(x: flips ? i.right : i.left, y: bounds.height - 1, width: max(0, bounds.width - i.left - i.right), height: 1) }
    /// Of its section
    var isLast = false
    /// The margins that the table has for its rows.
    private var side: CGFloat { table?.style == .insetGrouped ? 20 : 16 }
    override var usualMargins: NSDirectionalEdgeInsets { NSDirectionalEdgeInsets(top: 15, leading: side, bottom: 15, trailing: side) }
    /// What a row has over its words and under them stays, whatever it lies under.
    open override var layoutMargins: UIEdgeInsets { get { var m = super.layoutMargins; if insetsLayoutMarginsFromSafeArea { let e = safeAreaInsets; m.top -= e.top; m.bottom -= e.bottom }; return m } set { super.layoutMargins = newValue } }
    open override func layoutSubviews() {
        super.layoutSubviews()
        measures = true
        defer { measures = false }
        update()
        arrange(bounds.size)
        UIBackgroundConfiguration.stand(ownGround ? given : nil, in: self)
        backgroundView?.frame = bounds
        if let v = selectedBackgroundView, v.superview === self { v.frame = bounds }
        if let v = multipleSelectionBackgroundView, v.superview === self { v.frame = bounds }
        table?.lines(of: self)
    }
    /// Puts the content and what is at its ends where they belong in this size.
    private func arrange(_ size: CGSize) {
        let flip = flips, w = size.width, h = size.height, px = max(1, traitCollection.displayScale)
        func snap(_ v: CGFloat) -> CGFloat { (v * px - 0.01).rounded() / px }
        func put(_ v: UIView, _ r: CGRect) {
            let r = flip ? CGRect(x: w - r.maxX, y: r.minY, width: r.width, height: r.height) : r
            if v.frame != r { if newcomers.contains(where: { $0 === v }) { UIView.performWithoutAnimation { v.frame = r } } else { v.frame = r } }
        }
        defer { newcomers = [] }
        let free = clear
        let sizes = RowSizes(traitCollection)
        var end = w - free.end - (hasHandle ? sizes.handle + 20 : 0), held = hasHandle
        // Each has a column that is as wide as a symbol.
        // Beside the corners of a phone on its side it is four points nearer to what is kept clear than to the edge of one that stands.
        var at = w - free.end - (hasHandle ? sizes.handle + 37 : free.end > 0 ? 16 : 20)
        if let v = edits ? editingAccessoryView : accessoryView, v.superview === self {
            let s = v.frame.size
            put(v, CGRect(x: at - s.width, y: (((h - s.height) / 2) * px).rounded() / px, width: s.width, height: s.height))
            (end, held) = (at - s.width, true)
        }
        for e in ends {
            e.fit(sizes)
            let s = e.bounds.size, room = e.kind == .chevron || sizes.isLarge ? s.width : sizes.column
            put(e, CGRect(x: at - room + (room - s.width) / 2, y: snap((h - s.height) / 2 - sizes.lift(e.kind)), width: s.width, height: s.height))
            (end, held) = (at - room, true)
            at -= room + 8
        }
        if !held, let t = table, t.sideRoom > 0 { end -= t.sideRoom; held = true }
        let lead = start, m = side, x = free.lead - within.lead + lead
        if !held { end += within.end }
        put(contentView, CGRect(x: x, y: 0, width: max(0, end - x), height: h))
        let first = (lead > 0 ? 16 : m) + (shown == nil ? 0 : indent), last = held ? 8 : m, margins = UIEdgeInsets(top: 15, left: flip ? last : first, bottom: 15, right: flip ? first : last)
        if contentView.layoutMargins != margins { contentView.layoutMargins = margins }
        if let shown { shown.frame = contentView.bounds; if (content as? UIListContentConfiguration)?.image != nil { shown.layoutIfNeeded() } } else { place(contentView.bounds.size, held) }
    }
    private func ceil(_ v: CGFloat) -> CGFloat { v.rounded(.up) }
    private func has(_ l: UILabel?) -> Bool { !(l?.text ?? "").isEmpty }
    /// The words and the picture of a cell of the old kind; how high it is for them.
    @discardableResult private func place(_ size: CGSize, _ held: Bool, only: Bool = false) -> CGFloat {
        let sizes = RowSizes(traitCollection), one = sizes.one
        guard words != nil || more != nil || picture != nil else { return one }
        let flip = flips, w = size.width, h = size.height
        func put(_ v: UIView?, _ r: CGRect) { guard !only, let v else { return }; let r = flip && r != .zero ? CGRect(x: w - r.maxX, y: r.minY, width: r.width, height: r.height) : r; if v.frame != r { v.frame = r } }
        // Of one that is in no table, as measured, the words begin four points earlier.
        let indent = indent + within.lead, given = table == nil ? nil : edges.map { max(16, $0.left - clear.lead - start) }, lead = given.map { $0 + indent } ?? (start > 0 || table == nil ? 16 : 20 - near) + indent, right = held ? 8 : side + within.end
        var x = lead
        // Large words need more where a switch is.
        let extra = stacks ? ((edits ? editingAccessoryView : accessoryView) as? UISwitch)?.bounds.height ?? 0 : 0
        var tall = (stacks ? RowSizes.least : one) + extra
        if let p = picture {
            if let i = p.image {
                let symbol = i.symbolName != nil
                var s = p.intrinsicContentSize
                // One that is higher than the row gets as small as that; the row doesn't grow for it.
                if !symbol, h > 0, s.height > h { s = CGSize(width: s.width * h / s.height, height: h) }
                let left = (start > 0 ? 16 : side) + indent, column = symbol ? sizes.column : 0, at = left + (column > 0 ? (column - s.width) / 2 : 0), px = max(1, traitCollection.displayScale)
                // A symbol is put where it is lined up, which leaves out what of it is over and under the letters.
                var r = p.frame(forAlignmentRect: CGRect(x: at, y: (h - s.height) / 2 - (symbol ? 1 / 6 : 0), width: s.width, height: s.height))
                r.origin.y = stacks ? ceil((h - r.height) / 2) : (r.minY * px - 0.01).rounded() / px
                // Large words begin after it in their first line, if it isn't higher than that.
                isInLine = stacks && has(words) && s.height <= words!.font.lineHeight
                if isInLine { (inLine, words!.lead) = (r, s.width + (table?.style == .insetGrouped ? 20 : 15)) } else { put(p, r); if !only { words?.lead = 0 }; x = given.map { max($0 + indent, at + s.width + 15) } ?? max(left + column, at + s.width) + 15; if stacks { tall = max(tall, ceil(s.height + RowSizes.fold(words?.font.pointSize ?? 17) - 0.01)) } }
            } else { put(p, .zero); isInLine = false; words?.lead = 0 }
        } else if isInLine { isInLine = false; words?.lead = 0 }
        defer { if isInLine, !only, let p = picture { var r = inLine; r.origin.y = (words!.frame.minY + sizes.middle(words!.font.lineHeight) - r.height / 2).rounded(.down); put(p, r) } }
        let wide = max(0, w - x - right)
        func fit(_ l: UILabel?, _ w: CGFloat) -> CGSize { guard has(l) else { return .zero }; let s = l!.sizeThatFits(CGSize(width: w, height: 0)); return CGSize(width: min(s.width, w), height: s.height) }
        /// Words of more than one line, or of an app's own font, have less around them than one line of the usual ones has. (Of one
        /// that only the table makes large, as the phone's words aren't, nothing is known.)
        func folded(_ high: CGFloat, _ l: UILabel?) -> CGFloat { let p = l?.font.pointSize ?? 17; return high > (stacks || !sizes.isLarge ? 0 : 1.4 * p) ? ceil(high + RowSizes.fold(p) - (stacks || high > 1.4 * p ? 0.01 : 0.5)) + extra : 0 }
        let a = fit(words, style == .value2 && !stacks ? 91 : wide)
        if stacks, style == .value1 || style == .value2 {
            let b = fit(more, wide), all = a.height + b.height, y = ceil((h - all) / 2)
            put(words, CGRect(x: x, y: y, width: a.width, height: a.height))
            put(more, CGRect(x: x, y: y + a.height, width: b.width, height: b.height))
            return max(tall, folded(all, words ?? more))
        }
        switch style {
        case .default:
            if stacks { put(words, CGRect(x: x, y: ceil((h - a.height) / 2), width: a.width, height: a.height)) } else { put(words, CGRect(x: x, y: 0, width: wide, height: h)) }
            return max(tall, folded(a.height, words))
        case .value1:
            let b = fit(more, max(0, wide - a.width - 6)), y = ceil((h - a.height) / 2)
            put(words, has(words) ? CGRect(x: x, y: y, width: a.width, height: a.height) : .zero)
            put(more, has(more) ? CGRect(x: w - right - b.width, y: has(words) ? y : ceil((h - b.height) / 2), width: b.width, height: b.height) : .zero)
            return max(tall, folded(a.height, words))
        case .value2:
            let b = fit(more, max(0, w - x - 97 - right)), y = ceil((h - max(a.height, b.height)) / 2)
            put(words, has(words) ? CGRect(x: x, y: y, width: 91, height: a.height) : .zero)
            put(more, has(more) ? CGRect(x: x + 97, y: y, width: b.width, height: b.height) : .zero)
            return max(tall + sizes.pair - one, folded(max(a.height, b.height), words ?? more))
        case .subtitle:
            let b = fit(more, wide)
            guard has(more) else { put(words, CGRect(x: x, y: ceil((h - a.height) / 2), width: a.width, height: a.height)); put(more, .zero); return max(tall, folded(a.height, words)) }
            let u = sizes.under(words?.font, more?.font), all = a.height + u.gap + b.height, px = max(1, traitCollection.displayScale), y = (((h - all) / 2 - u.up) * px).rounded() / px
            put(words, CGRect(x: x, y: u.usual ? y + u.gap - sizes.gap(folds: stacks || a.height > 1.4 * (words?.font.pointSize ?? 17)) : y, width: a.width, height: a.height))
            put(more, CGRect(x: x, y: y + a.height + u.gap, width: b.width, height: b.height))
            return max(tall, ceil(all + u.room - 0.01) + extra)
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
            if shown.frame != contentView.bounds { shown.frame = contentView.bounds }
            let s = shown.systemLayoutSizeFitting(CGSize(width: wide, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
            return CGSize(width: target.width, height: max((content as? UIListContentConfiguration)?.least(traitCollection) ?? 0, s.height) + 1)
        }
        // One that is free to be higher is almost as high as any other; one that has to be nothing is as high as its line.
        if contentView.tied?.held.isEmpty == false {
            let s = contentView.systemLayoutSizeFitting(CGSize(width: wide, height: RowSizes(traitCollection).one - 2), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
            return CGSize(width: target.width, height: s.height + 1)
        }
        return CGSize(width: target.width, height: place(contentView.bounds.size, contentView.layoutMargins.right == 8, only: true))
    }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { systemLayoutSizeFitting(CGSize(width: s.width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel) }
    private var measures = false
    private func sizes() { if !measures, let table { table.grew(self) } }
    open override func invalidateIntrinsicContentSize() { super.invalidateIntrinsicContentSize(); sizes() }

    open func dragStateDidChange(_ s: DragState) {}
    /// It is on its way; something else is over the table, or would go into this one.
    var drags = UICellConfigurationState.DragState.none { didSet { if drags != oldValue { setNeedsUpdateConfiguration() } } }
    var aimed = UICellConfigurationState.DropState.none { didSet { if aimed != oldValue { setNeedsUpdateConfiguration() } } }
    open var userInteractionEnabledWhileDragging = false

    // MARK: Who asks
    override open var part: AskedPart? {
        let by = table?.sides.aside(of: self).map { $0.side.right ? -$0.side.aside.to : $0.side.aside.to } ?? 0
        func ground(_ inside: [NSObject] = [], _ by: CGFloat = 0) -> NSObject { AskedPiece(self, .other, bounds.offsetBy(dx: by, dy: 0), in: inside) }
        var inside: [NSObject] = table == nil ? [] : by == 0 ? [ground([ground()])] : [ground([], -by), ground([ground()])]
        if let s = signPlace {
            let picture = AskedPiece(self, .image, String(system: chooses ? "Circle" : sign == .insert ? "add" : "remove"), name: chooses ? isSelected ? "selected" : "circle" : sign == .insert ? "plus.circle.fill" : "minus.circle.fill", s)
            inside.append(AskedPiece(self, .button, chooses ? nil : String(system: sign == .insert ? "Insert {0}" : "Remove {0}", name), s.offsetBy(dx: 0, dy: -1), in: [picture], selected: chooses && isSelected))
        }
        // A label or a picture with nothing in it isn't there.
        if let picture, picture.image != nil, picture.superview === contentView { inside.append(picture) }
        inside += contentView.part == nil && contentView.accessibilityIdentifier == nil ? contentView.subviews.filter { !(($0 as? UILabel).map { $0 === words || $0 === more } == true && ($0 as! UILabel).text?.isEmpty != false || $0 === picture) }.flatMap { $0 is UIListContentView && $0.accessibilityIdentifier == nil ? $0.subviews : [$0] } as [NSObject] : [contentView]
        // The line over all of it is there before what is behind it.
        if let over { if over.frame.minX < 0.5 { inside.insert(over, at: 0) } else { inside.append(over) } }
        // Those without a line have one too, which nobody sees.
        if let under { inside.append(under) } else { inside.append(AskedPiece(self, .other, isLast ? CGRect(x: 0, y: bounds.height - 1, width: bounds.width, height: 1) : line, in: [])) }
        if handlePlace != nil {
            let r = CGRect(x: flips ? clear.end + 20 : bounds.width - clear.end - 47, y: 0, width: 27, height: bounds.height)
            inside.append(AskedPiece(self, .button, String(system: "Reorder {0}", name), r, in: [AskedPiece(self, .image, String(system: "drag"), name: "line.horizontal.3", CGRect(x: r.minX, y: ((r.midY - 7) * 3).rounded() / 3, width: 27, height: 15))]))
        }
        if let v = edits ? editingAccessoryView : accessoryView { inside.append(v) }
        inside += ends.reversed() as [NSObject]
        var p = AskedPart(.cell, inside, byPlace: table != nil)
        p.aside = by
        // A finger that is sent to a row goes to its sign.
        if edits, !chooses, sign != .none, let s = signPlace { p.point = convert(CGPoint(x: s.midX, y: s.midY), to: nil) }
        return p
    }
    /// What a switch in it is called
    var title: String? { words?.text ?? Self.first(in: contentView) }
    private static func first(in v: UIView) -> String? { for one in v.subviews where !one.isHidden { if let s = (one as? UILabel)?.text ?? first(in: one), !s.isEmpty { return s } }; return nil }
    /// What is read of it: all its words.
    private var name: String {
        func look(_ v: UIView) -> [String] { v.isHidden ? [] : v.isAccessibilityElement ? [v.accessibilityLabel].compactMap { $0 } : v.subviews.flatMap(look) }
        return accessibilityLabel ?? look(contentView).filter { !$0.isEmpty }.joined(separator: String(system: ", "))
    }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { nil }
    open override var accessibilityTraits: UIAccessibilityTraits { get { var t = super.accessibilityTraits; if isSelected || accessoryType == .checkmark { t.insert(.selected) }; return t } set { super.accessibilityTraits = newValue } }
}

extension Looks {
    /// Green and round, with a cross: puts a row in.
    static func plus(into list: DisplayList, at p: CGPoint, grown k: CGFloat = 1, _ t: UITraitCollection) {
        list.fill(.path(CGPath(ellipseIn: CGRect(x: p.x - 10.833 * k, y: p.y - 10.833 * k, width: 21.667 * k, height: 21.667 * k), transform: nil)), .color(ink(.systemGreen, t)))
        for s in [CGSize(width: 11 * k, height: 1.667 * k), CGSize(width: 1.667 * k, height: 11 * k)] { list.fill(capsule(CGRect(x: p.x - s.width / 2, y: p.y - s.height / 2, width: s.width, height: s.height)), .color(CGColor(gray: 1, alpha: 1))) }
    }
    /// A ring, and a filled one with a check where the row is chosen.
    @_spi(Modules) public static func choice(into list: DisplayList, at p: CGPoint, on: Bool, tint: CGColor, isOnTint: Bool = false, look: Symbol.Look = Symbol.Look(size: 17, scale: .large), _ t: UITraitCollection) {
        let name = on ? "checkmark.circle.fill" : "circle", s = Symbol(name), size = s.size(look), k = size.width * 9 / 25.667
        // The check is white, and no hole in the disc. On a ground of the tint the disc is white, and the check a hole.
        if on, !isOnTint { list.fill(.path(CGPath(ellipseIn: CGRect(x: p.x - k, y: p.y - k, width: 2 * k, height: 2 * k), transform: nil)), .color(CGColor(gray: 1, alpha: 1))) }
        s.write(into: list, in: CGRect(x: p.x - size.width / 2, y: p.y - size.height / 2, width: size.width, height: size.height), look: look, .color(on ? isOnTint ? CGColor(gray: 1, alpha: 1) : tint : ink(.tertiaryLabel, t)))
    }
}

// MARK: Over and under a section

@MainActor @preconcurrency open class UITableViewHeaderFooterView: UIView {
    public internal(set) var reuseIdentifier: String?
    public let contentView = UIView()
    public init(reuseIdentifier r: String?) {
        reuseIdentifier = r
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 28))
        addSubview(contentView)
        isOpaque = false
    }
    public convenience override init(frame: CGRect) { self.init(reuseIdentifier: nil); self.frame = frame }
    public required init?(coder: NSCoder) { super.init(coder: coder); addSubview(contentView); sendSubviewToBack(contentView); isOpaque = false }
    open func prepareForReuse() {}
    weak var table: UITableView?
    override var madeFor: UIView? { table }
    /// Whether it is under the section, and whether the table made it, for a title.
    /// Words that an app gave it before have a header's letters until then.
    var isFoot = false { didSet { if isFoot != oldValue, let words, words.font == usual(oldValue) { words.font = usual(isFoot) } } }
    var isOwn = false
    private func usual(_ foot: Bool) -> UIFont { foot ? Self.small : .preferredFont(forTextStyle: .headline, compatibleWith: UIScreen.main.traitCollection).evenLines }
    private var words: UILabel?, more: UILabel?
    var hasWords: Bool { words?.text?.isEmpty == false }
    public var textLabel: UILabel? {
        if words == nil, content == nil {
            let l = UILabel()
            // They go with what the phone has for its text, and not with a view that has another.
            (l.font, l.textColor, l.numberOfLines) = (usual(isFoot), .secondaryLabel, table?.style == .plain ? 1 : 0)
            contentView.addSubview(l)
            words = l
        }
        return words
    }
    /// Small, in lines that are 16 points high
    private static var small: UIFont { let f = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: UIScreen.main.traitCollection).pointSize); return f.spread((f.lineHeight + 0.4).rounded(.up) - f.lineHeight).evenLines }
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
    open var backgroundConfiguration: UIBackgroundConfiguration? { didSet { setNeedsDisplay(); setNeedsLayout() } }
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
    override var usualMargins: NSDirectionalEdgeInsets { let own = table?.style == .insetGrouped ? 16 + side : side; return NSDirectionalEdgeInsets(top: 8, leading: own, bottom: 8, trailing: own) }
    open override func layoutSubviews() {
        super.layoutSubviews()
        if isStale { isStale = false; let s = configurationState; hears(.configuration, { ($0 as! UITableViewHeaderFooterView).setNeedsUpdateConfiguration() }) { updateConfiguration(using: s); configurationUpdateHandler?(self, s) } }
        UIBackgroundConfiguration.stand(backgroundConfiguration, in: self)
        backgroundView?.frame = bounds
        arrange()
    }
    /// What it leaves free beside its content
    private var sides: (left: CGFloat, right: CGFloat) {
        guard let t = table else { return (0, 0) }
        return t.style == .insetGrouped ? (16 + t.safeAreaInsets.left, 16 + t.safeAreaInsets.right) : t.insetsContentViewsToSafeArea ? t.free : (0, 0)
    }
    private func contentWidth(_ w: CGFloat) -> CGFloat { max(0, w - sides.left - sides.right) }
    private func arrange() {
        let flip = effectiveUserInterfaceLayoutDirection == .rightToLeft, h = bounds.height
        contentView.frame = CGRect(x: sides.left, y: 0, width: contentWidth(bounds.width), height: h)
        let m = UIEdgeInsets(top: 0, left: side, bottom: 0, right: side)
        if contentView.layoutMargins != m { contentView.layoutMargins = m }
        if let shown { shown.frame = contentView.bounds; return }
        let w = contentView.bounds.width
        guard let l = words, !(l.text ?? "").isEmpty else { return }
        // The words stand over the rows, and under them; at the very edge of what is kept clear on a phone that lies on its side.
        let lies = table?.style != .insetGrouped && sides.left + sides.right > 0, side = lies ? 0 : side
        let room = w - side - 20
        var s = l.textRect(forBounds: CGRect(x: 0, y: 0, width: room, height: 1e4), limitedToNumberOfLines: l.numberOfLines).size
        let plain = table?.style == .plain, high = plain ? s.height.rounded(.up) : s.height, many = high > 1.8 * (l.font?.lineHeight ?? 0)
        if plain { s.width.round(.up) }
        let y: CGFloat = plain ? isFoot ? 6 : 4 : isFoot ? many ? 22 / 3.0 : 23 / 3.0 : h - (many ? 6 : 19 / 3.0) - high
        l.frame = CGRect(x: flip && !lies ? w - side - min(s.width, room) : side, y: y, width: min(s.width, room), height: high)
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
    func words(_ w: CGFloat) -> CGFloat { textLabel?.sizeThatFits(CGSize(width: contentWidth(w) - side - 20, height: 0)).height ?? 0 }
    /// Its words take all of it.
    override open var part: AskedPart? { table?.still != nil && again != nil ? AskedPart(.other, [again!], symbol: words?.text) : AskedPart(.other, words.flatMap { l in (l.text ?? "").isEmpty ? nil : [AskedPiece(self, .staticText, l.text, name: l.accessibilityIdentifier, bounds)] } ?? contentView.subviews as [NSObject]) }
    /// It is there a second time, by itself.
    var again: NSObject? { words.flatMap { $0.text }.map { AskedPiece(self, .other, $0, contentView.frame) } }
}
