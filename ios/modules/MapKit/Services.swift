@_spi(Modules) import Foundation
import UIKit

// What Apple's servers answer: places by a name, ways, pictures of a street. None of it can be had here, and it says so when it is used.

public final class MKMapItem: NSObject, NSSecureCoding, @unchecked Sendable {
    public struct Identifier: RawRepresentable, Hashable, Sendable, Codable { public let rawValue: String; public init?(rawValue: String) { self.rawValue = rawValue }; public init?(identifierString s: String) { guard !s.isEmpty else { return nil }; rawValue = s } }
    public let placemark: MKPlacemark
    public var name: String?, phoneNumber: String?, url: URL?, timeZone: TimeZone?, pointOfInterestCategory: MKPointOfInterestCategory?
    public var identifier: Identifier? { nil }
    public var alternateIdentifiers: Set<Identifier> { [] }
    public private(set) var isCurrentLocation = false
    public init(placemark: MKPlacemark) { self.placemark = placemark; name = placemark.name }
    /// As of iOS 26: a place and what is written of it.
    public convenience init(location: CLLocation, address: MKAddress?) { self.init(placemark: MKPlacemark(coordinate: location.coordinate)); self.address = address }
    public private(set) var address: MKAddress?
    public var addressRepresentations: MKAddressRepresentations? { MKAddressRepresentations(placemark, address) }
    public var location: CLLocation { placemark.location ?? CLLocation(latitude: placemark.coordinate.latitude, longitude: placemark.coordinate.longitude) }
    public static func forCurrentLocation() -> MKMapItem { let i = MKMapItem(placemark: MKPlacemark(coordinate: CLLocationManager().location?.coordinate ?? CLLocationCoordinate2D())); (i.isCurrentLocation, i.name) = (true, String(system: "Current Location")); return i }
    @discardableResult @MainActor public func openInMaps(launchOptions: [String: Any]? = nil) -> Bool { unready("the Maps app") }
    @discardableResult @MainActor public static func openMaps(with: [MKMapItem], launchOptions: [String: Any]? = nil) -> Bool { unready("the Maps app") }
    @MainActor public func openInMaps(launchOptions: [String: Any]? = nil, from scene: UIScene?, completionHandler: (@Sendable (Bool) -> Void)? = nil) { unready("the Maps app") }
    @MainActor public static func openMaps(with: [MKMapItem], launchOptions: [String: Any]? = nil, from scene: UIScene?, completionHandler: (@Sendable (Bool) -> Void)? = nil) { unready("the Maps app") }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(name, forKey: "name"); c.encode(placemark.coordinate.latitude, forKey: "latitude"); c.encode(placemark.coordinate.longitude, forKey: "longitude") }
    public convenience init?(coder c: NSCoder) { self.init(placemark: MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: c.decodeDouble(forKey: "latitude"), longitude: c.decodeDouble(forKey: "longitude")))); name = c.decodeObject(of: NSString.self, forKey: "name") as String? }
}
public final class MKAddress: NSObject, @unchecked Sendable { public let fullAddress: String, shortAddress: String?; public init?(fullAddress: String, shortAddress: String?) { guard !fullAddress.isEmpty else { return nil }; (self.fullAddress, self.shortAddress) = (fullAddress, shortAddress) } }
public let MKLaunchOptionsDirectionsModeKey = "MKLaunchOptionsDirectionsMode", MKLaunchOptionsMapTypeKey = "MKLaunchOptionsMapType", MKLaunchOptionsMapCenterKey = "MKLaunchOptionsMapCenter", MKLaunchOptionsMapSpanKey = "MKLaunchOptionsMapSpan", MKLaunchOptionsShowsTrafficKey = "MKLaunchOptionsShowsTraffic", MKLaunchOptionsCameraKey = "MKLaunchOptionsCamera"
public let MKLaunchOptionsDirectionsModeDriving = "MKLaunchOptionsDirectionsModeDriving", MKLaunchOptionsDirectionsModeWalking = "MKLaunchOptionsDirectionsModeWalking", MKLaunchOptionsDirectionsModeTransit = "MKLaunchOptionsDirectionsModeTransit", MKLaunchOptionsDirectionsModeDefault = "MKLaunchOptionsDirectionsModeDefault", MKLaunchOptionsDirectionsModeCycling = "MKLaunchOptionsDirectionsModeCycling"
public let MKMapItemTypeIdentifier = "com.apple.mapkit.map-item"

