@_exported import CoreGraphics

public func CACurrentMediaTime() -> CFTimeInterval { ProcessInfo.processInfo.systemUptime }

public struct CATransform3D: Equatable, Sendable {
    public var m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44: CGFloat
    public init() { (m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
    public init(_ t: CGAffineTransform) { (m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44) = (t.a, t.b, 0, 0, t.c, t.d, 0, 0, 0, 0, 1, 0, t.tx, t.ty, 0, 1) }
    public var flat: CGAffineTransform { CGAffineTransform(a: m11, b: m12, c: m21, d: m22, tx: m41, ty: m42) }
}
public let CATransform3DIdentity = CATransform3D(.identity)
public func CATransform3DMakeTranslation(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { var t = CATransform3D(CGAffineTransform(translationX: x, y: y)); t.m43 = z; return t }
public func CATransform3DMakeScale(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { var t = CATransform3D(CGAffineTransform(scaleX: x, y: y)); t.m33 = z; return t }
public func CATransform3DMakeAffineTransform(_ t: CGAffineTransform) -> CATransform3D { CATransform3D(t) }
public func CATransform3DGetAffineTransform(_ t: CATransform3D) -> CGAffineTransform { t.flat }
public func CATransform3DIsIdentity(_ t: CATransform3D) -> Bool { t == CATransform3DIdentity }

public struct CALayerContentsGravity: Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let center = Self(rawValue: "center"), top = Self(rawValue: "top"), bottom = Self(rawValue: "bottom"), left = Self(rawValue: "left"), right = Self(rawValue: "right")
    public static let topLeft = Self(rawValue: "topLeft"), topRight = Self(rawValue: "topRight"), bottomLeft = Self(rawValue: "bottomLeft"), bottomRight = Self(rawValue: "bottomRight")
    public static let resize = Self(rawValue: "resize"), resizeAspect = Self(rawValue: "resizeAspect"), resizeAspectFill = Self(rawValue: "resizeAspectFill")
}
public struct CALayerCornerCurve: Hashable, Sendable { public let rawValue: String; public static let circular = Self(rawValue: "circular"), continuous = Self(rawValue: "continuous") }
public struct CALayerContentsFormat: Hashable, Sendable { public let rawValue: String; public static let RGBA8Uint = Self(rawValue: "RGBA8"), RGBA16Float = Self(rawValue: "RGBAh"), automatic = Self(rawValue: "Automatic") }
public struct CALayerContentsFilter: Hashable, Sendable { public let rawValue: String; public static let nearest = Self(rawValue: "nearest"), linear = Self(rawValue: "linear"), trilinear = Self(rawValue: "trilinear") }
public struct CACornerMask: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let layerMinXMinYCorner = Self(rawValue: 1), layerMaxXMinYCorner = Self(rawValue: 2), layerMinXMaxYCorner = Self(rawValue: 4), layerMaxXMaxYCorner = Self(rawValue: 8)
}

public protocol CAAction {
    func run(forKey event: String, object: Any, arguments: [AnyHashable: Any]?)
}
extension NSNull: CAAction { public func run(forKey event: String, object: Any, arguments: [AnyHashable: Any]?) {} }

@MainActor @preconcurrency public protocol CALayerDelegate: AnyObject {
    func display(_ layer: CALayer)
    func draw(_ layer: CALayer, in ctx: CGContext)
    func layoutSublayers(of layer: CALayer)
    func action(for layer: CALayer, forKey event: String) -> (any CAAction)?
    /// What a view of UIKit's own shows, straight into the list.
    func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat)
}
extension CALayerDelegate {
    public func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {}
    public func display(_ layer: CALayer) {}
    public func draw(_ layer: CALayer, in ctx: CGContext) {}
    public func layoutSublayers(of layer: CALayer) {}
    public func action(for layer: CALayer, forKey event: String) -> (any CAAction)? { nil }
}

/// The turn in which what is on the screen is laid out: after what asked for it, and 120 times a second at most. UIKit says what
/// `pass` is once a window shows. It lays out; pixels are only made for who asks for them.
@_spi(Modules) public enum Frame {
    nonisolated(unsafe) public static var pass: (@MainActor () -> Void)?
    nonisolated(unsafe) private static var asked = false, last = 0.0
    public static func ask() {
        guard pass != nil, Thread.isMainThread, !asked else { return }
        asked = true
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, last + 1 / 120 - CACurrentMediaTime())) { now() }
    }
    static func now() {
        guard let pass, Thread.isMainThread else { return }
        (asked, last) = (false, CACurrentMediaTime())
        MainActor.assumeIsolated { pass() }
    }
}

