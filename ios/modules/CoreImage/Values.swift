@_exported @_spi(Modules) import CoreGraphics

// What filters are told: numbers in a row, colours, the names of things.

public class CIVector: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let all: [CGFloat]
    public init(values: UnsafePointer<CGFloat>, count: Int) { all = Array(UnsafeBufferPointer(start: values, count: count)) }
    init(_ a: [CGFloat]) { all = a }
    public convenience init(x: CGFloat) { self.init([x]) }
    public convenience init(x: CGFloat, y: CGFloat) { self.init([x, y]) }
    public convenience init(x: CGFloat, y: CGFloat, z: CGFloat) { self.init([x, y, z]) }
    public convenience init(x: CGFloat, y: CGFloat, z: CGFloat, w: CGFloat) { self.init([x, y, z, w]) }
    public convenience init(cgPoint p: CGPoint) { self.init([p.x, p.y]) }
    public convenience init(cgRect r: CGRect) { self.init([r.origin.x, r.origin.y, r.width, r.height]) }
    public convenience init(cgAffineTransform t: CGAffineTransform) { self.init([t.a, t.b, t.c, t.d, t.tx, t.ty]) }
    public convenience init(string s: String) { self.init(s.split { " []".contains($0) }.map { CGFloat(Double($0) ?? 0) }) }
    public required convenience init?(coder: NSCoder) { self.init(string: coder.decodeObject(forKey: "CI_VECTOR") as? String ?? "") }
    public func encode(with coder: NSCoder) { coder.encode(stringRepresentation, forKey: "CI_VECTOR") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone?) -> Any { self }
    public func value(at i: Int) -> CGFloat { all.indices.contains(i) ? all[i] : 0 }
    public var count: Int { all.count }
    public var x: CGFloat { value(at: 0) }
    public var y: CGFloat { value(at: 1) }
    public var z: CGFloat { value(at: 2) }
    public var w: CGFloat { value(at: 3) }
    public var cgPointValue: CGPoint { CGPoint(x: x, y: y) }
    public var cgRectValue: CGRect { CGRect(x: x, y: y, width: z, height: w) }
    public var cgAffineTransformValue: CGAffineTransform { CGAffineTransform(a: x, b: y, c: z, d: w, tx: value(at: 4), ty: value(at: 5)) }
    public var stringRepresentation: String { "[" + all.map(short).joined(separator: " ") + "]" }
    public override var description: String { stringRepresentation }
    public override func isEqual(_ o: Any?) -> Bool { (o as? CIVector)?.all == all }
    public override var hash: Int { all.hashValue }
    var four: SIMD4<Float> { SIMD4(Float(x), Float(y), Float(z), Float(w)) }
}
func short(_ v: CGFloat) -> String { String(format: "%g", Double(v)) }

