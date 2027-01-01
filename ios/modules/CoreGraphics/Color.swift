@_exported import Foundation

public typealias CGGlyph = UInt16

@_foreign public enum CGColorRenderingIntent: Int32, Sendable { case defaultIntent, absoluteColorimetric, relativeColorimetric, perceptual, saturation }

@_foreign public enum CGColorSpaceModel: Int32, Sendable { case unknown = -1, monochrome, rgb, cmyk, lab, deviceN, indexed, pattern, XYZ }
public final class CGColorSpace: Hashable, @unchecked Sendable {
    public let name: CFString?
    /// How many numbers a colour has, without its opacity.
    public let numberOfComponents: Int
    init(_ name: String?, _ count: Int) { (self.name, numberOfComponents) = (name.map { $0 as CFString }, count) }
    public convenience init?(name: CFString) {
        let name = name as String
        guard name.hasPrefix("kCGColorSpace") else { return nil }
        self.init(name, name.contains("Gray") ? 1 : name.contains("CMYK") ? 4 : 3)
    }
    public var model: CGColorSpaceModel { numberOfComponents == 1 ? .monochrome : numberOfComponents == 4 ? .cmyk : .rgb }
    public static func == (a: CGColorSpace, b: CGColorSpace) -> Bool { a.name == b.name }
    public func hash(into h: inout Hasher) { h.combine(name) }

    nonisolated(unsafe) public static let sRGB = "kCGColorSpaceSRGB" as CFString, extendedSRGB = "kCGColorSpaceExtendedSRGB" as CFString
    nonisolated(unsafe) public static let linearSRGB = "kCGColorSpaceLinearSRGB" as CFString, extendedLinearSRGB = "kCGColorSpaceExtendedLinearSRGB" as CFString
    nonisolated(unsafe) public static let displayP3 = "kCGColorSpaceDisplayP3" as CFString, itur_709 = "kCGColorSpaceITUR_709" as CFString
    nonisolated(unsafe) public static let genericGrayGamma2_2 = "kCGColorSpaceGenericGrayGamma2_2" as CFString
    static let gray = CGColorSpace(name: genericGrayGamma2_2)!, rgb = CGColorSpace(name: sRGB)!
    var isExtended: Bool { (name as String?)?.contains("Extended") ?? false }
}
public func CGColorSpaceCreateDeviceRGB() -> CGColorSpace { CGColorSpace("kCGColorSpaceDeviceRGB", 3) }
public func CGColorSpaceCreateDeviceGray() -> CGColorSpace { CGColorSpace("kCGColorSpaceDeviceGray", 1) }

