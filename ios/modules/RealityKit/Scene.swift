import QuartzCore

// All that is there at once, who hears of what happens in it, and the beat by which it goes on.

public protocol Event {}
@MainActor @preconcurrency public protocol EventSource: AnyObject {}
extension Entity: EventSource {}
extension Scene: EventSource {}
/// Somebody listens until this is let go of.
public final class EventSubscription: Cancellable {
    private var end: (() -> Void)?
    init(_ f: @escaping () -> Void) { end = f }
    public func cancel() { end?(); end = nil }
    deinit { cancel() }
}

public enum SceneEvents {
    public struct Update: Event { public let scene: Scene, deltaTime: TimeInterval }
    public struct AnchoredStateChanged: Event { public let anchor: any HasAnchoring, isAnchored: Bool }
    public struct DidAddEntity: Event { public let entity: Entity }
    public struct WillRemoveEntity: Event { public let entity: Entity }
    public struct DidActivateEntity: Event { public let entity: Entity }
    public struct WillDeactivateEntity: Event { public let entity: Entity }
}
public enum ComponentEvents {
    public struct DidAdd: Event { public let entity: Entity, componentType: any Component.Type }
    public struct DidChange: Event { public let entity: Entity, componentType: any Component.Type }
    public struct WillRemove: Event { public let entity: Entity, componentType: any Component.Type }
    public struct DidActivate: Event { public let entity: Entity, componentType: any Component.Type }
    public struct WillDeactivate: Event { public let entity: Entity, componentType: any Component.Type }
}
public enum CollisionEvents {
    public struct Began: Event { public let entityA: Entity, entityB: Entity, position: SIMD3<Float>, impulse: Float, impulseDirection: SIMD3<Float>, penetrationDistance: Float; public var contacts: [Contact] { [] } }
    public struct Updated: Event { public let entityA: Entity, entityB: Entity, position: SIMD3<Float>, impulse: Float, impulseDirection: SIMD3<Float>, penetrationDistance: Float; public var contacts: [Contact] { [] } }
    public struct Ended: Event { public let entityA: Entity, entityB: Entity }
    public struct Contact: Sendable { public let point: SIMD3<Float>, normal: SIMD3<Float>, impulse: Float, impulseDirection: SIMD3<Float>, penetrationDistance: Float }
}
public enum PhysicsSimulationEvents {
    public struct WillSimulate: Event { public let simulationRootEntity: Entity?, deltaTime: TimeInterval }
    public struct DidSimulate: Event { public let simulationRootEntity: Entity?, deltaTime: TimeInterval }
}
public enum AnimationEvents {
    public struct PlaybackCompleted: Event { public let playbackController: AnimationPlaybackController }
    public struct PlaybackLooped: Event { public let playbackController: AnimationPlaybackController }
    public struct PlaybackTerminated: Event { public let playbackController: AnimationPlaybackController }
}
public enum SynchronizationEvents { public struct OwnershipChanged: Event { public let entity: Entity }; public struct OwnershipRequest: Event { public let entity: Entity } }

enum Change { case added, changed, leaves }

@MainActor @preconcurrency public final class Scene: Equatable {
    /// How long a picture stays
    static let beat = 1.0 / 60
    public let name: String, id = UInt64.random(in: 1...(.max))
    @_spi(Modules) public init(_ n: String = "") { name = n; Systems.all.forEach { runs.append($0.init(scene: self)) }; Systems.scenes.append { [weak self] in self } }
    public nonisolated static func == (a: Scene, b: Scene) -> Bool { a === b }

    /// What stands in it without anything above
    var tops: [Entity] = []
    /// Something looks otherwise than in the last picture.
    var isStale = true { didSet { if isStale, !oldValue { wake?() } } }
    /// Whoever shows it, when there is something new
    var wake: (() -> Void)?
    var runs: [any System] = []

    func add(_ e: Entity) {
        guard e.home !== self else { return }
        e.removeFromParent()
        tops.append(e)
        e.home = self
        got(e)
        isStale = true
    }
    /// For a view that isn't only about anchors
    @_spi(Modules) public var entities: [Entity] { tops }
    @_spi(Modules) public func put(_ e: Entity) { add(e) }
    public var anchors: AnchorCollection { get { AnchorCollection(of: self) } set {} }
    public func addAnchor(_ a: any HasAnchoring) { add(a) }
    public func removeAnchor(_ a: any HasAnchoring) { if a.home === self { a.removeFromParent() } }
    public func findEntity(named n: String) -> Entity? { for t in tops { if let e = t.findEntity(named: n) { return e } }; return nil }
    public func findEntity(id i: Entity.ID) -> Entity? { var out: Entity?; visit { if $0.id == i { out = $0 } }; return out }
    func visit(_ f: (Entity) -> Void) { tops.forEach { $0.visit(f) } }
    /// What a ray can meet
    var colliders: [(Entity, CollisionComponent)] { var out: [(Entity, CollisionComponent)] = []; func go(_ e: Entity) { guard e.isEnabled else { return }; if let c = e.part(CollisionComponent.self), !c.shapes.isEmpty { out.append((e, c)) }; e.kids.forEach(go) }; for t in tops where t.isActive { go(t) }; return out }

