import UIKit

// From where the ground is seen. All that a map says of its region, its camera and its rectangle is read from one `Sight`.

public final class MKMapCamera: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public var centerCoordinate: CLLocationCoordinate2D, centerCoordinateDistance: CLLocationDistance, heading: CLLocationDirection, pitch: CGFloat
    /// How high the eye is over the ground.
    public var altitude: CLLocationDistance { get { centerCoordinateDistance * cos(Double(pitch) * .pi / 180) } set { centerCoordinateDistance = newValue / cos(Double(pitch) * .pi / 180) } }
    public override init() { (centerCoordinate, centerCoordinateDistance, heading, pitch) = (CLLocationCoordinate2D(), 0, 0, 0) }
    public init(lookingAtCenter c: CLLocationCoordinate2D, fromDistance d: CLLocationDistance, pitch p: CGFloat, heading h: CLLocationDirection) { (centerCoordinate, centerCoordinateDistance, pitch, heading) = (c, d, p, h) }
    public convenience init(lookingAtCenter c: CLLocationCoordinate2D, fromEyeCoordinate e: CLLocationCoordinate2D, eyeAltitude a: CLLocationDistance) {
        let (p, q) = (MKMapPoint(c), MKMapPoint(e)), flat = p.distance(to: q)
        self.init(lookingAtCenter: c, fromDistance: hypot(flat, a), pitch: atan2(flat, a) * 180 / .pi, heading: flat < 0.01 ? 0 : (atan2(p.x - q.x, q.y - p.y) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360))
    }
    public convenience init(lookingAt i: MKMapItem, forViewSize s: CGSize, allowPitch: Bool) { self.init(lookingAtCenter: i.placemark.coordinate, fromDistance: 1000, pitch: 0, heading: 0) }
    public convenience init(lookingAtCenterCoordinate c: CLLocationCoordinate2D, fromDistance d: CLLocationDistance, pitch p: CGFloat, heading h: CLLocationDirection) { self.init(lookingAtCenter: c, fromDistance: d, pitch: p, heading: h) }
    public convenience init(lookingAtCenterCoordinate c: CLLocationCoordinate2D, fromEyeCoordinate e: CLLocationCoordinate2D, eyeAltitude a: CLLocationDistance) { self.init(lookingAtCenter: c, fromEyeCoordinate: e, eyeAltitude: a) }
    public convenience init(lookingAtMapItem i: MKMapItem, forViewSize s: CGSize, allowPitch: Bool) { self.init(lookingAt: i, forViewSize: s, allowPitch: allowPitch) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { for (k, v) in [("latitude", centerCoordinate.latitude), ("longitude", centerCoordinate.longitude), ("distance", centerCoordinateDistance), ("heading", heading), ("pitch", Double(pitch))] { c.encode(v, forKey: k) } }
    public convenience init?(coder c: NSCoder) { self.init(lookingAtCenter: CLLocationCoordinate2D(latitude: c.decodeDouble(forKey: "latitude"), longitude: c.decodeDouble(forKey: "longitude")), fromDistance: c.decodeDouble(forKey: "distance"), pitch: CGFloat(c.decodeDouble(forKey: "pitch")), heading: c.decodeDouble(forKey: "heading")) }
    public func copy(with: NSZone? = nil) -> Any { MKMapCamera(lookingAtCenter: centerCoordinate, fromDistance: centerCoordinateDistance, pitch: pitch, heading: heading) }
    public override func isEqual(_ o: Any?) -> Bool { guard let o = o as? MKMapCamera else { return false }; return o.centerCoordinate.latitude == centerCoordinate.latitude && o.centerCoordinate.longitude == centerCoordinate.longitude && o.centerCoordinateDistance == centerCoordinateDistance && o.heading == heading && o.pitch == pitch }
    public override var hash: Int { centerCoordinateDistance.hashValue }
}
extension MKMapView {
    @MainActor @preconcurrency public final class CameraZoomRange: NSObject, NSCopying, NSSecureCoding {
        public nonisolated let minCenterCoordinateDistance: CLLocationDistance, maxCenterCoordinateDistance: CLLocationDistance
        public nonisolated init?(minCenterCoordinateDistance a: CLLocationDistance = MKMapCameraZoomDefault, maxCenterCoordinateDistance b: CLLocationDistance = MKMapCameraZoomDefault) { guard a < 0 || b < 0 || a <= b else { return nil }; (minCenterCoordinateDistance, maxCenterCoordinateDistance) = (a, b) }
        public nonisolated static var supportsSecureCoding: Bool { true }
        public nonisolated func encode(with c: NSCoder) { c.encode(minCenterCoordinateDistance, forKey: "min"); c.encode(maxCenterCoordinateDistance, forKey: "max") }
        public nonisolated convenience init?(coder c: NSCoder) { self.init(minCenterCoordinateDistance: c.decodeDouble(forKey: "min"), maxCenterCoordinateDistance: c.decodeDouble(forKey: "max")) }
        public nonisolated func copy(with: NSZone? = nil) -> Any { self }
    }
    @MainActor @preconcurrency public final class CameraBoundary: NSObject, NSCopying, NSSecureCoding {
        public nonisolated let mapRect: MKMapRect
        public nonisolated init?(mapRect r: MKMapRect) { guard !r.isEmpty else { return nil }; mapRect = r }
        public nonisolated convenience init?(coordinateRegion r: MKCoordinateRegion) { self.init(mapRect: r.rect) }
        public nonisolated var region: MKCoordinateRegion { MKCoordinateRegion(mapRect) }
        public nonisolated static var supportsSecureCoding: Bool { true }
        public nonisolated func encode(with c: NSCoder) { for (k, v) in [("x", mapRect.minX), ("y", mapRect.minY), ("width", mapRect.width), ("height", mapRect.height)] { c.encode(v, forKey: k) } }
        public nonisolated convenience init?(coder c: NSCoder) { self.init(mapRect: MKMapRect(x: c.decodeDouble(forKey: "x"), y: c.decodeDouble(forKey: "y"), width: c.decodeDouble(forKey: "width"), height: c.decodeDouble(forKey: "height"))) }
        public nonisolated func copy(with: NSZone? = nil) -> Any { self }
    }
}
public let MKMapCameraZoomDefault: CLLocationDistance = -1

