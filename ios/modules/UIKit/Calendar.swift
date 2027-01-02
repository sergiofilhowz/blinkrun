@_spi(Modules) import QuartzCore
import CoreGraphics
@_spi(Modules) import Foundation

// The days of a month to pick one from, in its place or on a plate of glass over the rest, and the small plates that open it.

/// Whose the days are: a picker's, or a view's that shows a month.
@MainActor protocol Days: AnyObject {
    var own: Calendar { get }
    /// The first day that there is, and the last
    var from: Date? { get }
    var until: Date? { get }
    /// A day of the month that is seen at first
    var lookedAt: Date { get }
    /// By a template; what stands alone may begin with a capital where it has none in a sentence.
    func say(_ d: Date, _ template: String, alone: Bool) -> String
    func has(_ d: Date) -> Bool
    func isPicked(_ d: Date) -> Bool
    func picks(_ d: Date)
    /// What stands under a day, where anything does
    func mark(_ d: Date) -> UICalendarView.Decoration?
    var hasMarks: Bool { get }
    func turned(to month: Date)
    /// The letters that its days are in
    var design: UIFontDescriptor.SystemDesign { get }
}
extension Days {
    func font(_ size: CGFloat, _ w: UIFont.Weight) -> UIFont { let f = UIFont.systemFont(ofSize: size, weight: w); return design == .default ? f : f.fontDescriptor.withDesign(design).map { UIFont(descriptor: $0, size: size) } ?? f }
}
extension UIDatePicker: Days {
    var from: Date? { minimumDate }
    var until: Date? { maximumDate }
    var lookedAt: Date { date }
    func has(_ d: Date) -> Bool { isEnabled }
    func isPicked(_ d: Date) -> Bool { own.isDate(d, inSameDayAs: date) }
    func picks(_ d: Date) {
        let c = own, t = c.dateComponents([.hour, .minute, .second], from: date)
        var all = c.dateComponents([.year, .month, .day], from: d)
        (all.hour, all.minute, all.second) = (t.hour, t.minute, t.second)
        pick(c.date(from: all) ?? d)
    }
    func mark(_ d: Date) -> UICalendarView.Decoration? { nil }
    var hasMarks: Bool { false }
    func turned(to month: Date) {}
    var design: UIFontDescriptor.SystemDesign { .default }
}

/// Numbers in the digits of a language.
@MainActor enum Digits {
    /// The first digit of each, which the others follow
    private static var zeros: [String: UInt32] = [:]
    static func write(_ n: Int, pads: Bool = false, _ l: Locale?) -> String {
        let l = l ?? .current, zero = zeros[l.identifier] ?? { let f = NumberFormatter(); f.locale = l; return f.string(from: 0)?.unicodeScalars.first?.value ?? 48 }(), s = pads && n < 10 ? "0\(n)" : "\(n)"
        zeros[l.identifier] = zero
        return zero == 48 ? s : String(String.UnicodeScalarView(s.unicodeScalars.map { Unicode.Scalar($0.value - 48 + zero) ?? $0 }))
    }
}

/// A month: its name, the days of the week, and a row for each week.
final class MonthView: UIView {
    /// Over other things it is a little smaller, and its arrows are in black.
    private let floats: Bool
    fileprivate unowned let picker: any Days
    private(set) var month = Date(), cells: [Cell] = [], wheels: UIDatePicker?
    private let title = Part(.title), back = Part(.back), ahead = Part(.ahead)
    init(_ p: any Days, floats: Bool) {
        (picker, self.floats) = (p, floats)
        super.init(frame: .zero)
        for (v, go) in [(title, { [unowned self] in years() }), (back, { [unowned self] in turn(-1) }), (ahead, { [unowned self] in turn(1) })] as [(Part, () -> Void)] { v.page = self; v.go = go; addSubview(v) }
        show()
    }
    required init?(coder: NSCoder) { unready() }
    private var own: Calendar { picker.own }
    /// A calendar, and not what picks a date: its name and arrows are at its edges, it has more room below, and its weeks share what is left over.
    fileprivate var isView: Bool { picker is UICalendarView }

