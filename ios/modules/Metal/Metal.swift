@_exported import Foundation

// The names of Metal, for apps that draw by it where they can. There is no such machine here: `MTLCreateSystemDefaultDevice()` has
// none to give, as on a Mac without a graphics card, and an app does what it does then. So nothing here is ever made but what an app
// fills in itself, the descriptors.

/// None: an app that draws by Metal draws in its other way, or says that it can't.
public func MTLCreateSystemDefaultDevice() -> (any MTLDevice)? { nil }

// MARK: What a device makes

public protocol MTLDevice: NSObjectProtocol, Sendable {
    var name: String { get }
    var hasUnifiedMemory: Bool { get }
    var maxBufferLength: Int { get }
    var recommendedMaxWorkingSetSize: UInt64 { get }
    func supportsFamily(_ f: MTLGPUFamily) -> Bool
    func supportsTextureSampleCount(_ n: Int) -> Bool
    func makeCommandQueue() -> (any MTLCommandQueue)?
    func makeBuffer(length: Int, options: MTLResourceOptions) -> (any MTLBuffer)?
    func makeBuffer(bytes: UnsafeRawPointer, length: Int, options: MTLResourceOptions) -> (any MTLBuffer)?
    func makeTexture(descriptor: MTLTextureDescriptor) -> (any MTLTexture)?
    func makeSamplerState(descriptor: MTLSamplerDescriptor) -> (any MTLSamplerState)?
    func makeDefaultLibrary() -> (any MTLLibrary)?
    func makeDefaultLibrary(bundle: Bundle) throws -> any MTLLibrary
    func makeLibrary(URL: URL) throws -> any MTLLibrary
    func makeLibrary(source: String, options: MTLCompileOptions?) throws -> any MTLLibrary
    func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor) throws -> any MTLRenderPipelineState
    func makeComputePipelineState(function: any MTLFunction) throws -> any MTLComputePipelineState
}
extension MTLDevice {
    public func makeBuffer(length: Int) -> (any MTLBuffer)? { makeBuffer(length: length, options: []) }
    public func makeBuffer(bytes: UnsafeRawPointer, length: Int) -> (any MTLBuffer)? { makeBuffer(bytes: bytes, length: length, options: []) }
}
public protocol MTLResource: NSObjectProtocol, Sendable {
    var label: String? { get set }
    var device: any MTLDevice { get }
    var storageMode: MTLStorageMode { get }
}
public protocol MTLBuffer: MTLResource {
    var length: Int { get }
    func contents() -> UnsafeMutableRawPointer
}
public protocol MTLTexture: MTLResource {
    var textureType: MTLTextureType { get }
    var pixelFormat: MTLPixelFormat { get }
    var width: Int { get }
    var height: Int { get }
    var depth: Int { get }
    var mipmapLevelCount: Int { get }
    var usage: MTLTextureUsage { get }
    func replace(region: MTLRegion, mipmapLevel: Int, withBytes: UnsafeRawPointer, bytesPerRow: Int)
    func getBytes(_ to: UnsafeMutableRawPointer, bytesPerRow: Int, from: MTLRegion, mipmapLevel: Int)
}
public protocol MTLSamplerState: NSObjectProtocol, Sendable { var label: String? { get } }
public protocol MTLLibrary: NSObjectProtocol, Sendable {
    var functionNames: [String] { get }
    func makeFunction(name: String) -> (any MTLFunction)?
}
public protocol MTLFunction: NSObjectProtocol, Sendable { var name: String { get } }
public protocol MTLRenderPipelineState: NSObjectProtocol, Sendable { var label: String? { get } }
public protocol MTLComputePipelineState: NSObjectProtocol, Sendable {
    var maxTotalThreadsPerThreadgroup: Int { get }
    var threadExecutionWidth: Int { get }
}
public protocol MTLDrawable: NSObjectProtocol {
    var presentedTime: CFTimeInterval { get }
    func present()
    func addPresentedHandler(_ f: @escaping @Sendable (any MTLDrawable) -> Void)
}

// MARK: What is asked of it

