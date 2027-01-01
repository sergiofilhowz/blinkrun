import CoreLocation
import Foundation

// Questions to the phone's health, by a handler or as `await`, and what many amounts come to.

@_foreign("HKQueryOptions") public struct HKQueryOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let strictStartDate = Self(rawValue: 1), strictEndDate = Self(rawValue: 2) }
open class HKQuery: NSObject, @unchecked Sendable {
    public let predicate: NSPredicate?
    let types: [HKObjectType]
    var isStopped = false
    open var objectType: HKObjectType? { types.first }
    init(_ t: [HKObjectType], _ p: NSPredicate?) { (types, predicate) = (t, p); super.init() }
    func start() { unready("the query \(type(of: self))") }
    func changed() {}
    /// Of every type that it asks for somebody must have been asked.
    static func refused(_ t: [HKObjectType]) -> HKError? { t.allSatisfy(HKHealthStore.wasAsked) ? nil : .said(.errorAuthorizationNotDetermined, "Authorization not determined") }
    static func found(_ d: [(HKObjectType, NSPredicate?)], limit: Int, sort: [NSSortDescriptor]?) -> [HKSample] {
        var all = d.flatMap { Shelf.shared.find($0.0, $0.1) }
        if let sort, !sort.isEmpty { all = (all as NSArray).sortedArray(using: sort) as! [HKSample] }
        return limit > 0 ? Array(all.prefix(limit)) : all
    }

    // MARK: Which

