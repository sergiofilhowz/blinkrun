@_exported import Foundation

public typealias CLLocationDegrees = Double
public typealias CLLocationAccuracy = Double
public typealias CLLocationDistance = Double
public typealias CLLocationSpeed = Double
public typealias CLLocationSpeedAccuracy = Double
public typealias CLLocationDirection = Double
public typealias CLLocationDirectionAccuracy = Double
public typealias CLHeadingComponentValue = Double
public typealias CLBeaconMajorValue = UInt16
public typealias CLBeaconMinorValue = UInt16
public let kCLDistanceFilterNone: CLLocationDistance = -1, kCLHeadingFilterNone: CLLocationDegrees = -1, CLLocationDistanceMax: CLLocationDistance = .greatestFiniteMagnitude, CLTimeIntervalMax: TimeInterval = .greatestFiniteMagnitude
public let kCLLocationAccuracyBestForNavigation: CLLocationAccuracy = -2, kCLLocationAccuracyBest: CLLocationAccuracy = -1, kCLLocationAccuracyNearestTenMeters: CLLocationAccuracy = 10, kCLLocationAccuracyHundredMeters: CLLocationAccuracy = 100, kCLLocationAccuracyKilometer: CLLocationAccuracy = 1000, kCLLocationAccuracyThreeKilometers: CLLocationAccuracy = 3000, kCLLocationAccuracyReduced: CLLocationAccuracy = 6_380_000

@_foreign public struct CLLocationCoordinate2D: Sendable {
    public var latitude: CLLocationDegrees, longitude: CLLocationDegrees
    public init() { (latitude, longitude) = (0, 0) }
    public init(latitude: CLLocationDegrees, longitude: CLLocationDegrees) { (self.latitude, self.longitude) = (latitude, longitude) }
}
public let kCLLocationCoordinate2DInvalid = CLLocationCoordinate2D(latitude: -180, longitude: -180)
public func CLLocationCoordinate2DMake(_ a: CLLocationDegrees, _ b: CLLocationDegrees) -> CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: a, longitude: b) }
public func CLLocationCoordinate2DIsValid(_ c: CLLocationCoordinate2D) -> Bool { abs(c.latitude) <= 90 && abs(c.longitude) <= 180 }

@_foreign public enum CLAuthorizationStatus: Int32, Sendable { case notDetermined, restricted, denied, authorizedAlways, authorizedWhenInUse; public static var authorized: Self { .authorizedAlways } }
@_foreign public enum CLAccuracyAuthorization: Int, Sendable { case fullAccuracy, reducedAccuracy }
@_foreign public enum CLActivityType: Int, Sendable { case other = 1, automotiveNavigation, fitness, otherNavigation, airborne, maritime }
@_foreign public enum CLRegionState: Int, Sendable { case unknown, inside, outside }
@_foreign public enum CLProximity: Int, Sendable { case unknown, immediate, near, far }
@_foreign public enum CLDeviceOrientation: Int32, Sendable { case unknown, portrait, portraitUpsideDown, landscapeLeft, landscapeRight, faceUp, faceDown }