    /// How wide its columns, how high its rows and how large its circles are.
    private struct Grid { let left: CGFloat, wide: CGFloat, high: CGFloat, round: CGFloat, all: CGFloat, low: CGFloat }
    private func grid(_ width: CGFloat) -> Grid {
        // The days of a view of its own are no wider than so, in the middle of what it has.
        if isView { let all = min(391, width), wide = (all / 7 * 3).rounded(.down) / 3, round = max(30, min(44, (wide - 4.6).rounded())); return Grid(left: (width - all) / 2, wide: wide, high: wide + (picker.hasMarks ? 6 + 52 / 3 : 0), round: round, all: all, low: picker.hasMarks ? 52 / 3 : 0) }
        let all = floats ? width - 20 : width - 3, wide = (all / 7 * 3).rounded(.down) / 3, round = max(30, min(44, (wide - 4.6).rounded()))
        return Grid(left: floats ? 10 : 5 / 3, wide: wide, high: round + (round <= 38 ? 0 : (round - 38) * 7 / 18), round: round, all: all, low: 0)
    }
    /// Always as high as six weeks need, whatever month it is: fewer have more room. A view has room for five, with what is under their days.
    func high(_ width: CGFloat) -> CGFloat { isView ? 313 / 3 + 5 * grid(width).high : ((top + 6 * grid(width).high + (floats ? 52 / 3 : 31 / 3)) * 3).rounded() / 3 }
    private var weeks = 6
    /// Where the days begin: under their names, which some languages need more room for
    private var top: CGFloat { 259 / 3 + UIFont.room(.footnote) }
    /// From right to left it is turned over in its own width.
    private func turned(_ r: CGRect) -> CGRect { let g = grid(bounds.width); return mirrored(r, in: CGRect(x: g.left, y: 0, width: g.all, height: 0)) }

