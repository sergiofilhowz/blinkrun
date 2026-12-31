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

/// Pixels, 8 bits a part.
public final class CGImage: Hashable, @unchecked Sendable {
    public let width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, colorSpace: CGColorSpace?, bitmapInfo: CGBitmapInfo, dataProvider: CGDataProvider?
    public let isMask: Bool, shouldInterpolate: Bool, renderingIntent: CGColorRenderingIntent

    public init?(width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard width > 0, height > 0, bytesPerRow * 8 >= width * bitsPerPixel, provider.data!.length >= bytesPerRow * (height - 1) + (width * bitsPerPixel + 7) / 8 else { return nil }
        (self.width, self.height, self.bitsPerComponent, self.bitsPerPixel, self.bytesPerRow, colorSpace, self.bitmapInfo, dataProvider) = (width, height, bitsPerComponent, bitsPerPixel, bytesPerRow, space, bitmapInfo, provider)
        (isMask, self.shouldInterpolate, renderingIntent) = (false, shouldInterpolate, intent)
    }
    public init?(maskWidth width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool) {
        (self.width, self.height, self.bitsPerComponent, self.bitsPerPixel, self.bytesPerRow, colorSpace, bitmapInfo, dataProvider) = (width, height, bitsPerComponent, bitsPerPixel, bytesPerRow, nil, [], provider)
        (isMask, self.shouldInterpolate, renderingIntent) = (true, shouldInterpolate, .defaultIntent)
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
    public func masking(_ mask: CGImage) -> CGImage? { unready("CGImage.masking") }
}
