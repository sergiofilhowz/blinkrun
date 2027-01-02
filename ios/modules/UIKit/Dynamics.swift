import QuartzCore
import CoreGraphics

// UIKit Dynamics: an animator that lets views fall, swing, snap and hit each other, and the behaviours that say how. What moves them is in Bodies.swift.

@_foreign public nonisolated enum UIDynamicItemCollisionBoundsType: UInt, Sendable { case rectangle, ellipse, path }
@MainActor @preconcurrency public protocol UIDynamicItem: NSObjectProtocol {
    var center: CGPoint { get set }
    var bounds: CGRect { get }
    var transform: CGAffineTransform { get set }
    var collisionBoundsType: UIDynamicItemCollisionBoundsType { get }
    var collisionBoundingPath: UIBezierPath { get }
}
extension UIDynamicItem {
    public var collisionBoundsType: UIDynamicItemCollisionBoundsType { .rectangle }
    public var collisionBoundingPath: UIBezierPath { UIBezierPath(rect: CGRect(x: -bounds.width / 2, y: -bounds.height / 2, width: bounds.width, height: bounds.height)) }
}
/// Several that are one
@MainActor @preconcurrency open class UIDynamicItemGroup: NSObject, UIDynamicItem {
    public let items: [any UIDynamicItem]
    private let room: CGRect
    private var offs: [(CGPoint, CGAffineTransform)]
    public init(items: [any UIDynamicItem]) {
        self.items = items
        let r = items.reduce(CGRect.null) { $0.union(CGRect(x: $1.center.x - $1.bounds.width / 2, y: $1.center.y - $1.bounds.height / 2, width: $1.bounds.width, height: $1.bounds.height)) }
        (room, center) = (r, CGPoint(x: r.midX, y: r.midY))
        offs = items.map { (CGPoint(x: $0.center.x - r.midX, y: $0.center.y - r.midY), $0.transform) }
        super.init()
    }
    open var center: CGPoint { didSet { spread() } }
    open var bounds: CGRect { CGRect(origin: .zero, size: room.size) }
    open var transform = CGAffineTransform.identity { didSet { spread() } }
    private func spread() { for (i, (o, t)) in zip(items, offs) { let p = o.applying(transform); i.center = CGPoint(x: center.x + p.x, y: center.y + p.y); i.transform = t.concatenating(transform) } }
}

@MainActor @preconcurrency open class UIDynamicBehavior: NSObject {
    public override init() { super.init() }
    open private(set) var childBehaviors: [UIDynamicBehavior] = []
    open func addChildBehavior(_ b: UIDynamicBehavior) { childBehaviors.append(b); if let dynamicAnimator { b.goes(to: dynamicAnimator); dynamicAnimator.wakes() } }
    open func removeChildBehavior(_ b: UIDynamicBehavior) { childBehaviors.removeAll { $0 === b }; b.goes(to: nil); dynamicAnimator?.wakes() }
    /// Called with every picture
    open var action: (() -> Void)?
    open func willMove(to dynamicAnimator: UIDynamicAnimator?) {}
    open internal(set) weak var dynamicAnimator: UIDynamicAnimator?
    final func goes(to a: UIDynamicAnimator?) { willMove(to: a); dynamicAnimator = a; if a != nil { joins() }; childBehaviors.forEach { $0.goes(to: a) } }
    final var whole: [UIDynamicBehavior] { [self] + childBehaviors.flatMap(\.whole) }
    /// What it speaks of, how it ties them for one step, and what it does to them before it
    var about: [any UIDynamicItem] { [] }
    func joins() {}
    func acts(_ a: UIDynamicAnimator) {}
    func ties(_ a: UIDynamicAnimator) -> [Tie] { [] }
    /// As long as it does something nothing comes to rest.
    var isBusy: Bool { false }
    final func changed() { dynamicAnimator?.wakes() }
}

@MainActor @preconcurrency public protocol UIDynamicAnimatorDelegate: NSObjectProtocol {
    func dynamicAnimatorWillResume(_ a: UIDynamicAnimator)
    func dynamicAnimatorDidPause(_ a: UIDynamicAnimator)
}
extension UIDynamicAnimatorDelegate { public func dynamicAnimatorWillResume(_ a: UIDynamicAnimator) {}; public func dynamicAnimatorDidPause(_ a: UIDynamicAnimator) {} }