public final class CIColor: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat, colorSpace: CGColorSpace
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { (self.red, self.green, self.blue, self.alpha, colorSpace) = (red, green, blue, alpha, CGColorSpace(name: CGColorSpace.sRGB)!) }
    public convenience init(red: CGFloat, green: CGFloat, blue: CGFloat) { self.init(red: red, green: green, blue: blue, alpha: 1) }
    public convenience init?(red: CGFloat, green: CGFloat, blue: CGFloat, colorSpace s: CGColorSpace) { self.init(red: red, green: green, blue: blue, alpha: 1, colorSpace: s) }
    public init?(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat, colorSpace s: CGColorSpace) { guard s.model == .rgb else { return nil }; (self.red, self.green, self.blue, self.alpha, colorSpace) = (red, green, blue, alpha, s) }
    public init(cgColor c: CGColor) {
        let s = CGColorSpace(name: CGColorSpace.sRGB)!, c = c.colorSpace?.model == .rgb ? c : c.converted(to: s, intent: .defaultIntent, options: nil) ?? c, p = c.components ?? [0, 0, 0, 1]
        let isWhole = p.count > 3
        (red, green, blue) = (p[0], p[isWhole ? 1 : 0], p[isWhole ? 2 : 0])
        (alpha, colorSpace) = (isWhole ? p[3] : p.last!, isWhole ? c.colorSpace ?? s : s)
    }
    public convenience init(string s: String) { let p = s.split(separator: " ").map { CGFloat(Double($0) ?? 0) } + [0, 0, 0]; self.init(red: p[0], green: p[1], blue: p[2], alpha: p.count > 6 ? p[3] : 1) }
    public required convenience init?(coder: NSCoder) { self.init(string: coder.decodeObject(forKey: "CI_COLOR") as? String ?? "") }
    public func encode(with coder: NSCoder) { coder.encode(stringRepresentation, forKey: "CI_COLOR") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone?) -> Any { self }
    public var numberOfComponents: Int { 4 }
    public var components: UnsafePointer<CGFloat> { let p = UnsafeMutablePointer<CGFloat>.allocate(capacity: 4); p.initialize(from: [red, green, blue, alpha], count: 4); return UnsafePointer(p) }
    var cg: CGColor { CGColor(colorSpace: colorSpace, components: [red, green, blue, alpha])! }
    public var stringRepresentation: String { [red, green, blue, alpha].map(short).joined(separator: " ") }
    public override var description: String { "<CIColor 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16)) (\(stringRepresentation)) \((colorSpace.name as String?)?.replacingOccurrences(of: "kCGColorSpace", with: "").replacingOccurrences(of: "SRGB", with: "sRGB") ?? "")>" }
    public override func isEqual(_ o: Any?) -> Bool { (o as? CIColor).map { ($0.red, $0.green, $0.blue, $0.alpha) == (red, green, blue, alpha) } ?? false }
    public override var hash: Int { [red, green, blue, alpha].hashValue }
    public static let black = CIColor(red: 0, green: 0, blue: 0), white = CIColor(red: 1, green: 1, blue: 1), gray = CIColor(red: 0.5, green: 0.5, blue: 0.5)
    public static let red = CIColor(red: 1, green: 0, blue: 0), green = CIColor(red: 0, green: 1, blue: 0), blue = CIColor(red: 0, green: 0, blue: 1)
    public static let cyan = CIColor(red: 0, green: 1, blue: 1), magenta = CIColor(red: 1, green: 0, blue: 1), yellow = CIColor(red: 1, green: 1, blue: 0), clear = CIColor(red: 0, green: 0, blue: 0, alpha: 0)
}

