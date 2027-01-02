import CoreLocation
import Foundation
import UIKit

// The phone's health, which here is what this app has put there: no sensor adds anything, and no other app. It's kept in the app's home.

final class Shelf: @unchecked Sendable {
    static let shared = Shelf()
    static let kinds: [AnyClass] = [HKQuantitySample.self, HKCumulativeQuantitySample.self, HKDiscreteQuantitySample.self, HKCategorySample.self, HKCorrelation.self, HKWorkout.self, HKWorkoutRoute.self, HKStateOfMind.self]
    private let lock = NSRecursiveLock(), file = URL(fileURLWithPath: NSHomeDirectory() + "/Library/.health")
    /// Each with the number of the change that brought it, and with the workout that it belongs to
    private var all: [(sample: HKSample, at: Int, of: UUID?)] = [], gone: [(object: HKDeletedObject, type: String, at: Int)] = [], changes = 0, listening: [HKQuery] = []
    let queue = DispatchQueue(label: "com.apple.HealthKit.HKHealthStore")
    private init() {
        guard let d = try? Data(contentsOf: file), let r = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, NSString.self] + Self.kinds, from: d) as? [Any] else { return }
        for i in stride(from: 0, to: r.count - 1, by: 2) { if let s = r[i] as? HKSample { changes += 1; all.append((s, changes, (r[i + 1] as? String).flatMap(UUID.init(uuidString:)))) } }
    }
    private func write() { try? NSKeyedArchiver.archivedData(withRootObject: all.flatMap { [$0.sample, ($0.of?.uuidString ?? "") as NSString] as [Any] } as NSArray, requiringSecureCoding: true).write(to: file) }
    var now: Int { lock.withLock { changes } }
    func add(_ s: [HKSample], of w: UUID? = nil) {
        lock.withLock {
            for s in s {
                // One with the same mark and a later version takes the other's place.
                if let id = s.metadata?[HKMetadataKeySyncIdentifier] as? String, let v = (s.metadata?[HKMetadataKeySyncVersion] as? NSNumber)?.doubleValue, let i = all.firstIndex(where: { $0.sample.sampleType == s.sampleType && $0.sample.metadata?[HKMetadataKeySyncIdentifier] as? String == id }) {
                    if ((all[i].sample.metadata?[HKMetadataKeySyncVersion] as? NSNumber)?.doubleValue ?? 0) >= v { continue }
                    drop(i)
                }
                changes += 1
                if let i = all.firstIndex(where: { $0.sample == s }) { all[i].of = w ?? all[i].of } else { all.append(((s as? HKQuantitySample)?.given ?? s, changes, w)) }
                if let c = s as? HKCorrelation { add(Array(c.objects)) }
            }
            write()
        }
        told(Set(s.map(\.sampleType.identifier)))
    }
    private func drop(_ i: Int) { changes += 1; let s = all.remove(at: i).sample; gone.append((HKDeletedObject(s.uuid, s.metadata), s.sampleType.identifier, changes)) }
    /// Those that aren't there any more are told.
    func remove(_ which: (HKSample) -> Bool) -> Int {
        let types = lock.withLock { var t: [String] = []; for i in all.indices.reversed() where which(all[i].sample) { t.append(all[i].sample.sampleType.identifier); drop(i) }; write(); return t }
        told(Set(types))
        return types.count
    }
    func with(_ w: HKWorkout) -> [HKSample] { lock.withLock { all.filter { $0.of == w.uuid }.map(\.sample) } }
    func isOf(_ s: HKSample, _ w: UUID) -> Bool { lock.withLock { all.contains { $0.sample == s && $0.of == w } } }
    /// Whether it was part of that; it stays, but for itself.
    func part(_ s: HKSample, from w: UUID) -> Bool { lock.withLock { guard let i = all.firstIndex(where: { $0.sample == s && $0.of == w }) else { return false }; all[i].of = nil; write(); return true } }
    func find(_ t: HKObjectType?, _ p: NSPredicate?, after: Int = 0) -> [HKSample] { lock.withLock { all.filter { $0.at > after && (t == nil || $0.sample.sampleType.identifier == t!.identifier) } }.map(\.sample).filter { p?.evaluate(with: $0) ?? true } }
    func lost(_ t: HKObjectType, after: Int) -> [HKDeletedObject] { lock.withLock { gone.filter { $0.at > after && $0.type == t.identifier }.map(\.object) } }
    func listen(_ q: HKQuery) { lock.withLock { listening.append(q) } }
    func unlisten(_ q: HKQuery) { lock.withLock { listening.removeAll { $0 === q } } }
    private func told(_ types: Set<String>) { let who = lock.withLock { listening }; queue.async { for q in who where q.types.contains(where: { types.contains($0.identifier) }) { q.changed() } } }
}
open class HKDeletedObject: NSObject, @unchecked Sendable { public let uuid: UUID, metadata: [String: Any]?; init(_ u: UUID, _ m: [String: Any]?) { (uuid, metadata) = (u, m?.filter { $0.key.hasPrefix("HKMetadataKeySync") }) } }

