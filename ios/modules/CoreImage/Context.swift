import CoreGraphics
import ImageIO
@_spi(Modules) import Metal

/// What a space has for light, and light for what it has: numbers that aren't multiplied by how much they cover. Without a space they are light.
struct Numbers: @unchecked Sendable {
    private let space: CGColorSpace?, wide: Bool, curve: Int
    init(_ s: CGColorSpace?) {
        let n = (s?.name as String? ?? "").replacingOccurrences(of: "kCGColorSpace", with: "")
        (space, wide) = (s, n.contains("DisplayP3"))
        curve = s == nil || n.contains("Linear") && (wide || n.contains("SRGB") || n.contains("GenericRGB")) ? 0 : n.hasSuffix("SRGB") || n.hasSuffix("DeviceRGB") || n.hasSuffix("DisplayP3") || s?.model == .monochrome ? 1 : s?.model == .rgb ? 2 : 1
    }
    var isLight: Bool { !wide && curve == 0 }
    /// As files have them.
    var isUsual: Bool { !wide && curve == 1 }
    func isSame(as o: Numbers) -> Bool { isLight && o.isLight || isUsual && o.isUsual || space != nil && space?.name != nil && space?.name == o.space?.name }
    private static let light = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static func turned(_ c: Four, _ a: CGColorSpace, _ b: CGColorSpace) -> Four? {
        guard let p = CGColor(colorSpace: a, components: [CGFloat(c.x), CGFloat(c.y), CGFloat(c.z), 1])?.converted(to: b, intent: .defaultIntent, options: nil)?.components, p.count > 2 else { return nil }
        return Four(Float(p[0]), Float(p[1]), Float(p[2]), c.w)
    }
    func from(light c: Four) -> Four {
        if isLight { return c }
        if curve == 2 { return Self.turned(c, Self.light, space!) ?? c }
        var o = wide ? Four(0.822462, 0.033194, 0.017083, 0) * c.x + Four(0.177538, 0.966806, 0.072397, 0) * c.y + Four(0, 0, 0.91052, 0) * c.z : c
        if curve == 1 { o = Four(Light.curve(o.x), Light.curve(o.y), Light.curve(o.z), 0) }
        o.w = c.w
        return o
    }
    func light(of c: Four) -> Four {
        if isLight { return c }
        if curve == 2 { return Self.turned(c, space!, Self.light) ?? c }
        var o = curve == 1 ? Four(Light.quick(c.x), Light.quick(c.y), Light.quick(c.z), 0) : c
        if wide { o = Four(1.22494, -0.042057, -0.019638, 0) * o.x + Four(-0.22494, 1.042057, -0.078636, 0) * o.y + Four(0, 0, 1.098274, 0) * o.z }
        o.w = c.w
        return o
    }
}

/// Makes pictures of what was only said so far.
public final class CIContext: NSObject, @unchecked Sendable {
    /// The numbers that it works with: those of the files, if it was told of no space at all.
    private let work: Numbers?, working: CGColorSpace?, output: CGColorSpace?, paper: CGContext?
    public let workingFormat: CIFormat
    private let unable: String?
    public convenience init(options: [CIContextOption: Any]? = nil) { self.init(options, nil) }
    public convenience init(cgContext c: CGContext, options: [CIContextOption: Any]? = nil) { self.init(options, c) }
    private init(_ o: [CIContextOption: Any]?, _ c: CGContext?) {
        let asked = o?[.workingColorSpace] as AnyObject?
        working = asked is NSNull ? nil : asked as? CGColorSpace ?? CGColorSpace(name: CGColorSpace.extendedLinearSRGB)
        (work, output, paper) = (asked is NSNull ? nil : Numbers(working), (o?[.outputColorSpace] as AnyObject?) as? CGColorSpace, c)
        workingFormat = o?[.workingFormat] as? CIFormat ?? .RGBAh
        unable = working.map { $0.model != .rgb } == true ? "Core Image working in a space that isn't of red, green and blue" : ![.RGBAh, .RGBAf].contains(workingFormat) ? "Core Image working with px of the format \(workingFormat.rawValue)" : o?[.outputPremultiplied] as? Bool == false ? "px from Core Image that aren't multiplied by their opacity" : nil
    }
    public convenience override init() { self.init(nil, nil) }
    public var workingColorSpace: CGColorSpace? { working }
    public func inputImageMaximumSize() -> CGSize { CGSize(width: 8192, height: 8192) }
    public func outputImageMaximumSize() -> CGSize { CGSize(width: 8192, height: 8192) }
    public func clearCaches() {}
    public func reclaimResources() {}

