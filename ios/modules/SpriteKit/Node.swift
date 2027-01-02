@_exported import UIKit
@_exported import simd
@_exported import CoreImage
@_spi(Modules) import CoreGraphics

// The tree of a scene: where nodes are, how one is found, and what they have in common.

/// What Apple's says as an exception
func breaks(_ why: String) -> Never { fatalError("*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: '\(why)'") }

/// What gives an object of the class that is asked for, or of one below it that a file names.
public protocol _FromFile: AnyObject {}
extension _FromFile where Self: SKNode {
    /// From the file of a scene or of anything else that Xcode's editor for them writes.
    @MainActor public init?(fileNamed name: String) { guard let n = Archive.node(name, Self.self) as? Self else { return nil }; self = n }
    @MainActor public init(fileNamed name: String, securelyWithClasses all: Set<AnyHashable>) throws { guard let n = Archive.node(name, Self.self) as? Self else { throw CocoaError(.fileReadNoSuchFile) }; self = n }
}

@MainActor @preconcurrency open class SKNode: UIResponder, NSCopying, NSSecureCoding, _FromFile {
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(); read(coder) }
    nonisolated open class var supportsSecureCoding: Bool { true }

    // MARK: Place
    open var position = CGPoint.zero { didSet { if position != oldValue { moved() } } }
    // Each of these is kept in four bytes, and that is what is read.
    open var zPosition: CGFloat = 0 { didSet { zPosition = CGFloat(zPosition.short) } }
    open var zRotation: CGFloat = 0 { didSet { zRotation = CGFloat(zRotation.short); if zRotation != oldValue { moved() } } }
    open var xScale: CGFloat = 1 { didSet { xScale = CGFloat(xScale.short); if xScale != oldValue { moved(); body?.grows() } } }
    open var yScale: CGFloat = 1 { didSet { yScale = CGFloat(yScale.short); if yScale != oldValue { moved(); body?.grows() } } }
    open func setScale(_ s: CGFloat) { (xScale, yScale) = (s, s) }
    open var alpha: CGFloat = 1 { didSet { alpha = CGFloat(max(0, min(1, alpha)).short) } }
    open var isHidden = false, name: String?
    /// The physics says where it is now: nobody has to be told.
    var isLed = false
    private func moved() { if !isLed { each { $0.body?.placed() } } }
    /// From its own space to that of its parent
    var matrix: CGAffineTransform {
        if zRotation == 0 { return CGAffineTransform(a: xScale, b: 0, c: 0, d: yScale, tx: position.x, ty: position.y) }
        let c = cos(zRotation), s = sin(zRotation)
        return CGAffineTransform(a: c * xScale, b: s * xScale, c: -s * yScale, d: c * yScale, tx: position.x, ty: position.y)
    }
    /// To the space of the top of its tree. What is in a scene isn't told where the scene is.
    var matrixToTop: CGAffineTransform {
        var t = CGAffineTransform.identity, n: SKNode? = self
        while let one = n, !(one is SKScene) { t = t.concatenating(one.matrix); n = one.parent }
        return t
    }
    /// The room of what it shows itself, in its own space
    var room: CGRect? { nil }
    open var frame: CGRect { room.map { matrix.isIdentity ? $0.near : $0.applying(matrix).near } ?? CGRect(origin: position, size: .zero) }
    open func calculateAccumulatedFrame() -> CGRect { whole.map { $0.applying(matrix).near } ?? CGRect(origin: position, size: .zero) }
    /// With that of all in it
    var whole: CGRect? {
        children.reduce(room) { r, c in
            guard let w = c.whole?.applying(c.matrix) else { return r }
            return r?.union(w) ?? w
        }
    }
    open func convert(_ p: CGPoint, from n: SKNode) -> CGPoint { n.convert(p, to: self) }
    open func convert(_ p: CGPoint, to n: SKNode) -> CGPoint { p.applying(matrixToTop).applying(n.matrixToTop.inverted()) }
    open func contains(_ p: CGPoint) -> Bool { calculateAccumulatedFrame().contains(p) }
    open func intersects(_ n: SKNode) -> Bool {
        guard let a = whole?.applying(matrixToTop), let b = n.whole?.applying(n.matrixToTop) else { return false }
        return a.intersects(b)
    }
    open func atPoint(_ p: CGPoint) -> SKNode { nodes(at: p).first ?? self }
    /// Those whose frame, with that of all in them, has the point: the ones in front come first.
    open func nodes(at p: CGPoint) -> [SKNode] {
        var all: [(z: CGFloat, node: SKNode)] = []
        func look(_ n: SKNode, _ p: CGPoint, _ z: CGFloat) {
            for c in n.children where !c.isHidden {
                let z = z + c.zPosition
                if c.whole != nil, c.contains(p) { all.append((z, c)) }
                if !c.children.isEmpty { look(c, p.applying(c.matrix.inverted()), z) }
            }
        }
        look(self, p, 0)
        return all.enumerated().sorted { ($0.element.z, $0.offset) > ($1.element.z, $1.offset) }.map(\.element.node)
    }

    // MARK: Tree
    open internal(set) var children: [SKNode] = []
    open internal(set) weak var parent: SKNode?
    open var scene: SKScene? { var n: SKNode? = self; while let one = n { if let s = one as? SKScene { return s }; n = one.parent }; return nil }
    open override var next: UIResponder? { parent }
    open func addChild(_ n: SKNode) { insertChild(n, at: children.count) }
    open func insertChild(_ n: SKNode, at i: Int) {
        if n.parent != nil { breaks("Attemped to add a SKNode which already has a parent: \(n)") }
        if inParentHierarchy(n) || n === self { breaks("A Node can't parent itself: \(n)") }
        children.insert(n, at: i)
        n.parent = self
        if let w = scene?.physicsWorld { n.each { $0.body?.enters(w) } }
    }
    open func removeFromParent() {
        guard let p = parent else { return }
        each { $0.body?.leaves() }
        p.children.removeAll { $0 === self }
        parent = nil
    }
    open func removeChildren(in all: [SKNode]) { for n in all where n.parent === self { n.removeFromParent() } }
    open func removeAllChildren() { for n in children { n.removeFromParent() } }
    open func move(toParent p: SKNode) {
        let t = matrixToTop.concatenating(p.matrixToTop.inverted())
        removeFromParent()
        p.addChild(self)
        (position, zRotation) = (CGPoint(x: t.tx, y: t.ty), atan2(t.b, t.a))
        let w = hypot(t.a, t.b)
        (xScale, yScale) = (w, w == 0 ? 0 : (t.a * t.d - t.b * t.c) / w)
    }
    open func inParentHierarchy(_ p: SKNode) -> Bool { var n = parent; while let one = n { if one === p { return true }; n = one.parent }; return false }
    func each(_ f: (SKNode) -> Void) { f(self); for c in children { c.each(f) } }

    // MARK: Names
    /// `a/b`, `/a` from the top, `//a` wherever it is, `..` for the parent, `*` and `[0-9]` within a name.
    private func search(_ path: String, _ found: (SKNode) -> Bool) {
        var from: SKNode = self, rest = path[...], deep = false
        if rest.hasPrefix("/") {
            while let p = from.parent { from = p }
            rest = rest.dropFirst()
            if rest.hasPrefix("/") { deep = true; rest = rest.dropFirst() }
        }
        let parts = rest.split(separator: "/", omittingEmptySubsequences: false).map(Array.init)
        /// False once nobody wants another one
        func go(_ n: SKNode, _ i: Int, _ deep: Bool) -> Bool {
            if i == parts.count { return found(n) }
            if parts[i].isEmpty { return go(n, i + 1, true) }
            if parts[i] == ["."] { return go(n, i + 1, deep) }
            if parts[i] == [".", "."] { return n.parent.map { go($0, i + 1, false) } ?? true }
            for c in n.children {
                if let name = c.name.map(Array.init) ?? (parts[i] == ["*"] ? [] : nil), Self.fits(name[...], parts[i][...]), !go(c, i + 1, false) { return false }
                if deep, !go(c, i, true) { return false }
            }
            return true
        }
        _ = go(from, 0, deep)
    }
    private static func fits(_ s: ArraySlice<Character>, _ p: ArraySlice<Character>) -> Bool {
        guard let c = p.first else { return s.isEmpty }
        if c == "*" { return fits(s, p.dropFirst()) || !s.isEmpty && fits(s.dropFirst(), p) }
        guard let k = s.first else { return false }
        guard c == "[", let end = p.firstIndex(of: "]") else { return c == k && fits(s.dropFirst(), p.dropFirst()) }
        var any = false, i = p.startIndex + 1
        while i < end {
            if i + 2 < end, p[i + 1] == "-" { any = any || (p[i] <= k && k <= p[i + 2]); i += 3 } else { any = any || p[i] == k && k != ","; i += 1 }
        }
        return any && fits(s.dropFirst(), p[(end + 1)...])
    }
    open func childNode(withName path: String) -> SKNode? { var one: SKNode?; search(path) { one = $0; return false }; return one }
    open func enumerateChildNodes(withName path: String, using block: (SKNode, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var all: [SKNode] = [], stop = ObjCBool(false)
        search(path) { all.append($0); return true }
        for n in all where !stop.boolValue { block(n, &stop) }
    }
    open subscript(name: String) -> [SKNode] { var all: [SKNode] = []; search(name) { all.append($0); return true }; return all }

    // MARK: Actions
    private var running: [Running] = []
    open var speed: CGFloat = 1 { didSet { speed = CGFloat(speed.short); pace = speed } }
    /// How fast it goes with the next picture: what an action makes of `speed` is felt with the one after that.
    private var pace: CGFloat = 1
    private(set) var rate = 1.0
    func paces(_ v: CGFloat) { let p = pace; speed = v; pace = p }
    open var isPaused = false
    open func run(_ a: SKAction) { start(a, nil, nil) }
    open func run(_ a: SKAction, completion: @escaping () -> Void) { start(a, nil, completion) }
    open func run(_ a: SKAction, withKey key: String) { start(a, key, nil) }
    open func run(_ a: SKAction) async { await withCheckedContinuation { c in run(a) { c.resume() } } }
    private func start(_ a: SKAction, _ key: String?, _ done: (() -> Void)?) { if let key { removeAction(forKey: key) }; running.append(Running(a, key, done)) }
    var allActions: [(String?, SKAction)] { running.map { ($0.key, $0.action) } }
    open func hasActions() -> Bool { !running.isEmpty }
    open func action(forKey key: String) -> SKAction? { running.first { $0.key == key }?.action }
    open func removeAction(forKey key: String) { running.removeAll { if $0.key == key { $0.isOver = true }; return $0.key == key } }
    open func removeAllActions() { for r in running { r.isOver = true }; running = [] }
    /// Goes on with its actions, and with those of all in it.
    func act(_ seconds: Double) {
        if isPaused { return }
        rate = Double(pace); pace = speed
        let t = seconds * rate
        for r in running where !r.isOver { if r.go(self, t) != nil { r.isOver = true; running.removeAll { $0 === r }; r.done?() } }
        live(t)
        for c in children where c.parent === self { c.act(t) }
    }
    /// Who does something by himself as time goes by, as particles do
    func live(_ seconds: Double) {}

    // MARK: The rest
    private(set) var body: SKPhysicsBody?
    open var physicsBody: SKPhysicsBody? {
        get { body }
        set {
            guard newValue !== body else { return }
            body?.leaves()
            body?.isLeft()
            newValue?.holder?.physicsBody = nil
            body = newValue
            body?.belongs(to: self)
            if let w = scene?.physicsWorld { body?.enters(w) }
        }
    }
    open var constraints: [SKConstraint]?, reachConstraints: SKReachConstraints?
    open var userData: NSMutableDictionary?, attributeValues: [String: SKAttributeValue] = [:], focusBehavior = SKNodeFocusBehavior.none
    open var isUserInteractionEnabled = false
    open func setValue(_ v: SKAttributeValue, forAttribute k: String) { attributeValues[k] = v }
    open func value(forAttributeNamed k: String) -> SKAttributeValue? { attributeValues[k] }
    open func isEqual(to n: SKNode) -> Bool { self === n }

    /// Draws what it shows itself, in its own space, where y goes up. Nil in `shows` for those that have nothing.
    func paint(_ list: DisplayList, _ alpha: CGFloat) {}
    var shows: Bool { false }
    /// What is in it is drawn by itself and laid down as one.
    var isApart: Bool { false }

    /// A class of an app's gives what it has to `init(coder:)`.
    open func copy(with zone: NSZone? = nil) -> Any { let n = type(of: self).init(coder: Blank())!; n.take(self); return n }
    func take(_ o: SKNode) {
        (position, zPosition, zRotation, xScale, yScale, alpha, isHidden, name) = (o.position, o.zPosition, o.zRotation, o.xScale, o.yScale, o.alpha, o.isHidden, o.name)
        (speed, isPaused, isUserInteractionEnabled, attributeValues, focusBehavior) = (o.speed, o.isPaused, o.isUserInteractionEnabled, o.attributeValues, o.focusBehavior)
        (constraints, reachConstraints, userData) = (o.constraints, o.reachConstraints, o.userData?.mutableCopy() as? NSMutableDictionary)
        running = o.running.map { Running($0.action, $0.key, nil) }
        physicsBody = o.body?.copy() as? SKPhysicsBody
        for c in o.children { addChild(c.copy() as! SKNode) }
    }
    open func encode(with c: NSCoder) { write(c) }
    /// What it says of itself after its name
    var about: String { "\(aboutPlace) scale:{\(two(xScale)), \(two(yScale))} \(aboutRoom)" }
    var aboutPlace: String { "position:\(NSCoder.string(for: position))" }
    var aboutRoom: String { "accumulatedFrame:\(NSCoder.string(for: calculateAccumulatedFrame()))" }
    open override var description: String { "<\(NSStringFromClass(type(of: self)))> name:'\(name ?? "(null)")' \(about)" }

    // MARK: For who listens to the screen
    private var heardAt: CGRect?
    open override var accessibilityFrame: CGRect {
        get { heardAt ?? scene?.view.map { v in UIAccessibility.convertToScreenCoordinates((whole ?? .zero).applying(matrixToTop).applying(scene!.toView), in: v) } ?? .zero }
        set { heardAt = newValue }
    }
}
extension CGRect {
    /// As Apple's gives rooms: to the thousandth, and no finer than a small number has it.
    var near: CGRect { func k(_ v: CGFloat) -> CGFloat { CGFloat(Float((v * 1000).rounded() / 1000)) }; return CGRect(x: k(minX), y: k(minY), width: k(width), height: k(height)) }
}
extension UIColor {
    /// White and nothing, as colours with three parts
    static let paper = UIColor(red: 1, green: 1, blue: 1, alpha: 1), bare = UIColor(red: 0, green: 0, blue: 0, alpha: 0), unseen = UIColor(red: 1, green: 1, blue: 1, alpha: 0)
}
func two(_ v: CGFloat) -> String { String(format: "%.2f", Double(v)) }

