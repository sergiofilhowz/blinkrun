import UIKit
@_spi(Modules) import CoreGraphics
@_spi(Modules) import QuartzCore

// A scene and the view that shows it: what happens in which order with every picture, which part of a scene is seen, and how all of it is drawn.

@MainActor @objc public protocol SKSceneDelegate: NSObjectProtocol {
    @objc optional func update(_ currentTime: TimeInterval, for scene: SKScene)
    @objc optional func didEvaluateActions(for scene: SKScene)
    @objc optional func didSimulatePhysics(for scene: SKScene)
    @objc optional func didApplyConstraints(for scene: SKScene)
    @objc optional func didFinishUpdate(for scene: SKScene)
}

@MainActor @preconcurrency open class SKEffectNode: SKNode {
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var shouldEnableEffects = true, shouldCenterFilter = true, shouldRasterize = false, blendMode = SKBlendMode.alpha
    open var shader: SKShader? { didSet { shader?.isUsed() } }
    /// Given by who bends what is drawn
    open var warpGeometry: SKWarpGeometry? { didSet { if warpGeometry != nil { unready("a node that is bent (SKWarpGeometry)") as Void } } }
    open var subdivisionLevels = 1
    override var isApart: Bool { shouldEnableEffects }
    open var filter: CIFilter?
    /// What is in it as a picture that goes through the filter, and where that then is
    private func filtered(_ alpha: CGFloat) -> (CGImage, CGRect)? {
        guard let filter, let r = childrenRoom, !r.isEmpty, r.width < 8192, r.height < 8192 else { return nil }
        // Two px to a point on every screen, which is what a radius counts in.
        let k: CGFloat = 2, w = max(1, Int((r.width * k).rounded(.up))), h = max(1, Int((r.height * k).rounded(.up))), list = DisplayList()
        list.transform(CGAffineTransform(a: k, b: 0, c: 0, d: -k, tx: -r.minX * k, ty: r.maxY * k))
        Look.draw(children, into: list, 1)
        filter.setValue(CIImage(cgImage: list.image(width: w, height: h, scale: 1)), forKey: kCIInputImageKey)
        guard let out = filter.outputImage else { return nil }
        let room = out.extent.intersection(CGRect(x: -512, y: -512, width: w + 1024, height: h + 1024))
        guard let done = CIContext(options: [.workingColorSpace: NSNull()]).createCGImage(out, from: room) else { return nil }
        return (done, CGRect(x: r.minX + room.minX / k, y: r.minY + room.minY / k, width: room.width / k, height: room.height / k))
    }
    override var about: String { "shouldEnableEffects:'\(shouldEnableEffects ? "YES" : "NO")' filter:'\(filter.map { "\($0)" } ?? "nil")' \(aboutPlace) \(aboutRoom)" }
    private var childrenRoom: CGRect? { children.reduce(nil) { r, c in guard let w = c.whole?.applying(c.matrix) else { return r }; return r?.union(w) ?? w } }
    override var shows: Bool { isApart }
    override func paint(_ list: DisplayList, _ alpha: CGFloat) {
        if let (i, r) = filtered(alpha) { list.picture(i, in: r, blend: blendMode, alpha); return }
        list.layer(blendMode, alpha) { Look.draw(children, into: list, 1) }
    }
    override func take(_ o: SKNode) {
        super.take(o)
        guard let o = o as? SKEffectNode else { return }
        (shouldEnableEffects, shouldCenterFilter, shouldRasterize, blendMode) = (o.shouldEnableEffects, o.shouldCenterFilter, o.shouldRasterize, o.blendMode)
        filter = o.filter
    }
}

@MainActor @preconcurrency open class SKCropNode: SKNode {
    open var maskNode: SKNode?
    override var isApart: Bool { maskNode != nil }
    override var shows: Bool { isApart }
    /// As much of it is there as of the mask.
    override func paint(_ list: DisplayList, _ alpha: CGFloat) {
        list.layer(.alpha, alpha) {
            Look.draw(children, into: list, 1)
            list.layer(blend: .destinationIn)
            if let maskNode { Look.draw([maskNode], into: list, 1) }
            list.restore()
        }
    }
    override func take(_ o: SKNode) { super.take(o); maskNode = (o as? SKCropNode)?.maskNode?.copy() as? SKNode }
}