@_foreign public enum MKLocalSearchRegionPriority: Int, Sendable { case `default`, required }
open class MKLocalSearch: NSObject, @unchecked Sendable {
    @_foreign public struct ResultType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let address = Self(rawValue: 1), pointOfInterest = Self(rawValue: 2), physicalFeature = Self(rawValue: 4) }
    open class Request: NSObject, NSCopying, @unchecked Sendable {
        open var naturalLanguageQuery: String?, region = MKCoordinateRegion(.world), resultTypes: ResultType = [.address, .pointOfInterest], pointOfInterestFilter: MKPointOfInterestFilter?, regionPriority = MKLocalSearchRegionPriority.default, addressFilter: MKAddressFilter?
        public override init() {}
        public convenience init(naturalLanguageQuery q: String) { self.init(); naturalLanguageQuery = q }
        public convenience init(naturalLanguageQuery q: String, region r: MKCoordinateRegion) { self.init(); (naturalLanguageQuery, region) = (q, r) }
        public convenience init(completion c: MKLocalSearchCompletion) { self.init(); naturalLanguageQuery = c.title }
        open func copy(with: NSZone? = nil) -> Any { let r = Request(); (r.naturalLanguageQuery, r.region, r.resultTypes, r.pointOfInterestFilter, r.regionPriority, r.addressFilter) = (naturalLanguageQuery, region, resultTypes, pointOfInterestFilter, regionPriority, addressFilter); return r }
    }
    public final class Response: NSObject, @unchecked Sendable { public let mapItems: [MKMapItem] = [], boundingRegion = MKCoordinateRegion(.world) }
    public typealias CompletionHandler = (Response?, (any Error)?) -> Void
    public init(request: Request) {}
    public init(request: MKLocalPointsOfInterestRequest) {}
    public init(pointsOfInterestRequest: MKLocalPointsOfInterestRequest) {}
    open var isSearching: Bool { false }
    open func start(completionHandler: @escaping CompletionHandler) { unready("places by a name: MKLocalSearch") }
    open func start() async throws -> Response { unready("places by a name: MKLocalSearch") }
    open func cancel() {}
}
open class MKLocalPointsOfInterestRequest: NSObject, @unchecked Sendable { public static let maxRadius: CLLocationDistance = 50_000; public let coordinate: CLLocationCoordinate2D, radius: CLLocationDistance, region: MKCoordinateRegion; open var pointOfInterestFilter: MKPointOfInterestFilter?; public init(center: CLLocationCoordinate2D, radius r: CLLocationDistance) { (coordinate, radius, region) = (center, r, MKCoordinateRegion(center: center, latitudinalMeters: r * 2, longitudinalMeters: r * 2)) }; public convenience init(centerCoordinate c: CLLocationCoordinate2D, radius r: CLLocationDistance) { self.init(center: c, radius: r) }; public init(coordinateRegion r: MKCoordinateRegion) { (coordinate, radius, region) = (r.center, 0, r) } }
public final class MKLocalSearchCompletion: NSObject, @unchecked Sendable { public let title = "", subtitle = "", titleHighlightRanges: [NSValue] = [], subtitleHighlightRanges: [NSValue] = [] }
@objc @MainActor @preconcurrency public protocol MKLocalSearchCompleterDelegate: NSObjectProtocol { @objc optional func completerDidUpdateResults(_ completer: MKLocalSearchCompleter); @objc optional func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) }
open class MKLocalSearchCompleter: NSObject, @unchecked Sendable {
    @_foreign public struct ResultType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let address = Self(rawValue: 1), pointOfInterest = Self(rawValue: 2), query = Self(rawValue: 4), physicalFeature = Self(rawValue: 8) }
    public override init() {}
    open weak var delegate: (any MKLocalSearchCompleterDelegate)?
    open var queryFragment = "" { didSet { if !queryFragment.isEmpty { unready("places by a name: MKLocalSearchCompleter") } } }
    open var region = MKCoordinateRegion(.world), resultTypes: ResultType = [.address, .pointOfInterest, .query], pointOfInterestFilter: MKPointOfInterestFilter?, regionPriority = MKLocalSearchRegionPriority.default, addressFilter: MKAddressFilter?
    open var results: [MKLocalSearchCompletion] { [] }
    open var isSearching: Bool { false }
    open func cancel() {}
}

