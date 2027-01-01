@_exported import CoreLocation
@_exported import UIKit

// The flat map: a square of 2^28 points that the earth is drawn on (Mercator), and what lies on it.

public typealias MKZoomScale = CGFloat
private let world = 268_435_456.0

@_foreign public struct MKMapPoint: Sendable {
    public var x: Double, y: Double
    public init() { (x, y) = (0, 0) }
    public init(x: Double, y: Double) { (self.x, self.y) = (x, y) }
    public init(_ c: CLLocationCoordinate2D) {
        guard CLLocationCoordinate2DIsValid(c) else { (x, y) = (-1, -1); return }
        let most = 85.0511287798066, a = max(-most, min(most, c.latitude)) * .pi / 180
        (x, y) = ((c.longitude + 180) / 360 * world, max(0, min(world, (0.5 - log(tan(.pi / 4 + a / 2)) / (2 * .pi)) * world)))
    }
    public var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: (2 * atan(exp((0.5 - y / world) * 2 * .pi)) - .pi / 2) * 180 / .pi, longitude: x / world * 360 - 180) }
    public func distance(to o: MKMapPoint) -> CLLocationDistance { let (a, b) = (coordinate, o.coordinate); return CLLocation(latitude: a.latitude, longitude: a.longitude).distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude)) }
}
@_foreign public struct MKMapSize: Sendable {
    public var width: Double, height: Double
    public init() { (width, height) = (0, 0) }
    public init(width: Double, height: Double) { (self.width, self.height) = (width, height) }
    public static let world = MKMapSize(width: 268_435_456, height: 268_435_456)
}
@_foreign public struct MKMapRect: Sendable {
    public var origin: MKMapPoint, size: MKMapSize
    public init() { (origin, size) = (MKMapPoint(), MKMapSize()) }
    public init(origin: MKMapPoint, size: MKMapSize) { (self.origin, self.size) = (origin, size) }
    public init(x: Double, y: Double, width: Double, height: Double) { (origin, size) = (MKMapPoint(x: x, y: y), MKMapSize(width: width, height: height)) }
    public static let world = MKMapRect(origin: MKMapPoint(), size: .world), null = MKMapRect(x: .infinity, y: .infinity, width: 0, height: 0)
    public var minX: Double { origin.x }
    public var midX: Double { origin.x + size.width / 2 }
    public var maxX: Double { origin.x + size.width }
    public var minY: Double { origin.y }
    public var midY: Double { origin.y + size.height / 2 }
    public var maxY: Double { origin.y + size.height }
    public var width: Double { size.width }
    public var height: Double { size.height }
    public var isNull: Bool { origin.x == .infinity || origin.y == .infinity }
    public var isEmpty: Bool { isNull || size.width == 0 && size.height == 0 }
    public var spans180thMeridian: Bool { minX < 0 || maxX > world_ }
    private var world_: Double { MKMapSize.world.width }
    public var remainder: MKMapRect { minX < 0 ? MKMapRect(x: minX + world_, y: minY, width: -minX, height: height) : maxX > world_ ? MKMapRect(x: 0, y: minY, width: maxX - world_, height: height) : .null }
    public func union(_ o: MKMapRect) -> MKMapRect { if isNull { return o }; if o.isNull { return self }; let (x, y) = (min(minX, o.minX), min(minY, o.minY)); return MKMapRect(x: x, y: y, width: max(maxX, o.maxX) - x, height: max(maxY, o.maxY) - y) }
    public func intersection(_ o: MKMapRect) -> MKMapRect { let (x, y, r, b) = (max(minX, o.minX), max(minY, o.minY), min(maxX, o.maxX), min(maxY, o.maxY)); return isNull || o.isNull || r < x || b < y ? .null : MKMapRect(x: x, y: y, width: r - x, height: b - y) }
    public func insetBy(dx: Double, dy: Double) -> MKMapRect { MKMapRect(x: minX + dx, y: minY + dy, width: width - 2 * dx, height: height - 2 * dy) }
    public func offsetBy(dx: Double, dy: Double) -> MKMapRect { MKMapRect(x: minX + dx, y: minY + dy, width: width, height: height) }
    public func contains(_ p: MKMapPoint) -> Bool { !isNull && p.x >= minX && p.x < maxX && p.y >= minY && p.y < maxY }
    public func contains(_ o: MKMapRect) -> Bool { !isNull && !o.isNull && o.minX >= minX && o.maxX <= maxX && o.minY >= minY && o.maxY <= maxY }
    public func intersects(_ o: MKMapRect) -> Bool { !isNull && !o.isNull && minX < o.maxX && o.minX < maxX && minY < o.maxY && o.minY < maxY }
}
extension MKMapPoint: Equatable { public static func == (a: Self, b: Self) -> Bool { a.x == b.x && a.y == b.y } }
extension MKMapSize: Equatable { public static func == (a: Self, b: Self) -> Bool { a.width == b.width && a.height == b.height } }
extension MKMapRect: Equatable { public static func == (a: Self, b: Self) -> Bool { a.origin == b.origin && a.size == b.size } }
public let MKMapSizeWorld = MKMapSize.world, MKMapRectWorld = MKMapRect.world, MKMapRectNull = MKMapRect.null
public func MKMapPointForCoordinate(_ c: CLLocationCoordinate2D) -> MKMapPoint { MKMapPoint(c) }
public func MKMapPointsPerMeterAtLatitude(_ a: CLLocationDegrees) -> Double { 1 / MKMetersPerMapPointAtLatitude(a) }
public func MKMetersPerMapPointAtLatitude(_ a: CLLocationDegrees) -> CLLocationDistance { cos(a * .pi / 180) * 2 * .pi * 6_378_137 / world }

