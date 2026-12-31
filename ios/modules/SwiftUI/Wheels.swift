import UIKit

// Pickers with wheels: UIKit's own, as Apple's SwiftUI has them.

struct DateWheels: UIViewRepresentable {
    let selection: Binding<Date>, from: Date?, to: Date?, shown: DatePickerComponents
    final class Link { var picked: ((Date) -> Void)? }
    func makeCoordinator() -> Link { Link() }
    func makeUIView(context: Context) -> UIDatePicker {
        let p = UIDatePicker(), link = context.coordinator
        p.preferredDatePickerStyle = .wheels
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
        (p.minimumDate, p.maximumDate, p.isEnabled) = (from, to, e.isEnabled)
        if p.date != selection.wrappedValue { p.setDate(selection.wrappedValue, animated: p.window != nil) }
    }
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIDatePicker, context: Context) -> CGSize? { uiView.intrinsicContentSize }
}

/// One wheel, with a row for each thing to pick.
struct RowWheel<Selection: Hashable>: UIViewRepresentable {
    let selection: Binding<Selection>, tags: [Selection]
    final class Link: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var tags: [Selection] = [], picked: ((Selection) -> Void)?
        func numberOfComponents(in v: UIPickerView) -> Int { 1 }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent: Int) -> Int { tags.count }
        func pickerView(_ v: UIPickerView, didSelectRow r: Int, inComponent: Int) { if tags.indices.contains(r) { picked?(tags[r]) } }
    }
    func makeCoordinator() -> Link { Link() }
    func makeUIView(context: Context) -> UIPickerView { let v = UIPickerView(); (v.dataSource, v.delegate) = (context.coordinator, context.coordinator); return v }
    func updateUIView(_ v: UIPickerView, context: Context) {
        let link = context.coordinator
        link.picked = { [selection] in selection.wrappedValue = $0 }
        if link.tags != tags { link.tags = tags; v.reloadAllComponents() }
        if let r = tags.firstIndex(of: selection.wrappedValue), r != v.selectedRow(inComponent: 0) { v.selectRow(r, inComponent: 0, animated: v.window != nil) }
    }
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIPickerView, context: Context) -> CGSize? { CGSize(width: proposal.width.map { min($0, 320) } ?? 320, height: 216) }
}

/// What the views of a picker are for.
enum Tags {
    @MainActor static func of<S: Hashable>(_ content: some View, _ n: Node) -> [S] {
        let top = grow(nil, content, n.env, n)
        defer { top.end() }
        var all: [S] = []
        func look(_ n: Node) {
            if let t = n as? any Told, t.toldName == "tag", let v = t.toldValues.first as? S { all.append(v); return }
            n.kids.forEach(look)
        }
        look(top)
        return all
    }
}
