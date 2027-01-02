import CoreGraphics
import IOSurface
@_spi(Modules) import Metal

// What is asked of Core Image less often: where else it paints to, what it mixes by, and what only a phone's camera or its graphics processor gives.

public let CIFeatureTypeFace = "Face", CIFeatureTypeRectangle = "Rectangle", CIFeatureTypeQRCode = "QRCode", CIFeatureTypeText = "Text"
public let kCIUISetBasic = "CIUISetBasic", kCIUISetIntermediate = "CIUISetIntermediate", kCIUISetAdvanced = "CIUISetAdvanced", kCIUISetDevelopment = "CIUISetDevelopment"
public var COREIMAGE_SUPPORTS_IOSURFACE: Int32 { 1 }
public var COREIMAGE_SUPPORTS_OPENGLES: Int32 { 1 }
public var UNIFIED_CORE_IMAGE: Int32 { 1 }
public typealias CIKernelROICallback = (Int32, CGRect) -> CGRect

@_foreign public struct CIImageAutoAdjustmentOption: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let enhance = Self(rawValue: "kCIImageAutoAdjustEnhance"), redEye = Self(rawValue: "kCIImageAutoAdjustRedEye"), features = Self(rawValue: "kCIImageAutoAdjustFeatures"), crop = Self(rawValue: "kCIImageAutoAdjustCrop"), level = Self(rawValue: "kCIImageAutoAdjustLevel")
}
@_foreign public struct CIDynamicRangeOption: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let standard = Self(rawValue: "CIDynamicRangeStandard"), constrainedHigh = Self(rawValue: "CIDynamicRangeConstrainedHigh"), high = Self(rawValue: "CIDynamicRangeHigh")
}
extension CIFormat { public static let rgbXf = RGBXf, rgbXh = RGBXh }
extension CIContextOption { public static let memoryTarget = CIContextOption(rawValue: "kCIContextMemoryTarget"), cvMetalTextureCache = CIContextOption(rawValue: "kCIContextCVMetalTextureCache") }
extension CIImageOption {
    public static let auxiliaryHDRGainMap = Self(rawValue: "kCIImageAuxiliaryHDRGainMap"), auxiliarySemanticSegmentationGlassesMatte = Self(rawValue: "kCIImageAuxiliarySemanticSegmentationGlassesMatte"), auxiliarySemanticSegmentationHairMatte = Self(rawValue: "kCIImageAuxiliarySemanticSegmentationHairMatte")
    public static let auxiliarySemanticSegmentationSkinMatte = Self(rawValue: "kCIImageAuxiliarySemanticSegmentationSkinMatte"), auxiliarySemanticSegmentationSkyMatte = Self(rawValue: "kCIImageAuxiliarySemanticSegmentationSkyMatte"), auxiliarySemanticSegmentationTeethMatte = Self(rawValue: "kCIImageAuxiliarySemanticSegmentationTeethMatte")
    public static let cacheImmediately = Self(rawValue: "kCIImageCacheImmediately"), providerTileSize = Self(rawValue: "kCIImageProviderTileSize"), providerUserInfo = Self(rawValue: "kCIImageProviderUserInfo"), applyCleanAperture = Self(rawValue: "kCIImageApplyCleanAperture")
    public static let contentAverageLightLevel = Self(rawValue: "kCIImageContentAverageLightLevel"), subsampleFactor = Self(rawValue: "kCIImageSubsampleFactor"), typeIdentifierHint = Self(rawValue: "kCIImageTypeIdentifierHint"), useHardwareAcceleration = Self(rawValue: "kCIImageUseHardwareAcceleration")
    /// Another picture in the same file, which says how far away things are, how bright, or what is hair.
    static let others: [Self] = [auxiliaryDepth, auxiliaryDisparity, auxiliaryPortraitEffectsMatte, auxiliaryHDRGainMap, auxiliarySemanticSegmentationGlassesMatte, auxiliarySemanticSegmentationHairMatte, auxiliarySemanticSegmentationSkinMatte, auxiliarySemanticSegmentationSkyMatte, auxiliarySemanticSegmentationTeethMatte]
}
extension CIImageRepresentationOption {
    public static let avDepthData = Self(rawValue: "kCIImageRepresentationAVDepthData"), avPortraitEffectsMatte = Self(rawValue: "kCIImageRepresentationAVPortraitEffectsMatte"), avSemanticSegmentationMattes = Self(rawValue: "kCIImageRepresentationAVSemanticSegmentationMattes")
    public static let depthImage = Self(rawValue: "kCIImageRepresentationDepthImage"), disparityImage = Self(rawValue: "kCIImageRepresentationDisparityImage"), portraitEffectsMatteImage = Self(rawValue: "kCIImageRepresentationPortraitEffectsMatteImage")
    public static let semanticSegmentationGlassesMatteImage = Self(rawValue: "kCIImageRepresentationSemanticSegmentationGlassesMatteImage"), semanticSegmentationHairMatteImage = Self(rawValue: "kCIImageRepresentationSemanticSegmentationHairMatteImage"), semanticSegmentationSkinMatteImage = Self(rawValue: "kCIImageRepresentationSemanticSegmentationSkinMatteImage")
    public static let semanticSegmentationSkyMatteImage = Self(rawValue: "kCIImageRepresentationSemanticSegmentationSkyMatteImage"), semanticSegmentationTeethMatteImage = Self(rawValue: "kCIImageRepresentationSemanticSegmentationTeethMatteImage")
    public static let hdrImage = Self(rawValue: "kCIImageRepresentationHDRImage"), hdrGainMapImage = Self(rawValue: "kCIImageRepresentationHDRGainMapImage"), hdrGainMapAsRGB = Self(rawValue: "kCIImageRepresentationHDRGainMapAsRGB")
    static let others: [Self] = [avDepthData, avPortraitEffectsMatte, avSemanticSegmentationMattes, depthImage, disparityImage, portraitEffectsMatteImage, semanticSegmentationGlassesMatteImage, semanticSegmentationHairMatteImage, semanticSegmentationSkinMatteImage, semanticSegmentationSkyMatteImage, semanticSegmentationTeethMatteImage, hdrImage, hdrGainMapImage]
}

