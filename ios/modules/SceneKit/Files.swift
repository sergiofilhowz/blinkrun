import UIKit

// Scenes in files: those that Apple's archiver wrote (.scn), and with Model I/O meshes of other programs. Collada and USD aren't read yet, which is said.

/// What reads and writes the files of other programs, where Model I/O is there
@_spi(Modules) public protocol SCNPorter: AnyObject {
    static func read(_ u: URL) throws -> SCNScene?
    static func write(_ s: SCNScene, _ u: URL) throws -> Bool
}
extension SCNScene { static var porter: (any SCNPorter.Type)? { NSClassFromString("_ModelIO_SceneKit.Porter") as? any SCNPorter.Type } }

open class SCNSceneSource: NSObject {
    @_foreign public struct AnimationImportPolicy: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let play = Self(rawValue: "play"), playRepeatedly = Self(rawValue: "playRepeatedly"), doNotPlay = Self(rawValue: "keep"), playUsingSceneTimeBase = Self(rawValue: "playUsingSceneTime")
    }
    @_foreign public struct LoadingOption: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let createNormalsIfAbsent = Self(rawValue: "kSceneSourceCreateNormalsIfAbsent"), checkConsistency = Self(rawValue: "kSceneSourceCheckConsistency"), flattenScene = Self(rawValue: "kSceneSourceFlattenScene"), useSafeMode = Self(rawValue: "kSceneSourceUseSafeMode"), assetDirectoryURLs = Self(rawValue: "kSceneSourceAssetDirectoryURLs"), overrideAssetURLs = Self(rawValue: "kSceneSourceOverrideAssetURLs")
        public static let strictConformance = Self(rawValue: "kSceneSourceStrictConformanceKey"), convertUnitsToMeters = Self(rawValue: "kSceneSourceConvertToUnitKey"), convertToYUp = Self(rawValue: "kSceneSourceConvertToYUpKey"), animationImportPolicy = Self(rawValue: "kSceneSourceAnimationLoadingMode"), preserveOriginalTopology = Self(rawValue: "kSceneSourcePreserveOriginalTopology")
    }
    public let url: URL?, data: Data?
    public init?(url: URL, options: [LoadingOption: Any]? = nil) { guard FileManager.default.fileExists(atPath: url.path) else { return nil }; (self.url, data) = (url, nil) }
    public init?(data: Data, options: [LoadingOption: Any]? = nil) { (url, self.data) = (nil, data) }
    open func scene(options: [LoadingOption: Any]? = nil) throws -> SCNScene { try Self.whole(url, data, options) }
    open func scene(options: [LoadingOption: Any]? = nil, statusHandler: ((Float, SCNSceneSourceStatus, (any Error)?, UnsafeMutablePointer<ObjCBool>) -> Void)? = nil) -> SCNScene? { try? scene(options: options) }
    open func identifiersOfEntries(withClass c: AnyClass) -> [String] { unready("what a file of a scene has, one by one (SCNSceneSource)") }
    open func entryWithIdentifier<T>(_ id: String, withClass c: T.Type) -> T? where T: AnyObject { unready("what a file of a scene has, one by one (SCNSceneSource)") }

    static func find(_ name: String, _ folder: String?) -> URL? {
        let path = folder.map { $0 + "/" + name } ?? name
        for p in [path] + (path.contains(".") ? [] : ["scn", "usdz", "usdc", "usda", "dae", "obj"].map { path + "." + $0 }) { if let u = Bundle.main.url(forResource: p, withExtension: nil) { return u } }
        return nil
    }
    static func whole(_ url: URL, _ o: [LoadingOption: Any]?) throws -> SCNScene { try whole(url, nil, o) }
    private static func whole(_ url: URL?, _ data: Data?, _ o: [LoadingOption: Any]?) throws -> SCNScene {
        var d = try data ?? Data(contentsOf: url!)
        // `.scnz` is the same, made smaller.
        if d.starts(with: [0x1f, 0x8b]), let all = d.withUnsafeBytes({ _Unpacker("gzip").push($0) }) { d = Data(all) }
        guard d.starts(with: Array("bplist".utf8)) else {
            if let url, ["obj", "stl", "ply"].contains(url.pathExtension.lowercased()) { guard let p = SCNScene.porter else { unready("a scene in a file like \(url.lastPathComponent), for an app that doesn't import ModelIO") }; if let s = try p.read(url) { return s } }
            unready("a scene in a file like \(url?.lastPathComponent ?? "this") (.scn, and with ModelIO .obj, .stl and .ply, are read)") }
        From.folder = url?.deletingLastPathComponent()
        let u = try NSKeyedUnarchiver(forReadingFrom: d)
        u.requiresSecureCoding = false
        u.setClass(From.Tint.self, forClassName: "NSColor")
        u.setClass(From.Tint.self, forClassName: "UIColor")
        for c in [SCNScene.self, SCNNode.self, SCNGeometry.self, SCNGeometrySource.self, SCNGeometryElement.self, SCNMaterial.self, SCNMaterialProperty.self, SCNLight.self, SCNCamera.self] as [AnyClass] { u.setClass(c, forClassName: NSStringFromClass(c)) }
        for c in ["NSColorSpace", "NSImage", "UIImage"] { u.setClass(From.Left.self, forClassName: c) }
        guard let s = u.decodeObject(forKey: u.containsValue(forKey: "root") ? "root" : NSKeyedArchiveRootObjectKey) as? SCNScene else { throw u.error ?? CocoaError(.fileReadCorruptFile) }
        return s
    }
}
@objc public enum SCNSceneSourceStatus: Int, Sendable { case error = -1, parsing = 4, validating = 8, processing = 12, complete = 16 }

