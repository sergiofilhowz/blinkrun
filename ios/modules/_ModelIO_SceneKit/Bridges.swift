import Foundation
@_spi(Modules) import ModelIO
@_spi(Modules) import SceneKit

// From one to the other: Model I/O's trees, meshes and materials as SceneKit's, and back.

@objc final class Porter: NSObject, SCNPorter {
    static func read(_ u: URL) throws -> SCNScene? { var e: NSError?; let a = MDLAsset(url: u, vertexDescriptor: nil, bufferAllocator: nil, preserveTopology: false, error: &e); if let e { throw e }; a.loadTextures(); return SCNScene(mdlAsset: a) }
    static func write(_ s: SCNScene, _ u: URL) throws -> Bool { try MDLAsset(scnScene: s).export(to: u); return true }
}

// MARK: To SceneKit

extension SCNScene {
    public convenience init(mdlAsset a: MDLAsset) {
        self.init()
        for i in 0..<a.count { rootNode.addChildNode(SCNNode(mdlObject: a.object(at: i))) }
    }
}
extension SCNNode {
    public convenience init(mdlObject o: MDLObject) {
        self.init()
        name = o.name.isEmpty ? nil : o.name
        isHidden = o.hidden
        if let t = o.transform { simdTransform = t.matrix }
        if let m = o as? MDLMesh { geometry = SCNGeometry(mdlMesh: m) }
        if let c = o as? MDLCamera { camera = SCNCamera(mdlCamera: c) }
        if let l = o as? MDLLight { light = SCNLight(mdlLight: l) }
        for c in o.children.objects { addChildNode(SCNNode(mdlObject: c)) }
    }
}
private let senses: [(String, SCNGeometrySource.Semantic)] = [
    (MDLVertexAttributePosition, .vertex), (MDLVertexAttributeNormal, .normal), (MDLVertexAttributeTextureCoordinate, .texcoord), (MDLVertexAttributeColor, .color), (MDLVertexAttributeTangent, .tangent),
    (MDLVertexAttributeJointWeights, .boneWeights), (MDLVertexAttributeJointIndices, .boneIndices), (MDLVertexAttributeEdgeCrease, .edgeCrease),
]
extension SCNGeometry {
    public convenience init(mdlMesh m: MDLMesh) {
        let n = m.vertexCount
        let sources = senses.compactMap { name, s -> SCNGeometrySource? in
            guard let f = m.vertexDescriptor.attributeNamed(name)?.format else { return nil }
            let each = Int(f.rawValue & 0xF), want: MDLVertexFormat = [.float, .float, .float2, .float3, .float4][min(4, each)]
            guard let d = m.vertexAttributeData(forAttributeNamed: name, as: want) else { return nil }
            return SCNGeometrySource(data: Data(bytes: d.dataStart, count: d.bufferSize), semantic: s, vectorCount: n, usesFloatComponents: true, componentsPerVector: each, bytesPerComponent: 4, dataOffset: 0, dataStride: d.stride)
        }
        let parts = m.submeshes?.compactMap { $0 as? MDLSubmesh } ?? []
        self.init(sources: sources, elements: parts.map { SCNGeometryElement(mdlSubmesh: $0) })
        name = m.name.isEmpty ? nil : m.name
        materials = parts.map { $0.material.map { SCNMaterial(mdlMaterial: $0) } ?? SCNMaterial() }
    }
}
extension SCNGeometryElement {
    public convenience init(mdlSubmesh s: MDLSubmesh) {
        let n = s.indexCount
        func said(_ b: any MDLMeshBuffer) -> Data { let m = b.map(); return Data(bytes: m.bytes, count: b.length) }
        switch s.geometryType {
        case .points: self.init(data: said(s.indexBuffer), primitiveType: .point, primitiveCount: n, bytesPerIndex: Int(s.indexType.rawValue) / 8)
        case .lines: self.init(data: said(s.indexBuffer), primitiveType: .line, primitiveCount: n / 2, bytesPerIndex: Int(s.indexType.rawValue) / 8)
        case .triangles: self.init(data: said(s.indexBuffer), primitiveType: .triangles, primitiveCount: n / 3, bytesPerIndex: Int(s.indexType.rawValue) / 8)
        case .triangleStrips: self.init(data: said(s.indexBuffer), primitiveType: .triangleStrip, primitiveCount: max(0, n - 2), bytesPerIndex: Int(s.indexType.rawValue) / 8)
        default:
            // How many corners each face has stands before the corners.
            var counts: [UInt32] = []
            if s.geometryType == .quads { counts = Array(repeating: 4, count: n / 4) } else if let t = s.topology, let b = t.faceTopology { let m = b.map(); counts = (0..<min(t.faceCount, b.length)).map { UInt32((m.bytes + $0).load(as: UInt8.self)) } }
            self.init(data: counts.withUnsafeBytes { Data($0) } + said(s.indexBuffer(asIndexType: .uInt32)), primitiveType: .polygon, primitiveCount: counts.count, bytesPerIndex: 4)
        }
    }
}
extension SCNMaterial {
    public convenience init(mdlMaterial m: MDLMaterial) {
        self.init()
        name = m.name.isEmpty ? nil : m.name
        lightingModel = m.scatteringFunction is MDLPhysicallyPlausibleScatteringFunction ? .physicallyBased : .blinn
        isDoubleSided = m.materialFace == .doubleSided
        for (s, p) in [(.baseColor, diffuse), (.specular, specular), (.emission, emission), (.opacity, transparent), (.tangentSpaceNormal, normal), (.roughness, roughness), (.metallic, metalness), (.ambientOcclusion, ambientOcclusion), (.clearcoat, clearCoat), (.displacement, displacement)] as [(MDLMaterialSemantic, SCNMaterialProperty)] {
            if let v = m.property(with: s), v.type != .none { p.take(v, whole: s == .opacity || s == .roughness || s == .metallic || s == .clearcoat) }
        }
        if let v = m.property(with: .specularExponent), v.type == .float { shininess = CGFloat(v.floatValue) / 128 }
    }
}
extension SCNMaterialProperty {
    fileprivate func take(_ v: MDLMaterialProperty, whole: Bool) {
        func tint(_ r: Float, _ g: Float, _ b: Float, _ a: Float = 1) -> CGColor { CGColor(colorSpace: CGColorSpace(name: CGColorSpace.linearSRGB)!, components: [CGFloat(r), CGFloat(g), CGFloat(b), CGFloat(a)])! }
        switch v.type {
        case .float: contents = whole ? NSNumber(value: v.floatValue) : tint(v.floatValue, v.floatValue, v.floatValue)
        case .float3: let c = v.float3Value; contents = tint(c.x, c.y, c.z)
        case .float4: let c = v.float4Value; contents = tint(c.x, c.y, c.z, c.w)
        case .color: contents = v.color
        case .string: contents = v.stringValue
        case .URL: contents = v.urlValue
        case .texture:
            guard let s = v.textureSamplerValue, let t = s.texture else { return }
            contents = t.imageFromTexture()?.takeRetainedValue() ?? t
            func wrap(_ m: MDLMaterialTextureWrapMode) -> SCNWrapMode { switch m { case .clamp: .clamp; case .repeat: .repeat; case .mirror: .mirror } }
            if let f = s.hardwareFilter { (wrapS, wrapT, minificationFilter, magnificationFilter) = (wrap(f.sWrapMode), wrap(f.tWrapMode), f.minFilter == .nearest ? .nearest : .linear, f.magFilter == .nearest ? .nearest : .linear) } else { (wrapS, wrapT) = (.repeat, .repeat) }
            if let t = s.transform { contentsTransform = SCNMatrix4(t.matrix) }
        default: break
        }
    }
}
extension SCNCamera {
    public convenience init(mdlCamera c: MDLCamera) {
        self.init()
        name = c.name.isEmpty ? nil : c.name
        (sensorHeight, zNear, zFar, usesOrthographicProjection) = (CGFloat(c.sensorVerticalAperture), Double(c.nearVisibilityDistance), Double(c.farVisibilityDistance), c.projection == .orthographic)
        (fieldOfView, focusDistance, fStop) = (CGFloat(c.fieldOfView), CGFloat(c.focusDistance), CGFloat(c.fStop))
    }
}
extension SCNLight {
    public convenience init(mdlLight l: MDLLight) {
        self.init()
        name = l.name.isEmpty ? nil : l.name
        type = switch l.lightType { case .ambient: .ambient; case .directional: .directional; case .spot: .spot; case .probe, .environment: .probe; case .discArea, .rectangularArea, .superElliptical: .area; default: .omni }
        guard let p = l as? MDLPhysicallyPlausibleLight else { return }
        if let c = p.color { color = c }
        (intensity, spotInnerAngle, spotOuterAngle) = (CGFloat(p.lumens), CGFloat(p.innerConeAngle), CGFloat(p.outerConeAngle))
        (attenuationStartDistance, attenuationEndDistance) = (CGFloat(p.attenuationStartDistance), CGFloat(p.attenuationEndDistance))
    }
}

