@_exported import Foundation
@_exported import CoreGraphics
@_exported import CoreLocation
import UIKit

// What stands in a calendar and in a list of reminders.

public let EKErrorDomain = "EKErrorDomain"
public struct EKError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("EKErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = EKError; case eventNotMutable, noCalendar, noStartDate, noEndDate, datesInverted, internalFailure, calendarReadOnly, durationGreaterThanRecurrence, alarmGreaterThanRecurrence, startDateTooFarInFuture, startDateCollidesWithOtherOccurrence, objectBelongsToDifferentStore, invitesCannotBeMoved, invalidSpan, calendarHasNoSource, calendarSourceCannotBeModified, calendarIsImmutable, sourceDoesNotAllowCalendarAddDelete, recurringReminderRequiresDueDate, structuredLocationsNotSupported, reminderLocationsNotSupported, alarmProximityNotSupported, calendarDoesNotAllowEvents, calendarDoesNotAllowReminders, sourceDoesNotAllowReminders, sourceDoesNotAllowEvents, priorityIsInvalid, invalidEntityType, procedureAlarmsNotMutable, eventStoreNotAuthorized, osNotSupported, invalidInviteReplyCalendar, notificationsCollectionFlagNotSet, sourceMismatch, notificationCollectionMismatch, notificationSavedWithoutCollection, reminderAlarmContainsEmailOrUrl }
    public init(_ c: Code, userInfo: [String: Any] = [:]) { self.init(_nsError: NSError(domain: Self.errorDomain, code: Int(c.rawValue), userInfo: Self.info(c).merging(userInfo) { $1 })) }
    public static var errorDomain: String { EKErrorDomain }
    public static let eventNotMutable = Code.eventNotMutable, noCalendar = Code.noCalendar, noStartDate = Code.noStartDate, noEndDate = Code.noEndDate, datesInverted = Code.datesInverted, internalFailure = Code.internalFailure, calendarReadOnly = Code.calendarReadOnly, durationGreaterThanRecurrence = Code.durationGreaterThanRecurrence, alarmGreaterThanRecurrence = Code.alarmGreaterThanRecurrence, startDateTooFarInFuture = Code.startDateTooFarInFuture, startDateCollidesWithOtherOccurrence = Code.startDateCollidesWithOtherOccurrence, objectBelongsToDifferentStore = Code.objectBelongsToDifferentStore, invitesCannotBeMoved = Code.invitesCannotBeMoved, invalidSpan = Code.invalidSpan, calendarHasNoSource = Code.calendarHasNoSource, calendarSourceCannotBeModified = Code.calendarSourceCannotBeModified, calendarIsImmutable = Code.calendarIsImmutable, sourceDoesNotAllowCalendarAddDelete = Code.sourceDoesNotAllowCalendarAddDelete, recurringReminderRequiresDueDate = Code.recurringReminderRequiresDueDate, structuredLocationsNotSupported = Code.structuredLocationsNotSupported, reminderLocationsNotSupported = Code.reminderLocationsNotSupported, alarmProximityNotSupported = Code.alarmProximityNotSupported, calendarDoesNotAllowEvents = Code.calendarDoesNotAllowEvents, calendarDoesNotAllowReminders = Code.calendarDoesNotAllowReminders, sourceDoesNotAllowReminders = Code.sourceDoesNotAllowReminders, sourceDoesNotAllowEvents = Code.sourceDoesNotAllowEvents, priorityIsInvalid = Code.priorityIsInvalid, invalidEntityType = Code.invalidEntityType, procedureAlarmsNotMutable = Code.procedureAlarmsNotMutable, eventStoreNotAuthorized = Code.eventStoreNotAuthorized, osNotSupported = Code.osNotSupported, invalidInviteReplyCalendar = Code.invalidInviteReplyCalendar, notificationsCollectionFlagNotSet = Code.notificationsCollectionFlagNotSet, sourceMismatch = Code.sourceMismatch, notificationCollectionMismatch = Code.notificationCollectionMismatch, notificationSavedWithoutCollection = Code.notificationSavedWithoutCollection, reminderAlarmContainsEmailOrUrl = Code.reminderAlarmContainsEmailOrUrl
    private static func info(_ code: Code) -> [String: Any] { [NSLocalizedDescriptionKey: words(code)] }
    private static func words(_ code: Code) -> String {
        switch code {
        case .eventNotMutable: "That event does not allow changes."
        case .noCalendar: "No calendar has been set."
        case .noStartDate: "No start date has been set."
        case .noEndDate: "No end date has been set."
        case .datesInverted: "The start date must be before the end date."
        case .calendarReadOnly, .calendarIsImmutable: "That calendar may not be modified."
        case .objectBelongsToDifferentStore: "That object belongs to a different event store."
        case .calendarHasNoSource: "That calendar has no account."
        case .calendarDoesNotAllowEvents: "That calendar does not allow events to be added to it."
        case .calendarDoesNotAllowReminders: "That calendar does not allow reminders to be added to it."
        case .priorityIsInvalid: "The priority must be between 0 and 9."
        case .recurringReminderRequiresDueDate: "A repeating reminder must have a due date."
        case .eventStoreNotAuthorized: "Access to this event store is unauthorized."
        default: "An internal error occurred."
        }
    }
}
@_foreign public enum EKEntityType: UInt, Sendable { case event, reminder }
@_foreign public struct EKEntityMask: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let event = Self(rawValue: 1), reminder = Self(rawValue: 2) }
@_foreign public enum EKAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, fullAccess, writeOnly; public static var authorized: Self { .fullAccess } }
@_foreign public enum EKSpan: Int, Sendable { case thisEvent, futureEvents }
@_foreign public enum EKSourceType: Int, Sendable { case local, exchange, calDAV, mobileMe, subscribed, birthdays }
@_foreign public enum EKCalendarType: Int, Sendable { case local, calDAV, exchange, subscription, birthday }
@_foreign public enum EKEventAvailability: Int, Sendable { case notSupported = -1, busy, free, tentative, unavailable }
@_foreign public enum EKEventStatus: Int, Sendable { case none, confirmed, tentative, canceled }
@_foreign public enum EKRecurrenceFrequency: Int, Sendable { case daily, weekly, monthly, yearly }
@_foreign public enum EKWeekday: Int, Sendable { case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday }
@_foreign public enum EKReminderPriority: UInt, Sendable { case none = 0, high = 1, medium = 5, low = 9 }
@_foreign public enum EKAlarmProximity: Int, Sendable { case none, enter, leave }
@_foreign public enum EKAlarmType: Int, Sendable { case display, audio, procedure, email }
@_foreign public enum EKParticipantRole: Int, Sendable { case unknown, required, optional, chair, nonParticipant }
@_foreign public enum EKParticipantStatus: Int, Sendable { case unknown, pending, accepted, declined, tentative, delegated, completed, inProcess }
@_foreign public enum EKParticipantType: Int, Sendable { case unknown, person, room, resource, group }
@_foreign public struct EKCalendarEventAvailabilityMask: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let busy = Self(rawValue: 1), free = Self(rawValue: 2), tentative = Self(rawValue: 4), unavailable = Self(rawValue: 8) }

