@_exported import Foundation

public typealias CGGlyph = UInt16

@_foreign public enum CGColorRenderingIntent: Int32, Sendable { case defaultIntent, absoluteColorimetric, relativeColorimetric, perceptual, saturation }

@_foreign public enum CGColorSpaceModel: Int32, Sendable { case unknown = -1, monochrome, rgb, cmyk, lab, deviceN, indexed, pattern, XYZ }
public final class CGColorSpace: Hashable, @unchecked Sendable {
    public let name: CFString?
    /// How many numbers a colour has, without its opacity.
    public let numberOfComponents: Int
    /// What a pattern is tinted in, or what the colours of a table are.
    public let baseColorSpace: CGColorSpace?
    /// For a space without a name: what its numbers mean.
    let own: PDFSpace?
    public let model: CGColorSpaceModel
    init(_ name: String?, _ count: Int, _ model: CGColorSpaceModel? = nil, own: PDFSpace? = nil, base: CGColorSpace? = nil) { (self.name, numberOfComponents, self.own, baseColorSpace) = (name.map { $0 as CFString }, count, own, base); self.model = model ?? (count == 1 ? .monochrome : count == 4 ? .cmyk : .rgb) }
    public convenience init?(name: CFString) {
        let name = name as String
        guard name.hasPrefix("kCGColorSpace") else { return nil }
        self.init(name, name.contains("Gray") ? 1 : name.contains("CMYK") ? 4 : 3, name.hasSuffix("Lab") ? .lab : name.hasSuffix("XYZ") ? .XYZ : nil)
    }
    public convenience init?(patternBaseSpace base: CGColorSpace?) { self.init(nil, base?.numberOfComponents ?? 0, .pattern, base: base) }
    public convenience init?(labWhitePoint w: UnsafePointer<CGFloat>, blackPoint: UnsafePointer<CGFloat>?, range: UnsafePointer<CGFloat>?) { self.init(nil, 3, .lab, own: .lab([w[0], w[1], w[2]], range.map { [$0[0], $0[1], $0[2], $0[3]] } ?? [-100, 100, -100, 100])) }
    public convenience init?(calibratedGrayWhitePoint w: UnsafePointer<CGFloat>, blackPoint: UnsafePointer<CGFloat>?, gamma: CGFloat) { self.init(nil, 1, own: .calGray([w[0], w[1], w[2]], gamma)) }
    public convenience init?(calibratedRGBWhitePoint w: UnsafePointer<CGFloat>, blackPoint: UnsafePointer<CGFloat>?, gamma g: UnsafePointer<CGFloat>?, matrix m: UnsafePointer<CGFloat>?) {
        self.init(nil, 3, own: .calRGB([w[0], w[1], w[2]], g.map { [$0[0], $0[1], $0[2]] } ?? [1, 1, 1], m.map { m in (0..<9).map { m[$0] } } ?? [1, 0, 0, 0, 1, 0, 0, 0, 1]))
    }
    public convenience init?(iccData: CFTypeRef) {
        guard let d = iccData as? Data ?? (iccData as? CGDataProvider)?.data as Data?, let p = ICCProfile([UInt8](d)) else { return nil }
        self.init(nil, p.count, own: .icc(p, p.count == 1 ? .gray : p.count == 4 ? .cmyk : .rgb))
    }
    public convenience init?(indexedBaseSpace base: CGColorSpace, last: Int, colorTable t: UnsafePointer<UInt8>) {
        guard last >= 0, last < 256, base.baseColorSpace == nil else { return nil }
        self.init(nil, 1, .indexed, own: .indexed(base.plain, last, Array(UnsafeBufferPointer(start: t, count: (last + 1) * base.numberOfComponents))), base: base)
    }
    public var colorTable: [UInt8]? { if case .indexed(_, _, let t)? = own { t } else { nil } }
    public func copyICCData() -> CFData? { if case .icc(let p, _)? = own { Data(p.bytes) as CFData } else { unready("the ICC profile of \(name as String? ?? "a CGColorSpace")") } }
    public var isWideGamutRGB: Bool { let n = name as String? ?? ""; return ["P3", "2020", "2100", "Adobe", "ROMM", "ACES", "Extended"].contains { n.contains($0) } && model == .rgb }
    public var supportsOutput: Bool { model != .indexed && model != .pattern }
    /// The same as a file of PDF says it.
    var plain: PDFSpace { own ?? (model == .pattern ? .pattern(baseColorSpace?.plain) : model == .lab ? .lab([0.9642, 1, 0.8249], [-128, 127, -128, 127]) : numberOfComponents == 1 ? .gray : numberOfComponents == 4 ? .cmyk : .rgb) }
    /// The colour that holds until there is another.
    var first: CGColor { model == .pattern ? .black : CGColor(self, plain.first + [1]) }
    public static func == (a: CGColorSpace, b: CGColorSpace) -> Bool { a === b || a.name == b.name && a.own == nil && b.own == nil && a.model == b.model && a.baseColorSpace == b.baseColorSpace }
    public func hash(into h: inout Hasher) { h.combine(name) }

