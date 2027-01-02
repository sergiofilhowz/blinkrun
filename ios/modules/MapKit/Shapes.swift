@_spi(Modules) import CoreLocation
@_spi(Modules) import Foundation

// What an app puts on a map: places, and shapes that lie on the ground.

@objc public protocol MKAnnotation: NSObjectProtocol { var coordinate: CLLocationCoordinate2D { get }; @objc optional var title: String? { get }; @objc optional var subtitle: String? { get } }
@objc public protocol MKOverlay: MKAnnotation { var boundingMapRect: MKMapRect { get }; @objc optional func intersects(_ mapRect: MKMapRect) -> Bool; @objc optional func canReplaceMapContent() -> Bool }

open class MKShape: NSObject, MKAnnotation, @unchecked Sendable {
    open var title: String?, subtitle: String?
    open var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D() }
}
open class MKPointAnnotation: MKShape, @unchecked Sendable {
    /// A map that shows it follows it.
    private var at = CLLocationCoordinate2D()
    open override var coordinate: CLLocationCoordinate2D { get { at } set { willChangeValue(forKey: "coordinate"); at = newValue; didChangeValue(forKey: "coordinate") } }
    public override init() { super.init() }
    public convenience init(coordinate c: CLLocationCoordinate2D) { self.init(); at = c }
    public convenience init(coordinate c: CLLocationCoordinate2D, title: String?, subtitle: String?) { self.init(coordinate: c); (self.title, self.subtitle) = (title, subtitle) }
    /// The same two as Swift sees them out of Apple's headers
    public convenience init(__coordinate c: CLLocationCoordinate2D) { self.init(coordinate: c) }
    public convenience init(__coordinate c: CLLocationCoordinate2D, title: String?, subtitle: String?) { self.init(coordinate: c, title: title, subtitle: subtitle) }
}
open class MKPlacemark: CLPlacemark, MKAnnotation, @unchecked Sendable {
    private let at: CLLocationCoordinate2D
    public init(coordinate c: CLLocationCoordinate2D, addressDictionary: [String: Any]? = nil) { at = c; super.init(CLLocation(latitude: c.latitude, longitude: c.longitude), (addressDictionary ?? [:]).compactMapValues { $0 as? String }) }
    public override init(placemark p: CLPlacemark) { at = (p as? MKPlacemark)?.at ?? p.location?.coordinate ?? kCLLocationCoordinate2DInvalid; super.init(placemark: p) }
    open var coordinate: CLLocationCoordinate2D { at }
    open var countryCode: String? { isoCountryCode }
    open var title: String? { let all = [thoroughfare, locality, administrativeArea, postalCode, country].compactMap { $0 }; return all.isEmpty ? name : all.joined(separator: ", ") }
}

