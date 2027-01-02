import CoreGraphics

// What else can be asked of a picture, and a view that shows many of them, one after the other.

extension UIImage {
    /// A picture never changes: its copy is itself.
    public override func copy() -> Any { self }
    // MARK: Many that run
    /// One that shows all of them in turn, over and over, in a view that shows it
    public class func animatedImage(with all: [UIImage], duration: TimeInterval) -> UIImage? {
        guard let first = all.first else { return nil }
        return first.with { ($0.frames, $0.lasts) = (all, duration > 0 ? duration : Double(all.count) / 30) }
    }
    /// Those that are called so with a number after it, from 0 or 1 on to the first that isn't there
    public class func animatedImageNamed(_ name: String, duration: TimeInterval) -> UIImage? {
        var all: [UIImage] = []
        for i in 0..<1024 { if let p = UIImage(named: "\(name)\(i)") { all.append(p) } else if i > 0 { break } }
        return animatedImage(with: all, duration: duration)
    }
    public class func animatedResizableImageNamed(_ name: String, capInsets: UIEdgeInsets, resizingMode: ResizingMode = .tile, duration: TimeInterval) -> UIImage? {
        animatedImageNamed(name, duration: duration).flatMap { animatedImage(with: $0.images!.map { $0.resizableImage(withCapInsets: capInsets, resizingMode: resizingMode) }, duration: $0.duration) }
    }
    public var images: [UIImage]? { more?.frames }
    public var duration: TimeInterval { more?.lasts ?? 0 }

    // MARK: Where it stands
    public func withAlignmentRectInsets(_ e: UIEdgeInsets) -> UIImage { with { $0.align = e } }
    public var alignmentRectInsets: UIEdgeInsets { more?.align ?? symbolName.map { Symbol($0).insets(symbolLook) } ?? .zero }
    public func withBaselineOffset(fromBottom b: CGFloat) -> UIImage { with { $0.base = b } }
    public var baselineOffsetFromBottom: CGFloat? { more?.base ?? symbolName.map { Symbol($0).baseline(symbolLook) } }
    public func imageWithoutBaseline() -> UIImage { with { $0.base = nil } }
    public var flipsForRightToLeftLayoutDirection: Bool { more?.flips ?? false }
    public func imageFlippedForRightToLeftLayoutDirection() -> UIImage { with { $0.flips = true } }
    public func withHorizontallyFlippedOrientation() -> UIImage {
        guard case .pixels(let c) = own else { return cgImage.map { UIImage(cgImage: $0, scale: scale, orientation: .upMirrored) } ?? self }
        let o: Orientation = switch imageOrientation { case .up: .upMirrored; case .upMirrored: .up; case .down: .downMirrored; case .downMirrored: .down; case .left: .leftMirrored; case .leftMirrored: .left; case .right: .rightMirrored; case .rightMirrored: .right }
        let i = UIImage(.pixels(c), points: size, scale: scale, orientation: o, mode: renderingMode)
        i.more = more
        return i
    }

    // MARK: How it was asked for
    public var configuration: Configuration? { symbolConfiguration?.withTraitCollection(traitCollection) ?? Configuration(traitCollection: traitCollection) }
    public var symbolConfiguration: SymbolConfiguration? { more?.said ?? (isSymbolImage ? .unspecified : nil) }
    /// Those it was asked for with. One that an app made knows only how sharp it is.
    public var traitCollection: UITraitCollection {
        let own = more?.traits.map { [$0] } ?? []
        guard named != nil && more?.asset == nil || symbolName != nil else { return UITraitCollection(traitsFrom: [UITraitCollection(displayScale: scale)] + own) }
        return UITraitCollection(traitsFrom: [Thread.isMainThread ? MainActor.assumeIsolated { UIScreen.main.traitCollection } : .current, .current] + own)
    }
    public var imageAsset: UIImageAsset? { more?.asset ?? UIImageAsset(self) }
    /// What an app is sure to have: it ends without it.
    public convenience init(imageLiteralResourceName n: String) { guard let i = Catalogue.of(nil).picture(n) else { fatalError("Unexpectedly found nil while unwrapping an Optional value: there is no picture \(n)") }; self.init(as: i) }
    public convenience init?(named n: String, in b: Bundle?, with c: Configuration?) { guard let i = Catalogue.of(b).picture(n, for: c?.traitCollection) else { return nil }; self.init(as: i); if let c { take(c) }; if let s = symbolName, size == .zero, !Symbol.isKnown(s) { return nil } }
    public convenience init?(systemName n: String, compatibleWith t: UITraitCollection?) { self.init(systemName: n) }
    public convenience init?(systemName n: String, variableValue v: Double, configuration c: Configuration? = nil) { self.init(systemName: n, withConfiguration: c); var m = more ?? More(); m.value = v; more = m }
    public convenience init?(named n: String, in b: Bundle? = nil, variableValue v: Double, configuration c: Configuration? = nil) { self.init(named: n, in: b, with: c); var m = more ?? More(); m.value = v; more = m }
    public var variableValue: Double? { more?.value }