    nonisolated(unsafe) public static let sRGB = "kCGColorSpaceSRGB" as CFString, extendedSRGB = "kCGColorSpaceExtendedSRGB" as CFString
    nonisolated(unsafe) public static let linearSRGB = "kCGColorSpaceLinearSRGB" as CFString, extendedLinearSRGB = "kCGColorSpaceExtendedLinearSRGB" as CFString
    nonisolated(unsafe) public static let displayP3 = "kCGColorSpaceDisplayP3" as CFString, itur_709 = "kCGColorSpaceITUR_709" as CFString
    nonisolated(unsafe) public static let genericGrayGamma2_2 = "kCGColorSpaceGenericGrayGamma2_2" as CFString
    nonisolated(unsafe) public static let extendedDisplayP3 = "kCGColorSpaceExtendedDisplayP3" as CFString, linearDisplayP3 = "kCGColorSpaceLinearDisplayP3" as CFString, extendedLinearDisplayP3 = "kCGColorSpaceExtendedLinearDisplayP3" as CFString
    nonisolated(unsafe) public static let displayP3_HLG = "kCGColorSpaceDisplayP3_HLG" as CFString, displayP3_PQ = "kCGColorSpaceDisplayP3_PQ" as CFString, dcip3 = "kCGColorSpaceDCIP3" as CFString
    nonisolated(unsafe) public static let adobeRGB1998 = "kCGColorSpaceAdobeRGB1998" as CFString, rommrgb = "kCGColorSpaceROMMRGB" as CFString, acescgLinear = "kCGColorSpaceACESCGLinear" as CFString, genericRGBLinear = "kCGColorSpaceGenericRGBLinear" as CFString
    nonisolated(unsafe) public static let itur_2020 = "kCGColorSpaceITUR_2020" as CFString, linearITUR_2020 = "kCGColorSpaceLinearITUR_2020" as CFString, extendedITUR_2020 = "kCGColorSpaceExtendedITUR_2020" as CFString, extendedLinearITUR_2020 = "kCGColorSpaceExtendedLinearITUR_2020" as CFString, itur_2020_sRGBGamma = "kCGColorSpaceITUR_2020_sRGBGamma" as CFString
    nonisolated(unsafe) public static let itur_2100_PQ = "kCGColorSpaceITUR_2100_PQ" as CFString, itur_2100_HLG = "kCGColorSpaceITUR_2100_HLG" as CFString, itur_709_PQ = "kCGColorSpaceITUR_709_PQ" as CFString, itur_709_HLG = "kCGColorSpaceITUR_709_HLG" as CFString, coreMedia709 = "kCGColorSpaceCoreMedia709" as CFString
    nonisolated(unsafe) public static let linearGray = "kCGColorSpaceLinearGray" as CFString, extendedGray = "kCGColorSpaceExtendedGray" as CFString, extendedLinearGray = "kCGColorSpaceExtendedLinearGray" as CFString
    nonisolated(unsafe) public static let genericCMYK = "kCGColorSpaceGenericCMYK" as CFString, genericXYZ = "kCGColorSpaceGenericXYZ" as CFString, genericLab = "kCGColorSpaceGenericLab" as CFString
    static let gray = CGColorSpace(name: genericGrayGamma2_2)!, rgb = CGColorSpace(name: sRGB)!, inks = CGColorSpace("kCGColorSpaceGenericCMYK", 4)
    var isExtended: Bool { (name as String?)?.contains("Extended") ?? false }
    private(set) lazy var lights: Lights? = Lights(name as String? ?? "")
}
public func CGColorSpaceCreateDeviceRGB() -> CGColorSpace { CGColorSpace("kCGColorSpaceDeviceRGB", 3) }
public func CGColorSpaceCreateDeviceGray() -> CGColorSpace { CGColorSpace("kCGColorSpaceDeviceGray", 1) }
public func CGColorSpaceCreateDeviceCMYK() -> CGColorSpace { CGColorSpace("kCGColorSpaceDeviceCMYK", 4) }

