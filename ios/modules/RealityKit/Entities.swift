// The tree of things, each with the parts that make it what it is.

/// A part of an entity: data that a system, or the renderer, goes by.
public protocol Component { static func registerComponent() }
extension Component { public static func registerComponent() {} }
/// A part that isn't taken along when an entity is copied.
public protocol TransientComponent: Component {}

@MainActor @preconcurrency public protocol HasHierarchy: Entity {}
@MainActor @preconcurrency public protocol HasTransform: Entity {}
@MainActor @preconcurrency public protocol HasSynchronization: Entity {}
@MainActor @preconcurrency public protocol HasModel: HasTransform {}
@MainActor @preconcurrency public protocol HasCollision: HasTransform {}
@MainActor @preconcurrency public protocol HasPhysicsBody: HasCollision {}
@MainActor @preconcurrency public protocol HasPhysicsMotion: Entity {}
@MainActor @preconcurrency public protocol HasPhysics: HasPhysicsBody, HasPhysicsMotion {}
@MainActor @preconcurrency public protocol HasAnchoring: HasTransform {}
@MainActor @preconcurrency public protocol HasPerspectiveCamera: HasTransform {}
@MainActor @preconcurrency public protocol HasPointLight: HasTransform {}
@MainActor @preconcurrency public protocol HasDirectionalLight: HasTransform {}
@MainActor @preconcurrency public protocol HasSpotLight: HasTransform {}
@MainActor @preconcurrency public protocol HasBodyTracking: HasTransform {}
@MainActor @preconcurrency public protocol HasSceneUnderstanding: HasTransform {}

@MainActor @preconcurrency open class Entity: HasHierarchy, HasSynchronization, HasTransform, Identifiable, Hashable, CustomDebugStringConvertible {
    private static var last: UInt64 = 0
    public nonisolated let id: UInt64
    open var name = ""
    /// The parts that aren't a place, by their kind
    fileprivate(set) var parts: [ObjectIdentifier: any Component] = [:]
    fileprivate var place = Transform.identity
    /// What forces have given it since the last beat
    var pushed: PhysicsMotionComponent?
    /// Which way it falls: as the nearest above it says that has a simulation of its own
    var gravity: SIMD3<Float> { var e: Entity? = self; while let one = e { if let s = one.part(PhysicsSimulationComponent.self) { return one.convert(direction: s.gravity, to: nil) }; e = one.parent }; return SIMD3(0, -9.81, 0) }
    public fileprivate(set) weak var parent: Entity?
    fileprivate(set) var kids: [Entity] = []
    /// The scene that it is in by itself, not by something above it
    weak var home: Scene?
    /// What runs on it
    var moves: [Playing] = []
    var sounds: [AudioPlaybackController] = []
    /// Goes up whenever its parts change, and so what it looks like.
    private(set) var mark = 0

