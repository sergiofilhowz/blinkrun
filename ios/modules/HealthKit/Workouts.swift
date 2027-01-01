import CoreLocation
import Foundation

// A workout as it goes on. Nothing measures anything meanwhile: what comes of it is the time, and what the app puts there itself.

@_foreign("HKWorkoutSessionState") public enum HKWorkoutSessionState: Int, Sendable { case notStarted = 1, running, ended, paused, prepared, stopped }
@_foreign("HKWorkoutSessionType") public enum HKWorkoutSessionType: Int, Sendable { case primary, mirrored }
public protocol HKWorkoutSessionDelegate: NSObjectProtocol, Sendable {
    func workoutSession(_ s: HKWorkoutSession, didChangeTo to: HKWorkoutSessionState, from: HKWorkoutSessionState, date: Date)
    func workoutSession(_ s: HKWorkoutSession, didFailWithError e: any Error)
    func workoutSession(_ s: HKWorkoutSession, didGenerate e: HKWorkoutEvent)
    func workoutSession(_ s: HKWorkoutSession, didBeginActivityWith c: HKWorkoutConfiguration, date: Date)
    func workoutSession(_ s: HKWorkoutSession, didEndActivityWith c: HKWorkoutConfiguration, date: Date)
    func workoutSession(_ s: HKWorkoutSession, didReceiveDataFromRemoteWorkoutSession d: [Data])
    func workoutSession(_ s: HKWorkoutSession, didDisconnectFromRemoteDeviceWithError e: (any Error)?)
}
extension HKWorkoutSessionDelegate {
    public func workoutSession(_ s: HKWorkoutSession, didGenerate e: HKWorkoutEvent) {}
    public func workoutSession(_ s: HKWorkoutSession, didBeginActivityWith c: HKWorkoutConfiguration, date: Date) {}
    public func workoutSession(_ s: HKWorkoutSession, didEndActivityWith c: HKWorkoutConfiguration, date: Date) {}
    public func workoutSession(_ s: HKWorkoutSession, didReceiveDataFromRemoteWorkoutSession d: [Data]) {}
    public func workoutSession(_ s: HKWorkoutSession, didDisconnectFromRemoteDeviceWithError e: (any Error)?) {}
}
open class HKWorkoutSession: NSObject, @unchecked Sendable {
    public let workoutConfiguration: HKWorkoutConfiguration
    private let store: HKHealthStore
    open weak var delegate: (any HKWorkoutSessionDelegate)?
    open private(set) var state = HKWorkoutSessionState.notStarted, startDate: Date?, endDate: Date?
    open var type: HKWorkoutSessionType { .primary }
    private lazy var builder = HKLiveWorkoutBuilder(healthStore: store, configuration: workoutConfiguration, device: .local())
    public init(healthStore: HKHealthStore, configuration: HKWorkoutConfiguration) throws { (store, workoutConfiguration) = (healthStore, configuration.copy() as! HKWorkoutConfiguration); super.init(); _noted("no sensor measures a workout here: it has only the samples that the app puts there itself") }
    open func associatedWorkoutBuilder() -> HKLiveWorkoutBuilder { builder }
    private func go(_ to: HKWorkoutSessionState, _ at: Date, _ event: HKWorkoutEventType? = nil) {
        let from = state
        guard from != to, from != .ended else { return }
        state = to
        if to == .running, startDate == nil { startDate = at }
        if to == .ended { endDate = endDate ?? at } else if to == .stopped { endDate = at }
        let e = event.map { HKWorkoutEvent(type: $0, dateInterval: DateInterval(start: at, duration: 0), metadata: nil) }
        if let e { builder.happened(e) }
        Shelf.shared.queue.async { [self] in delegate?.workoutSession(self, didChangeTo: to, from: from, date: at); if let e { delegate?.workoutSession(self, didGenerate: e) } }
    }
    open func prepare() { go(.prepared, Date()) }
    open func startActivity(with d: Date?) { go(.running, d ?? Date()) }
    open func stopActivity(with d: Date?) { go(.stopped, d ?? Date()) }
    open func pause() { if state == .running { go(.paused, Date(), .pause) } }
    open func resume() { if state == .paused { go(.running, Date(), .resume) } }
    open func end() { go(.ended, Date()) }
    open func startMirroringToCompanionDevice(completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { Shelf.shared.queue.async { f(false, HKError.said(.unknownError, "No paired device")) } }
    open func startMirroringToCompanionDevice() async throws { throw HKError.said(.unknownError, "No paired device") }
}
open class HKWorkoutBuilder: NSObject, @unchecked Sendable {
    public let workoutConfiguration: HKWorkoutConfiguration, device: HKDevice?
    let store: HKHealthStore
    open private(set) var startDate: Date?, endDate: Date?, metadata: [String: Any] = [:], workoutEvents: [HKWorkoutEvent] = [], workoutActivities: [HKWorkoutActivity] = []
    private var samples: [HKSample] = [], isOver = false
    private let lock = NSRecursiveLock()
    public init(healthStore: HKHealthStore, configuration: HKWorkoutConfiguration, device: HKDevice?) { (store, workoutConfiguration, self.device) = (healthStore, configuration, device) }
    fileprivate func happened(_ e: HKWorkoutEvent) { lock.withLock { workoutEvents.append(e) }; told(nil) }
    fileprivate func told(_ types: Set<HKSampleType>?) {}
    private func answer(_ f: @escaping @Sendable (Bool, (any Error)?) -> Void, _ what: @escaping () throws -> Void) { Shelf.shared.queue.async { do { try what(); f(true, nil) } catch { f(false, error) } } }
    private func begin(_ d: Date) throws { try lock.withLock { guard startDate == nil, !isOver else { throw HKError.said(.errorInvalidArgument, "Unable to begin collection: it has already begun") }; startDate = d } }
    private func ready() throws { guard startDate != nil, !isOver else { throw HKError.said(.errorInvalidArgument, "The workout builder hasn't begun collection, or has finished") } }
    private func put(_ s: [HKSample]) throws { try ready(); lock.withLock { samples += s }; told(Set(s.map(\.sampleType))) }
    private func finish() throws -> HKWorkout {
        try ready()
        guard let a = startDate, let b = endDate else { throw HKError.said(.errorInvalidArgument, "Collection hasn't ended") }
        func sum(_ t: [HKQuantityTypeIdentifier]) -> HKQuantity? { t.lazy.compactMap { self.statistics(for: HKQuantityType($0))?.sumQuantity() }.first }
        let w = HKWorkout(workoutConfiguration.activityType, a, b, events: workoutEvents.isEmpty ? nil : workoutEvents, duration: nil, energy: sum([.activeEnergyBurned]), distance: sum([.distanceWalkingRunning, .distanceCycling, .distanceSwimming, .distanceWheelchair, .distanceDownhillSnowSports, .distanceRowing, .distancePaddleSports]), strokes: sum([.swimmingStrokeCount]), flights: sum([.flightsClimbed]), device: device, metadata: metadata.isEmpty ? nil : metadata)
        w.workoutActivities = workoutActivities.isEmpty ? [HKWorkoutActivity(workoutConfiguration: workoutConfiguration, start: a, end: b, metadata: nil)] : workoutActivities
        guard store.authorizationStatus(for: .workoutType()) == .sharingAuthorized else { throw HKError.said(.errorAuthorizationDenied, "Not authorized") }
        Shelf.shared.add([w])
        if !samples.isEmpty { Shelf.shared.add(samples, of: w.uuid) }
        isOver = true
        return w
    }
    open func beginCollection(withStart d: Date, completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { answer(f) { try self.begin(d) } }
    open func beginCollection(at d: Date) async throws { try begin(d) }
    open func add(_ s: [HKSample], completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { answer(f) { try self.put(s) } }
    open func addSamples(_ s: [HKSample]) async throws { try put(s) }
    open func addWorkoutEvents(_ e: [HKWorkoutEvent], completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { answer(f) { try self.ready(); for e in e { self.happened(e) } } }
    open func addWorkoutEvents(_ e: [HKWorkoutEvent]) async throws { try ready(); for e in e { happened(e) } }
    open func addMetadata(_ m: [String: Any], completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { answer(f) { self.lock.withLock { self.metadata.merge(m) { $1 } } } }
    open func addMetadata(_ m: [String: Any]) async throws { lock.withLock { metadata.merge(m) { $1 } } }
    open func addWorkoutActivity(_ a: HKWorkoutActivity, completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { answer(f) { self.lock.withLock { self.workoutActivities.append(a) } } }
    open func addWorkoutActivity(_ a: HKWorkoutActivity) async throws { lock.withLock { workoutActivities.append(a) } }
    open func endCollection(withEnd d: Date, completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { answer(f) { try self.ready(); self.endDate = d } }
    open func endCollection(at d: Date) async throws { try ready(); endDate = d }
    open func finishWorkout(completion f: @escaping @Sendable (HKWorkout?, (any Error)?) -> Void) { Shelf.shared.queue.async { do { f(try self.finish(), nil) } catch { f(nil, error) } } }
    open func finishWorkout() async throws -> HKWorkout? { try finish() }
    open func discardWorkout() { isOver = true }
    open func elapsedTime(at d: Date) -> TimeInterval { startDate.map { a in HKWorkout.moving(workoutEvents, a, Swift.min(d, endDate ?? d)) } ?? 0 }
    open func statistics(for t: HKQuantityType) -> HKStatistics? { lock.withLock { let s = samples.compactMap { $0 as? HKQuantitySample }.filter { $0.quantityType == t }; return s.isEmpty ? nil : HKStatistics(t, s, s.map(\.startDate).min()!, s.map(\.endDate).max()!, [.cumulativeSum, .discreteAverage, .discreteMin, .discreteMax, .mostRecent, .duration]) } }
    open var allStatistics: [HKQuantityType: HKStatistics] { Dictionary(uniqueKeysWithValues: Set(samples.compactMap { ($0 as? HKQuantitySample)?.quantityType }).compactMap { t in statistics(for: t).map { (t, $0) } }) }
    open func seriesBuilder(for t: HKSeriesType) -> HKSeriesBuilder? { t.identifier == HKWorkoutRouteTypeIdentifier ? HKWorkoutRouteBuilder(healthStore: store, device: device) : nil }
}
public protocol HKLiveWorkoutBuilderDelegate: NSObjectProtocol, Sendable {
    func workoutBuilder(_ b: HKLiveWorkoutBuilder, didCollectDataOf t: Set<HKSampleType>)
    func workoutBuilderDidCollectEvent(_ b: HKLiveWorkoutBuilder)
}
open class HKLiveWorkoutBuilder: HKWorkoutBuilder, @unchecked Sendable {
    open weak var delegate: (any HKLiveWorkoutBuilderDelegate)?
    open var dataSource: HKLiveWorkoutDataSource?, shouldCollectWorkoutEvents = true
    open var elapsedTime: TimeInterval { elapsedTime(at: Date()) }
    fileprivate override func told(_ types: Set<HKSampleType>?) { Shelf.shared.queue.async { [self] in if let types { delegate?.workoutBuilder(self, didCollectDataOf: types) } else { delegate?.workoutBuilderDidCollectEvent(self) } } }
}
open class HKLiveWorkoutDataSource: NSObject, @unchecked Sendable {
    open private(set) var typesToCollect: Set<HKQuantityType>
    public init(healthStore: HKHealthStore, workoutConfiguration c: HKWorkoutConfiguration?) { typesToCollect = Set(([.heartRate, .activeEnergyBurned, .basalEnergyBurned] + (c.map { $0.activityType == .cycling ? [.distanceCycling] : [.running, .walking, .hiking].contains($0.activityType) ? [.distanceWalkingRunning] : [] } ?? [])).map { HKQuantityType($0) }) }
    open func enableCollection(for t: HKQuantityType, predicate: NSPredicate?) { typesToCollect.insert(t) }
    open func disableCollection(for t: HKQuantityType) { typesToCollect.remove(t) }
}
open class HKSeriesBuilder: NSObject, @unchecked Sendable { open func discard() {} }
open class HKWorkoutRouteBuilder: HKSeriesBuilder, @unchecked Sendable {
    private let store: HKHealthStore
    private var places: [CLLocation] = []
    public init(healthStore: HKHealthStore, device: HKDevice?) { store = healthStore }
    open func insertRouteData(_ p: [CLLocation], completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { places += p; Shelf.shared.queue.async { f(true, nil) } }
    open func insertRouteData(_ p: [CLLocation]) async throws { places += p }
    private func finish(_ w: HKWorkout, _ m: [String: Any]?) throws -> HKWorkoutRoute { guard !places.isEmpty else { throw HKError.said(.errorNoData, "No route data was inserted") }; let r = HKWorkoutRoute(places, metadata: m); Shelf.shared.add([r], of: w.uuid); return r }
    open func finishRoute(with w: HKWorkout, metadata m: [String: Any]?, completion f: @escaping @Sendable (HKWorkoutRoute?, (any Error)?) -> Void) { Shelf.shared.queue.async { do { f(try self.finish(w, m), nil) } catch { f(nil, error) } } }
    open func finishRoute(with w: HKWorkout, metadata m: [String: Any]?) async throws -> HKWorkoutRoute { try finish(w, m) }
}
