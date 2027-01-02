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
@MainActor @preconcurrency open class MKCompassButton: UIView, MapFollower {
    public convenience init(mapView m: MKMapView?) { self.init(frame: CGRect(x: 0, y: 0, width: 44, height: 44)); mapView = m; follows() }
    public override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; backgroundColor = .clear; addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped))) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open weak var mapView: MKMapView? { didSet { follows() } }
    open var compassVisibility = MKFeatureVisibility.adaptive { didSet { mapMoved() } }
    private func follows() { if let m = mapView, !m.ears.contains(where: { $0.value === self }) { m.ears.append(.init(value: self)) }; mapMoved() }
    func mapMoved() {
        let h = mapView?.sight.heading ?? 0, hides = compassVisibility == .hidden || compassVisibility == .adaptive && h == 0
        (alpha, isUserInteractionEnabled) = (hides ? 0 : 1, !hides)
        setNeedsDisplay()
    }
    @objc private func tapped() { mapView?.go(true) { $0.heading = 0 } }
    override open var intrinsicContentSize: CGSize { CGSize(width: 44, height: 44) }
    override open func draw(_ r: CGRect) {
        let c = UIGraphicsGetCurrentContext()!, m = CGPoint(x: bounds.midX, y: bounds.midY), k = min(bounds.width, bounds.height) / 2 - 1
        c.setShadow(offset: CGSize(width: 0, height: 1), blur: 4, color: UIColor.black.withAlphaComponent(0.2).cgColor)
        UIColor.secondarySystemGroupedBackground.setFill(); UIBezierPath(arcCenter: m, radius: k, startAngle: 0, endAngle: 2 * .pi, clockwise: true).fill()
        c.setShadow(offset: .zero, blur: 0, color: nil)
        c.translateBy(x: m.x, y: m.y); c.rotate(by: -(mapView?.sight.heading ?? 0) * .pi / 180)
        let needle = UIBezierPath(); needle.move(to: CGPoint(x: 0, y: -k + 3)); needle.addLine(to: CGPoint(x: 4, y: -k + 9)); needle.addLine(to: CGPoint(x: -4, y: -k + 9)); needle.close()
        UIColor.systemRed.setFill(); needle.fill()
        let n = NSAttributedString(string: "N", attributes: [.font: UIFont.systemFont(ofSize: 15, weight: .semibold), .foregroundColor: UIColor.label]), s = n.size()
        n.draw(at: CGPoint(x: -s.width / 2, y: -s.height / 2 + 2))
    }
    override open var isAccessibilityElement: Bool { get { alpha > 0 } set {} }
    override open var accessibilityLabel: String? { get { String(system: "Compass") } set {} }
    override open var accessibilityValue: String? { get { let h = mapView?.sight.heading ?? 0, way = ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"][Int((h / 45).rounded()) % 8]; return "Heading: \(Int(h.rounded())) degrees \(way)" } set {} }
    override open var accessibilityTraits: UIAccessibilityTraits { get { .button } set {} }
    override open func accessibilityActivate() -> Bool { tapped(); return true }
}
/// How long a length on the ground is that is easy to say.
@MainActor @preconcurrency open class MKScaleView: UIView, MapFollower {
    public convenience init(mapView m: MKMapView?) { self.init(frame: CGRect(x: 0, y: 0, width: 140, height: 20)); mapView = m; m?.ears.append(.init(value: self)); mapMoved() }
    public override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; backgroundColor = .clear }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open weak var mapView: MKMapView?
    open var scaleVisibility = MKFeatureVisibility.adaptive, legendAlignment = Alignment.leading
    @_foreign public enum Alignment: Int, Sendable { case leading, trailing }
    func mapMoved() { setNeedsDisplay() }
    override open var intrinsicContentSize: CGSize { CGSize(width: 140, height: 20) }
    override open func draw(_ r: CGRect) {
        guard let s = mapView?.sight, s.size.width > 0 else { return }
        let each = s.metres / s.scale, isMetric = Locale.current.measurementSystem == .metric, unit = isMetric ? each * 120 >= 1000 ? 1000.0 : 1 : each * 120 >= 1609.344 ? 1609.344 : 0.3048, most = each * 120 / unit
        let ten = pow(10, floor(log10(most))), n = most / ten >= 5 ? 5 * ten : most / ten >= 2 ? 2 * ten : ten, w = CGFloat(n * unit / each), name = unit == 1000 ? "km" : unit == 1 ? "m" : unit == 0.3048 ? "ft" : "mi"
        UIColor.label.setFill(); UIRectFill(CGRect(x: 0, y: 14, width: w / 2, height: 4)); UIColor.secondaryLabel.setFill(); UIRectFill(CGRect(x: w / 2, y: 14, width: w / 2, height: 4))
        let f = NumberFormatter(); (f.numberStyle, f.maximumFractionDigits) = (.decimal, 2)
        for (v, x) in [(0, 0), (n / 2, w / 2), (n, w)] as [(Double, CGFloat)] { let t = NSAttributedString(string: (f.string(from: v as NSNumber) ?? "") + (v == n ? " " + name : ""), attributes: [.font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor.label]); t.draw(at: CGPoint(x: x == 0 ? 0 : x - t.size().width / 2, y: 0)) }
    }
}
/// Goes to who holds the phone, and stays with them.
@MainActor @preconcurrency open class MKUserTrackingButton: UIView, MapFollower {
    public convenience init(mapView m: MKMapView?) { self.init(frame: CGRect(x: 0, y: 0, width: 44, height: 44)); mapView = m; m?.ears.append(.init(value: self)); mapMoved() }
    public override init(frame: CGRect) {
        super.init(frame: frame)
        button.addAction(UIAction { [weak self] _ in self?.tapped() }, for: .touchUpInside)
        button.accessibilityLabel = "Tracking"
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
    func mapMoved() { button.setImage(UIImage(systemName: mapView?.userTrackingMode ?? .none == .none ? "location" : "location.fill"), for: .normal) }
    override open func layoutSubviews() { super.layoutSubviews(); button.frame = bounds }
    override open var intrinsicContentSize: CGSize { CGSize(width: 44, height: 44) }
}
@MainActor @preconcurrency open class MKUserTrackingBarButtonItem: UIBarButtonItem {
    public init(mapView m: MKMapView?) { super.init(); mapView = m; customView = MKUserTrackingButton(mapView: m) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open weak var mapView: MKMapView?
}

@MainActor @preconcurrency open class MKMapConfiguration: NSObject {
    @_foreign public enum ElevationStyle: Int, Sendable { case flat, realistic }
    open var elevationStyle = ElevationStyle.flat
}
@MainActor @preconcurrency open class MKStandardMapConfiguration: MKMapConfiguration {
    @_foreign public enum EmphasisStyle: Int, Sendable { case `default`, muted }
    open var emphasisStyle = EmphasisStyle.default, pointOfInterestFilter: MKPointOfInterestFilter?, showsTraffic = false
    public override init() {}
    public convenience init(elevationStyle e: ElevationStyle) { self.init(); elevationStyle = e }
    public convenience init(emphasisStyle s: EmphasisStyle) { self.init(); emphasisStyle = s }
    public convenience init(elevationStyle e: ElevationStyle, emphasisStyle s: EmphasisStyle) { self.init(); (elevationStyle, emphasisStyle) = (e, s) }
}
@MainActor @preconcurrency open class MKHybridMapConfiguration: MKMapConfiguration { open var pointOfInterestFilter: MKPointOfInterestFilter?, showsTraffic = false; public override init() {}; public convenience init(elevationStyle e: ElevationStyle) { self.init(); elevationStyle = e } }
@MainActor @preconcurrency open class MKImageryMapConfiguration: MKMapConfiguration { public override init() {}; public convenience init(elevationStyle e: ElevationStyle) { self.init(); elevationStyle = e } }