@_foreign public struct CIFormat: RawRepresentable, Hashable, Sendable {
    public let rawValue: Int32
    public init(rawValue: Int32) { self.rawValue = rawValue }
    public static let ARGB8 = CIFormat(rawValue: 265), BGRA8 = CIFormat(rawValue: 266), RGBA8 = CIFormat(rawValue: 264), ABGR8 = CIFormat(rawValue: 267), RGBX8 = CIFormat(rawValue: 268)
    public static let RGBAh = CIFormat(rawValue: 2056), RGBAf = CIFormat(rawValue: 2312), RGBA16 = CIFormat(rawValue: 520), RGB10 = CIFormat(rawValue: 1032), RGBXh = CIFormat(rawValue: 2060), RGBXf = CIFormat(rawValue: 2316), RGBX16 = CIFormat(rawValue: 524)
    public static let L8 = CIFormat(rawValue: 262), R8 = CIFormat(rawValue: 257), A8 = CIFormat(rawValue: 259), LA8 = CIFormat(rawValue: 261), RG8 = CIFormat(rawValue: 260), L16 = CIFormat(rawValue: 518), R16 = CIFormat(rawValue: 513), A16 = CIFormat(rawValue: 515), LA16 = CIFormat(rawValue: 517), RG16 = CIFormat(rawValue: 516)
    public static let Lh = CIFormat(rawValue: 2054), Rh = CIFormat(rawValue: 2049), Ah = CIFormat(rawValue: 2051), LAh = CIFormat(rawValue: 2053), RGh = CIFormat(rawValue: 2052), Lf = CIFormat(rawValue: 2310), Rf = CIFormat(rawValue: 2305), Af = CIFormat(rawValue: 2307), LAf = CIFormat(rawValue: 2309), RGf = CIFormat(rawValue: 2308)
}
@_foreign public struct CIImageOption: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let colorSpace = CIImageOption(rawValue: "CIImageColorSpace"), properties = CIImageOption(rawValue: "CIImageProperties"), applyOrientationProperty = CIImageOption(rawValue: "kCIImageApplyOrientationProperty"), nearestSampling = CIImageOption(rawValue: "CIImageNearestSampling"), toneMapHDRtoSDR = CIImageOption(rawValue: "kCIImageToneMapHDRtoSDR"), expandToHDR = CIImageOption(rawValue: "kCIImageExpandToHDR")
    public static let auxiliaryDepth = CIImageOption(rawValue: "kCIImageAuxiliaryDepth"), auxiliaryDisparity = CIImageOption(rawValue: "kCIImageAuxiliaryDisparity"), auxiliaryPortraitEffectsMatte = CIImageOption(rawValue: "kCIImageAuxiliaryPortraitEffectsMatte"), cacheHint = CIImageOption(rawValue: "kCIImageCacheHint")
}
@_foreign public struct CIContextOption: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let outputColorSpace = CIContextOption(rawValue: "output_color_space"), workingColorSpace = CIContextOption(rawValue: "working_color_space"), workingFormat = CIContextOption(rawValue: "working_format"), useSoftwareRenderer = CIContextOption(rawValue: "software_renderer"), highQualityDownsample = CIContextOption(rawValue: "high_quality_downsample")
    public static let outputPremultiplied = CIContextOption(rawValue: "output_premultiplied"), cacheIntermediates = CIContextOption(rawValue: "kCIContextCacheIntermediates"), priorityRequestLow = CIContextOption(rawValue: "priority_request_low"), allowLowPower = CIContextOption(rawValue: "kCIContextAllowLowPower"), name = CIContextOption(rawValue: "kCIContextName"), memoryLimit = CIContextOption(rawValue: "memory_limit")
}
@_foreign public struct CIImageRepresentationOption: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}

