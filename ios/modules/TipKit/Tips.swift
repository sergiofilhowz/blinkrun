@_exported import Foundation
import Observation
@_spi(Modules) @_exported import SwiftUI

// Hints that an app shows at the right time. When that is comes from rules, which look at what the app said and what happened in it; all
// of it is kept with the app.

public protocol Tip: Identifiable, Sendable where ID == String {
    @Tips.OptionsBuilder var options: [any TipOption] { get }
    @Tips.RuleBuilder var rules: [Rule] { get }
    @Tips.ActionBuilder var actions: [Action] { get }
    var id: String { get }
    var title: Text { get }
    var message: Text? { get }
    var image: Image? { get }
}
extension Tip {
    public typealias Action = Tips.Action
    public typealias Event<D> = Tips.Event<D> where D: Codable, D: Sendable
    public typealias Rule = Tips.Rule
    public typealias Status = Tips.Status
    public typealias Option = TipOption
    public typealias IgnoresDisplayFrequency = Tips.IgnoresDisplayFrequency
    public typealias MaxDisplayCount = Tips.MaxDisplayCount
    public typealias MaxDisplayDuration = Tips.MaxDisplayDuration
    public var id: String { String(describing: Self.self) }
    public var options: [any TipOption] { [] }
    public var rules: [Rule] { [] }
    public var actions: [Action] { [] }
    public var message: Text? { nil }
    public var image: Image? { nil }
    public var status: Status { TipCenter.one.status(self) }
    /// Whether it is shown once a view wants to.
    public var shouldDisplay: Bool { TipCenter.one.mayShow(self) }
    public var shouldDisplayUpdates: AsyncStream<Bool> { TipCenter.one.changes { shouldDisplay } }
    public var statusUpdates: AsyncStream<Status> { TipCenter.one.changes { status } }
    public func invalidate(reason: Tips.InvalidationReason) { TipCenter.one.end(id, reason) }
    public func resetEligibility() async { TipCenter.one.forget(id) }
}
public protocol TipOption: Sendable {}
public enum TipKitError: Error, Hashable, Sendable { case tipsDatastoreAlreadyConfigured, invalidPredicateValueType, missingGroupContainerEntitlements, emptyDisplayContent }

public enum Tips: Sendable {
    public enum InvalidationReason: String, Codable, Hashable, Sendable { case actionPerformed, displayCountExceeded, displayDurationExceeded, tipClosed }
    public enum Status: Hashable, Sendable { case pending, available, invalidated(InvalidationReason) }
    public struct Action: Identifiable, Sendable {
        public let id: String, index: Int?, disabled: Bool, handler: @Sendable () -> Void
        let words: @Sendable () -> Text
        public init(id: String? = nil, disabled: Bool = false, perform f: @escaping @Sendable () -> Void = {}, _ label: @escaping @Sendable () -> Text) { (self.id, index, self.disabled, handler, words) = (id ?? UUID().uuidString, nil, disabled, f, label) }
        public init(id: String? = nil, title: some StringProtocol, disabled: Bool = false, perform f: @escaping @Sendable () -> Void = {}) { let t = String(title); self.init(id: id, disabled: disabled, perform: f) { Text(t) } }
        fileprivate init(_ a: Action, _ i: Int) { (id, index, disabled, handler, words) = (a.id, i, a.disabled, a.handler, a.words) }
        public func label() -> Text { words() }
        static func numbered(_ a: [Action]) -> [Action] { a.enumerated().map { Action($0.element, $0.offset) } }
    }
    public struct Rule: Sendable { let holds: @Sendable () -> Bool }
    public struct IgnoresDisplayFrequency: TipOption { let on: Bool; public init(_ b: Bool) { on = b } }
    public struct MaxDisplayCount: TipOption { let count: Int; public init(_ n: Int) { count = n } }
    public struct MaxDisplayDuration: TipOption { let long: TimeInterval; public init(_ d: TimeInterval) { long = d } }
    @resultBuilder public struct RuleBuilder { public static func buildBlock(_ r: [Rule]...) -> [Rule] { r.flatMap { $0 } }; public static func buildExpression(_ r: Rule) -> [Rule] { [r] }; public static func buildOptional(_ r: [Rule]?) -> [Rule] { r ?? [] }; public static func buildEither(first r: [Rule]) -> [Rule] { r }; public static func buildEither(second r: [Rule]) -> [Rule] { r } }
    @resultBuilder public struct ActionBuilder { public static func buildBlock(_ r: [Action]...) -> [Action] { r.flatMap { $0 } }; public static func buildExpression(_ r: Action) -> [Action] { [r] }; public static func buildExpression(_ r: [Action]) -> [Action] { r }; public static func buildOptional(_ r: [Action]?) -> [Action] { r ?? [] }; public static func buildEither(first r: [Action]) -> [Action] { r }; public static func buildEither(second r: [Action]) -> [Action] { r }; public static func buildArray(_ r: [[Action]]) -> [Action] { r.flatMap { $0 } } }
    @resultBuilder public struct OptionsBuilder { public static func buildBlock(_ r: [any TipOption]...) -> [any TipOption] { r.flatMap { $0 } }; public static func buildExpression(_ r: any TipOption) -> [any TipOption] { [r] }; public static func buildOptional(_ r: [any TipOption]?) -> [any TipOption] { r ?? [] }; public static func buildEither(first r: [any TipOption]) -> [any TipOption] { r }; public static func buildEither(second r: [any TipOption]) -> [any TipOption] { r } }