/// What was saved of a thing is in `own`; what the app holds is a copy of it until it saves.
open class EKObject: NSObject, @unchecked Sendable {
    open internal(set) var isNew = true, hasChanges = true
    open func reset() {}
    open func rollback() { reset() }
    @discardableResult open func refresh() -> Bool { false }
}
public final class EKSource: EKObject, @unchecked Sendable {
    public let sourceIdentifier: String, sourceType: EKSourceType, title: String
    unowned let store: EKEventStore
    init(_ id: String, _ t: EKSourceType, _ title: String, _ s: EKEventStore) { (sourceIdentifier, sourceType, self.title, store) = (id, t, title, s); super.init(); (isNew, hasChanges) = (false, false) }
    public var isDelegate: Bool { false }
    public func calendars(for e: EKEntityType) -> Set<EKCalendar> { Set(store.calendars(for: e).filter { $0.source === self }) }
}
struct KeptCalendar: Codable, Equatable { var id = UUID().uuidString, title = "", source: String? = nil, type = 0, ink: [Double] = [0x1B, 0xAD, 0xF8].map { $0 / 255 }, forReminders = false, fixed = false }
public final class EKCalendar: EKObject, @unchecked Sendable {
    var own: KeptCalendar
    unowned let store: EKEventStore
    public init(for e: EKEntityType, eventStore: EKEventStore) { (own, store) = (KeptCalendar(forReminders: e == .reminder), eventStore) }
    public convenience init(forEntityType e: EKEntityType, eventStore: EKEventStore) { self.init(for: e, eventStore: eventStore) }
    init(_ k: KeptCalendar, _ s: EKEventStore) { (own, store) = (k, s); super.init(); (isNew, hasChanges) = (false, false) }
    public var source: EKSource! { get { store.sources.first { $0.sourceIdentifier == own.source } } set { own.source = newValue?.sourceIdentifier } }
    public var title: String { get { own.title } set { own.title = newValue } }
    public var calendarIdentifier: String { own.id }
    public var type: EKCalendarType { EKCalendarType(rawValue: own.type) ?? .local }
    public var cgColor: CGColor! { get { CGColor(red: own.ink[0], green: own.ink[1], blue: own.ink[2], alpha: 1) } set { if let c = newValue.map({ UIColor(cgColor: $0) }) { var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0)); if c.getRed(&r, green: &g, blue: &b, alpha: &a) { own.ink = [r, g, b] } } } }
    public var allowsContentModifications: Bool { !own.fixed }
    public var isSubscribed: Bool { type == .subscription }
    public var isImmutable: Bool { own.fixed }
    public var allowedEntityTypes: EKEntityMask { own.forReminders ? .reminder : .event }
    public var supportedEventAvailabilities: EKCalendarEventAvailabilityMask { [.busy, .free] }
    public override func isEqual(_ o: Any?) -> Bool { (o as? EKCalendar)?.own.id == own.id }
    public override var hash: Int { own.id.hashValue }
}
public final class EKParticipant: EKObject, @unchecked Sendable { public let url = URL(string: "mailto:")!, name: String? = nil, participantStatus = EKParticipantStatus.unknown, participantRole = EKParticipantRole.unknown, participantType = EKParticipantType.unknown, isCurrentUser = false
    /// Whom of the address book it is
    public var contactPredicate: NSPredicate { NSPredicate(format: "emailAddresses.value CONTAINS %@", url.absoluteString.replacingOccurrences(of: "mailto:", with: "")) }
}
@_foreign public enum EKParticipantScheduleStatus: Int, Sendable { case none, pending, sent, delivered, recipientNotRecognized, noPrivileges, deliveryFailed, cannotDeliver, recipientNotAllowed }