public let kCIInputImageKey = "inputImage", kCIInputBackgroundImageKey = "inputBackgroundImage", kCIInputTargetImageKey = "inputTargetImage", kCIInputMaskImageKey = "inputMaskImage", kCIInputGradientImageKey = "inputGradientImage", kCIInputShadingImageKey = "inputShadingImage", kCIInputDisparityImageKey = "inputDisparityImage", kCIInputDepthImageKey = "inputDepthImage", kCIInputMatteImageKey = "inputMatteImage"
public let kCIInputRadiusKey = "inputRadius", kCIInputIntensityKey = "inputIntensity", kCIInputScaleKey = "inputScale", kCIInputCenterKey = "inputCenter", kCIInputAngleKey = "inputAngle", kCIInputWidthKey = "inputWidth", kCIInputSharpnessKey = "inputSharpness", kCIInputAspectRatioKey = "inputAspectRatio", kCIInputRefractionKey = "inputRefraction", kCIInputAmountKey = "inputAmount"
public let kCIInputSaturationKey = "inputSaturation", kCIInputBrightnessKey = "inputBrightness", kCIInputContrastKey = "inputContrast", kCIInputBiasKey = "inputBias", kCIInputWeightsKey = "inputWeights", kCIInputEVKey = "inputEV", kCIInputColorKey = "inputColor", kCIInputColor0Key = "inputColor0", kCIInputColor1Key = "inputColor1", kCIInputExtentKey = "inputExtent", kCIInputTransformKey = "inputTransform", kCIInputTimeKey = "inputTime", kCIInputVersionKey = "inputVersion", kCIInputBiasVectorKey = "inputBiasVector"
public let kCIInputPoint0Key = "inputPoint0", kCIInputPoint1Key = "inputPoint1", kCIInputRadius0Key = "inputRadius0", kCIInputRadius1Key = "inputRadius1", kCIInputCountKey = "inputCount", kCIInputThresholdKey = "inputThreshold", kCIInputPaletteImageKey = "inputPaletteImage", kCIInputPerceptualKey = "inputPerceptual", kCIInputBacksideImageKey = "inputBacksideImage", kCIInputExtrapolateKey = "inputExtrapolate", kCIInputColorSpaceKey = "inputColorSpace"
public let kCIOutputImageKey = "outputImage", kCIActiveKeys = "activeKeys"
public let kCIAttributeFilterName = "CIAttributeFilterName", kCIAttributeFilterDisplayName = "CIAttributeFilterDisplayName", kCIAttributeDescription = "CIAttributeDescription", kCIAttributeFilterAvailable_Mac = "CIAttributeFilterAvailable_Mac", kCIAttributeFilterAvailable_iOS = "CIAttributeFilterAvailable_iOS", kCIAttributeReferenceDocumentation = "CIAttributeReferenceDocumentation", kCIAttributeFilterCategories = "CIAttributeFilterCategories", kCIAttributeClass = "CIAttributeClass", kCIAttributeType = "CIAttributeType", kCIAttributeMin = "CIAttributeMin", kCIAttributeMax = "CIAttributeMax", kCIAttributeSliderMin = "CIAttributeSliderMin", kCIAttributeSliderMax = "CIAttributeSliderMax", kCIAttributeDefault = "CIAttributeDefault", kCIAttributeIdentity = "CIAttributeIdentity", kCIAttributeName = "CIAttributeName", kCIAttributeDisplayName = "CIAttributeDisplayName", kCIUIParameterSet = "CIUIParameterSet"
public let kCIAttributeTypeTime = "CIAttributeTypeTime", kCIAttributeTypeScalar = "CIAttributeTypeScalar", kCIAttributeTypeDistance = "CIAttributeTypeDistance", kCIAttributeTypeAngle = "CIAttributeTypeAngle", kCIAttributeTypeBoolean = "CIAttributeTypeBoolean", kCIAttributeTypeInteger = "CIAttributeTypeInteger", kCIAttributeTypeCount = "CIAttributeTypeCount", kCIAttributeTypePosition = "CIAttributeTypePosition", kCIAttributeTypeOffset = "CIAttributeTypeOffset", kCIAttributeTypePosition3 = "CIAttributeTypePosition3", kCIAttributeTypeRectangle = "CIAttributeTypeRectangle", kCIAttributeTypeOpaqueColor = "CIAttributeTypeOpaqueColor", kCIAttributeTypeColor = "CIAttributeTypeColor", kCIAttributeTypeGradient = "CIAttributeTypeGradient", kCIAttributeTypeImage = "CIAttributeTypeImage", kCIAttributeTypeTransform = "CIAttributeTypeTransform"
public let kCICategoryDistortionEffect = "CICategoryDistortionEffect", kCICategoryGeometryAdjustment = "CICategoryGeometryAdjustment", kCICategoryCompositeOperation = "CICategoryCompositeOperation", kCICategoryHalftoneEffect = "CICategoryHalftoneEffect", kCICategoryColorAdjustment = "CICategoryColorAdjustment", kCICategoryColorEffect = "CICategoryColorEffect", kCICategoryTransition = "CICategoryTransition", kCICategoryTileEffect = "CICategoryTileEffect", kCICategoryGenerator = "CICategoryGenerator", kCICategoryReduction = "CICategoryReduction", kCICategoryGradient = "CICategoryGradient", kCICategoryStylize = "CICategoryStylize", kCICategorySharpen = "CICategorySharpen", kCICategoryBlur = "CICategoryBlur", kCICategoryVideo = "CICategoryVideo", kCICategoryStillImage = "CICategoryStillImage", kCICategoryInterlaced = "CICategoryInterlaced", kCICategoryNonSquarePixels = "CICategoryNonSquarePixels", kCICategoryHighDynamicRange = "CICategoryHighDynamicRange", kCICategoryBuiltIn = "CICategoryBuiltIn", kCICategoryFilterGenerator = "CICategoryFilterGenerator"
