@_exported import CoreLocation
@_exported import UIKit

// The flat map: a square of 2^28 points that the earth is drawn on (Mercator), and what lies on it.

public typealias MKZoomScale = CGFloat
private let world = 268_435_456.0, radius = world / (2 * .pi)

@_foreign public struct MKMapPoint: Sendable {
    public var x: Double, y: Double
    public init() { (x, y) = (0, 0) }
    public init(x: Double, y: Double) { (self.x, self.y) = (x, y) }
    public init(_ c: CLLocationCoordinate2D) {
        guard CLLocationCoordinate2DIsValid(c) else { (x, y) = (-1, -1); return }
        // Of all ways to write it these two are right to the last digit.
        let s = sin(max(-85, min(85, c.latitude)) * .pi / 180)
        (x, y) = ((c.longitude / 360 + 0.5) * world, max(0, min(world, world / 2 - 0.5 * log((1 + s) / (1 - s)) * radius)))
    }
    public var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: (.pi / 2 - 2 * atan(exp(-(world / 2 - y) / radius))) * (180 / .pi), longitude: (x / world - 0.5) * 360) }
    /// On a ball, which is the smaller the farther from the equator it begins.
    public func distance(to o: MKMapPoint) -> CLLocationDistance {
        let (a, b) = (coordinate, o.coordinate), k = Double.pi / 180, h = pow(sin((b.latitude - a.latitude) * k / 2), 2) + cos(a.latitude * k) * cos(b.latitude * k) * pow(sin((b.longitude - a.longitude) * k / 2), 2)
        return (6_378_160 - 21_000 * sin(abs(a.latitude) * k)) * 2 * asin(min(1, h.squareRoot()))
    }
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
public func MKMapPointEqualToPoint(_ a: MKMapPoint, _ b: MKMapPoint) -> Bool { a == b }
public func MKMapSizeEqualToSize(_ a: MKMapSize, _ b: MKMapSize) -> Bool { a == b }
public func MKMapRectEqualToRect(_ a: MKMapRect, _ b: MKMapRect) -> Bool { a == b }
public func MKStringFromMapPoint(_ p: MKMapPoint) -> String { "{\(tenth(p.x)), \(tenth(p.y))}" }
public func MKStringFromMapSize(_ s: MKMapSize) -> String { "{\(tenth(s.width)), \(tenth(s.height))}" }
public func MKStringFromMapRect(_ r: MKMapRect) -> String { "{\(MKStringFromMapPoint(r.origin)), \(MKStringFromMapSize(r.size))}" }
private func tenth(_ v: Double) -> String { String(format: "%.1f", v) }
public func MKMapRectDivide(_ r: MKMapRect, _ a: UnsafeMutablePointer<MKMapRect>, _ b: UnsafeMutablePointer<MKMapRect>, _ n: Double, _ e: CGRectEdge) {
    let n = max(0, min(n, e == .minXEdge || e == .maxXEdge ? r.width : r.height))
    switch e {
    case .minXEdge: a.pointee = MKMapRect(x: r.minX, y: r.minY, width: n, height: r.height); b.pointee = MKMapRect(x: r.minX + n, y: r.minY, width: r.width - n, height: r.height)
    case .maxXEdge: a.pointee = MKMapRect(x: r.maxX - n, y: r.minY, width: n, height: r.height); b.pointee = MKMapRect(x: r.minX, y: r.minY, width: r.width - n, height: r.height)
    case .minYEdge: a.pointee = MKMapRect(x: r.minX, y: r.minY, width: r.width, height: n); b.pointee = MKMapRect(x: r.minX, y: r.minY + n, width: r.width, height: r.height - n)
    case .maxYEdge: a.pointee = MKMapRect(x: r.minX, y: r.maxY - n, width: r.width, height: n); b.pointee = MKMapRect(x: r.minX, y: r.minY, width: r.width, height: r.height - n)
    }
}
public let MKMapSizeWorld = MKMapSize.world, MKMapRectWorld = MKMapRect.world, MKMapRectNull = MKMapRect.null
public func MKMapPointForCoordinate(_ c: CLLocationCoordinate2D) -> MKMapPoint { MKMapPoint(c) }
public func MKMapPointsPerMeterAtLatitude(_ a: CLLocationDegrees) -> Double { 1 / MKMetersPerMapPointAtLatitude(a) }
public func MKMetersPerMapPointAtLatitude(_ a: CLLocationDegrees) -> CLLocationDistance {
    func y(_ a: Double) -> Double { MKMapPoint(CLLocationCoordinate2D(latitude: max(-85, min(85, a)), longitude: 0)).y }
    return degree(a).north / (y(a - 0.5) - y(a + 0.5))
}
/// How long a degree is there, to the north and to the east: the series that surveyors use, which Apple's has too.
private func degree(_ latitude: Double) -> (north: Double, east: Double) {
    let a = latitude * .pi / 180
    return (111_132.92 - 559.82 * cos(2 * a) + 1.175 * cos(4 * a) - 0.0023 * cos(6 * a), 111_412.84 * cos(a) - 93.5 * cos(3 * a) + 0.118 * cos(5 * a))
}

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
        let d = degree(c.latitude)
        self.init(center: c, span: MKCoordinateSpan(latitudeDelta: a / d.north, longitudeDelta: b / d.east))
    }
    public init(_ r: MKMapRect) {
        let a = r.origin.coordinate, b = MKMapPoint(x: r.maxX, y: r.maxY).coordinate
        self.init(center: MKMapPoint(x: r.midX, y: r.midY).coordinate, span: MKCoordinateSpan(latitudeDelta: a.latitude - b.latitude, longitudeDelta: b.longitude - a.longitude))
    }
    /// The part of the flat map that is as high and as wide, with the center in its middle, though to the north of it a degree is longer there than to the south.
    var rect: MKMapRect {
        let c = MKMapPoint(center), half = asinh(tan(min(179.9, span.latitudeDelta) * .pi / 360) / cos(max(-85, min(85, center.latitude)) * .pi / 180)) * world / (2 * .pi), w = span.longitudeDelta / 360 * world
        return MKMapRect(x: c.x - w / 2, y: c.y - half, width: w, height: 2 * half)
    }
}
public func MKCoordinateRegionMakeWithDistance(_ c: CLLocationCoordinate2D, _ a: CLLocationDistance, _ b: CLLocationDistance) -> MKCoordinateRegion { MKCoordinateRegion(center: c, latitudinalMeters: a, longitudinalMeters: b) }
public func MKCoordinateRegionMake(_ c: CLLocationCoordinate2D, _ s: MKCoordinateSpan) -> MKCoordinateRegion { MKCoordinateRegion(center: c, span: s) }
public func MKCoordinateSpanMake(_ a: CLLocationDegrees, _ b: CLLocationDegrees) -> MKCoordinateSpan { MKCoordinateSpan(latitudeDelta: a, longitudeDelta: b) }
public func MKCoordinateRegionForMapRect(_ r: MKMapRect) -> MKCoordinateRegion { MKCoordinateRegion(r) }
extension CLLocationCoordinate2D: _Structure {}
extension MKCoordinateSpan: _Structure {}
extension NSValue {
    public convenience init(mkCoordinate c: CLLocationCoordinate2D) { self.init(holding: c) }
    public convenience init(mkCoordinateSpan s: MKCoordinateSpan) { self.init(holding: s) }
    public var mkCoordinateValue: CLLocationCoordinate2D { held as? CLLocationCoordinate2D ?? CLLocationCoordinate2D() }
    public var mkCoordinateSpanValue: MKCoordinateSpan { held as? MKCoordinateSpan ?? MKCoordinateSpan() }
}

