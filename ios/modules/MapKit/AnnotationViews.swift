@_spi(Modules) import Foundation
@_spi(Modules) import SwiftUI
@_spi(Modules) import UIKit

// What stands at a place of a map: views that are as large as they are at every height, and what opens over one that is chosen.

@_foreign public struct MKFeatureDisplayPriority: RawRepresentable, Hashable, Sendable {
    public var rawValue: Float
    public init(_ v: Float) { rawValue = v }
    public init(rawValue v: Float) { rawValue = v }
    public static let required = Self(1000), defaultHigh = Self(750), defaultLow = Self(250)
}
@_foreign public struct MKAnnotationViewZPriority: RawRepresentable, Hashable, Sendable {
    public var rawValue: Float
    public init(_ v: Float) { rawValue = v }
    public init(rawValue v: Float) { rawValue = v }
    public static let max = Self(1000), defaultSelected = Self(1000), defaultUnselected = Self(500), min = Self(0)
}
public let MKMapViewDefaultAnnotationViewReuseIdentifier = "MKMapViewDefaultAnnotationViewReuseIdentifier", MKMapViewDefaultClusterAnnotationViewReuseIdentifier = "MKMapViewDefaultClusterAnnotationViewReuseIdentifier"

@MainActor @preconcurrency open class MKAnnotationView: UIView {
    @_foreign public enum DragState: UInt, Sendable { case none, starting, dragging, canceling, ending }
    @_foreign public enum CollisionMode: Int, Sendable { case rectangle, circle, none }
    public init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) { (self.annotation, self.reuseIdentifier) = (annotation, reuseIdentifier); super.init(frame: .zero); isOpaque = false; isAccessibilityElement = true }
    public required init?(coder: NSCoder) { reuseIdentifier = nil; super.init(coder: coder) }
    override open var accessibilityLabel: String? { get { super.accessibilityLabel ?? [annotation?.title ?? nil, annotation?.subtitle ?? nil].compactMap { $0 }.joined(separator: ", ") } set { super.accessibilityLabel = newValue } }
    public let reuseIdentifier: String?
    open var annotation: (any MKAnnotation)?
    private let picture = UIImageView()
    open var image: UIImage? {
        didSet {
            guard let image else { picture.removeFromSuperview(); return }
            picture.image = image
            if picture.superview == nil { insertSubview(picture, at: 0) }
            bounds.size = image.size
            picture.frame = bounds
            map?.places(self)
        }
    }
    open var centerOffset = CGPoint.zero { didSet { map?.places(self) } }
    open var accessoryOffset = CGPoint.zero, calloutOffset = CGPoint.zero
    open var isEnabled = true, isHighlighted = false, canShowCallout = false, isDraggable = false
    open var leftCalloutAccessoryView: UIView?, rightCalloutAccessoryView: UIView?, detailCalloutAccessoryView: UIView?
    open var displayPriority = MKFeatureDisplayPriority.required { didSet { map?.crowds() } }
    open var zPriority = MKAnnotationViewZPriority.defaultUnselected, selectedZPriority = MKAnnotationViewZPriority.defaultSelected
    open var collisionMode = CollisionMode.rectangle
    open var clusteringIdentifier: String? { didSet { map?.crowds() } }
    open internal(set) weak var cluster: MKAnnotationView?
    weak var map: MKMapView?
    /// Hidden by others that matter more, or because it is one of those that another one stands for.
    var crowded = false { didSet { if crowded != oldValue { alpha = crowded ? 0 : 1 } } }
    open var isSelected = false
    open func setSelected(_ s: Bool, animated: Bool) { isSelected = s }
    open func prepareForReuse() {}
    open func prepareForDisplay() {}
    open var dragState = DragState.none
    open func setDragState(_ s: DragState, animated: Bool) { dragState = s }
    /// How much room it takes among the others, in the map.
    var room: CGRect { frame }
    /// Where what opens over it stands: the middle of its upper edge.
    var crown: CGPoint { CGPoint(x: frame.midX + calloutOffset.x, y: frame.minY + calloutOffset.y) }
    /// It is on the map for the first time.
    func comes() {}
    override open func accessibilityActivate() -> Bool { map?.chosen(by: self); return map != nil }
}