    // MARK: What happened

    public struct EmptyDonationValue: Codable, Hashable, Sendable { public init() {} }
    public struct DonationTimeRange: Sendable {
        let long: TimeInterval
        public static let minute = Self(long: 60), hour = Self(long: 3600), day = Self(long: 86400), week = Self(long: 7 * 86400)
        public static func minutes(_ n: Int) -> Self { Self(long: 60 * Double(n)) }
        public static func hours(_ n: Int) -> Self { Self(long: 3600 * Double(n)) }
        public static func days(_ n: Int) -> Self { Self(long: 86400 * Double(n)) }
        public static func weeks(_ n: Int) -> Self { Self(long: 7 * 86400 * Double(n)) }
    }
    public enum DonationLimit: Sendable { case maximumCount(Int), maximumAge(DonationTimeRange) }
    public struct Event<DonationInfo: Codable & Sendable>: Identifiable, Sendable {
        public struct Donation: Sendable, Codable { public let date: Date, info: DonationInfo; fileprivate init(_ d: Date, _ i: DonationInfo) { (date, info) = (d, i) } }
        public let id: String
        public init(id: String) where DonationInfo == EmptyDonationValue { self.id = id }
        public init(id: String, donationLimit: DonationLimit) where DonationInfo == EmptyDonationValue { self.id = id }
        public init(id: String, _ type: DonationInfo.Type = DonationInfo.self) { self.id = id }
        public var donations: [Donation] { TipCenter.one.donations(id).compactMap { d in (try? JSONDecoder().decode(DonationInfo.self, from: d.info)).map { Donation(d.date, $0) } } }
        private func add(_ i: DonationInfo) { TipCenter.one.donate(id, (try? JSONEncoder().encode(i)) ?? Data()) }
        public func donate(_ i: DonationInfo) async { add(i) }
        public func donate() async where DonationInfo == EmptyDonationValue { add(EmptyDonationValue()) }
        public func sendDonation(_ i: DonationInfo, _ done: (@Sendable () -> Void)? = nil) { add(i); done?() }
        public func sendDonation(_ done: (@Sendable () -> Void)? = nil) where DonationInfo == EmptyDonationValue { add(EmptyDonationValue()); done?() }
    }
    public struct ParameterOption: Hashable, Sendable { let own: Int; public static let transient = Self(own: 0) }
    /// What an app says of itself, and the rules ask for: `@Parameter static var isLoggedIn = false`
    public struct Parameter<Value: Codable & Sendable>: @unchecked Sendable {
        final class Held { var name: String?, value: Value; init(_ v: Value) { value = v } }
        let held: Held, isKept: Bool
        public var wrappedValue: Value { get { held.value } nonmutating set { held.value = newValue; TipCenter.one.changed() } }
    }

    // MARK: All of them

