@_spi(Modules) import QuartzCore
import CoreGraphics
@_spi(Modules) import Foundation

// A month with its name, its arrows and its days. The months lie side by side, and a finger, an arrow or an app goes from one to the next.

/// A month: its name, the days of the week, and a row for each week.
final class MonthView: UIView, UIScrollViewDelegate {
    /// Over other things it has more room at its edges, and its arrows are in black.
    private let floats: Bool
    fileprivate unowned let picker: any Days
    private(set) var wheels: UIDatePicker?
    private let title = Part(.title), back = Part(.back), ahead = Part(.ahead), road = Road()
    /// The month that is in the middle of the road, and how many pages from it the one is that is seen most.
    private var base = Date(), at = 0
    /// Those that are in sight, by how far they are from the middle, and one to use again
    private var pages: [Int: Page] = [:], spare: Page?
    /// How many months there are beside the one in the middle
    private static let side = 3
    init(_ p: any Days, floats: Bool) {
        (picker, self.floats) = (p, floats)
        super.init(frame: .zero)
        (road.isPagingEnabled, road.showsHorizontalScrollIndicator, road.showsVerticalScrollIndicator, road.scrollsToTop, road.contentInsetAdjustmentBehavior) = (true, false, false, false, .never)
        road.delegate = self
        addSubview(road)
        for (v, go) in [(title, { [unowned self] in years() }), (back, { [unowned self] in turn(-1) }), (ahead, { [unowned self] in turn(1) })] as [(Part, () -> Void)] { v.owner = self; v.go = go; addSubview(v) }
        show()
    }
    required init?(coder: NSCoder) { unready() }
    private var own: Calendar { picker.own }
    /// A calendar, and not what picks a date: it has more room below, and its weeks share what is left over.
    fileprivate var isView: Bool { picker is UICalendarView }
    private var month: Date { month(at) }
    private func month(_ n: Int) -> Date { n == 0 ? base : own.date(byAdding: .month, value: n, to: base) ?? base }
    private func begins(_ d: Date) -> Date { own.dateInterval(of: .month, for: d)?.start ?? d }
    fileprivate var cells: [Cell] { pages[at]?.cells ?? [] }

    // MARK: How large everything is

    /// Letters grow with the size of text that is asked for, up to the first of the very large ones.
    fileprivate func points(_ s: UIFont.TextStyle) -> CGFloat { let c = traitCollection.preferredContentSizeCategory; return s.points(c.place > 7 ? .accessibilityMedium : c) }
    fileprivate static func up(_ v: CGFloat) -> CGFloat { (v * 3 - 0.01).rounded(.up) / 3 }
    fileprivate static func down(_ v: CGFloat) -> CGFloat { (v * 3 + 0.01).rounded(.down) / 3 }
    private func line(_ s: UIFont.TextStyle, _ w: UIFont.Weight) -> CGFloat { Self.up(UIFont.systemFont(ofSize: points(s), weight: w).lineHeight) + UIFont.room(s) }
    private var edge: CGFloat { floats ? 16 : 8 }
    private var headHigh: CGFloat { Self.up(UIFont.systemFont(ofSize: points(.headline), weight: .semibold).lineHeight) + 52 / 3 }
    /// Where the days begin: under their names, which some languages need more room for
    private var top: CGFloat { 32 + headHigh + line(.footnote, .semibold) }
    private var below: CGFloat { isView || floats ? 16 : 8 }
    /// The days are no wider than so, in the middle of what there is.
    private func across(_ width: CGFloat) -> CGFloat { min(391, width) }
    /// Under each day, where anything stands there
    fileprivate var low: CGFloat { picker.hasMarks ? 52 / 3 + (points(.caption2) - 11) * 37 / 27 : 0 }
    /// Room for five weeks; a month with six has less for each.
    private func weeksHigh(_ width: CGFloat) -> CGFloat { ((5 * (across(width) / 7 + (picker.hasMarks ? 6 + low : 0)) + 2) * 3).rounded() / 3 }
    /// Always the same, whatever month it is.
    func high(_ width: CGFloat) -> CGFloat { top + weeksHigh(width) + below }