struct KeptSpot: Codable, Equatable { var title: String?, at: [Double]?, radius = 0.0 }
public final class EKStructuredLocation: EKObject, NSCopying, @unchecked Sendable {
    var own: KeptSpot
    init(_ k: KeptSpot) { own = k }
    public convenience init(title: String) { self.init(KeptSpot(title: title)) }
    public var title: String? { get { own.title } set { own.title = newValue } }
    public var geoLocation: CLLocation? { get { own.at.map { CLLocation(latitude: $0[0], longitude: $0[1]) } } set { own.at = newValue.map { [$0.coordinate.latitude, $0.coordinate.longitude] } } }
    public var radius: Double { get { own.radius } set { own.radius = newValue } }
    public func copy(with: NSZone? = nil) -> Any { EKStructuredLocation(own) }
}
struct KeptAlarm: Codable, Equatable { var date: Date?, offset = 0.0, spot: KeptSpot?, nearness = 0 }
public final class EKAlarm: EKObject, NSCopying, @unchecked Sendable {
    var own: KeptAlarm
    init(_ k: KeptAlarm) { own = k }
    public convenience init(absoluteDate: Date) { self.init(KeptAlarm(date: absoluteDate)) }
    public convenience init(relativeOffset: TimeInterval) { self.init(KeptAlarm(offset: relativeOffset)) }
    public var relativeOffset: TimeInterval { get { own.offset } set { (own.offset, own.date) = (newValue, nil) } }
    public var absoluteDate: Date? { get { own.date } set { (own.date, own.offset) = (newValue, 0) } }
    public var structuredLocation: EKStructuredLocation? { get { own.spot.map(EKStructuredLocation.init) } set { own.spot = newValue?.own } }
    public var proximity: EKAlarmProximity { get { EKAlarmProximity(rawValue: own.nearness) ?? .none } set { own.nearness = newValue.rawValue } }
    public var type: EKAlarmType { .display }
    public func copy(with: NSZone? = nil) -> Any { EKAlarm(own) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? EKAlarm)?.own == own }
    public override var hash: Int { own.offset.hashValue }
}

