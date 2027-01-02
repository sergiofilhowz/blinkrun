// `import CoreImage.CIFilterBuiltins`: each filter with what it takes as properties.

public protocol CIFilterProtocol: NSObjectProtocol { var outputImage: CIImage? { get }; static func customAttributes() -> [String: Any]? }
extension CIFilterProtocol { public static func customAttributes() -> [String: Any]? { nil } }
/// What those of one kind have alike.
public protocol CITransitionFilter: CIFilterProtocol { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var time: Float { get set } }
public protocol CIFourCoordinateGeometryFilter: CIFilterProtocol { var inputImage: CIImage? { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set }; var bottomLeft: CGPoint { get set }; var bottomRight: CGPoint { get set } }
public protocol CIAreaReductionFilter: CIFilterProtocol { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIConvolution: CIFilterProtocol { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvertLab: CIFilterProtocol { var inputImage: CIImage? { get set }; var normalize: Bool { get set } }
public protocol CIEdgePreserveUpsample: CIFilterProtocol { var inputImage: CIImage? { get set }; var smallImage: CIImage? { get set }; var spatialSigma: Float { get set }; var lumaSigma: Float { get set } }
public protocol CIHistogramDisplay: CIFilterProtocol { var inputImage: CIImage? { get set }; var height: Float { get set }; var highLimit: Float { get set }; var lowLimit: Float { get set } }
public protocol CISaliencyMap: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIAttributedTextImageGenerator: CIFilterProtocol { var text: NSAttributedString { get set }; var scaleFactor: Float { get set }; var padding: Float { get set } }
public protocol CIBarcodeGenerator: CIFilterProtocol { var barcodeDescriptor: CIBarcodeDescriptor { get set } }
public protocol CIMeshGenerator: CIFilterProtocol { var width: Float { get set }; var color: CIColor { get set }; var mesh: [Any] { get set } }
public protocol CICoreMLModel: CIFilterProtocol { var inputImage: CIImage? { get set }; var model: Any? { get set }; var headIndex: Float { get set }; var softmaxNormalization: Bool { get set } }
public protocol CISystemToneMap: CIFilterProtocol { var inputImage: CIImage? { get set }; var displayHeadroom: Float { get set }; var preferredDynamicRange: CIDynamicRangeOption? { get set } }
public protocol CIAccordionFoldTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var bottomHeight: Float { get set }; var numberOfFolds: Float { get set }; var foldShadowAmount: Float { get set }; var time: Float { get set } }
public protocol CICompositeOperation: CIFilterProtocol { var inputImage: CIImage? { get set }; var backgroundImage: CIImage? { get set } }
public protocol CIAffineClamp: CIFilterProtocol { var inputImage: CIImage? { get set }; var transform: CGAffineTransform { get set } }
public protocol CIAffineTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var transform: CGAffineTransform { get set } }
public protocol CIAreaAlphaWeightedHistogram: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set }; var scale: Float { get set }; var count: Int { get set } }
public protocol CIAreaAverage: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAreaAverageMaximumRed: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAreaBoundsRed: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAreaHistogram: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set }; var scale: Float { get set }; var count: Int { get set } }
public protocol CIAreaLogarithmicHistogram: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set }; var scale: Float { get set }; var count: Int { get set }; var minimumStop: Float { get set }; var maximumStop: Float { get set } }
public protocol CIAreaMaximum: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAreaMaximumAlpha: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAreaMinMax: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAreaMinMaxRed: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAreaMinimum: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAreaMinimumAlpha: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIAztecCodeGenerator: CIFilterProtocol { var message: Data { get set }; var correctionLevel: Float { get set }; var layers: Float { get set }; var compactStyle: Bool { get set } }
public protocol CIBarsSwipeTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var angle: Float { get set }; var width: Float { get set }; var barOffset: Float { get set }; var time: Float { get set } }
public protocol CIBicubicScaleTransform: CIFilterProtocol { var inputImage: CIImage? { get set }; var scale: Float { get set }; var aspectRatio: Float { get set }; var b: Float { get set }; var c: Float { get set }; var parameterB: Float { get set }; var parameterC: Float { get set } }
public protocol CIBlendWithAlphaMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var backgroundImage: CIImage? { get set }; var maskImage: CIImage? { get set } }
public protocol CIBlendWithBlueMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var backgroundImage: CIImage? { get set }; var maskImage: CIImage? { get set } }
public protocol CIBlendWithMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var backgroundImage: CIImage? { get set }; var maskImage: CIImage? { get set } }
public protocol CIBlendWithRedMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var backgroundImage: CIImage? { get set }; var maskImage: CIImage? { get set } }
public protocol CIBloom: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var intensity: Float { get set } }
public protocol CIBlurredRectangleGenerator: CIFilterProtocol { var extent: CGRect { get set }; var sigma: Float { get set }; var color: CIColor { get set } }
public protocol CIBlurredRoundedRectangleGenerator: CIFilterProtocol { var extent: CGRect { get set }; var radius: Float { get set }; var smoothness: Float { get set }; var sigma: Float { get set }; var color: CIColor { get set } }
public protocol CIBokehBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var ringAmount: Float { get set }; var ringSize: Float { get set }; var softness: Float { get set } }
public protocol CIBoxBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIBumpDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set }; var scale: Float { get set } }
public protocol CIBumpDistortionLinear: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set }; var angle: Float { get set }; var scale: Float { get set } }
public protocol CICMYKHalftone: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var width: Float { get set }; var angle: Float { get set }; var sharpness: Float { get set }; var gcr: Float { get set }; var ucr: Float { get set }; var grayComponentReplacement: Float { get set }; var underColorRemoval: Float { get set } }
public protocol CICannyEdgeDetector: CIFilterProtocol { var inputImage: CIImage? { get set }; var gaussianSigma: Float { get set }; var perceptual: Bool { get set }; var thresholdHigh: Float { get set }; var thresholdLow: Float { get set }; var hysteresisPasses: Float { get set } }
public protocol CICheckerboardGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set }; var width: Float { get set }; var sharpness: Float { get set } }
public protocol CICircleSplashDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set } }
public protocol CICircularScreen: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var width: Float { get set }; var sharpness: Float { get set } }
public protocol CICircularWrap: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set }; var angle: Float { get set } }
public protocol CIClamp: CIFilterProtocol { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CICodabarBarcodeGenerator: CIFilterProtocol { var message: Data { get set }; var quietSpace: Float { get set }; var barcodeHeight: Float { get set } }
public protocol CICode128BarcodeGenerator: CIFilterProtocol { var message: Data { get set }; var quietSpace: Float { get set }; var barcodeHeight: Float { get set } }
public protocol CICode39BarcodeGenerator: CIFilterProtocol { var message: Data { get set }; var quietSpace: Float { get set }; var barcodeHeight: Float { get set } }
public protocol CIColorAbsoluteDifference: CIFilterProtocol { var inputImage: CIImage? { get set }; var image2: CIImage? { get set }; var inputImage2: CIImage? { get set } }
public protocol CIColorClamp: CIFilterProtocol { var inputImage: CIImage? { get set }; var minComponents: CIVector { get set }; var maxComponents: CIVector { get set } }
public protocol CIColorControls: CIFilterProtocol { var inputImage: CIImage? { get set }; var saturation: Float { get set }; var brightness: Float { get set }; var contrast: Float { get set } }
public protocol CIColorCrossPolynomial: CIFilterProtocol { var inputImage: CIImage? { get set }; var redCoefficients: CIVector { get set }; var greenCoefficients: CIVector { get set }; var blueCoefficients: CIVector { get set } }
public protocol CIColorCube: CIFilterProtocol { var inputImage: CIImage? { get set }; var cubeDimension: Float { get set }; var cubeData: Data { get set }; var extrapolate: Bool { get set } }
public protocol CIColorCubeWithColorSpace: CIFilterProtocol { var inputImage: CIImage? { get set }; var cubeDimension: Float { get set }; var cubeData: Data { get set }; var extrapolate: Bool { get set }; var colorSpace: CGColorSpace? { get set } }
public protocol CIColorCubesMixedWithMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var maskImage: CIImage? { get set }; var cubeDimension: Float { get set }; var cube0Data: Data { get set }; var cube1Data: Data { get set }; var colorSpace: CGColorSpace? { get set }; var extrapolate: Bool { get set } }
public protocol CIColorCurves: CIFilterProtocol { var inputImage: CIImage? { get set }; var curvesData: Data { get set }; var curvesDomain: CIVector { get set }; var colorSpace: CGColorSpace? { get set } }
public protocol CIColorInvert: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIColorMap: CIFilterProtocol { var inputImage: CIImage? { get set }; var gradientImage: CIImage? { get set } }
public protocol CIColorMatrix: CIFilterProtocol { var inputImage: CIImage? { get set }; var rVector: CIVector { get set }; var gVector: CIVector { get set }; var bVector: CIVector { get set }; var aVector: CIVector { get set }; var biasVector: CIVector { get set } }
public protocol CIColorMonochrome: CIFilterProtocol { var inputImage: CIImage? { get set }; var color: CIColor { get set }; var intensity: Float { get set } }
public protocol CIColorPolynomial: CIFilterProtocol { var inputImage: CIImage? { get set }; var redCoefficients: CIVector { get set }; var greenCoefficients: CIVector { get set }; var blueCoefficients: CIVector { get set }; var alphaCoefficients: CIVector { get set } }
public protocol CIColorPosterize: CIFilterProtocol { var inputImage: CIImage? { get set }; var levels: Float { get set } }
public protocol CIColorThreshold: CIFilterProtocol { var inputImage: CIImage? { get set }; var threshold: Float { get set } }
public protocol CIColorThresholdOtsu: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIColumnAverage: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CIComicEffect: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIConvertLabToRGB: CIConvertLab { var inputImage: CIImage? { get set }; var normalize: Bool { get set } }
public protocol CIConvertRGBtoLab: CIConvertLab { var inputImage: CIImage? { get set }; var normalize: Bool { get set } }
public protocol CIConvolution3X3: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolution5X5: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolution7X7: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolution9Horizontal: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolution9Vertical: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolutionRGB3X3: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolutionRGB5X5: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolutionRGB7X7: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolutionRGB9Horizontal: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CIConvolutionRGB9Vertical: CIConvolution { var inputImage: CIImage? { get set }; var weights: CIVector { get set }; var bias: Float { get set } }
public protocol CICopyMachineTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var extent: CGRect { get set }; var color: CIColor { get set }; var time: Float { get set }; var angle: Float { get set }; var width: Float { get set }; var opacity: Float { get set } }
public protocol CICrystallize: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var center: CGPoint { get set } }
public protocol CIDepthOfField: CIFilterProtocol { var inputImage: CIImage? { get set }; var point0: CGPoint { get set }; var point1: CGPoint { get set }; var saturation: Float { get set }; var unsharpMaskRadius: Float { get set }; var unsharpMaskIntensity: Float { get set }; var radius: Float { get set } }
public protocol CIDepthToDisparity: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIDiscBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIDisintegrateWithMaskTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var maskImage: CIImage? { get set }; var time: Float { get set }; var shadowRadius: Float { get set }; var shadowDensity: Float { get set }; var shadowOffset: CGPoint { get set } }
public protocol CIDisparityToDepth: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIDisplacementDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var displacementImage: CIImage? { get set }; var scale: Float { get set } }
public protocol CIDissolveTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var time: Float { get set } }
public protocol CIDistanceGradientFromRedMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var maximumDistance: Float { get set } }
public protocol CIDither: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set } }
public protocol CIDocumentEnhancer: CIFilterProtocol { var inputImage: CIImage? { get set }; var amount: Float { get set } }
public protocol CIDotScreen: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set }; var sharpness: Float { get set } }
public protocol CIDroste: CIFilterProtocol { var inputImage: CIImage? { get set }; var insetPoint0: CGPoint { get set }; var insetPoint1: CGPoint { get set }; var strands: Float { get set }; var periodicity: Float { get set }; var rotation: Float { get set }; var zoom: Float { get set } }
public protocol CIEAN13BarcodeGenerator: CIFilterProtocol { var message: Data { get set }; var quietSpace: Float { get set }; var barcodeHeight: Float { get set } }
public protocol CIEdgePreserveUpsampleFilter: CIEdgePreserveUpsample { var inputImage: CIImage? { get set }; var smallImage: CIImage? { get set }; var spatialSigma: Float { get set }; var lumaSigma: Float { get set } }
public protocol CIEdgeWork: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIEdges: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set } }
public protocol CIEightfoldReflectedTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set } }
public protocol CIExposureAdjust: CIFilterProtocol { var inputImage: CIImage? { get set }; var ev: Float { get set } }
public protocol CIFalseColor: CIFilterProtocol { var inputImage: CIImage? { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CIFlashTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var center: CGPoint { get set }; var extent: CGRect { get set }; var color: CIColor { get set }; var time: Float { get set }; var maxStriationRadius: Float { get set }; var striationStrength: Float { get set }; var striationContrast: Float { get set }; var fadeThreshold: Float { get set } }
public protocol CIFourfoldReflectedTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set }; var acuteAngle: Float { get set } }
public protocol CIFourfoldRotatedTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set } }
public protocol CIFourfoldTranslatedTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set }; var acuteAngle: Float { get set } }
public protocol CIGaborGradients: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIGammaAdjust: CIFilterProtocol { var inputImage: CIImage? { get set }; var power: Float { get set } }
public protocol CIGaussianBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIGaussianGradient: CIFilterProtocol { var center: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set }; var radius: Float { get set } }
public protocol CIGlassDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var texture: CIImage? { get set }; var center: CGPoint { get set }; var scale: Float { get set }; var textureImage: CIImage? { get set } }
public protocol CIGlassLozenge: CIFilterProtocol { var inputImage: CIImage? { get set }; var point0: CGPoint { get set }; var point1: CGPoint { get set }; var radius: Float { get set }; var refraction: Float { get set } }
public protocol CIGlideReflectedTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set } }
public protocol CIGloom: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var intensity: Float { get set } }
public protocol CIGuidedFilter: CIFilterProtocol { var inputImage: CIImage? { get set }; var guideImage: CIImage? { get set }; var radius: Float { get set }; var epsilon: Float { get set } }
public protocol CIHatchedScreen: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set }; var sharpness: Float { get set } }
public protocol CIHeightFieldFromMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIHexagonalPixellate: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var scale: Float { get set } }
public protocol CIHighlightShadowAdjust: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var shadowAmount: Float { get set }; var highlightAmount: Float { get set } }
public protocol CIHistogramDisplayFilter: CIHistogramDisplay { var inputImage: CIImage? { get set }; var height: Float { get set }; var highLimit: Float { get set }; var lowLimit: Float { get set } }
public protocol CIHoleDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set } }
public protocol CIHueAdjust: CIFilterProtocol { var inputImage: CIImage? { get set }; var angle: Float { get set } }
public protocol CIHueSaturationValueGradient: CIFilterProtocol { var value: Float { get set }; var radius: Float { get set }; var softness: Float { get set }; var dither: Float { get set }; var colorSpace: CGColorSpace? { get set } }
public protocol CIInterleaved2of5BarcodeGenerator: CIFilterProtocol { var message: Data { get set }; var quietSpace: Float { get set }; var barcodeHeight: Float { get set } }
public protocol CIKMeans: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set }; var means: CIImage? { get set }; var count: Int { get set }; var passes: Float { get set }; var perceptual: Bool { get set }; var inputMeans: CIImage? { get set } }
public protocol CIKaleidoscope: CIFilterProtocol { var inputImage: CIImage? { get set }; var count: Int { get set }; var center: CGPoint { get set }; var angle: Float { get set } }
public protocol CIKeystoneCorrectionCombined: CIFourCoordinateGeometryFilter { var inputImage: CIImage? { get set }; var focalLength: Float { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set }; var bottomRight: CGPoint { get set }; var bottomLeft: CGPoint { get set } }
public protocol CIKeystoneCorrectionHorizontal: CIFourCoordinateGeometryFilter { var inputImage: CIImage? { get set }; var focalLength: Float { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set }; var bottomRight: CGPoint { get set }; var bottomLeft: CGPoint { get set } }
public protocol CIKeystoneCorrectionVertical: CIFourCoordinateGeometryFilter { var inputImage: CIImage? { get set }; var focalLength: Float { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set }; var bottomRight: CGPoint { get set }; var bottomLeft: CGPoint { get set } }
public protocol CILabDeltaE: CIFilterProtocol { var inputImage: CIImage? { get set }; var image2: CIImage? { get set } }
public protocol CILanczosScaleTransform: CIFilterProtocol { var inputImage: CIImage? { get set }; var scale: Float { get set }; var aspectRatio: Float { get set } }
public protocol CILenticularHaloGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color: CIColor { get set }; var haloRadius: Float { get set }; var haloWidth: Float { get set }; var haloOverlap: Float { get set }; var striationStrength: Float { get set }; var striationContrast: Float { get set }; var time: Float { get set } }
public protocol CILightTunnel: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var rotation: Float { get set }; var radius: Float { get set } }
public protocol CILineOverlay: CIFilterProtocol { var inputImage: CIImage? { get set }; var nRNoiseLevel: Float { get set }; var nRSharpness: Float { get set }; var edgeIntensity: Float { get set }; var threshold: Float { get set }; var contrast: Float { get set }; var nrNoiseLevel: Float { get set }; var nrSharpness: Float { get set } }
public protocol CILineScreen: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set }; var sharpness: Float { get set } }
public protocol CILinearGradient: CIFilterProtocol { var point0: CGPoint { get set }; var point1: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CILinearToSRGBToneCurve: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIMaskToAlpha: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIMaskedVariableBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var mask: CIImage? { get set }; var radius: Float { get set } }
public protocol CIMaximumComponent: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIMaximumScaleTransform: CIFilterProtocol { var inputImage: CIImage? { get set }; var scale: Float { get set }; var aspectRatio: Float { get set } }
public protocol CIMedian: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIMinimumComponent: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIMix: CIFilterProtocol { var inputImage: CIImage? { get set }; var backgroundImage: CIImage? { get set }; var amount: Float { get set } }
public protocol CIModTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var center: CGPoint { get set }; var time: Float { get set }; var angle: Float { get set }; var radius: Float { get set }; var compression: Float { get set } }
public protocol CIMorphologyGradient: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIMorphologyMaximum: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIMorphologyMinimum: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIMorphologyRectangleMaximum: CIFilterProtocol { var inputImage: CIImage? { get set }; var width: Float { get set }; var height: Float { get set } }
public protocol CIMorphologyRectangleMinimum: CIFilterProtocol { var inputImage: CIImage? { get set }; var width: Float { get set }; var height: Float { get set } }
public protocol CIMotionBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var angle: Float { get set } }
public protocol CINinePartStretched: CIFilterProtocol { var inputImage: CIImage? { get set }; var breakpoint0: CGPoint { get set }; var breakpoint1: CGPoint { get set }; var growAmount: CGPoint { get set } }
public protocol CINinePartTiled: CIFilterProtocol { var inputImage: CIImage? { get set }; var breakpoint0: CGPoint { get set }; var breakpoint1: CGPoint { get set }; var growAmount: CGPoint { get set }; var flipYTiles: Bool { get set } }
public protocol CINoiseReduction: CIFilterProtocol { var inputImage: CIImage? { get set }; var noiseLevel: Float { get set }; var sharpness: Float { get set } }
public protocol CIOpTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var scale: Float { get set }; var angle: Float { get set }; var width: Float { get set } }
public protocol CIPDF417BarcodeGenerator: CIFilterProtocol { var message: Data { get set }; var minWidth: Float { get set }; var maxWidth: Float { get set }; var minHeight: Float { get set }; var maxHeight: Float { get set }; var dataColumns: Float { get set }; var rows: Float { get set }; var preferredAspectRatio: Float { get set }; var compactionMode: Float { get set }; var compactStyle: Bool { get set }; var correctionLevel: Float { get set }; var alwaysSpecifyCompaction: Bool { get set } }
public protocol CIPageCurlTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var backsideImage: CIImage? { get set }; var shadingImage: CIImage? { get set }; var extent: CGRect { get set }; var time: Float { get set }; var angle: Float { get set }; var radius: Float { get set } }
public protocol CIPageCurlWithShadowTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var backsideImage: CIImage? { get set }; var extent: CGRect { get set }; var time: Float { get set }; var angle: Float { get set }; var radius: Float { get set }; var shadowSize: Float { get set }; var shadowAmount: Float { get set }; var shadowExtent: CGRect { get set } }
public protocol CIPaletteCentroid: CIFilterProtocol { var inputImage: CIImage? { get set }; var paletteImage: CIImage? { get set }; var perceptual: Bool { get set } }
public protocol CIPalettize: CIFilterProtocol { var inputImage: CIImage? { get set }; var paletteImage: CIImage? { get set }; var perceptual: Bool { get set } }
public protocol CIParallelogramTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var acuteAngle: Float { get set }; var width: Float { get set } }
public protocol CIPersonSegmentation: CIFilterProtocol { var inputImage: CIImage? { get set }; var qualityLevel: Float { get set } }
public protocol CIPerspectiveCorrection: CIFourCoordinateGeometryFilter { var inputImage: CIImage? { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set }; var bottomRight: CGPoint { get set }; var bottomLeft: CGPoint { get set }; var crop: Bool { get set } }
public protocol CIPerspectiveRotate: CIFilterProtocol { var inputImage: CIImage? { get set }; var focalLength: Float { get set }; var pitch: Float { get set }; var yaw: Float { get set }; var roll: Float { get set } }
public protocol CIPerspectiveTile: CIFourCoordinateGeometryFilter { var inputImage: CIImage? { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set }; var bottomRight: CGPoint { get set }; var bottomLeft: CGPoint { get set } }
public protocol CIPerspectiveTransform: CIFourCoordinateGeometryFilter { var inputImage: CIImage? { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set }; var bottomRight: CGPoint { get set }; var bottomLeft: CGPoint { get set } }
public protocol CIPerspectiveTransformWithExtent: CIFourCoordinateGeometryFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set }; var bottomRight: CGPoint { get set }; var bottomLeft: CGPoint { get set } }
public protocol CIPhotoEffect: CIFilterProtocol { var inputImage: CIImage? { get set }; var extrapolate: Bool { get set } }
public protocol CIPinchDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set }; var scale: Float { get set } }
public protocol CIPixellate: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var scale: Float { get set } }
public protocol CIPointillize: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var center: CGPoint { get set } }
public protocol CIQRCodeGenerator: CIFilterProtocol { var message: Data { get set }; var correctionLevel: String { get set } }
public protocol CIRadialGradient: CIFilterProtocol { var center: CGPoint { get set }; var radius0: Float { get set }; var radius1: Float { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CIRandomGenerator: CIFilterProtocol {  }
public protocol CIRippleTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var shadingImage: CIImage? { get set }; var center: CGPoint { get set }; var extent: CGRect { get set }; var time: Float { get set }; var width: Float { get set }; var scale: Float { get set } }
public protocol CIRoundedQRCodeGenerator: CIFilterProtocol { var message: Data { get set }; var correctionLevel: String { get set }; var scale: Float { get set }; var roundedMarkers: Float { get set }; var roundedData: Bool { get set }; var centerSpaceSize: Float { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CIRoundedRectangleGenerator: CIFilterProtocol { var extent: CGRect { get set }; var radius: Float { get set }; var smoothness: Float { get set }; var color: CIColor { get set } }
public protocol CIRoundedRectangleStrokeGenerator: CIFilterProtocol { var extent: CGRect { get set }; var radius: Float { get set }; var smoothness: Float { get set }; var color: CIColor { get set }; var width: Float { get set } }
public protocol CIRowAverage: CIAreaReductionFilter { var inputImage: CIImage? { get set }; var extent: CGRect { get set } }
public protocol CISRGBToneCurveToLinear: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CISaliencyMapFilter: CISaliencyMap { var inputImage: CIImage? { get set } }
public protocol CISeimensStarGenerator: CIFilterProtocol { var center: CGPoint { get set }; var radius: Float { get set }; var count: Int { get set }; var angle: Float { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CISepiaTone: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set } }
public protocol CIShadedMaterial: CIFilterProtocol { var inputImage: CIImage? { get set }; var shadingImage: CIImage? { get set }; var scale: Float { get set } }
public protocol CISharpenLuminance: CIFilterProtocol { var inputImage: CIImage? { get set }; var sharpness: Float { get set }; var radius: Float { get set } }
public protocol CISignedDistanceGradientFromRedMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var maximumDistance: Float { get set } }
public protocol CISixfoldReflectedTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set } }
public protocol CISixfoldRotatedTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set } }
public protocol CISmoothLinearGradient: CIFilterProtocol { var point0: CGPoint { get set }; var point1: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CISobelGradients: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CISpotColor: CIFilterProtocol { var inputImage: CIImage? { get set }; var centerColor1: CIColor { get set }; var replacementColor1: CIColor { get set }; var closeness1: Float { get set }; var contrast1: Float { get set }; var centerColor2: CIColor { get set }; var replacementColor2: CIColor { get set }; var closeness2: Float { get set }; var contrast2: Float { get set }; var centerColor3: CIColor { get set }; var replacementColor3: CIColor { get set }; var closeness3: Float { get set }; var contrast3: Float { get set } }
public protocol CISpotLight: CIFilterProtocol { var inputImage: CIImage? { get set }; var lightPosition: CIVector { get set }; var lightPointsAt: CIVector { get set }; var brightness: Float { get set }; var concentration: Float { get set }; var color: CIColor { get set } }
public protocol CIStarShineGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color: CIColor { get set }; var radius: Float { get set }; var crossScale: Float { get set }; var crossAngle: Float { get set }; var crossOpacity: Float { get set }; var crossWidth: Float { get set }; var epsilon: Float { get set } }
public protocol CIStraighten: CIFilterProtocol { var inputImage: CIImage? { get set }; var angle: Float { get set } }
public protocol CIStretchCrop: CIFilterProtocol { var inputImage: CIImage? { get set }; var size: CGPoint { get set }; var cropAmount: Float { get set }; var centerStretchAmount: Float { get set } }
public protocol CIStripesGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set }; var width: Float { get set }; var sharpness: Float { get set } }
public protocol CISunbeamsGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color: CIColor { get set }; var sunRadius: Float { get set }; var maxStriationRadius: Float { get set }; var striationStrength: Float { get set }; var striationContrast: Float { get set }; var time: Float { get set } }
public protocol CISwipeTransition: CITransitionFilter { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var extent: CGRect { get set }; var color: CIColor { get set }; var time: Float { get set }; var angle: Float { get set }; var width: Float { get set }; var opacity: Float { get set } }
public protocol CITemperatureAndTint: CIFilterProtocol { var inputImage: CIImage? { get set }; var neutral: CIVector { get set }; var targetNeutral: CIVector { get set } }
public protocol CITextImageGenerator: CIFilterProtocol { var text: String { get set }; var fontName: String { get set }; var fontSize: Float { get set }; var scaleFactor: Float { get set }; var padding: Float { get set } }
public protocol CIThermal: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIToneCurve: CIFilterProtocol { var inputImage: CIImage? { get set }; var point0: CGPoint { get set }; var point1: CGPoint { get set }; var point2: CGPoint { get set }; var point3: CGPoint { get set }; var point4: CGPoint { get set }; var extrapolate: Bool { get set } }
public protocol CIToneMapHeadroom: CIFilterProtocol { var inputImage: CIImage? { get set }; var sourceHeadroom: Float { get set }; var targetHeadroom: Float { get set } }
public protocol CITorusLensDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set }; var width: Float { get set }; var refraction: Float { get set } }
public protocol CITriangleKaleidoscope: CIFilterProtocol { var inputImage: CIImage? { get set }; var point: CGPoint { get set }; var size: Float { get set }; var rotation: Float { get set }; var decay: Float { get set } }
public protocol CITriangleTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set } }
public protocol CITwelvefoldReflectedTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var angle: Float { get set }; var width: Float { get set } }
public protocol CITwirlDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set }; var angle: Float { get set } }
public protocol CIUnsharpMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var intensity: Float { get set } }
public protocol CIVibrance: CIFilterProtocol { var inputImage: CIImage? { get set }; var amount: Float { get set } }
public protocol CIVignette: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set }; var radius: Float { get set } }
public protocol CIVignetteEffect: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set }; var intensity: Float { get set }; var falloff: Float { get set } }
public protocol CIVortexDistortion: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var radius: Float { get set }; var angle: Float { get set } }
public protocol CIWhitePointAdjust: CIFilterProtocol { var inputImage: CIImage? { get set }; var color: CIColor { get set } }
public protocol CIXRay: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIZoomBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var amount: Float { get set } }