public protocol MTLCommandQueue: NSObjectProtocol, Sendable {
    var label: String? { get set }
    func makeCommandBuffer() -> (any MTLCommandBuffer)?
}
public protocol MTLCommandBuffer: NSObjectProtocol {
    var label: String? { get set }
    var status: MTLCommandBufferStatus { get }
    var error: (any Error)? { get }
    func makeRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> (any MTLRenderCommandEncoder)?
    func addScheduledHandler(_ f: @escaping @Sendable (any MTLCommandBuffer) -> Void)
    func addCompletedHandler(_ f: @escaping @Sendable (any MTLCommandBuffer) -> Void)
    func present(_ d: any MTLDrawable)
    func enqueue()
    func commit()
    func waitUntilScheduled()
    func waitUntilCompleted()
}
public protocol MTLCommandEncoder: NSObjectProtocol {
    var label: String? { get set }
    func endEncoding()
}
public protocol MTLRenderCommandEncoder: MTLCommandEncoder {
    func setRenderPipelineState(_ s: any MTLRenderPipelineState)
    func setVertexBuffer(_ b: (any MTLBuffer)?, offset: Int, index: Int)
    func setVertexBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int)
    func setVertexTexture(_ t: (any MTLTexture)?, index: Int)
    func setFragmentBuffer(_ b: (any MTLBuffer)?, offset: Int, index: Int)
    func setFragmentBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int)
    func setFragmentTexture(_ t: (any MTLTexture)?, index: Int)
    func setFragmentSamplerState(_ s: (any MTLSamplerState)?, index: Int)
    func setViewport(_ v: MTLViewport)
    func setScissorRect(_ r: MTLScissorRect)
    func drawPrimitives(type: MTLPrimitiveType, vertexStart: Int, vertexCount: Int)
    func drawPrimitives(type: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int)
    func drawIndexedPrimitives(type: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int)
}

// MARK: What an app fills in

public class MTLTextureDescriptor: NSObject {
    public var textureType = MTLTextureType.type2D, pixelFormat = MTLPixelFormat.rgba8Unorm, width = 1, height = 1, depth = 1
    public var mipmapLevelCount = 1, sampleCount = 1, arrayLength = 1
    public var usage: MTLTextureUsage = .shaderRead, storageMode = MTLStorageMode.shared, cpuCacheMode = MTLCPUCacheMode.defaultCache
    public class func texture2DDescriptor(pixelFormat: MTLPixelFormat, width: Int, height: Int, mipmapped: Bool) -> MTLTextureDescriptor {
        let d = MTLTextureDescriptor()
        (d.pixelFormat, d.width, d.height) = (pixelFormat, width, height)
        if mipmapped { d.mipmapLevelCount = max(width, height, 1).bitWidth - max(width, height, 1).leadingZeroBitCount }
        return d
    }
}
public class MTLSamplerDescriptor: NSObject {
    public var label: String?
    public var minFilter = MTLSamplerMinMagFilter.nearest, magFilter = MTLSamplerMinMagFilter.nearest, mipFilter = MTLSamplerMipFilter.notMipmapped
    public var sAddressMode = MTLSamplerAddressMode.clampToEdge, tAddressMode = MTLSamplerAddressMode.clampToEdge, rAddressMode = MTLSamplerAddressMode.clampToEdge
    public var maxAnisotropy = 1, normalizedCoordinates = true, lodMinClamp: Float = 0, lodMaxClamp: Float = .greatestFiniteMagnitude, borderColor = MTLSamplerBorderColor.transparentBlack
}
@_foreign public enum MTLSamplerBorderColor: UInt, Sendable { case transparentBlack, opaqueBlack, opaqueWhite }
public class MTLCompileOptions: NSObject { public var fastMathEnabled = true, preprocessorMacros: [String: NSObject]? }
public class MTLRenderPipelineColorAttachmentDescriptor: NSObject {
    public var pixelFormat = MTLPixelFormat.invalid, isBlendingEnabled = false, writeMask: MTLColorWriteMask = .all
    public var rgbBlendOperation = MTLBlendOperation.add, alphaBlendOperation = MTLBlendOperation.add
    public var sourceRGBBlendFactor = MTLBlendFactor.one, destinationRGBBlendFactor = MTLBlendFactor.zero
    public var sourceAlphaBlendFactor = MTLBlendFactor.one, destinationAlphaBlendFactor = MTLBlendFactor.zero
}
public class MTLRenderPipelineColorAttachmentDescriptorArray: NSObject {
    private var all: [MTLRenderPipelineColorAttachmentDescriptor] = []
    public subscript(i: Int) -> MTLRenderPipelineColorAttachmentDescriptor! {
        get { while all.count <= i { all.append(MTLRenderPipelineColorAttachmentDescriptor()) }; return all[i] }
        set { _ = self[i]; all[i] = newValue ?? MTLRenderPipelineColorAttachmentDescriptor() }
    }
}
public class MTLRenderPipelineDescriptor: NSObject {
    public var label: String?, vertexFunction: (any MTLFunction)?, fragmentFunction: (any MTLFunction)?
    public let colorAttachments = MTLRenderPipelineColorAttachmentDescriptorArray()
    public var rasterSampleCount = 1, depthAttachmentPixelFormat = MTLPixelFormat.invalid, stencilAttachmentPixelFormat = MTLPixelFormat.invalid
}
public class MTLRenderPassColorAttachmentDescriptor: MTLRenderPassAttachmentDescriptor { public var clearColor = MTLClearColor() }
public class MTLRenderPassColorAttachmentDescriptorArray: NSObject {
    private var all: [MTLRenderPassColorAttachmentDescriptor] = []
    public subscript(i: Int) -> MTLRenderPassColorAttachmentDescriptor! {
        get { while all.count <= i { all.append(MTLRenderPassColorAttachmentDescriptor()) }; return all[i] }
        set { _ = self[i]; all[i] = newValue ?? MTLRenderPassColorAttachmentDescriptor() }
    }
}
public class MTLRenderPassAttachmentDescriptor: NSObject {
    public var texture: (any MTLTexture)?, level = 0, slice = 0, depthPlane = 0, resolveTexture: (any MTLTexture)?, loadAction = MTLLoadAction.dontCare, storeAction = MTLStoreAction.store
}
public class MTLRenderPassDepthAttachmentDescriptor: MTLRenderPassAttachmentDescriptor { public var clearDepth = 1.0 }
public class MTLRenderPassStencilAttachmentDescriptor: MTLRenderPassAttachmentDescriptor { public var clearStencil: UInt32 = 0 }
public class MTLRenderPassDescriptor: NSObject {
    public let colorAttachments = MTLRenderPassColorAttachmentDescriptorArray()
    public var depthAttachment: MTLRenderPassDepthAttachmentDescriptor! = MTLRenderPassDepthAttachmentDescriptor(), stencilAttachment: MTLRenderPassStencilAttachmentDescriptor! = MTLRenderPassStencilAttachmentDescriptor()
    public var renderTargetWidth = 0, renderTargetHeight = 0
}

