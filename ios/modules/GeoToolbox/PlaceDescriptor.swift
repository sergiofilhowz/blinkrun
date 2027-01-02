@_spi(Modules) import MapKit

// A place as one app tells another of it: by where it is or what its address is, and what several map services call it.

public struct PlaceDescriptor: Hashable, Sendable {
    public enum PlaceRepresentation: @unchecked Sendable, Hashable {
        case coordinate(CLLocationCoordinate2D), address(String), deviceLocation(CLLocation)
        public static func == (a: Self, b: Self) -> Bool {
            switch (a, b) { case (.coordinate(let p), .coordinate(let q)): p.latitude == q.latitude && p.longitude == q.longitude; case (.address(let p), .address(let q)): p == q; case (.deviceLocation(let p), .deviceLocation(let q)): p == q; default: false }
        }
        public func hash(into h: inout Hasher) { switch self { case .coordinate(let c): h.combine(c.latitude); h.combine(c.longitude); case .address(let s): h.combine(s); case .deviceLocation(let l): h.combine(l) } }
    }
    public enum SupportingPlaceRepresentation: Hashable, Sendable { case serviceIdentifiers([String: String]) }
    public let representations: [PlaceRepresentation], commonName: String?, supportingRepresentations: [SupportingPlaceRepresentation]
    public init(representations: [PlaceRepresentation], commonName: String?, supportingRepresentations: [SupportingPlaceRepresentation] = []) { (self.representations, self.commonName, self.supportingRepresentations) = (representations, commonName, supportingRepresentations) }
    public init?(item i: MKMapItem) { self.init(representations: [.coordinate(i.location.coordinate)] + (i.address.map { [.address($0.fullAddress)] } ?? []), commonName: i.name, supportingRepresentations: i.identifier.map { [.serviceIdentifiers(["com.apple.MapKit": $0.rawValue])] } ?? []) }
    public var coordinate: CLLocationCoordinate2D? { for case .coordinate(let c) in representations { return c }; return nil }
    public var address: String? { for case .address(let s) in representations { return s }; return nil }
    public func serviceIdentifier(for p: String) -> String? { for case .serviceIdentifiers(let all) in supportingRepresentations { if let one = all[p] { return one } }; return nil }
}
extension MKMapItemRequest {
    private static let of = NSMapTable<MKMapItemRequest, AnyObject>.weakToStrongObjects()
    private final class Told { let own: PlaceDescriptor; init(_ d: PlaceDescriptor) { own = d } }
    public convenience init(placeDescriptor d: PlaceDescriptor) { self.init(described: ()); Self.of.setObject(Told(d), forKey: self) }
    public var placeDescriptor: PlaceDescriptor? { (Self.of.object(forKey: self) as? Told)?.own }
}