    public struct ConfigurationOption: Sendable {
        public struct DisplayFrequency: Sendable { let gap: TimeInterval; public static let immediate = Self(gap: 0), hourly = Self(gap: 3600), daily = Self(gap: 86400), weekly = Self(gap: 7 * 86400), monthly = Self(gap: 30 * 86400) }
        public struct DatastoreLocation: Sendable { let url: URL?; public static let applicationDefault = Self(url: nil); public static func groupContainer(identifier: String) throws -> Self { guard let u = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) else { throw TipKitError.missingGroupContainerEntitlements }; return Self(url: u) }; public static func url(_ u: URL) -> Self { Self(url: u) } }
        public struct CloudKitContainer: Sendable { public static let automatic = Self(); public static func named(_ s: String) -> Self { Self() } }
        var gap: TimeInterval?, place: URL?
        public static func displayFrequency(_ f: DisplayFrequency) -> Self { Self(gap: f.gap) }
        public static func datastoreLocation(_ l: DatastoreLocation) -> Self { Self(place: l.url) }
        public static func cloudKitContainer(_ c: CloudKitContainer?) -> Self { Self() }
    }
    public static func configure(_ o: [ConfigurationOption] = []) throws { try TipCenter.one.begin(gap: o.compactMap(\.gap).last ?? 0, place: o.compactMap(\.place).last) }
    public static func resetDatastore() throws { try TipCenter.one.empty() }
    public static func showAllTipsForTesting() { TipCenter.one.forTests(show: { _ in true }) }
    public static func hideAllTipsForTesting() { TipCenter.one.forTests(hide: { _ in true }) }
    public static func showTipsForTesting(_ t: [any Tip.Type]) { let n = Set(t.map { String(describing: $0) }); TipCenter.one.forTests(show: { n.contains($0) }) }
    public static func hideTipsForTesting(_ t: [any Tip.Type]) { let n = Set(t.map { String(describing: $0) }); TipCenter.one.forTests(hide: { n.contains($0) }) }
    public static func showTipsForTesting(_ t: [any Tip]) { let n = Set(t.map { $0.id }); TipCenter.one.forTests(show: { n.contains($0) }) }
    public static func hideTipsForTesting(_ t: [any Tip]) { let n = Set(t.map { $0.id }); TipCenter.one.forTests(hide: { n.contains($0) }) }
}
extension Array {
    /// Those of the last week, or of another time.
    public func donatedWithin<D>(_ r: Tips.DonationTimeRange) -> [Tips.Event<D>.Donation] where Element == Tips.Event<D>.Donation { let from = Date(timeIntervalSinceNow: -r.long); return filter { $0.date >= from } }
    /// The most that have the same of it, as many days on which something happened, or how often on one.
    public func largestSubset<D, K: Hashable>(groupedBy k: KeyPath<D, K>) -> [Tips.Event<D>.Donation] where Element == Tips.Event<D>.Donation { Dictionary(grouping: self) { $0.info[keyPath: k] }.values.max { $0.count < $1.count } ?? [] }
    public func smallestSubset<D, K: Hashable>(groupedBy k: KeyPath<D, K>) -> [Tips.Event<D>.Donation] where Element == Tips.Event<D>.Donation { Dictionary(grouping: self) { $0.info[keyPath: k] }.values.min { $0.count < $1.count } ?? [] }
}
@propertyWrapper public struct Parameter<Value: Codable & Sendable>: @unchecked Sendable {
    private let own: Tips.Parameter<Value>
    public init(wrappedValue v: Value) { own = Tips.Parameter(held: .init(v), isKept: true) }
    public init(wrappedValue v: Value, _ o: Tips.ParameterOption...) { own = Tips.Parameter(held: .init(v), isKept: o.isEmpty) }
    public var wrappedValue: Value { get { own.wrappedValue } nonmutating set { own.wrappedValue = newValue } }
    public var projectedValue: Tips.Parameter<Value> { own }
}
// `#Rule(Self.$isLoggedIn) { $0 == true }`, `#Rule(Self.opened) { $0.donations.count >= 3 }`
public func _macro_Rule<V>(_ p: Tips.Parameter<V>, _ f: @escaping @Sendable (V) -> Bool) -> Tips.Rule { Tips.Rule { f(p.wrappedValue) } }
public func _macro_Rule<D>(_ e: Tips.Event<D>, _ f: @escaping @Sendable (Tips.Event<D>) -> Bool) -> Tips.Rule { Tips.Rule { f(e) } }

// MARK: What is known

