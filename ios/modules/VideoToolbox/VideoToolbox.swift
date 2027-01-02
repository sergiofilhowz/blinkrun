@_exported import CoreMedia
@_spi(Modules) import CoreVideo

public final class VTPixelTransferSession: NSObject, @unchecked Sendable { fileprivate var fits = kVTScalingMode_Normal as String }
public final class VTDecompressionSession: NSObject, @unchecked Sendable {}
@discardableResult public func VTPixelTransferSessionCreate(allocator: CFAllocator?, pixelTransferSessionOut out: UnsafeMutablePointer<VTPixelTransferSession?>) -> OSStatus { out.pointee = VTPixelTransferSession(); return 0 }
/// The picture of one frame in another of any size and kind, which says what the first does of its colours where it says nothing itself.
@discardableResult public func VTPixelTransferSessionTransferImage(_ s: VTPixelTransferSession, from: CVPixelBuffer, to: CVPixelBuffer) -> OSStatus {
    for (k, v) in (CVBufferCopyAttachments(from, .shouldPropagate) as? [String: Any]) ?? [:] where CVBufferCopyAttachment(to, k as CFString, nil) == nil { CVBufferSetAttachment(to, k as CFString, v as CFTypeRef, .shouldPropagate) }
    for k in [kCVImageBufferColorPrimariesKey, kCVImageBufferTransferFunctionKey] {
        if let a = CVBufferCopyAttachment(from, k, nil) as? String, let b = CVBufferCopyAttachment(to, k, nil) as? String, a != b { return unready("a frame of video in the colours of \(b) from those of \(a)") }
    }
    if _pass(from, to) { return 0 }
    guard var d = _colours(from) else { return unready("frames of video of the kind \(CVPixelBufferGetPixelFormatType(from))") }
    let (w, h, x, y) = (CVPixelBufferGetWidth(from), CVPixelBufferGetHeight(from), CVPixelBufferGetWidth(to), CVPixelBufferGetHeight(to))
    if (w, h) != (x, y) {
        guard let i = picture(d, w, h, CGColorSpace(name: CGColorSpace.sRGB)!) else { return -12902 }
        let wide = CGFloat(x) / CGFloat(w), high = CGFloat(y) / CGFloat(h)
        let (a, b) = switch s.fits { case "Trim": (max(wide, high), max(wide, high)); case "Letterbox": (min(wide, high), min(wide, high)); default: (wide, high) }
        let size = CGSize(width: CGFloat(w) * a, height: CGFloat(h) * b)
        var out = Data(count: x * y * 4)
        out.withUnsafeMutableBytes { o in
            let c = CGContext(data: o.baseAddress, width: x, height: y, bitsPerComponent: 8, bytesPerRow: x * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            c?.setFillColor(red: 0, green: 0, blue: 0, alpha: 1)
            c?.fill(CGRect(x: 0, y: 0, width: x, height: y))
            c?.draw(i, in: CGRect(x: (CGFloat(x) - size.width) / 2, y: (CGFloat(y) - size.height) / 2, width: size.width, height: size.height))
        }
        d = out
    }
    return _put(d, in: to) ? 0 : unready("frames of video of the kind \(CVPixelBufferGetPixelFormatType(to))")
}
private func picture(_ d: Data, _ w: Int, _ h: Int, _ space: CGColorSpace) -> CGImage? {
    CGDataProvider(data: d as CFData).flatMap { CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: $0, decode: nil, shouldInterpolate: false, intent: .defaultIntent) }
}
public func VTPixelTransferSessionInvalidate(_ s: VTPixelTransferSession) {}
@discardableResult public func VTSessionSetProperty(_ s: AnyObject, key: CFString, value: CFTypeRef?) -> OSStatus {
    if let s = s as? VTPixelTransferSession, key as String == kVTPixelTransferPropertyKey_ScalingMode as String { s.fits = value as? String ?? kVTScalingMode_Normal as String }
    return 0
}
public func VTIsHardwareDecodeSupported(_ c: CMVideoCodecType) -> Bool { false }
@discardableResult public func VTCreateCGImageFromCVPixelBuffer(_ b: CVPixelBuffer, options: CFDictionary?, imageOut: UnsafeMutablePointer<CGImage?>) -> OSStatus {
    guard let d = _colours(b) else { return unready("a picture out of a frame of video of the kind \(CVPixelBufferGetPixelFormatType(b))") }
    let said = CVImageBufferGetColorSpace(b)?.takeUnretainedValue() ?? CVBufferCopyAttachments(b, .shouldPropagate).flatMap { CVImageBufferCreateColorSpaceFromAttachments($0)?.takeRetainedValue() }
    imageOut.pointee = picture(d, CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b), said ?? CGColorSpace(name: CGColorSpace.sRGB)!)
    return imageOut.pointee == nil ? -12902 : 0
}
public let kVTPixelTransferPropertyKey_ScalingMode: CFString = "ScalingMode", kVTScalingMode_Normal: CFString = "Normal", kVTScalingMode_Trim: CFString = "Trim", kVTScalingMode_Letterbox: CFString = "Letterbox", kVTPixelTransferPropertyKey_RealTime: CFString = "RealTime", kVTPixelTransferPropertyKey_DestinationYCbCrMatrix: CFString = "DestinationYCbCrMatrix", kVTPixelTransferPropertyKey_DestinationColorPrimaries: CFString = "DestinationColorPrimaries", kVTPixelTransferPropertyKey_DestinationTransferFunction: CFString = "DestinationTransferFunction"