@_foreign public struct MKCoordinateSpan: Sendable {
    public var latitudeDelta: CLLocationDegrees, longitudeDelta: CLLocationDegrees
    public init() { (latitudeDelta, longitudeDelta) = (0, 0) }
    public init(latitudeDelta: CLLocationDegrees, longitudeDelta: CLLocationDegrees) { (self.latitudeDelta, self.longitudeDelta) = (latitudeDelta, longitudeDelta) }
}
@_foreign public struct MKCoordinateRegion: Sendable {
    public var center: CLLocationCoordinate2D, span: MKCoordinateSpan
    public init() { (center, span) = (CLLocationCoordinate2D(), MKCoordinateSpan()) }
    public init(center: CLLocationCoordinate2D, span: MKCoordinateSpan) { (self.center, self.span) = (center, span) }
    public init(center c: CLLocationCoordinate2D, latitudinalMeters a: CLLocationDistance, longitudinalMeters b: CLLocationDistance) {
        let m = MKCoordinateRegion.metres(c.latitude)
        self.init(center: c, span: MKCoordinateSpan(latitudeDelta: min(180, a / m.0), longitudeDelta: min(360, b / m.1)))
    }
    public init(_ r: MKMapRect) {
        let a = r.origin.coordinate, b = MKMapPoint(x: r.maxX, y: r.maxY).coordinate
        self.init(center: MKMapPoint(x: r.midX, y: r.midY).coordinate, span: MKCoordinateSpan(latitudeDelta: a.latitude - b.latitude, longitudeDelta: b.longitude - a.longitude))
    }
    /// How long a degree is, to the north and to the east.
    private static func metres(_ latitude: Double) -> (Double, Double) { let a = latitude * .pi / 180, e = 0.00669437999014, w = 1 - e * sin(a) * sin(a); return (6_378_137 * (1 - e) / (w * w.squareRoot()) * .pi / 180, max(1e-9, 6_378_137 * cos(a) / w.squareRoot() * .pi / 180)) }
    /// The smallest part of the flat map that has all of it.
    var rect: MKMapRect {
        let a = MKMapPoint(CLLocationCoordinate2D(latitude: min(90, center.latitude + span.latitudeDelta / 2), longitude: center.longitude)), b = MKMapPoint(CLLocationCoordinate2D(latitude: max(-90, center.latitude - span.latitudeDelta / 2), longitude: center.longitude)), w = span.longitudeDelta / 360 * MKMapSize.world.width
        return MKMapRect(x: a.x - w / 2, y: a.y, width: w, height: b.y - a.y)
    }
}
public func MKCoordinateRegionMakeWithDistance(_ c: CLLocationCoordinate2D, _ a: CLLocationDistance, _ b: CLLocationDistance) -> MKCoordinateRegion { MKCoordinateRegion(center: c, latitudinalMeters: a, longitudinalMeters: b) }
public func MKCoordinateRegionMake(_ c: CLLocationCoordinate2D, _ s: MKCoordinateSpan) -> MKCoordinateRegion { MKCoordinateRegion(center: c, span: s) }
public func MKCoordinateSpanMake(_ a: CLLocationDegrees, _ b: CLLocationDegrees) -> MKCoordinateSpan { MKCoordinateSpan(latitudeDelta: a, longitudeDelta: b) }
public func MKCoordinateRegionForMapRect(_ r: MKMapRect) -> MKCoordinateRegion { MKCoordinateRegion(r) }
extension NSValue {
    public convenience init(mkCoordinate c: CLLocationCoordinate2D) { self.init(holding: c) }
    public convenience init(mkCoordinateSpan s: MKCoordinateSpan) { self.init(holding: s) }
    public var mkCoordinateValue: CLLocationCoordinate2D { held as? CLLocationCoordinate2D ?? CLLocationCoordinate2D() }
    public var mkCoordinateSpanValue: MKCoordinateSpan { held as? MKCoordinateSpan ?? MKCoordinateSpan() }
}

public let MKErrorDomain = "MKErrorDomain"
public struct MKError: Error, CustomNSError, Hashable, Sendable {
    @_foreign("MKError") public enum Code: UInt, Sendable { case unknown = 1, serverFailure, loadingThrottled, placemarkNotFound, directionsNotFound, decodingFailed }
    public let code: Code
    public init(_ c: Code, userInfo: [String: Any] = [:]) { code = c }
    public static var errorDomain: String { MKErrorDomain }
    public var errorCode: Int { Int(code.rawValue) }
    public static let unknown = Code.unknown, serverFailure = Code.serverFailure, loadingThrottled = Code.loadingThrottled, placemarkNotFound = Code.placemarkNotFound, directionsNotFound = Code.directionsNotFound, decodingFailed = Code.decodingFailed
}

