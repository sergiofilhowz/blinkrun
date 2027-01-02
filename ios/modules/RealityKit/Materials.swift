import Metal
import UIKit

// What a surface is made of.

public protocol Resource: Sendable {}
enum ResourceError: LocalizedError, CustomStringConvertible {
    case missing(String), broken(String)
    var errorDescription: String? { description }
    var description: String { switch self { case .missing(let n): "Failed to find resource with name \"\(n)\" in bundle"; case .broken(let n): "Failed to load \"\(n)\"" } }
}

public protocol Material: Sendable { var name: String? { get set } }
extension Material { public var name: String? { get { nil } set {} }; public var __parameterNames: [String] { [] } }

@MainActor @preconcurrency public final class TextureResource: Resource, Identifiable, Equatable {
    public enum Semantic: Hashable, Sendable { case raw, scalar, color, hdrColor, normal }
    public struct Compression: Hashable, Sendable { private let n: Int; public static let none = Self(n: 0), `default` = Self(n: 1); public static func astc(blockSize: ASTCBlockSize, quality: ASTCQuality) -> Self { Self(n: 2) }; public enum ASTCBlockSize: Sendable { case block4x4, block5x5, block6x6, block8x8, block10x10, block12x12 }; public enum ASTCQuality: Sendable { case fast, medium, high, exhaustive } }
    public enum MipmapsMode: Hashable, Sendable { case none, allocateOnly, allocateAndGenerateAll }
    public struct CreateOptions: Sendable {
        public var semantic: Semantic?, compression: Compression, mipmapsMode: MipmapsMode
        public init(semantic: Semantic?, mipmapsMode: MipmapsMode = .allocateAndGenerateAll) { self.init(semantic: semantic, compression: .default, mipmapsMode: mipmapsMode) }
        public init(semantic: Semantic?, compression: Compression, mipmapsMode: MipmapsMode = .allocateAndGenerateAll) { (self.semantic, self.compression, self.mipmapsMode) = (semantic, compression, mipmapsMode) }
    }
    private(set) var image: CGImage
    let named: String?
    private let asked: Semantic?
    init(_ i: CGImage, _ n: String?, _ s: Semantic? = nil) { (image, named, asked) = (i, n, s) }
    public var width: Int { image.width }
    public var pixelFormat: MTLPixelFormat { image.colorSpace?.model == .monochrome ? .r8Unorm : isColor ? .rgba8Unorm_srgb : .rgba8Unorm }
    /// Whether its numbers are light to be seen, and no data
    var isColor: Bool { asked == .color || asked == nil || asked == .hdrColor }
    public var height: Int { image.height }
    public var depth: Int { 1 }
    public var arrayLength: Int { 1 }
    public var mipmapLevelCount: Int { var n = 1, s = max(width, height); while s > 1 { s /= 2; n += 1 }; return n }
    public nonisolated static func == (a: TextureResource, b: TextureResource) -> Bool { a === b }

