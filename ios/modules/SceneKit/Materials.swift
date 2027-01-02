import UIKit

// What a surface is made of, and light and camera: the things that hang on nodes and have values of their own.

@objc public enum SCNFilterMode: Int, Sendable { case none, nearest, linear }
@objc public enum SCNWrapMode: Int, Sendable { case clamp = 1, `repeat`, clampToBorder, mirror }
@objc public enum SCNCullMode: Int, Sendable { case back, front }
@objc public enum SCNFillMode: UInt, Sendable { case fill, lines }
@objc public enum SCNTransparencyMode: Int, Sendable { case aOne, rgbZero, singleLayer, dualLayer; public static var `default`: Self { .aOne } }
@objc public enum SCNBlendMode: Int, Sendable { case alpha, add, subtract, multiply, screen, replace, max }
@_foreign public struct SCNColorMask: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let red = Self(rawValue: 8), green = Self(rawValue: 4), blue = Self(rawValue: 2), alpha = Self(rawValue: 1), all = Self(rawValue: 15)
}

/// What takes values for a shader of its own by any name.
open class _Shadable: _Movable, SCNShadable {
    private var given: [String: Any] = [:]
    open var program: SCNProgram? { didSet { if program != nil { unready("a shader of its own in SceneKit (SCNProgram)") } } }
    open var shaderModifiers: [SCNShaderModifierEntryPoint: String]? { didSet { if shaderModifiers?.isEmpty == false { unready("changes of SceneKit's shaders (shaderModifiers)") } } }
    open override func value(forUndefinedKey key: String) -> Any? { given[key] }
    open override func setValue(_ v: Any?, forUndefinedKey key: String) { given[key] = v }
}
public protocol SCNShadable: NSObjectProtocol {
    var program: SCNProgram? { get set }
    var shaderModifiers: [SCNShaderModifierEntryPoint: String]? { get set }
}
@_foreign public struct SCNShaderModifierEntryPoint: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let geometry = Self(rawValue: "SCNShaderModifierEntryPointGeometry"), surface = Self(rawValue: "SCNShaderModifierEntryPointSurface"), lightingModel = Self(rawValue: "SCNShaderModifierEntryPointLightingModel"), fragment = Self(rawValue: "SCNShaderModifierEntryPointFragment")
}
open class SCNProgram: NSObject { open var vertexShader: String?, fragmentShader: String?, vertexFunctionName: String?, fragmentFunctionName: String?, isOpaque = true }

open class SCNMaterialProperty: _Movable, NSSecureCoding {
    weak var owner: SCNMaterial?
    open var contents: Any? { didSet { (picture, room) = (nil, nil); changed("contents", oldValue as Any) } }
    open var intensity: CGFloat = 1 { didSet { changed("intensity", oldValue) } }
    @Seen open var minificationFilter = SCNFilterMode.linear; @Seen open var magnificationFilter = SCNFilterMode.linear; @Seen open var mipFilter = SCNFilterMode.nearest
    open var contentsTransform = SCNMatrix4Identity { didSet { changed("contentsTransform", oldValue) } }
    @Seen open var wrapS = SCNWrapMode.clamp; @Seen open var wrapT = SCNWrapMode.clamp
    @Seen open var mappingChannel = 0; @Seen open var textureComponents = SCNColorMask.all; @Seen open var maxAnisotropy: CGFloat = 1
    open var borderColor: Any?
    /// The px of `contents`, once they were drawn.
    var picture: Texture?
    /// The light of the room that they are.
    var room: Room?
    public init(contents: Any) { self.contents = contents; super.init() }
    init(_ contents: Any?, parts: Int = 15) { self.contents = contents; super.init(); if parts != 15 { textureComponents = SCNColorMask(rawValue: parts) } }
    public required init?(coder: NSCoder) { super.init(); read(coder) }
    open func encode(with coder: NSCoder) { write(coder) }
    public class var supportsSecureCoding: Bool { true }
    open class func precomputedLightingEnvironmentContents(with url: URL) throws -> Any { unready("light of a room that was worked out before") }
    override func look(_ k: String) -> Any? { switch k { case "contents": contents; case "intensity": intensity; case "contentsTransform": contentsTransform; default: nil } }
    override func show(_ v: Any, _ k: String) {
        switch k {
        case "contents": contents = v is NSNull ? nil : v
        case "intensity": if let n = number(v) { intensity = CGFloat(n) }
        case "contentsTransform": if let m = unpacked(v) as? SCNMatrix4 { contentsTransform = m }
        default: break
        }
    }
    func take(_ o: SCNMaterialProperty) {
        (contents, intensity, minificationFilter, magnificationFilter, mipFilter, contentsTransform) = (o.contents, o.intensity, o.minificationFilter, o.magnificationFilter, o.mipFilter, o.contentsTransform)
        (wrapS, wrapT, mappingChannel, textureComponents, maxAnisotropy, borderColor, picture) = (o.wrapS, o.wrapT, o.mappingChannel, o.textureComponents, o.maxAnisotropy, o.borderColor, o.picture)
        take(movesOf: o)
    }
}

