@_spi(Modules) import Foundation
@_spi(Modules) import QuartzCore
import CoreGraphics

// Rows under each other, in sections. Only the rows that are seen exist: of all others a table knows a height, or what it thinks
// one is (`Heights`), and nothing else. The measures are those of Apple's simulator (iOS 27.2).

@MainActor @preconcurrency open class UITableView: UIScrollView {
    @_foreign public nonisolated enum Style: Int, Sendable { case plain, grouped, insetGrouped }
    @_foreign public nonisolated enum ScrollPosition: Int, Sendable { case none, top, middle, bottom }
    @_foreign public nonisolated enum RowAnimation: Int, Sendable { case fade, right, left, top, bottom, none, middle, automatic = 100 }
    @_foreign public nonisolated enum SeparatorInsetReference: Int, Sendable { case fromCellEdges, fromAutomaticInsets }
    @_foreign public nonisolated enum SelfSizingInvalidation: Int, Sendable { case disabled, enabled, enabledIncludingConstraints }
    public static let automaticDimension: CGFloat = -1, indexSearch = "{search}"
    public nonisolated static let selectionDidChangeNotification = Notification.Name("UITableViewSelectionDidChangeNotification")

    /// A section: how high its rows are, and what is over and under them.
    struct Part {
        var rows: Heights, top: CGFloat = 0
        /// Room over it, and the room that is its header's and its footer's.
        var gap: CGFloat = 0, head: CGFloat = 0, foot: CGFloat = 0
        var title: String?, under: String?
        /// The delegate makes them, and whether they said how high they are.
        var asksHead = false, asksFoot = false, headIsSure = true, footIsSure = true
        var high: CGFloat { mutating get { gap + head + rows.all + foot } }
    }
    public let style: Style
    var parts: [Part]?
    /// Up to which section the places are right.
    private var sure = 0
    var cells: [IndexPath: UITableViewCell] = [:], heads: [Int: UIView] = [:], feet: [Int: UIView] = [:]
    private var pools: [String: [UITableViewCell]] = [:], nibs: [String: UINib] = [:], kinds: [String: UITableViewCell.Type] = [:]
    private var headPools: [String: [UITableViewHeaderFooterView]] = [:], headNibs: [String: UINib] = [:], headKinds: [String: UITableViewHeaderFooterView.Type] = [:]
    private(set) lazy var sides = Asides(self)
    private lazy var menus = RowMenus(self)
    open var contextMenuInteraction: UIContextMenuInteraction? { toldSays.has("tableView:contextMenuConfigurationForRowAt:point:") ? menus.interaction : nil }
    private(set) lazy var carrier = Carrier(self)
    private var laidWidth: CGFloat = 0

    /// Rows that a storyboard has all of, when no source says others
    var still: [BoardSection]?
    public init(frame: CGRect, style: Style) {
        self.style = style
        super.init(frame: frame)
        begins()
    }
    private func begins() {
        alwaysBounceVertical = true
        if backgroundColor == nil { backgroundColor = style == .plain ? .systemBackground : .systemGroupedBackground }
        has { $0.listEnvironment = style == .plain ? .plain : style == .grouped ? .grouped : .insetGrouped }
        _ = (sides, carrier)
    }
    public override convenience init(frame: CGRect) { self.init(frame: frame, style: .plain) }
    public required init?(coder: NSCoder) { style = coder.nib?.tableStyle ?? .plain; super.init(coder: coder); begins(); coder.nib?.read(self) }

    // MARK: Who tells it
    private(set) weak var source: (any UITableViewDataSource)?
    private(set) weak var told: (any UITableViewDelegate)?
    var sourceSays = Says(nil), toldSays = Says(nil)
    open var dataSource: (any UITableViewDataSource)? { get { source } set { source = newValue; sourceSays = Says(newValue); forget() } }
    open override var delegate: (any UITableViewDelegate)? { get { told } set {
        (told, toldSays) = (newValue, Says(newValue))
        super.delegate = newValue
        // It has to listen before the first finger comes.
        if toldSays.has("tableView:contextMenuConfigurationForRowAt:point:") || toldSays.has("tableView:shouldShowMenuForRowAt:") { _ = menus }
        if parts != nil { forget() }
    } }
    open weak var prefetchDataSource: (any UITableViewDataSourcePrefetching)?
    open var isPrefetchingEnabled = true
    open weak var dragDelegate: (any UITableViewDragDelegate)? { didSet { docks() } }
    open weak var dropDelegate: (any UITableViewDropDelegate)? 
    open var dragInteractionEnabled = true { didSet { docks() } }
    private(set) lazy var dock = Dock(self)
    private func docks() { dock.isOpen = dragDelegate != nil && dragInteractionEnabled; menus.isLed = dock.isOpen }
    private func forget() { guard window != nil || parts != nil else { return }; reloadData() }

    // MARK: How it looks
    open var rowHeight = automaticDimension { didSet { if rowHeight != oldValue { renew() } } }
    open var sectionHeaderHeight = automaticDimension { didSet { if sectionHeaderHeight != oldValue { renew() } } }
    open var sectionFooterHeight = automaticDimension { didSet { if sectionFooterHeight != oldValue { renew() } } }
    open var estimatedRowHeight = automaticDimension { didSet { if estimatedRowHeight != oldValue { renew() } } }
    open var estimatedSectionHeaderHeight = automaticDimension, estimatedSectionFooterHeight = automaticDimension
    /// How far apart the lines are that fill a table that is shorter than it has room for. One of groups has none, whatever it is told.
    open var fillerRowHeight: CGFloat = 0 { didSet { if style != .plain { fillerRowHeight = 0 } else if fillerRowHeight != oldValue { setNeedsLayout() } } }
    private var fillers: [Hairline] = []
    private func fills() {
        let high = fillerRowHeight == Self.automaticDimension ? guess : fillerRowHeight, i = separatorInset, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let n = high > 0 && separatorStyle != .none && all < bounds.maxY ? Int(((bounds.maxY - all) / high).rounded(.up)) : 0
        while fillers.count > n { fillers.removeLast().removeFromSuperview() }
        while fillers.count < n { let l = Hairline(); fillers.append(l); insertSubview(l, at: 0) }
        for (k, l) in fillers.enumerated() {
            let r = CGRect(x: flip ? i.right : i.left, y: all + CGFloat(k + 1) * high - 1, width: max(0, bounds.width - i.left - i.right), height: 1)
            if l.frame != r { l.frame = r }
            let c = separatorColor ?? .clear
            if l.color != c || l.effect !== separatorEffect { (l.color, l.effect) = (c, separatorEffect); l.setNeedsDisplay() }
        }
    }
    open var sectionHeaderTopPadding = automaticDimension { didSet { if sectionHeaderTopPadding != oldValue { renew() } } }
    private(set) var isInsetGiven = false
    private var inset: UIEdgeInsets?
    open var separatorInset: UIEdgeInsets { get { inset ?? UIEdgeInsets(top: 0, left: style == .insetGrouped ? 20 : 16, bottom: 0, right: 0) } set { inset = newValue; isInsetGiven = true; redress() } }
    /// Whether what the app says is from the edges, or from where its lines are by themselves.
    open var separatorInsetReference = SeparatorInsetReference.fromCellEdges { didSet { redress() } }
    /// What an app gave, from the edges
    open var separatorStyle = UITableViewCell.SeparatorStyle.singleLine { didSet { redress() } }
    open var separatorColor: UIColor? = .separator { didSet { redress() } }
    open var separatorEffect: UIVisualEffect? { didSet { redress() } }
    open var insetsContentViewsToSafeArea = true { didSet { if insetsContentViewsToSafeArea != oldValue { setNeedsLayout(); (Array(cells.values) as [UIView] + Array(heads.values) + Array(feet.values)).forEach { $0.setNeedsLayout() } } } }
    /// What its rows leave free at their sides for the corners and the camera of a phone that lies on its side: what is in them, that is. They themselves are as wide as it is, but for those with round corners.
    var free: (left: CGFloat, right: CGFloat) { let e = safeAreaInsets; return style != .insetGrouped ? (e.left, e.right) : (0, 0) }
    /// That, and what the letters at the side take
    private var wasFree: (left: CGFloat, right: CGFloat) = (0, 0)
    open var cellLayoutMarginsFollowReadableWidth = false, selfSizingInvalidation = SelfSizingInvalidation.enabled
    open var remembersLastFocusedIndexPath = false, selectionFollowsFocus = false, allowsFocus = false, allowsFocusDuringEditing = false
    open var backgroundView: UIView? { didSet { guard backgroundView !== oldValue else { return }; oldValue?.removeFromSuperview(); if let backgroundView { insertSubview(backgroundView, at: 0); setNeedsLayout() } } }
    open var tableHeaderView: UIView? { didSet { swap(oldValue, tableHeaderView); if !isPlain, (oldValue?.frame.height ?? 0 > 0) != (tableHeaderView?.frame.height ?? 0 > 0) { renew() } } }
    open var tableFooterView: UIView? { didSet { swap(oldValue, tableFooterView) } }
    private func swap(_ old: UIView?, _ new: UIView?) { if old !== new { old?.removeFromSuperview() }; if let new { addSubview(new) }; sure = 0; setNeedsLayout() }
    open var sectionIndexMinimumDisplayRowCount = 0 { didSet { setNeedsLayout() } }
    open var sectionIndexColor: UIColor? { didSet { index?.colours = indexColours } }
    open var sectionIndexBackgroundColor: UIColor? { didSet { index?.colours = indexColours } }
    open var sectionIndexTrackingBackgroundColor: UIColor? { didSet { index?.colours = indexColours } }
    private var indexColours: (UIColor?, UIColor?, UIColor?) { (sectionIndexColor, sectionIndexBackgroundColor, sectionIndexTrackingBackgroundColor) }
    /// The letters at its side; whether its source was asked for them
    private var index: SideIndex?, askedIndex = false
    /// How much the letters at its side take of its rows.
    var sideRoom: CGFloat { style == .insetGrouped || index?.superview !== self ? 0 : index!.wide }
    private func redress() { for c in cells.values { c.setNeedsLayout() }; if fillerRowHeight != 0 { setNeedsLayout() } }