@_foreign public struct MKDirectionsTransportType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let automobile = Self(rawValue: 1), walking = Self(rawValue: 2), transit = Self(rawValue: 4), cycling = Self(rawValue: 8), any = Self(rawValue: 0x0FFF_FFFF) }
open class MKDirections: NSObject, @unchecked Sendable {
    @_foreign public enum RoutePreference: Int, Sendable { case any, avoid }
    open class Request: NSObject, @unchecked Sendable {
        public override init() {}
        /// Only the Maps app sends an app such an address, and there is none here.
        open class func isDirectionsRequest(_ u: URL) -> Bool { false }
        public init(contentsOf u: URL) {}
        public init(contentsOfURL u: URL) {}
        open var source: MKMapItem?, destination: MKMapItem?, transportType = MKDirectionsTransportType.any, requestsAlternateRoutes = false, departureDate: Date?, arrivalDate: Date?, tollPreference = RoutePreference.any, highwayPreference = RoutePreference.any }
    public final class Response: NSObject, @unchecked Sendable { public let routes: [MKRoute] = [], source = MKMapItem.forCurrentLocation(), destination = MKMapItem.forCurrentLocation() }
    public final class ETAResponse: NSObject, @unchecked Sendable { public let expectedTravelTime: TimeInterval = 0, distance: CLLocationDistance = 0, expectedArrivalDate = Date(), expectedDepartureDate = Date(), transportType = MKDirectionsTransportType.any, source = MKMapItem.forCurrentLocation(), destination = MKMapItem.forCurrentLocation() }
    public typealias DirectionsHandler = (Response?, (any Error)?) -> Void
    public typealias ETAHandler = (ETAResponse?, (any Error)?) -> Void
    public init(request: Request) {}
    open func calculate() async throws -> Response { unready("ways from place to place: MKDirections") }
    open func calculate(completionHandler: @escaping (Response?, (any Error)?) -> Void) { unready("ways from place to place: MKDirections") }
    open func calculateETA() async throws -> ETAResponse { unready("ways from place to place: MKDirections") }
    open func calculateETA(completionHandler: @escaping (ETAResponse?, (any Error)?) -> Void) { unready("ways from place to place: MKDirections") }
    open func cancel() {}
    open var isCalculating: Bool { false }
}
public final class MKRoute: NSObject, @unchecked Sendable {
    public final class Step: NSObject, @unchecked Sendable { public let instructions = "", notice: String? = nil, polyline = MKPolyline(), distance: CLLocationDistance = 0, transportType = MKDirectionsTransportType.any }
    public let name = "", advisoryNotices: [String] = [], distance: CLLocationDistance = 0, expectedTravelTime: TimeInterval = 0, transportType = MKDirectionsTransportType.any, polyline = MKPolyline(), steps: [Step] = [], hasHighways = false, hasTolls = false
}
public final class MKLookAroundScene: NSObject, NSCopying, @unchecked Sendable { public func copy(with: NSZone? = nil) -> Any { self } }
open class MKLookAroundSceneRequest: NSObject, @unchecked Sendable {
    public let coordinate: CLLocationCoordinate2D?, mapItem: MKMapItem?
    public init(coordinate c: CLLocationCoordinate2D) { (coordinate, mapItem) = (c, nil) }
    public init(mapItem i: MKMapItem) { (coordinate, mapItem) = (nil, i) }
    open var scene: MKLookAroundScene? { get async throws { unready("pictures of a street: Look Around") } }
    open func getSceneWithCompletionHandler(_ f: @escaping (MKLookAroundScene?, (any Error)?) -> Void) { unready("pictures of a street: Look Around") }
    open var isLoading: Bool { false }
    open private(set) var isCancelled = false
    open func cancel() { isCancelled = true }
}
open class MKGeocodingRequest: NSObject, @unchecked Sendable {
    public let addressString: String
    public init?(addressString s: String) { guard !s.isEmpty else { return nil }; addressString = s }
    open var region = MKCoordinateRegion(.world), preferredLocale: Locale?; open var mapItems: [MKMapItem] { get async throws { unready("places by an address: MKGeocodingRequest") } }
    open func getMapItems(completionHandler: @escaping @MainActor @Sendable ([MKMapItem]?, (any Error)?) -> Void) { unready("places by an address: MKGeocodingRequest") }
    open var isLoading: Bool { false }
    open private(set) var isCancelled = false
    open func cancel() { isCancelled = true }
}
open class MKReverseGeocodingRequest: NSObject, @unchecked Sendable {
    public let location: CLLocation
    public init?(location l: CLLocation) { location = l }
    open var preferredLocale: Locale?; open var mapItems: [MKMapItem] { get async throws { unready("the address of a place: MKReverseGeocodingRequest") } }
    open func getMapItems(completionHandler: @escaping @MainActor @Sendable ([MKMapItem]?, (any Error)?) -> Void) { unready("the address of a place: MKReverseGeocodingRequest") }
    open var isLoading: Bool { false }
    open private(set) var isCancelled = false
    open func cancel() { isCancelled = true }
}

