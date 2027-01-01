import Foundation

// Who may know where the phone is, and who is told. The place is the one that the command or a test of the interface gives; without one
// it is as in a simulator that has none.

public protocol CLLocationManagerDelegate: NSObjectProtocol {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation])
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading)
    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool
    func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion)
    func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon], satisfying beaconConstraint: CLBeaconIdentityConstraint)
    func locationManager(_ manager: CLLocationManager, didFailRangingFor beaconConstraint: CLBeaconIdentityConstraint, error: any Error)
    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion)
    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion)
    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error)
    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: any Error)
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus)
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager)
    func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion)
    func locationManagerDidPauseLocationUpdates(_ manager: CLLocationManager)
    func locationManagerDidResumeLocationUpdates(_ manager: CLLocationManager)
    func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit)
}
extension CLLocationManagerDelegate {
    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {}
    public func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {}
    public func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { false }
    public func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {}
    public func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon], satisfying beaconConstraint: CLBeaconIdentityConstraint) {}
    public func locationManager(_ manager: CLLocationManager, didFailRangingFor beaconConstraint: CLBeaconIdentityConstraint, error: any Error) {}
    public func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {}
    public func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {}
    public func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {}
    public func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: any Error) {}
    public func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {}
    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {}
    public func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion) {}
    public func locationManagerDidPauseLocationUpdates(_ manager: CLLocationManager) {}
    public func locationManagerDidResumeLocationUpdates(_ manager: CLLocationManager) {}
    public func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit) {}
}

/// What the phone knows, for every manager of the app.
enum Satellites {
    nonisolated(unsafe) static var managers: [() -> CLLocationManager?] = []
    nonisolated(unsafe) static var ears: [Int: () -> Void] = [:]
    nonisolated(unsafe) private static var hears = false, asks = false, next = 0
    /// Lasts only as long as the app is open
    nonisolated(unsafe) static var once = false
    static func listen() { if !hears { hears = true; _Place.heard.append { each { $0.moved() }; ears.values.forEach { $0() } } } }
    static func each(_ f: (CLLocationManager) -> Void) { managers.removeAll { $0() == nil }; managers.forEach { $0().map(f) } }
    static func hear(_ f: @escaping () -> Void) -> Int { listen(); next += 1; ears[next] = f; return next }

    static var status: CLAuthorizationStatus {
        if once { return .authorizedWhenInUse }
        switch _Permissions.status("location") {
        case .undetermined: return .notDetermined
        case .denied: return .denied
        case .granted: return _Permissions.status("location always") == .granted ? .authorizedAlways : .authorizedWhenInUse
        }
    }
    static var mayKnow: Bool { let s = status; return s == .authorizedAlways || s == .authorizedWhenInUse }
    static var location: CLLocation? {
        _Place.now.map { p in
            CLLocation(coordinate: CLLocationCoordinate2D(latitude: p[0], longitude: p[1]), altitude: p[2], horizontalAccuracy: p[3], verticalAccuracy: p[4], course: p[5], courseAccuracy: p[6], speed: p[7], speedAccuracy: p[8], timestamp: Date(), sourceInfo: CLLocationSourceInformation(softwareSimulationState: true, andExternalAccessoryState: false))
        }
    }
    private static func said(_ key: String) -> String? { (Bundle.main.object(forInfoDictionaryKey: key) as? String).flatMap { $0.isEmpty ? nil : $0 } }
    /// The phone asks once. Without the app's own words for what it wants it an app is told on the console and nobody is asked.
    static func ask(always: Bool) {
        let use = said("NSLocationWhenInUseUsageDescription"), both = said("NSLocationAlwaysAndWhenInUseUsageDescription")
        let now = status
        guard let use, !always || both != nil else {
            fputs("This app has attempted to access privacy-sensitive data without a usage description. The app's Info.plist must contain \(always ? "both “NSLocationAlwaysAndWhenInUseUsageDescription” and “NSLocationWhenInUseUsageDescription” keys with string values" : "an “NSLocationWhenInUseUsageDescription” key with a string value") explaining to the user how the app uses this data\n", stderr)
            return
        }
        func changed(_ s: _Permissions.Status, always a: Bool) { _Permissions.set("location", s); _Permissions.set("location always", a ? .granted : .undetermined); told() }
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
        guard !asks else { return }
        if now == .notDetermined {
            // Where nobody can answer, in a test inside of the app, it is as if nobody had: the test says what it wants by `BLINKRUN_…`.
            guard let show = _Permissions.show else { return }
            asks = true
            show("Allow “\(name)” to use your location?", always ? both : use, ["Allow Once", "Allow While Using App", "Don’t Allow"]) { n in
                asks = false
                if n == 0 { once = true; told() } else { changed(n == 1 ? .granted : .denied, always: false) }
            }
        } else if always, now == .authorizedWhenInUse, !once, _Permissions.status("location asked") == .undetermined, let show = _Permissions.show {
            asks = true
            _Permissions.set("location asked", .granted)
            show("Allow “\(name)” to also use your location even when you are not using the app?", both, ["Keep Only While Using", "Change to Always Allow"]) { n in asks = false; if n == 1 { changed(.granted, always: true) } }
        }
    }
    static func told() { DispatchQueue.main.async { each { $0.allowed() }; ears.values.forEach { $0() } } }
}