// MARK: Where it paints to

/// Memory, a frame of video or a picture of Metal, and how px are put there.
public class CIRenderDestination: NSObject, @unchecked Sendable {
    public let width: Int, height: Int
    private let stride: Int, format: CIFormat, room: () -> UnsafeMutableRawPointer, after: (any MTLCommandBuffer)?
    public var alphaMode: CIRenderDestinationAlphaMode = .premultiplied, colorSpace: CGColorSpace? = CGColorSpace(name: CGColorSpace.sRGB)
    /// The lowest row of a picture comes last, if the place isn't turned over.
    public var isFlipped = false, isClamped = false
    public var isDithered = false { didSet { if isDithered { unready("noise in the last bit of what Core Image paints (isDithered)") } } }
    public var blendKernel: CIBlendKernel?, blendsInDestinationColorSpace = false
    public var captureTraceURL: URL? { didSet { if captureTraceURL != nil { unready("a record of what a graphics processor did (captureTraceURL)") } } }
    private init(_ w: Int, _ h: Int, _ s: Int, _ f: CIFormat, _ b: (any MTLCommandBuffer)? = nil, _ r: @escaping () -> UnsafeMutableRawPointer) { (width, height, stride, format, after, room) = (w, h, s, f, b, r) }
    public convenience init(bitmapData: UnsafeMutableRawPointer, width: Int, height: Int, bytesPerRow: Int, format: CIFormat) { self.init(width, height, bytesPerRow, format) { bitmapData } }
    public convenience init(pixelBuffer b: CVPixelBuffer) {
        guard let f = CIFormat(video: CVPixelBufferGetPixelFormatType(b)) else { unready("painting with Core Image into frames of video of the kind \(CVPixelBufferGetPixelFormatType(b))") }
        self.init(CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b), CVPixelBufferGetBytesPerRow(b), f) { CVPixelBufferGetBaseAddress(b)! }
    }
    public convenience init(ioSurface s: IOSurface) {
        guard let f = CIFormat(video: s.pixelFormat) else { unready("painting with Core Image into a surface of the kind \(s.pixelFormat)") }
        self.init(s.width, s.height, s.bytesPerRow, f) { s.baseAddress }
    }
    public convenience init(mtlTexture t: any MTLTexture, commandBuffer: (any MTLCommandBuffer)?) { self.init(width: t.width, height: t.height, pixelFormat: t.pixelFormat, commandBuffer: commandBuffer, mtlTextureProvider: { t }) }
    public convenience init(width: Int, height: Int, pixelFormat: MTLPixelFormat, commandBuffer: (any MTLCommandBuffer)?, mtlTextureProvider: (() -> any MTLTexture)? = nil) {
        guard let (f, n) = CIFormat.metal(pixelFormat) else { unready("painting with Core Image into px of the kind \(pixelFormat.rawValue) for Metal") }
        self.init(width, height, width * n, f, commandBuffer) { (mtlTextureProvider?() as? MetalPicture)?.room ?? unready("a picture of Metal that isn't one of ours, or none") }
    }
    public convenience init(glTexture: UInt32, target: UInt32, width: Int, height: Int) { unready("a picture of OpenGL for Core Image") }

    fileprivate func take(_ i: CIImage, _ from: CGRect, _ at: CGPoint, _ c: CIContext) -> Int {
        guard alphaMode != .unpremultiplied else { unready("px that aren't multiplied by how much they cover, in a place that Core Image paints to (.unpremultiplied)") }
        let moved = i.cropped(to: from).transformed(by: CGAffineTransform(translationX: at.x - (from.isInfinite ? 0 : from.minX), y: at.y - (from.isInfinite ? 0 : from.minY))), b = moved.box.cut(Box(0, 0, width, height))
        if b.isEmpty { return 0 }
        let work = { [self] in
            let to = room(), f: CIFormat = alphaMode == .none ? [.RGBA8: .RGBX8, .RGBAh: .RGBXh, .RGBAf: .RGBXf, .RGBA16: .RGBX16][format] ?? format : format
            var i = moved
            if let k = blendKernel {
                if blendsInDestinationColorSpace { unready("mixing in the space of the place that Core Image paints to") }
                let was = CIImage(bitmapData: Data(bytes: to, count: stride * height), bytesPerRow: stride, size: CGSize(width: width, height: height), format: format, colorSpace: colorSpace)
                i = k.apply(foreground: moved, background: isFlipped ? was.turnedOver(height) : was)?.cropped(to: b.rect) ?? moved
            }
            if isClamped { i = i.mapped { _ in { pointwiseMin(Four(repeating: 1), pointwiseMax(Four(), $0)) } } }
            let n = CIRenderDestination.size(f), turned = isFlipped ? i.turnedOver(height) : i, e = isFlipped ? Box(x0: b.x0, y0: height - b.y1, x1: b.x1, y1: height - b.y0) : b
            c.render(turned, toBitmap: to + (height - e.y1) * stride + e.x0 * n, rowBytes: stride, bounds: e.rect, format: f, colorSpace: colorSpace)
        }
        if let after = after as? MetalWork { after.then(work) } else { work() }
        return b.width * b.height
    }
    private static func size(_ f: CIFormat) -> Int { switch f { case .L8, .R8, .A8: 1; case .L16, .R16, .Rh, .Lh, .LA8, .RG8: 2; case .RGBAh, .RGBXh, .RGBA16, .RGBX16: 8; case .RGBAf, .RGBXf: 16; default: 4 } }
}
extension CIFormat {
    /// What the kinds of frames of video that have one plane are here.
    init?(video f: OSType) {
        switch f {
        case kCVPixelFormatType_32BGRA: self = .BGRA8
        case 0x52474241: self = .RGBA8
        case 0x20: self = .ARGB8
        case kCVPixelFormatType_OneComponent8: self = .R8
        case 0x52476841: self = .RGBAh
        case 0x52476641: self = .RGBAf
        default: return nil
        }
    }
    static func metal(_ f: MTLPixelFormat) -> (CIFormat, Int)? {
        switch f {
        case .bgra8Unorm: (.BGRA8, 4)
        case .rgba8Unorm: (.RGBA8, 4)
        case .r8Unorm: (.R8, 1)
        case .rgba16Float: (.RGBAh, 8)
        case .rgba32Float: (.RGBAf, 16)
        default: nil
        }
    }
}
extension CIImage { fileprivate func turnedOver(_ h: Int) -> CIImage { transformed(by: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: CGFloat(h))) } }
public class CIRenderInfo: NSObject, @unchecked Sendable {
    public let kernelExecutionTime: TimeInterval, kernelCompileTime: TimeInterval = 0, passCount: Int, pixelsProcessed: Int
    fileprivate init(_ t: TimeInterval, _ n: Int) { (kernelExecutionTime, passCount, pixelsProcessed) = (t, n > 0 ? 1 : 0, n) }
}
/// It is over by the time that somebody has it, but for what waits for work of Metal.
public class CIRenderTask: NSObject, @unchecked Sendable {
    private let info: CIRenderInfo
    fileprivate init(_ i: CIRenderInfo) { info = i }
    public func waitUntilCompleted() throws -> CIRenderInfo { info }
    public var plannedPassCount: Int { info.passCount }
    public var plannedPixelsProcessed: Int { info.pixelsProcessed }
    public var plannedPixelsOverdrawn: Int { 0 }
    public var plannedPeakMemory: Int { info.pixelsProcessed * 16 }
}
extension CIContext {
    @discardableResult public func startTask(toRender i: CIImage, from r: CGRect, to d: CIRenderDestination, at p: CGPoint) throws -> CIRenderTask { let t = CFAbsoluteTimeGetCurrent(), n = d.take(i, r, p, self); return CIRenderTask(CIRenderInfo(CFAbsoluteTimeGetCurrent() - t, n)) }
    @discardableResult public func startTask(toRender i: CIImage, to d: CIRenderDestination) throws -> CIRenderTask { try startTask(toRender: i, from: CGRect(x: 0, y: 0, width: d.width, height: d.height), to: d, at: .zero) }
    @discardableResult public func startTask(toClear d: CIRenderDestination) throws -> CIRenderTask {
        let was = d.blendKernel
        d.blendKernel = nil
        defer { d.blendKernel = was }
        return try startTask(toRender: CIImage(color: .clear), to: d)
    }
    /// Nothing has to be made ready for a processor.
    public func prepareRender(_ i: CIImage, from r: CGRect, to d: CIRenderDestination, at p: CGPoint) throws {}
    public func estimateRender(_ i: CIImage, from r: CGRect, to d: CIRenderDestination, at p: CGPoint) throws -> CIRenderTask { let b = i.box.cut(Box(r)).cut(Box(r.minX.isFinite ? Int(r.minX) : 0, r.minY.isFinite ? Int(r.minY) : 0, d.width, d.height)); return CIRenderTask(CIRenderInfo(0, b.width * b.height)) }