/// The three lights that a space mixes its colours of, and how a number becomes the strength of one.
struct Lights {
    enum Curve { case screen, straight, power(CGFloat), video }
    /// To the lights of sRGB and back.
    let curve: Curve, to: [CGFloat], back: [CGFloat]
    init?(_ name: String) {
        typealias Six = [CGFloat]
        let d65: (CGFloat, CGFloat) = (0.3127, 0.329), srgb: Six = [0.64, 0.33, 0.3, 0.6, 0.15, 0.06], p3: Six = [0.68, 0.32, 0.265, 0.69, 0.15, 0.06], wide: Six = [0.708, 0.292, 0.17, 0.797, 0.131, 0.046]
        guard !name.contains("PQ"), !name.contains("HLG") else { return nil }
        let (six, white, curve): (Six, (CGFloat, CGFloat), Curve)
        switch name.replacingOccurrences(of: "kCGColorSpace", with: "").replacingOccurrences(of: "Extended", with: "") {
        case "SRGB", "DeviceRGB", "GenericRGB": (six, white, curve) = (srgb, d65, .screen)
        case "LinearSRGB", "GenericRGBLinear": (six, white, curve) = (srgb, d65, .straight)
        case "DisplayP3": (six, white, curve) = (p3, d65, .screen)
        case "LinearDisplayP3": (six, white, curve) = (p3, d65, .straight)
        case "DCIP3": (six, white, curve) = (p3, (0.314, 0.351), .power(2.6))
        case "ITUR_709": (six, white, curve) = (srgb, d65, .video)
        case "CoreMedia709": (six, white, curve) = (srgb, d65, .power(1.961))
        case "ITUR_2020": (six, white, curve) = (wide, d65, .video)
        case "ITUR_2020_sRGBGamma": (six, white, curve) = (wide, d65, .screen)
        case "LinearITUR_2020": (six, white, curve) = (wide, d65, .straight)
        case "AdobeRGB1998": (six, white, curve) = ([0.64, 0.33, 0.21, 0.71, 0.15, 0.06], d65, .power(563.0 / 256))
        case "ROMMRGB": (six, white, curve) = ([0.7347, 0.2653, 0.1596, 0.8404, 0.0366, 0.0001], (0.3457, 0.3585), .power(1.8))
        case "ACESCGLinear": (six, white, curve) = ([0.713, 0.293, 0.165, 0.83, 0.128, 0.044], (0.32168, 0.33767), .straight)
        default: return nil
        }
        self.curve = curve
        func light(_ x: CGFloat, _ y: CGFloat) -> [CGFloat] { [x / y, 1, (1 - x - y) / y] }
        /// What the strengths 1 of the lights make, which is the white.
        func whole(_ s: Six, _ w: (CGFloat, CGFloat)) -> [CGFloat] {
            let c = [light(s[0], s[1]), light(s[2], s[3]), light(s[4], s[5])], m = (0..<9).map { c[$0 % 3][$0 / 3] }, k = Self.times(Self.back(m), light(w.0, w.1))
            return (0..<9).map { m[$0] * k[$0 % 3] }
        }
        // White stays white: what the eye's three kinds of cells get of it is made the same.
        let cells: [CGFloat] = [0.8951, 0.2664, -0.1614, -0.7502, 1.7135, 0.0367, 0.0389, -0.0685, 1.0296], a = Self.times(cells, light(white.0, white.1)), b = Self.times(cells, light(d65.0, d65.1))
        let turned = Self.by(Self.back(cells), (0..<9).map { cells[$0] * b[$0 / 3] / a[$0 / 3] })
        to = Self.by(Self.back(whole(srgb, d65)), Self.by(turned, whole(six, white)))
        back = Self.back(to)
    }
    static func times(_ m: [CGFloat], _ v: [CGFloat]) -> [CGFloat] { (0..<3).map { m[3 * $0] * v[0] + m[3 * $0 + 1] * v[1] + m[3 * $0 + 2] * v[2] } }
    static func by(_ a: [CGFloat], _ b: [CGFloat]) -> [CGFloat] { (0..<9).map { let (r, c) = ($0 / 3, $0 % 3); return a[3 * r] * b[c] + a[3 * r + 1] * b[3 + c] + a[3 * r + 2] * b[6 + c] } }
    static func back(_ m: [CGFloat]) -> [CGFloat] {
        let c = [m[4] * m[8] - m[5] * m[7], m[2] * m[7] - m[1] * m[8], m[1] * m[5] - m[2] * m[4], m[5] * m[6] - m[3] * m[8], m[0] * m[8] - m[2] * m[6], m[2] * m[3] - m[0] * m[5], m[3] * m[7] - m[4] * m[6], m[1] * m[6] - m[0] * m[7], m[0] * m[4] - m[1] * m[3]], d = m[0] * c[0] + m[1] * c[3] + m[2] * c[6]
        return c.map { $0 / d }
    }
    func light(_ x: CGFloat) -> CGFloat {
        switch curve {
        case .screen: return CGColor.light(x)
        case .straight: return x
        case .power(let g): return x < 0 ? -pow(-x, g) : pow(x, g)
        case .video: let a = abs(x), l = a < 0.081 ? a / 4.5 : pow((a + 0.099) / 1.099, 1 / 0.45); return x < 0 ? -l : l
        }
    }
    func tone(_ x: CGFloat) -> CGFloat {
        switch curve {
        case .screen: return CGColor.tone(x)
        case .straight: return x
        case .power(let g): return x < 0 ? -pow(-x, 1 / g) : pow(x, 1 / g)
        case .video: let a = abs(x), t = a < 0.018 ? a * 4.5 : 1.099 * pow(a, 0.45) - 0.099; return x < 0 ? -t : t
        }
    }
}