    /// The month of the day that is picked.
    func show() {
        month = own.dateInterval(of: .month, for: picker.lookedAt)?.start ?? picker.lookedAt
        fill()
    }
    func fill() {
        let c = own, start = month, count = c.range(of: .day, in: .month, for: start)?.count ?? 30, skip = (c.component(.weekday, from: start) - c.firstWeekday + 7) % 7
        while cells.count > count { cells.removeLast().removeFromSuperview() }
        while cells.count < count { let v = Cell(); v.page = self; cells.append(v); addSubview(v) }
        let today = c.locale?.nameOfToday ?? "Today"
        for (i, v) in cells.enumerated() {
            let d = c.date(byAdding: .day, value: i, to: start) ?? start
            v.day = d
            v.at = skip + i
            (v.words, v.isNow, v.isSelected) = (Digits.write(i + 1, c.locale), c.isDateInToday(d), picker.isPicked(d))
            v.isEnabled = has(d) && picker.has(d)
            v.accessibilityLabel = (v.isNow ? today + ", " : "") + picker.say(d, "EEEEMMMMd", alone: false)
            v.mark = picker.hasMarks ? picker.mark(d) : nil
            v.setNeedsDisplay()
        }
        weeks = (skip + count + 6) / 7
        title.words = picker.say(start, "yMMMM", alone: true)
        back.isEnabled = picker.from.map { $0 < start } ?? true
        ahead.isEnabled = picker.until.map { m in c.date(byAdding: .month, value: 1, to: start).map { $0 <= m } ?? true } ?? true
        [title, back, ahead].forEach { $0.setNeedsDisplay() }
        setNeedsLayout(); setNeedsDisplay()
    }
    /// The month with its arrows, and the days.
    var asked: [NSObject] {
        func piece(_ v: Part, _ label: String, _ name: String, _ value: String? = nil, in inside: [NSObject] = []) -> AskedPiece { AskedPiece(v, .button, label, value: value, name: "DatePicker." + name, in: inside, enabled: v.isEnabled) }
        let parts = [piece(back, String(system: "Previous Month"), "PreviousMonth"), piece(ahead, String(system: "Next Month"), "NextMonth"), piece(title, wheels == nil ? String(system: "Show year picker") : String(system: "Hide year picker"), wheels == nil ? "Show" : "Hide", title.words, in: [AskedPiece(title, .staticText, title.words, title.mirrored(CGRect(x: 4, y: 4, width: title.fit - 67 / 3, height: title.bounds.height - 8)))])]
        let x = isView ? grid(bounds.width).left : 5 / 3, w = isView ? min(391, bounds.width) : bounds.width - 3
        let head = AskedPiece(self, .button, String(system: "Month"), value: title.words, CGRect(x: x, y: 16, width: w, height: 113 / 3), in: parts)
        if let wheels { return [head, wheels] }
        let days = cells.map { c in AskedPiece(c, .button, c.accessibilityLabel, in: [AskedPiece(c, .staticText, c.words, c.wordsRoom)], enabled: c.isEnabled, selected: c.isSelected) }
        return [head, AskedPiece(self, .collectionView, CGRect(x: x, y: top - 1, width: w, height: bounds.height - (isView ? 304 : 280) / 3 - UIFont.room(.footnote)), in: days)]
    }
    private func has(_ d: Date) -> Bool {
        let c = own
        if let m = picker.from, d < c.startOfDay(for: m) { return false }
        if let m = picker.until, d > m { return false }
        return true
    }
    fileprivate func pick(_ d: Date) { picker.picks(d); fill() }
    private func turn(_ n: Int) {
        guard let to = own.date(byAdding: .month, value: n, to: month) else { return }
        month = to
        fill()
        picker.turned(to: to)
    }
    /// The name of the month leads to wheels for the month and the year, and back.
    private func years() {
        if let w = wheels {
            w.removeFromSuperview()
            wheels = nil
        } else {
            let w = UIDatePicker()
            (w.calendar, w.locale, w.timeZone) = (own, own.locale, own.timeZone)
            w.datePickerMode = .yearAndMonth
            w.date = month
            w.addAction(UIAction { [weak self, weak w] _ in guard let self, let w else { return }; month = own.dateInterval(of: .month, for: w.date)?.start ?? month; fill(); picker.turned(to: month) }, for: .valueChanged)
            wheels = w
            addSubview(w)
        }
        title.isSelected = wheels != nil
        fill()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let g = grid(bounds.width), right = g.left + g.all, pitch: CGFloat = floats ? 137 / 3 : 130 / 3
        title.frame = turned(CGRect(x: isView ? 8 : g.left + (floats ? 6 : 8), y: 16, width: title.fit, height: 113 / 3))
        let next = CGRect(x: floats ? right - 12.5 - 65 / 3 : (isView ? bounds.width : right) + 6 - 130 / 3, y: 16, width: 130 / 3, height: 113 / 3)
        (ahead.frame, back.frame) = (turned(next), turned(next.offsetBy(dx: -pitch, dy: 0)))
        // The weeks share what room there is, where it is more than six need.
        let high = isView ? max(g.high * min(1, 5 / CGFloat(weeks)), ((bounds.height - 313 / 3) / CGFloat(max(5, weeks)) * 3 + 0.01).rounded(.down) / 3) : (6 * g.high / CGFloat(max(1, weeks)) * 3).rounded() / 3
        for v in cells {
            v.isHidden = wheels != nil
            // In a view it is as large as there is room for.
            (v.round, v.low) = (isView ? min(44, g.wide, high - g.low) : g.round, g.low)
            v.frame = turned(CGRect(x: g.left + CGFloat(v.at % 7) * g.wide, y: top + CGFloat(v.at / 7) * high, width: g.wide, height: high))
        }
        (back.isHidden, ahead.isHidden) = (wheels != nil, wheels != nil)
        if let wheels, isView { wheels.frame = CGRect(x: 8, y: ((((bounds.height + 161 / 3) / 2 - 116) * 3).rounded()) / 3, width: bounds.width - 16, height: 216) }
        else if let wheels { let mid = (140 + 6 * g.high + 2) / 2; wheels.frame = CGRect(x: floats ? 7 : 0, y: ((mid - 108) * 3).rounded() / 3, width: bounds.width - (floats ? 14 : 0), height: 216) }
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard wheels == nil else { return }
        let g = grid(bounds.width), c = own, names = c.shortStandaloneWeekdaySymbols, f = picker.font(13, .semibold)
        for i in 0..<7 {
            let s = NSAttributedString(string: names[(c.firstWeekday - 1 + i) % 7].uppercased(with: c.locale), attributes: [.font: f]), l = s.lines(font: f), x = turned(CGRect(x: g.left + (CGFloat(i) + 0.5) * g.all / 7, y: 0, width: 0, height: 0)).minX
            s.write(l, at: CGPoint(x: ((x - l.size.width / 2) * scale).rounded() / scale, y: 209 / 3 + UIFont.room(.footnote) / 3), font: f, color: Looks.ink(.secondaryLabel, traitCollection), into: list)
        }
    }
    override func tintColorDidChange() { super.tintColorDidChange(); [title, back, ahead].forEach { $0.setNeedsDisplay() }; cells.forEach { $0.setNeedsDisplay() } }