open class SCNMaterial: _Shadable, NSCopying, NSSecureCoding {
    @_foreign public struct LightingModel: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let phong = Self(rawValue: "SCNLightingModelPhong"), blinn = Self(rawValue: "SCNLightingModelBlinn"), lambert = Self(rawValue: "SCNLightingModelLambert")
        public static let constant = Self(rawValue: "SCNLightingModelConstant"), physicallyBased = Self(rawValue: "SCNLightingModelPhysicallyBased"), shadowOnly = Self(rawValue: "SCNLightingModelShadowOnly")
    }
    open var name: String?
    /// A fifth of the light.
    private static let fifth = UIColor(cgColor: CGColor(colorSpace: CGColorSpace(name: CGColorSpace.linearSRGB)!, components: [0.2, 0.2, 0.2, 1])!)
    public let diffuse = SCNMaterialProperty(UIColor.white), ambient = SCNMaterialProperty(SCNMaterial.fifth), specular = SCNMaterialProperty(UIColor.black), emission = SCNMaterialProperty(UIColor.black)
    public let transparent = SCNMaterialProperty(UIColor.white), reflective = SCNMaterialProperty(UIColor.black), multiply = SCNMaterialProperty(UIColor.white), normal = SCNMaterialProperty(UIColor.white)
    public let displacement = SCNMaterialProperty(UIColor.black, parts: 8), ambientOcclusion = SCNMaterialProperty(UIColor.white), selfIllumination = SCNMaterialProperty(UIColor.black), metalness = SCNMaterialProperty(UIColor.black)
    public let roughness = SCNMaterialProperty(SCNMaterial.fifth), clearCoat = SCNMaterialProperty(UIColor.black), clearCoatRoughness = SCNMaterialProperty(UIColor.black), clearCoatNormal = SCNMaterialProperty(nil)
    /// By the names that a path has.
    private(set) lazy var parts: [(String, SCNMaterialProperty)] = [("diffuse", diffuse), ("ambient", ambient), ("specular", specular), ("emission", emission), ("transparent", transparent), ("reflective", reflective), ("multiply", multiply), ("normal", normal), ("displacement", displacement), ("ambientOcclusion", ambientOcclusion), ("selfIllumination", selfIllumination), ("metalness", metalness), ("roughness", roughness), ("clearCoat", clearCoat), ("clearCoatRoughness", clearCoatRoughness), ("clearCoatNormal", clearCoatNormal)]
    open var shininess: CGFloat = 1 { didSet { changed("shininess", oldValue) } }
    open var transparency: CGFloat = 1 { didSet { changed("transparency", oldValue) } }
    open var fresnelExponent: CGFloat = 0 { didSet { changed("fresnelExponent", oldValue) } }
    @Seen open var lightingModel = LightingModel.blinn; @Seen open var isLitPerPixel = true; @Seen open var isDoubleSided = false; @Seen open var fillMode = SCNFillMode.fill
    @Seen open var cullMode = SCNCullMode.back; @Seen open var transparencyMode = SCNTransparencyMode.aOne
    @Seen open var locksAmbientWithDiffuse = true; @Seen open var writesToDepthBuffer = true; @Seen open var readsFromDepthBuffer = true; @Seen open var colorBufferWriteMask = SCNColorMask.all
    @Seen open var blendMode = SCNBlendMode.alpha
    public override init() { super.init(); for (_, p) in parts { p.owner = self } }
    public required init?(coder: NSCoder) { super.init(); for (_, p) in parts { p.owner = self }; read(coder) }
    open func encode(with coder: NSCoder) { write(coder) }
    public class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any {
        let m = SCNMaterial()
        for (i, (_, p)) in parts.enumerated() { m.parts[i].1.take(p) }
        (m.name, m.shininess, m.transparency, m.fresnelExponent, m.lightingModel, m.isLitPerPixel, m.isDoubleSided, m.fillMode, m.cullMode, m.transparencyMode) = (name, shininess, transparency, fresnelExponent, lightingModel, isLitPerPixel, isDoubleSided, fillMode, cullMode, transparencyMode)
        (m.locksAmbientWithDiffuse, m.writesToDepthBuffer, m.readsFromDepthBuffer, m.colorBufferWriteMask, m.blendMode) = (locksAmbientWithDiffuse, writesToDepthBuffer, readsFromDepthBuffer, colorBufferWriteMask, blendMode)
        m.take(movesOf: self)
        return m
    }
    override func look(_ k: String) -> Any? { switch k { case "shininess": shininess; case "transparency": transparency; case "fresnelExponent": fresnelExponent; default: nil } }
    override func show(_ v: Any, _ k: String) { if let n = number(v) { switch k { case "shininess": shininess = CGFloat(n); case "transparency": transparency = CGFloat(n); case "fresnelExponent": fresnelExponent = CGFloat(n); default: break } } }
    override func way(_ path: String) -> (_Movable, String)? {
        guard let dot = path.firstIndex(of: "."), let p = parts.first(where: { $0.0 == path[..<dot] })?.1 else { return super.way(path) }
        return p.way(String(path[path.index(after: dot)...]))
    }
    open override var description: String { "<SCNMaterial: \(at(self))\(called(name))>" }
}