// MARK: Places

@_foreign public struct MTLOrigin: Sendable { public var x = 0, y = 0, z = 0; public init() {}; public init(x: Int, y: Int, z: Int) { (self.x, self.y, self.z) = (x, y, z) } }
@_foreign public struct MTLSize: Sendable { public var width = 0, height = 0, depth = 0; public init() {}; public init(width: Int, height: Int, depth: Int) { (self.width, self.height, self.depth) = (width, height, depth) } }
@_foreign public struct MTLRegion: Sendable { public var origin = MTLOrigin(), size = MTLSize(); public init() {}; public init(origin: MTLOrigin, size: MTLSize) { (self.origin, self.size) = (origin, size) } }
public func MTLOriginMake(_ x: Int, _ y: Int, _ z: Int) -> MTLOrigin { MTLOrigin(x: x, y: y, z: z) }
public func MTLSizeMake(_ w: Int, _ h: Int, _ d: Int) -> MTLSize { MTLSize(width: w, height: h, depth: d) }
public func MTLRegionMake2D(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> MTLRegion { MTLRegion(origin: MTLOrigin(x: x, y: y, z: 0), size: MTLSize(width: w, height: h, depth: 1)) }
@_foreign public struct MTLClearColor: Sendable { public var red = 0.0, green = 0.0, blue = 0.0, alpha = 1.0; public init() {}; public init(red: Double, green: Double, blue: Double, alpha: Double) { (self.red, self.green, self.blue, self.alpha) = (red, green, blue, alpha) } }
public func MTLClearColorMake(_ r: Double, _ g: Double, _ b: Double, _ a: Double) -> MTLClearColor { MTLClearColor(red: r, green: g, blue: b, alpha: a) }
@_foreign public struct MTLViewport: Sendable {
    public var originX = 0.0, originY = 0.0, width = 0.0, height = 0.0, znear = 0.0, zfar = 0.0
    public init() {}
    public init(originX: Double, originY: Double, width: Double, height: Double, znear: Double, zfar: Double) { (self.originX, self.originY, self.width, self.height, self.znear, self.zfar) = (originX, originY, width, height, znear, zfar) }
}
@_foreign public struct MTLScissorRect: Sendable { public var x = 0, y = 0, width = 0, height = 0; public init() {}; public init(x: Int, y: Int, width: Int, height: Int) { (self.x, self.y, self.width, self.height) = (x, y, width, height) } }

// MARK: Kinds

@_foreign public enum MTLVertexFormat: UInt, Sendable {
    case invalid = 0, uchar2, uchar3, uchar4, char2, char3, char4, uchar2Normalized, uchar3Normalized, uchar4Normalized, char2Normalized, char3Normalized, char4Normalized
    case ushort2, ushort3, ushort4, short2, short3, short4, ushort2Normalized, ushort3Normalized, ushort4Normalized, short2Normalized, short3Normalized, short4Normalized, half2, half3, half4
    case float, float2, float3, float4, int, int2, int3, int4, uint, uint2, uint3, uint4, int1010102Normalized, uint1010102Normalized, uchar4Normalized_bgra, uchar = 45, char, ucharNormalized, charNormalized, ushort, short, ushortNormalized, shortNormalized, half
}
@_foreign public enum MTLPixelFormat: UInt, Sendable {
    case invalid = 0, a8Unorm = 1, r8Unorm = 10, r8Unorm_srgb = 11, r8Uint = 13, r16Unorm = 20, r16Uint = 23, r16Float = 25, rg8Unorm = 30, r32Uint = 53, r32Float = 55, rg16Float = 65
    case rgba8Unorm = 70, rgba8Unorm_srgb = 71, rgba8Uint = 73, bgra8Unorm = 80, bgra8Unorm_srgb = 81, rgb10a2Unorm = 90, rg11b10Float = 92, bgr10a2Unorm = 94
    case rg32Float = 105, rgba16Unorm = 110, rgba16Float = 115, rgba32Float = 125, depth16Unorm = 250, depth32Float = 252, stencil8 = 253, depth32Float_stencil8 = 260, bgra10_xr = 552, bgr10_xr = 554
}
@_foreign public enum MTLGPUFamily: Int, Sendable {
    case apple1 = 1001, apple2, apple3, apple4, apple5, apple6, apple7, apple8, apple9, apple10
    case mac2 = 2002
    case common1 = 3001, common2, common3
    case metal3 = 5001, metal4
}
@_foreign public enum MTLCommandBufferStatus: UInt, Sendable { case notEnqueued, enqueued, committed, scheduled, completed, error }
@_foreign public enum MTLStorageMode: UInt, Sendable { case shared, managed, `private`, memoryless }
@_foreign public enum MTLCPUCacheMode: UInt, Sendable { case defaultCache, writeCombined }
@_foreign public enum MTLTextureType: UInt, Sendable { case type1D, type1DArray, type2D, type2DArray, type2DMultisample, typeCube, typeCubeArray, type3D }
@_foreign public enum MTLPrimitiveType: UInt, Sendable { case point, line, lineStrip, triangle, triangleStrip }
@_foreign public enum MTLIndexType: UInt, Sendable { case uint16, uint32 }
@_foreign public enum MTLLoadAction: UInt, Sendable { case dontCare, load, clear }
@_foreign public enum MTLStoreAction: UInt, Sendable { case dontCare, store, multisampleResolve, storeAndMultisampleResolve, unknown, customSampleDepthStore }
@_foreign public enum MTLBlendOperation: UInt, Sendable { case add, subtract, reverseSubtract, min, max }
@_foreign public enum MTLBlendFactor: UInt, Sendable {
    case zero, one, sourceColor, oneMinusSourceColor, sourceAlpha, oneMinusSourceAlpha, destinationColor, oneMinusDestinationColor, destinationAlpha, oneMinusDestinationAlpha
    case sourceAlphaSaturated, blendColor, oneMinusBlendColor, blendAlpha, oneMinusBlendAlpha, source1Color, oneMinusSource1Color, source1Alpha, oneMinusSource1Alpha
}
@_foreign public enum MTLSamplerMinMagFilter: UInt, Sendable { case nearest, linear }
@_foreign public enum MTLSamplerMipFilter: UInt, Sendable { case notMipmapped, nearest, linear }
@_foreign public enum MTLSamplerAddressMode: UInt, Sendable { case clampToEdge, mirrorClampToEdge, `repeat`, mirrorRepeat, clampToZero, clampToBorderColor }
@_foreign public struct MTLTextureUsage: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let shaderRead = Self(rawValue: 1), shaderWrite = Self(rawValue: 2), renderTarget = Self(rawValue: 4), pixelFormatView = Self(rawValue: 16) }
@_foreign public struct MTLColorWriteMask: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let alpha = Self(rawValue: 1), blue = Self(rawValue: 2), green = Self(rawValue: 4), red = Self(rawValue: 8), all = Self(rawValue: 15) }
@_foreign public struct MTLResourceOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let cpuCacheModeWriteCombined = Self(rawValue: 1), storageModeShared = Self(rawValue: 0), storageModeManaged = Self(rawValue: 16), storageModePrivate = Self(rawValue: 32), storageModeMemoryless = Self(rawValue: 48), hazardTrackingModeUntracked = Self(rawValue: 256)
}