// MARK: Again and again

public final class EKRecurrenceDayOfWeek: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(dayOfTheWeek.rawValue, forKey: "day"); c.encode(weekNumber, forKey: "week") }
    public convenience init?(coder c: NSCoder) { guard let d = EKWeekday(rawValue: c.decodeInteger(forKey: "day")) else { return nil }; self.init(dayOfTheWeek: d, weekNumber: c.decodeInteger(forKey: "week")) }
    public let dayOfTheWeek: EKWeekday, weekNumber: Int
    public init(dayOfTheWeek: EKWeekday, weekNumber: Int) { (self.dayOfTheWeek, self.weekNumber) = (dayOfTheWeek, weekNumber) }
    public convenience init(_ d: EKWeekday) { self.init(dayOfTheWeek: d, weekNumber: 0) }
    public convenience init(_ d: EKWeekday, weekNumber: Int) { self.init(dayOfTheWeek: d, weekNumber: weekNumber) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public override func isEqual(_ o: Any?) -> Bool { (o as? EKRecurrenceDayOfWeek).map { $0.dayOfTheWeek == dayOfTheWeek && $0.weekNumber == weekNumber } ?? false }
    public override var hash: Int { dayOfTheWeek.rawValue * 100 + weekNumber }
}
public final class EKRecurrenceEnd: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(endDate as NSDate?, forKey: "date"); c.encode(occurrenceCount, forKey: "count") }
    public init?(coder c: NSCoder) { (endDate, occurrenceCount) = (c.decodeObject(of: NSDate.self, forKey: "date") as Date?, c.decodeInteger(forKey: "count")) }
    public convenience init(endDate: Date) { self.init(end: endDate) }
    public let endDate: Date?, occurrenceCount: Int
    public init(end: Date) { (endDate, occurrenceCount) = (end, 0) }
    public init(occurrenceCount: Int) { (endDate, self.occurrenceCount) = (nil, occurrenceCount) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public override func isEqual(_ o: Any?) -> Bool { (o as? EKRecurrenceEnd).map { $0.endDate == endDate && $0.occurrenceCount == occurrenceCount } ?? false }
    public override var hash: Int { occurrenceCount }
}
struct KeptRule: Codable, Equatable { var often = 0, step = 1, days: [[Int]]?, monthDays: [Int]?, yearMonths: [Int]?, yearWeeks: [Int]?, yearDays: [Int]?, places: [Int]?, until: Date?, count = 0 }
public final class EKRecurrenceRule: EKObject, NSCopying, @unchecked Sendable {
    var own: KeptRule
    init(_ k: KeptRule) { own = k }
    public convenience init(recurrenceWithFrequency f: EKRecurrenceFrequency, interval: Int, end: EKRecurrenceEnd?) { self.init(recurrenceWith: f, interval: interval, end: end) }
    public convenience init(recurrenceWithFrequency f: EKRecurrenceFrequency, interval: Int, daysOfTheWeek a: [EKRecurrenceDayOfWeek]?, daysOfTheMonth b: [NSNumber]?, monthsOfTheYear c: [NSNumber]?, weeksOfTheYear d: [NSNumber]?, daysOfTheYear e: [NSNumber]?, setPositions g: [NSNumber]?, end: EKRecurrenceEnd?) { self.init(recurrenceWith: f, interval: interval, daysOfTheWeek: a, daysOfTheMonth: b, monthsOfTheYear: c, weeksOfTheYear: d, daysOfTheYear: e, setPositions: g, end: end) }
    public convenience init(recurrenceWith f: EKRecurrenceFrequency, interval: Int, end: EKRecurrenceEnd?) { self.init(recurrenceWith: f, interval: interval, daysOfTheWeek: nil, daysOfTheMonth: nil, monthsOfTheYear: nil, weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: nil, end: end) }
    public convenience init(recurrenceWith f: EKRecurrenceFrequency, interval: Int, daysOfTheWeek: [EKRecurrenceDayOfWeek]?, daysOfTheMonth: [NSNumber]?, monthsOfTheYear: [NSNumber]?, weeksOfTheYear: [NSNumber]?, daysOfTheYear: [NSNumber]?, setPositions: [NSNumber]?, end: EKRecurrenceEnd?) {
        self.init(KeptRule(often: f.rawValue, step: max(1, interval), days: daysOfTheWeek?.map { [$0.dayOfTheWeek.rawValue, $0.weekNumber] }, monthDays: daysOfTheMonth?.map(\.intValue), yearMonths: monthsOfTheYear?.map(\.intValue), yearWeeks: weeksOfTheYear?.map(\.intValue), yearDays: daysOfTheYear?.map(\.intValue), places: setPositions?.map(\.intValue), until: end?.endDate, count: end?.occurrenceCount ?? 0))
    }
    public var calendarIdentifier: String { "gregorian" }
    public var frequency: EKRecurrenceFrequency { EKRecurrenceFrequency(rawValue: own.often) ?? .daily }
    public var interval: Int { own.step }
    public var firstDayOfTheWeek: Int { 0 }
    public var recurrenceEnd: EKRecurrenceEnd? { get { own.until.map { EKRecurrenceEnd(end: $0) } ?? (own.count > 0 ? EKRecurrenceEnd(occurrenceCount: own.count) : nil) } set { (own.until, own.count) = (newValue?.endDate, newValue?.occurrenceCount ?? 0) } }
    public var daysOfTheWeek: [EKRecurrenceDayOfWeek]? { own.days?.map { EKRecurrenceDayOfWeek(dayOfTheWeek: EKWeekday(rawValue: $0[0]) ?? .sunday, weekNumber: $0[1]) } }
    public var daysOfTheMonth: [NSNumber]? { own.monthDays?.map { $0 as NSNumber } }
    public var monthsOfTheYear: [NSNumber]? { own.yearMonths?.map { $0 as NSNumber } }
    public var weeksOfTheYear: [NSNumber]? { own.yearWeeks?.map { $0 as NSNumber } }
    public var daysOfTheYear: [NSNumber]? { own.yearDays?.map { $0 as NSNumber } }
    public var setPositions: [NSNumber]? { own.places?.map { $0 as NSNumber } }
    public func copy(with: NSZone? = nil) -> Any { EKRecurrenceRule(own) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? EKRecurrenceRule)?.own == own }
    public override var hash: Int { own.often * 31 + own.step }
}
extension KeptRule {
    /// The times from `first` on that fall before `end`, in order; the first one counts always.
    func times(from first: Date, before end: Date) -> [Date] {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        let clock = c.dateComponents([.hour, .minute, .second], from: first), own = c.dateComponents([.year, .month, .day, .weekday], from: first)
        func at(_ day: Date) -> Date? { c.date(bySettingHour: clock.hour!, minute: clock.minute!, second: clock.second!, of: day) }
        func month(_ y: Int, _ m: Int) -> (Date, Int)? { guard let d = c.date(from: DateComponents(year: y, month: m, day: 1)), let n = c.range(of: .day, in: .month, for: d)?.count else { return nil }; return (d, n) }
        /// The days of a span of `n` days from `start` that the rule's days of the week name; with a number only the first, second or last of them
        func weekdays(_ start: Date, _ n: Int) -> [Date] {
            guard let days else { return [] }
            let all = (0..<n).compactMap { c.date(byAdding: .day, value: $0, to: start) }
            return days.flatMap { d in let same = all.filter { c.component(.weekday, from: $0) == d[0] }; return d[1] == 0 ? same : d[1] > 0 ? (d[1] <= same.count ? [same[d[1] - 1]] : []) : (-d[1] <= same.count ? [same[same.count + d[1]]] : []) }
        }
        func inMonth(_ y: Int, _ m: Int) -> [Date] {
            guard let (start, n) = month(y, m) else { return [] }
            if let monthDays { let all = monthDays.compactMap { d -> Date? in let d = d < 0 ? n + 1 + d : d; return d >= 1 && d <= n ? c.date(byAdding: .day, value: d - 1, to: start) : nil }; return days == nil ? all : all.filter { a in weekdays(start, n).contains(a) } }
            if days != nil { return weekdays(start, n) }
            return own.day! <= n ? [c.date(byAdding: .day, value: own.day! - 1, to: start)!] : []
        }
        var out: [Date] = [], turn = 0, empty = 0
        while empty < 400 {
            var found: [Date] = []
            switch often {
            case 0:
                if let d = c.date(byAdding: .day, value: turn * step, to: first), days?.contains(where: { $0[0] == c.component(.weekday, from: d) }) != false, yearMonths?.contains(c.component(.month, from: d)) != false { found = [d] }
            case 1:
                guard let week = c.dateInterval(of: .weekOfYear, for: first)?.start, let start = c.date(byAdding: .weekOfYear, value: turn * step, to: week) else { return out }
                found = days == nil ? [c.date(byAdding: .weekOfYear, value: turn * step, to: first)!] : weekdays(start, 7)
            case 2:
                let m = own.month! - 1 + turn * step
                found = inMonth(own.year! + m / 12, m % 12 + 1)
            default:
                let y = own.year! + turn * step
                if let yearDays, let start = c.date(from: DateComponents(year: y, month: 1, day: 1)), let n = c.range(of: .day, in: .year, for: start)?.count { found = yearDays.compactMap { d in let d = d < 0 ? n + 1 + d : d; return d >= 1 && d <= n ? c.date(byAdding: .day, value: d - 1, to: start) : nil } }
                else if let yearWeeks, let start = c.date(from: DateComponents(year: y, month: 1, day: 4)), let one = c.dateInterval(of: .weekOfYear, for: start)?.start { found = yearWeeks.filter { $0 > 0 }.flatMap { w in let s = c.date(byAdding: .weekOfYear, value: w - 1, to: one)!; return days == nil ? [c.date(byAdding: .day, value: own.weekday! - 1, to: s)!] : weekdays(s, 7) } }
                else if yearMonths == nil, let days, days.contains(where: { $0[1] != 0 }), let start = c.date(from: DateComponents(year: y, month: 1, day: 1)), let n = c.range(of: .day, in: .year, for: start)?.count { found = weekdays(start, n) }
                else { found = (yearMonths ?? [own.month!]).flatMap { inMonth(y, $0) } }
            }
            found = Set(found.compactMap(at)).sorted()
            if let places { found = places.compactMap { p in let i = p > 0 ? p - 1 : found.count + p; return found.indices.contains(i) ? found[i] : nil }.sorted() }
            if turn == 0, !found.contains(first) { found = ([first] + found).sorted() }
            found = found.filter { $0 >= first }
            empty = found.isEmpty ? empty + 1 : 0
            for d in found { if d >= end || until.map({ d > $0 }) == true || count > 0 && out.count >= count { return out }; out.append(d) }
            turn += 1
        }
        return out
    }
}