open class SCNLight: _Movable, NSCopying, NSSecureCoding {
    @_foreign public struct LightType: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let ambient = Self(rawValue: "ambient"), omni = Self(rawValue: "omni"), directional = Self(rawValue: "directional"), spot = Self(rawValue: "spot"), IES = Self(rawValue: "ies"), probe = Self(rawValue: "probe"), area = Self(rawValue: "area")
    }
    @Seen open var name: String?; @Seen open var type = LightType.omni
    open var color: Any = UIColor.white { didSet { changed("color", oldValue) } }
    open var intensity: CGFloat = 1000 { didSet { changed("intensity", oldValue) } }
    open var temperature: CGFloat = 6500 { didSet { changed("temperature", oldValue) } }
    open var attenuationStartDistance: CGFloat = 0 { didSet { changed("attenuationStartDistance", oldValue) } }
    open var attenuationEndDistance: CGFloat = 0 { didSet { changed("attenuationEndDistance", oldValue) } }
    open var attenuationFalloffExponent: CGFloat = 2 { didSet { changed("attenuationFalloffExponent", oldValue) } }
    open var spotInnerAngle: CGFloat = 0 { didSet { changed("spotInnerAngle", oldValue) } }
    open var spotOuterAngle: CGFloat = 45 { didSet { changed("spotOuterAngle", oldValue) } }
    @Seen open var castsShadow = false; @Seen open var shadowMode = SCNShadowMode.forward; @Seen open var shadowSampleCount = 0; @Seen open var shadowMapSize = CGSize.zero
    @Seen open var automaticallyAdjustsShadowProjection = true
    open var shadowColor: Any = UIColor.black { didSet { changed("shadowColor", oldValue) } }
    open var shadowRadius: CGFloat = 3 { didSet { changed("shadowRadius", oldValue) } }
    @Seen open var shadowBias: CGFloat = 1; @Seen open var maximumShadowDistance: CGFloat = 100; @Seen open var shadowCascadeCount = 1; @Seen open var shadowCascadeSplittingFactor: CGFloat = 0.15
    @Seen open var forcesBackFaceCasters = false; @Seen open var sampleDistributedShadowMaps = false
    @Seen open var orthographicScale: CGFloat = 1; @Seen open var zNear: CGFloat = 1; @Seen open var zFar: CGFloat = 100; @Seen open var categoryBitMask = -1
    open var iesProfileURL: URL?, probeType = SCNLightProbeType.irradiance, probeExtents = SIMD3<Float>(1, 1, 1), probeOffset = SIMD3<Float>(), parallaxCorrectionEnabled = false
    open var areaType = SCNLightAreaType.rectangle, areaExtents = SIMD3<Float>(1, 1, 1), areaPolygonVertices: [NSValue]?, drawsArea = true, doubleSided = false
    public private(set) lazy var gobo: SCNMaterialProperty? = SCNMaterialProperty(nil)
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(); read(coder) }
    open func encode(with coder: NSCoder) { write(coder) }
    public class var supportsSecureCoding: Bool { true }
    open override var description: String { "<SCNLight: \(at(self))\(called(name)) | type=\(type.rawValue)>" }
    open func copy(with zone: NSZone? = nil) -> Any {
        let l = SCNLight()
        (l.name, l.type, l.color, l.intensity, l.temperature, l.attenuationStartDistance, l.attenuationEndDistance, l.attenuationFalloffExponent, l.spotInnerAngle, l.spotOuterAngle) = (name, type, color, intensity, temperature, attenuationStartDistance, attenuationEndDistance, attenuationFalloffExponent, spotInnerAngle, spotOuterAngle)
        (l.castsShadow, l.shadowMode, l.shadowSampleCount, l.shadowMapSize, l.automaticallyAdjustsShadowProjection, l.shadowColor, l.shadowRadius, l.shadowBias, l.maximumShadowDistance) = (castsShadow, shadowMode, shadowSampleCount, shadowMapSize, automaticallyAdjustsShadowProjection, shadowColor, shadowRadius, shadowBias, maximumShadowDistance)
        (l.orthographicScale, l.zNear, l.zFar, l.categoryBitMask) = (orthographicScale, zNear, zFar, categoryBitMask)
        l.take(movesOf: self)
        return l
    }
    private static let numbers: [String: ReferenceWritableKeyPath<SCNLight, CGFloat>] = ["intensity": \.intensity, "temperature": \.temperature, "attenuationStartDistance": \.attenuationStartDistance, "attenuationEndDistance": \.attenuationEndDistance, "attenuationFalloffExponent": \.attenuationFalloffExponent, "spotInnerAngle": \.spotInnerAngle, "spotOuterAngle": \.spotOuterAngle, "shadowRadius": \.shadowRadius, "orthographicScale": \.orthographicScale, "zNear": \.zNear, "zFar": \.zFar]
    override func look(_ k: String) -> Any? { k == "color" ? color : k == "shadowColor" ? shadowColor : Self.numbers[k].map { self[keyPath: $0] } }
    override func show(_ v: Any, _ k: String) { if k == "color" { color = v } else if k == "shadowColor" { shadowColor = v } else if let p = Self.numbers[k], let n = number(v) { self[keyPath: p] = CGFloat(n) } }
}
@objc public enum SCNShadowMode: Int, Sendable { case forward, deferred, modulated }
@objc public enum SCNLightProbeType: Int, Sendable { case irradiance, radiance }
@objc public enum SCNLightAreaType: Int, Sendable { case rectangle = 1, polygon = 4 }

