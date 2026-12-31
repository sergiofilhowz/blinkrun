import CoreGraphics

// What is picked from wheels: rows of 32 points, the one in the middle picked once they stand.

/// A column of a picker. Three lie over each other, as on an iPhone: the one that turns, and what is seen over and under it.
final class Wheel: UIScrollView, UIScrollViewDelegate {
    static let tall: CGFloat = 32
    var rows = 0 { didSet { contentSize = CGSize(width: bounds.width, height: CGFloat(max(1, rows)) * Self.tall + max(0, bounds.height - Self.tall)) } }
    /// Somebody turned it, and it stands at a row.
    var turned: ((Int) -> Void)?
    var scrolled: ((CGPoint) -> Void)?
    /// Where the picker itself has it turn to.
    private var goal: Int?
    override init(frame: CGRect) { super.init(frame: frame); delegate = self; contentInsetAdjustmentBehavior = .never; showsVerticalScrollIndicator = false }
    required init?(coder: NSCoder) { nil }
    override func layoutSubviews() { super.layoutSubviews(); let n = rows; if contentSize.width != bounds.width { rows = n } }

    /// The row it goes to, or that is the nearest to its middle.
    var row: Int { goal ?? max(0, min(rows - 1, Int((contentOffset.y / Self.tall).rounded()))) }
    func go(to r: Int, animated: Bool) {
        let to = CGPoint(x: 0, y: CGFloat(r) * Self.tall)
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
    private func rests() { let r = row; goal = nil; super.setContentOffset(CGPoint(x: 0, y: CGFloat(r) * Self.tall), animated: false); turned?(r) }
    func scrollViewDidScroll(_ v: UIScrollView) { scrolled?(contentOffset) }
    func scrollViewDidEndScrollingAnimation(_ v: UIScrollView) { if goal == nil { rests() } else { goal = nil } }
    func scrollViewDidEndDragging(_ v: UIScrollView, willDecelerate: Bool) { goal = nil; if !willDecelerate { rests() } }
    func scrollViewDidEndDecelerating(_ v: UIScrollView) { rests() }
}

@MainActor @preconcurrency open class UIPickerView: UIView {
    open weak var dataSource: (any UIPickerViewDataSource)? { didSet { reloadAllComponents() } }
    open weak var delegate: (any UIPickerViewDelegate)?
    private var columns: [[Wheel]] = [], asked = true
    /// The columns, made when they are first asked for.
    private func fill() -> [[Wheel]] {
        guard asked else { return columns }
        asked = false
        let n = dataSource?.numberOfComponents(in: self) ?? 0, was = columns.map { $0[0].row }
        if n != columns.count {
            columns.joined().forEach { $0.removeFromSuperview() }
            columns = (0..<n).map { c in
                let all = (0..<3).map { _ in Wheel(frame: .zero) }
                all.forEach(addSubview)
                all[1].isUserInteractionEnabled = false; all[2].isUserInteractionEnabled = false
                all[0].scrolled = { [unowned a = all[1], unowned b = all[2]] in a.contentOffset = $0; b.contentOffset = $0 }
                all[0].turned = { [weak self] r in guard let self else { return }; delegate?.pickerView(self, didSelectRow: r, inComponent: c) }
                return all
            }
            setNeedsLayout()
        }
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
    open override var intrinsicContentSize: CGSize { CGSize(width: 320, height: 216) }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    open override func layoutSubviews() {
        super.layoutSubviews()
        let all = fill(), wide = bounds.width / CGFloat(max(1, all.count)), high = Wheel.tall
        for (c, column) in all.enumerated() {
            let x = CGFloat(c) * wide, y = (bounds.height - high) / 2
            column[0].frame = CGRect(x: x, y: y, width: wide, height: high)
            column[1].frame = CGRect(x: x, y: 0, width: wide, height: max(0, y))
            column[2].frame = CGRect(x: x, y: y + high, width: wide, height: max(0, y))
        }
    }
}

@MainActor @preconcurrency open class UIDatePicker: UIControl {
    public nonisolated enum Mode: Int, Sendable { case time, date, dateAndTime, countDownTimer, yearAndMonth }
    open var date = Date() { didSet { if !still { show(animated: false) } } }
    open var minimumDate: Date?, maximumDate: Date?
    open var calendar: Calendar! = .current { didSet { build() } }
    open var locale: Locale? { didSet { build() } }
    open var timeZone: TimeZone? { didSet { build() } }
    open var datePickerMode = Mode.dateAndTime { didSet { if datePickerMode != oldValue { build() } } }
    open var preferredDatePickerStyle = UIDatePickerStyle.automatic { didSet { if preferredDatePickerStyle != oldValue { build() } } }
    open var minuteInterval = 1 { didSet { if minuteInterval != oldValue { build() } } }
    open var countDownDuration: TimeInterval = 0 { didSet { if !still { show(animated: false) } } }
    open var roundsToMinuteInterval = true
    open var datePickerStyle: UIDatePickerStyle { hasWheels ? .wheels : preferredDatePickerStyle == .automatic ? .compact : preferredDatePickerStyle }
    open func setDate(_ d: Date, animated: Bool) { still = true; date = d; still = false; show(animated: animated) }
    /// Wheels are as large as they always were.
    open override var intrinsicContentSize: CGSize {
        if hasWheels { return CGSize(width: 320, height: 216) }
        if preferredDatePickerStyle == .inline { unready("the size of a calendar to pick from") }
        return CGSize(width: datePickerMode == .time ? 87 : datePickerMode == .date ? 122 : 217, height: 34.333)
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }

    // MARK: Its wheels
    private enum Part { case day, hour, minute, half, month, dayOfMonth, year, hours }
    private final class Wheels: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        weak var picker: UIDatePicker?
        var parts: [Part] = []
        func numberOfComponents(in v: UIPickerView) -> Int { parts.count }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent c: Int) -> Int { picker?.count(parts[c]) ?? 0 }
        func pickerView(_ v: UIPickerView, didSelectRow: Int, inComponent c: Int) { picker?.turned(parts[c]) }
    }
    /// Wheels that go round do so this many times.
    private static let laps = 100
    private var still = false, view: UIPickerView?, wheels = Wheels(), origin = Date()
    private var hasWheels: Bool { preferredDatePickerStyle == .wheels || datePickerMode == .countDownTimer || datePickerMode == .yearAndMonth }
    /// The calendar that its wheels go by.
    private var own: Calendar { var c = calendar ?? .current; if let timeZone { c.timeZone = timeZone }; if let locale { c.locale = locale }; return c }
    /// The hours go to twelve twice, and past noon the wheel beside them turns too.
    private lazy var halves: Bool = Self.halves(own.locale ?? .current)
    private static func halves(_ l: Locale) -> Bool { DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: l)?.contains("a") ?? false }
    private func round(_ p: Part) -> Int { switch p { case .hour: 24; case .minute: 60 / max(1, min(30, minuteInterval)); case .month: 12; case .dayOfMonth: 31; default: 0 } }
    private func count(_ p: Part) -> Int { switch p { case .day: 20_001; case .half: 2; case .year: 10_000; case .hours: 24; default: round(p) * Self.laps } }
    private func build() {
        guard hasWheels else { view?.removeFromSuperview(); view = nil; return }
        halves = Self.halves(own.locale ?? .current)
        let time: [Part] = halves ? [.hour, .minute, .half] : [.hour, .minute]
        switch datePickerMode {
        case .time: wheels.parts = time
        case .date:
            let order = DateFormatter.dateFormat(fromTemplate: "yMMMMd", options: 0, locale: own.locale ?? .current) ?? "MMMM d, y"
            wheels.parts = [(Part.month, order.firstIndex(of: "M")), (.dayOfMonth, order.firstIndex(of: "d")), (.year, order.firstIndex(of: "y"))].sorted { ($0.1 ?? order.endIndex) < ($1.1 ?? order.endIndex) }.map(\.0)
        case .dateAndTime: wheels.parts = [.day] + time; origin = own.startOfDay(for: date)
        case .countDownTimer: wheels.parts = [.hours, .minute]
        case .yearAndMonth: wheels.parts = [.month, .year]
        }
        wheels.picker = self
        let v = view ?? { let v = UIPickerView(); view = v; addSubview(v); v.delegate = wheels; return v }()
        v.dataSource = wheels
        show(animated: false)
        setNeedsLayout()
    }
    private var parts: DateComponents { datePickerMode == .countDownTimer ? DateComponents(hour: Int(countDownDuration) / 3600, minute: Int(countDownDuration) / 60 % 60) : own.dateComponents([.year, .month, .day, .hour, .minute], from: date) }
    /// Turns the wheels to the date.
    private func show(animated: Bool) {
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
    open override func layoutSubviews() { super.layoutSubviews(); view?.frame = bounds }
}
public nonisolated enum UIDatePickerStyle: Int, Sendable { case automatic, wheels, compact, inline }