public let kCLErrorDomain = "kCLErrorDomain", kCLErrorUserInfoAlternateRegionKey = "kCLErrorUserInfoAlternateRegionKey"
public struct CLError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CLError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CLError;
        case locationUnknown, denied, network, headingFailure, regionMonitoringDenied, regionMonitoringFailure, regionMonitoringSetupDelayed, regionMonitoringResponseDelayed, geocodeFoundNoResult, geocodeFoundPartialResult, geocodeCanceled, deferredFailed
        case deferredNotUpdatingLocation, deferredAccuracyTooLow, deferredDistanceFiltered, deferredCanceled, rangingUnavailable, rangingFailure, promptDeclined, historicalLocationError
    }
    public static var errorDomain: String { kCLErrorDomain }
    public static let deferredFailed = Code.deferredFailed, deferredNotUpdatingLocation = Code.deferredNotUpdatingLocation, deferredAccuracyTooLow = Code.deferredAccuracyTooLow, deferredDistanceFiltered = Code.deferredDistanceFiltered, deferredCanceled = Code.deferredCanceled
    public var alternateRegion: CLRegion? { _nsError.userInfo[kCLErrorUserInfoAlternateRegionKey] as? CLRegion }
    public static let locationUnknown = Code.locationUnknown, denied = Code.denied, network = Code.network, headingFailure = Code.headingFailure, regionMonitoringDenied = Code.regionMonitoringDenied, regionMonitoringFailure = Code.regionMonitoringFailure, regionMonitoringSetupDelayed = Code.regionMonitoringSetupDelayed, regionMonitoringResponseDelayed = Code.regionMonitoringResponseDelayed
    public static let geocodeFoundNoResult = Code.geocodeFoundNoResult, geocodeFoundPartialResult = Code.geocodeFoundPartialResult, geocodeCanceled = Code.geocodeCanceled, rangingUnavailable = Code.rangingUnavailable, rangingFailure = Code.rangingFailure, promptDeclined = Code.promptDeclined, historicalLocationError = Code.historicalLocationError
}

public let CLLocationPushServiceErrorDomain = "CLLocationPushServiceErrorDomain", CL_TARGET_SUPPORTS_CONDITIONS: Int32 = 1
public struct CLLocationPushServiceError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CLLocationPushServiceError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CLLocationPushServiceError; case unknown, missingPushExtension, missingPushServerEnvironment, missingEntitlement, unsupportedPlatform }
    public static var errorDomain: String { CLLocationPushServiceErrorDomain }
    public static let unknown = Code.unknown, missingPushExtension = Code.missingPushExtension, missingPushServerEnvironment = Code.missingPushServerEnvironment, missingEntitlement = Code.missingEntitlement, unsupportedPlatform = Code.unsupportedPlatform
}
/// An extension that a push from the app's server starts, to hear where the phone is.
@objc public protocol CLLocationPushServiceExtension: NSObjectProtocol {
    func didReceiveLocationPushPayload(_ payload: [String: Any], completion: @escaping @Sendable () -> Void)
    @objc optional func serviceExtensionWillTerminate()
}
/// What a heading is turned by: a view or a window.
public protocol CLBodyIdentifiable: NSObjectProtocol {}