@MainActor @preconcurrency open class SKCameraNode: SKNode {
    open func contains(_ n: SKNode) -> Bool { guard let seen else { return false }; return n.whole.map { $0.applying(n.matrixToTop).intersects(seen) } ?? false }
    open func containedNodeSet() -> Set<SKNode> { var all: Set<SKNode> = []; scene?.each { if $0 !== self, !($0 is SKScene), contains($0) { all.insert($0) } }; return all }
    /// The part of the scene that it shows
    private var seen: CGRect? { scene.map { s in CGRect(x: -s.size.width / 2, y: -s.size.height / 2, width: s.size.width, height: s.size.height).applying(matrixToTop) } }
}

/// What is in another file, as if it were here.
@MainActor @preconcurrency open class SKReferenceNode: SKNode {
    private var from: URL?
    public override init() { super.init() }
    public init(fileNamed name: String?) { super.init(); from = name.flatMap(Archive.place); resolve() }
    public init(url: URL?) { super.init(); from = url; resolve() }
    public required init?(coder: NSCoder) { super.init(coder: coder); from = (coder.decodeObject(forKey: "_referenceFileName") as? String).flatMap(Archive.place); resolve() }
    open func resolve() {
        removeAllChildren()
        guard let n = from.flatMap({ Archive.node($0, SKNode.self) }) else { return }
        // Of a scene, what is in it.
        let all = n is SKScene ? { let h = SKNode(); for c in n.children { c.removeFromParent(); h.addChild(c) }; return h }() : n
        addChild(all)
        didLoad(all)
    }
    open func didLoad(_ node: SKNode?) {}
}

@MainActor @preconcurrency open class SKScene: SKEffectNode {
    public override init() { super.init(); didChangeSize(size); begins() }
    public init(size: CGSize) { self.size = size; super.init(); didChangeSize(size); begins() }
    public required init?(coder: NSCoder) { super.init(coder: coder); loads() }
    private func begins() { backgroundColor = UIColor(red: 0.15, green: 0.15, blue: 0.15, alpha: 1); loads() }
    private func loads() { isUserInteractionEnabled = true; shouldEnableEffects = false; physicsWorld.scene = self; sceneDidLoad() }
    open func sceneDidLoad() {}
    open var size = CGSize(width: 1, height: 1) { didSet { if size != oldValue { didChangeSize(oldValue) } } }
    open func didChangeSize(_ old: CGSize) {}
    open var anchorPoint = CGPoint.zero, scaleMode = SKSceneScaleMode.fill, backgroundColor = UIColor(red: 0.15, green: 0.15, blue: 0.15, alpha: 1)
    open weak var camera: SKCameraNode?, listener: SKNode?, delegate: (any SKSceneDelegate)?
    open internal(set) weak var view: SKView?
    public let physicsWorld = SKPhysicsWorld()
    open override var next: UIResponder? { view }
    override var room: CGRect? { CGRect(x: -(anchorPoint.x * size.width), y: -(anchorPoint.y * size.height), width: size.width, height: size.height) }
    override var about: String { "frame:\(NSCoder.string(for: frame)) anchor:\(NSCoder.string(for: anchorPoint))" }

    open func didMove(to view: SKView) {}
    open func willMove(from view: SKView) {}
    open func update(_ currentTime: TimeInterval) {}
    open func didEvaluateActions() {}
    open func didSimulatePhysics() {}
    open func didApplyConstraints() {}
    open func didFinishUpdate() {}