    /// The columns: the names of the days are all as wide as the widest of them, at least so far from the edges, and the days are under their middles.
    /// Names for which there is no room are single letters.
    private struct Grid { var left: CGFloat = 0, wide: CGFloat = 0, all: CGFloat = 0, x: CGFloat = 0, name: CGFloat = 0, pitch: CGFloat = 0, names: [String] = [], key = "" }
    private var kept = Grid()
    private var grid: Grid {
        let c = own, size = points(.footnote), all = across(bounds.width), key = "\(bounds.width) \(size) \(c.locale?.identifier ?? "") \(c.identifier) \(c.firstWeekday) \(picker.design.rawValue)"
        guard kept.key != key else { return kept }
        let f = picker.font(size, .semibold)
        func said(_ s: [String]) -> [String] { (0..<7).map { s[(c.firstWeekday - 1 + $0) % 7].uppercased(with: c.locale) } }
        var g = Grid(left: (bounds.width - all) / 2, all: all, names: said(c.shortStandaloneWeekdaySymbols), key: key)
        g.name = Self.up(g.names.map { NSAttributedString(string: $0, attributes: [.font: f]).lines(font: f).size.width }.max() ?? 0)
        if 7 * g.name + 2 * edge > all { (g.names, g.name) = (said(c.veryShortStandaloneWeekdaySymbols), (all - 2 * edge) / 7) }
        g.x = max(edge, (all / 7 - g.name) / 2)
        g.pitch = (all - 2 * g.x - g.name) / 6
        (g.x, g.wide) = (Self.down(g.x + g.name / 2 - g.pitch / 2), Self.down(g.pitch))
        g.name = (all - 6 * g.pitch) / 2
        kept = g
        return g
    }

    // MARK: Which month is seen

    /// The month of the day that is picked.
    func show(animated: Bool = false) {
        let to = begins(picker.lookedAt)
        guard to != month else { return fill() }
        guard animated, window != nil, wheels == nil, !pages.isEmpty, UIView.areAnimationsEnabled else {
            road.stops()
            pages.values.forEach { $0.removeFromSuperview() }
            (base, at, spare, pages) = (to, 0, pages[at], [:])
            placed()
            setNeedsDisplay()
            return names()
        }
        settles()
        let n = own.dateComponents([.month], from: base, to: to).month ?? 0
        // It comes from as many pages away as there are months between.
        base = to
        moves(by: n)
        fill()
        road.contentOffset.x = x(-n)
        road.setContentOffset(CGPoint(x: x(0), y: 0), animated: true)
    }
    /// What is this far from the middle now is nearer by `n`, or further.
    private func moves(by n: Int) { pages = Dictionary(uniqueKeysWithValues: pages.map { ($0.key - n, $0.value) }); for (k, p) in pages { p.frame.origin.x = x(k) } }
    private func there(_ n: Int) -> Bool {
        if let m = picker.until, month(n) > m { return false }
        if let m = picker.from, month(n + 1) <= m { return false }
        return true
    }
    private var wide: CGFloat { across(bounds.width) }
    private var flips: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    /// Where a page begins
    private func x(_ n: Int) -> CGFloat { CGFloat(Self.side + (flips ? -n : n)) * wide }
    /// The one that is seen is the middle again, with as many on both sides of it as there are.
    private func settles() {
        road.stops()
        guard at != 0 || road.contentOffset.x != x(0) else { return }
        let n = at
        (base, at) = (month(n), 0)
        moves(by: n)
        placed()
    }
    /// The road begins and ends with the first and the last month that there are.
    private func placed() {
        let w = wide
        guard w > 0 else { return }
        road.contentSize = CGSize(width: w * CGFloat(2 * Self.side + 1), height: road.bounds.height)
        let before = (1...Self.side).first { !there(-$0) }.map { Self.side + 1 - $0 } ?? 0, after = (1...Self.side).first { !there($0) }.map { Self.side + 1 - $0 } ?? 0
        road.contentInset = UIEdgeInsets(top: 0, left: -w * CGFloat(flips ? after : before), bottom: 0, right: -w * CGFloat(flips ? before : after))
        road.contentOffset = CGPoint(x: x(0), y: 0)
        sees()
    }
    /// Makes the months that are in sight, and lets go of the others.
    private func sees() {
        guard wide > 0 else { return }
        let p = (road.contentOffset.x / wide - CGFloat(Self.side)) * (flips ? -1 : 1), n = Int((p + 0.001).rounded(.down)), all = p - CGFloat(n) > 0.001 ? [n, n + 1] : [n]
        for (k, v) in pages where !all.contains(k) && k != at { pages[k] = nil; v.removeFromSuperview(); spare = v }
        for k in all where pages[k] == nil && there(k) { adds(k) }
        if pages[at] == nil { adds(at) }
    }
    private func adds(_ k: Int) {
        let v = spare ?? Page()
        spare = nil
        pages[k] = v
        fill(v, month(k))
        v.frame = CGRect(x: x(k), y: 0, width: wide, height: road.bounds.height)
        v.setNeedsLayout()
        road.addSubview(v)
    }
    func scrollViewDidScroll(_ s: UIScrollView) {
        sees()
        // With a finger it is another month as soon as more of that is seen.
        guard s.isDragging || s.isDecelerating, wide > 0 else { return }
        let n = Int(((s.contentOffset.x / wide - CGFloat(Self.side)) * (flips ? -1 : 1)).rounded())
        if n != at, there(n) { becomes(n) }
    }
    private func becomes(_ n: Int) { at = n; if pages[n] == nil { adds(n) }; names(); picker.turned(to: month) }
    func scrollViewDidEndDragging(_ s: UIScrollView, willDecelerate goes: Bool) { if !goes { settles() } }
    func scrollViewDidEndDecelerating(_ s: UIScrollView) { settles() }
    func scrollViewDidEndScrollingAnimation(_ s: UIScrollView) { settles() }
    private func turn(_ n: Int) {
        settles()
        guard there(n) else { return }
        becomes(n)
        guard window != nil, UIView.areAnimationsEnabled else { return settles() }
        road.setContentOffset(CGPoint(x: x(n), y: 0), animated: true)
    }

