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
}