@Observable final class TipCenter: @unchecked Sendable {
    struct Given: Codable { var date: Date, info: Data }
    private struct Kept: Codable { var ended: [String: Tips.InvalidationReason] = [:], given: [String: [Given]] = [:], shown: [String: Int] = [:], first: [String: Date] = [:], last: Date? }
    static let one = TipCenter()
    /// Goes up with each change, so that views look again.
    private(set) var turn = 0
    @ObservationIgnored private let lock = NSRecursiveLock()
    @ObservationIgnored private var kept = Kept()
    @ObservationIgnored private var isOpen = false
    @ObservationIgnored private var gap: TimeInterval = 0
    @ObservationIgnored private var file: URL?
    @ObservationIgnored private var showing: String?
    @ObservationIgnored private var show: (String) -> Bool = { _ in false }
    @ObservationIgnored private var hide: (String) -> Bool = { _ in false }
    @ObservationIgnored private var ears: [UUID: () -> Void] = [:]
    private static var usual: URL { URL(fileURLWithPath: NSHomeDirectory() + "/Library/.tips") }
    func changed() {
        if Thread.isMainThread { turn += 1 } else { DispatchQueue.main.async { self.turn += 1 } }
        let all = lock.withLock { Array(ears.values) }
        all.forEach { $0() }
    }
    private func write() { if let file { try? JSONEncoder().encode(kept).write(to: file) }; changed() }
    func begin(gap g: TimeInterval, place: URL?) throws {
        try lock.withLock {
            // A second time changes nothing, and nobody is told.
            guard !isOpen else { return }
            (isOpen, gap, file) = (true, g, place?.appendingPathComponent(".tips") ?? Self.usual)
            if let d = try? Data(contentsOf: file!), let k = try? JSONDecoder().decode(Kept.self, from: d) { let early = kept.given; kept = k; kept.given.merge(early) { $0 + $1 } }
        }
        changed()
    }
    func empty() throws { try lock.withLock { guard !isOpen else { throw TipKitError.tipsDatastoreAlreadyConfigured }; kept = Kept(); try? FileManager.default.removeItem(at: Self.usual) } }
    func forTests(show s: ((String) -> Bool)? = nil, hide h: ((String) -> Bool)? = nil) { lock.withLock { if let s { show = s }; if let h { hide = h } }; changed() }
    func donations(_ id: String) -> [Given] { _ = turn; return lock.withLock { kept.given[id] ?? [] } }
    func donate(_ id: String, _ d: Data) { lock.withLock { kept.given[id, default: []].append(Given(date: Date(), info: d)); write() } }
    func end(_ id: String, _ r: Tips.InvalidationReason) { lock.withLock { guard kept.ended[id] == nil else { return }; kept.ended[id] = r; if showing == id { showing = nil }; write() } }
    func forget(_ id: String) { lock.withLock { (kept.ended[id], kept.shown[id], kept.first[id]) = (nil, nil, nil); write() } }
    func status(_ t: any Tip) -> Tips.Status {
        _ = turn
        return lock.withLock {
            if let r = kept.ended[t.id] { return .invalidated(r) }
            return isOpen && t.rules.allSatisfy({ $0.holds() }) ? .available : .pending
        }
    }
    /// One after the other, as far apart as the app said; one that is shown stays.
    func mayShow(_ t: any Tip) -> Bool {
        _ = turn
        let names = [t.id, String(describing: type(of: t))]
        if names.contains(where: hide) { return false }
        if names.contains(where: show) { return true }
        guard status(t) == .available else { return false }
        return lock.withLock {
            if showing == t.id || gap == 0 || t.options.contains(where: { ($0 as? Tips.IgnoresDisplayFrequency)?.on == true }) { return true }
            return showing == nil && kept.last.map { Date().timeIntervalSince($0) >= gap } != false
        }
    }
    func appeared(_ t: any Tip) {
        lock.withLock {
            guard kept.ended[t.id] == nil, showing != t.id else { return }
            (showing, kept.last) = (t.id, Date())
            kept.shown[t.id, default: 0] += 1
            if kept.first[t.id] == nil { kept.first[t.id] = Date() }
            if let file { try? JSONEncoder().encode(kept).write(to: file) }
        }
        for case let o as Tips.MaxDisplayDuration in t.options { let id = t.id; DispatchQueue.main.asyncAfter(deadline: .now() + o.long) { self.end(id, .displayDurationExceeded) } }
    }
    func went(_ t: any Tip) {
        lock.withLock { if showing == t.id { showing = nil } }
        for case let o as Tips.MaxDisplayCount in t.options where lock.withLock({ kept.shown[t.id] ?? 0 }) >= o.count { end(t.id, .displayCountExceeded) }
    }
    private final class Last<V> { var v: V?; init() {} }
    func changes<V: Equatable & Sendable>(_ f: @escaping () -> V) -> AsyncStream<V> {
        AsyncStream { c in
            let last = Last<V>(), id = UUID()
            let look = { let v = f(); if last.v != v { last.v = v; c.yield(v) } }
            look()
            lock.withLock { ears[id] = look }
            c.onTermination = { _ in self.lock.withLock { self.ears[id] = nil } }
        }
    }
}
/// Several of which one is shown at a time.
@Observable public final class TipGroup: @unchecked Sendable {
    public enum Priority: Sendable { case firstAvailable, ordered }
    @resultBuilder public struct TipsBuilder { public static func buildBlock(_ t: [any Tip]...) -> [any Tip] { t.flatMap { $0 } }; public static func buildExpression(_ t: any Tip) -> [any Tip] { [t] }; public static func buildOptional(_ t: [any Tip]?) -> [any Tip] { t ?? [] }; public static func buildEither(first t: [any Tip]) -> [any Tip] { t }; public static func buildEither(second t: [any Tip]) -> [any Tip] { t } }
    private let tips: [any Tip], order: Priority
    public init(_ p: Priority = .firstAvailable, @TipsBuilder _ t: () -> [any Tip]) { (order, tips) = (p, t()) }
    public var currentTip: (any Tip)? {
        if order == .firstAvailable { return tips.first { $0.shouldDisplay } }
        // The next one waits until the one before it is done with.
        for t in tips { if case .invalidated = t.status { continue }; return t.shouldDisplay ? t : nil }
        return nil
    }
}