    private static func find(_ n: String, _ b: Bundle?) throws -> CGImage {
        let b = b ?? .main
        if let i = UIImage(named: n, in: b, compatibleWith: nil)?.cgImage { return i }
        if let u = b.url(forResource: n, withExtension: nil), let i = UIImage(contentsOfFile: u.path)?.cgImage { return i }
        throw ResourceError.missing(n)
    }
    private static func read(_ u: URL) throws -> CGImage { guard let i = UIImage(data: try Data(contentsOf: u))?.cgImage else { throw ResourceError.broken(u.lastPathComponent) }; return i }
    public convenience init(named n: String, in b: Bundle? = nil, options: CreateOptions = CreateOptions(semantic: nil)) async throws { self.init(try Self.find(n, b), n, options.semantic) }
    public convenience init(contentsOf u: URL, withName n: String? = nil, options: CreateOptions = CreateOptions(semantic: nil)) async throws { self.init(try Self.read(u), n, options.semantic) }
    public convenience init(image: CGImage, withName n: String? = nil, options: CreateOptions) async throws { self.init(image, n, options.semantic) }
    public static func load(named n: String, in b: Bundle? = nil) throws -> TextureResource { TextureResource(try find(n, b), n) }
    public static func load(named n: String, in b: Bundle? = nil, options: CreateOptions) throws -> TextureResource { TextureResource(try find(n, b), n, options.semantic) }
    public static func load(contentsOf u: URL, withName n: String? = nil) throws -> TextureResource { TextureResource(try read(u), n) }
    public static func load(contentsOf u: URL, withName n: String? = nil, options: CreateOptions) throws -> TextureResource { TextureResource(try read(u), n, options.semantic) }
    public static func loadAsync(named n: String, in b: Bundle? = nil) -> LoadRequest<TextureResource> { LoadRequest { try load(named: n, in: b) } }
    public static func loadAsync(contentsOf u: URL, withName n: String? = nil) -> LoadRequest<TextureResource> { LoadRequest { try load(contentsOf: u, withName: n) } }
    public static func generate(from i: CGImage, withName n: String? = nil, options: CreateOptions) throws -> TextureResource { TextureResource(i, n, options.semantic) }
    public func replace(withImage i: CGImage, options: CreateOptions) throws { image = i }
    /// Its px as they are, without those of its smaller copies
    public func copy(to t: any MTLTexture) throws {
        let n = pixelFormat == .r8Unorm ? 1 : 4, (w, h) = (width, height)
        guard t.pixelFormat == pixelFormat, t.width == w, t.height == h else { unready("a picture of RealityKit's put into a texture of another kind or size") }
        var px = [UInt8](repeating: 0, count: n * w * h)
        px.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: n * w, space: image.colorSpace ?? (n == 1 ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB()), bitmapInfo: n == 1 ? 0 : CGImageAlphaInfo.premultipliedLast.rawValue)?.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h)) }
        t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: px, bytesPerRow: n * w)
    }
    public func replace(with i: CGImage, options: CreateOptions) async throws { image = i }
}
/// What comes later, for who waits with Combine.
@MainActor @preconcurrency public final class LoadRequest<Output>: @preconcurrency Publisher {
    public typealias Failure = any Error
    private let future: Future<Output, any Error>
    public private(set) var result: Result<Output, any Error>?
    init(_ make: @escaping @MainActor () throws -> Output) {
        var tell: ((Result<Output, any Error>) -> Void)?
        future = Future { tell = $0 }
        Task { @MainActor in let r = Result { try make() }; result = r; tell?(r) }
    }
    public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == any Error { future.receive(subscriber: subscriber) }
}

// MARK: What may change about it

public enum MaterialColorParameter: Equatable, @unchecked Sendable { case color(UIColor), texture(TextureResource) }
public enum MaterialScalarParameter: Equatable, ExpressibleByFloatLiteral, @unchecked Sendable { case float(Float), texture(TextureResource); public init(floatLiteral v: Float) { self = .float(v) } }
public enum MaterialParameterTypes {
    public struct Texture: Equatable, @unchecked Sendable {
        /// How its px are read, as Metal says it
        public struct Sampler: Equatable, Sendable {
            private var (s, t, r) = (MTLSamplerAddressMode.repeat, MTLSamplerAddressMode.repeat, MTLSamplerAddressMode.repeat), (least, most, mips) = (MTLSamplerMinMagFilter.linear, MTLSamplerMinMagFilter.linear, MTLSamplerMipFilter.linear)
            private var steep = 1, border = MTLSamplerBorderColor.transparentBlack, (low, high) = (Float(0), Float.infinity)
            public init() {}
            public init(_ d: MTLSamplerDescriptor) { take(d) }
            private mutating func take(_ d: MTLSamplerDescriptor) { (s, t, r, least, most, mips, steep, border, low, high) = (d.sAddressMode, d.tAddressMode, d.rAddressMode, d.minFilter, d.magFilter, d.mipFilter, d.maxAnisotropy, d.borderColor, d.lodMinClamp, d.lodMaxClamp) }
            private var said: MTLSamplerDescriptor { let d = MTLSamplerDescriptor(); (d.sAddressMode, d.tAddressMode, d.rAddressMode, d.minFilter, d.magFilter, d.mipFilter, d.maxAnisotropy, d.borderColor, d.lodMinClamp, d.lodMaxClamp) = (s, t, r, least, most, mips, steep, border, low, high); return d }
            public func access<R>(_ f: (MTLSamplerDescriptor) throws -> R) rethrows -> R { try f(said) }
            public mutating func modify<R>(_ f: (MTLSamplerDescriptor) throws -> R) rethrows -> R { let d = said; defer { take(d) }; return try f(d) }
        }
        public var resource: TextureResource, sampler = Sampler()
        public init(_ r: TextureResource) { resource = r }
        public init(_ r: TextureResource, sampler s: Sampler) { (resource, sampler) = (r, s) }
    }
    public struct TextureCoordinateTransform: Equatable, Sendable { public var offset: SIMD2<Float>, scale: SIMD2<Float>, rotation: Float; public init(offset: SIMD2<Float> = SIMD2(), scale: SIMD2<Float> = SIMD2(1, 1), rotation: Float = 0) { (self.offset, self.scale, self.rotation) = (offset, scale, rotation) } }
    public enum FaceCulling: Hashable, Sendable { case none, front, back }
    public enum TriangleFillMode: Hashable, Sendable { case fill, lines }
    public enum BlendMode: Hashable, Sendable { case alpha, add }
}
public typealias MaterialParameters = MaterialParameterTypes