@MainActor @preconcurrency open class CALayer: NSObject, KeyValueObserving, NamedValues, NamedPaths, @unchecked Sendable {
    public let watchers = KeyWatchers()
    public required override init() { super.init() }
    public init(layer: Any) {
        super.init()
        guard let from = layer as? CALayer else { return }
        (bounds, position, anchorPoint, transform, opacity, isHidden) = (from.bounds, from.position, from.anchorPoint, from.transform, from.opacity, from.isHidden)
        (backgroundColor, cornerRadius, contents, contentsScale, zPosition) = (from.backgroundColor, from.cornerRadius, from.contents, from.contentsScale, from.zPosition)
    }
    public required init?(coder: NSCoder) { unready("CALayer(coder:)") }

    // MARK: Place
    open var bounds = CGRect.zero {
        didSet {
            guard bounds != oldValue else { return }
            changed(\CALayer.bounds, from: oldValue, to: bounds)
            if bounds.size != oldValue.size { setNeedsLayout(); if needsDisplayOnBoundsChange { setNeedsDisplay() } }
        }
    }
    open var position = CGPoint.zero { didSet { if position != oldValue { changed(\CALayer.position, from: oldValue, to: position) } } }
    open var zPosition: CGFloat = 0, anchorPoint = CGPoint(x: 0.5, y: 0.5), transform = CATransform3DIdentity, sublayerTransform = CATransform3DIdentity
    open func affineTransform() -> CGAffineTransform { transform.flat }
    open func setAffineTransform(_ t: CGAffineTransform) { transform = CATransform3D(t) }
    /// From this layer's own space to its superlayer's.
    public var toSuper: CGAffineTransform {
        CGAffineTransform(translationX: -bounds.minX - anchorPoint.x * bounds.width, y: -bounds.minY - anchorPoint.y * bounds.height).concatenating(transform.flat).concatenating(CGAffineTransform(translationX: position.x, y: position.y))
    }
    open var frame: CGRect {
        get { bounds.applying(toSuper) }
        set {
            let old = frame
            if transform.flat.isIdentity { bounds.size = newValue.size } else { bounds.size = CGRect(origin: .zero, size: newValue.size).applying(CGAffineTransform(a: transform.m11, b: transform.m12, c: transform.m21, d: transform.m22, tx: 0, ty: 0).inverted()).size }
            position = CGPoint(x: newValue.minX + anchorPoint.x * newValue.width, y: newValue.minY + anchorPoint.y * newValue.height)
            changed(\CALayer.frame, from: old, to: newValue)
        }
    }
    private var toRoot: CGAffineTransform { sequence(first: self) { $0.superlayer }.reduce(.identity) { $0.concatenating($1.toSuper) } }
    open func convert(_ p: CGPoint, from other: CALayer?) -> CGPoint { p.applying((other?.toRoot ?? .identity).concatenating(toRoot.inverted())) }
    open func convert(_ p: CGPoint, to other: CALayer?) -> CGPoint { p.applying(toRoot.concatenating((other?.toRoot ?? .identity).inverted())) }
    open func convert(_ r: CGRect, from other: CALayer?) -> CGRect { r.applying((other?.toRoot ?? .identity).concatenating(toRoot.inverted())) }
    open func convert(_ r: CGRect, to other: CALayer?) -> CGRect { r.applying(toRoot.concatenating((other?.toRoot ?? .identity).inverted())) }
    open func contains(_ p: CGPoint) -> Bool { bounds.contains(p) }
    open func hitTest(_ p: CGPoint) -> CALayer? {
        guard !isHidden else { return nil }
        let own = superlayer.map { convert(p, from: $0) } ?? p
        return sublayers?.sorted { $0.zPosition < $1.zPosition }.reversed().lazy.compactMap { $0.hitTest(own) }.first ?? (contains(own) ? self : nil)
    }

