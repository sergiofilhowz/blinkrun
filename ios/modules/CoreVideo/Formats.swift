// How px lie, kind by kind: so many bytes for so many px across, in one plane or several, of which those of colour have fewer.

@_spi(Modules) public struct PixelLook: Sendable {
    /// `bytes` hold `wide` px of a plane that has one for each `across` by `down` of the picture, `bits` for each part of them.
    public struct Plane: Sendable { public var bytes: Int, wide = 1, across = 1, down = 1, bits = 8 }
    public var planes: [Plane], rows = 64
    enum Kind { case rgb, rgba, gray, ycbcr, ycbcra, bayer, depth }
    var kind: Kind, full: Bool? = nil
    public static func of(_ f: OSType) -> PixelLook? { all[f] }
    private static func one(_ k: Kind, _ bytes: Int, _ bits: Int, wide: Int = 1, rows: Int = 64, full: Bool? = nil) -> PixelLook { PixelLook(planes: [Plane(bytes: bytes, wide: wide, bits: bits)], rows: rows, kind: k, full: full) }
    /// A plane of light, and one of both colours or one of each; then maybe one of how opaque it is
    private static func apart(_ bytes: Int, _ bits: Int, _ across: Int, _ down: Int, full: Bool, colours: Int = 1, alpha: Bool = false) -> PixelLook {
        let c = Plane(bytes: colours == 1 ? 2 * bytes : bytes, across: across, down: down, bits: bits), y = Plane(bytes: bytes, bits: bits)
        return PixelLook(planes: [y] + Array(repeating: c, count: colours) + (alpha ? [y] : []), kind: alpha ? .ycbcra : .ycbcr, full: full)
    }
    fileprivate static let all: [OSType: PixelLook] = {
        var d: [OSType: PixelLook] = [
            kCVPixelFormatType_1Monochrome: one(.gray, 1, 1, wide: 8), kCVPixelFormatType_8IndexedGray_WhiteIsZero: one(.gray, 1, 8),
            kCVPixelFormatType_16BE555: one(.rgb, 2, 5), kCVPixelFormatType_16LE555: one(.rgb, 2, 5), kCVPixelFormatType_16LE5551: one(.rgba, 2, 5), kCVPixelFormatType_16BE565: one(.rgb, 2, 5), kCVPixelFormatType_16LE565: one(.rgb, 2, 5),
            kCVPixelFormatType_24RGB: one(.rgb, 3, 8), kCVPixelFormatType_24BGR: one(.rgb, 3, 8),
            kCVPixelFormatType_32ARGB: one(.rgba, 4, 8), kCVPixelFormatType_32BGRA: one(.rgba, 4, 8), kCVPixelFormatType_32ABGR: one(.rgba, 4, 8), kCVPixelFormatType_32RGBA: one(.rgba, 4, 8),
            kCVPixelFormatType_64ARGB: one(.rgba, 8, 16), kCVPixelFormatType_64RGBALE: one(.rgba, 8, 16), kCVPixelFormatType_48RGB: one(.rgb, 6, 16), kCVPixelFormatType_32AlphaGray: one(.gray, 4, 16), kCVPixelFormatType_16Gray: one(.gray, 2, 16),
            kCVPixelFormatType_30RGB: one(.rgb, 4, 10), kCVPixelFormatType_30RGB_r210: one(.rgb, 4, 10, rows: 256), kCVPixelFormatType_30RGBLEPackedWideGamut: one(.rgb, 4, 10), kCVPixelFormatType_ARGB2101010LEPacked: one(.rgba, 4, 10), kCVPixelFormatType_40ARGBLEWideGamut: one(.rgba, 8, 10), kCVPixelFormatType_40ARGBLEWideGamutPremultiplied: one(.rgba, 8, 10)
        ]
        for (k, v) in [
            (kCVPixelFormatType_422YpCbCr8, one(.ycbcr, 4, 8, wide: 2, full: false)), (kCVPixelFormatType_422YpCbCr8_yuvs, one(.ycbcr, 4, 8, wide: 2, full: false)), (kCVPixelFormatType_422YpCbCr8FullRange, one(.ycbcr, 4, 8, wide: 2, full: true)),
            (kCVPixelFormatType_4444YpCbCrA8, one(.ycbcra, 4, 8)), (kCVPixelFormatType_4444YpCbCrA8R, one(.ycbcra, 4, 8)), (kCVPixelFormatType_4444AYpCbCr8, one(.ycbcra, 4, 8)), (kCVPixelFormatType_4444AYpCbCr16, one(.ycbcra, 8, 16)), (kCVPixelFormatType_4444AYpCbCrFloat, one(.ycbcra, 16, 32)),
            (kCVPixelFormatType_444YpCbCr8, one(.ycbcr, 3, 8)), (kCVPixelFormatType_422YpCbCr16, one(.ycbcr, 8, 16, wide: 2)), (kCVPixelFormatType_422YpCbCr10, one(.ycbcr, 128, 10, wide: 48, rows: 128)), (kCVPixelFormatType_444YpCbCr10, one(.ycbcr, 4, 10))
        ] { d[k] = v }
        for (k, v) in [
            (kCVPixelFormatType_420YpCbCr8Planar, apart(1, 8, 2, 2, full: false, colours: 2)), (kCVPixelFormatType_420YpCbCr8PlanarFullRange, apart(1, 8, 2, 2, full: true, colours: 2)),
            (kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, apart(1, 8, 2, 2, full: false)), (kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, apart(1, 8, 2, 2, full: true)), (kCVPixelFormatType_422YpCbCr8BiPlanarVideoRange, apart(1, 8, 2, 1, full: false)), (kCVPixelFormatType_422YpCbCr8BiPlanarFullRange, apart(1, 8, 2, 1, full: true)),
            (kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, apart(1, 8, 1, 1, full: false)), (kCVPixelFormatType_444YpCbCr8BiPlanarFullRange, apart(1, 8, 1, 1, full: true)), (kCVPixelFormatType_420YpCbCr8VideoRange_8A_TriPlanar, apart(1, 8, 2, 2, full: false, alpha: true)),
            (kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange, apart(2, 10, 2, 2, full: false)), (kCVPixelFormatType_420YpCbCr10BiPlanarFullRange, apart(2, 10, 2, 2, full: true)), (kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange, apart(2, 10, 2, 1, full: false)), (kCVPixelFormatType_422YpCbCr10BiPlanarFullRange, apart(2, 10, 2, 1, full: true)),
            (kCVPixelFormatType_444YpCbCr10BiPlanarVideoRange, apart(2, 10, 1, 1, full: false)), (kCVPixelFormatType_444YpCbCr10BiPlanarFullRange, apart(2, 10, 1, 1, full: true)), (kCVPixelFormatType_422YpCbCr16BiPlanarVideoRange, apart(2, 16, 2, 1, full: false)), (kCVPixelFormatType_444YpCbCr16BiPlanarVideoRange, apart(2, 16, 1, 1, full: false)), (kCVPixelFormatType_444YpCbCr16VideoRange_16A_TriPlanar, apart(2, 16, 1, 1, full: false, alpha: true))
        ] { d[k] = v }
        for (k, v) in [
            (kCVPixelFormatType_OneComponent8, one(.gray, 1, 8)), (kCVPixelFormatType_OneComponent10, one(.gray, 2, 10)), (kCVPixelFormatType_OneComponent12, one(.gray, 2, 12)), (kCVPixelFormatType_OneComponent16, one(.gray, 2, 16)), (kCVPixelFormatType_TwoComponent8, one(.gray, 2, 8)), (kCVPixelFormatType_TwoComponent16, one(.gray, 4, 16)),
            (kCVPixelFormatType_OneComponent16Half, one(.gray, 2, 16)), (kCVPixelFormatType_OneComponent32Float, one(.gray, 4, 32)), (kCVPixelFormatType_TwoComponent16Half, one(.gray, 4, 16)), (kCVPixelFormatType_TwoComponent32Float, one(.gray, 8, 32)), (kCVPixelFormatType_64RGBAHalf, one(.rgba, 8, 16)), (kCVPixelFormatType_128RGBAFloat, one(.rgba, 16, 32)),
            (kCVPixelFormatType_14Bayer_BGGR, one(.bayer, 2, 14)), (kCVPixelFormatType_14Bayer_GBRG, one(.bayer, 2, 14)), (kCVPixelFormatType_14Bayer_GRBG, one(.bayer, 2, 14)), (kCVPixelFormatType_14Bayer_RGGB, one(.bayer, 2, 14)), (kCVPixelFormatType_16VersatileBayer, one(.bayer, 2, 16)), (kCVPixelFormatType_96VersatileBayerPacked12, one(.bayer, 12, 12, wide: 8)), (kCVPixelFormatType_64RGBA_DownscaledProResRAW, one(.rgba, 8, 16)),
            (kCVPixelFormatType_DepthFloat16, one(.depth, 2, 16)), (kCVPixelFormatType_DepthFloat32, one(.depth, 4, 32)), (kCVPixelFormatType_DisparityFloat16, one(.depth, 2, 16)), (kCVPixelFormatType_DisparityFloat32, one(.depth, 4, 32))
        ] { d[k] = v }
        return d
    }()