private func bounds(_ p: [MKMapPoint]) -> MKMapRect {
    guard let first = p.first else { return .null }
    var (a, b, c, d) = (first.x, first.y, first.x, first.y)
    for one in p { a = min(a, one.x); b = min(b, one.y); c = max(c, one.x); d = max(d, one.y) }
    return MKMapRect(x: a, y: b, width: c - a, height: d - b)
}
open class MKMultiPoint: MKShape, @unchecked Sendable {
    let own: [MKMapPoint]
    public override init() { own = []; super.init() }
    fileprivate init(_ p: [MKMapPoint]) { own = p; super.init() }
    open var pointCount: Int { own.count }
    private lazy var held: UnsafeMutablePointer<MKMapPoint> = { let p = UnsafeMutablePointer<MKMapPoint>.allocate(capacity: max(1, own.count)); p.initialize(from: own, count: own.count); return p }()
    open func points() -> UnsafeMutablePointer<MKMapPoint> { held }
    open func getCoordinates(_ c: UnsafeMutablePointer<CLLocationCoordinate2D>, range r: NSRange) { for i in 0..<r.length { c[i] = own[r.location + i].coordinate } }
    open func location(atPointIndex i: Int) -> CGFloat {
        let all = lengths
        return all.last.map { $0 > 0 ? CGFloat(all[i] / $0) : 0 } ?? 0
    }
    open func locations(atPointIndexes s: IndexSet) -> [CGFloat] { s.map { location(atPointIndex: $0) } }
    open func locations(at s: IndexSet) -> [CGFloat] { locations(atPointIndexes: s) }
    private lazy var lengths: [Double] = { var all: [Double] = [0]; for (a, b) in zip(own, own.dropFirst()) { all.append(all.last! + hypot(b.x - a.x, b.y - a.y)) }; return all }()
}
open class MKPolyline: MKMultiPoint, MKOverlay, @unchecked Sendable {
    public convenience init(points p: UnsafePointer<MKMapPoint>, count n: Int) { self.init((0..<n).map { p[$0] }) }
    public convenience init(coordinates c: UnsafePointer<CLLocationCoordinate2D>, count n: Int) { self.init((0..<n).map { MKMapPoint(c[$0]) }) }
    public private(set) lazy var boundingMapRect: MKMapRect = bounds(own)
    open override var coordinate: CLLocationCoordinate2D { let r = boundingMapRect; return r.isNull ? CLLocationCoordinate2D() : MKMapPoint(x: r.midX, y: r.midY).coordinate }
}
/// Along the shortest way on the round earth.
open class MKGeodesicPolyline: MKPolyline, @unchecked Sendable {
    public convenience init(coordinates c: UnsafePointer<CLLocationCoordinate2D>, count n: Int) { self.init(Self.bent((0..<n).map { c[$0] })) }
    public convenience init(points p: UnsafePointer<MKMapPoint>, count n: Int) { self.init(Self.bent((0..<n).map { p[$0].coordinate })) }
    private static func bent(_ all: [CLLocationCoordinate2D]) -> [MKMapPoint] {
        let k = Double.pi / 180
        func vector(_ c: CLLocationCoordinate2D) -> (Double, Double, Double) { (cos(c.latitude * k) * cos(c.longitude * k), cos(c.latitude * k) * sin(c.longitude * k), sin(c.latitude * k)) }
        var out: [MKMapPoint] = all.first.map { [MKMapPoint($0)] } ?? []
        for (a, b) in zip(all, all.dropFirst()) {
            let (p, q) = (vector(a), vector(b)), arc = acos(max(-1, min(1, p.0 * q.0 + p.1 * q.1 + p.2 * q.2))), n = max(1, Int((arc / k).rounded(.up)))
            for i in 1...n {
                let t = Double(i) / Double(n), (u, v) = arc < 1e-9 ? (1 - t, t) : (sin((1 - t) * arc) / sin(arc), sin(t * arc) / sin(arc)), x = u * p.0 + v * q.0, y = u * p.1 + v * q.1, z = u * p.2 + v * q.2
                var m = MKMapPoint(CLLocationCoordinate2D(latitude: atan2(z, hypot(x, y)) / k, longitude: atan2(y, x) / k))
                // Over the edge of the map it goes on, and not back across all of it.
                let w = MKMapSize.world.width
                while m.x - out.last!.x > w / 2 { m.x -= w }
                while out.last!.x - m.x > w / 2 { m.x += w }
                out.append(m)
            }
        }
        return out
    }
}
open class MKPolygon: MKMultiPoint, MKOverlay, @unchecked Sendable {
    public private(set) var interiorPolygons: [MKPolygon]?
    public convenience init(points p: UnsafePointer<MKMapPoint>, count n: Int) { self.init((0..<n).map { p[$0] }) }
    public convenience init(points p: UnsafePointer<MKMapPoint>, count n: Int, interiorPolygons i: [MKPolygon]?) { self.init((0..<n).map { p[$0] }); interiorPolygons = i }
    public convenience init(coordinates c: UnsafePointer<CLLocationCoordinate2D>, count n: Int) { self.init((0..<n).map { MKMapPoint(c[$0]) }) }
    public convenience init(coordinates c: UnsafePointer<CLLocationCoordinate2D>, count n: Int, interiorPolygons i: [MKPolygon]?) { self.init((0..<n).map { MKMapPoint(c[$0]) }); interiorPolygons = i }
    public private(set) lazy var boundingMapRect: MKMapRect = bounds(own)
    open override var coordinate: CLLocationCoordinate2D { let r = boundingMapRect; return r.isNull ? CLLocationCoordinate2D() : MKMapPoint(x: r.midX, y: r.midY).coordinate }
}
open class MKMultiPolyline: MKShape, MKOverlay, @unchecked Sendable { public let polylines: [MKPolyline]; public init(_ p: [MKPolyline]) { polylines = p; super.init() }; public convenience init(polylines p: [MKPolyline]) { self.init(p) }; open var boundingMapRect: MKMapRect { polylines.reduce(.null) { $0.union($1.boundingMapRect) } }; open override var coordinate: CLLocationCoordinate2D { let r = boundingMapRect; return MKMapPoint(x: r.midX, y: r.midY).coordinate } }
open class MKMultiPolygon: MKShape, MKOverlay, @unchecked Sendable { public let polygons: [MKPolygon]; public init(_ p: [MKPolygon]) { polygons = p; super.init() }; public convenience init(polygons p: [MKPolygon]) { self.init(p) }; open var boundingMapRect: MKMapRect { polygons.reduce(.null) { $0.union($1.boundingMapRect) } }; open override var coordinate: CLLocationCoordinate2D { let r = boundingMapRect; return MKMapPoint(x: r.midX, y: r.midY).coordinate } }
open class MKCircle: MKShape, MKOverlay, @unchecked Sendable {
    public let radius: CLLocationDistance
    private let at: CLLocationCoordinate2D
    public let boundingMapRect: MKMapRect
    public convenience init(centerCoordinate c: CLLocationCoordinate2D, radius: CLLocationDistance) { self.init(center: c, radius: radius) }
    public init(center: CLLocationCoordinate2D, radius: CLLocationDistance) {
        (at, self.radius) = (center, radius)
        let p = MKMapPoint(center), n = radius * MKMapPointsPerMeterAtLatitude(center.latitude)
        boundingMapRect = MKMapRect(x: p.x - n, y: p.y - n, width: 2 * n, height: 2 * n)
        super.init()
    }
    public convenience init(mapRect r: MKMapRect) { let c = MKMapPoint(x: r.midX, y: r.midY).coordinate; self.init(center: c, radius: max(r.width, r.height) / 2 * MKMetersPerMapPointAtLatitude(c.latitude)) }
    open override var coordinate: CLLocationCoordinate2D { at }
}
open class MKTileOverlay: NSObject, MKOverlay, @unchecked Sendable {
    public let urlTemplate: String?
    open var tileSize = CGSize(width: 256, height: 256), isGeometryFlipped = false, minimumZ = 0, maximumZ = 21, canReplaceMapContent = false
    public init(urlTemplate: String?) { self.urlTemplate = urlTemplate }
    open var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D() }
    open var boundingMapRect: MKMapRect { .world }
    open func url(forTilePath p: MKTileOverlayPath) -> URL {
        URL(string: (urlTemplate ?? "").replacingOccurrences(of: "{x}", with: "\(p.x)").replacingOccurrences(of: "{y}", with: "\(p.y)").replacingOccurrences(of: "{z}", with: "\(p.z)").replacingOccurrences(of: "{scale}", with: "\(Int(p.contentScaleFactor))")) ?? URL(fileURLWithPath: "/")
    }
    open func loadTile(at p: MKTileOverlayPath, result: @escaping (Data?, (any Error)?) -> Void) { URLSession.shared.dataTask(with: url(forTilePath: p)) { d, _, e in result(d, e) }.resume() }
}
@_foreign public struct MKTileOverlayPath: Sendable { public var x: Int, y: Int, z: Int, contentScaleFactor: CGFloat; public init() { (x, y, z, contentScaleFactor) = (0, 0, 0, 1) }; public init(x: Int, y: Int, z: Int, contentScaleFactor: CGFloat) { (self.x, self.y, self.z, self.contentScaleFactor) = (x, y, z, contentScaleFactor) } }