@MainActor @preconcurrency open class UIDynamicAnimator: NSObject {
    open private(set) weak var referenceView: UIView?
    private weak var layout: UICollectionViewLayout?
    open weak var delegate: (any UIDynamicAnimatorDelegate)?
    open private(set) var behaviors: [UIDynamicBehavior] = [], isRunning = false, elapsedTime: TimeInterval = 0
    private let world = World()
    private var bodies: [(item: any UIDynamicItem, body: Body)] = [], steps = 0, from: CFTimeInterval?, had = 0.0, link: CADisplayLink?
    /// So that the link doesn't keep it
    private final class Clock: NSObject { weak var own: UIDynamicAnimator?; @MainActor @objc func ticks(_ l: CADisplayLink) { if let own { own.ticks(l.timestamp) } else { l.invalidate() } } }
    public init(referenceView: UIView) { self.referenceView = referenceView; super.init() }
    public init(collectionViewLayout: UICollectionViewLayout) { layout = collectionViewLayout; super.init() }
    public override init() { super.init() }
    open func addBehavior(_ b: UIDynamicBehavior) { guard !behaviors.contains(where: { $0 === b }) else { return }; behaviors.append(b); b.goes(to: self); wakes() }
    open func removeBehavior(_ b: UIDynamicBehavior) { guard behaviors.contains(where: { $0 === b }) else { return }; behaviors.removeAll { $0 === b }; b.goes(to: nil); wakes() }
    open func removeAllBehaviors() { let all = behaviors; behaviors = []; for b in all { b.goes(to: nil) }; if !all.isEmpty { wakes() } }
    open func items(in r: CGRect) -> [any UIDynamicItem] { bodies.map(\.item).filter { CGRect(x: $0.center.x - $0.bounds.width / 2, y: $0.center.y - $0.bounds.height / 2, width: $0.bounds.width, height: $0.bounds.height).intersects(r) } }
    // Of a layout whose places it moves: what of them it has
    private func own(_ k: UICollectionView.ElementCategory, _ kind: String?, _ i: IndexPath) -> UICollectionViewLayoutAttributes? { bodies.lazy.compactMap { $0.item as? UICollectionViewLayoutAttributes }.first { $0.indexPath == i && $0.representedElementCategory == k && $0.representedElementKind == kind } }
    open func layoutAttributesForCell(at i: IndexPath) -> UICollectionViewLayoutAttributes? { own(.cell, nil, i) }
    open func layoutAttributesForSupplementaryView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { own(.supplementaryView, k, i) }
    open func layoutAttributesForDecorationView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { own(.decorationView, k, i) }
    /// Where somebody else put it, it stays only if that is said.
    open func updateItem(usingCurrentState i: any UIDynamicItem) { if let b = bodies.first(where: { $0.item === i })?.body { Self.place(b, i); wakes() } }
    private static func place(_ b: Body, _ i: any UIDynamicItem) {
        (b.at, b.angle, b.area) = (Vec(i.center), Double(atan2(i.transform.b, i.transform.a)), i.bounds.size)
        let w = Double(i.bounds.width) / 2, h = Double(i.bounds.height) / 2
        b.radius = 0
        switch i.collisionBoundsType {
        case .rectangle: b.corners = [Vec(-w, -h), Vec(w, -h), Vec(w, h), Vec(-w, h)]
        case .ellipse where w == h: (b.corners, b.radius) = ([Vec(0, 0)], w)
        case .ellipse: b.corners = (0..<24).map { let a = Double($0) * .pi / 12; return Vec(w * cos(a), h * sin(a)) }
        case .path: b.corners = hull(i.collisionBoundingPath.cgPath.corners)
        }
    }
    /// The smallest shape without a dent around these
    private static func hull(_ all: [CGPoint]) -> [Vec] {
        let p = all.map { Vec($0) }.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
        guard p.count > 2 else { return p }
        func half(_ p: [Vec]) -> [Vec] { var h: [Vec] = []; for q in p { while h.count > 1, (h[h.count - 1] - h[h.count - 2]).cross(q - h[h.count - 1]) <= 0 { h.removeLast() }; h.append(q) }; h.removeLast(); return h }
        return half(p) + half(p.reversed())
    }
    final func body(_ i: any UIDynamicItem) -> Body {
        if let one = bodies.first(where: { $0.item === i }) { return one.body }
        let b = Body(at: Vec(i.center), angle: 0, size: i.bounds.size)
        Self.place(b, i)
        bodies.append((i, b))
        return b
    }
    final var all: [UIDynamicBehavior] { behaviors.flatMap(\.whole) }
    final func wakes() {
        for (_, b) in bodies { b.rests = 0 }
        guard !isRunning else { return }
        isRunning = true
        delegate?.dynamicAnimatorWillResume(self)
        let c = Clock(), l = CADisplayLink(target: c, selector: #selector(Clock.ticks(_:)))
        c.own = self
        (link, from) = (l, nil)
        l.add(to: .main, forMode: .common)
    }
    private func pauses() {
        isRunning = false
        link?.invalidate()
        link = nil
        (had, steps) = (elapsedTime, 0)
        delegate?.dynamicAnimatorDidPause(self)
    }
    private func ticks(_ t: CFTimeInterval) {
        let from = self.from ?? t
        self.from = from
        elapsedTime = had + t - from
        let all = all, spoken = all.flatMap(\.about)
        bodies.removeAll { b in !spoken.contains { $0 === b.item } }
        for i in spoken { _ = body(i) }
        // The first picture shows one step, and each of the others two more.
        let to = Int(((t - from) * 120).rounded()) - 1
        if to - steps > 24 { steps = to - 24 }
        while steps < to { steps += 1; step(all) }
        for (i, b) in bodies where b.light > 0 { shows(i, b) }
        for b in all { b.action?() }
        layout?.invalidateLayout()
        let busy = all.contains(where: \.isBusy)
        if all.isEmpty || !busy && !bodies.isEmpty && bodies.allSatisfy({ $0.body.rests >= 0.5 }) { pauses() }
    }
    private func shows(_ i: any UIDynamicItem, _ b: Body) {
        let px = max(1, Double(referenceView?.traitCollection.displayScale ?? UIScreen.main.scale)), p = CGPoint(x: (b.at.x * px).rounded() / px, y: (b.at.y * px).rounded() / px)
        if i.center != p { i.center = p }
        if b.loose > 0 { let a = Double(atan2(i.transform.b, i.transform.a)); if abs(a - b.angle) > 1e-6 { i.transform = CGAffineTransform(rotationAngle: b.angle) } }
    }
    private func step(_ all: [UIDynamicBehavior]) {
        for (_, b) in bodies { (b.push, b.torque) = (Vec(0, 0), 0); (b.friction, b.bounce, b.density, b.resists, b.resistsTurn, b.charge, b.isHeld, b.turns) = (0.2, 0.2, 1, 0.1, 0.1, 0, false, true) }
        for b in all { (b as? UIDynamicItemBehavior)?.says(self) }
        for (_, b) in bodies { b.weigh() }
        for b in all { b.acts(self) }
        let hits = all.compactMap { $0 as? UICollisionBehavior }
        var pairs: [(Body, Body, ObjectIdentifier)] = [], edged: [(Body, ObjectIdentifier)] = [], edges: [Edge] = []
        for h in hits {
            let own = h.items.map { body($0) }, id = ObjectIdentifier(h)
            if h.collisionMode.contains(.items) { for i in own.indices { for j in own.indices.dropFirst(i + 1) { pairs.append((own[i], own[j], id)) } } }
            if h.collisionMode.contains(.boundaries) { let e = h.edges(referenceView?.bounds ?? layout?.collectionView?.bounds); if !e.isEmpty { edges += e; edged += own.map { ($0, id) } } }
        }
        let was = world.meets
        world.go(bodies.map(\.body), ties: all.flatMap { $0.ties(self) }, edges: edges, pairs: pairs, of: edged)
        for h in hits where h.collisionDelegate != nil { h.hears(was, world.meets) { id in bodies.first { ObjectIdentifier($0.body) == id }?.item } }
    }
}

// MARK: What it may be told

@MainActor @preconcurrency open class UIGravityBehavior: UIDynamicBehavior {
    open private(set) var items: [any UIDynamicItem]
    public init(items: [any UIDynamicItem]) { self.items = items; super.init() }
    open func addItem(_ i: any UIDynamicItem) { items.append(i); changed() }
    open func removeItem(_ i: any UIDynamicItem) { items.removeAll { $0 === i }; changed() }
    /// 1 is a thousand points a second more in every second.
    open var gravityDirection = CGVector(dx: 0, dy: 1) { didSet { changed() } }
    open var angle: CGFloat { get { atan2(gravityDirection.dy, gravityDirection.dx) } set { setAngle(newValue, magnitude: magnitude) } }
    open var magnitude: CGFloat { get { hypot(gravityDirection.dx, gravityDirection.dy) } set { setAngle(angle, magnitude: newValue) } }
    open func setAngle(_ a: CGFloat, magnitude m: CGFloat) { gravityDirection = CGVector(dx: cos(a) * m, dy: sin(a) * m) }
    override var about: [any UIDynamicItem] { items }
    override func acts(_ a: UIDynamicAnimator) { for i in items { let b = a.body(i); b.push = b.push + Vec(gravityDirection.dx, gravityDirection.dy) * (1000 * b.weight) } }
}

@MainActor @preconcurrency open class UIPushBehavior: UIDynamicBehavior {
    @_foreign public nonisolated enum Mode: Int, Sendable { case continuous, instantaneous }
    open private(set) var items: [any UIDynamicItem]
    public let mode: Mode
    public init(items: [any UIDynamicItem], mode: Mode) { (self.items, self.mode) = (items, mode); super.init() }
    open func addItem(_ i: any UIDynamicItem) { items.append(i); changed() }
    open func removeItem(_ i: any UIDynamicItem) { items.removeAll { $0 === i }; changed() }
    /// One that pushes once is off again when it did.
    open var active = true { didSet { if active { changed() } } }
    open var pushDirection = CGVector.zero { didSet { changed() } }
    open var angle: CGFloat { get { atan2(pushDirection.dy, pushDirection.dx) } set { setAngle(newValue, magnitude: magnitude) } }
    open var magnitude: CGFloat { get { hypot(pushDirection.dx, pushDirection.dy) } set { setAngle(angle, magnitude: newValue) } }
    open func setAngle(_ a: CGFloat, magnitude m: CGFloat) { pushDirection = CGVector(dx: cos(a) * m, dy: sin(a) * m) }
    private var offs: [(any UIDynamicItem, UIOffset)] = []
    open func targetOffsetFromCenter(for i: any UIDynamicItem) -> UIOffset { offs.first { $0.0 === i }?.1 ?? .zero }
    open func setTargetOffsetFromCenter(_ o: UIOffset, for i: any UIDynamicItem) { offs.removeAll { $0.0 === i }; offs.append((i, o)) }
    override var about: [any UIDynamicItem] { items }
    override func acts(_ a: UIDynamicAnimator) {
        guard active else { return }
        for i in items {
            let b = a.body(i), o = targetOffsetFromCenter(for: i), r = Vec(o.horizontal, o.vertical).turned(cos(b.angle), sin(b.angle)), p = Vec(pushDirection.dx, pushDirection.dy) * 100
            if mode == .instantaneous { b.v = b.v + p * b.light; b.spin += b.loose * r.cross(p) } else { b.push = b.push + p; b.torque += r.cross(p) }
        }
        if mode == .instantaneous { active = false }
    }
    override var isBusy: Bool { active && mode == .continuous && pushDirection != .zero }
}

@MainActor @preconcurrency open class UIDynamicItemBehavior: UIDynamicBehavior {
    open private(set) var items: [any UIDynamicItem]
    public init(items: [any UIDynamicItem] = []) { self.items = items; super.init() }
    open func addItem(_ i: any UIDynamicItem) { items.append(i); joins(); changed() }
    open func removeItem(_ i: any UIDynamicItem) { items.removeAll { $0 === i }; changed() }
    open var elasticity: CGFloat = 0.2 { didSet { heard[0] = true } }
    open var friction: CGFloat = 0.2 { didSet { heard[1] = true } }
    open var density: CGFloat = 1 { didSet { heard[2] = true } }
    open var resistance: CGFloat = 0.1 { didSet { heard[3] = true } }
    open var angularResistance: CGFloat = 0.1 { didSet { heard[4] = true } }
    open var charge: CGFloat = 0 { didSet { heard[5] = true } }
    open var isAnchored = false { didSet { heard[6] = true; changed() } }
    open var allowsRotation = true { didSet { heard[7] = true } }
    /// Only what was said counts, where several speak of one.
    private var heard = [Bool](repeating: false, count: 8), early: [(any UIDynamicItem, Vec, Double)] = []
    final func says(_ a: UIDynamicAnimator) {
        for i in items {
            let b = a.body(i)
            if heard[0] { b.bounce = elasticity }; if heard[1] { b.friction = friction }; if heard[2] { b.density = density }; if heard[3] { b.resists = resistance }
            if heard[4] { b.resistsTurn = angularResistance }; if heard[5] { b.charge = charge }; if heard[6] { b.isHeld = isAnchored; if isAnchored { (b.v, b.spin) = (Vec(0, 0), 0) } }; if heard[7] { b.turns = allowsRotation; if !allowsRotation { b.spin = 0 } }
        }
    }
    override var about: [any UIDynamicItem] { items }
    override func joins() { guard let a = dynamicAnimator else { return }; let all = early; early = []; for (i, v, w) in all { let b = a.body(i); (b.v, b.spin) = (b.v + v, b.spin + w) } }
    private func adds(_ i: any UIDynamicItem, _ v: Vec, _ w: Double) { early.append((i, v, w)); if dynamicAnimator != nil { joins(); changed() } }
    open func addLinearVelocity(_ v: CGPoint, for i: any UIDynamicItem) { adds(i, Vec(v), 0) }
    open func linearVelocity(for i: any UIDynamicItem) -> CGPoint { guard let a = dynamicAnimator else { return early.filter { $0.0 === i }.reduce(.zero) { CGPoint(x: $0.x + $1.1.x, y: $0.y + $1.1.y) } }; let v = a.body(i).v; return CGPoint(x: v.x, y: v.y) }
    open func addAngularVelocity(_ v: CGFloat, for i: any UIDynamicItem) { adds(i, Vec(0, 0), Double(v)) }
    open func angularVelocity(for i: any UIDynamicItem) -> CGFloat { guard let a = dynamicAnimator else { return early.filter { $0.0 === i }.reduce(0) { $0 + CGFloat($1.2) } }; return CGFloat(a.body(i).spin) }
}

@MainActor @preconcurrency open class UISnapBehavior: UIDynamicBehavior {
    private let item: any UIDynamicItem
    open var snapPoint: CGPoint { didSet { changed() } }
    open var damping: CGFloat = 0.5 { didSet { changed() } }
    public init(item: any UIDynamicItem, snapTo p: CGPoint) { (self.item, snapPoint) = (item, p); super.init() }
    override var about: [any UIDynamicItem] { [item] }
    /// A spring at each corner, to where that corner is to be
    override func ties(_ a: UIDynamicAnimator) -> [Tie] {
        let b = a.body(item), w = Double(b.area.width) / 2, h = Double(b.area.height) / 2, c = cos(b.angle), s = sin(b.angle), k = max(0, min(1, Double(damping)))
        let f = k < 0.5 ? 4 + k : 4.5 + (k - 0.5) * 5.5, z = k < 0.5 ? 1.4 * k : 0.7 + (k - 0.5) * 2.6
        return [(-w, -h), (w, -h), (w, h), (-w, h)].map { o in
            let own = Vec(o.0, o.1), r = own.turned(c, s), d = b.at + r - Vec(snapPoint) - own, l = d.long
            return Tie(nil, b, along: l > 0.75 ? d * (1 / l) : Vec(0, 0), Vec(0, 0), r, off: l, springs: (f, z))
        }
    }
}

@MainActor @preconcurrency open class UIAttachmentBehavior: UIDynamicBehavior {
    @_foreign public nonisolated enum AttachmentType: Int, Sendable { case items, anchor }
    private enum Kind { case rod, rope, fixed, pin, slide(CGVector) }
    private let kind: Kind, offs: [UIOffset], meets: CGPoint?
    open private(set) var items: [any UIDynamicItem]
    public let attachedBehaviorType: AttachmentType
    open var anchorPoint: CGPoint { didSet { changed() } }
    private var said: CGFloat?, own: CGFloat = 0
    /// How long it is: as far as they are from each other when it begins, if nobody says it.
    open var length: CGFloat { get { said ?? own } set { said = newValue; changed() } }
    open var damping: CGFloat = 0 { didSet { changed() } }
    open var frequency: CGFloat = 0 { didSet { changed() } }
    open var frictionTorque: CGFloat = 0 { didSet { changed() } }
    open var attachmentRange = UIFloatRange.infinite { didSet { changed() } }
    private init(_ k: Kind, _ i: [any UIDynamicItem], _ o: [UIOffset], anchor: CGPoint?, meets m: CGPoint? = nil) { (kind, items, offs, attachedBehaviorType, anchorPoint, meets) = (k, i, o, anchor == nil ? .items : .anchor, anchor ?? .zero, m); super.init() }
    public convenience init(item: any UIDynamicItem, attachedToAnchor p: CGPoint) { self.init(.rod, [item], [.zero], anchor: p) }
    public convenience init(item: any UIDynamicItem, offsetFromCenter o: UIOffset, attachedToAnchor p: CGPoint) { self.init(.rod, [item], [o], anchor: p) }
    public convenience init(item a: any UIDynamicItem, attachedTo b: any UIDynamicItem) { self.init(.rod, [a, b], [.zero, .zero], anchor: nil) }
    public convenience init(item a: any UIDynamicItem, offsetFromCenter o: UIOffset, attachedTo b: any UIDynamicItem, offsetFromCenter p: UIOffset) { self.init(.rod, [a, b], [o, p], anchor: nil) }
    public class func slidingAttachment(with a: any UIDynamicItem, attachedTo b: any UIDynamicItem, attachmentAnchor p: CGPoint, axisOfTranslation v: CGVector) -> UIAttachmentBehavior { UIAttachmentBehavior(.slide(v), [a, b], [.zero, .zero], anchor: nil, meets: p) }
    public class func slidingAttachment(with a: any UIDynamicItem, attachmentAnchor p: CGPoint, axisOfTranslation v: CGVector) -> UIAttachmentBehavior { UIAttachmentBehavior(.slide(v), [a], [.zero], anchor: p, meets: p) }
    public class func limitAttachment(with a: any UIDynamicItem, offsetFromCenter o: UIOffset, attachedTo b: any UIDynamicItem, offsetFromCenter p: UIOffset) -> UIAttachmentBehavior { UIAttachmentBehavior(.rope, [a, b], [o, p], anchor: nil) }
    public class func fixedAttachment(with a: any UIDynamicItem, attachedTo b: any UIDynamicItem, attachmentAnchor p: CGPoint) -> UIAttachmentBehavior { UIAttachmentBehavior(.fixed, [a, b], [.zero, .zero], anchor: nil, meets: p) }
    public class func pinAttachment(with a: any UIDynamicItem, attachedTo b: any UIDynamicItem, attachmentAnchor p: CGPoint) -> UIAttachmentBehavior { UIAttachmentBehavior(.pin, [a, b], [.zero, .zero], anchor: nil, meets: p) }
    override var about: [any UIDynamicItem] { items }
    /// Where the two hold each other, each by its own measure, and how they were turned to each other
    private var held: (Vec, Vec, Double)?
    override func joins() {
        guard let a = dynamicAnimator else { return }
        let b = items.map { a.body($0) }
        if let meets { let p = Vec(meets); held = ((p - b[0].at).turned(cos(b[0].angle), -sin(b[0].angle)), b.count > 1 ? (p - b[1].at).turned(cos(b[1].angle), -sin(b[1].angle)) : p, (b.count > 1 ? b[1].angle : 0) - b[0].angle) }
        let (p, q, _, _) = ends(b)
        own = CGFloat((p - q).long)
    }
    private func ends(_ b: [Body]) -> (Vec, Vec, Vec, Vec) {
        func at(_ i: Int) -> (Vec, Vec) { let r = (held.map { i == 0 ? $0.0 : $0.1 } ?? Vec(offs[i].horizontal, offs[i].vertical)).turned(cos(b[i].angle), sin(b[i].angle)); return (b[i].at + r, r) }
        let (p, r) = at(0), (q, s) = b.count > 1 ? at(1) : (Vec(anchorPoint), Vec(0, 0))
        return (p, q, r, s)
    }
    override func ties(_ a: UIDynamicAnimator) -> [Tie] {
        let b = items.map { a.body($0) }, (p, q, r, s) = ends(b), other = b.count > 1 ? b[1] : nil, d = p - q, l = d.long, one = b[0]
        var all: [Tie] = []
        let spring = frequency > 0 ? (Double(frequency), Double(damping)) : nil
        func turn(_ t: inout [Tie]) { t.append(Tie(other, one, along: nil, Vec(0, 0), Vec(0, 0), off: one.angle - (other?.angle ?? 0) + (held?.2 ?? 0), springs: spring)) }
        switch kind {
        case .rod: if l > 1e-6 { all.append(Tie(other, one, along: d * (1 / l), s, r, off: l - Double(length), springs: spring)) }
        case .rope: if l > Double(length) { var t = Tie(other, one, along: d * (1 / l), s, r, off: l - Double(length)); t.high = 0; all.append(t) }
        case .pin, .fixed:
            for u in [Vec(1, 0), Vec(0, 1)] { all.append(Tie(other, one, along: u, s, r, off: u.dot(d))) }
            if case .fixed = kind { turn(&all) }
        case .slide(let v):
            let w = Vec(v.dx, v.dy), u = (w * (1 / max(w.long, 1e-9))).turned(cos(other?.angle ?? 0), sin(other?.angle ?? 0)), n = Vec(-u.y, u.x), far = u.dot(d)
            all.append(Tie(other, one, along: n, s, r, off: n.dot(d)))
            turn(&all)
            if far < Double(attachmentRange.minimum) { var t = Tie(other, one, along: u, s, r, off: far - Double(attachmentRange.minimum)); t.low = 0; all.append(t) }
            if far > Double(attachmentRange.maximum) { var t = Tie(other, one, along: u, s, r, off: far - Double(attachmentRange.maximum)); t.high = 0; all.append(t) }
        }
        if frictionTorque > 0 { var t = Tie(other, one, along: nil, Vec(0, 0), Vec(0, 0), off: 0); (t.low, t.high) = (-Double(frictionTorque) * 10_000 * World.step, Double(frictionTorque) * 10_000 * World.step); all.append(t) }
        return all
    }
}
@_foreign public struct UIFloatRange: Equatable, Sendable {
    public var minimum: CGFloat, maximum: CGFloat
    public init() { (minimum, maximum) = (0, 0) }
    public init(minimum: CGFloat, maximum: CGFloat) { (self.minimum, self.maximum) = (minimum, maximum) }
    public static let zero = UIFloatRange(), infinite = UIFloatRange(minimum: -.infinity, maximum: .infinity)
    public var isInfinite: Bool { self == .infinite }
}

@MainActor @preconcurrency public protocol UICollisionBehaviorDelegate: NSObjectProtocol {
    func collisionBehavior(_ b: UICollisionBehavior, beganContactFor i: any UIDynamicItem, with o: any UIDynamicItem, at p: CGPoint)
    func collisionBehavior(_ b: UICollisionBehavior, endedContactFor i: any UIDynamicItem, with o: any UIDynamicItem)
    func collisionBehavior(_ b: UICollisionBehavior, beganContactFor i: any UIDynamicItem, withBoundaryIdentifier id: (any NSCopying)?, at p: CGPoint)
    func collisionBehavior(_ b: UICollisionBehavior, endedContactFor i: any UIDynamicItem, withBoundaryIdentifier id: (any NSCopying)?)
}
extension UICollisionBehaviorDelegate {
    public func collisionBehavior(_ b: UICollisionBehavior, beganContactFor i: any UIDynamicItem, with o: any UIDynamicItem, at p: CGPoint) {}
    public func collisionBehavior(_ b: UICollisionBehavior, endedContactFor i: any UIDynamicItem, with o: any UIDynamicItem) {}
    public func collisionBehavior(_ b: UICollisionBehavior, beganContactFor i: any UIDynamicItem, withBoundaryIdentifier id: (any NSCopying)?, at p: CGPoint) {}
    public func collisionBehavior(_ b: UICollisionBehavior, endedContactFor i: any UIDynamicItem, withBoundaryIdentifier id: (any NSCopying)?) {}
}
@MainActor @preconcurrency open class UICollisionBehavior: UIDynamicBehavior {
    @_foreign public nonisolated struct Mode: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let items = Mode(rawValue: 1), boundaries = Mode(rawValue: 2), everything = Mode(rawValue: .max)
    }
    open private(set) var items: [any UIDynamicItem]
    public init(items: [any UIDynamicItem]) { self.items = items; super.init() }
    open func addItem(_ i: any UIDynamicItem) { items.append(i); changed() }
    open func removeItem(_ i: any UIDynamicItem) { items.removeAll { $0 === i }; changed() }
    open var collisionMode = Mode.everything { didSet { changed() } }
    open var translatesReferenceBoundsIntoBoundary = false { didSet { insets = .zero; changed() } }
    open func setTranslatesReferenceBoundsIntoBoundary(with i: UIEdgeInsets) { translatesReferenceBoundsIntoBoundary = true; insets = i }
    open weak var collisionDelegate: (any UICollisionBehaviorDelegate)?
    private var insets = UIEdgeInsets.zero, own: [(id: any NSCopying, path: UIBezierPath)] = []
    private static func key(_ id: (any NSCopying)?) -> AnyHashable? { id.map { ($0 as? AnyHashable) ?? AnyHashable(ObjectIdentifier($0 as AnyObject)) } }
    open func addBoundary(withIdentifier id: any NSCopying, for p: UIBezierPath) { removeBoundary(withIdentifier: id); own.append((id, p)); changed() }
    open func addBoundary(withIdentifier id: any NSCopying, from a: CGPoint, to b: CGPoint) { let p = UIBezierPath(); p.move(to: a); p.addLine(to: b); addBoundary(withIdentifier: id, for: p) }
    open func boundary(withIdentifier id: any NSCopying) -> UIBezierPath? { own.first { Self.key($0.id) == Self.key(id) }?.path }
    open func removeBoundary(withIdentifier id: any NSCopying) { own.removeAll { Self.key($0.id) == Self.key(id) }; changed() }
    open var boundaryIdentifiers: [any NSCopying]? { own.isEmpty ? nil : own.map(\.id) }
    open func removeAllBoundaries() { own = []; changed() }
    override var about: [any UIDynamicItem] { items }
    func edges(_ room: CGRect?) -> [Edge] {
        let id = ObjectIdentifier(self)
        func of(_ p: [CGPoint], _ name: AnyHashable?, closed: Bool) -> [Edge] { guard p.count > 1 else { return [] }; return (0..<(closed ? p.count : p.count - 1)).map { Edge(a: Vec(p[$0]), b: Vec(p[($0 + 1) % p.count]), owner: id, name: name, part: $0) } }
        var all = own.flatMap { o in of(o.path.cgPath.corners, Self.key(o.id), closed: false) }
        if translatesReferenceBoundsIntoBoundary, let room { let r = room.inset(by: insets); all += of([CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)], nil, closed: true) }
        return all
    }
    func hears(_ was: [World.Pair: CGPoint], _ now: [World.Pair: CGPoint], _ item: (ObjectIdentifier) -> (any UIDynamicItem)?) {
        let id = ObjectIdentifier(self)
        func name(_ k: World.Pair) -> (any NSCopying)? { k.name.flatMap { n in own.first { Self.key($0.id) == n }?.id } }
        for (k, p) in now where k.owner == id && was[k] == nil { if let i = item(k.a) { if let b = k.b { if let o = item(b) { collisionDelegate?.collisionBehavior(self, beganContactFor: i, with: o, at: p) } } else { collisionDelegate?.collisionBehavior(self, beganContactFor: i, withBoundaryIdentifier: name(k), at: p) } } }
        for k in was.keys where k.owner == id && now[k] == nil { if let i = item(k.a) { if let b = k.b { if let o = item(b) { collisionDelegate?.collisionBehavior(self, endedContactFor: i, with: o) } } else { collisionDelegate?.collisionBehavior(self, endedContactFor: i, withBoundaryIdentifier: name(k)) } } }
    }
}