    // MARK: What is said of it
    /// A symbol of the system has words for it, and an app's own has none.
    @MainActor open override var accessibilityLabel: String? { get { more?.label ?? symbolName.flatMap { $0.hasPrefix("/") ? nil : SymbolWords.low($0) } } set { var m = more ?? More(); m.label = newValue; more = m } }
    @MainActor public var accessibilityIdentifier: String? { get { more?.sign ?? symbolName.map { Symbol($0).title } ?? named?.name } set { var m = more ?? More(); m.sign = newValue; more = m } }

    // MARK: Made ready
    public func byPreparingForDisplay() async -> UIImage? { self }
    public func prepareForDisplay(completionHandler done: @escaping @Sendable (UIImage?) -> Void) { DispatchQueue.global().async { done(self.preparingForDisplay()) } }
    public func prepareThumbnail(of s: CGSize, completionHandler done: @escaping @Sendable (UIImage?) -> Void) { DispatchQueue.main.async { let i = self.preparingThumbnail(of: s); DispatchQueue.global().async { done(i) } } }
    public var isHighDynamicRange: Bool { false }
    public func imageRestrictedToStandardDynamicRange() -> UIImage { self }
    public func heicData() -> Data? { file("public.heic") }

    // MARK: As it once was
    public func stretchableImage(withLeftCapWidth l: Int, topCapHeight t: Int) -> UIImage { resizableImage(withCapInsets: UIEdgeInsets(top: CGFloat(t), left: CGFloat(l), bottom: t > 0 ? size.height - CGFloat(t) - 1 : 0, right: l > 0 ? size.width - CGFloat(l) - 1 : 0), resizingMode: .stretch) }
    public var leftCapWidth: Int { Int(capInsets.left) }
    public var topCapHeight: Int { Int(capInsets.top) }
    /// Its tiles begin where the context does, not where the room does.
    @MainActor public func drawAsPattern(in r: CGRect) { guard let c = UIGraphicsGetCurrentContext() else { return }; c.saveGState(); UIColor(patternImage: self).setFill(); c.fill(r); c.restoreGState() }

    // MARK: Those of the system
    /// White on a colour, whatever is behind it
    private static func own(_ name: String, _ c: UIColor) -> UIImage { UIImage(systemName: name, withConfiguration: SymbolConfiguration(paletteColors: [.white, c]))! }
    public class var add: UIImage { own("plus.circle.fill", .systemGreen) }
    public class var remove: UIImage { own("minus.circle.fill", .systemRed) }
    public class var actions: UIImage { own("ellipsis.circle.fill", .tintColor) }
    public class var checkmark: UIImage { own("checkmark.circle.fill", .tintColor) }
    public class var strokedCheckmark: UIImage { own("checkmark.circle.fill", .tintColor) }
}
extension UIImage: @MainActor UIAccessibilityIdentification {}
/// The pictures that are one by their name, for other looks of the phone
public nonisolated final class UIImageAsset: NSObject, @unchecked Sendable {
    public init?(coder: NSCoder) { unready("the looks of a picture out of an archive") }
    private var all: [(UITraitCollection?, UIImage)]
    init(_ i: UIImage) { all = [(nil, i)] }
    public override init() { all = [] }
    public func image(with t: UITraitCollection) -> UIImage {
        guard let one = all.last(where: { $0.0.map { t.containsTraits(in: $0) } ?? false }) ?? all.first else { return UIImage() }
        guard let own = one.0 else { return one.1.looks.map { $0[Catalogue.look(t)] } ?? one.1 }
        let i = UIImage(as: one.1)
        i.with(traits: own)
        return i
    }
    public func image(with c: UIImage.Configuration) -> UIImage { let i = image(with: c.traitCollection ?? .current); return c is UIImage.SymbolConfiguration ? i.withConfiguration(c) : i }
    public func register(_ i: UIImage, with t: UITraitCollection) { i.take(self); all.append((t, i)) }
    public func register(_ i: UIImage, with c: UIImage.Configuration) { register(i, with: c.traitCollection ?? .current) }
    public func unregister(imageWith t: UITraitCollection) { MainActor.assumeIsolated { all.removeAll { $0.0.map { t.containsTraits(in: $0) && $0.containsTraits(in: t) } ?? false } } }
    public func unregisterImage(with c: UIImage.Configuration) { c.traitCollection.map { unregister(imageWith: $0) } }
}