@_foreign public enum SKNodeFocusBehavior: Int, Sendable { case none, occluding, focusable }
@_foreign public enum SKBlendMode: Int, Sendable { case alpha, add, subtract, multiply, multiplyX2, screen, replace, multiplyAlpha }
@_foreign public enum SKSceneScaleMode: Int, Sendable { case fill, aspectFill, aspectFit, resizeFill }

extension UITouch {
    @MainActor public func location(in n: SKNode) -> CGPoint { place(n, location(in: nil as UIView?)) }
    @MainActor public func previousLocation(in n: SKNode) -> CGPoint { place(n, previousLocation(in: nil as UIView?)) }
    private func place(_ n: SKNode, _ p: CGPoint) -> CGPoint { guard let s = n.scene, let v = s.view else { return .zero }; return s.convert(s.convertPoint(fromView: v.convert(p, from: nil)), to: n) }
}

/// Numbers for a shader
open class SKAttributeValue: NSObject, NSSecureCoding {
    private var own: [Float] = []
    public override init() {}
    public init(float: Float) { own = [float] }
    public init(vectorFloat2 v: SIMD2<Float>) { own = [v.x, v.y] }
    public init(vectorFloat3 v: SIMD3<Float>) { own = [v.x, v.y, v.z] }
    public init(vectorFloat4 v: SIMD4<Float>) { own = [v.x, v.y, v.z, v.w] }
    public required init?(coder c: NSCoder) { own = (0..<4).map { c.decodeFloat(forKey: "\($0)") } }
    public func encode(with c: NSCoder) { for (i, v) in own.enumerated() { c.encode(v, forKey: "\(i)") } }
    public class var supportsSecureCoding: Bool { true }
    private func at(_ i: Int) -> Float { i < own.count ? own[i] : 0 }
    open var floatValue: Float { get { at(0) } set { own = [newValue] } }
    open var vectorFloat2Value: SIMD2<Float> { get { SIMD2(at(0), at(1)) } set { own = [newValue.x, newValue.y] } }
    open var vectorFloat3Value: SIMD3<Float> { get { SIMD3(at(0), at(1), at(2)) } set { own = [newValue.x, newValue.y, newValue.z] } }
    open var vectorFloat4Value: SIMD4<Float> { get { SIMD4(at(0), at(1), at(2), at(3)) } set { own = [newValue.x, newValue.y, newValue.z, newValue.w] } }
}