    // MARK: Seen
    /// From the scene to its view, where y goes down: as `scaleMode` has it, with the middle of one on the middle of the other, or with the camera there.
    var toView: CGAffineTransform { toRoom(view?.bounds.size ?? size) }
    func toRoom(_ v: CGSize) -> CGAffineTransform {
        guard size.width > 0, size.height > 0 else { return .identity }
        var (x, y) = (v.width / size.width, v.height / size.height)
        switch scaleMode { case .fill: break; case .aspectFill: (x, y) = (max(x, y), max(x, y)); case .aspectFit: (x, y) = (min(x, y), min(x, y)); case .resizeFill: (x, y) = (1, 1) }
        let middle = CGPoint(x: (0.5 - anchorPoint.x) * size.width, y: (0.5 - anchorPoint.y) * size.height)
        let look = camera.flatMap { $0.scene === self ? $0.matrixToTop.inverted() : nil } ?? CGAffineTransform(translationX: -middle.x, y: -middle.y)
        return look.concatenating(CGAffineTransform(a: x, b: 0, c: 0, d: -y, tx: v.width / 2, ty: v.height / 2))
    }
    open func convertPoint(fromView p: CGPoint) -> CGPoint { p.applying(toView.inverted()) }
    open func convertPoint(toView p: CGPoint) -> CGPoint { p.applying(toView) }

    // MARK: With every picture
    private var last: Double?
    /// What is told apart from it, each after the other: what an app does, its actions, what falls, what has to keep to something.
    func goes(_ t: Double) {
        let past = last.map { min(1, t - $0) } ?? 0
        last = t
        if let u = delegate?.update { u(t, self) } else { update(t) }
        act(past)
        if let d = delegate?.didEvaluateActions { d(self) } else { didEvaluateActions() }
        if !isPaused { physicsWorld.goes(past * Double(speed), self) }
        if let d = delegate?.didSimulatePhysics { d(self) } else { didSimulatePhysics() }
        each { n in for c in n.constraints ?? [] { c.holds(n) } }
        if let d = delegate?.didApplyConstraints { d(self) } else { didApplyConstraints() }
        if let d = delegate?.didFinishUpdate { d(self) } else { didFinishUpdate() }
    }
    @_spi(Modules) public func _goes(_ t: Double) { goes(t) }
    /// The time that it wasn't seen isn't made up for.
    func rests() { last = nil }
    override func take(_ o: SKNode) {
        super.take(o)
        guard let o = o as? SKScene else { return }
        (size, anchorPoint, scaleMode, backgroundColor) = (o.size, o.anchorPoint, o.scaleMode, o.backgroundColor)
        (physicsWorld.gravity, physicsWorld.speed) = (o.physicsWorld.gravity, o.physicsWorld.speed)
    }
    func covers(_ r: CGRect) -> Bool { camera == nil && room!.applying(toRoom(r.size)).insetBy(dx: -0.01, dy: -0.01).contains(CGRect(origin: .zero, size: r.size)) }
    func write(into list: DisplayList, room: CGRect, _ alpha: CGFloat = 1, clear: Bool = false) {
        list.save()
        list.clip(.rect(room))
        list.transform(CGAffineTransform(translationX: room.minX, y: room.minY))
        let seen = toRoom(room.size), own = self.room!.applying(camera == nil ? seen : { let c = camera; camera = nil; defer { camera = c }; return toRoom(room.size) }())
        if !clear { list.fill(.rect(own), .color(backgroundColor.cgColor), opacity: alpha) }
        list.clip(.rect(own))
        list.transform(seen)
        Look.draw([self], into: list, alpha, top: true)
        list.restore()
    }
}