/// A number for all of it, or one for each place
public protocol _Number: Equatable, Sendable { var scale: Float { get }; var texture: MaterialParameterTypes.Texture? { get } }
/// A colour for all of it, and a picture that is dyed by it
public struct _Dye: Equatable, @unchecked Sendable {
    public var tint: UIColor, texture: MaterialParameterTypes.Texture?
    public init(tint: UIColor = .white, texture: MaterialParameterTypes.Texture? = nil) { (self.tint, self.texture) = (tint, texture) }
}
public struct _Share: _Number, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    public var scale: Float, texture: MaterialParameterTypes.Texture?
    public init(floatLiteral v: Float) { scale = v }
    public init(integerLiteral v: Int) { scale = Float(v) }
    public init(scale: Float = 1, texture: MaterialParameterTypes.Texture? = nil) { (self.scale, self.texture) = (scale, texture) }
    public init(texture: MaterialParameterTypes.Texture?) { (scale, self.texture) = (1, texture) }
}
public struct _Relief: Equatable, Sendable { public var texture: MaterialParameterTypes.Texture?; public init(texture: MaterialParameterTypes.Texture? = nil) { self.texture = texture } }

public struct PhysicallyBasedMaterial: Material {
    public typealias Color = UIColor
    public typealias Texture = MaterialParameterTypes.Texture
    public typealias TextureCoordinateTransform = MaterialParameterTypes.TextureCoordinateTransform
    public typealias FaceCulling = MaterialParameterTypes.FaceCulling
    public typealias TriangleFillMode = MaterialParameterTypes.TriangleFillMode
    public typealias BlendMode = MaterialParameterTypes.BlendMode
    public typealias BaseColor = _Dye
    public typealias Roughness = _Share
    public typealias Metallic = _Share
    public typealias Specular = _Share
    public typealias Normal = _Relief
    public typealias AmbientOcclusion = _Relief
    public typealias Clearcoat = _Share
    public typealias ClearcoatRoughness = _Share
    public typealias ClearcoatNormal = _Relief
    public typealias AnisotropyLevel = _Share
    public typealias AnisotropyAngle = _Share
    public typealias Opacity = _Share
    public struct EmissiveColor: Equatable, @unchecked Sendable { public var color: UIColor, texture: Texture?; public init(color: UIColor = .black, texture: Texture? = nil) { (self.color, self.texture) = (color, texture) } }
    public struct SheenColor: Equatable, @unchecked Sendable { public var tint: UIColor, texture: Texture?; public init(tint: UIColor = .white, texture: Texture? = nil) { (self.tint, self.texture) = (tint, texture) } }
    public enum Blending: Equatable, Sendable { case opaque, transparent(opacity: Opacity) }
    public struct Program: Sendable {
        public struct Descriptor: Hashable, Sendable { public var blendMode = BlendMode.alpha, applyPostProcessToneMap = true; public init() {} }
        public let descriptor: Descriptor
        public init(descriptor: Descriptor) async { self.descriptor = descriptor }
    }
    public var name: String?
    public var baseColor = BaseColor(), roughness = Roughness(scale: 1), metallic = Metallic(scale: 0), specular = Specular(scale: 0.5), normal = Normal(), emissiveColor = EmissiveColor(), emissiveIntensity: Float = 1
    public var ambientOcclusion = AmbientOcclusion(), clearcoat = Clearcoat(scale: 0), clearcoatRoughness = ClearcoatRoughness(scale: 0), clearcoatNormal = ClearcoatNormal()
    public var sheen: SheenColor? { didSet { if sheen != nil { unready("sheen of a material of RealityKit's") } } }
    public var anisotropyLevel = AnisotropyLevel(scale: 0) { didSet { if anisotropyLevel.scale != 0 { unready("anisotropy of a material of RealityKit's") } } }
    public var anisotropyAngle = AnisotropyAngle(scale: 0), blending = Blending.opaque, opacityThreshold: Float?, faceCulling = FaceCulling.back, triangleFillMode = TriangleFillMode.fill
    public var textureCoordinateTransform = TextureCoordinateTransform(), writesDepth = true, readsDepth = true
    public var secondaryTextureCoordinateTransform = TextureCoordinateTransform() { didSet { if secondaryTextureCoordinateTransform != TextureCoordinateTransform() { unready("a second set of places in a picture for a material of RealityKit's") } } }
    public init() {}
    public init(program: Program) {}
}
public struct SimpleMaterial: Material {
    public typealias Color = UIColor
    public typealias Texture = MaterialParameterTypes.Texture
    public typealias BaseColor = _Dye
    public typealias FaceCulling = MaterialParameterTypes.FaceCulling
    public typealias TriangleFillMode = MaterialParameterTypes.TriangleFillMode
    public var name: String?
    public var color: BaseColor, roughness: MaterialScalarParameter, metallic: MaterialScalarParameter, faceCulling = FaceCulling.back, triangleFillMode = TriangleFillMode.fill, writesDepth = true, readsDepth = true
    public init() { self.init(color: .white, isMetallic: false) }
    public init(color: UIColor, isMetallic: Bool) { self.init(color: color, roughness: 0.2, isMetallic: isMetallic) }
    public init(color: UIColor, roughness: MaterialScalarParameter, isMetallic: Bool) { (self.color, self.roughness, metallic) = (BaseColor(tint: color), roughness, .float(isMetallic ? 1 : 0)) }
    public var baseColor: MaterialColorParameter { get { color.texture.map { .texture($0.resource) } ?? .color(color.tint) } set { switch newValue { case .color(let c): color = BaseColor(tint: c); case .texture(let t): color = BaseColor(tint: color.tint, texture: Texture(t)) } } }
    public var tintColor: UIColor { get { color.tint } set { color.tint = newValue } }
}
public struct UnlitMaterial: Material {
    public typealias Color = UIColor
    public typealias Texture = MaterialParameterTypes.Texture
    public typealias BaseColor = _Dye
    public typealias Opacity = _Share
    public typealias Blending = PhysicallyBasedMaterial.Blending
    public typealias FaceCulling = MaterialParameterTypes.FaceCulling
    public typealias TriangleFillMode = MaterialParameterTypes.TriangleFillMode
    public typealias TextureCoordinateTransform = MaterialParameterTypes.TextureCoordinateTransform
    public typealias Program = PhysicallyBasedMaterial.Program
    public var name: String?
    public var color: BaseColor, blending = Blending.opaque, opacityThreshold: Float?, faceCulling = FaceCulling.back, triangleFillMode = TriangleFillMode.fill, textureCoordinateTransform = TextureCoordinateTransform(), writesDepth = true, readsDepth = true
    var isMapped = true
    public init() { self.init(color: .white) }
    public init(program: Program) { self.init(); isMapped = program.descriptor.applyPostProcessToneMap }
    public init(applyPostProcessToneMap: Bool) { self.init(); isMapped = applyPostProcessToneMap }
    public init(color: UIColor) { self.color = BaseColor(tint: color) }
    public init(color: UIColor, applyPostProcessToneMap: Bool) { self.init(color: color); isMapped = applyPostProcessToneMap }
    public init(texture: TextureResource) { color = BaseColor(texture: Texture(texture)) }
    public init(texture: TextureResource, applyPostProcessToneMap: Bool) { self.init(texture: texture); isMapped = applyPostProcessToneMap }
    public var baseColor: MaterialColorParameter { get { color.texture.map { .texture($0.resource) } ?? .color(color.tint) } set { switch newValue { case .color(let c): color = BaseColor(tint: c); case .texture(let t): color = BaseColor(tint: color.tint, texture: Texture(t)) } } }
    public var tintColor: UIColor { get { color.tint } set { color.tint = newValue } }
}
/// Hides what is behind it and isn't seen itself.
public struct OcclusionMaterial: Material { public var name: String?, readsDepth = true, writesDepth = true, receivesDynamicLighting: Bool; public init() { receivesDynamicLighting = false }; public init(receivesDynamicLighting: Bool) { self.receivesDynamicLighting = receivesDynamicLighting } }
public struct PortalMaterial: Material { public var faceCulling = MaterialParameterTypes.FaceCulling.back, triangleFillMode = MaterialParameterTypes.TriangleFillMode.fill; public init() {} }
/// A film on a surface; what plays it comes with AVFoundation.
public struct VideoMaterial: Material, Showing {
    public var faceCulling = MaterialParameterTypes.FaceCulling.back, triangleFillMode = MaterialParameterTypes.TriangleFillMode.fill, readsDepth = true, writesDepth = true
    /// Who plays it, and how: what AVFoundation has
    @_spi(Modules) nonisolated(unsafe) public var source: AnyObject?, ways: AnyObject?
    @_spi(Modules) public init(source: AnyObject) { self.source = source }
    /// A film's picture isn't made here, which the overlay says.
    @_spi(Modules) public var shown: Any { UIColor.black }
}

