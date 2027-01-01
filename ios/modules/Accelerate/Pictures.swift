@_exported import CoreVideo
@_exported import Foundation
@_exported import os

// vImage: px in memory that an app works on by itself. Each function says by a number whether it could.

public typealias vImagePixelCount = UInt
public typealias vImage_Error = Int
public typealias vImage_Flags = UInt32
public typealias Pixel_8 = UInt8
public typealias Pixel_F = Float
public typealias Pixel_16F = UInt16
public typealias Pixel_16U = UInt16
public typealias Pixel_8888 = (UInt8, UInt8, UInt8, UInt8)
public typealias Pixel_FFFF = (Float, Float, Float, Float)

public let kvImageNoError = 0, kvImageRoiLargerThanInputBuffer = -21766, kvImageInvalidKernelSize = -21767, kvImageInvalidEdgeStyle = -21768, kvImageInvalidOffset_X = -21769, kvImageInvalidOffset_Y = -21770
public let kvImageMemoryAllocationError = -21771, kvImageNullPointerArgument = -21772, kvImageInvalidParameter = -21773, kvImageBufferSizeMismatch = -21774, kvImageUnknownFlagsBit = -21775, kvImageInternalError = -21776
public let kvImageInvalidRowBytes = -21777, kvImageInvalidImageFormat = -21778, kvImageOutOfPlaceOperationRequired = -21780, kvImageInvalidImageObject = -21781, kvImageUnsupportedConversion = -21783
public let kvImageNoFlags = 0, kvImageLeaveAlphaUnchanged = 1, kvImageCopyInPlace = 2, kvImageBackgroundColorFill = 4, kvImageEdgeExtend = 8, kvImageDoNotTile = 16, kvImageHighQualityResampling = 32, kvImageTruncateKernel = 64
public let kvImageGetTempBufferSize = 128, kvImagePrintDiagnosticsToConsole = 256, kvImageNoAllocate = 512, kvImageHDRContent = 1024, kvImageDoNotClamp = 2048, kvImageUseFP16Accumulator = 4096
public let kRotate0DegreesClockwise = 0, kRotate90DegreesClockwise = 3, kRotate180DegreesClockwise = 2, kRotate270DegreesClockwise = 1
public let kRotate0DegreesCounterClockwise = 0, kRotate90DegreesCounterClockwise = 1, kRotate180DegreesCounterClockwise = 2, kRotate270DegreesCounterClockwise = 3

public struct vImage_Buffer {
    public var data: UnsafeMutableRawPointer!, height: vImagePixelCount, width: vImagePixelCount, rowBytes: Int
    public init() { (data, height, width, rowBytes) = (nil, 0, 0, 0) }
    public init(data: UnsafeMutableRawPointer!, height: vImagePixelCount, width: vImagePixelCount, rowBytes: Int) { (self.data, self.height, self.width, self.rowBytes) = (data, height, width, rowBytes) }
    public init(width: Int, height: Int, bitsPerPixel: UInt32) throws { self.init(); let e = vImageBuffer_Init(&self, UInt(max(0, height)), UInt(max(0, width)), bitsPerPixel, 0); if e != 0 || width < 0 || height < 0 { throw vImage.Error(rawValue: e != 0 ? e : kvImageInvalidParameter)! } }
    public init(size: CGSize, bitsPerPixel: UInt32) throws { try self.init(width: Int(size.width), height: Int(size.height), bitsPerPixel: bitsPerPixel) }
    public init(cgImage: CGImage, flags: vImage.Options = .noFlags) throws { guard let f = vImage_CGImageFormat(cgImage: cgImage) else { throw vImage.Error.invalidImageFormat }; try self.init(cgImage: cgImage, format: f, flags: flags) }
    public init(cgImage: CGImage, format: vImage_CGImageFormat, flags: vImage.Options = .noFlags) throws { self.init(); var f = format; let e = vImageBuffer_InitWithCGImage(&self, &f, nil, cgImage, flags.flags); if e != 0 { throw vImage.Error(rawValue: e)! } }
    public var size: CGSize { CGSize(width: Int(width), height: Int(height)) }
    public func free() { data?.deallocate() }
    public func copy(destinationBuffer d: inout vImage_Buffer, pixelSize: Int, flags: vImage.Options = .noFlags) throws { var s = self; let e = vImageCopyBuffer(&s, &d, pixelSize, flags.flags); if e != 0 { throw vImage.Error(rawValue: e)! } }
    public func createCGImage(format: vImage_CGImageFormat, flags: vImage.Options = .noFlags) throws -> CGImage {
        var s = self, f = format, e = 0
        guard let i = vImageCreateCGImageFromBuffer(&s, &f, nil, nil, flags.flags, &e) else { throw vImage.Error(rawValue: e) ?? .internalError }
        return i.takeRetainedValue()
    }
    fileprivate func row(_ y: Int) -> UnsafeMutablePointer<UInt8> { (data + y * rowBytes).assumingMemoryBound(to: UInt8.self) }
    fileprivate var w: Int { Int(width) }
    fileprivate var h: Int { Int(height) }
}

