@_spi(Modules) import Foundation
@_spi(Modules) @_exported import EventKit
import SwiftUI
@_exported import UIKit

// The system's own screens for an event. They do what Apple's do for the app that shows them; how they look is ours.

@_foreign public enum EKEventEditViewAction: Int, Sendable { case canceled, saved, deleted; public static var cancelled: Self { .canceled } }
@_foreign public enum EKEventViewAction: Int, Sendable { case done, responded, deleted }
@_foreign public enum EKCalendarChooserSelectionStyle: Int, Sendable { case single, multiple }
@_foreign public enum EKCalendarChooserDisplayStyle: Int, Sendable { case allCalendars, writableCalendarsOnly }
@MainActor @preconcurrency public protocol EKEventEditViewDelegate: NSObjectProtocol { func eventEditViewController(_ c: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction); func eventEditViewControllerDefaultCalendar(forNewEvents c: EKEventEditViewController) -> EKCalendar }
extension EKEventEditViewDelegate { public func eventEditViewControllerDefaultCalendar(forNewEvents c: EKEventEditViewController) -> EKCalendar { c.eventStore.defaultCalendarForNewEvents ?? EKCalendar(for: .event, eventStore: c.eventStore) } }
@MainActor @preconcurrency public protocol EKEventViewDelegate: NSObjectProtocol { func eventViewController(_ c: EKEventViewController, didCompleteWith action: EKEventViewAction) }
@objc @MainActor public protocol EKCalendarChooserDelegate: NSObjectProtocol { @objc optional func calendarChooserSelectionDidChange(_ c: EKCalendarChooser); @objc optional func calendarChooserDidFinish(_ c: EKCalendarChooser); @objc optional func calendarChooserDidCancel(_ c: EKCalendarChooser) }