open class CLLocationManager: NSObject, @unchecked Sendable {
    public override init() { super.init(); Satellites.listen(); Satellites.managers.append { [weak self] in self } }
    open weak var delegate: (any CLLocationManagerDelegate)? { didSet { if delegate != nil { later { $0.locationManagerDidChangeAuthorization($1); $0.locationManager($1, didChangeAuthorization: $1.authorizationStatus) } } } }
    open var authorizationStatus: CLAuthorizationStatus { Satellites.status }
    open class func authorizationStatus() -> CLAuthorizationStatus { Satellites.status }
    open var accuracyAuthorization: CLAccuracyAuthorization { .fullAccuracy }
    open var isAuthorizedForWidgetUpdates: Bool { false }
    open class func locationServicesEnabled() -> Bool { true }
    open class func headingAvailable() -> Bool { false }
    open class func significantLocationChangeMonitoringAvailable() -> Bool { true }
    open class func isMonitoringAvailable(for c: AnyClass) -> Bool { c == CLCircularRegion.self || c == CLBeaconRegion.self }
    open class func isRangingAvailable() -> Bool { false }
    open var activityType = CLActivityType.other, distanceFilter = kCLDistanceFilterNone, desiredAccuracy = kCLLocationAccuracyBest, pausesLocationUpdatesAutomatically = true, allowsBackgroundLocationUpdates = false, showsBackgroundLocationIndicator = false
    open var headingFilter: CLLocationDegrees = 1, headingOrientation = CLDeviceOrientation.portrait
    open var heading: CLHeading? { nil }
    open var location: CLLocation? { Satellites.mayKnow ? Satellites.location : nil }
    open var maximumRegionMonitoringDistance: CLLocationDistance { 400_000 }

    /// What is told comes later, after what the app is doing now.
    private func later(_ f: @escaping (any CLLocationManagerDelegate, CLLocationManager) -> Void) { DispatchQueue.main.async { [weak self] in if let self, let d = delegate { f(d, self) } } }
    private func fail(_ c: CLError.Code) { later { $0.locationManager($1, didFailWithError: CLError(c)) } }