class Built: CIFilter, @unchecked Sendable {
    final var inputImage: CIImage? { get { self["inputImage"] as? CIImage } set { self["inputImage"] = newValue } }
    final var targetImage: CIImage? { get { self["inputTargetImage"] as? CIImage } set { self["inputTargetImage"] = newValue } }
    final var bottomHeight: Float { get { Float(number("inputBottomHeight")) } set { self["inputBottomHeight"] = NSNumber(value: newValue) } }
    final var numberOfFolds: Float { get { Float(number("inputNumberOfFolds")) } set { self["inputNumberOfFolds"] = NSNumber(value: newValue) } }
    final var foldShadowAmount: Float { get { Float(number("inputFoldShadowAmount")) } set { self["inputFoldShadowAmount"] = NSNumber(value: newValue) } }
    final var time: Float { get { Float(number("inputTime")) } set { self["inputTime"] = NSNumber(value: newValue) } }
    final var backgroundImage: CIImage? { get { self["inputBackgroundImage"] as? CIImage } set { self["inputBackgroundImage"] = newValue } }
    final var transform: CGAffineTransform { get { turn("inputTransform") } set { self["inputTransform"] = NSValue(cgAffineTransform: newValue) } }
    final var extent: CGRect { get { vector("inputExtent").cgRectValue } set { self["inputExtent"] = CIVector(cgRect: newValue) } }
    final var scale: Float { get { Float(number("inputScale")) } set { self["inputScale"] = NSNumber(value: newValue) } }
    final var count: Int { get { Int(number("inputCount")) } set { self["inputCount"] = NSNumber(value: newValue) } }
    final var minimumStop: Float { get { Float(number("inputMinimumStop")) } set { self["inputMinimumStop"] = NSNumber(value: newValue) } }
    final var maximumStop: Float { get { Float(number("inputMaximumStop")) } set { self["inputMaximumStop"] = NSNumber(value: newValue) } }
    final var message: Data { get { self["inputMessage"] as? Data ?? Data() } set { self["inputMessage"] = newValue } }
    final var correctionLevel: Float { get { Float(number("inputCorrectionLevel")) } set { self["inputCorrectionLevel"] = NSNumber(value: newValue) } }
    final var layers: Float { get { Float(number("inputLayers")) } set { self["inputLayers"] = NSNumber(value: newValue) } }
    final var compactStyle: Bool { get { number("inputCompactStyle") != 0 } set { self["inputCompactStyle"] = NSNumber(value: newValue) } }
    final var angle: Float { get { Float(number("inputAngle")) } set { self["inputAngle"] = NSNumber(value: newValue) } }
    final var width: Float { get { Float(number("inputWidth")) } set { self["inputWidth"] = NSNumber(value: newValue) } }
    final var barOffset: Float { get { Float(number("inputBarOffset")) } set { self["inputBarOffset"] = NSNumber(value: newValue) } }
    final var aspectRatio: Float { get { Float(number("inputAspectRatio")) } set { self["inputAspectRatio"] = NSNumber(value: newValue) } }
    final var b: Float { get { Float(number("inputB")) } set { self["inputB"] = NSNumber(value: newValue) } }
    final var c: Float { get { Float(number("inputC")) } set { self["inputC"] = NSNumber(value: newValue) } }
    final var maskImage: CIImage? { get { self["inputMaskImage"] as? CIImage } set { self["inputMaskImage"] = newValue } }
    final var radius: Float { get { Float(number("inputRadius")) } set { self["inputRadius"] = NSNumber(value: newValue) } }
    final var intensity: Float { get { Float(number("inputIntensity")) } set { self["inputIntensity"] = NSNumber(value: newValue) } }
    final var sigma: Float { get { Float(number("inputSigma")) } set { self["inputSigma"] = NSNumber(value: newValue) } }
    final var color: CIColor { get { color("inputColor") } set { self["inputColor"] = newValue } }
    final var smoothness: Float { get { Float(number("inputSmoothness")) } set { self["inputSmoothness"] = NSNumber(value: newValue) } }
    final var ringAmount: Float { get { Float(number("inputRingAmount")) } set { self["inputRingAmount"] = NSNumber(value: newValue) } }
    final var ringSize: Float { get { Float(number("inputRingSize")) } set { self["inputRingSize"] = NSNumber(value: newValue) } }
    final var softness: Float { get { Float(number("inputSoftness")) } set { self["inputSoftness"] = NSNumber(value: newValue) } }
    final var center: CGPoint { get { vector("inputCenter").cgPointValue } set { self["inputCenter"] = CIVector(cgPoint: newValue) } }
    final var sharpness: Float { get { Float(number("inputSharpness")) } set { self["inputSharpness"] = NSNumber(value: newValue) } }
    final var gcr: Float { get { Float(number("inputGCR")) } set { self["inputGCR"] = NSNumber(value: newValue) } }
    final var ucr: Float { get { Float(number("inputUCR")) } set { self["inputUCR"] = NSNumber(value: newValue) } }
    final var gaussianSigma: Float { get { Float(number("inputGaussianSigma")) } set { self["inputGaussianSigma"] = NSNumber(value: newValue) } }
    final var perceptual: Bool { get { number("inputPerceptual") != 0 } set { self["inputPerceptual"] = NSNumber(value: newValue) } }
    final var thresholdHigh: Float { get { Float(number("inputThresholdHigh")) } set { self["inputThresholdHigh"] = NSNumber(value: newValue) } }
    final var thresholdLow: Float { get { Float(number("inputThresholdLow")) } set { self["inputThresholdLow"] = NSNumber(value: newValue) } }
    final var hysteresisPasses: Float { get { Float(number("inputHysteresisPasses")) } set { self["inputHysteresisPasses"] = NSNumber(value: newValue) } }
    final var color0: CIColor { get { color("inputColor0") } set { self["inputColor0"] = newValue } }
    final var color1: CIColor { get { color("inputColor1") } set { self["inputColor1"] = newValue } }
    final var quietSpace: Float { get { Float(number("inputQuietSpace")) } set { self["inputQuietSpace"] = NSNumber(value: newValue) } }
    final var barcodeHeight: Float { get { Float(number("inputBarcodeHeight")) } set { self["inputBarcodeHeight"] = NSNumber(value: newValue) } }
    final var image2: CIImage? { get { self["inputImage2"] as? CIImage } set { self["inputImage2"] = newValue } }
    final var minComponents: CIVector { get { vector("inputMinComponents") } set { self["inputMinComponents"] = newValue } }
    final var maxComponents: CIVector { get { vector("inputMaxComponents") } set { self["inputMaxComponents"] = newValue } }
    final var saturation: Float { get { Float(number("inputSaturation")) } set { self["inputSaturation"] = NSNumber(value: newValue) } }
    final var brightness: Float { get { Float(number("inputBrightness")) } set { self["inputBrightness"] = NSNumber(value: newValue) } }
    final var contrast: Float { get { Float(number("inputContrast")) } set { self["inputContrast"] = NSNumber(value: newValue) } }
    final var redCoefficients: CIVector { get { vector("inputRedCoefficients") } set { self["inputRedCoefficients"] = newValue } }
    final var greenCoefficients: CIVector { get { vector("inputGreenCoefficients") } set { self["inputGreenCoefficients"] = newValue } }
    final var blueCoefficients: CIVector { get { vector("inputBlueCoefficients") } set { self["inputBlueCoefficients"] = newValue } }
    final var cubeDimension: Float { get { Float(number("inputCubeDimension")) } set { self["inputCubeDimension"] = NSNumber(value: newValue) } }
    final var cubeData: Data { get { self["inputCubeData"] as? Data ?? Data() } set { self["inputCubeData"] = newValue } }
    final var extrapolate: Bool { get { number("inputExtrapolate") != 0 } set { self["inputExtrapolate"] = NSNumber(value: newValue) } }
    final var colorSpace: CGColorSpace? { get { space("inputColorSpace") } set { self["inputColorSpace"] = newValue } }
    final var cube0Data: Data { get { self["inputCube0Data"] as? Data ?? Data() } set { self["inputCube0Data"] = newValue } }
    final var cube1Data: Data { get { self["inputCube1Data"] as? Data ?? Data() } set { self["inputCube1Data"] = newValue } }
    final var curvesData: Data { get { self["inputCurvesData"] as? Data ?? Data() } set { self["inputCurvesData"] = newValue } }
    final var curvesDomain: CIVector { get { vector("inputCurvesDomain") } set { self["inputCurvesDomain"] = newValue } }
    final var gradientImage: CIImage? { get { self["inputGradientImage"] as? CIImage } set { self["inputGradientImage"] = newValue } }
    final var rVector: CIVector { get { vector("inputRVector") } set { self["inputRVector"] = newValue } }
    final var gVector: CIVector { get { vector("inputGVector") } set { self["inputGVector"] = newValue } }
    final var bVector: CIVector { get { vector("inputBVector") } set { self["inputBVector"] = newValue } }
    final var aVector: CIVector { get { vector("inputAVector") } set { self["inputAVector"] = newValue } }
    final var biasVector: CIVector { get { vector("inputBiasVector") } set { self["inputBiasVector"] = newValue } }
    final var alphaCoefficients: CIVector { get { vector("inputAlphaCoefficients") } set { self["inputAlphaCoefficients"] = newValue } }
    final var levels: Float { get { Float(number("inputLevels")) } set { self["inputLevels"] = NSNumber(value: newValue) } }
    final var threshold: Float { get { Float(number("inputThreshold")) } set { self["inputThreshold"] = NSNumber(value: newValue) } }
    final var normalize: Bool { get { number("inputNormalize") != 0 } set { self["inputNormalize"] = NSNumber(value: newValue) } }
    final var weights: CIVector { get { vector("inputWeights") } set { self["inputWeights"] = newValue } }
    final var bias: Float { get { Float(number("inputBias")) } set { self["inputBias"] = NSNumber(value: newValue) } }
    final var opacity: Float { get { Float(number("inputOpacity")) } set { self["inputOpacity"] = NSNumber(value: newValue) } }
    final var point0: CGPoint { get { vector("inputPoint0").cgPointValue } set { self["inputPoint0"] = CIVector(cgPoint: newValue) } }
    final var point1: CGPoint { get { vector("inputPoint1").cgPointValue } set { self["inputPoint1"] = CIVector(cgPoint: newValue) } }
    final var unsharpMaskRadius: Float { get { Float(number("inputUnsharpMaskRadius")) } set { self["inputUnsharpMaskRadius"] = NSNumber(value: newValue) } }
    final var unsharpMaskIntensity: Float { get { Float(number("inputUnsharpMaskIntensity")) } set { self["inputUnsharpMaskIntensity"] = NSNumber(value: newValue) } }
    final var shadowRadius: Float { get { Float(number("inputShadowRadius")) } set { self["inputShadowRadius"] = NSNumber(value: newValue) } }
    final var shadowDensity: Float { get { Float(number("inputShadowDensity")) } set { self["inputShadowDensity"] = NSNumber(value: newValue) } }
    final var shadowOffset: CGPoint { get { vector("inputShadowOffset").cgPointValue } set { self["inputShadowOffset"] = CIVector(cgPoint: newValue) } }
    final var displacementImage: CIImage? { get { self["inputDisplacementImage"] as? CIImage } set { self["inputDisplacementImage"] = newValue } }
    final var maximumDistance: Float { get { Float(number("inputMaximumDistance")) } set { self["inputMaximumDistance"] = NSNumber(value: newValue) } }
    final var amount: Float { get { Float(number("inputAmount")) } set { self["inputAmount"] = NSNumber(value: newValue) } }
    final var insetPoint0: CGPoint { get { vector("inputInsetPoint0").cgPointValue } set { self["inputInsetPoint0"] = CIVector(cgPoint: newValue) } }
    final var insetPoint1: CGPoint { get { vector("inputInsetPoint1").cgPointValue } set { self["inputInsetPoint1"] = CIVector(cgPoint: newValue) } }
    final var strands: Float { get { Float(number("inputStrands")) } set { self["inputStrands"] = NSNumber(value: newValue) } }
    final var periodicity: Float { get { Float(number("inputPeriodicity")) } set { self["inputPeriodicity"] = NSNumber(value: newValue) } }
    final var rotation: Float { get { Float(number("inputRotation")) } set { self["inputRotation"] = NSNumber(value: newValue) } }
    final var zoom: Float { get { Float(number("inputZoom")) } set { self["inputZoom"] = NSNumber(value: newValue) } }
    final var smallImage: CIImage? { get { self["inputSmallImage"] as? CIImage } set { self["inputSmallImage"] = newValue } }
    final var spatialSigma: Float { get { Float(number("inputSpatialSigma")) } set { self["inputSpatialSigma"] = NSNumber(value: newValue) } }
    final var lumaSigma: Float { get { Float(number("inputLumaSigma")) } set { self["inputLumaSigma"] = NSNumber(value: newValue) } }
    final var ev: Float { get { Float(number("inputEV")) } set { self["inputEV"] = NSNumber(value: newValue) } }
    final var maxStriationRadius: Float { get { Float(number("inputMaxStriationRadius")) } set { self["inputMaxStriationRadius"] = NSNumber(value: newValue) } }
    final var striationStrength: Float { get { Float(number("inputStriationStrength")) } set { self["inputStriationStrength"] = NSNumber(value: newValue) } }
    final var striationContrast: Float { get { Float(number("inputStriationContrast")) } set { self["inputStriationContrast"] = NSNumber(value: newValue) } }
    final var fadeThreshold: Float { get { Float(number("inputFadeThreshold")) } set { self["inputFadeThreshold"] = NSNumber(value: newValue) } }
    final var acuteAngle: Float { get { Float(number("inputAcuteAngle")) } set { self["inputAcuteAngle"] = NSNumber(value: newValue) } }
    final var power: Float { get { Float(number("inputPower")) } set { self["inputPower"] = NSNumber(value: newValue) } }
    final var texture: CIImage? { get { self["inputTexture"] as? CIImage } set { self["inputTexture"] = newValue } }
    final var refraction: Float { get { Float(number("inputRefraction")) } set { self["inputRefraction"] = NSNumber(value: newValue) } }
    final var guideImage: CIImage? { get { self["inputGuideImage"] as? CIImage } set { self["inputGuideImage"] = newValue } }
    final var epsilon: Float { get { Float(number("inputEpsilon")) } set { self["inputEpsilon"] = NSNumber(value: newValue) } }
    final var shadowAmount: Float { get { Float(number("inputShadowAmount")) } set { self["inputShadowAmount"] = NSNumber(value: newValue) } }
    final var highlightAmount: Float { get { Float(number("inputHighlightAmount")) } set { self["inputHighlightAmount"] = NSNumber(value: newValue) } }
    final var height: Float { get { Float(number("inputHeight")) } set { self["inputHeight"] = NSNumber(value: newValue) } }
    final var highLimit: Float { get { Float(number("inputHighLimit")) } set { self["inputHighLimit"] = NSNumber(value: newValue) } }
    final var lowLimit: Float { get { Float(number("inputLowLimit")) } set { self["inputLowLimit"] = NSNumber(value: newValue) } }
    final var value: Float { get { Float(number("inputValue")) } set { self["inputValue"] = NSNumber(value: newValue) } }
    final var dither: Float { get { Float(number("inputDither")) } set { self["inputDither"] = NSNumber(value: newValue) } }
    final var means: CIImage? { get { self["inputMeans"] as? CIImage } set { self["inputMeans"] = newValue } }
    final var passes: Float { get { Float(number("inputPasses")) } set { self["inputPasses"] = NSNumber(value: newValue) } }
    final var focalLength: Float { get { Float(number("inputFocalLength")) } set { self["inputFocalLength"] = NSNumber(value: newValue) } }
    final var topLeft: CGPoint { get { vector("inputTopLeft").cgPointValue } set { self["inputTopLeft"] = CIVector(cgPoint: newValue) } }
    final var topRight: CGPoint { get { vector("inputTopRight").cgPointValue } set { self["inputTopRight"] = CIVector(cgPoint: newValue) } }
    final var bottomRight: CGPoint { get { vector("inputBottomRight").cgPointValue } set { self["inputBottomRight"] = CIVector(cgPoint: newValue) } }
    final var bottomLeft: CGPoint { get { vector("inputBottomLeft").cgPointValue } set { self["inputBottomLeft"] = CIVector(cgPoint: newValue) } }
    final var haloRadius: Float { get { Float(number("inputHaloRadius")) } set { self["inputHaloRadius"] = NSNumber(value: newValue) } }
    final var haloWidth: Float { get { Float(number("inputHaloWidth")) } set { self["inputHaloWidth"] = NSNumber(value: newValue) } }
    final var haloOverlap: Float { get { Float(number("inputHaloOverlap")) } set { self["inputHaloOverlap"] = NSNumber(value: newValue) } }
    final var nRNoiseLevel: Float { get { Float(number("inputNRNoiseLevel")) } set { self["inputNRNoiseLevel"] = NSNumber(value: newValue) } }
    final var nRSharpness: Float { get { Float(number("inputNRSharpness")) } set { self["inputNRSharpness"] = NSNumber(value: newValue) } }
    final var edgeIntensity: Float { get { Float(number("inputEdgeIntensity")) } set { self["inputEdgeIntensity"] = NSNumber(value: newValue) } }
    final var mask: CIImage? { get { self["inputMask"] as? CIImage } set { self["inputMask"] = newValue } }
    final var compression: Float { get { Float(number("inputCompression")) } set { self["inputCompression"] = NSNumber(value: newValue) } }
    final var breakpoint0: CGPoint { get { vector("inputBreakpoint0").cgPointValue } set { self["inputBreakpoint0"] = CIVector(cgPoint: newValue) } }
    final var breakpoint1: CGPoint { get { vector("inputBreakpoint1").cgPointValue } set { self["inputBreakpoint1"] = CIVector(cgPoint: newValue) } }
    final var growAmount: CGPoint { get { vector("inputGrowAmount").cgPointValue } set { self["inputGrowAmount"] = CIVector(cgPoint: newValue) } }
    final var flipYTiles: Bool { get { number("inputFlipYTiles") != 0 } set { self["inputFlipYTiles"] = NSNumber(value: newValue) } }
    final var noiseLevel: Float { get { Float(number("inputNoiseLevel")) } set { self["inputNoiseLevel"] = NSNumber(value: newValue) } }
    final var minWidth: Float { get { Float(number("inputMinWidth")) } set { self["inputMinWidth"] = NSNumber(value: newValue) } }
    final var maxWidth: Float { get { Float(number("inputMaxWidth")) } set { self["inputMaxWidth"] = NSNumber(value: newValue) } }
    final var minHeight: Float { get { Float(number("inputMinHeight")) } set { self["inputMinHeight"] = NSNumber(value: newValue) } }
    final var maxHeight: Float { get { Float(number("inputMaxHeight")) } set { self["inputMaxHeight"] = NSNumber(value: newValue) } }
    final var dataColumns: Float { get { Float(number("inputDataColumns")) } set { self["inputDataColumns"] = NSNumber(value: newValue) } }
    final var rows: Float { get { Float(number("inputRows")) } set { self["inputRows"] = NSNumber(value: newValue) } }
    final var preferredAspectRatio: Float { get { Float(number("inputPreferredAspectRatio")) } set { self["inputPreferredAspectRatio"] = NSNumber(value: newValue) } }
    final var compactionMode: Float { get { Float(number("inputCompactionMode")) } set { self["inputCompactionMode"] = NSNumber(value: newValue) } }
    final var alwaysSpecifyCompaction: Bool { get { number("inputAlwaysSpecifyCompaction") != 0 } set { self["inputAlwaysSpecifyCompaction"] = NSNumber(value: newValue) } }
    final var backsideImage: CIImage? { get { self["inputBacksideImage"] as? CIImage } set { self["inputBacksideImage"] = newValue } }
    final var shadingImage: CIImage? { get { self["inputShadingImage"] as? CIImage } set { self["inputShadingImage"] = newValue } }
    final var shadowSize: Float { get { Float(number("inputShadowSize")) } set { self["inputShadowSize"] = NSNumber(value: newValue) } }
    final var shadowExtent: CGRect { get { vector("inputShadowExtent").cgRectValue } set { self["inputShadowExtent"] = CIVector(cgRect: newValue) } }
    final var paletteImage: CIImage? { get { self["inputPaletteImage"] as? CIImage } set { self["inputPaletteImage"] = newValue } }
    final var qualityLevel: Float { get { Float(number("inputQualityLevel")) } set { self["inputQualityLevel"] = NSNumber(value: newValue) } }
    final var crop: Bool { get { number("inputCrop") != 0 } set { self["inputCrop"] = NSNumber(value: newValue) } }
    final var pitch: Float { get { Float(number("inputPitch")) } set { self["inputPitch"] = NSNumber(value: newValue) } }
    final var yaw: Float { get { Float(number("inputYaw")) } set { self["inputYaw"] = NSNumber(value: newValue) } }
    final var roll: Float { get { Float(number("inputRoll")) } set { self["inputRoll"] = NSNumber(value: newValue) } }
    final var radius0: Float { get { Float(number("inputRadius0")) } set { self["inputRadius0"] = NSNumber(value: newValue) } }
    final var radius1: Float { get { Float(number("inputRadius1")) } set { self["inputRadius1"] = NSNumber(value: newValue) } }
    final var centerColor1: CIColor { get { color("inputCenterColor1") } set { self["inputCenterColor1"] = newValue } }
    final var replacementColor1: CIColor { get { color("inputReplacementColor1") } set { self["inputReplacementColor1"] = newValue } }
    final var closeness1: Float { get { Float(number("inputCloseness1")) } set { self["inputCloseness1"] = NSNumber(value: newValue) } }
    final var contrast1: Float { get { Float(number("inputContrast1")) } set { self["inputContrast1"] = NSNumber(value: newValue) } }
    final var centerColor2: CIColor { get { color("inputCenterColor2") } set { self["inputCenterColor2"] = newValue } }
    final var replacementColor2: CIColor { get { color("inputReplacementColor2") } set { self["inputReplacementColor2"] = newValue } }
    final var closeness2: Float { get { Float(number("inputCloseness2")) } set { self["inputCloseness2"] = NSNumber(value: newValue) } }
    final var contrast2: Float { get { Float(number("inputContrast2")) } set { self["inputContrast2"] = NSNumber(value: newValue) } }
    final var centerColor3: CIColor { get { color("inputCenterColor3") } set { self["inputCenterColor3"] = newValue } }
    final var replacementColor3: CIColor { get { color("inputReplacementColor3") } set { self["inputReplacementColor3"] = newValue } }
    final var closeness3: Float { get { Float(number("inputCloseness3")) } set { self["inputCloseness3"] = NSNumber(value: newValue) } }
    final var contrast3: Float { get { Float(number("inputContrast3")) } set { self["inputContrast3"] = NSNumber(value: newValue) } }
    final var lightPosition: CIVector { get { vector("inputLightPosition") } set { self["inputLightPosition"] = newValue } }
    final var lightPointsAt: CIVector { get { vector("inputLightPointsAt") } set { self["inputLightPointsAt"] = newValue } }
    final var concentration: Float { get { Float(number("inputConcentration")) } set { self["inputConcentration"] = NSNumber(value: newValue) } }
    final var crossScale: Float { get { Float(number("inputCrossScale")) } set { self["inputCrossScale"] = NSNumber(value: newValue) } }
    final var crossAngle: Float { get { Float(number("inputCrossAngle")) } set { self["inputCrossAngle"] = NSNumber(value: newValue) } }
    final var crossOpacity: Float { get { Float(number("inputCrossOpacity")) } set { self["inputCrossOpacity"] = NSNumber(value: newValue) } }
    final var crossWidth: Float { get { Float(number("inputCrossWidth")) } set { self["inputCrossWidth"] = NSNumber(value: newValue) } }
    final var size: CGPoint { get { vector("inputSize").cgPointValue } set { self["inputSize"] = CIVector(cgPoint: newValue) } }
    final var cropAmount: Float { get { Float(number("inputCropAmount")) } set { self["inputCropAmount"] = NSNumber(value: newValue) } }
    final var centerStretchAmount: Float { get { Float(number("inputCenterStretchAmount")) } set { self["inputCenterStretchAmount"] = NSNumber(value: newValue) } }
    final var sunRadius: Float { get { Float(number("inputSunRadius")) } set { self["inputSunRadius"] = NSNumber(value: newValue) } }
    final var neutral: CIVector { get { vector("inputNeutral") } set { self["inputNeutral"] = newValue } }
    final var targetNeutral: CIVector { get { vector("inputTargetNeutral") } set { self["inputTargetNeutral"] = newValue } }
    final var text: String { get { self["inputText"] as? String ?? "" } set { self["inputText"] = newValue } }
    final var fontName: String { get { self["inputFontName"] as? String ?? "" } set { self["inputFontName"] = newValue } }
    final var fontSize: Float { get { Float(number("inputFontSize")) } set { self["inputFontSize"] = NSNumber(value: newValue) } }
    final var scaleFactor: Float { get { Float(number("inputScaleFactor")) } set { self["inputScaleFactor"] = NSNumber(value: newValue) } }
    final var padding: Float { get { Float(number("inputPadding")) } set { self["inputPadding"] = NSNumber(value: newValue) } }
    final var point2: CGPoint { get { vector("inputPoint2").cgPointValue } set { self["inputPoint2"] = CIVector(cgPoint: newValue) } }
    final var point3: CGPoint { get { vector("inputPoint3").cgPointValue } set { self["inputPoint3"] = CIVector(cgPoint: newValue) } }
    final var point4: CGPoint { get { vector("inputPoint4").cgPointValue } set { self["inputPoint4"] = CIVector(cgPoint: newValue) } }
    final var sourceHeadroom: Float { get { Float(number("inputSourceHeadroom")) } set { self["inputSourceHeadroom"] = NSNumber(value: newValue) } }
    final var targetHeadroom: Float { get { Float(number("inputTargetHeadroom")) } set { self["inputTargetHeadroom"] = NSNumber(value: newValue) } }
    final var falloff: Float { get { Float(number("inputFalloff")) } set { self["inputFalloff"] = NSNumber(value: newValue) } }
}
final class Every: Built, CIAccordionFoldTransition, CICompositeOperation, CIAffineClamp, CIAffineTile, CIAreaAlphaWeightedHistogram, CIAreaAverage, CIAreaAverageMaximumRed, CIAreaBoundsRed, CIAreaHistogram, CIAreaLogarithmicHistogram, CIAreaMaximum, CIAreaMaximumAlpha, CIAreaMinMax, CIAreaMinMaxRed, CIAreaMinimum, CIAreaMinimumAlpha, CIAztecCodeGenerator, CIBarsSwipeTransition, CIBicubicScaleTransform, CIBlendWithAlphaMask, CIBlendWithBlueMask, CIBlendWithMask, CIBlendWithRedMask, CIBloom, CIBlurredRectangleGenerator, CIBlurredRoundedRectangleGenerator, CIBokehBlur, CIBoxBlur, CIBumpDistortion, CIBumpDistortionLinear, CICMYKHalftone, CICannyEdgeDetector, CICheckerboardGenerator, CICircleSplashDistortion, CICircularScreen, CICircularWrap, CIClamp, CICodabarBarcodeGenerator, CICode128BarcodeGenerator, CICode39BarcodeGenerator, CIColorAbsoluteDifference, CIColorClamp, CIColorControls, CIColorCrossPolynomial, CIColorCube, CIColorCubeWithColorSpace, CIColorCubesMixedWithMask, CIColorCurves, CIColorInvert, CIColorMap, CIColorMatrix, CIColorMonochrome, CIColorPolynomial, CIColorPosterize, CIColorThreshold, CIColorThresholdOtsu, CIColumnAverage, CIComicEffect, CIConvertLabToRGB, CIConvertRGBtoLab, CIConvolution3X3, CIConvolution5X5, CIConvolution7X7, CIConvolution9Horizontal, CIConvolution9Vertical, CIConvolutionRGB3X3, CIConvolutionRGB5X5, CIConvolutionRGB7X7, CIConvolutionRGB9Horizontal, CIConvolutionRGB9Vertical, CICopyMachineTransition, CICrystallize, CIDepthOfField, CIDepthToDisparity, CIDiscBlur, CIDisintegrateWithMaskTransition, CIDisparityToDepth, CIDisplacementDistortion, CIDissolveTransition, CIDistanceGradientFromRedMask, CIDither, CIDocumentEnhancer, CIDotScreen, CIDroste, CIEAN13BarcodeGenerator, CIEdgePreserveUpsampleFilter, CIEdgeWork, CIEdges, CIEightfoldReflectedTile, CIExposureAdjust, CIFalseColor, CIFlashTransition, CIFourfoldReflectedTile, CIFourfoldRotatedTile, CIFourfoldTranslatedTile, CIGaborGradients, CIGammaAdjust, CIGaussianBlur, CIGaussianGradient, CIGlassDistortion, CIGlassLozenge, CIGlideReflectedTile, CIGloom, CIGuidedFilter, CIHatchedScreen, CIHeightFieldFromMask, CIHexagonalPixellate, CIHighlightShadowAdjust, CIHistogramDisplayFilter, CIHoleDistortion, CIHueAdjust, CIHueSaturationValueGradient, CIInterleaved2of5BarcodeGenerator, CIKMeans, CIKaleidoscope, CIKeystoneCorrectionCombined, CIKeystoneCorrectionHorizontal, CIKeystoneCorrectionVertical, CILabDeltaE, CILanczosScaleTransform, CILenticularHaloGenerator, CILightTunnel, CILineOverlay, CILineScreen, CILinearGradient, CILinearToSRGBToneCurve, CIMaskToAlpha, CIMaskedVariableBlur, CIMaximumComponent, CIMaximumScaleTransform, CIMedian, CIMinimumComponent, CIMix, CIModTransition, CIMorphologyGradient, CIMorphologyMaximum, CIMorphologyMinimum, CIMorphologyRectangleMaximum, CIMorphologyRectangleMinimum, CIMotionBlur, CINinePartStretched, CINinePartTiled, CINoiseReduction, CIOpTile, CIPDF417BarcodeGenerator, CIPageCurlTransition, CIPageCurlWithShadowTransition, CIPaletteCentroid, CIPalettize, CIParallelogramTile, CIPersonSegmentation, CIPerspectiveCorrection, CIPerspectiveRotate, CIPerspectiveTile, CIPerspectiveTransform, CIPerspectiveTransformWithExtent, CIPhotoEffect, CIPinchDistortion, CIPixellate, CIPointillize, CIRadialGradient, CIRandomGenerator, CIRippleTransition, CIRoundedRectangleGenerator, CIRoundedRectangleStrokeGenerator, CIRowAverage, CISRGBToneCurveToLinear, CISaliencyMapFilter, CISeimensStarGenerator, CISepiaTone, CIShadedMaterial, CISharpenLuminance, CISignedDistanceGradientFromRedMask, CISixfoldReflectedTile, CISixfoldRotatedTile, CISmoothLinearGradient, CISobelGradients, CISpotColor, CISpotLight, CIStarShineGenerator, CIStraighten, CIStretchCrop, CIStripesGenerator, CISunbeamsGenerator, CISwipeTransition, CITemperatureAndTint, CITextImageGenerator, CIThermal, CIToneCurve, CIToneMapHeadroom, CITorusLensDistortion, CITriangleTile, CITwelvefoldReflectedTile, CITwirlDistortion, CIUnsharpMask, CIVibrance, CIVignette, CIVignetteEffect, CIVortexDistortion, CIWhitePointAdjust, CIXRay, CIZoomBlur, @unchecked Sendable {
    var parameterB: Float { get { b } set { b = newValue } }
    var parameterC: Float { get { c } set { c = newValue } }
    var grayComponentReplacement: Float { get { gcr } set { gcr = newValue } }
    var underColorRemoval: Float { get { ucr } set { ucr = newValue } }
    var inputImage2: CIImage? { get { image2 } set { image2 = newValue } }
    var textureImage: CIImage? { get { texture } set { texture = newValue } }
    var inputMeans: CIImage? { get { means } set { means = newValue } }
    var nrNoiseLevel: Float { get { nRNoiseLevel } set { nRNoiseLevel = newValue } }
    var nrSharpness: Float { get { nRSharpness } set { nRSharpness = newValue } }
}
final class OwnText: CIFilter, CIAttributedTextImageGenerator, @unchecked Sendable {
    final var text: NSAttributedString { get { self["inputText"] as? NSAttributedString ?? NSAttributedString() } set { self["inputText"] = newValue } }
    final var scaleFactor: Float { get { Float(number("inputScaleFactor")) } set { self["inputScaleFactor"] = NSNumber(value: newValue) } }
    final var padding: Float { get { Float(number("inputPadding")) } set { self["inputPadding"] = NSNumber(value: newValue) } }
}
final class OwnMesh: CIFilter, CIMeshGenerator, @unchecked Sendable {
    final var width: Float { get { Float(number("inputWidth")) } set { self["inputWidth"] = NSNumber(value: newValue) } }
    final var color: CIColor { get { color("inputColor") } set { self["inputColor"] = newValue } }
    final var mesh: [Any] { get { self["inputMesh"] as? [Any] ?? [] } set { self["inputMesh"] = newValue } }
}
final class OwnCode: CIFilter, CIBarcodeGenerator, @unchecked Sendable {
    final var barcodeDescriptor: CIBarcodeDescriptor { get { self["inputBarcodeDescriptor"] as? CIBarcodeDescriptor ?? CIBarcodeDescriptor.nothing } set { self["inputBarcodeDescriptor"] = newValue } }
}
final class OwnModel: CIFilter, CICoreMLModel, @unchecked Sendable {
    final var inputImage: CIImage? { get { self["inputImage"] as? CIImage } set { self["inputImage"] = newValue } }
    final var model: Any? { get { self["inputModel"] } set { self["inputModel"] = newValue } }
    final var headIndex: Float { get { Float(number("inputHeadIndex")) } set { self["inputHeadIndex"] = NSNumber(value: newValue) } }
    final var softmaxNormalization: Bool { get { number("inputSoftmaxNormalization") != 0 } set { self["inputSoftmaxNormalization"] = NSNumber(value: newValue) } }
}
final class OwnToneMap: CIFilter, CISystemToneMap, @unchecked Sendable {
    final var inputImage: CIImage? { get { self["inputImage"] as? CIImage } set { self["inputImage"] = newValue } }
    final var displayHeadroom: Float { get { Float(number("inputDisplayHeadroom")) } set { self["inputDisplayHeadroom"] = NSNumber(value: newValue) } }
    final var preferredDynamicRange: CIDynamicRangeOption? { get { (self["inputPreferredDynamicRange"] as? String).map { CIDynamicRangeOption(rawValue: $0) } } set { self["inputPreferredDynamicRange"] = newValue?.rawValue } }
}
final class OwnQRCodeGenerator: CIFilter, CIQRCodeGenerator, @unchecked Sendable {
    final var message: Data { get { self["inputMessage"] as? Data ?? Data() } set { self["inputMessage"] = newValue } }
    final var correctionLevel: String { get { self["inputCorrectionLevel"] as? String ?? "" } set { self["inputCorrectionLevel"] = newValue } }
}
final class OwnRoundedQRCodeGenerator: CIFilter, CIRoundedQRCodeGenerator, @unchecked Sendable {
    final var message: Data { get { self["inputMessage"] as? Data ?? Data() } set { self["inputMessage"] = newValue } }
    final var correctionLevel: String { get { self["inputCorrectionLevel"] as? String ?? "" } set { self["inputCorrectionLevel"] = newValue } }
    final var scale: Float { get { Float(number("inputScale")) } set { self["inputScale"] = NSNumber(value: newValue) } }
    final var roundedMarkers: Float { get { Float(number("inputRoundedMarkers")) } set { self["inputRoundedMarkers"] = NSNumber(value: newValue) } }
    final var roundedData: Bool { get { number("inputRoundedData") != 0 } set { self["inputRoundedData"] = NSNumber(value: newValue) } }
    final var centerSpaceSize: Float { get { Float(number("inputCenterSpaceSize")) } set { self["inputCenterSpaceSize"] = NSNumber(value: newValue) } }
    final var color0: CIColor { get { color("inputColor0") } set { self["inputColor0"] = newValue } }
    final var color1: CIColor { get { color("inputColor1") } set { self["inputColor1"] = newValue } }
}
final class OwnTriangleKaleidoscope: CIFilter, CITriangleKaleidoscope, @unchecked Sendable {
    final var inputImage: CIImage? { get { self["inputImage"] as? CIImage } set { self["inputImage"] = newValue } }
    final var point: CGPoint { get { vector("inputPoint").cgPointValue } set { self["inputPoint"] = CIVector(cgPoint: newValue) } }
    final var size: Float { get { Float(number("inputSize")) } set { self["inputSize"] = NSNumber(value: newValue) } }
    final var rotation: Float { get { Float(number("inputRotation")) } set { self["inputRotation"] = NSNumber(value: newValue) } }
    final var decay: Float { get { Float(number("inputDecay")) } set { self["inputDecay"] = NSNumber(value: newValue) } }
}