public final class CGColor: Hashable, CustomStringConvertible, @unchecked Sendable {
    public let colorSpace: CGColorSpace?
    public let components: [CGFloat]?
    /// The picture that it repeats, when it is one: from its px to the space of what it fills
    @_spi(Modules) public var tile: (CGImage, CGAffineTransform)?
    public init?(colorSpace: CGColorSpace, components: UnsafePointer<CGFloat>) { (self.colorSpace, self.components) = (colorSpace, Array(UnsafeBufferPointer(start: components, count: colorSpace.numberOfComponents + 1))) }
    init(_ space: CGColorSpace, _ parts: [CGFloat]) { (colorSpace, components) = (space, parts) }
    public convenience init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { self.init(.rgb, [red, green, blue, alpha]) }
    public convenience init(srgbRed red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { self.init(.rgb, [red, green, blue, alpha]) }
    public convenience init(gray: CGFloat, alpha: CGFloat) { self.init(.gray, [gray, alpha]) }
    public var alpha: CGFloat { components!.last! }
    public var numberOfComponents: Int { components!.count }
    public func copy(alpha: CGFloat) -> CGColor? { CGColor(colorSpace!, components!.dropLast() + [alpha]) }
    /// Red, green, blue and opacity in sRGB, between 0 and 1.
    public var rgba: (red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
        let c = components!
        switch (colorSpace!.numberOfComponents, colorSpace!.name as String?) {
        case (1, _): return (c[0], c[0], c[0], c[1])
        case (3, "kCGColorSpaceSRGB"), (3, "kCGColorSpaceDeviceRGB"), (3, "kCGColorSpaceExtendedSRGB"): return (c[0], c[1], c[2], c[3])
        case (3, "kCGColorSpaceDisplayP3"), (3, "kCGColorSpaceExtendedDisplayP3"):
            // To the light itself, from one triangle of colours to the other, and back.
            let (r, g, b) = (Self.light(c[0]), Self.light(c[1]), Self.light(c[2]))
            return (Self.tone(1.2249401 * r - 0.2249404 * g), Self.tone(-0.0420569 * r + 1.0420571 * g), Self.tone(-0.0196376 * r - 0.0786361 * g + 1.0982735 * b), c[3])
        case (3, "kCGColorSpaceLinearSRGB"), (3, "kCGColorSpaceExtendedLinearSRGB"): return (Self.tone(c[0]), Self.tone(c[1]), Self.tone(c[2]), c[3])
        case (3, "kCGColorSpaceITUR_709"), (3, "kCGColorSpaceGenericRGB"): return (c[0], c[1], c[2], c[3])
        case (4, _): return ((1 - c[0]) * (1 - c[3]), (1 - c[1]) * (1 - c[3]), (1 - c[2]) * (1 - c[3]), c[4])
        case let (_, name): unready("CGColor in \(name ?? "another space")")
        }
    }
    public static func light(_ x: CGFloat) -> CGFloat { let a = abs(x), l = a <= 0.04045 ? a / 12.92 : pow((a + 0.055) / 1.055, 2.4); return x < 0 ? -l : l }
    public static func tone(_ x: CGFloat) -> CGFloat { let a = abs(x), t = a <= 0.0031308 ? a * 12.92 : 1.055 * pow(a, 1 / 2.4) - 0.055; return x < 0 ? -t : t }
    public func converted(to space: CGColorSpace, intent: CGColorRenderingIntent, options: CFDictionary?) -> CGColor? {
        let (r, g, b, a) = rgba, name = space.name as String? ?? ""
        if space.numberOfComponents == 1 { return CGColor(space, [r == g && g == b ? r : 0.2126 * r + 0.7152 * g + 0.0722 * b, a]) }
        guard space.numberOfComponents == 3 else { unready("CGColor.converted(to: \(name))") }
        if name.contains("Linear") { return CGColor(space, [Self.light(r), Self.light(g), Self.light(b), a]) }
        if name.contains("DisplayP3") {
            let (r, g, b) = (Self.light(r), Self.light(g), Self.light(b))
            return CGColor(space, [Self.tone(0.8224621 * r + 0.177538 * g), Self.tone(0.0331941 * r + 0.9668058 * g), Self.tone(0.0170827 * r + 0.0723974 * g + 0.9105199 * b), a])
        }
        return CGColor(space, [r, g, b, a])
    }
    public static let black = CGColor(gray: 0, alpha: 1), white = CGColor(gray: 1, alpha: 1), clear = CGColor(gray: 0, alpha: 0)
    public static func == (a: CGColor, b: CGColor) -> Bool { a === b || a.colorSpace == b.colorSpace && a.components == b.components }
    public func hash(into h: inout Hasher) { h.combine(components) }
    public var description: String { "CGColor(\(colorSpace?.name ?? "") \(components ?? []))" }
}

@_foreign public struct CGGradientDrawingOptions: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let drawsBeforeStartLocation = Self(rawValue: 1), drawsAfterEndLocation = Self(rawValue: 2)
}
public final class CGGradient: @unchecked Sendable {
    public let stops: [(color: CGColor, at: CGFloat)]
    public init?(colorsSpace: CGColorSpace?, colors: CFArray, locations: UnsafePointer<CGFloat>?) {
        let all = colors.compactMap { $0 as? CGColor }
        guard all.count == colors.count, !all.isEmpty else { return nil }
        stops = all.enumerated().map { ($1, locations?[$0] ?? (all.count == 1 ? 0 : CGFloat($0) / CGFloat(all.count - 1))) }
    }
}

/// A number out of a dictionary, whichever of Swift's or of Foundation's kinds it was put in as: here none of them is cast to
/// another by itself, as they are on an iPhone.
public func number(_ v: Any?) -> Double? {
    switch v {
    case let n as NSNumber: n.doubleValue
    case let n as Double: n
    case let n as CGFloat: Double(n)
    case let n as Int: Double(n)
    case let n as Bool: n ? 1 : 0
    case let n as Float: Double(n)
    case let n as UInt32: Double(n)
    case let n as Int32: Double(n)
    case let n as UInt: Double(n)
    default: nil
    }
}