    // MARK: What is in it

    private func fill() {
        for (k, v) in pages { fill(v, month(k)) }
        names()
        setNeedsLayout(); setNeedsDisplay()
    }
    /// The name of the month, and whether there is one before it and after it
    private func names() {
        title.words = picker.say(month, "yMMMM", alone: true)
        (back.isEnabled, ahead.isEnabled) = (there(at - 1), there(at + 1))
        [title, back, ahead].forEach { $0.setNeedsDisplay() }
        setNeedsLayout()
    }
    private func fill(_ p: Page, _ start: Date) {
        let c = own, days = c.range(of: .day, in: .month, for: start)?.count ?? 30, skip = (c.component(.weekday, from: start) - c.firstWeekday + 7) % 7, today = c.locale?.nameOfToday ?? "Today"
        p.weeks = (skip + days + 6) / 7
        // Where whole weeks are picked the days before and after the month are there, paler.
        let whole = picker.showsWeeks, count = whole ? 7 * p.weeks : days, first = whole ? skip : 0
        while p.cells.count > count { p.cells.removeLast().removeFromSuperview() }
        while p.cells.count < count { let v = Cell(); v.owner = self; p.cells.append(v); p.addSubview(v) }
        for (i, v) in p.cells.enumerated() {
            let n = i - first, d = c.date(byAdding: .day, value: n, to: start) ?? start
            (v.day, v.at, v.isBeside, v.isOfWeek) = (d, skip + n, n < 0 || n >= days, whole)
            (v.words, v.isNow, v.isSelected) = (Digits.write(v.isBeside ? c.component(.day, from: d) : n + 1, c.locale), c.isDateInToday(d), picker.isPicked(d))
            v.isEnabled = has(d) && picker.has(d)
            v.accessibilityLabel = (v.isNow ? today + ", " : "") + picker.say(d, "EEEEMMMMd", alone: false)
            v.mark = picker.hasMarks ? picker.mark(d) : nil
            v.setNeedsDisplay()
        }
        p.owner = self
        p.setNeedsLayout()
    }
    private func has(_ d: Date) -> Bool {
        let c = own
        if let m = picker.from, d < c.startOfDay(for: m) { return false }
        if let m = picker.until, d > m { return false }
        return true
    }
    fileprivate func pick(_ d: Date) { picker.picks(d); fill() }
    /// The name of the month leads to wheels for the month and the year, and back.
    private func years() {
        settles()
        if let w = wheels {
            w.removeFromSuperview()
            wheels = nil
        } else {
            let w = UIDatePicker()
            (w.calendar, w.locale, w.timeZone) = (own, own.locale, own.timeZone)
            w.datePickerMode = .yearAndMonth
            w.date = month
            w.addAction(UIAction { [weak self, weak w] _ in guard let self, let w else { return }; base = begins(w.date); fill(); picker.turned(to: month) }, for: .valueChanged)
            wheels = w
            addSubview(w)
        }
        title.isSelected = wheels != nil
        fill()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let g = grid, size = points(.title3), arrow = ((130 / 3 + (size - 20) * 25 / 33) * 3).rounded() / 3, h = headHigh
        func turned(_ r: CGRect) -> CGRect { isView ? mirrored(r) : mirrored(r, in: CGRect(x: g.left, y: 0, width: g.all, height: 0)) }
        title.frame = turned(CGRect(x: isView ? edge : g.left + edge, y: 16, width: title.fit, height: h))
        let next = CGRect(x: (isView ? bounds.width : g.left + g.all) + 14 - edge - arrow, y: 16, width: arrow, height: h)
        (ahead.frame, back.frame) = (turned(next), turned(next.offsetBy(dx: -arrow, dy: 0)))
        // In a view the weeks share what room there is, but for very little of it.
        let all = weeksHigh(bounds.width), high = isView ? max(min(all, (((52 + low) * 5 + 7 / 3) * 3).rounded() / 3), bounds.height - top - below) : all, was = road.frame, r = CGRect(x: g.left, y: top, width: g.all, height: high)
        if was != r {
            road.frame = r
            if was.width != r.width { road.stops(); (base, at) = (month, 0); moves(by: 0); pages = pages.filter { $0.key == 0 }; road.subviews.forEach { v in if v !== pages[0] { v.removeFromSuperview() } } }
            if at == 0, road.going == .stands { placed() }
        }
        for (k, v) in pages { v.frame = CGRect(x: x(k), y: 0, width: g.all, height: high); v.setNeedsLayout() }
        let isOpen = wheels != nil
        (road.isHidden, back.isHidden, ahead.isHidden) = (isOpen, isOpen, isOpen)
        // In the middle of what is under the name
        if let wheels { let x: CGFloat = isView ? 8 : floats ? 7 : -1.5; wheels.frame = CGRect(x: x, y: (((16 + h + bounds.height - below) / 2 - 108) * 3).rounded() / 3, width: bounds.width - 2 * x, height: 216) }
    }
    fileprivate func places(_ p: Page) {
        let g = grid, high = Self.down((p.bounds.height - 2) / CGFloat(max(5, p.weeks))), round = min(44, g.wide, high - low)
        for v in p.cells {
            (v.round, v.low) = (round, low)
            v.frame = mirrored(CGRect(x: g.x + CGFloat(v.at % 7) * g.wide, y: 1 + CGFloat(v.at / 7) * high, width: g.wide, height: high), in: CGRect(x: 0, y: 0, width: g.all, height: 0))
        }
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard wheels == nil else { return }
        let g = grid, f = picker.font(points(.footnote), .semibold), y = 32 + headHigh + UIFont.room(.footnote) / 3
        for (i, n) in g.names.enumerated() {
            let s = NSAttributedString(string: n, attributes: [.font: f]), l = s.lines(font: f), x = mirrored(CGRect(x: g.left + g.name + CGFloat(i) * g.pitch, y: 0, width: 0, height: 0), in: CGRect(x: g.left, y: 0, width: g.all, height: 0)).minX
            s.write(l, at: CGPoint(x: ((x - l.size.width / 2) * scale).rounded() / scale, y: y), font: f, color: Looks.ink(.secondaryLabel, traitCollection), into: list)
        }
    }
    override func tintColorDidChange() { super.tintColorDidChange(); [title, back, ahead].forEach { $0.setNeedsDisplay() }; pages.values.forEach { $0.cells.forEach { $0.setNeedsDisplay() } } }