public struct vImage_CGImageFormat {
    public var bitsPerComponent: UInt32, bitsPerPixel: UInt32, colorSpace: Unmanaged<CGColorSpace>!, bitmapInfo: CGBitmapInfo, version: UInt32, decode: UnsafePointer<CGFloat>!, renderingIntent: CGColorRenderingIntent
    public init() { (bitsPerComponent, bitsPerPixel, colorSpace, bitmapInfo, version, decode, renderingIntent) = (0, 0, nil, [], 0, nil, .defaultIntent) }
    public init(bitsPerComponent: UInt32, bitsPerPixel: UInt32, colorSpace: Unmanaged<CGColorSpace>!, bitmapInfo: CGBitmapInfo, version: UInt32, decode: UnsafePointer<CGFloat>!, renderingIntent: CGColorRenderingIntent) {
        (self.bitsPerComponent, self.bitsPerPixel, self.colorSpace, self.bitmapInfo, self.version, self.decode, self.renderingIntent) = (bitsPerComponent, bitsPerPixel, colorSpace, bitmapInfo, version, decode, renderingIntent)
    }
    public init?(bitsPerComponent: Int, bitsPerPixel: Int, colorSpace: CGColorSpace, bitmapInfo: CGBitmapInfo, renderingIntent: CGColorRenderingIntent = .defaultIntent) {
        guard bitsPerComponent > 0, bitsPerPixel >= bitsPerComponent else { return nil }
        self.init(bitsPerComponent: UInt32(bitsPerComponent), bitsPerPixel: UInt32(bitsPerPixel), colorSpace: .passRetained(colorSpace), bitmapInfo: bitmapInfo, version: 0, decode: nil, renderingIntent: renderingIntent)
    }
    public init?(cgImage i: CGImage) { guard let s = i.colorSpace else { return nil }; self.init(bitsPerComponent: i.bitsPerComponent, bitsPerPixel: i.bitsPerPixel, colorSpace: s, bitmapInfo: i.bitmapInfo, renderingIntent: i.renderingIntent) }
    public var componentCount: Int { Int(bitsPerPixel / max(1, bitsPerComponent)) }
}

public enum vImage {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let noFlags = Options([]), leaveAlphaUnchanged = Options(rawValue: 1), copyInPlace = Options(rawValue: 2), backgroundColorFill = Options(rawValue: 4), imageExtend = Options(rawValue: 8), doNotTile = Options(rawValue: 16)
        public static let highQualityResampling = Options(rawValue: 32), truncateKernel = Options(rawValue: 64), getTempBufferSize = Options(rawValue: 128), printDiagnosticsToConsole = Options(rawValue: 256), noAllocate = Options(rawValue: 512), hdrContent = Options(rawValue: 1024), doNotClamp = Options(rawValue: 2048)
        public var flags: vImage_Flags { rawValue }
    }
    public enum Error: Int, Swift.Error {
        case noError = 0, roiLargerThanInputBuffer = -21766, invalidKernelSize = -21767, invalidEdgeStyle = -21768, invalidOffsetX = -21769, invalidOffsetY = -21770, memoryAllocationError = -21771, nullPointerArgument = -21772
        case invalidParameter = -21773, bufferSizeMismatch = -21774, unknownFlagsBit = -21775, internalError = -21776, invalidRowBytes = -21777, invalidImageFormat = -21778, colorSyncIsAbsent = -21779
        case outOfPlaceOperationRequired = -21780, invalidImageObject = -21781, invalidCVImageFormat = -21782, unsupportedConversion = -21783, coreVideoIsAbsent = -21784
    }
}

// MARK: Buffers

/// Rows begin where a processor likes them to.
public func vImageBuffer_Init(_ b: UnsafeMutablePointer<vImage_Buffer>, _ height: vImagePixelCount, _ width: vImagePixelCount, _ bits: UInt32, _ flags: vImage_Flags) -> vImage_Error {
    let row = (Int(width) * Int(bits) + 7) / 8, each = (row + 63) & ~63
    b.pointee = vImage_Buffer(data: nil, height: height, width: width, rowBytes: each)
    if flags & UInt32(kvImageNoAllocate) != 0 { return 64 }
    b.pointee.data = .allocate(byteCount: max(1, each * Int(height)), alignment: 64)
    b.pointee.data.initializeMemory(as: UInt8.self, repeating: 0, count: max(1, each * Int(height)))
    return 0
}
public func vImageBuffer_InitWithCGImage(_ b: UnsafeMutablePointer<vImage_Buffer>, _ f: UnsafeMutablePointer<vImage_CGImageFormat>, _ background: UnsafePointer<CGFloat>?, _ i: CGImage, _ flags: vImage_Flags) -> vImage_Error {
    if f.pointee.bitsPerPixel == 0 { guard let own = vImage_CGImageFormat(cgImage: i) else { return kvImageInvalidImageFormat }; f.pointee = own }
    let p = f.pointee, e = vImageBuffer_Init(b, UInt(i.height), UInt(i.width), p.bitsPerPixel, flags & UInt32(kvImageNoAllocate)), no = kvImageUnsupportedConversion
    if e < 0 { return e }
    guard let space = p.colorSpace?.takeUnretainedValue() ?? CGColorSpace(name: CGColorSpace.sRGB) else { return no }
    // Straight numbers, which nothing can be drawn into, are made of those that are multiplied.
    let a = CGImageAlphaInfo(rawValue: p.bitmapInfo.rawValue & 31), straight = a == .last || a == .first
    var info = p.bitmapInfo.rawValue
    if straight { info = info & ~31 | (a == .last ? CGImageAlphaInfo.premultipliedLast : .premultipliedFirst).rawValue }
    guard !straight || p.bitsPerComponent == 8, let c = CGContext(data: b.pointee.data, width: i.width, height: i.height, bitsPerComponent: Int(p.bitsPerComponent), bytesPerRow: b.pointee.rowBytes, space: space, bitmapInfo: info) else { b.pointee.free(); return no }
    c.setBlendMode(.copy)
    c.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
    c.flush()
    if straight { let last = a == .last && info & 0x7000 != 0x2000 || a == .first && info & 0x7000 == 0x2000; return last ? vImageUnpremultiplyData_RGBA8888(b, b, 0) : vImageUnpremultiplyData_ARGB8888(b, b, 0) }
    return 0
}
public func vImageCreateCGImageFromBuffer(_ b: UnsafePointer<vImage_Buffer>, _ f: UnsafePointer<vImage_CGImageFormat>, _ done: (@convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void)?, _ user: UnsafeMutableRawPointer?, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>?) -> Unmanaged<CGImage>? {
    let b = b.pointee, f = f.pointee
    error?.pointee = kvImageInvalidImageFormat
    guard b.data != nil, let space = f.colorSpace?.takeUnretainedValue() ?? CGColorSpace(name: f.componentCount < 3 ? CGColorSpace.genericGrayGamma2_2 : CGColorSpace.sRGB), let p = CGDataProvider(data: NSData(bytes: b.data, length: b.rowBytes * b.h)),
          let i = CGImage(width: b.w, height: b.h, bitsPerComponent: Int(f.bitsPerComponent), bitsPerPixel: Int(f.bitsPerPixel), bytesPerRow: b.rowBytes, space: space, bitmapInfo: f.bitmapInfo, provider: p, decode: f.decode, shouldInterpolate: true, intent: f.renderingIntent) else { return nil }
    if flags & UInt32(kvImageNoAllocate) != 0 { if let done { done(user, b.data) } else { b.free() } }
    error?.pointee = 0
    return .passRetained(i)
}
public func vImageCopyBuffer(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ size: Int, _ flags: vImage_Flags) -> vImage_Error {
    over(s, d) { a, b, w in memmove(b, a, w * size) }
}

