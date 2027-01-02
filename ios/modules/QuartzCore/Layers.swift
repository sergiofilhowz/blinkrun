@_exported import CoreGraphics
@_exported import CoreVideo

public func CACurrentMediaTime() -> CFTimeInterval { ProcessInfo.processInfo.systemUptime }

/// Who is asked whether two are the same is `CATransform3DEqualToTransform`: of itself it has no `==`, and an app may give it one.
@_foreign public struct CATransform3D: Sendable {
    static func == (a: Self, b: Self) -> Bool { CATransform3DEqualToTransform(a, b) }
    static func != (a: Self, b: Self) -> Bool { !CATransform3DEqualToTransform(a, b) }
    public var m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44: CGFloat
    public init() { (m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
    public init(m11: CGFloat, m12: CGFloat, m13: CGFloat, m14: CGFloat, m21: CGFloat, m22: CGFloat, m23: CGFloat, m24: CGFloat, m31: CGFloat, m32: CGFloat, m33: CGFloat, m34: CGFloat, m41: CGFloat, m42: CGFloat, m43: CGFloat, m44: CGFloat) {
        self.m11 = m11; self.m12 = m12; self.m13 = m13; self.m14 = m14
        self.m21 = m21; self.m22 = m22; self.m23 = m23; self.m24 = m24
        self.m31 = m31; self.m32 = m32; self.m33 = m33; self.m34 = m34
        self.m41 = m41; self.m42 = m42; self.m43 = m43; self.m44 = m44
    }
    public init(_ t: CGAffineTransform) { (m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44) = (t.a, t.b, 0, 0, t.c, t.d, 0, 0, 0, 0, 1, 0, t.tx, t.ty, 0, 1) }
    public var flat: CGAffineTransform { CGAffineTransform(a: m11, b: m12, c: m21, d: m22, tx: m41, ty: m42) }
}
public let CATransform3DIdentity = CATransform3D(.identity)
public func CATransform3DMakeTranslation(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { var t = CATransform3D(CGAffineTransform(translationX: x, y: y)); t.m43 = z; return t }
public func CATransform3DMakeScale(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { var t = CATransform3D(CGAffineTransform(scaleX: x, y: y)); t.m33 = z; return t }
public func CATransform3DMakeAffineTransform(_ t: CGAffineTransform) -> CATransform3D { CATransform3D(t) }
public func CATransform3DGetAffineTransform(_ t: CATransform3D) -> CGAffineTransform { t.flat }
public func CATransform3DIsIdentity(_ t: CATransform3D) -> Bool { t == CATransform3DIdentity }
extension CATransform3D: _Structure {}
extension NSValue {
    public convenience init(caTransform3D t: CATransform3D) { self.init(holding: t) }
    public var caTransform3DValue: CATransform3D { held as? CATransform3D ?? CATransform3DIdentity }
}

@_foreign public struct CALayerContentsGravity: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let center = Self(rawValue: "center"), top = Self(rawValue: "top"), bottom = Self(rawValue: "bottom"), left = Self(rawValue: "left"), right = Self(rawValue: "right")
    public static let topLeft = Self(rawValue: "topLeft"), topRight = Self(rawValue: "topRight"), bottomLeft = Self(rawValue: "bottomLeft"), bottomRight = Self(rawValue: "bottomRight")
    public static let resize = Self(rawValue: "resize"), resizeAspect = Self(rawValue: "resizeAspect"), resizeAspectFill = Self(rawValue: "resizeAspectFill")
}
@_foreign public struct CALayerCornerCurve: NamedText, Hashable, Sendable { public let rawValue: String; public static let circular = Self(rawValue: "circular"), continuous = Self(rawValue: "continuous") }
@_foreign public struct CALayerContentsFormat: NamedText, Hashable, Sendable { public let rawValue: String; public static let RGBA8Uint = Self(rawValue: "RGBA8"), RGBA16Float = Self(rawValue: "RGBAh"), gray8Uint = Self(rawValue: "Gray8"), automatic = Self(rawValue: "Automatic") }
@_foreign public struct CALayerContentsFilter: NamedText, Hashable, Sendable { public let rawValue: String; public static let nearest = Self(rawValue: "nearest"), linear = Self(rawValue: "linear"), trilinear = Self(rawValue: "trilinear") }
@_foreign public struct CACornerMask: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let layerMinXMinYCorner = Self(rawValue: 1), layerMaxXMinYCorner = Self(rawValue: 2), layerMinXMaxYCorner = Self(rawValue: 4), layerMaxXMaxYCorner = Self(rawValue: 8)
}
@_foreign public struct CAEdgeAntialiasingMask: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let layerLeftEdge = Self(rawValue: 1), layerRightEdge = Self(rawValue: 2), layerBottomEdge = Self(rawValue: 4), layerTopEdge = Self(rawValue: 8)
}

public protocol CAAction {
    func run(forKey event: String, object: Any, arguments: [AnyHashable: Any]?)
}
extension NSNull: CAAction { public func run(forKey event: String, object: Any, arguments: [AnyHashable: Any]?) {} }

@MainActor @preconcurrency public protocol CALayerDelegate: AnyObject {
    func display(_ layer: CALayer)
    func draw(_ layer: CALayer, in ctx: CGContext)
    func layerWillDraw(_ layer: CALayer)
    func layoutSublayers(of layer: CALayer)
    func action(for layer: CALayer, forKey event: String) -> (any CAAction)?
    /// What a view of UIKit's own shows, straight into the list.
    func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat)
    /// The same over all that the layer holds, for one that `paintsOver`.
    func paintOver(_ layer: CALayer, into list: DisplayList, scale: CGFloat)
    /// It is this layer's turn, which has nothing to lay out, but asked for it.
    func turns(_ layer: CALayer)
}
extension CALayerDelegate {
    public func turns(_ layer: CALayer) {}
    public func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {}
    public func paintOver(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {}
    public func display(_ layer: CALayer) {}
    public func draw(_ layer: CALayer, in ctx: CGContext) {}
    public func layerWillDraw(_ layer: CALayer) {}
    public func layoutSublayers(of layer: CALayer) {}
    public func action(for layer: CALayer, forKey event: String) -> (any CAAction)? { nil }
}

/// The turn in which what is on the screen is laid out: after what asked for it, and 120 times a second at most. UIKit says what
/// `pass` is once a window shows. It lays out; pixels are only made for who asks for them.
@_spi(Modules) public enum Frame {
    /// Something goes on by itself for as long as it is there, as a game does, and nobody waits for that to end.
    nonisolated(unsafe) public static var plays = false
    nonisolated(unsafe) public static var pass: (@MainActor () -> Void)?
    nonisolated(unsafe) private static var asked = false, last = 0.0
    nonisolated(unsafe) static var isPassing = false, laysOut = false
    nonisolated(unsafe) static var fresh: [(CALayer, CAAnimation)] = []
    /// Those of which something moves that they draw themselves
    nonisolated(unsafe) static var moving: [CALayer] = []
    /// Those on a screen that are to be drawn
    nonisolated(unsafe) static var due: [CALayer] = []
    /// Those that are on a screen for the first time: what is set while they are laid out and drawn is just so, and not moved to.
    nonisolated(unsafe) static var new: [CALayer] = []
    /// What is asked for in a turn of the loop is laid out at the end of that turn, before the main queue has what was put into it meanwhile: measured.
    /// What a layout asks for itself waits for the next picture.
    public static func ask() {
        guard pass != nil, Thread.isMainThread else { return }
        // Whoever asks after that layout, before the next picture, doesn't wait for it with what the layout asked for.
        if !isPassing { soon = true }
        guard !asked else { return }
        (asked, soon) = (true, !isPassing)
        let mine = turns
        Frame.after(max(0, last + 1 / 120 - CACurrentMediaTime())) { if asked, turns == mine { now() } }
        guard ends == nil else { return }
        ends = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue | CFRunLoopActivity.exit.rawValue, true, 2_000_000) { _, _ in if asked, soon { now() } }
        CFRunLoopAddObserver(CFRunLoopGetMain(), ends, .commonModes)
    }
    nonisolated(unsafe) private static var soon = false, turns = 0, ends: CFRunLoopObserver?, firsts: [() -> Void] = []
    /// Who wants to hear of each layout, by what they are
    nonisolated(unsafe) public static var each: [ObjectIdentifier: () -> Void] = [:]
    /// At the beginning of the next layout
    public static func first(_ f: @escaping () -> Void) { guard pass != nil else { return after(0, f) }; firsts.append(f); ask() }
    static func now(hears: Bool = true) {
        guard let pass, Thread.isMainThread else { return }
        guard !isPassing else { return }
        CATransaction.turns()
        (asked, last, isPassing, turns) = (false, CACurrentMediaTime(), true, turns + 1)
        let begins = firsts
        firsts = []
        for f in begins { f() }
        for f in each.values { f() }
        laysOut = true
        atOnce { MainActor.assumeIsolated { pass() } }
        laysOut = false
        // All is laid out before the first is drawn. Who draws may set others going, or ask for a layout, as Lottie's does.
        let all = due
        due = []
        // What was set going since the last picture goes from this one on, all at once, and what is set going while it is drawn goes with it.
        let t = Frame.time
        func go() { for (layer, a) in fresh { a.beginTime = layer.clock(t) }; fresh = [] }
        go()
        for one in all where one.isOut { one.displayIfNeeded() }
        let some = moving
        moving = []
        for one in some { one.redrawMoving() }
        for one in new { one.comes() }
        for one in all { one.sees() }
        new = []
        go()
        (changed, swapped, held) = ([], [], [])
        for one in older { one.past = nil }
        older = []
        isPassing = false
        settle(hears: hears)
        let then = rest
        rest = []
        for f in then { f() }
    }
    /// What was set going since the last picture, and the layers in which something moves
    nonisolated(unsafe) private static var begun: [(layer: CALayer, all: [CAAnimation])] = [], gone: [CAAnimation] = [], movers: [CALayer] = []
    private static func waits() { if begun.isEmpty, gone.isEmpty { if pass != nil { ask() } else { after(0) { settle() } } } }
    static func begins(_ a: CAAnimation, in l: CALayer) {
        waits()
        if let i = begun.lastIndex(where: { $0.layer === l }) { begun[i].all.append(a) } else { begun.append((l, [a])) }
        if !l.isMover { l.isMover = true; movers.append(l) }
    }
    /// It was taken out. That is told with the picture, too.
    static func ends(_ a: CAAnimation) { waits(); gone.append(a) }
    nonisolated(unsafe) private static var turn = 0, finished: [CAAnimation] = []
    /// Those that come to their end at the same time are told of it as they were of their beginning: measured.
    fileprivate static func finishes(_ a: CAAnimation) {
        finished.append(a)
        // Each has a timer of its own, and those of one time go off a few millionths of a second apart.
        if finished.count == 1 { after(0.001) { let all = finished.sorted { $0.turn < $1.turn }; finished = []; for a in all { a.stops(true) } } }
    }
    /// The layers of which something is another than in the last picture
    nonisolated(unsafe) fileprivate static var older: [CALayer] = []
    /// With the picture what was set going is said to have begun, the last layer first and of a layer the last one first, and what moves in nothing that a screen shows is over: measured.
    private static func settle(hears: Bool = true) {
        let (said, out, all) = (begun, gone, movers)
        (begun, gone, movers) = ([], [], [])
        for (_, all) in said { for a in all { a.isNew = false } }
        let tells = {
            for a in out { a.leaves() }
            for (layer, all) in said.reversed() { for a in all.reversed() { layer.starts(a) } }
            for a in out { a.stops(false) }
        }
        for (_, all) in said.reversed() { for a in all.reversed() { turn += 1; a.turn = turn } }
        if hears { tells() } else if !said.isEmpty || !out.isEmpty { after(0, tells) }
        movers = all.filter { $0.goesOn() } + movers
    }
    /// What changed since the last picture, each as what brings back how it was and gives what brings the new one again; whose sublayers
    /// did; and the views of those that went, for what they showed.
    nonisolated(unsafe) static var changed: [() -> () -> Void] = [], swapped: Set<ObjectIdentifier> = [], held: [AnyObject] = []
    /// A transition goes from what was seen last, also if it is added after what it is to show.
    static func asSeen(_ body: () -> Void) {
        CALayer.quietly {
            let was = CALayer.isBack
            CALayer.isBack = true
            let again = changed.reversed().map { $0() }
            body()
            for f in again.reversed() { f() }
            CALayer.isBack = was
        }
    }
    nonisolated(unsafe) private static var rest: [() -> Void] = []
    /// Once what is asked for by now is laid out; `later`: and once the main queue has had its turn after that.
    public static func over(later: Bool = false, _ f: @escaping () -> Void) {
        guard pass != nil else { return after(0, f) }
        rest.append(later ? { nonisolated(unsafe) let f = f; DispatchQueue.main.async { f() } } : f)
        ask()
    }
    /// Nobody waits for a layout.
    public static var isIdle: Bool { !asked && !isPassing && firsts.isEmpty && rest.isEmpty }
    /// At the end of the layout that is going on, or of the next one: it asks for none.
    public static func end(_ f: @escaping () -> Void) { rest.append(f) }
    /// Once some time is over. The run loop says so, and not the main queue: who turns the loop from within that queue, as a test does
    /// that waits, still sees things move.
    public static func after(_ seconds: Double, _ body: @escaping () -> Void) {
        RunLoop.main.add(Timer(timeInterval: max(0, seconds), repeats: false) { _ in body() }, forMode: .common)
    }
}

