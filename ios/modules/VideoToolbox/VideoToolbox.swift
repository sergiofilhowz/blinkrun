@_exported import CoreMedia
public final class VTPixelTransferSession: NSObject, @unchecked Sendable {}
public final class VTDecompressionSession: NSObject, @unchecked Sendable {}
@discardableResult public func VTPixelTransferSessionCreate(allocator: CFAllocator?, pixelTransferSessionOut out: UnsafeMutablePointer<VTPixelTransferSession?>) -> OSStatus { out.pointee = VTPixelTransferSession(); return 0 }
@discardableResult public func VTPixelTransferSessionTransferImage(_ s: VTPixelTransferSession, from: CVPixelBuffer, to: CVPixelBuffer) -> OSStatus { unready("changing the format of a video's picture") }
public func VTPixelTransferSessionInvalidate(_ s: VTPixelTransferSession) {}
@discardableResult public func VTSessionSetProperty(_ s: AnyObject, key: CFString, value: CFTypeRef?) -> OSStatus { 0 }
public func VTIsHardwareDecodeSupported(_ c: CMVideoCodecType) -> Bool { false }
@discardableResult public func VTCreateCGImageFromCVPixelBuffer(_ b: CVPixelBuffer, options: CFDictionary?, imageOut: UnsafeMutablePointer<CGImage?>) -> OSStatus { unready("a picture out of a video's") }
public let kVTPixelTransferPropertyKey_ScalingMode: CFString = "ScalingMode", kVTScalingMode_Normal: CFString = "Normal", kVTScalingMode_Trim: CFString = "Trim", kVTScalingMode_Letterbox: CFString = "Letterbox", kVTPixelTransferPropertyKey_RealTime: CFString = "RealTime", kVTPixelTransferPropertyKey_DestinationYCbCrMatrix: CFString = "DestinationYCbCrMatrix", kVTPixelTransferPropertyKey_DestinationColorPrimaries: CFString = "DestinationColorPrimaries", kVTPixelTransferPropertyKey_DestinationTransferFunction: CFString = "DestinationTransferFunction"
