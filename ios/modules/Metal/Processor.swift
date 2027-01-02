import Foundation

// The machine that Metal has here is the processor. It keeps memory and pictures, clears and copies them, and runs those of Metal's
// ready programs for pictures that are written in Swift (see `MetalPerformanceShaders`). What is written in Metal's own language it
// can't run, and it says so when it is asked to.

public func MTLCreateSystemDefaultDevice() -> (any MTLDevice)? { Machine.one }

private final class Machine: NSObject, MTLDevice, @unchecked Sendable {
    static let one = Machine()
    let name = "Apple iOS simulator GPU", hasUnifiedMemory = true, maxBufferLength = 1 << 30, recommendedMaxWorkingSetSize: UInt64 = 1 << 32
    func supportsFamily(_ f: MTLGPUFamily) -> Bool { [.apple1, .apple2, .common1].contains(f) }
    func supportsTextureSampleCount(_ n: Int) -> Bool { n == 1 || n == 4 }
    func makeCommandQueue() -> (any MTLCommandQueue)? { Queue() }
    func makeBuffer(length n: Int, options: MTLResourceOptions) -> (any MTLBuffer)? { n > 0 ? MetalMemory(n) : nil }
    func makeBuffer(bytes: UnsafeRawPointer, length n: Int, options: MTLResourceOptions) -> (any MTLBuffer)? { guard n > 0 else { return nil }; let b = MetalMemory(n); b.contents().copyMemory(from: bytes, byteCount: n); return b }
    func makeTexture(descriptor d: MTLTextureDescriptor) -> (any MTLTexture)? {
        guard d.textureType == .type2D, d.sampleCount == 1 else { unready("a picture for Metal that isn't flat") }
        return MetalPicture(d.pixelFormat, d.width, d.height, usage: d.usage, storage: d.storageMode, levels: d.mipmapLevelCount)
    }
    func makeSamplerState(descriptor d: MTLSamplerDescriptor) -> (any MTLSamplerState)? { Sampler(d.label) }
    private func language() -> Never { unready("programs in Metal's own language") }
    func makeDefaultLibrary() -> (any MTLLibrary)? { language() }
    func makeDefaultLibrary(bundle: Bundle) throws -> any MTLLibrary { language() }
    func makeLibrary(URL: URL) throws -> any MTLLibrary { language() }
    func makeLibrary(source: String, options: MTLCompileOptions?) throws -> any MTLLibrary { language() }
    func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor) throws -> any MTLRenderPipelineState { language() }
    func makeComputePipelineState(function: any MTLFunction) throws -> any MTLComputePipelineState { language() }
}
private final class Sampler: NSObject, MTLSamplerState, @unchecked Sendable { let label: String?; init(_ l: String?) { label = l } }
@_spi(Modules) public final class MetalMemory: NSObject, MTLBuffer, @unchecked Sendable {
    public var label: String?
    public let length: Int, storageMode = MTLStorageMode.shared, device: any MTLDevice = Machine.one
    private let room: UnsafeMutableRawPointer, kept: AnyObject?
    init(_ n: Int) { (length, kept) = (n, nil); room = .allocate(byteCount: n, alignment: 256); room.initializeMemory(as: UInt8.self, repeating: 0, count: n) }
    public init(_ at: UnsafeMutableRawPointer, _ n: Int, keeping: AnyObject) { (room, length, kept) = (at, n, keeping) }
    deinit { if kept == nil { room.deallocate() } }
    public func contents() -> UnsafeMutableRawPointer { room }
}

