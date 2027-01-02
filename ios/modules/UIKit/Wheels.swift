@_spi(Modules) import Foundation
import CoreGraphics

// What is picked from wheels: rows of 32 points unless an app says more, the one in the middle picked once they stand.

/// A column of a picker. Three lie over each other, as on an iPhone: the one that turns, and what is seen over and under it.
final class Wheel: UIScrollView, UIScrollViewDelegate {
    /// How high a row is.
    var tall: CGFloat = 32 { didSet { if tall != oldValue { let r = rows; rows = r } } }
    var rows = 0 { didSet { contentSize = CGSize(width: bounds.width, height: CGFloat(max(1, rows)) * tall + max(0, bounds.height - tall)) } }
    /// Somebody turned it, and it stands at a row.
    var turned: ((Int) -> Void)?
    var scrolled: ((CGPoint) -> Void)?
    /// Where the picker itself has it turn to.
    private var goal: Int?
    override init(frame: CGRect) { super.init(frame: frame); delegate = self; contentInsetAdjustmentBehavior = .never; (showsVerticalScrollIndicator, showsHorizontalScrollIndicator) = (false, false) }
    required init?(coder: NSCoder) { nil }
    /// The wheel goes on over and under what is seen of it, with some room at its sides.
    override var part: AskedPart? {
        // There is something for each row in it, which has no place.
        let all = Asked.isDeep && !(superview?.superview is UIDatePicker) ? (0..<rows).map { _ in AskedPiece(self, .other, .zero, in: []).nowhere() } : []
        return AskedPart(.pickerWheel, all, frame: (superview as? UIPickerView).map { p in p.convert(p.reach(of: self), to: nil) })
    }
    override var accessibilityValue: String? { get { (superview as? UIPickerView)?.words(self, row) } set {} }
    override var accessibilityLabel: String? { get { accessibilityAttributedLabel?.string } set {} }
    override var accessibilityAttributedLabel: NSAttributedString? { get { said("Label") { $0.pickerView($1, accessibilityAttributedLabelForComponent: $2) } } set {} }
    override var accessibilityHint: String? { get { accessibilityAttributedHint?.string } set {} }
    override var accessibilityAttributedHint: NSAttributedString? { get { said("Hint") { $0.pickerView($1, accessibilityAttributedHintForComponent: $2) } } set {} }
    override var accessibilityUserInputLabels: [String]! { get { accessibilityAttributedUserInputLabels?.map(\.string) } set {} }
    override var accessibilityAttributedUserInputLabels: [NSAttributedString]! { get { said("UserInputLabels") { $0.pickerView($1, accessibilityAttributedUserInputLabelsForComponent: $2) } } set {} }
    private func said<T>(_ what: String, _ f: (any UIPickerViewAccessibilityDelegate, UIPickerView, Int) -> T?) -> T? { (superview as? UIPickerView)?.said(self, what, f) }
    override var accessibilityTraits: UIAccessibilityTraits { get { isChosen ? [.adjustable, .selected] : .adjustable } set {} }
    /// Apple's says so of the wheels of a date, and beside a day of those of its time, but not of a time alone.
    private var isChosen: Bool {
        guard let p = superview as? UIPickerView, let d = p.superview as? UIDatePicker else { return false }
        return d.datePickerMode == .date || d.datePickerMode == .dateAndTime && p.column(of: self).map { !d.isDay($0) } ?? false
    }
    override func layoutSubviews() { super.layoutSubviews(); let n = rows; if contentSize.width != bounds.width { rows = n } }

    /// The row it goes to, or that is the nearest to its middle.
    var row: Int { goal ?? max(0, min(rows - 1, Int((contentOffset.y / tall).rounded()))) }
    func go(to r: Int, animated: Bool) {
        let to = CGPoint(x: 0, y: CGFloat(r) * tall)
        goal = animated && to != contentOffset ? r : nil
        super.setContentOffset(to, animated: goal != nil)
    }
    override func setContentOffset(_ p: CGPoint, animated: Bool) {
        let own = goal != nil, turning = isScrollAnimating
        if animated || p != contentOffset { goal = nil }
        super.setContentOffset(p, animated: animated)
        // Stopped on its way.
        if !animated, turning, !own { rests() }
    }
    private func rests() { let r = row; goal = nil; super.setContentOffset(CGPoint(x: 0, y: CGFloat(r) * tall), animated: false); turned?(r) }
    /// Let go, it slows down as anything that scrolls, and comes to rest at a row.
    override func landing(_ to: CGPoint, from: CGPoint, _ speed: CGPoint) -> CGPoint { CGPoint(x: 0, y: max(0, min(CGFloat(rows - 1), (to.y / tall).rounded())) * tall) }
    /// A tap brings another row to the middle.
    func turn(by n: Int) {
        let to = max(0, min(rows - 1, row + n))
        guard to != row else { return }
        goal = nil
        super.setContentOffset(CGPoint(x: 0, y: CGFloat(to) * tall), animated: true)
    }
    func scrollViewDidScroll(_ v: UIScrollView) { scrolled?(contentOffset) }
    func scrollViewDidEndScrollingAnimation(_ v: UIScrollView) { if goal == nil { rests() } else { goal = nil } }
    func scrollViewDidEndDragging(_ v: UIScrollView, willDecelerate: Bool) { goal = nil; if !willDecelerate { rests() } }
    func scrollViewDidEndDecelerating(_ v: UIScrollView) { rests() }
}

