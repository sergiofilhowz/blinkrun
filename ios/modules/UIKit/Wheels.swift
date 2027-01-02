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
    override var accessibilityLabel: String? { get { (superview as? UIPickerView)?.named(self) } set {} }
    override var accessibilityTraits: UIAccessibilityTraits { get { isChosen ? [.adjustable, .selected] : .adjustable } set {} }
    /// Apple's says so of the wheels of a date, and beside a day of those of its time, but not of a time alone.
    private var isChosen: Bool {
        guard let p = superview as? UIPickerView, let d = p.superview as? UIDatePicker else { return false }
        return d.datePickerMode == .date || d.datePickerMode == .dateAndTime && p.subviews.first { $0 is Wheel } !== self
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
    fileprivate func named(_ w: Wheel) -> String? {
        guard says.has("pickerView:accessibilityLabelForComponent:"), let c = columns.firstIndex(where: { $0[0] === w }) else { return nil }
        return (delegate as? any UIPickerViewAccessibilityDelegate)?.pickerView(self, accessibilityLabelForComponent: c)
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
            if says.has("pickerView:rowHeightForComponent:") { for (c, all) in columns.enumerated() { let high = max(1, delegate?.pickerView(self, rowHeightForComponent: c) ?? 32); all.forEach { $0.tall = high } }; band = 2 + (columns.map { $0[0].tall }.max() ?? 32) }
        }
        made.values.forEach { $0.removeFromSuperview() }
        made = [:]
        for (c, all) in columns.enumerated() { let rows = numberOfRows(inComponent: c); all.forEach { $0.rows = rows }; all[0].go(to: max(0, min(rows - 1, c < was.count ? was[c] : 0)), animated: false) }
        return columns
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
    private static let turn: CGFloat = 0.35875
    /// How large the drum is that the rows lie on.
    private var around: CGFloat { band < 33 ? 85 : 89 }
    private final class RowTap: UITapGestureRecognizer {
        var told: ((RowTap) -> Void)?
        override var state: State { didSet { if state == .ended { told?(self) } } }
    }
    private var tap: RowTap?
    /// How wide its wheels are, if each asks for a width of its own, and whether the one that it has is no larger than itself.
    var widths: [CGFloat] = [] { didSet { setNeedsLayout() } }
    @_spi(Modules) public var isOne = false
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
        return (((bounds.width - widths.reduce(0, +) - 5 * (n - 1)) / 2).rounded() + widths[..<c].reduce(0) { $0 + $1 + 5 }, widths[c])
    }
    fileprivate func reach(of w: Wheel) -> CGRect {
        guard !isOne, let c = columns.firstIndex(where: { $0[0] === w }) else { return bounds }
        let s = span(c)
        return CGRect(x: s.x, y: -37.5, width: s.wide, height: bounds.height + 75)
    }
    private func column(at x: CGFloat) -> Int { columns.indices.min { a, b in func far(_ c: Int) -> CGFloat { let s = span(c); return max(s.x - x, x - s.x - s.wide) }; return far(a) < far(b) } ?? 0 }
    private func tapped(_ p: CGPoint) {
        let y = p.y - bounds.midY
        guard !columns.isEmpty, abs(y) > band / 2 else { return }
        columns[column(at: p.x)][0].turn(by: Int((asin(max(-1, min(1, y / around))) / (Self.turn * columns[column(at: p.x)][0].tall / 32)).rounded()))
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
                    let high = column[0].tall, turn = Self.turn * high / 32, at = column[0].contentOffset.y / high, count = column[0].rows, room = room(c, all.count), far = Int(.pi / 2 / turn)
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
                let stops: [Ink.Stop] = [(0, 0), (0.22, 0.715), (0.4, 0.79), (0.5, 0.8), (0.6, 0.79), (0.78, 0.715), (1, 0)].map { (CGColor(gray: 0, alpha: $0.1), $0.0) }
                list.layer(blend: .destinationIn)
                list.fill(.rect(part), .linear(stops, CGPoint(x: 0, y: mid - 98), CGPoint(x: 0, y: mid + 98)))
                list.restore()
                list.restore()
                list.restore()
            }
            list.save()
            list.clip(.rect(CGRect(x: 0, y: mid - half, width: bounds.width, height: band)))
            for (c, column) in all.enumerated() {
                let high = column[0].tall, at = column[0].contentOffset.y / high, count = column[0].rows, room = room(c, all.count)
                for r in max(0, Int(at) - 1)..<max(0, min(count, Int(at) + 3)) where abs(CGFloat(r) - at) < 1.05 { row(list, r, c, CGRect(x: room.minX, y: mid - 16 + (CGFloat(r) - at) * high, width: room.width, height: 32), true, scale) }
            }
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
    open var date = Date() { didSet { if !still { isDated = true; show(animated: false) } } }
    open var minimumDate: Date? { didSet { if minimumDate != oldValue { month?.show() } } }
    open var maximumDate: Date? { didSet { if maximumDate != oldValue { month?.show() } } }
    open override var isEnabled: Bool { didSet { if isEnabled != oldValue { month?.show(); [day, time].forEach { $0?.setNeedsDisplay() } } } }
    open var calendar: Calendar! = .current { didSet { build() } }
    open var locale: Locale? { didSet { build() } }
    open var timeZone: TimeZone? { didSet { build() } }
    open var datePickerMode = Mode.dateAndTime { didSet { if datePickerMode != oldValue { build() } } }
    open var preferredDatePickerStyle = UIDatePickerStyle.automatic { didSet { if preferredDatePickerStyle != oldValue { build() } } }
    open var minuteInterval = 1 { didSet { if minuteInterval != oldValue { build() } } }
    /// Asked of a timer that was given a date and nothing since, it is how late it is there.
    open var countDownDuration: TimeInterval {
        get { guard isDated, datePickerMode == .countDownTimer else { return lasts }; let at = own.dateComponents([.hour, .minute], from: date); return TimeInterval((at.hour ?? 0) * 60 + (at.minute ?? 0)) * 60 }
        set { (lasts, isDated) = (newValue, false); if !still { show(animated: false) } }
    }
    private var lasts: TimeInterval = 0, isDated = false
    open var roundsToMinuteInterval = true
    open var datePickerStyle: UIDatePickerStyle { hasWheels ? .wheels : preferredDatePickerStyle == .automatic ? .compact : preferredDatePickerStyle }
    open func setDate(_ d: Date, animated: Bool) { still = true; date = d; isDated = true; still = false; show(animated: animated) }
    /// Wheels are as large as they always were.
    open override var intrinsicContentSize: CGSize {
        if hasWheels { return CGSize(width: 320, height: Phone.current.isLying ? 162 : 216) }
        if isInline { return CGSize(width: 320, height: inlineHeight(room)) }
        let all = [day, time].compactMap { $0 }, wide = all.map(\.fit), high = all.first?.high ?? 36
        if standsInLine { return CGSize(width: wide[0] + 16, height: high + 16) }
        return stands ? CGSize(width: wide.max() ?? 0, height: CGFloat(all.count) * (high + 4) - 4) : CGSize(width: wide.reduce(-4) { $0 + $1 + 4 }, height: high)
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize {
        guard !hasWheels, size.width > 0, size.width < 10_000 else { return intrinsicContentSize }
        // Plates are at the end of all there is.
        if !isInline { return CGSize(width: size.width, height: intrinsicContentSize.height) }
        return CGSize(width: size.width, height: inlineHeight(size.width))
    }

    // MARK: Its wheels
    private enum Part { case day, hour, minute, half, month, dayOfMonth, year, hours }
    private final class Wheels: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        weak var picker: UIDatePicker?
        var parts: [Part] = []
        func numberOfComponents(in v: UIPickerView) -> Int { parts.count }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent c: Int) -> Int { picker?.count(parts[c]) ?? 0 }
        func pickerView(_ v: UIPickerView, didSelectRow: Int, inComponent c: Int) { picker?.turned(parts[c]) }
        func pickerView(_ v: UIPickerView, titleForRow r: Int, forComponent c: Int) -> String? { picker.map { $0.said($0.words(parts[c], r), parts[c], r) } }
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
        wasTurned = isTurned
        // From right to left the first is at the right, but a time is written as ever, and what half of the day it is stands at its other side.
        let clock: [Part] = isTurned ? [.minute, .hour] : [.hour, .minute], time = !halves ? clock : tongue.halfFirst ? [.half] + clock : clock + [.half]
        switch datePickerMode {
        case .time: wheels.parts = time
        case .date:
            let order = tongue.order
            wheels.parts = [(Part.month, order.firstIndex(of: "M")), (.dayOfMonth, order.firstIndex(of: "d")), (.year, order.firstIndex(of: "y"))].sorted { ($0.1 ?? order.endIndex) < ($1.1 ?? order.endIndex) }.map(\.0)
        case .dateAndTime: wheels.parts = tongue.timeFirst ? time + [.day] : [.day] + time; origin = own.startOfDay(for: date)
        case .countDownTimer: wheels.parts = [.hours, .minute]
        case .yearAndMonth: wheels.parts = [.month, .year]
        }
        wheels.picker = self
        let v = view ?? { let v = UIPickerView(); view = v; addSubview(v); v.delegate = wheels; v.draws = { [weak self] list, r, c, room, mid, _ in self?.write(r, c, room, mid, into: list) }; return v }()
        v.dataSource = wheels
        v.widths = wheels.parts.map(wide)
        show(animated: false)
        setNeedsLayout()
    }
    private var wasTurned = false
    override func traitsMayHaveChanged() { super.traitsMayHaveChanged(); if hasWheels, isTurned != wasTurned { build() } }
    private var isTurned: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    private func number(_ n: Int, pads: Bool = false) -> String { Digits.write(n, pads: pads, own.locale) }
    /// The digits of a clock are as wide as each other; those of a day and of a timer aren't.
    private func isClock(_ p: Part) -> Bool { datePickerMode != .countDownTimer && (p == .hour || p == .minute) }
    /// How a language writes the parts of a date, and what of it wheels need to know: made once for each.
    private final class Tongue {
        let order: String
        /// What stands right after the number of a day and of a year: `14.`, `14日`, `2027年`
        let (day, year): (String, String)
        /// The day of the week stands after the day, as in `2月16日 火`.
        let weekLast: Bool
        /// Hours are written with two digits always; words begin with a large letter where they stand alone.
        let (pads, names, days): (Bool, Bool, Bool)
        /// What half of the day it is stands before the hour; a time before its day; months are numbers.
        let (halfFirst, timeFirst, numbers): (Bool, Bool, Bool)
        /// Halves of the day go by their hours: `शाम`, `晚上`
        let periods: Bool
        private let locale: Locale, id: String
        var widest: [String: CGFloat] = [:]
        init(_ l: Locale) {
            func format(_ t: String) -> String { DateFormatter.dateFormat(fromTemplate: t, options: 0, locale: l) ?? t }
            // Words of its own, as in `'Ngày' d 'tháng' M`, say nothing.
            let all = format("yMMMMd").split(separator: "'", omittingEmptySubsequences: false).enumerated().map { $0.offset % 2 == 0 ? String($0.element) : " " }.joined(), hour = format("j"), week = format("MMMEd"), id = l.language.languageCode?.identifier ?? "en"
            order = all
            func after(_ c: Character) -> String { guard let i = all.lastIndex(of: c), let n = all[all.index(after: i)...].first, n == "." || n > "\u{2E80}" else { return "" }; return String(n) }
            (day, year) = (after("d"), after("y"))
            weekLast = (week.firstIndex { "Ec".contains($0) } ?? week.startIndex) > (week.firstIndex(of: "d") ?? week.startIndex)
            pads = format("Hm").contains("HH")
            names = ["es", "fr", "it", "nl", "pl", "ru", "uk"].contains(id)
            days = names || id == "pt" && l.language.region?.identifier != "PT"
            periods = hour.contains("B")
            halfFirst = hour.first.map { "abB".contains($0) } ?? false
            timeFirst = id == "vi"
            numbers = id != "vi" && !all.contains("MMM")
            (locale, self.id) = (l, id)
        }
        /// What a wheel counts: whole words or short ones, as an iPhone has them in each language.
        func unit(_ hours: Bool, _ n: Int, short: Bool? = nil) -> String {
            if short == nil, hours, id == "cs" { return "hod" }
            if short == nil, !hours, id == "nl" { return "min." }
            let brief = short ?? (hours ? ["de", "fi", "pl", "ru", "uk"].contains(id) : !["ar", "el", "fr", "hi", "th"].contains(id))
            func said(_ n: Int) -> String { Measurement(value: Double(n), unit: hours ? UnitDuration.hours : .minutes).formatted(.measurement(width: brief ? .abbreviated : .wide, numberFormatStyle: .number).locale(locale)) }
            // One that says the number in a word of its own would say it twice.
            let s = said(n), one = s.contains(where: \.isNumber) ? s : said(11)
            return one.filter { !$0.isNumber }.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "\u{200F}\u{200E}")))
        }
        /// What their columns are as wide as, where that isn't what they say
        var counted: String? { ["de": "Stunde", "fi": "tuntia", "fr": "heures", "uk": "година"][id] }
        /// Between a number and what it counts
        func gap(spoken: Bool) -> String { ["ja", "ko", "zh"].contains(id) ? "" : ["fr", "pl", "ru"].contains(id) ? "\u{A0}" : " " }
        var gap: String { id == "zh" && (locale.language.script?.identifier == "Hant" || ["TW", "HK", "MO"].contains(locale.language.region?.identifier)) ? "" : " " }
        /// What is read from right to left begins so.
        var mark: String { id == "ar" || id == "he" ? "\u{200F}" : "" }
        @MainActor private static var known: [String: Tongue] = [:]
        @MainActor static func of(_ l: Locale) -> Tongue { known[l.identifier] ?? { let t = Tongue(l); known[l.identifier] = t; return t }() }
    }
    private var tongue: Tongue { Tongue.of(own.locale ?? .current) }
    private static let large = UIFont.systemFont(ofSize: 23.5), label = UIFont.systemFont(ofSize: 17, weight: .semibold)
    private static func width(_ s: String, _ f: UIFont = large) -> CGFloat { NSAttributedString(string: s, attributes: [.font: f]).size().width }
    /// What a wheel needs for the widest of its words; the outer ones of a time by itself have more beside them.
    private func wide(_ p: Part) -> CGFloat {
        let alone = datePickerMode == .time, t = tongue
        func most(_ all: [String]) -> CGFloat { all.reduce(0) { max($0, Self.width($1)) } }
        func once(_ key: String, _ make: () -> CGFloat) -> CGFloat { t.widest[key] ?? { let w = make(); t.widest[key] = w; return w }() }
        return switch p {
        case .month: once("month") { most((0..<12).map { words(p, $0) }) + 20 }.rounded(.up)
        case .dayOfMonth: once("day") { most((0..<31).map { words(p, $0) }) + 20 }.rounded(.up)
        case .year: once("year") { Self.width(words(p, 2006)) + (t.year == "年" ? 22.5 : 20) }.rounded(.up)
        case .day: once("date") {
            // Each day of a week, each day of a month and each month, and not all days of a year
            let from = own.date(from: DateComponents(year: 2027, month: 1, day: 1)) ?? date
            func one(_ u: Calendar.Component, _ n: Int) -> Date { own.date(byAdding: u, value: n, to: from) ?? from }
            func day(_ d: Date) -> CGFloat { Self.width(say(d, "MMMd")) }
            let widest = (0..<31).max { day(one(.day, $0)) < day(one(.day, $1)) } ?? 0
            return most((0..<7).map { weekday(one(.day, $0)) + " " }) + (0..<12).reduce(0) { max($0, day(own.date(byAdding: .day, value: widest, to: one(.month, $1)) ?? from)) } + 5.4
        }.rounded(.up)
        case .hours, .minute where datePickerMode == .countDownTimer: once("timer") { (t.counted.map { [$0] } ?? [t.unit(true, 19), t.unit(false, 13)]).reduce(0) { max($0, Self.width($1, Self.label)) } + 33.77 }.rounded(.up)
        case .hour: (once(halves ? "12" : "24") { most((0..<24).map { words(p, $0) }) } + (alone ? 30 : 20)).rounded(.up)
        case .half: (once("half") { most([words(p, 0), words(p, 1)]) } + (alone ? 30 : 16)).rounded(.up)
        default: (once("minute") { most((0..<60).map { number($0, pads: true) }) } + (alone && !halves ? 30 : 20)).rounded(.up)
        }
    }
    private static func upper(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }
    private func weekday(_ d: Date) -> String { let s = say(d, format: "EEE"); return tongue.days ? Self.upper(s) : s }

    // MARK: What it looks like

    private var formats: [String: DateFormatter] = [:]
    /// Words for a date, by a template or by the styles that the locale has.
    func say(_ d: Date, _ template: String = "", day: DateFormatter.Style = .none, time: DateFormatter.Style = .none) -> String { say(d, template, day, time) }
    private func say(_ d: Date, _ template: String = "", format: String = "", _ day: DateFormatter.Style = .none, _ time: DateFormatter.Style = .none) -> String {
        let key = "\(template)|\(format)|\(day.rawValue)|\(time.rawValue)|\(own.locale?.identifier ?? "")|\(own.timeZone.identifier)"
        let f = formats[key] ?? { let f = DateFormatter(); (f.calendar, f.locale, f.timeZone) = (own, own.locale ?? .current, own.timeZone); if !format.isEmpty { f.dateFormat = format } else if template.isEmpty { (f.dateStyle, f.timeStyle) = (day, time) } else { f.setLocalizedDateFormatFromTemplate(template) }; formats[key] = f; return f }()
        return f.string(from: d)
    }
    /// A time is read with what it counts.
    private func said(_ s: String, _ p: Part, _ r: Int) -> String {
        let t = tongue
        switch p {
        case .day:
            guard let d = own.date(byAdding: .day, value: r - 10_000, to: origin), !own.isDateInToday(d) else { return s }
            return t.weekLast ? say(d, "MMMd") + ", " + weekday(d) : weekday(d) + ", " + say(d, "MMMd")
        case .hour: let all = String(system: "{0} o’clock", s); return halves || all != s + " o’clock" ? all : s
        case .minute where datePickerMode != .countDownTimer: return t.mark + s + t.gap(spoken: true) + t.unit(false, r % round(p) * max(1, min(30, minuteInterval)), short: false)
        case .minute: return s + t.gap + t.unit(false, r % round(p) * max(1, min(30, minuteInterval)))
        case .hours: return s + t.gap + t.unit(true, r)
        default: return s
        }
    }
    override open var part: AskedPart? {
        let all = [time, day].compactMap { $0 }
        if let month = subviews.first(where: { $0 is MonthView }) as? MonthView {
            guard datePickerMode == .dateAndTime, let time else { return AskedPart(.datePicker, month.shells) }
            // The button of the time is as long as its line, and what opens is at the end of it.
            let r = CGRect(x: month.frame.minX + 29 / 3, y: time.frame.minY, width: month.frame.width - 19, height: time.frame.height), f = UIFont.own(.headline, .semibold)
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
        case .day:
            guard let d = own.date(byAdding: .day, value: r - 10_000, to: origin) else { return "" }
            if own.isDateInToday(d) { let f = DateFormatter(); (f.locale, f.dateStyle, f.doesRelativeDateFormatting) = (own.locale ?? .current, .medium, true); return f.string(from: d) }
            return tongue.weekLast ? say(d, "MMMd") + " " + weekday(d) : weekday(d) + " " + say(d, "MMMd")
        case .hour: let h = r % 24; return halves ? number((h + 11) % 12 + 1) : number(h, pads: tongue.pads)
        case .minute: let m = r % round(p) * max(1, min(30, minuteInterval)); return number(m, pads: datePickerMode != .countDownTimer)
        case .half:
            guard tongue.periods, let d = own.date(bySettingHour: r % 2 * 12 + (own.dateComponents([.hour], from: date).hour ?? 0) % 12, minute: 0, second: 0, of: date) else { return r == 0 ? own.amSymbol : own.pmSymbol }
            return say(d, format: "B")
        case .month: if tongue.numbers { return number(r % 12 + 1) + "月" }; let all = datePickerMode == .yearAndMonth ? own.standaloneMonthSymbols : own.monthSymbols; return tongue.names ? Self.upper(all[r % 12]) : all[r % 12]
        case .dayOfMonth: return number(r % 31 + 1) + tongue.day
        case .year: return number(r + 1) + tongue.year
        case .hours: return number(r)
        }
    }
    /// Where a wheel's words stand, from the middle of all: 0 what they start at, 0.5 their middle, 1 their end; and the same for the pale ones.
    private func place(_ p: Part, _ c: Int) -> (line: CGFloat, mid: CGFloat, pale: CGFloat) {
        let (x, wide) = view?.span(c) ?? (0, 0), from = x - bounds.midX, to = from + wide, mid = from + wide / 2
        // A time is written as ever from right to left too, and the rest is turned over as its wheels are.
        func at(_ line: CGFloat, _ a: CGFloat, _ b: CGFloat) -> (CGFloat, CGFloat, CGFloat) { line == 0.5 ? (0.5, mid + a, mid + b) : !isTurned || p == .hour ? (line, (line == 0 ? from : to) + a, (line == 0 ? from : to) + b) : (1 - line, (line == 0 ? to : from) - a, (line == 0 ? to : from) - b) }
        switch p {
        case .month: return datePickerMode == .yearAndMonth ? at(0, 0.2, 4.5) : c == 0 ? at(0, 0.5, 7.2) : at(0, 0, 4)
        case .dayOfMonth: return wheels.parts.first == .month ? at(1, -19.5, -22.8) : at(1, -20, -16.7)
        case .year: return at(0.5, 0.2, 0.2)
        case .day: return at(1, -14, -13.3)
        case .hours: return at(1, 26.5 - wide, 26.2 - wide)
        case .minute where datePickerMode == .countDownTimer: return at(1, 29.5 - wide, 26 - wide)
        // It ends where two digits would that begin with its wheel.
        case .hour: let e = tongue.widest["digits"] ?? { let w = NSAttributedString(string: number(10), attributes: [.font: Self.large.withEvenDigits]).size().width; tongue.widest["digits"] = w; return w }(); return at(1, e + 0.2 - wide, e - 3.5 - wide)
        case .minute: return at(0.5, 0.5, -0.3)
        case .half: return at(0.5, 0, 0.2)
        }
    }
    private func write(_ r: Int, _ c: Int, _ room: CGRect, _ mid: Bool, into list: DisplayList) {
        guard wheels.parts.indices.contains(c) else { return }
        // What a timer counts stands still beside its wheels.
        if mid, datePickerMode == .countDownTimer, let view, r == view.selectedRow(inComponent: c) {
            let x = view.span(c), s = NSAttributedString(string: tongue.unit(wheels.parts[c] == .hours, wheels.parts[c] == .hours ? r : r % round(.minute) * max(1, min(30, minuteInterval))), attributes: [.font: Self.label]), l = s.lines(font: Self.label)
            s.write(l, at: CGPoint(x: isTurned ? x.x + x.wide - 35 - l.size.width : x.x + 35, y: bounds.midY - l.size.height / 2), font: Self.label, color: Looks.ink(isEnabled ? .label : .tertiaryLabel, traitCollection), into: list)
        }
        let p = wheels.parts[c], at = place(p, c), plain = UIFont.systemFont(ofSize: mid ? 23.5 : 21), font = isClock(p) ? plain.withEvenDigits : plain, s = NSAttributedString(string: words(p, r), attributes: [.font: font]), l = s.lines(font: font)
        s.write(l, at: CGPoint(x: bounds.midX + (mid ? at.mid : at.pale) - l.size.width * at.line, y: room.midY - l.size.height / 2), font: font, color: Looks.ink(isEnabled ? .label : .tertiaryLabel, traitCollection), into: list)
    }
    // MARK: Its plates and its month

    private var month: MonthView?, time: DatePlate?, day: DatePlate?
    private var isInline: Bool { !hasWheels && preferredDatePickerStyle == .inline && datePickerMode != .time }
    /// A time in the style of an open month is a plate still, with room around it.
    private var standsInLine: Bool { !hasWheels && preferredDatePickerStyle == .inline && datePickerMode == .time }
    private var room: CGFloat { bounds.width > 0 ? bounds.width : 320 }
    func words(day: Bool) -> String { day ? say(date, day: .medium) : say(date, time: .short) }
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
            let h = month.high(min(394, bounds.width))
            // It never gets wider than on a phone that stands, and is in the middle of what it has.
            let wide = min(394, bounds.width)
            month.frame = CGRect(x: (bounds.width - wide) / 2, y: 0, width: wide, height: h)
            if let time { time.frame = mirrored(CGRect(x: month.frame.maxX - 5 / 3 - 8 - time.fit + 1 / 3, y: h - 4, width: time.fit, height: time.high)) }
            return
        }
        // They end where it ends, one over the other where words are very large.
        var x = bounds.maxX
        if stands { var y: CGFloat = 0; for p in [day, time] { if let p { p.frame = mirrored(CGRect(x: x - p.fit, y: y, width: p.fit, height: p.high)); y += p.high + 4 } }; return }
        let around: CGFloat = standsInLine ? 8 : 0
        for p in [time, day] { if let p { p.frame = mirrored(CGRect(x: x - around - p.fit, y: around, width: p.fit, height: bounds.height - 2 * around)); x -= p.fit + 4 } }
    }
    private func inlineHeight(_ w: CGFloat) -> CGFloat { (month?.high(min(394, w)) ?? 0) + (time.map { $0.high + 6 } ?? 0) }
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
        s.write(l, at: mirrored(CGRect(x: month.frame.minX + 29 / 3, y: time.frame.minY + 8, width: l.size.width, height: 0), in: month.frame).origin, font: f, color: Looks.ink(isEnabled ? .label : .tertiaryLabel, traitCollection), into: list)
    }
    private var parts: DateComponents { datePickerMode == .countDownTimer ? DateComponents(hour: Int(countDownDuration) / 3600, minute: Int(countDownDuration) / 60 % 60) : own.dateComponents([.year, .month, .day, .hour, .minute], from: date) }
    /// Turns the wheels to the date.
    private func show(animated: Bool) {
        month?.show()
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
    private var wide: CGFloat = 0
    open override func layoutSubviews() {
        super.layoutSubviews()
        view?.frame = bounds
        // How high an open month is goes with how wide it is.
        if isInline, bounds.width != wide { wide = bounds.width; invalidateIntrinsicContentSize() }
        placePlates()
    }
    public override init(frame: CGRect) { super.init(frame: frame); build() }
    public required init?(coder: NSCoder) { super.init(coder: coder); build(); coder.nib?.read(self) }
}
@_foreign public nonisolated enum UIDatePickerStyle: Int, Sendable { case automatic, wheels, compact, inline }
