import SpriteKit
import SwiftUI
import XCTest

/// A scene by its own clock: who is called and when, where its nodes are, what moves them, and who hits whom.
@MainActor final class SpriteTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow.ofThePhone(); window.rootViewController = UIViewController(); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    override func tearDown() async throws { window.isHidden = true }

    /// It says what it is told, for as many pictures as it is asked.
    private final class Stage: SKScene, SKPhysicsContactDelegate {
        var said: [String] = [], times: [TimeInterval] = [], looks: (() -> Void)?
        override func sceneDidLoad() { said.append("load") }
        override func didMove(to view: SKView) { said.append("on") }
        override func willMove(from view: SKView) { said.append("off") }
        override func didChangeSize(_ old: CGSize) { said.append("size") }
        override func update(_ now: TimeInterval) { times.append(now); if times.count == 2 { said.append("update") } }
        override func didEvaluateActions() { if times.count == 2 { said.append("actions") } }
        override func didSimulatePhysics() { if times.count == 2 { said.append("physics") } }
        override func didApplyConstraints() { if times.count == 2 { said.append("constraints") } }
        override func didFinishUpdate() { if times.count == 2 { said.append("finish") }; looks?() }
        func didBegin(_ c: SKPhysicsContact) { said.append("meets \([c.bodyA.node?.name ?? "-", c.bodyB.node?.name ?? "-"].sorted().joined(separator: " "))") }
        func didEnd(_ c: SKPhysicsContact) { said.append("parts") }
    }
    private func show(_ s: SKScene, size: CGSize = CGSize(width: 300, height: 400)) -> SKView {
        let v = SKView(frame: CGRect(origin: CGPoint(x: 20, y: 100), size: size))
        window.rootViewController!.view.addSubview(v)
        v.presentScene(s)
        return v
    }
    /// Where one may wait, `run` is the one that waits for the end.
    private func go(_ n: SKNode, _ a: SKAction, _ key: String? = nil, then: (() -> Void)? = nil) { if let then { n.run(a, completion: then) } else if let key { n.run(a, withKey: key) } else { n.run(a) } }
    private func until(_ limit: TimeInterval = 4, _ done: () -> Bool) async { let end = Date().addingTimeInterval(limit); while !done(), Date() < end { try? await Task.sleep(for: .milliseconds(5)) } }

    func testTheTree() {
        let s = SKScene(size: CGSize(width: 200, height: 100)), a = SKNode(), b = SKSpriteNode(color: .red, size: CGSize(width: 20, height: 10)), c = SKSpriteNode(color: .blue, size: CGSize(width: 4, height: 4))
        (a.name, b.name, c.name) = ("group", "box", "box")
        s.addChild(a); a.addChild(b); b.addChild(c)
        a.position = CGPoint(x: 100, y: 50); a.zRotation = .pi / 2; b.position = CGPoint(x: 10, y: 0); b.setScale(2); c.position = CGPoint(x: 5, y: 0)
        let p = s.convert(CGPoint.zero, from: c)
        XCTAssertEqual(p.x, 100, accuracy: 0.001); XCTAssertEqual(p.y, 70, accuracy: 0.001)
        let q = a.convert(p, from: s)
        XCTAssertEqual(q.x, 20, accuracy: 0.001); XCTAssertEqual(q.y, 0, accuracy: 0.001)
        XCTAssertEqual(b.size, CGSize(width: 40, height: 20))
        XCTAssertEqual(b.frame, CGRect(x: -10, y: -10, width: 40, height: 20))
        XCTAssertTrue(c.inParentHierarchy(a)); XCTAssertTrue(c.scene === s)
        // A name is looked for among the children, and with two strokes in all that is below.
        XCTAssertNil(s.childNode(withName: "box"))
        XCTAssertTrue(s.childNode(withName: "group/box") === b)
        XCTAssertEqual(s["//box"].count, 2)
        XCTAssertEqual(s["//b*"].count, 2)
        XCTAssertTrue(c.childNode(withName: "..") === b)
        XCTAssertTrue(s.atPoint(CGPoint(x: 100, y: 70)) === c)
        XCTAssertEqual(Set(s.nodes(at: CGPoint(x: 100, y: 52)).compactMap(\.name)), ["group", "box"])
        XCTAssertTrue(s.atPoint(CGPoint(x: 5, y: 5)) === s)
        c.move(toParent: s)
        XCTAssertEqual(c.position.y, 70, accuracy: 0.001)
        XCTAssertEqual(c.zRotation, .pi / 2, accuracy: 0.001)
        XCTAssertEqual(c.xScale, 2, accuracy: 0.001)
        let twin = a.copy() as! SKNode
        XCTAssertNil(twin.parent); XCTAssertEqual(twin.children.count, 1); XCTAssertEqual((twin.children[0] as? SKSpriteNode)?.size.width, 40)
    }

    func testAPictureOfASceneIsMadeInOrder() async {
        let s = Stage(size: CGSize(width: 300, height: 400))
        XCTAssertEqual(s.said, ["size", "load"])
        let v = show(s)
        await until { s.times.count > 3 }
        XCTAssertEqual(s.said.filter { $0 != "size" }, ["load", "on", "update", "actions", "physics", "constraints", "finish"])
        XCTAssertEqual(s.times[3] - s.times[2], 1 / 60, accuracy: 0.02)
        XCTAssertTrue(s.view === v); XCTAssertTrue(v.scene === s)
        // One that is paused is asked for nothing.
        s.isPaused = true
        let n = SKNode(); s.addChild(n); go(n, .moveBy(x: 10, y: 0, duration: 0.02))
        try? await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(n.position.x, 0)
        v.presentScene(nil)
        XCTAssertEqual(s.said.last, "off"); XCTAssertNil(s.view)
    }

    func testActions() async {
        let s = Stage(size: CGSize(width: 300, height: 400)), goes = SKNode(), back = SKNode(), turns = SKNode(), grows = SKSpriteNode(color: .red, size: CGSize(width: 10, height: 10)), leaves = SKNode(), slow = SKNode()
        var said: [String] = []
        for n in [goes, back, turns, grows, leaves, slow] { s.addChild(n) }
        go(goes, .sequence([.moveBy(x: 30, y: 10, duration: 0.1), .run { said.append("middle") }, .group([.moveTo(x: 100, duration: 0.1), .fadeAlpha(to: 0.5, duration: 0.05)]), .wait(forDuration: 0.02)]), then: { said.append("end") })
        let there = SKAction.moveBy(x: 30, y: 0, duration: 0.1)
        go(back, .sequence([there, there.reversed()])); go(back, .repeatForever(.rotate(byAngle: 1, duration: 0.1)), "spin")
        turns.zRotation = 3; go(turns, .rotate(toAngle: -3, duration: 0.05, shortestUnitArc: true))
        go(grows, .group([.resize(toWidth: 30, height: 20, duration: 0.05), .colorize(with: .blue, colorBlendFactor: 1, duration: 0.05)]))
        go(leaves, .sequence([.wait(forDuration: 0.05), .removeFromParent()]))
        slow.speed = 0.5; go(slow, .moveBy(x: 100, y: 0, duration: 10))
        XCTAssertEqual(SKAction.sequence([.wait(forDuration: 1), .group([.wait(forDuration: 2), .wait(forDuration: 3)]), .repeat(.wait(forDuration: 1), count: 3)]).duration, 7, accuracy: 0.0001)
        XCTAssertTrue(back.hasActions()); XCTAssertNotNil(back.action(forKey: "spin"))
        _ = show(s)
        await until { said.last == "end" }
        XCTAssertEqual(said, ["middle", "end"])
        XCTAssertEqual(goes.position.x, 100, accuracy: 0.001); XCTAssertEqual(goes.position.y, 10, accuracy: 0.001); XCTAssertEqual(goes.alpha, 0.5, accuracy: 0.001)
        XCTAssertFalse(goes.hasActions())
        XCTAssertEqual(back.position.x, 0, accuracy: 0.01); XCTAssertGreaterThan(back.zRotation, 1.5)
        // The short way is over the half turn, and it ends at just the angle that was asked for.
        XCTAssertEqual(turns.zRotation, -3, accuracy: 0.001)
        XCTAssertEqual(grows.size, CGSize(width: 30, height: 20)); XCTAssertEqual(grows.colorBlendFactor, 1)
        XCTAssertNil(leaves.parent)
        XCTAssertEqual(slow.position.x, CGFloat(s.times.last! - s.times[0]) * 5, accuracy: 0.5)
        back.removeAction(forKey: "spin"); XCTAssertFalse(back.hasActions())
    }

    /// Each way to begin and end is a curve of its own, and the speed of a node is felt with the picture after it was set.
    func testTheWayOfAnAction() async {
        let s = Stage(size: CGSize(width: 300, height: 400)), all = (0..<4).map { _ in SKNode() }, arc = SKNode(), fades = SKNode()
        for (i, n) in all.enumerated() { let a = SKAction.moveBy(x: 100, y: 0, duration: 0.3); a.timingMode = SKActionTimingMode(rawValue: i)!; s.addChild(n); go(n, a) }
        let bent = CGMutablePath(); bent.move(to: .zero); bent.addQuadCurve(to: CGPoint(x: 40, y: 40), control: CGPoint(x: 40, y: 0))
        s.addChild(arc); go(arc, .follow(bent, asOffset: false, orientToPath: true, duration: 0.3))
        // To take back that one fades takes no time, and nothing comes of it.
        s.addChild(fades); go(fades, .sequence([.fadeOut(withDuration: 0.05), SKAction.fadeOut(withDuration: 5).reversed(), .moveBy(x: 1, y: 0, duration: 0.01)]))
        var seen: [(Double, [CGFloat])] = []
        s.looks = { seen.append((s.times.last! - s.times[0], all.map(\.position.x))); if seen.count == 1 { XCTAssertEqual(arc.zRotation, 0) } }
        _ = show(s)
        await until { all.allSatisfy { !$0.hasActions() } && !arc.hasActions() && !fades.hasActions() }
        XCTAssertGreaterThan(seen.count, 5)
        for (t, x) in seen {
            let u = CGFloat(min(1, t / 0.3)), ways = [u, u * u * (2 - u), u * (1 + u - u * u), u * u * (3 - 2 * u)]
            for (a, b) in zip(x, ways) { XCTAssertEqual(a, b * 100, accuracy: 0.6, "\(t)") }
        }
        XCTAssertEqual(arc.position.x, 40, accuracy: 3); XCTAssertEqual(arc.zRotation, 0, accuracy: 0.25)
        XCTAssertEqual(fades.alpha, 0, accuracy: 0.001); XCTAssertEqual(fades.position.x, 1, accuracy: 0.001)
        XCTAssertEqual(SKAction.repeatForever(.wait(forDuration: 1)).duration, 0); XCTAssertEqual(SKAction.fadeIn(withDuration: 2).reversed().duration, 0)
    }

    func testBodiesFallMeetAndRest() async {
        let s = Stage(size: CGSize(width: 300, height: 400)), ball = SKShapeNode(circleOfRadius: 10), box = SKSpriteNode(color: .red, size: CGSize(width: 20, height: 20)), ghost = SKSpriteNode(color: .blue, size: CGSize(width: 10, height: 10)), still = SKSpriteNode(color: .blue, size: CGSize(width: 10, height: 10))
        (s.name, ball.name, box.name, ghost.name) = ("walls", "ball", "box", "ghost")
        s.physicsBody = SKPhysicsBody(edgeLoopFrom: CGRect(x: 0, y: 0, width: 300, height: 400)); s.physicsWorld.contactDelegate = s
        ball.physicsBody = SKPhysicsBody(circleOfRadius: 10); box.physicsBody = SKPhysicsBody(rectangleOf: box.size); ghost.physicsBody = SKPhysicsBody(rectangleOf: ghost.size); still.physicsBody = SKPhysicsBody(rectangleOf: still.size)
        XCTAssertEqual(box.physicsBody!.area, 400 / 150 / 150, accuracy: 0.0005); XCTAssertEqual(box.physicsBody!.mass, box.physicsBody!.area, accuracy: 0.0001)
        ball.position = CGPoint(x: 50, y: 60); box.position = CGPoint(x: 150, y: 40); ghost.position = CGPoint(x: 250, y: 100); still.position = CGPoint(x: 200, y: 300)
        ball.physicsBody!.contactTestBitMask = 1; s.physicsBody!.categoryBitMask = 1; ghost.physicsBody!.collisionBitMask = 0; still.physicsBody!.affectedByGravity = false
        for n in [ball, box, ghost, still] { s.addChild(n) }
        _ = show(s)
        await until { box.physicsBody!.isResting && ball.physicsBody!.isResting }
        XCTAssertEqual(s.said.filter { $0.hasPrefix("meets") }.first, "meets ball walls")
        // What lies on an edge keeps a little off it, a box more than a ball.
        XCTAssertEqual(ball.position.y, 11.3, accuracy: 0.3); XCTAssertEqual(box.position.y, 12.4, accuracy: 0.3); XCTAssertEqual(box.position.x, 150, accuracy: 0.5)
        XCTAssertLessThan(ghost.position.y, 0)
        XCTAssertEqual(still.position, CGPoint(x: 200, y: 300))
        XCTAssertTrue(s.physicsWorld.body(at: box.position) === box.physicsBody)
        XCTAssertEqual(box.physicsBody!.allContactedBodies().count, 1)
        // A kick is a change of speed by what it weighs.
        still.physicsBody!.applyImpulse(CGVector(dx: still.physicsBody!.mass * 30, dy: 0))
        XCTAssertEqual(still.physicsBody!.velocity.dx, 30, accuracy: 0.01)
        let from = still.position.x
        await until(1) { still.position.x > from + 3 }
        XCTAssertGreaterThan(still.position.x, from + 3); XCTAssertEqual(still.position.y, 300, accuracy: 0.01)
    }

    /// Who is at a place, in a room and on a line
    func testWhoIsWhere() async {
        let s = Stage(size: CGSize(width: 300, height: 400)); s.physicsWorld.gravity = .zero
        for (name, x, b) in [("ball", 100, SKPhysicsBody(circleOfRadius: 20)), ("box", 200, SKPhysicsBody(rectangleOf: CGSize(width: 30, height: 30))), ("edge", 250, SKPhysicsBody(edgeFrom: CGPoint(x: 0, y: -40), to: CGPoint(x: 0, y: 40)))] as [(String, CGFloat, SKPhysicsBody)] {
            let n = SKNode(); (n.name, n.position, n.physicsBody) = (name, CGPoint(x: x, y: 100), b); s.addChild(n)
        }
        _ = show(s)
        await until { s.times.count > 2 }
        let w = s.physicsWorld
        XCTAssertEqual(w.body(at: CGPoint(x: 110, y: 110))?.node?.name, "ball"); XCTAssertNil(w.body(at: CGPoint(x: 150, y: 100))); XCTAssertEqual(w.body(at: CGPoint(x: 205, y: 90))?.node?.name, "box")
        XCTAssertEqual(w.body(in: CGRect(x: 110, y: 90, width: 20, height: 20))?.node?.name, "ball"); XCTAssertNil(w.body(in: CGRect(x: 140, y: 90, width: 20, height: 20)))
        var met: [(String, CGPoint, CGVector)] = []
        w.enumerateBodies(alongRayStart: CGPoint(x: 0, y: 100), end: CGPoint(x: 300, y: 100)) { b, p, n, _ in met.append((b.node!.name!, p, n)) }
        XCTAssertEqual(Set(met.map(\.0)), ["ball", "box", "edge"])
        for (name, x) in [("ball", 80), ("box", 185), ("edge", 250)] as [(String, CGFloat)] { let m = met.first { $0.0 == name }; XCTAssertEqual(m?.1.x ?? 0, x, accuracy: 1, name); XCTAssertEqual(m?.2.dx ?? 0, -1, accuracy: 0.001, name) }
        XCTAssertEqual(w.body(alongRayStart: CGPoint(x: 150, y: 100), end: CGPoint(x: 210, y: 100))?.node?.name, "box")
    }

    func testAnActionThatMovesABodyAndConstraints() async {
        let s = Stage(size: CGSize(width: 300, height: 400)), leads = SKNode(), looks = SKNode(), held = SKNode()
        for n in [leads, looks, held] { s.addChild(n) }
        looks.position = CGPoint(x: 100, y: 100); looks.constraints = [.orient(to: leads, offset: SKRange(constantValue: 0))]
        held.constraints = [.positionX(SKRange(lowerLimit: 20, upperLimit: 40), y: SKRange(constantValue: 7))]
        leads.position = CGPoint(x: 100, y: 200); go(held, .moveBy(x: 200, y: 0, duration: 0.05))
        _ = show(s)
        await until { s.times.count > 6 }
        XCTAssertEqual(looks.zRotation, .pi / 2, accuracy: 0.001)
        XCTAssertEqual(held.position, CGPoint(x: 40, y: 7))
    }

    func testPlacesOfTheView() {
        let s = SKScene(size: CGSize(width: 100, height: 100)), v = show(s, size: CGSize(width: 300, height: 400))
        // Each way to fit the scene into its view
        for (mode, at) in [(SKSceneScaleMode.fill, CGPoint(x: 50, y: 75)), (.aspectFit, CGPoint(x: 50, y: 250.0 / 3)), (.aspectFill, CGPoint(x: 50, y: 75))] as [(SKSceneScaleMode, CGPoint)] {
            s.scaleMode = mode
            let p = s.convertPoint(fromView: CGPoint(x: 150, y: 100))
            XCTAssertEqual(p.x, at.x, accuracy: 0.01, "\(mode.rawValue)"); XCTAssertEqual(p.y, at.y, accuracy: 0.01, "\(mode.rawValue)")
            XCTAssertEqual(s.convertPoint(toView: p).y, 100, accuracy: 0.01)
        }
        let t = SKScene(size: CGSize(width: 100, height: 100)); t.scaleMode = .resizeFill; v.presentScene(t)
        XCTAssertEqual(t.size, CGSize(width: 300, height: 400))
        let c = SKCameraNode(); t.addChild(c); t.camera = c; c.position = CGPoint(x: 10, y: 20); c.setScale(2)
        let p = t.convertPoint(fromView: CGPoint(x: 150, y: 200))
        XCTAssertEqual(p.x, 10, accuracy: 0.01); XCTAssertEqual(p.y, 20, accuracy: 0.01)
        XCTAssertEqual(t.convertPoint(fromView: CGPoint(x: 151, y: 200)).x, 12, accuracy: 0.01)
    }

    func testWhatIsDrawn() throws {
        let s = SKScene(size: CGSize(width: 40, height: 40)), red = SKSpriteNode(color: .red, size: CGSize(width: 20, height: 20)), blue = SKSpriteNode(color: .blue, size: CGSize(width: 20, height: 20)), v = show(s, size: CGSize(width: 40, height: 40))
        s.backgroundColor = .white; red.anchorPoint = .zero; blue.anchorPoint = .zero; blue.position = CGPoint(x: 10, y: 0); red.zPosition = 1
        s.addChild(red); s.addChild(blue)
        let t = try XCTUnwrap(v.texture(from: s)), i = t.cgImage()
        let k = i.width / 40, room = CGContext(data: nil, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        room.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
        /// By the scene's own places, from below
        func at(_ x: Int, _ y: Int) -> [Int] { let p = room.data!.assumingMemoryBound(to: UInt8.self) + ((39 - y) * k + k / 2) * i.width * 4 + (x * k + k / 2) * 4; return [Int(p[0]) / 250, Int(p[1]) / 250, Int(p[2]) / 250] }
        XCTAssertEqual(at(5, 5), [1, 0, 0]); XCTAssertEqual(at(15, 5), [1, 0, 0]); XCTAssertEqual(at(25, 5), [0, 0, 1]); XCTAssertEqual(at(25, 25), [1, 1, 1])
    }

    func testAnArchive() throws {
        let s = SKScene(size: CGSize(width: 30, height: 40)), b = SKSpriteNode(color: .red, size: CGSize(width: 20, height: 10))
        b.name = "box"; b.position = CGPoint(x: 3, y: 4); b.zRotation = 0.5; b.userData = ["worth": 7]; s.addChild(b)
        let d = try NSKeyedArchiver.archivedData(withRootObject: s, requiringSecureCoding: false)
        let c = try NSKeyedUnarchiver(forReadingFrom: d); c.requiresSecureCoding = false
        let t = try XCTUnwrap(c.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? SKScene), e = try XCTUnwrap(t.childNode(withName: "box") as? SKSpriteNode)
        XCTAssertEqual(t.size, s.size); XCTAssertEqual(e.position, b.position); XCTAssertEqual(e.size, b.size); XCTAssertEqual(e.zRotation, 0.5, accuracy: 0.0001); XCTAssertEqual(e.userData?["worth"] as? Int, 7)
    }

    /// What a node, its body and its actions say of themselves is in a file again, and goes on from there.
    func testAnArchiveOfMore() async throws {
        let s = SKScene(size: CGSize(width: 300, height: 400)), box = SKSpriteNode(color: .blue, size: CGSize(width: 20, height: 20)), line = SKShapeNode(circleOfRadius: 5), word = SKLabelNode(text: "Words"), shut = SKCropNode(), rain = SKEmitterNode()
        (box.name, line.name, word.name, shut.name, rain.name) = ("box", "line", "word", "shut", "rain")
        for n in [box, line, word, shut, rain] { s.addChild(n) }
        let b = SKPhysicsBody(rectangleOf: box.size); b.mass = 2; b.friction = 0.5; b.categoryBitMask = 6; box.physicsBody = b; s.physicsWorld.gravity = .zero; s.physicsWorld.speed = 0.5
        go(box, .sequence([.group([.moveBy(x: 30, y: 0, duration: 0.05), .fadeAlpha(to: 0.5, duration: 0.05)]), .scale(to: 2, duration: 0.05), .hide()]))
        box.constraints = [.positionY(SKRange(constantValue: 9))]
        (line.strokeColor, line.lineWidth) = (.red, 3); (word.fontSize, word.fontColor, word.horizontalAlignmentMode) = (20, .green, .right)
        shut.maskNode = SKSpriteNode(color: .white, size: CGSize(width: 9, height: 9)); (rain.particleBirthRate, rain.particleLifetime, rain.emissionAngle) = (7, 2, 1)
        let d = try NSKeyedArchiver.archivedData(withRootObject: s, requiringSecureCoding: false), c = try NSKeyedUnarchiver(forReadingFrom: d); c.requiresSecureCoding = false
        let t = try XCTUnwrap(c.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? SKScene)
        func find<N: SKNode>(_ n: String) throws -> N { try XCTUnwrap(t.childNode(withName: n) as? N) }
        let box2: SKSpriteNode = try find("box"), line2: SKShapeNode = try find("line"), word2: SKLabelNode = try find("word"), shut2: SKCropNode = try find("shut"), rain2: SKEmitterNode = try find("rain")
        XCTAssertEqual(t.physicsWorld.gravity, .zero); XCTAssertEqual(t.physicsWorld.speed, 0.5)
        let b2 = try XCTUnwrap(box2.physicsBody)
        XCTAssertEqual(b2.mass, 2, accuracy: 0.001); XCTAssertEqual(b2.friction, 0.5); XCTAssertEqual(b2.categoryBitMask, 6)
        XCTAssertEqual(line2.lineWidth, 3); XCTAssertEqual(line2.strokeColor, .red); XCTAssertEqual(line2.frame, line.frame)
        XCTAssertEqual(word2.text, "Words"); XCTAssertEqual(word2.fontSize, 20); XCTAssertEqual(word2.horizontalAlignmentMode, .right); XCTAssertEqual(word2.frame, word.frame)
        XCTAssertEqual((shut2.maskNode as? SKSpriteNode)?.size, CGSize(width: 9, height: 9))
        XCTAssertEqual(rain2.particleBirthRate, 7); XCTAssertEqual(rain2.particleLifetime, 2); XCTAssertEqual(rain2.emissionAngle, 1, accuracy: 0.001)
        _ = show(t)
        await until { box2.isHidden }
        // It went there in as many steps as there were pictures.
        XCTAssertEqual(box2.position.x, 30, accuracy: 0.001); XCTAssertEqual(box2.position.y, 9, accuracy: 0.001); XCTAssertEqual(box2.alpha, 0.5, accuracy: 0.001); XCTAssertEqual(box2.xScale, 2, accuracy: 0.001)
    }

    func testWhatTheySay() {
        let n = SKSpriteNode(color: .red, size: CGSize(width: 20, height: 10)); n.name = "box"; n.position = CGPoint(x: 1, y: 2)
        XCTAssertEqual(n.description, "<SKSpriteNode> name:'box' texture:['nil'] position:{1, 2} scale:{1.00, 1.00} size:{20, 10} anchor:{0.5, 0.5} rotation:0.00")
        XCTAssertTrue(SKAction.moveBy(x: 1, y: 2, duration: 3).description.hasPrefix("<SKMove: 0x")); XCTAssertTrue(SKAction.fadeIn(withDuration: 1).description.hasPrefix("<SKFade: 0x"))
        XCTAssertTrue(SKPhysicsBody(circleOfRadius: 5).description.hasPrefix("<SKPhysicsBody> type:<Circle>"))
        XCTAssertEqual("\(CGVector(dx: 0, dy: -9.5))", "(0.0, -9.5)")
    }

    func testASceneInSwiftUI() async {
        struct Game: View { let scene: SKScene; var body: some View { SpriteView(scene: scene).frame(width: 200, height: 100) } }
        let s = Stage(size: CGSize(width: 200, height: 100))
        window.rootViewController = UIHostingController(rootView: Game(scene: s)); window.layoutIfNeeded()
        await until { s.times.count > 2 }
        XCTAssertEqual(s.view?.bounds.size, CGSize(width: 200, height: 100))
        XCTAssertEqual(s.said.filter { $0 == "on" }.count, 1)
    }
}
