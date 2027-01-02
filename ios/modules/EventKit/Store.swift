import Foundation
@_exported import CoreGraphics
import UIKit

// The phone's calendar: one that is empty at first and kept with the app, for no other app is here to share it.

struct KeptItem: Codable, Equatable {
    var id = UUID().uuidString, calendar: String?, title: String?, place: String?, notes: String?, url: URL?, zone: String?, made = Date(), changed: Date?, alarms: [KeptAlarm]?, rules: [KeptRule]?
    // Of an event
    var start: Date?, end: Date?, allDay = false, availability = 0, spot: KeptSpot?
    /// Which of the times of another one it stands for, and the times of it that are gone or stand for themselves
    var of: String?, instead: Date?, gone: [Date] = []
    // Of a reminder
    var reminder = false, begins: DateComponents?, due: DateComponents?, done: Date?, priority = 0
}
private struct Everything: Codable {
    var calendars: [KeptCalendar], items: [String: KeptItem] = [:], first: String?, firstList: String?
    static var fresh: Everything { let (c, r) = (KeptCalendar(title: "Calendar", source: "local"), KeptCalendar(title: "Reminders", source: "local", forReminders: true)); return Everything(calendars: [c, KeptCalendar(title: "Birthdays", source: "other", type: 4, ink: [0.51, 0.58, 0.68], fixed: true), r], first: c.id, firstList: r.id) }
}
private enum Kept {
    static let lock = NSRecursiveLock()
    private static var file: URL { URL(fileURLWithPath: NSHomeDirectory() + "/Library/.calendar") }
    nonisolated(unsafe) private static var held: Everything?
    static var all: Everything { get { lock.withLock { if held == nil { held = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Everything.self, from: $0) } ?? .fresh }; return held! } } set { lock.withLock { held = newValue; try? JSONEncoder().encode(newValue).write(to: file) } } }
}
extension Notification.Name { public static let EKEventStoreChanged = Notification.Name("EKEventStoreChangedNotification") }
extension EKEventStore {
    /// The same as a message that knows its type
    public struct EventStoreChanged: NotificationCenter.MainActorMessage {
        public typealias Subject = EKEventStore
        public static var name: Notification.Name { .EKEventStoreChanged }
        public init() {}
        public static func makeMessage(_ n: Notification) -> Self? { Self() }
    }
}
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<EKEventStore.EventStoreChanged> { public static var eventStoreChanged: Self { .init() } }
public typealias EKEventStoreRequestAccessCompletionHandler = (Bool, (any Error)?) -> Void
public typealias EKEventSearchCallback = (EKEvent, UnsafeMutablePointer<ObjCBool>) -> Void