    // MARK: Heights
    private var isPlain: Bool { style == .plain }
    private var side: CGFloat { style == .insetGrouped ? 16 : 0 }
    /// How wide a row is, and where it starts.
    var rowSpan: (x: CGFloat, wide: CGFloat) { let e = contentInsetAdjustmentBehavior == .never ? .zero : safeAreaInsets; return style == .insetGrouped ? (side + e.left, max(0, bounds.width - 2 * side - e.left - e.right)) : (0, bounds.width) }
    private var pad: CGFloat { sectionHeaderTopPadding < 0 ? 22 : sectionHeaderTopPadding }
    /// The rows of cards lie in a view of their own, which is as wide as the cards: each row's frame begins with that.
    private var hall: UITableViewWrapperView?
    private func lays(_ r: CGRect) -> CGRect { hall == nil ? r : r.offsetBy(dx: -rowSpan.x, dy: 0) }
    private func hallStands() {
        guard style == .insetGrouped else { return }
        if hall == nil { hall = UITableViewWrapperView(); insertSubview(hall!, at: backgroundView?.superview === self ? 1 : 0) }
        let (x, w) = rowSpan, r = CGRect(x: x, y: 0, width: w, height: max(bounds.height, contentSize.height))
        if hall!.frame != r { UIView.performWithoutAnimation { hall!.frame = r } }
    }
    /// Under a large title, or a view of the app's, there is room enough over the first section.
    private var hasRoom: Bool { isUnderLarge || (tableHeaderView?.frame.height ?? 0) > 0 }
    private static let row: CGFloat = 52
    /// What is thought of rows that nobody has seen.
    private var guess: CGFloat {
        if !toldSays.has("tableView:heightForRowAt:"), rowHeight >= 0 { return rowHeight }
        return estimatedRowHeight > 0 ? estimatedRowHeight : Self.row
    }
    /// The heights from before all was asked again
    private var past: [Heights]?
    func read(_ s: Int) -> Part {
        let n = max(0, source?.tableView(self, numberOfRowsInSection: s) ?? 0), each = guess
        // Measured: what it knew of the rows before all was asked again is what it thinks of them now.
        var p = Part(rows: past.flatMap { $0.indices.contains(s) && $0[s].each == each ? $0[s].moved(count: n) { $0 < n ? $0 : nil } : nil } ?? Heights(n, each: each))
        // No words are no title.
        func title(_ t: String?) -> String? { t?.isEmpty == false ? t : nil }
        (p.title, p.under) = (title(source?.tableView(self, titleForHeaderInSection: s)), title(source?.tableView(self, titleForFooterInSection: s)))
        dress(&p, s)
        if let own = still?[s].highs, !toldSays.has("tableView:heightForRowAt:") { for (r, h) in own.enumerated() where r < p.rows.count { if let h { p.rows.set(r, h) } } }
        // An app that wants no guesses is asked for every row.
        if toldSays.has("tableView:heightForRowAt:"), estimatedRowHeight == 0 { for r in 0..<p.rows.count { p.rows.set(r, height(IndexPath(row: r, section: s)) ?? Self.row) } }
        else if toldSays.has("tableView:estimatedHeightForRowAt:") { for r in 0..<p.rows.count { let h = told!.tableView(self, estimatedHeightForRowAt: IndexPath(row: r, section: s)); if h >= 0, h != p.rows.each { p.rows.think(r, h) } } }
        return p
    }
    /// What Interface Builder writes into every table with groups is no wish: words there take the room that they need.
    private func usual(_ h: CGFloat) -> CGFloat { !isPlain && h == 18 ? Self.automaticDimension : h }
    /// The room of a header and a footer.
    func dress(_ p: inout Part, _ s: Int) {
        p.asksHead = toldSays.has("tableView:viewForHeaderInSection:")
        p.asksFoot = toldSays.has("tableView:viewForFooterInSection:")
        // What an app says of the height counts where there is a title, or where a view is asked for. Measured.
        let h = (p.title != nil || p.asksHead) && toldSays.has("tableView:heightForHeaderInSection:") ? told!.tableView(self, heightForHeaderInSection: s) : usual(sectionHeaderHeight)
        let f = (p.under != nil || p.asksFoot) && toldSays.has("tableView:heightForFooterInSection:") ? told!.tableView(self, heightForFooterInSection: s) : usual(sectionFooterHeight)
        (p.headIsSure, p.footIsSure, p.gap) = (true, true, 0)
        if h >= 0 { p.head = p.title != nil || p.asksHead || !isPlain ? h : 0 }
        // How many lines a title has is seen when it is.
        else if p.title != nil { (p.head, p.headIsSure) = (isPlain ? 28 : line(.headline) + over(s, p), isPlain) }
        else if p.asksHead { (p.head, p.headIsSure) = (isPlain ? 28 : 53 / 3.0, false) }
        else if isPlain { p.head = 0 }
        else if s == 0 { (p.head, p.gap) = (0, hasRoom ? 0 : 35) } else { p.head = 53 / 3.0 }
        // One that is said to be of no height still has the room that is over all of them.
        if isPlain, p.head > 0 || h >= 0 && (p.asksHead || p.title != nil) { p.gap = pad }
        if f >= 0 { p.foot = p.under != nil || p.asksFoot || !isPlain ? f : 0 }
        else if p.under != nil { (p.foot, p.footIsSure) = (isPlain ? 28 : line(.footnote) + 43 / 3.0, isPlain) }
        else if p.asksFoot { (p.foot, p.footIsSure) = (isPlain ? 28 : 52 / 3.0, false) }
        else { p.foot = isPlain ? 0 : 52 / 3.0 }
    }
    /// What is free over and under the words of a header: more over the first, but for one under a large title
    private func over(_ s: Int, _ p: Part) -> CGFloat { s == 0 ? isUnderLarge ? 53 / 3 : 35 : p.under != nil ? 25 : 53 / 3 }
    private func line(_ s: UIFont.TextStyle) -> CGFloat { (UIFont.preferredFont(forTextStyle: s, compatibleWith: traitCollection).lineHeight * 3).rounded(.up) / 3 }
    /// What an app says of a row; nil where the row itself knows.
    private func height(_ i: IndexPath) -> CGFloat? {
        let h = toldSays.has("tableView:heightForRowAt:") ? told!.tableView(self, heightForRowAt: i) : still?[i.section].highs[i.row] ?? rowHeight
        return h >= 0 ? h : nil
    }
    func known() { if parts == nil { let n = source.map { max(0, $0.numberOfSections(in: self)) } ?? 1; parts = (0..<n).map(read); (sure, past) = (0, nil); (laidWidth, wasFree) = (bounds.width, free) } }
    /// All that is said of heights is asked again.
    private func renew() {
        guard parts != nil else { return }
        for s in parts!.indices { let n = parts![s].rows.count; parts![s].rows = Heights(n, each: guess); dress(&parts![s], s) }
        sure = 0
        setNeedsLayout()
    }
    override func roomChanged() { if !isPlain { renew() } }
    func moved(from s: Int) { sure = min(sure, s) }
    func line() {
        guard sure < parts!.count else { return }
        var y = sure == 0 ? tableHeaderView?.frame.height ?? 0 : parts![sure - 1].top + parts![sure - 1].high
        for s in sure..<parts!.count { parts![s].top = y; y += parts![s].high }
        sure = parts!.count
    }
    private var all: CGFloat { line(); let n = parts!.count; return (n == 0 ? tableHeaderView?.frame.height ?? 0 : parts![n - 1].top + parts![n - 1].high) + (tableFooterView?.frame.height ?? 0) + after }
    /// A little room after the last card
    private var after: CGFloat { isPlain || parts!.isEmpty ? 0 : 20 }
    private func rowsTop(_ s: Int) -> CGFloat { line(); return parts![s].top + parts![s].gap + parts![s].head }
    func place(_ i: IndexPath) -> CGRect { let (x, w) = rowSpan; return CGRect(x: x, y: rowsTop(i.section) + parts![i.section].rows.y(i.row), width: w, height: parts![i.section].rows.high(i.row)) }
    /// The section that this place is in, or the last before it
    private func section(at y: CGFloat) -> Int {
        line()
        var (a, b) = (0, parts!.count)
        while a < b { let m = (a + b) / 2; if parts![m].top <= y { a = m + 1 } else { b = m } }
        return max(0, a - 1)
    }

