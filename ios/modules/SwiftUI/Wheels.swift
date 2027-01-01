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

/// One wheel, with a row for each thing to pick.
struct RowWheel<Selection: Hashable, C: View>: View {
    let selection: Binding<Selection>, tags: [Selection], content: C
    @State private var rows = WheelRows()
    /// The rows are laid out beside the wheel, which draws them where it has turned to.
    var body: some View {
        Turning(selection: selection, tags: tags, rows: rows)
            .background { ZStack { ForEach(tags, id: \.self) { t in Only(tag: t, content: content).font(.system(size: 21)).lineLimit(1).modifier(WheelRow(rows: rows, index: tags.firstIndex(of: t)!)) } }.accessibilityHidden(true) }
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
    let selection: Binding<Selection>, tags: [Selection], rows: WheelRows
    final class Link: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var tags: [Selection] = [], picked: ((Selection) -> Void)?, rows: WheelRows?
        func pickerView(_ v: UIPickerView, titleForRow r: Int, forComponent: Int) -> String? { rows?.boxes[r]?()?.spoken().compactMap(\.accessibilityLabel).joined(separator: ", ") }
        func numberOfComponents(in v: UIPickerView) -> Int { 1 }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent: Int) -> Int { tags.count }
        func pickerView(_ v: UIPickerView, didSelectRow r: Int, inComponent: Int) { if tags.indices.contains(r) { picked?(tags[r]) } }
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
    @MainActor static func of<S: Hashable>(_ content: some View, _ n: Node) -> [S] {
        let whole = WholeNode(Self.self, n, n.host, n.env), top = grow(nil, content, n.env, whole)
        defer { top.end() }
        return withExtendedLifetime(whole) { Options<S>(under: top).all.map(\.tag) }
    }
}