    @MainActor @preconcurrency public struct AnchorCollection: @preconcurrency RandomAccessCollection {
        public typealias Index = Int
        public typealias Element = any HasAnchoring
        private let s: Scene
        init(of s: Scene) { self.s = s }
        private var all: [any HasAnchoring] { s.tops.compactMap { $0 as? any HasAnchoring } }
        public var startIndex: Int { 0 }
        public var endIndex: Int { all.count }
        public subscript(i: Int) -> any HasAnchoring { all[i] }
        public func append(_ a: any HasAnchoring) { s.add(a) }
        public func append<S: Sequence>(contentsOf all: S) where S.Element: HasAnchoring { for a in all { s.add(a) } }
        public func remove(_ a: any HasAnchoring) { s.removeAnchor(a) }
        public func removeAll(keepCapacity: Bool = false) { all.forEach { s.removeAnchor($0) } }
    }

    // MARK: Who listens

    private struct Ear { let id: Int, tell: (any Event) -> Void; weak var of: AnyObject?; let isOne: Bool, part: (any Component.Type)? }
    private var ears: [ObjectIdentifier: [Ear]] = [:], last = 0
    func hears<E: Event>(_ e: E.Type) -> Bool { ears[ObjectIdentifier(e)]?.isEmpty == false }
    func listen<E: Event>(_ e: E.Type, _ of: (any EventSource)?, _ part: (any Component.Type)?, _ f: @escaping (E) -> Void) -> EventSubscription {
        last += 1
        let n = last, k = ObjectIdentifier(e)
        // All of a scene is the same as no one in particular.
        ears[k, default: []].append(Ear(id: n, tell: { f($0 as! E) }, of: of is Scene ? nil : of, isOne: of != nil && !(of is Scene), part: part))
        wake?()
        return EventSubscription { [weak self] in MainActor.assumeIsolated { self?.ears[k]?.removeAll { $0.id == n } } }
    }
    func tell<E: Event>(_ e: E, _ of: AnyObject?..., part: (any Component.Type)? = nil) {
        for one in ears[ObjectIdentifier(E.self)] ?? [] where (!one.isOne || of.contains { $0 != nil && $0 === one.of }) && (one.part == nil || part == nil || one.part! == part!) { one.tell(e) }
    }
    @discardableResult public func subscribe<E: Event>(to e: E.Type, on s: (any EventSource)? = nil, _ f: @escaping (E) -> Void) -> any Cancellable { listen(e, s, nil, f) }
    @discardableResult public func subscribe<E: Event>(to e: E.Type, on s: (any EventSource)? = nil, componentType c: (any Component.Type)?, _ f: @escaping (E) -> Void) -> any Cancellable { listen(e, s, c, f) }
    public func publisher<E: Event>(for e: E.Type, on s: (any EventSource)? = nil) -> Publisher<E> { Publisher(scene: self, of: s, part: nil) }
    public func publisher<E: Event>(for e: E.Type, on s: (any EventSource)? = nil, componentType c: (any Component.Type)?) -> Publisher<E> { Publisher(scene: self, of: s, part: c) }
    public struct Publisher<E: Event>: Combine.Publisher {
        public typealias Output = E
        public typealias Failure = Never
        let scene: Scene, of: (any EventSource)?, part: (any Component.Type)?
        public func receive<S: Subscriber>(subscriber: S) where S.Input == E, S.Failure == Never {
            let via = PassthroughSubject<E, Never>()
            MainActor.assumeIsolated { let on = scene.listen(E.self, of, part) { via.send($0) }; via.handleEvents(receiveCancel: { on.cancel() }).receive(subscriber: subscriber) }
        }
    }

    // MARK: Who comes and goes