    /// One day.
    private final class Cell: UIControl {
        weak var page: MonthView?
        /// What stands under its number
        var mark: UICalendarView.Decoration? { didSet { if mark !== oldValue { own?.removeFromSuperview(); own = mark?.view?(); if let own { frameOfMark.isUserInteractionEnabled = false; frameOfMark.clipsToBounds = true; addSubview(frameOfMark); frameOfMark.addSubview(own); setNeedsLayout() } } } }
        private var own: UIView?
        /// An app's view under a day is cut off where the next day's begins.
        private lazy var frameOfMark = UIView()
        override func layoutSubviews() { super.layoutSubviews(); if let own { let s = own.intrinsicContentSize.width > 0 ? own.intrinsicContentSize : own.bounds.size; frameOfMark.frame = CGRect(x: 2, y: bounds.height - low, width: bounds.width - 4, height: low); own.frame = CGRect(x: (bounds.width - 4 - s.width) / 2, y: (low - s.height) / 2, width: s.width, height: s.height) } }
        var day = Date(), at = 0, words = "", isNow = false, round: CGFloat = 44, low: CGFloat = 0
        /// The middle of its number: over the room for what stands under it
        private var middle: CGFloat { (bounds.height - low) / 2 }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (words, nil, UIAccessibilityTraits.button.union(isSelected ? .selected : []).union(isEnabled ? [] : .notEnabled)) }
        override func tell(_ e: Event, _ event: UIEvent?) { super.tell(e, event); if e == .touchUpInside { page?.pick(day) } }
        private var font: UIFont { page?.picker.font(20, isSelected ? .semibold : .regular) ?? .systemFont(ofSize: 20) }
        /// Where its number is, as large as the letters are.
        var wordsRoom: CGRect {
            let f = font, w = NSAttributedString(string: words, attributes: [.font: f]).lines(font: f).size.width, wide = (w * 3).rounded(.up) / 3, high = 24 + UIFont.room(.title3)
            return CGRect(x: bounds.midX - wide / 2, y: middle - high / 2, width: wide, height: high)
        }
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
            let t = traitCollection, f = font, s = NSAttributedString(string: words, attributes: [.font: f]), l = s.lines(font: f)
            let mid = CGPoint(x: ((bounds.midX + 1 / 3) * scale).rounded() / scale, y: (middle * scale).rounded(.down) / scale)
            // A day that is chosen and that there isn't only has the letters of one.
            let isSelected = isSelected && isEnabled
            if isSelected { list.fill(.ellipse(CGRect(x: mid.x - round / 2, y: mid.y - round / 2, width: round, height: round)), .color(isNow ? Looks.ink(tintColor, t) : Looks.ink(.label, t))) }
            else if isNow, isEnabled, page?.isView != true { let c = Looks.ink(tintColor, t); list.fill(.ellipse(CGRect(x: mid.x - round / 2, y: mid.y - round / 2, width: round, height: round)), .color(c.copy(alpha: c.alpha * 0.12) ?? c)) }
            let ink = isSelected ? (isNow ? CGColor(gray: 1, alpha: 1) : Looks.ink(.systemBackground, t)) : Looks.ink(!isEnabled ? page?.isView == true ? .quaternaryLabel : .tertiaryLabel : isNow ? tintColor : .label, t)
            s.write(l, at: CGPoint(x: ((mid.x - 1 / 3 - l.size.width / 2) * scale).rounded() / scale, y: mid.y - 12), font: f, color: ink, into: list)
            mark?.write(into: list, at: CGPoint(x: bounds.midX, y: bounds.height - low / 2), tintColor, t, scale)
        }
    }
    /// The name of the month, or an arrow.
    private final class Part: UIControl {
        enum Kind { case title, back, ahead }
        let kind: Kind
        weak var page: MonthView?
        var words = "", go: (() -> Void)?
        init(_ k: Kind) { kind = k; super.init(frame: .zero) }
        required init?(coder: NSCoder) { unready() }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (kind == .title ? words : kind == .back ? String(system: "Previous Month") : String(system: "Next Month"), nil, isEnabled ? .button : [.button, .notEnabled]) }
        override var isHighlighted: Bool { didSet { if oldValue != isHighlighted { setNeedsDisplay() } } }
        override func tell(_ e: Event, _ event: UIEvent?) { super.tell(e, event); if e == .touchUpInside { go?() } }
        private var font: UIFont { page?.picker.font(17, .semibold) ?? .systemFont(ofSize: 17, weight: .semibold) }
        private var text: (NSAttributedString, TextLines) { let s = NSAttributedString(string: words, attributes: [.font: font]); return (s, s.lines(font: font)) }
        var fit: CGFloat { (text.1.size.width * 3).rounded(.up) / 3 + 67 / 3 }
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
            let t = traitCollection, tint = Looks.ink(tintColor, t), black = Looks.ink(.label, t), share: CGFloat = isHighlighted ? 0.2 : 1
            func faint(_ c: CGColor) -> CGColor { c.copy(alpha: c.alpha * share) ?? c }
            let flips = effectiveUserInterfaceLayoutDirection == .rightToLeft
            guard kind == .title else { return Looks.symbol((kind == .back) != flips ? "chevron.left" : "chevron.right", 20, .semibold, at: CGPoint(x: bounds.midX, y: 18.833), !isEnabled ? Looks.ink(.tertiaryLabel, t) : page?.floats == true ? faint(black) : faint(tint), into: list, scale: scale) }
            let (s, l) = text
            s.write(l, at: CGPoint(x: flips ? bounds.width - 4 - l.size.width : 4, y: bounds.midY - l.size.height / 2), font: font, color: faint(isSelected ? tint : black), into: list)
            let mid = CGPoint(x: flips ? bounds.width - fit + 27.5 / 3 : fit - 27.5 / 3, y: 18.833)
            list.save()
            // Open, it points down.
            if isSelected { list.transform(flips ? CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: mid.x - mid.y, ty: mid.y + mid.x) : CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: mid.x + mid.y, ty: mid.y - mid.x)) }
            Looks.symbol(flips ? "chevron.left" : "chevron.right", 17, .semibold, .small, at: mid, faint(tint), into: list, scale: scale)
            list.restore()
        }
    }
}

