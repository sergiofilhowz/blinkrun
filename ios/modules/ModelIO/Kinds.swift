@_exported import CoreGraphics
@_exported import Foundation
@_exported import simd

// What a corner of a mesh can have, how its numbers lie in memory, and what a surface can be said to be.

public let MDLVertexAttributeAnisotropy = "anisotropy", MDLVertexAttributeBinormal = "binormal", MDLVertexAttributeBitangent = "bitangent", MDLVertexAttributeColor = "color", MDLVertexAttributeEdgeCrease = "edgeCrease"
public let MDLVertexAttributeJointIndices = "jointIndices", MDLVertexAttributeJointWeights = "jointWeights", MDLVertexAttributeNormal = "normal", MDLVertexAttributeOcclusionValue = "occlusionValue", MDLVertexAttributePosition = "position"
public let MDLVertexAttributeShadingBasisU = "shadingBasisU", MDLVertexAttributeShadingBasisV = "shadingBasisV", MDLVertexAttributeSubdivisionStencil = "subdivisionStencil", MDLVertexAttributeTangent = "tangent", MDLVertexAttributeTextureCoordinate = "textureCoordinate"

/// What kind of number in the upper part, how many of them in the lower.
@objc public enum MDLVertexFormat: UInt, Sendable {
    case invalid = 0, packedBit = 0x1000
    case uCharBits = 0x10000, uChar, uChar2, uChar3, uChar4
    case charBits = 0x20000, char, char2, char3, char4
    case uCharNormalizedBits = 0x30000, uCharNormalized, uChar2Normalized, uChar3Normalized, uChar4Normalized
    case charNormalizedBits = 0x40000, charNormalized, char2Normalized, char3Normalized, char4Normalized
    case uShortBits = 0x50000, uShort, uShort2, uShort3, uShort4
    case shortBits = 0x60000, short, short2, short3, short4
    case uShortNormalizedBits = 0x70000, uShortNormalized, uShort2Normalized, uShort3Normalized, uShort4Normalized
    case shortNormalizedBits = 0x80000, shortNormalized, short2Normalized, short3Normalized, short4Normalized
    case uIntBits = 0x90000, uInt, uInt2, uInt3, uInt4
    case intBits = 0xA0000, int, int2, int3, int4
    case halfBits = 0xB0000, half, half2, half3, half4
    case floatBits = 0xC0000, float, float2, float3, float4
    case int1010102Normalized = 0xA1004, uInt1010102Normalized = 0x91004

