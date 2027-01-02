import Metal
@_spi(Modules) import Metal

// A buffer's planes as pictures and memory of Metal's: the same bytes, which the texture keeps for as long as it's there.

private final class Textured: CVBuffer, @unchecked Sendable {
    let of: CVBuffer, texture: (any MTLTexture)?, buffer: (any MTLBuffer)?
    init(_ of: CVBuffer, texture: (any MTLTexture)? = nil, buffer: (any MTLBuffer)? = nil) { (self.of, self.texture, self.buffer) = (of, texture, buffer) }
    override var _cfType: CFTypeID { texture == nil ? CVMetalBufferGetTypeID() : CVMetalTextureGetTypeID() }
}
public typealias CVMetalTexture = CVImageBuffer
public typealias CVMetalBuffer = CVBuffer
public final class CVMetalTextureCache: NSObject, _CFKind, @unchecked Sendable { fileprivate let usage: MTLTextureUsage; fileprivate init(_ u: MTLTextureUsage) { usage = u }; public var _cfType: CFTypeID { CVMetalTextureCacheGetTypeID() } }
public final class CVMetalBufferCache: NSObject, _CFKind, @unchecked Sendable { public var _cfType: CFTypeID { CVMetalBufferCacheGetTypeID() } }
public func CVMetalTextureCacheGetTypeID() -> CFTypeID { 295 }
public func CVMetalTextureGetTypeID() -> CFTypeID { 296 }
public func CVMetalBufferCacheGetTypeID() -> CFTypeID { 297 }
public func CVMetalBufferGetTypeID() -> CFTypeID { 298 }
private func usage(_ d: CFDictionary?) -> MTLTextureUsage? { ((d as? [String: Any])?[kCVMetalTextureUsage as String] as? NSNumber).map { MTLTextureUsage(rawValue: $0.uintValue) } }
public func CVMetalTextureCacheCreate(_ a: CFAllocator?, _ cache: CFDictionary?, _ device: any MTLDevice, _ texture: CFDictionary?, _ out: UnsafeMutablePointer<CVMetalTextureCache?>) -> CVReturn { out.pointee = CVMetalTextureCache(usage(texture) ?? .shaderRead); return kCVReturnSuccess }
public func CVMetalTextureCacheCreateTextureFromImage(_ a: CFAllocator?, _ c: CVMetalTextureCache, _ b: CVImageBuffer, _ attributes: CFDictionary?, _ f: MTLPixelFormat, _ w: Int, _ h: Int, _ plane: Int, _ out: UnsafeMutablePointer<CVMetalTexture?>) -> CVReturn {
    guard w > 0, h > 0 else { return kCVReturnInvalidSize }
    let flat = !CVPixelBufferIsPlanar(b)
    guard let at = flat ? CVPixelBufferGetBaseAddress(b) : CVPixelBufferGetBaseAddressOfPlane(b, plane), flat ? plane == 0 : plane < CVPixelBufferGetPlaneCount(b) else { return kCVReturnInvalidArgument }
    out.pointee = Textured(b, texture: MetalPicture(f, w, h, usage: usage(attributes) ?? c.usage, room: at, bytesPerRow: flat ? CVPixelBufferGetBytesPerRow(b) : CVPixelBufferGetBytesPerRowOfPlane(b, plane), keeping: b))
    return kCVReturnSuccess
}
public func CVMetalTextureCacheFlush(_ c: CVMetalTextureCache, _ options: CVOptionFlags) {}
public func CVMetalTextureGetTexture(_ t: CVMetalTexture) -> (any MTLTexture)? { (t as? Textured)?.texture }
public func CVMetalTextureIsFlipped(_ t: CVMetalTexture) -> Bool { true }
public func CVMetalTextureGetCleanTexCoords(_ t: CVMetalTexture, _ lowerLeft: UnsafeMutablePointer<Float>, _ lowerRight: UnsafeMutablePointer<Float>, _ upperRight: UnsafeMutablePointer<Float>, _ upperLeft: UnsafeMutablePointer<Float>) {
    guard let b = (t as? Textured)?.of else { return }
    let s = CVImageBufferGetEncodedSize(b), r = CVImageBufferGetCleanRect(b), (x0, x1) = (Float(r.minX / s.width), Float(r.maxX / s.width)), (y0, y1) = (Float(1 - r.maxY / s.height), Float(1 - r.minY / s.height))
    for (p, x, y) in [(lowerLeft, x0, y1), (lowerRight, x1, y1), (upperRight, x1, y0), (upperLeft, x0, y0)] { (p[0], p[1]) = (x, y) }
}
public func CVMetalBufferCacheCreate(_ a: CFAllocator?, _ cache: CFDictionary?, _ device: any MTLDevice, _ out: UnsafeMutablePointer<CVMetalBufferCache?>) -> CVReturn { out.pointee = CVMetalBufferCache(); return kCVReturnSuccess }
public func CVMetalBufferCacheCreateBufferFromImage(_ a: CFAllocator?, _ c: CVMetalBufferCache, _ b: CVImageBuffer, _ out: UnsafeMutablePointer<CVMetalBuffer?>) -> CVReturn {
    guard let at = CVPixelBufferGetBaseAddress(b) else { return kCVReturnInvalidArgument }
    out.pointee = Textured(b, buffer: MetalMemory(at, CVPixelBufferGetDataSize(b), keeping: b))
    return kCVReturnSuccess
}
public func CVMetalBufferCacheFlush(_ c: CVMetalBufferCache, _ options: CVOptionFlags) {}
public func CVMetalBufferGetBuffer(_ b: CVMetalBuffer) -> (any MTLBuffer)? { (b as? Textured)?.buffer }