/// A date or a time on its small plate, that opens what it is picked with.
final class DatePlate: UIControl {
    private unowned let picker: UIDatePicker
    let isDay: Bool
    init(_ p: UIDatePicker, day: Bool) { (picker, isDay) = (p, day); super.init(frame: .zero); isOpaque = false }
    required init?(coder: NSCoder) { unready() }
    /// That of the body, with digits as wide as each other in a time.
    private var font: UIFont { let f = UIFont.preferredFont(forTextStyle: .body, compatibleWith: traitCollection); return isDay ? f : f.withEvenDigits }
    private var text: (NSAttributedString, TextLines) { let s = NSAttributedString(string: picker.words(day: isDay), attributes: [.font: font]); return (s, s.lines(font: font)) }
    var fit: CGFloat { (text.1.size.width * 3).rounded(.up) / 3 + 24 }
    /// The digits of some languages need more room.
    private var isTall: Bool { text.1.size.height > font.lineHeight + 0.25 }
    /// As high as its letters; beside a time never less than two lines of the usual size are apart.
    var high: CGFloat {
        func up(_ v: CGFloat) -> CGFloat { (v * 3 - 0.01).rounded(.up) / 3 }
        let usual = UIFont.preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
        return max(up(font.lineHeight), isDay ? 0 : up(usual.lineHeight + usual.leading)) + (isTall ? 16 : 14)
    }
    /// While what it opened is there, its words are in the tint.
    var isOpen = false { didSet { setNeedsDisplay() } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (picker.words(day: isDay), nil, picker.isEnabled ? .button : [.button, .notEnabled]) }
    override func tell(_ e: Event, _ event: UIEvent?) { super.tell(e, event); if e == .touchUpInside { picker.open(self) } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let (s, l) = text, t = traitCollection
        list.fill(Looks.capsule(bounds), .color(Looks.ink(.tertiarySystemFill, t)))
        s.write(l, at: CGPoint(x: 12, y: bounds.midY - l.size.height / 2), font: font, color: Looks.ink(!picker.isEnabled ? .tertiaryLabel : isOpen ? tintColor : .label, t), into: list)
    }
}