    /// What Core Video tells of the kind
    fileprivate func said(_ f: OSType) -> [CFString: Any] {
        func plane(_ p: Plane) -> [CFString: Any] {
            var d: [CFString: Any] = [kCVPixelFormatBitsPerBlock: p.bytes * 8]
            if p.wide > 1 { d[kCVPixelFormatBlockWidth] = p.wide }
            if p.across > 1 { d[kCVPixelFormatHorizontalSubsampling] = p.across }
            if p.down > 1 { d[kCVPixelFormatVerticalSubsampling] = p.down }
            return d
        }
        let (rgb, ycbcr) = (kind == .rgb || kind == .rgba, kind == .ycbcr || kind == .ycbcra)
        var d: [CFString: Any] = [kCVPixelFormatConstant: f, kCVPixelFormatContainsAlpha: kind == .rgba || kind == .ycbcra, kCVPixelFormatContainsRGB: rgb, kCVPixelFormatContainsYCbCr: ycbcr, kCVPixelFormatContainsGrayscale: kind == .gray, kCVPixelFormatContainsSenselArray: kind == .bayer]
        if planes.count == 1 { d.merge(plane(planes[0])) { $1 } } else { d[kCVPixelFormatPlanes] = planes.map(plane) }
        d[kCVPixelFormatBitsPerComponent] = planes[0].bits
        if let full { d[kCVPixelFormatComponentRange] = full ? kCVPixelFormatComponentRange_FullRange : kCVPixelFormatComponentRange_VideoRange }
        return d
    }
}
private final class Told: @unchecked Sendable { let lock = NSLock(); var own: [OSType: CFDictionary] = [:]; static let shared = Told() }
public func CVPixelFormatDescriptionCreateWithPixelFormatType(_ allocator: CFAllocator?, _ f: OSType) -> CFDictionary? { Told.shared.lock.withLock { Told.shared.own[f] } ?? PixelLook.of(f).map { $0.said(f) as CFDictionary } }
/// A kind of an app's own. Nothing here can make px of it, which its use will say.
public func CVPixelFormatDescriptionRegisterDescriptionWithPixelFormatType(_ d: CFDictionary, _ f: OSType) { Told.shared.lock.withLock { Told.shared.own[f] = d } }
public func CVPixelFormatDescriptionArrayCreateWithAllPixelFormatTypes(_ allocator: CFAllocator?) -> CFArray? { Set(PixelLook.all.keys).union(Told.shared.lock.withLock { Told.shared.own.keys }).sorted() as CFArray }
/// The pressed kinds are a phone's chip's.
public func CVIsCompressedPixelFormatAvailable(_ f: OSType) -> Bool { false }
public func CVPixelFormatTypeCopyFourCharCodeString(_ f: OSType) -> CFString { (f < 0x20202020 ? String(f) : String(decoding: [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: f >> $0) }, as: UTF8.self)) as CFString }