    private var awake: Set<ObjectIdentifier> = []
    func got(_ e: Entity) {
        e.visit { one in tell(SceneEvents.DidAddEntity(entity: one), one) }
        settle(e)
    }
    func leaves(_ e: Entity) { e.visit { one in sleeps(one); tell(SceneEvents.WillRemoveEntity(entity: one), one) } }
    func lost(_ e: Entity) { e.visit { awake.remove(ObjectIdentifier($0)) } }
    private func sleeps(_ one: Entity) {
        guard awake.remove(ObjectIdentifier(one)) != nil else { return }
        if hears(ComponentEvents.WillDeactivate.self) { for c in one.components { tell(ComponentEvents.WillDeactivate(entity: one, componentType: type(of: c)), one, part: type(of: c)) } }
        tell(SceneEvents.WillDeactivateEntity(entity: one), one)
    }
    /// What is enabled, or is no longer, hears of it.
    func settle(_ e: Entity) {
        e.visit { one in
            let isOn = one.isActive
            guard isOn != awake.contains(ObjectIdentifier(one)) else { return }
            if !isOn { sleeps(one); return }
            awake.insert(ObjectIdentifier(one))
            tell(SceneEvents.DidActivateEntity(entity: one), one)
            if hears(ComponentEvents.DidActivate.self) { for c in one.components { tell(ComponentEvents.DidActivate(entity: one, componentType: type(of: c)), one, part: type(of: c)) } }
        }
    }
    func changed(_ e: Entity, _ t: any Component.Type, _ c: Change) {
        switch c {
        case .added: tell(ComponentEvents.DidAdd(entity: e, componentType: t), e, part: t)
        case .changed: tell(ComponentEvents.DidChange(entity: e, componentType: t), e, part: t)
        case .leaves: tell(ComponentEvents.WillRemove(entity: e, componentType: t), e, part: t)
        }
    }

    // MARK: The beat

    /// Whether it goes on by itself
    var moves: Bool {
        if !runs.isEmpty || hears(SceneEvents.Update.self) || hears(CollisionEvents.Began.self) || hears(CollisionEvents.Ended.self) || hears(CollisionEvents.Updated.self) { return true }
        var out = false
        visit { e in if !e.moves.isEmpty { out = true } else if let b = e.part(PhysicsBodyComponent.self), b.mode != .static, b.mode == .dynamic || e.part(PhysicsMotionComponent.self).map({ $0 != PhysicsMotionComponent() }) ?? false { out = true } }
        return out
    }
    func step(_ dt: Double) {
        tell(SceneEvents.Update(scene: self, deltaTime: dt), self)
        let c = SceneUpdateContext(scene: self, deltaTime: dt)
        runs.forEach { $0.update(context: c) }
        var all: [Entity] = []
        visit { if !$0.moves.isEmpty { all.append($0) } }
        for e in all where e.isActive { for m in e.moves { m.go(dt) }; e.moves.removeAll { $0.isOver } }
        bodies(dt)
        meet()
    }
    /// What falls, and what goes at a speed that somebody gave it
    private func bodies(_ dt: Double) {
        let t = Float(dt)
        var all: [Entity] = []
        visit { if $0.part(PhysicsBodyComponent.self) != nil { all.append($0) } }
        guard !all.isEmpty else { return }
        tell(PhysicsSimulationEvents.WillSimulate(simulationRootEntity: nil, deltaTime: dt), self)
        for e in all where e.isActive {
            let b = e.part(PhysicsBodyComponent.self)!
            guard b.mode != .static else { continue }
            var m = e.part(PhysicsMotionComponent.self) ?? PhysicsMotionComponent()
            if b.mode == .dynamic {
                if b.isAffectedByGravity { m.linearVelocity += e.gravity * t }
                e.pushed = nil
                m.linearVelocity *= max(0, 1 - b.linearDamping * t)
                m.angularVelocity *= max(0, 1 - b.angularDamping * t)
                let (l, r) = (b.isTranslationLocked, b.isRotationLocked)
                if l.x { m.linearVelocity.x = 0 }; if l.y { m.linearVelocity.y = 0 }; if l.z { m.linearVelocity.z = 0 }
                if r.x { m.angularVelocity.x = 0 }; if r.y { m.angularVelocity.y = 0 }; if r.z { m.angularVelocity.z = 0 }
                e.set(m)
            }
            if m.linearVelocity != SIMD3() { e.setPosition(e.position(relativeTo: nil) + m.linearVelocity * t, relativeTo: nil) }
            let w = length(m.angularVelocity)
            if w > 0 { e.setOrientation(simd_quatf(angle: w * t, axis: m.angularVelocity / w) * e.orientation(relativeTo: nil), relativeTo: nil) }
        }
        tell(PhysicsSimulationEvents.DidSimulate(simulationRootEntity: nil, deltaTime: dt), self)
    }
    private struct Pair: Hashable { let a: ObjectIdentifier, b: ObjectIdentifier }
    private var together: [Pair: (Entity, Entity)] = [:]
    /// Who is at whom
    private func meet() {
        let listens = hears(CollisionEvents.Began.self) || hears(CollisionEvents.Updated.self) || hears(CollisionEvents.Ended.self)
        let all = colliders
        let something = all.contains { $0.0.part(PhysicsBodyComponent.self)?.mode == .dynamic }
        guard listens || something || !together.isEmpty else { return }
        let parts = all.map { e, c in let w = e.world; return c.shapes.flatMap { $0.bulges(w) } }
        func stands(_ i: Int) -> Bool { all[i].1.isStatic || all[i].0.part(PhysicsBodyComponent.self)?.mode == .static }
        func falls(_ i: Int) -> Bool { all[i].0.part(PhysicsBodyComponent.self)?.mode == .dynamic }
        var now: [Pair: (Entity, Entity)] = [:]
        for i in all.indices {
            for j in all.indices where j > i && all[i].1.filter.meets(all[j].1.filter) && !(stands(i) && stands(j)) {
                var at: SIMD3<Float>?
                for p in parts[i] { for q in parts[j] where at == nil { at = p.touches(q) } }
                guard let at else { continue }
                let (a, b) = (all[i].0, all[j].0), k = Pair(a: ObjectIdentifier(a), b: ObjectIdentifier(b))
                // Something without a body of its own is only seen to be there.
                if falls(i) || falls(j), all[i].1.mode != .trigger, all[j].1.mode != .trigger, a.part(PhysicsBodyComponent.self) != nil, b.part(PhysicsBodyComponent.self) != nil { unready("what bodies of RealityKit do once they meet ('\(a.name)' and '\(b.name)')") }
                now[k] = (a, b)
                if together[k] == nil { tell(CollisionEvents.Began(entityA: a, entityB: b, position: at, impulse: 0, impulseDirection: SIMD3(), penetrationDistance: 0), a, b) } else { tell(CollisionEvents.Updated(entityA: a, entityB: b, position: at, impulse: 0, impulseDirection: SIMD3(), penetrationDistance: 0), a, b) }
            }
        }
        for (k, (a, b)) in together where now[k] == nil { tell(CollisionEvents.Ended(entityA: a, entityB: b), a, b) }
        together = now
    }
}