/// A flat picture in memory, its rows from the top down. The memory may be somebody else's, who keeps it for as long.
@_spi(Modules) public final class MetalPicture: NSObject, MTLTexture, @unchecked Sendable {
    public var label: String?
    public let device: any MTLDevice = Machine.one, textureType = MTLTextureType.type2D, pixelFormat: MTLPixelFormat, width: Int, height: Int, depth = 1, mipmapLevelCount: Int
    public let usage: MTLTextureUsage, storageMode: MTLStorageMode, room: UnsafeMutableRawPointer, bytesPerRow: Int
    private let size: Int, isOwn: Bool, kept: AnyObject?
    public init(_ f: MTLPixelFormat, _ w: Int, _ h: Int, usage: MTLTextureUsage = [.shaderRead, .shaderWrite], storage: MTLStorageMode = .shared, levels: Int = 1, room r: UnsafeMutableRawPointer? = nil, bytesPerRow n: Int? = nil, keeping: AnyObject? = nil) {
        kept = keeping
        size = switch f {
        case .a8Unorm, .r8Unorm, .r8Unorm_srgb, .r8Uint, .stencil8: 1
        case .r16Unorm, .r16Uint, .r16Float, .rg8Unorm, .depth16Unorm: 2
        case .rg32Float, .rgba16Unorm, .rgba16Float, .bgra10_xr, .depth32Float_stencil8: 8
        case .rgba32Float: 16
        default: 4
        }
        (pixelFormat, width, height, mipmapLevelCount, self.usage, storageMode, isOwn, bytesPerRow) = (f, w, h, levels, usage, storage, r == nil, n ?? w * size)
        room = r ?? .allocate(byteCount: max(1, bytesPerRow * h), alignment: 16)
        if r == nil { room.initializeMemory(as: UInt8.self, repeating: 0, count: max(1, bytesPerRow * h)) }
    }
    deinit { if isOwn { room.deallocate() } }
    private func rows(_ r: MTLRegion, _ level: Int, _ f: (Int, UnsafeMutableRawPointer, Int) -> Void) {
        guard level == 0 else { unready("smaller copies of a picture for Metal") }
        for y in 0..<r.size.height { f(y, room + (r.origin.y + y) * bytesPerRow + r.origin.x * size, r.size.width * size) }
    }
    public func replace(region r: MTLRegion, mipmapLevel l: Int, withBytes p: UnsafeRawPointer, bytesPerRow n: Int) { rows(r, l) { $1.copyMemory(from: p + $0 * n, byteCount: $2) } }
    public func getBytes(_ p: UnsafeMutableRawPointer, bytesPerRow n: Int, from r: MTLRegion, mipmapLevel l: Int) { rows(r, l) { (p + $0 * n).copyMemory(from: $1, byteCount: $2) } }
    /// One px: what its kind has no room for is 0, and it is opaque then.
    public subscript(x: Int, y: Int) -> SIMD4<Float> {
        get {
            let at = room + y * bytesPerRow + x * size, b = at.assumingMemoryBound(to: UInt8.self), f = at.assumingMemoryBound(to: Float.self), h = at.assumingMemoryBound(to: Float16.self)
            return switch pixelFormat {
            case .r8Unorm: SIMD4(Float(b[0]) / 255, 0, 0, 1)
            case .rg8Unorm: SIMD4(Float(b[0]) / 255, Float(b[1]) / 255, 0, 1)
            case .rgba8Unorm: SIMD4(Float(b[0]), Float(b[1]), Float(b[2]), Float(b[3])) / 255
            case .bgra8Unorm: SIMD4(Float(b[2]), Float(b[1]), Float(b[0]), Float(b[3])) / 255
            case .r16Float: SIMD4(Float(h[0]), 0, 0, 1)
            case .rgba16Float: SIMD4(Float(h[0]), Float(h[1]), Float(h[2]), Float(h[3]))
            case .r32Float: SIMD4(f[0], 0, 0, 1)
            case .rgba32Float: SIMD4(f[0], f[1], f[2], f[3])
            default: unready("px of the kind \(pixelFormat.rawValue) for Metal")
            }
        }
        set(c) {
            let at = room + y * bytesPerRow + x * size, b = at.assumingMemoryBound(to: UInt8.self), f = at.assumingMemoryBound(to: Float.self), h = at.assumingMemoryBound(to: Float16.self)
            func byte(_ v: Float) -> UInt8 { UInt8(max(0, min(1, v.isNaN ? 0 : v)) * 255 + 0.5) }
            switch pixelFormat {
            case .r8Unorm: b[0] = byte(c.x)
            case .rg8Unorm: (b[0], b[1]) = (byte(c.x), byte(c.y))
            case .rgba8Unorm: (b[0], b[1], b[2], b[3]) = (byte(c.x), byte(c.y), byte(c.z), byte(c.w))
            case .bgra8Unorm: (b[2], b[1], b[0], b[3]) = (byte(c.x), byte(c.y), byte(c.z), byte(c.w))
            case .r16Float: h[0] = Float16(c.x)
            case .rgba16Float: (h[0], h[1], h[2], h[3]) = (Float16(c.x), Float16(c.y), Float16(c.z), Float16(c.w))
            case .r32Float: f[0] = c.x
            case .rgba32Float: (f[0], f[1], f[2], f[3]) = (c.x, c.y, c.z, c.w)
            default: unready("px of the kind \(pixelFormat.rawValue) for Metal")
            }
        }
    }
}

