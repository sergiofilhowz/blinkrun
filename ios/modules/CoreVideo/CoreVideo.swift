@_exported import CoreGraphics

// Pictures of video, in real memory. The formats are the two that phones make: planes of light and colour, and BGRA.

public typealias CVReturn = Int32
public typealias CVOptionFlags = UInt64
public typealias OSType = UInt32
public let kCVReturnSuccess: CVReturn = 0, kCVReturnError: CVReturn = -6660, kCVReturnInvalidArgument: CVReturn = -6661, kCVReturnInvalidPixelFormat: CVReturn = -6680, kCVReturnInvalidSize: CVReturn = -6681
public let kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange: OSType = 0x34323076, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: OSType = 0x34323066, kCVPixelFormatType_32BGRA: OSType = 0x42475241, kCVPixelFormatType_OneComponent8: OSType = 0x4c303038, kCVPixelFormatType_OneComponent16Half: OSType = 0x4c303068, kCVPixelFormatType_32ARGB: OSType = 32
@_foreign public struct CVPixelBufferLockFlags: OptionSet, Sendable { public let rawValue: CVOptionFlags; public init(rawValue: CVOptionFlags) { self.rawValue = rawValue }; public static let readOnly = Self(rawValue: 1) }
@_foreign public enum CVAttachmentMode: UInt32, Sendable { case shouldNotPropagate, shouldPropagate }

public class CVBuffer: NSObject, @unchecked Sendable { fileprivate var said: [NSString: (Any, CVAttachmentMode)] = [:] }
public typealias CVImageBuffer = CVBuffer
public typealias CVPixelBuffer = CVBuffer
private final class Pixels: CVBuffer, @unchecked Sendable {
    let width: Int, height: Int, format: OSType, planes: [(offset: Int, width: Int, height: Int, stride: Int)], size: Int, base: UnsafeMutableRawPointer
    init?(_ w: Int, _ h: Int, _ f: OSType) {
        func row(_ n: Int) -> Int { (n + 63) & ~63 }
        switch f {
        case kCVPixelFormatType_32BGRA, kCVPixelFormatType_32ARGB: planes = [(0, w, h, row(w * 4))]
        case kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: let s = row(w), cs = row((w + 1) / 2 * 2); planes = [(0, w, h, s), (s * h, (w + 1) / 2, (h + 1) / 2, cs)]
        case kCVPixelFormatType_OneComponent8: planes = [(0, w, h, row(w))]
        case kCVPixelFormatType_OneComponent16Half: planes = [(0, w, h, row(w * 2))]
        default: return nil
        }
        (width, height, format) = (w, h, f)
        size = planes.reduce(0) { $0 + $1.height * $1.stride }
        base = .allocate(byteCount: max(1, size), alignment: 64)
        base.initializeMemory(as: UInt8.self, repeating: 0, count: max(1, size))
    }
    deinit { base.deallocate() }
}
private func of(_ b: CVPixelBuffer) -> Pixels { b as! Pixels }
public func CVPixelBufferCreate(_ allocator: CFAllocator?, _ w: Int, _ h: Int, _ format: OSType, _ attributes: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
    guard w > 0, h > 0 else { return kCVReturnInvalidSize }
    guard let made = Pixels(w, h, format) else { return kCVReturnInvalidPixelFormat }
    out.pointee = made
    return kCVReturnSuccess
}
@discardableResult public func CVPixelBufferLockBaseAddress(_ b: CVPixelBuffer, _ f: CVPixelBufferLockFlags) -> CVReturn { kCVReturnSuccess }
@discardableResult public func CVPixelBufferUnlockBaseAddress(_ b: CVPixelBuffer, _ f: CVPixelBufferLockFlags) -> CVReturn { kCVReturnSuccess }
public func CVPixelBufferGetWidth(_ b: CVPixelBuffer) -> Int { of(b).width }
public func CVPixelBufferGetHeight(_ b: CVPixelBuffer) -> Int { of(b).height }
public func CVPixelBufferGetPixelFormatType(_ b: CVPixelBuffer) -> OSType { of(b).format }
public func CVPixelBufferGetBaseAddress(_ b: CVPixelBuffer) -> UnsafeMutableRawPointer? { of(b).base }
public func CVPixelBufferGetBytesPerRow(_ b: CVPixelBuffer) -> Int { of(b).planes[0].stride }
public func CVPixelBufferGetDataSize(_ b: CVPixelBuffer) -> Int { of(b).size }
public func CVPixelBufferIsPlanar(_ b: CVPixelBuffer) -> Bool { of(b).planes.count > 1 }
public func CVPixelBufferGetPlaneCount(_ b: CVPixelBuffer) -> Int { of(b).planes.count > 1 ? of(b).planes.count : 0 }
public func CVPixelBufferGetBaseAddressOfPlane(_ b: CVPixelBuffer, _ i: Int) -> UnsafeMutableRawPointer? { of(b).planes.indices.contains(i) ? of(b).base + of(b).planes[i].offset : nil }
public func CVPixelBufferGetBytesPerRowOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { of(b).planes.indices.contains(i) ? of(b).planes[i].stride : 0 }
public func CVPixelBufferGetWidthOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { of(b).planes.indices.contains(i) ? of(b).planes[i].width : 0 }
public func CVPixelBufferGetHeightOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { of(b).planes.indices.contains(i) ? of(b).planes[i].height : 0 }
public func CVPixelBufferGetIOSurface(_ b: CVPixelBuffer?) -> Unmanaged<AnyObject>? { nil }
public func CVBufferSetAttachment(_ b: CVBuffer, _ k: CFString, _ v: Any, _ m: CVAttachmentMode) { b.said[k] = (v, m) }
public func CVBufferCopyAttachment(_ b: CVBuffer, _ k: CFString, _ m: UnsafeMutablePointer<CVAttachmentMode>?) -> CFTypeRef? { guard let (v, way) = b.said[k] else { return nil }; m?.pointee = way; return v as CFTypeRef }
public func CVBufferRemoveAttachment(_ b: CVBuffer, _ k: CFString) { b.said[k] = nil }
public func CVBufferPropagateAttachments(_ from: CVBuffer, _ to: CVBuffer) { for (k, v) in from.said where v.1 == .shouldPropagate { to.said[k] = v } }