/// How nodes are drawn: those with a lower `z` first, and among the same ones who was there first.
@MainActor enum Look {
    static func draw(_ nodes: [SKNode], into list: DisplayList, _ alpha: CGFloat, top: Bool = false) {
        var all: [(z: CGFloat, node: SKNode, at: CGAffineTransform, alpha: CGFloat)] = [], sorted = true
        func look(_ n: SKNode, _ at: CGAffineTransform, _ z: CGFloat, _ alpha: CGFloat) {
            guard !n.isHidden, n.alpha > 0 else { return }
            let at = top && n is SKScene ? at : n.matrix.concatenating(at), z = z + n.zPosition, alpha = alpha * n.alpha
            if n.shows { if let last = all.last, last.z > z { sorted = false }; all.append((z, n, at, alpha)) }
            if !n.isApart { for c in n.children { look(c, at, z, alpha) } }
        }
        for n in nodes { look(n, .identity, 0, alpha) }
        if !sorted { all = all.enumerated().sorted { ($0.element.z, $0.offset) < ($1.element.z, $1.offset) }.map(\.element) }
        drawn = all.count
        for o in all { list.save(); list.transform(o.at); o.node.paint(list, o.alpha); list.restore() }
    }
    static var drawn = 0
}
extension SKBlendMode {
    /// What the painter has for it. `subtract` takes away what the source isn't, and twice a product is the product with one of twice the light: see `layer`. What fills a room is drawn by `whole`.
    var own: CGBlendMode { switch self { case .alpha: .normal; case .add: .plusLighter; case .subtract: .plusDarker; case .multiply, .multiplyX2, .multiplyAlpha: .multiply; case .screen: .screen; case .replace: .copy } }
    var filter: ListFilter? {
        switch self {
        case .subtract: .colors([-1, 0, 0, 0, 1, 0, -1, 0, 0, 1, 0, 0, -1, 0, 1, 0, 0, 0, 1, 0])
        case .multiplyX2: .colors([2, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 1, 0])
        default: nil
        }
    }
}
extension DisplayList {
    /// What `draw` draws, as one and over what is there.
    @MainActor func layer(_ m: SKBlendMode, _ alpha: CGFloat, _ more: [ListFilter] = [], _ draw: () -> Void) { layer(opacity: alpha, blend: m.own, filters: more + (m.filter.map { [$0] } ?? [])); draw(); restore() }
    /// What fills a room, all of which counts: where there is nothing of a product, all is gone, and what is taken away is so once more for how opaque it is.
    func whole(_ r: CGRect, _ m: SKBlendMode, _ alpha: CGFloat, _ draw: (CGBlendMode, CGFloat) -> Void) {
        switch m {
        case .multiply, .multiplyX2:
            save(); clip(.rect(r))
            layer(blend: .multiply, bounds: r)
            fill(.rect(r), .color(CGColor(gray: 0, alpha: 1)))
            draw(.normal, alpha)
            restore()
            // What is there by what half the light leaves is twice as much.
            if m == .multiplyX2 { fill(.rect(r), .color(CGColor(gray: 0.5, alpha: 1)), blend: .colorDodge) }
            restore()
        case .subtract: layer(opacity: alpha * alpha, blend: m.own, bounds: r.insetBy(dx: -1, dy: -1), filters: [m.filter!]); draw(.normal, 1); restore()
        default: draw(m.own, alpha)
        }
    }
    /// A picture with its first row at the top of a room where y goes up
    func picture(_ i: CGImage, from: CGRect? = nil, in r: CGRect, by way: ListSampling = .linear, blend: SKBlendMode, _ alpha: CGFloat, filter: ListFilter? = nil) {
        save()
        transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: r.minY + r.maxY))
        whole(r, blend, alpha) { m, alpha in
            guard let filter else { image(i, from: from, to: r, by: way, blend: m, opacity: alpha); return }
            layer(opacity: alpha, blend: m, bounds: r.insetBy(dx: -1, dy: -1), filters: [filter])
            image(i, from: from, to: r, by: way)
            restore()
        }
        restore()
    }
}

// MARK: The view

@MainActor @objc public protocol SKViewDelegate: NSObjectProtocol { @objc optional func view(_ view: SKView, shouldRenderAtTime time: TimeInterval) -> Bool }

