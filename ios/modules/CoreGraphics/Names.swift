import Foundation

// Names of Core Graphics that C has beside those that Swift gave it, and what it says of light that is brighter than white.

// MARK: Memory of an app's own

public typealias CGBitmapContextReleaseDataCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void
public typealias CGDataProviderGetBytesCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer, Int) -> Int
public typealias CGDataProviderSkipForwardCallback = @convention(c) (UnsafeMutableRawPointer?, off_t) -> off_t
public typealias CGDataProviderRewindCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public typealias CGDataProviderReleaseInfoCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public typealias CGDataProviderGetBytePointerCallback = @convention(c) (UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public typealias CGDataProviderReleaseBytePointerCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer) -> Void
public typealias CGDataProviderGetBytesAtPositionCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer, off_t, Int) -> Int
public typealias CGDataProviderReleaseDataCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Void
@_foreign public struct CGDataProviderSequentialCallbacks {
    public var version: UInt32 = 0, getBytes: CGDataProviderGetBytesCallback?, skipForward: CGDataProviderSkipForwardCallback?, rewind: CGDataProviderRewindCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?
    public init() {}
    public init(version: UInt32, getBytes: CGDataProviderGetBytesCallback?, skipForward: CGDataProviderSkipForwardCallback?, rewind: CGDataProviderRewindCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?) {
        (self.version, self.getBytes, self.skipForward, self.rewind, self.releaseInfo) = (version, getBytes, skipForward, rewind, releaseInfo)
    }
}
@_foreign public struct CGDataProviderDirectCallbacks {
    public var version: UInt32 = 0, getBytePointer: CGDataProviderGetBytePointerCallback?, releaseBytePointer: CGDataProviderReleaseBytePointerCallback?, getBytesAtPosition: CGDataProviderGetBytesAtPositionCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?
    public init() {}
    public init(version: UInt32, getBytePointer: CGDataProviderGetBytePointerCallback?, releaseBytePointer: CGDataProviderReleaseBytePointerCallback?, getBytesAtPosition: CGDataProviderGetBytesAtPositionCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?) {
        (self.version, self.getBytePointer, self.releaseBytePointer, self.getBytesAtPosition, self.releaseInfo) = (version, getBytePointer, releaseBytePointer, getBytesAtPosition, releaseInfo)
    }
}
extension CGDataProvider {
    /// The memory is the app's until nobody has this any more, and is looked at when somebody wants it.
    public convenience init?(dataInfo info: UnsafeMutableRawPointer?, data: UnsafeRawPointer, size: Int, releaseData: CGDataProviderReleaseDataCallback) {
        self.init({ Data(bytes: data, count: size) })
        ends = { releaseData(info, data, size) }
    }
    public convenience init?(sequentialInfo info: UnsafeMutableRawPointer?, callbacks c: UnsafePointer<CGDataProviderSequentialCallbacks>) {
        let c = c.pointee
        guard let get = c.getBytes else { return nil }
        self.init({
            c.rewind?(info)
            var all = Data(), part = [UInt8](repeating: 0, count: 1 << 16)
            while true { let n = part.withUnsafeMutableBytes { get(info, $0.baseAddress!, $0.count) }; if n <= 0 { return all }; all.append(contentsOf: part[..<n]) }
        })
        ends = { c.releaseInfo?(info) }
    }
    public convenience init?(directInfo info: UnsafeMutableRawPointer?, size: off_t, callbacks c: UnsafePointer<CGDataProviderDirectCallbacks>) {
        let c = c.pointee, n = Int(size)
        guard c.getBytePointer != nil || c.getBytesAtPosition != nil else { return nil }
        self.init({
            if let p = c.getBytePointer?(info) { let d = Data(bytes: p, count: n); c.releaseBytePointer?(info, p); return d }
            var all = Data(count: n)
            let got = all.withUnsafeMutableBytes { c.getBytesAtPosition?(info, $0.baseAddress!, 0, n) ?? 0 }
            return all.prefix(got)
        })
        ends = { c.releaseInfo?(info) }
    }
    public convenience init?(filename: UnsafePointer<CChar>) { self.init(url: URL(fileURLWithPath: String(cString: filename)) as CFURL) }
}
extension CGContext {
    public convenience init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace?, bitmapInfo: CGBitmapInfo, releaseCallback: CGBitmapContextReleaseDataCallback?, releaseInfo: UnsafeMutableRawPointer?) {
        guard let space = space ?? (bitmapInfo.rawValue & 0x1F == CGImageAlphaInfo.alphaOnly.rawValue ? CGColorSpaceCreateDeviceGray() : nil) else { return nil }
        self.init(data: data, width: width, height: height, bitsPerComponent: bitsPerComponent, bytesPerRow: bytesPerRow, space: space, bitmapInfo: bitmapInfo.rawValue)
        if let releaseCallback { ends = { releaseCallback(releaseInfo, data) } }
    }
}
extension CGDataConsumerCallbacks { public init() { self.init(putBytes: nil, releaseConsumer: nil) } }
extension CGFunctionCallbacks { public init() { self.init(version: 0, evaluate: nil, releaseInfo: nil) } }
extension CGPatternCallbacks { public init() { self.init(version: 0, drawPattern: nil, releaseInfo: nil) } }

