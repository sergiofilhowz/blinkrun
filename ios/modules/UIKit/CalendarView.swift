import CoreGraphics
import Foundation

// A month to look at and to choose days of: one, several or whole weeks, with what an app puts under a day.

@_foreign public nonisolated enum UICalendarViewDecorationSize: Int, Sendable { case small, medium, large }

@MainActor @preconcurrency public protocol UICalendarViewDelegate: NSObjectProtocol {
    func calendarView(_ v: UICalendarView, decorationFor: DateComponents) -> UICalendarView.Decoration?
    func calendarView(_ v: UICalendarView, didChangeVisibleDateComponentsFrom: DateComponents)
}
extension UICalendarViewDelegate {
    public func calendarView(_ v: UICalendarView, decorationFor: DateComponents) -> UICalendarView.Decoration? { nil }
    public func calendarView(_ v: UICalendarView, didChangeVisibleDateComponentsFrom: DateComponents) {}
}

@MainActor @preconcurrency open class UICalendarSelection: NSObject {
    weak var view: UICalendarView?
    /// Which days may be chosen is asked again.
    open func updateSelectableDates() { view?.renew() }
    func has(_ d: DateComponents) -> Bool { true }
    func isPicked(_ d: Date, _ c: Calendar) -> Bool { false }
    func picks(_ d: DateComponents, _ c: Calendar) {}
    /// What was chosen before is told in the calendar that it comes to.
    func joins(_ c: Calendar) {}
    fileprivate static func told(_ d: DateComponents, in c: Calendar) -> DateComponents {
        guard let own = d.calendar, own != c, let at = own.date(from: d) else { return d }
        var p = c.dateComponents([.era, .year, .month, .day], from: at); p.calendar = c; return p
    }
}
@MainActor @preconcurrency public protocol UICalendarSelectionSingleDateDelegate: NSObjectProtocol {
    func dateSelection(_ s: UICalendarSelectionSingleDate, didSelectDate: DateComponents?)
    func dateSelection(_ s: UICalendarSelectionSingleDate, canSelectDate: DateComponents?) -> Bool
}
extension UICalendarSelectionSingleDateDelegate { public func dateSelection(_ s: UICalendarSelectionSingleDate, canSelectDate: DateComponents?) -> Bool { true } }
@MainActor @preconcurrency open class UICalendarSelectionSingleDate: UICalendarSelection {
    open private(set) weak var delegate: (any UICalendarSelectionSingleDateDelegate)?
    public init(delegate: (any UICalendarSelectionSingleDateDelegate)?) { self.delegate = delegate; super.init() }
    open var selectedDate: DateComponents? { didSet { view?.renew() } }
    open func setSelected(_ d: DateComponents?, animated: Bool) { selectedDate = d }
    override func has(_ d: DateComponents) -> Bool { delegate?.dateSelection(self, canSelectDate: d) ?? true }
    override func isPicked(_ d: Date, _ c: Calendar) -> Bool { selectedDate.flatMap(c.date(from:)).map { c.isDate($0, inSameDayAs: d) } ?? false }
    override func joins(_ c: Calendar) { if let d = selectedDate { selectedDate = Self.told(d, in: c) } }
    /// A day that is chosen already stays so.
    override func picks(_ d: DateComponents, _ c: Calendar) { selectedDate = d; delegate?.dateSelection(self, didSelectDate: d) }
}
@MainActor @preconcurrency public protocol UICalendarSelectionMultiDateDelegate: NSObjectProtocol {
    func multiDateSelection(_ s: UICalendarSelectionMultiDate, didSelectDate: DateComponents)
    func multiDateSelection(_ s: UICalendarSelectionMultiDate, didDeselectDate: DateComponents)
    func multiDateSelection(_ s: UICalendarSelectionMultiDate, canSelectDate: DateComponents) -> Bool
    func multiDateSelection(_ s: UICalendarSelectionMultiDate, canDeselectDate: DateComponents) -> Bool
}
extension UICalendarSelectionMultiDateDelegate {
    public func multiDateSelection(_ s: UICalendarSelectionMultiDate, canSelectDate: DateComponents) -> Bool { true }
    public func multiDateSelection(_ s: UICalendarSelectionMultiDate, canDeselectDate: DateComponents) -> Bool { true }
}
@MainActor @preconcurrency open class UICalendarSelectionMultiDate: UICalendarSelection {
    open private(set) weak var delegate: (any UICalendarSelectionMultiDateDelegate)?
    public init(delegate: (any UICalendarSelectionMultiDateDelegate)?) { self.delegate = delegate; super.init() }
    open var selectedDates: [DateComponents] = [] { didSet { view?.renew() } }
    open func setSelectedDates(_ d: [DateComponents], animated: Bool) { selectedDates = d }
    override func joins(_ c: Calendar) { selectedDates = selectedDates.map { Self.told($0, in: c) } }
    private func at(_ d: Date, _ c: Calendar) -> Int? { selectedDates.firstIndex { c.date(from: $0).map { c.isDate($0, inSameDayAs: d) } ?? false } }
    override func has(_ d: DateComponents) -> Bool { delegate?.multiDateSelection(self, canSelectDate: d) ?? true }
    override func isPicked(_ d: Date, _ c: Calendar) -> Bool { at(d, c) != nil }
    /// One that is let go is told as it was given.
    override func picks(_ d: DateComponents, _ c: Calendar) {
        if let i = c.date(from: d).flatMap({ at($0, c) }) {
            var d = selectedDates[i]; d.calendar = c
            guard delegate?.multiDateSelection(self, canDeselectDate: d) != false else { return }
            selectedDates.remove(at: i)
            delegate?.multiDateSelection(self, didDeselectDate: d)
        } else { selectedDates.append(d); delegate?.multiDateSelection(self, didSelectDate: d) }
    }
}
@MainActor @preconcurrency public protocol UICalendarSelectionWeekOfYearDelegate: NSObjectProtocol {
    func week(ofYearSelection: UICalendarSelectionWeekOfYear, didSelectWeekOfYear: DateComponents?)
    func week(ofYearSelection: UICalendarSelectionWeekOfYear, canSelectWeekOfYear: DateComponents?) -> Bool
}
extension UICalendarSelectionWeekOfYearDelegate { public func week(ofYearSelection: UICalendarSelectionWeekOfYear, canSelectWeekOfYear: DateComponents?) -> Bool { true } }
@MainActor @preconcurrency open class UICalendarSelectionWeekOfYear: UICalendarSelection {
    open private(set) weak var delegate: (any UICalendarSelectionWeekOfYearDelegate)?
    public init(delegate: (any UICalendarSelectionWeekOfYearDelegate)?) { self.delegate = delegate; super.init() }
    open var selectedWeekOfYear: DateComponents? { didSet { view?.renew() } }
    open func setSelected(_ w: DateComponents?, animated: Bool) { selectedWeekOfYear = w }
    private func week(_ d: DateComponents, _ c: Calendar) -> DateComponents? { c.date(from: d).map { var w = c.dateComponents([.calendar, .weekOfYear, .yearForWeekOfYear], from: $0); w.calendar = c; return w } }
    override func has(_ d: DateComponents) -> Bool { guard let c = d.calendar, let w = week(d, c) else { return true }; return delegate?.week(ofYearSelection: self, canSelectWeekOfYear: w) ?? true }
    override func isPicked(_ d: Date, _ c: Calendar) -> Bool { guard let s = selectedWeekOfYear else { return false }; let w = c.dateComponents([.weekOfYear, .yearForWeekOfYear], from: d); return s.weekOfYear == w.weekOfYear && (s.yearForWeekOfYear ?? s.year) == w.yearForWeekOfYear }
    override func picks(_ d: DateComponents, _ c: Calendar) { let w = week(d, c); selectedWeekOfYear = w; delegate?.week(ofYearSelection: self, didSelectWeekOfYear: w) }
}