@_foreign public struct CVPlanarComponentInfo: Sendable { public var offset: Int32 = 0, rowBytes: UInt32 = 0; public init() {}; public init(offset: Int32, rowBytes: UInt32) { (self.offset, self.rowBytes) = (offset, rowBytes) } }
@_foreign public struct CVPlanarPixelBufferInfo: Sendable { public var componentInfo = CVPlanarComponentInfo(); public init() {}; public init(componentInfo: CVPlanarComponentInfo) { self.componentInfo = componentInfo } }
@_foreign public struct CVPlanarPixelBufferInfo_YCbCrPlanar: Sendable {
    public var componentInfoY = CVPlanarComponentInfo(), componentInfoCb = CVPlanarComponentInfo(), componentInfoCr = CVPlanarComponentInfo()
    public init() {}
    public init(componentInfoY: CVPlanarComponentInfo, componentInfoCb: CVPlanarComponentInfo, componentInfoCr: CVPlanarComponentInfo) { (self.componentInfoY, self.componentInfoCb, self.componentInfoCr) = (componentInfoY, componentInfoCb, componentInfoCr) }
}
@_foreign public struct CVPlanarPixelBufferInfo_YCbCrBiPlanar: Sendable {
    public var componentInfoY = CVPlanarComponentInfo(), componentInfoCbCr = CVPlanarComponentInfo()
    public init() {}
    public init(componentInfoY: CVPlanarComponentInfo, componentInfoCbCr: CVPlanarComponentInfo) { (self.componentInfoY, self.componentInfoCbCr) = (componentInfoY, componentInfoCbCr) }
}
public typealias CVFillExtendedPixelsCallBack = (CVPixelBuffer, UnsafeMutableRawPointer?) -> DarwinBoolean
@_foreign public struct CVFillExtendedPixelsCallBackData {
    public var version: CFIndex = 0, fillCallBack: CVFillExtendedPixelsCallBack?, refCon: UnsafeMutableRawPointer?
    public init() {}
    public init(version: CFIndex, fillCallBack: CVFillExtendedPixelsCallBack?, refCon: UnsafeMutableRawPointer?) { (self.version, self.fillCallBack, self.refCon) = (version, fillCallBack, refCon) }
}