    // MARK: The tree
    public private(set) weak var superlayer: CALayer?
    open var sublayers: [CALayer]? {
        didSet {
            for one in oldValue ?? [] where one.superlayer === self && !(sublayers ?? []).contains(one) { one.superlayer = nil }
            for one in sublayers ?? [] { one.superlayer = self }
            setNeedsLayout()
        }
    }
    open func addSublayer(_ layer: CALayer) { layer.removeFromSuperlayer(); sublayers = (sublayers ?? []) + [layer] }
    open func insertSublayer(_ layer: CALayer, at: UInt32) { layer.removeFromSuperlayer(); var all = sublayers ?? []; all.insert(layer, at: min(Int(at), all.count)); sublayers = all }
    open func insertSublayer(_ layer: CALayer, below other: CALayer?) { layer.removeFromSuperlayer(); insertSublayer(layer, at: UInt32(sublayers?.firstIndex { $0 === other } ?? 0)) }
    open func insertSublayer(_ layer: CALayer, above other: CALayer?) { layer.removeFromSuperlayer(); insertSublayer(layer, at: UInt32((sublayers?.firstIndex { $0 === other }).map { $0 + 1 } ?? sublayers?.count ?? 0)) }
    open func replaceSublayer(_ old: CALayer, with new: CALayer) { guard let at = sublayers?.firstIndex(of: old) else { return }; new.removeFromSuperlayer(); sublayers?[at] = new }
    open func removeFromSuperlayer() {
        guard let superlayer else { return }
        superlayer.sublayers?.removeAll { $0 === self }
        if superlayer.sublayers?.isEmpty == true { superlayer.sublayers = nil }
        self.superlayer = nil
    }

    // MARK: Look
    open var opacity: Float = 1, isHidden = false, masksToBounds = false, isDoubleSided = true, isGeometryFlipped = false, isOpaque = false, allowsGroupOpacity = true, allowsEdgeAntialiasing = false
    /// A radius of its own for each corner, from the top left clockwise, for the system's own plates.
    @_spi(Modules) public var corners: [CGFloat]?
    open var backgroundColor: CGColor?, cornerRadius: CGFloat = 0, cornerCurve = CALayerCornerCurve.circular, borderWidth: CGFloat = 0, borderColor: CGColor? = .black
    open var maskedCorners: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
    open var shadowColor: CGColor? = .black, shadowOpacity: Float = 0, shadowOffset = CGSize(width: 0, height: -3), shadowRadius: CGFloat = 3, shadowPath: CGPath?
    open var mask: CALayer?, compositingFilter: Any?, filters: [Any]?, name: String?, style: [AnyHashable: Any]?
    open var contents: Any?, contentsScale: CGFloat = 1, contentsRect = CGRect(x: 0, y: 0, width: 1, height: 1), contentsCenter = CGRect(x: 0, y: 0, width: 1, height: 1), contentsGravity = CALayerContentsGravity.resize
    open var contentsFormat = CALayerContentsFormat.automatic, magnificationFilter = CALayerContentsFilter.linear, minificationFilter = CALayerContentsFilter.linear
    open var shouldRasterize = false, rasterizationScale: CGFloat = 1, drawsAsynchronously = false, needsDisplayOnBoundsChange = false, wantsExtendedDynamicRangeContent = false
    open weak var delegate: (any CALayerDelegate)?

    open func setNeedsDisplay() { display_ = true }
    open func setNeedsDisplay(_ r: CGRect) { display_ = true }
    private var display_ = true, layout_ = false
    open func needsDisplay() -> Bool { display_ }
    open func displayIfNeeded() { if display_ { display_ = false; display() } }
    /// Its delegate may give it a picture; if not, it is asked to draw one, which is kept as the marks that were made.
    open func display() {
        MainActor.assumeIsolated { delegate?.display(self) }
        drawn = nil
        guard contents == nil, !bounds.isEmpty else { return }
        let ctx = CGContext(marksIn: CGSize(width: bounds.width * contentsScale, height: bounds.height * contentsScale))
        ctx.scaleBy(x: contentsScale, y: contentsScale)
        ctx.base = ctx.ctm
        ctx.translateBy(x: -bounds.minX, y: -bounds.minY)
        draw(in: ctx)
        guard ctx.hasMarks else { return }
        let list = DisplayList()
        ctx.write(into: list)
        drawn = (list, bounds, contentsScale)
    }
    private var drawn: (list: DisplayList, room: CGRect, scale: CGFloat)?
    open func draw(in ctx: CGContext) { MainActor.assumeIsolated { delegate?.draw(self, in: ctx) } }
    /// Draws it with all it holds, in its own space.
    open func render(in ctx: CGContext) { layoutIfNeeded(); let list = DisplayList(); writeOwn(into: list, scale: max(1, abs(ctx.ctm.a))); ctx.add(.list(list)) }
    /// Its superlayer writes it among other things, in their order, and not after them. How opaque it is has then been seen to.
    public final var isWrittenAbove = false
    /// What the layer itself shows, between its background and those in it. A kind of layer with a look of its own says it here.
    open func paint(into list: DisplayList, scale: CGFloat) {
        paintContents(into: list)
        if let drawn {
            list.save()
            list.clip(.rect(bounds))
            // What was drawn for another size stretches until it is drawn anew.
            if drawn.room == bounds, drawn.scale >= scale || drawn.scale == 0 { list.transform(CGAffineTransform(a: 1 / drawn.scale, b: 0, c: 0, d: 1 / drawn.scale, tx: bounds.minX, ty: bounds.minY)); list.append(drawn.list) }
            else { list.image(drawn.list.image(width: max(1, Int((drawn.room.width * drawn.scale).rounded(.up))), height: max(1, Int((drawn.room.height * drawn.scale).rounded(.up))), scale: 1), to: CALayer.place(drawn.room.size, in: bounds, contentsGravity)) }
            list.restore()
        }
        MainActor.assumeIsolated { delegate?.paint(self, into: list, scale: scale) }
    }

