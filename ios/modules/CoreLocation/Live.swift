import Foundation

// The newer way to ask: places as a sequence, and conditions that are watched.

public struct CLLocationUpdate: Sendable {
    public let location: CLLocation?
    public var isStationary: Bool { stationary }
    public let stationary: Bool, authorizationDenied: Bool, authorizationDeniedGlobally = false, authorizationRestricted = false, authorizationRequestInProgress: Bool, insufficientlyInUse: Bool, locationUnavailable: Bool, accuracyLimited = false, serviceSessionRequired = false
    public enum LiveConfiguration: Sendable { case `default`, automotiveNavigation, otherNavigation, fitness, airborne, maritime }
    public struct Updates: AsyncSequence, Sendable {
        public typealias Element = CLLocationUpdate
        public typealias Failure = any Error
        public struct AsyncIterator: AsyncIteratorProtocol {
            private var own: AsyncStream<CLLocationUpdate>.Iterator
            init() {
                own = AsyncStream<CLLocationUpdate> { c in
                    // Nothing is said when the place is lost.
                    let tell = { if !Satellites.mayKnow || Satellites.location != nil { _ = c.yield(CLLocationUpdate.now) } }
                    let id = Satellites.hear(tell)
                    c.onTermination = { _ in DispatchQueue.main.async { Satellites.ears[id] = nil } }
                    if Satellites.status == .notDetermined { Satellites.ask(always: false) }
                    // It begins with one that says nothing and one without a place, even if the place is known.
                    if Satellites.mayKnow { for lost in [false, true] { _ = c.yield(CLLocationUpdate(location: nil, stationary: false, authorizationDenied: false, authorizationRequestInProgress: false, insufficientlyInUse: false, locationUnavailable: lost)) } }
                    tell()
                }.makeAsyncIterator()
            }
            public mutating func next() async throws -> CLLocationUpdate? { await own.next() }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
    }
    static var now: CLLocationUpdate {
        let may = Satellites.mayKnow, l = may ? Satellites.location : nil
        return CLLocationUpdate(location: l, stationary: false, authorizationDenied: Satellites.status == .denied, authorizationRequestInProgress: Satellites.status == .notDetermined, insufficientlyInUse: false, locationUnavailable: may && l == nil)
    }
    public static func liveUpdates(_ c: LiveConfiguration = .default) -> Updates { Updates() }
}
/// What stands in the way of a session: how it is now, and then each time that it changes.
struct Told<D: Sendable>: Sendable {
    static func make(_ now: @escaping @Sendable () -> D) -> AsyncStream<D>.Iterator {
        AsyncStream<D> { c in
            let id = Satellites.hear { _ = c.yield(now()) }
            c.onTermination = { _ in DispatchQueue.main.async { Satellites.ears[id] = nil } }
            _ = c.yield(now())
        }.makeAsyncIterator()
    }
}
public final class CLBackgroundActivitySession: NSObject, @unchecked Sendable {
    public struct Diagnostic: Sendable {
        public let authorizationDenied = Satellites.status == .denied, authorizationDeniedGlobally = false, authorizationRestricted = Satellites.status == .restricted, authorizationRequestInProgress = Satellites.status == .notDetermined, insufficientlyInUse = false, serviceSessionRequired = false
    }
    public final class Diagnostics: AsyncSequence, Sendable {
        public typealias Element = Diagnostic
        public typealias Failure = any Error
        public struct Iterator: AsyncIteratorProtocol { var own = Told.make { Diagnostic() }; public mutating func next() async throws -> Diagnostic? { await own.next() } }
        public func makeAsyncIterator() -> Iterator { Iterator() }
    }
    public override init() {}
    public var diagnostics: Diagnostics { Diagnostics() }
    public func invalidate() {}
}
public final class CLServiceSession: NSObject, @unchecked Sendable {
    public enum AuthorizationRequirement: Int, Sendable { case none, whenInUse, always }
    public struct Diagnostic: Sendable {
        public let authorizationDenied = Satellites.status == .denied, authorizationDeniedGlobally = false, authorizationRestricted = Satellites.status == .restricted, authorizationRequestInProgress = Satellites.status == .notDetermined, insufficientlyInUse = false, serviceSessionRequired = false
        public let alwaysAuthorizationDenied: Bool, fullAccuracyDenied = false
    }
    public final class Diagnostics: AsyncSequence, Sendable {
        public typealias Element = Diagnostic
        public typealias Failure = any Error
        let always: Bool
        init(_ a: Bool) { always = a }
        public struct Iterator: AsyncIteratorProtocol { var own: AsyncStream<Diagnostic>.Iterator; public mutating func next() async throws -> Diagnostic? { await own.next() } }
        public func makeAsyncIterator() -> Iterator { let a = always; return Iterator(own: Told.make { Diagnostic(alwaysAuthorizationDenied: a && Satellites.status != .authorizedAlways && Satellites.status != .notDetermined) }) }
    }
    private let needs: AuthorizationRequirement
    public var diagnostics: Diagnostics { Diagnostics(needs == .always) }
    public init(authorization a: AuthorizationRequirement) { needs = a; super.init(); if a != .none { Satellites.ask(always: a == .always) } }
    public convenience init(authorization a: AuthorizationRequirement, fullAccuracyPurposeKey: String) { self.init(authorization: a) }
    public func invalidate() {}
}

public protocol CLCondition: Sendable {}
public actor CLMonitor {
    public struct CircularGeographicCondition: CLCondition, Hashable { public let center: CLLocationCoordinate2D, radius: CLLocationDistance; public init(center: CLLocationCoordinate2D, radius: CLLocationDistance) { (self.center, self.radius) = (center, radius) }
        public static func == (a: Self, b: Self) -> Bool { a.center.latitude == b.center.latitude && a.center.longitude == b.center.longitude && a.radius == b.radius }
        public func hash(into h: inout Hasher) { h.combine(center.latitude); h.combine(center.longitude); h.combine(radius) }
    }
    public struct BeaconIdentityCondition: CLCondition, Hashable { public let uuid: UUID, major: CLBeaconMajorValue?, minor: CLBeaconMinorValue?; public init(uuid: UUID, major: CLBeaconMajorValue? = nil, minor: CLBeaconMinorValue? = nil) { (self.uuid, self.major, self.minor) = (uuid, major, minor) } }
    public struct Event: Sendable {
        public enum State: Int, Sendable { case unknown, satisfied, unsatisfied, unmonitored }
        public let identifier: String, state: State, date: Date, refinement: (any CLCondition)? = nil
        /// No beacon is ever near a phone in a simulator.
        public var conditionUnsupported: Bool { isBeacon }
        public var authorizationDenied: Bool { Satellites.status == .denied }
        public var authorizationRestricted: Bool { Satellites.status == .restricted }
        public var authorizationRequestInProgress: Bool { Satellites.status == .notDetermined }
        public let authorizationDeniedGlobally = false, accuracyLimited = false, conditionLimitExceeded: Bool, insufficientlyInUse = false, persistenceUnavailable = false, serviceSessionRequired = false
        let isBeacon: Bool
    }
    public struct Record: Sendable { public let condition: any CLCondition, lastEvent: Event }
    public struct Events: AsyncSequence, Sendable {
        public typealias Element = Event
        public typealias Failure = any Error
        let own: AsyncStream<Event>
        public struct AsyncIterator: AsyncIteratorProtocol { var own: AsyncStream<Event>.Iterator; public mutating func next() async throws -> Event? { await own.next() } }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(own: own.makeAsyncIterator()) }
    }
    public nonisolated let name: String
    private var records: [String: Record] = [:], order: [String] = []
    public nonisolated let events: Events
    private nonisolated let out: AsyncStream<Event>.Continuation
    public init(_ name: String) async {
        self.name = name
        let (s, c) = AsyncStream<Event>.makeStream()
        (events, out) = (Events(own: s), c)
        _ = Satellites.hear { [weak self] in Task { await self?.look() } }
    }
    public var identifiers: [String] { order }
    public func add(_ c: any CLCondition, identifier: String, assuming s: Event.State = .unknown) {
        if records[identifier] == nil { order.append(identifier) }
        records[identifier] = Record(condition: c, lastEvent: Event(identifier: identifier, state: s, date: Date(), conditionLimitExceeded: order.count > 20, isBeacon: c is BeaconIdentityCondition))
        look()
    }
    public func remove(_ identifier: String) { records[identifier] = nil; order.removeAll { $0 == identifier } }
    public func record(for identifier: String) -> Record? { records[identifier] }
    private func look() {
        guard Satellites.mayKnow, let here = Satellites.location else { return }
        for id in order {
            guard let r = records[id], let c = r.condition as? CircularGeographicCondition else { continue }
            let s: Event.State = CLLocation.geodesic(here.coordinate, c.center) <= c.radius ? .satisfied : .unsatisfied
            guard s != r.lastEvent.state else { continue }
            let e = Event(identifier: id, state: s, date: Date(), conditionLimitExceeded: false, isBeacon: false)
            records[id] = Record(condition: c, lastEvent: e)
            out.yield(e)
        }
    }
}
