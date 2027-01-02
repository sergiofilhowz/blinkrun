import Foundation

// Who may know where the phone is, and who is told. The place is the one that the command or a test of the interface gives; without one
// it is as in a simulator that has none.

@objc public protocol CLLocationManagerDelegate: NSObjectProtocol {
    @objc optional func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation])
    @objc optional func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading)
    @objc optional func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool
    @objc optional func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion)
    @objc optional func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon], satisfying beaconConstraint: CLBeaconIdentityConstraint)
    @objc optional func locationManager(_ manager: CLLocationManager, didFailRangingFor beaconConstraint: CLBeaconIdentityConstraint, error: any Error)
    @objc optional func locationManager(_ manager: CLLocationManager, didRangeBeacons beacons: [CLBeacon], in region: CLBeaconRegion)
    @objc optional func locationManager(_ manager: CLLocationManager, rangingBeaconsDidFailFor region: CLBeaconRegion, withError error: any Error)
    @objc optional func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion)
    @objc optional func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion)
    @objc optional func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error)
    @objc optional func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: any Error)
    @objc optional func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus)
    @objc optional func locationManagerDidChangeAuthorization(_ manager: CLLocationManager)
    @objc optional func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion)
    @objc optional func locationManagerDidPauseLocationUpdates(_ manager: CLLocationManager)
    @objc optional func locationManagerDidResumeLocationUpdates(_ manager: CLLocationManager)
    @objc optional func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit)
    @objc optional func locationManager(_ manager: CLLocationManager, didFinishDeferredUpdatesWithError error: (any Error)?)
}

/// What the phone knows, for every manager of the app.
enum Satellites {
    nonisolated(unsafe) static var managers: [() -> CLLocationManager?] = []
    nonisolated(unsafe) static var ears: [Int: () -> Void] = [:]
    nonisolated(unsafe) private static var hears = false, asks = false, next = 0
    /// Lasts only as long as the app is open
    nonisolated(unsafe) static var once = false
    static func listen() { if !hears { hears = true; _WhereItIs.heard.append { each { $0.moved() }; ears.values.forEach { $0() } } } }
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
    private static func place(_ p: [Double], _ t: Date) -> CLLocation {
        CLLocation(coordinate: CLLocationCoordinate2D(latitude: p[0], longitude: p[1]), altitude: p[2], horizontalAccuracy: p[3], verticalAccuracy: p[4], course: p[5], courseAccuracy: p[6], speed: p[7], speedAccuracy: p[8], timestamp: t, sourceInfo: CLLocationSourceInformation(softwareSimulationState: true, andExternalAccessoryState: false))
    }
    /// Where it is, looked up now
    static var location: CLLocation? { _WhereItIs.now.map { place($0, Date()) } }
    /// Where it was when it last knew
    static var last: CLLocation? { _WhereItIs.last.map { place($0.place, $0.at) } }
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
            show("location", "Allow “\(name)” to use your location?", use, ["Allow Once", "Allow While Using App", "Don’t Allow"]) { n in
                asks = false
                // Who was asked for always and says "while using" is asked again by the phone much later; until then the app has always.
                if n == 0 { once = true; told() } else { changed(n == 1 ? .granted : .denied, always: n == 1 && always) }
            }
        } else if always, now == .authorizedWhenInUse, !once, _Permissions.status("location asked") == .undetermined, let show = _Permissions.show {
            asks = true
            _Permissions.set("location asked", .granted)
            show("location", "Allow “\(name)” to also use your location even when you are not using the app?", both, ["Keep Only While Using", "Change to Always Allow"]) { n in asks = false; if n == 1 { changed(.granted, always: true) } }
        }
    }
    static func told() { DispatchQueue.main.async { each { $0.allowed() }; ears.values.forEach { $0() } } }
}

open class CLLocationManager: NSObject, @unchecked Sendable {
    public override init() { super.init(); Satellites.listen(); Satellites.managers.append { [weak self] in self } }
    open weak var delegate: (any CLLocationManagerDelegate)? { didSet { if delegate != nil { later { $1.tells($0) } } } }
    open var authorizationStatus: CLAuthorizationStatus { Satellites.status }
    open class func authorizationStatus() -> CLAuthorizationStatus { Satellites.status }
    open var accuracyAuthorization: CLAccuracyAuthorization { Satellites.status == .denied ? .reducedAccuracy : .fullAccuracy }
    open var isAuthorizedForWidgetUpdates: Bool { false }
    open class func locationServicesEnabled() -> Bool { true }
    open class func headingAvailable() -> Bool { false }
    open class func significantLocationChangeMonitoringAvailable() -> Bool { true }
    /// A simulator watches no region.
    open class func isMonitoringAvailable(for c: AnyClass) -> Bool { false }
    open class func isRangingAvailable() -> Bool { false }
    open var activityType = CLActivityType.other, distanceFilter = kCLDistanceFilterNone, desiredAccuracy = kCLLocationAccuracyBest, pausesLocationUpdatesAutomatically = false, allowsBackgroundLocationUpdates = false, showsBackgroundLocationIndicator = false
    open var headingFilter: CLLocationDegrees = 1, headingOrientation = CLDeviceOrientation.portrait
    open var headingBody: (any CLBodyIdentifiable)?
    open var heading: CLHeading? { nil }
    open var location: CLLocation? { Satellites.mayKnow && _WhereItIs.now != nil ? Satellites.last : nil }
    open var maximumRegionMonitoringDistance: CLLocationDistance { 2_128_000 }

