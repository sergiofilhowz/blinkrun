import CoreLocation
import Foundation

// What is kept: amounts, categories, pairs such as a blood pressure, and workouts. Each knows when it was, and which app put it there.

public let HKPredicateKeyPathUUID = "UUID", HKPredicateKeyPathSource = "source", HKPredicateKeyPathSourceRevision = "sourceRevision", HKPredicateKeyPathMetadata = "metadata", HKPredicateKeyPathCorrelation = "correlation", HKPredicateKeyPathWorkout = "workout", HKPredicateKeyPathDevice = "device"
public let HKPredicateKeyPathStartDate = "startDate", HKPredicateKeyPathEndDate = "endDate", HKPredicateKeyPathQuantity = "quantity", HKPredicateKeyPathCategoryValue = "value", HKPredicateKeyPathWorkoutDuration = "duration", HKPredicateKeyPathWorkoutType = "workoutActivityType", HKPredicateKeyPathDateComponents = "dateComponents", HKPredicateKeyPathMin = "min", HKPredicateKeyPathMax = "max", HKPredicateKeyPathAverage = "average", HKPredicateKeyPathSum = "sum", HKPredicateKeyPathMostRecent = "mostRecent"
public let HKSampleSortIdentifierStartDate = "startDate", HKSampleSortIdentifierEndDate = "endDate", HKWorkoutSortIdentifierDuration = "duration", HKWorkoutSortIdentifierTotalDistance = "totalDistance", HKWorkoutSortIdentifierTotalEnergyBurned = "totalEnergyBurned"
public let HKObjectQueryNoLimit = 0
public let HKMetadataKeyBodyTemperatureSensorLocation = "HKBodyTemperatureSensorLocation", HKMetadataKeyCoachedWorkout = "HKCoachedWorkout", HKMetadataKeyDeviceManufacturerName = "HKDeviceManufacturerName", HKMetadataKeyDeviceName = "HKDeviceName", HKMetadataKeyDeviceSerialNumber = "HKDeviceSerialNumber"
public let HKMetadataKeyDigitalSignature = "HKDigitalSignature", HKMetadataKeyExternalUUID = "HKExternalUUID", HKMetadataKeyFoodType = "HKFoodType", HKMetadataKeyGroupFitness = "HKGroupFitness", HKMetadataKeyHeartRateSensorLocation = "HKHeartRateSensorLocation"
public let HKMetadataKeyHeartRateMotionContext = "HKMetadataKeyHeartRateMotionContext", HKMetadataKeyIndoorWorkout = "HKIndoorWorkout", HKMetadataKeyMenstrualCycleStart = "HKMenstrualCycleStart", HKMetadataKeyReferenceRangeLowerLimit = "HKReferenceRangeLowerLimit", HKMetadataKeyReferenceRangeUpperLimit = "HKReferenceRangeUpperLimit"
public let HKMetadataKeySexualActivityProtectionUsed = "HKSexualActivityProtectionUsed", HKMetadataKeySyncIdentifier = "HKMetadataKeySyncIdentifier", HKMetadataKeySyncVersion = "HKMetadataKeySyncVersion", HKMetadataKeyTimeZone = "HKTimeZone", HKMetadataKeyUDIDeviceIdentifier = "HKUDIDeviceIdentifier"
public let HKMetadataKeyUDIProductionIdentifier = "HKUDIProductionIdentifier", HKMetadataKeyVO2MaxTestType = "HKVO2MaxTestType", HKMetadataKeyWasTakenInLab = "HKWasTakenInLab", HKMetadataKeyWasUserEntered = "HKWasUserEntered", HKMetadataKeyWeatherCondition = "HKWeatherCondition"
public let HKMetadataKeyWeatherHumidity = "HKWeatherHumidity", HKMetadataKeyWeatherTemperature = "HKWeatherTemperature", HKMetadataKeyWorkoutBrandName = "HKWorkoutBrandName", HKMetadataKeyLapLength = "HKLapLength", HKMetadataKeySwimmingLocationType = "HKSwimmingLocationType"
public let HKMetadataKeySwimmingStrokeStyle = "HKSwimmingStrokeStyle", HKMetadataKeyInsulinDeliveryReason = "HKInsulinDeliveryReason", HKMetadataKeyBloodGlucoseMealTime = "HKBloodGlucoseMealTime", HKMetadataKeyAppleECGAlgorithmVersion = "HKAppleECGAlgorithmVersion", HKMetadataKeyAverageMETs = "HKAverageMETs"
public let HKMetadataKeyAverageSpeed = "HKAverageSpeed", HKMetadataKeyMaximumSpeed = "HKMaximumSpeed", HKMetadataKeyElevationAscended = "HKElevationAscended", HKMetadataKeyElevationDescended = "HKElevationDescended", HKMetadataKeyAlpineSlopeGrade = "HKAlpineSlopeGrade"
public let HKMetadataKeyCrossTrainerDistance = "HKCrossTrainerDistance", HKMetadataKeyFitnessMachineDuration = "HKFitnessMachineDuration", HKMetadataKeyIndoorBikeDistance = "HKIndoorBikeDistance"