public typealias CGPathApplierFunction = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CGPathElement>) -> Void
public typealias CGPathApplyBlock = (UnsafePointer<CGPathElement>) -> Void
extension CGPath { public func apply(info: UnsafeMutableRawPointer?, function f: CGPathApplierFunction) { applyWithBlock { f(info, $0) } } }

// MARK: How px lie in memory

@_foreign public enum CGImageComponentInfo: UInt32, Sendable { case integer = 0, float = 0x100 }
extension CGImageByteOrderInfo {
    public static var order16Host: CGImageByteOrderInfo { .order16Little }
    public static var order32Host: CGImageByteOrderInfo { .order32Little }
}
extension CGBitmapInfo {
    public init(alpha: CGImageAlphaInfo = .none, component: CGImageComponentInfo = .integer, byteOrder: CGImageByteOrderInfo = .orderDefault, pixelFormat: CGImagePixelFormatInfo = .packed) { self.init(rawValue: alpha.rawValue | component.rawValue | byteOrder.rawValue | pixelFormat.rawValue) }
    private func with(_ mask: UInt32, _ v: UInt32) -> Self { Self(rawValue: rawValue & ~mask | v) }
    public var alpha: CGImageAlphaInfo { get { CGImageAlphaInfo(rawValue: rawValue & 0x1F) ?? .none } set { self = with(0x1F, newValue.rawValue) } }
    public var component: CGImageComponentInfo { get { CGImageComponentInfo(rawValue: rawValue & 0xF00) ?? .integer } set { self = with(0xF00, newValue.rawValue) } }
    public var byteOrder: CGImageByteOrderInfo { get { CGImageByteOrderInfo(rawValue: rawValue & 0x7000) ?? .orderDefault } set { self = with(0x7000, newValue.rawValue) } }
    public var pixelFormat: CGImagePixelFormatInfo { get { CGImagePixelFormatInfo(rawValue: rawValue & 0xF0000) ?? .packed } set { self = with(0xF0000, newValue.rawValue) } }
}
@_foreign public enum CGBitmapLayout: UInt32, Sendable { case alphaOnly, gray, grayAlpha, rgba, argb, rgbx, xrgb, bgra, bgrx, abgr, xbgr, cmyk }
@_foreign public enum CGComponent: UInt32, Sendable { case unknown, integer8Bit, integer10Bit, integer16Bit, integer32Bit, float16Bit, float32Bit }
@_foreign public struct CGColorModel: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static var gray: CGColorModel { .init(rawValue: 1) }
    public static var rgb: CGColorModel { .init(rawValue: 2) }
    public static var cmyk: CGColorModel { .init(rawValue: 4) }
    public static var lab: CGColorModel { .init(rawValue: 8) }
    public static var deviceN: CGColorModel { .init(rawValue: 16) }
}
/// What somebody drew, all in all.
@_foreign public struct CGContentInfo: Sendable {
    public var deepestImageComponent = CGComponent.unknown, contentColorModels: CGColorModel = [], hasWideGamut = false, hasTransparency = false, largestContentHeadroom: Float = 0
    public init() {}
    public init(deepestImageComponent: CGComponent, contentColorModels: CGColorModel, hasWideGamut: Bool, hasTransparency: Bool, largestContentHeadroom: Float) {
        (self.deepestImageComponent, self.contentColorModels, self.hasWideGamut, self.hasTransparency, self.largestContentHeadroom) = (deepestImageComponent, contentColorModels, hasWideGamut, hasTransparency, largestContentHeadroom)
    }
}

// MARK: Spaces