@MainActor @preconcurrency open class SKView: UIView {
    open override class var layerClass: AnyClass { CAMetalLayer.self }
    public override init(frame: CGRect) { super.init(frame: frame); begins() }
    public required init?(coder: NSCoder) { super.init(coder: coder); begins() }
    private func begins() {
        isOpaque = true
        let hears = NotificationCenter.default
        for (n, on) in [(UIApplication.willResignActiveNotification, true), (UIApplication.didBecomeActiveNotification, false)] {
            ears.append(hears.addObserver(forName: n, object: nil, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.sleeps = on; self?.turns() } })
        }
    }
    private var ears: [any NSObjectProtocol] = [], sleeps = false
    isolated deinit { for e in ears { NotificationCenter.default.removeObserver(e) }; link?.invalidate() }

    open weak var delegate: (any SKViewDelegate)?
    open var isPaused = false { didSet { if isPaused != oldValue { turns() } } }
    open var showsFPS = false, showsNodeCount = false, showsDrawCount = false, showsQuadCount = false, showsPhysics = false, showsFields = false
    open var ignoresSiblingOrder = false, shouldCullNonVisibleNodes = true, isAsynchronous = true, allowsTransparency = false, disableDepthStencilBuffer = false
    open var preferredFramesPerSecond = 60
    /// Older ways to say so
    open var preferredFrameRate: Float { get { Float(preferredFramesPerSecond) } set { preferredFramesPerSecond = Int(newValue) } }
    open var frameInterval: Int { get { max(1, 60 / max(1, preferredFramesPerSecond)) } set { preferredFramesPerSecond = 60 / max(1, newValue) } }
    open private(set) var scene: SKScene?

    // MARK: Scenes
    private var change: (from: SKScene, how: SKTransition, since: Double?)?
    open func presentScene(_ s: SKScene?) { ends(); shows(s, nil) }
    open func presentScene(_ s: SKScene, transition t: SKTransition) { ends(); shows(s, t) }
    private func shows(_ s: SKScene?, _ t: SKTransition?) {
        guard s !== scene else { return }
        if let v = s?.view, v !== self { v.presentScene(nil) }
        let old = scene
        if let old, let t, t.duration > 0, s != nil { change = (old, t, nil) } else if let old { leaves(old) }
        scene = s
        guard let s else { turns(); return }
        s.view = self
        fits()
        s.didMove(to: self)
        turns()
        setNeedsDisplay()
    }
    private func leaves(_ s: SKScene) { s.willMove(from: self); if s !== scene || change == nil { s.view = nil }; s.rests() }
    private func ends() { guard let c = change else { return }; change = nil; leaves(c.from) }
    private func fits() { if let s = scene, s.scaleMode == .resizeFill, !bounds.isEmpty, s.size != bounds.size { let old = s.size; s.size = bounds.size; s.didChangeSize(old) } }
    open override func layoutSubviews() { super.layoutSubviews(); fits() }

    // MARK: Time
    private final class Clock: NSObject { weak var own: SKView?; @MainActor @objc func ticks(_ l: CADisplayLink) { if let own { own.ticks(l.timestamp) } else { l.invalidate() } } }
    private var link: CADisplayLink?, due = 0.0, times: [Double] = []
    open override func didMoveToWindow() { super.didMoveToWindow(); turns() }
    /// It only goes on where it can be seen.
    private func turns() {
        let on = window != nil && scene != nil && !isPaused && !sleeps
        if on, link == nil {
            let c = Clock(), l = CADisplayLink(target: c, selector: #selector(Clock.ticks(_:)))
            c.own = self
            l.add(to: .main, forMode: .common)
            link = l
        } else if !on, let l = link { l.invalidate(); link = nil; scene?.rests(); change?.from.rests() }
    }
    private func ticks(_ t: Double) {
        guard let s = scene, t >= due - 0.002 else { return }
        let fps = preferredFramesPerSecond > 0 ? preferredFramesPerSecond : 60
        if fps < 60 { due = max(due + 1 / Double(fps), t) }
        if let d = delegate?.view, !d(self, t) { return }
        times = times.filter { $0 > t - 1 } + [t]
        if let c = change {
            let from = c.since ?? t
            change?.since = from
            if t - from >= c.how.duration { ends() } else if !c.how.pausesOutgoingScene { c.from.goes(t) }
            if change != nil, c.how.pausesIncomingScene { s.rests(); return setNeedsDisplay() }
        }
        s.goes(t)
        setNeedsDisplay()
    }

    // MARK: Drawn
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        // Where no scene is, it is black.
        if !allowsTransparency, backgroundColor == nil, scene.map({ change != nil || $0.backgroundColor.cgColor.alpha < 1 || !$0.covers(bounds) }) ?? true { list.fill(.rect(bounds), .color(CGColor(gray: 0, alpha: 1))) }
        guard let s = scene else { return }
        if link != nil { Frame.plays = true }
        if let c = change { c.how.draw(c.from, s, in: bounds, c.since.map { CGFloat((CACurrentMediaTime() - $0) / c.how.duration) } ?? 0, into: list) } else { s.write(into: list, room: bounds, clear: allowsTransparency && s.backgroundColor.cgColor.alpha == 0) }
        if showsPhysics { list.save(); list.transform(s.toView); s.physicsWorld.draw(into: list); list.restore() }
        says(s, into: list)
    }
    /// The small numbers in the corner
    private func says(_ s: SKScene, into list: DisplayList) {
        var all: [String] = []
        if showsNodeCount { var n = 0; s.each { _ in n += 1 }; all.append("nodes:\(n)") }
        if showsDrawCount { all.append("draws:\(Look.drawn)") }
        if showsQuadCount { all.append("quads:\(Look.drawn)") }
        if showsFPS { all.append(String(format: "%.1f fps", Double(times.count < 2 ? 60 : Double(times.count - 1) / (times.last! - times[0])))) }
        guard !all.isEmpty else { return }
        let l = CTLineCreateWithAttributedString(NSAttributedString(string: all.joined(separator: "  "), attributes: [.font: UIFont(name: "Menlo", size: 12) ?? .monospacedSystemFont(ofSize: 12, weight: .regular), .init(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 1)]))
        let w = CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil)), r = CGRect(x: bounds.maxX - w - 8, y: bounds.maxY - 20, width: w + 4, height: 16)
        if let i = SKLabelNode.picture(r.size, UIScreen.main.scale, { c in c.textPosition = CGPoint(x: 2, y: 4); CTLineDraw(l, c) }) { list.image(i, to: r) }
    }
    /// A picture of a node with all in it, or of a part of the space that it is in
    open func texture(from n: SKNode) -> SKTexture? { texture(from: n, crop: (n as? SKScene)?.room ?? n.calculateAccumulatedFrame()) }
    open func texture(from n: SKNode, crop r: CGRect) -> SKTexture? {
        // Whole points, however little is in the last of them
        let k = UIScreen.main.scale, w = Int(r.width.rounded(.up) * k), h = Int(r.height.rounded(.up) * k), list = DisplayList()
        guard w > 0, h > 0 else { return nil }
        // What is asked for fills them.
        list.transform(CGAffineTransform(scaleX: CGFloat(w) / max(r.width, 1e-9), y: CGFloat(h) / max(r.height, 1e-9)))
        if let s = n as? SKScene { s.write(into: list, room: CGRect(origin: .zero, size: r.size)) } else {
            list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: -r.minX, ty: r.maxY))
            Look.draw([n], into: list, 1)
        }
        return SKTexture(list.image(width: w, height: h, scale: 1), points: r.size)
    }
    open func convert(_ p: CGPoint, to s: SKScene) -> CGPoint { s.view === self ? s.convertPoint(fromView: p) : p.applying(s.toRoom(bounds.size).inverted()) }
    open func convert(_ p: CGPoint, from s: SKScene) -> CGPoint { p.applying(s.view === self ? s.toView : s.toRoom(bounds.size)) }

    // MARK: Fingers
    /// Each finger belongs to who was below it at first: the node in front that wants them, or the scene.
    private var held: [ObjectIdentifier: SKNode] = [:], isTelling = false
    private func tell(_ all: Set<UITouch>, ends: Bool = false, _ f: (UIResponder, Set<UITouch>) -> Void) -> Bool {
        guard !isTelling, let s = scene else { return false }
        isTelling = true
        defer { isTelling = false }
        var some: [(SKNode, Set<UITouch>)] = []
        for t in all {
            let n = held[ObjectIdentifier(t)] ?? { let p = t.location(in: s); return s.nodes(at: p).first { $0.isUserInteractionEnabled } ?? s }()
            held[ObjectIdentifier(t)] = ends ? nil : n
            if let i = some.firstIndex(where: { $0.0 === n }) { some[i].1.insert(t) } else { some.append((n, [t])) }
        }
        for (n, t) in some where n !== s || s.isUserInteractionEnabled { f(n, t) }
        return true
    }
    open override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { if !tell(t, { $0.touchesBegan($1, with: e) }) { super.touchesBegan(t, with: e) } }
    open override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { if !tell(t, { $0.touchesMoved($1, with: e) }) { super.touchesMoved(t, with: e) } }
    open override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { if !tell(t, ends: true, { $0.touchesEnded($1, with: e) }) { super.touchesEnded(t, with: e) } }
    open override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { if !tell(t, ends: true, { $0.touchesCancelled($1, with: e) }) { super.touchesCancelled(t, with: e) } }

    /// Those nodes that are to be heard, in the order that they are in
    open override var accessibilityElements: [Any]? {
        get { if let own = super.accessibilityElements { return own }; var all: [SKNode] = []; scene?.each { if $0.isAccessibilityElement, !$0.isHidden { all.append($0) } }; return all.isEmpty ? nil : all }
        set { super.accessibilityElements = newValue }
    }
}

