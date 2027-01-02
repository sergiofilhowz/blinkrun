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
    init(_ i: CGImage, _ n: String?) { (image, named) = (i, n) }
    public var width: Int { image.width }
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
    public convenience init(named n: String, in b: Bundle? = nil, options: CreateOptions = CreateOptions(semantic: nil)) async throws { self.init(try Self.find(n, b), n) }
    public convenience init(contentsOf u: URL, withName n: String? = nil, options: CreateOptions = CreateOptions(semantic: nil)) async throws { self.init(try Self.read(u), n) }
    public convenience init(image: CGImage, withName n: String? = nil, options: CreateOptions) async throws { self.init(image, n) }
    public static func load(named n: String, in b: Bundle? = nil) throws -> TextureResource { TextureResource(try find(n, b), n) }
    public static func load(named n: String, in b: Bundle? = nil, options: CreateOptions) throws -> TextureResource { TextureResource(try find(n, b), n) }
    public static func load(contentsOf u: URL, withName n: String? = nil) throws -> TextureResource { TextureResource(try read(u), n) }
    public static func load(contentsOf u: URL, withName n: String? = nil, options: CreateOptions) throws -> TextureResource { TextureResource(try read(u), n) }
    public static func loadAsync(named n: String, in b: Bundle? = nil) -> LoadRequest<TextureResource> { LoadRequest { try load(named: n, in: b) } }
    public static func loadAsync(contentsOf u: URL, withName n: String? = nil) -> LoadRequest<TextureResource> { LoadRequest { try load(contentsOf: u, withName: n) } }
    public static func generate(from i: CGImage, withName n: String? = nil, options: CreateOptions) throws -> TextureResource { TextureResource(i, n) }
    public func replace(withImage i: CGImage, options: CreateOptions) throws { image = i }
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
        public struct Sampler: Equatable, Sendable { var (wrapsX, wrapsY, isSharp) = (true, true, false); public init() {} }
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
    public var textureCoordinateTransform = TextureCoordinateTransform(), secondaryTextureCoordinateTransform = TextureCoordinateTransform(), writesDepth = true, readsDepth = true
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
public struct PortalMaterial: Material { public init() {} }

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
}
