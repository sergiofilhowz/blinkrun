import Foundation

@_foreign public enum CGImageAlphaInfo: UInt32, Sendable, CustomStringConvertible {
    case none, premultipliedLast, premultipliedFirst, last, first, noneSkipLast, noneSkipFirst, alphaOnly
    public var description: String {
        let names = ["none", "premultipliedLast", "premultipliedFirst", "last", "first", "noneSkipLast", "noneSkipFirst", "alphaOnly"]
        return rawValue < 8 ? names[Int(rawValue)] : "CGImageAlphaInfo(rawValue: \(rawValue))"
    }
}
@_foreign public enum CGImageByteOrderInfo: UInt32, Sendable { case orderDefault = 0, order16Little = 0x1000, order32Little = 0x2000, order16Big = 0x3000, order32Big = 0x4000, orderMask = 0x7000 }
@_foreign public enum CGImagePixelFormatInfo: UInt32, Sendable { case packed = 0, RGB555 = 0x10000, RGB565 = 0x20000, RGB101010 = 0x30000, RGBCIF10 = 0x40000, mask = 0xF0000 }
@_foreign public struct CGBitmapInfo: OptionSet, Sendable, CustomStringConvertible {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let alphaInfoMask = Self(rawValue: 0x1F), floatComponents = Self(rawValue: 0x100), byteOrderMask = Self(rawValue: 0x7000)
    public static let byteOrder16Little = Self(rawValue: 0x1000), byteOrder32Little = Self(rawValue: 0x2000), byteOrder16Big = Self(rawValue: 0x3000), byteOrder32Big = Self(rawValue: 0x4000)
    public var description: String {
        func name(_ mask: UInt32, _ all: [UInt32: String]) -> String { let v = rawValue & mask; return all[v].map { "." + $0 } ?? ".init(rawValue: \(v))" }
        let alpha = rawValue & 0x1F < 8 ? ".\(CGImageAlphaInfo(rawValue: rawValue & 0x1F)!)" : ".init(rawValue: \(rawValue & 0x1F))"
        let order = name(0x7000, [0: "orderDefault", 0x1000: "order16Little", 0x2000: "order32Little", 0x3000: "order16Big", 0x4000: "order32Big"])
        let format = name(0xF0000, [0: "packed", 0x10000: "RGB555", 0x20000: "RGB565", 0x30000: "RGB101010", 0x40000: "RGBCIF10"])
        return "CGBitmapInfo(alpha: \(alpha), component: \(name(0xF00, [0: "integer", 0x100: "float"])), byteOrder: \(order), pixelFormat: \(format))"
    }
}
@_foreign public enum CGInterpolationQuality: Int32, Sendable { case `default`, none, low, high, medium }
@_foreign public enum CGBlendMode: Int32, Sendable {
    case normal, multiply, screen, overlay, darken, lighten, colorDodge, colorBurn, softLight, hardLight, difference, exclusion, hue, saturation, color, luminosity
    case clear, copy, sourceIn, sourceOut, sourceAtop, destinationOver, destinationIn, destinationOut, destinationAtop, xor, plusDarker, plusLighter
}
@_foreign public enum CGTextDrawingMode: Int32, Sendable { case fill, stroke, fillStroke, invisible, fillClip, strokeClip, fillStrokeClip, clip }

public final class CGDataProvider: @unchecked Sendable {
    private var made: CFData?, make: (() -> Data)?
    private let lock = NSLock()
    public var data: CFData? { lock.withLock { if let make { (made, self.make) = (make() as CFData, nil) }; return made } }
    public init?(data: CFData) { made = data }
    public init?(url: CFURL) { guard let d = try? Data(contentsOf: url as URL) else { return nil }; made = d as CFData }
    /// What somebody makes once it is asked for.
    init(_ m: @escaping () -> Data) { make = m }
    var isLate: Bool { lock.withLock { make != nil } }
}

/// A picture: pixels that somebody gave, 8 bits a part, or the file they are in, or what was painted. What is painted stays with the painter,
/// and so does what was drawn once: this has its number there.
public final class CGImage: Hashable, @unchecked Sendable {
    public let width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, colorSpace: CGColorSpace?, bitmapInfo: CGBitmapInfo
    private var given: CGDataProvider?, number: UInt32?, isThere = false, drawn: (() -> DisplayList)?
    public let encoded: Data?
    /// So many times shorter is each side than in the file.
    private var times = 1
    private let lock = NSRecursiveLock()
    deinit { leave() }
    public let isMask: Bool, shouldInterpolate: Bool, renderingIntent: CGColorRenderingIntent