    public func heif10Representation(of i: CIImage, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws -> Data { unready("writing HEIF with ten bits") }
    public func writeHEIF10Representation(of i: CIImage, to u: URL, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws { try heif10Representation(of: i, colorSpace: colorSpace, options: options).write(to: u) }
    public func openEXRRepresentation(of i: CIImage, options: [CIImageRepresentationOption: Any] = [:]) throws -> Data { unready("writing OpenEXR") }
    public func writeOpenEXRRepresentation(of i: CIImage, to u: URL, options: [CIImageRepresentationOption: Any] = [:]) throws { try openEXRRepresentation(of: i, options: options).write(to: u) }

    public func depthBlurEffectFilter(for i: CIImage, disparityImage: CIImage, portraitEffectsMatte: CIImage?, hairSemanticSegmentation: CIImage?, glassesMatte: CIImage?, gainMap: CIImage?, orientation: CGImagePropertyOrientation, options: [AnyHashable: Any]? = nil) -> CIFilter? { unready("the blur of a portrait (depthBlurEffectFilter)") }
    public func depthBlurEffectFilter(for i: CIImage, disparityImage d: CIImage, portraitEffectsMatte m: CIImage?, hairSemanticSegmentation h: CIImage?, orientation o: CGImagePropertyOrientation, options: [AnyHashable: Any]? = nil) -> CIFilter? { depthBlurEffectFilter(for: i, disparityImage: d, portraitEffectsMatte: m, hairSemanticSegmentation: h, glassesMatte: nil, gainMap: nil, orientation: o, options: options) }
    public func depthBlurEffectFilter(for i: CIImage, disparityImage d: CIImage, portraitEffectsMatte m: CIImage?, orientation o: CGImagePropertyOrientation, options: [AnyHashable: Any]? = nil) -> CIFilter? { depthBlurEffectFilter(for: i, disparityImage: d, portraitEffectsMatte: m, hairSemanticSegmentation: nil, orientation: o, options: options) }
    /// Only for a file that says how far away things are, which none that is read here does.
    public func depthBlurEffectFilter(forImageData d: Data, options: [AnyHashable: Any]? = nil) -> CIFilter? { nil }
    public func depthBlurEffectFilter(forImageURL u: URL, options: [AnyHashable: Any]? = nil) -> CIFilter? { nil }

    public func calculateHDRStats(for i: CGImage) -> CGImage { unready("how bright a picture is (calculateHDRStats)") }
    public func calculateHDRStats(for s: IOSurfaceRef) { unready("how bright a picture is (calculateHDRStats)") }
    public func calculateHDRStats(for b: CVPixelBuffer) { unready("how bright a picture is (calculateHDRStats)") }
    public func calculateHDRStats(for i: CIImage) -> CIImage? { unready("how bright a picture is (calculateHDRStats)") }
    public func createCGImage(_ i: CIImage, from r: CGRect, format: CIFormat, colorSpace: CGColorSpace?, deferred: Bool, calculateHDRStats: Bool) -> CGImage? {
        if calculateHDRStats { unready("how bright a picture is (calculateHDRStats)") }
        return createCGImage(i, from: r, format: format, colorSpace: colorSpace, deferred: deferred)
    }
}

// MARK: Pictures

/// One that is painted over again and again, and keeps what it has.
public class CIImageAccumulator: NSObject, @unchecked Sendable {
    public let extent: CGRect, format: CIFormat
    private let space: CGColorSpace?, context = CIContext()
    private var held: CIImage
    public init?(extent r: CGRect, format f: CIFormat, colorSpace s: CGColorSpace) { guard !Box(r).isEmpty, !Box(r).isEndless else { return nil }; (extent, format, space, held) = (r, f, s, CIImage(color: .clear).cropped(to: r)) }
    public init?(extent r: CGRect, format f: CIFormat) { guard !Box(r).isEmpty, !Box(r).isEndless else { return nil }; (extent, format, space, held) = (r, f, nil, CIImage(color: .clear).cropped(to: r)) }
    public func image() -> CIImage { held }
    public func setImage(_ i: CIImage) { setImage(i, dirtyRect: extent) }
    public func setImage(_ i: CIImage, dirtyRect r: CGRect) {
        let part = Box(r).cut(Box(extent)).rect, all = part == extent ? i : i.cropped(to: part).composited(over: held.without(Box(part)))
        guard let c = context.createCGImage(all, from: extent, format: format, colorSpace: space ?? CGColorSpace(name: CGColorSpace.extendedLinearSRGB)) else { return }
        held = CIImage(cgImage: c).transformed(by: CGAffineTransform(translationX: extent.minX, y: extent.minY))
    }
    public func clear() { held = CIImage(color: .clear).cropped(to: extent) }
}
extension CIImage {
    fileprivate func without(_ b: Box) -> CIImage { placed { p, c in Float(b.x0) < p.x && p.x < Float(b.x1) && Float(b.y0) < p.y && p.y < Float(b.y1) ? Four() : c } }

    /// A picture of Metal, whose first row is the lowest here.
    public convenience init?(mtlTexture t: any MTLTexture, options: [CIImageOption: Any]? = nil) {
        guard let t = t as? MetalPicture, let (f, n) = CIFormat.metal(t.pixelFormat), n == 4 || n == 1 else { unready("a picture of Metal of the kind \(t.pixelFormat.rawValue) for Core Image") }
        let given = (options?[.colorSpace] as AnyObject?) as? CGColorSpace, bare = options?[.colorSpace] is NSNull, w = t.width, h = t.height
        // Its px are those that it has when somebody looks.
        self.init(Box(0, 0, w, h), []) { b, k in
            let now = CIImage(bitmapData: Data(bytes: t.room, count: t.bytesPerRow * h), bytesPerRow: t.bytesPerRow, size: CGSize(width: w, height: h), format: f, colorSpace: bare ? nil : given ?? CGColorSpace(name: CGColorSpace.sRGB)), p = k.paint(now, Box(x0: b.x0, y0: h - b.y1, x1: b.x1, y1: h - b.y0)), o = Piece(b)
            for y in b.y0..<b.y1 { o.row(y).update(from: p.row(h - 1 - y), count: b.width) }
            return o
        }
        taken(t)
    }
    public convenience init(ioSurface s: IOSurfaceRef) { self.init(ioSurface: s, options: nil) }
    public convenience init(ioSurface s: IOSurfaceRef, options: [CIImageOption: Any]?) {
        guard let f = CIFormat(video: s.pixelFormat), f == .BGRA8 || f == .RGBA8 else { unready("a surface of the kind \(s.pixelFormat) for Core Image") }
        self.init(bitmapData: Data(bytes: s.baseAddress, count: s.bytesPerRow * s.height), bytesPerRow: s.bytesPerRow, size: CGSize(width: s.width, height: s.height), format: f, colorSpace: (options?[.colorSpace] as AnyObject?) as? CGColorSpace ?? CGColorSpace(name: CGColorSpace.sRGB))
    }
    public convenience init(cvImageBuffer b: CVImageBuffer, options: [CIImageOption: Any]?) { self.init(cvPixelBuffer: b, options: options) }
    public convenience init(imageProvider: Any, size w: Int, _ h: Int, format: CIFormat, colorSpace: CGColorSpace?, options: [CIImageOption: Any]? = nil) { unready("a picture that an app gives to Core Image in parts (imageProvider)") }

    public func insertingTiledIntermediate() -> CIImage { self }
    public func applyingGainMap(_ m: CIImage) -> CIImage { m.properties.isEmpty ? self : unready("making a picture brighter than white by a second one (applyingGainMap)") }
    public func applyingGainMap(_ m: CIImage, headroom: Float) -> CIImage { applyingGainMap(m) }
    /// Between light and numbers that are as far apart as colours look: each from 0 to 1, with a half for no colour.
    public func convertingWorkingSpaceToLab() -> CIImage { applyingFilter("CIConvertRGBtoLab", parameters: ["inputNormalize": true]) }
    public func convertingLabToWorkingSpace() -> CIImage { applyingFilter("CIConvertLabToRGB", parameters: ["inputNormalize": true]) }
}

// MARK: Kernels, and what they look through

extension CIKernel {
    public class func kernelNames(fromMetalLibraryData: Data) -> [String] { unready("kernels of Core Image, which are programs for a graphics processor") }
    public func setROISelector(_ s: Selector) {}
}
public let kCISamplerAffineMatrix = "affine_matrix", kCISamplerWrapMode = "wrap_mode", kCISamplerFilterMode = "filter_mode", kCISamplerColorSpace = "color_space"
public let kCISamplerWrapBlack = "black", kCISamplerWrapClamp = "clamp", kCISamplerFilterNearest = "nearest", kCISamplerFilterLinear = "linear"
public class CISampler: NSObject, NSCopying, @unchecked Sendable {
    public let extent: CGRect
    public convenience init(image i: CIImage) { self.init(image: i, options: nil) }
    public init(image i: CIImage, options: [AnyHashable: Any]? = nil) { extent = i.extent }
    public var definition: CIFilterShape { CIFilterShape(rect: extent) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}
/// Where a filter has something to show. What isn't upright is taken for the room around it.
public class CIFilterShape: NSObject, NSCopying, @unchecked Sendable {
    public let extent: CGRect
    public init(rect r: CGRect) { extent = r }
    public func transform(by t: CGAffineTransform, interior inside: Bool) -> CIFilterShape { let r = extent.applying(t); return CIFilterShape(rect: inside ? CGRect(x: r.minX.rounded(.up), y: r.minY.rounded(.up), width: r.maxX.rounded(.down) - r.minX.rounded(.up), height: r.maxY.rounded(.down) - r.minY.rounded(.up)) : r.integral) }
    public func insetBy(x: Int32, y: Int32) -> CIFilterShape { CIFilterShape(rect: extent.insetBy(dx: CGFloat(x), dy: CGFloat(y))) }
    public func union(with o: CIFilterShape) -> CIFilterShape { union(with: o.extent) }
    public func union(with r: CGRect) -> CIFilterShape { CIFilterShape(rect: extent.union(r)) }
    public func intersect(with o: CIFilterShape) -> CIFilterShape { intersect(with: o.extent) }
    public func intersect(with r: CGRect) -> CIFilterShape { CIFilterShape(rect: extent.intersection(r)) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}

// MARK: Cameras

@_foreign public struct CIRAWDecoderVersion: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let none = Self(rawValue: "CIRAWDecoderVersionNone"), version6 = Self(rawValue: "6"), version6DNG = Self(rawValue: "6.DNG"), version7 = Self(rawValue: "7"), version7DNG = Self(rawValue: "7.DNG"), version8 = Self(rawValue: "8"), version8DNG = Self(rawValue: "8.DNG"), version9 = Self(rawValue: "9"), version9DNG = Self(rawValue: "9.DNG")
}
/// What a camera saw, before anything was made of it. Of any other file there is none, as on a phone.
public class CIRAWFilter: CIFilter, @unchecked Sendable {
    private static func look(_ d: Data) {
        // The kinds of cameras are TIFF with something else in it, or have a name of their own at the start.
        let b = [UInt8](d.prefix(12)), tiff = b.starts(with: [0x49, 0x49, 0x2A, 0]) || b.starts(with: [0x4D, 0x4D, 0, 0x2A])
        let own = tiff && b.count > 9 && b[8] == 0x43 && b[9] == 0x52 || b.starts(with: [UInt8]("FUJIFILM".utf8)) || b.starts(with: [0x49, 0x49, 0x55, 0]) || b.starts(with: [0x49, 0x49, 0x52, 0x4F]) || b.dropFirst(4).starts(with: [UInt8]("ftypcrx".utf8))
        // DNG says its version in a tag of its own.
        if own || tiff && (d.range(of: Data([0x12, 0xC6, 1, 0, 4, 0, 0, 0])) ?? d.range(of: Data([0xC6, 0x12, 0, 1, 0, 0, 0, 4]))) != nil { unready("a camera's raw file") }
    }
    public convenience init?(imageURL u: URL) { guard let d = try? Data(contentsOf: u) else { return nil }; Self.look(d); return nil }
    public convenience init?(imageData d: Data, identifierHint: String?) { Self.look(d); return nil }
    public convenience init?(cvPixelBuffer: CVPixelBuffer, properties: [AnyHashable: Any]) { return nil }
    public class var supportedCameraModels: [String] { [] }
    public class func supportedCameraModels(with v: CIRAWDecoderVersion) -> [String] { [] }
    public class func downloadAllResources(timeout: TimeInterval, completionHandler done: @escaping ((any Error)?) -> Void) -> Progress { done(nil); return Progress(totalUnitCount: 0) }
    public func downloadResources(timeout: TimeInterval, completionHandler done: @escaping ((any Error)?) -> Void) -> Progress { done(nil); return Progress(totalUnitCount: 0) }
    public var supportedDecoderVersions: [CIRAWDecoderVersion] { [] }
    public var isColorNoiseReductionSupported: Bool { false }
    public var isContrastSupported: Bool { false }
    public var isDetailSupported: Bool { false }
    public var isLensCorrectionSupported: Bool { false }
    public var isLocalToneMapSupported: Bool { false }
    public var isLuminanceNoiseReductionSupported: Bool { false }
    public var isMoireReductionSupported: Bool { false }
    public var isSharpnessSupported: Bool { false }
    public var isDespeckleSupported: Bool { false }
    public var isHighlightRecoverySupported: Bool { false }
    public var nativeSize: CGSize { .zero }
    public var baselineExposure: Float = 0, boostAmount: Float = 1, boostShadowAmount: Float = 0, colorNoiseReductionAmount: Float = 0, contrastAmount: Float = 0, decoderVersion = CIRAWDecoderVersion.none, despeckleAmount: Float = 0, detailAmount: Float = 0, exposure: Float = 0, extendedDynamicRangeAmount: Float = 0
    public var isDraftModeEnabled = false, isGamutMappingEnabled = true, isHighlightRecoveryEnabled = false, isLensCorrectionEnabled = false, linearSpaceFilter: CIFilter?, localToneMapAmount: Float = 0, luminanceNoiseReductionAmount: Float = 0, moireReductionAmount: Float = 0
    public var neutralChromaticity = CGPoint.zero, neutralLocation = CGPoint.zero, neutralTemperature: Float = 0, neutralTint: Float = 0, orientation = CGImagePropertyOrientation.up, scaleFactor: Float = 1, shadowBias: Float = 0, sharpnessAmount: Float = 0
    public var portraitEffectsMatte: CIImage? { nil }
    public var previewImage: CIImage? { nil }
    public var semanticSegmentationGlassesMatte: CIImage? { nil }
    public var semanticSegmentationHairMatte: CIImage? { nil }
    public var semanticSegmentationSkinMatte: CIImage? { nil }
    public var semanticSegmentationSkyMatte: CIImage? { nil }
    public var semanticSegmentationTeethMatte: CIImage? { nil }
    public var properties: [AnyHashable: Any] { [:] }
}