/// Something to pick from on a plate of glass, over all else. A tap next to it sends it away.
final class PickerPlate: UIView {
    private let own: UIView, size: CGSize, inset: CGSize, from: CGRect, plate = UIView(), gone: () -> Void
    private var swing: Swing?, goes = false
    /// `inset`: how much smaller what is on it is than the plate, or larger.
    static func open(_ v: UIView, _ size: CGSize, inset: CGSize = .zero, from r: CGRect, in w: UIWindow, gone: @escaping () -> Void) {
        let p = PickerPlate(v, size, inset, r, w.bounds, gone)
        w.addSubview(p)
        p.layoutIfNeeded()
        guard UIView.areAnimationsEnabled else { return }
        let s = Swing.balloon
        p.swing = s
        s.move(p.plate.layer, "transform", p.small, CATransform3DIdentity)
        s.move(p.plate.layer, "opacity", 0, 1)
    }
    private init(_ v: UIView, _ size: CGSize, _ inset: CGSize, _ r: CGRect, _ all: CGRect, _ gone: @escaping () -> Void) {
        (own, self.size, self.inset, from, self.gone) = (v, size, inset, r, gone)
        super.init(frame: all)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(plate)
        plate.addSubview(v)
    }
    required init?(coder: NSCoder) { unready() }
    override func layoutSubviews() {
        super.layoutSubviews()
        let safe = window?.safeAreaInsets ?? .zero, x = max(22, min(bounds.width - 22 - size.width, from.midX - size.width / 2)), gap: CGFloat = 26 / 3, over = from.minY - gap - size.height
        // Over what opened it, if there is room.
        let y = over >= safe.top ? over : min(from.maxY + gap, bounds.height - safe.bottom - size.height)
        plate.frame = CGRect(x: ((x * 3).rounded()) / 3, y: (y * 3).rounded() / 3, width: size.width, height: size.height)
        own.frame = plate.bounds.insetBy(dx: inset.width, dy: inset.height)
    }
    /// It comes out of the middle of the edge that is next to what opened it.
    private var root: CGPoint { CGPoint(x: max(plate.frame.minX + 34, min(plate.frame.maxX - 34, from.midX)), y: plate.frame.midY > from.midY ? plate.frame.minY : plate.frame.maxY) }
    private var small: CATransform3D { let k = 0.001, x = root.x - plate.center.x, y = root.y - plate.center.y; return CATransform3DScale(CATransform3DMakeTranslation(x * (1 - k), y * (1 - k), 0), k, k, 1) }
    func close() {
        guard !goes else { return }
        goes = true
        isUserInteractionEnabled = false
        gone()
        guard window != nil, UIView.areAnimationsEnabled else { return removeFromSuperview() }
        let s = Swing.burst
        swing = s
        s.move(plate.layer, "transform", CATransform3DIdentity, small)
        s.move(plate.layer, "opacity", 1, 0)
        setNeedsDisplay()
        s.after { [self] in removeFromSuperview() }
    }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { if let p = t.first?.location(in: self), !plate.frame.contains(p) { close() } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let p = swing?.part ?? 1, share = goes ? 1 - p : p, at = root
        guard share > 0 else { return }
        list.save()
        list.transform(CGAffineTransform(translationX: at.x * (1 - share), y: at.y * (1 - share)).scaledBy(x: share, y: share))
        if share < 1 { list.layer(opacity: share) }
        Looks.glass(into: list, .rounded(plate.frame, 34, smooth: true), as: .balloon, dark: traitCollection.userInterfaceStyle == .dark)
        if share < 1 { list.restore() }
        list.restore()
    }
}