@objc public enum SCNCameraProjectionDirection: Int, Sendable { case vertical, horizontal }
open class SCNCamera: _Movable, NSCopying, NSSecureCoding {
    open var name: String?
    /// One of the two says the angle; the other one follows by the height of what catches the picture.
    private var angle: CGFloat = 60
    open var fieldOfView: CGFloat { get { angle } set { let was = angle; (angle, own) = (newValue, nil); changed("fieldOfView", was) } }
    open var focalLength: CGFloat {
        get { sensorHeight / 2 / tan(angle * .pi / 360) }
        set { let was = focalLength; (angle, own) = (atan(sensorHeight / 2 / newValue) * 360 / .pi, nil); changed("focalLength", was) }
    }
    open var sensorHeight: CGFloat = 24 { didSet { let f = oldValue / 2 / tan(angle * .pi / 360); angle = atan(sensorHeight / 2 / f) * 360 / .pi; changed("sensorHeight", oldValue) } }
    open var projectionDirection = SCNCameraProjectionDirection.vertical { didSet { own = nil; Clock.ask() } }; open var usesOrthographicProjection = false { didSet { own = nil; Clock.ask() } }
    open var automaticallyAdjustsZRange = false { didSet { own = nil; Clock.ask() } }; open var categoryBitMask = -1 { didSet { own = nil; Clock.ask() } }
    open var orthographicScale: Double = 1 { didSet { own = nil; changed("orthographicScale", oldValue) } }
    open var zNear: Double = 1 { didSet { own = nil; changed("zNear", oldValue) } }
    open var zFar: Double = 100 { didSet { own = nil; changed("zFar", oldValue) } }
    /// A projection that was said as a whole.
    private(set) var own: M4?
    open var projectionTransform: SCNMatrix4 { get { SCNMatrix4(own ?? projection(1)) } set { own = M4(newValue); Clock.ask() } }
    open func projectionTransform(withViewportSize s: CGSize) -> SCNMatrix4 { SCNMatrix4(own ?? projection(s.height > 0 ? Float(s.width / s.height) : 1)) }
    func projection(_ wide: Float, _ near: Float? = nil, _ far: Float? = nil) -> M4 {
        let n = near ?? Float(zNear), f = far ?? Float(zFar), d = n - f
        var (x, y): (Float, Float)
        if usesOrthographicProjection { y = 1 / Float(orthographicScale); x = y } else { y = 1 / tan(Float(angle) * .pi / 360); x = y }
        if projectionDirection == .vertical { x = x / wide } else { y = y * wide }
        return usesOrthographicProjection ? M4(V4(x, 0, 0, 0), V4(0, y, 0, 0), V4(0, 0, 2 / d, 0), V4(0, 0, (f + n) / d, 1)) : M4(V4(x, 0, 0, 0), V4(0, y, 0, 0), V4(0, 0, (f + n) / d, -1), V4(0, 0, 2 * f * n / d, 0))
    }
    @Seen open var wantsHDR = false; @Seen open var exposureOffset: CGFloat = 0; @Seen open var averageGray: CGFloat = 0.18; @Seen open var whitePoint: CGFloat = 1; @Seen open var minimumExposure: CGFloat = -15
    @Seen open var maximumExposure: CGFloat = 15; @Seen open var wantsExposureAdaptation = false
    open var exposureAdaptationBrighteningSpeedFactor: CGFloat = 0.4, exposureAdaptationDarkeningSpeedFactor: CGFloat = 0.6
    open var bloomIntensity: CGFloat = 0, bloomThreshold: CGFloat = 0.5, bloomBlurRadius: CGFloat = 4, bloomIterationCount = 1, bloomIterationSpread: CGFloat = 0
    open var wantsDepthOfField = false, focusDistance: CGFloat = 2.5, fStop: CGFloat = 5.6, apertureBladeCount = 6, focalBlurSampleCount = 25, motionBlurIntensity: CGFloat = 0
    open var screenSpaceAmbientOcclusionIntensity: CGFloat = 0, screenSpaceAmbientOcclusionRadius: CGFloat = 5, screenSpaceAmbientOcclusionBias: CGFloat = 0.03, screenSpaceAmbientOcclusionDepthThreshold: CGFloat = 0.2, screenSpaceAmbientOcclusionNormalThreshold: CGFloat = 0.3
    open var vignettingPower: CGFloat = 0, vignettingIntensity: CGFloat = 0, colorFringeStrength: CGFloat = 0, colorFringeIntensity: CGFloat = 1, saturation: CGFloat = 1, contrast: CGFloat = 0, grainIntensity: CGFloat = 0, grainScale: CGFloat = 1, grainIsColored = false
    open var whiteBalanceTemperature: CGFloat = 0, whiteBalanceTint: CGFloat = 0
    public private(set) lazy var colorGrading = SCNMaterialProperty(nil)
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(); read(coder) }
    open func encode(with coder: NSCoder) { write(coder) }
    public class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any {
        let c = SCNCamera()
        (c.name, c.sensorHeight, c.angle, c.projectionDirection, c.usesOrthographicProjection, c.automaticallyAdjustsZRange, c.categoryBitMask, c.orthographicScale, c.zNear, c.zFar) = (name, sensorHeight, angle, projectionDirection, usesOrthographicProjection, automaticallyAdjustsZRange, categoryBitMask, orthographicScale, zNear, zFar)
        (c.wantsHDR, c.exposureOffset, c.averageGray, c.whitePoint, c.minimumExposure, c.maximumExposure, c.wantsExposureAdaptation) = (wantsHDR, exposureOffset, averageGray, whitePoint, minimumExposure, maximumExposure, wantsExposureAdaptation)
        (c.bloomIntensity, c.bloomThreshold, c.bloomBlurRadius, c.wantsDepthOfField, c.focusDistance, c.fStop, c.motionBlurIntensity) = (bloomIntensity, bloomThreshold, bloomBlurRadius, wantsDepthOfField, focusDistance, fStop, motionBlurIntensity)
        (c.screenSpaceAmbientOcclusionIntensity, c.vignettingPower, c.vignettingIntensity, c.colorFringeStrength, c.saturation, c.contrast, c.grainIntensity, c.whiteBalanceTemperature, c.whiteBalanceTint) = (screenSpaceAmbientOcclusionIntensity, vignettingPower, vignettingIntensity, colorFringeStrength, saturation, contrast, grainIntensity, whiteBalanceTemperature, whiteBalanceTint)
        c.own = own
        c.take(movesOf: self)
        return c
    }
    override func look(_ k: String) -> Any? { switch k { case "fieldOfView": fieldOfView; case "focalLength": focalLength; case "sensorHeight": sensorHeight; case "orthographicScale": orthographicScale; case "zNear": zNear; case "zFar": zFar; default: nil } }
    override func show(_ v: Any, _ k: String) {
        guard let n = number(v) else { return }
        switch k { case "fieldOfView": fieldOfView = CGFloat(n); case "focalLength": focalLength = CGFloat(n); case "sensorHeight": sensorHeight = CGFloat(n); case "orthographicScale": orthographicScale = n; case "zNear": zNear = n; case "zFar": zFar = n; default: break }
    }
    /// What only shows once a picture is done over, and isn't done here.
    var asks: String? {
        wantsDepthOfField ? "a camera's depth of field" : motionBlurIntensity > 0 ? "a camera's blur of what moves" : bloomIntensity > 0 ? "a camera's bloom" : screenSpaceAmbientOcclusionIntensity > 0 ? "a camera's ambient occlusion"
            : colorFringeStrength > 0 ? "a camera's colour fringe" : grainIntensity > 0 ? "a camera's grain" : whiteBalanceTemperature != 0 || whiteBalanceTint != 0 ? "a camera's balance of white" : nil
    }
}
