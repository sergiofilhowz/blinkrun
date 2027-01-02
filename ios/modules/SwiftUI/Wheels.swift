@_spi(Modules) import UIKit

// Pickers with wheels: UIKit's own, as Apple's SwiftUI has them.

/// UIKit's date picker, in whatever style.
struct DateWheels: UIViewRepresentable {
    let selection: Binding<Date>, from: Date?, to: Date?, shown: DatePickerComponents
    var style = UIDatePickerStyle.wheels, high: CGFloat?
    final class Link { var picked: ((Date) -> Void)? }
    func makeCoordinator() -> Link { Link() }
    func makeUIView(context: Context) -> UIDatePicker {
        let p = UIDatePicker(), link = context.coordinator
        p.preferredDatePickerStyle = style
        p.addAction(UIAction { [weak p] _ in if let p { link.picked?(p.date) } }, for: .valueChanged)
        return p
    }
    func updateUIView(_ p: UIDatePicker, context: Context) {
        let e = context.environment, mode: UIDatePicker.Mode = shown == .date ? .date : shown == .hourAndMinute ? .time : .dateAndTime
        context.coordinator.picked = { [selection] in selection.wrappedValue = $0 }
        if p.calendar != e.calendar { p.calendar = e.calendar }
        if p.locale != e.locale { p.locale = e.locale }
        if p.timeZone != e.timeZone { p.timeZone = e.timeZone }
        p.datePickerMode = mode
        p.tintColor = UIColor(cgColor: e.tintInk)
        (p.minimumDate, p.maximumDate, p.isEnabled) = (from, to, e.isEnabled)
        if p.date != selection.wrappedValue { p.setDate(selection.wrappedValue, animated: p.window != nil) }
    }
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIDatePicker, context: Context) -> CGSize? {
        if style == .inline { return uiView.sizeThatFits(CGSize(width: proposal.width ?? 320, height: 0)) }
        let s = uiView.intrinsicContentSize
        return CGSize(width: s.width, height: high ?? s.height)
    }
}