extension UICalendarView.Decoration {
    /// The picture of a mark, in the middle of the room that it has
    func sign(in v: UIView, under y: CGFloat, _ high: CGFloat) -> [NSObject]? {
        let name: String
        switch kind {
        case .dot: name = "circlebadge.fill"
        case .image(let i?): guard let n = i.symbolName else { return nil }; name = n
        default: return nil
        }
        let s = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 11, weight: .regular, scale: size == .small ? .small : size == .large ? .large : .medium))?.size ?? .zero
        func px(_ x: CGFloat) -> CGFloat { (x * 3).rounded() / 3 }
        return [AskedPiece(v, .image, SymbolWords.low(name), name: name, CGRect(x: px((v.bounds.width - s.width) / 2), y: px(y + (high - s.height) / 2), width: s.width, height: s.height))]
    }
}
extension MonthView {
    /// What is around the name of a month, the days of the week and each day: a circle behind its number, and room for what stands under it.
    /// What picks a date has all that in one more view.
    var shells: [NSObject] {
        let all = asked
        guard Asked.isDeep, all.count > 1, let head = (all[0] as? AskedPiece)?.part?.frame.map({ convert($0, from: nil) }) else { return all }
        func box(_ v: UIView, _ r: CGRect, _ inside: [NSObject] = []) -> NSObject { AskedPiece(v, .other, r, in: inside) }
        let names = CGRect(x: head.minX, y: 209 / 3, width: head.width, height: 47 / 3), own = CGRect(x: head.minX, y: 0, width: head.width, height: bounds.height)
        func whole(_ inside: [NSObject], _ beside: [NSObject] = []) -> [NSObject] {
            let one = box(self, own, inside)
            return isView ? [one] + beside : [box(self, bounds, [box(self, own, [one] + beside)])]
        }
        guard wheels == nil else {
            return whole([all[0]], [box(self, CGRect(x: head.minX, y: names.minY, width: head.width, height: bounds.height - names.minY - (isView ? 16 : 0)), Array(all.dropFirst()))])
        }
        for (c, day) in zip(cells, (all[1] as? AskedPiece)?.part?.inside ?? []) {
            guard let day = day as? AskedPiece, let number = day.part?.inside else { continue }
            let low: CGFloat = picker.hasMarks ? 52 / 3 : 0, r = c.bounds, top = CGRect(x: 0, y: 0, width: r.width, height: r.height - low)
            let d = isView ? c.round : 44, round = CGRect(x: ((r.width - d) * 3 / 2).rounded() / 3, y: ((top.height - d) * 3 / 2).rounded() / 3, width: d, height: d)
            _ = day.holds([box(c, r, [box(c, top, (day.accessibilityTraits.contains(.notEnabled) ? [] : [box(c, round)]) + number)] + (low > 0 ? [box(c, CGRect(x: 2, y: top.maxY - 1 / 3, width: r.width - 4, height: low), c.mark?.sign(in: c, under: top.maxY - 1 / 3, low) ?? c.subviews.flatMap(\.subviews))] : []))])
        }
        return whole([all[0], box(self, names), all[1]])
    }
}
