import AVFoundation
import Metal
import ModelIO
import RealityKit
import SceneKit
import simd
import XCTest

/// Meshes in memory and in the files of other programs: what an app gets to know of them, whoever wrote them.
final class ModelTests: XCTestCase {
    private var folder = URL(fileURLWithPath: "/")
    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("models-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
    override func tearDown() { try? FileManager.default.removeItem(at: folder) }
    private func near(_ a: vector_float3, _ b: vector_float3, _ by: Float = 0.001, file: StaticString = #filePath, line: UInt = #line) { XCTAssert(simd_distance(a, b) < by, "\(a) isn't \(b)", file: file, line: line) }
    private func put(_ name: String, _ text: String) throws -> URL { let u = folder.appendingPathComponent(name); try text.write(to: u, atomically: true, encoding: .utf8); return u }
    /// A square of two kinds of stuff
    private func square() throws -> URL {
        _ = try put("square.mtl", "newmtl red\nKd 1 0 0\nd 0.5\nNs 10\nnewmtl blue\nKd 0 0 1\n")
        return try put("square.obj", "mtllib square.mtl\no square\nv 0 0 0\nv 1 0 0\nv 1 1 0\nv 0 1 0\nvt 0 0\nvt 1 0\nvt 1 1\nvt 0 1\nvn 0 0 1\nusemtl red\nf 1/1/1 2/2/1 3/3/1\nusemtl blue\nf 1/1/1 3/3/1 4/4/1\n")
    }
    private func places(_ m: MDLMesh) throws -> [vector_float3] {
        let d = try XCTUnwrap(m.vertexAttributeData(forAttributeNamed: MDLVertexAttributePosition, as: .float3))
        return (0..<m.vertexCount).map { let p = d.dataStart.advanced(by: $0 * d.stride).assumingMemoryBound(to: Float.self); return vector_float3(p[0], p[1], p[2]) }
    }

    func testAnOBJHasItsMeshWithAPartForEachMaterial() throws {
        let asset = MDLAsset(url: try square())
        XCTAssertEqual(asset.count, 1)
        let mesh = try XCTUnwrap(asset.object(at: 0) as? MDLMesh)
        near(mesh.boundingBox.minBounds, [0, 0, 0]); near(mesh.boundingBox.maxBounds, [1, 1, 0])
        let parts = try XCTUnwrap(mesh.submeshes as? [MDLSubmesh])
        XCTAssertEqual(parts.map(\.indexCount), [3, 3])
        XCTAssertEqual(parts.map { $0.material?.name }, ["red", "blue"])
        XCTAssertEqual(parts.map(\.geometryType), [.triangles, .triangles])
        near(try XCTUnwrap(parts[0].material?.property(with: .baseColor)).float3Value, [1, 0, 0])
        XCTAssertEqual(try XCTUnwrap(parts[0].material?.property(with: .opacity)).floatValue, 0.5)
        let n = try XCTUnwrap(mesh.vertexAttributeData(forAttributeNamed: MDLVertexAttributeNormal, as: .float3))
        XCTAssertEqual(n.dataStart.assumingMemoryBound(to: Float.self)[2], 1)
        XCTAssertNotNil(mesh.vertexAttributeData(forAttributeNamed: MDLVertexAttributeTextureCoordinate))
    }
    func testFacesCountFromTheEndToo() throws {
        let asset = MDLAsset(url: try put("end.obj", "v 0 0 0\nv 2 0 0\nv 0 3 0\nf -3 -2 -1\n"))
        let mesh = try XCTUnwrap(asset.object(at: 0) as? MDLMesh)
        near(mesh.boundingBox.maxBounds, [2, 3, 0])
        XCTAssertEqual((mesh.submeshes?.firstObject as? MDLSubmesh)?.indexCount, 3)
    }
    func testFilesThatArentThereOrAreOfNoKindSaySo() throws {
        var e: NSError?
        let none = MDLAsset(url: folder.appendingPathComponent("none.obj"), vertexDescriptor: nil, bufferAllocator: nil, preserveTopology: false, error: &e)
        XCTAssertEqual(none.count, 0)
        XCTAssertNotNil(e)
        XCTAssertTrue(MDLAsset.canImportFileExtension("obj")); XCTAssertTrue(MDLAsset.canImportFileExtension("stl")); XCTAssertTrue(MDLAsset.canExportFileExtension("obj"))
        XCTAssertFalse(MDLAsset.canImportFileExtension("txt")); XCTAssertFalse(MDLAsset.canExportFileExtension("txt"))
    }
    func testAMeshComesBackFromEachKindOfFile() throws {
        let box = MDLMesh(boxWithExtent: [2, 4, 6], segments: [1, 1, 1], inwardNormals: false, geometryType: .triangles, allocator: nil)
        let asset = MDLAsset()
        asset.add(box)
        XCTAssertEqual(asset.count, 1)
        for kind in ["obj", "stl", "ply"] {
            let u = folder.appendingPathComponent("box.\(kind)")
            try asset.export(to: u)
            let back = MDLAsset(url: u)
            XCTAssertEqual(back.childObjects(of: MDLMesh.self).count, 1, kind)
            near(back.boundingBox.minBounds, [-1, -2, -3]); near(back.boundingBox.maxBounds, [1, 2, 3])
            let mesh = try XCTUnwrap(back.object(at: 0) as? MDLMesh)
            XCTAssertEqual((mesh.submeshes?.firstObject as? MDLSubmesh)?.indexCount, 36, kind)
        }
    }
    func testAPLYOfBytes() throws {
        var d = Data("ply\nformat binary_little_endian 1.0\nelement vertex 3\nproperty float x\nproperty float y\nproperty float z\nelement face 1\nproperty list uchar int vertex_indices\nend_header\n".utf8)
        for v: Float in [0, 0, 0, 1, 0, 0, 0, 5, 0] { withUnsafeBytes(of: v.bitPattern.littleEndian) { d.append(contentsOf: $0) } }
        d.append(3)
        for i: Int32 in [0, 1, 2] { withUnsafeBytes(of: i.littleEndian) { d.append(contentsOf: $0) } }
        let u = folder.appendingPathComponent("bytes.ply")
        try d.write(to: u)
        let mesh = try XCTUnwrap(MDLAsset(url: u).object(at: 0) as? MDLMesh)
        XCTAssertEqual(mesh.vertexCount, 3)
        near(mesh.boundingBox.maxBounds, [1, 5, 0])
    }

    func testBuffersAndHowCornersLie() throws {
        let all = MDLMeshBufferDataAllocator()
        let b = all.newBuffer(with: Data([1, 2, 3, 4]), type: .index)
        XCTAssertEqual(b.length, 4); XCTAssertEqual(b.type, .index)
        b.fill(Data([9, 8]), offset: 1)
        let m = b.map()
        XCTAssertEqual((0..<4).map { m.bytes.load(fromByteOffset: $0, as: UInt8.self) }, [1, 9, 8, 4])
        XCTAssertEqual(all.newBuffer(12, type: .vertex).length, 12)

        let d = MDLVertexDescriptor()
        XCTAssertNil(d.attributeNamed(MDLVertexAttributePosition))
        d.attributes[0] = MDLVertexAttribute(name: MDLVertexAttributePosition, format: .float3, offset: 0, bufferIndex: 0)
        d.attributes[1] = MDLVertexAttribute(name: MDLVertexAttributeTextureCoordinate, format: .float2, offset: 0, bufferIndex: 0)
        d.setPackedOffsets(); d.setPackedStrides()
        XCTAssertEqual(d.attributeNamed(MDLVertexAttributeTextureCoordinate)?.offset, 12)
        XCTAssertEqual((d.layouts[0] as? MDLVertexBufferLayout)?.stride, 20)
        let same = MDLVertexDescriptor(vertexDescriptor: d)
        same.removeAttributeNamed(MDLVertexAttributeTextureCoordinate)
        XCTAssertNil(same.attributeNamed(MDLVertexAttributeTextureCoordinate)); XCTAssertNotNil(d.attributeNamed(MDLVertexAttributeTextureCoordinate))

        // A mesh that is given another way to lie keeps what its corners say.
        let box = MDLMesh(boxWithExtent: [1, 1, 1], segments: [1, 1, 1], inwardNormals: false, geometryType: .triangles, allocator: all), was = try places(box)
        box.vertexDescriptor = d
        XCTAssertEqual((box.vertexDescriptor.layouts[0] as? MDLVertexBufferLayout)?.stride, 20)
        XCTAssertNil(box.vertexAttributeData(forAttributeNamed: MDLVertexAttributeNormal))
        XCTAssertEqual(try places(box), was)
    }
    func testAMeshOfAnAppsOwn() throws {
        let all = MDLMeshBufferDataAllocator(), p: [Float] = [0, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 0], i: [UInt16] = [0, 1, 2, 0, 2, 3]
        let d = MDLVertexDescriptor()
        d.attributes[0] = MDLVertexAttribute(name: MDLVertexAttributePosition, format: .float3, offset: 0, bufferIndex: 0)
        d.layouts[0] = MDLVertexBufferLayout(stride: 12)
        let part = MDLSubmesh(indexBuffer: all.newBuffer(with: i.withUnsafeBytes { Data($0) }, type: .index), indexCount: 6, indexType: .uInt16, geometryType: .triangles, material: MDLMaterial(name: "stuff", scatteringFunction: MDLScatteringFunction()))
        let mesh = MDLMesh(vertexBuffer: all.newBuffer(with: p.withUnsafeBytes { Data($0) }, type: .vertex), vertexCount: 4, descriptor: d, submeshes: [part])
        near(mesh.boundingBox.maxBounds, [1, 1, 0])
        mesh.addNormals(withAttributeNamed: MDLVertexAttributeNormal, creaseThreshold: 0)
        let n = try XCTUnwrap(mesh.vertexAttributeData(forAttributeNamed: MDLVertexAttributeNormal, as: .float3))
        XCTAssertEqual(n.dataStart.assumingMemoryBound(to: Float.self)[2], 1, accuracy: 0.001)
        XCTAssertEqual(part.indexBuffer(asIndexType: .uInt32).length, 24)
        mesh.makeVerticesUnique()
        XCTAssertEqual(mesh.vertexCount, 6)
        XCTAssertEqual(part.material?.name, "stuff")
    }
    func testShapesAreAsLargeAsTheyAreAskedFor() {
        func size(_ m: MDLMesh) -> vector_float3 { m.boundingBox.maxBounds - m.boundingBox.minBounds }
        near(size(MDLMesh(boxWithExtent: [1, 2, 3], segments: [2, 2, 2], inwardNormals: false, geometryType: .triangles, allocator: nil)), [1, 2, 3])
        near(size(MDLMesh(planeWithExtent: [2, 0, 4], segments: [3, 3], geometryType: .triangles, allocator: nil)), [2, 0, 4])
        near(size(MDLMesh(sphereWithExtent: [1, 1, 1], segments: [32, 32], inwardNormals: false, geometryType: .triangles, allocator: nil)), [1, 1, 1], 0.05)
        near(size(MDLMesh(cylinderWithExtent: [1, 3, 1], segments: [32, 1], inwardNormals: false, topCap: true, bottomCap: true, geometryType: .triangles, allocator: nil)), [1, 3, 1], 0.05)
        near(size(MDLMesh(coneWithExtent: [1, 3, 1], segments: [32, 1], inwardNormals: false, cap: true, geometryType: .triangles, allocator: nil)), [1, 3, 1], 0.05)
    }

    func testATransformIsMadeOfItsPartsAndTakenApart() {
        let t = MDLTransform()
        t.translation = [1, 2, 3]; t.scale = [2, 2, 2]; t.rotation = [0, .pi / 2, 0]
        let m = t.matrix
        near(simd_make_float3(m * [0, 0, 0, 1]), [1, 2, 3])
        near(simd_make_float3(m * [1, 0, 0, 0]), [0, 0, -2])
        let back = MDLTransform(matrix: m)
        near(back.translation, [1, 2, 3]); near(back.scale, [2, 2, 2]); near(back.rotation, [0, .pi / 2, 0])
        let a = MDLObject(), b = MDLObject()
        (a.name, b.name) = ("a", "b")
        a.transform = t
        b.transform = MDLTransform(matrix: matrix_float4x4(diagonal: [1, 1, 1, 1]))
        a.addChild(b)
        XCTAssertEqual(b.path, "/a/b"); XCTAssertTrue(b.parent === a); XCTAssertEqual(a.children.count, 1)
        near(simd_make_float3(MDLTransform.globalTransform(with: b, atTime: 0).columns.3), [1, 2, 3])
        t.setTranslation([0, 0, 0], forTime: 0); t.setTranslation([10, 0, 0], forTime: 1)
        near(t.translation(atTime: 0.5), [5, 0, 0])
    }
    func testWhatAMaterialHolds() {
        let m = MDLMaterial(name: "m", scatteringFunction: MDLScatteringFunction())
        let p = MDLMaterialProperty(name: "mine", semantic: .userDefined, float: 2)
        m.setProperty(p)
        XCTAssertEqual(m.propertyNamed("mine")?.floatValue, 2); XCTAssertEqual(p.type, .float)
        p.float3Value = [1, 2, 3]
        XCTAssertEqual(p.type, .float3)
        p.stringValue = "a.png"
        XCTAssertEqual(p.type, .string); XCTAssertEqual(m.propertyNamed("mine")?.stringValue, "a.png")
        m.remove(p)
        XCTAssertNil(m.propertyNamed("mine"))
    }
    func testATextureOfBytes() throws {
        let t = MDLTexture(data: Data([255, 0, 0, 255, 0, 0, 255, 255]), topLeftOrigin: true, name: "two", dimensions: [1, 2], rowStride: 4, channelCount: 4, channelEncoding: .uInt8, isCube: false)
        XCTAssertEqual(t.texelDataWithTopLeftOrigin().map(Array.init), [255, 0, 0, 255, 0, 0, 255, 255])
        XCTAssertEqual(t.texelDataWithBottomLeftOrigin().map(Array.init), [0, 0, 255, 255, 255, 0, 0, 255])
        let u = folder.appendingPathComponent("two.png")
        XCTAssertTrue(t.write(to: u))
        XCTAssertEqual(MDLURLTexture(url: u, name: "x").dimensions, [1, 2])
        XCTAssertEqual(t.imageFromTexture()?.takeUnretainedValue().height, 2)
    }

    func testFromModelsToSceneKitAndBack() throws {
        let asset = MDLAsset(url: try square()), scene = SCNScene(mdlAsset: asset)
        let node = try XCTUnwrap(scene.rootNode.childNodes.first), g = try XCTUnwrap(node.geometry)
        XCTAssertEqual(g.elements.map(\.primitiveCount), [1, 1])
        XCTAssertEqual(g.materials.map(\.name), ["red", "blue"])
        XCTAssertEqual(Set(g.sources.map(\.semantic)), [.vertex, .normal, .texcoord])
        let box = MDLMesh(scnGeometry: SCNBox(width: 1, height: 2, length: 3, chamferRadius: 0))
        near(box.boundingBox.maxBounds, [0.5, 1, 1.5])
        XCTAssertNotNil(box.vertexAttributeData(forAttributeNamed: MDLVertexAttributeNormal))
        let made = SCNNode()
        made.name = "made"; made.position = SCNVector3(1, 2, 3); made.geometry = SCNSphere(radius: 1)
        let s = SCNScene()
        s.rootNode.addChildNode(made)
        let back = MDLAsset(scnScene: s)
        XCTAssertEqual(back.childObjects(of: MDLMesh.self).count, 1)
        near(back.boundingBox.maxBounds, [2, 3, 4], 0.05)
    }
    func testSceneKitReadsAndWritesTheFilesOfOthers() throws {
        let scene = try SCNScene(url: try square())
        var found: SCNGeometry?
        scene.rootNode.enumerateHierarchy { n, _ in found = found ?? n.geometry }
        XCTAssertEqual(found?.materials.count, 2)
        let u = folder.appendingPathComponent("again.obj")
        XCTAssertTrue(scene.write(to: u, options: nil, delegate: nil, progressHandler: nil))
        near(MDLAsset(url: u).boundingBox.maxBounds, [1, 1, 0])
    }

    @MainActor func testAMeshWhoseMemoryIsTheApps() throws {
        guard MTLCreateSystemDefaultDevice() != nil else { throw XCTSkip("there is no Metal") }
        struct Corner { var at: SIMD3<Float>, up: SIMD3<Float> }
        let m = try LowLevelMesh(descriptor: .init(vertexCapacity: 3, vertexAttributes: [.init(semantic: .position, format: .float3, offset: 0), .init(semantic: .normal, format: .float3, offset: 16)], vertexLayouts: [.init(bufferIndex: 0, bufferStride: 32)], indexCapacity: 3, indexType: .uint32))
        m.withUnsafeMutableBytes(bufferIndex: 0) { let v = $0.bindMemory(to: Corner.self); for (i, p) in [SIMD3<Float>(0, 0, 0), [1, 0, 0], [0, 1, 0]].enumerated() { v[i] = Corner(at: p, up: [0, 0, 1]) } }
        m.withUnsafeMutableIndices { let v = $0.bindMemory(to: UInt32.self); for i in 0..<3 { v[i] = UInt32(i) } }
        m.parts.append(.init(indexCount: 3, bounds: BoundingBox(min: [0, 0, 0], max: [1, 1, 0])))
        let shown = try MeshResource(from: m)
        XCTAssertEqual(shown.bounds.max, [1, 1, 0]); XCTAssertEqual(shown.expectedMaterialCount, 1)
        m.parts.replaceAll([.init(indexCount: 3, bounds: BoundingBox(min: [0, 0, 0], max: [2, 2, 0]))])
        XCTAssertEqual(shown.lowLevelMesh?.parts.count, 1)
    }
    /// What is in the middle and at a corner of a scene that is drawn into a texture
    @MainActor private func drawn(_ r: RealityRenderer) async throws -> ([UInt8], [UInt8]) {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("there is no Metal") }
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm_srgb, width: 30, height: 30, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead, .shaderWrite]; d.storageMode = .shared
        let t = try XCTUnwrap(device.makeTexture(descriptor: d)), out = try RealityRenderer.CameraOutput(.singleProjection(colorTexture: t))
        for _ in 0..<2 { await withCheckedContinuation { c in do { try r.updateAndRender(deltaTime: 1 / 60, cameraOutput: out, onComplete: { _ in c.resume() }) } catch { XCTFail("\(error)"); c.resume() } } }
        func px(_ x: Int, _ y: Int) -> [UInt8] { var p = [UInt8](repeating: 0, count: 4); t.getBytes(&p, bytesPerRow: 4, from: MTLRegionMake2D(x, y, 1, 1), mipmapLevel: 0); return p }
        return (px(15, 15), px(0, 0))
    }
    @MainActor func testASceneIsDrawnIntoATexture() async throws {
        let r = try RealityRenderer(), plate = ModelEntity(mesh: .generatePlane(width: 1, height: 1), materials: [UnlitMaterial(color: .green)]), eye = PerspectiveCamera()
        eye.position = [0, 0, 2]
        r.entities.append(plate); r.entities.append(eye)
        r.activeCamera = eye
        XCTAssertEqual(r.entities.count, 2)
        let (middle, corner) = try await drawn(r)
        XCTAssertGreaterThan(middle[1], 150); XCTAssertLessThan(middle[0], 60)
        XCTAssertLessThan(corner[1], 60)
    }
    /// A plate that is seen from its edge isn't seen, unless it turns to who looks.
    @MainActor func testAPlateTurnsToWhoLooks() async throws {
        for turns in [false, true] {
            let r = try RealityRenderer(), plate = ModelEntity(mesh: .generatePlane(width: 1, height: 1), materials: [UnlitMaterial(color: .green)]), eye = PerspectiveCamera()
            eye.look(at: [0, 0, 0], from: [2, 0, 0], relativeTo: nil)
            if turns { plate.components.set(BillboardComponent()) }
            r.entities.append(plate); r.entities.append(eye)
            r.activeCamera = eye
            let middle = try await drawn(r).0
            if turns { XCTAssertGreaterThan(middle[1], 150) } else { XCTAssertLessThan(middle[1], 60) }
        }
    }
    @MainActor func testSceneKitDrawsIntoATexture() throws {
        guard let device = MTLCreateSystemDefaultDevice(), let line = device.makeCommandQueue() else { throw XCTSkip("there is no Metal") }
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm_srgb, width: 20, height: 20, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead]; d.storageMode = .shared
        let t = try XCTUnwrap(device.makeTexture(descriptor: d)), r = SCNRenderer(device: device, options: nil), scene = SCNScene(), eye = SCNNode(), plate = SCNNode(geometry: SCNPlane(width: 1, height: 1)), m = SCNMaterial()
        (m.lightingModel, m.diffuse.contents) = (.constant, UIColor.red)
        plate.geometry?.materials = [m]
        eye.camera = SCNCamera(); eye.position = SCNVector3(0, 0, 2)
        scene.rootNode.addChildNode(plate); scene.rootNode.addChildNode(eye)
        (r.scene, r.pointOfView) = (scene, eye)
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = t; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 1, alpha: 1)
        let work = try XCTUnwrap(line.makeCommandBuffer())
        r.render(atTime: 0, viewport: CGRect(x: 0, y: 0, width: 20, height: 20), commandBuffer: work, passDescriptor: pass)
        work.commit(); work.waitUntilCompleted()
        func px(_ x: Int, _ y: Int) -> [UInt8] { var p = [UInt8](repeating: 0, count: 4); t.getBytes(&p, bytesPerRow: 4, from: MTLRegionMake2D(x, y, 1, 1), mipmapLevel: 0); return p }
        XCTAssertGreaterThan(px(10, 10)[2], 200); XCTAssertLessThan(px(10, 10)[0], 60)
        XCTAssertEqual(px(0, 0), [255, 0, 0, 255])
    }
    @MainActor func testASurfaceKnowsItsPlayer() {
        let p = AVPlayer(), m = VideoMaterial(avPlayer: p)
        XCTAssertTrue(m.avPlayer === p)
    }
    @MainActor func testAPictureOfRealityKitsInATexture() async throws {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("there is no Metal") }
        let c = try XCTUnwrap(CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 8, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        c.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        let r = try await TextureResource(image: try XCTUnwrap(c.makeImage()), options: .init(semantic: .color, mipmapsMode: .none))
        XCTAssertEqual([r.width, r.height], [2, 2])
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: r.pixelFormat, width: 2, height: 2, mipmapped: false)
        d.usage = [.shaderRead, .shaderWrite]; d.storageMode = .shared
        let t = try XCTUnwrap(device.makeTexture(descriptor: d))
        try r.copy(to: t)
        var p = [UInt8](repeating: 0, count: 4)
        t.getBytes(&p, bytesPerRow: 8, from: MTLRegionMake2D(1, 1, 1, 1), mipmapLevel: 0)
        XCTAssertEqual(p[0], 255)
    }
}