extension CIFilter {
    public class func accordionFoldTransition() -> any CIFilter & CIAccordionFoldTransition { Every(built: "AccordionFoldTransition") }
    public class func additionCompositing() -> any CIFilter & CICompositeOperation { Every(built: "AdditionCompositing") }
    public class func affineClamp() -> any CIFilter & CIAffineClamp { Every(built: "AffineClamp") }
    public class func affineTile() -> any CIFilter & CIAffineTile { Every(built: "AffineTile") }
    public class func areaAlphaWeightedHistogram() -> any CIFilter & CIAreaAlphaWeightedHistogram { Every(built: "AreaAlphaWeightedHistogram") }
    public class func areaAverage() -> any CIFilter & CIAreaAverage { Every(built: "AreaAverage") }
    public class func areaAverageMaximumRed() -> any CIFilter & CIAreaAverageMaximumRed { Every(built: "AreaAverageMaximumRed") }
    public class func areaBoundsRed() -> any CIFilter & CIAreaBoundsRed { Every(built: "AreaBoundsRed") }
    public class func areaHistogram() -> any CIFilter & CIAreaHistogram { Every(built: "AreaHistogram") }
    public class func areaLogarithmicHistogram() -> any CIFilter & CIAreaLogarithmicHistogram { Every(built: "AreaLogarithmicHistogram") }
    public class func areaMaximum() -> any CIFilter & CIAreaMaximum { Every(built: "AreaMaximum") }
    public class func areaMaximumAlpha() -> any CIFilter & CIAreaMaximumAlpha { Every(built: "AreaMaximumAlpha") }
    public class func areaMinMax() -> any CIFilter & CIAreaMinMax { Every(built: "AreaMinMax") }
    public class func areaMinMaxRed() -> any CIFilter & CIAreaMinMaxRed { Every(built: "AreaMinMaxRed") }
    public class func areaMinimum() -> any CIFilter & CIAreaMinimum { Every(built: "AreaMinimum") }
    public class func areaMinimumAlpha() -> any CIFilter & CIAreaMinimumAlpha { Every(built: "AreaMinimumAlpha") }
    public class func aztecCodeGenerator() -> any CIFilter & CIAztecCodeGenerator { Every(built: "AztecCodeGenerator") }
    public class func barsSwipeTransition() -> any CIFilter & CIBarsSwipeTransition { Every(built: "BarsSwipeTransition") }
    public class func bicubicScaleTransform() -> any CIFilter & CIBicubicScaleTransform { Every(built: "BicubicScaleTransform") }
    public class func blendWithAlphaMask() -> any CIFilter & CIBlendWithAlphaMask { Every(built: "BlendWithAlphaMask") }
    public class func blendWithBlueMask() -> any CIFilter & CIBlendWithBlueMask { Every(built: "BlendWithBlueMask") }
    public class func blendWithMask() -> any CIFilter & CIBlendWithMask { Every(built: "BlendWithMask") }
    public class func blendWithRedMask() -> any CIFilter & CIBlendWithRedMask { Every(built: "BlendWithRedMask") }
    public class func bloom() -> any CIFilter & CIBloom { Every(built: "Bloom") }
    public class func blurredRectangleGenerator() -> any CIFilter & CIBlurredRectangleGenerator { Every(built: "BlurredRectangleGenerator") }
    public class func blurredRoundedRectangleGenerator() -> any CIFilter & CIBlurredRoundedRectangleGenerator { Every(built: "BlurredRoundedRectangleGenerator") }
    public class func bokehBlur() -> any CIFilter & CIBokehBlur { Every(built: "BokehBlur") }
    public class func boxBlur() -> any CIFilter & CIBoxBlur { Every(built: "BoxBlur") }
    public class func bumpDistortion() -> any CIFilter & CIBumpDistortion { Every(built: "BumpDistortion") }
    public class func bumpDistortionLinear() -> any CIFilter & CIBumpDistortionLinear { Every(built: "BumpDistortionLinear") }
    public class func cmykHalftone() -> any CIFilter & CICMYKHalftone { Every(built: "CMYKHalftone") }
    public class func cannyEdgeDetector() -> any CIFilter & CICannyEdgeDetector { Every(built: "CannyEdgeDetector") }
    public class func checkerboardGenerator() -> any CIFilter & CICheckerboardGenerator { Every(built: "CheckerboardGenerator") }
    public class func circleSplashDistortion() -> any CIFilter & CICircleSplashDistortion { Every(built: "CircleSplashDistortion") }
    public class func circularScreen() -> any CIFilter & CICircularScreen { Every(built: "CircularScreen") }
    public class func circularWrap() -> any CIFilter & CICircularWrap { Every(built: "CircularWrap") }
    public class func clamp() -> any CIFilter & CIClamp { Every(built: "Clamp") }
    public class func codabarBarcodeGenerator() -> any CIFilter & CICodabarBarcodeGenerator { Every(built: "CodabarBarcodeGenerator") }
    public class func code128BarcodeGenerator() -> any CIFilter & CICode128BarcodeGenerator { Every(built: "Code128BarcodeGenerator") }
    public class func code39BarcodeGenerator() -> any CIFilter & CICode39BarcodeGenerator { Every(built: "Code39BarcodeGenerator") }
    public class func colorAbsoluteDifference() -> any CIFilter & CIColorAbsoluteDifference { Every(built: "ColorAbsoluteDifference") }
    public class func colorBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "ColorBlendMode") }
    public class func colorBurnBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "ColorBurnBlendMode") }
    public class func colorClamp() -> any CIFilter & CIColorClamp { Every(built: "ColorClamp") }
    public class func colorControls() -> any CIFilter & CIColorControls { Every(built: "ColorControls") }
    public class func colorCrossPolynomial() -> any CIFilter & CIColorCrossPolynomial { Every(built: "ColorCrossPolynomial") }
    public class func colorCube() -> any CIFilter & CIColorCube { Every(built: "ColorCube") }
    public class func colorCubeWithColorSpace() -> any CIFilter & CIColorCubeWithColorSpace { Every(built: "ColorCubeWithColorSpace") }
    public class func colorCubesMixedWithMask() -> any CIFilter & CIColorCubesMixedWithMask { Every(built: "ColorCubesMixedWithMask") }
    public class func colorCurves() -> any CIFilter & CIColorCurves { Every(built: "ColorCurves") }
    public class func colorDodgeBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "ColorDodgeBlendMode") }
    public class func colorInvert() -> any CIFilter & CIColorInvert { Every(built: "ColorInvert") }
    public class func colorMap() -> any CIFilter & CIColorMap { Every(built: "ColorMap") }
    public class func colorMatrix() -> any CIFilter & CIColorMatrix { Every(built: "ColorMatrix") }
    public class func colorMonochrome() -> any CIFilter & CIColorMonochrome { Every(built: "ColorMonochrome") }
    public class func colorPolynomial() -> any CIFilter & CIColorPolynomial { Every(built: "ColorPolynomial") }
    public class func colorPosterize() -> any CIFilter & CIColorPosterize { Every(built: "ColorPosterize") }
    public class func colorThreshold() -> any CIFilter & CIColorThreshold { Every(built: "ColorThreshold") }
    public class func colorThresholdOtsu() -> any CIFilter & CIColorThresholdOtsu { Every(built: "ColorThresholdOtsu") }
    public class func columnAverage() -> any CIFilter & CIColumnAverage { Every(built: "ColumnAverage") }
    public class func comicEffect() -> any CIFilter & CIComicEffect { Every(built: "ComicEffect") }
    public class func attributedTextImageGenerator() -> any CIFilter & CIAttributedTextImageGenerator { OwnText(built: "AttributedTextImageGenerator") }
    public class func barcodeGenerator() -> any CIFilter & CIBarcodeGenerator { OwnCode(built: "BarcodeGenerator") }
    public class func meshGenerator() -> any CIFilter & CIMeshGenerator { OwnMesh(built: "MeshGenerator") }
    public class func coreMLModel() -> any CIFilter & CICoreMLModel { OwnModel(built: "CoreMLModelFilter") }
    public class func systemToneMap() -> any CIFilter & CISystemToneMap { OwnToneMap(built: "SystemToneMap") }
    public class func convertLabToRGB() -> any CIFilter & CIConvertLabToRGB { Every(built: "ConvertLabToRGB") }
    public class func convertRGBtoLab() -> any CIFilter & CIConvertRGBtoLab { Every(built: "ConvertRGBtoLab") }
    public class func convolution3X3() -> any CIFilter & CIConvolution3X3 { Every(built: "Convolution3X3") }
    public class func convolution5X5() -> any CIFilter & CIConvolution5X5 { Every(built: "Convolution5X5") }
    public class func convolution7X7() -> any CIFilter & CIConvolution7X7 { Every(built: "Convolution7X7") }
    public class func convolution9Horizontal() -> any CIFilter & CIConvolution9Horizontal { Every(built: "Convolution9Horizontal") }
    public class func convolution9Vertical() -> any CIFilter & CIConvolution9Vertical { Every(built: "Convolution9Vertical") }
    public class func convolutionRGB3X3() -> any CIFilter & CIConvolutionRGB3X3 { Every(built: "ConvolutionRGB3X3") }
    public class func convolutionRGB5X5() -> any CIFilter & CIConvolutionRGB5X5 { Every(built: "ConvolutionRGB5X5") }
    public class func convolutionRGB7X7() -> any CIFilter & CIConvolutionRGB7X7 { Every(built: "ConvolutionRGB7X7") }
    public class func convolutionRGB9Horizontal() -> any CIFilter & CIConvolutionRGB9Horizontal { Every(built: "ConvolutionRGB9Horizontal") }
    public class func convolutionRGB9Vertical() -> any CIFilter & CIConvolutionRGB9Vertical { Every(built: "ConvolutionRGB9Vertical") }
    public class func copyMachineTransition() -> any CIFilter & CICopyMachineTransition { Every(built: "CopyMachineTransition") }
    public class func crystallize() -> any CIFilter & CICrystallize { Every(built: "Crystallize") }
    public class func darkenBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "DarkenBlendMode") }
    public class func depthOfField() -> any CIFilter & CIDepthOfField { Every(built: "DepthOfField") }
    public class func depthToDisparity() -> any CIFilter & CIDepthToDisparity { Every(built: "DepthToDisparity") }
    public class func differenceBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "DifferenceBlendMode") }
    public class func discBlur() -> any CIFilter & CIDiscBlur { Every(built: "DiscBlur") }
    public class func disintegrateWithMaskTransition() -> any CIFilter & CIDisintegrateWithMaskTransition { Every(built: "DisintegrateWithMaskTransition") }
    public class func disparityToDepth() -> any CIFilter & CIDisparityToDepth { Every(built: "DisparityToDepth") }
    public class func displacementDistortion() -> any CIFilter & CIDisplacementDistortion { Every(built: "DisplacementDistortion") }
    public class func dissolveTransition() -> any CIFilter & CIDissolveTransition { Every(built: "DissolveTransition") }
    public class func distanceGradientFromRedMask() -> any CIFilter & CIDistanceGradientFromRedMask { Every(built: "DistanceGradientFromRedMask") }
    public class func dither() -> any CIFilter & CIDither { Every(built: "Dither") }
    public class func divideBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "DivideBlendMode") }
    public class func documentEnhancer() -> any CIFilter & CIDocumentEnhancer { Every(built: "DocumentEnhancer") }
    public class func dotScreen() -> any CIFilter & CIDotScreen { Every(built: "DotScreen") }
    public class func droste() -> any CIFilter & CIDroste { Every(built: "Droste") }
    public class func ean13BarcodeGenerator() -> any CIFilter & CIEAN13BarcodeGenerator { Every(built: "EAN13BarcodeGenerator") }
    public class func edgePreserveUpsample() -> any CIFilter & CIEdgePreserveUpsampleFilter { Every(built: "EdgePreserveUpsampleFilter") }
    public class func edgeWork() -> any CIFilter & CIEdgeWork { Every(built: "EdgeWork") }
    public class func edges() -> any CIFilter & CIEdges { Every(built: "Edges") }
    public class func eightfoldReflectedTile() -> any CIFilter & CIEightfoldReflectedTile { Every(built: "EightfoldReflectedTile") }
    public class func exclusionBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "ExclusionBlendMode") }
    public class func exposureAdjust() -> any CIFilter & CIExposureAdjust { Every(built: "ExposureAdjust") }
    public class func falseColor() -> any CIFilter & CIFalseColor { Every(built: "FalseColor") }
    public class func flashTransition() -> any CIFilter & CIFlashTransition { Every(built: "FlashTransition") }
    public class func fourfoldReflectedTile() -> any CIFilter & CIFourfoldReflectedTile { Every(built: "FourfoldReflectedTile") }
    public class func fourfoldRotatedTile() -> any CIFilter & CIFourfoldRotatedTile { Every(built: "FourfoldRotatedTile") }
    public class func fourfoldTranslatedTile() -> any CIFilter & CIFourfoldTranslatedTile { Every(built: "FourfoldTranslatedTile") }
    public class func gaborGradients() -> any CIFilter & CIGaborGradients { Every(built: "GaborGradients") }
    public class func gammaAdjust() -> any CIFilter & CIGammaAdjust { Every(built: "GammaAdjust") }
    public class func gaussianBlur() -> any CIFilter & CIGaussianBlur { Every(built: "GaussianBlur") }
    public class func gaussianGradient() -> any CIFilter & CIGaussianGradient { Every(built: "GaussianGradient") }
    public class func glassDistortion() -> any CIFilter & CIGlassDistortion { Every(built: "GlassDistortion") }
    public class func glassLozenge() -> any CIFilter & CIGlassLozenge { Every(built: "GlassLozenge") }
    public class func glideReflectedTile() -> any CIFilter & CIGlideReflectedTile { Every(built: "GlideReflectedTile") }
    public class func gloom() -> any CIFilter & CIGloom { Every(built: "Gloom") }
    public class func guided() -> any CIFilter & CIGuidedFilter { Every(built: "GuidedFilter") }
    public class func hardLightBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "HardLightBlendMode") }
    public class func hatchedScreen() -> any CIFilter & CIHatchedScreen { Every(built: "HatchedScreen") }
    public class func heightFieldFromMask() -> any CIFilter & CIHeightFieldFromMask { Every(built: "HeightFieldFromMask") }
    public class func hexagonalPixellate() -> any CIFilter & CIHexagonalPixellate { Every(built: "HexagonalPixellate") }
    public class func highlightShadowAdjust() -> any CIFilter & CIHighlightShadowAdjust { Every(built: "HighlightShadowAdjust") }
    public class func histogramDisplay() -> any CIFilter & CIHistogramDisplayFilter { Every(built: "HistogramDisplayFilter") }
    public class func holeDistortion() -> any CIFilter & CIHoleDistortion { Every(built: "HoleDistortion") }
    public class func hueAdjust() -> any CIFilter & CIHueAdjust { Every(built: "HueAdjust") }
    public class func hueBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "HueBlendMode") }
    public class func hueSaturationValueGradient() -> any CIFilter & CIHueSaturationValueGradient { Every(built: "HueSaturationValueGradient") }
    public class func interleaved2of5BarcodeGenerator() -> any CIFilter & CIInterleaved2of5BarcodeGenerator { Every(built: "Interleaved2of5BarcodeGenerator") }
    public class func kMeans() -> any CIFilter & CIKMeans { Every(built: "KMeans") }
    public class func kaleidoscope() -> any CIFilter & CIKaleidoscope { Every(built: "Kaleidoscope") }
    public class func keystoneCorrectionCombined() -> any CIFilter & CIKeystoneCorrectionCombined { Every(built: "KeystoneCorrectionCombined") }
    public class func keystoneCorrectionHorizontal() -> any CIFilter & CIKeystoneCorrectionHorizontal { Every(built: "KeystoneCorrectionHorizontal") }
    public class func keystoneCorrectionVertical() -> any CIFilter & CIKeystoneCorrectionVertical { Every(built: "KeystoneCorrectionVertical") }
    public class func labDeltaE() -> any CIFilter & CILabDeltaE { Every(built: "LabDeltaE") }
    public class func lanczosScaleTransform() -> any CIFilter & CILanczosScaleTransform { Every(built: "LanczosScaleTransform") }
    public class func lenticularHaloGenerator() -> any CIFilter & CILenticularHaloGenerator { Every(built: "LenticularHaloGenerator") }
    public class func lightTunnel() -> any CIFilter & CILightTunnel { Every(built: "LightTunnel") }
    public class func lightenBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "LightenBlendMode") }
    public class func lineOverlay() -> any CIFilter & CILineOverlay { Every(built: "LineOverlay") }
    public class func lineScreen() -> any CIFilter & CILineScreen { Every(built: "LineScreen") }
    public class func linearBurnBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "LinearBurnBlendMode") }
    public class func linearDodgeBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "LinearDodgeBlendMode") }
    public class func linearGradient() -> any CIFilter & CILinearGradient { Every(built: "LinearGradient") }
    public class func linearLightBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "LinearLightBlendMode") }
    public class func linearToSRGBToneCurve() -> any CIFilter & CILinearToSRGBToneCurve { Every(built: "LinearToSRGBToneCurve") }
    public class func luminosityBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "LuminosityBlendMode") }
    public class func maskToAlpha() -> any CIFilter & CIMaskToAlpha { Every(built: "MaskToAlpha") }
    public class func maskedVariableBlur() -> any CIFilter & CIMaskedVariableBlur { Every(built: "MaskedVariableBlur") }
    public class func maximumComponent() -> any CIFilter & CIMaximumComponent { Every(built: "MaximumComponent") }
    public class func maximumCompositing() -> any CIFilter & CICompositeOperation { Every(built: "MaximumCompositing") }
    public class func maximumScaleTransform() -> any CIFilter & CIMaximumScaleTransform { Every(built: "MaximumScaleTransform") }
    public class func median() -> any CIFilter & CIMedian { Every(built: "MedianFilter") }
    public class func minimumComponent() -> any CIFilter & CIMinimumComponent { Every(built: "MinimumComponent") }
    public class func minimumCompositing() -> any CIFilter & CICompositeOperation { Every(built: "MinimumCompositing") }
    public class func mix() -> any CIFilter & CIMix { Every(built: "Mix") }
    public class func modTransition() -> any CIFilter & CIModTransition { Every(built: "ModTransition") }
    public class func morphologyGradient() -> any CIFilter & CIMorphologyGradient { Every(built: "MorphologyGradient") }
    public class func morphologyMaximum() -> any CIFilter & CIMorphologyMaximum { Every(built: "MorphologyMaximum") }
    public class func morphologyMinimum() -> any CIFilter & CIMorphologyMinimum { Every(built: "MorphologyMinimum") }
    public class func morphologyRectangleMaximum() -> any CIFilter & CIMorphologyRectangleMaximum { Every(built: "MorphologyRectangleMaximum") }
    public class func morphologyRectangleMinimum() -> any CIFilter & CIMorphologyRectangleMinimum { Every(built: "MorphologyRectangleMinimum") }
    public class func motionBlur() -> any CIFilter & CIMotionBlur { Every(built: "MotionBlur") }
    public class func multiplyBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "MultiplyBlendMode") }
    public class func multiplyCompositing() -> any CIFilter & CICompositeOperation { Every(built: "MultiplyCompositing") }
    public class func ninePartStretched() -> any CIFilter & CINinePartStretched { Every(built: "NinePartStretched") }
    public class func ninePartTiled() -> any CIFilter & CINinePartTiled { Every(built: "NinePartTiled") }
    public class func noiseReduction() -> any CIFilter & CINoiseReduction { Every(built: "NoiseReduction") }
    public class func opTile() -> any CIFilter & CIOpTile { Every(built: "OpTile") }
    public class func overlayBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "OverlayBlendMode") }
    public class func pdf417BarcodeGenerator() -> any CIFilter & CIPDF417BarcodeGenerator { Every(built: "PDF417BarcodeGenerator") }
    public class func pageCurlTransition() -> any CIFilter & CIPageCurlTransition { Every(built: "PageCurlTransition") }
    public class func pageCurlWithShadowTransition() -> any CIFilter & CIPageCurlWithShadowTransition { Every(built: "PageCurlWithShadowTransition") }
    public class func paletteCentroid() -> any CIFilter & CIPaletteCentroid { Every(built: "PaletteCentroid") }
    public class func palettize() -> any CIFilter & CIPalettize { Every(built: "Palettize") }
    public class func parallelogramTile() -> any CIFilter & CIParallelogramTile { Every(built: "ParallelogramTile") }
    public class func personSegmentation() -> any CIFilter & CIPersonSegmentation { Every(built: "PersonSegmentation") }
    public class func perspectiveCorrection() -> any CIFilter & CIPerspectiveCorrection { Every(built: "PerspectiveCorrection") }
    public class func perspectiveRotate() -> any CIFilter & CIPerspectiveRotate { Every(built: "PerspectiveRotate") }
    public class func perspectiveTile() -> any CIFilter & CIPerspectiveTile { Every(built: "PerspectiveTile") }
    public class func perspectiveTransform() -> any CIFilter & CIPerspectiveTransform { Every(built: "PerspectiveTransform") }
    public class func perspectiveTransformWithExtent() -> any CIFilter & CIPerspectiveTransformWithExtent { Every(built: "PerspectiveTransformWithExtent") }
    public class func photoEffectChrome() -> any CIFilter & CIPhotoEffect { Every(built: "PhotoEffectChrome") }
    public class func photoEffectFade() -> any CIFilter & CIPhotoEffect { Every(built: "PhotoEffectFade") }
    public class func photoEffectInstant() -> any CIFilter & CIPhotoEffect { Every(built: "PhotoEffectInstant") }
    public class func photoEffectMono() -> any CIFilter & CIPhotoEffect { Every(built: "PhotoEffectMono") }
    public class func photoEffectNoir() -> any CIFilter & CIPhotoEffect { Every(built: "PhotoEffectNoir") }
    public class func photoEffectProcess() -> any CIFilter & CIPhotoEffect { Every(built: "PhotoEffectProcess") }
    public class func photoEffectTonal() -> any CIFilter & CIPhotoEffect { Every(built: "PhotoEffectTonal") }
    public class func photoEffectTransfer() -> any CIFilter & CIPhotoEffect { Every(built: "PhotoEffectTransfer") }
    public class func pinLightBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "PinLightBlendMode") }
    public class func pinchDistortion() -> any CIFilter & CIPinchDistortion { Every(built: "PinchDistortion") }
    public class func pixellate() -> any CIFilter & CIPixellate { Every(built: "Pixellate") }
    public class func pointillize() -> any CIFilter & CIPointillize { Every(built: "Pointillize") }
    public class func qrCodeGenerator() -> any CIFilter & CIQRCodeGenerator { OwnQRCodeGenerator(built: "QRCodeGenerator") }
    public class func radialGradient() -> any CIFilter & CIRadialGradient { Every(built: "RadialGradient") }
    public class func randomGenerator() -> any CIFilter & CIRandomGenerator { Every(built: "RandomGenerator") }
    public class func rippleTransition() -> any CIFilter & CIRippleTransition { Every(built: "RippleTransition") }
    public class func roundedQRCodeGenerator() -> any CIFilter & CIRoundedQRCodeGenerator { OwnRoundedQRCodeGenerator(built: "RoundedQRCodeGenerator") }
    public class func roundedRectangleGenerator() -> any CIFilter & CIRoundedRectangleGenerator { Every(built: "RoundedRectangleGenerator") }
    public class func roundedRectangleStrokeGenerator() -> any CIFilter & CIRoundedRectangleStrokeGenerator { Every(built: "RoundedRectangleStrokeGenerator") }
    public class func rowAverage() -> any CIFilter & CIRowAverage { Every(built: "RowAverage") }
    public class func sRGBToneCurveToLinear() -> any CIFilter & CISRGBToneCurveToLinear { Every(built: "SRGBToneCurveToLinear") }
    public class func saliencyMap() -> any CIFilter & CISaliencyMapFilter { Every(built: "SaliencyMapFilter") }
    public class func saturationBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "SaturationBlendMode") }
    public class func screenBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "ScreenBlendMode") }
    public class func seimensStarGenerator() -> any CIFilter & CISeimensStarGenerator { Every(built: "SeimensStarGenerator") }
    public class func sepiaTone() -> any CIFilter & CISepiaTone { Every(built: "SepiaTone") }
    public class func shadedMaterial() -> any CIFilter & CIShadedMaterial { Every(built: "ShadedMaterial") }
    public class func sharpenLuminance() -> any CIFilter & CISharpenLuminance { Every(built: "SharpenLuminance") }
    public class func signedDistanceGradientFromRedMask() -> any CIFilter & CISignedDistanceGradientFromRedMask { Every(built: "SignedDistanceGradientFromRedMask") }
    public class func sixfoldReflectedTile() -> any CIFilter & CISixfoldReflectedTile { Every(built: "SixfoldReflectedTile") }
    public class func sixfoldRotatedTile() -> any CIFilter & CISixfoldRotatedTile { Every(built: "SixfoldRotatedTile") }
    public class func smoothLinearGradient() -> any CIFilter & CISmoothLinearGradient { Every(built: "SmoothLinearGradient") }
    public class func sobelGradients() -> any CIFilter & CISobelGradients { Every(built: "SobelGradients") }
    public class func softLightBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "SoftLightBlendMode") }
    public class func sourceAtopCompositing() -> any CIFilter & CICompositeOperation { Every(built: "SourceAtopCompositing") }
    public class func sourceInCompositing() -> any CIFilter & CICompositeOperation { Every(built: "SourceInCompositing") }
    public class func sourceOutCompositing() -> any CIFilter & CICompositeOperation { Every(built: "SourceOutCompositing") }
    public class func sourceOverCompositing() -> any CIFilter & CICompositeOperation { Every(built: "SourceOverCompositing") }
    public class func spotColor() -> any CIFilter & CISpotColor { Every(built: "SpotColor") }
    public class func spotLight() -> any CIFilter & CISpotLight { Every(built: "SpotLight") }
    public class func starShineGenerator() -> any CIFilter & CIStarShineGenerator { Every(built: "StarShineGenerator") }
    public class func straighten() -> any CIFilter & CIStraighten { Every(built: "StraightenFilter") }
    public class func stretchCrop() -> any CIFilter & CIStretchCrop { Every(built: "StretchCrop") }
    public class func stripesGenerator() -> any CIFilter & CIStripesGenerator { Every(built: "StripesGenerator") }
    public class func subtractBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "SubtractBlendMode") }
    public class func sunbeamsGenerator() -> any CIFilter & CISunbeamsGenerator { Every(built: "SunbeamsGenerator") }
    public class func swipeTransition() -> any CIFilter & CISwipeTransition { Every(built: "SwipeTransition") }
    public class func temperatureAndTint() -> any CIFilter & CITemperatureAndTint { Every(built: "TemperatureAndTint") }
    public class func textImageGenerator() -> any CIFilter & CITextImageGenerator { Every(built: "TextImageGenerator") }
    public class func thermal() -> any CIFilter & CIThermal { Every(built: "Thermal") }
    public class func toneCurve() -> any CIFilter & CIToneCurve { Every(built: "ToneCurve") }
    public class func toneMapHeadroom() -> any CIFilter & CIToneMapHeadroom { Every(built: "ToneMapHeadroom") }
    public class func torusLensDistortion() -> any CIFilter & CITorusLensDistortion { Every(built: "TorusLensDistortion") }
    public class func triangleKaleidoscope() -> any CIFilter & CITriangleKaleidoscope { OwnTriangleKaleidoscope(built: "TriangleKaleidoscope") }
    public class func triangleTile() -> any CIFilter & CITriangleTile { Every(built: "TriangleTile") }
    public class func twelvefoldReflectedTile() -> any CIFilter & CITwelvefoldReflectedTile { Every(built: "TwelvefoldReflectedTile") }
    public class func twirlDistortion() -> any CIFilter & CITwirlDistortion { Every(built: "TwirlDistortion") }
    public class func unsharpMask() -> any CIFilter & CIUnsharpMask { Every(built: "UnsharpMask") }
    public class func vibrance() -> any CIFilter & CIVibrance { Every(built: "Vibrance") }
    public class func vignette() -> any CIFilter & CIVignette { Every(built: "Vignette") }
    public class func vignetteEffect() -> any CIFilter & CIVignetteEffect { Every(built: "VignetteEffect") }
    public class func vividLightBlendMode() -> any CIFilter & CICompositeOperation { Every(built: "VividLightBlendMode") }
    public class func vortexDistortion() -> any CIFilter & CIVortexDistortion { Every(built: "VortexDistortion") }
    public class func whitePointAdjust() -> any CIFilter & CIWhitePointAdjust { Every(built: "WhitePointAdjust") }
    public class func xRay() -> any CIFilter & CIXRay { Every(built: "XRay") }
    public class func zoomBlur() -> any CIFilter & CIZoomBlur { Every(built: "ZoomBlur") }
}