// MARK: From one scene to another

@_foreign public enum SKTransitionDirection: Int, Sendable { case up, down, right, left }
@MainActor @preconcurrency open class SKTransition: NSObject {
    private enum Kind { case cross, fade(UIColor), flip(across: Bool), push(SKTransitionDirection), moveIn(SKTransitionDirection), reveal(SKTransitionDirection), doors(open: Bool, across: Bool), doorway }
    private let kind: Kind, seconds: TimeInterval
    open var pausesIncomingScene = true, pausesOutgoingScene = true
    var duration: TimeInterval { seconds }
    private init(_ k: Kind, _ d: TimeInterval) { (kind, seconds) = (k, d) }
    open class func crossFade(withDuration d: TimeInterval) -> SKTransition { SKTransition(.cross, d) }
    open class func fade(withDuration d: TimeInterval) -> SKTransition { SKTransition(.fade(.black), d) }
    open class func fade(with c: UIColor, duration d: TimeInterval) -> SKTransition { SKTransition(.fade(c), d) }
    open class func flipHorizontal(withDuration d: TimeInterval) -> SKTransition { SKTransition(.flip(across: true), d) }
    open class func flipVertical(withDuration d: TimeInterval) -> SKTransition { SKTransition(.flip(across: false), d) }
    open class func push(with w: SKTransitionDirection, duration d: TimeInterval) -> SKTransition { SKTransition(.push(w), d) }
    open class func moveIn(with w: SKTransitionDirection, duration d: TimeInterval) -> SKTransition { SKTransition(.moveIn(w), d) }
    open class func reveal(with w: SKTransitionDirection, duration d: TimeInterval) -> SKTransition { SKTransition(.reveal(w), d) }
    open class func doorsOpenHorizontal(withDuration d: TimeInterval) -> SKTransition { SKTransition(.doors(open: true, across: true), d) }
    open class func doorsOpenVertical(withDuration d: TimeInterval) -> SKTransition { SKTransition(.doors(open: true, across: false), d) }
    open class func doorsCloseHorizontal(withDuration d: TimeInterval) -> SKTransition { SKTransition(.doors(open: false, across: true), d) }
    open class func doorsCloseVertical(withDuration d: TimeInterval) -> SKTransition { SKTransition(.doors(open: false, across: false), d) }
    open class func doorway(withDuration d: TimeInterval) -> SKTransition { SKTransition(.doorway, d) }
    public convenience init(ciFilter: CIFilter, duration d: TimeInterval) { unready("a change of scenes through a filter of Core Image's") }
    /// `t` goes from 0 to 1.
    func draw(_ a: SKScene, _ b: SKScene, in r: CGRect, _ t: CGFloat, into list: DisplayList) {
        let t = max(0, min(1, t)), (w, h) = (r.width, r.height)
        func moved(_ s: SKScene, _ x: CGFloat, _ y: CGFloat) { list.save(); list.clip(.rect(r)); list.transform(CGAffineTransform(translationX: x, y: y)); s.write(into: list, room: r); list.restore() }
        func way(_ d: SKTransitionDirection) -> (CGFloat, CGFloat) { switch d { case .up: (0, -h); case .down: (0, h); case .right: (w, 0); case .left: (-w, 0) } }
        /// Turned about the middle, as somebody sees it who looks from some way off
        func turned(_ s: SKScene, _ angle: CGFloat, _ across: Bool) {
            let far = 2 * max(w, h), c = cos(angle), n = sin(angle), x = r.midX, y = r.midY
            let m: [CGFloat] = across ? [c, 0, 0, 0, 1, 0, n / far, 0, 1] : [1, 0, 0, 0, c, 0, 0, n / far, 1]
            // To the middle, through it and back
            let (g, k) = (m[6], m[7]), p = [m[0] + x * g, x * k, x, y * g, m[4] + y * k, y, g, k, 1]
            list.turned(r, [p[0], p[1], p[2] - p[0] * x - p[1] * y, p[3], p[4], p[5] - p[3] * x - p[4] * y, p[6], p[7], p[8] - p[6] * x - p[7] * y])
            s.write(into: list, room: r)
            list.restore()
        }
        switch kind {
        case .cross: a.write(into: list, room: r); list.layer(opacity: t); b.write(into: list, room: r); list.restore()
        case .fade(let c): (t < 0.5 ? a : b).write(into: list, room: r); list.fill(.rect(r), .color(c.cgColor), opacity: 1 - abs(2 * t - 1))
        case .push(let d): let (x, y) = way(d); moved(a, x * t, y * t); moved(b, x * (t - 1), y * (t - 1))
        case .moveIn(let d): let (x, y) = way(d); moved(a, 0, 0); moved(b, x * (t - 1), y * (t - 1))
        case .reveal(let d): let (x, y) = way(d); moved(b, 0, 0); moved(a, x * t, y * t)
        case .flip(let across): list.fill(.rect(r), .color(CGColor(gray: 0, alpha: 1))); if t < 0.5 { turned(a, t * .pi, across) } else { turned(b, (t - 1) * .pi, across) }
        case .doors(let open, let across):
            let k = open ? t : 1 - t, (still, moves) = open ? (b, a) : (a, b)
            moved(still, 0, 0)
            for side in [-1, 1] as [CGFloat] {
                let half = across ? CGRect(x: side < 0 ? r.minX : r.midX, y: r.minY, width: w / 2, height: h) : CGRect(x: r.minX, y: side < 0 ? r.minY : r.midY, width: w, height: h / 2)
                list.save()
                list.transform(CGAffineTransform(translationX: across ? side * k * w / 2 : 0, y: across ? 0 : side * k * h / 2))
                list.clip(.rect(half)); moves.write(into: list, room: r)
                list.restore()
            }
        case .doorway:
            list.fill(.rect(r), .color(CGColor(gray: 0, alpha: 1)))
            list.save(); list.transform(CGAffineTransform(translationX: r.midX, y: r.midY).scaledBy(x: 0.5 + t / 2, y: 0.5 + t / 2).translatedBy(x: -r.midX, y: -r.midY)); b.write(into: list, room: r); list.restore()
            for side in [-1, 1] as [CGFloat] {
                list.save()
                list.transform(CGAffineTransform(translationX: side * t * w / 2, y: 0))
                list.clip(.rect(CGRect(x: side < 0 ? r.minX : r.midX, y: r.minY, width: w / 2, height: h))); a.write(into: list, room: r)
                list.restore()
            }
        }
    }
}