open class HKSource: NSObject, NSCopying, @unchecked Sendable {
    public let name: String, bundleIdentifier: String
    init(name: String, bundleIdentifier: String) { (self.name, self.bundleIdentifier) = (name, bundleIdentifier) }
    private static let own = HKSource(name: Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "", bundleIdentifier: Bundle.main.bundleIdentifier ?? "")
    public class func `default`() -> HKSource { own }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? HKSource)?.bundleIdentifier == bundleIdentifier }
    open override var hash: Int { bundleIdentifier.hashValue }
}
open class HKSourceRevision: NSObject, NSCopying, @unchecked Sendable {
    public let source: HKSource, version: String?, productType: String?, operatingSystemVersion: OperatingSystemVersion
    public init(source: HKSource, version: String?, productType: String?, operatingSystemVersion: OperatingSystemVersion) { (self.source, self.version, self.productType, self.operatingSystemVersion) = (source, version, productType, operatingSystemVersion) }
    public convenience init(source: HKSource, version: String?) { self.init(source: source, version: version, productType: ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"], operatingSystemVersion: ProcessInfo.processInfo.operatingSystemVersion) }
    static let own = HKSourceRevision(source: .default(), version: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String)
    public func copy(with: NSZone? = nil) -> Any { self }
}
open class HKDevice: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let name: String?, manufacturer: String?, model: String?, hardwareVersion: String?, firmwareVersion: String?, softwareVersion: String?, localIdentifier: String?, udiDeviceIdentifier: String?
    public init(name: String?, manufacturer: String?, model: String?, hardwareVersion: String?, firmwareVersion: String?, softwareVersion: String?, localIdentifier: String?, udiDeviceIdentifier: String?) { (self.name, self.manufacturer, self.model, self.hardwareVersion, self.firmwareVersion, self.softwareVersion, self.localIdentifier, self.udiDeviceIdentifier) = (name, manufacturer, model, hardwareVersion, firmwareVersion, softwareVersion, localIdentifier, udiDeviceIdentifier) }
    public class func local() -> HKDevice { HKDevice(name: "iPhone", manufacturer: "Apple Inc.", model: "iPhone", hardwareVersion: ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"], firmwareVersion: nil, softwareVersion: { "\($0.majorVersion).\($0.minorVersion)" }(ProcessInfo.processInfo.operatingSystemVersion), localIdentifier: nil, udiDeviceIdentifier: nil) }
    private static let keys = ["name", "manufacturer", "model", "hardware", "firmware", "software", "local", "udi"]
    public required convenience init?(coder c: NSCoder) { let v = Self.keys.map { c.decodeObject(of: NSString.self, forKey: $0) as String? }; self.init(name: v[0], manufacturer: v[1], model: v[2], hardwareVersion: v[3], firmwareVersion: v[4], softwareVersion: v[5], localIdentifier: v[6], udiDeviceIdentifier: v[7]) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { for (k, v) in zip(Self.keys, [name, manufacturer, model, hardwareVersion, firmwareVersion, softwareVersion, localIdentifier, udiDeviceIdentifier]) { c.encode(v as NSString?, forKey: k) } }
    public func copy(with: NSZone? = nil) -> Any { self }
}

open class HKObject: NSObject, NSSecureCoding, @unchecked Sendable {
    public let uuid: UUID, device: HKDevice?, metadata: [String: Any]?
    open var sourceRevision: HKSourceRevision { .own }
    open var source: HKSource { sourceRevision.source }
    init(_ device: HKDevice?, _ metadata: [String: Any]?, _ id: UUID = UUID()) { (uuid, self.device, self.metadata) = (id, device, metadata) }
    static let plain: [AnyClass] = [NSString.self, NSNumber.self, NSDate.self, NSData.self, NSDictionary.self, NSArray.self, HKQuantity.self, HKUnit.self]
    public required init?(coder c: NSCoder) {
        guard let u = (c.decodeObject(of: NSString.self, forKey: "UUID") as String?).flatMap(UUID.init(uuidString:)) else { return nil }
        (uuid, device, metadata) = (u, c.decodeObject(of: HKDevice.self, forKey: "device"), c.decodeObject(of: Self.plain, forKey: "metadata") as? [String: Any])
    }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(uuid.uuidString as NSString, forKey: "UUID"); c.encode(device, forKey: "device"); c.encode(metadata as NSDictionary?, forKey: "metadata") }
    open override func isEqual(_ o: Any?) -> Bool { (o as? HKObject)?.uuid == uuid }
    open override var hash: Int { uuid.hashValue }
    /// What a predicate asks of it
    open override func value(forKey k: String) -> Any? { switch k { case "UUID", "uuid": uuid; case "metadata": metadata; case "source": source; case "sourceRevision": sourceRevision; case "device": device; default: super.value(forKey: k) } }
}
open class HKSample: HKObject, @unchecked Sendable {
    public let sampleType: HKSampleType, startDate: Date, endDate: Date
    open var hasUndeterminedDuration: Bool { endDate == .distantFuture }
    init(_ t: HKSampleType, _ a: Date, _ b: Date, _ device: HKDevice?, _ metadata: [String: Any]?, _ id: UUID = UUID()) {
        precondition(a <= b, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Start date must be less than or equal to end date'")
        (sampleType, startDate, endDate) = (t, a, b)
        super.init(device, metadata, id)
    }
    public required init?(coder c: NSCoder) {
        guard let t = c.decodeObject(of: [HKQuantityType.self, HKCategoryType.self, HKCorrelationType.self, HKWorkoutType.self, HKSeriesType.self, HKStateOfMindType.self], forKey: "type") as? HKSampleType else { return nil }
        (sampleType, startDate, endDate) = (t, Date(timeIntervalSinceReferenceDate: c.decodeDouble(forKey: "start")), Date(timeIntervalSinceReferenceDate: c.decodeDouble(forKey: "end")))
        super.init(coder: c)
    }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(sampleType, forKey: "type"); c.encode(startDate.timeIntervalSinceReferenceDate, forKey: "start"); c.encode(endDate.timeIntervalSinceReferenceDate, forKey: "end") }
    open override func value(forKey k: String) -> Any? { switch k { case "startDate": startDate; case "endDate": endDate; case "sampleType": sampleType; default: super.value(forKey: k) } }
}
open class HKQuantitySample: HKSample, @unchecked Sendable {
    public let quantity: HKQuantity
    open var quantityType: HKQuantityType { sampleType as! HKQuantityType }
    open var count: Int { 1 }
    /// As what it's for: one of a sum, or one of an average
    private static func kind(_ t: HKQuantityType) -> HKQuantitySample.Type { t.aggregationStyle == .cumulative ? HKCumulativeQuantitySample.self : HKDiscreteQuantitySample.self }
    public required init(type t: HKQuantityType, quantity q: HKQuantity, start: Date, end: Date, device: HKDevice? = nil, metadata: [String: Any]? = nil) {
        precondition(q.is(compatibleWith: t.unit), "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'HKQuantitySample \(t.identifier) requires unit of type \(t.unit). Incompatible unit: \(q)'")
        quantity = q
        super.init(t, start, end, device, metadata)
    }
    public convenience init(type t: HKQuantityType, quantity q: HKQuantity, start: Date, end: Date, metadata: [String: Any]?) { self.init(type: t, quantity: q, start: start, end: end, device: nil, metadata: metadata) }
    public required init?(coder c: NSCoder) { guard let q = c.decodeObject(of: HKQuantity.self, forKey: "quantity") else { return nil }; quantity = q; super.init(coder: c) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(quantity, forKey: "quantity") }
    open override func value(forKey k: String) -> Any? { k == "quantity" ? quantity : super.value(forKey: k) }
    open override var description: String { "\(quantity) \(uuid) (\(startDate) - \(endDate))" }
    /// What was asked for is what the phone gives back: one that knows its sum, or its average.
    var given: HKQuantitySample { type(of: self) == HKQuantitySample.self ? Self.kind(quantityType).init(self) : self }
    required init(_ s: HKQuantitySample) { quantity = s.quantity; super.init(s.sampleType, s.startDate, s.endDate, s.device, s.metadata, s.uuid) }
}
open class HKCumulativeQuantitySample: HKQuantitySample, @unchecked Sendable { open var sumQuantity: HKQuantity { quantity } }
open class HKDiscreteQuantitySample: HKQuantitySample, @unchecked Sendable { open var averageQuantity: HKQuantity { quantity }; open var minimumQuantity: HKQuantity { quantity }; open var maximumQuantity: HKQuantity { quantity }; open var mostRecentQuantity: HKQuantity { quantity }; open var mostRecentQuantityDateInterval: DateInterval { DateInterval(start: startDate, end: endDate) } }
open class HKCategorySample: HKSample, @unchecked Sendable {
    public let value: Int
    open var categoryType: HKCategoryType { sampleType as! HKCategoryType }
    public init(type t: HKCategoryType, value: Int, start: Date, end: Date, device: HKDevice? = nil, metadata: [String: Any]? = nil) { self.value = value; super.init(t, start, end, device, metadata) }
    public convenience init(type t: HKCategoryType, value: Int, start: Date, end: Date, metadata: [String: Any]?) { self.init(type: t, value: value, start: start, end: end, device: nil, metadata: metadata) }
    public required init?(coder c: NSCoder) { value = c.decodeInteger(forKey: "value"); super.init(coder: c) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(value, forKey: "value") }
    open override func value(forKey k: String) -> Any? { k == "value" ? value : super.value(forKey: k) }
}
open class HKCorrelation: HKSample, @unchecked Sendable {
    public let objects: Set<HKSample>
    open var correlationType: HKCorrelationType { sampleType as! HKCorrelationType }
    public init(type t: HKCorrelationType, start: Date, end: Date, objects: Set<HKSample>, device: HKDevice? = nil, metadata: [String: Any]? = nil) { self.objects = objects; super.init(t, start, end, device, metadata) }
    public convenience init(type t: HKCorrelationType, start: Date, end: Date, objects: Set<HKSample>, metadata: [String: Any]?) { self.init(type: t, start: start, end: end, objects: objects, device: nil, metadata: metadata) }
    public required init?(coder c: NSCoder) { objects = Set((c.decodeObject(of: [NSArray.self] + Shelf.kinds, forKey: "objects") as? [HKSample]) ?? []); super.init(coder: c) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(Array(objects) as NSArray, forKey: "objects") }
    open func objects(for t: HKObjectType) -> Set<HKSample> { objects.filter { $0.sampleType == t } }
}

// MARK: Workouts

@_foreign("HKWorkoutEventType") public enum HKWorkoutEventType: Int, Sendable { case pause = 1, resume, lap, marker, motionPaused, motionResumed, segment, pauseOrResumeRequest }
open class HKWorkoutEvent: NSObject, NSCopying, @unchecked Sendable {
    public let type: HKWorkoutEventType, dateInterval: DateInterval, metadata: [String: Any]?
    public init(type: HKWorkoutEventType, dateInterval: DateInterval, metadata: [String: Any]?) { (self.type, self.dateInterval, self.metadata) = (type, dateInterval, metadata) }
    public func copy(with: NSZone? = nil) -> Any { self }
}
@_foreign("HKWorkoutSessionLocationType") public enum HKWorkoutSessionLocationType: Int, Sendable { case unknown = 1, indoor, outdoor }
@_foreign("HKWorkoutSwimmingLocationType") public enum HKWorkoutSwimmingLocationType: Int, Sendable { case unknown, pool, openWater }
open class HKWorkoutConfiguration: NSObject, NSCopying, @unchecked Sendable {
    open var activityType = HKWorkoutActivityType.other, locationType = HKWorkoutSessionLocationType.unknown, swimmingLocationType = HKWorkoutSwimmingLocationType.unknown, lapLength: HKQuantity?
    public override init() { super.init() }
    public func copy(with: NSZone? = nil) -> Any { let c = HKWorkoutConfiguration(); (c.activityType, c.locationType, c.swimmingLocationType, c.lapLength) = (activityType, locationType, swimmingLocationType, lapLength); return c }
}
open class HKWorkoutActivity: NSObject, @unchecked Sendable {
    public let uuid = UUID(), workoutConfiguration: HKWorkoutConfiguration, startDate: Date, endDate: Date?, metadata: [String: Any]?, workoutEvents: [HKWorkoutEvent] = []
    public init(workoutConfiguration: HKWorkoutConfiguration, start: Date, end: Date?, metadata: [String: Any]?) { (self.workoutConfiguration, startDate, endDate, self.metadata) = (workoutConfiguration, start, end, metadata) }
    open var duration: TimeInterval { (endDate ?? Date()).timeIntervalSince(startDate) }
}
open class HKWorkout: HKSample, @unchecked Sendable {
    public let workoutActivityType: HKWorkoutActivityType, workoutEvents: [HKWorkoutEvent]?, duration: TimeInterval, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, totalSwimmingStrokeCount: HKQuantity?, totalFlightsClimbed: HKQuantity?
    public internal(set) var workoutActivities: [HKWorkoutActivity] = []
    init(_ a: HKWorkoutActivityType, _ start: Date, _ end: Date, events: [HKWorkoutEvent]?, duration d: TimeInterval?, energy: HKQuantity?, distance: HKQuantity?, strokes: HKQuantity? = nil, flights: HKQuantity? = nil, device: HKDevice?, metadata: [String: Any]?) {
        (workoutActivityType, workoutEvents, totalEnergyBurned, totalDistance, totalSwimmingStrokeCount, totalFlightsClimbed) = (a, events, energy, distance, strokes, flights)
        duration = d ?? HKWorkout.moving(events ?? [], start, end)
        super.init(.workoutType(), start, end, device, metadata)
    }
    /// Without the pauses
    static func moving(_ events: [HKWorkoutEvent], _ start: Date, _ end: Date) -> TimeInterval {
        var all = end.timeIntervalSince(start), paused: Date?
        for e in events.sorted(by: { $0.dateInterval.start < $1.dateInterval.start }) where e.dateInterval.start <= end {
            if [.pause, .motionPaused].contains(e.type) { paused = paused ?? e.dateInterval.start } else if [.resume, .motionResumed].contains(e.type), let p = paused { all -= e.dateInterval.start.timeIntervalSince(p); paused = nil }
        }
        return paused.map { all - end.timeIntervalSince($0) } ?? all
    }
    public convenience init(activityType a: HKWorkoutActivityType, start: Date, end: Date) { self.init(a, start, end, events: nil, duration: nil, energy: nil, distance: nil, device: nil, metadata: nil) }
    public convenience init(activityType a: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]?, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, metadata: [String: Any]?) { self.init(a, start, end, events: workoutEvents, duration: nil, energy: totalEnergyBurned, distance: totalDistance, device: nil, metadata: metadata) }
    public convenience init(activityType a: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]?, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, device: HKDevice?, metadata: [String: Any]?) { self.init(a, start, end, events: workoutEvents, duration: nil, energy: totalEnergyBurned, distance: totalDistance, device: device, metadata: metadata) }
    public convenience init(activityType a: HKWorkoutActivityType, start: Date, end: Date, duration: TimeInterval, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, metadata: [String: Any]?) { self.init(a, start, end, events: nil, duration: duration, energy: totalEnergyBurned, distance: totalDistance, device: nil, metadata: metadata) }
    public convenience init(activityType a: HKWorkoutActivityType, start: Date, end: Date, duration: TimeInterval, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, device: HKDevice?, metadata: [String: Any]?) { self.init(a, start, end, events: nil, duration: duration, energy: totalEnergyBurned, distance: totalDistance, device: device, metadata: metadata) }
    public required init?(coder c: NSCoder) {
        (workoutActivityType, workoutEvents, duration) = (HKWorkoutActivityType(rawValue: UInt(c.decodeInteger(forKey: "activity"))) ?? .other, nil, c.decodeDouble(forKey: "duration"))
        (totalEnergyBurned, totalDistance, totalSwimmingStrokeCount, totalFlightsClimbed) = (c.decodeObject(of: HKQuantity.self, forKey: "energy"), c.decodeObject(of: HKQuantity.self, forKey: "distance"), c.decodeObject(of: HKQuantity.self, forKey: "strokes"), c.decodeObject(of: HKQuantity.self, forKey: "flights"))
        super.init(coder: c)
    }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(Int(workoutActivityType.rawValue), forKey: "activity"); c.encode(duration, forKey: "duration"); c.encode(totalEnergyBurned, forKey: "energy"); c.encode(totalDistance, forKey: "distance"); c.encode(totalSwimmingStrokeCount, forKey: "strokes"); c.encode(totalFlightsClimbed, forKey: "flights") }
    open override func value(forKey k: String) -> Any? { switch k { case "duration": duration; case "workoutActivityType": Int(workoutActivityType.rawValue); case "totalDistance": totalDistance; case "totalEnergyBurned": totalEnergyBurned; default: super.value(forKey: k) } }
    /// Of the samples that were put with it
    open func statistics(for t: HKQuantityType) -> HKStatistics? { allStatistics[t] }
    open var allStatistics: [HKQuantityType: HKStatistics] { Dictionary(grouping: Shelf.shared.with(self).compactMap { $0 as? HKQuantitySample }, by: \.quantityType).compactMapValues { HKStatistics($0[0].quantityType, $0, startDate, endDate, [.cumulativeSum, .discreteAverage, .discreteMin, .discreteMax, .mostRecent]) } }
}
open class HKSeriesSample: HKSample, @unchecked Sendable { open var count: Int { 0 } }
open class HKWorkoutRoute: HKSeriesSample, @unchecked Sendable {
    let places: [CLLocation]
    open override var count: Int { places.count }
    init(_ p: [CLLocation], metadata: [String: Any]?) { places = p; super.init(HKSeriesType.workoutRoute(), p.map(\.timestamp).min() ?? Date(), p.map(\.timestamp).max() ?? Date(), nil, metadata) }
    public required init?(coder c: NSCoder) { places = (c.decodeObject(of: [NSArray.self, CLLocation.self], forKey: "places") as? [CLLocation]) ?? []; super.init(coder: c) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(places as NSArray, forKey: "places") }
}