open class EKCalendarItem: EKObject, @unchecked Sendable {
    var own: KeptItem
    private(set) var saved: KeptItem
    /// Apple's too holds on to the store.
    @_spi(Modules) public let store: EKEventStore
    init(_ k: KeptItem, _ s: EKEventStore, new: Bool) { (own, saved, store) = (k, k, s); super.init(); isNew = new }
    open override var hasChanges: Bool { get { isNew || own != saved } set {} }
    open override func reset() { own = saved }
    @discardableResult open override func refresh() -> Bool { guard let now = Kept.all.items[own.id] else { return false }; if own.instead == nil { took(now) }; return true }
    func took(_ k: KeptItem) { (own, saved, isNew) = (k, k, false) }
    open var calendar: EKCalendar! { get { store.calendar(withIdentifier: own.calendar ?? "") } set { own.calendar = newValue?.calendarIdentifier } }
    open var calendarItemIdentifier: String { own.of ?? own.id }
    open var calendarItemExternalIdentifier: String! { own.of ?? own.id }
    open var title: String! { get { own.title } set { own.title = newValue } }
    open var location: String? { get { own.place } set { own.place = newValue; if newValue != own.spot?.title { own.spot = nil } } }
    open var notes: String? { get { own.notes } set { own.notes = newValue } }
    open var url: URL? { get { own.url } set { own.url = newValue } }
    open var lastModifiedDate: Date? { own.changed }
    open var creationDate: Date? { isNew ? nil : own.made }
    open var timeZone: TimeZone? { get { own.zone.flatMap { TimeZone(identifier: $0) } } set { own.zone = newValue?.identifier } }
    open var hasAlarms: Bool { own.alarms?.isEmpty == false }
    open var hasRecurrenceRules: Bool { own.rules?.isEmpty == false }
    open var hasAttendees: Bool { false }
    open var hasNotes: Bool { own.notes?.isEmpty == false }
    open var attendees: [EKParticipant]? { nil }
    open var alarms: [EKAlarm]? { get { own.alarms?.map(EKAlarm.init) } set { own.alarms = newValue?.map(\.own) } }
    open func addAlarm(_ a: EKAlarm) { own.alarms = (own.alarms ?? []) + [a.own] }
    open func removeAlarm(_ a: EKAlarm) { own.alarms?.removeAll { $0 == a.own } }
    open var recurrenceRules: [EKRecurrenceRule]? { get { own.rules?.map(EKRecurrenceRule.init) } set { own.rules = newValue?.map(\.own) } }
    open func addRecurrenceRule(_ r: EKRecurrenceRule) { own.rules = [r.own] }
    open func removeRecurrenceRule(_ r: EKRecurrenceRule) { own.rules?.removeAll { $0 == r.own } }
}
open class EKEvent: EKCalendarItem, @unchecked Sendable {
    public convenience init(eventStore s: EKEventStore) { self.init(KeptItem(), s, new: true) }
    open var eventIdentifier: String! { isNew ? nil : own.of ?? own.id }
    open var isAllDay: Bool { get { own.allDay } set { own.allDay = newValue } }
    open var startDate: Date! { get { own.start } set { own.start = newValue } }
    open var endDate: Date! { get { own.end } set { own.end = newValue } }
    open var occurrenceDate: Date! { own.instead ?? own.start }
    open var isDetached: Bool { own.of != nil && own.id != own.of && Kept.all.items[own.id] != nil }
    open var structuredLocation: EKStructuredLocation? { get { own.spot.map(EKStructuredLocation.init) ?? own.place.map { EKStructuredLocation(title: $0) } } set { (own.spot, own.place) = (newValue?.own, newValue?.title) } }
    open var availability: EKEventAvailability { get { own.calendar == nil ? .notSupported : EKEventAvailability(rawValue: own.availability) ?? .busy } set { own.availability = newValue.rawValue } }
    open var status: EKEventStatus { .none }
    open var organizer: EKParticipant? { nil }
    open var birthdayContactIdentifier: String? { nil }
    open func compareStartDate(with o: EKEvent) -> ComparisonResult { (own.start ?? .distantPast).compare(o.own.start ?? .distantPast) }
}
open class EKReminder: EKCalendarItem, @unchecked Sendable {
    public convenience init(eventStore s: EKEventStore) { self.init(KeptItem(reminder: true), s, new: true) }
    open var startDateComponents: DateComponents? { get { own.begins } set { own.begins = newValue } }
    open var dueDateComponents: DateComponents? { get { own.due } set { own.due = newValue } }
    open var isCompleted: Bool { get { own.done != nil } set { own.done = newValue ? own.done ?? Date() : nil } }
    open var completionDate: Date? { get { own.done } set { own.done = newValue } }
    open var priority: Int { get { own.priority } set { own.priority = newValue } }
}
private final class Wanted: NSPredicate, @unchecked Sendable {
    let reminders: Bool, from: Date?, to: Date?, done: Bool?, calendars: Set<String>?
    init(reminders r: Bool, _ from: Date?, _ to: Date?, done: Bool? = nil, _ c: [EKCalendar]?) { (reminders, self.from, self.to, self.done, calendars) = (r, from, to, done, c.map { Set($0.map(\.calendarIdentifier)) }); super.init(value: true) }
    required init?(coder: NSCoder) { nil }
}