/// The middle of what is seen, how many points of the screen one of the map is, which way is up, and how far the eye leans back.
struct Sight: Equatable {
    var center = MKMapPoint(x: 134_217_728, y: 134_217_728), scale = 1e-6, heading = 0.0, pitch = 0.0, size = CGSize.zero, edges = UIEdgeInsets.zero
    /// What nothing stands over: the map's middle is its middle, and its region is what is seen there.
    var open: CGRect { let w = size.width - edges.left - edges.right, h = size.height - edges.top - edges.bottom; return w > 1 && h > 1 ? CGRect(x: edges.left, y: edges.top, width: w, height: h) : CGRect(origin: .zero, size: size) }
    /// How wide the eye sees from top to bottom.
    static let angle = 30.0 * .pi / 180
    /// How far the eye is from the middle, in points of the screen.
    var far: Double { max(1, Double(size.height)) / 2 / tan(Self.angle / 2) }
    var metres: Double { MKMetersPerMapPointAtLatitude(center.coordinate.latitude) }
    var distance: Double { get { far / scale * metres } set { scale = far / max(1, newValue) * metres } }

    /// Where a point of the map is, from the middle of the view.
    private func seen(_ x: Double, _ y: Double) -> CGPoint {
        let (c, s) = (cos(heading * .pi / 180), sin(heading * .pi / 180)), p = pitch * .pi / 180
        let (a, b) = ((x * c + y * s) * scale, (y * c - x * s) * scale), k = far / max(1e-3, far - b * sin(p))
        return CGPoint(x: a * k, y: b * cos(p) * k)
    }
    func point(_ m: MKMapPoint) -> CGPoint {
        // The world goes on over its edge: the copy of the place that is nearest.
        let w = MKMapSize.world.width, x = m.x - center.x, p = seen(x - (x / w).rounded() * w, m.y - center.y)
        return CGPoint(x: open.midX + p.x, y: open.midY + p.y)
    }
    func mapPoint(_ v: CGPoint) -> MKMapPoint {
        let (c, s) = (cos(heading * .pi / 180), sin(heading * .pi / 180)), p = pitch * .pi / 180, (a, b) = (Double(v.x - open.midX), Double(v.y - open.midY))
        // Over the horizon there is no ground, and before it there is an end to what is seen.
        let end = pitch > 0 ? -(pitch <= 70 ? 1.3 : 1.3 + (pitch - 70) * 0.32867) * far / sin(p) : -.infinity, deep = far * cos(p) + b * sin(p), y = deep <= 0 ? end : max(end, b * far / deep), x = a * (far - y * sin(p)) / far
        return MKMapPoint(x: center.x + (x * c - y * s) / scale, y: center.y + (x * s + y * c) / scale)
    }
    /// The part of the map that has all that is seen.
    var rect: MKMapRect {
        let o = open
        if heading == 0, pitch == 0 { let (w, h) = (Double(o.width) / scale, Double(o.height) / scale); return MKMapRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h) }
        let all = [o.origin, CGPoint(x: o.maxX, y: o.minY), CGPoint(x: o.minX, y: o.maxY), CGPoint(x: o.maxX, y: o.maxY)].map(mapPoint), x = all.map(\.x), y = all.map(\.y)
        return MKMapRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!)
    }
    /// How the ground is laid out for who draws on it: from points of the map, `from` being the first, to points of a view of this size.
    func laid(_ room: CGSize, from: MKMapPoint) -> CGAffineTransform {
        let w = MKMapSize.world.width, x = from.x - center.x, d = CGPoint(x: x - (x / w).rounded() * w, y: from.y - center.y)
        return CGAffineTransform(translationX: room.width / 2 + open.midX - size.width / 2, y: room.height / 2 + open.midY - size.height / 2).rotated(by: -heading * .pi / 180).scaledBy(x: scale, y: scale).translatedBy(x: d.x, y: d.y)
    }
    /// What lays the flat ground down as far as the eye leans back.
    var lean: CATransform3D {
        guard pitch > 0 else { return CATransform3DIdentity }
        var t = CATransform3DIdentity
        t.m34 = -1 / far
        return CATransform3DRotate(t, pitch * .pi / 180, 1, 0, 0)
    }

    /// As large as it can be with all of `r` in it, whose middle on the flat map is the middle of what is seen.
    mutating func show(_ r: MKMapRect, edges e: UIEdgeInsets = .zero) {
        guard !r.isNull, size.width > 0, size.height > 0 else { return }
        let (w, h) = (max(1, Double(open.width - e.left - e.right)), max(1, Double(open.height - e.top - e.bottom)))
        scale = min(w / max(1e-6, r.width), h / max(1e-6, r.height))
        center = MKMapPoint(x: r.midX - Double(e.left - e.right) / 2 / scale, y: r.midY - Double(e.top - e.bottom) / 2 / scale)
    }
    /// No closer than the ground has anything to show, no farther than the world, and not over its upper and lower edge.
    mutating func settle(_ zoom: MKMapView.CameraZoomRange? = nil, _ within: MKMapRect? = nil) {
        guard size.width > 0, size.height > 0 else { return }
        // The world is 1024 points wide at least, and nothing is larger than two points for one of the map.
        let w = MKMapSize.world.width, least = max(1024, Double(max(size.width, size.height))) / w
        scale = max(least, min(scale, 2))
        if let zoom {
            if zoom.minCenterCoordinateDistance >= 0, distance < zoom.minCenterCoordinateDistance { distance = zoom.minCenterCoordinateDistance }
            if zoom.maxCenterCoordinateDistance >= 0, distance > zoom.maxCenterCoordinateDistance { distance = zoom.maxCenterCoordinateDistance }
        }
        if let b = within { center.x = max(b.minX, min(b.maxX, center.x)); center.y = max(b.minY, min(b.maxY, center.y)) }
        let h = Double(size.height) / scale, over = Double(open.midY) / scale
        center.y = h >= w ? w / 2 : max(over, min(w - h + over, center.y))
        center.x -= (center.x / w).rounded(.down) * w
        heading -= (heading / 360).rounded(.down) * 360
        // The farther away, the less it leans; it is counted in short numbers.
        let d = distance, most = d < 200 ? 75.0 : d < 700 ? 70 : d < 1250 ? 60 : d < 2e6 ? 35 : 0
        pitch = Double(Float(max(0, min(pitch, most)) * .pi / 180)) * 180 / .pi
    }
    /// On the way to another one: it goes as far in each moment as it seems from where it is.
    func toward(_ o: Sight, _ t: Double) -> Sight {
        var now = o
        let w = MKMapSize.world.width, dx = o.center.x - center.x, x = dx - (dx / w).rounded() * w, y = o.center.y - center.y, turn = o.heading - heading, k = o.scale / scale
        now.scale = scale * pow(k, t)
        // What is fixed on the screen while it grows is fixed on the ground too.
        let gone = abs(k - 1) < 1e-4 ? t : (1 - pow(k, -t)) / (1 - 1 / k)
        now.center = MKMapPoint(x: center.x + x * gone, y: center.y + y * gone)
        now.heading = heading + (turn - (turn / 360).rounded() * 360) * t
        now.pitch = pitch + (o.pitch - pitch) * t
        return now
    }
}