    /// Rows from the top down, in parts that don't take much memory unless a step looks far around itself.
    private func make(_ i: CIImage, _ b: Box, _ row: (Int, UnsafeMutablePointer<Four>) -> Void) {
        if let unable { unready(unable) }
        let k = Render(work, i), high = i.reach > 100 ? b.height : 256
        var top = b.y1
        while top > b.y0 {
            let c = Box(x0: b.x0, y0: max(b.y0, top - high), x1: b.x1, y1: top), p = k.paint(i, c)
            for y in stride(from: c.y1 - 1, through: c.y0, by: -1) { row(b.y1 - 1 - y, p.row(y)) }
            top = c.y0
        }
    }
    private func write(_ i: CIImage, _ b: Box, _ f: CIFormat, _ s: CGColorSpace?, _ to: UnsafeMutableRawPointer, _ stride: Int) {
        let asked = Numbers(s), asIs = work == nil || s == nil || work!.isSame(as: asked), w = b.width, area = b
        func out(_ c: Four) -> Four { asIs ? c : asked.from(light: work!.light(of: c)) }
        func each(_ put: @escaping (UnsafeMutableRawPointer, Int, Four) -> Void) { make(i, b) { y, p in let r = to + y * stride; for x in 0..<w { let a = max(0, p[x].w), c = out(straight(p[x])); var o = c * a; o.w = a; put(r, x, o) } } }
        func byte(_ v: Float) -> UInt8 { UInt8(max(0, min(1, v)) * 255 + 0.5) }
        /// Half as exact: what doesn't fit is cut off, and nothing rounded up.
        func half(_ v: Float) -> UInt16 { let h = Float16(v); return abs(Float(h)) > abs(v) ? h.bitPattern - 1 : h.bitPattern }
        func word(_ v: Float) -> UInt16 { UInt16(max(0, min(1, v)) * 65_535 + 0.5) }
        func light(_ c: Four) -> Float { c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722 }
        /// Bytes at these places of four.
        func bytes(_ r: Int, _ g: Int, _ b: Int, _ a: Int, _ solid: Bool) {
            guard !asIs, asked.isUsual, work!.isLight else { each { p, x, c in let q = (p + 4 * x).assumingMemoryBound(to: UInt8.self); (q[r], q[g], q[b], q[a]) = (byte(c.x), byte(c.y), byte(c.z), solid ? 255 : byte(c.w)) }; return }
            make(i, area) { y, p in
                let q = (to + y * stride).assumingMemoryBound(to: UInt8.self)
                Light.back.withUnsafeBufferPointer { back in
                    func of(_ v: Float) -> Int { Int(max(0, min(1, v)) * 65_535 + 0.5) }
                    for x in 0..<w {
                        let c = p[x], t = q + 4 * x
                        if c.w == 1 { (t[r], t[g], t[b], t[a]) = (back[of(c.x)], back[of(c.y)], back[of(c.z)], 255) } else if c.w <= 0 { (t[r], t[g], t[b], t[a]) = (0, 0, 0, solid ? 255 : 0) } else {
                            let w = c.w, s = c / w
                            (t[r], t[g], t[b], t[a]) = (byte(Light.curve(max(0, min(1, s.x))) * w), byte(Light.curve(max(0, min(1, s.y))) * w), byte(Light.curve(max(0, min(1, s.z))) * w), solid ? 255 : byte(w))
                        }
                    }
                }
            }
        }
        switch f {
        case .RGBA8: bytes(0, 1, 2, 3, false)
        case .RGBX8: bytes(0, 1, 2, 3, true)
        case .BGRA8: bytes(2, 1, 0, 3, false)
        case .ARGB8: bytes(1, 2, 3, 0, false)
        case .ABGR8: bytes(3, 2, 1, 0, false)
        case .L8: each { p, x, c in p.storeBytes(of: byte(light(c)), toByteOffset: x, as: UInt8.self) }
        case .R8: each { p, x, c in p.storeBytes(of: byte(c.x), toByteOffset: x, as: UInt8.self) }
        case .A8: each { p, x, c in p.storeBytes(of: byte(c.w), toByteOffset: x, as: UInt8.self) }
        case .L16: each { p, x, c in p.storeBytes(of: word(light(c)), toByteOffset: 2 * x, as: UInt16.self) }
        case .RGBA16, .RGBX16: each { p, x, c in let q = (p + 8 * x).assumingMemoryBound(to: UInt16.self); (q[0], q[1], q[2], q[3]) = (word(c.x), word(c.y), word(c.z), word(c.w)) }
        case .RGBAf, .RGBXf: each { p, x, c in let q = (p + 16 * x).assumingMemoryBound(to: Float.self); (q[0], q[1], q[2], q[3]) = (c.x, c.y, c.z, c.w) }
        case .RGBAh, .RGBXh: each { p, x, c in let q = (p + 8 * x).assumingMemoryBound(to: UInt16.self); (q[0], q[1], q[2], q[3]) = (half(c.x), half(c.y), half(c.z), half(c.w)) }
        case .Rf: each { p, x, c in p.storeBytes(of: c.x, toByteOffset: 4 * x, as: Float.self) }
        case .Rh: each { p, x, c in p.storeBytes(of: half(c.x), toByteOffset: 2 * x, as: UInt16.self) }
        case .RGf: each { p, x, c in let q = (p + 8 * x).assumingMemoryBound(to: Float.self); (q[0], q[1]) = (c.x, c.y) }
        case .Lf: each { p, x, c in p.storeBytes(of: light(c), toByteOffset: 4 * x, as: Float.self) }
        default: unready("px of the format \(f.rawValue) from Core Image")
        }
    }