// MARK: Px by px

/// Row by row, for as many as the result has.
@inline(__always) private func over(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ f: (UnsafeMutablePointer<UInt8>, UnsafeMutablePointer<UInt8>, Int) -> Void) -> vImage_Error {
    let s = s.pointee, d = d.pointee
    guard s.data != nil, d.data != nil else { return kvImageNullPointerArgument }
    guard s.w >= d.w, s.h >= d.h else { return kvImageRoiLargerThanInputBuffer }
    for y in 0..<d.h { f(s.row(y), d.row(y), d.w) }
    return 0
}
private func clip(_ v: Int) -> UInt8 { UInt8(max(0, min(255, v))) }
private func over255(_ v: Int) -> Int { (v + 127) / 255 }

private func multiply(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, alpha: Int) -> vImage_Error {
    over(s, d) { a, b, w in for x in 0..<w { let p = a + 4 * x, q = b + 4 * x, k = Int(p[alpha]); for c in 0..<4 { q[c] = c == alpha ? p[c] : UInt8(over255(Int(p[c]) * k)) } } }
}
private func divide(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, alpha: Int) -> vImage_Error {
    over(s, d) { a, b, w in for x in 0..<w { let p = a + 4 * x, q = b + 4 * x, k = Int(p[alpha]); for c in 0..<4 { q[c] = c == alpha ? p[c] : k == 0 ? 0 : clip((Int(p[c]) * 255 + k / 2) / k) } } }
}
public func vImagePremultiplyData_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { multiply(s, d, alpha: 0) }
public func vImagePremultiplyData_RGBA8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { multiply(s, d, alpha: 3) }
public func vImagePremultiplyData_BGRA8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { multiply(s, d, alpha: 3) }
public func vImageUnpremultiplyData_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { divide(s, d, alpha: 0) }
public func vImageUnpremultiplyData_RGBA8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { divide(s, d, alpha: 3) }
public func vImageUnpremultiplyData_BGRA8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { divide(s, d, alpha: 3) }