public let MKErrorDomain = "MKErrorDomain"
public struct MKError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("MKError") public enum Code: UInt, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = MKError; case unknown = 1, serverFailure, loadingThrottled, placemarkNotFound, directionsNotFound, decodingFailed }
    public static var errorDomain: String { MKErrorDomain }
    public static let unknown = Code.unknown, serverFailure = Code.serverFailure, loadingThrottled = Code.loadingThrottled, placemarkNotFound = Code.placemarkNotFound, directionsNotFound = Code.directionsNotFound, decodingFailed = Code.decodingFailed
}

@_foreign public enum MKMapType: UInt, Sendable { case standard, satellite, hybrid, satelliteFlyover, hybridFlyover, mutedStandard }
@_foreign public enum MKUserTrackingMode: Int, Sendable { case none, follow, followWithHeading }
@_foreign public enum MKFeatureVisibility: Int, Sendable { case adaptive, hidden, visible }
@_foreign public enum MKOverlayLevel: Int, Sendable { case aboveRoads, aboveLabels }
@_foreign public struct MKPointOfInterestCategory: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private static func of(_ s: String) -> Self { Self(rawValue: "MKPOICategory" + s) }
    public static let airport = of("Airport"), amusementPark = of("AmusementPark"), aquarium = of("Aquarium"), atm = of("ATM"), bakery = of("Bakery"), bank = of("Bank"), beach = of("Beach"), brewery = of("Brewery"), cafe = of("Cafe"), campground = of("Campground"), carRental = of("CarRental"), evCharger = of("EVCharger"), fireStation = of("FireStation")
    public static let fitnessCenter = of("FitnessCenter"), foodMarket = of("FoodMarket"), gasStation = of("GasStation"), hospital = of("Hospital"), hotel = of("Hotel"), laundry = of("Laundry"), library = of("Library"), marina = of("Marina"), movieTheater = of("MovieTheater"), museum = of("Museum"), nationalPark = of("NationalPark"), nightlife = of("Nightlife")
    public static let park = of("Park"), parking = of("Parking"), pharmacy = of("Pharmacy"), police = of("Police"), postOffice = of("PostOffice"), publicTransport = of("PublicTransport"), restaurant = of("Restaurant"), restroom = of("Restroom"), school = of("School"), stadium = of("Stadium"), store = of("Store"), theater = of("Theater"), university = of("University"), winery = of("Winery"), zoo = of("Zoo")
    public static let musicVenue = of("MusicVenue"), planetarium = of("Planetarium"), castle = of("Castle"), fortress = of("Fortress"), nationalMonument = of("NationalMonument"), distillery = of("Distillery"), animalService = of("AnimalService"), automotiveRepair = of("AutomotiveRepair"), beauty = of("Beauty"), mailbox = of("Mailbox"), spa = of("Spa"), fairground = of("Fairground"), rvPark = of("RVPark"), goKart = of("GoKart"), miniGolf = of("MiniGolf"), rockClimbing = of("RockClimbing")
    public static let skatePark = of("SkatePark"), skating = of("Skating"), skiing = of("Skiing"), conventionCenter = of("ConventionCenter"), kayaking = of("Kayaking"), surfing = of("Surfing"), airportTerminal = of("AirportTerminal"), automotiveDealership = of("AutomotiveDealership"), commercialVehicleDealership = of("CommercialVehicleDealership"), informationBooth = of("InformationBooth"), motorbikeDealership = of("MotorbikeDealership"), picnicArea = of("PicnicArea"), rangerStation = of("RangerStation"), restArea = of("RestArea"), scenicView = of("ScenicView"), ticketOffice = of("TicketOffice"), visitorCenter = of("VisitorCenter")
    public static let landmark = of("Landmark"), baseball = of("Baseball"), basketball = of("Basketball"), bowling = of("Bowling"), golf = of("Golf"), hiking = of("Hiking"), soccer = of("Soccer"), tennis = of("Tennis"), volleyball = of("Volleyball"), fishing = of("Fishing"), swimming = of("Swimming")
}
public final class MKPointOfInterestFilter: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    private let only: Set<MKPointOfInterestCategory>?, without: Set<MKPointOfInterestCategory>
    private init(_ a: Set<MKPointOfInterestCategory>?, _ b: Set<MKPointOfInterestCategory>) { (only, without) = (a, b) }
    public convenience init(including a: [MKPointOfInterestCategory]) { self.init(Set(a), []) }
    public convenience init(excluding a: [MKPointOfInterestCategory]) { self.init(nil, Set(a)) }
    public convenience init(includingCategories a: [MKPointOfInterestCategory]) { self.init(Set(a), []) }
    public convenience init(excludingCategories a: [MKPointOfInterestCategory]) { self.init(nil, Set(a)) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { if let only { c.encode(only.map(\.rawValue).sorted() as NSArray, forKey: "only") }; c.encode(without.map(\.rawValue).sorted() as NSArray, forKey: "without") }
    public convenience init?(coder c: NSCoder) {
        func all(_ k: String) -> Set<MKPointOfInterestCategory>? { (c.decodeObject(of: [NSArray.self, NSString.self], forKey: k) as? [String]).map { Set($0.map { MKPointOfInterestCategory(rawValue: $0) }) } }
        self.init(all("only"), all("without") ?? [])
    }
    public static let includingAll = MKPointOfInterestFilter(nil, []), excludingAll = MKPointOfInterestFilter([], [])
    public func includes(_ c: MKPointOfInterestCategory) -> Bool { only?.contains(c) ?? !without.contains(c) }
    public func excludes(_ c: MKPointOfInterestCategory) -> Bool { !includes(c) }
    public func copy(with: NSZone? = nil) -> Any { self }
}
public final class MKDistanceFormatter: Formatter, @unchecked Sendable {
    @_foreign public enum Units: UInt, Sendable { case `default`, metric, imperial, imperialWithYards }
    @_foreign public enum DistanceUnitStyle: UInt, Sendable { case `default`, abbreviated, full }
    public var locale = Locale.current, units = Units.default, unitStyle = DistanceUnitStyle.default
    /// The other way, for words as this one writes them; -1 is none.
    public func distance(from s: String) -> CLLocationDistance {
        let f = NumberFormatter(), scan = s.trimmingCharacters(in: .whitespaces), name = String(scan.reversed().prefix { $0.isLetter }.reversed()).lowercased()
        (f.locale, f.numberStyle) = (locale, .decimal)
        let metres: [String: Double] = ["m": 1, "meter": 1, "meters": 1, "km": 1000, "kilometer": 1000, "kilometers": 1000, "mi": 1609.344, "mile": 1609.344, "miles": 1609.344, "yd": 0.9144, "yard": 0.9144, "yards": 0.9144, "ft": 0.3048, "foot": 0.3048, "feet": 0.3048]
        guard let n = f.number(from: scan.dropLast(name.count).trimmingCharacters(in: .whitespaces)), let m = metres[name] else { return -1 }
        return n.doubleValue * m
    }
    /// Rounded as somebody would say it: 0.2 miles, 350 ft.
    public func string(fromDistance d: CLLocationDistance) -> String {
        let isMetric = units == .metric || units == .default && locale.measurementSystem == .metric, yards = units == .imperialWithYards || units == .default && locale.measurementSystem == .uk
        // Metres are short of themselves and the older units are not.
        let isShort = unitStyle == .abbreviated || unitStyle == .default && isMetric
        func said(_ v: Double, _ u: UnitLength, _ digits: Int) -> String {
            let f = NumberFormatter()
            (f.locale, f.numberStyle, f.minimumFractionDigits, f.maximumFractionDigits) = (locale, .decimal, digits, digits)
            let n = f.string(from: v as NSNumber) ?? "\(v)", full = [UnitLength.meters: "meter", .kilometers: "kilometer", .miles: "mile", .yards: "yard", .feet: "foot"][u]!
            return n + " " + (!isShort ? n == "1" ? full : full == "foot" ? "feet" : full + "s" : u.symbol)
        }
        func near(_ v: Double, _ s: Double) -> Double { (v / s).rounded() * s }
        /// So short a way isn't said to be longer than it is.
        func under(_ v: Double) -> Double { (v / 5).rounded(.down) * 5 }
        if isMetric { return d < 950 ? said(near(d, d < 5 ? 1 : d < 30 ? 5 : d < 100 ? 10 : d < 500 ? 50 : 100), .meters, 0) : said(d / 1000, .kilometers, d < 9950 ? 1 : 0) }
        let miles = d / 1609.344, v = d / (yards ? 0.9144 : 0.3048)
        if yards, v < 333 { return said(v < 15 ? under(v) : near(v, 10), .yards, 0) }
        if !yards, v < 950 { return said(v < 30 ? under(v) : near(v, v < 100 ? 10 : v < 500 ? 50 : 100), .feet, 0) }
        return said(miles, .miles, miles < 9.95 ? 1 : 0)
    }
    public override func string(for o: Any?) -> String? { (o as? Double).map { string(fromDistance: $0) } }
}