/// Tests make floors and visits of their own, as subclasses.
open class CLFloor: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open private(set) var level = 0
    public override init() {}
    public required init?(coder c: NSCoder) { level = c.decodeInteger(forKey: "level") }
    open func encode(with c: NSCoder) { c.encode(level, forKey: "level") }
    open class var supportsSecureCoding: Bool { true }
    public func copy(with: NSZone? = nil) -> Any { self }
}
public final class CLLocationSourceInformation: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(isSimulatedBySoftware, forKey: "simulated"); c.encode(isProducedByAccessory, forKey: "accessory") }
    public convenience init?(coder c: NSCoder) { self.init(softwareSimulationState: c.decodeBool(forKey: "simulated"), andExternalAccessoryState: c.decodeBool(forKey: "accessory")) }
    public let isSimulatedBySoftware: Bool, isProducedByAccessory: Bool
    public init(softwareSimulationState s: Bool, andExternalAccessoryState a: Bool) { (isSimulatedBySoftware, isProducedByAccessory) = (s, a) }
    public func copy(with: NSZone? = nil) -> Any { self }
}
open class CLLocation: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let coordinate: CLLocationCoordinate2D, altitude: CLLocationDistance, ellipsoidalAltitude: CLLocationDistance, horizontalAccuracy: CLLocationAccuracy, verticalAccuracy: CLLocationAccuracy
    public let course: CLLocationDirection, courseAccuracy: CLLocationDirectionAccuracy, speed: CLLocationSpeed, speedAccuracy: CLLocationSpeedAccuracy, timestamp: Date, sourceInformation: CLLocationSourceInformation?
    public var floor: CLFloor? { nil }
    public init(coordinate c: CLLocationCoordinate2D, altitude: CLLocationDistance, horizontalAccuracy h: CLLocationAccuracy, verticalAccuracy v: CLLocationAccuracy, course: CLLocationDirection, courseAccuracy: CLLocationDirectionAccuracy, speed: CLLocationSpeed, speedAccuracy: CLLocationSpeedAccuracy, timestamp: Date, sourceInfo: CLLocationSourceInformation) {
        (coordinate, self.altitude, ellipsoidalAltitude, horizontalAccuracy, verticalAccuracy) = (c, altitude, 0, h, v)
        (self.course, self.courseAccuracy, self.speed, self.speedAccuracy, self.timestamp, sourceInformation) = (course, courseAccuracy, speed, speedAccuracy, timestamp, sourceInfo)
    }
    fileprivate init(_ c: CLLocationCoordinate2D, _ altitude: Double, _ h: Double, _ v: Double, _ course: Double, _ ca: Double, _ speed: Double, _ sa: Double, _ t: Date) {
        (coordinate, self.altitude, ellipsoidalAltitude, horizontalAccuracy, verticalAccuracy) = (c, altitude, 0, h, v)
        (self.course, courseAccuracy, self.speed, speedAccuracy, timestamp, sourceInformation) = (course, ca, speed, sa, t, nil)
    }
    public convenience init(latitude: CLLocationDegrees, longitude: CLLocationDegrees) { self.init(CLLocationCoordinate2D(latitude: latitude, longitude: longitude), 0, 0, -1, -1, -1, -1, -1, Date()) }
    public convenience init(coordinate c: CLLocationCoordinate2D, altitude: CLLocationDistance, horizontalAccuracy h: CLLocationAccuracy, verticalAccuracy v: CLLocationAccuracy, timestamp: Date) { self.init(c, altitude, h, v, -1, -1, -1, -1, timestamp) }
    public convenience init(coordinate c: CLLocationCoordinate2D, altitude: CLLocationDistance, horizontalAccuracy h: CLLocationAccuracy, verticalAccuracy v: CLLocationAccuracy, course: CLLocationDirection, speed: CLLocationSpeed, timestamp: Date) { self.init(c, altitude, h, v, course, -1, speed, -1, timestamp) }
    public convenience init(coordinate c: CLLocationCoordinate2D, altitude: CLLocationDistance, horizontalAccuracy h: CLLocationAccuracy, verticalAccuracy v: CLLocationAccuracy, course: CLLocationDirection, courseAccuracy: CLLocationDirectionAccuracy, speed: CLLocationSpeed, speedAccuracy: CLLocationSpeedAccuracy, timestamp: Date) { self.init(c, altitude, h, v, course, courseAccuracy, speed, speedAccuracy, timestamp) }

    public static var supportsSecureCoding: Bool { true }
    private static let keys = ["latitude", "longitude", "altitude", "horizontal", "vertical", "course", "courseAccuracy", "speed", "speedAccuracy"]
    public func encode(with c: NSCoder) { for (k, v) in zip(Self.keys, [coordinate.latitude, coordinate.longitude, altitude, horizontalAccuracy, verticalAccuracy, course, courseAccuracy, speed, speedAccuracy]) { c.encode(v, forKey: k) }; c.encode(timestamp.timeIntervalSinceReferenceDate, forKey: "time") }
    public required init?(coder c: NSCoder) {
        let v = Self.keys.map { c.decodeDouble(forKey: $0) }
        (coordinate, altitude, ellipsoidalAltitude, horizontalAccuracy, verticalAccuracy) = (CLLocationCoordinate2D(latitude: v[0], longitude: v[1]), v[2], 0, v[3], v[4])
        (course, courseAccuracy, speed, speedAccuracy, timestamp, sourceInformation) = (v[5], v[6], v[7], v[8], Date(timeIntervalSinceReferenceDate: c.decodeDouble(forKey: "time")), nil)
    }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override var description: String {
        func d(_ v: Double) -> String { String(format: "%+.8f", v) }
        return "<\(d(coordinate.latitude)),\(d(coordinate.longitude))> +/- \(String(format: "%.2f", horizontalAccuracy))m (speed \(String(format: "%.2f", speed)) mps / course \(String(format: "%.2f", course))) @ \(DateFormatter.localizedString(from: timestamp, dateStyle: .short, timeStyle: .full))"
    }
    /// Along the ground of the earth as GPS has it (Vincenty).
    public func distance(from o: CLLocation) -> CLLocationDistance { Self.geodesic(coordinate, o.coordinate) }
    static func geodesic(_ p: CLLocationCoordinate2D, _ q: CLLocationCoordinate2D) -> Double {
        let a = 6_378_137.0, f = 1 / 298.257223563, b = a * (1 - f), r = Double.pi / 180
        let u1 = atan((1 - f) * tan(p.latitude * r)), u2 = atan((1 - f) * tan(q.latitude * r)), l = remainder(q.longitude - p.longitude, 360) * r
        let (s1, c1, s2, c2) = (sin(u1), cos(u1), sin(u2), cos(u2))
        var x = l, turn = 0, sinS = 0.0, cosS = 0.0, arc = 0.0, cos2A = 0.0, mid = 0.0
        while turn < 200 {
            sinS = hypot(c2 * sin(x), c1 * s2 - s1 * c2 * cos(x))
            if sinS == 0 { return 0 }
            cosS = s1 * s2 + c1 * c2 * cos(x); arc = atan2(sinS, cosS)
            let sinA = c1 * c2 * sin(x) / sinS
            cos2A = 1 - sinA * sinA; mid = cos2A == 0 ? 0 : cosS - 2 * s1 * s2 / cos2A
            let c = f / 16 * cos2A * (4 + f * (4 - 3 * cos2A)), was = x
            x = l + (1 - c) * f * sinA * (arc + c * sinS * (mid + c * cosS * (2 * mid * mid - 1)))
            if abs(x - was) < 1e-12 { break }
            turn += 1
        }
        // Almost on the other side of the earth it finds no way: over a pole is about the shortest.
        if turn == 200 || abs(x) > .pi { return .pi * b - abs(abs(p.latitude) - abs(q.latitude)) * r * b }
        let k = cos2A * (a * a - b * b) / (b * b), big = 1 + k / 16384 * (4096 + k * (-768 + k * (320 - 175 * k))), small = k / 1024 * (256 + k * (-128 + k * (74 - 47 * k)))
        let d = small * sinS * (mid + small / 4 * (cosS * (2 * mid * mid - 1) - small / 6 * mid * (4 * sinS * sinS - 3) * (4 * mid * mid - 3)))
        return b * big * (arc - d)
    }
}
public final class CLVisit: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let arrivalDate: Date, departureDate: Date, coordinate: CLLocationCoordinate2D, horizontalAccuracy: CLLocationAccuracy
    private init(_ c: CLLocationCoordinate2D, _ a: Date, _ d: Date, _ h: CLLocationAccuracy) { (coordinate, arrivalDate, departureDate, horizontalAccuracy) = (c, a, d, h) }
    public override convenience init() { self.init(CLLocationCoordinate2D(), .distantPast, .distantFuture, 0) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(coordinate); c.encode(arrivalDate, forKey: "arrival"); c.encode(departureDate, forKey: "departure"); c.encode(horizontalAccuracy, forKey: "accuracy") }
    public convenience init?(coder c: NSCoder) { self.init(c.coordinate, c.date("arrival") ?? .distantPast, c.date("departure") ?? .distantFuture, c.decodeDouble(forKey: "accuracy")) }
}
public final class CLHeading: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let magneticHeading: CLLocationDirection, trueHeading: CLLocationDirection, headingAccuracy: CLLocationDirection, x: CLHeadingComponentValue, y: CLHeadingComponentValue, z: CLHeadingComponentValue, timestamp: Date
    public override init() { (magneticHeading, trueHeading, headingAccuracy, x, y, z, timestamp) = (-1, -1, -1, 0, 0, 0, Date()) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { for (k, n) in [("magnetic", magneticHeading), ("true", trueHeading), ("accuracy", headingAccuracy), ("x", x), ("y", y), ("z", z)] { c.encode(n, forKey: k) }; c.encode(timestamp, forKey: "time") }
    public init?(coder c: NSCoder) { func n(_ k: String) -> Double { c.decodeDouble(forKey: k) }; (magneticHeading, trueHeading, headingAccuracy, x, y, z, timestamp) = (n("magnetic"), n("true"), n("accuracy"), n("x"), n("y"), n("z"), c.date("time") ?? Date()) }
}
extension NSCoder {
    fileprivate func encode(_ c: CLLocationCoordinate2D) { encode(c.latitude, forKey: "latitude"); encode(c.longitude, forKey: "longitude") }
    fileprivate var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: decodeDouble(forKey: "latitude"), longitude: decodeDouble(forKey: "longitude")) }
    fileprivate func date(_ k: String) -> Date? { decodeObject(of: NSDate.self, forKey: k) as Date? }
    fileprivate func words(_ k: String) -> String? { decodeObject(of: NSString.self, forKey: k) as String? }
}