public func vImagePermuteChannels_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ map: UnsafePointer<UInt8>, _ flags: vImage_Flags) -> vImage_Error {
    let m = (0..<4).map { Int(map[$0]) }
    guard m.allSatisfy({ $0 < 4 }) else { return kvImageInvalidParameter }
    return over(s, d) { a, b, w in for x in 0..<w { let p = a + 4 * x, q = b + 4 * x, t = (p[m[0]], p[m[1]], p[m[2]], p[m[3]]); (q[0], q[1], q[2], q[3]) = t } }
}
/// Each px as a row of four, times a matrix.
public func vImageMatrixMultiply_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ m: UnsafePointer<Int16>, _ divisor: Int32, _ before: UnsafePointer<Int16>?, _ after: UnsafePointer<Int32>?, _ flags: vImage_Flags) -> vImage_Error {
    guard divisor != 0 else { return kvImageInvalidParameter }
    let m = (0..<16).map { Int(m[$0]) }, pre = (0..<4).map { Int(before?[$0] ?? 0) }, post = (0..<4).map { Int(after?[$0] ?? 0) + Int(divisor) / 2 }, by = Int(divisor)
    return over(s, d) { a, b, w in
        for x in 0..<w {
            let p = a + 4 * x, q = b + 4 * x, v0 = Int(p[0]) + pre[0], v1 = Int(p[1]) + pre[1], v2 = Int(p[2]) + pre[2], v3 = Int(p[3]) + pre[3]
            for c in 0..<4 { let t = v0 * m[c] + v1 * m[4 + c] + v2 * m[8 + c] + v3 * m[12 + c] + post[c]; q[c] = clip(Int((Double(t) / Double(by)).rounded(.down))) }
        }
    }
}
public func vImageTableLookUp_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ a: UnsafePointer<UInt8>?, _ r: UnsafePointer<UInt8>?, _ g: UnsafePointer<UInt8>?, _ b: UnsafePointer<UInt8>?, _ flags: vImage_Flags) -> vImage_Error {
    let t = [a, r, g, b]
    return over(s, d) { p, q, w in for x in 0..<4 * w { q[x] = t[x & 3].map { $0[Int(p[x])] } ?? p[x] } }
}
public func vImageTableLookUp_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ t: UnsafePointer<UInt8>, _ flags: vImage_Flags) -> vImage_Error { over(s, d) { p, q, w in for x in 0..<w { q[x] = t[Int(p[x])] } } }
/// One picture over another; the numbers of both are multiplied by what they cover.
public func vImagePremultipliedAlphaBlend_ARGB8888(_ top: UnsafePointer<vImage_Buffer>, _ under: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { over(top, under, d, 0) }
public func vImagePremultipliedAlphaBlend_RGBA8888(_ top: UnsafePointer<vImage_Buffer>, _ under: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { over(top, under, d, 3) }
public func vImagePremultipliedAlphaBlend_BGRA8888(_ top: UnsafePointer<vImage_Buffer>, _ under: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { over(top, under, d, 3) }
private func over(_ top: UnsafePointer<vImage_Buffer>, _ under: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ alpha: Int) -> vImage_Error {
    let t = top.pointee, u = under.pointee, d = d.pointee
    guard min(t.w, u.w) >= d.w, min(t.h, u.h) >= d.h else { return kvImageRoiLargerThanInputBuffer }
    for y in 0..<d.h { let p = t.row(y), q = u.row(y), o = d.row(y); for x in 0..<d.w { let i = 4 * x, k = 255 - Int(p[i + alpha]); for c in 0..<4 { o[i + c] = clip(Int(p[i + c]) + over255(Int(q[i + c]) * k)) } } }
    return 0
}
public func vImageBufferFill_ARGB8888(_ d: UnsafePointer<vImage_Buffer>, _ color: UnsafePointer<UInt8>, _ flags: vImage_Flags) -> vImage_Error { let d = d.pointee; for y in 0..<d.h { let q = d.row(y); for x in 0..<4 * d.w { q[x] = color[x & 3] } }; return 0 }

// MARK: Turned around

private func turned(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ n: Int, _ from: (Int, Int) -> (Int, Int), back: [UInt8] = [0, 0, 0, 0]) -> vImage_Error {
    let s = s.pointee, d = d.pointee
    guard s.data != d.data else { return kvImageOutOfPlaceOperationRequired }
    for y in 0..<d.h { let q = d.row(y); for x in 0..<d.w { let (u, v) = from(x, y); for c in 0..<n { q[n * x + c] = u < 0 || v < 0 || u >= s.w || v >= s.h ? back[c] : s.row(v)[n * u + c] } } }
    return 0
}
public func vImageHorizontalReflect_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { let w = s.pointee.w; return turned(s, d, 4) { x, y in (w - 1 - x, y) } }
public func vImageVerticalReflect_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { let h = s.pointee.h; return turned(s, d, 4) { x, y in (x, h - 1 - y) } }
public func vImageHorizontalReflect_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { let w = s.pointee.w; return turned(s, d, 1) { x, y in (w - 1 - x, y) } }
public func vImageVerticalReflect_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { let h = s.pointee.h; return turned(s, d, 1) { x, y in (x, h - 1 - y) } }
/// Quarters against the clock, around the middles of both.
private func quarters(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ n: Int, _ turn: UInt8, _ back: [UInt8]) -> vImage_Error {
    let sw = s.pointee.w, sh = s.pointee.h, dw = d.pointee.w, dh = d.pointee.h
    guard turn < 4 else { return kvImageInvalidParameter }
    return turned(s, d, n, { x, y in
        let u = 2 * x + 1 - dw, v = 2 * y + 1 - dh, (a, b) = switch turn { case 0: (u, v); case 1: (-v, u); case 2: (-u, -v); default: (v, -u) }
        return ((a + sw - 1) >> 1, (b + sh - 1) >> 1)
    }, back: back)
}
public func vImageRotate90_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ turn: UInt8, _ back: UnsafePointer<UInt8>, _ flags: vImage_Flags) -> vImage_Error { quarters(s, d, 4, turn, (0..<4).map { back[$0] }) }
public func vImageRotate90_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ turn: UInt8, _ back: Pixel_8, _ flags: vImage_Flags) -> vImage_Error { quarters(s, d, 1, turn, [back]) }

// MARK: Around each px

/// Where a kernel of so many px looks for each place along a line: -1 is beyond the edge.
private func places(_ count: Int, _ off: Int, _ size: Int, _ all: Int, _ flags: Int) -> [Int] {
    (0..<count + size - 1).map { let p = $0 + off - size / 2; return p >= 0 && p < all ? p : flags & kvImageEdgeExtend != 0 ? max(0, min(all - 1, p)) : -1 }
}
private func edges(_ flags: vImage_Flags) -> Bool { [kvImageCopyInPlace, kvImageBackgroundColorFill, kvImageEdgeExtend, kvImageTruncateKernel].filter { Int(flags) & $0 != 0 }.count == 1 }
/// The same weights along both ways. `box`: all weigh the same, which is made by adding what comes and taking off what goes.
private func around(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ n: Int, _ dx: vImagePixelCount, _ dy: vImagePixelCount, _ kh: UInt32, _ kw: UInt32, tent: Bool, _ back: [UInt8], _ flags: vImage_Flags) -> vImage_Error {
    let s = s.pointee, d = d.pointee, f = Int(flags), kw = Int(kw), kh = Int(kh), w = d.w, h = d.h
    guard kw & 1 == 1, kh & 1 == 1 else { return kvImageInvalidKernelSize }
    guard edges(flags) else { return kvImageInvalidEdgeStyle }
    if f & kvImageGetTempBufferSize != 0 { return 0 }
    guard s.data != nil, d.data != nil else { return kvImageNullPointerArgument }
    guard Int(dx) + w <= s.w, Int(dy) + h <= s.h else { return kvImageRoiLargerThanInputBuffer }
    if w == 0 || h == 0 { return 0 }
    let xs = places(w, Int(dx), kw, s.w, f), ys = places(h, Int(dy), kh, s.h, f), cut = f & kvImageTruncateKernel != 0, copy = f & kvImageCopyInPlace != 0, keep = f & kvImageLeaveAlphaUnchanged != 0 && n == 4
    func weight(_ i: Int, _ k: Int) -> Int { tent ? min(i + 1, k - i) : 1 }
    // Sums along each column of what the kernel sees now, and how much of the kernel that is.
    let wide = xs.count, sums = UnsafeMutablePointer<Int>.allocate(capacity: n * wide)
    sums.initialize(repeating: 0, count: n * wide)
    defer { sums.deallocate() }
    func add(_ y: Int, _ k: Int) {
        if y < 0 { for i in 0..<wide { for c in 0..<n { sums[n * i + c] += k * Int(back[c]) } }; return }
        let r = s.row(y)
        for i in 0..<wide { let x = xs[i]; if x < 0 { for c in 0..<n { sums[n * i + c] += k * Int(back[c]) } } else { for c in 0..<n { sums[n * i + c] += k * Int(r[n * x + c]) } } }
    }
    let tall = (0..<kh).reduce(0) { $0 + weight($1, kh) }, long = (0..<kw).reduce(0) { $0 + weight($1, kw) }
    for y in 0..<h {
        if tent || y == 0 { sums.update(repeating: 0, count: n * wide); for k in 0..<kh { add(ys[y + k], weight(k, kh)) } } else { add(ys[y - 1], -1); add(ys[y + kh - 1], 1) }
        let q = d.row(y), own = s.row(y + Int(dy)) + n * Int(dx), seen = cut ? (0..<kh).reduce(0) { $0 + (ys[y + $1] < 0 ? 0 : weight($1, kh)) } : tall, off = copy && (ys[y] < 0 || ys[y + kh - 1] < 0)
        for c in 0..<n {
            var t = 0
            if !tent { for k in 0..<kw { t += sums[n * k + c] } }
            for x in 0..<w {
                if tent { t = 0; for k in 0..<kw { t += weight(k, kw) * sums[n * (x + k) + c] } } else if x > 0 { t += sums[n * (x + kw - 1) + c] - sums[n * (x - 1) + c] }
                let of = seen * (cut ? (0..<kw).reduce(0) { $0 + (xs[x + $1] < 0 ? 0 : weight($1, kw)) } : long)
                q[n * x + c] = keep && c == 0 || copy && (off || xs[x] < 0 || xs[x + kw - 1] < 0) ? own[n * x + c] : clip((t + of / 2) / max(1, of))
            }
        }
    }
    return 0
}
private func four(_ p: UnsafePointer<UInt8>?, _ flags: vImage_Flags) -> [UInt8] { p == nil || Int(flags) & kvImageBackgroundColorFill == 0 ? [0, 0, 0, 0] : (0..<4).map { p![$0] } }
public func vImageBoxConvolve_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ h: UInt32, _ w: UInt32, _ back: UnsafePointer<UInt8>!, _ flags: vImage_Flags) -> vImage_Error { around(s, d, 4, x, y, h, w, tent: false, four(back, flags), flags) }
public func vImageBoxConvolve_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ h: UInt32, _ w: UInt32, _ back: Pixel_8, _ flags: vImage_Flags) -> vImage_Error { around(s, d, 1, x, y, h, w, tent: false, [back], flags) }
public func vImageTentConvolve_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ h: UInt32, _ w: UInt32, _ back: UnsafePointer<UInt8>!, _ flags: vImage_Flags) -> vImage_Error { around(s, d, 4, x, y, h, w, tent: true, four(back, flags), flags) }
public func vImageTentConvolve_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ h: UInt32, _ w: UInt32, _ back: Pixel_8, _ flags: vImage_Flags) -> vImage_Error { around(s, d, 1, x, y, h, w, tent: true, [back], flags) }

