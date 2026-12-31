import BlinkrunFoundation

public enum CGImageAlphaInfo: UInt32, Sendable { case none, premultipliedLast, premultipliedFirst, last, first, noneSkipLast, noneSkipFirst, alphaOnly }
public struct CGBitmapInfo: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let alphaInfoMask = Self(rawValue: 0x1F), floatComponents = Self(rawValue: 0x100), byteOrderMask = Self(rawValue: 0x7000)
    public static let byteOrder16Little = Self(rawValue: 0x1000), byteOrder32Little = Self(rawValue: 0x2000), byteOrder16Big = Self(rawValue: 0x3000), byteOrder32Big = Self(rawValue: 0x4000)
}
public enum CGInterpolationQuality: Int32, Sendable { case `default`, none, low, high, medium }
public enum CGBlendMode: Int32, Sendable {
    case normal, multiply, screen, overlay, darken, lighten, colorDodge, colorBurn, softLight, hardLight, difference, exclusion, hue, saturation, color, luminosity
    case clear, copy, sourceIn, sourceOut, sourceAtop, destinationOver, destinationIn, destinationOut, destinationAtop, xor, plusDarker, plusLighter
}
public enum CGTextDrawingMode: Int32, Sendable { case fill, stroke, fillStroke, invisible, fillClip, strokeClip, fillStrokeClip, clip }

public final class CGDataProvider: @unchecked Sendable {
    public let data: CFData?
    public init?(data: CFData) { self.data = data }
}

/// Pixels, 8 bits a part; or the file they are in, which is only read when somebody looks at them.
public final class CGImage: Hashable, @unchecked Sendable {
    public let width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, colorSpace: CGColorSpace?, bitmapInfo: CGBitmapInfo
    private var given: CGDataProvider?
    public let encoded: Data?
    private let lock = NSRecursiveLock()
    private var rgba: [UInt8]?, number: UInt32?
    deinit { if let number { Painter.forget(number) } }
    public let isMask: Bool, shouldInterpolate: Bool, renderingIntent: CGColorRenderingIntent