enum From {
    nonisolated(unsafe) static var folder: URL?
    /// A colour of a Mac or of a phone, by its numbers.
    final class Tint: NSObject, NSCoding {
        let color: UIColor
        init?(coder c: NSCoder) {
            func words(_ k: String) -> [CGFloat]? { c.decodeData(k).map { String(decoding: $0.filter { $0 != 0 }, as: UTF8.self).split(separator: " ").compactMap { Double($0) }.map { CGFloat($0) } } }
            if let n = words("NSRGB"), n.count > 2 { color = UIColor(red: n[0], green: n[1], blue: n[2], alpha: n.count > 3 ? n[3] : 1) }
            else if let n = words("NSWhite"), n.count > 0 { color = UIColor(white: n[0], alpha: n.count > 1 ? n[1] : 1) }
            else if c.containsValue(forKey: "r") { color = UIColor(coder: c)! }
            else if c.containsValue(forKey: "UIRed") { color = UIColor(red: CGFloat(c.decodeDouble(forKey: "UIRed")), green: CGFloat(c.decodeDouble(forKey: "UIGreen")), blue: CGFloat(c.decodeDouble(forKey: "UIBlue")), alpha: CGFloat(c.decodeDouble(forKey: "UIAlpha"))) }
            else if c.containsValue(forKey: "UIWhite") { color = UIColor(white: CGFloat(c.decodeDouble(forKey: "UIWhite")), alpha: CGFloat(c.decodeDouble(forKey: "UIAlpha"))) }
            else { color = .white }
            super.init()
        }
        func encode(with coder: NSCoder) {}
    }
    /// What nobody asks for.
    final class Left: NSObject, NSCoding { init?(coder: NSCoder) { super.init() }; func encode(with coder: NSCoder) {} }
}
extension NSCoder {
    fileprivate func decodeData(_ k: String) -> Data? { decodeObject(forKey: k) as? Data }
    /// Numbers that were kept as bytes, one after the other.
    fileprivate func floats(_ k: String, _ n: Int) -> [Float]? { guard let d = decodeData(k), d.count >= 4 * n else { return nil }; return d.withUnsafeBytes { b in (0..<n).map { b.loadUnaligned(fromByteOffset: 4 * $0, as: Float.self) } } }
    fileprivate func v3(_ k: String) -> V3? { floats(k, 3).map { V3($0[0], $0[1], $0[2]) } }
    fileprivate func v4(_ k: String) -> V4? { floats(k, 4).map { V4($0[0], $0[1], $0[2], $0[3]) } }
    fileprivate func m4(_ k: String) -> M4? { floats(k, 16).map { n in M4(V4(n[0], n[1], n[2], n[3]), V4(n[4], n[5], n[6], n[7]), V4(n[8], n[9], n[10], n[11]), V4(n[12], n[13], n[14], n[15])) } }
    fileprivate func number(_ k: String, _ put: (CGFloat) -> Void) { if containsValue(forKey: k) { put(CGFloat(decodeDouble(forKey: k))) } }
    fileprivate func whole(_ k: String, _ put: (Int) -> Void) { if containsValue(forKey: k) { put(decodeInteger(forKey: k)) } }
    fileprivate func flag(_ k: String, _ put: (Bool) -> Void) { if containsValue(forKey: k) { put(decodeBool(forKey: k)) } }
}
extension SCNScene {
    func read(_ c: NSCoder) {
        if let b = c.decodeObject(forKey: "background") as? SCNMaterialProperty { background.take(b) }
        if let e = c.decodeObject(forKey: "environment") as? SCNMaterialProperty { lightingEnvironment.take(e) }
        c.number("fogStartDistance") { fogStartDistance = $0 }; c.number("fogEndDistance") { fogEndDistance = $0 }; c.number("fogDensityExponent") { fogDensityExponent = $0 }
        if let t = c.decodeObject(forKey: "fogColor") as? From.Tint { fogColor = t.color }
        c.flag("paused") { isPaused = $0 }
    }
}
extension SCNNode {
    func read(_ c: NSCoder) {
        name = c.decodeObject(forKey: "name") as? String
        if let m = c.m4("transform") { simdTransform = m }
        if let p = c.v3("position") { simdPosition = p }
        if let s = c.v3("scale") { simdScale = s }
        if let r = c.v4("rotation") { simdRotation = r }
        if let q = c.v4("orientation") { simdOrientation = simd_quatf(vector: q) }
        if let e = c.v3("eulerAngles") { simdEulerAngles = e }
        if let p = c.m4("pivot") { simdPivot = p }
        geometry = c.decodeObject(forKey: "geometry") as? SCNGeometry
        light = c.decodeObject(forKey: "light") as? SCNLight
        camera = c.decodeObject(forKey: "camera") as? SCNCamera
        if c.containsValue(forKey: "skinner") { unready("a surface that bones move, in a file of a scene") }
        c.flag("hidden") { isHidden = $0 }; c.flag("castsShadow") { castsShadow = $0 }; c.number("opacity") { opacity = $0 }; c.flag("paused") { isPaused = $0 }
        c.whole("renderingOrder") { renderingOrder = $0 }; c.whole("categoryBitMask") { categoryBitMask = $0 }; c.whole("movabilityHint") { movabilityHint = SCNMovabilityHint(rawValue: $0) ?? .fixed }
        for k in c.decodeObject(forKey: "childNodes") as? [SCNNode] ?? [] { addChildNode(k) }
    }
}
extension SCNGeometry {
    func read(_ c: NSCoder) {
        name = c.decodeObject(forKey: "name") as? String
        materials = c.decodeObject(forKey: "materials") as? [SCNMaterial] ?? []
        c.whole("subdivisionLevel") { if $0 > 0 { subdivisionLevel = $0 } }
        var all: [SCNGeometrySource] = []
        for s in ["Vertex", "Normal", "Texcoord", "Color"] { all += c.decodeObject(forKey: "kGeometrySourceSemantic" + s) as? [SCNGeometrySource] ?? [] }
        if !all.isEmpty { give(all, c.decodeObject(forKey: "elements") as? [SCNGeometryElement] ?? []) }
    }
}
extension SCNMaterial {
    func read(_ c: NSCoder) {
        name = c.decodeObject(forKey: "name") as? String
        for (k, p) in parts { if let o = c.decodeObject(forKey: k) as? SCNMaterialProperty { p.take(o) } }
        if let m = c.decodeObject(forKey: "lightingModelName") as? String { lightingModel = LightingModel(rawValue: m) }
        c.number("shininess") { shininess = $0 }; c.number("transparency") { transparency = $0 }; c.number("fresnelExponent") { fresnelExponent = $0 }
        c.flag("litPerPixel") { isLitPerPixel = $0 }; c.flag("doubleSided") { isDoubleSided = $0 }; c.flag("locksAmbientWithDiffuse") { locksAmbientWithDiffuse = $0 }; c.flag("writesToDepthBuffer") { writesToDepthBuffer = $0 }; c.flag("readsFromDepthBuffer") { readsFromDepthBuffer = $0 }
        c.whole("cullMode") { cullMode = SCNCullMode(rawValue: $0) ?? .back }; c.whole("blendMode") { blendMode = SCNBlendMode(rawValue: $0) ?? .alpha }; c.whole("transparencyMode") { transparencyMode = SCNTransparencyMode(rawValue: $0) ?? .aOne }; c.whole("colorBufferWriteMask") { colorBufferWriteMask = SCNColorMask(rawValue: $0) }
    }
}
extension SCNMaterialProperty {
    /// A colour, or a picture that lies beside the scene.
    func read(_ c: NSCoder) {
        if let t = c.decodeObject(forKey: "color") as? From.Tint { contents = t.color }
        if let f = c.decodeObject(forKey: "float") as? NSNumber { contents = f }
        for k in ["imageURL", "imagePath", "image", "contents"] {
            guard let o = c.decodeObject(forKey: k) else { continue }
            let says = (o as? [String: Any])?.values.first ?? o, name = (says as? URL)?.lastPathComponent ?? (says as? String).map { ($0 as NSString).lastPathComponent }
            if let d = says as? Data { contents = UIImage(data: d); break }
            if let name { contents = From.folder.flatMap { f in [f.appendingPathComponent(name)].first { FileManager.default.fileExists(atPath: $0.path) } } ?? name as Any; break }
        }
        c.number("intensity") { intensity = $0 }; c.whole("mappingChannel") { mappingChannel = $0 }
        c.whole("minificationFilter") { minificationFilter = SCNFilterMode(rawValue: $0) ?? .linear }; c.whole("magnificationFilter") { magnificationFilter = SCNFilterMode(rawValue: $0) ?? .linear }; c.whole("mipFilter") { mipFilter = SCNFilterMode(rawValue: $0) ?? .none }
        c.whole("wrapS") { wrapS = SCNWrapMode(rawValue: $0) ?? .clamp }; c.whole("wrapT") { wrapT = SCNWrapMode(rawValue: $0) ?? .clamp }
        if let m = c.m4("contentsTransform") { contentsTransform = SCNMatrix4(m) }
    }
}
extension SCNLight {
    func read(_ c: NSCoder) {
        name = c.decodeObject(forKey: "name") as? String
        if let t = c.decodeObject(forKey: "type") as? String { type = LightType(rawValue: t) }
        if let t = c.decodeObject(forKey: "color") as? From.Tint { color = t.color }
        if let t = c.decodeObject(forKey: "shadowColor") as? From.Tint { shadowColor = t.color }
        c.number("intensity") { intensity = $0 }; c.number("temperature") { temperature = $0 }; c.number("attenuationStartDistance") { attenuationStartDistance = $0 }; c.number("attenuationEndDistance") { attenuationEndDistance = $0 }; c.number("attenuationFalloffExponent") { attenuationFalloffExponent = $0 }
        c.number("spotInnerAngle") { spotInnerAngle = $0 }; c.number("spotOuterAngle") { spotOuterAngle = $0 }; c.flag("castsShadow") { castsShadow = $0 }; c.number("shadowRadius") { shadowRadius = $0 }; c.number("zNear") { zNear = $0 }; c.number("zFar") { zFar = $0 }; c.number("orthographicScale") { orthographicScale = $0 }; c.whole("categoryBitMask") { categoryBitMask = $0 }
    }
}
extension SCNCamera {
    func read(_ c: NSCoder) {
        name = c.decodeObject(forKey: "name") as? String
        c.number("sensorHeight") { sensorHeight = $0 }; c.number("fov") { fieldOfView = $0 }; c.number("focalLength") { focalLength = $0 }; c.whole("projectionDirection") { projectionDirection = SCNCameraProjectionDirection(rawValue: $0) ?? .vertical }
        c.number("zNear") { zNear = Double($0) }; c.number("zFar") { zFar = Double($0) }; c.flag("automaticallyAdjustsZRange") { automaticallyAdjustsZRange = $0 }; c.flag("usesOrthographicProjection") { usesOrthographicProjection = $0 }; c.number("orthographicScale") { orthographicScale = Double($0) }; c.whole("categoryBitMask") { categoryBitMask = $0 }
    }
}