private func convolve(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ n: Int, _ dx: vImagePixelCount, _ dy: vImagePixelCount, _ k: UnsafePointer<Int16>?, _ kh: UInt32, _ kw: UInt32, _ divisor: Int32, _ back: [UInt8], _ flags: vImage_Flags) -> vImage_Error {
    let s = s.pointee, d = d.pointee, f = Int(flags), kw = Int(kw), kh = Int(kh), by = divisor == 0 ? 1 : Int(divisor)
    guard let k else { return kvImageNullPointerArgument }
    guard kw & 1 == 1, kh & 1 == 1 else { return kvImageInvalidKernelSize }
    guard edges(flags) else { return kvImageInvalidEdgeStyle }
    if f & kvImageGetTempBufferSize != 0 { return 0 }
    guard Int(dx) + d.w <= s.w, Int(dy) + d.h <= s.h else { return kvImageRoiLargerThanInputBuffer }
    let xs = places(d.w, Int(dx), kw, s.w, f), ys = places(d.h, Int(dy), kh, s.h, f), copy = f & kvImageCopyInPlace != 0, cut = f & kvImageTruncateKernel != 0, keep = f & kvImageLeaveAlphaUnchanged != 0 && n == 4
    let whole = (0..<kw * kh).reduce(0) { $0 + Int(k[$1]) }
    for y in 0..<d.h {
        let q = d.row(y), own = s.row(y + Int(dy)) + n * Int(dx)
        for x in 0..<d.w {
            for c in 0..<n {
                if keep && c == 0 || copy && (xs[x] < 0 || xs[x + kw - 1] < 0 || ys[y] < 0 || ys[y + kh - 1] < 0) { q[n * x + c] = own[n * x + c]; continue }
                var t = 0, seen = 0
                for j in 0..<kh { let v = ys[y + j]; for i in 0..<kw { let u = xs[x + i], m = Int(k[j * kw + i]); if u < 0 || v < 0 { if !cut { t += m * Int(back[c]) } } else { t += m * Int(s.row(v)[n * u + c]); seen += m } } }
                if cut && seen != 0 && seen != whole { t = t * whole / seen }
                q[n * x + c] = clip(Int((Double(t) / Double(by)).rounded()))
            }
        }
    }
    return 0
}
public func vImageConvolve_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ k: UnsafePointer<Int16>!, _ h: UInt32, _ w: UInt32, _ divisor: Int32, _ back: UnsafePointer<UInt8>!, _ flags: vImage_Flags) -> vImage_Error { convolve(s, d, 4, x, y, k, h, w, divisor, four(back, flags), flags) }
public func vImageConvolve_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ k: UnsafePointer<Int16>!, _ h: UInt32, _ w: UInt32, _ divisor: Int32, _ back: Pixel_8, _ flags: vImage_Flags) -> vImage_Error { convolve(s, d, 1, x, y, k, h, w, divisor, [back], flags) }