    /// What is told comes later, after what the app is doing now.
    private func later(_ f: @escaping (any CLLocationManagerDelegate, CLLocationManager) -> Void) { DispatchQueue.main.async { [weak self] in if let self, let d = delegate { f(d, self) } } }
    private func fail(_ c: CLError.Code) { later { $0.locationManager?($1, didFailWithError: CLError(c)) } }

    open func requestWhenInUseAuthorization() { Satellites.ask(always: false) }
    open func requestAlwaysAuthorization() { Satellites.ask(always: true) }
    open func requestTemporaryFullAccuracyAuthorization(withPurposeKey: String, completion: ((any Error)?) -> Void) { completion(nil) }
    open func requestTemporaryFullAccuracyAuthorization(withPurposeKey: String) async throws {}
    /// The older way is for who doesn't know the newer one.
    private func tells(_ d: any CLLocationManagerDelegate) { if d.locationManagerDidChangeAuthorization?(self) == nil { d.locationManager?(self, didChangeAuthorization: authorizationStatus) } }
    fileprivate func allowed() {
        guard let d = delegate else { return }
        tells(d)
        if updates || changes { begin() }
    }

    private var updates = false, changes = false, once = false, last: CLLocation?
    open func startUpdatingLocation() { updates = true; begin() }
    open func stopUpdatingLocation() { updates = false; last = nil }
    open func startMonitoringSignificantLocationChanges() { changes = true; begin() }
    open func stopMonitoringSignificantLocationChanges() { changes = false }
    /// Who is told of every place has this one with the next.
    open func requestLocation() { once = true; if !updates || Satellites.status == .notDetermined { begin() } }
    private func begin() {
        switch Satellites.status {
        // Nobody has been asked yet: it begins once somebody allows it.
        case .notDetermined:
            if once { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in if let self, Satellites.status == .notDetermined { once = false; fail(.denied) } } }
            return
        case .restricted, .denied: once = false; return fail(.denied)
        default: break
        }
        guard Satellites.location != nil else {
            once = false
            if let l = Satellites.last { later { $0.locationManager?($1, didUpdateLocations: [l]) } }
            return fail(.locationUnknown)
        }
        later { _, m in m.tell() }
    }
    private func tell() {
        guard Satellites.mayKnow, updates || changes || once, let now = Satellites.location else { return }
        if !once, distanceFilter > 0, let last, now.distance(from: last) < distanceFilter { return }
        (once, last) = (false, now)
        delegate?.locationManager?(self, didUpdateLocations: [now])
    }
    /// The phone is elsewhere.
    fileprivate func moved() {
        later { _, m in
            if Satellites.location == nil { if m.updates { m.fail(.locationUnknown) } } else { m.tell() }
        }
    }

    // MARK: Regions

    open var monitoredRegions: Set<CLRegion> { [] }
    open var rangedBeaconConstraints: Set<CLBeaconIdentityConstraint> { [] }
    open func startMonitoring(for r: CLRegion) { later { $0.locationManager?($1, monitoringDidFailFor: r, withError: CLError(Satellites.mayKnow ? .regionMonitoringFailure : .regionMonitoringDenied)) } }
    open func stopMonitoring(for r: CLRegion) {}
    open func requestState(for r: CLRegion) {}
    open func startRangingBeacons(satisfying c: CLBeaconIdentityConstraint) { later { $0.locationManager?($1, didFailRangingFor: c, error: CLError(.rangingUnavailable)) } }
    open func stopRangingBeacons(satisfying c: CLBeaconIdentityConstraint) {}
    open var rangedRegions: Set<CLRegion> { [] }
    open func startRangingBeacons(in r: CLBeaconRegion) { later { $0.locationManager?($1, rangingBeaconsDidFailFor: r, withError: CLError(.rangingUnavailable)) } }
    open func stopRangingBeacons(in r: CLBeaconRegion) {}

    // MARK: What a simulator never tells

    open func startUpdatingHeading() {}
    open func startMonitoringLocationPushes(completion: (@Sendable (Data?, (any Error)?) -> Void)? = nil) { unready("pushes that ask where the phone is") }
    open func stopMonitoringLocationPushes() {}
    open func stopUpdatingHeading() {}
    open func dismissHeadingCalibrationDisplay() {}
    open func startMonitoringVisits() {}
    open func stopMonitoringVisits() {}
}

/// For the button of CoreLocationUI: who taps it gives the place for as long as the app is open. The first time the phone asks whether it was meant.
public enum _LocationOnce {
    public static func give(_ then: @escaping () -> Void) {
        func yes() { if !Satellites.mayKnow { Satellites.once = true; Satellites.told() }; then() }
        guard !Satellites.mayKnow, _Permissions.status("location button") == .undetermined, let show = _Permissions.show else { return yes() }
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
        show("location button", "“\(name)” can only access your location when you choose to share it", "When you share your location with this app, a blue location indicator will appear in the status bar.", ["Not Now", "OK"]) { if $0 == 1 { _Permissions.set("location button", .granted); yes() } else { then() } }
    }
}