@MainActor @preconcurrency open class UIPickerView: UIView {
    open weak var dataSource: (any UIPickerViewDataSource)? { didSet { reloadAllComponents() } }
    open weak var delegate: (any UIPickerViewDelegate)? { didSet { says = Says(delegate); reloadAllComponents() } }
    private var says = Says(nil)
    private var columns: [[Wheel]] = [], asked = true
    /// Nothing is drawn of it any more, as on an iPhone.
    open var showsSelectionIndicator = true
    /// The rows that an app makes views for, which are here while they can be seen. They are drawn on the drum, and have their window, their look and their size here.
    private struct Spot: Hashable { let c: Int, r: Int }
    private var made: [Spot: UIView] = [:]
    private lazy var shelf: UIView = { let v = UIView(); v.isHidden = true; v.isUserInteractionEnabled = false; addSubview(v); return v }()
    private var hasViews: Bool { draws == nil && says.has("pickerView:viewForRow:forComponent:reusing:") }
    private func stock() {
        guard hasViews, bounds.width > 0, let delegate else { return }
        var due: Set<Spot> = []
        for (c, all) in columns.enumerated() {
            let high = all[0].tall, at = all[0].contentOffset.y / high, far = .pi / 2 * around / high
            for r in max(0, Int((at - far).rounded(.up)))..<max(0, min(all[0].rows, Int(at + far) + 1)) { due.insert(Spot(c: c, r: r)) }
        }
        for (s, v) in made where !due.contains(s) { made[s] = nil; v.removeFromSuperview() }
        // Apple's never gives one that was there before back to the app.
        for s in due.sorted(by: { ($0.c, $0.r) < ($1.c, $1.r) }) {
            let old = made[s], v = old ?? delegate.pickerView(self, viewForRow: s.r, forComponent: s.c, reusing: nil)
            if old == nil { made[s] = v; shelf.addSubview(v) }
            let w = columns[s.c][0], room = room(s.c, columns.count), f = CGRect(x: room.minX, y: bounds.midY - w.tall / 2 + CGFloat(s.r) * w.tall - w.contentOffset.y, width: room.width, height: w.tall)
            if v.frame != f { v.frame = f }
        }
    }
    /// The view of a row, while there is one.
    open func view(forRow r: Int, forComponent c: Int) -> UIView? { _ = fill(); stock(); return made[Spot(c: c, r: r)] }
    open func rowSize(forComponent c: Int) -> CGSize { let all = fill(); return all.indices.contains(c) ? CGSize(width: span(c).wide, height: all[c][0].tall) : .zero }
    /// What the app says of a column to those who hear it, if it does
    fileprivate func said<T>(_ w: Wheel, _ what: String, _ f: (any UIPickerViewAccessibilityDelegate, UIPickerView, Int) -> T?) -> T? {
        guard says.has("pickerView:accessibility\(what)ForComponent:") || says.has("pickerView:accessibilityAttributed\(what)ForComponent:"), let d = delegate as? any UIPickerViewAccessibilityDelegate, let c = columns.firstIndex(where: { $0[0] === w }) else { return nil }
        return f(d, self, c)
    }
    /// The columns, made when they are first asked for.
    private func fill() -> [[Wheel]] {
        guard asked else { return columns }
        asked = false
        if tap == nil {
            let t = RowTap(target: nil, action: nil)
            t.told = { [weak self] in if let self { self.tapped($0.location(in: self)) } }
            addGestureRecognizer(t)
            tap = t
        }
        let n = dataSource?.numberOfComponents(in: self) ?? 0, was = columns.map { $0[0].row }
        if n != columns.count {
            columns.joined().forEach { $0.removeFromSuperview() }
            columns = (0..<n).map { c in
                let all = (0..<3).map { _ in Wheel(frame: .zero) }
                all.forEach(addSubview)
                all[1].isUserInteractionEnabled = false; all[2].isUserInteractionEnabled = false
                all[0].scrolled = { [weak self, weak a = all[1], weak b = all[2]] in a?.contentOffset = $0; b?.contentOffset = $0; self?.stock() }
                all[0].turned = { [weak self] r in guard let self else { return }; delegate?.pickerView(self, didSelectRow: r, inComponent: c) }
                return all
            }
            setNeedsLayout()
        }
        if draws == nil, !columns.isEmpty {
            given = says.has("pickerView:widthForComponent:") ? columns.indices.map { delegate?.pickerView(self, widthForComponent: $0) ?? 0 } : []
            isLow = false
            if !says.has("pickerView:rowHeightForComponent:") { stands() } else { for (c, all) in columns.enumerated() { let high = max(1, delegate?.pickerView(self, rowHeightForComponent: c) ?? 32); all.forEach { $0.tall = high } }; band = 2 + (columns.map { $0[0].tall }.max() ?? 32) }
        }
        made.values.forEach { $0.removeFromSuperview() }
        made = [:]
        for (c, all) in columns.enumerated() { let rows = numberOfRows(inComponent: c); all.forEach { $0.rows = rows }; all[0].go(to: max(0, min(rows - 1, c < was.count ? was[c] : 0)), animated: false) }
        return columns
    }
    /// Rows are lower in a picker that is lower than its own height, unless an app says how high they are.
    private func stands() {
        guard draws == nil, !says.has("pickerView:rowHeightForComponent:"), let now = columns.first?[0].tall else { return }
        isLow = bounds.height > 0 && bounds.height < 216
        let high: CGFloat = isLow ? 24 : 32
        band = high + 2
        guard now != high else { return }
        for all in columns { let r = all[0].row; all.forEach { $0.tall = high }; all[0].go(to: r, animated: false) }
    }
    open var numberOfComponents: Int { dataSource?.numberOfComponents(in: self) ?? 0 }
    open func numberOfRows(inComponent c: Int) -> Int { dataSource?.pickerView(self, numberOfRowsInComponent: c) ?? 0 }
    open func selectRow(_ r: Int, inComponent c: Int, animated: Bool) {
        let all = fill()
        guard all.indices.contains(c), r >= 0, r < numberOfRows(inComponent: c) else { return }
        all[c][0].go(to: r, animated: animated && window != nil)
    }
    open func selectedRow(inComponent c: Int) -> Int { let all = fill(); return all.indices.contains(c) && numberOfRows(inComponent: c) > 0 ? all[c][0].row : -1 }
    open func reloadAllComponents() { asked = true; setNeedsLayout() }
    open func reloadComponent(_ c: Int) { reloadAllComponents() }
    override open var part: AskedPart? { AskedPart(.picker, fill().compactMap(\.first)) }
    fileprivate func words(_ w: Wheel, _ r: Int) -> String? { columns.firstIndex { $0[0] === w }.flatMap { c in
        if hasViews { return made[Spot(c: c, r: r)].flatMap { v in v.accessibilityLabel ?? (v as? UILabel)?.text ?? v.subviews.compactMap { ($0 as? UILabel)?.text }.first } }
        if draws == nil, says.has("pickerView:attributedTitleForRow:forComponent:"), let s = delegate?.pickerView(self, attributedTitleForRow: r, forComponent: c) { return s.string }
        return delegate?.pickerView(self, titleForRow: r, forComponent: c)
    } }
    /// Goes to the row with those words, for a test: as a finger would, and whoever listens hears of it.
    func turn(_ w: Wheel, to v: String) -> Bool {
        let now = w.row, all = (0..<max(0, w.rows)).sorted { abs($0 - now) < abs($1 - now) }
        guard let r = all.first(where: { words(w, $0) == v }) else { return false }
        w.turn(by: r - now)
        return true
    }
    private static let turn: CGFloat = 0.35875, chosen: CGFloat = 0.804
    /// How large the drum is that the rows lie on.
    private var around: CGFloat { isLow ? 9.6 + 0.3675 * bounds.height : band < 33 ? 85 : 89 }
    private var isLow = false
    /// How far a row is from the next one on it
    private func turn(_ high: CGFloat) -> CGFloat { isLow ? 24.7 / around : Self.turn * high / 32 }
    private final class RowTap: UITapGestureRecognizer {
        var told: ((RowTap) -> Void)?
        override var state: State { didSet { if state == .ended { told?(self) } } }
    }
    private var tap: RowTap?
    /// How wide its wheels are, if each asks for a width of its own, and whether the one that it has is no larger than itself.
    var widths: [CGFloat] = [] { didSet { setNeedsLayout() } }
    @_spi(Modules) public var isOne = false
    fileprivate func column(of w: Wheel) -> Int? { columns.firstIndex { $0[0] === w } }
    /// How wide an app wants them
    private var given: [CGFloat] = []
    /// Where a wheel is: what goes round reaches over what is seen of it. The first is where one begins to read.
    fileprivate func span(_ c: Int) -> (x: CGFloat, wide: CGFloat) { let s = along(c), r = mirrored(CGRect(x: s.x, y: 0, width: s.wide, height: 1)); return (r.minX, s.wide) }
    private func along(_ c: Int) -> (x: CGFloat, wide: CGFloat) {
        let n = CGFloat(max(1, columns.count))
        var widths = draws == nil ? given : widths
        // Where they are wider than it, all lose as much.
        if draws != nil, let over = Optional(widths.reduce(0, +) + 5 * (n - 1) + 2 - bounds.width), over > 0 { let each = (over / n).rounded(.down), rest = Int(over - each * n); widths = widths.enumerated().map { max(0, $1 - each - ($0 < rest ? 1 : 0)) } }
        guard widths.count == columns.count, !widths.isEmpty else { let wide = ((bounds.width - 18 - 5 * (n - 1)) / n).rounded(.down); return (9 + CGFloat(c) * (wide + 5), wide) }
        return (((bounds.width - widths.reduce(0, +) - 5 * (n - 1)) / 2).rounded() + widths[..<c].reduce(0) { $0 + $1.rounded() + 5 }, widths[c].rounded())
    }
    /// Where a wheel is from side to side
    fileprivate func sides(_ c: Int) -> (left: CGFloat, right: CGFloat) { let s = span(c); return (s.x, s.x + s.wide) }
    fileprivate func reach(of w: Wheel) -> CGRect {
        guard !isOne, let c = columns.firstIndex(where: { $0[0] === w }) else { return bounds }
        let s = span(c)
        return CGRect(x: s.x, y: -37.5, width: s.wide, height: bounds.height + 75)
    }
    private func column(at x: CGFloat) -> Int { columns.indices.min { a, b in func far(_ c: Int) -> CGFloat { let s = span(c); return max(s.x - x, x - s.x - s.wide) }; return far(a) < far(b) } ?? 0 }
    private func tapped(_ p: CGPoint) {
        let y = p.y - bounds.midY
        guard !columns.isEmpty, abs(y) > band / 2 else { return }
        columns[column(at: p.x)][0].turn(by: Int((asin(max(-1, min(1, y / around))) / turn(columns[column(at: p.x)][0].tall)).rounded()))
    }
    /// A finger turns a wheel wherever it is on it.
    open override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        guard let v = super.hitTest(p, with: event) else { return nil }
        return (v is Wheel || v === self) && !columns.isEmpty ? columns[column(at: p.x)][0] : v
    }
    /// Who draws a row in its room: the list, the row, the column, the room, whether it is the one in the middle, px to a point.
    @_spi(Modules) public var draws: ((DisplayList, Int, Int, CGRect, Bool, CGFloat) -> Void)?
    /// The height of the band in the middle, and where columns are that aren't as wide as each other.
    @_spi(Modules) public var band: CGFloat = 34
    private func room(_ c: Int, _ n: Int) -> CGRect { if draws == nil, given.count == n, n > 0 { let s = span(c); return CGRect(x: s.x, y: 0, width: s.wide, height: 32) }; if hasViews { let s = span(c); return CGRect(x: s.x, y: 0, width: s.wide, height: 32) }; let w = (bounds.width - 18) / CGFloat(n); return mirrored(CGRect(x: 9 + CGFloat(c) * w, y: 0, width: w, height: 32)) }
    private func row(_ list: DisplayList, _ r: Int, _ c: Int, _ room: CGRect, _ mid: Bool, _ scale: CGFloat) {
        if let draws { return draws(list, r, c, room, mid, scale) }
        if hasViews {
            guard let v = made[Spot(c: c, r: r)] else { return }
            v.layer.layoutIfNeeded()
            list.save()
            list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: room.minX, ty: room.midY - v.bounds.height / 2))
            v.layer.writeOwn(into: list, scale: scale)
            return list.restore()
        }
        if says.has("pickerView:attributedTitleForRow:forComponent:"), let own = delegate?.pickerView(self, attributedTitleForRow: r, forComponent: c) {
            // In its own colours, and in the letters that the wheel has.
            let s = NSMutableAttributedString(attributedString: own)
            s.addAttribute(.font, value: UIFont.systemFont(ofSize: mid ? 23.5 : 21), range: NSRange(location: 0, length: s.length))
            let l = s.lines(font: .systemFont(ofSize: 21))
            return s.write(l, at: CGPoint(x: room.midX - l.size.width / 2, y: room.midY - l.size.height / 2), font: .systemFont(ofSize: 21), color: Looks.ink(.label, traitCollection), into: list)
        }
        let font = UIFont.systemFont(ofSize: mid ? 23.5 : 21), s = NSAttributedString(string: delegate?.pickerView(self, titleForRow: r, forComponent: c) ?? "?", attributes: [.font: font]), l = s.lines(font: font)
        s.write(l, at: CGPoint(x: room.midX - l.size.width / 2, y: room.midY - l.size.height / 2), font: font, color: Looks.ink(.label, traitCollection), into: list)
    }
    /// The rows lie on a drum that is seen from the front; the ones on it are pale, and those far up or down paler still.
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let all = fill(), mid = bounds.midY, half = band / 2, around = around, wide = CGRect(x: 0, y: mid - 108, width: bounds.width, height: 216)
        guard !all.isEmpty else { return }
        seen {
            list.save()
            list.clip(.rect(bounds))
            for part in [CGRect(x: 0, y: wide.minY, width: wide.width, height: 108 - half), CGRect(x: 0, y: mid + half, width: wide.width, height: 108 - half)] {
                list.save()
                list.clip(.rect(part))
                list.layer(opacity: 0.447)
                for (c, column) in all.enumerated() {
                    let high = column[0].tall, turn = turn(high), at = column[0].contentOffset.y / high, count = column[0].rows, room = room(c, all.count), far = Int(.pi / 2 / turn)
                    for r in max(0, Int(at) - far)..<max(0, min(count, Int(at) + far + 2)) {
                        let a = (CGFloat(r) - at) * turn
                        guard abs(a) < .pi / 2 - 0.02 else { continue }
                        let k = CGSize(width: 1 - 0.06 * (1 - cos(a)), height: cos(a)), own = CGRect(x: draws == nil ? bounds.midX + (room.midX - bounds.midX) * 0.9 - room.width / 2 : room.minX, y: -16, width: room.width, height: 32)
                        list.save()
                        list.transform(CGAffineTransform(a: k.width, b: 0, c: 0, d: k.height, tx: bounds.midX * (1 - k.width), ty: mid + around * sin(a)))
                        row(list, r, c, own, false, scale)
                        list.restore()
                    }
                }
                let stops: [Ink.Stop] = [(0, 0), (0.2, 0.72), (0.4, 0.79), (0.5, Self.chosen), (0.6, 0.79), (0.8, 0.72), (1, 0)].map { (CGColor(gray: 0, alpha: $0.1), $0.0) }, far = max(1, min(108, mid) - 10)
                list.layer(blend: .destinationIn)
                list.fill(.rect(part), .linear(stops, CGPoint(x: 0, y: mid - far), CGPoint(x: 0, y: mid + far)))
                list.restore()
                list.restore()
                list.restore()
            }
            list.save()
            list.clip(.rect(CGRect(x: 0, y: mid - half, width: bounds.width, height: band)))
            // The one that is chosen is as pale as the middle of the others' veil, but for those of a date.
            if draws == nil { list.layer(opacity: Self.chosen) }
            for (c, column) in all.enumerated() {
                let high = column[0].tall, at = column[0].contentOffset.y / high, count = column[0].rows, room = room(c, all.count)
                for r in max(0, Int(at) - 1)..<max(0, min(count, Int(at) + 3)) where abs(CGFloat(r) - at) < 1.05 { row(list, r, c, CGRect(x: room.minX, y: mid - 16 + (CGFloat(r) - at) * high, width: room.width, height: 32), true, scale) }
            }
            if draws == nil { list.restore() }
            list.restore()
            // The band lies over them.
            list.fill(Looks.capsule(CGRect(x: 9, y: mid - half, width: bounds.width - 18, height: band)), .color(CGColor(red: 0.455, green: 0.455, blue: 0.5, alpha: traitCollection.userInterfaceStyle == .dark ? 0.18 : 0.08)))
            list.restore()
        }
    }
    open override var intrinsicContentSize: CGSize { CGSize(width: 320, height: 216) }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    open override func layoutSubviews() {
        super.layoutSubviews()
        let all = fill(), wide = bounds.width / CGFloat(max(1, all.count))
        stands()
        for (c, column) in all.enumerated() {
            let high = column[0].tall
            let x = mirrored(CGRect(x: CGFloat(c) * wide, y: 0, width: wide, height: 1)).minX, y = (bounds.height - high) / 2
            column[0].frame = CGRect(x: x, y: y, width: wide, height: high)
            column[1].frame = CGRect(x: x, y: 0, width: wide, height: max(0, y))
            column[2].frame = CGRect(x: x, y: y + high, width: wide, height: max(0, y))
        }
        stock()
    }
}