/// The lightest or the darkest that is around each px; what the kernel has there makes one count for less.
private func most(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ n: Int, _ dx: vImagePixelCount, _ dy: vImagePixelCount, _ k: UnsafePointer<UInt8>?, _ kh: vImagePixelCount, _ kw: vImagePixelCount, _ flags: vImage_Flags, lightest: Bool) -> vImage_Error {
    let s = s.pointee, d = d.pointee, f = Int(flags), kw = Int(kw), kh = Int(kh), dx = Int(dx), dy = Int(dy), side = lightest ? 1 : -1, keep = f & kvImageLeaveAlphaUnchanged != 0 && n == 4
    guard kw & 1 == 1, kh & 1 == 1 else { return kvImageInvalidKernelSize }
    if f & kvImageGetTempBufferSize != 0 { return 0 }
    guard s.data != nil, d.data != nil else { return kvImageNullPointerArgument }
    guard dx + d.w <= s.w, dy + d.h <= s.h else { return kvImageRoiLargerThanInputBuffer }
    let middle = k.map { Int($0[kh / 2 * kw + kw / 2]) } ?? 0
    for y in 0..<d.h {
        let q = d.row(y)
        for x in 0..<d.w { for c in 0..<n {
            if keep && c == 0 { q[n * x] = s.row(y + dy)[n * (x + dx)]; continue }
            var best = -1000
            for j in 0..<kh {
                let v = y + dy + j - kh / 2
                guard v >= 0, v < s.h else { continue }
                let p = s.row(v)
                for i in 0..<kw { let u = x + dx + i - kw / 2; if u >= 0, u < s.w { best = max(best, side * Int(p[n * u + c]) - (k.map { Int($0[j * kw + i]) } ?? 0)) } }
            }
            q[n * x + c] = clip(side * (best + middle))
        } }
    }
    return 0
}
public func vImageMax_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ h: vImagePixelCount, _ w: vImagePixelCount, _ flags: vImage_Flags) -> vImage_Error { most(s, d, 4, x, y, nil, h, w, flags, lightest: true) }
public func vImageMin_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ h: vImagePixelCount, _ w: vImagePixelCount, _ flags: vImage_Flags) -> vImage_Error { most(s, d, 4, x, y, nil, h, w, flags, lightest: false) }
public func vImageDilate_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ x: vImagePixelCount, _ y: vImagePixelCount, _ k: UnsafePointer<UInt8>!, _ h: vImagePixelCount, _ w: vImagePixelCount, _ flags: vImage_Flags) -> vImage_Error { most(s, d, 4, x, y, k, h, w, flags, lightest: true) }
public func vImageErode_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ x: vImagePixelCount, _ y: vImagePixelCount, _ k: UnsafePointer<UInt8>!, _ h: vImagePixelCount, _ w: vImagePixelCount, _ flags: vImage_Flags) -> vImage_Error { most(s, d, 4, x, y, k, h, w, flags, lightest: false) }
public func vImageMax_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ h: vImagePixelCount, _ w: vImagePixelCount, _ flags: vImage_Flags) -> vImage_Error { most(s, d, 1, x, y, nil, h, w, flags, lightest: true) }
public func vImageMin_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ x: vImagePixelCount, _ y: vImagePixelCount, _ h: vImagePixelCount, _ w: vImagePixelCount, _ flags: vImage_Flags) -> vImage_Error { most(s, d, 1, x, y, nil, h, w, flags, lightest: false) }
public func vImageDilate_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ x: vImagePixelCount, _ y: vImagePixelCount, _ k: UnsafePointer<UInt8>!, _ h: vImagePixelCount, _ w: vImagePixelCount, _ flags: vImage_Flags) -> vImage_Error { most(s, d, 1, x, y, k, h, w, flags, lightest: true) }
public func vImageErode_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ x: vImagePixelCount, _ y: vImagePixelCount, _ k: UnsafePointer<UInt8>!, _ h: vImagePixelCount, _ w: vImagePixelCount, _ flags: vImage_Flags) -> vImage_Error { most(s, d, 1, x, y, k, h, w, flags, lightest: false) }

// MARK: Other sizes