/// A balloon that stands on its tip, with letters or a picture in it, and its name below.
@MainActor @preconcurrency open class MKMarkerAnnotationView: MKAnnotationView {
    public override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) { super.init(annotation: annotation, reuseIdentifier: reuseIdentifier); begins() }
    public required init?(coder: NSCoder) { super.init(coder: coder); begins() }
    open var titleVisibility = MKFeatureVisibility.adaptive, subtitleVisibility = MKFeatureVisibility.adaptive
    open var markerTintColor: UIColor? { didSet { setNeedsLayout() } }
    open var glyphTintColor: UIColor? { didSet { setNeedsLayout() } }
    open var glyphText: String? { didSet { setNeedsLayout() } }
    open var glyphImage: UIImage? { didSet { setNeedsLayout() } }
    open var selectedGlyphImage: UIImage? { didSet { setNeedsLayout() } }
    open var animatesWhenAdded = false
    override func comes() {
        guard animatesWhenAdded, window != nil, UIView.areAnimationsEnabled else { return }
        // Out of its tip
        balloon.transform = CGAffineTransform(translationX: 0, y: balloon.bounds.height / 2).scaledBy(x: 0.01, y: 0.01)
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0) { self.balloon.transform = .identity }
    }
    override open var annotation: (any MKAnnotation)? { didSet { setNeedsLayout() } }
    let balloon = Balloon(), name = MapLabel(), under = MapLabel()
    private let spot = Spot()
    private func begins() {
        (displayPriority, collisionMode, canShowCallout) = (.defaultLow, .circle, false)
        bounds.size = Balloon.size
        centerOffset = CGPoint(x: 0, y: -Balloon.size.height / 2)
        calloutOffset = CGPoint(x: 0, y: Balloon.size.height - 5)
        for v in [spot, balloon, name, under] as [UIView] { v.isUserInteractionEnabled = false; addSubview(v) }
    }
    /// The one that is chosen is drawn large at once, and grows out of the small one.
    override open func setSelected(_ s: Bool, animated: Bool) {
        let was = isSelected
        super.setSelected(s, animated: animated)
        setNeedsLayout()
        guard animated, was != s else { return }
        layoutIfNeeded()
        let k = Balloon.size.width / Balloon.grown.width
        balloon.transform = CGAffineTransform(scaleX: s ? k : 1 / k, y: s ? k : 1 / k)
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.65, initialSpringVelocity: 0) { self.balloon.transform = .identity }
    }
    override open func prepareForReuse() { super.prepareForReuse(); (isSelected, glyphText, glyphImage, selectedGlyphImage, markerTintColor, glyphTintColor) = (false, nil, nil, nil, nil, nil); balloon.transform = .identity }
    override open func layoutSubviews() {
        super.layoutSubviews()
        let many = (annotation as? MKClusterAnnotation)?.memberAnnotations.count
        balloon.fill = markerTintColor ?? tintColorOfMarker
        (balloon.style, balloon.env) = (ink, env)
        balloon.ink = glyphTintColor ?? .white
        balloon.word = glyphText ?? many.map { "\($0)" }
        balloon.glyph = isSelected ? selectedGlyphImage ?? glyphImage : glyphImage
        balloon.isLarge = isSelected
        let size = isSelected ? Balloon.grown : Balloon.size, foot = isSelected ? Balloon.lift : 0
        balloon.bounds.size = size
        balloon.layer.anchorPoint = CGPoint(x: 0.5, y: 1)
        balloon.layer.position = CGPoint(x: bounds.midX, y: bounds.maxY - foot)
        balloon.setNeedsDisplay()
        (spot.isHidden, spot.fill) = (!isSelected, balloon.fill)
        spot.bounds.size = CGSize(width: 10, height: 10)
        spot.center = CGPoint(x: bounds.midX, y: bounds.maxY)
        let title = annotation?.title ?? nil, more = annotation?.subtitle ?? nil
        name.set(titleVisibility == .hidden ? nil : title, .systemFont(ofSize: 10, weight: .semibold))
        under.set(subtitleVisibility == .visible || subtitleVisibility == .adaptive && isSelected ? more : nil, .systemFont(ofSize: 10, weight: .semibold), pale: true)
        name.center = CGPoint(x: bounds.midX, y: bounds.maxY + 4.33 + name.bounds.height / 2)
        under.center = CGPoint(x: bounds.midX, y: name.frame.minY + 12.67 + under.bounds.height / 2)
    }
    private var tintColorOfMarker: UIColor { .systemRed }
    override open var accessibilityLabel: String? { get { super.accessibilityLabel.flatMap { $0.isEmpty ? nil : $0 } ?? String(system: "Map pin") } set { super.accessibilityLabel = newValue } }
    /// The letters in it are there for a test by themselves, in the middle of the disc.
    func word(in v: UIView) -> MapPiece? {
        guard let w = glyphText ?? (annotation as? MKClusterAnnotation).map({ "\($0.memberAnnotations.count)" }) else { return nil }
        let r = convert(balloon.frame, to: nil), k = (r.width - 14.0 / 3) * 2 / 3, p = MapPiece(v, AskedPart(.staticText, [], frame: CGRect(x: r.midX - k / 2, y: r.minY + r.width / 2 - k / 2, width: k, height: k)))
        p.accessibilityLabel = w
        return p
    }
    /// As SwiftUI says it: any style, with what is around the map
    var ink: (any ShapeStyle)?, env = EnvironmentValues()
    override var crown: CGPoint { isSelected ? CGPoint(x: frame.midX + calloutOffset.x, y: frame.maxY - Balloon.lift - Balloon.grown.height + calloutOffset.y) : super.crown }
}
/// Where the place is that a large marker stands above.
private final class Spot: UIView {
    var fill = UIColor.systemRed { didSet { setNeedsDisplay() } }
    override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; backgroundColor = .clear }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    override func draw(_ r: CGRect) { UIColor.white.setFill(); UIBezierPath(ovalIn: bounds).fill(); Balloon.shades(fill)[1].setFill(); UIBezierPath(ovalIn: bounds.insetBy(dx: 2, dy: 2)).fill() }
}
/// A marker: a white disc that runs down into a tip, and a coloured one in it with a pin, letters or a picture.
final class Balloon: UIView {
    /// As it stands on its place, as it is when it is chosen, and how far over its place it is then.
    static let size = CGSize(width: 94.0 / 3, height: 34.941736857096352), grown = CGSize(width: 68, height: 75.83), lift: CGFloat = 7.33
    var fill = UIColor.systemRed, ink = UIColor.white, word: String?, glyph: UIImage?, isLarge = false, style: (any ShapeStyle)?, env = EnvironmentValues()
    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false; backgroundColor = .clear
        (layer.shadowColor, layer.shadowOpacity) = (UIColor.black.cgColor, 0.3)
    }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    /// The disc has the radius 1 here, and the tip is 1.206 below its middle.
    static func outline(_ r: CGRect) -> UIBezierPath {
        let p = UIBezierPath(), k = r.width / 2, a: CGFloat = 0.55
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.midX + x * k, y: r.minY + (1 + y) * k) }
        p.addArc(withCenter: at(0, 0), radius: k, startAngle: .pi / 2 + a, endAngle: .pi / 2 - a, clockwise: true)
        p.addCurve(to: at(0.036, 1.175), controlPoint1: at(0.4827, 0.877), controlPoint2: at(0.1442, 0.9505))
        p.addQuadCurve(to: at(-0.036, 1.175), controlPoint: at(0, 1.235))
        p.addCurve(to: at(-sin(a), cos(a)), controlPoint1: at(-0.1442, 0.9505), controlPoint2: at(-0.4827, 0.877))
        p.close()
        return p
    }
    /// From the upper edge to the lower one. The red of who has no colour is one of its own; another colour is a little lighter above and darker below.
    static func shades(_ c: UIColor) -> [UIColor] {
        if c == .systemRed { return [UIColor(red: 1, green: 0.435, blue: 0.655, alpha: 1), UIColor(red: 0.84, green: 0.055, blue: 0.18, alpha: 1)] }
        var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return [1.154, 0.843].map { k in UIColor(red: min(1, r * k), green: min(1, g * k), blue: min(1, b * k), alpha: a) }
    }
    override func layoutSubviews() { super.layoutSubviews(); layer.shadowPath = Self.outline(bounds).cgPath; (layer.shadowOffset, layer.shadowRadius) = isLarge ? (CGSize(width: 0, height: 4), 6) : (CGSize(width: 0, height: 2), 3) }
    override func draw(_ r: CGRect) {
        let c = UIGraphicsGetCurrentContext()!, edge: CGFloat = isLarge ? 4 : 7.0 / 3
        UIColor.white.setFill()
        Self.outline(bounds).fill()
        let disc = CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: bounds.width).insetBy(dx: edge, dy: edge), k = disc.width / 60
        c.saveGState()
        UIBezierPath(ovalIn: disc).addClip()
        if let style, !(style is Color) { _inks(CGPath(rect: disc, transform: nil), style, nil, env, in: c) }
        else if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: Self.shades((style as? Color).map { UIColor($0) } ?? fill).map { $0.resolvedColor(with: traitCollection).cgColor } as CFArray, locations: nil) { c.drawLinearGradient(g, start: CGPoint(x: disc.midX, y: disc.minY), end: CGPoint(x: disc.midX, y: disc.maxY), options: []) }
        c.restoreGState()
        if let word {
            let t = NSAttributedString(string: word, attributes: [.font: UIFont.systemFont(ofSize: (word.count > 2 ? 22 : 29) * k, weight: .semibold), .foregroundColor: ink]), s = t.size()
            t.draw(at: CGPoint(x: disc.midX - s.width / 2, y: disc.midY - s.height / 2))
        } else if let i = glyph {
            let room = 36 * k, k = min(room / max(1, i.size.width), room / max(1, i.size.height), 1), s = CGSize(width: i.size.width * k, height: i.size.height * k)
            i.withTintColor(ink).draw(in: CGRect(x: disc.midX - s.width / 2, y: disc.midY - s.height / 2, width: s.width, height: s.height))
        } else {
            // A pin: its head, and a needle that gets thinner.
            ink.setFill()
            func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: disc.midX + x * k, y: disc.midY + y * k) }
            UIBezierPath(arcCenter: at(0.25, -9.7), radius: 8.05 * k, startAngle: 0, endAngle: 2 * .pi, clockwise: true).fill()
            let n = UIBezierPath()
            n.move(to: at(-2, -0.7)); n.addQuadCurve(to: at(2.6, 0.2), controlPoint: at(0, 0.25)); n.addLine(to: at(1.85, 16.5))
            n.addArc(withCenter: at(0.25, 16.5), radius: 1.6 * k, startAngle: 0, endAngle: .pi, clockwise: true); n.close(); n.fill()
        }
    }
}
/// Small letters on the ground, with a light line around them so that they can be read on everything.
final class MapLabel: UIView {
    private var text: NSAttributedString?, halo: NSAttributedString?
    override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; backgroundColor = .clear }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    private static let ink = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.95, alpha: 1) : UIColor(red: 0.14, green: 0.16, blue: 0.16, alpha: 1) }
    private static let light = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.1, alpha: 0.75) : UIColor(white: 1, alpha: 0.75) }
    func set(_ s: String?, _ f: UIFont, pale: Bool = false) {
        isHidden = s?.isEmpty != false
        guard let s, !s.isEmpty else { bounds.size = .zero; return }
        guard text?.string != s else { return }
        text = NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: Self.ink.withAlphaComponent(pale ? 0.85 : 1)])
        halo = NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: Self.light, .strokeColor: Self.light, .strokeWidth: 30])
        let n = text!.size()
        bounds.size = CGSize(width: n.width.rounded(.up) + 4, height: n.height.rounded(.up))
        setNeedsDisplay()
    }
    override func draw(_ r: CGRect) { halo?.draw(at: CGPoint(x: 2, y: 0)); text?.draw(at: CGPoint(x: 2, y: 0)) }
}
@available(iOS, deprecated: 16) @_foreign public enum MKPinAnnotationColor: UInt, Sendable { case red, green, purple }
@MainActor @preconcurrency open class MKPinAnnotationView: MKAnnotationView {
    private let balloon = Balloon()
    public override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) { super.init(annotation: annotation, reuseIdentifier: reuseIdentifier); begins() }
    public required init?(coder: NSCoder) { super.init(coder: coder); begins() }
    private func begins() {
        bounds.size = CGSize(width: 32, height: 39)
        (centerOffset, calloutOffset) = (CGPoint(x: 8, y: -16), CGPoint(x: -8, y: 0))
        balloon.isUserInteractionEnabled = false
        balloon.frame = CGRect(x: -7.67, y: 0, width: Balloon.size.width, height: Balloon.size.height)
        addSubview(balloon)
    }
    open var animatesDrop = false
    override func comes() {
        guard animatesDrop, window != nil, UIView.areAnimationsEnabled else { return }
        transform = CGAffineTransform(translationX: 0, y: -frame.maxY)
        UIView.animate(withDuration: 0.5, delay: 0, options: .curveEaseIn) { self.transform = .identity }
    }
    open var pinTintColor: UIColor! = .systemRed { didSet { balloon.fill = pinTintColor ?? .systemRed; balloon.setNeedsDisplay() } }
    open class func redPinColor() -> UIColor { .systemRed }
    open class func greenPinColor() -> UIColor { .systemGreen }
    open class func purplePinColor() -> UIColor { .systemPurple }
}
/// The blue dot, with a ring around it as wide as it may be wrong.
@MainActor @preconcurrency open class MKUserLocationView: MKAnnotationView {
    public override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) { super.init(annotation: annotation, reuseIdentifier: reuseIdentifier); bounds.size = CGSize(width: 22, height: 22); canShowCallout = true }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    override open func draw(_ r: CGRect) {
        let c = UIGraphicsGetCurrentContext()!
        c.saveGState()
        c.setShadow(offset: .zero, blur: 4, color: UIColor.black.withAlphaComponent(0.3).cgColor)
        UIColor.white.setFill(); UIBezierPath(ovalIn: bounds).fill()
        c.restoreGState()
        tintColor.setFill(); UIBezierPath(ovalIn: bounds.insetBy(dx: 3, dy: 3)).fill()
    }
    override open var accessibilityLabel: String? { get { super.accessibilityLabel ?? String(system: "My Location") } set { super.accessibilityLabel = newValue } }
}

