import Foundation
import WidgetKit
@_spi(Modules) import SwiftUI

// What an app shows while something goes on: on the Lock Screen and around the camera. An app can begin, change and end it and hears of
// all of that; nothing is drawn, for there is no Lock Screen here.

public protocol ActivityAttributes: Codable, Sendable { associatedtype ContentState: Codable, Hashable, Sendable }
public struct ActivityContent<State: Codable & Hashable & Sendable>: Hashable, Sendable { public var state: State, staleDate: Date?, relevanceScore: Double; public init(state: State, staleDate: Date?, relevanceScore: Double = 0) { (self.state, self.staleDate, self.relevanceScore) = (state, staleDate, relevanceScore) } }
public enum ActivityState: String, Codable, Hashable, Sendable { case active, pending, ended, dismissed, stale }
public enum ActivityStyle: Hashable, Sendable { case standard, transient }
public struct PushType: Hashable, Sendable { let name: String; public static let token = Self(name: "token"); public static func channel(_ s: String) -> Self { Self(name: s) } }
public struct ActivityUIDismissalPolicy: Hashable, Sendable { let date: Date?, now: Bool; public static let `default` = Self(date: nil, now: false), immediate = Self(date: nil, now: true); public static func after(_ d: Date) -> Self { Self(date: d, now: false) } }
public struct AlertConfiguration: Sendable { public struct AlertSound: Sendable { public static let `default` = Self(); public static func named(_ s: String) -> Self { Self() } }; public init(title: LocalizedStringResource, body: LocalizedStringResource, sound: AlertSound) {} }
public enum ActivityAuthorizationError: LocalizedError, Hashable, Sendable {
    case attributesTooLarge, denied, globalMaximumExceeded, malformedActivityIdentifier, missingProcessIdentifier, persistenceFailure, reconnectNotPermitted, targetMaximumExceeded, unentitled, unsupported, unsupportedTarget, visibility
    public var errorDescription: String? { switch self { case .attributesTooLarge: "The provided Live Activity attributes exceeded the maximum size of 4KB."; case .denied: "A person deactivated Live Activities in Settings."; case .unsupportedTarget: "The app doesn’t have the required entitlement to start Live Activities."; case .visibility: "The app tried to start the Live Activity while it was in the background."; default: "The Live Activity couldn’t be started." } }
}
/// Who wants to hear of something, each time that it is another one.
private final class Ears<V: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var all: [UUID: AsyncStream<V>.Continuation] = [:]
    func tell(_ v: V, last: Bool = false) { lock.withLock { all.values.forEach { $0.yield(v); if last { $0.finish() } }; if last { all = [:] } } }
    func stream(_ first: [V]) -> AsyncStream<V> { AsyncStream { c in first.forEach { c.yield($0) }; let id = UUID(); lock.withLock { all[id] = c }; c.onTermination = { _ in self.lock.withLock { self.all[id] = nil } } } }
}
public final class ActivityAuthorizationInfo: @unchecked Sendable {
    public init() {}
    public var areActivitiesEnabled: Bool { Bundle.main.object(forInfoDictionaryKey: "NSSupportsLiveActivities") as? Bool ?? false }
    public var frequentPushesEnabled: Bool { Bundle.main.object(forInfoDictionaryKey: "NSSupportsLiveActivitiesFrequentUpdates") as? Bool ?? false }
    public var activityEnablementUpdates: AsyncStream<Bool> { let now = areActivitiesEnabled; return AsyncStream { $0.yield(now) } }
    public var frequentPushEnablementUpdates: AsyncStream<Bool> { let now = frequentPushesEnabled; return AsyncStream { $0.yield(now) } }
}
private enum Going { static let lock = NSRecursiveLock(); nonisolated(unsafe) static var all: [Any] = [], news: [ObjectIdentifier: Any] = [:] }
public final class Activity<Attributes: ActivityAttributes>: Identifiable, @unchecked Sendable {
    public typealias ContentState = Attributes.ContentState
    public let id: String, attributes: Attributes
    public private(set) var content: ActivityContent<ContentState>, activityState = ActivityState.active
    private let states = Ears<ActivityState>(), contents = Ears<ActivityContent<ContentState>>()
    private init(_ a: Attributes, _ c: ActivityContent<ContentState>) { (id, attributes, content) = (UUID().uuidString, a, c) }
    public static func == (a: Activity, b: Activity) -> Bool { a.id == b.id }
    public static var activities: [Activity<Attributes>] { Going.lock.withLock { Going.all.compactMap { $0 as? Activity<Attributes> } } }
    private static var news: Ears<Activity<Attributes>> { Going.lock.withLock { let k = ObjectIdentifier(Attributes.self); if let e = Going.news[k] as? Ears<Activity<Attributes>> { return e }; let e = Ears<Activity<Attributes>>(); Going.news[k] = e; return e } }
    public static var activityUpdates: AsyncStream<Activity<Attributes>> { news.stream(activities) }
    public static var pushToStartToken: Data? { nil }
    public static var pushToStartTokenUpdates: AsyncStream<Data> { AsyncStream { _ in } }
    public static func request(attributes a: Attributes, content c: ActivityContent<ContentState>, pushType: PushType? = nil) throws -> Activity<Attributes> {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { throw ActivityAuthorizationError.unsupportedTarget }
        let size = ((try? JSONEncoder().encode(a).count) ?? 0) + ((try? JSONEncoder().encode(c.state).count) ?? 0)
        guard size <= 4096 else { throw ActivityAuthorizationError.attributesTooLarge }
        _noted("ActivityKit: a Live Activity goes on, but there is no Lock Screen that shows it")
        let new = Activity(a, c)
        Going.lock.withLock { Going.all.append(new) }
        news.tell(new)
        return new
    }
    public static func request(attributes a: Attributes, content c: ActivityContent<ContentState>, pushType: PushType? = nil, style: ActivityStyle) throws -> Activity<Attributes> { try request(attributes: a, content: c, pushType: pushType) }
    public static func request(attributes a: Attributes, contentState s: ContentState, pushType: PushType? = nil) throws -> Activity<Attributes> { try request(attributes: a, content: ActivityContent(state: s, staleDate: nil), pushType: pushType) }
    public var contentState: ContentState { content.state }
    public var activityStyle: ActivityStyle { .standard }
    public var pushToken: Data? { nil }
    public var pushTokenUpdates: AsyncStream<Data> { AsyncStream { _ in } }
    public var activityStateUpdates: AsyncStream<ActivityState> { states.stream([activityState]) }
    public var contentUpdates: AsyncStream<ActivityContent<ContentState>> { contents.stream([content]) }
    public var contentStateUpdates: AsyncStream<ContentState> { let all = contentUpdates; return AsyncStream { c in Task { for await one in all { c.yield(one.state) }; c.finish() } } }
    public func update(_ c: ActivityContent<ContentState>) async {
        // Another process keeps it, and what it has come back a moment after this one is done.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in guard let self, activityState == .active || activityState == .stale else { return }; content = c; contents.tell(c) }
    }
    public func update(_ c: ActivityContent<ContentState>, alertConfiguration: AlertConfiguration?) async { await update(c) }
    public func update(_ c: ActivityContent<ContentState>, alertConfiguration: AlertConfiguration? = nil, timestamp: Date) async { await update(c) }
    public func update(using s: ContentState, alertConfiguration: AlertConfiguration? = nil) async { await update(ActivityContent(state: s, staleDate: nil)) }
    public func end(_ c: ActivityContent<ContentState>? = nil, dismissalPolicy p: ActivityUIDismissalPolicy = .default) async {
        guard activityState != .ended, activityState != .dismissed else { return }
        if let c { content = c; contents.tell(c) }
        activityState = .ended
        states.tell(.ended)
        // It stays on the Lock Screen for four hours, unless the app says for how long.
        let wait = p.now ? 0 : min(4 * 3600, max(0, p.date?.timeIntervalSinceNow ?? 4 * 3600))
        if wait == 0 { goes() } else { DispatchQueue.global().asyncAfter(deadline: .now() + wait) { self.goes() } }
    }
    public func end(_ c: ActivityContent<ContentState>? = nil, dismissalPolicy p: ActivityUIDismissalPolicy = .default, timestamp: Date) async { await end(c, dismissalPolicy: p) }
    public func end(using s: ContentState? = nil, dismissalPolicy p: ActivityUIDismissalPolicy = .default) async { await end(s.map { ActivityContent(state: $0, staleDate: nil) }, dismissalPolicy: p) }
    private func goes() { activityState = .dismissed; Going.lock.withLock { Going.all.removeAll { ($0 as? Activity<Attributes>) === self } }; states.tell(.dismissed, last: true) }
}
public struct ActivityViewContext<Attributes: ActivityAttributes> { public let activityID: String, attributes: Attributes, state: Attributes.ContentState, isStale: Bool }
public struct ActivityConfiguration<Attributes: ActivityAttributes>: WidgetConfiguration { public typealias Body = Never; public nonisolated init<C: View>(for: Attributes.Type, @ViewBuilder content: @escaping (ActivityViewContext<Attributes>) -> C, dynamicIsland: @escaping (ActivityViewContext<Attributes>) -> DynamicIsland) {} }
public enum ActivityPreviewViewKind: Hashable, Sendable { case content, dynamicIsland(DynamicIslandMode) }
