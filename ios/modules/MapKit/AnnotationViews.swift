@_spi(Modules) import SwiftUI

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
    public init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) { (self.annotation, self.reuseIdentifier) = (annotation, reuseIdentifier); super.init(frame: .zero); isOpaque = false }
    public required init?(coder: NSCoder) { reuseIdentifier = nil; super.init(coder: coder) }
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
    override open var annotation: (any MKAnnotation)? { didSet { setNeedsLayout() } }
    let balloon = Balloon(), name = MapLabel(), under = MapLabel()
    private func begins() {
        (displayPriority, collisionMode, canShowCallout) = (.defaultLow, .circle, false)
        bounds.size = Balloon.size
        centerOffset = CGPoint(x: 0, y: -Balloon.size.height / 2)
        calloutOffset = CGPoint(x: 0, y: Balloon.size.height - 5)
        for v in [balloon, name, under] as [UIView] { v.isUserInteractionEnabled = false; addSubview(v) }
    }
    override open func setSelected(_ s: Bool, animated: Bool) {
        super.setSelected(s, animated: animated)
        if animated { UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.65, initialSpringVelocity: 0) { self.setNeedsLayout(); self.layoutIfNeeded() } } else { setNeedsLayout() }
    }
    override open func prepareForReuse() { super.prepareForReuse(); (isSelected, glyphText, glyphImage, selectedGlyphImage, markerTintColor, glyphTintColor) = (false, nil, nil, nil, nil, nil); balloon.transform = .identity }
    /// A balloon that is chosen is as much larger.
    static let grown: CGFloat = 2
    override open func layoutSubviews() {
        super.layoutSubviews()
        let many = (annotation as? MKClusterAnnotation)?.memberAnnotations.count
        balloon.fill = markerTintColor ?? tintColorOfMarker
        (balloon.style, balloon.env) = (ink, env)
        balloon.ink = glyphTintColor ?? .white
        balloon.word = glyphText ?? many.map { "\($0)" }
        balloon.glyph = isSelected ? selectedGlyphImage ?? glyphImage : glyphImage
        balloon.isLarge = isSelected
        balloon.bounds.size = Balloon.size
        balloon.layer.anchorPoint = CGPoint(x: 0.5, y: 1)
        balloon.layer.position = CGPoint(x: bounds.midX, y: bounds.maxY)
        balloon.transform = isSelected ? CGAffineTransform(scaleX: Self.grown, y: Self.grown) : .identity
        balloon.setNeedsDisplay()
        let title = annotation?.title ?? nil, more = annotation?.subtitle ?? nil
        name.set(titleVisibility == .hidden ? nil : title, .systemFont(ofSize: 11, weight: .semibold))
        under.set(subtitleVisibility == .visible || subtitleVisibility == .adaptive && isSelected ? more : nil, .systemFont(ofSize: 10, weight: .medium))
        name.center = CGPoint(x: bounds.midX, y: bounds.maxY + 2 + name.bounds.height / 2)
        under.center = CGPoint(x: bounds.midX, y: name.frame.maxY + under.bounds.height / 2)
    }
    private var tintColorOfMarker: UIColor { .systemRed }
    /// As SwiftUI says it: any style, with what is around the map
    var ink: (any ShapeStyle)?, env = EnvironmentValues()
    override var crown: CGPoint { isSelected ? CGPoint(x: frame.midX + calloutOffset.x, y: frame.maxY - Balloon.size.height * Self.grown + calloutOffset.y) : super.crown }
    override open var accessibilityLabel: String? { get { super.accessibilityLabel ?? [annotation?.title ?? nil, annotation?.subtitle ?? nil].compactMap { $0 }.joined(separator: ", ") } set { super.accessibilityLabel = newValue } }
}
/// The shape of a marker, with a point at its foot.
final class Balloon: UIView {
    static let size = CGSize(width: 28, height: 34)
    var fill = UIColor.systemRed, ink = UIColor.white, word: String?, glyph: UIImage?, isLarge = false, style: (any ShapeStyle)?, env = EnvironmentValues()
    override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; backgroundColor = .clear }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    /// A disc whose sides run down into a tip.
    static func outline(_ r: CGRect) -> UIBezierPath {
        let p = UIBezierPath(), c = CGPoint(x: r.midX, y: r.minY + r.width / 2), k = r.width / 2, a = CGFloat.pi * 0.32
        p.addArc(withCenter: c, radius: k, startAngle: .pi / 2 + a, endAngle: .pi / 2 - a, clockwise: true)
        p.addQuadCurve(to: CGPoint(x: r.midX + 1, y: r.maxY - 1), controlPoint: CGPoint(x: r.midX + k * 0.3, y: r.maxY - k * 0.22))
        p.addQuadCurve(to: CGPoint(x: r.midX - 1, y: r.maxY - 1), controlPoint: CGPoint(x: r.midX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: c.x - k * sin(a), y: c.y + k * cos(a)), controlPoint: CGPoint(x: r.midX - k * 0.3, y: r.maxY - k * 0.22))
        p.close()
        return p
    }
    override func draw(_ r: CGRect) {
        let c = UIGraphicsGetCurrentContext()!, disc = CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: bounds.width)
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: 1), blur: 2, color: UIColor.black.withAlphaComponent(0.25).cgColor)
        let shape = Self.outline(bounds.insetBy(dx: 1, dy: 1))
        if let style { _inks(shape.cgPath, style, nil, env, in: c) } else { fill.setFill(); shape.fill() }
        c.restoreGState()
        if let word {
            let t = NSAttributedString(string: word, attributes: [.font: UIFont.systemFont(ofSize: word.count > 2 ? 10 : 13, weight: .semibold), .foregroundColor: ink]), s = t.size()
            t.draw(at: CGPoint(x: disc.midX - s.width / 2, y: disc.midY - s.height / 2))
        } else {
            let i = glyph ?? UIImage(systemName: "mappin")!, k = min(16 / max(1, i.size.width), 16 / max(1, i.size.height), 1), s = CGSize(width: i.size.width * k, height: i.size.height * k)
            i.withTintColor(ink).draw(in: CGRect(x: disc.midX - s.width / 2, y: disc.midY - s.height / 2, width: s.width, height: s.height))
        }
    }
}
/// Small letters on the ground, with a light line around them so that they can be read on everything.
final class MapLabel: UIView {
    private var text: NSAttributedString?, halo: NSAttributedString?
    override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; backgroundColor = .clear }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    func set(_ s: String?, _ f: UIFont) {
        isHidden = s?.isEmpty != false
        guard let s, !s.isEmpty else { bounds.size = .zero; return }
        guard text?.string != s else { return }
        text = NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: UIColor.label])
        halo = NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: UIColor.systemBackground, .strokeColor: UIColor.systemBackground, .strokeWidth: 25])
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
        balloon.frame = CGRect(x: -6, y: 1, width: 28, height: 34)
        addSubview(balloon)
    }
    open var animatesDrop = false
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
    override open var accessibilityLabel: String? { get { super.accessibilityLabel ?? "My Location" } set { super.accessibilityLabel = newValue } }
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
