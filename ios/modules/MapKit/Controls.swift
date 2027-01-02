@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// What stands on a map and not on its ground: a needle, a ruler, buttons, and the word that leads to who made the maps.

/// Whose map it was: it has a place of its own, beside the one for the name of Apple's maps, and leads nowhere here.
final class LegalLabel: UILabel {
    static let place = CGRect(x: 70.25, y: 20.74, width: 28.58, height: 10.74)
    override init(frame: CGRect) {
        super.init(frame: frame)
        attributedText = NSAttributedString(string: String(system: "Legal"), attributes: [.font: UIFont.systemFont(ofSize: 9, weight: .medium), .foregroundColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.5) : UIColor(white: 0, alpha: 0.5) }, .underlineStyle: NSUnderlineStyle.single.rawValue])
        (isAccessibilityElement, accessibilityTraits) = (true, .link)
    }
    @_spi(Modules) override var part: AskedPart? { AskedPart(.link) }
    required init?(coder: NSCoder) { super.init(coder: coder) }
}
/// A plate of glass that one of them lies on
private final class Disc: UIVisualEffectView {
    convenience init(under v: UIView) { self.init(effect: UIGlassEffect()); isUserInteractionEnabled = false; accessibilityElementsHidden = true; frame = v.bounds; autoresizingMask = [.flexibleWidth, .flexibleHeight]; v.insertSubview(self, at: 0) }
}
/// A ring of sixteen marks that turns around a letter
private final class Needle: UIView {
    var heading = 0.0 { didSet { if heading != oldValue { setNeedsDisplay() } } }
    override func draw(_ r: CGRect) {
        let c = UIGraphicsGetCurrentContext()!, dark = traitCollection.userInterfaceStyle == .dark
        c.translateBy(x: bounds.midX, y: bounds.midY)
        let n = NSAttributedString(string: "N", attributes: [.font: UIFont.systemFont(ofSize: 18, weight: .semibold), .foregroundColor: UIColor.label]), s = n.size()
        n.draw(at: CGPoint(x: -s.width / 2, y: -s.height / 2))
        for i in 0..<16 {
            c.saveGState()
            c.rotate(by: (Double(i) * 22.5 - heading) * .pi / 180)
            let p = UIBezierPath()
            if i == 0 {
                p.move(to: CGPoint(x: 0, y: -18.1)); p.addLine(to: CGPoint(x: 2.6, y: -13.7)); p.addLine(to: CGPoint(x: -2.6, y: -13.7)); p.close()
                UIColor(red: 1, green: 0.04, blue: 0.09, alpha: 1).setFill()
            } else {
                p.move(to: CGPoint(x: -0.9, y: -17.5)); p.addLine(to: CGPoint(x: 0.9, y: -17.5)); p.addLine(to: CGPoint(x: 0.55, y: -14)); p.addLine(to: CGPoint(x: -0.55, y: -14)); p.close()
                UIColor(white: dark ? 1 : 0, alpha: i % 4 == 0 ? 0.68 : 0.14).setFill()
            }
            p.fill()
            c.restoreGState()
        }
    }
}
@MainActor @preconcurrency open class MKCompassButton: UIView, MapToolView {
    let toolName = "Compass"
    var toolPart: NSObject? { alpha > 0 ? self : nil }
    var isOnMap = false
    public convenience init(mapView m: MKMapView?) { self.init(frame: CGRect(x: 0, y: 0, width: 44, height: 44)); mapView = m; follows() }
    public override init(frame: CGRect) { super.init(frame: frame); begins() }
    public required init?(coder: NSCoder) { super.init(coder: coder); begins() }
    private let needle = Needle()
    private func begins() {
        isOpaque = false; backgroundColor = .clear
        _ = Disc(under: self)
        (needle.isOpaque, needle.backgroundColor, needle.frame, needle.autoresizingMask, needle.contentMode) = (false, .clear, bounds, [.flexibleWidth, .flexibleHeight], .redraw)
        addSubview(needle)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }
    open weak var mapView: MKMapView? { didSet { follows() } }
    open var compassVisibility = MKFeatureVisibility.adaptive { didSet { mapMoved() } }
    private func follows() { if let m = mapView, !m.ears.contains(where: { $0.value === self }) { m.ears.append(.init(value: self)) }; mapMoved() }
    func mapMoved() {
        let h = mapView?.sight.heading ?? 0, hides = compassVisibility == .hidden || compassVisibility == .adaptive && h == 0
        (alpha, isUserInteractionEnabled) = (hides ? 0 : 1, !hides)
        needle.heading = h
    }
    @objc private func tapped() { mapView?.go(true) { $0.heading = 0 } }
    override open var intrinsicContentSize: CGSize { CGSize(width: 44, height: 44) }
    override open var isAccessibilityElement: Bool { get { alpha > 0 } set {} }
    override open var accessibilityLabel: String? { get { String(system: "Compass") } set {} }
    override open var accessibilityValue: String? { get { let h = mapView?.sight.heading ?? 0, way = ["North", "Northeast", "East", "Southeast", "South", "Southwest", "West", "Northwest"][Int((h / 45).rounded()) % 8]; return "Heading: \(Int(h.rounded())) degrees \(way)" } set {} }
    override open var accessibilityTraits: UIAccessibilityTraits { get { .button } set {} }
    override open func accessibilityActivate() -> Bool { tapped(); return true }
}
/// How long a length on the ground is that is easy to say.
@MainActor @preconcurrency open class MKScaleView: UIView, MapFollower {
    public convenience init(mapView m: MKMapView?) { self.init(frame: CGRect(x: 0, y: 0, width: 140, height: 20)); mapView = m; m?.ears.append(.init(value: self)); mapMoved() }
    public override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; backgroundColor = .clear; fades() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open weak var mapView: MKMapView?
    /// Left alone it is there while the map grows or shrinks, and a while after.
    open var scaleVisibility = MKFeatureVisibility.adaptive { didSet { fades() } }
    open var legendAlignment = Alignment.leading { didSet { setNeedsDisplay() } }
    @_foreign public enum Alignment: Int, Sendable { case leading, trailing }
    private var seen = 0.0, until = 0.0
    func mapMoved() {
        setNeedsDisplay()
        guard let k = mapView?.sight.scale, k != seen else { return }
        if seen != 0, window != nil { until = CACurrentMediaTime() + 1.5; DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in self?.fades() } }
        seen = k
        fades()
    }
    private func fades() { alpha = scaleVisibility == .visible || scaleVisibility == .adaptive && CACurrentMediaTime() < until ? 1 : 0 }
    override open var intrinsicContentSize: CGSize { CGSize(width: 140, height: 20) }
    override open func draw(_ r: CGRect) {
        guard let s = mapView?.sight, s.size.width > 0 else { return }
        let each = s.metres / s.scale, isMetric = Locale.current.measurementSystem == .metric, unit = isMetric ? each * 120 >= 1000 ? 1000.0 : 1 : each * 120 >= 1609.344 ? 1609.344 : 0.3048, most = each * 120 / unit
        let ten = pow(10, floor(log10(most))), n = most / ten >= 5 ? 5 * ten : most / ten >= 2 ? 2 * ten : ten, w = CGFloat(n * unit / each), name = unit == 1000 ? "km" : unit == 1 ? "m" : unit == 0.3048 ? "ft" : "mi"
        if legendAlignment == .trailing { UIGraphicsGetCurrentContext()!.translateBy(x: bounds.width - w - 12, y: 0) }
        UIColor.label.setFill(); UIRectFill(CGRect(x: 0, y: 14, width: w / 2, height: 4)); UIColor.secondaryLabel.setFill(); UIRectFill(CGRect(x: w / 2, y: 14, width: w / 2, height: 4))
        let f = NumberFormatter(); (f.numberStyle, f.maximumFractionDigits) = (.decimal, 2)
        for (v, x) in [(0, 0), (n / 2, w / 2), (n, w)] as [(Double, CGFloat)] { let t = NSAttributedString(string: (f.string(from: v as NSNumber) ?? "") + (v == n ? " " + name : ""), attributes: [.font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor.label]); t.draw(at: CGPoint(x: x == 0 ? 0 : x - t.size().width / 2, y: 0)) }
    }
}
/// Goes to who holds the phone, and stays with them.
@MainActor @preconcurrency open class MKUserTrackingButton: UIView, MapToolView {
    let toolName = "Tracking"
    var toolPart: NSObject? { button }
    var isOnMap = false
    public convenience init(mapView m: MKMapView?) { self.init(frame: CGRect(x: 0, y: 0, width: 44, height: 44)); mapView = m; m?.ears.append(.init(value: self)); mapMoved() }
    public override init(frame: CGRect) {
        super.init(frame: frame)
        _ = Disc(under: self)
        button.addAction(UIAction { [weak self] _ in self?.tapped() }, for: .touchUpInside)
        button.accessibilityLabel = String(system: "Tracking")
        addSubview(button)
    }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    private let button = UIButton(type: .system)
    open weak var mapView: MKMapView?
    private func tapped() {
        guard let m = mapView else { return }
        if CLLocationManager().authorizationStatus == .notDetermined { CLLocationManager().requestWhenInUseAuthorization() }
        m.setUserTrackingMode(m.userTrackingMode == .none ? .follow : .none, animated: true)
    }
    func mapMoved() {
        let way = mapView?.userTrackingMode ?? .none
        button.setImage(UIImage(systemName: way == .none ? "location" : way == .follow ? "location.fill" : "location.north.line.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)), for: .normal)
        button.accessibilityValue = way == .none ? "Off" : way == .follow ? "Follow" : "Follow with Heading"
    }
    override open func layoutSubviews() { super.layoutSubviews(); button.frame = bounds }
    override open var intrinsicContentSize: CGSize { CGSize(width: 44, height: 44) }
}
/// Leans the map back, or lays it flat.
final class PitchButton: UIView, MapToolView {
    let toolName = "ModeButton3D"
    var toolPart: NSObject? { let p = MapPiece(self, AskedPart(.button, [], frame: convert(bounds, to: nil))); (p.accessibilityLabel, p.accessibilityIdentifier) = (button.accessibilityLabel, toolName); return p }
    var isOnMap = false
    private let button = UIButton(type: .system)
    weak var mapView: MKMapView? { didSet { mapView?.ears.append(.init(value: self)) } }
    override init(frame: CGRect) {
        super.init(frame: frame)
        _ = Disc(under: self)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .medium)
        button.setTitle("3D", for: .normal)
        button.accessibilityLabel = String(system: "3D mode")
        button.addAction(UIAction { [weak self] _ in if let m = self?.mapView { let c = m.camera; c.pitch = c.pitch > 0 ? 0 : 60; m.setCamera(c, animated: true) } }, for: .touchUpInside)
        addSubview(button)
    }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    func mapMoved() {}
    override func layoutSubviews() { super.layoutSubviews(); button.frame = bounds }
}
@MainActor @preconcurrency open class MKUserTrackingBarButtonItem: UIBarButtonItem {
    public init(mapView m: MKMapView?) { super.init(); mapView = m; customView = MKUserTrackingButton(mapView: m) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open weak var mapView: MKMapView?
}

@MainActor @preconcurrency open class MKMapConfiguration: NSObject, NSCopying, NSSecureCoding {
    @_foreign public enum ElevationStyle: Int, Sendable { case flat, realistic }
    open var elevationStyle = ElevationStyle.flat
    public required override init() {}
    public nonisolated static var supportsSecureCoding: Bool { true }
    open nonisolated func copy(with: NSZone? = nil) -> Any { MainActor.assumeIsolated { let c = type(of: self).init(); c.elevationStyle = elevationStyle; return c } }
    open nonisolated func encode(with c: NSCoder) { MainActor.assumeIsolated { c.encode(elevationStyle.rawValue, forKey: "elevation") } }
    public nonisolated required init?(coder c: NSCoder) { super.init(); MainActor.assumeIsolated { elevationStyle = ElevationStyle(rawValue: c.decodeInteger(forKey: "elevation")) ?? .flat } }
}
@MainActor @preconcurrency open class MKStandardMapConfiguration: MKMapConfiguration {
    @_foreign public enum EmphasisStyle: Int, Sendable { case `default`, muted }
    open var emphasisStyle = EmphasisStyle.default, pointOfInterestFilter: MKPointOfInterestFilter?, showsTraffic = false
    public required init() { super.init() }
    open nonisolated override func copy(with z: NSZone? = nil) -> Any { MainActor.assumeIsolated { let c = super.copy(with: z) as! MKStandardMapConfiguration; (c.emphasisStyle, c.pointOfInterestFilter, c.showsTraffic) = (emphasisStyle, pointOfInterestFilter, showsTraffic); return c } }
    open nonisolated override func encode(with c: NSCoder) { super.encode(with: c); MainActor.assumeIsolated { c.encode(emphasisStyle.rawValue, forKey: "emphasis"); c.encode(pointOfInterestFilter, forKey: "filter"); c.encode(showsTraffic, forKey: "traffic") } }
    public nonisolated required init?(coder c: NSCoder) { super.init(coder: c); MainActor.assumeIsolated { (emphasisStyle, pointOfInterestFilter, showsTraffic) = (EmphasisStyle(rawValue: c.decodeInteger(forKey: "emphasis")) ?? .default, c.decodeObject(of: MKPointOfInterestFilter.self, forKey: "filter"), c.decodeBool(forKey: "traffic")) } }
    public convenience init(elevationStyle e: ElevationStyle) { self.init(); elevationStyle = e }
    public convenience init(emphasisStyle s: EmphasisStyle) { self.init(); emphasisStyle = s }
    public convenience init(elevationStyle e: ElevationStyle, emphasisStyle s: EmphasisStyle) { self.init(); (elevationStyle, emphasisStyle) = (e, s) }
}
@MainActor @preconcurrency open class MKHybridMapConfiguration: MKMapConfiguration {
    open var pointOfInterestFilter: MKPointOfInterestFilter?, showsTraffic = false
    public required init() { super.init() }
    open nonisolated override func copy(with z: NSZone? = nil) -> Any { MainActor.assumeIsolated { let c = super.copy(with: z) as! MKHybridMapConfiguration; (c.pointOfInterestFilter, c.showsTraffic) = (pointOfInterestFilter, showsTraffic); return c } }
    open nonisolated override func encode(with c: NSCoder) { super.encode(with: c); MainActor.assumeIsolated { c.encode(pointOfInterestFilter, forKey: "filter"); c.encode(showsTraffic, forKey: "traffic") } }
    public nonisolated required init?(coder c: NSCoder) { super.init(coder: c); MainActor.assumeIsolated { (pointOfInterestFilter, showsTraffic) = (c.decodeObject(of: MKPointOfInterestFilter.self, forKey: "filter"), c.decodeBool(forKey: "traffic")) } }
    public convenience init(elevationStyle e: ElevationStyle) { self.init(); elevationStyle = e }
}
@MainActor @preconcurrency open class MKImageryMapConfiguration: MKMapConfiguration { public required init() { super.init() }; public required nonisolated init?(coder c: NSCoder) { super.init(coder: c) }; public convenience init(elevationStyle e: ElevationStyle) { self.init(); elevationStyle = e } }