@MainActor @preconcurrency open class UICalendarView: UIView {
    public typealias DecorationSize = UICalendarViewDecorationSize
    /// What stands under a day: a dot, a picture or a view of the app's
    @MainActor @preconcurrency open class Decoration: NSObject {
        enum Kind { case dot, image(UIImage), view }
        let kind: Kind, color: UIColor?, size: DecorationSize, view: (() -> UIView)?
        init(_ k: Kind, _ c: UIColor?, _ s: DecorationSize, _ v: (() -> UIView)? = nil) { (kind, color, size, view) = (k, c, s, v) }
        public override convenience init() { self.init(.dot, nil, .medium) }
        public convenience init(image: UIImage?, color: UIColor? = nil, size: DecorationSize = .medium) { self.init(image.map(Kind.image) ?? .dot, color, size) }
        public convenience init(customViewProvider: @escaping () -> UIView) { self.init(.view, nil, .medium, customViewProvider) }
        public static func `default`(color: UIColor? = nil, size: DecorationSize = .medium) -> Self { Self.init(.dot, color, size) }
        public static func image(_ i: UIImage?, color: UIColor? = nil, size: DecorationSize = .medium) -> Self { Self.init(i.map(Kind.image) ?? .dot, color, size) }
        public static func customView(_ p: @escaping () -> UIView) -> Self { Self.init(.view, nil, .medium, p) }
        /// A picture is as large as it is, and a symbol that says how large it is to be.
        var isOfItsSize: Bool { if case .image(let i) = kind { i.symbolName == nil || (i.symbolConfiguration?.pointSize ?? 0) > 0 } else { false } }
        /// Dots and symbols of Apple's are as large as the smallest letters.
        func write(into list: DisplayList, at p: CGPoint, _ tint: UIColor, _ t: UITraitCollection, _ scale: CGFloat, _ points: CGFloat) {
            let ink = Looks.ink(color ?? .systemFill, t)
            switch kind {
            case .dot: let d = (size == .small ? 6.43 : size == .large ? 10.61 : 8.21) * points / 11; list.fill(.ellipse(CGRect(x: p.x - d / 2, y: p.y - d / 2, width: d, height: d)), .color(ink))
            case .image(let i):
                if let n = i.symbolName, !isOfItsSize { Looks.symbol(n, points, .regular, size == .small ? .small : size == .large ? .large : .medium, at: p, ink, into: list, scale: scale) }
                else { i.write(into: list, in: CGRect(x: p.x - i.size.width / 2, y: p.y - i.size.height / 2, width: i.size.width, height: i.size.height), tint: ink) }
            default: break
            }
        }
    }
    private lazy var page = MonthView(self, floats: false)
    private var seen: Date, stale = true, wide: CGFloat = 0
    public override init(frame: CGRect) { seen = Date(); super.init(frame: frame); addSubview(page) }
    public required init?(coder: NSCoder) { seen = Date(); super.init(coder: coder); addSubview(page); coder.nib?.read(self) }
    open weak var delegate: (any UICalendarViewDelegate)? { didSet { renew() } }
    open var selectionBehavior: UICalendarSelection? { didSet { oldValue?.view = nil; selectionBehavior?.view = self; selectionBehavior?.joins(calendar); renew() } }
    open var calendar = Calendar.current { didSet { renew() } }
    open var locale = Locale.current { didSet { renew() } }
    open var timeZone: TimeZone? { didSet { renew() } }
    open var fontDesign = UIFontDescriptor.SystemDesign.default { didSet { renew() } }
    open var availableDateRange = DateInterval(start: .distantPast, end: .distantFuture) { didSet { seen = min(max(seen, availableDateRange.start), availableDateRange.end); renew() } }
    open var wantsDateDecorations = true { didSet { renew(); setNeedsLayout() } }
    open var visibleDateComponents: DateComponents { get { parts(seen, [.calendar, .era, .year, .month]) } set { setVisibleDateComponents(newValue, animated: false) } }
    open func setVisibleDateComponents(_ d: DateComponents, animated: Bool) { guard let to = own.date(from: d) else { return }
        if animated { layoutIfNeeded() }
        seen = min(max(to, availableDateRange.start), availableDateRange.end)
        if animated { page.show(animated: true) } else { renew() }
    }
    open func reloadDecorations(forDateComponents: [DateComponents], animated: Bool) { renew() }
    /// Made again, once, when it is laid out: a delegate is asked about each day.
    func renew() { stale = true; setNeedsLayout() }
    private func parts(_ d: Date, _ all: Set<Calendar.Component> = [.calendar, .era, .year, .month, .day]) -> DateComponents { let c = own; var p = c.dateComponents(all, from: d); p.calendar = c; return p }
    private var formats: [String: DateFormatter] = [:]
    open override func layoutSubviews() { super.layoutSubviews()
        page.frame = bounds
        // As high as its width allows.
        if given == nil, wide != bounds.width { wide = bounds.width; invalidateIntrinsicContentSize() }
        if stale { stale = false; page.show() }
    }
    /// No wider than what it has, nor than 391.
    open override var intrinsicContentSize: CGSize { sizeThatFits(CGSize(width: given ?? bounds.width, height: 0)) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { let w = s.width > 0 ? min(391, s.width) : 391; return CGSize(width: w, height: page.high(w)) }
    override var wrapsWords: Bool { true }
    private var given: CGFloat?
    override var roomGiven: CGFloat? { get { given } set { given = newValue } }
    override open var part: AskedPart? { layoutIfNeeded(); return AskedPart(.other, page.shells) }
}
extension UICalendarView: Days {
    /// Another language doesn't change the day that its weeks begin with, nor which is the first of a year.
    var own: Calendar { var c = calendar; if let timeZone { c.timeZone = timeZone }; c.locale = locale; (c.firstWeekday, c.minimumDaysInFirstWeek) = (calendar.firstWeekday, calendar.minimumDaysInFirstWeek); return c }
    var from: Date? { availableDateRange.start == .distantPast ? nil : availableDateRange.start }
    var until: Date? { availableDateRange.end == .distantFuture ? nil : availableDateRange.end }
    var lookedAt: Date { seen }
    var design: UIFontDescriptor.SystemDesign { fontDesign }
    func say(_ d: Date, _ template: String, alone: Bool) -> String {
        let key = "\(alone)|\(template)|\(own.locale?.identifier ?? "")|\(own.timeZone.identifier)|\(own.identifier)", f = formats[key] ?? { let f = DateFormatter(); (f.calendar, f.locale, f.timeZone) = (own, locale, own.timeZone); f.setLocalizedDateFormatFromTemplate(template); if alone { f.formattingContext = .standalone }; formats[key] = f; return f }()
        return f.string(from: d)
    }
    /// Without anything that chooses, all days are only to be looked at.
    func has(_ d: Date) -> Bool { selectionBehavior?.has(parts(d)) ?? true }
    func isPicked(_ d: Date) -> Bool { selectionBehavior?.isPicked(d, own) ?? false }
    func picks(_ d: Date) { selectionBehavior?.picks(parts(d), own) }
    var showsWeeks: Bool { selectionBehavior is UICalendarSelectionWeekOfYear }
    var hasMarks: Bool { wantsDateDecorations && delegate != nil }
    func mark(_ d: Date) -> Decoration? { delegate?.calendarView(self, decorationFor: parts(d)) }
    func turned(to m: Date) { let was = parts(seen, [.calendar, .era, .year, .month]); seen = m; delegate?.calendarView(self, didChangeVisibleDateComponentsFrom: was) }
}