public let kCGColorSpaceExtendedRange: CFString = "kCGColorSpaceExtendedRange"
extension CGColorSpace {
    /// What goes before a name's own part says how far its numbers go, and whether they are light.
    fileprivate func named(extended: Bool, linear: Bool) -> CGColorSpace? {
        guard var n = name as String?, n.hasPrefix("kCGColorSpace"), !isHDR() else { return nil }
        n = n.replacingOccurrences(of: "kCGColorSpace", with: "").replacingOccurrences(of: "Extended", with: "").replacingOccurrences(of: "Linear", with: "")
        if n == "GenericRGB" || n.hasPrefix("Device") { n = "SRGB" }
        guard ["SRGB", "DisplayP3", "ITUR_2020", "Gray", "GenericGrayGamma2_2"].contains(n) else { return !extended && !linear ? self : nil }
        if n.contains("Gray") { n = extended || linear ? "Gray" : "GenericGrayGamma2_2" }
        return CGColorSpace(name: "kCGColorSpace\(extended ? "Extended" : "")\(linear ? "Linear" : "")\(n)" as CFString)
    }
    public convenience init?(iccBasedNComponents n: Int, range: UnsafePointer<CGFloat>?, profile: CGDataProvider, alternate: CGColorSpace?) {
        guard let d = profile.data, ICCProfile([UInt8](d as Data))?.count == n else { guard let alternate, alternate.numberOfComponents == n else { return nil }; self.init(alternate.name as String?, n, alternate.model, own: alternate.own, base: alternate.baseColorSpace); return }
        self.init(iccData: d)
    }
    /// Its name, or its profile.
    public func copyPropertyList() -> CFPropertyList? { name ?? copyICCData() }
    public convenience init?(propertyListPlist p: CFPropertyList) { if let n = p as? String { self.init(name: n as CFString) } else if let d = p as? Data { self.init(iccData: d as CFData) } else { return nil } }
}
private var linear: (CGColorSpace) -> Bool { { ($0.name as String?)?.contains("Linear") == true } }
public func CGColorSpaceCreateLinearized(_ s: CGColorSpace) -> CGColorSpace? { s.named(extended: s.isExtended, linear: true) }
public func CGColorSpaceCreateExtended(_ s: CGColorSpace) -> CGColorSpace? { s.named(extended: true, linear: linear(s)) }
public func CGColorSpaceCreateExtendedLinearized(_ s: CGColorSpace) -> CGColorSpace? { s.named(extended: true, linear: true) }
public func CGColorSpaceCreateCopyWithStandardRange(_ s: CGColorSpace) -> CGColorSpace { s.isExtended ? s.named(extended: false, linear: linear(s)) ?? s : s }
public func CGColorSpaceCopyBaseColorSpace(_ s: CGColorSpace) -> CGColorSpace { s.isHDR() ? CGColorSpace(name: ((s.name as String?) ?? "").replacingOccurrences(of: "_PQ", with: "").replacingOccurrences(of: "_HLG", with: "").replacingOccurrences(of: "2100", with: "2020") as CFString) ?? s : s.named(extended: false, linear: false) ?? s }
/// A profile as ColorSync has it, which no phone gives anybody.
public final class ColorSyncProfile: @unchecked Sendable { private init() {} }
public func CGColorSpaceCreateWithColorSyncProfile(_ p: ColorSyncProfile?, _ options: CFDictionary?) -> CGColorSpace? { nil }