    var count: Int { Int(rawValue & 0xF) }
    private var isPacked: Bool { rawValue & 0x1000 != 0 }
    /// Bytes of one number
    private var each: Int { switch rawValue >> 16 { case 1...4: 1; case 5...8, 11: 2; default: 4 } }
    var size: Int { isPacked ? 4 : count * each }
    /// Up to four numbers, and where there are fewer, what a corner has without them
    func read(_ p: UnsafeRawPointer) -> SIMD4<Float> {
        var v = SIMD4<Float>(0, 0, 0, 1)
        if isPacked {
            let w = p.loadUnaligned(as: UInt32.self)
            for i in 0..<4 {
                let bits: UInt32 = i == 3 ? 2 : 10, n = w >> UInt32(i * 10) & (1 << bits - 1)
                v[i] = rawValue >> 16 == 9 ? Float(n) / Float(1 << bits - 1) : max(-1, Float(Int32(bitPattern: n << (32 - bits)) >> Int32(32 - bits)) / Float(1 << (bits - 1) - 1))
            }
            return v
        }
        for i in 0..<count {
            let q = p + i * each
            v[i] = switch rawValue >> 16 {
            case 1: Float(q.load(as: UInt8.self))
            case 2: Float(q.load(as: Int8.self))
            case 3: Float(q.load(as: UInt8.self)) / 255
            case 4: max(-1, Float(q.load(as: Int8.self)) / 127)
            case 5: Float(q.loadUnaligned(as: UInt16.self))
            case 6: Float(q.loadUnaligned(as: Int16.self))
            case 7: Float(q.loadUnaligned(as: UInt16.self)) / 65535
            case 8: max(-1, Float(q.loadUnaligned(as: Int16.self)) / 32767)
            case 9: Float(q.loadUnaligned(as: UInt32.self))
            case 10: Float(q.loadUnaligned(as: Int32.self))
            case 11: Float(q.loadUnaligned(as: Float16.self))
            default: q.loadUnaligned(as: Float.self)
            }
        }
        return v
    }
    func write(_ v: SIMD4<Float>, _ p: UnsafeMutableRawPointer) {
        func held(_ x: Float, _ low: Float, _ high: Float) -> Float { x.isNaN ? 0 : min(max(x, low), high) }
        if isPacked {
            var w: UInt32 = 0
            for i in 0..<4 {
                let bits: UInt32 = i == 3 ? 2 : 10, all: UInt32 = 1 << bits - 1
                let n = rawValue >> 16 == 9 ? UInt32((held(v[i], 0, 1) * Float(all)).rounded()) : UInt32(bitPattern: Int32((held(v[i], -1, 1) * Float(all >> 1)).rounded())) & all
                w |= n << UInt32(i * 10)
            }
            p.storeBytes(of: w, as: UInt32.self)
            return
        }
        for i in 0..<count {
            let q = p + i * each, x = v[i]
            switch rawValue >> 16 {
            case 1: q.storeBytes(of: UInt8(held(x, 0, 255)), as: UInt8.self)
            case 2: q.storeBytes(of: Int8(held(x, -128, 127)), as: Int8.self)
            case 3: q.storeBytes(of: UInt8((held(x, 0, 1) * 255).rounded()), as: UInt8.self)
            case 4: q.storeBytes(of: Int8((held(x, -1, 1) * 127).rounded()), as: Int8.self)
            case 5: q.storeBytes(of: UInt16(held(x, 0, 65535)), as: UInt16.self)
            case 6: q.storeBytes(of: Int16(held(x, -32768, 32767)), as: Int16.self)
            case 7: q.storeBytes(of: UInt16((held(x, 0, 1) * 65535).rounded()), as: UInt16.self)
            case 8: q.storeBytes(of: Int16((held(x, -1, 1) * 32767).rounded()), as: Int16.self)
            case 9: q.storeBytes(of: UInt32(held(x, 0, 4294967040)), as: UInt32.self)
            case 10: q.storeBytes(of: Int32(held(x, -2147483648, 2147483520)), as: Int32.self)
            case 11: q.storeBytes(of: Float16(x), as: Float16.self)
            default: q.storeBytes(of: x, as: Float.self)
            }
        }
    }
}
@objc public enum MDLMeshBufferType: UInt, Sendable { case vertex = 1, index = 2, custom = 3 }
@objc public enum MDLIndexBitDepth: UInt, Sendable { case invalid = 0, uInt8 = 8, uInt16 = 16, uInt32 = 32; public static let uint8 = uInt8, uint16 = uInt16, uint32 = uInt32 }
@objc public enum MDLGeometryType: Int, Sendable { case points, lines, triangles, triangleStrips, quads, variableTopology }
@objc public enum MDLMaterialSemantic: UInt, Sendable {
    case baseColor, subsurface, metallic, specular, specularExponent, specularTint, roughness, anisotropic, anisotropicRotation, sheen, sheenTint, clearcoat, clearcoatGloss, emission, bump, opacity
    case interfaceIndexOfRefraction, materialIndexOfRefraction, objectSpaceNormal, tangentSpaceNormal, displacement, displacementScale, ambientOcclusion, ambientOcclusionScale
    case none = 0x8000, userDefined = 0x8001
}
@objc public enum MDLMaterialPropertyType: UInt, Sendable { case none, string, URL, texture, color, float, float2, float3, float4, matrix44, buffer }
@objc public enum MDLMaterialTextureWrapMode: UInt, Sendable { case clamp, `repeat`, mirror }
@objc public enum MDLMaterialTextureFilterMode: UInt, Sendable { case nearest, linear }
@objc public enum MDLMaterialMipMapFilterMode: UInt, Sendable { case nearest, linear }
@objc public enum MDLMaterialFace: UInt, Sendable { case front, back, doubleSided }
@objc public enum MDLTextureChannelEncoding: Int, Sendable { case uint8 = 1, uint16 = 2, uint24 = 3, uint32 = 4, float16 = 0x102, float32 = 0x104, float16SR = 0x302; public static let uInt8 = uint8, uInt16 = uint16, uInt24 = uint24, uInt32 = uint32 }
@objc public enum MDLLightType: UInt, Sendable { case unknown, ambient, directional, spot, point, linear, discArea, rectangularArea, superElliptical, photometric, probe, environment }
@objc public enum MDLCameraProjection: UInt, Sendable { case perspective, orthographic }
@objc public enum MDLAnimatedValueInterpolation: UInt, Sendable { case constant, linear }
@objc public enum MDLTransformOpRotationOrder: UInt, Sendable { case XYZ = 1, XZY, YXZ, YZX, ZXY, ZYX }

public struct MDLAxisAlignedBoundingBox: Sendable {
    public var maxBounds: vector_float3, minBounds: vector_float3
    public init() { (maxBounds, minBounds) = (vector_float3(), vector_float3()) }
    public init(maxBounds: vector_float3, minBounds: vector_float3) { (self.maxBounds, self.minBounds) = (maxBounds, minBounds) }
    /// Around nothing yet
    static let nothing = Self(maxBounds: vector_float3(repeating: -.infinity), minBounds: vector_float3(repeating: .infinity))
    mutating func take(_ p: vector_float3) { (maxBounds, minBounds) = (simd_max(maxBounds, p), simd_min(minBounds, p)) }
    mutating func take(_ b: Self, _ m: matrix_float4x4) {
        guard b.maxBounds.x >= b.minBounds.x else { return }
        for i in 0..<8 { let p = m * SIMD4<Float>(i & 1 == 0 ? b.minBounds.x : b.maxBounds.x, i & 2 == 0 ? b.minBounds.y : b.maxBounds.y, i & 4 == 0 ? b.minBounds.z : b.maxBounds.z, 1); take(SIMD3(p.x, p.y, p.z)) }
    }
    var orZero: Self { maxBounds.x >= minBounds.x ? self : Self() }
}
public protocol MDLNamed: NSObjectProtocol { var name: String { get set } }
public protocol MDLComponent: NSObjectProtocol {}
