import Foundation

@_foreign public enum CGImageAlphaInfo: UInt32, Sendable, CustomStringConvertible {
    case none, premultipliedLast, premultipliedFirst, last, first, noneSkipLast, noneSkipFirst, alphaOnly
    public var description: String {
        let names = ["none", "premultipliedLast", "premultipliedFirst", "last", "first", "noneSkipLast", "noneSkipFirst", "alphaOnly"]
        return rawValue < 8 ? names[Int(rawValue)] : "CGImageAlphaInfo(rawValue: \(rawValue))"
    }
}
@_foreign public enum CGImageByteOrderInfo: UInt32, Sendable { case orderDefault = 0, order16Little = 0x1000, order32Little = 0x2000, order16Big = 0x3000, order32Big = 0x4000, orderMask = 0x7000 }
@_foreign public struct CGBitmapInfo: OptionSet, Sendable, CustomStringConvertible {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let alphaInfoMask = Self(rawValue: 0x1F), floatComponents = Self(rawValue: 0x100), byteOrderMask = Self(rawValue: 0x7000)
    public static let byteOrderDefault = Self(rawValue: 0), byteOrder16Little = Self(rawValue: 0x1000), byteOrder32Little = Self(rawValue: 0x2000), byteOrder16Big = Self(rawValue: 0x3000), byteOrder32Big = Self(rawValue: 0x4000)
    public var description: String {
        func name(_ mask: UInt32, _ all: [UInt32: String]) -> String { let v = rawValue & mask; return all[v].map { "." + $0 } ?? ".init(rawValue: \(v))" }
        let alpha = rawValue & 0x1F < 8 ? ".\(CGImageAlphaInfo(rawValue: rawValue & 0x1F)!)" : ".init(rawValue: \(rawValue & 0x1F))"
        let order = name(0x7000, [0: "orderDefault", 0x1000: "order16Little", 0x2000: "order32Little", 0x3000: "order16Big", 0x4000: "order32Big"])
        let format = name(0xF0000, [0: "packed", 0x10000: "RGB555", 0x20000: "RGB565", 0x30000: "RGB101010", 0x40000: "RGBCIF10"])
        return "CGBitmapInfo(alpha: \(alpha), component: \(name(0xF00, [0: "integer", 0x100: "float"])), byteOrder: \(order), pixelFormat: \(format))"
    }
}
@_foreign public enum CGInterpolationQuality: Int32, Sendable { case `default`, none, low, high, medium }
extension CGInterpolationQuality { @_spi(Modules) public var way: ListSampling { self == .none ? .nearest : self == .low ? .steps : self == .medium ? .mean : .weighed } }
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
    /// Gives an app its memory back.
    var ends: (() -> Void)?
    deinit { ends?() }
}