    // MARK: Asked from outside
    open var numberOfSections: Int { known(); return parts!.count }
    var isBare: Bool { known(); return parts!.allSatisfy { $0.rows.count == 0 } }
    open func numberOfRows(inSection s: Int) -> Int { known(); return parts!.indices.contains(s) ? parts![s].rows.count : 0 }
    open func rect(forSection s: Int) -> CGRect { known(); guard parts!.indices.contains(s) else { return .zero }; line(); let skip = isPlain ? 0 : parts![s].gap; return CGRect(x: 0, y: parts![s].top + skip, width: bounds.width, height: parts![s].high - skip) }
    /// A header or footer that was only guessed is made to be measured, once somebody asks where it is.
    private func measure(_ s: Int, head: Bool) {
        guard head ? !parts![s].headIsSure : !parts![s].footIsSure else { return }
        let old = head ? heads[s] : feet[s]
        guard let v = old ?? face(s, head: head) else { return }
        if head { parts![s].headIsSure = true } else { parts![s].footIsSure = true }
        if let h = fit(v, s), h != (head ? parts![s].head : parts![s].foot) { if head { parts![s].head = h } else { parts![s].foot = h }; moved(from: s); setNeedsLayout() }
        if old == nil { put(away: v) }
    }
    open func rectForHeader(inSection s: Int) -> CGRect { known(); guard parts!.indices.contains(s) else { return .zero }; measure(s, head: true); line(); return CGRect(x: 0, y: parts![s].top + parts![s].gap, width: bounds.width, height: parts![s].head) }
    open func rectForFooter(inSection s: Int) -> CGRect { known(); guard parts!.indices.contains(s) else { return .zero }; measure(s, head: false); line(); let p = parts![s]; return CGRect(x: 0, y: p.top + parts![s].high - p.foot, width: bounds.width, height: p.foot) }
    private func isThere(_ i: IndexPath) -> Bool { known(); return i.count == 2 && parts!.indices.contains(i.section) && i.row >= 0 && i.row < parts![i.section].rows.count }
    open func rectForRow(at i: IndexPath) -> CGRect { isThere(i) ? place(i) : .zero }
    open func indexPathForRow(at p: CGPoint) -> IndexPath? {
        known()
        guard !parts!.isEmpty, p.x >= 0, p.x <= bounds.width else { return nil }
        let s = section(at: p.y), y = p.y - rowsTop(s)
        guard parts![s].rows.count > 0, y >= 0, y < parts![s].rows.all else { return nil }
        return IndexPath(row: parts![s].rows.row(at: y), section: s)
    }
    open func indexPath(for c: UITableViewCell) -> IndexPath? { cells.first { $0.value === c }?.key }
    open func indexPathsForRows(in r: CGRect) -> [IndexPath]? { known(); return paths(from: r.minY, to: r.maxY) }
    open func cellForRow(at i: IndexPath) -> UITableViewCell? { cells[i] }
    /// Those that are seen, and no others that are still here
    open var visibleCells: [UITableViewCell] { (indexPathsForVisibleRows ?? []).map { cells[$0]! } }
    open var indexPathsForVisibleRows: [IndexPath]? { layoutRows(); return inOrder.filter { !cells[$0]!.holdsFocus || cells[$0]!.frame.intersects(bounds) } }
    private var inOrder: [IndexPath] { cells.keys.sorted() }
    /// Who asks for what is seen after a change gets what will be.
    private func layoutRows() { if window != nil || bounds.width > 0, parts == nil || layer.needsLayout() { layoutIfNeeded() } }
    open func headerView(forSection s: Int) -> UITableViewHeaderFooterView? { heads[s] as? UITableViewHeaderFooterView }
    open func footerView(forSection s: Int) -> UITableViewHeaderFooterView? { feet[s] as? UITableViewHeaderFooterView }
    private func paths(from a: CGFloat, to b: CGFloat) -> [IndexPath] {
        guard !parts!.isEmpty else { return [] }
        var out: [IndexPath] = [], s = section(at: a)
        while s < parts!.count, parts![s].top < b {
            let top = rowsTop(s), n = parts![s].rows.count
            if n > 0, top + parts![s].rows.all > a {
                var r = parts![s].rows.row(at: max(0, a - top)), y = top + parts![s].rows.y(r)
                while r < n, y < b { let h = parts![s].rows.high(r); if y + h > a { out.append(IndexPath(row: r, section: s)) }; y += h; r += 1 }
            }
            s += 1
        }
        return out
    }

    // MARK: Cells to use again
    open func register(_ c: AnyClass?, forCellReuseIdentifier id: String) { (kinds[id], nibs[id]) = (c as? UITableViewCell.Type, nil) }
    open func register(_ c: AnyClass?, forHeaderFooterViewReuseIdentifier id: String) { (headKinds[id], headNibs[id]) = (c as? UITableViewHeaderFooterView.Type, nil) }
    open func register(_ n: UINib?, forCellReuseIdentifier id: String) { (kinds[id], nibs[id]) = (nil, n) }
    open func register(_ n: UINib?, forHeaderFooterViewReuseIdentifier id: String) { (headKinds[id], headNibs[id]) = (nil, n) }
    /// The row that is asked again what is in it, and stays the same.
    private var renewed: UITableViewCell?
    func renew(_ c: UITableViewCell, _ i: IndexPath) {
        renewed = c
        defer { renewed = nil }
        if make(i) !== c { fatalError("a reconfigured row has to be the cell that it was: \(i)") }
    }
    open func dequeueReusableCell(withIdentifier id: String) -> UITableViewCell? {
        if let c = renewed, c.reuseIdentifier == id { renewed = nil; return c }
        if let c = pools[id]?.popLast() {
            UIView.performWithoutAnimation { c.setSelected(false, animated: false); c.setHighlighted(false, animated: false); c.prepareForReuse() }
            return c
        }
        if let n = nibs[id] { let c = n.one(UITableViewCell.self, "UITableViewCell", id); if c.reuseIdentifier == nil { c.reuseIdentifier = id }; return c }
        return kinds[id].map { $0.init(style: .default, reuseIdentifier: id) }
    }
    open func dequeueReusableCell(withIdentifier id: String, for: IndexPath) -> UITableViewCell {
        guard let c = dequeueReusableCell(withIdentifier: id) else { fatalError("unable to dequeue a cell with identifier \(id) - must register a nib or a class for the identifier or connect a prototype cell in a storyboard") }
        return c
    }
    open func dequeueReusableHeaderFooterView(withIdentifier id: String) -> UITableViewHeaderFooterView? {
        if let h = headPools[id]?.popLast() { h.isFoot = isFacingDown; h.prepareForReuse(); return h }
        let h = headKinds[id].map { $0.init(reuseIdentifier: id) } ?? headNibs[id].map { $0.one(UITableViewHeaderFooterView.self, "UITableViewHeaderFooterView", id) }
        if let h, h.reuseIdentifier == nil { h.reuseIdentifier = id }
        h?.table = self
        h?.isFoot = isFacingDown
        h?.settle()
        return h
    }
    /// The delegate is asked for a footer now: what it gets for that has a footer's looks.
    private var isFacingDown = false
    private func put(away c: UITableViewCell) { c.removeFromSuperview(); c.layer.removeAllAnimations(); if let id = c.reuseIdentifier { pools[id, default: []].append(c) } }
    private func put(away v: UIView) { v.removeFromSuperview(); v.layer.removeAllAnimations(); if let h = v as? UITableViewHeaderFooterView, let id = h.reuseIdentifier { headPools[id, default: []].append(h) } }
    /// Row by row, from the last to the first, as they go.
    private func clear() {
        for i in inOrder.reversed() { end(i) }
        for s in Array(heads.keys) { endHead(s) }
        for s in Array(feet.keys) { endFoot(s) }
    }
    private func end(_ i: IndexPath) {
        guard let c = cells.removeValue(forKey: i) else { return }
        sides.drop(c)
        put(away: c)
        told?.tableView(self, didEndDisplaying: c, forRowAt: i)
    }
    private func endHead(_ s: Int) { if let v = heads.removeValue(forKey: s) { put(away: v); told?.tableView(self, didEndDisplayingHeaderView: v, forSection: s) } }
    private func endFoot(_ s: Int) { if let v = feet.removeValue(forKey: s) { put(away: v); told?.tableView(self, didEndDisplayingFooterView: v, forSection: s) } }
    /// It went with a change; once it is out of sight it can be another row.
    func gone(_ c: UITableViewCell, _ i: IndexPath) { c.alpha = 1; put(away: c); told?.tableView(self, didEndDisplaying: c, forRowAt: i) }
    func gone(_ v: UIView, head: Bool, _ s: Int) { v.alpha = 1; put(away: v); if head { told?.tableView(self, didEndDisplayingHeaderView: v, forSection: s) } else { told?.tableView(self, didEndDisplayingFooterView: v, forSection: s) } }