// MARK: Regions

open class CLRegion: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let identifier: String
    open var notifyOnEntry = true, notifyOnExit = true
    init(_ id: String) { identifier = id }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(identifier, forKey: "identifier"); c.encode(notifyOnEntry, forKey: "entry"); c.encode(notifyOnExit, forKey: "exit") }
    public required init?(coder c: NSCoder) { guard let id = c.words("identifier") else { return nil }; identifier = id; super.init(); (notifyOnEntry, notifyOnExit) = (c.decodeBool(forKey: "entry"), c.decodeBool(forKey: "exit")) }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? CLRegion).map { type(of: $0) == type(of: self) && $0.identifier == identifier } ?? false }
    open override var hash: Int { identifier.hashValue }
}
open class CLCircularRegion: CLRegion, @unchecked Sendable {
    public let center: CLLocationCoordinate2D, radius: CLLocationDistance
    public init(center: CLLocationCoordinate2D, radius: CLLocationDistance, identifier: String) { (self.center, self.radius) = (center, radius); super.init(identifier) }
    open override func encode(with c: NSCoder) { super.encode(with: c); c.encode(center); c.encode(radius, forKey: "radius") }
    public required init?(coder c: NSCoder) { (center, radius) = (c.coordinate, c.decodeDouble(forKey: "radius")); super.init(coder: c) }
    open func contains(_ c: CLLocationCoordinate2D) -> Bool { CLLocation.geodesic(center, c) <= radius }
    open override var description: String { "CLCircularRegion (identifier:'\(identifier)', center:<\(String(format: "%+.8f,%+.8f", center.latitude, center.longitude))>, radius:\(String(format: "%.2f", radius))m)" }
}
open class CLBeaconIdentityConstraint: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let uuid: UUID, major: CLBeaconMajorValue?, minor: CLBeaconMinorValue?
    public init(uuid: UUID) { (self.uuid, major, minor) = (uuid, nil, nil) }
    public init(uuid: UUID, major: CLBeaconMajorValue) { (self.uuid, self.major, minor) = (uuid, major, nil) }
    public init(uuid: UUID, major: CLBeaconMajorValue, minor: CLBeaconMinorValue) { (self.uuid, self.major, self.minor) = (uuid, major, minor) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(uuid as NSUUID, forKey: "uuid"); c.encode(major.map { NSNumber(value: $0) }, forKey: "major"); c.encode(minor.map { NSNumber(value: $0) }, forKey: "minor") }
    public required init?(coder c: NSCoder) { guard let id = c.decodeObject(of: NSUUID.self, forKey: "uuid") else { return nil }; (uuid, major, minor) = (id as UUID, c.decodeObject(of: NSNumber.self, forKey: "major")?.uint16Value, c.decodeObject(of: NSNumber.self, forKey: "minor")?.uint16Value) }
    public func copy(with: NSZone? = nil) -> Any { self }
}
open class CLBeaconRegion: CLRegion, @unchecked Sendable {
    public let uuid: UUID, major: NSNumber?, minor: NSNumber?, beaconIdentityConstraint: CLBeaconIdentityConstraint
    open var notifyEntryStateOnDisplay = false
    public init(beaconIdentityConstraint c: CLBeaconIdentityConstraint, identifier: String) { (uuid, major, minor, beaconIdentityConstraint) = (c.uuid, c.major.map { NSNumber(value: $0) }, c.minor.map { NSNumber(value: $0) }, c); super.init(identifier) }
    public convenience init(uuid: UUID, identifier: String) { self.init(beaconIdentityConstraint: CLBeaconIdentityConstraint(uuid: uuid), identifier: identifier) }
    public convenience init(uuid: UUID, major: CLBeaconMajorValue, identifier: String) { self.init(beaconIdentityConstraint: CLBeaconIdentityConstraint(uuid: uuid, major: major), identifier: identifier) }
    public convenience init(uuid: UUID, major: CLBeaconMajorValue, minor: CLBeaconMinorValue, identifier: String) { self.init(beaconIdentityConstraint: CLBeaconIdentityConstraint(uuid: uuid, major: major, minor: minor), identifier: identifier) }
    open override func encode(with c: NSCoder) { super.encode(with: c); c.encode(beaconIdentityConstraint, forKey: "constraint"); c.encode(notifyEntryStateOnDisplay, forKey: "display") }
    public required init?(coder c: NSCoder) {
        guard let k = c.decodeObject(of: CLBeaconIdentityConstraint.self, forKey: "constraint") else { return nil }
        (uuid, major, minor, beaconIdentityConstraint) = (k.uuid, k.major.map { NSNumber(value: $0) }, k.minor.map { NSNumber(value: $0) }, k)
        super.init(coder: c)
        notifyEntryStateOnDisplay = c.decodeBool(forKey: "display")
    }
    public var proximityUUID: UUID { uuid }
    public convenience init(proximityUUID u: UUID, identifier: String) { self.init(uuid: u, identifier: identifier) }
    public convenience init(proximityUUID u: UUID, major: CLBeaconMajorValue, identifier: String) { self.init(uuid: u, major: major, identifier: identifier) }
    public convenience init(proximityUUID u: UUID, major: CLBeaconMajorValue, minor: CLBeaconMinorValue, identifier: String) { self.init(uuid: u, major: major, minor: minor, identifier: identifier) }
}
public final class CLBeacon: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let uuid: UUID, major: NSNumber, minor: NSNumber, proximity: CLProximity, accuracy: CLLocationAccuracy, rssi: Int, timestamp: Date
    public var beaconIdentityConstraint: CLBeaconIdentityConstraint { CLBeaconIdentityConstraint(uuid: uuid, major: major.uint16Value, minor: minor.uint16Value) }
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(uuid as NSUUID, forKey: "uuid"); c.encode(major, forKey: "major"); c.encode(minor, forKey: "minor"); c.encode(proximity.rawValue, forKey: "proximity"); c.encode(accuracy, forKey: "accuracy"); c.encode(rssi, forKey: "rssi"); c.encode(timestamp, forKey: "time") }
    public init?(coder c: NSCoder) {
        guard let id = c.decodeObject(of: NSUUID.self, forKey: "uuid") else { return nil }
        func n(_ k: String) -> NSNumber { c.decodeObject(of: NSNumber.self, forKey: k) ?? 0 }
        (uuid, major, minor, proximity, accuracy, rssi, timestamp) = (id as UUID, n("major"), n("minor"), CLProximity(rawValue: c.decodeInteger(forKey: "proximity")) ?? .unknown, c.decodeDouble(forKey: "accuracy"), c.decodeInteger(forKey: "rssi"), c.date("time") ?? Date())
    }
}