    public required init() { Self.last += 1; id = Self.last }
    public convenience init(components: [any Component]) { self.init(); components.forEach { self.components.set($0) } }
    public convenience init(components: any Component...) { self.init(); components.forEach { self.components.set($0) } }
    public nonisolated static func == (a: Entity, b: Entity) -> Bool { a === b }
    public nonisolated func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }

    // MARK: Whether it is there

    open var isEnabled = true { didSet { if isEnabled != oldValue { touch(); scene?.settle(self) } } }
    public var isEnabledInHierarchy: Bool { isEnabled && parent?.isEnabledInHierarchy ?? true }
    public var scene: Scene? { home ?? parent?.scene }
    public var anchor: (any HasAnchoring)? { (self as? any HasAnchoring) ?? parent?.anchor }
    public var isAnchored: Bool { guard let a = anchor?.anchoring else { return scene != nil }; return a.target.isFound && scene != nil }
    public var isActive: Bool { scene != nil && isEnabledInHierarchy && (anchor?.anchoring.target.isFound ?? true) }
    /// Something about it has changed that can be seen.
    func touch() { scene?.isStale = true }

    // MARK: Above and below

    public var children: ChildCollection { get { ChildCollection(of: self) } set {} }
    private func hasAbove(_ e: Entity) -> Bool { self === e || parent?.hasAbove(e) ?? false }
    public func setParent(_ p: Entity?, preservingWorldTransform keeps: Bool = false) { if let p { p.put(self, at: p.kids.count, keeps) } else { leave(keeps) } }
    public func addChild(_ e: Entity, preservingWorldTransform keeps: Bool = false) { put(e, at: kids.count, keeps) }
    public func removeChild(_ e: Entity, preservingWorldTransform keeps: Bool = false) { if e.parent === self { e.leave(keeps) } }
    public func removeFromParent(preservingWorldTransform keeps: Bool = false) { leave(keeps) }
    fileprivate func put(_ e: Entity, at i: Int, _ keeps: Bool) {
        guard e !== self, !hasAbove(e) else { return }
        let m = keeps ? e.world : nil, from = e.parent, was = from === self ? kids.firstIndex(of: e) : nil, old = e.scene
        if let from { from.kids.removeAll { $0 === e } } else if let h = e.home { h.tops.removeAll { $0 === e }; e.home = nil }
        kids.insert(e, at: min(kids.count, was.map { $0 < i ? i - 1 : i } ?? i))
        e.parent = self
        if let m { e.place = Transform(matrix: world.inverse * m) }
        if old !== scene { old?.lost(e); scene?.got(e) }
        touch()
    }
    fileprivate func leave(_ keeps: Bool) {
        let s = scene, m = keeps ? world : nil
        if s != nil { s?.leaves(self) }
        if let parent { parent.kids.removeAll { $0 === self } } else if let home { home.tops.removeAll { $0 === self } }
        (parent, home) = (nil, nil)
        if let m { place = Transform(matrix: m) }
        s?.lost(self)
        s?.isStale = true
    }
    public func findEntity(named n: String) -> Entity? { if name == n { return self }; for k in kids { if let e = k.findEntity(named: n) { return e } }; return nil }
    func visit(_ f: (Entity) -> Void) { f(self); for k in kids { k.visit(f) } }

    open func clone(recursive: Bool) -> Self {
        let e = type(of: self).init()
        (e.name, e.place, e.isEnabled) = (name, place, isEnabled)
        for (k, c) in parts where !(c is any TransientComponent) { e.parts[k] = c }
        if recursive { for k in kids { e.addChild(k.clone(recursive: true)) } }
        e.didClone(from: self)
        return e
    }
    open func didClone(from source: Entity) {}

    // MARK: Parts

    public var components: ComponentSet { get { ComponentSet(of: self) } set {} }
    func part<T: Component>(_ t: T.Type) -> T? { t == Transform.self ? place as? T : parts[ObjectIdentifier(t)] as? T }
    func set(_ c: any Component) {
        if let t = c as? Transform { place = t; touch(); return }
        (c as? any Undone)?.refuse()
        let k = ObjectIdentifier(type(of: c)), isNew = parts[k] == nil
        parts[k] = c
        mark += 1
        touch()
        scene?.changed(self, type(of: c), isNew ? .added : .changed)
    }
    func drop(_ t: any Component.Type) {
        guard parts[ObjectIdentifier(t)] != nil else { return }
        scene?.changed(self, t, .leaves)
        parts[ObjectIdentifier(t)] = nil
        mark += 1
        touch()
    }

    // MARK: Places

    public var transform: Transform { get { place } set { place = newValue; touch() } }
    public var position: SIMD3<Float> { get { place.translation } set { place.translation = newValue; touch() } }
    public var scale: SIMD3<Float> { get { place.scale } set { place.scale = newValue; touch() } }
    public var orientation: simd_quatf { get { place.rotation } set { place.rotation = newValue; touch() } }
    /// From its own space to the scene's
    var world: simd_float4x4 { let own = place.matrix; return parent.map { $0.world * own } ?? own }
    public func transformMatrix(relativeTo e: Entity?) -> float4x4 { e.map { $0 === self ? matrix_identity_float4x4 : $0 === parent ? place.matrix : $0.world.inverse * world } ?? world }
    public func setTransformMatrix(_ m: float4x4, relativeTo e: Entity?) {
        let m = e === self ? world * m : e.map { $0.world * m } ?? m
        transform = Transform(matrix: parent.map { $0.world.inverse * m } ?? m)
    }
    private func seen(_ e: Entity?) -> Transform { e === parent && e != nil ? place : Transform(matrix: transformMatrix(relativeTo: e)) }
    private func change(_ e: Entity?, _ f: (inout Transform) -> Void) {
        if e === parent, e != nil { f(&place); touch(); return }
        var t = Transform(matrix: transformMatrix(relativeTo: e))
        f(&t)
        setTransformMatrix(t.matrix, relativeTo: e)
    }
    public func position(relativeTo e: Entity?) -> SIMD3<Float> { transformMatrix(relativeTo: e).columns.3.three }
    public func setPosition(_ p: SIMD3<Float>, relativeTo e: Entity?) { change(e) { $0.translation = p } }
    public func scale(relativeTo e: Entity?) -> SIMD3<Float> { seen(e).scale }
    public func setScale(_ s: SIMD3<Float>, relativeTo e: Entity?) { change(e) { $0.scale = s } }
    public func orientation(relativeTo e: Entity?) -> simd_quatf { seen(e).rotation }
    public func setOrientation(_ q: simd_quatf, relativeTo e: Entity?) { change(e) { $0.rotation = q } }

    public func convert(position p: SIMD3<Float>, from e: Entity?) -> SIMD3<Float> { (world.inverse * (e?.world ?? matrix_identity_float4x4)).point(p) }
    public func convert(position p: SIMD3<Float>, to e: Entity?) -> SIMD3<Float> { transformMatrix(relativeTo: e).point(p) }
    public func convert(direction v: SIMD3<Float>, from e: Entity?) -> SIMD3<Float> { (world.inverse * (e?.world ?? matrix_identity_float4x4)).way(v) }
    public func convert(direction v: SIMD3<Float>, to e: Entity?) -> SIMD3<Float> { transformMatrix(relativeTo: e).way(v) }
    public func convert(normal v: SIMD3<Float>, from e: Entity?) -> SIMD3<Float> { (world.inverse * (e?.world ?? matrix_identity_float4x4)).normal(v) }
    public func convert(normal v: SIMD3<Float>, to e: Entity?) -> SIMD3<Float> { transformMatrix(relativeTo: e).normal(v) }
    public func convert(transform t: Transform, from e: Entity?) -> Transform { Transform(matrix: world.inverse * (e?.world ?? matrix_identity_float4x4) * t.matrix) }
    public func convert(transform t: Transform, to e: Entity?) -> Transform { Transform(matrix: transformMatrix(relativeTo: e) * t.matrix) }

    public enum ForwardDirection: Hashable, Sendable { case negativeZ, positiveZ }
    public func look(at t: SIMD3<Float>, from p: SIMD3<Float>, upVector up: SIMD3<Float> = SIMD3(0, 1, 0), relativeTo e: Entity?, forward: ForwardDirection = .negativeZ) {
        var z = forward == .negativeZ ? p - t : t - p
        z = length(z) > 0 ? simd_normalize(z) : SIMD3(0, 0, 1)
        var x = simd_cross(up, z)
        // Straight up or down, any side will do.
        if length(x) < 1e-6 { x = simd_cross(abs(z.y) > 0.9 ? SIMD3(0, 0, -z.y) : SIMD3(0, 1, 0), z) }
        x = simd_normalize(x)
        let turn = simd_quatf(simd_float3x3(x, simd_cross(z, x), z)).normalized
        change(e) { $0.translation = p; $0.rotation = turn }
    }

    /// The box around all that can be seen of it and of what is below it.
    public func visualBounds(recursive: Bool = true, relativeTo e: Entity?, excludeInactive: Bool = false) -> BoundingBox {
        var b = BoundingBox()
        let to = e?.world.inverse ?? matrix_identity_float4x4
        func add(_ one: Entity, _ m: simd_float4x4) {
            if excludeInactive, !one.isActive { return }
            if let mesh = one.part(ModelComponent.self)?.mesh { b.formUnion(mesh.bounds.transformed(by: m)) }
            if recursive { for k in one.kids { add(k, m * k.place.matrix) } }
        }
        add(self, to * world)
        return b
    }
    /// A box for each thing that has a mesh
    public func generateCollisionShapes(recursive: Bool) { generateCollisionShapes(recursive: recursive, static: false) }
    public func generateCollisionShapes(recursive: Bool, static isStill: Bool) {
        if let mesh = part(ModelComponent.self)?.mesh {
            let b = mesh.bounds
            var c = part(CollisionComponent.self) ?? CollisionComponent(shapes: [])
            c.shapes = [ShapeResource.generateBox(size: b.extents).offsetBy(translation: b.center)]
            c.isStatic = isStill
            set(c)
        }
        if recursive { for k in kids { k.generateCollisionShapes(recursive: true, static: isStill) } }
    }

    public nonisolated var debugDescription: String { MainActor.assumeIsolated { told(0) } }
    private func told(_ deep: Int) -> String {
        let edge = String(repeating: " ", count: deep * 2)
        let own = (["Transform"] + parts.values.map { "\(type(of: $0))" }.sorted()).map { "\(edge)  ⟐ \($0)" }
        return (["\(edge)▿ '\(name)' : \(type(of: self)), children: \(kids.count)"] + own + kids.map { $0.told(deep + 1) }).joined(separator: "\n")
    }

    // MARK: For those who listen

    public var isAccessibilityElement: Bool { get { part(AccessibilityComponent.self)?.isAccessibilityElement ?? false } set { spoken { $0.isAccessibilityElement = newValue } } }
    public var accessibilityLabelKey: LocalizedStringResource? { get { part(AccessibilityComponent.self)?.label } set { spoken { $0.label = newValue } } }
    public var accessibilityValue: LocalizedStringResource? { get { part(AccessibilityComponent.self)?.value } set { spoken { $0.value = newValue } } }
    private func spoken(_ f: (inout AccessibilityComponent) -> Void) { var c = part(AccessibilityComponent.self) ?? AccessibilityComponent(); f(&c); set(c) }

    // MARK: All of its parts

    @MainActor @preconcurrency public struct ComponentSet: @preconcurrency Sequence {
        private unowned let e: Entity
        init(of e: Entity) { self.e = e }
        public subscript<T: Component>(_ t: T.Type) -> T? { get { e.part(t) } nonmutating set { if let newValue { e.set(newValue) } else { e.drop(t) } } }
        public subscript(_ t: any Component.Type) -> (any Component)? { get { t == Transform.self ? e.place : e.parts[ObjectIdentifier(t)] } nonmutating set { if let newValue { e.set(newValue) } else { e.drop(t) } } }
        public subscript<T: Component>(_ t: T.Type, default d: @autoclosure () -> T) -> T { get { e.part(t) ?? d() } nonmutating set { e.set(newValue) } }
        public func set<T: Component>(_ c: T) { e.set(c) }
        public func set(_ all: [any Component]) { all.forEach(e.set) }
        public func has(_ t: any Component.Type) -> Bool { t == Transform.self || e.parts[ObjectIdentifier(t)] != nil }
        public func remove(_ t: any Component.Type) { e.drop(t) }
        public func removeAll() { for c in e.parts.values { e.drop(type(of: c)) } }
        public var count: Int { e.parts.count + 1 }
        public func makeIterator() -> IndexingIterator<[any Component]> { ([e.place] + Array(e.parts.values)).makeIterator() }
    }
    @MainActor @preconcurrency public struct ChildCollection: @preconcurrency RandomAccessCollection {
        public typealias Element = Entity
        public typealias Index = Int
        private unowned let e: Entity
        init(of e: Entity) { self.e = e }
        public var startIndex: Int { 0 }
        public var endIndex: Int { e.kids.count }
        public subscript(i: Int) -> Entity { e.kids[i] }
        public func append(_ k: Entity, preservingWorldTransform keeps: Bool = false) { e.put(k, at: e.kids.count, keeps) }
        public func append<S: Sequence>(contentsOf s: S, preservingWorldTransform keeps: Bool = false) where S.Element: Entity { for k in s { append(k, preservingWorldTransform: keeps) } }
        public func insert(_ k: Entity, beforeIndex i: Int, preservingWorldTransform keeps: Bool = false) { e.put(k, at: i, keeps) }
        public func insert(_ k: Entity, before b: Entity, preservingWorldTransform keeps: Bool = false) { if let i = e.kids.firstIndex(of: b) { e.put(k, at: i, keeps) } }
        public func insert(_ k: Entity, after b: Entity, preservingWorldTransform keeps: Bool = false) { if let i = e.kids.firstIndex(of: b) { e.put(k, at: i + 1, keeps) } }
        public func remove(_ k: Entity, preservingWorldTransform keeps: Bool = false) { e.removeChild(k, preservingWorldTransform: keeps) }
        public func remove(at i: Int, preservingWorldTransform keeps: Bool = false) { e.kids[i].leave(keeps) }
        public func removeAll(preservingWorldTransform keeps: Bool = false) { for k in e.kids { k.leave(keeps) } }
        public func removeAll(where f: (Entity) throws -> Bool, preservingWorldTransform keeps: Bool = false) rethrows { for k in try e.kids.filter(f) { k.leave(keeps) } }
        public func replaceAll<S: Sequence>(_ s: S, preservingWorldTransform keeps: Bool = false) where S.Element: Entity { removeAll(preservingWorldTransform: keeps); append(contentsOf: s, preservingWorldTransform: keeps) }
        public func index(of k: Entity) -> Int? { e.kids.firstIndex(of: k) }
    }
}