// MARK: To Model I/O

extension MDLAsset {
    public convenience init(scnScene s: SCNScene) { self.init(scnScene: s, bufferAllocator: nil) }
    public convenience init(scnScene s: SCNScene, bufferAllocator a: (any MDLMeshBufferAllocator)?) { self.init(bufferAllocator: a); for n in s.rootNode.childNodes { add(MDLObject.made(n, bufferAllocator)) } }
}
extension MDLObject {
    /// Apple's is a class method behind this initializer: what comes back is a mesh where the node has a surface.
    fileprivate static func made(_ n: SCNNode, _ a: (any MDLMeshBufferAllocator)?) -> MDLObject {
        let o: MDLObject = if let g = n.geometry { MDLMesh(scnGeometry: g, bufferAllocator: a) } else if let c = n.camera { MDLCamera(scnCamera: c) } else if let l = n.light { MDLLight(scnLight: l) } else { MDLObject() }
        o.name = n.name ?? o.name
        o.hidden = n.isHidden
        if n.simdTransform != matrix_identity_float4x4 { o.transform = MDLTransform(matrix: n.simdTransform) }
        for c in n.childNodes { o.addChild(made(c, a)) }
        return o
    }
    public convenience init(scnNode n: SCNNode) { self.init(scnNode: n, bufferAllocator: nil) }
    public convenience init(scnNode n: SCNNode, bufferAllocator a: (any MDLMeshBufferAllocator)?) {
        self.init()
        let o = MDLObject.made(n, a)
        (name, hidden, transform) = (o.name, o.hidden, o.transform)
        // An initializer can't give a mesh, as Apple's does: it lies in what it gives.
        if o is MDLMesh || o is MDLCamera || o is MDLLight { o.transform = nil; addChild(o) } else { for c in o.children.objects { addChild(c) } }
    }
}
extension MDLMesh {
    public convenience init(scnGeometry g: SCNGeometry) { self.init(scnGeometry: g, bufferAllocator: nil) }
    public convenience init(scnGeometry g: SCNGeometry, bufferAllocator a: (any MDLMeshBufferAllocator)?) {
        let a = a ?? MDLMeshBufferDataAllocator(), d = MDLVertexDescriptor()
        var buffers: [any MDLMeshBuffer] = [], places: [(Data, Int)] = [], count = 0
        for (i, s) in g.sources.enumerated() {
            guard let name = senses.first(where: { $0.1 == s.semantic })?.0, s.usesFloatComponents, s.bytesPerComponent == 4, d.attributeNamed(name) == nil else { continue }
            // Those that lie among each other stay so.
            let at: Int
            if let (_, k) = places.first(where: { $0.0 == s.data }) { at = k } else { at = buffers.count; buffers.append(a.newBuffer(with: s.data, type: .vertex)); places.append((s.data, at)) }
            d.attributes[i] = MDLVertexAttribute(name: name, format: [.float, .float, .float2, .float3, .float4][min(4, s.componentsPerVector)], offset: s.dataOffset, bufferIndex: at)
            d.layouts[at] = MDLVertexBufferLayout(stride: s.dataStride)
            count = max(count, s.vectorCount)
        }
        self.init(vertexBuffers: buffers, vertexCount: count, descriptor: d, submeshes: g.elements.enumerated().map { i, e in
            let s = MDLSubmesh(scnGeometryElement: e, bufferAllocator: a)
            s.material = g.materials.isEmpty ? nil : MDLMaterial(scnMaterial: g.materials[i % g.materials.count])
            return s
        })
        name = g.name ?? ""
    }
}
extension MDLSubmesh {
    public convenience init(scnGeometryElement e: SCNGeometryElement) { self.init(scnGeometryElement: e, bufferAllocator: nil) }
    public convenience init(scnGeometryElement e: SCNGeometryElement, bufferAllocator a: (any MDLMeshBufferAllocator)?) {
        let a = a ?? MDLMeshBufferDataAllocator(), n = e.primitiveCount, width = MDLIndexBitDepth(rawValue: UInt(e.bytesPerIndex) * 8) ?? .uInt32
        func plain(_ g: MDLGeometryType, _ k: Int) -> (Data, MDLGeometryType, Int) { (e.data, g, k) }
        if e.primitiveType == .polygon {
            let all = e.data.withUnsafeBytes { b -> [UInt32] in switch e.bytesPerIndex { case 1: b.map { UInt32($0) }; case 2: (0..<b.count / 2).map { UInt32(b.loadUnaligned(fromByteOffset: 2 * $0, as: UInt16.self)) }; default: (0..<b.count / 4).map { b.loadUnaligned(fromByteOffset: 4 * $0, as: UInt32.self) } } }
            let counts = Array(all.prefix(n)), corners = Array(all.dropFirst(n).prefix(counts.reduce(0) { $0 + Int($1) })), t = MDLSubmeshTopology()
            (t.faceCount, t.faceTopology) = (counts.count, a.newBuffer(with: Data(counts.map { UInt8(min(255, $0)) }), type: .index))
            self.init(name: "", indexBuffer: a.newBuffer(with: corners.withUnsafeBytes { Data($0) }, type: .index), indexCount: corners.count, indexType: .uInt32, geometryType: .variableTopology, material: nil, topology: t)
            return
        }
        let (d, g, k) = switch e.primitiveType { case .triangleStrip: plain(.triangleStrips, n + 2); case .line: plain(.lines, 2 * n); case .point: plain(.points, n); default: plain(.triangles, 3 * n) }
        self.init(name: "", indexBuffer: a.newBuffer(with: e.bytesPerIndex == 0 ? (0..<UInt32(k)).map { $0 }.withUnsafeBytes { Data($0) } : d, type: .index), indexCount: k, indexType: e.bytesPerIndex == 0 ? .uInt32 : width, geometryType: g, material: nil)
    }
}
extension MDLMaterial {
    public convenience init(scnMaterial m: SCNMaterial) {
        self.init(name: m.name ?? "", scatteringFunction: m.lightingModel == .physicallyBased ? MDLPhysicallyPlausibleScatteringFunction() : MDLScatteringFunction())
        materialFace = m.isDoubleSided ? .doubleSided : .front
        for (n, s, p) in [("baseColor", .baseColor, m.diffuse), ("specular", .specular, m.specular), ("emission", .emission, m.emission), ("opacity", .opacity, m.transparent), ("normal", .tangentSpaceNormal, m.normal), ("roughness", .roughness, m.roughness), ("metallic", .metallic, m.metalness), ("ambientOcclusion", .ambientOcclusion, m.ambientOcclusion)] as [(String, MDLMaterialSemantic, SCNMaterialProperty)] {
            let v = MDLMaterialProperty(name: n, semantic: s)
            switch p.contents {
            case let c as UIColor: v.color = c.cgColor
            case let x as NSNumber: v.floatValue = x.floatValue
            case let t as MDLTexture: let k = MDLTextureSampler(); k.texture = t; v.textureSamplerValue = k
            case let i as UIImage: if let c = i.cgImage { v.textureSamplerValue = Self.sampler(c, n) }
            case let u as URL: v.urlValue = u
            case let w as String: v.stringValue = w
            case let c?: if CFGetTypeID(c as CFTypeRef) == CGImage.typeID { v.textureSamplerValue = Self.sampler(c as! CGImage, n) } else if CFGetTypeID(c as CFTypeRef) == CGColor.typeID { v.color = (c as! CGColor) } else { continue }
            case nil: continue
            }
            setProperty(v)
        }
        setProperty(MDLMaterialProperty(name: "specularExponent", semantic: .specularExponent, float: Float(m.shininess) * 128))
    }
    private static func sampler(_ i: CGImage, _ name: String) -> MDLTextureSampler { let s = MDLTextureSampler(); s.texture = MDLTexture(picture: i, name: name); return s }
}
extension MDLCamera {
    public convenience init(scnCamera c: SCNCamera) {
        self.init()
        (name, sensorVerticalAperture, nearVisibilityDistance, farVisibilityDistance, projection) = (c.name ?? "", Float(c.sensorHeight), Float(c.zNear), Float(c.zFar), c.usesOrthographicProjection ? .orthographic : .perspective)
        fieldOfView = Float(c.fieldOfView)
    }
}
extension MDLLight {
    public convenience init(scnLight l: SCNLight) {
        self.init()
        name = l.name ?? ""
        lightType = switch l.type { case .ambient: .ambient; case .directional: .directional; case .spot: .spot; case .probe: .probe; case .area: .rectangularArea; default: .point }
    }
}
