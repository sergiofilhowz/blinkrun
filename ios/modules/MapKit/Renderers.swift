import UIKit

// How shapes on the ground are drawn. A renderer has a space of its own, which begins where its shape does and has the map's points.

@MainActor @preconcurrency open class MKOverlayRenderer: NSObject {
    public let overlay: any MKOverlay
    public init(overlay: any MKOverlay) { self.overlay = overlay; super.init() }
    open var alpha: CGFloat = 1 { didSet { setNeedsDisplay() } }
    open var contentScaleFactor: CGFloat { UIScreen.main.scale }
    open var blendMode = CGBlendMode.normal
    /// The ground that it is drawn on
    weak var ground: UIView?
    public func point(for p: MKMapPoint) -> CGPoint { let r = overlay.boundingMapRect; return CGPoint(x: p.x - r.minX, y: p.y - r.minY) }
    public func mapPoint(for p: CGPoint) -> MKMapPoint { let r = overlay.boundingMapRect; return MKMapPoint(x: Double(p.x) + r.minX, y: Double(p.y) + r.minY) }
    public func rect(for r: MKMapRect) -> CGRect { CGRect(origin: point(for: r.origin), size: CGSize(width: r.width, height: r.height)) }
    public func mapRect(for r: CGRect) -> MKMapRect { let p = mapPoint(for: r.origin); return MKMapRect(x: p.x, y: p.y, width: Double(r.width), height: Double(r.height)) }
    open func canDraw(_ mapRect: MKMapRect, zoomScale: MKZoomScale) -> Bool { true }
    open func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {}
    open func setNeedsDisplay() { ground?.setNeedsDisplay() }
    open func setNeedsDisplay(_ r: MKMapRect) { setNeedsDisplay() }
    open func setNeedsDisplay(_ r: MKMapRect, zoomScale: MKZoomScale) { setNeedsDisplay() }
}
/// As wide as the road would be at this size
public func MKRoadWidthAtZoomScale(_ z: MKZoomScale) -> CGFloat { 20 / z * 0.5 }