public final class CGColor: Hashable, CustomStringConvertible, @unchecked Sendable {
    public let colorSpace: CGColorSpace?
    public let components: [CGFloat]?
    /// What is drawn instead, in this colour if it has none of its own.
    public let pattern: CGPattern?
    public init?(colorSpace: CGColorSpace, components: UnsafePointer<CGFloat>) { (self.colorSpace, self.components, pattern) = (colorSpace, Array(UnsafeBufferPointer(start: components, count: colorSpace.numberOfComponents + 1)), nil) }
    init(_ space: CGColorSpace, _ parts: [CGFloat], _ pattern: CGPattern? = nil) { (colorSpace, components, self.pattern) = (space, parts, pattern) }
    public convenience init(genericCMYKCyan c: CGFloat, magenta: CGFloat, yellow: CGFloat, black: CGFloat, alpha: CGFloat) { self.init(.inks, [c, magenta, yellow, black, alpha]) }
    public convenience init(genericGrayGamma2_2Gray gray: CGFloat, alpha: CGFloat) { self.init(.gray, [gray, alpha]) }
    public convenience init?(genericGrayGamma2_2 gray: CGFloat, alpha: CGFloat) { self.init(.gray, [gray, alpha]) }
    public convenience init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { self.init(.rgb, [red, green, blue, alpha]) }
    public convenience init(srgbRed red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { self.init(.rgb, [red, green, blue, alpha]) }
    public convenience init(gray: CGFloat, alpha: CGFloat) { self.init(.gray, [gray, alpha]) }
    public var alpha: CGFloat { components!.last! }
    public var numberOfComponents: Int { components!.count }
    public func copy(alpha: CGFloat) -> CGColor? { CGColor(colorSpace!, components!.dropLast() + [alpha], pattern) }
    public func copy() -> CGColor? { self }
    /// Without its pattern.
    var plain: CGColor { pattern == nil ? self : CGColor(colorSpace!.baseColorSpace ?? colorSpace!, components!) }
    /// Red, green, blue and opacity in sRGB, between 0 and 1.
    public var rgba: (red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
        let c = components!
        if pattern != nil { return (0, 0, 0, c.last ?? 1) }
        if let own = colorSpace!.own { let (r, g, b) = own.rgb(c); return (r, g, b, c.last ?? 1) }
        switch (colorSpace!.numberOfComponents, colorSpace!.name as String?) {
        case (1, let n?) where n.contains("Linear"): let g = Self.tone(c[0]); return (g, g, g, c[1])
        case (1, _): return (c[0], c[0], c[0], c[1])
        case (3, "kCGColorSpaceSRGB"), (3, "kCGColorSpaceDeviceRGB"), (3, "kCGColorSpaceExtendedSRGB"): return (c[0], c[1], c[2], c[3])
        case (3, "kCGColorSpaceDisplayP3"), (3, "kCGColorSpaceExtendedDisplayP3"):
            // To the light itself, from one triangle of colours to the other, and back.
            let (r, g, b) = (Self.light(c[0]), Self.light(c[1]), Self.light(c[2]))
            return (Self.tone(1.2249401 * r - 0.2249404 * g), Self.tone(-0.0420569 * r + 1.0420571 * g), Self.tone(-0.0196376 * r - 0.0786361 * g + 1.0982735 * b), c[3])
        case (4, _): let (r, g, b) = Self.ofInks(c[0], c[1], c[2], c[3]); return (r, g, b, c[4])
        case (3, "kCGColorSpaceGenericLab"): let (r, g, b) = PDFSpace.ofLab(c[0], c[1], c[2], [0.9642, 1, 0.8249]); return (r, g, b, c[3])
        case (3, "kCGColorSpaceGenericXYZ"): let (r, g, b) = PDFSpace.seen(c[0], c[1], c[2], [0.9642, 1, 0.8249]); return (r, g, b, c[3])
        case let (_, name):
            if let l = colorSpace!.lights { let v = Lights.times(l.to, [l.light(c[0]), l.light(c[1]), l.light(c[2])]).map(Self.tone); return (v[0], v[1], v[2], c[3]) }
            unready("CGColor in \(name ?? "another space")")
        }
    }
    public static func light(_ x: CGFloat) -> CGFloat { let a = abs(x), l = a <= 0.04045 ? a / 12.92 : pow((a + 0.055) / 1.055, 2.4); return x < 0 ? -l : l }
    public static func tone(_ x: CGFloat) -> CGFloat { let a = abs(x), t = a <= 0.0031308 ? a * 12.92 : 1.055 * pow(a, 1 / 2.4) - 0.055; return x < 0 ? -t : t }
    public func converted(to space: CGColorSpace, intent: CGColorRenderingIntent, options: CFDictionary?) -> CGColor? {
        let (r, g, b, a) = rgba, name = space.name as String? ?? ""
        if space.model == .pattern || space.model == .indexed { return nil }
        if space == colorSpace { return self }
        if space.numberOfComponents == 1 { return CGColor(space, [r == g && g == b ? r : 0.2126 * r + 0.7152 * g + 0.0722 * b, a]) }
        if space.numberOfComponents == 4 { let k = 1 - max(r, g, b); return CGColor(space, k >= 1 ? [0, 0, 0, 1, a] : [(1 - r - k) / (1 - k), (1 - g - k) / (1 - k), (1 - b - k) / (1 - k), k, a]) }
        guard space.numberOfComponents == 3, space.own == nil, let l = space.lights else { unready("CGColor.converted(to: \(name))") }
        if name.hasSuffix("LinearSRGB") { return CGColor(space, [Self.light(r), Self.light(g), Self.light(b), a]) }
        if name.hasSuffix("DisplayP3"), !name.contains("Linear") {
            let (r, g, b) = (Self.light(r), Self.light(g), Self.light(b))
            return CGColor(space, [Self.tone(0.8224621 * r + 0.177538 * g), Self.tone(0.0331941 * r + 0.9668058 * g), Self.tone(0.0170827 * r + 0.0723974 * g + 0.9105199 * b), a])
        }
        if name.hasSuffix("SRGB") || name.hasSuffix("DeviceRGB") || name.hasSuffix("GenericRGB") { return CGColor(space, [r, g, b, a]) }
        return CGColor(space, Lights.times(l.back, [Self.light(r), Self.light(g), Self.light(b)]).map(l.tone) + [a])
    }
    public static let black = CGColor(gray: 0, alpha: 1), white = CGColor(gray: 1, alpha: 1), clear = CGColor(gray: 0, alpha: 0)
    public static func == (a: CGColor, b: CGColor) -> Bool { a === b || a.colorSpace == b.colorSpace && a.components == b.components && a.pattern === b.pattern }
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
    public init?(colorSpace: CGColorSpace, colorComponents c: UnsafePointer<CGFloat>, locations: UnsafePointer<CGFloat>?, count: Int) {
        guard count > 0, colorSpace.model != .pattern, colorSpace.model != .indexed else { return nil }
        let n = colorSpace.numberOfComponents + 1
        stops = (0..<count).map { i in (CGColor(colorSpace, (0..<n).map { c[i * n + $0] }), locations?[i] ?? (count == 1 ? 0 : CGFloat(i) / CGFloat(count - 1))) }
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