@MainActor @preconcurrency open class CALayer: NSObject, @unchecked Sendable {
    /// Left out of the picture for a while, whatever the app says of it.
    @_spi(Modules) public var away = false { didSet { if away != oldValue { superlayer?.setNeedsDisplay() } } }
    public override init() { super.init() }
    public init(layer: Any) {
        super.init()
        guard let from = layer as? CALayer else { return }
        take(from: from)
        // Those that were given by name only the picture of it has that is made for the screen.
        own = [:]
    }
    public required init?(coder: NSCoder) { super.init(); take(from: coder) }

    // MARK: Place
    open var bounds = CGRect.zero {
        didSet {
            guard bounds != oldValue, !Self.isQuiet else { return }
            turned("bounds", oldValue)
            if bounds.size != oldValue.size { setNeedsLayout(); if needsDisplayOnBoundsChange { setNeedsDisplay() } }
        }
    }
    open var position = CGPoint.zero { didSet { if position != oldValue, !Self.isQuiet { turned("position", oldValue) } } }
    open var zPosition: CGFloat = 0 { didSet { if zPosition != oldValue { turned("zPosition", oldValue) } } }
    open var anchorPoint = CGPoint(x: 0.5, y: 0.5) { didSet { if anchorPoint != oldValue { turned("anchorPoint", oldValue) } } }
    open var anchorPointZ: CGFloat = 0 { didSet { if anchorPointZ != oldValue { turned("anchorPointZ", oldValue) } } }
    open var transform = CATransform3DIdentity { didSet { if transform != oldValue { turned("transform", oldValue) } } }
    open var sublayerTransform = CATransform3DIdentity { didSet { if sublayerTransform != oldValue { turned("sublayerTransform", oldValue) } } }
    open func affineTransform() -> CGAffineTransform { transform.flat }
    open func setAffineTransform(_ t: CGAffineTransform) { transform = CATransform3D(t) }
    /// What is in it is counted from its right edge, as a collection has it where one reads from there. Its own space is turned over,
    /// and what is in it is turned back, so that each thing there looks as ever.
    @_spi(Modules) public final var isMirrored = false { didSet { if isMirrored != oldValue { Self.mirrors = true; setNeedsDisplay() } } }
    nonisolated(unsafe) private static var mirrors = false
    final var turnsOver: Bool { Self.mirrors && isMirrored != (superlayer?.isMirrored ?? false) }
    /// From this layer's own space to its superlayer's.
    public var toSuper: CGAffineTransform {
        let t = turnsOver ? CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 2 * bounds.midX, ty: 0).concatenating(asItLies) : asItLies
        return isGeometryFlipped ? over.concatenating(t) : t
    }
    private var asItLies: CGAffineTransform {
        CGAffineTransform(translationX: -bounds.minX - anchorPoint.x * bounds.width, y: -bounds.minY - anchorPoint.y * bounds.height).concatenating(transform.flat).concatenating(CGAffineTransform(translationX: position.x, y: position.y))
    }
    open var frame: CGRect {
        get {
            guard transform.flat.isIdentity else { return bounds.applying(toSuper) }
            return CGRect(x: position.x - anchorPoint.x * bounds.width, y: position.y - anchorPoint.y * bounds.height, width: bounds.width, height: bounds.height)
        }
        set {
            let old = frame
            lies(at: newValue)
            changed(\CALayer.frame, from: old, to: newValue)
        }
    }
    /// The same without telling who watches its frame, as a view does it.
    @_spi(Modules) public final func lies(at newValue: CGRect) {
        // What moves it from its place is in its frame already.
        position = CGPoint(x: newValue.minX + anchorPoint.x * newValue.width - transform.m41, y: newValue.minY + anchorPoint.y * newValue.height - transform.m42)
        if transform.flat.isIdentity { bounds.size = newValue.size } else { bounds.size = CGRect(origin: .zero, size: newValue.size).applying(CGAffineTransform(a: transform.m11, b: transform.m12, c: transform.m21, d: transform.m22, tx: 0, ty: 0).inverted()).size }
    }
    /// Who watches what moves hears of it where it is another one, and of its frame when that is set.
    open override class func automaticallyNotifiesObservers(forKey key: String) -> Bool { false }
    private var toRoot: CGAffineTransform { sequence(first: self) { $0.superlayer }.reduce(.identity) { $0.concatenating($1.toSuper) } }
    open func convert(_ p: CGPoint, from other: CALayer?) -> CGPoint { p.applying((other?.toRoot ?? .identity).concatenating(toRoot.inverted())) }
    open func convert(_ p: CGPoint, to other: CALayer?) -> CGPoint { p.applying(toRoot.concatenating((other?.toRoot ?? .identity).inverted())) }
    open func convert(_ r: CGRect, from other: CALayer?) -> CGRect { r.applying((other?.toRoot ?? .identity).concatenating(toRoot.inverted())) }
    open func convert(_ r: CGRect, to other: CALayer?) -> CGRect { r.applying(toRoot.concatenating((other?.toRoot ?? .identity).inverted())) }
    open func contains(_ p: CGPoint) -> Bool { bounds.contains(p) }
    open func hitTest(_ p: CGPoint) -> CALayer? {
        guard !isHidden else { return nil }
        let own = p.applying(toSuper.inverted())
        return sublayers?.sorted { $0.zPosition < $1.zPosition }.reversed().lazy.compactMap { $0.hitTest(own) }.first ?? (contains(own) ? self : nil)
    }

    // MARK: The tree
    public private(set) var superlayer: CALayer? {
        get {
            if let above { return above }
            if shownAbove == nil, let over = origin?.superlayer { shownAbove = over.presentation() }
            return shownAbove
        }
        set { above = newValue }
    }
    private weak var above: CALayer?
    /// Of one that is as another is shown: that one, and what is above it, as that is shown.
    private var origin: CALayer?, shownAbove: CALayer?
    open var sublayers: [CALayer]? {
        get {
            if let origin, kids == nil, let all = origin.sublayers { Self.quietly { kids = all.map { isOfPast ? $0.asPast() : $0.asShown() } } }
            return kids
        }
        set { kids = newValue }
    }
    private var kids: [CALayer]? {
        didSet {
            let tells = tells
            for one in oldValue ?? [] where one.superlayer === self && !(kids ?? []).contains(one) { one.superlayer = nil; if tells, let d = one.delegate { Frame.held.append(d) } }
            for one in kids ?? [] { one.superlayer = self }
            if tells, Frame.swapped.insert(ObjectIdentifier(self)).inserted { let old = oldValue; Frame.changed.append { [self] in let new = sublayers; sublayers = old; return { self.sublayers = new } } }
            if !Self.isQuiet, !isSorting { setNeedsLayout() }
        }
    }
    /// Those in it are the same, in another order: that asks for no layout, or who brings one of them to the front in each would never be done.
    private var isSorting = false
    private func put(_ layer: CALayer, _ at: ([CALayer]) -> Int) {
        let isMine = layer.superlayer === self && mask !== layer
        if !isMine { layer.removeFromSuperlayer() }
        var all = sublayers ?? []
        if isMine { all.removeAll { $0 === layer } }
        all.insert(layer, at: max(0, min(at(all), all.count)))
        isSorting = isMine
        defer { isSorting = false }
        sublayers = all
    }
    open func addSublayer(_ layer: CALayer) { put(layer) { $0.count } }
    open func insertSublayer(_ layer: CALayer, at: UInt32) { put(layer) { _ in Int(at) } }
    open func insertSublayer(_ layer: CALayer, below other: CALayer?) { put(layer) { $0.firstIndex { $0 === other } ?? 0 } }
    open func insertSublayer(_ layer: CALayer, above other: CALayer?) { put(layer) { all in all.firstIndex { $0 === other }.map { $0 + 1 } ?? all.count } }
    open func replaceSublayer(_ old: CALayer, with new: CALayer) { guard let at = sublayers?.firstIndex(of: old) else { return }; new.removeFromSuperlayer(); sublayers?[at] = new }
    open func removeFromSuperlayer() {
        guard let superlayer else { return }
        if superlayer.mask === self { superlayer.mask = nil; return }
        superlayer.sublayers?.removeAll { $0 === self }
        if superlayer.sublayers?.isEmpty == true { superlayer.sublayers = nil }
        self.superlayer = nil
    }

    // MARK: Look
    open var opacity: Float = 1 { didSet { if opacity != oldValue { turned("opacity", oldValue) } } }
    open var isHidden = false { didSet { if isHidden != oldValue { turned("hidden", oldValue) } } }
    /// In it y goes up, for its own corners, shadow, line and drawing and for what it holds. Only a picture and the words of a text layer stand upright for all that.
    open var isGeometryFlipped = false { didSet { if isGeometryFlipped { Self.flips = true }; if isGeometryFlipped != oldValue { Frame.ask() } } }
    /// Whether there ever was one like that
    nonisolated(unsafe) private static var flips = false
    /// What is above lies below, and the other way round.
    final var over: CGAffineTransform { CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: bounds.minY + bounds.maxY) }
    /// To Core Animation y goes up, and a phone turns all of that over at once: whether a picture in here has to be turned over to stand upright
    /// there. It hasn't where an odd number of the layers from this one up turn it over themselves.
    open func contentsAreFlipped() -> Bool { !Self.flips || sequence(first: self) { $0.superlayer }.reduce(true) { $0 != $1.isGeometryFlipped } }
    open var masksToBounds = false, isDoubleSided = true, isOpaque = false, allowsGroupOpacity = true, allowsEdgeAntialiasing = false, edgeAntialiasingMask: CAEdgeAntialiasingMask = [.layerLeftEdge, .layerRightEdge, .layerBottomEdge, .layerTopEdge]
    /// A radius of its own for each corner, from the top left clockwise, for the system's own plates.
    @_spi(Modules) public var corners: [CGFloat]?
    open var backgroundColor: CGColor? { didSet { if backgroundColor != oldValue { turned("backgroundColor", oldValue) } } }
    open var cornerRadius: CGFloat = 0 { didSet { if cornerRadius != oldValue { turned("cornerRadius", oldValue) } } }
    open var cornerCurve = CALayerCornerCurve.circular
    open var borderWidth: CGFloat = 0 { didSet { if borderWidth != oldValue { turned("borderWidth", oldValue) } } }
    open var borderColor: CGColor? = .black { didSet { if borderColor != oldValue { turned("borderColor", oldValue) } } }
    open var maskedCorners: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
    open var shadowColor: CGColor? = .black { didSet { if shadowColor != oldValue { turned("shadowColor", oldValue) } } }
    open var shadowOpacity: Float = 0 { didSet { if shadowOpacity != oldValue { turned("shadowOpacity", oldValue) } } }
    open var shadowOffset = CGSize(width: 0, height: -3) { didSet { if shadowOffset != oldValue { turned("shadowOffset", oldValue) } } }
    open var shadowRadius: CGFloat = 3 { didSet { if shadowRadius != oldValue { turned("shadowRadius", oldValue) } } }
    open var shadowPath: CGPath?
    /// Draws what is in it, with something before and after that.
    @_spi(Modules) public var around: ((CALayer, DisplayList, (DisplayList) -> Void) -> Void)?
    /// Its delegate has something to draw over all that it holds.
    @_spi(Modules) public final var paintsOver = false
    /// It is laid out as those that lie in the layer are, and knows what it covers as they do.
    open var mask: CALayer? {
        didSet {
            guard mask !== oldValue else { return }
            if oldValue?.superlayer === self { oldValue?.superlayer = nil }
            if mask?.above != nil { mask?.removeFromSuperlayer() }
            mask?.superlayer = self
            if mask != nil { setNeedsLayout() }
        }
    }
    open var compositingFilter: Any?, filters: [Any]?, backgroundFilters: [Any]?, name: String?, style: [AnyHashable: Any]?
    open var contents: Any? { didSet { if (contents as AnyObject?) !== (oldValue as AnyObject?) { turned("contents", oldValue) } } }
    open var contentsScale: CGFloat = 1, contentsRect = CGRect(x: 0, y: 0, width: 1, height: 1), contentsCenter = CGRect(x: 0, y: 0, width: 1, height: 1), contentsGravity = CALayerContentsGravity.resize
    open var contentsFormat = CALayerContentsFormat.automatic, magnificationFilter = CALayerContentsFilter.linear, minificationFilter = CALayerContentsFilter.linear, minificationFilterBias: Float = 0
    open var shouldRasterize = false, rasterizationScale: CGFloat = 1, drawsAsynchronously = false, needsDisplayOnBoundsChange = false, wantsExtendedDynamicRangeContent = false
    open var preferredDynamicRange = DynamicRange.automatic, contentsHeadroom: CGFloat = 0, toneMapMode = ToneMapMode.automatic
    open weak var delegate: (any CALayerDelegate)?

    open func setNeedsDisplay() { if !display_ { display_ = true; Frame.ask() } }
    open func setNeedsDisplay(_ r: CGRect) { setNeedsDisplay() }
    /// Something of an app's own hears that it is drawn: then it is in each turn. What our own views draw nobody can tell before a picture is wanted.
    private var isTold: Bool { Self.isApps(type(of: self)) || delegate.map { Self.isApps(type(of: $0)) } == true }
    nonisolated(unsafe) private static var apps: [ObjectIdentifier: Bool] = [:]
    /// Whether a class is an app's own, and may do otherwise than one of the system's.
    @_spi(Modules) public static func isApps(_ c: AnyClass) -> Bool {
        if let known = apps[ObjectIdentifier(c)] { return known }
        let own = !["UIKit", "SwiftUI", "QuartzCore"].contains(String(reflecting: c).prefix { $0 != "." })
        apps[ObjectIdentifier(c)] = own
        return own
    }
    /// Neither it nor what holds it is hidden.
    var isOut: Bool { !isHidden && superlayer?.isOut != false }
    private var display_ = true, layout_ = false
    open func needsDisplay() -> Bool { display_ }
    /// What it was is as it was drawn then; what nobody has looked at yet is drawn for that once.
    open func displayIfNeeded() { if display_, !Self.isBack || drawn == nil { display_ = Self.isBack; display() } }
    /// Its delegate may give it a picture; if not, it is asked to draw one, which is kept as the marks that were made.
    open func display() {
        MainActor.assumeIsolated { delegate?.display(self) }
        drawn = nil
        guard contents == nil, !bounds.isEmpty else { return }
        MainActor.assumeIsolated { delegate?.layerWillDraw(self) }
        let ctx = CGContext(marksIn: CGSize(width: bounds.width * contentsScale, height: bounds.height * contentsScale))
        ctx.scaleBy(x: contentsScale, y: contentsScale)
        if !contentsAreFlipped() { ctx.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: bounds.height)) }
        ctx.base = ctx.pen.transform
        ctx.translateBy(x: -bounds.minX, y: -bounds.minY)
        draw(in: ctx)
        guard ctx.hasMarks else { return }
        let list = DisplayList()
        // Its own ground is as good as a mark.
        let apart = ctx.mixes && (ctx.clears || (backgroundColor?.alpha ?? 0) == 0)
        // One that is opaque and has no ground begins black, as a view with a `draw` of its own does that forgot to say otherwise.
        if isOpaque, backgroundColor == nil { list.fill(.rect(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height)), .color(CGColor(gray: 0, alpha: 1))) }
        if apart { list.layer(bounds: CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height)) }
        ctx.write(into: list)
        if apart { list.restore() }
        drawn = (list, bounds, contentsScale)
    }
    private var drawn: (list: DisplayList, room: CGRect, scale: CGFloat)?
    open func draw(in ctx: CGContext) { MainActor.assumeIsolated { delegate?.draw(self, in: ctx) } }
    /// Draws it with all it holds, in its own space.
    /// What its values say, or, for one that is as another is shown, what moves that one and all in it just now.
    open func render(in ctx: CGContext) {
        let one = origin ?? self, list = DisplayList(), scale = max(1, abs(ctx.ctm.a))
        one.layoutIfNeeded()
        list.isOfContext = true
        if origin == nil { Self.still { one.writeOwn(into: list, scale: scale) } } else { let undo = one.enact(Frame.time); one.writeOwn(into: list, scale: scale); undo?() }
        ctx.add(.list(list))
    }
    /// Its superlayer writes it among other things, in their order, and not after them. How opaque it is has then been seen to.
    public final var isWrittenAbove = false
    /// How much of its opacity is that of what writes it, which sees to it there.
    public final var shareAbove: Float = 1
    /// What the layer itself shows, between its background and those in it. A kind of layer with a look of its own says it here.
    open func paint(into list: DisplayList, scale: CGFloat) {
        let turned = !contentsAreFlipped() && (contents != nil || drawn != nil)
        if turned { list.save(); list.transform(over) }
        paintContents(into: list)
        if let drawn {
            list.save()
            list.clip(.rect(bounds))
            // What was drawn for another size stretches until it is drawn anew.
            if drawn.room == bounds, drawn.scale >= scale || drawn.scale == 0 { list.transform(CGAffineTransform(a: 1 / drawn.scale, b: 0, c: 0, d: 1 / drawn.scale, tx: bounds.minX, ty: bounds.minY)); list.append(drawn.list) }
            else { list.image(drawn.list.image(width: max(1, Int((drawn.room.width * drawn.scale).rounded(.up))), height: max(1, Int((drawn.room.height * drawn.scale).rounded(.up))), scale: 1), to: placed(drawn.room.size)) }
            list.restore()
        }
        if turned { list.restore() }
        MainActor.assumeIsolated { delegate?.paint(self, into: list, scale: scale) }
    }

    /// Writes what is in it, from the back to the front.
    func writeLayers(into list: DisplayList, scale: CGFloat, under: CATransform3D?) {
        let all = (sublayers ?? []).filter { !$0.isWrittenAbove }.enumerated().sorted { ($0.element.zPosition, $0.offset) < ($1.element.zPosition, $1.offset) }
        var turn: CATransform3D? = sublayerTransform == CATransform3DIdentity ? nil : around(sublayerTransform)
        if let under { turn = turn?.then(under) ?? under }
        for (_, one) in all { one.write(into: list, scale: scale, under: turn) }
    }
    /// It is a window's that a screen shows. What is in no such one has no picture, isn't drawn, and nothing in it moves: measured.
    @_spi(Modules) public final var isScreen = false
    /// It was one, and is hidden: what is in it goes on moving.
    @_spi(Modules) public final var isBehind = false
    private var root: CALayer { var l = self; while let over = l.above { l = over }; return l }
    @_spi(Modules) public final var isShown: Bool { root.isScreen }
    /// What is in it isn't flattened into its plane, and it has no look of its own.
    var spreads: Bool { false }
    /// How what is in it is turned each time that it is there.
    var copies: [CATransform3D] { [CATransform3DIdentity] }
    /// The time for what is in it.
    func below(_ t: CFTimeInterval) -> CFTimeInterval { clock(t) }

    /// How often anything was asked to lay itself out.
    nonisolated(unsafe) private static var asks = 0
    open func setNeedsLayout() { layout_ = true; Self.asks += 1; Frame.ask() }
    /// What was asked for up to now is done by what its view does next.
    @_spi(Modules) public final func answersLayout() { layout_ = false }
    open func needsLayout() -> Bool { layout_ }
    open func layoutIfNeeded() {
        if let superlayer, superlayer.layout_, !superlayer.isLaying { return superlayer.layoutIfNeeded() }
        let draws = Frame.isPassing && isShown
        // Who is laid out may ask for a layout of what is around it, or beside it, which had its turn: it goes on until nobody does.
        for _ in 0..<100 { let was = Self.asks; layoutDown(draws); if Self.asks == was || !asksAgain { break } }
    }
    @_spi(Modules) public final var asksAgain: Bool { layout_ && !isLaying || (sublayers ?? []).contains { $0.asksAgain } }
    /// What its view has to do in its turn, even if there is nothing to lay out
    @_spi(Modules) public final var isDue = false { didSet { if isDue { Frame.ask() } } }
    /// It is laying out what is in it: who of those asks for a layout gets its own, and not this one again.
    private var isLaying = false
    private func layoutDown(_ draws: Bool) {
        var tries = 0
        while !isLaying, layout_ || isDue, tries < 100 {
            let lays = layout_
            (layout_, isDue, tries) = (false, false, tries + 1)
            isLaying = true
            defer { isLaying = false }
            if lays { layoutSublayers() } else { MainActor.assumeIsolated { delegate?.turns(self) } }
        }
        if draws { if !isSeen || home != above.map(ObjectIdentifier.init) { Frame.new.append(self) }; redrawMoving(); if display_, isTold { Frame.due.append(self) } }
        for one in sublayers ?? [] { one.layoutDown(draws) }
        mask?.layoutDown(draws)
    }
    open func layoutSublayers() { MainActor.assumeIsolated { delegate?.layoutSublayers(of: self) } }
    open func preferredFrameSize() -> CGSize { bounds.size }

    // MARK: Movement
    /// Its values are somebody else's for a moment, and nobody is told.
    @_spi(Modules) nonisolated(unsafe) public internal(set) static var isQuiet = false
    /// They are for that moment what they were in the last picture.
    nonisolated(unsafe) static var isBack = false
    private var tells: Bool { isSeen && !Self.isQuiet && !Frame.laysOut && Frame.pass != nil }
    /// Something of its look that only its view knows becomes another: see `Frame.changed`.
    @_spi(Modules) public final func changes(_ back: @escaping () -> () -> Void) { if tells { Frame.changed.append(back) } }
    /// A picture of what is so, without what moves.
    nonisolated(unsafe) static var isStill = false
    static func still(_ body: () -> Void) { let was = isStill; isStill = true; body(); isStill = was }
    /// Whether it was on a screen before: only then does it move by itself.
    private(set) var isSeen = false
    /// What it was in then
    private var home: ObjectIdentifier?
    fileprivate func comes() { isSeen = true; home = above.map(ObjectIdentifier.init) }
    /// What was put into it while it was drawn has come to the screen with it.
    fileprivate func sees() { for one in kids ?? [] where !one.isSeen { one.comes(); one.sees() } }
    private(set) var animations: [(key: String, animation: CAAnimation)] = []
    private var told: Set<ObjectIdentifier> = []
    open var actions: [String: any CAAction]?
    open var speed: Float = 1 { didSet { if speed != oldValue { watchAll() } } }
    open var timeOffset: CFTimeInterval = 0 { didSet { if timeOffset != oldValue { watchAll() } } }
    open var beginTime: CFTimeInterval = 0 { didSet { if beginTime != oldValue { watchAll() } } }
    open var duration: CFTimeInterval = .infinity { didSet { setNeedsLayout() } }
    open var repeatCount: Float = 0, repeatDuration: CFTimeInterval = 0, autoreverses = false, fillMode = CAMediaTimingFillMode.removed

    open func add(_ animation: CAAnimation, forKey key: String?) {
        let own = animation.copied()
        if own.duration == 0 { own.duration = CATransaction.animationDuration() }
        if own.timingFunction == nil, own.meter == nil, !(own is CASpringAnimation), let f = CATransaction.animationTimingFunction() { own.timingFunction = f }
        let now = Frame.time
        if own.beginTime == 0 { own.beginTime = clock(now); if clock(now + 1) != own.beginTime { Frame.fresh.append((self, own)) } }
        var key = key
        if let t = own as? CATransition {
            if ![.fade, .push, .moveIn, .reveal, .flip, .curl, .uncurl].contains(t.type) { unready("a CATransition of the type \(t.type.rawValue)") as Void }
            key = kCATransition
            if t.before == nil { t.keeps(self) }
        }
        own.tally?.lands()
        own.crowd = CATransaction.crowd
        if let key { stop { $0 == key } }
        own.isNew = true
        let named = (key: key ?? Self.nameless + UUID().uuidString, animation: own)
        // What was set going since the last picture goes before all that was there, in its own order: so what has been there longest wins where more than one say all of a value. Measured.
        animations.insert(named, at: animations.firstIndex { !$0.animation.isNew } ?? animations.count)
        own.meter?.holds(self, named.key)
        if redraws(own) { Frame.ask() }
        Frame.begins(own, in: self)
        watch(own)
    }
    fileprivate var isMover = false
    /// Whether something in it still moves, if a screen shows it. What is to stay when it is over stays here, too.
    fileprivate func goesOn() -> Bool {
        guard !animations.isEmpty, { let r = root; return !r.isScreen && !r.isBehind }() else { isMover = !animations.isEmpty; return isMover }
        isMover = false
        let all = animations
        animations.removeAll { $0.animation.isRemovedOnCompletion }
        if all.contains(where: { redraws($0.animation) }) { setNeedsDisplay(); Frame.ask() }
        for (key, a) in all.reversed() {
            let id = ObjectIdentifier(a), isNews = a.isRemovedOnCompletion ? told.remove(id) == nil : told.insert(id).inserted
            if isNews { a.stops(false) }
            if a.isRemovedOnCompletion { a.meter?.lets(self, key) }
        }
        return false
    }
    /// It is said to have begun when it does: one that is for later then, and one in a layer whose clock stands when that goes.
    fileprivate func starts(_ a: CAAnimation) {
        if !a.hasBegun, a.meter == nil, animations.contains(where: { $0.animation === a }), isMover, { let r = root; return r.isScreen || r.isBehind }() {
            let now = Frame.time, on = clock(now + 1) - clock(now)
            guard on != 0 else { return }
            let wait = on > 0 ? unclock(a.beginTime) - now : 0
            if wait > 0.001 { nonisolated(unsafe) let a = a; return Frame.after(wait) { [weak self] in self?.starts(a) } }
        }
        a.starts()
    }
    /// The seconds until an animation is over, if ever.
    private func left(_ a: CAAnimation) -> Double? {
        guard a.speed != 0, a.whole < 1e7, a.meter == nil else { return nil }
        let now = Frame.time, on = clock(now + 1) - clock(now), end = on < 0 ? a.beginTime : a.whole / Double(a.speed) + a.beginTime
        // A clock that stands never comes to it, and one that goes back comes to where it began.
        guard on != 0 else { return nil }
        return max(0, unclock(end) - now)
    }
    private func watch(_ a: CAAnimation) {
        guard !told.contains(ObjectIdentifier(a)), let wait = left(a) else { return }
        nonisolated(unsafe) let a = a
        Frame.after(wait) { [weak self] in self?.end(a) }
    }
    private func watchAll() { guard speed != 0 else { return }; for (_, a) in animations { if !a.isNew { starts(a) }; watch(a) }; for l in sublayers ?? [] { l.watchAll() } }
    private func end(_ a: CAAnimation) {
        guard animations.contains(where: { $0.animation === a }), !told.contains(ObjectIdentifier(a)), let left = left(a) else { return }
        if left > 0.001 { return watch(a) }
        if a.isRemovedOnCompletion { animations.removeAll { $0.animation === a }; if redraws(a) { setNeedsDisplay(); Frame.ask() } } else { told.insert(ObjectIdentifier(a)) }
        Frame.finishes(a)
    }
    /// Whether what moves is something that an app's own layer draws: then it is drawn again for every picture, and once more when that is over.
    private func redraws(_ a: CAAnimation) -> Bool { names(a).contains { Self.needsDisplay(forKey: $0) } }
    private func names(_ a: CAAnimation) -> [String] {
        if let g = a as? CAAnimationGroup { return (g.animations ?? []).flatMap(names) }
        return (a as? CAPropertyAnimation)?.keyPath.map { [Self.base($0)] } ?? []
    }
    private var redrawn = false
    fileprivate func redrawMoving() {
        // What was set going begins with this picture, so that is known before it is drawn.
        if Frame.laysOut { Frame.moving.append(self); return }
        guard animations.contains(where: { redraws($0.animation) }) else {
            if redrawn { redrawn = false; displayIfNeeded() }
            return
        }
        redrawn = true
        let undo = enact(Frame.time)
        display_ = false
        display()
        undo?()
        Frame.after(1 / 60) { Frame.ask() }
    }
    private func stop(_ which: (String) -> Bool) {
        let gone = animations.filter { which($0.key) }
        if !gone.isEmpty, let p = recalls(), p.moves == nil { p.moves = animations.filter { !$0.animation.isNew } }
        animations.removeAll { which($0.key) }
        if gone.contains(where: { redraws($0.animation) }) { setNeedsDisplay(); Frame.ask() }
        for (key, a) in gone { a.meter?.yields(self, key); if told.remove(ObjectIdentifier(a)) == nil { Frame.ends(a) } }
    }
    open func removeAnimation(forKey key: String) { stop { $0 == key } }
    open func removeAllAnimations() { stop { _ in true } }
    open func animation(forKey key: String) -> CAAnimation? { animations.first { $0.key == key }?.animation }
    /// One without a key is in none of them.
    open func animationKeys() -> [String]? { let all = animations.map(\.key).filter { !$0.hasPrefix(Self.nameless) }; return all.isEmpty ? nil : all }
    private static let nameless = "\u{0}"
    open func action(forKey event: String) -> (any CAAction)? { unasked { delegate?.action(for: self, forKey: event) } ?? actions?[event] ?? Self.defaultAction(forKey: event) ?? own(event) }
    open class func defaultAction(forKey event: String) -> (any CAAction)? { nil }
    open class func needsDisplay(forKey key: String) -> Bool { false }
    open class func defaultValue(forKey key: String) -> Any? { key == "opacity" ? 1 as NSNumber : nil }
    open func shouldArchiveValue(forKey key: String) -> Bool { value(forKey: key) != nil }
    /// A layer takes any name, as a dictionary does; those of an app's own `@NSManaged` variables are among them.
    final var own: [String: Any] = [:]
    open override func value(forUndefinedKey key: String) -> Any? { own[key] ?? Self.defaultValue(forKey: key) }
    open override func setValue(_ value: Any?, forUndefinedKey key: String) {
        let was = self.value(forUndefinedKey: key)
        own[key] = (value as? String).map { $0 as NSString } ?? value
        if Self.needsDisplay(forKey: key) { setNeedsDisplay() }
        turned(key, was)
    }
    public final class func _placed(_ name: String) -> String { name }
    /// One that was never given is nothing: nil, 0 or false.
    public final func _managed<T>(_ key: String) -> T {
        let v = value(forUndefinedKey: key)
        if let v = v as? T { return v }
        if let n = number(v) {
            switch T.self {
            case is CGFloat.Type: return CGFloat(n) as! T
            case is Double.Type: return n as! T
            case is Float.Type: return Float(n) as! T
            case is Int.Type: return Int(n) as! T
            case is Int32.Type: return Int32(n) as! T
            case is Bool.Type: return (n != 0) as! T
            default: break
            }
        }
        return withUnsafeTemporaryAllocation(byteCount: max(1, MemoryLayout<T>.size), alignment: MemoryLayout<T>.alignment) { m in
            m.initializeMemory(as: UInt8.self, repeating: 0)
            return m.baseAddress!.assumingMemoryBound(to: T.self).move()
        }
    }
    public final func _manage<T>(_ key: String, _ v: T) { setValue(_bareValue(v), forUndefinedKey: key) }
    /// What moves by itself when it is set, in a quarter of a second, on a layer that is no view's.
    private func own(_ event: String) -> (any CAAction)? {
        if event == "hidden" { let t = CATransition(); t.timingFunction = CAMediaTimingFunction(name: .default); t.duration = CATransaction.animationDuration(); return t }
        guard movesAlone.contains(event) else { return nil }
        let a = CABasicAnimation(keyPath: event)
        (a.duration, a.timingFunction) = (CATransaction.animationDuration(), CATransaction.animationTimingFunction() ?? CAMediaTimingFunction(name: .default))
        return a
    }
    /// Names of its own for a kind of layer that has more.
    var movesAlone: Set<String> { ["position", "bounds", "opacity", "transform", "sublayerTransform", "backgroundColor", "cornerRadius", "contents", "contentsRect", "shadowOpacity", "shadowRadius", "shadowOffset", "shadowColor", "borderWidth", "borderColor", "zPosition", "anchorPoint"] }
    /// A value has become another: it gets there along the action for it, if there is one.
    final func turned(_ key: String, _ old: Any?) {
        if !Self.isQuiet { _tells(self, key, from: old as Any); if let p = recalls(), !p.values.contains(where: { $0.key == key }) { p.values.append((key, old)) } }
        if tells { Frame.changed.append { [self] in let new = shown(key); show(old, key); return { self.show(new, key) } } }
        // A view's own way of coming and going is another one.
        if key == "hidden", delegate != nil { return }
        guard !Self.isQuiet, delegate != nil || isSeen, !CATransaction.disableActions(), let action = asked(key, old), !(action is NSNull) else { return }
        (action as? CAAnimation)?.meter?.changes(self, key, from: old)
        if let a = action as? CABasicAnimation, a.isAdditive, a.fromValue == nil, let old, let new = shown(key) {
            // What it is short of where it is to be goes away little by little, whatever else moves it at the same time.
            for (key, from, none) in Self.short(key, old, new) {
                if let both = a.axes, let p = from as? CGPoint {
                    for (key, far, m) in [(key + ".x", p.x, both.0), (key + ".y", p.y, both.1)] {
                        let one = a.copied() as! CABasicAnimation
                        (one.keyPath, one.fromValue, one.toValue, one.meter) = (key, far, CGFloat(0), m)
                        one.run(forKey: key, object: self, arguments: nil)
                    }
                    continue
                }
                let a = a.copied() as! CABasicAnimation
                (a.keyPath, a.fromValue, a.toValue) = (key, from, none)
                let n = (2...).first { n in !animations.contains { $0.key == (n == 2 ? key : "\(key)-\(n - 1)") } }!
                a.run(forKey: n == 2 ? key : "\(key)-\(n - 1)", object: self, arguments: nil)
            }
            return
        }
        if let a = action as? CABasicAnimation, a.fromValue == nil, a.toValue == nil, a.byValue == nil {
            // From where it is seen to be, which is on the way if it was moving.
            let new = shown(key), a = a.copied() as! CABasicAnimation
            var from = old
            if !a.jumps, animations.contains(where: { $0.key == key }) {
                Self.quietly { show(old, key) }
                let undo = enact(Frame.time)
                from = shown(key)
                undo?()
                Self.quietly { show(new, key) }
            }
            guard let from else { return }
            a.fromValue = from
            return a.run(forKey: key, object: self, arguments: nil)
        }
        if let t = action as? CATransition {
            let new = shown(key), t = t.copied() as! CATransition
            Self.quietly { show(old, key) }
            t.keeps(self)
            Self.quietly { show(new, key) }
            return t.run(forKey: key, object: self, arguments: nil)
        }
        action.run(forKey: key, object: self, arguments: nil)
    }
    /// An app's own layer is asked before the value is another, and may read it to go from there. A view says the same whenever it is asked.
    private func asked(_ key: String, _ old: Any?) -> (any CAAction)? {
        guard delegate == nil || own[key] != nil else { return action(forKey: key) }
        let new = shown(key)
        Self.quietly { show(old, key) }
        defer { Self.quietly { show(new, key) } }
        return action(forKey: key)
    }
    private static func short(_ key: String, _ old: Any, _ new: Any) -> [(String, Any, Any)] {
        if let a = old as? CGRect, let b = new as? CGRect {
            var all: [(String, Any, Any)] = []
            if a.size != b.size { all.append((key + ".size", CGSize(width: a.width - b.width, height: a.height - b.height), CGSize.zero)) }
            if a.origin != b.origin { all.append((key + ".origin", CGPoint(x: a.minX - b.minX, y: a.minY - b.minY), CGPoint.zero)) }
            return all
        }
        if let a = old as? CATransform3D, let b = new as? CATransform3D { return [(key, a.then(CATransform3DInvert(b)), CATransform3DIdentity)] }
        if let a = old as? CGPoint, let b = new as? CGPoint { return [(key, CGPoint(x: a.x - b.x, y: a.y - b.y), CGPoint.zero)] }
        if let a = number(old), let b = number(new) { return [(key, CGFloat(a - b), CGFloat(0))] }
        return []
    }
    /// What moves it, and how far that goes
    @_spi(Modules) public var reach: CAAnimation.Reach { animations.isEmpty ? .going : animations.lazy.map(\.animation.reach).max { $0.rawValue < $1.rawValue }! }
    /// As it was in the last picture that it was in, in what it is in now: what the app set going since isn't in it yet. Measured.
    open func presentation() -> Self? {
        guard origin == nil else { return self }
        guard isSeen, above == nil || home == above.map(ObjectIdentifier.init) else { return nil }
        return asPast()
    }
    nonisolated(unsafe) static var isPast = false
    /// What was changed since that picture, as it was then, and all that moved it if something of it was taken out.
    fileprivate final class Past { var values: [(key: String, value: Any?)] = [], moves: [(key: String, animation: CAAnimation)]? }
    fileprivate var past: Past?
    private var isOfPast = false
    /// Nobody asks for it in the middle of a layout.
    private func recalls() -> Past? {
        if let past { return past }
        guard isSeen, origin == nil, !Frame.laysOut, Frame.pass != nil, Thread.isMainThread else { return nil }
        past = Past()
        Frame.older.append(self)
        Frame.ask()
        return past
    }
    private func asPast() -> Self {
        let was = (Self.isPast, animations), now = past?.values.map { ($0.key, shown($0.key)) } ?? []
        Self.isPast = true
        if let all = past?.moves { animations = all }
        if let past { Self.quietly { for (key, v) in past.values { show(v, key) } } }
        defer { Self.quietly { for (key, v) in now.reversed() { show(v, key) } }; (Self.isPast, animations) = was }
        let new = asShown()
        new.isOfPast = true
        return new
    }
    /// A layer of its own that is as this one is shown now. What lies in it is made the same way once somebody looks.
    @_spi(Modules) public final func asShown() -> Self {
        let undo = animations.isEmpty ? nil : enact(Frame.time)
        var new = self
        Self.quietly {
            new = Self(layer: self)
            new.own = own.merging(new.own) { $1 }
            // A variable of an app's own that the layer itself knows nothing of is set by its name.
            for (_, a) in animations { for key in names(a) { if let v = own[key] { new.setValue(v, forKey: key) } } }
            new.mask = Self.isPast ? mask?.asPast() : mask?.asShown()
        }
        undo?()
        new.origin = self
        return new
    }
    /// Its values, and not what hangs on it
    func take(from o: CALayer) {
        (own, name, isGeometryFlipped, isOpaque, allowsGroupOpacity, speed, timeOffset, beginTime) = (o.own, o.name, o.isGeometryFlipped, o.isOpaque, o.allowsGroupOpacity, o.speed, o.timeOffset, o.beginTime)
        (bounds, position, anchorPoint, anchorPointZ, zPosition, transform, sublayerTransform) = (o.bounds, o.position, o.anchorPoint, o.anchorPointZ, o.zPosition, o.transform, o.sublayerTransform)
        isMirrored = o.isMirrored
        (opacity, isHidden, masksToBounds, backgroundColor, cornerRadius, cornerCurve, maskedCorners) = (o.opacity, o.isHidden, o.masksToBounds, o.backgroundColor, o.cornerRadius, o.cornerCurve, o.maskedCorners)
        (borderWidth, borderColor, shadowColor, shadowOpacity, shadowOffset, shadowRadius, shadowPath) = (o.borderWidth, o.borderColor, o.shadowColor, o.shadowOpacity, o.shadowOffset, o.shadowRadius, o.shadowPath)
        (contents, contentsScale, contentsRect, contentsCenter, contentsGravity) = (o.contents, o.contentsScale, o.contentsRect, o.contentsCenter, o.contentsGravity)
        (magnificationFilter, minificationFilter, minificationFilterBias, compositingFilter) = (o.magnificationFilter, o.minificationFilter, o.minificationFilterBias, o.compositingFilter)
        (allowsEdgeAntialiasing, edgeAntialiasingMask, shouldRasterize, rasterizationScale, isDoubleSided) = (o.allowsEdgeAntialiasing, o.edgeAntialiasingMask, o.shouldRasterize, o.rasterizationScale, o.isDoubleSided)
    }
    open func model() -> Self { origin as? Self ?? self }
    open func convertTime(_ t: CFTimeInterval, from other: CALayer?) -> CFTimeInterval { clock(other?.unclock(t) ?? t) }
    open func convertTime(_ t: CFTimeInterval, to other: CALayer?) -> CFTimeInterval { other?.clock(unclock(t)) ?? unclock(t) }

    /// What an animation can change, by its name.
    func shown(_ key: String) -> Any? {
        for (name, t) in [("transform", transform), ("sublayerTransform", sublayerTransform)] where key.hasPrefix(name) { if key == name { return t }; if let v = t.part(key.dropFirst(name.count + 1)) { return v } }
        switch key {
        case "position": return position
        case "position.x": return position.x
        case "position.y": return position.y
        case "zPosition": return zPosition
        case "anchorPoint": return anchorPoint
        case "anchorPoint.x": return anchorPoint.x
        case "anchorPoint.y": return anchorPoint.y
        case "anchorPointZ": return anchorPointZ
        case "bounds": return bounds
        case "bounds.origin": return bounds.origin
        case "bounds.origin.x": return bounds.origin.x
        case "bounds.origin.y": return bounds.origin.y
        case "bounds.size": return bounds.size
        case "bounds.size.width": return bounds.size.width
        case "bounds.size.height": return bounds.size.height
        case "opacity": return opacity
        case "hidden": return isHidden
        case "backgroundColor": return backgroundColor
        case "cornerRadius": return cornerRadius
        case "borderWidth": return borderWidth
        case "borderColor": return borderColor
        case "shadowColor": return shadowColor
        case "shadowOpacity": return shadowOpacity
        case "shadowRadius": return shadowRadius
        case "shadowPath": return shadowPath
        case "shadowOffset": return shadowOffset
        case "shadowOffset.width": return shadowOffset.width
        case "shadowOffset.height": return shadowOffset.height
        case "contents": return contents
        case "contentsRect": return contentsRect
        default: Self.lacks(key); return own[key] ?? Self.defaultValue(forKey: key)
        }
    }
    /// A name that nobody knows moves nothing that is seen; these would.
    private static func lacks(_ key: String) {
        if ["contentsScale", "contentsCenter", "contentsRect", "filters", "backgroundFilters", "compositingFilter", "mask", "masksToBounds", "doubleSided", "rasterizationScale", "shouldRasterize", "sublayers", "maskedCorners"].contains(key.prefix { $0 != "." }) { unready("an animation of \(key)") }
    }
    func show(_ v: Any?, _ key: String) {
        func n(_ change: (CGFloat) -> Void) { if let d = number(v) { change(CGFloat(d)) } }
        if key.hasPrefix("transform"), let t = key == "transform" ? Self.turn(v) : v.flatMap({ transform.with(key.dropFirst(10), $0) }) { transform = t; return }
        if key.hasPrefix("sublayerTransform"), let t = key == "sublayerTransform" ? Self.turn(v) : v.flatMap({ sublayerTransform.with(key.dropFirst(18), $0) }) { sublayerTransform = t; return }
        let plain = Parts(v).map { $0.back($0.all) }
        switch key {
        case "position": if let p = plain as? CGPoint { position = p }
        case "position.x": n { position.x = $0 }
        case "position.y": n { position.y = $0 }
        case "zPosition": n { zPosition = $0 }
        case "anchorPoint": if let p = plain as? CGPoint { anchorPoint = p }
        case "anchorPoint.x": n { anchorPoint.x = $0 }
        case "anchorPoint.y": n { anchorPoint.y = $0 }
        case "anchorPointZ": n { anchorPointZ = $0 }
        case "bounds": if let r = plain as? CGRect { bounds = r }
        case "bounds.origin": if let p = plain as? CGPoint { bounds.origin = p }
        case "bounds.origin.x": n { bounds.origin.x = $0 }
        case "bounds.origin.y": n { bounds.origin.y = $0 }
        case "bounds.size": if let s = plain as? CGSize { bounds.size = s }
        case "bounds.size.width": n { bounds.size.width = $0 }
        case "bounds.size.height": n { bounds.size.height = $0 }
        case "opacity": n { opacity = Float($0) }
        case "hidden": n { isHidden = $0 != 0 }
        case "backgroundColor": backgroundColor = v as! CGColor?
        case "cornerRadius": n { cornerRadius = $0 }
        case "borderWidth": n { borderWidth = $0 }
        case "borderColor": borderColor = v as! CGColor?
        case "shadowColor": shadowColor = v as! CGColor?
        case "shadowOpacity": n { shadowOpacity = Float($0) }
        case "shadowRadius": n { shadowRadius = $0 }
        case "shadowPath": shadowPath = v as! CGPath?
        case "shadowOffset": if let s = plain as? CGSize { shadowOffset = s }
        case "shadowOffset.width": n { shadowOffset.width = $0 }
        case "shadowOffset.height": n { shadowOffset.height = $0 }
        case "contents": contents = v
        case "contentsRect": if let r = plain as? CGRect { contentsRect = r }
        default: Self.lacks(key); own[key] = v
        }
    }
    private static func turn(_ v: Any?) -> CATransform3D? { Parts.turn(v) }

    /// The parts of a layer's transform and place that have names of their own
    private static func isPart(_ path: String) -> Bool { path.contains(".") && ["transform", "sublayerTransform", "position", "anchorPoint", "bounds", "shadowOffset"].contains(path.prefix { $0 != "." }) }
    open override func value(forKeyPath path: String) -> Any? { Self.isPart(path) ? shown(path) : super.value(forKeyPath: path) }
    open override func setValue(_ value: Any?, forKeyPath path: String) { if Self.isPart(path) { show(value, path) } else { super.setValue(value, forKeyPath: path) } }
}
/// What is the main actor's, for who says by itself that it is there: a function of an app that is for no actor and runs on the main thread, in a task or not, changes a layer as the phone lets it.
nonisolated private func unasked<T>(_ f: @MainActor () throws -> T) rethrows -> T { try withoutActuallyEscaping(f) { try unsafeBitCast($0, to: (() throws -> T).self)() } }