    // MARK: Rows that are seen
    private(set) var isMaking = false
    /// The one whose source makes a row just now
    static var asking: UITableView?
    private func make(_ i: IndexPath) -> UITableViewCell {
        isMaking = true
        defer { isMaking = false }
        var c: UITableViewCell!
        UIView.performWithoutAnimation {
            guard let source else { fatalError("a table without a data source has no cells") }
            let was = Self.asking
            Self.asking = self
            c = UIView.cradled(traitCollection) { source.tableView(self, cellForRowAt: i) }
            Self.asking = was
            c.table = self
            if semanticContentAttribute != .unspecified, c.semanticContentAttribute == .unspecified { c.semanticContentAttribute = semanticContentAttribute }
            c.settle()
            if toldSays.has("tableView:indentationLevelForRowAt:") { c.indentationLevel = told!.tableView(self, indentationLevelForRowAt: i) }
            let s = place(i)
            if c.frame.size != s.size { c.frame.size = s.size }
            outfit(c, i)
            if c.isSelected != picked.contains(i) { c.setSelected(picked.contains(i), animated: false) }
        }
        return c
    }
    /// What editing makes of a row
    func outfit(_ c: UITableViewCell, _ i: IndexPath, animated: Bool = false) {
        if edits {
            let can = source?.tableView(self, canEditRowAt: i) ?? false, many = allowsMultipleSelectionDuringEditing
            c.edit(can && !many ? styleOf(i) : .none, moves: isMovable && source?.tableView(self, canMoveRowAt: i) == true, indents: !toldSays.has("tableView:shouldIndentWhileEditingRowAt:") || told!.tableView(self, shouldIndentWhileEditingRowAt: i), chooses: many)
            c.setEditing(can || c.moves || many, animated: animated)
        } else { c.setEditing(false, animated: animated) }
    }
    func styleOf(_ i: IndexPath) -> UITableViewCell.EditingStyle { toldSays.has("tableView:editingStyleForRowAt:") ? told!.tableView(self, editingStyleForRowAt: i) : .delete }
    var isMovable: Bool { sourceSays.has("tableView:moveRowAt:to:") }
    /// Rows that were made to see how high they are, and are to be shown next.
    private var ready: [IndexPath: UITableViewCell] = [:]
    /// Finds out the height of a row that is to be seen; whether that says something new.
    @discardableResult private func measure(_ i: IndexPath) -> Bool {
        guard !parts![i.section].rows.isSure(i.row) else { return false }
        let h: CGFloat
        if let given = height(i) { h = given } else {
            let one = cells[i] ?? ready[i] ?? make(i)
            if cells[i] == nil { ready[i] = one }
            isMaking = true
            if isUnder, cells[i] == nil { one.frame.origin = place(i).origin }
            var high: CGFloat = 0
            UIView.performWithoutAnimation { high = one.systemLayoutSizeFitting(CGSize(width: rowSpan.wide, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height }
            h = snap(high)
            isMaking = false
        }
        let was = parts![i.section].rows.high(i.row)
        parts![i.section].rows.set(i.row, h)
        if h != was { moved(from: i.section) }
        return h != was
    }
    /// Measured: a row on a card keeps clear of the top as it lies before anything is scrolled, and not of the bottom.
    override var pane: CGRect { style == .insetGrouped ? CGRect(x: bounds.minX, y: 0, width: bounds.width, height: .greatestFiniteMagnitude) : bounds }
    /// Its rows go under what is kept clear at the top and the bottom, and are higher there.
    private var isUnder = false
    /// With other letters each row and each title may be as high as never before.
    open override func traitCollectionDidChange(_ was: UITraitCollection?) {
        super.traitCollectionDidChange(was)
        if let was, was.preferredContentSizeCategory != traitCollection.preferredContentSizeCategory { laidWidth = -1; setNeedsLayout() }
    }
    private func snap(_ v: CGFloat) -> CGFloat { let k = max(1, traitCollection.displayScale); return (v * k - 0.01).rounded(.up) / k }
    /// A row that is seen may have another height by now.
    func grew(_ c: UITableViewCell) {
        guard !isMaking, selfSizingInvalidation != .disabled, rowHeight < 0, let i = indexPath(for: c), !toldSays.has("tableView:heightForRowAt:") else { return }
        parts?[i.section].rows.doubt(i.row)
        setNeedsLayout()
    }

    private var isTiling = false
    /// Changes that are still on their way: rows that go out of sight with them are kept until they are there.
    var parting = 0
    /// Where a row comes from that is seen by a change, and how much of it is seen there
    var entering: ((IndexPath) -> (CGRect, CGFloat))?
    override var tilesItself: Bool { true }
    override var usualMargins: NSDirectionalEdgeInsets { let e: CGFloat = controller == nil ? 8 : 0; return NSDirectionalEdgeInsets(top: e, leading: 16, bottom: e, trailing: 16) }
    @_spi(Modules) open override func keyboardMoved() { super.keyboardMoved(); keysCame() }
    open override func layoutSubviews() {
        super.layoutSubviews()
        guard !isTiling else { return }
        backgroundView?.frame = bounds
        hallStands()
        known()
        indexed()
        let free = (left: free.left, right: free.right + sideRoom)
        if free != wasFree { for c in cells.values { c.setNeedsLayout() }; for h in Array(heads.values) + Array(feet.values) { h.setNeedsLayout() } }
        if bounds.width != laidWidth || free != wasFree { (laidWidth, wasFree) = (bounds.width, free); for s in parts!.indices { parts![s].rows.doubt(); dress(&parts![s], s) }; sure = 0 }
        let under = handed(to: self) ?? .zero
        isUnder = under.top + under.bottom > 0
        tile()
        // Measured: a row that another one has pushed from there keeps its height until it goes somewhere else.
        if isUnder { isMaking = true; for c in cells.values { c.clears(of: under) }; isMaking = false }
        indexed()
    }
    /// Brings the rows that are seen, and lets go of the others.
    func tile() {
        isTiling = true
        defer { isTiling = false }
        // What is at the top stays where it is for the eye, whatever turns out of the rows over it.
        let anchor = entering == nil && contentOffset.y > -adjustedContentInset.top + 0.5 ? inOrder.first { place($0).maxY > bounds.minY } : nil
        for _ in 0..<8 {
            let was = anchor.map { place($0).minY }
            var again = false
            for i in paths(from: bounds.minY, to: bounds.maxY) {
                // Those before it may have become so high that it isn't seen any more.
                if place(i).minY >= bounds.maxY { break }
                if measure(i) { again = true }
                if cells[i] == nil { show(ready.removeValue(forKey: i) ?? make(i), i) }
            }
            if let anchor, let was { let d = place(anchor).minY - was; if d != 0 { shift(d); again = true } }
            if !again { break }
        }
        for c in ready.values { put(away: c) }
        ready = [:]
        let size = CGSize(width: bounds.width, height: all + (gap.map { $0.from == nil ? $0.high : 0 } ?? 0))
        let first = isUnmeasured
        if contentSize != size { contentSize = size; hallStands() }
        if first { sinks() }
        settleOffset()
        let seen = Set(paths(from: bounds.minY, to: bounds.maxY)), lifted = carrier.from
        if parting == 0 { for i in inOrder.reversed() where !seen.contains(i) && i != lifted && !cells[i]!.holdsFocus { end(i) } }
        for (i, c) in cells where i != lifted {
            let r = lays(place(i).offsetBy(dx: 0, dy: room(i)))
            if c.frame != r { c.frame = r }
            if let a = sides.aside(of: c), a.frame != r { a.frame = r }
            shape(c, i)
        }
        if let stand { stand.cell.frame = opening }
        ends()
        if fillerRowHeight != 0 || !fillers.isEmpty { fills() }
        prefetch()
    }
    private func show(_ c: UITableViewCell, _ i: IndexPath) {
        cells[i] = c
        UIView.performWithoutAnimation { let (r, a) = entering?(i) ?? (place(i), 1); c.frame = lays(r); if c.alpha != a { c.alpha = a }; shape(c, i) }
        told?.tableView(self, willDisplay: c, forRowAt: i)
        UIView.performWithoutAnimation { if let hall { hall.insertSubview(c, at: 0) } else { insertSubview(c, at: backgroundView?.superview === self ? 1 : 0) }; c.layoutIfNeeded() }
        if entering != nil, c.alpha < 1 { c.alpha = 1 }
    }
    private func shift(_ d: CGFloat) { pulled.y += d; contentOffset.y += d }
    private var settled: CGFloat = 0
    override var isUnmeasured: Bool { settled == 0 && contentSize.height == 0 }
    /// A table that became shorter doesn't stay past its end, unless a finger has it there.
    private func settleOffset() {
        let old = settled
        settled = contentSize.height
        guard going == .stands, window != nil || contentOffset.y > 0, settled < old else { return }
        let e = ends.y
        if contentOffset.y > e.upperBound, contentOffset.y > e.lowerBound { contentOffset.y = max(e.lowerBound, e.upperBound) }
    }
    /// The round corners of the first and the last row of a card
    private func shape(_ c: UITableViewCell, _ i: IndexPath) {
        guard style == .insetGrouped else { return }
        let first = i.row == 0, last = i.row == parts![i.section].rows.count - 1, r: CGFloat = first || last ? 26 : 0
        var m: CACornerMask = []
        if first { m.formUnion([.layerMinXMinYCorner, .layerMaxXMinYCorner]) }
        if last { m.formUnion([.layerMinXMaxYCorner, .layerMaxXMaxYCorner]) }
        guard c.layer.cornerRadius != r || r > 0 && c.layer.maskedCorners != m else { return }
        UIView.performWithoutAnimation { (c.layer.cornerRadius, c.layer.maskedCorners, c.layer.masksToBounds) = (r, m, r > 0) }
        c.setNeedsLayout()
    }
    open override func adjustedContentInsetDidChange() {
        super.adjustedContentInsetDidChange()
        if style == .plain, let c = cells[IndexPath(row: 0, section: 0)] { lines(of: c) }
    }
    /// Whether a bar is over it: what only the clock is over, or what has room from the app, isn't.
    private var isUnderBar: Bool {
        guard adjustedContentInset.top > 0, let n = (sequence(first: self as UIResponder) { $0.next }.first { $0 is UIViewController } as? UIViewController)?.navigationController else { return false }
        return !n.isNavigationBarHidden
    }
    /// The lines of a row, which depend on where it is and on the one after it.
    func lines(of c: UITableViewCell) {
        guard let i = indexPath(for: c) ?? nil, let p = parts?[i.section] else { return c.lines(top: false, bottom: false, whole: false) }
        guard separatorStyle != .none else { return c.lines(top: false, bottom: false, whole: false) }
        let last = i.row == p.rows.count - 1, next = cells[IndexPath(row: i.row + 1, section: i.section)], bare = c.isMarked || !last && next?.isMarked == true && !edits || c.isCarried
        c.isLast = last
        switch style {
        // The very first has one over it too, if the table goes on under a bar and nothing else comes first.
        case .plain: c.lines(top: i == IndexPath(row: 0, section: 0) && p.head == 0 && tableHeaderView == nil && isUnderBar && !c.isMarked, bottom: !bare && !(last && p.foot > 0), whole: false)
        case .grouped: c.lines(top: i.row == 0 && !c.isMarked, bottom: !bare, whole: last)
        case .insetGrouped: c.lines(top: false, bottom: !bare && !last, whole: false)
        }
    }
    func lines(around c: UITableViewCell) {
        lines(of: c)
        if let i = indexPath(for: c), i.row > 0, let up = cells[IndexPath(row: i.row - 1, section: i.section)] { lines(of: up) }
    }
    /// The header and footer of the table, and of each section that is seen.
    private func ends() {
        if let h = tableHeaderView { let r = CGRect(x: 0, y: 0, width: bounds.width, height: h.frame.height); if h.frame != r { h.frame = r } }
        if let f = tableFooterView { let r = CGRect(x: 0, y: all - after - f.frame.height, width: bounds.width, height: f.frame.height); if f.frame != r { f.frame = r } }
        var s = parts!.isEmpty ? 0 : section(at: bounds.minY), heads: Set<Int> = [], feet: Set<Int> = []
        while s < parts!.count, parts![s].top < bounds.maxY {
            if parts![s].head > 0, parts![s].title != nil || parts![s].asksHead, head(s) { heads.insert(s) }
            if parts![s].foot > 0, parts![s].under != nil || parts![s].asksFoot, foot(s) { feet.insert(s) }
            s += 1
        }
        for s in Array(self.heads.keys) where !heads.contains(s) { endHead(s) }
        for s in Array(self.feet.keys) where !feet.contains(s) { endFoot(s) }
    }
    private func face(_ s: Int, head: Bool) -> UIView? {
        var v: UIView?
        isFacingDown = !head
        defer { isFacingDown = false }
        UIView.performWithoutAnimation {
            v = head ? parts![s].asksHead ? told?.tableView(self, viewForHeaderInSection: s) : nil : parts![s].asksFoot ? told?.tableView(self, viewForFooterInSection: s) : nil
            // A plain table has one without words where an app has no view to give.
            if v == nil, let t = (head ? parts![s].title : parts![s].under) ?? (isPlain ? "" : nil) {
                let h = UITableViewHeaderFooterView(reuseIdentifier: nil)
                h.table = self
                h.settle()
                (h.isFoot, h.isOwn) = (!head, true)
                if !t.isEmpty { h.textLabel?.text = t }
                v = h
            }
            if let h = v as? UITableViewHeaderFooterView { h.table = self; h.settle(); h.isFoot = !head }
        }
        return v
    }
    /// How high it says it is, if it does: one of an app's by what it ties in it, one of the table's by its words.
    private func fit(_ v: UIView, _ s: Int) -> CGFloat? {
        let h = v as? UITableViewHeaderFooterView
        if let h, h.hasWords { return isPlain ? nil : h.words(bounds.width) + (h.isFoot ? 43 / 3 : over(s, parts![s])) }
        let t = v.systemLayoutSizeFitting(CGSize(width: bounds.width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height
        // That a view has a frame says nothing of how high it wants to be.
        if h == nil, t == v.bounds.height, v.constraints.isEmpty, v.intrinsicContentSize.height < 0, !(v is UIStackView) { return nil }
        return t > 0 ? snap(t) : h == nil || isPlain ? nil : 52 / 3
    }
    private func head(_ s: Int) -> Bool {
        line()
        var p = parts![s]
        let top = bounds.minY + adjustedContentInset.top
        // In a plain table it stays at the top for as long as its section is there, and its footer pushes it out.
        let more = room(s, head: true)
        func at() -> CGFloat { let y = p.top + p.gap + more; return isPlain ? max(y, min(top, p.top + p.high - p.foot + room(s, head: false) - p.head)) : y }
        guard at() < bounds.maxY, at() + p.head > bounds.minY else { return false }
        let v = heads[s] ?? face(s, head: true)
        guard let v else { return false }
        if !p.headIsSure { parts![s].headIsSure = true; if let h = fit(v, s), h != p.head { parts![s].head = h; moved(from: s); line(); p = parts![s]; setNeedsLayout() } }
        let r = CGRect(x: 0, y: at(), width: bounds.width, height: p.head)
        if heads[s] == nil { UIView.performWithoutAnimation { v.frame = r }; heads[s] = v; told?.tableView(self, willDisplayHeaderView: v, forSection: s); addSubview(v) } else if v.frame != r { v.frame = r }
        return true
    }
    private func foot(_ s: Int) -> Bool {
        line()
        var p = parts![s]
        let more = room(s, head: false)
        // In a plain table it stays at the lower end as its header does at the upper, for as long as rows of its section are there.
        let low = bounds.maxY - adjustedContentInset.bottom
        func at() -> CGFloat { let y = p.top + p.high - p.foot + more; return isPlain ? min(y, max(low - p.foot, p.top + p.gap + p.head + room(s, head: true))) : y }
        guard at() < bounds.maxY, at() + p.foot > bounds.minY else { return false }
        let v = feet[s] ?? face(s, head: false)
        guard let v else { return false }
        if !p.footIsSure { parts![s].footIsSure = true; if let h = fit(v, s), h != p.foot { parts![s].foot = h; moved(from: s); line(); p = parts![s]; setNeedsLayout() } }
        let r = CGRect(x: 0, y: at(), width: bounds.width, height: p.foot)
        if feet[s] == nil { UIView.performWithoutAnimation { v.frame = r }; feet[s] = v; told?.tableView(self, willDisplayFooterView: v, forSection: s); addSubview(v) } else if v.frame != r { v.frame = r }
        return true
    }
    private var fetched: Set<IndexPath> = []
    /// A screen more in both ways is asked for before it is seen.
    private func prefetch() {
        guard let p = prefetchDataSource, isPrefetchingEnabled, window != nil else { return }
        let near = Set(paths(from: bounds.minY - bounds.height, to: bounds.maxY + bounds.height)), new = near.subtracting(fetched).subtracting(cells.keys), old = fetched.subtracting(near)
        fetched = near
        if !new.isEmpty { p.tableView(self, prefetchRowsAt: new.sorted()) }
        if !old.isEmpty { p.tableView(self, cancelPrefetchingForRowsAt: old.sorted()) }
    }

    // MARK: All anew
    open func reloadData() {
        far = Far()
        clear()
        picked = []
        fetched = []
        past = toldSays.has("tableView:heightForRowAt:") ? nil : parts?.map { var h = $0.rows; h.doubt(); return h }
        parts = nil
        sure = 0
        askedIndex = false
        if source != nil, window != nil { known() }
        setNeedsLayout()
    }
    open func reloadSectionIndexTitles() { askedIndex = false; setNeedsLayout() }
    private func indexed() {
        let stood = index?.superview != nil
        defer { if stood != (index?.superview != nil) { for c in cells.values { c.setNeedsLayout() } } }
        if !askedIndex {
            askedIndex = true
            index?.removeFromSuperview()
            let all = sourceSays.has("sectionIndexTitlesFor:") ? source?.sectionIndexTitles(for: self) ?? [] : []
            index = all.isEmpty ? nil : SideIndex(all) { [weak self] t, i in
                guard let self, let n = source?.tableView(self, sectionForSectionIndexTitle: t, at: i), n >= 0, n < numberOfSections else { return }
                scrollToRow(at: IndexPath(row: 0, section: n), at: .top, animated: false)
            }
            index?.colours = indexColours
        }
        guard let index else { return }
        if parts!.reduce(0, { $0 + $1.rows.count }) < sectionIndexMinimumDisplayRowCount { index.removeFromSuperview() } else { index.stands(in: self) }
    }
    open override func didMoveToWindow() {
        super.didMoveToWindow()
        setNeedsLayout()
    }

    // MARK: To a row
    private func floats(_ s: Int) -> CGFloat { isPlain && parts![s].head > 0 ? parts![s].head : 0 }
    private func target(_ i: IndexPath, _ p: ScrollPosition) -> CGFloat {
        let r = i.row < parts![i.section].rows.count && i.row >= 0 ? place(i) : rect(forSection: i.section), e = adjustedContentInset, y = contentOffset.y, h = bounds.height
        let to: CGFloat = switch p {
        case .top: r.minY - e.top - floats(i.section)
        case .middle: r.midY - (h - e.top - e.bottom) / 2 - e.top
        // After the last row what is under the section is seen too.
        case .bottom: r.maxY - h + e.bottom + (i.row == parts![i.section].rows.count - 1 ? parts![i.section].foot : 0)
        case .none: r.minY - floats(i.section) < y + e.top ? r.minY - floats(i.section) - e.top : r.maxY > y + h - e.bottom ? r.maxY - h + e.bottom : y
        }
        let most = max(-e.top, all + e.bottom - h), k = max(1, traitCollection.displayScale)
        return (max(-e.top, min(most, to)) * k).rounded() / k
    }
    open func scrollToRow(at i: IndexPath, at p: ScrollPosition, animated: Bool) {
        known()
        guard parts!.indices.contains(i.section) else { return }
        if animated, window != nil, UIView.areAnimationsEnabled {
            let goal = target(i, p)
            guard goal != contentOffset.y else { return setContentOffset(contentOffset, animated: true) }
            // What is on the way turns out to be higher or lower than thought.
            glides(to: { [weak self] in self.flatMap { t in t.isThere(i) ? CGPoint(x: t.contentOffset.x, y: p == .none ? goal : t.target(i, p)) : nil } })
            return
        }
        stops()
        if isThere(i) { measure(i) }
        // The rows around it are seen from it outwards: none that is only passed is measured.
        for _ in 0..<200 {
            let y = target(i, p)
            guard let next = paths(from: y, to: y + bounds.height).filter({ !parts![$0.section].rows.isSure($0.row) }).min(by: { far($0, i) < far($1, i) }) else { break }
            measure(next)
        }
        contentOffset.y = target(i, p)
        layoutIfNeeded()
    }
    private func far(_ a: IndexPath, _ b: IndexPath) -> CGFloat { abs(place(a).midY - place(b).midY) }
    open func scrollToNearestSelectedRow(at p: ScrollPosition, animated: Bool) {
        guard let i = picked.min(by: { abs(place($0).midY - bounds.midY) < abs(place($1).midY - bounds.midY) }) else { return }
        scrollToRow(at: i, at: p, animated: animated)
    }

    // MARK: Chosen rows
    var picked: Set<IndexPath> = []
    open var allowsSelection = true, allowsSelectionDuringEditing = false
    open var allowsMultipleSelection = false { didSet { if !allowsMultipleSelection, !edits { keepOne() } } }
    open var allowsMultipleSelectionDuringEditing = false { didSet { if edits, allowsMultipleSelectionDuringEditing != oldValue { for (i, c) in cells { outfit(c, i) } } } }
    private func keepOne() { for i in picked.sorted().dropFirst() { deselectRow(at: i, animated: false) } }
    private var many: Bool { edits ? allowsMultipleSelectionDuringEditing : allowsMultipleSelection }
    private var picks: Bool { edits ? allowsSelectionDuringEditing || allowsMultipleSelectionDuringEditing : allowsSelection || allowsMultipleSelection }
    open var indexPathForSelectedRow: IndexPath? { picked.min() }
    open var indexPathsForSelectedRows: [IndexPath]? { picked.isEmpty ? nil : picked.sorted() }
    open func selectRow(at i: IndexPath?, animated: Bool, scrollPosition p: ScrollPosition) {
        guard let i, isThere(i) else { for old in picked { deselectRow(at: old, animated: animated) }; return }
        if !many { for old in picked where old != i { deselectRow(at: old, animated: animated) } }
        picked.insert(i)
        cells[i]?.setSelected(true, animated: animated)
        if p != .none { scrollToRow(at: i, at: p, animated: animated) }
    }
    open func deselectRow(at i: IndexPath, animated: Bool) { picked.remove(i); cells[i]?.setSelected(false, animated: animated) }
    private func deselect(_ i: IndexPath) { if let o = told == nil ? i : told!.tableView(self, willDeselectRowAt: i) { deselectRow(at: o, animated: false); told?.tableView(self, didDeselectRowAt: o) } }
    /// A finger chose it, or a key.
    private func choose(_ i: IndexPath) {
        defer { NotificationCenter.default.post(name: Self.selectionDidChangeNotification, object: self) }
        let acts = acts(i) && acts(i), alone = acts || !many
        if !alone, picked.contains(i) { return deselect(i) }
        guard let to = told == nil ? i : told!.tableView(self, willSelectRowAt: i) else { return }
        if alone { for old in picked.sorted() where acts || old != to { if told?.tableView(self, willDeselectRowAt: old) != nil || told == nil { deselect(old) } } }
        selectRow(at: to, animated: false, scrollPosition: .none)
        if let c = cellForRow(at: to) { c.leads?.perform(c) }
        told?.tableView(self, didSelectRowAt: to)
        if acts { told?.tableView(self, performPrimaryActionForRowAt: to) }
    }
    /// What is pressed and does something by itself is the only one chosen then, whatever else was. Apple's asks for it twice.
    private func acts(_ i: IndexPath) -> Bool { !edits && (toldSays.has("tableView:performPrimaryActionForRowAt:") || toldSays.has("tableView:canPerformPrimaryActionForRowAt:")) && told?.tableView(self, canPerformPrimaryActionForRowAt: i) == true }

    // MARK: Fingers
    private var down: IndexPath?, isLit = false, waits: Timer?
    open override func hitTest(_ p: CGPoint, with e: UIEvent?) -> UIView? {
        let v = super.hitTest(p, with: e)
        // While the buttons of a row are out, a finger elsewhere only puts them back.
        if v != nil, let a = sides.open, v !== a { return self }
        return v
    }
    open override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) {
        guard let p = t.first?.location(in: self) else { return }
        // It is put back once the finger goes, or does something else: another row is asked for its buttons first.
        if let a = sides.open { shuts = a; return }
        guard let i = indexPathForRow(at: p), let c = cells[i], c.bounds.contains(convert(p, to: c)) else { return super.touchesBegan(t, with: e) }
        if edits, let s = c.signPlace, !allowsMultipleSelectionDuringEditing, c.sign != .none, s.insetBy(dx: -14, dy: -16).contains(convert(p, to: c)) { sign = i; return }
        guard picks, c.sign == .none || edits else { return }
        (down, downAt) = (i, contentOffset)
        // The table has kept a finger that scrolls to itself: this one rests. Its menu is asked for a little later.
        light()
        let w = Timer(timeInterval: 0.1, repeats: false) { [weak self] _ in MainActor.assumeIsolated { guard let self else { return }; if self.toldSays.has("tableView:contextMenuConfigurationForRowAt:point:") { self.menus.touched(i, at: p) } else if self.toldSays.has("tableView:shouldShowMenuForRowAt:") { self.menus.old = i } } }
        waits = w
        RunLoop.main.add(w, forMode: .common)
    }
    private var downAt = CGPoint.zero
    /// The sign that a finger is on, and the open row that one elsewhere puts back
    private var sign: IndexPath?
    private weak var shuts: Aside?
    private func putBack() -> Bool { guard let a = shuts else { return false }; shuts = nil; sides.shut(a); return true }
    private func light() {
        guard let i = down, !isLit else { return }
        guard told?.tableView(self, shouldHighlightRowAt: i) != false else { down = nil; return }
        isLit = true
        cells[i]?.setHighlighted(true, animated: false)
        told?.tableView(self, didHighlightRowAt: i)
    }
    private func dim(animated: Bool) {
        waits?.invalidate(); waits = nil
        menus.left()
        guard let i = down else { return }
        (down, menus.old) = (nil, nil)
        guard isLit else { return }
        isLit = false
        cells[i]?.setHighlighted(false, animated: animated)
        told?.tableView(self, didUnhighlightRowAt: i)
    }
    open override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) {
        if putBack() { return }
        if let i = sign { sign = nil; return pressed(i) }
        let i = down
        dim(animated: false)
        guard let i else { return super.touchesEnded(t, with: e) }
        // Rows that went from under the finger, as a bar went that it tapped away, aren't chosen.
        if contentOffset == downAt { choose(i) }
    }
    open override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { _ = putBack(); sign = nil; dim(animated: true) }
    /// The row goes dark as soon as somebody wants its finger, whatever comes of that.
    open override func touchesShouldCancel(in v: UIView) -> Bool { if down != nil { dim(animated: true) }; return super.touchesShouldCancel(in: v) }
    /// The sign at the start of an edited row
    private func pressed(_ i: IndexPath) {
        guard let c = cells[i] else { return }
        if c.sign == .insert { source?.tableView(self, commit: .insert, forRowAt: i) } else { sides.reveal(i) }
    }
    func asked(_ c: UITableViewCell) { c.asks?.perform(c); if let i = indexPath(for: c) { told?.tableView(self, accessoryButtonTappedForRowWith: i) } }

    // MARK: Editing
    private var edits = false
    open var isEditing: Bool { get { edits } set { setEditing(newValue, animated: false) } }
    open func setEditing(_ e: Bool, animated: Bool) {
        guard e != edits else { return }
        edits = e
        sides.close()
        if !many { for i in picked { deselectRow(at: i, animated: animated) } }
        let moves = animated && window != nil && UIView.areAnimationsEnabled
        for (i, c) in cells { if moves { c.layoutIfNeeded() }; outfit(c, i, animated: moves); c.setNeedsLayout() }
        if moves { UIView.animate(springDuration: 0.3, bounce: 0) { for c in self.cells.values { c.layoutIfNeeded() } } }
    }
    // MARK: Changes
    var batch: Changes?, depth = 0
    open var hasUncommittedUpdates: Bool { depth > 0 || stand != nil }

    // MARK: Rows that are carried
    /// Where the one that is carried would go, and the height that the others make room for
    private var gap: (from: IndexPath?, to: IndexPath, high: CGFloat)?
    private func room(_ i: IndexPath) -> CGFloat { guard let g = gap else { return 0 }; guard let from = g.from else { return i >= g.to ? g.high : 0 }; return i > from && i <= g.to ? -g.high : i < from && i >= g.to ? g.high : 0 }
    /// The same for what is over a section or under it.
    private func room(_ s: Int, head: Bool) -> CGFloat {
        guard let g = gap else { return 0 }
        func under(_ i: IndexPath) -> Bool { head ? s > i.section : s >= i.section }
        return (under(g.to) ? g.high : 0) - (g.from.map(under) == true ? g.high : 0)
    }
    /// The one that stands for something that hasn't come yet
    private var stand: (who: Standing, cell: UITableViewCell)?
    var standing: IndexPath? { stand?.who.at }
    /// What an app says while something is let go shows at once: all have made room already.
    private(set) var isLanding = false

    // MARK: Who asks
    var far = Far()
    var numbers: [Int] { parts!.map(\.rows.count) }
    func words(_ s: Int, head: Bool) -> String? { head ? parts![s].asksHead ? nil : parts![s].title : parts![s].asksFoot ? nil : parts![s].under }
    /// Makes rows to see what is in them and how high they are. Each of them may be the next.
    func tell(_ rows: [IndexPath]) -> [IndexPath: FarRow] {
        let anchor = contentOffset.y > -adjustedContentInset.top + 0.5 ? inOrder.first : nil, was = anchor.map { place($0).minY }, high = all
        var out: [IndexPath: FarRow] = [:]
        for i in rows {
            let c = ready[i] ?? make(i)
            ready[i] = c
            measure(i)
            ready[i] = nil
            UIView.performWithoutAnimation { c.frame = CGRect(origin: .zero, size: place(i).size); c.isLast = style == .insetGrouped && i.row == parts![i.section].rows.count - 1; c.setNeedsLayout(); c.layoutIfNeeded() }
            out[i] = FarRow(c, i, self)
            put(away: c)
        }
        if let anchor, let was, place(anchor).minY != was { shift(place(anchor).minY - was) }
        if all != high { tile() }
        return out
    }
    override open var part: AskedPart? {
        var inside: [NSObject] = index?.superview == nil ? [] : [index!]
        if let h = tableHeaderView { inside.append(h) }
        if Asked.isOn, window != nil {
            for (s, rows) in askedRows().enumerated() {
                if let h = heads[s] ?? askedEnd(s, head: true) { inside.append(h) }
                inside += rows
                if let f = feet[s] ?? askedEnd(s, head: false) { inside.append(f) }
            }
        } else {
            for s in Set(cells.keys.map(\.section)).union(heads.keys).union(feet.keys).sorted() {
                if let h = heads[s] { inside.append(h) }
                inside += cells.keys.filter { $0.section == s }.sorted().map { cells[$0]! }
                if let f = feet[s] { inside.append(f) }
            }
        }
        if let f = tableFooterView { inside.append(f) }
        var p = AskedPart(.table, inside)
        p.after = still != nil ? sides.all.flatMap(\.pieces) : Set(heads.keys).union(feet.keys).sorted().flatMap { s in [heads[s], feet[s]].compactMap { ($0 as? UITableViewHeaderFooterView)?.again } } + sides.all.flatMap(\.pieces)
        return p
    }
}

extension UITableView: Menued {
    func rowPath(at p: CGPoint) -> IndexPath? { indexPathForRow(at: p) }
    func rowFace(_ i: IndexPath) -> (any Face)? { cells[i] }
    func rowPath(of v: UIView) -> IndexPath? { (v as? UITableViewCell).flatMap { indexPath(for: $0) } }
    var rowsAreEdited: Bool { isEditing }
    func rowActions(_ i: IndexPath, leading: Bool) -> UISwipeActionsConfiguration? {
        guard let dataSource, dataSource.tableView(self, canEditRowAt: i) else { return nil }
        let name = leading ? "tableView:leadingSwipeActionsConfigurationForRowAt:" : "tableView:trailingSwipeActionsConfigurationForRowAt:"
        if toldSays.has(name), let c = leading ? delegate!.tableView(self, leadingSwipeActionsConfigurationForRowAt: i) : delegate!.tableView(self, trailingSwipeActionsConfigurationForRowAt: i) { return c }
        if !leading, toldSays.has("tableView:editActionsForRowAt:"), let all = delegate!.tableView(self, editActionsForRowAt: i) { return UISwipeActionsConfiguration(actions: all.map { $0.newer(i) }) }
        guard !leading, sourceSays.has("tableView:commit:forRowAt:"), styleOf(i) == .delete else { return nil }
        let a = UIContextualAction(style: .destructive, title: delegate?.tableView(self, titleForDeleteConfirmationButtonForRowAt: i) ?? String(system: "Delete")) { [weak self, weak cell = cells[i]] _, _, done in
            guard let self, let cell, let now = self.indexPath(for: cell) else { return done(false) }
            dataSource.tableView(self, commit: .delete, forRowAt: now)
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [a])
    }
    func rowSwipes(_ i: IndexPath, began: Bool) {
        if let c = cells[i] { lines(around: c) }
        guard !isEditing else { return }
        // Nothing is chosen any more, and nobody is told.
        if began { for i in picked { cells[i]?.setSelected(false, animated: false) }; picked = [] }
        if began { delegate?.tableView(self, willBeginEditingRowAt: i) } else { delegate?.tableView(self, didEndEditingRowAt: i) }
    }
    func rowMenu(_ i: IndexPath, at p: CGPoint) -> UIContextMenuConfiguration? { edits ? nil : delegate?.tableView(self, contextMenuConfigurationForRowAt: i, point: p) }
    func rowsLetGo() { dim(animated: false) }
    /// The app is asked for the three that the system knows, and for those that it has put into every menu.
    func rowWords(_ i: IndexPath) -> [UIMenuElement] {
        guard !edits, let d = delegate, d.tableView(self, shouldShowMenuForRowAt: i) else { return [] }
        let own = (UIMenuController.shared.menuItems ?? []).map { ($0.title, $0.action) }
        return ([("Cut", "cut:"), ("Copy", "copy:"), ("Paste", "paste:")].map { (String(system: $0), Selector($1)) } + own).filter { d.tableView(self, canPerformAction: $0.1, forRowAt: i, withSender: nil) }.map { t, a in
            UIAction(title: t) { [weak self] _ in guard let self else { return }; delegate?.tableView(self, performAction: a, forRowAt: i, withSender: nil) }
        }
    }
    func rowStays(_ i: IndexPath, _ lit: Bool) { cells[i]?.setHighlighted(lit, animated: !lit) }
    func rowPreview(_ i: IndexPath, _ c: UIContextMenuConfiguration) -> UITargetedPreview? { delegate?.tableView(self, previewForHighlightingContextMenuWithConfiguration: c) }
    func rowLeaves(_ i: IndexPath, _ c: UIContextMenuConfiguration) -> UITargetedPreview? { delegate?.tableView(self, previewForDismissingContextMenuWithConfiguration: c) }
    func rowMenu(_ c: UIContextMenuConfiguration, tapped a: MenuMoves) { delegate?.tableView(self, willPerformPreviewActionForMenuWith: c, animator: a) }
    func rowMenu(_ c: UIContextMenuConfiguration, comes: Bool, _ a: MenuMoves) { if comes { delegate?.tableView(self, willDisplayContextMenu: c, animator: a) } else { delegate?.tableView(self, willEndContextMenuInteraction: c, animator: a) } }
    func rowMoves(_ i: IndexPath, at p: CGPoint) -> Bool { isEditing && sides.open == nil && cells[i].map { c in c.handlePlace?.contains(convert(p, to: c)) == true } == true }
    func rowFinds(_ from: IndexPath, over p: CGPoint, now: IndexPath) -> IndexPath {
        // The place whose middle is nearest, among those that it can have
        let near = indexPathsForVisibleRows ?? []
        func middle(_ i: IndexPath) -> CGFloat { let r = rectForRow(at: i), h = rectForRow(at: from).height; return i > from ? r.maxY - h / 2 : r.minY + h / 2 }
        return (near + [from]).min { abs(middle($0) - p.y) < abs(middle($1) - p.y) } ?? now
    }
    func rowAsks(_ from: IndexPath, _ best: IndexPath, now: IndexPath) -> IndexPath { delegate?.tableView(self, targetIndexPathForMoveFromRowAt: from, toProposedIndexPath: best) ?? best }
    func rowsPart(_ from: IndexPath, to: IndexPath) {
        gap = (from, to, rectForRow(at: from).height)
        UIView.animate(springDuration: 0.3, bounce: 0) { self.tile() }
    }
    func rowDrops(_ from: IndexPath, to: IndexPath?) {
        gap = nil
        guard let to, to != from, let c = cells[from] else { UIView.animate(springDuration: 0.3, bounce: 0) { self.tile() }; return }
        let h = parts![from.section].rows.high(from.row), many = from.section != to.section, n = parts![from.section].rows.count, m = parts![to.section].rows.count
        let out = Shift(gone: many ? [from.row] : [], new: [], moved: many ? [:] : [from.row: to.row]), into = Shift(gone: [], new: [to.row])
        parts![from.section].rows = parts![from.section].rows.moved(count: many ? n - 1 : n, out.to)
        if many { parts![to.section].rows = parts![to.section].rows.moved(count: m + 1, into.to) }
        parts![to.section].rows.set(to.row, h)
        moved(from: min(from.section, to.section))
        func new(_ i: IndexPath) -> IndexPath { i == from ? to : IndexPath(row: i.section == from.section ? out.to(i.row)! : many && i.section == to.section ? into.to(i.row)! : i.row, section: i.section) }
        cells = Dictionary(uniqueKeysWithValues: cells.map { (new($0.key), $0.value) })
        picked = Set(picked.map(new))
        dataSource?.tableView(self, moveRowAt: from, to: to)
        _ = c
        UIView.animate(springDuration: 0.3, bounce: 0) { self.tile() }
    }
}
extension UITableView: Laden, DropPlaces {
    func cargo(_ s: Dragging, at i: IndexPath) -> [UIDragItem] { dragDelegate?.tableView(self, itemsForBeginning: s, at: i) ?? [] }
    func cargoLook(_ i: IndexPath, dropped: Bool) -> UIPreviewParameters? { dropped ? dropDelegate?.tableView(self, dropPreviewParametersForRowAt: i) : dragDelegate?.tableView(self, dragPreviewParametersForRowAt: i) }
    func cargoTold(_ s: Dragging, begins: Bool) {
        guard let d = dragDelegate else { return }
        if !begins { return d.tableView(self, dragSessionDidEnd: s) }
        s.isRestrictedToDraggingApplication = d.tableView(self, dragSessionIsRestrictedToDraggingApplication: s)
        s.allowsMoveOperation = d.tableView(self, dragSessionAllowsMoveOperation: s)
        d.tableView(self, dragSessionWillBegin: s)
    }
    func cargoState(_ i: IndexPath, _ on: Int) { guard let c = cells[i] else { return }; c.drags = on == 0 ? .none : on == 1 ? .lifting : .dragging; c.dragStateDidChange(.init(rawValue: on)!) }
    func aims(_ i: IndexPath?, _ on: Bool) { for (k, c) in cells { c.aimed = !on ? .none : k == i ? .targeted : .notTargeted } }
    var rowMenus: RowMenus { menus }
    func cargoMoves(_ i: IndexPath) -> Bool { sourceSays.has("tableView:moveRowAt:to:") && source?.tableView(self, canMoveRowAt: i) == true }
    var isDock: Bool { dropDelegate != nil }
    var sorts: Bool { true }
    func dropPlaces(at p: CGPoint) -> [any DropPlace] { dropDelegate != nil || dock.from != nil ? [dock] : [] }
    func dockMay(_ s: Dragging) -> Bool { dropDelegate?.tableView(self, canHandle: s) == true }
    func dockTold(_ s: Dragging, _ e: Dock.Event) {
        switch e {
        case .enters: dropDelegate?.tableView(self, dropSessionDidEnter: s)
        case .exits: dropDelegate?.tableView(self, dropSessionDidExit: s)
        case .ends: dropDelegate?.tableView(self, dropSessionDidEnd: s)
        }
    }
    func dockSays(_ s: Dragging, _ i: IndexPath?) -> (proposal: UIDropProposal, intent: Int) { let p = dropDelegate!.tableView(self, dropSessionDidUpdate: s, withDestinationIndexPath: i); return (p, p.intent.rawValue) }
    /// What an app says while something is let go is seen at once, as all have made room already; what it doesn't say goes back.
    private func lands(_ f: () -> Void) {
        (gap, isLanding) = (nil, true)
        f()
        isLanding = false
        if stand == nil { UIView.animate(springDuration: 0.3, bounce: 0) { self.tile() } }
    }
    func dockGets(_ d: Dragging, _ to: IndexPath?, _ from: IndexPath?, _ p: UIDropProposal) { lands { dropDelegate?.tableView(self, performDropWith: RowLanding(d, to, from, p, self)) } }
    /// The place between two rows, or after the last, whose middle is nearest
    func place(for p: CGPoint) -> IndexPath? {
        let open = gap?.from == nil ? gap?.to : nil, h = openingHigh
        var last: IndexPath?
        for i in indexPathsForVisibleRows ?? [] {
            // Where it is now that the others have made room
            let down = open.map { i >= $0 } == true ? h : 0
            if let last, last.section != i.section, p.y < rectForHeader(inSection: i.section).minY + down { break }
            if p.y <= rectForRow(at: i).midY + down { return i }
            last = i
        }
        return last.map { IndexPath(row: $0.row + 1, section: $0.section) } ?? (parts?.isEmpty == false ? IndexPath(row: 0, section: 0) : nil)
    }
    private var openingHigh: CGFloat { rowHeight >= 0 ? rowHeight : Self.row }
    func opens(_ i: IndexPath?) { gap = i.map { (nil, $0, openingHigh) }; UIView.animate(springDuration: 0.3, bounce: 0) { self.tile() } }
    func closes() { gap = nil; UIView.animate(springDuration: 0.3, bounce: 0) { self.tile() } }
    /// The room that the others have made
    private var opening: CGRect {
        guard let g = gap else { return .zero }
        let n = parts![g.to.section].rows.count, y = g.to.row < n ? place(g.to).minY : n > 0 ? place(IndexPath(row: n - 1, section: g.to.section)).maxY : rectForHeader(inSection: g.to.section).maxY
        return CGRect(x: 0, y: y, width: bounds.width, height: g.high)
    }
    func frame(at i: IndexPath) -> CGRect? { if let stand, stand.who.at == i { return opening }; return parts != nil && i.section < parts!.count && i.row < parts![i.section].rows.count ? rectForRow(at: i) : nil }
    func stands(_ h: Standing) {
        gap = (nil, h.at, h.high >= 0 ? h.high : openingHigh)
        let c = dequeueReusableCell(withIdentifier: h.id) ?? UITableViewCell()
        stand = (h, c)
        h.dress(c)
        UIView.performWithoutAnimation { addSubview(c); tile(); c.layoutIfNeeded() }
    }
    func standsNoMore(_ h: Standing, _ then: ((IndexPath) -> Void)?) -> Bool {
        guard let s = stand, s.who === h else { return false }
        stand = nil
        s.cell.removeFromSuperview()
        lands { if let then { then(h.at); insertRows(at: [h.at], with: .none) } }
        return true
    }
    public var hasActiveDrag: Bool { dock.from != nil }
    public var hasActiveDrop: Bool { dock.isOver || stand != nil }
}

// MARK: Its controller

// The table of a controller of its own makes room for the keys, and shows the whole row that is written in. Measured: a table that an app has put into a
// controller itself doesn't, nor does it go to a row that isn't to be seen at all.
extension UITableView {
    func keysCame() {
        guard controller is UITableViewController, !Keyboard.isPulled else { return }
        DispatchQueue.main.async { [weak self] in self?.makesRoom() }
    }
    private func makesRoom() {
        guard let window else { return covered = 0 }
        let keys = Keyboard.isThere ? max(0, convert(bounds, to: nil).maxY - Keyboard.top(in: window)) : 0
        let row = Keyboard.isThere ? (window.first as? UIView).flatMap { $0.nearest(UITableViewCell.self) }.flatMap { $0.isDescendant(of: self) ? convert($0.bounds, from: $0) : nil } : nil
        func lies() {
            if covered != keys { covered = keys; setNeedsLayout(); layoutIfNeeded() }
            guard let row, row.intersects(bounds), going == .stands else { return }
            let i = adjustedContentInset, top = bounds.minY + i.top, end = bounds.maxY - i.bottom
            if row.maxY > end { contentOffset.y = min(row.maxY - bounds.height + i.bottom, row.minY - i.top) } else if row.minY < top { contentOffset.y = row.minY - i.top }
        }
        // As the keys come.
        if UIView.areAnimationsEnabled { UIView.animate(springDuration: 0.344, bounce: 0) { lies() } } else { lies() }
    }
}
@MainActor @preconcurrency open class UITableViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {
    private let look: UITableView.Style
    public init(style: UITableView.Style) { look = style; super.init(nibName: nil, bundle: nil) }
    public override init(nibName n: String?, bundle b: Bundle?) { look = .plain; super.init(nibName: n, bundle: b) }
    public required init?(coder: NSCoder) { look = .plain; super.init(coder: coder); coder.nib?.read(self) }
    open var tableView: UITableView! { get { view as? UITableView } set { view = newValue } }
    open var clearsSelectionOnViewWillAppear = true
    open var refreshControl: UIRefreshControl? { didSet { tableView.refreshControl = refreshControl } }
    open override func loadView() {
        if boards() { return }
        let t = UITableView(frame: UIScreen.main.bounds, style: look).follows()
        (t.dataSource, t.delegate) = (self, self)
        view = t
    }
    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if clearsSelectionOnViewWillAppear { for i in tableView.indexPathsForSelectedRows ?? [] { tableView.deselectRow(at: i, animated: animated) } }
    }
    open override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); tableView.flashScrollIndicators() }
    open override func setEditing(_ e: Bool, animated: Bool) { super.setEditing(e, animated: animated); tableView.setEditing(e, animated: animated) }
    open func numberOfSections(in tableView: UITableView) -> Int { tableView.still?.count ?? 1 }
    open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { tableView.still?[section].cells.count ?? 0 }
    open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { if let s = tableView.still { return s[indexPath.section].cells[indexPath.row] }; fatalError("a table controller that has rows says what is in them") }
    open func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { tableView.still?[section].title }
    open func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? { tableView.still?[section].under }
}

/// What holds the rows of cards
final class UITableViewWrapperView: UIView { override var part: AskedPart? { nil } }