@_foreign public struct CGColorBufferFormat: Sendable {
    public var version: UInt32 = 0, bitmapInfo: CGBitmapInfo = [], bitsPerComponent = 0, bitsPerPixel = 0, bytesPerRow = 0
    public init() {}
    public init(version: UInt32, bitmapInfo: CGBitmapInfo, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int) { (self.version, self.bitmapInfo, self.bitsPerComponent, self.bitsPerPixel, self.bytesPerRow) = (version, bitmapInfo, bitsPerComponent, bitsPerPixel, bytesPerRow) }
}
@_foreign public struct CGColorDataFormat: @unchecked Sendable {
    public var version: UInt32 = 0, colorspace_info: Unmanaged<CFTypeRef>!, bitmap_info: CGBitmapInfo = [], bits_per_component = 0, bytes_per_row = 0, intent = CGColorRenderingIntent.defaultIntent, decode: UnsafeMutablePointer<CGFloat>!
    public init() {}
    public init(version: UInt32, colorspace_info: Unmanaged<CFTypeRef>!, bitmap_info: CGBitmapInfo, bits_per_component: Int, bytes_per_row: Int, intent: CGColorRenderingIntent, decode: UnsafeMutablePointer<CGFloat>!) {
        (self.version, self.colorspace_info, self.bitmap_info, self.bits_per_component, self.bytes_per_row, self.intent, self.decode) = (version, colorspace_info, bitmap_info, bits_per_component, bytes_per_row, intent, decode)
    }
}
@_foreign public enum CGColorConversionInfoTransformType: UInt32, Sendable { case transformFromSpace, transformToSpace, transformApplySpace }
/// The way from one space to another, for px in an app's own memory.
public final class CGColorConversionInfo: @unchecked Sendable {
    private let from: CGColorSpace, to: CGColorSpace
    public init?(src: CGColorSpace, dst: CGColorSpace) { guard [.rgb, .monochrome, .cmyk, .lab, .XYZ].contains(src.model), [.rgb, .monochrome, .cmyk].contains(dst.model) else { return nil }; (from, to) = (src, dst) }
    public convenience init?(optionsSrc: CGColorSpace, dst: CGColorSpace, options: CFDictionary?) { self.init(src: optionsSrc, dst: dst) }
    public static var typeID: CFTypeID { 293 }
    public func convert(width: Int, height: Int, to d: UnsafeMutableRawPointer, format df: CGColorBufferFormat, from s: UnsafeRawPointer, format sf: CGColorBufferFormat, options: CFDictionary?) -> Bool {
        guard let a = Lay(sf, from.numberOfComponents), let b = Lay(df, to.numberOfComponents) else { return false }
        var last: (key: [CGFloat], made: [CGFloat])?
        for y in 0..<height { for x in 0..<width {
            var c = a.read(s + y * sf.bytesPerRow + x * sf.bitsPerPixel / 8)
            let cover = c.removeLast()
            if a.isMultiplied, cover > 0 { c = c.map { $0 / cover } }
            if last?.key != c { last = (c, CGColor(colorSpace: from, components: c + [1])?.converted(to: to, intent: .defaultIntent, options: nil)?.components?.dropLast() ?? []) }
            guard let made = last?.made, !made.isEmpty else { return false }
            b.write((b.isMultiplied ? made.map { $0 * cover } : made) + [cover], d + y * df.bytesPerRow + x * df.bitsPerPixel / 8)
        } }
        return true
    }
    /// How the parts of a px lie: each as a number, and the cover at last.
    private struct Lay {
        let size: Int, isFloat: Bool, places: [Int], cover: Int?, isMultiplied: Bool, isSwapped: Bool
        init?(_ f: CGColorBufferFormat, _ n: Int) {
            let bits = f.bitsPerComponent, all = bits > 0 ? f.bitsPerPixel / bits : 0, alpha = f.bitmapInfo.alpha, order = f.bitmapInfo.byteOrder
            guard [8, 16, 32].contains(bits), all >= n, f.bitmapInfo.component == .float ? bits > 8 : bits < 32 else { return nil }
            (size, isFloat, isMultiplied) = (bits / 8, f.bitmapInfo.component == .float, alpha == .premultipliedFirst || alpha == .premultipliedLast)
            var at = Array(0..<all)
            // Four bytes as one number, the lowest first: the other way round.
            if bits == 8, order == .order32Little, all == 4 { at.reverse() } else if bits == 8, order == .order16Little, all == 2 { at.reverse() }
            isSwapped = bits == 16 && order != .order16Little || bits == 32 && order != .order32Little
            let first = [.first, .premultipliedFirst, .noneSkipFirst].contains(alpha)
            places = Array(at[(first ? 1 : 0)..<(first ? 1 : 0) + n])
            cover = [.none, .noneSkipFirst, .noneSkipLast].contains(alpha) ? nil : first ? at[0] : at[n]
        }
        private func number(_ p: UnsafeRawPointer, _ i: Int) -> CGFloat {
            if size == 1 { return CGFloat(p.load(fromByteOffset: i, as: UInt8.self)) / 255 }
            if size == 2 { var v = p.loadUnaligned(fromByteOffset: 2 * i, as: UInt16.self); if isSwapped { v = v.byteSwapped }; return isFloat ? CGFloat(Float16(bitPattern: v)) : CGFloat(v) / 65535 }
            var v = p.loadUnaligned(fromByteOffset: 4 * i, as: UInt32.self)
            if isSwapped { v = v.byteSwapped }
            return CGFloat(Float(bitPattern: v))
        }
        private func put(_ c: CGFloat, _ p: UnsafeMutableRawPointer, _ i: Int) {
            let k = min(1, max(0, c))
            if size == 1 { p.storeBytes(of: UInt8((k * 255).rounded()), toByteOffset: i, as: UInt8.self); return }
            if size == 2 { let v = isFloat ? Float16(c).bitPattern : UInt16((k * 65535).rounded()); p.storeBytes(of: isSwapped ? v.byteSwapped : v, toByteOffset: 2 * i, as: UInt16.self); return }
            let v = Float(c).bitPattern
            p.storeBytes(of: isSwapped ? v.byteSwapped : v, toByteOffset: 4 * i, as: UInt32.self)
        }
        func read(_ p: UnsafeRawPointer) -> [CGFloat] { places.map { number(p, $0) } + [cover.map { number(p, $0) } ?? 1] }
        func write(_ c: [CGFloat], _ p: UnsafeMutableRawPointer) { for (i, v) in zip(places, c) { put(v, p, i) }; if let cover { put(c.last!, p, cover) } }
    }
}
public func CGConvertColorDataWithFormat(_ w: Int, _ h: Int, _ d: UnsafeMutableRawPointer!, _ df: CGColorDataFormat, _ s: UnsafeMutableRawPointer!, _ sf: CGColorDataFormat, _ options: CFDictionary!) -> Bool {
    guard let a = sf.colorspace_info?.takeUnretainedValue() as? CGColorSpace, let b = df.colorspace_info?.takeUnretainedValue() as? CGColorSpace, let way = CGColorConversionInfo(src: a, dst: b) else { return false }
    func format(_ f: CGColorDataFormat, _ n: Int) -> CGColorBufferFormat { CGColorBufferFormat(version: 0, bitmapInfo: f.bitmap_info, bitsPerComponent: f.bits_per_component, bitsPerPixel: f.bits_per_component * (f.bitmap_info.alpha == .none ? n : n + 1), bytesPerRow: f.bytes_per_row) }
    return way.convert(width: w, height: h, to: d, format: format(df, b.numberOfComponents), from: s, format: format(sf, a.numberOfComponents), options: options)
}
extension CGColor {
    public static let conversionBlackPointCompensation: CFString = "kCGColorConversionBlackPointCompensation", conversionTRCSize: CFString = "kCGColorConversionTRCSize"
    /// How many times brighter than white the space lets it be: that much is only kept for a space that goes on above white.
    public convenience init?(headroom: Float, colorSpace: CGColorSpace, red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
        guard headroom == 0 || headroom >= 1, colorSpace.model == .rgb, headroom <= 1 || colorSpace.isExtended || colorSpace.isHDR() else { return nil }
        if headroom > 1 { unready("a colour that is brighter than white (headroom)") }
        self.init(colorSpace: colorSpace, components: [red, green, blue, alpha])
    }
    public var contentHeadroom: Float { colorSpace.map { $0.isHDR() ? kCGDefaultHDRImageContentHeadroom : $0.isExtended ? 0 : 1 } ?? 1 }
}
extension CGGradient {
    public convenience init?(headroom: Float, colorSpace: CGColorSpace, colorComponents c: UnsafePointer<CGFloat>, locations l: UnsafePointer<CGFloat>?, count: Int) {
        if headroom > 1 { unready("a gradient that is brighter than white (headroom)") }
        self.init(colorSpace: colorSpace, colorComponents: c, locations: l, count: count)
    }
    public var contentHeadroom: Float { 1 }
}
extension CGShading {
    public convenience init?(axialHeadroom h: Float, space: CGColorSpace, start: CGPoint, end: CGPoint, function: CGFunction, extendStart: Bool, extendEnd: Bool) {
        if h > 1 { unready("a shading that is brighter than white (headroom)") }
        self.init(axialSpace: space, start: start, end: end, function: function, extendStart: extendStart, extendEnd: extendEnd)
    }
    public convenience init?(radialHeadroom h: Float, space: CGColorSpace, start: CGPoint, startRadius: CGFloat, end: CGPoint, endRadius: CGFloat, function: CGFunction, extendStart: Bool, extendEnd: Bool) {
        if h > 1 { unready("a shading that is brighter than white (headroom)") }
        self.init(radialSpace: space, start: start, startRadius: startRadius, end: end, endRadius: endRadius, function: function, extendStart: extendStart, extendEnd: extendEnd)
    }
    public var contentHeadroom: Float { 1 }
}