// MARK: Work

private final class Queue: NSObject, MTLCommandQueue, @unchecked Sendable { var label: String?; func makeCommandBuffer() -> (any MTLCommandBuffer)? { MetalWork() } }
/// Steps that are done one after the other once it is committed.
@_spi(Modules) public final class MetalWork: NSObject, MTLCommandBuffer, @unchecked Sendable {
    public var label: String?
    public private(set) var status = MTLCommandBufferStatus.notEnqueued
    public let error: (any Error)? = nil
    private var steps: [() -> Void] = [], begins: [@Sendable (any MTLCommandBuffer) -> Void] = [], ends: [@Sendable (any MTLCommandBuffer) -> Void] = []
    public func then(_ f: @escaping () -> Void) { steps.append(f) }
    public func addScheduledHandler(_ f: @escaping @Sendable (any MTLCommandBuffer) -> Void) { begins.append(f) }
    public func addCompletedHandler(_ f: @escaping @Sendable (any MTLCommandBuffer) -> Void) { ends.append(f) }
    public func present(_ d: any MTLDrawable) { then { d.present() } }
    public func enqueue() { if status == .notEnqueued { status = .enqueued } }
    public func commit() {
        guard status.rawValue < MTLCommandBufferStatus.committed.rawValue else { fatalError("commit an already committed command buffer") }
        status = .scheduled
        for f in begins { f(self) }
        for f in steps { f() }
        (status, steps) = (.completed, [])
        let ends = ends
        if !ends.isEmpty { DispatchQueue.global().async { for f in ends { f(self) } } }
    }
    public func waitUntilScheduled() {}
    public func waitUntilCompleted() {}
    public func makeRenderCommandEncoder(descriptor d: MTLRenderPassDescriptor) -> (any MTLRenderCommandEncoder)? {
        if let a = d.colorAttachments[0], a.loadAction == .clear, let t = a.texture as? MetalPicture {
            let c = SIMD4(Float(a.clearColor.red), Float(a.clearColor.green), Float(a.clearColor.blue), Float(a.clearColor.alpha))
            then { for y in 0..<t.height { for x in 0..<t.width { t[x, y] = c } } }
        }
        return Pass()
    }
}
/// Without a program nothing can be drawn in it: it clears.
private final class Pass: NSObject, MTLRenderCommandEncoder {
    var label: String?
    func endEncoding() {}
    func setRenderPipelineState(_ s: any MTLRenderPipelineState) {}
    func setVertexBuffer(_ b: (any MTLBuffer)?, offset: Int, index: Int) {}
    func setVertexBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int) {}
    func setVertexTexture(_ t: (any MTLTexture)?, index: Int) {}
    func setFragmentBuffer(_ b: (any MTLBuffer)?, offset: Int, index: Int) {}
    func setFragmentBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int) {}
    func setFragmentTexture(_ t: (any MTLTexture)?, index: Int) {}
    func setFragmentSamplerState(_ s: (any MTLSamplerState)?, index: Int) {}
    func setViewport(_ v: MTLViewport) {}
    func setScissorRect(_ r: MTLScissorRect) {}
    func drawPrimitives(type: MTLPrimitiveType, vertexStart: Int, vertexCount: Int) { unready("programs in Metal's own language") }
    func drawPrimitives(type: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int) { unready("programs in Metal's own language") }
    func drawIndexedPrimitives(type: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int) { unready("programs in Metal's own language") }
}