// MARK: Systems

/// Does the same for all entities of a kind, picture by picture.
@MainActor @preconcurrency public protocol System {
    static var dependencies: [SystemDependency] { get }
    init(scene: Scene)
    func update(context: SceneUpdateContext)
}
extension System {
    public static var dependencies: [SystemDependency] { [] }
    public func update(context: SceneUpdateContext) {}
    public static func registerSystem() { Systems.add(self) }
}
public enum SystemDependency { case before(any System.Type), after(any System.Type) }
public struct SystemUpdateCondition: Sendable { let n: Int; public static let rendering = Self(n: 0) }
@MainActor enum Systems {
    static var all: [any System.Type] = [], scenes: [() -> Scene?] = []
    /// Something that several scenes may show has changed.
    static func stir() { for s in scenes { s()?.isStale = true } }
    static func add(_ t: any System.Type) {
        guard !all.contains(where: { $0 == t }) else { return }
        // It stands as early as its own words let it, or those of the others.
        var at = all.count
        for (i, o) in all.enumerated() { for d in t.dependencies { if case .before(let x) = d, x == o { at = min(at, i) } }; for d in o.dependencies { if case .after(let x) = d, x == t { at = min(at, i) } } }
        all.insert(t, at: at)
        scenes.removeAll { $0() == nil }
        for s in scenes { if let s = s() { s.runs.insert(t.init(scene: s), at: at); s.wake?() } }
    }
}
@MainActor @preconcurrency public struct SceneUpdateContext {
    public let scene: Scene, deltaTime: TimeInterval
    public func entities(matching q: EntityQuery, updatingSystemWhen c: SystemUpdateCondition) -> QueryResult<Entity> { scene.performQuery(q) }
}
public struct QueryPredicate<Value>: @unchecked Sendable {
    let f: @MainActor (Value) -> Bool
    public static prefix func ! (p: Self) -> Self { Self { !p.f($0) } }
    public static func && (a: Self, b: Self) -> Self { Self { a.f($0) && b.f($0) } }
    public static func || (a: Self, b: Self) -> Self { Self { a.f($0) || b.f($0) } }
}
extension QueryPredicate where Value == Entity { @_spi(Modules) @MainActor public func says(_ e: Entity) -> Bool { f(e) }; public static func has<T: Component>(_ t: T.Type) -> Self { Self { $0.components.has(t) } } }
public struct EntityQuery: Sendable { let p: QueryPredicate<Entity>?; public init() { p = nil }; public init(where p: QueryPredicate<Entity>) { self.p = p } }
public struct QueryResult<Element>: Sequence { let all: [Element]; public func makeIterator() -> IndexingIterator<[Element]> { all.makeIterator() } }
extension Scene { public func performQuery(_ q: EntityQuery) -> QueryResult<Entity> { var out: [Entity] = []; visit { if $0.isActive, q.p?.f($0) ?? true { out.append($0) } }; return QueryResult(all: out) } }