@MainActor @preconcurrency open class UIDatePicker: UIControl {
    @_foreign public nonisolated enum Mode: Int, Sendable { case time, date, dateAndTime, countDownTimer, yearAndMonth }
    open var date = Date() { didSet { date = even(date); if !still { isDated = true; show(animated: false) } } }
    open var minimumDate: Date? { didSet { if minimumDate != oldValue { month?.show() } } }
    open var maximumDate: Date? { didSet { if maximumDate != oldValue { month?.show() } } }
    open override var isEnabled: Bool { didSet { if isEnabled != oldValue { month?.show(); [day, time].forEach { $0?.setNeedsDisplay() } } } }
    open var calendar: Calendar! = .current { didSet { build() } }
    open var locale: Locale? { didSet { build() } }
    open var timeZone: TimeZone? { didSet { build() } }
    open var datePickerMode = Mode.dateAndTime { didSet { if datePickerMode != oldValue { build() } } }
    open var preferredDatePickerStyle = UIDatePickerStyle.automatic { didSet {
        guard preferredDatePickerStyle != oldValue else { return }
        keepsEven()
        build()
        // Who sets no frame has one as large as it wants to be from here on.
        frame.size = sizeThatFits(bounds.size)
    } }
    open var minuteInterval = 1 { didSet { if minuteInterval != oldValue { keepsEven(); build() } } }
    /// Asked of a timer that was given a date and nothing since, it is how late it is there.
    open var countDownDuration: TimeInterval {
        get { guard isDated, datePickerMode == .countDownTimer else { return lasts }; let at = own.dateComponents([.hour, .minute], from: date); return TimeInterval((at.hour ?? 0) * 60 + (at.minute ?? 0)) * 60 }
        set { (lasts, isDated) = (newValue, false); if !still { show(animated: false) } }
    }
    private var lasts: TimeInterval = 0, isDated = false
    /// Once it is to round, what it has loses its seconds as well.
    open var roundsToMinuteInterval = true { didSet { if roundsToMinuteInterval, !oldValue { let s = own.component(.second, from: date), d = even(date).addingTimeInterval(-Double(s)); if d != date { (still, date) = (true, d); still = false } } } }
    /// The minutes that its steps have, the last of them before; the month in place has no seconds either.
    private func even(_ d: Date) -> Date {
        let at = own.dateComponents([.minute, .second, .nanosecond], from: d), over = roundsToMinuteInterval && datePickerMode != .countDownTimer ? (at.minute ?? 0) % max(1, min(30, minuteInterval)) : 0
        let seconds = preferredDatePickerStyle == .inline ? Double(at.second ?? 0) + Double(at.nanosecond ?? 0) / 1e9 : 0
        return over > 0 || seconds > 0 ? d.addingTimeInterval(-Double(over * 60) - seconds) : d
    }
    private func keepsEven() { let d = even(date); if d != date { (still, date) = (true, d); still = false } }
    open var datePickerStyle: UIDatePickerStyle { hasWheels ? .wheels : preferredDatePickerStyle == .automatic ? .compact : preferredDatePickerStyle }
    open func setDate(_ d: Date, animated: Bool) { still = true; date = d; isDated = true; still = false; show(animated: animated) }
    /// Wheels are as large as they always were.
    open override var intrinsicContentSize: CGSize {
        if hasWheels { return CGSize(width: 320, height: Phone.current.isLying ? 162 : 216) }
        if isInline { return CGSize(width: 320, height: inlineHeight(room)) }
        let all = [day, time].compactMap { $0 }, wide = all.map(\.fit), high = all.map(\.high).max() ?? 36
        return stands ? CGSize(width: (wide.max() ?? 0) + 2 * pad, height: all.reduce(-4) { $0 + $1.high + 4 } + 2 * pad) : CGSize(width: wide.reduce(-4) { $0 + $1 + 4 } + 2 * pad, height: high + 2 * pad)
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize {
        guard !hasWheels, size.width > 0, size.width < 10_000 else { return intrinsicContentSize }
        // Plates are at the end of all there is.
        if !isInline { return CGSize(width: size.width, height: intrinsicContentSize.height) }
        // A month has a width of its own, whatever it could have.
        return fits(320)
    }
    /// How large a month is, that is made as wide as this.
    @_spi(Modules) public final func fits(_ wide: CGFloat) -> CGSize { CGSize(width: wide, height: inlineHeight(wide)) }

    // MARK: Its wheels
    private enum Part { case day, hour, minute, half, month, dayOfMonth, year, hours }
    private final class Wheels: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        weak var picker: UIDatePicker?
        var parts: [Part] = []
        func numberOfComponents(in v: UIPickerView) -> Int { parts.count }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent c: Int) -> Int { picker?.count(parts[c]) ?? 0 }
        func pickerView(_ v: UIPickerView, didSelectRow: Int, inComponent c: Int) { picker?.turned(parts[c]) }
        func pickerView(_ v: UIPickerView, titleForRow r: Int, forComponent c: Int) -> String? { picker.map { $0.said(parts[c], r) } }
    }
    /// Wheels that go round do so this many times.
    private static let laps = 100
    private var still = false, view: UIPickerView?, wheels = Wheels(), origin = Date()
    private var hasWheels: Bool { preferredDatePickerStyle == .wheels || datePickerMode == .countDownTimer || datePickerMode == .yearAndMonth }
    /// The calendar that its wheels go by.
    var own: Calendar { var c = calendar ?? .current; if let timeZone { c.timeZone = timeZone }; if let locale { c.locale = locale }; return c }
    /// The hours go to twelve twice, and past noon the wheel beside them turns too.
    private lazy var halves: Bool = Self.halves(own.locale ?? .current)
    private static func halves(_ l: Locale) -> Bool { DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: l)?.contains { "abB".contains($0) } ?? false }
    private func round(_ p: Part) -> Int { switch p { case .hour: 24; case .minute: 60 / max(1, min(30, minuteInterval)); case .month: 12; case .dayOfMonth: 31; default: 0 } }
    private func count(_ p: Part) -> Int { switch p { case .day: 20_001; case .half: 2; case .year: 10_000; case .hours: 24; default: round(p) * Self.laps } }
    private func build() {
        defer { invalidateIntrinsicContentSize() }
        plates()
        guard hasWheels else { view?.removeFromSuperview(); view = nil; show(animated: false); setNeedsLayout(); return }
        halves = Self.halves(own.locale ?? .current)
        let way = Array(order("MMMEdjmm").utf8)
        func at(_ all: [UInt8]) -> Int { way.firstIndex(where: all.contains) ?? way.count }
        // From right to left the first is at the right, but a time is written as ever, and what half of the day it is stands at its other side.
        // The half of the day is before the hour in Chinese and Korean, and the time before the day in Vietnamese.
        let hours = at([72, 75, 104, 107]), two: [Part] = isTurned ? [.minute, .hour] : [.hour, .minute], time = !halves ? two : at([66, 97, 98]) < hours ? [.half] + two : two + [.half]
        wasTurned = isTurned
        switch datePickerMode {
        case .time: wheels.parts = time
        case .date:
            let order = order("yMMMMd")
            wheels.parts = [(Part.month, order.firstIndex(of: "M")), (.dayOfMonth, order.firstIndex(of: "d")), (.year, order.firstIndex(of: "y"))].sorted { ($0.1 ?? order.endIndex) < ($1.1 ?? order.endIndex) }.map(\.0)
        case .dateAndTime: wheels.parts = hours < at([100]) ? time + [.day] : [.day] + time; origin = own.startOfDay(for: date)
        case .countDownTimer: wheels.parts = [.hours, .minute]
        case .yearAndMonth:
            let order = order("yMMMM")
            wheels.parts = (order.firstIndex(of: "y") ?? order.endIndex) < (order.firstIndex { $0 == "M" || $0 == "L" } ?? order.startIndex) ? [.year, .month] : [.month, .year]
        }
        wheels.picker = self
        let v = view ?? { let v = UIPickerView(); view = v; addSubview(v); v.delegate = wheels; v.draws = { [weak self] list, r, c, room, mid, _ in self?.write(r, c, room, mid, into: list) }; return v }()
        v.dataSource = wheels
        v.widths = wheels.parts.map(wide)
        show(animated: false)
        setNeedsLayout()
    }
    /// How the language puts the parts of a date, without the words that it says between them: `'Ngày' d 'tháng' M`, `EEE, MMM d 'at' h:mm a`
    private func order(_ template: String) -> String {
        (DateFormatter.dateFormat(fromTemplate: template, options: 0, locale: own.locale ?? .current) ?? template).split(separator: "'", omittingEmptySubsequences: false).enumerated().map { $0.offset % 2 == 0 ? String($0.element) : " " }.joined()
    }
    private var wasTurned = false
    override func traitsMayHaveChanged(deep: Bool) { super.traitsMayHaveChanged(deep: deep); if hasWheels, isTurned != wasTurned { build() } }
    private var isTurned: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    private func number(_ n: Int, pads: Bool = false) -> String { Digits.write(n, pads: pads, own.locale) }
    /// The digits of a clock are as wide as each other; those of a day and of a timer aren't.
    private func isClock(_ p: Part) -> Bool { p == .hours || p == .hour || p == .minute }
    fileprivate func isDay(_ c: Int) -> Bool { wheels.parts.indices.contains(c) && wheels.parts[c] == .day }
    /// The widest words of each language's wheels, measured once; the numbers beside them are an iPhone's in 29 languages.
    private static var widest: [String: CGFloat] = [:]
    private static let large = UIFont.systemFont(ofSize: 23.5), label = UIFont.systemFont(ofSize: 17, weight: .semibold)
    /// What a wheel needs for the widest of its words; the outer ones of a time by itself have more beside them.
    private func wide(_ p: Part) -> CGFloat {
        let alone = datePickerMode == .time, timer = datePickerMode == .countDownTimer
        func most(_ all: [String], _ f: UIFont = UIDatePicker.large) -> CGFloat { all.reduce(0) { max($0, NSAttributedString(string: $1, attributes: [.font: f]).size().width) } }
        func once(_ make: () -> CGFloat) -> CGFloat { let key = "\(p) \(timer) \(own.locale?.identifier ?? "")"; return Self.widest[key] ?? { let w = make(); Self.widest[key] = w; return w }() }
        return switch p {
        case .month: once { most((0..<12).map { words(p, $0) }) + 20 }.rounded(.up)
        case .dayOfMonth: once { most((0..<31).map { words(p, $0) }) + 20 }.rounded(.up)
        case .year: once { let y = words(p, 2006); return most([y]) + (y.last == "年" ? 22.5 : 20) }.rounded(.up)
        // The widest day of the week with the widest date
        case .day: once {
            let from = own.date(from: DateComponents(year: 2027, month: 1, day: 1)) ?? date
            func all(_ u: Calendar.Component, _ n: Int, from: Date) -> [Date] { (0..<n).map { own.date(byAdding: u, value: $0, to: from) ?? from } }
            func long(_ d: Date) -> CGFloat { most([say(d, "MMMd")]) }
            let day = all(.day, 31, from: from).max { long($0) < long($1) } ?? from
            return most(all(.day, 7, from: from).map { say($0, "'EEE", alone: true) + ", " }) + (all(.month, 12, from: day).map(long).max() ?? 0) + 1.06
        }.rounded(.up)
        // Both have room for the longer of the words that stand beside them, or for a longer one that they don't say.
        case .hours, .minute where timer: once { most(Self.counted.map { [$0] } ?? [beside(true, 19), beside(false, 19)], Self.label) + 34.29 }
        case .hour: once { most((0..<24).map { words(p, $0) }) + 20 }.rounded(.up) + (alone ? 10 : 0)
        case .half: once { most(partsOfDay ? (0..<24).map { half($0) } : [own.amSymbol, own.pmSymbol]) + 16 }.rounded(.up) + (alone ? 14 : 0)
        default: 50
        }
    }
    private static let counted = ["de": "Stunde", "fi": "tuntia", "fr": "heures", "uk": "година"][String((Bundle.main.preferredLocalizations.first ?? "").prefix(2))]
    /// `hours` and `min`, what a timer counts
    private func beside(_ hours: Bool, _ n: Int) -> String {
        (hours ? String(system: "{0} hours", one: "{0} hour", n) : String(system: "{0} min", one: "{0} min", n)).filter { !$0.isNumber }.trimmingCharacters(in: .whitespaces)
    }
    /// Whether it is said which part of the day it is, evening or night, and not which half
    private var partsOfDay: Bool { DateFormatter.dateFormat(fromTemplate: "jmm", options: 0, locale: own.locale ?? .current)?.contains("B") ?? false }
    private func half(_ hour: Int) -> String { own.date(from: DateComponents(year: 2001, month: 1, day: 1, hour: hour)).map { say($0, "'B", alone: false) } ?? "" }

    // MARK: What it looks like

    private var formats: [String: DateFormatter] = [:]
    /// Words for a date, by a template or by the styles that the locale has.
    func say(_ d: Date, _ template: String, alone: Bool) -> String { say(d, template, day: .none, alone: alone) }
    func say(_ d: Date, _ template: String = "", day: DateFormatter.Style = .none, time: DateFormatter.Style = .none, alone: Bool = false) -> String {
        let key = "\(alone)|\(template)|\(day.rawValue)|\(time.rawValue)|\(own.locale?.identifier ?? "")|\(own.timeZone.identifier)"
        let f = formats[key] ?? { let f = DateFormatter(); (f.calendar, f.locale, f.timeZone) = (own, own.locale ?? .current, own.timeZone); if template.isEmpty { (f.dateStyle, f.timeStyle) = (day, time) } else { if template.first == "'" { f.dateFormat = String(template.dropFirst()) } else { f.setLocalizedDateFormatFromTemplate(template) } }; if alone { f.formattingContext = .standalone }; formats[key] = f; return f }()
        return f.string(from: d)
    }
    /// A time is read with what it counts.
    private func said(_ p: Part, _ r: Int) -> String {
        switch p {
        case .day: day(r, ", ")
        // Digits of their own, as Arabic has them: an hour is in them if the wheels and who reads both have them, and the minutes if one of the two has.
        case .hour: { let h = halves ? (r % 24 + 11) % 12 + 1 : r % 24; return String(system: "{0} o’clock", one: "{0} o’clock", h, written: number(h) == Digits.write(h, .current) ? words(p, r) : "\(h)") }()
        case .minute: { let m = r % round(p) * max(1, min(30, minuteInterval)); return datePickerMode == .countDownTimer ? String(system: "{0} min", one: "{0} min", m) : String(system: "{0} minutes", one: "{0} minute", m, written: words(p, r).first?.isASCII == true ? Digits.write(m, pads: true, .current) : words(p, r)) }()
        case .hours: String(system: "{0} hours", one: "{0} hour", r)
        default: words(p, r)
        }
    }
    override open var part: AskedPart? {
        let all = [time, day].compactMap { $0 }
        if let month = subviews.first(where: { $0 is MonthView }) as? MonthView {
            guard datePickerMode == .dateAndTime, let time else { return AskedPart(.datePicker, month.shells) }
            // The button of the time is as long as its line, and what opens is at the end of it.
            let r = CGRect(x: month.frame.minX + 8, y: time.frame.minY, width: month.frame.width - 16, height: time.frame.height), f = UIFont.own(.headline, .semibold)
            let word = mirrored(CGRect(x: r.minX, y: r.minY + 8, width: NSAttributedString(string: String(system: "Time"), attributes: [.font: f]).lines(font: f).size.width, height: (f.lineHeight * 3).rounded(.up) / 3), in: r)
            let inside = [AskedPiece(self, .button, words(day: false), r, enabled: isEnabled, point: convert(CGPoint(x: time.frame.midX, y: time.frame.midY), to: nil)), AskedPiece(self, .staticText, String(system: "Time"), word)]
            return AskedPart(.datePicker, month.shells + [AskedPiece(self, .other, String(system: "Time Picker"), CGRect(x: r.minX - 8, y: r.minY, width: r.width + 16, height: r.height + 2), in: inside)])
        }
        if all.isEmpty || isInline { return AskedPart(.datePicker) }
        if all.count == 1 { return AskedPart(.datePicker, [AskedPiece(self, .button, all[0] === day ? String(system: "Date Picker") : String(system: "Time Picker"), value: words(day: all[0] === day), bounds, enabled: isEnabled)]) }
        return AskedPart(.datePicker, [AskedPiece(self, .button, String(system: "Date and Time Picker"), value: "\(words(day: false)), \(words(day: true))", in: [day!, time!], enabled: isEnabled)])
    }
    private func words(_ p: Part, _ r: Int) -> String {
        switch p {
        case .day: return day(r, " ")
        case .hour: let h = r % 24; return halves ? number((h + 11) % 12 + 1) : number(h, pads: order("Hm").contains("HH"))
        case .minute: let m = r % round(p) * max(1, min(30, minuteInterval)); return number(m, pads: datePickerMode != .countDownTimer)
        case .half: return partsOfDay ? half(own.component(.hour, from: date) % 12 + r * 12) : r == 0 ? own.amSymbol : own.pmSymbol
        case .month where datePickerMode == .date && !order("yMMMMd").contains("MMM") && !after("M").isEmpty && own.identifier == .gregorian: return number(r % 12 + 1) + after("M")
        case .month: return named(DateComponents(year: 2001, month: r % 12 + 1, day: 1), datePickerMode == .date ? "'MMMM" : "MMMM") ?? own.standaloneMonthSymbols[r % 12]
        case .dayOfMonth: return number(r % 31 + 1) + after("d")
        // `2024.` in Hungary also in English
        case .year: let y = named(DateComponents(year: r + 1, month: 1, day: 1), "y") ?? number(r + 1); return y == number(r + 1) ? y + after("y") : y
        case .hours: return number(r)
        }
    }
    /// What stands right after the number of a day or a month in a date: `14.`, `14日`, `11月`
    private func after(_ c: Character) -> String { let all = order("yMMMMd"); return all.lastIndex(of: c).flatMap { all[all.index(after: $0)...].first }.map { $0 == "." || $0 > "\u{2E80}" ? String($0) : "" } ?? "" }
    /// What a year or a month of ours is called when it stands alone: `Noviembre`, `2023年`; a month beside a day is called as with it, `marraskuuta`.
    private func named(_ c: DateComponents, _ template: String) -> String? { own.identifier == .gregorian ? own.date(from: c).map { say($0, template, alone: true) } : nil }
    /// `Tue Nov 14`, and the day of the week after the date where it is written so
    private func day(_ r: Int, _ between: String) -> String {
        guard let d = own.date(byAdding: .day, value: r - 10_000, to: origin) else { return "" }
        let l = own.locale ?? .current
        if own.isDateInToday(d) { let f = DateFormatter(); (f.locale, f.dateStyle, f.doesRelativeDateFormatting) = (l, .medium, true); return f.string(from: d) }
        let way = Array((DateFormatter.dateFormat(fromTemplate: "MMMEd", options: 0, locale: l) ?? "").utf8), last = (way.firstIndex { $0 == 69 || $0 == 99 } ?? 0) > (way.firstIndex(of: 100) ?? .max)
        return last ? say(d, "MMMd", alone: true) + between + say(d, "'EEE") : say(d, "'EEE", alone: true) + between + say(d, "MMMd")
    }
    /// Where a wheel's words stand: 0 what they start at, 0.5 their middle, 1 their end; and the same for the pale ones.
    private func spot(_ p: Part, _ c: Int) -> (line: CGFloat, mid: CGFloat, pale: CGFloat) {
        let short: CGFloat = halves ? 0 : 1, mid = bounds.midX
        guard let at = view?.sides(c) else { return (0.5, mid, mid) }
        // By their end, which is the left where it is read from the right.
        let back = isTurned, first = c == 0
        func ends(_ a: CGFloat, _ b: CGFloat) -> (CGFloat, CGFloat, CGFloat) { back ? (0, at.left + a, at.left + b) : (1, at.right - a, at.right - b) }
        switch p {
        case .hour where datePickerMode == .time: return (1, at.left + 28.5, at.left + 24.8)
        case .month where datePickerMode == .yearAndMonth: return (0, at.left - 0.3, at.left + 4)
        case .hours: return back ? (0, at.right - 28.7, at.right - 25.2) : (1, at.left + 28.7, at.left + 25.2)
        case .minute where datePickerMode == .countDownTimer: return back ? (0, at.right - 29, at.right - 25.5) : (1, at.left + 29, at.left + 25.5)
        // What has a word behind its number begins where the wheel does, `14日`; a month's name begins a little later where it isn't the first.
        case .month where first: return (0, at.left, at.left + 6.7)
        case .month: let x: CGFloat = words(p, 0).first?.isNumber == true ? 0 : 9; return (0, at.left + x, at.left + x + 0.3)
        case .dayOfMonth where !after("d").isEmpty: return (0, at.left, at.left + 0.3)
        case .dayOfMonth: return (1, at.right - 20, at.right - 23.3)
        case .day: return ends(14, 13.3)
        case .hour: return (1, at.right - 16 - 4 * short, at.right - 19.7 - 4 * short)
        case .minute: return (0.5, (at.left + at.right) / 2 + 0.5, (at.left + at.right) / 2 - 0.3)
        default: return (0.5, (at.left + at.right) / 2, (at.left + at.right) / 2)
        }
    }
    private func write(_ r: Int, _ c: Int, _ room: CGRect, _ mid: Bool, into list: DisplayList) {
        guard wheels.parts.indices.contains(c) else { return }
        // What a timer counts stands still beside its wheels.
        if mid, datePickerMode == .countDownTimer, let view, r == view.selectedRow(inComponent: c) {
            let hours = wheels.parts[c] == .hours, s = NSAttributedString(string: beside(hours, hours ? r : r % round(.minute) * max(1, min(30, minuteInterval))), attributes: [.font: Self.label]), l = s.lines(font: .systemFont(ofSize: 17)), at = view.sides(c), back = isTurned
            s.write(l, at: CGPoint(x: back ? at.right - (hours ? 35 : 34.5) - l.size.width : at.left + (hours ? 35 : 34.5), y: bounds.midY - l.size.height / 2 + 1), font: Self.label, color: Looks.ink(isEnabled ? .label : .tertiaryLabel, traitCollection), into: list)
        }
        let p = wheels.parts[c], at = spot(p, c), plain = UIFont.systemFont(ofSize: mid ? 23.5 : 21), font = isClock(p) ? plain.withEvenDigits : plain, s = NSAttributedString(string: words(p, r), attributes: [.font: font]), l = s.lines(font: font)
        // No time at all can't be counted.
        let never = datePickerMode == .countDownTimer && p == .minute && r % round(p) == 0 && wheels.parts.firstIndex(of: .hours).map { view?.selectedRow(inComponent: $0) } == 0
        s.write(l, at: CGPoint(x: (mid ? at.mid : at.pale) - l.size.width * at.line, y: room.midY - l.size.height / 2), font: font, color: Looks.ink(isEnabled && !never ? .label : .tertiaryLabel, traitCollection), into: list)
    }
    // MARK: Its plates and its month

    private var month: MonthView?, time: DatePlate?, day: DatePlate?
    /// The room around a time that stands by itself where a month would be
    private var pad: CGFloat { preferredDatePickerStyle == .inline && datePickerMode == .time ? 8 : 0 }
    private var isInline: Bool { !hasWheels && preferredDatePickerStyle == .inline && datePickerMode != .time }
    private var room: CGFloat { if let r = given, r > 0 { return r }; return bounds.width > 0 ? bounds.width : 320 }
    private var given: CGFloat?
    override var roomGiven: CGFloat? { get { given } set { given = newValue } }
    func words(day: Bool) -> String { let s = day ? say(date, day: .medium) : say(date, time: .short); return s.prefix(1).uppercased() + s.dropFirst() }
    /// What is there besides wheels.
    private func plates() {
        let wheels = hasWheels, timed = !wheels && datePickerMode != .date, dated = !wheels && !isInline && datePickerMode != .time
        if !isInline { month?.removeFromSuperview(); month = nil } else if month == nil { let m = MonthView(self, floats: false); month = m; addSubview(m) }
        if !timed { time?.removeFromSuperview(); time = nil } else if time == nil { let p = DatePlate(self, day: false); time = p; addSubview(p) }
        if !dated { day?.removeFromSuperview(); day = nil } else if day == nil { let p = DatePlate(self, day: true); day = p; addSubview(p) }
    }
    private var stands: Bool { traitCollection.preferredContentSizeCategory.isAccessibilityCategory }
    private func placePlates() {
        if let month {
            let h = month.high(min(391, bounds.width))
            // It never gets wider than on a phone that stands, and is in the middle of what it has.
            let wide = min(391, bounds.width)
            month.frame = CGRect(x: ((bounds.width - wide) * 3 / 2).rounded() / 3, y: 0, width: wide, height: h)
            if let time { time.frame = mirrored(CGRect(x: month.frame.maxX - 8 - time.fit, y: h - 4, width: time.fit, height: time.high)) }
            return
        }
        // They end where it ends, one over the other where words are very large.
        var x = bounds.maxX - pad
        if stands { var y = pad; for p in [day, time] { if let p { p.frame = mirrored(CGRect(x: x - p.fit, y: y, width: p.fit, height: p.high)); y += p.high + 4 } }; return }
        for p in [time, day] { if let p { p.frame = mirrored(CGRect(x: x - p.fit, y: pad, width: p.fit, height: bounds.height - 2 * pad)); x -= p.fit + 4 } }
    }
    private func inlineHeight(_ w: CGFloat) -> CGFloat { (month?.high(min(391, w)) ?? 0) + (time.map { $0.high + 6 } ?? 0) }
    func pick(_ d: Date) {
        var d = d
        if let minimumDate { d = max(d, minimumDate) }
        if let maximumDate, minimumDate.map({ $0 <= maximumDate }) ?? true { d = min(d, maximumDate) }
        date = d
        sendActions(for: .valueChanged)
    }
    /// A plate opens a month, or wheels for the time.
    func open(_ p: DatePlate) {
        guard let w = window, isEnabled else { return }
        let v: UIView, size: CGSize, inset: CGSize
        if p.isDay { let m = MonthView(self, floats: true); (v, size, inset) = (m, CGSize(width: 320, height: m.high(320)), .zero) }
        else {
            let t = UIDatePicker()
            t.preferredDatePickerStyle = .wheels
            t.datePickerMode = .time
            (t.calendar, t.locale, t.timeZone, t.minuteInterval) = (calendar, locale, timeZone, minuteInterval)
            t.date = date
            t.addAction(UIAction { [weak self, weak t] _ in if let self, let t { pick(t.date) } }, for: .valueChanged)
            (v, size, inset) = (t, CGSize(width: 232, height: 613 / 3), CGSize(width: 7, height: -35 / 6))
        }
        v.tintColor = tintColor
        p.isOpen = true
        PickerPlate.open(v, size, inset: inset, from: p.convert(p.bounds, to: w), in: w) { [weak p] in p?.isOpen = false }
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let month, datePickerMode == .dateAndTime, let time else { return }
        let f = UIFont.own(.headline, .semibold), s = NSAttributedString(string: String(system: "Time"), attributes: [.font: f]), l = s.lines(font: f)
        s.write(l, at: mirrored(CGRect(x: month.frame.minX + 8, y: time.frame.minY + 8, width: l.size.width, height: 0), in: month.frame).origin, font: f, color: Looks.ink(isEnabled ? .label : .tertiaryLabel, traitCollection), into: list)
    }
    private var parts: DateComponents { datePickerMode == .countDownTimer ? DateComponents(hour: Int(countDownDuration) / 3600, minute: Int(countDownDuration) / 60 % 60) : own.dateComponents([.year, .month, .day, .hour, .minute], from: date) }
    /// Turns the wheels to the date.
    private func show(animated: Bool) {
        month?.show(animated: animated)
        for p in [day, time] { if let p { p.setNeedsDisplay(); setNeedsLayout() } }
        guard let view else { return }
        let at = parts, minutes = max(1, min(30, minuteInterval))
        for (c, p) in wheels.parts.enumerated() {
            func near(_ row: Int) -> Int { let n = round(p), now = view.selectedRow(inComponent: c), lap = now > 0 ? now / n : Self.laps / 2; return [lap - 1, lap, lap + 1].map { $0 * n + row }.filter { $0 >= 0 && $0 < count(p) }.min { abs($0 - now) < abs($1 - now) } ?? row }
            let row: Int = switch p {
            case .day: 10_000 + (own.dateComponents([.day], from: origin, to: own.startOfDay(for: date)).day ?? 0)
            case .hour: near(at.hour ?? 0)
            case .minute: near((at.minute ?? 0) / minutes)
            case .half: (at.hour ?? 0) / 12
            case .month: near((at.month ?? 1) - 1)
            case .dayOfMonth: near((at.day ?? 1) - 1)
            case .year: (at.year ?? 1) - 1
            case .hours: at.hour ?? 0
            }
            view.selectRow(row, inComponent: c, animated: animated)
        }
    }
    /// What the wheels stand at, once somebody turned one.
    private func turned(_ which: Part) {
        guard let view else { return }
        var at = parts, days = 0, half: Int?, hour = at.hour ?? 0
        let minutes = max(1, min(30, minuteInterval))
        for (c, p) in wheels.parts.enumerated() {
            let r = view.selectedRow(inComponent: c)
            guard r >= 0 else { return }
            switch p {
            case .day: days = r - 10_000
            case .hour: hour = r % round(p)
            case .minute: at.minute = r % round(p) * minutes
            case .half: if which == .half { half = r }
            case .month: at.month = r % 12 + 1
            case .dayOfMonth: at.day = r % 31 + 1
            case .year: at.year = r + 1
            case .hours: hour = r
            }
        }
        at.hour = half.map { hour % 12 + $0 * 12 } ?? hour
        still = true
        if datePickerMode == .countDownTimer {
            countDownDuration = TimeInterval(max(1, (at.hour ?? 0) * 60 + (at.minute ?? 0)) * 60)
        } else {
            if datePickerMode == .dateAndTime, let d = own.date(byAdding: .day, value: days, to: origin) { let on = own.dateComponents([.year, .month, .day], from: d); (at.year, at.month, at.day) = (on.year, on.month, on.day) }
            // A month without that day has its last.
            if let y = at.year, let m = at.month, let first = own.date(from: DateComponents(year: y, month: m)), let n = own.range(of: .day, in: .month, for: first)?.count { at.day = min(at.day ?? 1, n) }
            var d = own.date(from: at) ?? date
            if let minimumDate { d = max(d, minimumDate) }
            if let maximumDate, minimumDate.map({ $0 <= maximumDate }) ?? true { d = min(d, maximumDate) }
            date = d
        }
        still = false
        show(animated: true)
        sendActions(for: .valueChanged)
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        view?.frame = bounds
        placePlates()
    }
    /// How high a month is goes by how wide it is, as with words.
    override var wrapsWords: Bool { isInline }
    /// One that is made without a frame is as large as the plates of a day and an hour, and stays it in another mode.
    public override init(frame: CGRect) { super.init(frame: frame); build(); if frame == .zero { self.frame.size = intrinsicContentSize } }
    public required init?(coder: NSCoder) { super.init(coder: coder); build(); coder.nib?.read(self) }
}
@_foreign public nonisolated enum UIDatePickerStyle: Int, Sendable { case automatic, wheels, compact, inline }