// MARK: Parts by their names

extension HasModel {
    public var model: ModelComponent? { get { part(ModelComponent.self) } set { components[ModelComponent.self] = newValue } }
    public var jointNames: [String] { get { model?.mesh.joints ?? [] } set {} }
    public var jointTransforms: [Transform] { get { model?.mesh.stands ?? [] } set { if !newValue.isEmpty { unready("joints that move a mesh of RealityKit's") } } }
}
extension HasCollision { public var collision: CollisionComponent? { get { part(CollisionComponent.self) } set { components[CollisionComponent.self] = newValue } } }
extension HasPhysicsBody { public var physicsBody: PhysicsBodyComponent? { get { part(PhysicsBodyComponent.self) } set { components[PhysicsBodyComponent.self] = newValue } } }
extension HasPhysicsMotion { public var physicsMotion: PhysicsMotionComponent? { get { part(PhysicsMotionComponent.self) } set { components[PhysicsMotionComponent.self] = newValue } } }
extension HasAnchoring {
    public var anchoring: AnchoringComponent { get { part(AnchoringComponent.self) ?? AnchoringComponent(.world(transform: matrix_identity_float4x4)) } set { set(newValue); stand(newValue.target) } }
    public func reanchor(_ t: AnchoringComponent.Target, preservingWorldTransform keeps: Bool = true) { let m = world; anchoring = AnchoringComponent(t); if keeps { setTransformMatrix(m, relativeTo: nil) } }
    public var anchorIdentifier: UUID? { nil }
}
extension Entity { func stand(_ t: AnchoringComponent.Target) { if case .world(let m) = t { transform = Transform(matrix: m) } } }
extension HasPerspectiveCamera { public var camera: PerspectiveCameraComponent { get { part(PerspectiveCameraComponent.self) ?? PerspectiveCameraComponent() } set { set(newValue) } } }
extension HasPointLight { public var light: PointLightComponent { get { part(PointLightComponent.self) ?? PointLightComponent() } set { set(newValue) } } }
extension HasDirectionalLight {
    public var light: DirectionalLightComponent { get { part(DirectionalLightComponent.self) ?? DirectionalLightComponent() } set { set(newValue) } }
    public var shadow: DirectionalLightComponent.Shadow? { get { part(DirectionalLightComponent.Shadow.self) } set { components[DirectionalLightComponent.Shadow.self] = newValue } }
}
extension HasSpotLight {
    public var light: SpotLightComponent { get { part(SpotLightComponent.self) ?? SpotLightComponent() } set { set(newValue) } }
    public var shadow: SpotLightComponent.Shadow? { get { part(SpotLightComponent.Shadow.self) } set { components[SpotLightComponent.Shadow.self] = newValue } }
}