    private class func sample(_ f: @escaping @Sendable (HKSample) -> Bool) -> NSPredicate { NSPredicate { o, _ in (o as? HKSample).map(f) ?? false } }
    private static func holds(_ c: ComparisonResult, _ op: NSComparisonPredicate.Operator) -> Bool { switch op { case .lessThan: c == .orderedAscending; case .lessThanOrEqualTo: c != .orderedDescending; case .greaterThan: c == .orderedDescending; case .greaterThanOrEqualTo: c != .orderedAscending; case .equalTo: c == .orderedSame; case .notEqualTo: c != .orderedSame; default: unready("a question of health by the operator \(op)") } }
    private static func order(_ a: Double, _ b: Double) -> ComparisonResult { a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame }
    open class func predicateForSamples(withStart a: Date?, end b: Date?, options o: HKQueryOptions = []) -> NSPredicate {
        sample { s in (a == nil || (o.contains(.strictStartDate) ? s.startDate >= a! : s.endDate >= a!)) && (b == nil || (o.contains(.strictEndDate) ? s.endDate <= b! : s.startDate < b!)) }
    }
    open class func predicateForObject(with u: UUID) -> NSPredicate { sample { $0.uuid == u } }
    open class func predicateForObjects(with u: Set<UUID>) -> NSPredicate { sample { u.contains($0.uuid) } }
    open class func predicateForObjects(from s: HKSource) -> NSPredicate { sample { $0.source == s } }
    open class func predicateForObjects(from s: Set<HKSource>) -> NSPredicate { sample { s.contains($0.source) } }
    open class func predicateForObjects(from d: Set<HKDevice>) -> NSPredicate { sample { s in d.contains { $0.name == s.device?.name } } }
    open class func predicateForObjects(from w: HKWorkout) -> NSPredicate { sample { Shelf.shared.isOf($0, w.uuid) } }
    open class func predicateForWorkoutEffortSamplesRelated(workout w: HKWorkout, activity a: HKWorkoutActivity?) -> NSPredicate { let of = a?.uuid ?? w.uuid; return sample { Shelf.shared.isOf($0, of) } }
    open class func predicateForObjectsWithNoCorrelation() -> NSPredicate { NSPredicate(value: true) }
    open class func predicateForObjects(withMetadataKey k: String) -> NSPredicate { sample { $0.metadata?[k] != nil } }
    open class func predicateForObjects(withMetadataKey k: String, allowedValues v: [Any]) -> NSPredicate { nonisolated(unsafe) let v = v.compactMap { $0 as? AnyHashable }; return sample { s in (s.metadata?[k] as? AnyHashable).map { v.contains($0) } ?? false } }
    open class func predicateForObjects(withMetadataKey k: String, operatorType op: NSComparisonPredicate.Operator, value v: Any) -> NSPredicate {
        nonisolated(unsafe) let v = v
        return sample { s in
            guard let m = s.metadata?[k] else { return false }
            if let a = m as? HKQuantity, let b = v as? HKQuantity { return holds(a.compare(b), op) }
            if let a = m as? String, let b = v as? String { return holds(a.compare(b), op) }
            if let a = m as? Date, let b = v as? Date { return holds(a.compare(b), op) }
            return (m as? NSNumber).flatMap { a in (v as? NSNumber).map { holds(order(a.doubleValue, $0.doubleValue), op) } } ?? false
        }
    }
    open class func predicateForQuantitySamples(with op: NSComparisonPredicate.Operator, quantity q: HKQuantity) -> NSPredicate { sample { ($0 as? HKQuantitySample).map { holds($0.quantity.compare(q), op) } ?? false } }
    open class func predicateForCategorySamples(with op: NSComparisonPredicate.Operator, value v: Int) -> NSPredicate { sample { ($0 as? HKCategorySample).map { holds(order(Double($0.value), Double(v)), op) } ?? false } }
    open class func predicateForCategorySamples(equalTo v: Set<Int>) -> NSPredicate { sample { ($0 as? HKCategorySample).map { v.contains($0.value) } ?? false } }
    open class func predicateForWorkouts(with a: HKWorkoutActivityType) -> NSPredicate { sample { ($0 as? HKWorkout)?.workoutActivityType == a } }
    open class func predicateForWorkouts(with op: NSComparisonPredicate.Operator, duration d: TimeInterval) -> NSPredicate { sample { ($0 as? HKWorkout).map { holds(order($0.duration, d), op) } ?? false } }
    open class func predicateForWorkouts(with op: NSComparisonPredicate.Operator, totalEnergyBurned q: HKQuantity) -> NSPredicate { sample { ($0 as? HKWorkout)?.totalEnergyBurned.map { holds($0.compare(q), op) } ?? false } }
    open class func predicateForWorkouts(with op: NSComparisonPredicate.Operator, totalDistance q: HKQuantity) -> NSPredicate { sample { ($0 as? HKWorkout)?.totalDistance.map { holds($0.compare(q), op) } ?? false } }
    open class func predicateForActivitySummary(with d: DateComponents) -> NSPredicate { NSPredicate(value: true) }
    open class func predicate(forActivitySummariesBetweenStart a: DateComponents, end b: DateComponents) -> NSPredicate { NSPredicate(value: true) }
}
open class HKQueryDescriptor: NSObject, @unchecked Sendable { public let sampleType: HKSampleType, predicate: NSPredicate?; public init(sampleType: HKSampleType, predicate: NSPredicate?) { (self.sampleType, self.predicate) = (sampleType, predicate) } }
open class HKSampleQuery: HKQuery, @unchecked Sendable {
    public let limit: Int, sortDescriptors: [NSSortDescriptor]?
    private let asked: [(HKObjectType, NSPredicate?)], done: @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void
    private init(_ a: [(HKObjectType, NSPredicate?)], _ limit: Int, _ sort: [NSSortDescriptor]?, _ f: @escaping @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) { (asked, self.limit, sortDescriptors, done) = (a, limit, sort, f); super.init(a.map { $0.0 }, a.first?.1) }
    public convenience init(sampleType t: HKSampleType, predicate: NSPredicate?, limit: Int, sortDescriptors: [NSSortDescriptor]?, resultsHandler: @escaping @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) { self.init([(t, predicate)], limit, sortDescriptors, resultsHandler) }
    public convenience init(queryDescriptors q: [HKQueryDescriptor], limit: Int, resultsHandler: @escaping @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) { self.init(q.map { ($0.sampleType, $0.predicate) }, limit, nil, resultsHandler) }
    public convenience init(queryDescriptors q: [HKQueryDescriptor], limit: Int, sortDescriptors: [NSSortDescriptor], resultsHandler: @escaping @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) { self.init(q.map { ($0.sampleType, $0.predicate) }, limit, sortDescriptors, resultsHandler) }
    override func start() { if let e = Self.refused(types) { done(self, nil, e) } else { done(self, Self.found(asked, limit: limit, sort: sortDescriptors), nil) } }
}
/// How far somebody has read: a number of changes
open class HKQueryAnchor: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let at: Int
    public init(fromValue v: Int) { at = v }
    public required init?(coder c: NSCoder) { at = c.decodeInteger(forKey: "rowid") }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(at, forKey: "rowid") }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? HKQueryAnchor)?.at == at }
    open override var hash: Int { at }
}
open class HKAnchoredObjectQuery: HKQuery, @unchecked Sendable {
    public typealias Handler = @Sendable (HKAnchoredObjectQuery, [HKSample]?, [HKDeletedObject]?, HKQueryAnchor?, (any Error)?) -> Void
    private let asked: [(HKObjectType, NSPredicate?)], limit: Int, done: Handler
    private var at: Int
    open var updateHandler: Handler?
    private init(_ a: [(HKObjectType, NSPredicate?)], _ anchor: HKQueryAnchor?, _ limit: Int, _ f: @escaping Handler) { (asked, at, self.limit, done) = (a, anchor?.at ?? 0, limit, f); super.init(a.map { $0.0 }, a.first?.1) }
    public convenience init(type t: HKSampleType, predicate: NSPredicate?, anchor: HKQueryAnchor?, limit: Int, resultsHandler: @escaping Handler) { self.init([(t, predicate)], anchor, limit, resultsHandler) }
    public convenience init(queryDescriptors q: [HKQueryDescriptor], anchor: HKQueryAnchor?, limit: Int, resultsHandler: @escaping Handler) { self.init(q.map { ($0.sampleType, $0.predicate) }, anchor, limit, resultsHandler) }
    static func news(_ asked: [(HKObjectType, NSPredicate?)], after: Int, limit: Int) -> ([HKSample], [HKDeletedObject], Int) { let all = asked.flatMap { Shelf.shared.find($0.0, $0.1, after: after) }; return (limit > 0 ? Array(all.prefix(limit)) : all, asked.flatMap { Shelf.shared.lost($0.0, after: after) }, Shelf.shared.now) }
    override func start() {
        if let e = Self.refused(types) { return done(self, nil, nil, nil, e) }
        let n = Self.news(asked, after: at, limit: limit)
        at = n.2
        if updateHandler != nil, !isStopped { Shelf.shared.listen(self) }
        done(self, n.0, n.1, HKQueryAnchor(fromValue: at), nil)
    }
    override func changed() { let n = Self.news(asked, after: at, limit: 0); at = n.2; if !n.0.isEmpty || !n.1.isEmpty { updateHandler?(self, n.0, n.1, HKQueryAnchor(fromValue: at), nil) } }
}
public typealias HKObserverQueryCompletionHandler = @Sendable () -> Void
open class HKObserverQuery: HKQuery, @unchecked Sendable {
    private let one: (@Sendable (HKObserverQuery, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void)?, many: (@Sendable (HKObserverQuery, Set<HKSampleType>?, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void)?
    public init(sampleType t: HKSampleType, predicate: NSPredicate?, updateHandler: @escaping @Sendable (HKObserverQuery, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void) { (one, many) = (updateHandler, nil); super.init([t], predicate) }
    public init(queryDescriptors q: [HKQueryDescriptor], updateHandler: @escaping @Sendable (HKObserverQuery, Set<HKSampleType>?, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void) { (one, many) = (nil, updateHandler); super.init(q.map(\.sampleType), q.first?.predicate) }
    private func tell(_ e: (any Error)?) { one?(self, {}, e); many?(self, e == nil ? Set(types.compactMap { $0 as? HKSampleType }) : nil, {}, e) }
    override func start() { if let e = Self.refused(types) { return tell(e) }; if !isStopped { Shelf.shared.listen(self) }; tell(nil) }
    override func changed() { tell(nil) }
}
open class HKSourceQuery: HKQuery, @unchecked Sendable {
    private let done: @Sendable (HKSourceQuery, Set<HKSource>?, (any Error)?) -> Void
    public init(sampleType t: HKSampleType, samplePredicate: NSPredicate?, completionHandler: @escaping @Sendable (HKSourceQuery, Set<HKSource>?, (any Error)?) -> Void) { done = completionHandler; super.init([t], samplePredicate) }
    override func start() { if let e = Self.refused(types) { done(self, nil, e) } else { done(self, Set(Shelf.shared.find(types[0], predicate).map(\.source)), nil) } }
}
open class HKCorrelationQuery: HKQuery, @unchecked Sendable {
    public let samplePredicates: [HKSampleType: NSPredicate]?
    open var correlationType: HKCorrelationType { types[0] as! HKCorrelationType }
    private let done: @Sendable (HKCorrelationQuery, [HKCorrelation]?, (any Error)?) -> Void
    public init(type t: HKCorrelationType, predicate: NSPredicate?, samplePredicates: [HKSampleType: NSPredicate]?, completion: @escaping @Sendable (HKCorrelationQuery, [HKCorrelation]?, (any Error)?) -> Void) { (self.samplePredicates, done) = (samplePredicates, completion); super.init([t], predicate) }
    override func start() { let p = samplePredicates; done(self, Shelf.shared.find(types[0], predicate).compactMap { $0 as? HKCorrelation }.filter { c in p?.allSatisfy { t, p in c.objects(for: t).contains { p.evaluate(with: $0) } } ?? true }, nil) }
}
/// No watch has filled any ring.
open class HKActivitySummaryQuery: HKQuery, @unchecked Sendable {
    private let done: @Sendable (HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void
    open var updateHandler: (@Sendable (HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void)?
    public init(predicate: NSPredicate?, resultsHandler: @escaping @Sendable (HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void) { done = resultsHandler; super.init([HKObjectType.activitySummaryType()], predicate) }
    override func start() { if let e = Self.refused(types) { done(self, nil, e) } else { done(self, [], nil) } }
}
open class HKWorkoutRouteQuery: HKQuery, @unchecked Sendable {
    private let route: HKWorkoutRoute, done: @Sendable (HKWorkoutRouteQuery, [CLLocation]?, Bool, (any Error)?) -> Void
    public init(route: HKWorkoutRoute, dataHandler: @escaping @Sendable (HKWorkoutRouteQuery, [CLLocation]?, Bool, (any Error)?) -> Void) { (self.route, done) = (route, dataHandler); super.init([HKSeriesType.workoutRoute()], nil) }
    override func start() { done(self, route.places, true, nil) }
}

// MARK: What many come to

@_foreign("HKStatisticsOptions") public struct HKStatisticsOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let separateBySource = Self(rawValue: 1), discreteAverage = Self(rawValue: 2), discreteMin = Self(rawValue: 4), discreteMax = Self(rawValue: 8), cumulativeSum = Self(rawValue: 16), mostRecent = Self(rawValue: 32), discreteMostRecent = Self(rawValue: 32), duration = Self(rawValue: 64) }
open class HKStatistics: NSObject, NSCopying, @unchecked Sendable {
    public let quantityType: HKQuantityType, startDate: Date, endDate: Date
    open var sources: [HKSource]? { bySource ? Array(Set(samples.map(\.0.source))) : nil }
    private let samples: [(HKQuantitySample, Double)], options: HKStatisticsOptions
    private var bySource: Bool { options.contains(.separateBySource) }
    /// Each with how much of it lies in this time: what went on before or after is counted there.
    init(_ t: HKQuantityType, _ s: [HKQuantitySample], _ a: Date, _ b: Date, _ o: HKStatisticsOptions, parts: Bool = false) {
        (quantityType, startDate, endDate, options) = (t, a, b, o)
        samples = s.map { s in
            let d = s.endDate.timeIntervalSince(s.startDate)
            return (s, parts && d > 0 ? max(0, min(b, s.endDate).timeIntervalSince(max(a, s.startDate))) / d : 1)
        }
    }
    static func check(_ t: HKQuantityType, _ o: HKStatisticsOptions) {
        let sum = t.aggregationStyle == .cumulative, wrong: String? = sum ? (o.contains(.discreteAverage) ? "HKStatisticsOptionDiscreteAverage" : o.contains(.discreteMin) ? "HKStatisticsOptionDiscreteMin" : o.contains(.discreteMax) ? "HKStatisticsOptionDiscreteMax" : nil) : o.contains(.cumulativeSum) ? "HKStatisticsOptionCumulativeSum" : nil
        if let wrong { preconditionFailure("*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Statistics option \(wrong) is not compatible with \(sum ? "cumulative" : "discrete") data type \(t.identifier)'") }
    }
    private var isSum: Bool { quantityType.aggregationStyle == .cumulative }
    private func number(_ f: ([(Double, Double)]) -> Double) -> HKQuantity? { let u = quantityType.unit; return samples.isEmpty ? nil : HKQuantity(unit: u, doubleValue: f(samples.map { ($0.0.quantity.doubleValue(for: u), $0.1) })) }
    private func ours(_ s: HKSource) -> Bool { bySource && samples.contains { $0.0.source == s } }
    open func sumQuantity() -> HKQuantity? { isSum && options.contains(.cumulativeSum) ? number { $0.reduce(0) { $0 + $1.0 * $1.1 } } : nil }
    open func averageQuantity() -> HKQuantity? {
        guard !isSum, options.contains(.discreteAverage) else { return nil }
        // Loudness: the one that would bring as much sound in the same time
        if quantityType.aggregationStyle == .discreteEquivalentContinuousLevel { let d = samples.map { max($0.0.endDate.timeIntervalSince($0.0.startDate), 1e-3) }; return number { v in 10 * log10(zip(v, d).reduce(0) { $0 + pow(10, $1.0.0 / 10) * $1.1 } / d.reduce(0, +)) } }
        return number { $0.reduce(0) { $0 + $1.0 } / Double($0.count) }
    }
    open func minimumQuantity() -> HKQuantity? { !isSum && options.contains(.discreteMin) ? number { $0.map { $0.0 }.min()! } : nil }
    open func maximumQuantity() -> HKQuantity? { !isSum && options.contains(.discreteMax) ? number { $0.map { $0.0 }.max()! } : nil }
    private var last: HKQuantitySample? { options.contains(.mostRecent) ? samples.map(\.0).max { $0.endDate < $1.endDate } : nil }
    open func mostRecentQuantity() -> HKQuantity? { last?.quantity }
    open func mostRecentQuantityDateInterval() -> DateInterval? { last.map { DateInterval(start: $0.startDate, end: $0.endDate) } }
    open func duration() -> HKQuantity? { options.contains(.duration) ? HKQuantity(unit: .second(), doubleValue: samples.reduce(0) { $0 + $1.0.endDate.timeIntervalSince($1.0.startDate) * $1.1 }) : nil }
    open func sumQuantity(for s: HKSource) -> HKQuantity? { ours(s) ? sumQuantity() : nil }
    open func averageQuantity(for s: HKSource) -> HKQuantity? { ours(s) ? averageQuantity() : nil }
    open func minimumQuantity(for s: HKSource) -> HKQuantity? { ours(s) ? minimumQuantity() : nil }
    open func maximumQuantity(for s: HKSource) -> HKQuantity? { ours(s) ? maximumQuantity() : nil }
    open func mostRecentQuantity(for s: HKSource) -> HKQuantity? { ours(s) ? mostRecentQuantity() : nil }
    open func duration(for s: HKSource) -> HKQuantity? { ours(s) ? duration() : nil }
    public func copy(with: NSZone? = nil) -> Any { self }
    static func of(_ t: HKQuantityType, _ p: NSPredicate?, _ o: HKStatisticsOptions) throws -> HKStatistics {
        if let e = HKQuery.refused([t]) { throw e }
        let s = Shelf.shared.find(t, p).compactMap { $0 as? HKQuantitySample }
        guard let a = s.map(\.startDate).min(), let b = s.map(\.endDate).max() else { throw HKError.said(.errorNoData, "No data available for the specified predicate.") }
        return HKStatistics(t, s, a, b, o)
    }
}
open class HKStatisticsQuery: HKQuery, @unchecked Sendable {
    private let options: HKStatisticsOptions, done: @Sendable (HKStatisticsQuery, HKStatistics?, (any Error)?) -> Void
    public init(quantityType t: HKQuantityType, quantitySamplePredicate: NSPredicate?, options: HKStatisticsOptions = [], completionHandler: @escaping @Sendable (HKStatisticsQuery, HKStatistics?, (any Error)?) -> Void) { HKStatistics.check(t, options); (self.options, done) = (options, completionHandler); super.init([t], quantitySamplePredicate) }
    override func start() { do { done(self, try HKStatistics.of(types[0] as! HKQuantityType, predicate, options), nil) } catch { done(self, nil, error) } }
}
/// A row of times of the same length, and what was in each
open class HKStatisticsCollection: NSObject, @unchecked Sendable {
    private let type: HKQuantityType, options: HKStatisticsOptions, anchor: Date, step: DateComponents, samples: [HKQuantitySample]
    init(_ t: HKQuantityType, _ o: HKStatisticsOptions, _ anchor: Date, _ step: DateComponents, _ s: [HKQuantitySample]) { (type, options, self.anchor, self.step, samples) = (t, o, anchor, step, s) }
    private func start(_ k: Int) -> Date {
        var d = DateComponents()
        (d.year, d.month, d.day, d.hour, d.minute, d.second) = (step.year.map { $0 * k }, step.month.map { $0 * k }, (step.day ?? 0) * k + ((step.weekOfYear ?? 0) + (step.weekOfMonth ?? 0)) * 7 * k, step.hour.map { $0 * k }, step.minute.map { $0 * k }, step.second.map { $0 * k })
        return Calendar.current.date(byAdding: d, to: anchor)!
    }
    /// The number of the one that a moment is in
    private func number(_ t: Date) -> Int {
        let long = start(1).timeIntervalSince(anchor)
        precondition(long > 0, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Invalid interval components'")
        var k = Int((t.timeIntervalSince(anchor) / long).rounded(.down))
        while start(k) > t { k -= 1 }
        while start(k + 1) <= t { k += 1 }
        return k
    }
    private func at(_ k: Int) -> HKStatistics {
        let (a, b) = (start(k), start(k + 1)), sum = type.aggregationStyle == .cumulative
        return HKStatistics(type, samples.filter { s in s.startDate < b && (s.startDate >= a || sum && s.endDate > a) }, a, b, options, parts: sum)
    }
    open func statistics(for d: Date) -> HKStatistics? { at(number(d)) }
    open func enumerateStatistics(from a: Date, to b: Date, with f: @escaping (HKStatistics, UnsafeMutablePointer<ObjCBool>) -> Void) {
        let stop = UnsafeMutablePointer<ObjCBool>.allocate(capacity: 1)
        stop.initialize(to: false)
        defer { stop.deallocate() }
        for k in number(a)...max(number(a), number(b)) { f(at(k), stop); if stop.pointee.boolValue { return } }
    }
    /// Only those that there was something in
    open func statistics() -> [HKStatistics] { Set(samples.flatMap { s in type.aggregationStyle == .cumulative && s.endDate > s.startDate ? Array(number(s.startDate)...number(s.endDate.addingTimeInterval(-1e-6))) : [number(s.startDate)] }).sorted().map(at) }
    open func sources() -> Set<HKSource> { Set(samples.map(\.source)) }
}
open class HKStatisticsCollectionQuery: HKQuery, @unchecked Sendable {
    public let anchorDate: Date, options: HKStatisticsOptions, intervalComponents: DateComponents
    open var initialResultsHandler: (@Sendable (HKStatisticsCollectionQuery, HKStatisticsCollection?, (any Error)?) -> Void)?, statisticsUpdateHandler: (@Sendable (HKStatisticsCollectionQuery, HKStatistics?, HKStatisticsCollection?, (any Error)?) -> Void)?
    public init(quantityType t: HKQuantityType, quantitySamplePredicate: NSPredicate?, options: HKStatisticsOptions = [], anchorDate: Date, intervalComponents: DateComponents) { HKStatistics.check(t, options); (self.options, self.anchorDate, self.intervalComponents) = (options, anchorDate, intervalComponents); super.init([t], quantitySamplePredicate) }
    private var all: HKStatisticsCollection { HKStatisticsCollection(types[0] as! HKQuantityType, options, anchorDate, intervalComponents, Shelf.shared.find(types[0], predicate).compactMap { $0 as? HKQuantitySample }) }
    override func start() {
        if let e = Self.refused(types) { initialResultsHandler?(self, nil, e); return }
        if statisticsUpdateHandler != nil, !isStopped { Shelf.shared.listen(self) }
        initialResultsHandler?(self, all, nil)
    }
    override func changed() { let c = all; statisticsUpdateHandler?(self, c.statistics().last, c, nil) }
}

// MARK: The same with `await`

public struct HKSamplePredicate<Sample: HKSample>: @unchecked Sendable { let type: HKSampleType, predicate: NSPredicate? }
extension HKSamplePredicate where Sample == HKSample { public static func sample(type t: HKSampleType, predicate: NSPredicate? = nil) -> Self { Self(type: t, predicate: predicate) } }
extension HKSamplePredicate where Sample == HKQuantitySample { public static func quantitySample(type t: HKQuantityType, predicate: NSPredicate? = nil) -> Self { Self(type: t, predicate: predicate) } }
extension HKSamplePredicate where Sample == HKCategorySample { public static func categorySample(type t: HKCategoryType, predicate: NSPredicate? = nil) -> Self { Self(type: t, predicate: predicate) } }
extension HKSamplePredicate where Sample == HKCorrelation { public static func correlation(type t: HKCorrelationType, predicate: NSPredicate? = nil) -> Self { Self(type: t, predicate: predicate) } }
extension HKSamplePredicate where Sample == HKWorkout { public static func workout(_ predicate: NSPredicate? = nil) -> Self { Self(type: .workoutType(), predicate: predicate) } }
extension HKSamplePredicate where Sample == HKWorkoutRoute { public static func workoutRoute(_ predicate: NSPredicate? = nil) -> Self { Self(type: HKSeriesType.workoutRoute(), predicate: predicate) } }
extension HKSamplePredicate where Sample == HKStateOfMind { public static func stateOfMind(_ predicate: NSPredicate? = nil) -> Self { Self(type: .stateOfMindType(), predicate: predicate) } }
/// Runs for as long as somebody reads what it gives.
public struct HKAsyncResults<Element>: AsyncSequence, @unchecked Sendable {
    public typealias AsyncIterator = AsyncThrowingStream<Element, any Error>.AsyncIterator
    let stream: AsyncThrowingStream<Element, any Error>
    public func makeAsyncIterator() -> AsyncIterator { stream.makeAsyncIterator() }
    init(_ store: HKHealthStore, _ make: @escaping (AsyncThrowingStream<Element, any Error>.Continuation) -> HKQuery) { stream = AsyncThrowingStream { c in let q = make(c); c.onTermination = { _ in store.stop(q) }; store.execute(q) } }
}
public struct HKSampleQueryDescriptor<Sample: HKSample>: @unchecked Sendable {
    public var predicates: [HKSamplePredicate<Sample>], sortDescriptors: [SortDescriptor<Sample>], limit: Int?
    public init(predicates: [HKSamplePredicate<Sample>], sortDescriptors: [SortDescriptor<Sample>], limit: Int? = nil) { (self.predicates, self.sortDescriptors, self.limit) = (predicates, sortDescriptors, limit) }
    public func result(for s: HKHealthStore) async throws -> [Sample] {
        if let e = HKQuery.refused(predicates.map(\.type)) { throw e }
        let all = HKQuery.found(predicates.map { ($0.type, $0.predicate) }, limit: 0, sort: nil).compactMap { $0 as? Sample }.sorted(using: sortDescriptors)
        return limit.map { $0 > 0 ? Array(all.prefix($0)) : all } ?? all
    }
}
public struct HKAnchoredObjectQueryDescriptor<Sample: HKSample>: @unchecked Sendable {
    public struct Result: @unchecked Sendable { public let addedSamples: [Sample], deletedObjects: [HKDeletedObject], newAnchor: HKQueryAnchor }
    public var predicates: [HKSamplePredicate<Sample>], anchor: HKQueryAnchor?, limit: Int?
    public init(predicates: [HKSamplePredicate<Sample>], anchor: HKQueryAnchor?, limit: Int? = nil) { (self.predicates, self.anchor, self.limit) = (predicates, anchor, limit) }
    public func result(for s: HKHealthStore) async throws -> Result {
        if let e = HKQuery.refused(predicates.map(\.type)) { throw e }
        let n = HKAnchoredObjectQuery.news(predicates.map { ($0.type, $0.predicate) }, after: anchor?.at ?? 0, limit: limit ?? 0)
        return Result(addedSamples: n.0.compactMap { $0 as? Sample }, deletedObjects: n.1, newAnchor: HKQueryAnchor(fromValue: n.2))
    }
    public func results(for s: HKHealthStore) -> HKAsyncResults<Result> {
        HKAsyncResults(s) { c in
            let tell: HKAnchoredObjectQuery.Handler = { _, a, d, n, e in if let n { c.yield(Result(addedSamples: a?.compactMap { $0 as? Sample } ?? [], deletedObjects: d ?? [], newAnchor: n)) } else { c.finish(throwing: e) } }
            let q = HKAnchoredObjectQuery(queryDescriptors: predicates.map { HKQueryDescriptor(sampleType: $0.type, predicate: $0.predicate) }, anchor: anchor, limit: limit ?? 0, resultsHandler: tell)
            q.updateHandler = tell
            return q
        }
    }
}
public struct HKStatisticsQueryDescriptor: @unchecked Sendable {
    public var predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions
    public init(predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions) { (self.predicate, self.options) = (predicate, options) }
    public func result(for s: HKHealthStore) async throws -> HKStatistics? { let t = predicate.type as! HKQuantityType; HKStatistics.check(t, options); return try HKStatistics.of(t, predicate.predicate, options) }
}
public struct HKStatisticsCollectionQueryDescriptor: @unchecked Sendable {
    public struct Result: @unchecked Sendable { public let statisticsCollection: HKStatisticsCollection, updatedStatistics: HKStatistics? }
    public var predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions, anchorDate: Date, intervalComponents: DateComponents
    public init(predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions, anchorDate: Date, intervalComponents: DateComponents) { (self.predicate, self.options, self.anchorDate, self.intervalComponents) = (predicate, options, anchorDate, intervalComponents) }
    private var query: HKStatisticsCollectionQuery { HKStatisticsCollectionQuery(quantityType: predicate.type as! HKQuantityType, quantitySamplePredicate: predicate.predicate, options: options, anchorDate: anchorDate, intervalComponents: intervalComponents) }
    public func result(for s: HKHealthStore) async throws -> HKStatisticsCollection { let q = query; return try await withCheckedThrowingContinuation { c in q.initialResultsHandler = { _, a, e in if let a { c.resume(returning: a) } else { c.resume(throwing: e!) } }; s.execute(q) } }
    public func results(for s: HKHealthStore) -> HKAsyncResults<Result> {
        HKAsyncResults(s) { c in
            let q = query
            q.initialResultsHandler = { _, a, e in if let a { c.yield(Result(statisticsCollection: a, updatedStatistics: nil)) } else { c.finish(throwing: e) } }
            q.statisticsUpdateHandler = { _, n, a, _ in if let a { c.yield(Result(statisticsCollection: a, updatedStatistics: n)) } }
            return q
        }
    }
}
public struct HKActivitySummaryQueryDescriptor: @unchecked Sendable { public var predicate: NSPredicate?; public init(predicate: NSPredicate? = nil) { self.predicate = predicate }; public func result(for s: HKHealthStore) async throws -> [HKActivitySummary] { if let e = HKQuery.refused([HKObjectType.activitySummaryType()]) { throw e }; return [] } }
public struct HKSourceQueryDescriptor<Sample: HKSample>: @unchecked Sendable { public var predicate: HKSamplePredicate<Sample>; public init(predicate: HKSamplePredicate<Sample>) { self.predicate = predicate }; public func result(for s: HKHealthStore) async throws -> [HKSource] { if let e = HKQuery.refused([predicate.type]) { throw e }; return Array(Set(Shelf.shared.find(predicate.type, predicate.predicate).map(\.source))) } }
public struct HKWorkoutRouteQueryDescriptor: @unchecked Sendable { public var route: HKWorkoutRoute; public init(_ route: HKWorkoutRoute) { self.route = route }; public func results(for s: HKHealthStore) -> AsyncThrowingStream<CLLocation, any Error> { AsyncThrowingStream { c in for p in route.places { c.yield(p) }; c.finish() } } }