public let kCVPixelBufferPixelFormatTypeKey: CFString = "PixelFormatType", kCVPixelBufferWidthKey: CFString = "Width", kCVPixelBufferHeightKey: CFString = "Height", kCVPixelBufferIOSurfacePropertiesKey: CFString = "IOSurfaceProperties", kCVPixelBufferMetalCompatibilityKey: CFString = "MetalCompatibility", kCVPixelBufferCGImageCompatibilityKey: CFString = "CGImageCompatibility", kCVPixelBufferCGBitmapContextCompatibilityKey: CFString = "CGBitmapContextCompatibility", kCVPixelBufferBytesPerRowAlignmentKey: CFString = "BytesPerRowAlignment", kCVPixelBufferPoolMinimumBufferCountKey: CFString = "MinimumBufferCount", kCVPixelBufferPoolAllocationThresholdKey: CFString = "AllocationThreshold"
public let kCVImageBufferYCbCrMatrixKey: CFString = "CVImageBufferYCbCrMatrix", kCVImageBufferYCbCrMatrix_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferYCbCrMatrix_ITU_R_601_4: CFString = "ITU_R_601_4", kCVImageBufferYCbCrMatrix_ITU_R_2020: CFString = "ITU_R_2020", kCVImageBufferColorPrimariesKey: CFString = "CVImageBufferColorPrimaries", kCVImageBufferColorPrimaries_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferTransferFunctionKey: CFString = "CVImageBufferTransferFunction", kCVImageBufferTransferFunction_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferTransferFunction_sRGB: CFString = "IEC_sRGB", kCVImageBufferCGColorSpaceKey: CFString = "CGColorSpace"

public final class CVPixelBufferPool: NSObject, @unchecked Sendable { fileprivate let w: Int, h: Int, f: OSType; fileprivate init(_ w: Int, _ h: Int, _ f: OSType) { (self.w, self.h, self.f) = (w, h, f) } }
public func CVPixelBufferPoolCreate(_ a: CFAllocator?, _ pool: CFDictionary?, _ pixels: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBufferPool?>) -> CVReturn {
    func n(_ k: CFString) -> Int { (pixels?[k] as? NSNumber)?.intValue ?? pixels?[k] as? Int ?? (pixels?[k] as? OSType).map { Int($0) } ?? 0 }
    let (w, h, f) = (n(kCVPixelBufferWidthKey), n(kCVPixelBufferHeightKey), n(kCVPixelBufferPixelFormatTypeKey))
    guard w > 0, h > 0 else { return kCVReturnInvalidSize }
    out.pointee = CVPixelBufferPool(w, h, OSType(f))
    return kCVReturnSuccess
}
public func CVPixelBufferPoolCreatePixelBuffer(_ a: CFAllocator?, _ p: CVPixelBufferPool, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn { CVPixelBufferCreate(nil, p.w, p.h, p.f, nil, out) }
public func CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(_ a: CFAllocator?, _ p: CVPixelBufferPool, _ aux: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn { CVPixelBufferCreate(nil, p.w, p.h, p.f, nil, out) }

@_foreign public struct CVSMPTETime: Sendable {
    public var subframes: Int16 = 0, subframeDivisor: Int16 = 0, counter: UInt32 = 0, type: UInt32 = 0, flags: UInt32 = 0, hours: Int16 = 0, minutes: Int16 = 0, seconds: Int16 = 0, frames: Int16 = 0
    public init() {}
    public init(subframes: Int16, subframeDivisor: Int16, counter: UInt32, type: UInt32, flags: UInt32, hours: Int16, minutes: Int16, seconds: Int16, frames: Int16) {
        (self.subframes, self.subframeDivisor, self.counter, self.type, self.flags) = (subframes, subframeDivisor, counter, type, flags)
        (self.hours, self.minutes, self.seconds, self.frames) = (hours, minutes, seconds, frames)
    }
}
@_foreign public struct CVTimeStamp: Sendable {
    public var version: UInt32 = 0, videoTimeScale: Int32 = 0, videoTime: Int64 = 0, hostTime: UInt64 = 0, rateScalar = 0.0, videoRefreshPeriod: Int64 = 0, smpteTime = CVSMPTETime(), flags: UInt64 = 0, reserved: UInt64 = 0
    public init() {}
    public init(version: UInt32, videoTimeScale: Int32, videoTime: Int64, hostTime: UInt64, rateScalar: Double, videoRefreshPeriod: Int64, smpteTime: CVSMPTETime, flags: UInt64, reserved: UInt64) {
        (self.version, self.videoTimeScale, self.videoTime, self.hostTime, self.rateScalar) = (version, videoTimeScale, videoTime, hostTime, rateScalar)
        (self.videoRefreshPeriod, self.smpteTime, self.flags, self.reserved) = (videoRefreshPeriod, smpteTime, flags, reserved)
    }
}