/// Shaders that an app wrote itself
public struct CustomMaterial: Material {
    public enum LightingModel: Hashable, Sendable { case lit, clearcoat, unlit }
    public struct SurfaceShader: Sendable { public var name: String; public init(named n: String, in library: Any) { name = n } }
    public struct GeometryModifier: Sendable { public var name: String; public init(named n: String, in library: Any) { name = n } }
    public init(surfaceShader: SurfaceShader, geometryModifier: GeometryModifier? = nil, lightingModel: LightingModel) throws { unready("a shader of its own in RealityKit (CustomMaterial)") }
    public init(from m: any Material, surfaceShader: SurfaceShader, geometryModifier: GeometryModifier? = nil) throws { unready("a shader of its own in RealityKit (CustomMaterial)") }
    public init(from m: any Material, geometryModifier: GeometryModifier) throws { unready("a shader of its own in RealityKit (CustomMaterial)") }
}
public struct ShaderGraphMaterial: Material {
    public init(named n: String, from file: String, in b: Bundle? = nil) async throws { unready("a material out of Reality Composer Pro (ShaderGraphMaterial)") }
    public init(named n: String, from data: Data) async throws { unready("a material out of Reality Composer Pro (ShaderGraphMaterial)") }
    private var values: [String: MaterialParameters.Value] = [:]
    public var parameterNames: [String] { values.keys.sorted() }
    public var faceCulling = MaterialParameterTypes.FaceCulling.back, triangleFillMode = MaterialParameterTypes.TriangleFillMode.fill, readsDepth = true, writesDepth = true
    public mutating func setParameter(name n: String, value v: MaterialParameters.Value) throws { values[n] = v }
    public func getParameter(name n: String) -> MaterialParameters.Value? { values[n] }
}
extension MaterialParameterTypes {
    /// What a graph of shaders is given from outside
    public enum Value: @unchecked Sendable {
        case textureResource(TextureResource), texture(Texture), color(CGColor), bool(Bool), int(Int32), float(Float), simd2Float(SIMD2<Float>), simd3Float(SIMD3<Float>), simd4Float(SIMD4<Float>)
        case float2x2(simd_float2x2), float3x3(simd_float3x3), float4x4(simd_float4x4)
    }
}