/// A month to choose any number of days from.
public struct MultiDatePicker<Label: View>: View {
    let selection: Binding<Set<DateComponents>>, from: Date, to: Date, label: Label
    nonisolated init(_ s: Binding<Set<DateComponents>>, _ from: Date, _ to: Date, _ label: Label) { (selection, self.from, self.to, self.label) = (s, from, to, label) }
    public nonisolated init(selection: Binding<Set<DateComponents>>, @ViewBuilder label: () -> Label) { self.init(selection, .distantPast, .distantFuture, label()) }
    public nonisolated init(selection: Binding<Set<DateComponents>>, in r: Range<Date>, @ViewBuilder label: () -> Label) { self.init(selection, r.lowerBound, r.upperBound, label()) }
    public nonisolated init(selection: Binding<Set<DateComponents>>, in r: PartialRangeFrom<Date>, @ViewBuilder label: () -> Label) { self.init(selection, r.lowerBound, .distantFuture, label()) }
    public nonisolated init(selection: Binding<Set<DateComponents>>, in r: PartialRangeUpTo<Date>, @ViewBuilder label: () -> Label) { self.init(selection, .distantPast, r.upperBound, label()) }
    /// As a date's month does, it says nothing of what it is for.
    public var body: some View { DaysOfMonth(selection: selection, range: DateInterval(start: from, end: to)) }
}
extension MultiDatePicker where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Set<DateComponents>>) { self.init(selection, .distantPast, .distantFuture, Text(k)) }
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in r: Range<Date>) { self.init(selection, r.lowerBound, r.upperBound, Text(k)) }
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in r: PartialRangeFrom<Date>) { self.init(selection, r.lowerBound, .distantFuture, Text(k)) }
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in r: PartialRangeUpTo<Date>) { self.init(selection, .distantPast, r.upperBound, Text(k)) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Set<DateComponents>>) { self.init(selection, .distantPast, .distantFuture, Text(k)) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Set<DateComponents>>, in r: Range<Date>) { self.init(selection, r.lowerBound, r.upperBound, Text(k)) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Set<DateComponents>>, in r: PartialRangeFrom<Date>) { self.init(selection, r.lowerBound, .distantFuture, Text(k)) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Set<DateComponents>>, in r: PartialRangeUpTo<Date>) { self.init(selection, .distantPast, r.upperBound, Text(k)) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Set<DateComponents>>) { self.init(selection, .distantPast, .distantFuture, Text(s)) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Set<DateComponents>>, in r: Range<Date>) { self.init(selection, r.lowerBound, r.upperBound, Text(s)) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Set<DateComponents>>, in r: PartialRangeFrom<Date>) { self.init(selection, r.lowerBound, .distantFuture, Text(s)) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Set<DateComponents>>, in r: PartialRangeUpTo<Date>) { self.init(selection, .distantPast, r.upperBound, Text(s)) }
}
/// UIKit's calendar with the days that are chosen in it.
struct DaysOfMonth: UIViewRepresentable {
    let selection: Binding<Set<DateComponents>>, range: DateInterval
    final class Link: NSObject, UICalendarSelectionMultiDateDelegate {
        var all: Binding<Set<DateComponents>>, off = false
        init(_ b: Binding<Set<DateComponents>>) { all = b }
        /// What a set holds for a day: no time zone
        private func plain(_ d: DateComponents) -> DateComponents { DateComponents(calendar: d.calendar, era: d.era, year: d.year, month: d.month, day: d.day) }
        func multiDateSelection(_ s: UICalendarSelectionMultiDate, didSelectDate d: DateComponents) { all.wrappedValue.insert(plain(d)) }
        func multiDateSelection(_ s: UICalendarSelectionMultiDate, didDeselectDate d: DateComponents) {
            guard let c = d.calendar, let day = c.date(from: d) else { return }
            all.wrappedValue = all.wrappedValue.filter { o in !((o.calendar ?? c).date(from: o).map { c.isDate($0, inSameDayAs: day) } ?? false) }
        }
        func multiDateSelection(_ s: UICalendarSelectionMultiDate, canSelectDate: DateComponents) -> Bool { !off }
    }
    func makeCoordinator() -> Link { Link(selection) }
    func makeUIView(context: Context) -> UICalendarView {
        let v = UICalendarView()
        v.wantsDateDecorations = false
        v.selectionBehavior = UICalendarSelectionMultiDate(delegate: context.coordinator)
        return v
    }
    func updateUIView(_ v: UICalendarView, context: Context) {
        let e = context.environment, link = context.coordinator
        (link.all, link.off) = (selection, !e.isEnabled)
        if v.calendar != e.calendar { v.calendar = e.calendar }
        if v.locale != e.locale { v.locale = e.locale }
        if v.timeZone != e.timeZone { v.timeZone = e.timeZone }
        if v.availableDateRange != range { v.availableDateRange = range }
        v.tintColor = UIColor(cgColor: e.tintInk)
        guard let s = v.selectionBehavior as? UICalendarSelectionMultiDate, Set(s.selectedDates.map { DateComponents(calendar: $0.calendar, era: $0.era, year: $0.year, month: $0.month, day: $0.day) }) != selection.wrappedValue else { return }
        s.setSelectedDates(Array(selection.wrappedValue), animated: v.window != nil)
    }
    /// Never lower than six weeks are high, and as high as it may be.
    func sizeThatFits(_ p: ProposedViewSize, uiView: UICalendarView, context: Context) -> CGSize? {
        let w = p.width ?? 391, h = uiView.sizeThatFits(CGSize(width: w, height: 0)).height
        return CGSize(width: w, height: max(h, p.height ?? h))
    }
}

