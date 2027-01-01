// What the filters of Core Image are called, which kinds they are of, and what each takes: the name, its kind, what it is when nobody says, the least and the most, those of a slider, and what changes nothing.

let filterKinds = ["StillImage", "BuiltIn", "Video", "HighDynamicRange", "Interlaced", "NonSquarePixels", "Stylize", "ColorEffect", "CompositeOperation", "Generator", "ColorAdjustment", "DistortionEffect", "TileEffect", "Reduction", "GeometryAdjustment", "Blur", "Transition", "XMPSerializable", "Gradient", "HalftoneEffect", "Sharpen"]
/// By name without the `CI` before it.
let filterTable: [Substring: Substring] = {
    var all: [Substring: Substring] = [:]
    for l in filterLines.split(separator: "\n") { if let i = l.firstIndex(of: "|") { all[l[..<i]] = l[l.index(after: i)...] } }
    return all
}()
private let filterLines = """
AccordionFoldTransition|Accordion Fold Transition|qcabd|Image:M;TargetImage:M;BottomHeight:D0,0;NumberOfFolds:S3,1,50,1,10;FoldShadowAmount:S0.1,0,1,0,1;Time:T0,0,1,0,1,0
AdditionCompositing|Addition|icaefdb|Image:M;BackgroundImage:M
AffineClamp|Affine Clamp|mcabd|Image:M;Transform:J
AffineTile|Affine Tile|mcabd|Image:M;Transform:J
AffineTransform|Affine Transform|ocabd|Image:M;Transform:J
AreaAlphaWeightedHistogram|Area Alpha Weighted Histogram|ncab|Image:M;Extent:R0 0 0 0;Scale:S1,0,,0,1;Count:S64,1,2048,10,1000
AreaAverage|Area Average|ncadb|Image:M;Extent:R0 0 0 0
AreaAverageMaximumRed|Area Average and Maximum Red|ncadb|Image:M;Extent:R0 0 0 0
AreaBoundsRed|Area Bounds Red|ncadb|Image:M;Extent:R0 0 0 0
AreaHistogram|Area Histogram|ncab|Image:M;Extent:R0 0 0 0;Scale:S1,0,,0,1;Count:S64,1,2048,10,1000
AreaLogarithmicHistogram|Area Logarithmic Histogram|ncadb|Image:M;Extent:R0 0 0 0;Scale:S1,0,,0,1;Count:S64,1,2048,10,1000;MinimumStop:S-10,,,-12,-4;MaximumStop:S4,,,0,8
AreaMaximum|Area Maximum|ncadb|Image:M;Extent:R0 0 0 0
AreaMaximumAlpha|Area Maximum Alpha|ncadb|Image:M;Extent:R0 0 0 0
AreaMinMax|Area Min and Max|ncadb|Image:M;Extent:R0 0 0 0
AreaMinMaxRed|Area Min and Max Red|ncadb|Image:M;Extent:R0 0 0 0
AreaMinimum|Area Minimum|ncadb|Image:M;Extent:R0 0 0 0
AreaMinimumAlpha|Area Minimum Alpha|ncadb|Image:M;Extent:R0 0 0 0
AttributedTextImageGenerator|Attributed Text Image Generator|jcab|Text:K;ScaleFactor:S1,0,,1,4;Padding:I0,0,200,0,50
AztecCodeGenerator|Aztec Code Generator|jab|Message:X;CorrectionLevel:I23,5,95,5,95;Layers:I,1,32,1,32;CompactStyle:B,0,1,0,1
BarcodeGenerator|Barcode Generator|jcab|BarcodeDescriptor:K
BarsSwipeTransition|Bars Swipe Transition|qcabd|Image:M;TargetImage:M;Angle:A3.141592653589793,,,0,6.283185307179586,0;Width:D30,2,,2,300;BarOffset:S10,1,,1,100;Time:T0,0,1,0,1,0
BicubicScaleTransform|Bicubic Scale Transform|ocafbd|Image:M;Scale:S1,0,,0.05,100,1;AspectRatio:S1,0,,0.5,2,1;B:S0,0,1,0,1;C:S0.75,0,1,0,1
BlendWithAlphaMask|Blend With Alpha Mask|gcadb|Image:M;BackgroundImage:M;MaskImage:M
BlendWithBlueMask|Blend With Blue Mask|gcadb|Image:M;BackgroundImage:M;MaskImage:M
BlendWithMask|Blend With Mask|gcadb|Image:M;BackgroundImage:M;MaskImage:M
BlendWithRedMask|Blend With Red Mask|gcadb|Image:M;BackgroundImage:M;MaskImage:M
Bloom|Bloom|gcadb|Image:M;Radius:D10,0,,0,100,0;Intensity:S0.5,0,,0,1,0
BlurredRectangleGenerator|Blurred Rectangle Generator|jadb|Extent:R0 0 100 100;Sigma:D10,0,,0,100;Color:C1 1 1 1
BlurredRoundedRectangleGenerator|Blurred Rounded Rectangle Generator|jadb|Extent:R0 0 100 100;Radius:D10,0,,0,100;Smoothness:D0,0,1,0,1;Sigma:D10,0,,0,100;Color:C1 1 1 1
BokehBlur|Bokeh Blur|pcabd|Image:M;Radius:D20,0,500,0,100;RingAmount:S0,0,1,0,1;RingSize:S0.1,0,0.2,0,0.2;Softness:S1,0,10,0.25,0.4
BoxBlur|Box Blur|pcabd|Image:M;Radius:D10,1,,1,100
BumpDistortion|Bump Distortion|lcabd|Image:M;Center:P150 150;Radius:D300,0,,0,600;Scale:S0.5,,,-1,1,0
BumpDistortionLinear|Bump Distortion Linear|lcabd|Image:M;Center:P150 150;Radius:D300,0,,0,600,0;Angle:A0,,,0,6.283185307179586,0;Scale:S0.5,-1,,0,1,1
CMYKHalftone|CMYK Halftone|tcab|Image:M;Center:P150 150;Width:D6,-2,,2,100,6;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Sharpness:D0.7,0,,0,1;GCR:S1,0,,0,1,1;UCR:S0.5,0,,0,1,0.5
CameraCalibrationLensCorrection|Lens Correction for AVC|lcabd|Image:M;AVCameraCalibrationData:K;UseInverseLookUpTable:B0
CannyEdgeDetector|Canny Edge Detector|gcadb|Image:M;GaussianSigma:S1.6,0,,0,5;Perceptual:B0,0,1;ThresholdHigh:S0.05,0,,0,0.4;ThresholdLow:S0.02,0,,0,0.2;HysteresisPasses:I1,0,20,0,5
CheckerboardGenerator|Checkerboard|jcadb|Center:P150 150;Color0:C1 1 1 1;Color1:C0 0 0 1;Width:D80,,,0,800;Sharpness:S1,0,1,0,1
CircleSplashDistortion|Circle Splash Distortion|lcabd|Image:M;Center:P150 150;Radius:D150,0,,0,1000
CircularScreen|Circular Screen|tcab|Image:M;Center:P150 150;Width:D6,1,,2,50;Sharpness:S0.7,0,1,0,1
CircularWrap|Circular Wrap Distortion|lcabd|Image:M;Center:P150 150;Radius:D150,0,,0,600;Angle:A0,,,-3.141592653589793,3.141592653589793,0
Clamp|Clamp|mcabd|Image:M;Extent:R0 0 0 0
CodabarBarcodeGenerator|Codabar Barcode Generator|jab|Message:X;QuietSpace:I10,0,100,0,20;BarcodeHeight:I32,1,500,1,50
Code128BarcodeGenerator|Code 128 Barcode Generator|jab|Message:X;QuietSpace:I10,0,100,0,20;BarcodeHeight:I32,1,500,1,50
Code39BarcodeGenerator|Code 39 Barcode Generator|jab|Message:X;QuietSpace:I10,0,100,0,20;BarcodeHeight:I32,1,500,1,50
ColorAbsoluteDifference|Color Absolute Difference|kcefadb|Image:M;Image2:M
ColorBlendMode|Color Blend Mode|icaefb|Image:M;BackgroundImage:M
ColorBurnBlendMode|Color Burn Blend Mode|icaefb|Image:M;BackgroundImage:M
ColorClamp|Color Clamp|kcefab|Image:M;MinComponents:V0 0 0 0;MaxComponents:V1 1 1 1
ColorControls|Color Controls|kcaefdb|Image:M;Saturation:S1,0,,0,2,1;Brightness:S0,-1,,-1,1,0;Contrast:S1,0,,0.25,4,1
ColorCrossPolynomial|Color Cross Polynomial|hcefadb|Image:M;RedCoefficients:V1 0 0 0 0 0 0 0 0 0;GreenCoefficients:V0 1 0 0 0 0 0 0 0 0;BlueCoefficients:V0 0 1 0 0 0 0 0 0 0
ColorCube|Color Cube|hcefadb|Image:M;CubeDimension:N2,2,128,,,2;CubeData:X;Extrapolate:B0,0,1
ColorCubeWithColorSpace|Color Cube with ColorSpace|hcefadb|Image:M;CubeDimension:N2,2,128,,,2;CubeData:X;Extrapolate:U;ColorSpace:K
ColorCubesMixedWithMask|Color Cubes Mixed With Mask|hcefadb|Image:M;MaskImage:M;CubeDimension:N2,2,128,,,2;Cube0Data:X;Cube1Data:X;ColorSpace:K;Extrapolate:B0,0,1
ColorCurves|Color Curves|hcefab|Image:M;CurvesData:X;CurvesDomain:V0 1;ColorSpace:K
ColorDodgeBlendMode|Color Dodge Blend Mode|icaefb|Image:M;BackgroundImage:M
ColorInvert|Color Invert|hcefadb|Image:M
ColorMap|Color Map|hcefab|Image:M;GradientImage:G
ColorMatrix|Color Matrix|kcaefdb|Image:M;RVector:V1 0 0 0;GVector:V0 1 0 0;BVector:V0 0 1 0;AVector:V0 0 0 1;BiasVector:V0 0 0 0
ColorMonochrome|Color Monochrome|hcefadb|Image:M;Color:Q0.6 0.45 0.3 1;Intensity:S1,0,,0,1,0
ColorPolynomial|Color Polynomial|kcefadb|Image:M;RedCoefficients:V0 1 0 0;GreenCoefficients:V0 1 0 0;BlueCoefficients:V0 1 0 0;AlphaCoefficients:V0 1 0 0
ColorPosterize|Color Posterize|hcefadb|Image:M;Levels:S6,1,,2,30,300
ColorThreshold|Color Threshold|kcefab|Image:M;Threshold:S0.5,,,0,1
ColorThresholdOtsu|Color Threshold Otsu|kcefab|Image:M
ColumnAverage|Column Average|ncadb|Image:M;Extent:R0 0 0 0
ComicEffect|Comic Effect|gcab|Image:M
ConstantColorGenerator|Constant Color|jcadb|Color:C1 0 0 1
ConvertLabToRGB|Convert Lab to RGB|hcefadb|Image:M;Normalize:B0,0,1
ConvertRGBtoLab|Convert RGB to Lab|hcefadb|Image:M;Normalize:B0,0,1
Convolution3X3|3 by 3 Convolution|gcadb|Image:M;Weights:V0 0 0 0 1 0 0 0 0;Bias:S0,,,,,0
Convolution5X5|5 by 5 Convolution|gcadb|Image:M;Weights:V0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0;Bias:S0,,,,,0
Convolution7X7|7 by 7 Convolution|gcadb|Image:M;Weights:V0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0;Bias:S0,,,,,0
Convolution9Horizontal|Horizontal 9 Convolution|gcadb|Image:M;Weights:V0 0 0 0 1 0 0 0 0;Bias:S0,,,,,0
Convolution9Vertical|Vertical 9 Convolution|gcadb|Image:M;Weights:V0 0 0 0 1 0 0 0 0;Bias:S0,,,,,0
ConvolutionRGB3X3|3 by 3 RGB Convolution|gcadb|Image:M;Weights:V0 0 0 0 1 0 0 0 0;Bias:S0,,,,,0
ConvolutionRGB5X5|5 by 5 RGB Convolution|gcadb|Image:M;Weights:V0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0;Bias:S0,,,,,0
ConvolutionRGB7X7|7 by 7 RGB Convolution|gcadb|Image:M;Weights:V0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0;Bias:S0,,,,,0
ConvolutionRGB9Horizontal|Horizontal 9 RGB Convolution|gcadb|Image:M;Weights:V0 0 0 0 1 0 0 0 0;Bias:S0,,,,,0
ConvolutionRGB9Vertical|Vertical 9 RGB Convolution|gcadb|Image:M;Weights:V0 0 0 0 1 0 0 0 0;Bias:S0,,,,,0
CopyMachineTransition|Copy Machine|qcabd|Image:M;TargetImage:M;Extent:R0 0 300 300;Color:Q0.6 1 0.8 1;Time:T0,0,1,0,1,0;Angle:A0,0,,0,6.283185307179586,0;Width:D200,0.1,,0.1,500,200;Opacity:S1.3,0,,0,3,1.3
CoreMLModelFilter|CoreML Model Filter|abg|Image:M;Model:K;HeadIndex:I0,0,10;SoftmaxNormalization:B0,0,1
Crop|Crop|ocabd|Image:M;Rectangle:R-8.98847e+307 -8.98847e+307 1.79769e+308 1.79769e+308
Crystallize|Crystallize|gcadb|Image:M;Radius:D20,1,,1,100,1;Center:P150 150
DarkenBlendMode|Darken Blend Mode|icaefb|Image:M;BackgroundImage:M
DepthBlurEffect|Depth Blur Effect|pcabd|Image:M;DisparityImage:M;MatteImage:M;HairImage:M;GlassesImage:M;GainMap:M;Aperture:S0,0,22,1,22;LeftEyePositions:P-1 -1;RightEyePositions:P-1 -1;ChinPositions:P-1 -1;NosePositions:P-1 -1;FocusRect:R;LumaNoiseScale:S0,0,0.1,0,0.1;ScaleFactor:S1,,,0,1;CalibrationData:K;AuxDataMetadata:K;Shape:W
DepthOfField|Depth of Field|gcab|Image:M;Point0:P0 300;Point1:P300 300;Saturation:S1.5,0,,0,10;UnsharpMaskRadius:S2.5,0,,0,10;UnsharpMaskIntensity:S0.5,0,,0,10;Radius:S6,0,,0,30
DepthToDisparity|Depth To Disparity|kcab|Image:M
DifferenceBlendMode|Difference Blend Mode|icaefb|Image:M;BackgroundImage:M
DiscBlur|Disc Blur|pcabd|Image:M;Radius:D8,0,,0,100
DisintegrateWithMaskTransition|Disintegrate With Mask|qcabd|Image:M;TargetImage:M;MaskImage:M;Time:T0,0,1,0,1,0;ShadowRadius:D8,0,,0,50;ShadowDensity:S0.65,0,1,0,1,0;ShadowOffset:O0 -10
DisparityToDepth|Disparity To Depth|kcab|Image:M
DisplacementDistortion|Displacement Distortion|lcabd|Image:M;DisplacementImage:M;Scale:D50,0,,0,200,0
DissolveTransition|Dissolve|qcaefbd|Image:M;TargetImage:M;Time:T0,0,1,0,1,0
DistanceGradientFromRedMask|Distance Gradient From Red Mask|scab|Image:M;MaximumDistance:D10,0,1000,1,100
Dither|Dither|hcadb|Image:M;Intensity:S0.1,0,5,0,1,0
DivideBlendMode|Divide Blend Mode|icaefb|Image:M;BackgroundImage:M
DocumentEnhancer|Document Enhancer|hfab|Image:M;Amount:S1,0,10,0,2
DotScreen|Dot Screen|tcab|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D6,1,,2,50;Sharpness:S0.7,0,1,0,1
Droste|Droste|lcabd|Image:M;InsetPoint0:P200 200;InsetPoint1:P400 400;Strands:S1,-10,10,-2,2;Periodicity:S1,1,,1,5;Rotation:A0,,,0,6.283185307179586;Zoom:S1,0.01,,0.01,5
EAN13BarcodeGenerator|EAN-13 Barcode Generator|jab|Message:X;QuietSpace:I10,0,100,0,20;BarcodeHeight:I32,1,500,1,50
EdgePreserveUpsampleFilter|Edge Preserve Upsample Filter|ocaefbd|Image:M;SmallImage:M;SpatialSigma:S3,0,5;LumaSigma:S0.15,0,1
EdgeWork|Edge Work|gcab|Image:M;Radius:D3,0,,0,20
Edges|Edges|gcadb|Image:M;Intensity:S1,0,,0,10,0
EightfoldReflectedTile|Eightfold Reflected Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200,100
ExclusionBlendMode|Exclusion Blend Mode|icaefb|Image:M;BackgroundImage:M
ExposureAdjust|Exposure Adjust|kcaefdbr|Image:M;EV:S0,,,-10,10,0
FalseColor|False Color|hcefadb|Image:M;Color0:C0.3 0 0 1;Color1:C1 0.9 0.8 1
FlashTransition|Flash|qcabd|Image:M;TargetImage:M;Center:P150 150;Extent:R0 0 300 300;Color:C1 0.8 0.6 1;Time:T0,0,1,0,1,0;MaxStriationRadius:S2.58,0,,0,10;StriationStrength:S0.5,0,,0,3;StriationContrast:S1.375,0,,0,5;FadeThreshold:S0.85,0,1,0,1
FourfoldReflectedTile|Fourfold Reflected Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200,100;AcuteAngle:A1.570796326794897,,,-3.141592653589793,3.141592653589793,1.570796326794897
FourfoldRotatedTile|Fourfold Rotated Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200,100
FourfoldTranslatedTile|Fourfold Translated Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200,100;AcuteAngle:A1.570796326794897,,,-3.141592653589793,3.141592653589793,1.570796326794897
GaborGradients|Gabor Gradients|gcadb|Image:M
GammaAdjust|Gamma Adjust|kcaefdb|Image:M;Power:S1,,,0.25,4,1
GaussianBlur|Gaussian Blur|pacbd|Image:M;Radius:S10,0,,0,100,0
GaussianGradient|Gaussian Gradient|scadb|Center:P150 150;Color0:C1 1 1 1;Color1:C0 0 0 0;Radius:D300,0,,0,800
GlassDistortion|Glass Distortion|lcabd|Image:M;Texture:M;Center:P150 150;Scale:D200,0,,0.01,500,0
GlassLozenge|Glass Lozenge|lcabd|Image:M;Point0:P150 150;Point1:P350 150;Radius:D100,0,,0,1000,100;Refraction:S1.7,0,,0,5,1
GlideReflectedTile|Glide Reflected Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200,100
Gloom|Gloom|gcadb|Image:M;Radius:D10,0,,0,100,0;Intensity:S0.5,0,,0,1,0
GuidedFilter|Guided Filter|ocabd|Image:M;GuideImage:M;Radius:S1,,,1,10;Epsilon:S0.0001,,,1e-09,0.1
HardLightBlendMode|Hard Light Blend Mode|icaefb|Image:M;BackgroundImage:M
HatchedScreen|Hatched Screen|tcab|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D6,1,,2,50;Sharpness:S0.7,0,1,0,1
HeightFieldFromMask|Height Field From Mask|gcab|Image:M;Radius:D10,0,,0,300,10
HexagonalPixellate|Hexagonal Pixelate|gcadb|Image:M;Center:P150 150;Scale:D8,1,,1,100,1
HighlightShadowAdjust|Highlight and Shadow Adjust|gcadb|Image:M;Radius:S0,0,,0,10,0;ShadowAmount:S0,-1,1,-1,1,0;HighlightAmount:S1,0,1,0.3,1,1
HistogramDisplayFilter|Histogram Display|ncab|Image:M;Height:S100,1,200,1,100;HighLimit:S1,0,1,0,1;LowLimit:S0,0,1,0,1
HoleDistortion|Hole Distortion|lcabd|Image:M;Center:P150 150;Radius:D150,0.01,,0.01,1000,0.1
HueAdjust|Hue Adjust|kcaefdb|Image:M;Angle:A0,,,-3.141592653589793,3.141592653589793,0
HueBlendMode|Hue Blend Mode|icaefb|Image:M;BackgroundImage:M
HueSaturationValueGradient|Hue/Saturation/Value Gradient|scab|Value:S1,0,,0,1;Radius:D300,0,,0,800;Softness:S1,0,,0,1;Dither:S1,0,,0,3;ColorSpace:K
Interleaved2of5BarcodeGenerator|Interleaved 2 of 5 Barcode Generator|jab|Message:X;QuietSpace:I10,0,100,0,20;BarcodeHeight:I32,1,500,1,50
KMeans|KMeans|ncadb|Image:M;Extent:R0 0 0 0;Means:M;Count:N8,0,128,,,0;Passes:N5,0,20,,,0;Perceptual:B0,0,1
Kaleidoscope|Kaleidoscope|mcabd|Image:M;Count:S6,1,,1,64;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0
KeystoneCorrectionCombined|Combined Keystone Correction|ocabd|Image:M;FocalLength:S28;TopLeft:P;TopRight:P;BottomRight:P;BottomLeft:P
KeystoneCorrectionHorizontal|Horizontal Keystone Correction|ocabd|Image:M;FocalLength:S28;TopLeft:P;TopRight:P;BottomRight:P;BottomLeft:P
KeystoneCorrectionVertical|Vertical Keystone Correction|ocabd|Image:M;FocalLength:S28;TopLeft:P;TopRight:P;BottomRight:P;BottomLeft:P
LabDeltaE|Lab ∆E|hcefab|Image:M;Image2:M
LanczosScaleTransform|Lanczos Scale Transform|ocabd|Image:M;Scale:S1,0,,0.05,1.5,1;AspectRatio:S1,0,,0.5,2,1
LenticularHaloGenerator|Lenticular Halo|jcadb|Center:P150 150;Color:C1 0.9 0.8 1;HaloRadius:D70,0,,0,1000;HaloWidth:D87,0,,0,300;HaloOverlap:S0.77,0,,0,1;StriationStrength:S0.5,0,,0,3;StriationContrast:S1,0,,0,5;Time:S0,0,1,0,1,0
LightTunnel|Light Tunnel Distortion|lcabd|Image:M;Center:P150 150;Rotation:A0,,,0,1.570796326794897,0;Radius:D100,,,1,500,0
LightenBlendMode|Lighten Blend Mode|icaefb|Image:M;BackgroundImage:M
LineOverlay|Line Overlay|bacg|Image:M;NRNoiseLevel:S0.07,0,,0,0.1,0;NRSharpness:S0.71,0,,0,2,0;EdgeIntensity:S1,0,,0,200,0;Threshold:S0.1,0,,0,1,0;Contrast:S50,0.25,,0.25,200,1
LineScreen|Line Screen|tcab|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D6,1,,2,50;Sharpness:S0.7,0,1,0,1
LinearBurnBlendMode|Linear Burn Blend Mode|icaefb|Image:M;BackgroundImage:M
LinearDodgeBlendMode|Linear Dodge Blend Mode|icaefb|Image:M;BackgroundImage:M
LinearGradient|Linear Gradient|scadb|Point0:P0 0;Point1:P200 200;Color0:C1 1 1 1;Color1:C0 0 0 1
LinearLightBlendMode|Linear Light Blend Mode|icaefb|Image:M;BackgroundImage:M
LinearToSRGBToneCurve|Linear to sRGB Tone Curve|kcaefdb|Image:M
LuminosityBlendMode|Luminosity Blend Mode|icaefb|Image:M;BackgroundImage:M
MaskToAlpha|Mask to Alpha|hcefab|Image:M
MaskedVariableBlur|Masked Variable Blur|pacbd|Image:M;Mask:M;Radius:S5,0,,0,10,0
MaximumComponent|Maximum Component|hcefadb|Image:M
MaximumCompositing|Maximum|icaefdb|Image:M;BackgroundImage:M
MaximumScaleTransform|Maximum Scale Transform|ocabd|Image:M;Scale:S1,0,,0.05,1.5,1;AspectRatio:S1,0,,0.5,2,1
MedianFilter|Median|pacbd|Image:M
MeshGenerator|Mesh Generator|jcadb|Width:D1.5,0,,1,10;Color:C1 1 1 1;Mesh:K
MinimumComponent|Minimum Component|hcefadb|Image:M
MinimumCompositing|Minimum|icaefdb|Image:M;BackgroundImage:M
Mix|Mix|gcadb|Image:M;BackgroundImage:M;Amount:S1,,,0,1,1
ModTransition|Mod|qcabd|Image:M;TargetImage:M;Center:P150 150;Time:T0,0,1,0,1,0;Angle:A2,,,-6.283185307179586,6.283185307179586,0;Radius:D150,1,,1,200;Compression:D300,1,,100,800
MorphologyGradient|Morphology Gradient|pcabd|Image:M;Radius:D5,0,,0,50,0
MorphologyMaximum|Morphology Maximum|pcabd|Image:M;Radius:D0,,,0,50,0
MorphologyMinimum|Morphology Minimum|pcabd|Image:M;Radius:D0,,,0,50,0
MorphologyRectangleMaximum|Morphology Rectangle Maximum|pcabd|Image:M;Width:I5,1,,1,49,1;Height:I5,1,,1,49,1
MorphologyRectangleMinimum|Morphology Rectangle Minimum|pcabd|Image:M;Width:I5,1,,1,49,1;Height:I5,1,,1,49,1
MotionBlur|Motion Blur|pacbd|Image:M;Radius:D20,0,,0,100,0;Angle:A0,,,-3.141592653589793,3.141592653589793,0
MultiplyBlendMode|Multiply Blend Mode|icaefb|Image:M;BackgroundImage:M
MultiplyCompositing|Multiply|icaefdb|Image:M;BackgroundImage:M
NinePartStretched|Nine Part Stretched|lcabd|Image:M;Breakpoint0:P50 50;Breakpoint1:P150 150;GrowAmount:O100 100
NinePartTiled|Nine Part Tiled|lcabd|Image:M;Breakpoint0:P50 50;Breakpoint1:P150 150;GrowAmount:O100 100;FlipYTiles:B1,0,1
NoiseReduction|Noise Reduction|pcabd|Image:M;NoiseLevel:S0.02,0,,0,0.1,0;Sharpness:S0.4,0,,0,2,0
OpTile|Op Tile|mcabd|Image:M;Center:P150 150;Scale:S2.8,0,,0.1,10,1;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D65,0,,1,1000,65
OverlayBlendMode|Overlay Blend Mode|icaefb|Image:M;BackgroundImage:M
PDF417BarcodeGenerator|PDF417 Barcode Generator|jcab|Message:X;MinWidth:I,56,583,56,583;MaxWidth:I,56,583,56,583;MinHeight:I,13,283,13,283;MaxHeight:I,13,283,13,283;DataColumns:I,1,30,1,30;Rows:I,3,90,3,90;PreferredAspectRatio:U,0,9.22337e+18,0,9.22337e+18;CompactionMode:I,0,3,0,3;CompactStyle:B,0,1,0,1;CorrectionLevel:I,0,8,0,8;AlwaysSpecifyCompaction:B,0,1,0,1
PageCurlTransition|Page Curl|qcabd|Image:M;TargetImage:M;BacksideImage:M;ShadingImage:M;Extent:R0 0 300 300;Time:T0,0,1,0,1,0;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Radius:D100,0.01,,0.01,400
PageCurlWithShadowTransition|Page Curl With Shadow|qcabd|Image:M;TargetImage:M;BacksideImage:M;Extent:R0 0 0 0;Time:T0,0,1,0,1,0;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Radius:D100,0.01,,0.01,400;ShadowSize:D0.5,0,1,0,1;ShadowAmount:D0.7,0,1,0,1;ShadowExtent:R0 0 0 0
PaletteCentroid|Palette Centroid|hcab|Image:M;PaletteImage:M;Perceptual:B0,0,1
Palettize|Palettize|hcab|Image:M;PaletteImage:M;Perceptual:B0,0,1
ParallelogramTile|Parallelogram Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;AcuteAngle:A1.570796326794897,,,-3.141592653589793,3.141592653589793,1.570796326794897;Width:D100,0,,1,200,100
PersonSegmentation|Person Segmentation|cabg|Image:M;QualityLevel:I0,0,2,0,2
PerspectiveCorrection|Perspective Correction|oacbd|Image:M;TopLeft:P118 484;TopRight:P646 507;BottomRight:P548 140;BottomLeft:P155 153;Crop:B1,0,1
PerspectiveRotate|Perspective Rotate|ocabd|Image:M;FocalLength:S28,,,15,100;Pitch:A0,,,-0.5235987755982988,0.5235987755982988,0;Yaw:A0,,,-0.5235987755982988,0.5235987755982988,0;Roll:A0,,,-0.7853981633974483,0.7853981633974483,0
PerspectiveTile|Perspective Tile|mcabd|Image:M;TopLeft:P118 484;TopRight:P646 507;BottomRight:P548 140;BottomLeft:P155 153
PerspectiveTransform|Perspective Transform|ocabd|Image:M;TopLeft:P118 484;TopRight:P646 507;BottomRight:P548 140;BottomLeft:P155 153
PerspectiveTransformWithExtent|Perspective Transform with Extent|ocabd|Image:M;Extent:R0 0 300 300;TopLeft:P118 484;TopRight:P646 507;BottomRight:P548 140;BottomLeft:P155 153
PhotoEffectChrome|Photo Effect Chrome|hcefadbr|Image:M;Extrapolate:B0,0,1
PhotoEffectFade|Photo Effect Fade|hcefadbr|Image:M;Extrapolate:B0,0,1
PhotoEffectInstant|Photo Effect Instant|hcefadbr|Image:M;Extrapolate:B0,0,1
PhotoEffectMono|Photo Effect Mono|hcefadbr|Image:M;Extrapolate:B0,0,1
PhotoEffectNoir|Photo Effect Noir|hcefadbr|Image:M;Extrapolate:B0,0,1
PhotoEffectProcess|Photo Effect Process|hcefadbr|Image:M;Extrapolate:B0,0,1
PhotoEffectTonal|Photo Effect Tonal|hcefadbr|Image:M;Extrapolate:B0,0,1
PhotoEffectTransfer|Photo Effect Transfer|hcefadbr|Image:M;Extrapolate:B0,0,1
PinLightBlendMode|Pin Light Blend Mode|icaefb|Image:M;BackgroundImage:M
PinchDistortion|Pinch Distortion|lcabd|Image:M;Center:P150 150;Radius:D300,0,,0,1000,0;Scale:S0.5,0,,0,2,0
Pixellate|Pixelate|gcadb|Image:M;Center:P150 150;Scale:D8,1,,1,100
Pointillize|Pointillize|gcadb|Image:M;Radius:D20,1,,1,100,1;Center:P150 150
QRCodeGenerator|QR Code Generator|jab|Message:X;CorrectionLevel:WM
RadialGradient|Radial Gradient|scadb|Center:P150 150;Radius0:D5,0,,0,800;Radius1:D100,0,,0,800;Color0:C1 1 1 1;Color1:C0 0 0 1
RandomGenerator|Random Generator|jcab|
RippleTransition|Ripple|qcabd|Image:M;TargetImage:M;ShadingImage:M;Center:P150 150;Extent:R0 0 300 300;Time:T0,0,1,0,1,0;Width:D100,1,,10,300;Scale:S50,-50,,-50,50,0
RoundedQRCodeGenerator|Rounded QR Code Generator|jab|Message:X;CorrectionLevel:WM;Scale:S16,8,64,16,32;RoundedMarkers:I1,0,2;RoundedData:B1,0,1;CenterSpaceSize:S0.25,0,0.3333333333333333,0.2,0.3333333333333333;Color0:C1 1 1 1;Color1:C0 0 0 1
RoundedRectangleGenerator|Rounded Rectangle Generator|jadb|Extent:R0 0 100 100;Radius:D10,0,,0,100;Smoothness:D0,0,1,0,1;Color:C1 1 1 1
RoundedRectangleStrokeGenerator|Rounded Rectangle Stroke Generator|jadb|Extent:R0 0 100 100;Radius:D10,0,,0,100;Smoothness:D0,0,1,0,1;Color:C1 1 1 1;Width:D10,0,,0,100
RowAverage|Row Average|ncadb|Image:M;Extent:R0 0 0 0
SRGBToneCurveToLinear|sRGB Tone Curve to Linear|kcaefdb|Image:M
SaliencyMapFilter|Saliency Map Filter|cabg|Image:M
SampleNearest|Sample Nearest|gcadb|Image:M
SaturationBlendMode|Saturation Blend Mode|icaefb|Image:M;BackgroundImage:M
ScreenBlendMode|Screen Blend Mode|icaefb|Image:M;BackgroundImage:M
SeimensStarGenerator|Siemens Star Generator|jcadb|Center:P150 150;Radius:D150,0,,50,500;Count:S12,2,,16,64;Angle:A0,,,0,6.283185307179586,0;Color0:C1 1 1 1;Color1:C0 0 0 1
SepiaTone|Sepia Tone|hcefadbr|Image:M;Intensity:S1,0,,0,1,0
ShadedMaterial|Shaded Material|gcadb|Image:M;ShadingImage:M;Scale:D10,0,,0.5,200
SharpenLuminance|Sharpen Luminance|ucabd|Image:M;Sharpness:S0.4,,,0,2,0;Radius:S1.69,,,0,20,0
SignedDistanceGradientFromRedMask|Signed Distance Gradient From Red Mask|scab|Image:M;MaximumDistance:D10,0,1000,1,100
SixfoldReflectedTile|Sixfold Reflected Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200,100
SixfoldRotatedTile|Sixfold Rotated Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200,100
SmoothLinearGradient|Smooth Linear Gradient|scadb|Point0:P0 0;Point1:P200 200;Color0:C1 1 1 1;Color1:C0 0 0 1
SobelGradients|Sobel Gradients|gcadb|Image:M
SoftLightBlendMode|Soft Light Blend Mode|icaefb|Image:M;BackgroundImage:M
SourceAtopCompositing|Source Atop|icaefdb|Image:M;BackgroundImage:M
SourceInCompositing|Source In|icaefdb|Image:M;BackgroundImage:M
SourceOutCompositing|Source Out|icaefdb|Image:M;BackgroundImage:M
SourceOverCompositing|Source Over|icaefdb|Image:M;BackgroundImage:M
SpotColor|Spot Color|bacdg|Image:M;CenterColor1:C0.0784 0.0627 0.0706 1;ReplacementColor1:C0.4392 0.1922 0.1961 1;Closeness1:S0.22,0,,0,0.5;Contrast1:S0.98,0,,0,1;CenterColor2:C0.5255 0.3059 0.3451 1;ReplacementColor2:C0.9137 0.5608 0.5059 1;Closeness2:S0.15,0,,0,0.5;Contrast2:S0.98,0,,0,1;CenterColor3:C0.9216 0.4549 0.3333 1;ReplacementColor3:C0.9098 0.7529 0.6078 1;Closeness3:S0.5,0,,0,0.5;Contrast3:S0.99,0,,0,1
SpotLight|Spot Light|gcadb|Image:M;LightPosition:Z400 600 150;LightPointsAt:Z200 200 0;Brightness:D3,0,,0,10,1;Concentration:S0.1,0.001,,0.001,1.5,20;Color:Q1 1 1 1
StarShineGenerator|Star Shine|jcadb|Center:P150 150;Color:C1 0.8 0.6 1;Radius:D50,0,,0,300;CrossScale:S15,0,,0,100,15;CrossAngle:A0.6,,,-3.141592653589793,3.141592653589793;CrossOpacity:S-2,-8,,-8,0,-2;CrossWidth:D2.5,0,,0.5,10;Epsilon:S-2,-8,,-8,0,-2
StraightenFilter|Straighten|ocabd|Image:M;Angle:A0,,,-3.141592653589793,3.141592653589793,0
StretchCrop|Stretch Crop|lcabd|Image:M;Size:P1280 720;CropAmount:S0.25,0,1,0,1;CenterStretchAmount:S0.25,0,1,0,1
StripesGenerator|Stripes|jcadb|Center:P150 150;Color0:C1 1 1 1;Color1:C0 0 0 1;Width:D80,,,0,800;Sharpness:S1,0,1,0,1
SubtractBlendMode|Subtract Blend Mode|icaefb|Image:M;BackgroundImage:M
SunbeamsGenerator|Sunbeams|jcadb|Center:P150 150;Color:C1 0.5 0 1;SunRadius:D40,0,,0,800,40;MaxStriationRadius:S2.58,0,,0,10,2.58;StriationStrength:S0.5,0,,0,3,0.5;StriationContrast:S1.375,0,,0,5,1.375;Time:S0,0,1,0,1,0
SwipeTransition|Swipe|qcabd|Image:M;TargetImage:M;Extent:R0 0 300 300;Color:Q1 1 1 1;Time:T0,0,1,0,1,0;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D300,0.1,,0.1,800;Opacity:S0,0,,0,1,0
SystemToneMap|System Tone Map|kcedfab|Image:M;DisplayHeadroom:S1,1,32,1,8;PreferredDynamicRange:W
TemperatureAndTint|Temperature and Tint|kcaefdb|Image:M;Neutral:O6500 0;TargetNeutral:O6500 0
TextImageGenerator|Text Image Generator|jcab|Text:W;FontName:WHelveticaNeue;FontSize:S12,0,,9,128;ScaleFactor:S1,0,,1,4;Padding:I0,0,200,0,50
Thermal|Thermal|hcefab|Image:M
ToneCurve|Tone Curve|kcaefdb|Image:M;Point0:O0 0;Point1:O0.25 0.25;Point2:O0.5 0.5;Point3:O0.75 0.75;Point4:O1 1;Extrapolate:B0,0,1
ToneMapHeadroom|Tone Map Headroom|kcedfab|Image:M;SourceHeadroom:S,1,32,1,8;TargetHeadroom:S1,1,32,1,8
TorusLensDistortion|Torus Lens Distortion|lcabd|Image:M;Center:P150 150;Radius:D160,0,,0,500,0;Width:D80,0,,0,200,0;Refraction:S1.7,0,,0,5,1
TriangleKaleidoscope|Triangle Kaleidoscope|mcabd|Image:M;Point:P150 150;Size:S700,,,0,1000;Rotation:A5.924285296593801,,,0,6.283185307179586;Decay:S0.85,,,0,1
TriangleTile|Triangle Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200
TwelvefoldReflectedTile|Twelvefold Reflected Tile|mcabd|Image:M;Center:P150 150;Angle:A0,,,-3.141592653589793,3.141592653589793,0;Width:D100,0,,1,200,100
TwirlDistortion|Twirl Distortion|lcabd|Image:M;Center:P150 150;Radius:D300,0,,0,500,300;Angle:A3.141592653589793,,,-12.56637061435917,12.56637061435917,0
UnsharpMask|Unsharp Mask|ucabd|Image:M;Radius:D2.5,0,,0,100,0;Intensity:S0.5,0,,0,1,0
Vibrance|Vibrance|kcadefb|Image:M;Amount:S0,-1,1,-1,1,0
Vignette|Vignette|hceadb|Image:M;Intensity:S0,-1,1,-1,1,0;Radius:S1,0,2,0,2
VignetteEffect|Vignette Effect|hceadb|Image:M;Center:P150 150;Radius:D150,0,,0,2000;Intensity:S1,-1,1,-1,1,0;Falloff:S0.5,0,1,0,1
VividLightBlendMode|Vivid Light Blend Mode|icaefb|Image:M;BackgroundImage:M
VortexDistortion|Vortex Distortion|lcabd|Image:M;Center:P150 150;Radius:D300,0,,0,800,0;Angle:A56.54866776461628,,,-94.24777960769379,94.24777960769379,0
WhitePointAdjust|White Point Adjust|kcaefdb|Image:M;Color:C1 1 1 1
XRay|X-Ray|hcefab|Image:M
ZoomBlur|Zoom Blur|pacbd|Image:M;Center:P150 150;Amount:D20,,,-200,200,0
"""