// MARK: Entities that come with parts

@MainActor @preconcurrency open class ModelEntity: Entity, HasModel, HasPhysics {
    public required init() { super.init() }
    public convenience init(mesh: MeshResource, materials: [any Material] = []) { self.init(); model = ModelComponent(mesh: mesh, materials: materials) }
    public convenience init(mesh: MeshResource, materials: [any Material] = [], collisionShape s: ShapeResource, mass: Float) { self.init(mesh: mesh, materials: materials, collisionShapes: [s], mass: mass) }
    public convenience init(mesh: MeshResource, materials: [any Material] = [], collisionShapes s: [ShapeResource], mass: Float) {
        self.init(mesh: mesh, materials: materials)
        collision = CollisionComponent(shapes: s)
        physicsBody = PhysicsBodyComponent(shapes: s, mass: mass)
        physicsMotion = PhysicsMotionComponent()
    }
}
@MainActor @preconcurrency open class AnchorEntity: Entity, HasAnchoring {
    public required init() { super.init() }
    public convenience init(_ t: AnchoringComponent.Target) { self.init(); anchoring = AnchoringComponent(t) }
    public convenience init(_ t: AnchoringComponent.Target, trackingMode m: AnchoringComponent.TrackingMode) { self.init(); anchoring = AnchoringComponent(t, trackingMode: m) }
    public convenience init(world p: SIMD3<Float>) { self.init(.world(transform: Transform(translation: p).matrix)) }
    public convenience init(world m: float4x4) { self.init(.world(transform: m)) }
    public convenience init(plane a: AnchoringComponent.Target.Alignment, classification c: AnchoringComponent.Target.Classification = .any, minimumBounds b: SIMD2<Float> = SIMD2()) { self.init(.plane(a, classification: c, minimumBounds: b)) }
}
@MainActor @preconcurrency open class PerspectiveCamera: Entity, HasPerspectiveCamera { public required init() { super.init(); set(PerspectiveCameraComponent()) } }
@MainActor @preconcurrency open class PointLight: Entity, HasPointLight { public required init() { super.init(); set(PointLightComponent()) } }
@MainActor @preconcurrency open class DirectionalLight: Entity, HasDirectionalLight { public required init() { super.init(); set(DirectionalLightComponent()) } }
@MainActor @preconcurrency open class SpotLight: Entity, HasSpotLight { public required init() { super.init(); set(SpotLightComponent()) } }
/// A place that says who comes in and goes out of it.
@MainActor @preconcurrency open class TriggerVolume: Entity, HasCollision {
    public required init() { super.init() }
    public convenience init(shape s: ShapeResource, filter f: CollisionFilter = .sensor) { self.init(shapes: [s], filter: f) }
    public convenience init(shapes s: [ShapeResource], filter f: CollisionFilter = .sensor) { self.init(); collision = CollisionComponent(shapes: s, mode: .trigger, filter: f) }
}
@MainActor @preconcurrency open class BodyTrackedEntity: Entity, HasModel, HasBodyTracking { public required init() { super.init() } }