private struct Edited: View {
    let event: EKEvent, store: EKEventStore, isNew: Bool, end: (EKEventEditViewAction) -> Void
    @State private var title: String
    @State private var place: String
    @State private var notes: String
    @State private var link: String
    @State private var allDay: Bool
    @State private var from: Date
    @State private var to: Date
    @State private var calendar: String
    init(_ e: EKEvent, _ s: EKEventStore, _ c: EKCalendar, _ end: @escaping (EKEventEditViewAction) -> Void) {
        (event, store, isNew, self.end) = (e, s, e.isNew, end)
        let hour = Calendar.current.nextDate(after: Date(), matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? Date()
        (_title, _place, _notes, _link) = (State(initialValue: e.title ?? ""), State(initialValue: e.location ?? ""), State(initialValue: e.notes ?? ""), State(initialValue: e.url?.absoluteString ?? ""))
        (_allDay, _from, _to, _calendar) = (State(initialValue: e.isAllDay), State(initialValue: e.startDate ?? hour), State(initialValue: e.endDate ?? (e.startDate ?? hour).addingTimeInterval(3600)), State(initialValue: (e.calendar ?? c).calendarIdentifier))
    }
    private var changed: Bool { title != event.title ?? "" || place != event.location ?? "" || notes != event.notes ?? "" || allDay != event.isAllDay || from != event.startDate || to != event.endDate }
    private func save() {
        (event.title, event.location, event.notes, event.url, event.isAllDay, event.startDate, event.endDate) = (title.isEmpty ? String(system: "New Event") : title, place.isEmpty ? nil : place, notes.isEmpty ? nil : notes, URL(string: link), allDay, from, max(from, to))
        event.calendar = store.calendar(withIdentifier: calendar)
        do { try store.save(event, span: .thisEvent); end(.saved) } catch { _noted("EventKitUI: the event isn't saved: \(error.localizedDescription)") }
    }
    var body: some View {
        NavigationStack {
            Form {
                Section { TextField(String(system: "Title"), text: $title); TextField(String(system: "Location or Video Call"), text: $place) }
                Section {
                    Toggle(String(system: "All-day"), isOn: $allDay)
                    DatePicker(String(system: "Starts"), selection: $from, displayedComponents: allDay ? .date : [.date, .hourAndMinute])
                    DatePicker(String(system: "Ends"), selection: $to, displayedComponents: allDay ? .date : [.date, .hourAndMinute])
                }
                Section { Picker(String(system: "Calendar"), selection: $calendar) { ForEach(store.calendars(for: .event).filter(\.allowsContentModifications), id: \.calendarIdentifier) { Text($0.title).tag($0.calendarIdentifier) } } }
                Section { TextField("URL", text: $link).textInputAutocapitalization(.never); TextField(String(system: "Notes"), text: $notes, axis: .vertical).lineLimit(4...) }
                if !isNew { Section { Button(String(system: "Delete Event"), role: .destructive) { try? store.remove(event, span: .thisEvent); end(.deleted) }.frame(maxWidth: .infinity) } }
            }
            .onChange(of: from) { old, new in to = new.addingTimeInterval(max(0, to.timeIntervalSince(old))) }
            .navigationTitle(isNew ? String(system: "New Event") : String(system: "Edit Event")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(String(system: "Cancel")) { event.rollback(); end(.canceled) } }; ToolbarItem(placement: .confirmationAction) { Button(isNew ? String(system: "Add") : String(system: "Done"), action: save).disabled(isNew ? title.isEmpty && place.isEmpty : !changed) } }
        }
    }
}
@MainActor @preconcurrency open class EKEventEditViewController: UINavigationController {
    open weak var editViewDelegate: (any EKEventEditViewDelegate)?
    open var eventStore: EKEventStore! = EKEventStore(), event: EKEvent?
    public init() { super.init(rootViewController: UIViewController()); isNavigationBarHidden = true }
    public override init(nibName: String?, bundle: Bundle?) { super.init(nibName: nibName, bundle: bundle); viewControllers = [UIViewController()]; isNavigationBarHidden = true }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    private func finish(_ a: EKEventEditViewAction) { if let editViewDelegate { editViewDelegate.eventEditViewController(self, didCompleteWith: a) } else { dismiss(animated: true) } }
    open func cancelEditing() { finish(.canceled) }
    open override func viewDidLoad() {
        super.viewDidLoad()
        let e = event ?? EKEvent(eventStore: eventStore)
        event = e
        let c = editViewDelegate?.eventEditViewControllerDefaultCalendar(forNewEvents: self) ?? eventStore.defaultCalendarForNewEvents ?? EKCalendar(for: .event, eventStore: eventStore)
        viewControllers = [UIHostingController(rootView: Edited(e, eventStore, c) { [weak self] in self?.finish($0) })]
    }
}
private struct Shown: View {
    let event: EKEvent
    private func when(_ d: Date?) -> String { guard let d else { return "" }; return event.isAllDay ? d.formatted(date: .complete, time: .omitted) : d.formatted(date: .complete, time: .shortened) }
    var body: some View {
        List {
            Section { VStack(alignment: .leading, spacing: 4) { Text(event.title ?? "").font(.title2.bold()); if let l = event.location { Text(l).foregroundStyle(.secondary) }; Text("from \(when(event.startDate))"); Text("to \(when(event.endDate))") } }
            if let c = event.calendar { LabeledContent(String(system: "Calendar"), value: c.title) }
            if let n = event.notes { Section(String(system: "Notes")) { Text(n) } }
            if let u = event.url { Section("URL") { Link(u.absoluteString, destination: u) } }
        }
    }
}
@MainActor @preconcurrency open class EKEventViewController: UIViewController {
    open weak var delegate: (any EKEventViewDelegate)?
    open var event: EKEvent!, allowsEditing = false, allowsCalendarPreview = false
    open override func viewDidLoad() {
        super.viewDidLoad()
        title = String(system: "Event Details")
        let c = UIHostingController(rootView: Shown(event: event))
        addChild(c); c.view.frame = view.bounds; c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(c.view); c.didMove(toParent: self)
        if allowsEditing, event.calendar?.allowsContentModifications == true { navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .edit, primaryAction: UIAction { [weak self] _ in self?.edit() }) }
    }
    private final class Ear: NSObject, EKEventEditViewDelegate { let f: (EKEventEditViewAction) -> Void; init(_ f: @escaping (EKEventEditViewAction) -> Void) { self.f = f }; func eventEditViewController(_ c: EKEventEditViewController, didCompleteWith a: EKEventEditViewAction) { c.dismiss(animated: true) { self.f(a) } } }
    private var ear: Ear?
    private func edit() {
        let c = EKEventEditViewController()
        ear = Ear { [weak self] a in guard let self else { return }; if a == .deleted { self.delegate?.eventViewController(self, didCompleteWith: .deleted) } else { (self.children.first as? UIHostingController<Shown>)?.rootView = Shown(event: self.event) } }
        (c.eventStore, c.event, c.editViewDelegate) = (event.store, event, ear)
        present(c, animated: true)
    }
}
@Observable @MainActor private final class Choice { var all: Set<EKCalendar> = [] }
private struct Chooser: View {
    let store: EKEventStore, kind: EKEntityType, one: Bool, only: Bool, choice: Choice, changed: () -> Void
    private func toggle(_ c: EKCalendar) { if one { choice.all = [c] } else if choice.all.remove(c) == nil { choice.all.insert(c) }; changed() }
    var body: some View {
        List {
            ForEach(store.sources, id: \.sourceIdentifier) { s in
                let all = s.calendars(for: kind).filter { !only || $0.allowsContentModifications }.sorted { $0.title < $1.title }
                if !all.isEmpty { Section(s.title) { ForEach(all, id: \.calendarIdentifier) { c in Button { toggle(c) } label: { HStack { Image(systemName: choice.all.contains(c) ? "checkmark.circle.fill" : "circle").foregroundStyle(Color(cgColor: c.cgColor)); Text(c.title).foregroundStyle(Color.primary) } }.accessibilityAddTraits(choice.all.contains(c) ? .isSelected : []) } } }
            }
        }
    }
}
@MainActor @preconcurrency open class EKCalendarChooser: UIViewController {
    public let selectionStyle: EKCalendarChooserSelectionStyle
    private let displayStyle: EKCalendarChooserDisplayStyle, kind: EKEntityType, store: EKEventStore, choice = Choice()
    open weak var delegate: (any EKCalendarChooserDelegate)?
    open var showsDoneButton = false { didSet { buttons() } }
    open var showsCancelButton = false { didSet { buttons() } }
    open var selectedCalendars: Set<EKCalendar> { get { choice.all } set { choice.all = newValue } }
    public convenience init(selectionStyle: EKCalendarChooserSelectionStyle, displayStyle: EKCalendarChooserDisplayStyle, eventStore: EKEventStore) { self.init(selectionStyle: selectionStyle, displayStyle: displayStyle, entityType: .event, eventStore: eventStore) }
    public init(selectionStyle: EKCalendarChooserSelectionStyle, displayStyle: EKCalendarChooserDisplayStyle, entityType: EKEntityType, eventStore: EKEventStore) { (self.selectionStyle, self.displayStyle, kind, store) = (selectionStyle, displayStyle, entityType, eventStore); super.init(nibName: nil, bundle: nil); title = String(system: "Calendars") }
    public required init?(coder: NSCoder) { unready("a chooser of calendars out of a nib") }
    private func buttons() {
        navigationItem.leftBarButtonItem = showsCancelButton ? UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in guard let self else { return }; self.delegate?.calendarChooserDidCancel?(self) }) : nil
        navigationItem.rightBarButtonItem = showsDoneButton ? UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in guard let self else { return }; self.delegate?.calendarChooserDidFinish?(self) }) : nil
    }
    open override func viewDidLoad() {
        super.viewDidLoad()
        let c = UIHostingController(rootView: Chooser(store: store, kind: kind, one: selectionStyle == .single, only: displayStyle == .writableCalendarsOnly, choice: choice) { [weak self] in guard let self else { return }; self.delegate?.calendarChooserSelectionDidChange?(self) })
        addChild(c); c.view.frame = view.bounds; c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(c.view); c.didMove(toParent: self)
    }
}