    // MARK: What a test sees

    /// The month with its arrows, and the days.
    private var asked: [NSObject] {
        func piece(_ v: Part, _ label: String, _ name: String, _ value: String? = nil, in inside: [NSObject] = []) -> AskedPiece { AskedPiece(v, .button, label, value: value, name: "DatePicker." + name, in: inside, enabled: v.isEnabled) }
        let parts = [piece(back, String(system: "Previous Month"), "PreviousMonth"), piece(ahead, String(system: "Next Month"), "NextMonth"), piece(title, wheels == nil ? String(system: "Show year picker") : String(system: "Hide year picker"), wheels == nil ? "Show" : "Hide", title.words, in: [AskedPiece(title, .staticText, title.words, title.mirrored(CGRect(x: 4, y: 4, width: title.fit - title.tail, height: title.bounds.height - 8)))])]
        let head = AskedPiece(self, .button, String(system: "Month"), value: title.words, CGRect(x: grid.left, y: 16, width: grid.all, height: headHigh), in: parts)
        if let wheels { return [head, wheels] }
        let days = cells.map { c in AskedPiece(c, .button, c.accessibilityLabel, value: c.wordsOfMark, in: [AskedPiece(c, .staticText, c.words, c.wordsRoom)], enabled: c.isEnabled, selected: c.isSelected) }
        return [head, AskedPiece(self, .collectionView, road.frame, in: days)]
    }
    /// What is around the name of a month, the days of the week and each day: a circle behind its number, and room for what stands under it.
    /// What picks a date has all that in one more view.
    var shells: [NSObject] {
        let all = asked
        guard Asked.isDeep, all.count > 1 else { return all }
        func box(_ v: UIView, _ r: CGRect, _ inside: [NSObject] = []) -> NSObject { AskedPiece(v, .other, r, in: inside) }
        let g = grid, high = line(.footnote, .semibold), names = CGRect(x: g.left, y: top - high, width: g.all, height: high), own = CGRect(x: g.left, y: 0, width: g.all, height: bounds.height)
        func whole(_ inside: [NSObject], _ beside: [NSObject] = []) -> [NSObject] {
            let one = box(self, own, inside)
            return isView ? [one] + beside : [box(self, bounds, [box(self, own, [one] + beside)])]
        }
        guard wheels == nil else {
            return whole([all[0]], [box(self, CGRect(x: g.left, y: names.minY, width: g.all, height: bounds.height - names.minY - (isView ? 16 : 0)), Array(all.dropFirst()))])
        }
        for (c, day) in zip(cells, (all[1] as? AskedPiece)?.part?.inside ?? []) {
            guard let day = day as? AskedPiece, let number = day.part?.inside else { continue }
            let r = c.bounds, top = CGRect(x: 0, y: 0, width: r.width, height: r.height - low), round = c.plate
            _ = day.holds([box(c, r, [box(c, top, (day.accessibilityTraits.contains(.notEnabled) ? [] : [box(c, round)]) + number)] + (low > 0 ? [box(c, CGRect(x: 2, y: top.maxY, width: r.width - 4, height: low), c.mark?.sign(in: c, under: top.maxY, low, points(.caption2)) ?? c.subviews.flatMap(\.subviews))] : []))])
        }
        return whole([all[0], box(self, names), all[1]])
    }