/// A picture: pixels that somebody gave, 8 bits a part, or the file they are in, or what was painted. What is painted stays with the painter,
/// and so does what was drawn once: this has its number there.
@_foreign public enum CGImagePixelFormatInfo: UInt32, Sendable { case mask = 0xF0000, packed = 0, RGB555 = 0x10000, RGB565 = 0x20000, RGB101010 = 0x30000, RGBCIF10 = 0x40000 }
public final class CGImage: Hashable, @unchecked Sendable {
    public let width: Int, height: Int
    private var known: PixelKind?, row: Int
    /// What a file says of its px is read once somebody asks.
    var kind: PixelKind {
        if let known { return known }
        return lock.withLock {
            if known == nil { let k = encoded.flatMap { PictureFile($0)?.frames.first?.kind } ?? .painted; (known, row) = (k, (width * k.each + 7) / 8) }
            return known!
        }
    }
    public var bytesPerRow: Int { _ = kind; return row }
    public var bitsPerComponent: Int { kind.bits }
    public var bitsPerPixel: Int { kind.each }
    public var colorSpace: CGColorSpace? { kind.space }
    public var bitmapInfo: CGBitmapInfo { kind.info }
    public var pixelFormatInfo: CGImagePixelFormatInfo { CGImagePixelFormatInfo(rawValue: kind.info.rawValue & 0xF0000) ?? .packed }
    /// 0 where it isn't known, as in a space that goes on above white.
    public var contentHeadroom: Float { headroomGiven ?? colorSpace.map { $0.isHDR() ? kCGDefaultHDRImageContentHeadroom : $0.isExtended ? 0 : 1 } ?? 1 }
    var headroomGiven: Float?
    /// 0 where nobody said it.
    public internal(set) var contentAverageLightLevel: Float = 0
    public var decode: UnsafePointer<CGFloat>? { kind.decode.map { d in let p = UnsafeMutablePointer<CGFloat>.allocate(capacity: d.count); p.initialize(from: d, count: d.count); return UnsafePointer(p) } }
    private var given: CGDataProvider?, number: UInt32?, isThere = false, drawn: (() -> DisplayList)?
    /// Has the painter keep it under a number, in the colours of a screen or, if that is wanted, as its numbers are; false when it can't be read.
    private var kept: ((UInt32, Bool) -> Bool)?
    public let encoded: Data?
    /// What kind of file it was read from.
    @_spi(Modules) public var from: String?
    public var utType: CFString? { from.map { $0 as CFString } }
    /// So many times shorter is each side than in the file.
    private var times = 1
    private let lock = NSRecursiveLock()
    deinit { leave() }
    public let isMask: Bool
    public private(set) var shouldInterpolate: Bool, renderingIntent: CGColorRenderingIntent