open class EKEventStore: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    public convenience init(sources: [EKSource]) { self.init() }
    private static let names: [String] = ["calendar", "reminders"]
    open class func authorizationStatus(for e: EKEntityType) -> EKAuthorizationStatus {
        switch _Permissions.status(names[Int(e.rawValue)]) { case .granted: .fullAccess; case .denied: .denied; default: if e == .event { switch _Permissions.status("calendar-write") { case .granted: .writeOnly; case .denied: .denied; default: .notDetermined } } else { .notDetermined } }
    }
    private var reads: Bool { Self.authorizationStatus(for: .event) == .fullAccess }
    private var writes: Bool { [.fullAccess, .writeOnly].contains(Self.authorizationStatus(for: .event)) }
    private var hasReminders: Bool { Self.authorizationStatus(for: .reminder) == .fullAccess }
    private static func answer(_ f: @escaping (Bool, (any Error)?) -> Void) -> (Bool) -> Void { { yes in DispatchQueue.global().async { f(yes, nil); if yes { DispatchQueue.main.async { NotificationCenter.default.post(name: .EKEventStoreChanged, object: nil) } } } } }
    open func requestFullAccessToEvents(completion f: @escaping (Bool, (any Error)?) -> Void) { _Permissions.ask("calendar", "Would Like Full Access to Your Calendar", reason: "NSCalendarsFullAccessUsageDescription", allow: "Allow Full Access", otherwise: true, Self.answer(f)) }
    open func requestFullAccessToEvents() async throws -> Bool { await withCheckedContinuation { c in requestFullAccessToEvents { yes, _ in c.resume(returning: yes) } } }
    open func requestWriteOnlyAccessToEvents(completion f: @escaping (Bool, (any Error)?) -> Void) { if reads { return Self.answer(f)(true) }; _Permissions.ask("calendar-write", "Allow “%@” to add events to your calendar?", reason: "NSCalendarsWriteOnlyAccessUsageDescription", otherwise: true, Self.answer(f)) }
    open func requestWriteOnlyAccessToEvents() async throws -> Bool { await withCheckedContinuation { c in requestWriteOnlyAccessToEvents { yes, _ in c.resume(returning: yes) } } }
    open func requestFullAccessToReminders(completion f: @escaping (Bool, (any Error)?) -> Void) { _Permissions.ask("reminders", "Allow “%@” to access your reminders?", reason: "NSRemindersFullAccessUsageDescription", otherwise: true, Self.answer(f)) }
    open func requestFullAccessToReminders() async throws -> Bool { await withCheckedContinuation { c in requestFullAccessToReminders { yes, _ in c.resume(returning: yes) } } }
    /// Since iOS 17 it asks nobody: an app must say which access it wants.
    open func requestAccess(to e: EKEntityType, completion f: @escaping (Bool, (any Error)?) -> Void) { let has = Self.authorizationStatus(for: e) == .fullAccess; if !has { _noted("EventKit: requestAccess(to:) asks nobody since iOS 17; requestFullAccessToEvents() or requestFullAccessToReminders() does") }; DispatchQueue.global().async { f(has, has ? nil : EKError(.eventStoreNotAuthorized)) } }
    open func requestAccess(to e: EKEntityType) async throws -> Bool { try await withCheckedThrowingContinuation { c in requestAccess(to: e) { yes, error in if let error { c.resume(throwing: error) } else { c.resume(returning: yes) } } } }

    open var eventStoreIdentifier: String { "blinkrun" }
    private lazy var known: [EKSource] = [EKSource("local", .local, "Default", self), EKSource("other", .birthdays, "Other", self)]
    open var sources: [EKSource] { reads || hasReminders ? known : [] }
    open var delegateSources: [EKSource] { [] }
    open func source(withIdentifier i: String) -> EKSource? { sources.first { $0.sourceIdentifier == i } }
    private func may(_ c: KeptCalendar) -> Bool { c.forReminders ? hasReminders : reads }
    private var calendarsSeen: [String: EKCalendar] = [:]
    private func shown(_ k: KeptCalendar) -> EKCalendar { Kept.lock.withLock { if let c = calendarsSeen[k.id] { if !c.hasChanges { c.own = k }; return c }; let c = EKCalendar(k, self); calendarsSeen[k.id] = c; return c } }
    open func calendars(for e: EKEntityType) -> [EKCalendar] { Kept.all.calendars.filter { $0.forReminders == (e == .reminder) && may($0) }.map(shown) }
    open var calendars: [EKCalendar] { calendars(for: .event) }
    /// An app that may only write knows one calendar, and not by its name.
    open var defaultCalendarForNewEvents: EKCalendar? { let all = Kept.all; guard writes, let c = all.calendars.first(where: { $0.id == all.first }) else { return nil }; return shown(c) }
    open func defaultCalendarForNewReminders() -> EKCalendar? { let all = Kept.all; guard hasReminders, let c = all.calendars.first(where: { $0.id == all.firstList }) else { return nil }; return shown(c) }
    open func calendar(withIdentifier i: String) -> EKCalendar? { Kept.all.calendars.first { $0.id == i && (may($0) || writes && !$0.forReminders) }.map(shown) }
    private var waiting: [() -> Void] = []
    /// At once, or when the app says so.
    private func now(_ commit: Bool, _ f: @escaping () -> Void) { if commit { f(); told() } else { waiting.append(f) } }
    private func told() { NotificationCenter.default.post(name: .EKEventStoreChanged, object: self) }
    open func commit() throws { let w = waiting; waiting = []; guard !w.isEmpty else { return }; w.forEach { $0() }; told() }
    open func reset() { waiting = [] }
    open func refreshSourcesIfNecessary() {}
    open func saveCalendar(_ c: EKCalendar, commit: Bool) throws {
        guard c.own.forReminders ? hasReminders : reads else { throw EKError(.eventStoreNotAuthorized) }
        guard !c.isImmutable else { throw EKError(.calendarIsImmutable) }
        guard c.own.source != nil else { throw EKError(.calendarHasNoSource) }
        now(commit) { let k = c.own; if let i = Kept.all.calendars.firstIndex(where: { $0.id == k.id }) { Kept.all.calendars[i] = k } else { Kept.all.calendars.append(k) }; (c.isNew, c.hasChanges) = (false, false); Kept.lock.withLock { self.calendarsSeen[k.id] = c } }
    }
    open func removeCalendar(_ c: EKCalendar, commit: Bool) throws { guard !c.isImmutable else { throw EKError(.calendarIsImmutable) }; let id = c.own.id; now(commit) { var all = Kept.all; all.calendars.removeAll { $0.id == id }; all.items = all.items.filter { $0.value.calendar != id }; if all.first == id { all.first = all.calendars.first { !$0.forReminders && !$0.fixed }?.id }; if all.firstList == id { all.firstList = all.calendars.first { $0.forReminders }?.id }; Kept.all = all } }

    // MARK: Events

    open func save(_ e: EKEvent, span: EKSpan) throws { try save(e, span: span, commit: true) }
    open func save(_ e: EKEvent, span: EKSpan, commit: Bool) throws {
        guard e.own.calendar != nil, let c = e.calendar else { throw EKError(.noCalendar) }
        guard writes else { throw EKError(.eventStoreNotAuthorized) }
        guard c.allowsContentModifications else { throw EKError(.calendarReadOnly) }
        guard !c.own.forReminders else { throw EKError(.calendarDoesNotAllowEvents) }
        guard var start = e.own.start else { throw EKError(.noStartDate) }
        guard var end = e.own.end else { throw EKError(.noEndDate) }
        if e.own.allDay { let c = Calendar.current; start = c.startOfDay(for: start); end = (c.date(byAdding: .day, value: 1, to: c.startOfDay(for: end)) ?? end).addingTimeInterval(-1) }
        guard start <= end else { throw EKError(.datesInverted) }
        (e.own.start, e.own.end, e.own.changed) = (start, end, Date())
        now(commit) {
            var all = Kept.all, k = e.own
            if let whole = k.of, let when = k.instead, var series = all.items[whole] {
                if span == .thisEvent {
                    // It stands for itself from now on.
                    if !series.gone.contains(when) { series.gone.append(when) }
                    all.items[whole] = series
                    if k.id == whole { k.id = UUID().uuidString }
                    k.rules = nil
                } else if when <= series.start ?? when {
                    (k.id, k.of, k.instead, k.gone) = (whole, nil, nil, series.gone)
                } else {
                    // The times before it stay as they were, and another series begins with it.
                    series.rules = series.rules?.map { var r = $0; (r.until, r.count) = (when.addingTimeInterval(-1), 0); return r }
                    all.items[whole] = series
                    (k.id, k.of, k.instead, k.gone) = (UUID().uuidString, nil, nil, [])
                }
            }
            all.items[k.id] = k
            Kept.all = all
            e.took(k)
        }
    }
    open func remove(_ e: EKEvent, span: EKSpan) throws { try remove(e, span: span, commit: true) }
    open func remove(_ e: EKEvent, span: EKSpan, commit: Bool) throws {
        guard writes else { throw EKError(.eventStoreNotAuthorized) }
        let k = e.own
        now(commit) {
            var all = Kept.all
            if let whole = k.of, let when = k.instead, var series = all.items[whole], span == .thisEvent || when > series.start ?? when {
                if span == .thisEvent { if !series.gone.contains(when) { series.gone.append(when) } } else { series.rules = series.rules?.map { var r = $0; (r.until, r.count) = (when.addingTimeInterval(-1), 0); return r } }
                all.items[whole] = series
                if k.id != whole { all.items[k.id] = nil }
            } else {
                all.items[k.of ?? k.id] = nil
                all.items = all.items.filter { $0.value.of != k.of ?? k.id }
            }
            Kept.all = all
        }
    }
    /// The next one of a series, as it stands; or the event itself.
    private func event(_ k: KeptItem) -> EKEvent { var k = k; if k.rules?.isEmpty == false { (k.of, k.instead) = (k.id, k.start) }; return EKEvent(k, self, new: false) }
    open func event(withIdentifier i: String) -> EKEvent? { guard reads, let k = Kept.all.items[i], !k.reminder else { return nil }; return event(k) }
    open func calendarItem(withIdentifier i: String) -> EKCalendarItem? { guard let k = Kept.all.items[i] else { return nil }; return k.reminder ? hasReminders ? EKReminder(k, self, new: false) : nil : reads ? event(k) : nil }
    open func calendarItems(withExternalIdentifier i: String) -> [EKCalendarItem] { calendarItem(withIdentifier: i).map { [$0] } ?? [] }
    open func predicateForEvents(withStart a: Date, end b: Date, calendars c: [EKCalendar]?) -> NSPredicate { Wanted(reminders: false, a, min(b, a.addingTimeInterval(4 * 366 * 86400)), c) }
    open func events(matching p: NSPredicate) -> [EKEvent] {
        guard reads else { return [] }
        guard let w = p as? Wanted, !w.reminders, let from = w.from, let to = w.to else { unready("events by a predicate that isn't the store's own") }
        return Kept.all.items.values.filter { !$0.reminder && w.calendars?.contains($0.calendar ?? "") != false }.flatMap { k -> [EKEvent] in
            guard let start = k.start, let end = k.end else { return [] }
            guard let rule = k.rules?.first else { return start < to && end > from || start == end && start >= from && start < to ? [EKEvent(k, self, new: false)] : [] }
            let long = end.timeIntervalSince(start)
            return rule.times(from: start, before: to).filter { $0.addingTimeInterval(long) > from && !k.gone.contains($0) }.map { d in var one = k; (one.of, one.instead, one.start, one.end) = (k.id, d, d, d.addingTimeInterval(long)); return EKEvent(one, self, new: false) }
        }.sorted { ($0.own.start!, $0.own.title ?? "") < ($1.own.start!, $1.own.title ?? "") }
    }
    open func enumerateEvents(matching p: NSPredicate, using f: (EKEvent, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for e in events(matching: p) { f(e, &stop); if stop.boolValue { return } } }

    // MARK: Reminders

    open func save(_ r: EKReminder, commit: Bool) throws {
        guard r.own.calendar != nil, let c = r.calendar else { throw EKError(.noCalendar) }
        guard hasReminders else { throw EKError(.eventStoreNotAuthorized) }
        guard c.own.forReminders else { throw EKError(.calendarDoesNotAllowReminders) }
        guard (0...9).contains(r.own.priority) else { throw EKError(.priorityIsInvalid) }
        guard !r.hasRecurrenceRules || r.own.due != nil else { throw EKError(.recurringReminderRequiresDueDate) }
        r.own.changed = Date()
        now(commit) { Kept.all.items[r.own.id] = r.own; r.took(r.own) }
    }
    open func remove(_ r: EKReminder, commit: Bool) throws { guard hasReminders else { throw EKError(.eventStoreNotAuthorized) }; let id = r.own.id; now(commit) { Kept.all.items[id] = nil } }
    open func predicateForReminders(in c: [EKCalendar]?) -> NSPredicate { Wanted(reminders: true, nil, nil, c) }
    open func predicateForIncompleteReminders(withDueDateStarting a: Date?, ending b: Date?, calendars c: [EKCalendar]?) -> NSPredicate { Wanted(reminders: true, a, b, done: false, c) }
    open func predicateForCompletedReminders(withCompletionDateStarting a: Date?, ending b: Date?, calendars c: [EKCalendar]?) -> NSPredicate { Wanted(reminders: true, a, b, done: true, c) }
    @discardableResult open func fetchReminders(matching p: NSPredicate, completion f: @escaping ([EKReminder]?) -> Void) -> Any {
        guard let w = p as? Wanted, w.reminders else { unready("reminders by a predicate that isn't the store's own") }
        let all = !hasReminders ? nil : Kept.all.items.values.filter { k in
            guard k.reminder, w.calendars?.contains(k.calendar ?? "") != false, w.done == nil || w.done == (k.done != nil) else { return false }
            guard w.from != nil || w.to != nil else { return true }
            guard let d = w.done == true ? k.done : k.due.flatMap({ Calendar.current.date(from: $0) }) else { return false }
            return w.from.map { d >= $0 } != false && w.to.map { d <= $0 } != false
        }.sorted { ($0.made, $0.id) < ($1.made, $1.id) }.map { EKReminder($0, self, new: false) }
        DispatchQueue.global().async { f(all) }
        return NSNumber(value: 1)
    }
    open func cancelFetchRequest(_ i: Any) {}
}