    public func createCGImage(_ i: CIImage, from r: CGRect) -> CGImage? { picture(i, r, .RGBA8, output, CGColorSpaceCreateDeviceRGB()) }
    public func createCGImage(_ i: CIImage, from r: CGRect, format: CIFormat, colorSpace: CGColorSpace?) -> CGImage? { picture(i, r, format, colorSpace, colorSpace) }
    public func createCGImage(_ i: CIImage, from r: CGRect, format: CIFormat, colorSpace: CGColorSpace?, deferred: Bool) -> CGImage? { picture(i, r, format, colorSpace, colorSpace) }
    private func picture(_ i: CIImage, _ r: CGRect, _ f: CIFormat, _ s: CGColorSpace?, _ says: CGColorSpace?) -> CGImage? {
        let b = Box(r)
        if b.isEmpty || b.isEndless { return nil }
        let last = CGImageAlphaInfo.premultipliedLast.rawValue, none = CGImageAlphaInfo.noneSkipLast.rawValue, first = CGImageAlphaInfo.premultipliedFirst.rawValue, little = CGBitmapInfo.byteOrder32Little.rawValue, gray = CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!
        let (bits, each, info): (Int, Int, UInt32) = switch f {
        case .RGBA8: (8, 32, last); case .RGBX8: (8, 32, none); case .BGRA8: (8, 32, first | little); case .ARGB8: (8, 32, first); case .ABGR8: (8, 32, last | little)
        case .L8, .R8: (8, 8, 0); case .L16: (16, 16, 0x1000)
        case .RGBA16: (16, 64, last | 0x1000); case .RGBX16: (16, 64, none | 0x1000); case .RGBAh: (16, 64, last | 0x1100); case .RGBAf: (32, 128, last | 0x2100)
        default: unready("a picture of the format \(f.rawValue) from Core Image")
        }
        let row = b.width * each / 8
        var d = Data(count: row * b.height)
        d.withUnsafeMutableBytes { write(i, b, f, s ?? CGColorSpace(name: CGColorSpace.sRGB), $0.baseAddress!, row) }
        guard let p = CGDataProvider(data: d as CFData) else { return nil }
        return CGImage(width: b.width, height: b.height, bitsPerComponent: bits, bitsPerPixel: each, bytesPerRow: row, space: each <= 16 ? gray : says ?? CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: info), provider: p, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
    public func render(_ i: CIImage, toBitmap p: UnsafeMutableRawPointer, rowBytes: Int, bounds: CGRect, format: CIFormat, colorSpace: CGColorSpace?) { let b = Box(bounds); if !b.isEmpty, !b.isEndless { write(i, b, format, colorSpace, p, rowBytes) } }
    public func render(_ i: CIImage, to b: CVPixelBuffer) { render(i, to: b, bounds: CGRect(x: 0, y: 0, width: CVPixelBufferGetWidth(b), height: CVPixelBufferGetHeight(b)), colorSpace: CGColorSpace(name: CGColorSpace.sRGB)) }
    public func render(_ i: CIImage, to b: CVPixelBuffer, bounds: CGRect, colorSpace: CGColorSpace?) {
        let kind = CVPixelBufferGetPixelFormatType(b)
        guard let f = CIFormat(video: kind), let p = CVPixelBufferGetBaseAddress(b) else { unready("drawing with Core Image into frames of video of the kind \(kind)") }
        render(i, toBitmap: p, rowBytes: CVPixelBufferGetBytesPerRow(b), bounds: bounds, format: f, colorSpace: colorSpace)
    }
    /// Into a picture of Metal: at once, or when that work is done.
    public func render(_ i: CIImage, to t: any MTLTexture, commandBuffer: (any MTLCommandBuffer)?, bounds: CGRect, colorSpace: CGColorSpace) {
        guard let t = t as? MetalPicture else { unready("drawing with Core Image into a \(type(of: t))") }
        let f: CIFormat = switch t.pixelFormat { case .bgra8Unorm: .BGRA8; case .rgba8Unorm: .RGBA8; case .rgba16Float: .RGBAh; case .rgba32Float: .RGBAf; default: unready("drawing with Core Image into px of the kind \(t.pixelFormat.rawValue) for Metal") }
        let b = CGRect(x: bounds.minX, y: bounds.minY, width: min(bounds.width, CGFloat(t.width)), height: min(bounds.height, CGFloat(t.height)))
        if let work = commandBuffer as? MetalWork { work.then { self.render(i, toBitmap: t.room, rowBytes: t.bytesPerRow, bounds: b, format: f, colorSpace: colorSpace) } } else { render(i, toBitmap: t.room, rowBytes: t.bytesPerRow, bounds: b, format: f, colorSpace: colorSpace) }
    }
    public func draw(_ i: CIImage, in to: CGRect, from r: CGRect) { if let c = createCGImage(i, from: r.intersection(i.extent)) { paper?.draw(c, in: to) } }

    private func file(_ kind: String, _ i: CIImage, _ f: CIFormat, _ s: CGColorSpace, _ o: [CIImageRepresentationOption: Any]) -> Data? {
        guard let c = picture(i, i.extent, f, s, s) else { return nil }
        let d = NSMutableData()
        guard let to = CGImageDestinationCreateWithData(d, kind as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(to, c, Dictionary(o.map { ($0.key.rawValue, $0.value) }) { $1 } as CFDictionary)
        return CGImageDestinationFinalize(to) ? d as Data : nil
    }
    public func pngRepresentation(of i: CIImage, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) -> Data? { file("public.png", i, format, colorSpace, options) }
    public func jpegRepresentation(of i: CIImage, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) -> Data? { file("public.jpeg", i, .RGBA8, colorSpace, options) }
    public func tiffRepresentation(of i: CIImage, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) -> Data? { file("public.tiff", i, format, colorSpace, options) }
    public func heifRepresentation(of i: CIImage, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) -> Data? { file("public.heic", i, format, colorSpace, options) }
    public func writePNGRepresentation(of i: CIImage, to u: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws { try put(pngRepresentation(of: i, format: format, colorSpace: colorSpace, options: options), u) }
    public func writeJPEGRepresentation(of i: CIImage, to u: URL, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws { try put(jpegRepresentation(of: i, colorSpace: colorSpace, options: options), u) }
    public func writeTIFFRepresentation(of i: CIImage, to u: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws { try put(tiffRepresentation(of: i, format: format, colorSpace: colorSpace, options: options), u) }
    public func writeHEIFRepresentation(of i: CIImage, to u: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws { try put(heifRepresentation(of: i, format: format, colorSpace: colorSpace, options: options), u) }
    private func put(_ d: Data?, _ u: URL) throws { guard let d else { throw CocoaError(.fileWriteUnknown) }; try d.write(to: u) }
}