extension NSNotification.Name { public static let HKUserPreferencesDidChange = NSNotification.Name("HKUserPreferencesDidChangeNotification") }
open class HKHealthStore: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open class func isHealthDataAvailable() -> Bool { true }
    open func supportsHealthRecords() -> Bool { false }
    open func earliestPermittedSampleDate() -> Date { .distantPast }

    // MARK: What the app may

    private static func status(_ way: String, _ t: HKObjectType) -> _Permissions.Status { _Permissions.status("health.\(way).\(t.identifier)") }
    open func authorizationStatus(for t: HKObjectType) -> HKAuthorizationStatus { switch Self.status("share", t) { case .undetermined: .notDetermined; case .denied: .sharingDenied; case .granted: .sharingAuthorized } }
    /// What may be read isn't told to the app: it only finds nothing but its own.
    static func sees(_ t: HKObjectType) -> Bool { status("read", t) == .granted }
    static func wasAsked(_ t: HKObjectType) -> Bool { status("read", t) != .undetermined || status("share", t) != .undetermined }
    private func open(_ share: Set<HKSampleType>?, _ read: Set<HKObjectType>?) -> (share: [HKObjectType], read: [HKObjectType]) {
        func left(_ way: String, _ key: String, _ verb: String, _ t: Set<HKObjectType>) -> [HKObjectType] {
            let t = t.sorted { $0.identifier < $1.identifier }
            precondition(t.isEmpty || (Bundle.main.object(forInfoDictionaryKey: key) as? String)?.isEmpty == false, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: '\(key) must be set in the app's Info.plist in order to request \(verb) authorization for the following types: \(t.map(\.identifier).joined(separator: ", "))'")
            return t.filter { Self.status(way, $0) == .undetermined }
        }
        for t in share ?? [] where t is HKCorrelationType { preconditionFailure("*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Authorization to share the following types is disallowed: \(t.identifier)'") }
        return (left("share", "NSHealthUpdateUsageDescription", "write", share ?? []), left("read", "NSHealthShareUsageDescription", "read", read ?? []))
    }
    open func getRequestStatusForAuthorization(toShare s: Set<HKSampleType>, read r: Set<HKObjectType>, completion f: @escaping @Sendable (HKAuthorizationRequestStatus, (any Error)?) -> Void) { let o = open(s, r), some = !o.share.isEmpty || !o.read.isEmpty; Shelf.shared.queue.async { f(some ? .shouldRequest : .unnecessary, nil) } }
    open func statusForAuthorizationRequest(toShare s: Set<HKSampleType>, read r: Set<HKObjectType>) async throws -> HKAuthorizationRequestStatus { let o = open(s, r); return o.share.isEmpty && o.read.isEmpty ? .unnecessary : .shouldRequest }
    open func requestAuthorization(toShare s: Set<HKSampleType>?, read r: Set<HKObjectType>?, completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) {
        let o = open(s, r)
        @Sendable func end(_ yes: (String, HKObjectType) -> Bool) {
            for t in o.share { _Permissions.set("health.share.\(t.identifier)", yes("share", t) ? .granted : .denied) }
            for t in o.read { _Permissions.set("health.read.\(t.identifier)", yes("read", t) ? .granted : .denied) }
            Shelf.shared.queue.async { f(true, nil) }
        }
        if o.share.isEmpty && o.read.isEmpty || _Permissions.show == nil { return end { _, _ in true } }
        DispatchQueue.main.async { MainActor.assumeIsolated { AccessSheet.show(o.share, o.read) { on in end { on.contains($0 + $1.identifier) } } } }
    }
    open func requestAuthorization(toShare s: Set<HKSampleType>, read r: Set<HKObjectType>) async throws { try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in requestAuthorization(toShare: s, read: r) { _, e in if let e { c.resume(throwing: e) } else { c.resume() } } } }
    open func handleAuthorizationForExtension(completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { f(true, nil) }

    // MARK: Putting there and taking away

    private func check(_ o: [HKObject]) throws {
        if o.isEmpty { throw HKError.said(.errorInvalidArgument, "Objects must not be empty") }
        for s in o.compactMap({ $0 as? HKSample }) where !(s is HKCorrelation) {
            switch Self.status("share", s.sampleType) { case .undetermined: throw HKError.said(.errorAuthorizationNotDetermined, "Authorization is not determined"); case .denied: throw HKError.said(.errorAuthorizationDenied, "Not authorized"); case .granted: break }
        }
    }
    private func doing(_ f: @escaping @Sendable (Bool, (any Error)?) -> Void, _ what: @escaping () throws -> Void) { Shelf.shared.queue.async { do { try what(); f(true, nil) } catch { f(false, error) } } }
    open func save(_ o: HKObject, withCompletion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { save([o], withCompletion: f) }
    open func save(_ o: [HKObject], withCompletion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { doing(f) { try self.check(o); Shelf.shared.add(o.compactMap { $0 as? HKSample }) } }
    open func save(_ o: HKObject) async throws { try await save([o]) }
    open func save(_ o: [HKObject]) async throws { try check(o); Shelf.shared.add(o.compactMap { $0 as? HKSample }) }
    private func take(_ o: [HKObject]) throws { if Shelf.shared.remove({ s in o.contains { $0 == s } }) == 0 { throw HKError.said(.errorInvalidArgument, "Object not found") } }
    open func delete(_ o: HKObject, withCompletion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { doing(f) { try self.take([o]) } }
    open func delete(_ o: [HKObject], withCompletion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { doing(f) { try self.take(o) } }
    open func delete(_ o: HKObject) async throws { try take([o]) }
    open func delete(_ o: [HKObject]) async throws { try take(o) }
    open func deleteObjects(of t: HKObjectType, predicate p: NSPredicate, withCompletion f: @escaping @Sendable (Bool, Int, (any Error)?) -> Void) { Shelf.shared.queue.async { f(true, Shelf.shared.remove { $0.sampleType == t && p.evaluate(with: $0) }, nil) } }
    @discardableResult open func deleteObjects(of t: HKObjectType, predicate p: NSPredicate) async throws -> Int { Shelf.shared.remove { $0.sampleType == t && p.evaluate(with: $0) } }
    open func add(_ s: [HKSample], to w: HKWorkout, completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { doing(f) { try self.check(s); Shelf.shared.add(s, of: w.uuid) } }
    open func addSamples(_ s: [HKSample], to w: HKWorkout) async throws { try check(s); Shelf.shared.add(s, of: w.uuid) }
    /// How hard a workout was, or one of its activities
    private func effort(_ s: HKSample) throws {
        guard [HKQuantityTypeIdentifier.workoutEffortScore, .estimatedWorkoutEffortScore].contains(where: { $0.rawValue == s.sampleType.identifier }) else { throw HKError.said(.errorInvalidArgument, "Sample must be of an effort score type") }
        try check([s])
    }
    open func relateWorkoutEffortSample(_ s: HKSample, with w: HKWorkout, activity a: HKWorkoutActivity?, completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { doing(f) { try self.effort(s); Shelf.shared.add([s], of: a?.uuid ?? w.uuid) } }
    @discardableResult open func relateWorkoutEffortSample(_ s: HKSample, with w: HKWorkout, activity a: HKWorkoutActivity?) async throws -> Bool { try effort(s); Shelf.shared.add([s], of: a?.uuid ?? w.uuid); return true }
    open func unrelateWorkoutEffortSample(_ s: HKSample, from w: HKWorkout, activity a: HKWorkoutActivity?, completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { Shelf.shared.queue.async { do { f(try self.unrelate(s, w, a), nil) } catch { f(false, error) } } }
    @discardableResult open func unrelateWorkoutEffortSample(_ s: HKSample, from w: HKWorkout, activity a: HKWorkoutActivity?) async throws -> Bool { try unrelate(s, w, a) }
    private func unrelate(_ s: HKSample, _ w: HKWorkout, _ a: HKWorkoutActivity?) throws -> Bool { try effort(s); return Shelf.shared.part(s, from: a?.uuid ?? w.uuid) }

    open func execute(_ q: HKQuery) { Shelf.shared.queue.async { q.start() } }
    open func stop(_ q: HKQuery) { q.isStopped = true; Shelf.shared.unlisten(q) }

    // MARK: Who it is: nobody has filled it in

    private func none<T>(_ t: HKCharacteristicTypeIdentifier, _ v: T) throws -> T { guard Self.wasAsked(HKCharacteristicType(t)) else { throw HKError.said(.errorAuthorizationNotDetermined, "Authorization not determined") }; return v }
    open func dateOfBirthComponents() throws -> DateComponents { _ = try none(.dateOfBirth, 0); throw HKError.said(.errorNoData, "No date of birth has been set.") }
    open func biologicalSex() throws -> HKBiologicalSexObject { try none(.biologicalSex, HKBiologicalSexObject(.notSet)) }
    open func bloodType() throws -> HKBloodTypeObject { try none(.bloodType, HKBloodTypeObject(.notSet)) }
    open func fitzpatrickSkinType() throws -> HKFitzpatrickSkinTypeObject { try none(.fitzpatrickSkinType, HKFitzpatrickSkinTypeObject(.notSet)) }
    open func wheelchairUse() throws -> HKWheelchairUseObject { try none(.wheelchairUse, HKWheelchairUseObject(.notSet)) }
    open func activityMoveMode() throws -> HKActivityMoveModeObject { try none(.activityMoveMode, HKActivityMoveModeObject(.activeEnergy)) }
    /// What people where the phone is count in
    private func usual(_ t: HKQuantityType) -> HKUnit {
        let us = Locale.current.measurementSystem == .us
        return switch t.unit.unitString { case "m" where us && t.identifier.contains("Distance"): .mile(); case "m" where t.identifier.contains("Distance"): .meterUnit(with: .kilo); case "m" where t.identifier.hasSuffix("Height"): us ? .foot() : .meterUnit(with: .centi); case "kg" where us: .pound(); case "degC" where us: .degreeFahrenheit(); case "mL" where us: .fluidOunceUS(); default: t.unit }
    }
    open func preferredUnits(for t: Set<HKQuantityType>, completion f: @escaping @Sendable ([HKQuantityType: HKUnit], (any Error)?) -> Void) { let u = Dictionary(uniqueKeysWithValues: t.map { ($0, usual($0)) }); Shelf.shared.queue.async { f(u, nil) } }
    open func preferredUnits(for t: Set<HKQuantityType>) async throws -> [HKQuantityType: HKUnit] { Dictionary(uniqueKeysWithValues: t.map { ($0, usual($0)) }) }

    open func enableBackgroundDelivery(for t: HKObjectType, frequency: HKUpdateFrequency, withCompletion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { Shelf.shared.queue.async { f(true, nil) } }
    open func enableBackgroundDelivery(for t: HKObjectType, frequency: HKUpdateFrequency) async throws {}
    open func disableBackgroundDelivery(for t: HKObjectType, withCompletion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { Shelf.shared.queue.async { f(true, nil) } }
    open func disableBackgroundDelivery(for t: HKObjectType) async throws {}
    open func disableAllBackgroundDelivery(completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { Shelf.shared.queue.async { f(true, nil) } }
    open func disableAllBackgroundDelivery() async throws {}
    open var workoutSessionMirroringStartHandler: ((HKWorkoutSession) -> Void)?
    /// There's no watch with this phone.
    open func startWatchApp(with c: HKWorkoutConfiguration, completion f: @escaping @Sendable (Bool, (any Error)?) -> Void) { Shelf.shared.queue.async { f(false, HKError.said(.unknownError, "No paired Apple Watch")) } }
    open func startWatchApp(toHandle c: HKWorkoutConfiguration) async throws { throw HKError.said(.unknownError, "No paired Apple Watch") }
    open func recoverActiveWorkoutSession(completion f: @escaping @Sendable (HKWorkoutSession?, (any Error)?) -> Void) { Shelf.shared.queue.async { f(nil, nil) } }
    open func recoverActiveWorkoutSession() async throws -> HKWorkoutSession? { nil }
}

// MARK: The system's sheet that asks; its looks and words weren't compared with Apple's

@MainActor final class AccessSheet: UITableViewController {
    private let groups: [(way: String, words: String, types: [HKObjectType])], done: (Set<String>) -> Void
    private var on: Set<String> = []
    static func show(_ share: [HKObjectType], _ read: [HKObjectType], _ done: @escaping (Set<String>) -> Void) {
        let scene = UIApplication.shared.connectedScenes.lazy.compactMap { $0 as? UIWindowScene }.first!
        // An app whose windows are in no scene gets one that is, for as long as it's asked.
        let own = scene.windows.contains { !$0.isHidden && $0.rootViewController != nil } ? nil : UIWindow(windowScene: scene)
        if let own { own.rootViewController = UIViewController(); own.isHidden = false }
        var top = (own ?? scene.keyWindow ?? scene.windows.first { !$0.isHidden && $0.rootViewController != nil }!).rootViewController!
        while let p = top.presentedViewController { top = p }
        let n = UINavigationController(rootViewController: AccessSheet(share, read) { own?.isHidden = true; done($0) })
        n.isModalInPresentation = true
        top.present(n, animated: true)
    }
    private init(_ share: [HKObjectType], _ read: [HKObjectType], _ done: @escaping (Set<String>) -> Void) {
        let name = HKSource.default().name
        groups = [("share", "Allow “\(name)” to write", share), ("read", "Allow “\(name)” to read", read)].filter { !$0.2.isEmpty }.map { (way: $0.0, words: $0.1, types: $0.2.sorted { Self.name($0) < Self.name($1) }) }
        self.done = done
        super.init(style: .insetGrouped)
    }
    required init?(coder: NSCoder) { nil }
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Health Access"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "type")
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Don’t Allow", primaryAction: UIAction(title: "Don’t Allow") { [unowned self] _ in MainActor.assumeIsolated { on = []; end() } })
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Allow", primaryAction: UIAction(title: "Allow") { [unowned self] _ in MainActor.assumeIsolated { end() } })
        turned()
    }
    private func end() { let (f, on) = (done, on); dismiss(animated: true) { f(on) } }
    private func turned() { navigationItem.rightBarButtonItem?.isEnabled = !on.isEmpty }
    private var every: Set<String> { Set(groups.flatMap { g in g.types.map { g.way + $0.identifier } }) }
    override func numberOfSections(in: UITableView) -> Int { groups.count + 1 }
    override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { s == 0 ? 1 : groups[s - 1].types.count }
    override func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { s == 0 ? nil : groups[s - 1].words }
    override func tableView(_ t: UITableView, titleForFooterInSection s: Int) -> String? { s == 0 ? "“\(HKSource.default().name)” would like to access and update your Health data." : (Bundle.main.object(forInfoDictionaryKey: groups[s - 1].way == "share" ? "NSHealthUpdateUsageDescription" : "NSHealthShareUsageDescription") as? String).map { "App Explanation: " + $0 } }
    override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let c = t.dequeueReusableCell(withIdentifier: "type", for: i)
        var words = c.defaultContentConfiguration()
        if i.section == 0 {
            words.text = on == every ? "Turn Off All" : "Turn On All"
            words.textProperties.color = .tintColor
            c.accessoryView = nil
        } else {
            let g = groups[i.section - 1], key = g.way + g.types[i.row].identifier, s = UISwitch()
            words.text = Self.name(g.types[i.row])
            s.isOn = on.contains(key)
            s.accessibilityLabel = words.text
            s.addAction(UIAction { [unowned self, unowned s] _ in MainActor.assumeIsolated { if s.isOn { on.insert(key) } else { on.remove(key) }; turned(); tableView.reloadRows(at: [IndexPath(row: 0, section: 0)], with: .none) } }, for: .valueChanged)
            (c.accessoryView, c.selectionStyle) = (s, .none)
        }
        c.contentConfiguration = words
        return c
    }
    override func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) {
        t.deselectRow(at: i, animated: true)
        guard i.section == 0 else { return }
        on = on == every ? [] : every
        t.reloadData()
        turned()
    }
    private static let names = ["StepCount": "Steps", "ActiveEnergyBurned": "Active Energy", "BasalEnergyBurned": "Resting Energy", "DistanceWalkingRunning": "Walking + Running Distance", "DistanceCycling": "Cycling Distance", "DistanceSwimming": "Swimming Distance", "BodyMass": "Weight", "BodyMassIndex": "Body Mass Index", "SleepAnalysis": "Sleep", "AppleExerciseTime": "Exercise Minutes", "AppleStandTime": "Stand Minutes", "AppleStandHour": "Stand Hours", "DietaryWater": "Water", "DietaryEnergyConsumed": "Dietary Energy", "DietaryCaffeine": "Caffeine", "DietaryProtein": "Protein", "DietaryCarbohydrates": "Carbohydrates", "DietaryFatTotal": "Total Fat", "MindfulSession": "Mindful Minutes", "HeartRateVariabilitySDNN": "Heart Rate Variability", "OxygenSaturation": "Blood Oxygen", "VO2Max": "Cardio Fitness", "MenstrualFlow": "Menstruation", "FlightsClimbed": "Flights Climbed", "BiologicalSex": "Sex"]
    private static func name(_ t: HKObjectType) -> String {
        if t is HKWorkoutType { return "Workouts" }
        if t.identifier == HKWorkoutRouteTypeIdentifier { return "Workout Routes" }
        let n = t.identifier.range(of: "Identifier").map { String(t.identifier[$0.upperBound...]) } ?? t.identifier
        return names[n] ?? n.reduce(into: "") { s, c in if c.isUppercase, !s.isEmpty, s.last?.isUppercase == false { s += " " }; s.append(c) }
    }
}
extension UIScene.ConnectionOptions {
    /// No workout goes on here once its app has gone, and so none opens it again.
    public var shouldHandleActiveWorkoutRecovery: Bool { false }
}