@MainActor @preconcurrency open class MKOverlayPathRenderer: MKOverlayRenderer {
    open var fillColor: UIColor? { didSet { setNeedsDisplay() } }
    open var strokeColor: UIColor? { didSet { setNeedsDisplay() } }
    open var lineWidth: CGFloat = 0 { didSet { setNeedsDisplay() } }
    open var lineJoin = CGLineJoin.round, lineCap = CGLineCap.round, miterLimit: CGFloat = 10, lineDashPhase: CGFloat = 0, lineDashPattern: [NSNumber]?, shouldRasterize = false
    private var made: CGPath?
    open var path: CGPath! { get { if made == nil { createPath() }; return made } set { made = newValue } }
    open func createPath() {}
    open func invalidatePath() { made = nil; setNeedsDisplay() }
    open func applyStrokeProperties(to c: CGContext, atZoomScale z: MKZoomScale) {
        if let strokeColor { c.setStrokeColor(strokeColor.cgColor) }
        c.setLineWidth(lineWidth > 0 ? lineWidth / z : MKRoadWidthAtZoomScale(z)); c.setLineJoin(lineJoin); c.setLineCap(lineCap); c.setMiterLimit(miterLimit)
        if let d = lineDashPattern { c.setLineDash(phase: lineDashPhase / z, lengths: d.map { CGFloat($0.doubleValue) / z }) }
    }
    open func applyFillProperties(to c: CGContext, atZoomScale z: MKZoomScale) { if let fillColor { c.setFillColor(fillColor.cgColor) } }
    open func strokePath(_ p: CGPath, in c: CGContext) { c.addPath(p); c.strokePath() }
    open func fillPath(_ p: CGPath, in c: CGContext) { c.addPath(p); c.fillPath(using: .evenOdd) }
    open override func draw(_ mapRect: MKMapRect, zoomScale z: MKZoomScale, in c: CGContext) {
        guard let path else { return }
        if fillColor != nil { applyFillProperties(to: c, atZoomScale: z); fillPath(path, in: c) }
        if strokeColor != nil { applyStrokeProperties(to: c, atZoomScale: z); strokePath(path, in: c) }
    }
    fileprivate func line(_ all: [MKMapPoint], _ p: CGMutablePath, closed: Bool) {
        guard let first = all.first else { return }
        p.move(to: point(for: first))
        for one in all.dropFirst() { p.addLine(to: point(for: one)) }
        if closed { p.closeSubpath() }
    }
    fileprivate func area(_ a: MKPolygon, _ p: CGMutablePath) { line(a.own, p, closed: true); a.interiorPolygons?.forEach { area($0, p) } }
}
@MainActor @preconcurrency open class MKCircleRenderer: MKOverlayPathRenderer {
    public init(circle: MKCircle) { super.init(overlay: circle) }
    public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
    open var circle: MKCircle { overlay as! MKCircle }
    open var strokeStart: CGFloat = 0, strokeEnd: CGFloat = 1
    open override func createPath() { path = CGPath(ellipseIn: rect(for: overlay.boundingMapRect), transform: nil) }
}
@MainActor @preconcurrency open class MKPolylineRenderer: MKOverlayPathRenderer {
    public init(polyline: MKPolyline) { super.init(overlay: polyline) }
    public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
    open var polyline: MKPolyline { overlay as! MKPolyline }
    open var strokeStart: CGFloat = 0, strokeEnd: CGFloat = 1
    open override func createPath() {
        let p = CGMutablePath()
        guard let l = overlay as? MKPolyline else { path = p; return }
        line(l.own, p, closed: false)
        path = strokeStart > 0 || strokeEnd < 1 ? part(l) : p
    }
    private func part(_ l: MKPolyline) -> CGPath {
        let p = CGMutablePath(), at = l.own.indices.map { l.location(atPointIndex: $0) }
        var begun = false
        for i in l.own.indices.dropFirst() {
            let (a, b) = (point(for: l.own[i - 1]), point(for: l.own[i])), (from, to) = (at[i - 1], at[i])
            guard to > strokeStart, from < strokeEnd, to > from else { continue }
            func spot(_ t: CGFloat) -> CGPoint { let k = (max(from, min(to, t)) - from) / (to - from); return CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k) }
            if !begun { p.move(to: spot(strokeStart)); begun = true }
            p.addLine(to: spot(strokeEnd))
        }
        return p
    }
}
@MainActor @preconcurrency open class MKGradientPolylineRenderer: MKPolylineRenderer {
    public private(set) var colors: [UIColor] = [], locations: [CGFloat] = []
    open func setColors(_ c: [UIColor], locations l: [CGFloat]) { (colors, locations) = (c, l); setNeedsDisplay() }
    /// In short pieces, each of one colour.
    open override func draw(_ mapRect: MKMapRect, zoomScale z: MKZoomScale, in c: CGContext) {
        guard !colors.isEmpty, let l = overlay as? MKPolyline else { return super.draw(mapRect, zoomScale: z, in: c) }
        strokeColor = strokeColor ?? .clear
        applyStrokeProperties(to: c, atZoomScale: z)
        func colour(_ t: CGFloat) -> UIColor {
            guard let i = locations.firstIndex(where: { $0 >= t }), i > 0 else { return t <= locations.first ?? 0 ? colors[0] : colors.last! }
            let k = (t - locations[i - 1]) / max(1e-9, locations[i] - locations[i - 1])
            var (a, b): ((CGFloat, CGFloat, CGFloat, CGFloat), (CGFloat, CGFloat, CGFloat, CGFloat)) = ((0, 0, 0, 0), (0, 0, 0, 0))
            colors[i - 1].getRed(&a.0, green: &a.1, blue: &a.2, alpha: &a.3); colors[i].getRed(&b.0, green: &b.1, blue: &b.2, alpha: &b.3)
            return UIColor(red: a.0 + (b.0 - a.0) * k, green: a.1 + (b.1 - a.1) * k, blue: a.2 + (b.2 - a.2) * k, alpha: a.3 + (b.3 - a.3) * k)
        }
        for i in l.own.indices.dropFirst() {
            let (p, q) = (point(for: l.own[i - 1]), point(for: l.own[i])), (from, to) = (l.location(atPointIndex: i - 1), l.location(atPointIndex: i)), n = max(1, Int(hypot(q.x - p.x, q.y - p.y) * z / 4))
            for k in 0..<n {
                let (s, e) = (CGFloat(k) / CGFloat(n), CGFloat(k + 1) / CGFloat(n))
                c.setStrokeColor(colour(from + (to - from) * (s + e) / 2).cgColor)
                c.move(to: CGPoint(x: p.x + (q.x - p.x) * s, y: p.y + (q.y - p.y) * s)); c.addLine(to: CGPoint(x: p.x + (q.x - p.x) * e, y: p.y + (q.y - p.y) * e)); c.strokePath()
            }
        }
    }
}
@MainActor @preconcurrency open class MKPolygonRenderer: MKOverlayPathRenderer {
    public init(polygon: MKPolygon) { super.init(overlay: polygon) }
    public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
    open var polygon: MKPolygon { overlay as! MKPolygon }
    open var strokeStart: CGFloat = 0, strokeEnd: CGFloat = 1
    open override func createPath() { let p = CGMutablePath(); if let a = overlay as? MKPolygon { area(a, p) }; path = p }
}
@MainActor @preconcurrency open class MKMultiPolylineRenderer: MKOverlayPathRenderer {
    public init(multiPolyline: MKMultiPolyline) { super.init(overlay: multiPolyline) }
    public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
    open var multiPolyline: MKMultiPolyline { overlay as! MKMultiPolyline }
    open override func createPath() { let p = CGMutablePath(); (overlay as? MKMultiPolyline)?.polylines.forEach { line($0.own, p, closed: false) }; path = p }
}
@MainActor @preconcurrency open class MKMultiPolygonRenderer: MKOverlayPathRenderer {
    public init(multiPolygon: MKMultiPolygon) { super.init(overlay: multiPolygon) }
    public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
    open var multiPolygon: MKMultiPolygon { overlay as! MKMultiPolygon }
    open override func createPath() { let p = CGMutablePath(); (overlay as? MKMultiPolygon)?.polygons.forEach { area($0, p) }; path = p }
}
/// Pictures of the ground from somewhere else, each drawn once it is there.
@MainActor @preconcurrency open class MKTileOverlayRenderer: MKOverlayRenderer {
    public init(tileOverlay: MKTileOverlay) { super.init(overlay: tileOverlay) }
    public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
    private struct Spot: Hashable { let x: Int, y: Int, z: Int }
    private var tiles: [Spot: UIImage?] = [:]
    open func reloadData() { tiles = [:]; setNeedsDisplay() }
    open override func draw(_ r: MKMapRect, zoomScale z: MKZoomScale, in c: CGContext) {
        guard let own = overlay as? MKTileOverlay else { return }
        let w = MKMapSize.world.width, deep = log2(w * Double(z) / Double(own.tileSize.width)), level = max(own.minimumZ, min(own.maximumZ, Int(deep.rounded(.up)))), side = w / pow(2, Double(level)), count = 1 << level
        let seen = r.intersection(.world)
        guard !seen.isNull else { return }
        for y in Int(seen.minY / side)...min(count - 1, Int(seen.maxY / side)) {
            for x in Int(seen.minX / side)...min(count - 1, Int(seen.maxX / side)) {
                let s = Spot(x: x, y: y, z: level)
                if let t = tiles[s] { if let t { UIGraphicsPushContext(c); t.draw(in: rect(for: MKMapRect(x: Double(x) * side, y: Double(y) * side, width: side, height: side))); UIGraphicsPopContext() }; continue }
                tiles[s] = UIImage?.none
                own.loadTile(at: MKTileOverlayPath(x: x, y: own.isGeometryFlipped ? count - 1 - y : y, z: level, contentScaleFactor: contentScaleFactor)) { [weak self] d, _ in
                    DispatchQueue.main.async { MainActor.assumeIsolated { if let i = d.flatMap({ UIImage(data: $0) }) { self?.tiles[s] = i; self?.setNeedsDisplay() } } }
                }
            }
        }
    }
}