    public init?(width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard width > 0, height > 0, bytesPerRow * 8 >= width * bitsPerPixel, provider.isLate || provider.data!.length >= bytesPerRow * (height - 1) + (width * bitsPerPixel + 7) / 8 else { return nil }
        (self.width, self.height, self.bitsPerComponent, self.bitsPerPixel, self.bytesPerRow, colorSpace, self.bitmapInfo, given, encoded) = (width, height, bitsPerComponent, bitsPerPixel, bytesPerRow, space, bitmapInfo, provider, nil)
        (isMask, self.shouldInterpolate, renderingIntent) = (false, shouldInterpolate, intent)
    }
    public init?(maskWidth width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool) {
        (self.width, self.height, self.bitsPerComponent, self.bitsPerPixel, self.bytesPerRow, colorSpace, bitmapInfo, given, encoded) = (width, height, bitsPerComponent, bitsPerPixel, bytesPerRow, nil, [], provider, nil)
        (isMask, self.shouldInterpolate, renderingIntent) = (true, shouldInterpolate, .defaultIntent)
    }
    /// Px that are made when it is drawn: red, green, blue and the opacity that they are multiplied by.
    convenience init(width: Int, height: Int, space: CGColorSpace, made: @escaping () -> Data) { self.init(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: CGDataProvider(made), decode: nil, shouldInterpolate: true, intent: .defaultIntent)! }
    /// What the painter has under a number, for this picture alone.
    init(painted number: UInt32, width: Int, height: Int) {
        (self.width, self.height, bitsPerComponent, bitsPerPixel, bytesPerRow, colorSpace, bitmapInfo, encoded) = (width, height, 8, 32, width * 4, .rgb, CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), nil)
        (isMask, shouldInterpolate, renderingIntent, self.number, isThere) = (false, true, .defaultIntent, number, true)
    }
    /// What a list shows, painted when somebody asks for its px.
    @_spi(Modules) public convenience init(width: Int, height: Int, drawn: @escaping () -> DisplayList) { self.init(painted: Painter.nextImage(), width: width, height: height); (self.drawn, isThere) = (drawn, false) }
    /// The picture in a file, with each side so many times shorter if that is asked for: the whole of it is never in memory then. Nil when it has none.
    public init?(file: Data, times: Int = 1) {
        guard let h = Painter.header(file) else { return nil }
        self.times = max(1, min(64, times))
        let (w, high) = ((h.width + self.times - 1) / self.times, (h.height + self.times - 1) / self.times)
        (width, height, bitsPerComponent, bitsPerPixel, bytesPerRow, colorSpace, bitmapInfo, encoded) = (w, high, 8, 32, w * 4, .rgb, CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), file)
        (isMask, shouldInterpolate, renderingIntent) = (false, true, .defaultIntent)
    }
    public var dataProvider: CGDataProvider? {
        lock.withLock {
            if given == nil {
                given = CGDataProvider(data: Data(pixels) as CFData)
                // One of the two is enough.
                leave()
            }
            return given
        }
    }
    /// The number it has in lists.
    var listNumber: UInt32 { lock.withLock { if let number { return number }; let n = Painter.nextImage(); number = n; return n } }
    private func leave() { if isThere, let number { Painter.forget(number) }; isThere = false }
    /// Sees to it that the painter has it.
    func bring() {
        lock.withLock {
            guard !isThere else { return }
            let id = listNumber
            if let drawn { _ = Painter.paint(drawn(), width, height, 1, false, as: id); self.drawn = nil }
            else if given == nil, let encoded { if !Painter.keep(id, file: encoded, times: times) { Painter.keep(id, width, height, [UInt8](repeating: 0, count: width * height * 4)) } }
            else if Painter.isHere, let k = packed { (given!.data! as Data).withUnsafeBytes { Painter.keep(id, width, height, $0.baseAddress!, row: bytesPerRow, k) } }
            else { Painter.keep(id, width, height, converted()) }
            isThere = true
        }
    }
    /// R G B A, multiplied by the opacity, without gaps between the rows. A mask is white where it lets through.
    public var pixels: [UInt8] {
        lock.withLock {
            if given != nil, !isThere { return converted() }
            bring()
            return Painter.pixels(listNumber, width, height)
        }
    }
    /// How the four bytes of a px lie, where it has as many.
    private var packed: Painter.Packed? {
        guard bitsPerComponent == 8, bitsPerPixel == 32, !isMask else { return nil }
        return Painter.Packed(bitmapInfo)
    }
    private func converted() -> [UInt8] {
        let from = [UInt8](given!.data! as Data), alpha = alphaInfo
        var out = [UInt8](repeating: 255, count: width * height * 4)
        func by(_ x: UInt8, _ a: UInt8) -> UInt8 { UInt8((Int(x) * Int(a) + 127) / 255) }
        switch (bitsPerComponent, bitsPerPixel) {
        case (8, 32):
            let k = Painter.Packed(bitmapInfo), at = k.order, whole = k.alpha == .none, plain = k.alpha == .apart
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
        if lock.withLock({ given == nil }) {
            let list = DisplayList()
            list.image(self, from: r, to: CGRect(x: 0, y: 0, width: r.width, height: r.height), quality: .none)
            return list.image(width: Int(r.width), height: Int(r.height), scale: 1)
        }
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

extension Painter.Packed {
    init(_ info: CGBitmapInfo) {
        let a = CGImageAlphaInfo(rawValue: info.rawValue & 0x1F) ?? .none, by = info.rawValue & 0x7000
        if by == 0x1000 || by == 0x3000 { unready("a CGImage with 16 bits a part") }
        let first = [CGImageAlphaInfo.premultipliedFirst, .first, .noneSkipFirst].contains(a), little = by == 0x2000
        order = first ? little ? (2, 1, 0, 3) : (1, 2, 3, 0) : little ? (3, 2, 1, 0) : (0, 1, 2, 3)
        alpha = [CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(a) ? .none : [CGImageAlphaInfo.first, .last].contains(a) ? .apart : .multiplied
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
