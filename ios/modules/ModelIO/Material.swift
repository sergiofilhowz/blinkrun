import Foundation
import ImageIO

// What a mesh is covered with: properties by name and by what they mean, and pictures.

open class MDLTextureFilter: NSObject {
    open var sWrapMode = MDLMaterialTextureWrapMode.clamp, tWrapMode = MDLMaterialTextureWrapMode.clamp, rWrapMode = MDLMaterialTextureWrapMode.clamp
    open var minFilter = MDLMaterialTextureFilterMode.nearest, magFilter = MDLMaterialTextureFilterMode.nearest, mipFilter = MDLMaterialMipMapFilterMode.nearest
    public override init() {}
}
open class MDLTextureSampler: NSObject { open var texture: MDLTexture?, hardwareFilter: MDLTextureFilter?, transform: MDLTransform?; public override init() {} }

open class MDLTexture: NSObject, MDLNamed {
    open var name = "", hasAlphaValues = false
    public fileprivate(set) var isCube = false
    /// Its rows from the top down
    private var rows: Data?
    private var told = (vector_int2(), 0, 0, MDLTextureChannelEncoding.uint8)
    public override init() {}
    public init(data: Data?, topLeftOrigin: Bool, name: String?, dimensions d: vector_int2, rowStride s: Int, channelCount n: Int, channelEncoding e: MDLTextureChannelEncoding, isCube: Bool) {
        super.init()
        let s = s == 0 ? Int(d.x) * n * Self.bytes(e) : s
        (self.name, self.isCube, told, hasAlphaValues) = (name ?? "", isCube, (d, s, n, e), n == 4 || n == 2)
        rows = topLeftOrigin ? data : data.map { Self.turned($0, s) }
    }
    public convenience init?(named n: String) { self.init(named: n, bundle: nil) }
    public convenience init?(named n: String, bundle b: Bundle?) {
        let parts = n as NSString
        guard let u = (b ?? .main).url(forResource: parts.deletingPathExtension, withExtension: parts.pathExtension.isEmpty ? "png" : parts.pathExtension) else { return nil }
        self.init(); name = n; file = u
    }
    public convenience init?(cubeWithImagesNamed n: [String]) { unready("a cube of six pictures in Model I/O") }
    fileprivate var file: URL?
    static func bytes(_ e: MDLTextureChannelEncoding) -> Int { switch e { case .uint8: 1; case .uint16, .float16, .float16SR: 2; case .uint24: 3; default: 4 } }
    private static func turned(_ d: Data, _ s: Int) -> Data { guard s > 0 else { return d }; var out = Data(capacity: d.count); for y in (0..<d.count / s).reversed() { out.append(d.subdata(in: d.startIndex + y * s..<d.startIndex + (y + 1) * s)) }; return out }
    /// What is worked out, or read from a file, when somebody first looks
    private func look() {
        guard rows == nil else { return }
        if let (d, v) = made() { (rows, told) = (d, v); return }
        guard let file, let s = CGImageSourceCreateWithURL(file as CFURL, nil), let i = CGImageSourceCreateImageAtIndex(s, 0, nil) else { return }
        take(i)
    }
    /// A picture's colours are as pale in a texture as what one sees through them makes them; a file is given them whole again.
    @_spi(Modules) public convenience init(picture i: CGImage, name n: String) { self.init(); name = n; take(i) }
    private func take(_ i: CGImage) {
        let grey = i.colorSpace?.model == .monochrome, alpha = ![.none, .noneSkipLast, .noneSkipFirst].contains(i.alphaInfo), n = grey && !alpha ? 1 : 4, (w, h) = (i.width, i.height)
        var px = [UInt8](repeating: 0, count: w * h * n)
        px.withUnsafeMutableBytes { b in CGContext(data: b.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * n, space: n == 1 ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB(), bitmapInfo: n == 1 ? 0 : CGImageAlphaInfo.premultipliedLast.rawValue)?.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h)) }
        (rows, told, hasAlphaValues) = (Data(px), (vector_int2(Int32(w), Int32(h)), w * n, n, .uint8), alpha)
    }
    fileprivate func made() -> (Data, (vector_int2, Int, Int, MDLTextureChannelEncoding))? { nil }
    open var dimensions: vector_int2 { look(); return told.0 }
    open var rowStride: Int { look(); return told.1 }
    open var channelCount: Int { look(); return told.2 }
    open var channelEncoding: MDLTextureChannelEncoding { look(); return told.3 }
    open var mipLevelCount: Int { 1 }
    open func texelDataWithTopLeftOrigin() -> Data? { look(); return rows }
    open func texelDataWithBottomLeftOrigin() -> Data? { look(); return rows.map { Self.turned($0, told.1) } }
    open func texelDataWithTopLeftOrigin(atMipLevel l: Int, create: Bool) -> Data? { if l == 0 { return texelDataWithTopLeftOrigin() }; unready("a smaller copy of a texture of Model I/O") }
    open func texelDataWithBottomLeftOrigin(atMipLevel l: Int, create: Bool) -> Data? { if l == 0 { return texelDataWithBottomLeftOrigin() }; unready("a smaller copy of a texture of Model I/O") }
    open func imageFromTexture() -> Unmanaged<CGImage>? { image.map { Unmanaged.passRetained($0) } }
    open func imageFromTexture(atLevel l: Int) -> Unmanaged<CGImage>? { l == 0 ? imageFromTexture() : nil }
    var image: CGImage? {
        look()
        guard let rows, told.0.x > 0, told.0.y > 0, let p = CGDataProvider(data: rows as CFData) else { return nil }
        let (d, s, n, e) = told
        guard e == .uint8 || e == .uint16 else { unready("a picture from a texture of Model I/O whose numbers are fractions") }
        let bits = 8 * Self.bytes(e), alpha: CGImageAlphaInfo = n == 4 || n == 2 ? .premultipliedLast : .none
        return CGImage(width: Int(d.x), height: Int(d.y), bitsPerComponent: bits, bitsPerPixel: bits * n, bytesPerRow: s, space: n < 3 ? CGColorSpaceCreateDeviceGray() : CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: alpha.rawValue | (e == .uint16 ? CGBitmapInfo.byteOrder16Little.rawValue : 0)), provider: p, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
    @discardableResult open func write(to u: URL) -> Bool {
        let kind = switch u.pathExtension.lowercased() { case "jpg", "jpeg": "public.jpeg"; case "tif", "tiff": "public.tiff"; default: "public.png" }
        return write(to: u, type: kind as CFString)
    }
    @discardableResult open func write(to u: URL, level: Int) -> Bool { level == 0 && write(to: u) }
    @discardableResult open func write(to u: URL, type: CFString) -> Bool {
        guard let i = image, let d = CGImageDestinationCreateWithURL(u as CFURL, type, 1, nil) else { return false }
        CGImageDestinationAddImage(d, i, nil)
        return CGImageDestinationFinalize(d)
    }
    @discardableResult open func write(to u: URL, type: CFString, level: Int) -> Bool { level == 0 && write(to: u, type: type) }
}
open class MDLURLTexture: MDLTexture { open var url: URL { didSet { file = url } }; public init(url: URL, name: String?) { self.url = url; super.init(); file = url; self.name = name ?? url.lastPathComponent } }
/// One that is worked out: for each place its colour, from nought to one
open class _MadeTexture: MDLTexture {
    fileprivate var size = vector_int2(), parts = 4, kind = MDLTextureChannelEncoding.uint8
    fileprivate func color(_ x: Int, _ y: Int) -> SIMD4<Float> { SIMD4() }
    fileprivate override func made() -> (Data, (vector_int2, Int, Int, MDLTextureChannelEncoding))? {
        let (w, h, b) = (Int(size.x), Int(size.y), MDLTexture.bytes(kind)), f: MDLVertexFormat = switch kind { case .uint8: .uCharNormalized; case .uint16: .uShortNormalized; case .float16, .float16SR: .half; default: .float }
        var d = Data(count: w * h * parts * b)
        d.withUnsafeMutableBytes { p in for y in 0..<h { for x in 0..<w { let c = color(x, y); for i in 0..<parts { f.write(SIMD4(c[i], 0, 0, 0), p.baseAddress! + ((y * w + x) * parts + i) * b) } } } }
        return (d, (size, w * parts * b, parts, kind))
    }
}
private func four(_ c: CGColor) -> SIMD4<Float> { let n = (c.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil) ?? c).components ?? []; return n.count > 3 ? SIMD4(Float(n[0]), Float(n[1]), Float(n[2]), Float(n[3])) : SIMD4() }
open class MDLCheckerboardTexture: _MadeTexture {
    open var divisions: Float, color1: CGColor?, color2: CGColor?
    public init(divisions: Float, name: String?, dimensions: vector_int2, channelCount: Int32, channelEncoding: MDLTextureChannelEncoding, color1: CGColor, color2: CGColor) {
        (self.divisions, self.color1, self.color2) = (divisions, color1, color2)
        super.init()
        (self.name, size, parts, kind) = (name ?? "", dimensions, Int(channelCount), channelEncoding)
    }
    fileprivate override func color(_ x: Int, _ y: Int) -> SIMD4<Float> {
        let i = Int(Float(x) / Float(size.x) * divisions) + Int(Float(y) / Float(size.y) * divisions)
        return (i % 2 == 0 ? color1 : color2).map(four) ?? SIMD4()
    }
}
open class MDLColorSwatchTexture: _MadeTexture {
    private let ends: (SIMD4<Float>, SIMD4<Float>)
    public init(colorGradientFrom a: CGColor, to b: CGColor, name: String?, textureDimensions d: vector_int2) { ends = (four(a), four(b)); super.init(); (self.name, size) = (name ?? "", d) }
    public init(colorTemperatureGradientFrom a: Float, toColorTemperature b: Float, name: String?, textureDimensions: vector_int2) { unready("a texture of Model I/O from warm to cold") }
    fileprivate override func color(_ x: Int, _ y: Int) -> SIMD4<Float> { ends.0 + (ends.1 - ends.0) * (Float(y) / Float(max(1, size.y - 1))) }
}
open class MDLNoiseTexture: MDLTexture {
    public init(vectorNoiseWithSmoothness: Float, name: String?, textureDimensions: vector_int2, channelEncoding: MDLTextureChannelEncoding) { unready("a texture of noise of Model I/O") }
    public init(scalarNoiseWithSmoothness: Float, name: String?, textureDimensions: vector_int2, channelCount: Int32, channelEncoding: MDLTextureChannelEncoding, grayscale: Bool) { unready("a texture of noise of Model I/O") }
}
open class MDLNormalMapTexture: MDLTexture { public init(byGeneratingNormalMapWith: MDLTexture, name: String?, smoothness: Float, contrast: Float) { unready("a texture of bumps worked out by Model I/O") } }
open class MDLSkyCubeTexture: MDLTexture { public init(name: String?, channelEncoding: MDLTextureChannelEncoding, textureDimensions: vector_int2, turbidity: Float, sunElevation: Float, upperAtmosphereScattering: Float, groundAlbedo: Float) { unready("a sky of Model I/O") } }