/// One wheel, with a row for each thing to pick.
struct RowWheel<Selection: Hashable, C: View>: View {
    let selection: Binding<Selection>, tags: [Selection?], content: C
    @State private var rows = WheelRows()
    /// The rows are laid out beside the wheel, which draws them where it has turned to.
    var body: some View {
        Turning(selection: selection, tags: tags, rows: rows)
            .background { ZStack { ForEach(tags.indices, id: \.self) { i in Only(tag: Selection?.none, content: content, at: i).font(.system(size: 21)).lineLimit(1).modifier(WheelRow(rows: rows, index: i)) } }.accessibilityHidden(true) }
    }
}
/// What each row of a wheel shows, for whoever draws it.
@MainActor final class WheelRows { var boxes: [Int: () -> Box?] = [:]; nonisolated init() {} }
struct WheelRow: ViewModifier { let rows: WheelRows, index: Int; func body(content: Content) -> some View { Lent(own: content, rows: rows, index: index) } }
/// Takes its room, and shows nothing there.
struct Lent<V: View>: Basic, Grown {
    let own: V, rows: WheelRows, index: Int
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LentNode<V>(Self.self, up, host, env) }
}
final class LentNode<V: View>: OneNode {
    override func take(_ v: Any, _ env: EnvironmentValues) { let v = v as! Lent<V>; self.env = env; kid = grow(kid, v.own, env, self); v.rows.boxes[v.index] = { [weak self] in self?.boxes.first?.inside.first } }
    override func makeBoxes() -> [Box] { (kid?.boxes ?? []).prefix(1).map { LentBox($0, self) } }
}
final class LentBox: Around {}
struct Turning<Selection: Hashable>: UIViewRepresentable {
    let selection: Binding<Selection>, tags: [Selection?], rows: WheelRows
    final class Link: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var tags: [Selection?] = [], picked: ((Selection) -> Void)?, rows: WheelRows?
        func pickerView(_ v: UIPickerView, titleForRow r: Int, forComponent: Int) -> String? { rows?.boxes[r]?()?.spoken().compactMap(\.accessibilityLabel).joined(separator: String(system: ", ")) }
        func numberOfComponents(in v: UIPickerView) -> Int { 1 }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent: Int) -> Int { tags.count }
        func pickerView(_ v: UIPickerView, didSelectRow r: Int, inComponent: Int) { if tags.indices.contains(r), let t = tags[r] { picked?(t) } }
    }
    func makeCoordinator() -> Link { Link() }
    func makeUIView(context: Context) -> UIPickerView { let v = UIPickerView(); (v.band, v.isOne) = (32, true); (v.dataSource, v.delegate) = (context.coordinator, context.coordinator); v.draws = { [rows] list, r, _, room, _, scale in if let b = rows.boxes[r]?() { let f = b.frame; list.save(); list.transform(CGAffineTransform(translationX: room.midX - f.midX, y: room.midY - f.midY)); b.write(Pen(list: list, scale: scale)); list.restore() } }; return v }
    func updateUIView(_ v: UIPickerView, context: Context) {
        let link = context.coordinator
        link.picked = { [selection] in selection.wrappedValue = $0 }
        link.rows = rows
        if link.tags != tags { link.tags = tags; v.reloadAllComponents() }
        if let r = tags.firstIndex(of: selection.wrappedValue), r != v.selectedRow(inComponent: 0) { v.selectRow(r, inComponent: 0, animated: v.window != nil) }
    }
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIPickerView, context: Context) -> CGSize? { CGSize(width: proposal.width ?? 320, height: min(216, max(0, proposal.height ?? 216))) }
}

/// Under it nothing waits until it is in sight, though a list is above it: all there is to pick is asked for at once.
private final class WholeNode: Node { override func passes(_ from: Node) -> Bool { false } }
/// What the views of a picker are for.
enum Tags {
    @MainActor static func of<S: Hashable>(_ content: some View, _ n: Node) -> [S?] {
        let whole = WholeNode(Self.self, n, n.host, n.env), top = grow(nil, content, n.env, whole)
        defer { top.end() }
        return withExtendedLifetime(whole) { Options<S>(under: top).all.map(\.tag) }
    }
    /// The first words in it
    @MainActor static func words(_ v: some View, _ n: Node) -> String? {
        let whole = WholeNode(Self.self, n, n.host, n.env), top = grow(nil, v, n.env, whole)
        defer { top.end() }
        func look(_ b: Box) -> String? { (b as? TextBox)?.string.string ?? b.inside.lazy.compactMap(look).first }
        return withExtendedLifetime(whole) { top.boxes.lazy.compactMap(look).first }
    }
}