@_foreign public enum MKMapType: UInt, Sendable { case standard, satellite, hybrid, satelliteFlyover, hybridFlyover, mutedStandard }
@_foreign public enum MKUserTrackingMode: Int, Sendable { case none, follow, followWithHeading }
@_foreign public enum MKFeatureVisibility: Int, Sendable { case adaptive, hidden, visible }
@_foreign public enum MKOverlayLevel: Int, Sendable { case aboveRoads, aboveLabels }
@_foreign public struct MKPointOfInterestCategory: Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private static func of(_ s: String) -> Self { Self(rawValue: "MKPOICategory" + s) }
    public static let airport = of("Airport"), amusementPark = of("AmusementPark"), aquarium = of("Aquarium"), atm = of("ATM"), bakery = of("Bakery"), bank = of("Bank"), beach = of("Beach"), brewery = of("Brewery"), cafe = of("Cafe"), campground = of("Campground"), carRental = of("CarRental"), evCharger = of("EVCharger"), fireStation = of("FireStation")
    public static let fitnessCenter = of("FitnessCenter"), foodMarket = of("FoodMarket"), gasStation = of("GasStation"), hospital = of("Hospital"), hotel = of("Hotel"), laundry = of("Laundry"), library = of("Library"), marina = of("Marina"), movieTheater = of("MovieTheater"), museum = of("Museum"), nationalPark = of("NationalPark"), nightlife = of("Nightlife")
    public static let park = of("Park"), parking = of("Parking"), pharmacy = of("Pharmacy"), police = of("Police"), postOffice = of("PostOffice"), publicTransport = of("PublicTransport"), restaurant = of("Restaurant"), restroom = of("Restroom"), school = of("School"), stadium = of("Stadium"), store = of("Store"), theater = of("Theater"), university = of("University"), winery = of("Winery"), zoo = of("Zoo")
}
public final class MKPointOfInterestFilter: NSObject, NSCopying, @unchecked Sendable {
    private let only: Set<MKPointOfInterestCategory>?, without: Set<MKPointOfInterestCategory>
    private init(_ a: Set<MKPointOfInterestCategory>?, _ b: Set<MKPointOfInterestCategory>) { (only, without) = (a, b) }
    public convenience init(including a: [MKPointOfInterestCategory]) { self.init(Set(a), []) }
    public convenience init(excluding a: [MKPointOfInterestCategory]) { self.init(nil, Set(a)) }
    public static let includingAll = MKPointOfInterestFilter(nil, []), excludingAll = MKPointOfInterestFilter([], [])
    public func includes(_ c: MKPointOfInterestCategory) -> Bool { only?.contains(c) ?? !without.contains(c) }
    public func excludes(_ c: MKPointOfInterestCategory) -> Bool { !includes(c) }
    public func copy(with: NSZone? = nil) -> Any { self }
}
public final class MKDistanceFormatter: Formatter, @unchecked Sendable {
    @_foreign public enum Units: UInt, Sendable { case `default`, metric, imperial, imperialWithYards }
    @_foreign public enum DistanceUnitStyle: UInt, Sendable { case `default`, abbreviated, full }
    public var locale = Locale.current, units = Units.default, unitStyle = DistanceUnitStyle.default
    /// Rounded as somebody would say it: 0.2 miles, 1,100 ft.
    public func string(fromDistance d: CLLocationDistance) -> String {
        let isMetric = units == .metric || units == .default && locale.measurementSystem == .metric, yards = units == .imperialWithYards || units == .default && locale.measurementSystem == .uk
        func said(_ v: Double, _ u: UnitLength, _ digits: Int) -> String {
            let f = NumberFormatter()
            (f.locale, f.numberStyle, f.maximumFractionDigits) = (locale, .decimal, digits)
            let n = f.string(from: v as NSNumber) ?? "\(v)", full = [UnitLength.meters: "meter", .kilometers: "kilometer", .miles: "mile", .yards: "yard", .feet: "foot"][u]!
            return n + " " + (unitStyle == .full ? n == "1" ? full : full == "foot" ? "feet" : full + "s" : u.symbol)
        }
        func step(_ v: Double) -> Double { let s: Double = v < 50 ? 5 : v < 200 ? 10 : 50; return max(s, (v / s).rounded() * s) }
        if isMetric { return d < 950 ? said(step(d), .meters, 0) : said(d / 1000, .kilometers, d < 9950 ? 1 : 0) }
        let miles = d / 1609.344
        if miles < 0.095 { return yards ? said(step(d / 0.9144), .yards, 0) : said(step(d / 0.3048), .feet, 0) }
        return said(miles, .miles, miles < 9.95 ? 1 : 0)
    }
    public override func string(for o: Any?) -> String? { (o as? Double).map { string(fromDistance: $0) } }
}