    open func setNeedsLayout() { layout_ = true; Frame.ask() }
    open func needsLayout() -> Bool { layout_ }
    open func layoutIfNeeded() {
        if let superlayer, superlayer.layout_ { return superlayer.layoutIfNeeded() }
        layoutDown()
    }
    private func layoutDown() {
        var tries = 0
        while layout_, tries < 100 { layout_ = false; tries += 1; layoutSublayers() }
        for one in sublayers ?? [] { one.layoutDown() }
    }
    open func layoutSublayers() { MainActor.assumeIsolated { delegate?.layoutSublayers(of: self) } }
    open func preferredFrameSize() -> CGSize { bounds.size }

    // MARK: Movement: kept, and not played yet
    private var animations: [(key: String, animation: CAAnimation)] = []
    open var actions: [String: any CAAction]?
    open var speed: Float = 1, timeOffset: CFTimeInterval = 0, beginTime: CFTimeInterval = 0, duration: CFTimeInterval = 0, repeatCount: Float = 0, autoreverses = false, fillMode = CAMediaTimingFillMode.removed
    open func add(_ animation: CAAnimation, forKey key: String?) {
        animations.removeAll { $0.key == key }
        let own = animation.copied()
        if own.duration == 0 { own.duration = CATransaction.animationDuration() }
        if own.beginTime == 0 { own.beginTime = CACurrentMediaTime() }
        animations.append((key ?? UUID().uuidString, own))
        own.delegate?.animationDidStart(own)
    }
    open func removeAnimation(forKey key: String) { animations.removeAll { $0.key == key } }
    open func removeAllAnimations() { animations = [] }
    open func animation(forKey key: String) -> CAAnimation? { animations.first { $0.key == key }?.animation }
    open func animationKeys() -> [String]? { animations.isEmpty ? nil : animations.map(\.key) }
    open func action(forKey event: String) -> (any CAAction)? { MainActor.assumeIsolated { delegate?.action(for: self, forKey: event) } ?? actions?[event] ?? Self.defaultAction(forKey: event) }
    open class func defaultAction(forKey event: String) -> (any CAAction)? { nil }
    open class func needsDisplay(forKey key: String) -> Bool { false }
    open class func defaultValue(forKey key: String) -> Any? { nil }
    /// The layer as it shows now: itself, while nothing moves it.
    open func presentation() -> Self? { if !animations.isEmpty { unready("a layer in the middle of an animation") as Void }; return self }
    open func model() -> Self { self }
    open func convertTime(_ t: CFTimeInterval, from: CALayer?) -> CFTimeInterval { t }
    open func convertTime(_ t: CFTimeInterval, to: CALayer?) -> CFTimeInterval { t }

    public func namedPath(_ path: String) -> Any? { path.contains(".") ? namedValue(path) : nil }
    open func namedValue(_ key: String) -> Any? {
        switch key {
        case "opacity": opacity
        case "transform": transform
        case "transform.translation.x": transform.m41
        case "transform.translation.y": transform.m42
        case "transform.scale", "transform.scale.x": hypot(transform.m11, transform.m12)
        case "transform.rotation", "transform.rotation.z": atan2(transform.m12, transform.m11)
        case "position": position
        case "position.x": position.x
        case "position.y": position.y
        case "bounds": bounds
        case "contentsRect": contentsRect
        case "hidden": isHidden
        case "sublayers": sublayers
        default: unready("\(type(of: self)) value(forKey: \"\(key)\")")
        }
    }
}