/// The rings of one day
open class HKActivitySummary: NSObject, NSCopying, @unchecked Sendable {
    public override init() { super.init() }
    var day = DateComponents()
    open func dateComponents(for c: Calendar) -> DateComponents { day }
    open var activityMoveMode = HKActivityMoveMode.activeEnergy
    open var activeEnergyBurned = HKQuantity(unit: .kilocalorie(), doubleValue: 0), activeEnergyBurnedGoal = HKQuantity(unit: .kilocalorie(), doubleValue: 0), appleMoveTime = HKQuantity(unit: .minute(), doubleValue: 0), appleMoveTimeGoal = HKQuantity(unit: .minute(), doubleValue: 0)
    open var appleExerciseTime = HKQuantity(unit: .minute(), doubleValue: 0), appleExerciseTimeGoal = HKQuantity(unit: .minute(), doubleValue: 0), appleStandHours = HKQuantity(unit: .count(), doubleValue: 0), appleStandHoursGoal = HKQuantity(unit: .count(), doubleValue: 0)
    open var exerciseTimeGoal: HKQuantity?, standHoursGoal: HKQuantity?, isPaused = false
    public func copy(with: NSZone? = nil) -> Any { self }
}
open class HKStateOfMind: HKSample, @unchecked Sendable {
    public enum Kind: Int, Sendable { case momentaryEmotion = 1, dailyMood }
    public enum ValenceClassification: Int, Sendable { case veryUnpleasant = 1, unpleasant, slightlyUnpleasant, neutral, slightlyPleasant, pleasant, veryPleasant; public init?(valence v: Double) { guard (-1...1).contains(v) else { return nil }; self.init(rawValue: min(7, Int((v + 1) / 2 * 7) + 1)) } }
    public enum Label: Int, CaseIterable, Sendable { case amazed = 1, amused, angry, anxious, ashamed, brave, calm, content, disappointed, discouraged, disgusted, embarrassed, excited, frustrated, grateful, guilty, happy, hopeless, irritated, jealous, joyful, lonely, passionate, peaceful, proud, relieved, sad, scared, stressed, surprised, worried, annoyed, confident, drained, hopeful, indifferent, overwhelmed, satisfied }
    public enum Association: Int, CaseIterable, Sendable { case community = 1, currentEvents, dating, education, family, fitness, friends, health, hobbies, identity, money, partner, selfCare, spirituality, tasks, travel, work, weather }
    public let kind: Kind, valence: Double, labels: [Label], associations: [Association]
    open var valenceClassification: ValenceClassification { ValenceClassification(valence: valence)! }
    public init(date: Date, kind: Kind, valence: Double, labels: [Label], associations: [Association], metadata: [String: Any]? = nil) { (self.kind, self.valence, self.labels, self.associations) = (kind, valence, labels, associations); super.init(.stateOfMindType(), date, date, nil, metadata) }
    public required init?(coder c: NSCoder) {
        func list(_ k: String) -> [Int] { (c.decodeObject(of: [NSArray.self, NSNumber.self], forKey: k) as? [NSNumber])?.map(\.intValue) ?? [] }
        (kind, valence, labels, associations) = (Kind(rawValue: c.decodeInteger(forKey: "kind")) ?? .dailyMood, c.decodeDouble(forKey: "valence"), list("labels").compactMap(Label.init(rawValue:)), list("associations").compactMap(Association.init(rawValue:)))
        super.init(coder: c)
    }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(kind.rawValue, forKey: "kind"); c.encode(valence, forKey: "valence"); c.encode(labels.map { NSNumber(value: $0.rawValue) } as NSArray, forKey: "labels"); c.encode(associations.map { NSNumber(value: $0.rawValue) } as NSArray, forKey: "associations") }
}