    public init?(width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard width > 0, height > 0, bytesPerRow * 8 >= width * bitsPerPixel, provider.isLate || provider.data!.length >= bytesPerRow * (height - 1) + (width * bitsPerPixel + 7) / 8 else { return nil }
        (self.width, self.height, row, given, encoded) = (width, height, bytesPerRow, provider, nil)
        known = PixelKind(bits: bitsPerComponent, each: bitsPerPixel, info: bitmapInfo, space: space, decode: decode.map { Array(UnsafeBufferPointer(start: $0, count: 2 * space.numberOfComponents)) })
        (isMask, self.shouldInterpolate, renderingIntent) = (false, shouldInterpolate, intent)
    }
    public init?(maskWidth width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool) {
        (self.width, self.height, row, given, encoded) = (width, height, bytesPerRow, provider, nil)
        known = PixelKind(bits: bitsPerComponent, each: bitsPerPixel, info: [], space: nil, isMask: true, decode: decode.map { [$0[0], $0[1]] })
        (isMask, self.shouldInterpolate, renderingIntent) = (true, shouldInterpolate, .defaultIntent)
    }
    /// Px that are made when it is drawn: red, green, blue and the opacity that they are multiplied by.
    @_spi(Modules) public convenience init(width: Int, height: Int, space: CGColorSpace, made: @escaping () -> Data) { self.init(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: CGDataProvider(made), decode: nil, shouldInterpolate: true, intent: .defaultIntent)! }
    /// What the painter has under a number, for this picture alone.
    @_spi(Modules) public convenience init(painted number: UInt32, width: Int, height: Int) { self.init(painted: number, width: width, height: height, .painted) }
    init(painted number: UInt32, width: Int, height: Int, _ k: PixelKind) {
        (self.width, self.height, row, known, encoded) = (width, height, k.row(width), k, nil)
        (isMask, shouldInterpolate, renderingIntent, self.number, isThere) = (false, true, .defaultIntent, number, true)
    }
    /// What the painter reads in its own way once it is drawn.
    init(width: Int, height: Int, _ k: PixelKind, kept: @escaping (UInt32, Bool) -> Bool) {
        (self.width, self.height, row, known, encoded) = (width, height, (width * k.each + 7) / 8, k, nil)
        (isMask, shouldInterpolate, renderingIntent, self.kept) = (false, true, .defaultIntent, kept)
    }
    /// What a list shows, painted when somebody asks for its px.
    @_spi(Modules) public convenience init(width: Int, height: Int, drawn: @escaping () -> DisplayList) { self.init(painted: Painter.nextImage(), width: width, height: height); (self.drawn, isThere) = (drawn, false) }
    /// The picture in a file, with each side so many times shorter if that is asked for: the whole of it is never in memory then. Nil when it has none.
    public init?(file: Data, times: Int = 1) {
        guard let h = Painter.header(file) else {
            // The painter has no use for it: its px are made here.
            guard let f = PictureFile(file), let one = f.frames.first else { return nil }
            if PictureFile.isPacked(f.type) {
                let g = f.photo(f.primary, times: times)
                (width, height, row, known, kept, encoded) = (g.width, g.height, g.row, g.known, g.kept, nil)
                (isMask, shouldInterpolate, renderingIntent) = (false, true, .defaultIntent)
                return
            }
            guard let p = f.pixels(0) else { return nil }
            (width, height, row, known, given, encoded) = (one.width, one.height, one.width * one.kind!.each / 8, one.kind, p, nil)
            (isMask, shouldInterpolate, renderingIntent) = (false, true, .defaultIntent)
            return
        }
        self.times = max(1, min(64, times))
        let (w, high) = ((h.width + self.times - 1) / self.times, (h.height + self.times - 1) / self.times)
        (width, height, row, encoded) = (w, high, 0, file)
        (isMask, shouldInterpolate, renderingIntent) = (false, true, .defaultIntent)
    }
    public var dataProvider: CGDataProvider? {
        lock.withLock {
            if given == nil {
                given = CGDataProvider(data: own() as CFData? ?? (kind.isPainted && bytesPerRow == width * 4 ? Data(pixels) : {
                    var d = Data(count: bytesPerRow * height)
                    d.withUnsafeMutableBytes { kind.write(pixels, to: $0.baseAddress!.assumingMemoryBound(to: UInt8.self), width, height, row: bytesPerRow) }
                    return d
                }()) as CFData)
                // One of the two is enough.
                leave()
            }
            return given
        }
    }
    /// What only the file has: 16 bits for each part, or colours that aren't those of the screen.
    private func own() -> Data? {
        if let kept, kind.bits == 8, kind.space?.model == .rgb, kind.space?.name != CGColorSpace.sRGB {
            let id = Painter.nextImage()
            guard kept(id, true) else { return nil }
            defer { Painter.forget(id) }
            var k = kind, d = Data(count: bytesPerRow * height)
            k.space = .rgb
            d.withUnsafeMutableBytes { k.write(Painter.pixels(id, width, height), to: $0.baseAddress!.assumingMemoryBound(to: UInt8.self), width, height, row: bytesPerRow) }
            return d
        }
        guard let encoded, times == 1, kind.bits == 16 || kind.space?.model == .rgb && kind.space?.name != CGColorSpace.sRGB, let f = PictureFile(encoded) else { return nil }
        if kind.bits == 16 { return f.deepPixels() }
        guard let plain = f.unsaid(), let b = CGImage(file: plain)?.pixels, b.count == width * height * 4 else { return nil }
        var k = kind, d = Data(count: bytesPerRow * height)
        k.space = .rgb
        d.withUnsafeMutableBytes { k.write(b, to: $0.baseAddress!.assumingMemoryBound(to: UInt8.self), width, height, row: bytesPerRow) }
        return d
    }
    /// What was just painted is said to lie in memory like this, if somebody looks.
    func lies(_ k: PixelKind, row: Int) { (known, self.row) = (k, row) }
    var isClear: Bool { ![CGImageAlphaInfo.none, .noneSkipLast, .noneSkipFirst].contains(alphaInfo) }
    /// Made smaller for a view to show: colours, and after them an opacity if it has one.
    @_spi(Modules) public func asShown(of i: CGImage) { lies(PixelKind(bits: 8, each: 32, info: CGBitmapInfo(rawValue: (i.isClear ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast).rawValue), space: .rgb), row: (4 * width + 15) / 16 * 16) }
    /// One of which more is to come.
    @_spi(Modules) public func isPart() { let k = kind; if k.space?.model == .rgb, k.each == 32 { lies(PixelKind(bits: 8, each: 32, info: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue), space: k.space), row: row) } }
    /// One drawn anew from another lies as a small picture does: colours after the opacity, and none but it where there are no colours.
    @_spi(Modules) public func asThumbnail(of i: CGImage) -> CGImage {
        let k = i.kind, clear = ![CGImageAlphaInfo.none, .noneSkipLast, .noneSkipFirst].contains(k.alpha), gray = k.space?.model == .monochrome, o = i === self ? redrawn(anew: true) : self, deep = k.bits == 16
        let to = gray ? PixelKind(bits: k.bits, each: k.bits * (clear ? 2 : 1), info: CGBitmapInfo(rawValue: (clear ? CGImageAlphaInfo.premultipliedLast : .none).rawValue | (deep ? 0x1000 : 0)), space: k.space)
            : PixelKind(bits: k.bits, each: 4 * k.bits, info: CGBitmapInfo(rawValue: (deep ? clear ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast : clear ? .premultipliedFirst : .noneSkipFirst).rawValue | (deep ? 0x1000 : 0)), space: k.space?.model == .rgb ? k.space : .rgb)
        o.lies(to, row: ((o.width * to.each + 7) / 8 + 15) / 16 * 16)
        return o
    }
    private func redrawn(anew: Bool) -> CGImage { let list = DisplayList(); list.image(self, to: CGRect(x: 0, y: 0, width: width, height: height), by: .nearest); return list.image(width: width, height: height, scale: 1) }
    /// The file that it is as it is.
    var file: Data? { times == 1 ? encoded : nil }
    /// The number it has in lists.
    var listNumber: UInt32 { lock.withLock { if let number { return number }; let n = Painter.nextImage(); number = n; return n } }
    private func leave() { if isThere, let number { Painter.forget(number) }; isThere = false }
    /// Sees to it that the painter has it.
    func bring() {
        lock.withLock {
            guard !isThere else { return }
            let id = listNumber
            if let drawn { _ = Painter.paint(drawn(), width, height, 1, false, as: id); self.drawn = nil }
            else if given == nil, let kept { if !kept(id, false) { Painter.keep(id, width, height, [UInt8](repeating: 0, count: width * height * 4)) } }
            else if given == nil, let encoded { if !Painter.keep(id, file: encoded, times: times) { Painter.keep(id, width, height, [UInt8](repeating: 0, count: width * height * 4)) } }
            else if Painter.isHere, let k = kind.packed { (given!.data! as Data).withUnsafeBytes { Painter.keep(id, width, height, $0.baseAddress!, row: bytesPerRow, k) } }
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
    private func converted() -> [UInt8] { let d = given!.data!; return kind.read(d.bytes.assumingMemoryBound(to: UInt8.self), width, height, row: bytesPerRow) }
    public var alphaInfo: CGImageAlphaInfo { CGImageAlphaInfo(rawValue: bitmapInfo.rawValue & 0x1F) ?? .none }
    public static func == (a: CGImage, b: CGImage) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }

    public func cropping(to rect: CGRect) -> CGImage? {
        let r = rect.integral.intersection(CGRect(x: 0, y: 0, width: width, height: height))
        guard !r.isEmpty, bitsPerPixel % 8 == 0 else { return nil }
        let k = kind
        // The painter has the colours of a screen: what has more, or other ones, is cut as the numbers that it has.
        if k.bits == 8, k.each == 32, k.space == nil || k.space?.name == CGColorSpace.sRGB, lock.withLock({ given == nil }) {
            let list = DisplayList()
            list.image(self, from: r, to: CGRect(x: 0, y: 0, width: r.width, height: r.height), by: .nearest)
            let i = list.image(width: Int(r.width), height: Int(r.height), scale: 1)
            // Of a file's own rows nothing is left; what was drawn in memory is looked at where it lies.
            i.lies(k, row: encoded != nil ? 4 * Int(r.width) : bytesPerRow)
            return i
        }
        let own = dataProvider!.data! as Data, each = bitsPerPixel / 8, row = Int(r.width) * each
        var out = Data(capacity: row * Int(r.height))
        for y in Int(r.minY)..<Int(r.maxY) { let at = own.startIndex + y * bytesPerRow + Int(r.minX) * each; out += own[at..<at + row] }
        return CGImage(width: Int(r.width), height: Int(r.height), bitsPerComponent: bitsPerComponent, bitsPerPixel: bitsPerPixel, bytesPerRow: row, space: colorSpace!, bitmapInfo: bitmapInfo,
                       provider: CGDataProvider(data: out as CFData)!, decode: kind.decode, shouldInterpolate: shouldInterpolate, intent: renderingIntent)
    }
    private convenience init?(_ p: CGDataProvider, _ kind: String, _ decode: UnsafePointer<CGFloat>?, _ smooth: Bool, _ intent: CGColorRenderingIntent) {
        guard let d = p.data as Data?, PictureFile(d)?.type == kind else { return nil }
        if decode != nil { unready("a picture out of a file with a range for each number (decode)") }
        self.init(file: d)
        (shouldInterpolate, renderingIntent) = (smooth, intent)
    }
    public convenience init?(pngDataProviderSource p: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) { self.init(p, "public.png", decode, shouldInterpolate, intent) }
    public convenience init?(jpegDataProviderSource p: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) { self.init(p, "public.jpeg", decode, shouldInterpolate, intent) }
    public func copy() -> CGImage? { self }
    /// The same numbers, which mean other colours.
    public func copy(colorSpace s: CGColorSpace) -> CGImage? {
        guard !isMask, s.numberOfComponents == colorSpace?.numberOfComponents else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: bitsPerComponent, bitsPerPixel: bitsPerPixel, bytesPerRow: bytesPerRow, space: s, bitmapInfo: bitmapInfo, provider: dataProvider!, decode: kind.decode, shouldInterpolate: shouldInterpolate, intent: renderingIntent)
    }
    /// Without the px whose parts all lie between these numbers; a picture with an opacity has none to spare.
    public func copy(maskingColorComponents c: UnsafePointer<CGFloat>) -> CGImage? {
        guard !isMask, let space = colorSpace, [CGImageAlphaInfo.none, .noneSkipLast, .noneSkipFirst].contains(alphaInfo), bitsPerComponent == 8 else { return nil }
        let n = space.numberOfComponents, from = dataProvider!.data! as Data, first = alphaInfo == .noneSkipFirst ? 1 : 0, each = bitsPerPixel / 8, back = bitmapInfo.rawValue & 0x7000 == 0x2000 && each == 4
        var px = pixels, o = 0
        for y in 0..<height { for x in 0..<width {
            let at = from.startIndex + y * bytesPerRow + x * each
            if (0..<n).allSatisfy({ let v = CGFloat(from[at + (back ? 3 - first - $0 : first + $0)]); return v >= c[2 * $0] && v <= c[2 * $0 + 1] }) { (px[o], px[o + 1], px[o + 2], px[o + 3]) = (0, 0, 0, 0) }
            o += 4
        } }
        return CGImage(made: px, width, height)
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
    /// On a colour that shows through it.
    @_spi(Modules) public func laid(on c: CGColor) -> CGImage {
        let list = DisplayList(), whole = CGRect(x: 0, y: 0, width: width, height: height)
        list.fill(.rect(whole), .color(c))
        list.image(self, to: whole, by: .nearest)
        return list.image(width: width, height: height, scale: 1, opaque: true)
    }
    /// The picture with another number of px, counted before it is turned.
    public func redrawn(width w: Int, height h: Int, orientation: Int) -> CGImage {
        if w == width, h == height, orientation == 1 { return self }
        let list = DisplayList(), (x, y) = orientation > 4 ? (h, w) : (w, h)
        list.transform(CGAffineTransform(scaleX: 1 / CGFloat(w), y: 1 / CGFloat(h)).concatenating(Self.upright(orientation)).concatenating(CGAffineTransform(scaleX: CGFloat(x), y: CGFloat(y))))
        list.image(self, to: CGRect(x: 0, y: 0, width: w, height: h), by: .weighed)
        return list.image(width: x, height: y, scale: 1)
    }
}