    public init?(width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard width > 0, height > 0, bytesPerRow * 8 >= width * bitsPerPixel, provider.data!.length >= bytesPerRow * (height - 1) + (width * bitsPerPixel + 7) / 8 else { return nil }
        (self.width, self.height, self.bitsPerComponent, self.bitsPerPixel, self.bytesPerRow, colorSpace, self.bitmapInfo, given, encoded) = (width, height, bitsPerComponent, bitsPerPixel, bytesPerRow, space, bitmapInfo, provider, nil)
        (isMask, self.shouldInterpolate, renderingIntent) = (false, shouldInterpolate, intent)
    }
    public init?(maskWidth width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool) {
        (self.width, self.height, self.bitsPerComponent, self.bitsPerPixel, self.bytesPerRow, colorSpace, bitmapInfo, given, encoded) = (width, height, bitsPerComponent, bitsPerPixel, bytesPerRow, nil, [], provider, nil)
        (isMask, self.shouldInterpolate, renderingIntent) = (true, shouldInterpolate, .defaultIntent)
    }
    /// R G B A, multiplied by the opacity, without gaps between the rows.
    init(rgba: [UInt8], width: Int, height: Int) {
        (self.width, self.height, bitsPerComponent, bitsPerPixel, bytesPerRow, colorSpace, bitmapInfo, encoded) = (width, height, 8, 32, width * 4, .rgb, CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), nil)
        (isMask, shouldInterpolate, renderingIntent, self.rgba) = (false, true, .defaultIntent, rgba)
    }
    /// The picture in a file. Nil when it has none.
    public init?(file: Data) {
        guard let h = Painter.header(file) else { return nil }
        (width, height, bitsPerComponent, bitsPerPixel, bytesPerRow, colorSpace, bitmapInfo, encoded) = (h.width, h.height, 8, 32, h.width * 4, .rgb, CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), file)
        (isMask, shouldInterpolate, renderingIntent) = (false, true, .defaultIntent)
    }
    public var dataProvider: CGDataProvider? { lock.withLock { if given == nil { given = CGDataProvider(data: Data(pixels) as CFData) }; return given } }
    /// The number it has in lists.
    var listNumber: UInt32 { lock.withLock { if let number { return number }; let n = Painter.nextImage(); number = n; return n } }
    /// R G B A, multiplied by the opacity, without gaps between the rows. A mask is white where it lets through.
    public var pixels: [UInt8] {
        lock.withLock {
            if let rgba { return rgba }
            let out: [UInt8]
            if let encoded { out = Painter.decode(encoded)?.pixels ?? [UInt8](repeating: 0, count: width * height * 4) } else { out = converted() }
            rgba = out
            return out
        }
    }
    private func converted() -> [UInt8] {
        let from = [UInt8](given!.data! as Data), alpha = alphaInfo, order = bitmapInfo.rawValue & 0x7000
        var out = [UInt8](repeating: 255, count: width * height * 4)
        func by(_ x: UInt8, _ a: UInt8) -> UInt8 { UInt8((Int(x) * Int(a) + 127) / 255) }
        switch (bitsPerComponent, bitsPerPixel) {
        case (8, 32):
            // Where red, green, blue and the opacity are in the four bytes of a pixel.
            let first = [CGImageAlphaInfo.premultipliedFirst, .first, .noneSkipFirst].contains(alpha), little = order == 0x2000
            let at = first ? little ? (2, 1, 0, 3) : (1, 2, 3, 0) : little ? (3, 2, 1, 0) : (0, 1, 2, 3)
            let whole = [CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(alpha), plain = [CGImageAlphaInfo.first, .last].contains(alpha)
            if order == 0x1000 || order == 0x3000 { unready("a CGImage with 16 bits a part") }
            for y in 0..<height {
                var i = y * bytesPerRow, o = y * width * 4
                for _ in 0..<width {
                    let a = whole ? 255 : from[i + at.3]
                    (out[o], out[o + 1], out[o + 2], out[o + 3]) = plain ? (by(from[i + at.0], a), by(from[i + at.1], a), by(from[i + at.2], a), a) : (from[i + at.0], from[i + at.1], from[i + at.2], a)
                    i += 4; o += 4
                }
            }
        case (8, 24): for y in 0..<height { for x in 0..<width { let i = y * bytesPerRow + 3 * x, o = 4 * (y * width + x); (out[o], out[o + 1], out[o + 2]) = (from[i], from[i + 1], from[i + 2]) } }
        case (8, 16):
            for y in 0..<height { for x in 0..<width { let i = y * bytesPerRow + 2 * x, o = 4 * (y * width + x), a = from[i + 1], g = alpha == .last ? by(from[i], a) : from[i]; (out[o], out[o + 1], out[o + 2], out[o + 3]) = (g, g, g, a) } }
        case (8, 8):
            for y in 0..<height { for x in 0..<width { let g = from[y * bytesPerRow + x], o = 4 * (y * width + x); (out[o], out[o + 1], out[o + 2], out[o + 3]) = alpha == .alphaOnly ? (0, 0, 0, g) : isMask ? (255 - g, 255 - g, 255 - g, 255 - g) : (g, g, g, 255) } }
        case (1, 1):
            for y in 0..<height { for x in 0..<width { let on = from[y * bytesPerRow + x / 8] >> UInt8(7 - x % 8) & 1, g: UInt8 = (on == 1) != isMask ? 255 : 0, o = 4 * (y * width + x); (out[o], out[o + 1], out[o + 2], out[o + 3]) = (g, g, g, isMask ? g : 255) } }
        default: unready("a CGImage with \(bitsPerPixel) bits a pixel")
        }
        return out
    }
    public var alphaInfo: CGImageAlphaInfo { CGImageAlphaInfo(rawValue: bitmapInfo.rawValue & 0x1F) ?? .none }
    public static func == (a: CGImage, b: CGImage) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }

    public func cropping(to rect: CGRect) -> CGImage? {
        let r = rect.integral.intersection(CGRect(x: 0, y: 0, width: width, height: height))
        guard !r.isEmpty, bitsPerPixel % 8 == 0 else { return nil }
        let own = dataProvider!.data! as Data, each = bitsPerPixel / 8, row = Int(r.width) * each
        var out = Data(capacity: row * Int(r.height))
        for y in Int(r.minY)..<Int(r.maxY) { let at = own.startIndex + y * bytesPerRow + Int(r.minX) * each; out += own[at..<at + row] }
        return CGImage(width: Int(r.width), height: Int(r.height), bitsPerComponent: bitsPerComponent, bitsPerPixel: bitsPerPixel, bytesPerRow: row, space: colorSpace!, bitmapInfo: bitmapInfo,
                       provider: CGDataProvider(data: out as CFData)!, decode: nil, shouldInterpolate: shouldInterpolate, intent: renderingIntent)
    }
    public func copy() -> CGImage? { self }
    public func copy(colorSpace: CGColorSpace) -> CGImage? {
        CGImage(width: width, height: height, bitsPerComponent: bitsPerComponent, bitsPerPixel: bitsPerPixel, bytesPerRow: bytesPerRow, space: colorSpace, bitmapInfo: bitmapInfo, provider: dataProvider!, decode: nil, shouldInterpolate: shouldInterpolate, intent: renderingIntent)
    }
    /// A mask lets through where it is 0, a picture without colours where it is light.
    public func masking(_ mask: CGImage) -> CGImage? {
        let list = DisplayList(), whole = CGRect(x: 0, y: 0, width: width, height: height)
        list.image(self, to: whole)
        list.layer(blend: .destinationIn, filters: mask.isMask ? [] : [.luminance])
        list.image(mask, to: whole)
        list.restore()
        return list.image(width: width, height: height, scale: 1)
    }
}

extension CGImage {
    /// The transform from a picture as it lies in its file to how it is to be seen, both one unit wide and high, y down. `orientation` counts as in Exif.
    public static func upright(_ orientation: Int) -> CGAffineTransform {
        switch orientation {
        case 2: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 1, ty: 0)
        case 3: CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: 1, ty: 1)
        case 4: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 1)
        case 5: CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0)
        case 6: CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 1, ty: 0)
        case 7: CGAffineTransform(a: 0, b: -1, c: -1, d: 0, tx: 1, ty: 1)
        case 8: CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: 1)
        default: .identity
        }
    }
    /// The picture with another number of px, counted before it is turned.
    public func redrawn(width w: Int, height h: Int, orientation: Int) -> CGImage {
        if w == width, h == height, orientation == 1 { return self }
        let list = DisplayList(), (x, y) = orientation > 4 ? (h, w) : (w, h)
        list.transform(CGAffineTransform(scaleX: 1 / CGFloat(w), y: 1 / CGFloat(h)).concatenating(Self.upright(orientation)).concatenating(CGAffineTransform(scaleX: CGFloat(x), y: CGFloat(y))))
        list.image(self, to: CGRect(x: 0, y: 0, width: w, height: h), quality: .high)
        return list.image(width: x, height: y, scale: 1)
    }
}