public final class MKClusterAnnotation: NSObject, MKAnnotation, @unchecked Sendable {
    public var title: String?, subtitle: String?
    public let memberAnnotations: [any MKAnnotation]
    public init(memberAnnotations all: [any MKAnnotation]) { memberAnnotations = all; title = all.first.flatMap { $0.title ?? nil }; subtitle = all.count > 1 ? "+\(all.count - 1) more" : nil }
    public var coordinate: CLLocationCoordinate2D {
        let p = memberAnnotations.map { MKMapPoint($0.coordinate) }, n = Double(max(1, p.count))
        return MKMapPoint(x: p.reduce(0) { $0 + $1.x } / n, y: p.reduce(0) { $0 + $1.y } / n).coordinate
    }
}
public final class MKUserLocation: NSObject, MKAnnotation, @unchecked Sendable {
    public internal(set) var location: CLLocation?
    public var isUpdating: Bool { location == nil }
    public var heading: CLHeading? { nil }
    public var title: String? = String(system: "My Location"), subtitle: String?
    public var coordinate: CLLocationCoordinate2D { location?.coordinate ?? kCLLocationCoordinate2DInvalid }
}

// MARK: GeoJSON

public protocol MKGeoJSONObject: NSObjectProtocol {}
extension MKShape: MKGeoJSONObject {}
public final class MKGeoJSONFeature: NSObject, MKGeoJSONObject, @unchecked Sendable { public let identifier: String?, properties: Data?, geometry: [MKShape & MKGeoJSONObject]; init(_ i: String?, _ p: Data?, _ g: [MKShape & MKGeoJSONObject]) { (identifier, properties, geometry) = (i, p, g) } }
public final class MKGeoJSONDecoder: NSObject, @unchecked Sendable {
    public override init() {}
    public func decode(_ d: Data) throws -> [any MKGeoJSONObject] {
        guard let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { throw MKError(.decodingFailed) }
        return try objects(o)
    }
    private func objects(_ o: [String: Any]) throws -> [any MKGeoJSONObject] {
        switch o["type"] as? String {
        case "FeatureCollection": return try (o["features"] as? [[String: Any]] ?? []).flatMap { try objects($0) }
        case "Feature":
            let g = try (o["geometry"] as? [String: Any]).map { try shapes($0) } ?? [], p = o["properties"] as? [String: Any]
            return [MKGeoJSONFeature((o["id"] as? String) ?? (o["id"] as? NSNumber).map { "\($0)" }, p.flatMap { try? JSONSerialization.data(withJSONObject: $0) }, g)]
        default: return try shapes(o)
        }
    }
    private func shapes(_ o: [String: Any]) throws -> [MKShape & MKGeoJSONObject] {
        func place(_ a: Any) throws -> CLLocationCoordinate2D { guard let n = a as? [Double], n.count >= 2 else { throw MKError(.decodingFailed) }; return CLLocationCoordinate2D(latitude: n[1], longitude: n[0]) }
        func line(_ a: Any) throws -> [CLLocationCoordinate2D] { guard let l = a as? [Any] else { throw MKError(.decodingFailed) }; return try l.map(place) }
        func area(_ a: Any) throws -> MKPolygon {
            guard let rings = a as? [Any], let first = rings.first else { throw MKError(.decodingFailed) }
            let holes = try rings.dropFirst().map { r in let c = try line(r); return MKPolygon(coordinates: c, count: c.count) }, c = try line(first)
            return MKPolygon(coordinates: c, count: c.count, interiorPolygons: holes.isEmpty ? nil : holes)
        }
        func polyline(_ a: Any) throws -> MKPolyline { let c = try line(a); return MKPolyline(coordinates: c, count: c.count) }
        let c = o["coordinates"] ?? [], many = c as? [Any] ?? []
        switch o["type"] as? String {
        case "Point": return [MKPointAnnotation(coordinate: try place(c))]
        case "MultiPoint": return try many.map { MKPointAnnotation(coordinate: try place($0)) }
        case "LineString": return [try polyline(c)]
        case "MultiLineString": return [MKMultiPolyline(try many.map(polyline))]
        case "Polygon": return [try area(c)]
        case "MultiPolygon": return [MKMultiPolygon(try many.map(area))]
        case "GeometryCollection": return try (o["geometries"] as? [[String: Any]] ?? []).flatMap(shapes)
        default: throw MKError(.decodingFailed)
        }
    }
}
