@_exported import ActivityKit
@_exported import AppIntents
@_exported import Foundation
@_exported import SwiftUI

// Alarms and timers that the system rings for an app. Once somebody has allowed it they are kept and counted down here; what the system would show when one rings isn't drawn.

public protocol AlarmMetadata: Codable, Hashable, Sendable {}
public struct AlarmButton: Codable, Sendable {
    public var text: LocalizedStringResource, textColor: Color, systemImageName: String
    public init(text t: LocalizedStringResource, textColor c: Color, systemImageName s: String) { (text, textColor, systemImageName) = (t, c, s) }
    private enum CodingKeys: CodingKey { case text, systemImageName }
    public init(from d: any Decoder) throws { let c = try d.container(keyedBy: CodingKeys.self); (text, textColor, systemImageName) = (try c.decode(LocalizedStringResource.self, forKey: .text), .white, try c.decode(String.self, forKey: .systemImageName)) }
    public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: CodingKeys.self); try c.encode(text, forKey: .text); try c.encode(systemImageName, forKey: .systemImageName) }
}
public struct AlarmPresentation: Codable, Sendable {
    public struct Alert: Codable, Sendable {
        public enum SecondaryButtonBehavior: Codable, Hashable, Sendable { case countdown, custom }
        public var title: LocalizedStringResource, stopButton: AlarmButton, secondaryButton: AlarmButton?, secondaryButtonBehavior: SecondaryButtonBehavior?
        public init(title t: LocalizedStringResource, stopButton s: AlarmButton, secondaryButton b: AlarmButton? = nil, secondaryButtonBehavior h: SecondaryButtonBehavior? = nil) { (title, stopButton, secondaryButton, secondaryButtonBehavior) = (t, s, b, h) }
        public init(title t: LocalizedStringResource, secondaryButton b: AlarmButton? = nil, secondaryButtonBehavior h: SecondaryButtonBehavior? = nil) { self.init(title: t, stopButton: AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.circle"), secondaryButton: b, secondaryButtonBehavior: h) }
    }
    public struct Countdown: Codable, Sendable { public var title: LocalizedStringResource, pauseButton: AlarmButton?; public init(title t: LocalizedStringResource, pauseButton b: AlarmButton? = nil) { (title, pauseButton) = (t, b) } }
    public struct Paused: Codable, Sendable { public var title: LocalizedStringResource, resumeButton: AlarmButton; public init(title t: LocalizedStringResource, resumeButton b: AlarmButton) { (title, resumeButton) = (t, b) } }
    public var alert: Alert, countdown: Countdown?, paused: Paused?
    public init(alert a: Alert, countdown c: Countdown? = nil, paused p: Paused? = nil) { (alert, countdown, paused) = (a, c, p) }
}
public struct AlarmPresentationState: Codable, Hashable, Sendable {
    public struct Mode: Codable, Hashable, Sendable {}
    public var alarmID: UUID, mode: Mode
}
public struct AlarmAttributes<Metadata: AlarmMetadata>: ActivityAttributes, Sendable {
    public typealias ContentState = AlarmPresentationState
    public var presentation: AlarmPresentation, metadata: Metadata?
    public var tintColor: Color { get { tint.color } set { tint.color = newValue } }
    private var tint: Tint
    public init(presentation p: AlarmPresentation, metadata m: Metadata? = nil, tintColor c: Color) { (presentation, metadata, tint) = (p, m, Tint(color: c)) }
}
/// A colour isn't written down.
private struct Tint: Codable, Sendable { var color: Color; init(color c: Color) { color = c }; init(from d: any Decoder) throws { color = .accentColor }; func encode(to e: any Encoder) throws { _ = e.singleValueContainer() } }
public struct Alarm: Codable, Hashable, Identifiable, Sendable {
    public enum State: Codable, Hashable, Sendable { case scheduled, countdown, paused, alerting }
    public struct CountdownDuration: Codable, Hashable, Sendable { public var preAlert: TimeInterval?, postAlert: TimeInterval?; public init(preAlert a: TimeInterval?, postAlert b: TimeInterval?) { (preAlert, postAlert) = (a, b) } }
    public enum Schedule: Codable, Hashable, Sendable {
        public struct Relative: Codable, Hashable, Sendable {
            public struct Time: Codable, Hashable, Sendable { public var hour: Int, minute: Int; public init(hour h: Int, minute m: Int) { (hour, minute) = (h, m) } }
            public enum Recurrence: Codable, Hashable, Sendable { case never, weekly([Locale.Weekday]) }
            public var time: Time, repeats: Recurrence
            public init(time t: Time, repeats r: Recurrence = .never) { (time, repeats) = (t, r) }
        }
        case fixed(Date), relative(Relative)
    }
    public let id: UUID
    public var schedule: Schedule?, countdownDuration: CountdownDuration?, state: State
}
public final class AlarmManager: @unchecked Sendable {
    public enum AuthorizationState: Codable, Hashable, Sendable { case notDetermined, denied, authorized }
    public enum AlarmError: Error, Sendable { case maximumLimitReached }
    public static let shared = AlarmManager()
    public struct AlarmConfiguration<Metadata: AlarmMetadata>: Sendable {
        var countdownDuration: Alarm.CountdownDuration?, schedule: Alarm.Schedule?
        public init(countdownDuration c: Alarm.CountdownDuration? = nil, schedule s: Alarm.Schedule? = nil, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) { (countdownDuration, schedule) = (c, s) }
        public static func alarm(schedule s: Alarm.Schedule?, attributes a: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) -> Self { Self(schedule: s, attributes: a) }
        public static func timer(duration d: TimeInterval, attributes a: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) -> Self { Self(countdownDuration: .init(preAlert: d, postAlert: nil), attributes: a) }
    }
    private let lock = NSRecursiveLock()
    private var all: [UUID: Alarm] = [:], work: [UUID: DispatchWorkItem] = [:], left: [UUID: TimeInterval] = [:], until: [UUID: Date] = [:], who: [UUID: AsyncStream<[Alarm]>.Continuation] = [:], asks: [UUID: AsyncStream<AuthorizationState>.Continuation] = [:]
    public var authorizationState: AuthorizationState { switch _Permissions.status("alarms") { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    public func requestAuthorization() async throws -> AuthorizationState {
        await withCheckedContinuation { c in _Permissions.ask("alarms", "Would Like to Schedule Alarms and Timers", reason: "NSAlarmKitUsageDescription", otherwise: true) { _ in c.resume() } }
        for c in lock.withLock({ Array(asks.values) }) { c.yield(authorizationState) }
        return authorizationState
    }
    public var authorizationUpdates: AsyncStream<AuthorizationState> { AsyncStream { c in let k = UUID(); self.lock.withLock { self.asks[k] = c }; c.onTermination = { _ in self.lock.withLock { self.asks[k] = nil } } } }
    public var alarms: [Alarm] { get throws { lock.withLock { Array(all.values) } } }
    public var alarmUpdates: AsyncStream<[Alarm]> { AsyncStream { c in let k = UUID(); self.lock.withLock { self.who[k] = c }; c.onTermination = { _ in self.lock.withLock { self.who[k] = nil } } } }
    private func changed() { let (a, w) = lock.withLock { (Array(all.values), Array(who.values)) }; for c in w { c.yield(a) } }
    private func next(_ s: Alarm.Schedule) -> TimeInterval {
        switch s {
        case .fixed(let d): return max(0, d.timeIntervalSinceNow)
        case .relative(let r):
            let days: [Int?] = if case .weekly(let w) = r.repeats, !w.isEmpty { w.map { [Locale.Weekday.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday].firstIndex(of: $0)! + 1 } } else { [nil] }
            return days.compactMap { Calendar.current.nextDate(after: Date(), matching: DateComponents(hour: r.time.hour, minute: r.time.minute, weekday: $0), matchingPolicy: .nextTime) }.min()?.timeIntervalSinceNow ?? 0
        }
    }
    private func rings(_ id: UUID, in t: TimeInterval) {
        let w = DispatchWorkItem { self.lock.withLock { self.all[id]?.state = .alerting; self.work[id] = nil }; _noted("an alarm rings, which the system would show; nothing is drawn"); self.changed() }
        lock.withLock { work[id]?.cancel(); work[id] = w; until[id] = Date(timeIntervalSinceNow: t) }
        DispatchQueue.global().asyncAfter(deadline: .now() + t, execute: w)
    }
    public func schedule<M: AlarmMetadata>(id: UUID, configuration c: AlarmConfiguration<M>) async throws -> Alarm {
        guard try await requestAuthorization() == .authorized else { throw NSError(domain: "com.apple.AlarmKit.Alarm", code: 1) }
        let a = Alarm(id: id, schedule: c.schedule, countdownDuration: c.countdownDuration, state: c.schedule == nil ? .countdown : .scheduled)
        lock.withLock { all[id] = a }
        rings(id, in: c.schedule.map(next) ?? c.countdownDuration?.preAlert ?? 0)
        changed()
        return a
    }
    private func has(_ id: UUID) throws { guard lock.withLock({ all[id] != nil }) else { throw NSError(domain: "com.apple.AlarmKit.Alarm", code: 0) } }
    public func cancel(id: UUID) throws { try has(id); lock.withLock { work[id]?.cancel(); work[id] = nil; all[id] = nil }; changed() }
    public func stop(id: UUID) throws {
        try has(id)
        lock.withLock { work[id]?.cancel(); work[id] = nil }
        if case .relative(let r)? = all[id]?.schedule, r.repeats != .never { lock.withLock { all[id]?.state = .scheduled }; rings(id, in: next(.relative(r))) } else { lock.withLock { all[id] = nil } }
        changed()
    }
    public func pause(id: UUID) throws { try has(id); lock.withLock { work[id]?.cancel(); work[id] = nil; left[id] = max(0, until[id]?.timeIntervalSinceNow ?? 0); all[id]?.state = .paused }; changed() }
    public func resume(id: UUID) throws { try has(id); lock.withLock { all[id]?.state = .countdown }; rings(id, in: left[id] ?? 0); changed() }
    public func countdown(id: UUID) throws { try has(id); lock.withLock { all[id]?.state = .countdown }; rings(id, in: all[id]?.countdownDuration?.postAlert ?? 0); changed() }
}
