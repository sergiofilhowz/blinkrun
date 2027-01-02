import Combine
import RealityKit
import SwiftUI
import UIKit
import XCTest

@MainActor final class RealityTests: XCTestCase {
    private func near(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ by: Float = 0.001, file: StaticString = #filePath, line: UInt = #line) { XCTAssert(simd_distance(a, b) < by, "\(a) isn't \(b)", file: file, line: line) }

    func testAPlaceIsSaidFromWhereItIsAsked() {
        let a = Entity(), b = Entity(), c = Entity()
        a.addChild(b); b.addChild(c)
        a.position = [1, 0, 0]; a.scale = [2, 2, 2]
        b.position = [0, 1, 0]; b.orientation = simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
        c.position = [1, 0, 0]
        near(c.position(relativeTo: nil), [1, 4, 0])
        near(c.position(relativeTo: a), [0, 2, 0])
        near(c.scale(relativeTo: nil), [2, 2, 2])
        c.setPosition([1, 0, 0], relativeTo: nil)
        near(c.position, [-1, 0, 0])
        near(c.convert(position: [0, 0, 0], to: a), [0, 0, 0])
        b.removeChild(c, preservingWorldTransform: true)
        XCTAssertNil(c.parent)
        near(c.position, [1, 0, 0]); near(c.scale, [2, 2, 2])
    }
    func testAForceIsTakenBackBeforeItActs() {
        let a = ModelEntity(mesh: .generateBox(size: 1), materials: [], collisionShape: .generateBox(size: [1, 1, 1]), mass: 2)
        a.physicsMotion = PhysicsMotionComponent(linearVelocity: [1, 0, 0])
        a.addForce([0, 600, 0], relativeTo: nil)
        a.clearForcesAndTorques()
        near(a.physicsMotion?.linearVelocity ?? [9, 9, 9], [1, 0, 0])
    }
    func testLookingAtSomethingTurnsItsBackward() {
        let a = Entity()
        a.look(at: [0, 0, 0], from: [0, 0, 2], relativeTo: nil)
        near(a.position, [0, 0, 2])
        near(a.orientation.act([0, 0, -1]), [0, 0, -1])
        a.look(at: [5, 0, 0], from: [0, 0, 0], relativeTo: nil)
        near(a.orientation.act([0, 0, -1]), [1, 0, 0])
        near(a.orientation.act([0, 1, 0]), [0, 1, 0])
    }
    func testAnEntityIsFoundAndCopied() {
        let a = Entity(), b = ModelEntity(mesh: .generateBox(size: 0.2), materials: [SimpleMaterial(color: .red, isMetallic: false)]), c = Entity()
        a.addChild(b); b.addChild(c); (a.name, b.name, c.name) = ("a", "b", "c")
        XCTAssert(a.findEntity(named: "c") === c)
        XCTAssertNil(a.findEntity(named: "d"))
        let d = a.clone(recursive: true)
        XCTAssertEqual(d.children.count, 1)
        XCTAssert(d.children[0] is ModelEntity)
        XCTAssertEqual(d.findEntity(named: "b")?.components.has(ModelComponent.self), true)
        XCTAssertNotEqual(d.id, a.id)
        XCTAssertEqual(a.clone(recursive: false).children.count, 0)
        XCTAssertEqual(c.components.count, 1 + (c.components.has(SynchronizationComponent.self) ? 1 : 0))
    }
    func testWhatIsSeenHasABox() {
        let b = ModelEntity(mesh: .generateBox(width: 0.2, height: 0.4, depth: 0.6)), s = ModelEntity(mesh: .generateSphere(radius: 0.5)), top = Entity()
        near(b.visualBounds(relativeTo: nil).extents, [0.2, 0.4, 0.6])
        near(MeshResource.generatePlane(width: 1, depth: 2).bounds.extents, [1, 0, 2])
        near(MeshResource.generatePlane(width: 1, height: 2).bounds.extents, [1, 2, 0])
        top.addChild(b); top.addChild(s)
        s.position = [2, 0, 0]
        let all = top.visualBounds(relativeTo: nil)
        XCTAssertEqual(all.min.x, -0.1, accuracy: 0.001)
        XCTAssertEqual(all.max.x, 2.5, accuracy: 0.01)
        XCTAssert(Entity().visualBounds(relativeTo: nil).isEmpty)
    }
    func testAnAppsOwnSurface() throws {
        var d = MeshDescriptor(name: "roof")
        d.positions = MeshBuffers.Positions([[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0]])
        d.primitives = .polygons([4], [0, 1, 2, 3])
        let m = try MeshResource.generate(from: [d])
        near(m.bounds.extents, [1, 1, 0])
        XCTAssertEqual(m.expectedMaterialCount, 1)
    }
    private func view() -> ARView { ARView(frame: CGRect(x: 0, y: 0, width: 200, height: 200), cameraMode: .nonAR, automaticallyConfigureSession: false) }
    func testARayMeetsWhatIsInItsWay() async throws {
        let v = view(), a = AnchorEntity(world: [0, 0, 0])
        func body(_ s: ShapeResource, _ p: SIMD3<Float>, _ n: String) { let e = ModelEntity(); e.name = n; e.position = p; e.collision = CollisionComponent(shapes: [s]); a.addChild(e) }
        body(.generateBox(size: [1, 1, 1]), [0, 0, 0], "box")
        body(.generateSphere(radius: 0.5), [0, 0, -3], "ball")
        body(.generateCapsule(height: 2, radius: 0.25), [0, 0, -6], "pill")
        body(try await .generateConvex(from: [[-1, -1, 0], [1, -1, 0], [0, 1, 0], [0, 0, 1]]), [0, 0, -10], "peak")
        v.scene.addAnchor(a)
        let hits = v.scene.raycast(from: [0, 0, 5], to: [0, 0, -20])
        XCTAssertEqual(hits.map(\.entity.name), ["box", "ball", "pill", "peak"])
        near(hits[0].position, [0, 0, 0.5]); near(hits[0].normal, [0, 0, 1]); XCTAssertEqual(hits[0].distance, 4.5, accuracy: 0.001)
        near(hits[1].position, [0, 0, -2.5]); near(hits[2].position, [0, 0, -5.75]); near(hits[3].position, [0, 0, -9], 0.01)
        XCTAssertEqual(v.scene.raycast(from: [0, 0, 5], to: [0, 0, -20], query: .nearest).count, 1)
        XCTAssertEqual(v.scene.raycast(origin: [0, 0, 5], direction: [0, 1, 0]).count, 0)
        XCTAssertEqual(v.scene.raycast(origin: [0, 0, 5], direction: [0, 0, -1], length: 3).count, 0)
    }
    private struct Spin: Component { var turns = 0 }
    private final class Spinner: System {
        static let query = EntityQuery(where: .has(Spin.self))
        init(scene: RealityKit.Scene) {}
        func update(context: SceneUpdateContext) { for e in context.entities(matching: Self.query, updatingSystemWhen: .rendering) { e.components[Spin.self]!.turns += 1 } }
    }
    private func shown(_ v: UIView, _ f: () async throws -> Void) async rethrows {
        let w = UIWindow(frame: UIScreen.main.bounds), c = UIViewController()
        w.rootViewController = c; w.makeKeyAndVisible(); c.view.addSubview(v)
        defer { w.isHidden = true }
        try await f()
    }
    private func wait(_ s: Double) async throws { try await Task.sleep(for: .seconds(s)) }
    func testASystemRunsForEachPicture() async throws {
        Spin.registerComponent(); Spinner.registerSystem()
        let v = view(), a = AnchorEntity(world: [0, 0, 0]), e = Entity(), other = Entity()
        e.components.set(Spin()); a.addChild(e); a.addChild(other); v.scene.addAnchor(a)
        var ticks = 0, sum = 0.0
        let on = v.scene.subscribe(to: SceneEvents.Update.self) { ticks += 1; sum += $0.deltaTime }
        try await shown(v) { try await wait(0.5) }
        on.cancel()
        XCTAssertGreaterThan(ticks, 5)
        XCTAssertEqual(sum, 0.5, accuracy: 0.3)
        XCTAssertGreaterThan(e.components[Spin.self]!.turns, 5)
        XCTAssertNil(other.components[Spin.self])
    }
    func testAnEntityMovesAndSaysWhenItIsThere() async throws {
        let v = view(), a = AnchorEntity(world: [0, 0, 0]), e = ModelEntity(mesh: .generateSphere(radius: 0.1))
        a.addChild(e); v.scene.addAnchor(a)
        var ends = 0
        let on = v.scene.subscribe(to: AnimationEvents.PlaybackCompleted.self, on: e) { _ in ends += 1 }
        try await shown(v) {
            try await wait(0.1)
            e.move(to: Transform(translation: [1, 0, 0]), relativeTo: a, duration: 0.4, timingFunction: .linear)
            try await wait(0.2)
            XCTAssertGreaterThan(e.position.x, 0.05); XCTAssertLessThan(e.position.x, 0.95)
            try await wait(0.6)
        }
        near(e.position, [1, 0, 0])
        XCTAssertEqual(ends, 1)
        on.cancel()
    }
    func testWhatTouchesIsTold() async throws {
        let v = view(), a = AnchorEntity(world: [0, 0, 0]), b = ModelEntity(), c = TriggerVolume(shape: .generateBox(size: [1, 1, 1]))
        b.collision = CollisionComponent(shapes: [.generateSphere(radius: 0.5)]); b.position = [3, 0, 0]
        a.addChild(b); a.addChild(c); v.scene.addAnchor(a)
        var said: [String] = [], ons: [any Cancellable] = []
        ons.append(v.scene.subscribe(to: CollisionEvents.Began.self, on: c) { _ in said.append("began") })
        ons.append(v.scene.subscribe(to: CollisionEvents.Ended.self, on: c) { _ in said.append("ended") })
        try await shown(v) {
            try await wait(0.2)
            XCTAssertEqual(said, [])
            b.position = [0.6, 0, 0]
            try await wait(0.2)
            XCTAssertEqual(Set(said), ["began"])
            b.position = [3, 0, 0]
            try await wait(0.2)
        }
        XCTAssertEqual(said.last, "ended")
        ons.forEach { $0.cancel() }
    }
    func testWhatIsMissingIsSaid() async {
        XCTAssertThrowsError(try Entity.load(named: "thereIsNone"))
        do { _ = try await TextureResource(named: "thereIsNone"); XCTFail("found") } catch {}
        do { _ = try await Entity(named: "thereIsNone"); XCTFail("found") } catch {}
    }
    func testAViewHasWhatItWasGiven() async throws {
        var made = 0
        let e = ModelEntity(mesh: .generateBox(size: 0.5), materials: [UnlitMaterial(color: .red)])
        let c = UIHostingController(rootView: RealityView { content in content.add(e); made = content.entities.count; content.camera = .virtual }.frame(width: 200, height: 200))
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = c; w.makeKeyAndVisible()
        defer { w.isHidden = true }
        try await wait(0.5)
        XCTAssertEqual(made, 1)
        XCTAssertNotNil(e.scene)
    }
}