    // MARK: Its parts

    /// What the months lie on. A finger on a day may go on to pull them.
    private final class Road: UIScrollView { override func touchesShouldCancel(in view: UIView) -> Bool { true } }
    /// The days of one month
    fileprivate final class Page: UIView {
        weak var owner: MonthView?
        var cells: [Cell] = [], weeks = 5
        override func layoutSubviews() { super.layoutSubviews(); owner?.places(self) }
    }
    /// One day.
    fileprivate final class Cell: UIControl {
        weak var owner: MonthView?
        /// What stands under its number
        var mark: UICalendarView.Decoration? { didSet { if mark !== oldValue { own?.removeFromSuperview(); own = mark?.view?(); if let own { frameOfMark.isUserInteractionEnabled = false; frameOfMark.clipsToBounds = true; addSubview(frameOfMark); frameOfMark.addSubview(own); setNeedsLayout() } } } }
        private var own: UIView?
        /// An app's view under a day is cut off where the next day's begins.
        private lazy var frameOfMark = UIView()
        override func layoutSubviews() { super.layoutSubviews(); if let own { let s = own.intrinsicContentSize.width > 0 ? own.intrinsicContentSize : own.bounds.size; frameOfMark.frame = CGRect(x: 2, y: bounds.height - low, width: bounds.width - 4, height: low); own.frame = CGRect(x: (bounds.width - 4 - s.width) / 2, y: MonthView.up((low - s.height) / 2), width: s.width, height: s.height) } }
        /// What a label of the app's says under it
        var wordsOfMark: String? { own.flatMap { v in (v as? UILabel ?? v.subviews.lazy.compactMap { $0 as? UILabel }.first)?.text } }
        var day = Date(), at = 0, words = "", isNow = false, round: CGFloat = 44, low: CGFloat = 0
        /// Whether it is of the month before or after, and whether it is picked with all of its week
        var isBeside = false, isOfWeek = false
        /// Where it is filled once it is picked: a circle, or in a week as far as the next day's, but for its first and last.
        var plate: CGRect {
            let side = (bounds.width - round) / 2, y = middle - round / 2
            guard isOfWeek else { return CGRect(x: side, y: y, width: round, height: round) }
            let first = isSelected && at % 7 == 0, last = isSelected && at % 7 == 6
            return mirrored(CGRect(x: first ? side : 0, y: y, width: bounds.width - (first || last ? side : 0), height: round))
        }
        /// The middle of its number: over the room for what stands under it
        private var middle: CGFloat { (bounds.height - low) / 2 }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (words, nil, UIAccessibilityTraits.button.union(isSelected ? .selected : []).union(isEnabled ? [] : .notEnabled)) }
        override func tell(_ e: Event, _ event: UIEvent?) { super.tell(e, event); if e == .touchUpInside { owner?.pick(day) } }
        private var size: CGFloat { owner?.points(.title3) ?? 20 }
        private var font: UIFont { owner?.picker.font(size, isSelected ? .semibold : .regular) ?? .systemFont(ofSize: size) }
        private var line: CGFloat { MonthView.up(UIFont.systemFont(ofSize: size).lineHeight) }
        /// Where its number is, as large as the letters are.
        var wordsRoom: CGRect {
            let f = font, w = NSAttributedString(string: words, attributes: [.font: f]).lines(font: f).size.width, wide = (w * 3).rounded(.up) / 3, high = line + UIFont.room(.title3)
            return CGRect(x: bounds.midX - wide / 2, y: middle - high / 2, width: wide, height: high)
        }
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
            let t = traitCollection, f = font, s = NSAttributedString(string: words, attributes: [.font: f]), l = s.lines(font: f)
            let mid = CGPoint(x: ((bounds.midX + 1 / 3) * scale).rounded() / scale, y: (middle * scale).rounded(.down) / scale)
            // A day that is chosen and that there isn't only has the letters of one.
            let isSelected = isSelected && isEnabled
            if isSelected {
                let ink = Looks.ink(isNow ? tintColor : isBeside ? .tertiaryLabel : .label, t)
                list.fill(isOfWeek ? .rounded(plate, 10, smooth: true) : .ellipse(CGRect(x: mid.x - round / 2, y: mid.y - round / 2, width: round, height: round)), .color(ink))
            }
            else if isNow, isEnabled, owner?.isView != true { let c = Looks.ink(tintColor, t); list.fill(.ellipse(CGRect(x: mid.x - round / 2, y: mid.y - round / 2, width: round, height: round)), .color(c.copy(alpha: c.alpha * 0.12) ?? c)) }
            let ink = isSelected ? (isNow ? CGColor(gray: 1, alpha: 1) : Looks.ink(.systemBackground, t)) : Looks.ink(!isEnabled ? owner?.isView == true ? .quaternaryLabel : .tertiaryLabel : isBeside ? .tertiaryLabel : isNow ? tintColor : .label, t)
            s.write(l, at: CGPoint(x: ((mid.x - 1 / 3 - l.size.width / 2) * scale).rounded() / scale, y: mid.y - line / 2), font: f, color: ink, into: list)
            guard let mark, mark.view == nil else { return }
            list.save()
            list.clip(.rect(CGRect(x: 2, y: bounds.height - low, width: bounds.width - 4, height: low)))
            if isBeside { list.layer(opacity: 0.25) }
            mark.write(into: list, at: CGPoint(x: bounds.midX, y: bounds.height - low / 2), tintColor, t, scale, owner?.points(.caption2) ?? 11)
            if isBeside { list.restore() }
            list.restore()
        }
    }
    /// The name of the month, or an arrow.
    private final class Part: UIControl {
        enum Kind { case title, back, ahead }
        let kind: Kind
        weak var owner: MonthView?
        var words = "", go: (() -> Void)?
        init(_ k: Kind) { kind = k; super.init(frame: .zero) }
        required init?(coder: NSCoder) { unready() }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (kind == .title ? words : kind == .back ? String(system: "Previous Month") : String(system: "Next Month"), nil, isEnabled ? .button : [.button, .notEnabled]) }
        override var isHighlighted: Bool { didSet { if oldValue != isHighlighted { setNeedsDisplay() } } }
        override func tell(_ e: Event, _ event: UIEvent?) { super.tell(e, event); if e == .touchUpInside { go?() } }
        private var size: CGFloat { owner?.points(.headline) ?? 17 }
        private var font: UIFont { owner?.picker.font(size, .semibold) ?? .systemFont(ofSize: size, weight: .semibold) }
        private var text: (NSAttributedString, TextLines) { let s = NSAttributedString(string: words, attributes: [.font: font]); return (s, s.lines(font: font)) }
        /// What is beside its words: 4 points on each side, and the sign
        var tail: CGFloat { 67 / 3 + ((size - 17) * 21 / 11).rounded() / 3 }
        var fit: CGFloat { MonthView.up(text.1.size.width) + tail }
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
            let t = traitCollection, tint = Looks.ink(tintColor, t), black = Looks.ink(.label, t), share: CGFloat = isHighlighted ? 0.2 : 1, y = bounds.midY
            func faint(_ c: CGColor) -> CGColor { c.copy(alpha: c.alpha * share) ?? c }
            let flips = effectiveUserInterfaceLayoutDirection == .rightToLeft
            guard kind == .title else { return Looks.symbol((kind == .back) != flips ? "chevron.left" : "chevron.right", owner?.points(.title3) ?? 20, .semibold, at: CGPoint(x: bounds.midX, y: y), !isEnabled ? Looks.ink(.tertiaryLabel, t) : owner?.floats == true ? faint(black) : faint(tint), into: list, scale: scale) }
            let (s, l) = text
            s.write(l, at: CGPoint(x: flips ? bounds.width - 4 - l.size.width : 4, y: bounds.midY - l.size.height / 2), font: font, color: faint(isSelected ? tint : black), into: list)
            let far = tail * 27.5 / 67, mid = CGPoint(x: flips ? bounds.width - fit + far : fit - far, y: y)
            list.save()
            // Open, it points down.
            if isSelected { list.transform(flips ? CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: mid.x - mid.y, ty: mid.y + mid.x) : CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: mid.x + mid.y, ty: mid.y - mid.x)) }
            Looks.symbol(flips ? "chevron.left" : "chevron.right", size, .semibold, .small, at: mid, faint(tint), into: list, scale: scale)
            list.restore()
        }
    }
}
