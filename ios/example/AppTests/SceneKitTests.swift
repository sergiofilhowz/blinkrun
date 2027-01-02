import SceneKit
import XCTest

/// Scenes of three dimensions: nodes, shapes, rays, actions, files and pictures, as an iPhone's SceneKit has them.
@MainActor final class SceneKitTests: XCTestCase {
    private func near(_ a: SCNVector3, _ b: SCNVector3, _ most: Float = 1e-4, line: UInt = #line) { XCTAssertLessThan(max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z)), most, "\(a) is not \(b)", line: line) }

    func testNodesStandInEachOther() {
        let a = SCNNode(), b = SCNNode()
        a.name = "a"; b.name = "b"
        a.addChildNode(b)
        a.position = SCNVector3(1, 2, 3)
        a.eulerAngles = SCNVector3(0, Float.pi / 2, 0)
        b.position = SCNVector3(1, 0, 0)
        near(b.worldPosition, SCNVector3(1, 2, 2))
        near(a.convertPosition(SCNVector3(1, 2, 2), from: nil), SCNVector3(1, 0, 0))
        XCTAssertEqual(a.rotation.w, .pi / 2, accuracy: 1e-5)
        a.scale = SCNVector3(2, 2, 2)
        near(b.worldPosition, SCNVector3(1, 2, 1))
        XCTAssertTrue(a.childNode(withName: "b", recursively: false) === b)
        let c = a.clone()
        XCTAssertEqual(c.childNodes.map(\.name), ["b"])
        XCTAssertFalse(c.childNodes[0] === b)
        b.removeFromParentNode()
        XCTAssertNil(b.parent)
        XCTAssertEqual(c.childNodes.count, 1)
    }

    func testARayFindsWhatIsInItsWay() throws {
        let scene = SCNScene(), box = SCNNode(geometry: SCNBox(width: 1, height: 2, length: 3, chamferRadius: 0))
        XCTAssertEqual(box.geometry!.elements.map(\.primitiveCount).reduce(0, +), 12)
        near(box.boundingBox.min, SCNVector3(-0.5, -1, -1.5))
        box.position.z = -5
        scene.rootNode.addChildNode(box)
        let hit = try XCTUnwrap(scene.rootNode.hitTestWithSegment(from: SCNVector3(0, 0, 0), to: SCNVector3(0, 0, -10)).first)
        XCTAssertTrue(hit.node === box)
        near(hit.worldCoordinates, SCNVector3(0, 0, -3.5))
        near(hit.localCoordinates, SCNVector3(0, 0, 1.5))
        near(hit.worldNormal, SCNVector3(0, 0, 1))
        XCTAssertTrue(scene.rootNode.hitTestWithSegment(from: SCNVector3(2, 0, 0), to: SCNVector3(2, 0, -10)).isEmpty)
    }

    func testWhereAPlaceIsOnTheScreen() {
        let view = SCNView(frame: CGRect(x: 0, y: 0, width: 200, height: 100)), eye = SCNNode()
        view.scene = SCNScene()
        eye.camera = SCNCamera()
        eye.camera!.fieldOfView = 90
        eye.position.z = 10
        view.scene!.rootNode.addChildNode(eye)
        view.pointOfView = eye
        let p = view.projectPoint(SCNVector3(5, 5, 0))
        XCTAssertEqual(p.x, 125, accuracy: 0.01)
        XCTAssertEqual(p.y, 25, accuracy: 0.01)
        near(view.unprojectPoint(p), SCNVector3(5, 5, 0), 1e-2)
    }

    func testAnActionTakesItsTime() {
        let scene = SCNScene(), node = SCNNode(), eye = SCNRenderer(device: nil, options: nil)
        scene.rootNode.addChildNode(node)
        eye.scene = scene
        node.runAction(.sequence([.moveBy(x: 2, y: 0, z: 0, duration: 1), .fadeOpacity(to: 0.5, duration: 1)]))
        for t in stride(from: 0.0, through: 1.5, by: 0.25) { eye.update(atTime: 10 + t) }
        XCTAssertEqual(node.presentation.position.x, 2, accuracy: 1e-4)
        XCTAssertEqual(node.presentation.opacity, 0.75, accuracy: 0.13)
        for t in stride(from: 1.75, through: 3, by: 0.25) { eye.update(atTime: 10 + t) }
        XCTAssertFalse(node.hasActions)
        XCTAssertEqual(node.opacity, 0.5, accuracy: 1e-4)
    }

    func testASceneGoesIntoAFileAndBack() throws {
        let scene = SCNScene(), node = SCNNode(geometry: SCNGeometry(sources: [SCNGeometrySource(vertices: [SCNVector3(0, 0, 0), SCNVector3(1, 0, 0), SCNVector3(0, 1, 0)])], elements: [SCNGeometryElement(indices: [0, 1, 2] as [UInt16], primitiveType: .triangles)]))
        node.name = "three corners"
        node.position = SCNVector3(1, 2, 3)
        node.geometry!.firstMaterial = SCNMaterial()
        node.geometry!.firstMaterial!.diffuse.contents = UIColor.red
        node.light = SCNLight()
        node.light!.type = .spot
        scene.rootNode.addChildNode(node)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("three.scn")
        XCTAssertTrue(scene.write(to: url, options: nil, delegate: nil, progressHandler: nil))
        let back = try XCTUnwrap(SCNScene(url: url, options: nil).rootNode.childNode(withName: "three corners", recursively: true))
        near(back.position, node.position)
        XCTAssertEqual(back.light?.type, .spot)
        XCTAssertEqual(back.geometry?.sources.first?.vectorCount, 3)
        XCTAssertEqual(back.geometry?.elements.first?.primitiveCount, 1)
        XCTAssertEqual((back.geometry?.firstMaterial?.diffuse.contents as? UIColor)?.cgColor.components?.map { ($0 * 100).rounded() }, [100, 0, 0, 100])
    }

    /// What lies in front hides what lies behind, and a surface without light has just its colour.
    func testWhatIsInFrontIsSeen() throws {
        let scene = SCNScene(), eye = SCNNode(), renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
        eye.camera = SCNCamera()
        eye.position.z = 5
        scene.rootNode.addChildNode(eye)
        scene.background.contents = UIColor.blue
        for (c, z, w) in [(UIColor.red, 0, 1), (.green, 1, 0.5), (.white, -1, 2)] as [(UIColor, Float, CGFloat)] {
            let n = SCNNode(geometry: SCNPlane(width: w, height: w))
            n.geometry!.firstMaterial!.lightingModel = .constant
            n.geometry!.firstMaterial!.diffuse.contents = c
            n.position.z = z
            scene.rootNode.addChildNode(n)
        }
        renderer.scene = scene
        renderer.pointOfView = eye
        let i = try XCTUnwrap(renderer.snapshot(atTime: 0, with: CGSize(width: 100, height: 100), antialiasingMode: .none).cgImage)
        var px = [UInt8](repeating: 0, count: 4 * 100 * 100)
        let c = CGContext(data: &px, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 400, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(i, in: CGRect(x: 0, y: 0, width: 100, height: 100))
        func at(_ x: Int, _ y: Int) -> [Bool] { (0..<3).map { px[(y * 100 + x) * 4 + $0] > 127 } }
        // At five away the half of the picture is 2.9 high, so each px is 0.058.
        XCTAssertEqual(at(50, 50), [false, true, false])
        for (x, y) in [(50, 57), (50, 43), (57, 57)] { XCTAssertEqual(at(x, y), [true, false, false]) }
        XCTAssertEqual(at(50, 62), [true, true, true])
        XCTAssertEqual(at(5, 5), [false, false, true])
    }

    // MARK: How light falls, in numbers

    private func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> UIColor { UIColor(red: r, green: g, blue: b, alpha: a) }
    @discardableResult private func lamp(_ s: SCNScene, _ t: SCNLight.LightType, _ c: UIColor = .white, _ n: CGFloat = 1000, at p: SCNVector3 = SCNVector3(0, 0, 3)) -> SCNLight {
        let l = SCNLight(), o = SCNNode()
        (l.type, l.color, l.intensity, o.light, o.position) = (t, c, n, l, p)
        if t == .directional || t == .spot { o.look(at: SCNVector3(0, 0, 0)) }
        s.rootNode.addChildNode(o)
        return l
    }
    @discardableResult private func put(_ s: SCNScene, _ g: SCNGeometry, at p: SCNVector3 = SCNVector3(0, 0, 0), _ m: (SCNMaterial) -> Void = { _ in }) -> SCNNode {
        let n = SCNNode(geometry: g), w = SCNMaterial()
        m(w)
        (g.materials, n.position) = ([w], p)
        s.rootNode.addChildNode(n)
        return n
    }
    private func wall(_ w: CGFloat = 4) -> SCNPlane { SCNPlane(width: w, height: w) }
    /// The px in the middle of a picture from (0, 0, 3), or those at some places.
    private func seen(_ at: [(Int, Int)] = [(48, 48)], _ fill: (SCNScene, SCNNode) -> Void) throws -> [[Int]] {
        let s = SCNScene(), eye = SCNNode(), r = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
        (eye.camera, eye.position, s.background.contents) = (SCNCamera(), SCNVector3(0, 0, 3), UIColor.black)
        s.rootNode.addChildNode(eye)
        fill(s, eye)
        (r.scene, r.pointOfView) = (s, eye)
        let i = try XCTUnwrap(r.snapshot(atTime: 0, with: CGSize(width: 96, height: 96), antialiasingMode: .none).cgImage)
        var px = [UInt8](repeating: 0, count: i.width * i.height * 4)
        CGContext(data: &px, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: 4 * i.width, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
        return at.map { x, y in px[(y * i.width + x) * 4..<(y * i.width + x) * 4 + 3].map(Int.init) }
    }
    private func check(_ a: [Int], _ b: [Int], _ n: String, _ most: Int = 2, line: UInt = #line) { XCTAssertLessThanOrEqual(zip(a, b).map { abs($0 - $1) }.max()!, most, "\(n): \(a) is not \(b)", line: line) }

    func testHowLampsLightAWall() throws {
        let brown = rgb(0.5, 0.25, 0.75), gray = rgb(0.5, 0.5, 0.5)
        func one(_ n: String, _ said: [Int], _ m: SCNMaterial.LightingModel, _ c: UIColor, _ light: (SCNScene) -> Void) throws { check(try seen { s, _ in light(s); put(s, wall()) { $0.diffuse.contents = c; $0.lightingModel = m } }[0], said, n) }
        for m in [SCNMaterial.LightingModel.constant, .lambert, .blinn, .phong] { try one(m.rawValue, [127, 127, 127], m, gray) { lamp($0, .directional) } }
        try one("from the side", [92, 92, 92], .lambert, gray) { lamp($0, .directional, at: SCNVector3(3 * sin(Float.pi / 3), 0, 1.5)) }
        try one("coloured", [127, 60, 27], .lambert, gray) { lamp($0, .directional, self.rgb(1, 0.5, 0.25)) }
        try one("warm", [127, 69, 7], .lambert, gray) { lamp($0, .directional).temperature = 2000 }
        // Light from everywhere alone shows no shape: the surface is as bright as it is, and that comes on top.
        try one("around, lambert", [154, 78, 229], .lambert, brown) { lamp($0, .ambient, .white, 500) }
        try one("around, constant", [127, 64, 191], .constant, brown) { lamp($0, .ambient, .white, 500) }
        try one("around, physical", [92, 44, 140], .physicallyBased, brown) { lamp($0, .ambient, .white, 500) }
        try one("none", [127, 127, 127], .blinn, gray) { _ in }
    }

    func testHowOneWallLiesOverAnother() throws {
        func two(_ n: String, _ said: [Int], _ f: (SCNMaterial) -> Void) throws {
            check(try seen { s, _ in
                put(s, wall()) { $0.lightingModel = .constant; $0.diffuse.contents = rgb(0.2, 0.5, 0.8) }
                put(s, wall(1.5), at: SCNVector3(0, 0, 0.5)) { $0.lightingModel = .constant; $0.diffuse.contents = rgb(0.8, 0.5, 0.2); f($0) }
            }[0], said, n)
        }
        try two("half", [153, 127, 153]) { $0.transparency = 0.5 }
        // All that isn't laid over does it with the whole colour.
        for o in [1, 0.5] as [CGFloat] {
            try two("add", [209, 175, 209]) { $0.blendMode = .add; $0.transparency = o }
            try two("subtract", [0, 0, 199]) { $0.blendMode = .subtract; $0.transparency = o }
            try two("multiply", [39, 60, 39]) { $0.blendMode = .multiply; $0.transparency = o }
            try two("screen", [206, 166, 206]) { $0.blendMode = .screen; $0.transparency = o }
            try two("max", [204, 127, 204]) { $0.blendMode = .max; $0.transparency = o }
        }
    }

    func testWhatIsClearLiesOverAWall() throws {
        func two(_ n: String, _ said: [Int], _ node: CGFloat = 1, _ f: (SCNMaterial) -> Void) throws {
            check(try seen { s, _ in
                put(s, wall()) { $0.lightingModel = .constant; $0.diffuse.contents = rgb(0.2, 0.5, 0.8) }
                put(s, wall(1.5), at: SCNVector3(0, 0, 0.5)) { $0.lightingModel = .constant; $0.diffuse.contents = rgb(0.8, 0.5, 0.2); f($0) }.opacity = node
            }[0], said, n)
        }
        // A node that is half there gives half of its light, also where it is added.
        try two("add", [157, 153, 206], 0.5) { $0.blendMode = .add }
        try two("max", [149, 127, 204], 0.5) { $0.blendMode = .max }
        try two("screen", [154, 148, 205], 0.5) { $0.blendMode = .screen }
        try two("subtract", [0, 91, 201], 0.5) { $0.blendMode = .subtract }
        // One number says how much there is, and a colour that is clear counts twice.
        try two("number", [116, 127, 181]) { $0.transparent.contents = 0.25 }
        try two("dark is clear", [181, 127, 116]) { $0.transparent.contents = rgb(0.25, 0.25, 0.25, 0.5); $0.transparencyMode = .rgbZero }
        // What shines by itself does so whole where a picture is half there.
        let f = UIGraphicsImageRendererFormat(); f.scale = 1
        let faint = UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16), format: f).image { c in rgb(0.8, 0.5, 0.2, 0.5).setFill(); c.fill(CGRect(x: 0, y: 0, width: 16, height: 16)) }
        try two("picture", [160, 136, 160]) { $0.diffuse.contents = faint; $0.emission.contents = rgb(0.2, 0.2, 0.2) }
    }
    func testACameraHasALens() throws {
        func look(_ n: String, _ said: [[Int]], _ f: (SCNCamera) -> Void) throws {
            let px = try seen([(48, 48), (4, 4), (48, 4)]) { s, e in
                f(e.camera!)
                s.background.contents = rgb(0.2, 0.2, 0.2)
                put(s, wall(1)) { $0.lightingModel = .constant; $0.diffuse.contents = rgb(0.5, 0.5, 0.5) }
            }
            for (a, b) in zip(px, said) { check(a, b, n) }
        }
        try look("plain", [[127, 127, 127], [51, 51, 51], [51, 51, 51]]) { _ in }
        try look("vignette", [[127, 127, 127], [3, 3, 3], [18, 18, 18]]) { $0.vignettingPower = 1; $0.vignettingIntensity = 1 }
        try look("half a vignette", [[127, 127, 127], [35, 35, 35], [35, 35, 35]]) { $0.vignettingPower = 2; $0.vignettingIntensity = 0.5 }
        try look("contrast", [[120, 120, 120], [44, 44, 44], [44, 44, 44]]) { $0.contrast = 0.5 }
        try look("white", [[119, 119, 119], [50, 50, 50], [50, 50, 50]]) { $0.wantsHDR = true; $0.whitePoint = 2 }
    }
    func testABallWithTwoSides() throws {
        for (n, m, said) in [("all", SCNTransparencyMode.dualLayer, 205), ("nearest", .singleLayer, 171)] {
            let px = try seen { s, _ in lamp(s, .directional, at: SCNVector3(1, 1, 2)); let b = SCNSphere(radius: 1); b.segmentCount = 96; put(s, b) { $0.transparency = 0.5; $0.isDoubleSided = true; $0.transparencyMode = m } }[0]
            check(px, [said, said, said], n)
        }
    }

    /// The front of a cube's six pictures lies before who looks along -z, the right one at the right.
    func testWhatLiesBehind() throws {
        func side(_ c: UIColor) -> UIImage { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8), format: f).image { c.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 8, height: 8)) } }
        let ways: [(SCNVector3, [Int])] = [(SCNVector3(0, 0, 0), [0, 255, 255]), (SCNVector3(0, Float.pi, 0), [255, 0, 255]), (SCNVector3(0, -Float.pi / 2, 0), [255, 0, 0]), (SCNVector3(0, Float.pi / 2, 0), [0, 255, 0]), (SCNVector3(Float.pi / 2, 0, 0), [0, 0, 255]), (SCNVector3(-Float.pi / 2, 0, 0), [255, 255, 0])]
        for (a, said) in ways { check(try seen { s, e in s.background.contents = [UIColor.red, .green, .blue, .yellow, .cyan, .magenta].map(side); e.eulerAngles = a }[0], said, "\(a)", 0) }
    }

    func testAFloorShowsWhatStandsOnIt() throws {
        func px(_ k: CGFloat) throws -> [[Int]] {
            try seen([(48, 42), (48, 82)]) { s, e in
                e.position = SCNVector3(0, 1, 4)
                lamp(s, .directional)
                let f = SCNFloor()
                f.reflectivity = k
                f.firstMaterial!.diffuse.contents = UIColor.black
                s.rootNode.addChildNode(SCNNode(geometry: f))
                put(s, SCNBox(width: 1, height: 2, length: 1, chamferRadius: 0), at: SCNVector3(0, 1, 0)) { $0.lightingModel = .constant; $0.diffuse.contents = UIColor.red }
            }
        }
        let quarter = try px(0.25), none = try px(0)
        check(quarter[0], [255, 0, 0], "the box")
        check(quarter[1], [137, 0, 0], "its picture in the floor")
        check(none[1], [0, 0, 0], "a floor that doesn't shine")
    }

    func testShadowsOfAllLamps() throws {
        for t in [SCNLight.LightType.directional, .spot, .omni] {
            func px(_ casts: Bool) throws -> [[Int]] {
                try seen([(48, 60), (70, 60)]) { s, e in
                    e.position = SCNVector3(0, 5, 0.01)
                    e.look(at: SCNVector3(0, 0, 0))
                    let l = lamp(s, t, at: SCNVector3(0, 4, -4))
                    (l.castsShadow, l.spotOuterAngle) = (casts, 90)
                    put(s, wall(10)) { $0.lightingModel = .lambert }.eulerAngles.x = -.pi / 2
                    put(s, SCNBox(width: 1, height: 1, length: 1, chamferRadius: 0), at: SCNVector3(0, 0.5, 0)) { $0.lightingModel = .lambert }
                }
            }
            let with = try px(true), without = try px(false)
            check(with[0], [0, 0, 0], "behind the box, \(t.rawValue)")
            XCTAssertGreaterThan(without[0][0], 100)
            check(with[1], without[1], "beside it, \(t.rawValue)")
        }
    }
}