/// What each px of a line is made of, by Lanczos: three of the smaller picture's px to each side, or five.
private func weights(_ from: Int, _ to: Int, _ lobes: Float) -> [(first: Int, all: [Float])] {
    let k = Float(from) / Float(to), wide = max(1, k), reach = lobes * wide
    func sinc(_ x: Float) -> Float { x == 0 ? 1 : sin(.pi * x) / (.pi * x) }
    return (0..<to).map { i in
        let m = (Float(i) + 0.5) * k - 0.5, a = Int((m - reach).rounded(.up)), b = Int((m + reach).rounded(.down))
        let all = (a...max(a, b)).map { j in let t = (Float(j) - m) / wide; return abs(t) >= lobes ? 0 : sinc(t) * sinc(t / lobes) }, sum = all.reduce(0, +)
        return (a, all.map { $0 / sum })
    }
}
private func scale<A>(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ n: Int, _ flags: vImage_Flags, _ read: (A) -> Float, _ write: (Float) -> A) -> vImage_Error {
    let s = s.pointee, d = d.pointee
    if Int(flags) & kvImageGetTempBufferSize != 0 { return 0 }
    guard s.data != nil, d.data != nil else { return kvImageNullPointerArgument }
    if s.w == 0 || s.h == 0 || d.w == 0 || d.h == 0 { return 0 }
    let lobes: Float = Int(flags) & kvImageHighQualityResampling != 0 ? 5 : 3, across = weights(s.w, d.w, lobes), down = weights(s.h, d.h, lobes), wide = n * d.w
    let mid = UnsafeMutablePointer<Float>.allocate(capacity: wide * s.h), line = UnsafeMutablePointer<Float>.allocate(capacity: wide)
    defer { mid.deallocate(); line.deallocate() }
    for y in 0..<s.h { let p = UnsafeMutableRawPointer(s.row(y)).assumingMemoryBound(to: A.self), q = mid + y * wide; for x in 0..<d.w { let (a, all) = across[x]; for c in 0..<n { var t: Float = 0; for i in 0..<all.count { t += all[i] * read(p[n * max(0, min(s.w - 1, a + i)) + c]) }; q[n * x + c] = t } } }
    for y in 0..<d.h {
        let (a, all) = down[y], q = UnsafeMutableRawPointer(d.row(y)).assumingMemoryBound(to: A.self)
        line.initialize(repeating: 0, count: wide)
        for i in 0..<all.count { let r = mid + max(0, min(s.h - 1, a + i)) * wide, k = all[i]; for x in 0..<wide { line[x] += k * r[x] } }
        for x in 0..<wide { q[x] = write(line[x]) }
    }
    return 0
}
public func vImageScale_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ flags: vImage_Flags) -> vImage_Error { scale(s, d, 4, flags, { (v: UInt8) in Float(v) }) { UInt8(max(0, min(255, $0.rounded()))) } }
public func vImageScale_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ flags: vImage_Flags) -> vImage_Error { scale(s, d, 1, flags, { (v: UInt8) in Float(v) }) { UInt8(max(0, min(255, $0.rounded()))) } }
public func vImageScale_PlanarF(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ flags: vImage_Flags) -> vImage_Error { scale(s, d, 1, flags, { (v: Float) in v }) { $0 } }
public func vImageScale_ARGBFFFF(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ temp: UnsafeMutableRawPointer!, _ flags: vImage_Flags) -> vImage_Error { scale(s, d, 4, flags, { (v: Float) in v }) { $0 } }

// MARK: How often each number is there

private func counted(_ s: vImage_Buffer, _ n: Int, _ c: Int) -> [UInt] { var all = [UInt](repeating: 0, count: 256); for y in 0..<s.h { let p = s.row(y); for x in 0..<s.w { all[Int(p[n * x + c])] += 1 } }; return all }
public func vImageHistogramCalculation_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ h: UnsafeMutablePointer<vImagePixelCount>, _ flags: vImage_Flags) -> vImage_Error { for (i, v) in counted(s.pointee, 1, 0).enumerated() { h[i] = v }; return 0 }
public func vImageHistogramCalculation_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ h: UnsafeMutablePointer<UnsafeMutablePointer<vImagePixelCount>?>, _ flags: vImage_Flags) -> vImage_Error { for c in 0..<4 { if let to = h[c] { for (i, v) in counted(s.pointee, 4, c).enumerated() { to[i] = v } } }; return 0 }
private func changed(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ n: Int, _ flags: vImage_Flags, _ f: ([UInt]) -> [UInt8]) -> vImage_Error {
    let keep = n == 4 && Int(flags) & kvImageLeaveAlphaUnchanged != 0, t = (0..<n).map { c in keep && c == 0 ? (0...255).map { UInt8($0) } : f(counted(s.pointee, n, c)) }
    return over(s, d) { p, q, w in for x in 0..<w { for c in 0..<n { q[n * x + c] = t[c][Int(p[n * x + c])] } } }
}
/// The darkest is 0 from now on and the lightest 255.
private func stretched(_ h: [UInt]) -> [UInt8] { let a = h.firstIndex { $0 > 0 } ?? 0, b = h.lastIndex { $0 > 0 } ?? 255; return (0..<256).map { b > a ? clip((($0 - a) * 255 + (b - a) / 2) / (b - a)) : UInt8($0) } }
private func evened(_ h: [UInt]) -> [UInt8] { let all = Int(h.reduce(0, +)), first = Int(h.first { $0 > 0 } ?? 0); var sum = 0; return h.map { sum += Int($0); return all > first ? clip(((sum - first) * 255 + (all - first) / 2) / (all - first)) : 0 } }
public func vImageContrastStretch_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { changed(s, d, 1, flags, stretched) }
public func vImageContrastStretch_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { changed(s, d, 4, flags, stretched) }
/// So many of a hundred are as dark as can be, and so many as light.
private func ended(_ h: [UInt], _ low: UInt32, _ high: UInt32) -> [UInt8] {
    let all = h.reduce(0, +)
    var a = 0, b = 255, n = h[0], m = h[255]
    while a < 255, n * 100 <= all * UInt(low) { a += 1; n += h[a] }
    while b > a, m * 100 <= all * UInt(high) { b -= 1; m += h[b] }
    return (0..<256).map { b > a ? clip((($0 - a) * 255 + (b - a) / 2) / (b - a)) : UInt8($0) }
}
public func vImageEndsInContrastStretch_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ low: UInt32, _ high: UInt32, _ flags: vImage_Flags) -> vImage_Error { changed(s, d, 1, flags) { ended($0, low, high) } }
public func vImageEndsInContrastStretch_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ low: UnsafePointer<UInt32>, _ high: UnsafePointer<UInt32>, _ flags: vImage_Flags) -> vImage_Error {
    var c = -1
    return changed(s, d, 4, flags) { c += 1; return ended($0, low[c], high[c]) }
}
public func vImageEqualization_Planar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { changed(s, d, 1, flags, evened) }
public func vImageEqualization_ARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { changed(s, d, 4, flags, evened) }