// MARK: And back into a file, under the same names

extension NSCoder {
    fileprivate func put(_ k: String, _ v: V3) { encode(Data([v.x, v.y, v.z].flatMap { withUnsafeBytes(of: $0) { Array($0) } }) as Any?, forKey: k) }
    fileprivate func put(_ k: String, _ v: V4) { encode(Data([v.x, v.y, v.z, v.w].flatMap { withUnsafeBytes(of: $0) { Array($0) } }) as Any?, forKey: k) }
    fileprivate func put(_ k: String, _ m: M4) { let c = m.columns; encode(Data([c.0, c.1, c.2, c.3].flatMap { [$0.x, $0.y, $0.z, $0.w] }.flatMap { withUnsafeBytes(of: $0) { Array($0) } }) as Any?, forKey: k) }
    fileprivate func put(_ k: String, _ v: Any?) {
        switch v {
        case let n as CGFloat: encode(Double(n), forKey: k)
        case let c as CGColor: encode(UIColor(cgColor: c) as Any?, forKey: k)
        case let v?: encode(v as Any?, forKey: k)
        case nil: break
        }
    }
    fileprivate func put(_ all: KeyValuePairs<String, Any?>) { for (k, v) in all { put(k, v) } }
}
extension SCNScene {
    func write(_ c: NSCoder) {
        c.put(["rootNode": rootNode, "background": background, "environment": lightingEnvironment, "fogStartDistance": fogStartDistance, "fogEndDistance": fogEndDistance, "fogDensityExponent": fogDensityExponent, "fogColor": fogColor, "paused": isPaused, "version": 1])
    }
}
extension SCNNode {
    func write(_ c: NSCoder) {
        if constraints?.isEmpty == false || physicsBody != nil || physicsField != nil || particleSystems != nil || morpher != nil || skinner != nil { unready("more than shapes, lights and cameras of a node in an archive") }
        c.put("position", simdPosition); c.put("scale", simdScale); c.put("rotation", simdRotation)
        if simdPivot != matrix_identity_float4x4 { c.put("pivot", simdPivot) }
        c.put(["name": name, "geometry": geometry, "light": light, "camera": camera, "hidden": isHidden, "castsShadow": castsShadow, "opacity": opacity, "paused": isPaused, "renderingOrder": renderingOrder, "categoryBitMask": categoryBitMask, "movabilityHint": movabilityHint.rawValue])
        if !childNodes.isEmpty { c.put("childNodes", childNodes) }
    }
}
extension SCNGeometry {
    func write(_ c: NSCoder) {
        c.put(["name": name, "materials": materials, "subdivisionLevel": subdivisionLevel, "elements": elements])
        for s in ["Vertex", "Normal", "Texcoord", "Color"] { let all = sources.filter { $0.semantic.rawValue == "kGeometrySourceSemantic" + s }; if !all.isEmpty { c.put("kGeometrySourceSemantic" + s, all) } }
    }
}
extension SCNGeometrySource {
    func write(_ c: NSCoder) { c.put(["data": data, "semantic": semantic.rawValue, "vectorCount": vectorCount, "floatComponents": usesFloatComponents, "componentsPerVector": componentsPerVector, "bytesPerComponent": bytesPerComponent, "dataOffset": dataOffset, "dataStride": dataStride]) }
}
extension SCNGeometryElement {
    func write(_ c: NSCoder) { c.put(["elementData": data, "primitiveType": primitiveType.rawValue, "primitiveCount": primitiveCount, "bytesPerIndex": bytesPerIndex, "indicesChannelCount": indicesChannelCount, "interleavedIndicesChannels": hasInterleavedIndicesChannels]) }
}
extension SCNMaterial {
    func write(_ c: NSCoder) {
        for (k, p) in parts { c.put(k, p) }
        c.put(["name": name, "lightingModelName": lightingModel.rawValue, "shininess": shininess, "transparency": transparency, "fresnelExponent": fresnelExponent, "litPerPixel": isLitPerPixel, "doubleSided": isDoubleSided, "locksAmbientWithDiffuse": locksAmbientWithDiffuse, "writesToDepthBuffer": writesToDepthBuffer, "readsFromDepthBuffer": readsFromDepthBuffer])
        c.put(["cullMode": cullMode.rawValue, "blendMode": blendMode.rawValue, "transparencyMode": transparencyMode.rawValue, "colorBufferWriteMask": colorBufferWriteMask.rawValue])
    }
}
extension SCNMaterialProperty {
    func write(_ c: NSCoder) {
        switch contents {
        case nil: break
        case let n as NSNumber: c.put("float", n)
        case let u as URL: c.put("image", ["path": u.path] as NSDictionary)
        case let s as String: c.put("image", ["path": s] as NSDictionary)
        case let v? where tint(v) != nil: c.put("color", v)
        case let v?: guard let d = Source.image(v).flatMap({ UIImage(cgImage: $0).pngData() }) else { unready("a surface of SceneKit with \(type(of: v)) on it, in an archive") }; c.put("image", ["data": d] as NSDictionary)
        }
        c.put(["intensity": intensity, "mappingChannel": mappingChannel, "minificationFilter": minificationFilter.rawValue, "magnificationFilter": magnificationFilter.rawValue, "mipFilter": mipFilter.rawValue, "wrapS": wrapS.rawValue, "wrapT": wrapT.rawValue])
        if !SCNMatrix4IsIdentity(contentsTransform) { c.put("contentsTransform", M4(contentsTransform)) }
    }
}
extension SCNLight {
    func write(_ c: NSCoder) {
        c.put(["name": name, "type": type.rawValue, "color": color, "shadowColor": shadowColor, "intensity": intensity, "temperature": temperature, "attenuationStartDistance": attenuationStartDistance, "attenuationEndDistance": attenuationEndDistance, "attenuationFalloffExponent": attenuationFalloffExponent])
        c.put(["spotInnerAngle": spotInnerAngle, "spotOuterAngle": spotOuterAngle, "castsShadow": castsShadow, "shadowRadius": shadowRadius, "zNear": zNear, "zFar": zFar, "orthographicScale": orthographicScale, "categoryBitMask": categoryBitMask])
    }
}
extension SCNCamera {
    func write(_ c: NSCoder) {
        c.put(["name": name, "sensorHeight": sensorHeight, "fov": fieldOfView, "projectionDirection": projectionDirection.rawValue, "zNear": zNear, "zFar": zFar, "automaticallyAdjustsZRange": automaticallyAdjustsZRange, "usesOrthographicProjection": usesOrthographicProjection, "orthographicScale": orthographicScale, "categoryBitMask": categoryBitMask])
    }
}