// MARK: Fields

/// A part of the plane
@MainActor @preconcurrency open class UIRegion: NSObject, NSCopying {
    public required init?(coder: NSCoder) { unready("a region out of an archive") }
    private let has: @Sendable (CGPoint) -> Bool
    private init(_ f: @escaping @Sendable (CGPoint) -> Bool) { has = f; super.init() }
    public convenience init(radius r: CGFloat) { self.init { hypot($0.x, $0.y) <= r } }
    public convenience init(size s: CGSize) { self.init { abs($0.x) <= s.width / 2 && abs($0.y) <= s.height / 2 } }
    public class var infinite: UIRegion { UIRegion { _ in true } }
    open func inverse() -> UIRegion { let h = has; return UIRegion { !h($0) } }
    open func byUnion(with o: UIRegion) -> UIRegion { let (a, b) = (has, o.has); return UIRegion { a($0) || b($0) } }
    open func byDifference(from o: UIRegion) -> UIRegion { let (a, b) = (has, o.has); return UIRegion { a($0) && !b($0) } }
    open func byIntersection(with o: UIRegion) -> UIRegion { let (a, b) = (has, o.has); return UIRegion { a($0) && b($0) } }
    open func contains(_ p: CGPoint) -> Bool { has(p) }
    public nonisolated func copy(with zone: NSZone?) -> Any { self }
}
@MainActor @preconcurrency public final class UIFieldBehavior: UIDynamicBehavior {
    private enum Kind { case drag, vortex, radial, linear, velocity, noise, turbulence, spring, electric, magnetic, own((UIFieldBehavior, CGPoint, CGVector, CGFloat, CGFloat, TimeInterval) -> CGVector) }
    private let kind: Kind
    public private(set) var items: [any UIDynamicItem] = []
    public func addItem(_ i: any UIDynamicItem) { items.append(i); changed() }
    public func removeItem(_ i: any UIDynamicItem) { items.removeAll { $0 === i }; changed() }
    public var position = CGPoint.zero, region = UIRegion.infinite, strength: CGFloat = 1, falloff: CGFloat = 0, minimumRadius: CGFloat = 1, direction = CGVector.zero, smoothness: CGFloat = 0, animationSpeed: CGFloat = 0
    private init(_ k: Kind) { kind = k; super.init() }
    public class func dragField() -> Self { Self(.drag) }
    public class func vortexField() -> Self { Self(.vortex) }
    public class func radialGravityField(position p: CGPoint) -> Self { let f = Self(.radial); (f.position, f.falloff) = (p, 2); return f }
    public class func linearGravityField(direction d: CGVector) -> Self { let f = Self(.linear); f.direction = d; return f }
    public class func velocityField(direction d: CGVector) -> Self { let f = Self(.velocity); f.direction = d; return f }
    public class func noiseField(smoothness s: CGFloat, animationSpeed v: CGFloat) -> Self { let f = Self(.noise); (f.smoothness, f.animationSpeed) = (s, v); return f }
    public class func turbulenceField(smoothness s: CGFloat, animationSpeed v: CGFloat) -> Self { let f = Self(.turbulence); (f.smoothness, f.animationSpeed) = (s, v); return f }
    public class func springField() -> Self { Self(.spring) }
    public class func electricField() -> Self { let f = Self(.electric); f.falloff = 2; return f }
    public class func magneticField() -> Self { let f = Self(.magnetic); f.falloff = 2; return f }
    public class func field(evaluationBlock b: @escaping (UIFieldBehavior, CGPoint, CGVector, CGFloat, CGFloat, TimeInterval) -> CGVector) -> Self { Self(.own(b)) }
    override var about: [any UIDynamicItem] { items }
    override var isBusy: Bool { !items.isEmpty }
    /// Gravity doesn't ask how heavy something is, the others do.
    override func acts(_ a: UIDynamicAnimator) {
        for i in items {
            let b = a.body(i), d = Vec(position) - b.at, r = max(d.long, Double(minimumRadius)), k = Double(strength), less = falloff == 0 ? 1 : pow(100 / r, Double(falloff)), u = d * (1 / r)
            guard region.contains(CGPoint(x: -d.x, y: -d.y)) else { continue }
            switch kind {
            case .linear: b.push = b.push + Vec(direction.dx, direction.dy) * (100 * k * b.weight)
            case .radial: b.push = b.push + u * (100 * k * less * b.weight)
            case .spring: b.push = b.push + d * (k * less)
            case .drag: b.push = b.push - b.v * (0.01 * k * b.v.long)
            case .velocity: b.v = Vec(direction.dx, direction.dy) * (100 * k)
            case .vortex: b.push = b.push + Vec(-u.y, u.x) * (100 * k * less * b.weight)
            case .electric: b.push = b.push - u * (100 * k * less * b.charge)
            case .magnetic: b.push = b.push + Vec(-b.v.y, b.v.x) * (k * less * b.charge)
            case .noise, .turbulence:
                // Smooth waves that no two places have alike
                let s = 0.02 * (1 - 0.9 * Double(min(1, max(0, smoothness)))) + 0.002, t = a.elapsedTime * Double(animationSpeed), p = Vec(sin(b.at.y * s * 7.3 + t) + cos(b.at.x * s * 3.1 - t * 1.7), sin(b.at.x * s * 6.1 - t * 1.3) + cos(b.at.y * s * 4.7 + t * 0.7))
                if case .turbulence = kind { b.push = b.push + p * (0.5 * k * b.v.long) } else { b.push = b.push + p * (50 * k) }
            case .own(let f): let v = f(self, CGPoint(x: b.at.x, y: b.at.y), CGVector(dx: b.v.x, dy: b.v.y), CGFloat(b.weight), CGFloat(b.charge), a.elapsedTime); b.push = b.push + Vec(v.dx, v.dy) * 100
            }
        }
    }
}
extension UIView: UIDynamicItem {}
private extension CGPath {
    /// The points that it goes through, with curves as eight straight lines each
    var corners: [CGPoint] {
        var all: [CGPoint] = [], first = CGPoint.zero
        applyWithBlock { e in
            let p = e.pointee.points, from = all.last ?? .zero
            func bend(_ f: (CGFloat, CGFloat) -> CGPoint) { for i in 1...8 { let t = CGFloat(i) / 8; all.append(f(t, 1 - t)) } }
            switch e.pointee.type {
            case .moveToPoint: first = p[0]; all.append(p[0])
            case .addLineToPoint: all.append(p[0])
            case .addQuadCurveToPoint: bend { t, s in CGPoint(x: s * s * from.x + 2 * s * t * p[0].x + t * t * p[1].x, y: s * s * from.y + 2 * s * t * p[0].y + t * t * p[1].y) }
            case .addCurveToPoint: bend { t, s in CGPoint(x: s * s * s * from.x + 3 * s * s * t * p[0].x + 3 * s * t * t * p[1].x + t * t * t * p[2].x, y: s * s * s * from.y + 3 * s * s * t * p[0].y + 3 * s * t * t * p[1].y + t * t * t * p[2].y) }
            case .closeSubpath: if all.last != first { all.append(first) }
            @unknown default: break
            }
        }
        return all
    }
}