// MARK: Brighter than white

@_foreign public enum CGToneMapping: UInt32, Sendable { case `default`, imageSpecificLumaScaling, referenceWhiteBased, ituRecommended, exrGamma, none, headroomAdaptiveGainCurve }
public var CG_HDR_BT_2100: Int32 { 1 }
public let kCGUse100nitsHLGOOTF: CFString = "kCGUse100nitsHLGOOTF", kCGUseBT1886ForCoreVideoGamma: CFString = "kCGUseBT1886ForCoreVideoGamma", kCGSkipBoostToHDR: CFString = "kCGSkipBoostToHDR", kCGUseLegacyHDREcosystem: CFString = "kCGUseLegacyHDREcosystem"
public let kCGEXRToneMappingGammaDefog: CFString = "kCGEXRToneMappingGammaDefog", kCGEXRToneMappingGammaExposure: CFString = "kCGEXRToneMappingGammaExposure", kCGEXRToneMappingGammaKneeLow: CFString = "kCGEXRToneMappingGammaKneeLow", kCGEXRToneMappingGammaKneeHigh: CFString = "kCGEXRToneMappingGammaKneeHigh"
public enum CGContentToneMappingInfo: Sendable {
    public enum LightLevel: Equatable, Sendable { case relative(Float), nits(Int) }
    public enum DynamicRange: Equatable, Sendable { case standard, constrained, high }
    public struct DefaultOptions: Sendable {
        public var contentAverageLightLevel: LightLevel, preferredDynamicRange: DynamicRange
        public init() { self.init(contentAverageLightLevel: .relative(0), preferredDynamicRange: .standard) }
        public init(contentAverageLightLevel: LightLevel = .relative(0), preferredDynamicRange: DynamicRange = .standard) { (self.contentAverageLightLevel, self.preferredDynamicRange) = (contentAverageLightLevel, preferredDynamicRange) }
    }
    public struct EXRGammaOptions: Sendable {
        public var defog: Float, exposure: Float, kneeLow: Float, kneeHigh: Float
        public init() { self.init(defog: 0) }
        public init(defog: Float = 0, exposure: Float = 0, kneeHigh: Float = 5, kneeLow: Float = 0) { (self.defog, self.exposure, self.kneeLow, self.kneeHigh) = (defog, exposure, kneeLow, kneeHigh) }
    }
    public struct ITURecommendedOptions: Sendable {
        public var use100nitsHLGOOTF: Bool, useBT1886ForCoreVideoGamma: Bool, skipBoostToHDR: Bool, useLegacyHDREcosystem: Bool
        public init() { self.init(skipBoostToHDR: true) }
        public init(skipBoostToHDR: Bool = true, use100nitsHLGOOTF: Bool = true, useBT1886ForCoreVideoGamma: Bool = true, useLegacyHDREcosystem: Bool = true) { (self.skipBoostToHDR, self.use100nitsHLGOOTF, self.useBT1886ForCoreVideoGamma, self.useLegacyHDREcosystem) = (skipBoostToHDR, use100nitsHLGOOTF, useBT1886ForCoreVideoGamma, useLegacyHDREcosystem) }
    }
    case `default`(DefaultOptions), imageSpecificLumaScaling(DefaultOptions), referenceWhiteBased(DefaultOptions), ituRecommended(ITURecommendedOptions), exrGamma(EXRGammaOptions), none
}
extension CGImage {
    public convenience init?(headroom: Float, width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard headroom == 0 || headroom >= 1 else { return nil }
        self.init(width: width, height: height, bitsPerComponent: bitsPerComponent, bitsPerPixel: bitsPerPixel, bytesPerRow: bytesPerRow, space: space, bitmapInfo: bitmapInfo, provider: provider, decode: decode, shouldInterpolate: shouldInterpolate, intent: intent)
        headroomGiven = headroom
    }
    /// The same px, of which something else can be said.
    fileprivate func anew() -> CGImage? { colorSpace.flatMap { copy(colorSpace: $0) } }
    public var byteOrderInfo: CGImageByteOrderInfo { bitmapInfo.byteOrder }
    public var shouldToneMap: Bool { contentHeadroom > 1 }
    public var containsImageSpecificToneMappingMetadata: Bool { false }
    /// Nobody counted them yet.
    public var calculatedContentHeadroom: Float { 0 }
    public var calculatedContentAverageLightLevel: Float { 0 }
    public func copyWithCalculatedHDRStats() -> CGImage? { unready("how bright a picture is (copyWithCalculatedHDRStats)") }
    public func copy(contentAverageLightLevel v: Float) -> CGImage? { guard v >= 0, let c = anew() else { return nil }; (c.headroomGiven, c.contentAverageLightLevel) = (headroomGiven, v); return c }
}
public func CGImageCreateCopyWithContentHeadroom(_ h: Float, _ i: CGImage) -> CGImage? { guard h == 0 || h >= 1, let c = i.anew() else { return nil }; c.headroomGiven = h; return c }
/// Memory that is made once somebody draws, as large and as deep as what they drew asks for.
public final class CGRenderingBufferProvider: @unchecked Sendable {
    public protocol Info: AnyObject { func lock() -> UnsafeMutableRawPointer?; func unlock(_: UnsafeMutableRawPointer) }
    private init() {}
}
/// What its parts are in C.
public struct __CGBitmapParameters: @unchecked Sendable {
    public var width = 0, height = 0, bytesPerPixel = 0, alignedBytesPerRow = 0, component = CGComponent.unknown, layout = CGBitmapLayout.rgba, format = CGImagePixelFormatInfo.packed, hasPremultipliedAlpha = true, byteOrder = CGImageByteOrderInfo.orderDefault, edrTargetHeadroom: Float = 0
}
@dynamicMemberLookup public struct CGBitmapParameters: @unchecked Sendable {
    private var own = __CGBitmapParameters()
    public var colorSpace: CGColorSpace
    public subscript<T>(dynamicMember k: WritableKeyPath<__CGBitmapParameters, T>) -> T { get { own[keyPath: k] } set { own[keyPath: k] = newValue } }
    public subscript<T>(dynamicMember k: KeyPath<__CGBitmapParameters, T>) -> T { own[keyPath: k] }
}
extension CGContext {
    public struct AuxiliaryInfo: Sendable {
        public var maximumBitDepth: CGComponent
        public init() { self.init(maximumBitDepth: .float16Bit) }
        public init(maximumBitDepth: CGComponent = .float16Bit) { self.maximumBitDepth = maximumBitDepth }
    }
    /// How what is brighter than white is made darker, which nothing here is.
    public var contentToneMappingInfo: CGContentToneMappingInfo { get { .default(.init()) } set { if case .default = newValue { return }; if case .none = newValue { return }; unready("making what is brighter than white darker by a way that an app chose (contentToneMappingInfo)") } }
    /// What isn't brighter than white is drawn as ever.
    public func draw(_ i: CGImage, in r: CGRect, by way: CGToneMapping = .default, options: CFDictionary?) -> Bool {
        if i.contentHeadroom > 1, way != .none, way != .default { unready("making what is brighter than white darker by a way that an app chose (CGToneMapping)") }
        draw(i, in: r)
        return true
    }
    /// Nothing waits to be told.
    public func synchronizeAttributes() {}
}
public func CGContextGetEDRTargetHeadroom(_ c: CGContext) -> Float { 0 }