// MARK: Kinds of px

private func converted<A, B>(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ each: Int = 1, _ f: (A) -> B) -> vImage_Error {
    over(s, d) { p, q, w in
        let a = UnsafeRawPointer(p).assumingMemoryBound(to: A.self), b = UnsafeMutableRawPointer(q).assumingMemoryBound(to: B.self)
        // In the same place a larger kind is written from the end.
        if MemoryLayout<B>.size > MemoryLayout<A>.size { for x in (0..<w * each).reversed() { b[x] = f(a[x]) } } else { for x in 0..<w * each { b[x] = f(a[x]) } }
    }
}
public func vImageConvert_Planar16FtoPlanarF(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { converted(s, d) { (v: Float16) in Float(v) } }
public func vImageConvert_PlanarFtoPlanar16F(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { converted(s, d) { (v: Float) in Float16(v) } }
public func vImageConvert_Planar8toPlanarF(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ most: Pixel_F, _ least: Pixel_F, _ flags: vImage_Flags) -> vImage_Error { converted(s, d) { (v: UInt8) in Float(v) * (most - least) / 255 + least } }
public func vImageConvert_PlanarFtoPlanar8(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ most: Pixel_F, _ least: Pixel_F, _ flags: vImage_Flags) -> vImage_Error { converted(s, d) { (v: Float) in UInt8(max(0, min(255, ((v - least) * 255 / (most - least)).rounded()))) } }
public func vImageConvert_16UToF(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ offset: Float, _ scale: Float, _ flags: vImage_Flags) -> vImage_Error { converted(s, d) { (v: UInt16) in Float(v) * scale + offset } }
public func vImageConvert_ARGB8888toPlanar8(_ s: UnsafePointer<vImage_Buffer>, _ a: UnsafePointer<vImage_Buffer>, _ r: UnsafePointer<vImage_Buffer>, _ g: UnsafePointer<vImage_Buffer>, _ b: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error {
    for (c, d) in [a, r, g, b].enumerated() { let e = over(s, d) { p, q, w in for x in 0..<w { q[x] = p[4 * x + c] } }; if e != 0 { return e } }
    return 0
}
public func vImageConvert_Planar8toARGB8888(_ a: UnsafePointer<vImage_Buffer>, _ r: UnsafePointer<vImage_Buffer>, _ g: UnsafePointer<vImage_Buffer>, _ b: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error {
    for (c, s) in [a, r, g, b].enumerated() { let e = over(s, d) { p, q, w in for x in 0..<w { q[4 * x + c] = p[x] } }; if e != 0 { return e } }
    return 0
}
private func without(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ m: [Int]) -> vImage_Error { over(s, d) { p, q, w in for x in 0..<w { let t = (p[4 * x + m[0]], p[4 * x + m[1]], p[4 * x + m[2]]); (q[3 * x], q[3 * x + 1], q[3 * x + 2]) = t } } }
public func vImageConvert_RGBA8888toRGB888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { without(s, d, [0, 1, 2]) }
public func vImageConvert_ARGB8888toRGB888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { without(s, d, [1, 2, 3]) }
public func vImageConvert_BGRA8888toRGB888(_ s: UnsafePointer<vImage_Buffer>, _ d: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { without(s, d, [2, 1, 0]) }
/// Of one opacity, or each its own; `first` is where that goes.
private func with(_ s: UnsafePointer<vImage_Buffer>, _ alphas: UnsafePointer<vImage_Buffer>?, _ alpha: UInt8, _ d: UnsafePointer<vImage_Buffer>, _ multiplied: Bool, _ m: [Int], _ at: Int) -> vImage_Error {
    let s = s.pointee, d = d.pointee
    guard s.w >= d.w, s.h >= d.h else { return kvImageRoiLargerThanInputBuffer }
    for y in 0..<d.h { let p = s.row(y), q = d.row(y); for x in 0..<d.w { let a = alphas?.pointee.row(y)[x] ?? alpha; for c in 0..<3 { let v = p[3 * x + c]; q[4 * x + m[c]] = multiplied ? UInt8(over255(Int(v) * Int(a))) : v }; q[4 * x + at] = a } }
    return 0
}
public func vImageConvert_RGB888toRGBA8888(_ s: UnsafePointer<vImage_Buffer>, _ alphas: UnsafePointer<vImage_Buffer>!, _ alpha: Pixel_8, _ d: UnsafePointer<vImage_Buffer>, _ multiplied: Bool, _ flags: vImage_Flags) -> vImage_Error { with(s, alphas, alpha, d, multiplied, [0, 1, 2], 3) }
public func vImageConvert_RGB888toARGB8888(_ s: UnsafePointer<vImage_Buffer>, _ alphas: UnsafePointer<vImage_Buffer>!, _ alpha: Pixel_8, _ d: UnsafePointer<vImage_Buffer>, _ multiplied: Bool, _ flags: vImage_Flags) -> vImage_Error { with(s, alphas, alpha, d, multiplied, [1, 2, 3], 0) }
public func vImageConvert_RGB888toBGRA8888(_ s: UnsafePointer<vImage_Buffer>, _ alphas: UnsafePointer<vImage_Buffer>!, _ alpha: Pixel_8, _ d: UnsafePointer<vImage_Buffer>, _ multiplied: Bool, _ flags: vImage_Flags) -> vImage_Error { with(s, alphas, alpha, d, multiplied, [2, 1, 0], 3) }