/// Names for a place. Nobody here knows any, so an app only has those that it makes itself.
open class CLPlacemark: NSObject, NSCopying, @unchecked Sendable {
    public let location: CLLocation?, name: String?, thoroughfare: String?, subThoroughfare: String?, locality: String?, subLocality: String?, administrativeArea: String?, subAdministrativeArea: String?, postalCode: String?, isoCountryCode: String?, country: String?
    public let region: CLRegion? = nil, timeZone: TimeZone? = nil, inlandWater: String? = nil, ocean: String? = nil, areasOfInterest: [String]? = nil
    public init(placemark p: CLPlacemark) { (location, name, thoroughfare, subThoroughfare, locality, subLocality, administrativeArea, subAdministrativeArea, postalCode, isoCountryCode, country) = (p.location, p.name, p.thoroughfare, p.subThoroughfare, p.locality, p.subLocality, p.administrativeArea, p.subAdministrativeArea, p.postalCode, p.isoCountryCode, p.country) }
    /// As MapKit and Contacts make one: the parts of an address.
    @_spi(Modules) public init(_ l: CLLocation?, _ a: [String: String] = [:]) { (location, name, thoroughfare, subThoroughfare, locality, subLocality, administrativeArea, subAdministrativeArea, postalCode, isoCountryCode, country) = (l, a["Name"], a["Street"], nil, a["City"], a["SubLocality"], a["State"], a["SubAdministrativeArea"], a["ZIP"], a["CountryCode"], a["Country"]) }
    public func copy(with: NSZone? = nil) -> Any { self }
}
public typealias CLGeocodeCompletionHandler = CLGeocoder.CompletionHandler
/// Asks Apple's map for names, which here is as out of reach as on a phone without a network.
open class CLGeocoder: NSObject, @unchecked Sendable {
    public private(set) var isGeocoding = false
    public typealias CompletionHandler = ([CLPlacemark]?, (any Error)?) -> Void
    private func none(_ f: @escaping CompletionHandler) {
        _noted("nobody here knows the names of places: a geocoder answers as on a phone without a network")
        isGeocoding = true
        DispatchQueue.main.async { self.isGeocoding = false; f(nil, CLError(.network)) }
    }
    open func reverseGeocodeLocation(_ l: CLLocation, completionHandler f: @escaping CompletionHandler) { none(f) }
    open func reverseGeocodeLocation(_ l: CLLocation, preferredLocale: Locale?, completionHandler f: @escaping CompletionHandler) { none(f) }
    open func geocodeAddressString(_ s: String, completionHandler f: @escaping CompletionHandler) { none(f) }
    open func geocodeAddressString(_ s: String, in r: CLRegion?, completionHandler f: @escaping CompletionHandler) { none(f) }
    open func geocodeAddressString(_ s: String, in r: CLRegion?, preferredLocale: Locale?, completionHandler f: @escaping CompletionHandler) { none(f) }
    private func waits() async throws -> [CLPlacemark] { try await withCheckedThrowingContinuation { c in none { all, e in if let e { c.resume(throwing: e) } else { c.resume(returning: all ?? []) } } } }
    open func reverseGeocodeLocation(_ l: CLLocation, preferredLocale: Locale? = nil) async throws -> [CLPlacemark] { try await waits() }
    open func geocodeAddressString(_ s: String, in r: CLRegion? = nil, preferredLocale: Locale? = nil) async throws -> [CLPlacemark] { try await waits() }
    open func cancelGeocode() {}
}