// MARK: Properties

open class MDLMaterialProperty: NSObject, MDLNamed, NSCopying {
    open var name: String, semantic: MDLMaterialSemantic
    public private(set) var type = MDLMaterialPropertyType.none
    private var value: Any?
    public init(name: String, semantic: MDLMaterialSemantic) { (self.name, self.semantic) = (name, semantic) }
    public convenience init(name: String, semantic: MDLMaterialSemantic, float v: Float) { self.init(name: name, semantic: semantic); floatValue = v }
    public convenience init(name: String, semantic: MDLMaterialSemantic, float2 v: vector_float2) { self.init(name: name, semantic: semantic); float2Value = v }
    public convenience init(name: String, semantic: MDLMaterialSemantic, float3 v: vector_float3) { self.init(name: name, semantic: semantic); float3Value = v }
    public convenience init(name: String, semantic: MDLMaterialSemantic, float4 v: vector_float4) { self.init(name: name, semantic: semantic); float4Value = v }
    public convenience init(name: String, semantic: MDLMaterialSemantic, matrix4x4 v: matrix_float4x4) { self.init(name: name, semantic: semantic); matrix4x4 = v }
    public convenience init(name: String, semantic: MDLMaterialSemantic, url v: URL?) { self.init(name: name, semantic: semantic); urlValue = v }
    public convenience init(name: String, semantic: MDLMaterialSemantic, string v: String?) { self.init(name: name, semantic: semantic); stringValue = v }
    public convenience init(name: String, semantic: MDLMaterialSemantic, textureSampler v: MDLTextureSampler?) { self.init(name: name, semantic: semantic); textureSamplerValue = v }
    public convenience init(name: String, semantic: MDLMaterialSemantic, color v: CGColor) { self.init(name: name, semantic: semantic); color = v }
    open func setProperties(_ p: MDLMaterialProperty) { (type, value) = (p.type, p.value) }
    open func copy(with zone: NSZone? = nil) -> Any { let p = MDLMaterialProperty(name: name, semantic: semantic); p.setProperties(self); return p }
    private func put(_ t: MDLMaterialPropertyType, _ v: Any?) { (type, value) = (t, v) }
    open var stringValue: String? { get { value as? String } set { put(.string, newValue) } }
    open var urlValue: URL? { get { value as? URL } set { put(.URL, newValue) } }
    open var textureSamplerValue: MDLTextureSampler? { get { value as? MDLTextureSampler } set { put(.texture, newValue) } }
    open var color: CGColor? { get { type == .color ? (value as! CGColor?) : nil } set { put(.color, newValue) } }
    open var floatValue: Float { get { value as? Float ?? 0 } set { put(.float, newValue) } }
    open var float2Value: vector_float2 { get { value as? vector_float2 ?? vector_float2() } set { put(.float2, newValue) } }
    open var float3Value: vector_float3 { get { value as? vector_float3 ?? vector_float3() } set { put(.float3, newValue) } }
    open var float4Value: vector_float4 { get { value as? vector_float4 ?? vector_float4() } set { put(.float4, newValue) } }
    open var matrix4x4: matrix_float4x4 { get { value as? matrix_float4x4 ?? matrix_float4x4() } set { put(.matrix44, newValue) } }
    /// How light it is, whatever it is
    open var luminance: Float {
        get {
            switch type {
            case .float: return floatValue
            case .float3: let v = float3Value; return 0.2126 * v.x + 0.7152 * v.y + 0.0722 * v.z
            case .float4: let v = float4Value; return 0.2126 * v.x + 0.7152 * v.y + 0.0722 * v.z
            case .color: guard let v = color.map(four) else { return 0 }; return 0.2126 * v.x + 0.7152 * v.y + 0.0722 * v.z
            default: return 0
            }
        }
        set { floatValue = newValue }
    }
}
open class MDLScatteringFunction: NSObject, MDLNamed {
    open var name = ""
    public let baseColor = MDLMaterialProperty(name: "baseColor", semantic: .baseColor, float3: [0.8, 0.8, 0.8]), emission = MDLMaterialProperty(name: "emission", semantic: .emission, float3: [0, 0, 0])
    public let specular = MDLMaterialProperty(name: "specular", semantic: .specular, float3: [0, 0, 0]), materialIndexOfRefraction = MDLMaterialProperty(name: "materialIndexOfRefraction", semantic: .materialIndexOfRefraction, float: 1.5)
    public let interfaceIndexOfRefraction = MDLMaterialProperty(name: "interfaceIndexOfRefraction", semantic: .interfaceIndexOfRefraction, float: 1), normal = MDLMaterialProperty(name: "normal", semantic: .tangentSpaceNormal)
    public let ambientOcclusion = MDLMaterialProperty(name: "ambientOcclusion", semantic: .ambientOcclusion), ambientOcclusionScale = MDLMaterialProperty(name: "ambientOcclusionScale", semantic: .ambientOcclusionScale, float: 1)
    public override init() {}
}
open class MDLPhysicallyPlausibleScatteringFunction: MDLScatteringFunction {
    open var version: Int { 1 }
    public let subsurface = MDLMaterialProperty(name: "subsurface", semantic: .subsurface, float: 0), metallic = MDLMaterialProperty(name: "metallic", semantic: .metallic, float: 0), specularAmount = MDLMaterialProperty(name: "specularAmount", semantic: .specularExponent, float: 0)
    public let specularTint = MDLMaterialProperty(name: "specularTint", semantic: .specularTint, float: 0), roughness = MDLMaterialProperty(name: "roughness", semantic: .roughness, float: 0.9), anisotropic = MDLMaterialProperty(name: "anisotropic", semantic: .anisotropic, float: 0)
    public let anisotropicRotation = MDLMaterialProperty(name: "anisotropicRotation", semantic: .anisotropicRotation, float: 0), sheen = MDLMaterialProperty(name: "sheen", semantic: .sheen, float: 0.05), sheenTint = MDLMaterialProperty(name: "sheenTint", semantic: .sheenTint, float: 0)
    public let clearcoat = MDLMaterialProperty(name: "clearcoat", semantic: .clearcoat, float: 0), clearcoatGloss = MDLMaterialProperty(name: "clearcoatGloss", semantic: .clearcoatGloss, float: 0)
}
open class MDLMaterial: NSObject, MDLNamed, Sequence {
    open var name: String, base: MDLMaterial?, materialFace = MDLMaterialFace.front
    public let scatteringFunction: MDLScatteringFunction
    private var all: [MDLMaterialProperty] = []
    public init(name: String, scatteringFunction: MDLScatteringFunction) { (self.name, self.scatteringFunction) = (name, scatteringFunction) }
    public convenience override init() { self.init(name: "", scatteringFunction: MDLScatteringFunction()) }
    /// One of the same name is no more there.
    open func setProperty(_ p: MDLMaterialProperty) { if let i = all.firstIndex(where: { $0.name == p.name }) { all[i] = p } else { all.append(p) } }
    open func remove(_ p: MDLMaterialProperty) { all.removeAll { $0 === p } }
    open func removeAllProperties() { all = [] }
    open func propertyNamed(_ n: String) -> MDLMaterialProperty? { all.first { $0.name == n } }
    open func property(with s: MDLMaterialSemantic) -> MDLMaterialProperty? { all.first { $0.semantic == s } }
    open func properties(with s: MDLMaterialSemantic) -> [MDLMaterialProperty] { all.filter { $0.semantic == s } }
    open var count: Int { all.count }
    open subscript(i: Int) -> MDLMaterialProperty? { i >= 0 && i < all.count ? all[i] : nil }
    open subscript(n: String) -> MDLMaterialProperty? { propertyNamed(n) }
    public func makeIterator() -> AnyIterator<Any> { var i = all.makeIterator(); return AnyIterator { i.next() } }
    /// Words that say where a picture is become its address.
    open func resolveTextures(with r: any MDLAssetResolver) { for p in all where p.type == .string { if let s = p.stringValue, r.canResolveAssetNamed(s) { p.urlValue = r.resolveAssetNamed(s) } } }
    open func loadTextures(using r: any MDLAssetResolver) {
        for p in all where p.type == .string || p.type == .URL {
            guard let u = p.urlValue ?? p.stringValue.flatMap({ r.canResolveAssetNamed($0) ? r.resolveAssetNamed($0) : nil }), FileManager.default.fileExists(atPath: u.path) else { continue }
            let s = MDLTextureSampler()
            s.texture = MDLURLTexture(url: u, name: u.lastPathComponent)
            p.textureSamplerValue = s
        }
    }
}
public protocol MDLAssetResolver: NSObjectProtocol { func canResolveAssetNamed(_ n: String) -> Bool; func resolveAssetNamed(_ n: String) -> URL }
open class MDLRelativeAssetResolver: NSObject, MDLAssetResolver {
    open weak var asset: MDLAsset?
    public init(asset: MDLAsset) { self.asset = asset }
    open func resolveAssetNamed(_ n: String) -> URL { n.hasPrefix("/") ? URL(fileURLWithPath: n) : (asset?.url?.deletingLastPathComponent() ?? URL(fileURLWithPath: "/")).appendingPathComponent(n.replacingOccurrences(of: "\\", with: "/")) }
    open func canResolveAssetNamed(_ n: String) -> Bool { FileManager.default.fileExists(atPath: resolveAssetNamed(n).path) }
}
open class MDLPathAssetResolver: NSObject, MDLAssetResolver {
    open var path: String
    public init(path: String) { self.path = path }
    open func resolveAssetNamed(_ n: String) -> URL { URL(fileURLWithPath: path).appendingPathComponent(n) }
    open func canResolveAssetNamed(_ n: String) -> Bool { FileManager.default.fileExists(atPath: resolveAssetNamed(n).path) }
}
open class MDLBundleAssetResolver: NSObject, MDLAssetResolver {
    open var path: String
    public init(bundle: String) { path = bundle }
    open func resolveAssetNamed(_ n: String) -> URL { (Bundle(path: path) ?? .main).url(forResource: n, withExtension: nil) ?? URL(fileURLWithPath: path).appendingPathComponent(n) }
    open func canResolveAssetNamed(_ n: String) -> Bool { (Bundle(path: path) ?? .main).url(forResource: n, withExtension: nil) != nil }
}
