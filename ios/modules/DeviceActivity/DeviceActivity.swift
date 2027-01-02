@_exported import Foundation
@_exported import ManagedSettings
@_exported import SwiftUI

// How long apps are used, and what happens at an hour or after a while. What is watched is kept; nothing is ever measured, and no extension is called.

public struct DeviceActivityName: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ s: String) { rawValue = s } }
public struct DeviceActivityEvent: Equatable, Sendable {
    public struct Name: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ s: String) { rawValue = s } }
    public let applications: Set<ApplicationToken>, categories: Set<ActivityCategoryToken>, webDomains: Set<WebDomainToken>, threshold: DateComponents, includesPastActivity: Bool
    public init(applications a: Set<ApplicationToken> = [], categories c: Set<ActivityCategoryToken> = [], webDomains w: Set<WebDomainToken> = [], threshold t: DateComponents) { self.init(applications: a, categories: c, webDomains: w, threshold: t, includesPastActivity: false) }
    public init(applications a: Set<ApplicationToken> = [], categories c: Set<ActivityCategoryToken> = [], webDomains w: Set<WebDomainToken> = [], threshold t: DateComponents, includesPastActivity p: Bool) { (applications, categories, webDomains, threshold, includesPastActivity) = (a, c, w, t, p) }
}
public struct DeviceActivitySchedule: Equatable, Sendable {
    public let intervalStart: DateComponents, intervalEnd: DateComponents, repeats: Bool, warningTime: DateComponents?
    public init(intervalStart a: DateComponents, intervalEnd b: DateComponents, repeats r: Bool, warningTime w: DateComponents? = nil) { (intervalStart, intervalEnd, repeats, warningTime) = (a, b, r, w) }
    public var nextInterval: DateInterval? {
        guard let a = Calendar.current.nextDate(after: Date(), matching: intervalStart, matchingPolicy: .nextTime), let b = Calendar.current.nextDate(after: a, matching: intervalEnd, matchingPolicy: .nextTime) else { return nil }
        return DateInterval(start: a, end: b)
    }
}
public final class DeviceActivityCenter: @unchecked Sendable {
    public enum MonitoringError: LocalizedError, Sendable { case unauthorized, excessiveActivities, intervalTooShort, intervalTooLong, invalidDateComponents }
    nonisolated(unsafe) private static var all: [DeviceActivityName: (DeviceActivitySchedule, [DeviceActivityEvent.Name: DeviceActivityEvent])] = [:]
    public init() {}
    public var activities: [DeviceActivityName] { Array(Self.all.keys) }
    public func startMonitoring(_ n: DeviceActivityName, during s: DeviceActivitySchedule, events e: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]) throws { throw MonitoringError.unauthorized }
    public func stopMonitoring(_ n: [DeviceActivityName] = []) { if n.isEmpty { Self.all = [:] } else { for k in n { Self.all[k] = nil } } }
    public func schedule(for n: DeviceActivityName) -> DeviceActivitySchedule? { Self.all[n]?.0 }
    public func events(for n: DeviceActivityName) -> [DeviceActivityEvent.Name: DeviceActivityEvent] { Self.all[n]?.1 ?? [:] }
}
open class DeviceActivityMonitor: NSObject, @unchecked Sendable {
    public override init() {}
    open func intervalDidStart(for n: DeviceActivityName) {}
    open func intervalDidEnd(for n: DeviceActivityName) {}
    open func eventDidReachThreshold(_ e: DeviceActivityEvent.Name, activity n: DeviceActivityName) {}
    open func intervalWillStartWarning(for n: DeviceActivityName) {}
    open func intervalWillEndWarning(for n: DeviceActivityName) {}
    open func eventWillReachThresholdWarning(_ e: DeviceActivityEvent.Name, activity n: DeviceActivityName) {}
}
public struct DeviceActivityFilter: Equatable, Sendable {
    public enum SegmentInterval: Equatable, Sendable { case hourly(during: DateInterval), daily(during: DateInterval), weekly(during: DateInterval) }
    public enum Users: Equatable, Sendable { case all, children }
    public struct Devices: Equatable, Sendable { public static let all = Self() }
    public init(segment: SegmentInterval = .daily(during: DateInterval()), applications: Set<ApplicationToken> = [], categories: Set<ActivityCategoryToken> = [], webDomains: Set<WebDomainToken> = []) {}
    public init(segment: SegmentInterval = .daily(during: DateInterval()), users: Users, devices: Devices, applications: Set<ApplicationToken> = [], categories: Set<ActivityCategoryToken> = [], webDomains: Set<WebDomainToken> = []) {}
}
/// What an extension draws of it: nobody does here.
public struct DeviceActivityReport: View {
    public struct Context: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ s: String) { rawValue = s } }
    public init(_ c: Context, filter: DeviceActivityFilter = DeviceActivityFilter()) { _noted("nothing is known of how long apps are used: a report stays empty") }
    public var body: some View { Color.clear }
}