// MARK: Errors, and names of C

@_foreign public enum CGError: Int32, Sendable { case success = 0, failure = 1000, illegalArgument, invalidConnection, invalidContext, cannotComplete, notImplemented = 1006, rangeCheck, typeCheck, invalidOperation = 1010, noneAvailable }
public typealias CGErrorCallback = @convention(c) () -> Void
/// No error of Core Graphics is told that way here.
public func CGErrorSetCallback(_ f: CGErrorCallback!) {}
public typealias CGPDFArrayApplierBlock = (Int, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool
public typealias CGPDFDictionaryApplierBlock = (UnsafePointer<CChar>, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool
public let CGPointZero = CGPoint.zero, CGSizeZero = CGSize.zero, CGRectZero = CGRect.zero
public func CGAffineTransformMake(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ x: CGFloat, _ y: CGFloat) -> CGAffineTransform { CGAffineTransform(a: a, b: b, c: c, d: d, tx: x, ty: y) }
public func CGPointMakeWithDictionaryRepresentation(_ d: CFDictionary, _ to: UnsafeMutablePointer<CGPoint>) -> Bool { guard let p = CGPoint(dictionaryRepresentation: d) else { return false }; to.pointee = p; return true }
public func CGSizeMakeWithDictionaryRepresentation(_ d: CFDictionary, _ to: UnsafeMutablePointer<CGSize>) -> Bool { guard let s = CGSize(dictionaryRepresentation: d) else { return false }; to.pointee = s; return true }
public func CGRectMakeWithDictionaryRepresentation(_ d: CFDictionary, _ to: UnsafeMutablePointer<CGRect>) -> Bool { guard let r = CGRect(dictionaryRepresentation: d) else { return false }; to.pointee = r; return true }
public func lgamma(_ x: CGFloat) -> (CGFloat, Int) { let (v, sign) = lgamma(Double(x)); return (CGFloat(v), sign) }
public func tgamma(_ x: CGFloat) -> CGFloat { CGFloat(tgamma(Double(x))) }
public func j0(_ x: CGFloat) -> CGFloat { CGFloat(j0(Double(x))) }
public func j1(_ x: CGFloat) -> CGFloat { CGFloat(j1(Double(x))) }
public func jn(_ n: Int, _ x: CGFloat) -> CGFloat { CGFloat(jn(n, Double(x))) }
public func y0(_ x: CGFloat) -> CGFloat { CGFloat(y0(Double(x))) }
public func y1(_ x: CGFloat) -> CGFloat { CGFloat(y1(Double(x))) }
public func yn(_ n: Int, _ x: CGFloat) -> CGFloat { CGFloat(yn(n, Double(x))) }

// MARK: Files of PDF

public let kCGPDFOutlineTitle: CFString = "Title", kCGPDFOutlineChildren: CFString = "Children", kCGPDFOutlineDestination: CFString = "Destination", kCGPDFOutlineDestinationRect: CFString = "DestinationRect"
public let kCGPDFXOutputIntentSubtype: CFString = "S", kCGPDFXOutputConditionIdentifier: CFString = "OutputConditionIdentifier", kCGPDFXOutputCondition: CFString = "OutputCondition", kCGPDFXRegistryName: CFString = "RegistryName", kCGPDFXInfo: CFString = "Info", kCGPDFXDestinationOutputProfile: CFString = "DestOutputProfile"
@_foreign public enum CGPDFTagType: Int32, Sendable {
    case document = 100, part, art, section, div, blockQuote, caption, TOC, TOCI, index, nonStructure, `private`
    case paragraph = 200, header, header1, header2, header3, header4, header5, header6
    case list = 300, listItem, label, listBody
    case table = 400, tableRow, tableHeaderCell, tableDataCell, tableHeader, tableBody, tableFooter
    case span = 500, quote, note, reference, bibliography, code, link, annotation, ruby = 600, rubyBaseText, rubyAnnotationText, rubyPunctuation, warichu, warichuText, warichuPunctiation
    case figure = 700, formula, form, object = 800, artifact
}
@_foreign public struct CGPDFTagProperty: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: CFString
    public init(rawValue: CFString) { self.rawValue = rawValue }
    public static let actualText = Self(rawValue: "ActualText"), alternativeText = Self(rawValue: "Alt"), titleText = Self(rawValue: "T"), languageText = Self(rawValue: "Lang")
}
public func CGPDFContextSetOutline(_ c: CGContext, _ o: CFDictionary?) { c.pages?.outline = o as? [String: Any] }
private let tags = "what a page of PDF says of its parts, for who has it read aloud (tags)"
public func CGPDFContextBeginTag(_ c: CGContext, _ t: CGPDFTagType, _ about: CFDictionary) { if c.pages != nil { unready(tags) } }
public func CGPDFContextEndTag(_ c: CGContext) {}
public func CGPDFContextSetParentTree(_ c: CGContext, _ d: CGPDFDictionaryRef) { unready(tags) }
public func CGPDFContextSetIDTree(_ c: CGContext, _ d: CGPDFDictionaryRef) { unready(tags) }
public func CGPDFContextSetPageTagStructureTree(_ c: CGContext, _ d: CFDictionary) { unready(tags) }
public final class CGPDFMarkedContentItem: @unchecked Sendable { private init() {} }
public final class CGPDFStructureElement: @unchecked Sendable {
    public struct Attributes: Sendable {
        public var title: String?, language: Locale.Language?, alternativeText: String?, expansionText: String?, actualText: String?
        public init(title: String? = nil, language: Locale.Language? = nil, alternativeText: String? = nil, expansionText: String? = nil, actualText: String? = nil) { (self.title, self.language, self.alternativeText, self.expansionText, self.actualText) = (title, language, alternativeText, expansionText, actualText) }
    }
    public var attributes = Attributes()
    public init(tagType: CGPDFTagType) {}
    public func addChild(_ e: CGPDFStructureElement) -> OSStatus { unready(tags) }
    public func addMarkedContentItem(_ i: CGPDFMarkedContentItem) -> OSStatus { unready(tags) }
}
extension CGContext {
    public func addStructureTreeRootChild(_ e: CGPDFStructureElement) -> OSStatus { unready(tags) }
    public func beginMarkedContentSequence(_ t: CGPDFTagType) -> CGPDFMarkedContentItem? { pages == nil ? nil : unready(tags) }
    public func beginNonStructuralMarkedContentSequence(_ t: CGPDFTagType) { if pages != nil { unready(tags) } }
    public func endMarkedContentSequence() {}
    public func beginObjectReference() -> CGPDFMarkedContentItem? { pages == nil ? nil : unready(tags) }
    public func endObjectReference() {}
}
extension CGPDFDocument {
    /// As `CGPDFContextSetOutline` takes it: where a title leads to is the number of a page, or an address.
    public var outline: CFDictionary? {
        guard !file.isLocked, let top = file.root?.dict("Outlines") else { return nil }
        var seen = 0
        func page(_ d: PDFDict) -> Any? {
            if let a = d.dict("A"), let u = a.text("URI") { return URL(string: u) }
            let v = d["Dest"] ?? d.dict("A")?["D"]
            guard case .list(let l)? = v, case .ref(let n, _)? = l.items.first else { return nil }
            return file.leaves.firstIndex { $0.1 == n }.map { $0 + 1 }
        }
        func all(_ up: PDFDict) -> [[String: Any]] {
            var out: [[String: Any]] = [], at = up.dict("First")
            while let d = at, seen < 100_000 {
                seen += 1
                var one: [String: Any] = [kCGPDFOutlineTitle as String: d.text("Title") ?? ""]
                one[kCGPDFOutlineDestination as String] = page(d)
                let inside = all(d)
                if !inside.isEmpty { one[kCGPDFOutlineChildren as String] = inside }
                out.append(one)
                at = d.dict("Next")
            }
            return out
        }
        let inside = all(top)
        return inside.isEmpty ? nil : [kCGPDFOutlineChildren as String: inside] as CFDictionary
    }
}