/// A picture of the ground, which has nothing on it: an app draws its own places there by `point(for:)`.
open class MKMapSnapshotter: NSObject, @unchecked Sendable {
    open class Options: NSObject, NSCopying, @unchecked Sendable {
        public override init() {}
        open var camera: MKMapCamera?, mapRect = MKMapRect.null, region: MKCoordinateRegion?, size = CGSize(width: 256, height: 256), scale: CGFloat = 3, mapType = MKMapType.standard, traitCollection = UITraitCollection(), pointOfInterestFilter: MKPointOfInterestFilter?, showsBuildings = true, preferredConfiguration: MKMapConfiguration?
        open func copy(with: NSZone? = nil) -> Any { let o = Options(); (o.camera, o.mapRect, o.region, o.size, o.scale, o.mapType, o.traitCollection) = (camera, mapRect, region, size, scale, mapType, traitCollection); return o }
    }
    open class Snapshot: NSObject, @unchecked Sendable {
        public let image: UIImage, traitCollection: UITraitCollection
        private let sight: Sight
        init(_ i: UIImage, _ s: Sight, _ t: UITraitCollection) { (image, sight, traitCollection) = (i, s, t) }
        open func point(for c: CLLocationCoordinate2D) -> CGPoint { sight.point(MKMapPoint(c)) }
    }
    public typealias CompletionHandler = (Snapshot?, (any Error)?) -> Void
    private let options: Options
    public init(options: Options = Options()) { self.options = options.copy() as! Options }
    open var isLoading: Bool { false }
    private func made() -> Snapshot {
        MainActor.assumeIsolated {
            _noted("MapKit has no map data here: the ground is plain, and only what the app puts on it is drawn")
            var s = Sight(); s.size = options.size
            if let c = options.camera { s.center = MKMapPoint(c.centerCoordinate); (s.heading, s.pitch) = (c.heading, Double(c.pitch)); s.distance = c.centerCoordinateDistance } else if let r = options.region { s.show(r.rect); s.center = MKMapPoint(r.center) } else { s.show(options.mapRect.isNull ? .world : options.mapRect) }
            s.settle()
            let f = UIGraphicsImageRendererFormat(); f.scale = options.scale
            let land = Ground.land(options.mapType).resolvedColor(with: options.traitCollection)
            return Snapshot(UIGraphicsImageRenderer(size: options.size, format: f).image { land.setFill(); $0.fill(CGRect(origin: .zero, size: options.size)) }, s, options.traitCollection)
        }
    }
    open func start() async throws -> Snapshot { await MainActor.run { made() } }
    open func start(completionHandler f: @escaping CompletionHandler) { DispatchQueue.main.async { f(self.made(), nil) } }
    open func start(with q: DispatchQueue, completionHandler f: @escaping CompletionHandler) { DispatchQueue.main.async { let s = self.made(); q.async { f(s, nil) } } }
    open func cancel() {}
}