    open func requestWhenInUseAuthorization() { Satellites.ask(always: false) }
    open func requestAlwaysAuthorization() { Satellites.ask(always: true) }
    open func requestTemporaryFullAccuracyAuthorization(withPurposeKey: String, completion: ((any Error)?) -> Void) { completion(nil) }
    open func requestTemporaryFullAccuracyAuthorization(withPurposeKey: String) async throws {}
    fileprivate func allowed() {
        guard let d = delegate else { return }
        d.locationManagerDidChangeAuthorization(self)
        d.locationManager(self, didChangeAuthorization: authorizationStatus)
        if updates || changes { begin() }
        regions.values.forEach { state(of: $0.region, tells: false) }
    }

    private var updates = false, changes = false, once = false, last: CLLocation?
    open func startUpdatingLocation() { updates = true; begin() }
    open func stopUpdatingLocation() { updates = false; last = nil }
    open func startMonitoringSignificantLocationChanges() { changes = true; begin() }
    open func stopMonitoringSignificantLocationChanges() { changes = false }
    open func requestLocation() { once = true; begin() }
    private func begin() {
        switch Satellites.status {
        // Nobody has been asked yet: it begins once somebody allows it.
        case .notDetermined: if once { once = false; fail(.denied) }; return
        case .restricted, .denied: once = false; return fail(.denied)
        default: break
        }
        guard Satellites.location != nil else { once = false; return fail(.locationUnknown) }
        later { _, m in m.tell() }
    }
    private func tell() {
        guard Satellites.mayKnow, updates || changes || once, let now = Satellites.location else { return }
        if !once, distanceFilter > 0, let last, now.distance(from: last) < distanceFilter { return }
        (once, last) = (false, now)
        delegate?.locationManager(self, didUpdateLocations: [now])
    }
    /// The phone is elsewhere.
    fileprivate func moved() {
        later { _, m in
            if Satellites.location == nil { if m.updates { m.fail(.locationUnknown) } } else { m.tell() }
            m.regions.values.forEach { m.state(of: $0.region, tells: false) }
        }
    }

    // MARK: Regions

    private var regions: [String: (region: CLRegion, inside: CLRegionState)] = [:]
    open var monitoredRegions: Set<CLRegion> { Set(regions.values.map(\.region)) }
    open var rangedBeaconConstraints: Set<CLBeaconIdentityConstraint> { [] }
    open func startMonitoring(for r: CLRegion) {
        guard Satellites.mayKnow else { return later { $0.locationManager($1, monitoringDidFailFor: r, withError: CLError(.regionMonitoringDenied)) } }
        regions[r.identifier] = (r, .unknown)
        later { d, m in d.locationManager(m, didStartMonitoringFor: r); m.state(of: r, tells: false) }
    }
    open func stopMonitoring(for r: CLRegion) { regions[r.identifier] = nil }
    open func requestState(for r: CLRegion) { later { _, m in m.state(of: r, tells: true) } }
    private func state(of r: CLRegion, tells: Bool) {
        var now = CLRegionState.unknown
        if let c = r as? CLCircularRegion, let l = location { now = c.contains(l.coordinate) ? .inside : .outside }
        let was = regions[r.identifier]?.inside
        if regions[r.identifier] != nil { regions[r.identifier]!.inside = now }
        if tells || was != nil && was != now { delegate?.locationManager(self, didDetermineState: now, for: r) }
        if was == .outside, now == .inside, r.notifyOnEntry { delegate?.locationManager(self, didEnterRegion: r) }
        if was == .inside, now == .outside, r.notifyOnExit { delegate?.locationManager(self, didExitRegion: r) }
    }
    open func startRangingBeacons(satisfying c: CLBeaconIdentityConstraint) { later { $0.locationManager($1, didFailRangingFor: c, error: CLError(.rangingUnavailable)) } }
    open func stopRangingBeacons(satisfying c: CLBeaconIdentityConstraint) {}

    // MARK: What a simulator never tells

    open func startUpdatingHeading() {}
    open func stopUpdatingHeading() {}
    open func dismissHeadingCalibrationDisplay() {}
    open func startMonitoringVisits() {}
    open func stopMonitoringVisits() {}
}