/// What opens over a view that is chosen: its title, its subtitle and what the app puts beside them.
final class Callout: UIView {
    private let plate = UIView(), title = UILabel(), subtitle = UILabel()
    private(set) weak var of: MKAnnotationView?
    private static let tip: CGFloat = 13, edge: CGFloat = 15
    init(_ v: MKAnnotationView) {
        of = v
        super.init(frame: .zero)
        isOpaque = false
        plate.backgroundColor = .secondarySystemGroupedBackground
        plate.layer.cornerRadius = 16
        plate.layer.shadowColor = UIColor.black.cgColor; plate.layer.shadowOpacity = 0.2; plate.layer.shadowRadius = 8; plate.layer.shadowOffset = CGSize(width: 0, height: 2)
        addSubview(plate)
        (title.font, subtitle.font, subtitle.textColor) = (.systemFont(ofSize: 17), .systemFont(ofSize: 12), .secondaryLabel)
        title.text = v.annotation?.title ?? nil
        subtitle.text = v.annotation?.subtitle ?? nil
        let middle = UIStackView(arrangedSubviews: [title]), row = UIStackView()
        middle.axis = .vertical
        if let d = v.detailCalloutAccessoryView { middle.addArrangedSubview(d) } else if subtitle.text?.isEmpty == false { middle.addArrangedSubview(subtitle) }
        (row.spacing, row.alignment) = (10, .center)
        for one in [v.leftCalloutAccessoryView, middle, v.rightCalloutAccessoryView] { if let one { row.addArrangedSubview(one) } }
        plate.addSubview(row)
        for one in [v.leftCalloutAccessoryView, v.rightCalloutAccessoryView] { (one as? UIControl)?.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside) }
        row.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([row.leadingAnchor.constraint(equalTo: plate.leadingAnchor, constant: Self.edge), row.trailingAnchor.constraint(equalTo: plate.trailingAnchor, constant: -Self.edge), row.topAnchor.constraint(equalTo: plate.topAnchor, constant: 11), row.bottomAnchor.constraint(equalTo: plate.bottomAnchor, constant: -11)])
        let s = row.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        size = CGSize(width: max(44, s.width + 2 * Self.edge), height: max(44, s.height + 22))
    }
    required init?(coder: NSCoder) { nil }
    private var size = CGSize.zero
    @objc private func tapped(_ c: UIControl) { if let v = of, let m = v.map { m.delegate?.mapView?(m, annotationView: v, calloutAccessoryControlTapped: c) } }
    /// Over its view, and not over the edge of the map.
    func stands(in r: CGRect) {
        guard let v = of else { return }
        let p = v.crown, x = max(r.minX + 8, min(r.maxX - 8 - size.width, p.x - size.width / 2))
        frame = CGRect(x: x, y: p.y - Self.tip - size.height, width: size.width, height: size.height + Self.tip)
        plate.frame = CGRect(origin: .zero, size: size)
        point = p.x - x
        setNeedsDisplay()
    }
    private var point: CGFloat = 0
    override func draw(_ r: CGRect) {
        let p = UIBezierPath(), y = size.height
        p.move(to: CGPoint(x: point - 13, y: y)); p.addQuadCurve(to: CGPoint(x: point, y: y + Self.tip), controlPoint: CGPoint(x: point - 5, y: y)); p.addQuadCurve(to: CGPoint(x: point + 13, y: y), controlPoint: CGPoint(x: point + 5, y: y)); p.close()
        UIColor.secondarySystemGroupedBackground.setFill(); p.fill()
    }
}
