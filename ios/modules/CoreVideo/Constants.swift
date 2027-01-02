// What Core Video calls things: words, kinds of px by their four letters, and what went wrong.

public let kCVPixelFormatType_1Monochrome: OSType = 1
public let kCVPixelFormatType_2Indexed: OSType = 2
public let kCVPixelFormatType_4Indexed: OSType = 4
public let kCVPixelFormatType_8Indexed: OSType = 8
public let kCVPixelFormatType_1IndexedGray_WhiteIsZero: OSType = 33
public let kCVPixelFormatType_2IndexedGray_WhiteIsZero: OSType = 34
public let kCVPixelFormatType_4IndexedGray_WhiteIsZero: OSType = 36
public let kCVPixelFormatType_8IndexedGray_WhiteIsZero: OSType = 40
public let kCVPixelFormatType_16BE555: OSType = 16
public let kCVPixelFormatType_16LE555: OSType = 0x4c353535 // L555
public let kCVPixelFormatType_16LE5551: OSType = 0x35353531 // 5551
public let kCVPixelFormatType_16BE565: OSType = 0x42353635 // B565
public let kCVPixelFormatType_16LE565: OSType = 0x4c353635 // L565
public let kCVPixelFormatType_24RGB: OSType = 24
public let kCVPixelFormatType_24BGR: OSType = 0x32344247 // 24BG
public let kCVPixelFormatType_32ARGB: OSType = 32
public let kCVPixelFormatType_32BGRA: OSType = 0x42475241 // BGRA
public let kCVPixelFormatType_32ABGR: OSType = 0x41424752 // ABGR
public let kCVPixelFormatType_32RGBA: OSType = 0x52474241 // RGBA
public let kCVPixelFormatType_64ARGB: OSType = 0x62363461 // b64a
public let kCVPixelFormatType_48RGB: OSType = 0x62343872 // b48r
public let kCVPixelFormatType_32AlphaGray: OSType = 0x62333261 // b32a
public let kCVPixelFormatType_16Gray: OSType = 0x62313667 // b16g
public let kCVPixelFormatType_30RGB: OSType = 0x5231306b // R10k
public let kCVPixelFormatType_422YpCbCr8: OSType = 0x32767579 // 2vuy
public let kCVPixelFormatType_4444YpCbCrA8: OSType = 0x76343038 // v408
public let kCVPixelFormatType_4444YpCbCrA8R: OSType = 0x72343038 // r408
public let kCVPixelFormatType_4444AYpCbCr8: OSType = 0x79343038 // y408
public let kCVPixelFormatType_4444AYpCbCr16: OSType = 0x79343136 // y416
public let kCVPixelFormatType_444YpCbCr8: OSType = 0x76333038 // v308
public let kCVPixelFormatType_422YpCbCr16: OSType = 0x76323136 // v216
public let kCVPixelFormatType_422YpCbCr10: OSType = 0x76323130 // v210
public let kCVPixelFormatType_444YpCbCr10: OSType = 0x76343130 // v410
public let kCVPixelFormatType_420YpCbCr8Planar: OSType = 0x79343230 // y420
public let kCVPixelFormatType_420YpCbCr8PlanarFullRange: OSType = 0x66343230 // f420
public let kCVPixelFormatType_422YpCbCr_4A_8BiPlanar: OSType = 0x61327679 // a2vy
public let kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange: OSType = 0x34323076 // 420v
public let kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: OSType = 0x34323066 // 420f
public let kCVPixelFormatType_422YpCbCr8_yuvs: OSType = 0x79757673 // yuvs
public let kCVPixelFormatType_422YpCbCr8FullRange: OSType = 0x79757666 // yuvf
public let kCVPixelFormatType_OneComponent8: OSType = 0x4c303038 // L008
public let kCVPixelFormatType_TwoComponent8: OSType = 0x32433038 // 2C08
public let kCVPixelFormatType_OneComponent16Half: OSType = 0x4c303068 // L00h
public let kCVPixelFormatType_OneComponent32Float: OSType = 0x4c303066 // L00f
public let kCVPixelFormatType_TwoComponent16Half: OSType = 0x32433068 // 2C0h
public let kCVPixelFormatType_TwoComponent32Float: OSType = 0x32433066 // 2C0f
public let kCVPixelFormatType_64RGBAHalf: OSType = 0x52476841 // RGhA
public let kCVPixelFormatType_128RGBAFloat: OSType = 0x52476641 // RGfA
public var kCVPixelFormatType_14Bayer_BGGR: OSType { 0x62676734 } // bgg4
public let kCVPixelFormatType_14Bayer_GBRG: OSType = 0x67627234 // gbr4
public let kCVPixelFormatType_14Bayer_GRBG: OSType = 0x67726234 // grb4
public let kCVPixelFormatType_14Bayer_RGGB: OSType = 0x72676734 // rgg4
public let kCVPixelFormatType_30RGBLEPackedWideGamut: OSType = 0x77333072 // w30r
public let kCVPixelFormatType_ARGB2101010LEPacked: OSType = 0x6c313072 // l10r
public let kCVPixelFormatType_420YpCbCr10BiPlanarFullRange: OSType = 0x78663230 // xf20
public let kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange: OSType = 0x78343230 // x420
public let kCVPixelFormatType_422YpCbCr10BiPlanarFullRange: OSType = 0x78663232 // xf22
public let kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange: OSType = 0x78343232 // x422
public let kCVPixelFormatType_444YpCbCr10BiPlanarFullRange: OSType = 0x78663434 // xf44
public let kCVPixelFormatType_444YpCbCr10BiPlanarVideoRange: OSType = 0x78343434 // x444
public let kCVPixelFormatType_DepthFloat16: OSType = 0x68646570 // hdep
public let kCVPixelFormatType_DepthFloat32: OSType = 0x66646570 // fdep
public let kCVPixelFormatType_DisparityFloat16: OSType = 0x68646973 // hdis
public let kCVPixelFormatType_DisparityFloat32: OSType = 0x66646973 // fdis
public let kCVPixelFormatType_16VersatileBayer: OSType = 0x62703136 // bp16
public let kCVPixelFormatType_40ARGBLEWideGamut: OSType = 0x77343061 // w40a
public let kCVPixelFormatType_40ARGBLEWideGamutPremultiplied: OSType = 0x7734306d // w40m
public let kCVPixelFormatType_420YpCbCr8VideoRange_8A_TriPlanar: OSType = 0x76306138 // v0a8
public let kCVPixelFormatType_422YpCbCr16BiPlanarVideoRange: OSType = 0x73763232 // sv22
public let kCVPixelFormatType_422YpCbCr8BiPlanarFullRange: OSType = 0x34323266 // 422f
public let kCVPixelFormatType_422YpCbCr8BiPlanarVideoRange: OSType = 0x34323276 // 422v
public let kCVPixelFormatType_4444AYpCbCrFloat: OSType = 0x7234666c // r4fl
public let kCVPixelFormatType_444YpCbCr16BiPlanarVideoRange: OSType = 0x73763434 // sv44
public let kCVPixelFormatType_444YpCbCr16VideoRange_16A_TriPlanar: OSType = 0x73346173 // s4as
public let kCVPixelFormatType_444YpCbCr8BiPlanarFullRange: OSType = 0x34343466 // 444f
public let kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange: OSType = 0x34343476 // 444v
public let kCVPixelFormatType_64RGBALE: OSType = 0x6c363472 // l64r
public let kCVPixelFormatType_64RGBA_DownscaledProResRAW: OSType = 0x62703634 // bp64
public let kCVPixelFormatType_OneComponent10: OSType = 0x4c303130 // L010
public let kCVPixelFormatType_OneComponent12: OSType = 0x4c303132 // L012
public let kCVPixelFormatType_OneComponent16: OSType = 0x4c303136 // L016
public let kCVPixelFormatType_TwoComponent16: OSType = 0x32433136 // 2C16
public let kCVPixelFormatType_30RGBLE_8A_BiPlanar: OSType = 0x62336138 // b3a8
public let kCVPixelFormatType_30RGB_r210: OSType = 0x72323130 // r210
public let kCVPixelFormatType_96VersatileBayerPacked12: OSType = 0x62747032 // btp2
public let kCVPixelFormatType_Lossless_30RGBLEPackedWideGamut: OSType = 0x26773372 // &w3r
public let kCVPixelFormatType_Lossless_30RGBLE_8A_BiPlanar: OSType = 0x26623338 // &b38
public let kCVPixelFormatType_Lossless_420YpCbCr10PackedBiPlanarFullRange: OSType = 0x26786630 // &xf0
public let kCVPixelFormatType_Lossless_64RGBAHalf: OSType = 0x26526841 // &RhA
public let kCVReturnAllocationFailed: CVReturn = -6662
public let kCVReturnError: CVReturn = -6660
public let kCVReturnInvalidArgument: CVReturn = -6661
public let kCVReturnSuccess: CVReturn = 0
public let kCVReturnUnsupported: CVReturn = -6663
public let kCVReturnLast: CVReturn = -6699
public let kCVReturnFirst: CVReturn = -6660
public let kCVReturnInvalidPixelBufferAttributes: CVReturn = -6682
public let kCVReturnInvalidPixelFormat: CVReturn = -6680
public let kCVReturnInvalidSize: CVReturn = -6681
public let kCVReturnPixelBufferNotMetalCompatible: CVReturn = -6684
public let kCVReturnPixelBufferNotOpenGLCompatible: CVReturn = -6683
public let kCVReturnRetry: CVReturn = -6692
public let kCVReturnInvalidPoolAttributes: CVReturn = -6691
public let kCVReturnPoolAllocationFailed: CVReturn = -6690
public let kCVReturnWouldExceedAllocationThreshold: CVReturn = -6689
public let kCVReturnInvalidDisplay: CVReturn = -6670
public let kCVReturnDisplayLinkAlreadyRunning: CVReturn = -6671
public let kCVReturnDisplayLinkNotRunning: CVReturn = -6672
public let kCVReturnDisplayLinkCallbacksNotSet: CVReturn = -6673
public var kCVVersatileBayer_BayerPattern_BGGR: Int { 3 }
public var kCVVersatileBayer_BayerPattern_GBRG: Int { 2 }
public var kCVVersatileBayer_BayerPattern_GRBG: Int { 1 }
public var kCVVersatileBayer_BayerPattern_RGGB: Int { 0 }
public let kCVPixelFormatType_Lossless_32BGRA: OSType = 0x26424741 // &BGA
public let kCVPixelFormatType_Lossless_420YpCbCr10PackedBiPlanarVideoRange: OSType = 0x26787630 // &xv0
public let kCVPixelFormatType_Lossless_420YpCbCr8BiPlanarFullRange: OSType = 0x26386630 // &8f0
public let kCVPixelFormatType_Lossless_420YpCbCr8BiPlanarVideoRange: OSType = 0x26387630 // &8v0
public let kCVPixelFormatType_Lossless_422YpCbCr10PackedBiPlanarVideoRange: OSType = 0x26787632 // &xv2
public let kCVPixelFormatType_Lossy_32BGRA: OSType = 0x2d424741 // -BGA
public let kCVPixelFormatType_Lossy_420YpCbCr10PackedBiPlanarVideoRange: OSType = 0x2d787630 // -xv0
public let kCVPixelFormatType_Lossy_420YpCbCr8BiPlanarFullRange: OSType = 0x2d386630 // -8f0
public let kCVPixelFormatType_Lossy_420YpCbCr8BiPlanarVideoRange: OSType = 0x2d387630 // -8v0
public let kCVPixelFormatType_Lossy_422YpCbCr10PackedBiPlanarVideoRange: OSType = 0x2d787632 // -xv2
public let kCVBufferPropagatedAttachmentsKey: CFString = "CVBufferPropagatedAttachments", kCVBufferNonPropagatedAttachmentsKey: CFString = "CVBufferNonPropagatedAttachments", kCVBufferMovieTimeKey: CFString = "CVBufferMovieTime", kCVBufferTimeValueKey: CFString = "CVBufferTimeValue"
public let kCVBufferTimeScaleKey: CFString = "CVBufferTimeScale", kCVImageBufferCGColorSpaceKey: CFString = "CGColorSpace", kCVImageBufferCleanApertureKey: CFString = "CVCleanAperture", kCVImageBufferPreferredCleanApertureKey: CFString = "CVPreferredCleanAperture"
public let kCVImageBufferFieldCountKey: CFString = "CVFieldCount", kCVImageBufferFieldDetailKey: CFString = "CVFieldDetail", kCVImageBufferPixelAspectRatioKey: CFString = "CVPixelAspectRatio", kCVImageBufferDisplayDimensionsKey: CFString = "CVDisplayDimensions"
public let kCVImageBufferGammaLevelKey: CFString = "CVImageBufferGammaLevel", kCVImageBufferICCProfileKey: CFString = "CVImageBufferICCProfile", kCVImageBufferYCbCrMatrixKey: CFString = "CVImageBufferYCbCrMatrix", kCVImageBufferColorPrimariesKey: CFString = "CVImageBufferColorPrimaries"
public let kCVImageBufferTransferFunctionKey: CFString = "CVImageBufferTransferFunction", kCVImageBufferChromaLocationTopFieldKey: CFString = "CVImageBufferChromaLocationTopField", kCVImageBufferChromaLocationBottomFieldKey: CFString = "CVImageBufferChromaLocationBottomField", kCVImageBufferChromaSubsamplingKey: CFString = "CVImageBufferChromaSubsampling"
public let kCVImageBufferAlphaChannelIsOpaque: CFString = "CVImageBufferAlphaChannelIsOpaque", kCVImageBufferContentLightLevelInfoKey: CFString = "CVImageBufferContentLightLevelInfo", kCVImageBufferMasteringDisplayColorVolumeKey: CFString = "CVImageBufferMasteringDisplayColorVolume", kCVImageBufferPostDecodeProcessingFrameMetadataKey: CFString = "CVImageBufferPostDecodeProcessingFrameMetadata"
public let kCVImageBufferPostDecodeProcessingSequenceMetadataKey: CFString = "CVImageBufferPostDecodeProcessingSequenceMetadata", kCVImageBufferSceneIlluminationKey: CFString = "CVImageBufferSceneIllumination", kCVImageBufferHorizontalDisparityAdjustmentKey: CFString = "CVImageBufferHorizontalDisparityAdjustment", kCVImageBufferCleanApertureWidthKey: CFString = "Width"
public let kCVImageBufferCleanApertureHeightKey: CFString = "Height", kCVImageBufferCleanApertureHorizontalOffsetKey: CFString = "HorizontalOffset", kCVImageBufferCleanApertureVerticalOffsetKey: CFString = "VerticalOffset", kCVImageBufferPixelAspectRatioHorizontalSpacingKey: CFString = "HorizontalSpacing"
public let kCVImageBufferPixelAspectRatioVerticalSpacingKey: CFString = "VerticalSpacing", kCVImageBufferDisplayWidthKey: CFString = "Width", kCVImageBufferDisplayHeightKey: CFString = "Height", kCVImageBufferFieldDetailTemporalTopFirst: CFString = "TemporalTopFirst"
public let kCVImageBufferFieldDetailTemporalBottomFirst: CFString = "TemporalBottomFirst", kCVImageBufferFieldDetailSpatialFirstLineEarly: CFString = "SpatialFirstLineEarly", kCVImageBufferFieldDetailSpatialFirstLineLate: CFString = "SpatialFirstLineLate", kCVImageBufferYCbCrMatrix_ITU_R_2020: CFString = "ITU_R_2020"
public let kCVImageBufferYCbCrMatrix_P3_D65: CFString = "P3_D65", kCVImageBufferYCbCrMatrix_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferYCbCrMatrix_ITU_R_601_4: CFString = "ITU_R_601_4", kCVImageBufferYCbCrMatrix_SMPTE_240M_1995: CFString = "SMPTE_240M_1995"
public let kCVImageBufferYCbCrMatrix_DCI_P3: CFString = "DCI_P3", kCVImageBufferColorPrimaries_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferColorPrimaries_EBU_3213: CFString = "EBU_3213", kCVImageBufferColorPrimaries_SMPTE_C: CFString = "SMPTE_C"
public let kCVImageBufferColorPrimaries_DCI_P3: CFString = "DCI_P3", kCVImageBufferColorPrimaries_ITU_R_2020: CFString = "ITU_R_2020", kCVImageBufferColorPrimaries_P3_D65: CFString = "P3_D65", kCVImageBufferColorPrimaries_P22: CFString = "P22"
public let kCVImageBufferTransferFunction_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferTransferFunction_SMPTE_240M_1995: CFString = "SMPTE_240M_1995", kCVImageBufferTransferFunction_UseGamma: CFString = "UseGamma", kCVImageBufferTransferFunction_sRGB: CFString = "IEC_sRGB"
public let kCVImageBufferTransferFunction_ITU_R_2020: CFString = "ITU_R_2020", kCVImageBufferTransferFunction_SMPTE_ST_428_1: CFString = "SMPTE_ST_428_1", kCVImageBufferTransferFunction_ITU_R_2100_HLG: CFString = "ITU_R_2100_HLG", kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ: CFString = "SMPTE_ST_2084_PQ"
public let kCVImageBufferLogTransferFunction_AppleLog2: CFString = "AppleLog2", kCVImageBufferChromaLocation_Left: CFString = "Left", kCVImageBufferChromaLocation_Center: CFString = "Center", kCVImageBufferChromaLocation_TopLeft: CFString = "TopLeft"
public let kCVImageBufferChromaLocation_Top: CFString = "Top", kCVImageBufferChromaLocation_BottomLeft: CFString = "BottomLeft", kCVImageBufferChromaLocation_Bottom: CFString = "Bottom", kCVImageBufferChromaLocation_DV420: CFString = "DV420"
public let kCVImageBufferChromaSubsampling_420: CFString = "420", kCVImageBufferChromaSubsampling_422: CFString = "422", kCVImageBufferChromaSubsampling_411: CFString = "411", kCVImageBufferDisplayMaskRectangle_LeftEdgePointsKey: CFString = "LeftEdgePointsKey"
public let kCVImageBufferDisplayMaskRectangle_RectangleHeightKey: CFString = "RectangleHeightKey", kCVImageBufferDisplayMaskRectangle_RectangleLeftKey: CFString = "RectangleLeftKey", kCVImageBufferDisplayMaskRectangle_RectangleTopKey: CFString = "RectangleTopKey", kCVImageBufferDisplayMaskRectangle_RectangleWidthKey: CFString = "RectangleWidthKey"
public let kCVImageBufferDisplayMaskRectangle_ReferenceRasterHeightKey: CFString = "ReferenceRasterHeightKey", kCVImageBufferDisplayMaskRectangle_ReferenceRasterWidthKey: CFString = "ReferenceRasterWidthKey", kCVImageBufferDisplayMaskRectangle_RightEdgePointsKey: CFString = "RightEdgePointsKey", kCVImageBufferDisplayMaskRectangleKey: CFString = "CVImageBufferDisplayMaskRectangle"
public let kCVImageBufferDisplayMaskRectangleStereoLeftKey: CFString = "CVImageBufferDisplayMaskRectangleStereoLeft", kCVImageBufferDisplayMaskRectangleStereoRightKey: CFString = "CVImageBufferDisplayMaskRectangleStereoRight", kCVPixelBufferMemoryAllocatorKey: CFString = "MemoryAllocator", kCVPixelBufferPixelFormatTypeKey: CFString = "PixelFormatType"
public let kCVPixelBufferWidthKey: CFString = "Width", kCVPixelBufferHeightKey: CFString = "Height", kCVPixelBufferExtendedPixelsLeftKey: CFString = "ExtendedPixelsLeft", kCVPixelBufferExtendedPixelsTopKey: CFString = "ExtendedPixelsTop"
public let kCVPixelBufferExtendedPixelsRightKey: CFString = "ExtendedPixelsRight", kCVPixelBufferExtendedPixelsBottomKey: CFString = "ExtendedPixelsBottom", kCVPixelBufferBytesPerRowAlignmentKey: CFString = "BytesPerRowAlignment", kCVPixelBufferCGBitmapContextCompatibilityKey: CFString = "CGBitmapContextCompatibility"
public let kCVPixelBufferCGImageCompatibilityKey: CFString = "CGImageCompatibility", kCVPixelBufferOpenGLCompatibilityKey: CFString = "OpenGLCompatibility", kCVPixelBufferPlaneAlignmentKey: CFString = "PlaneAlignment", kCVPixelBufferIOSurfacePropertiesKey: CFString = "IOSurfaceProperties"
public let kCVPixelBufferOpenGLESCompatibilityKey: CFString = "OpenGLESCompatibility", kCVPixelBufferMetalCompatibilityKey: CFString = "MetalCompatibility", kCVPixelBufferIOSurfaceCoreAnimationCompatibilityKey: CFString = "IOSurfaceCoreAnimationCompatibility", kCVPixelBufferIOSurfaceOpenGLFBOCompatibilityKey: CFString = "IOSurfaceOpenGLFBOCompatibility"
public let kCVPixelBufferIOSurfaceOpenGLESFBOCompatibilityKey: CFString = "IOSurfaceOpenGLESFBOCompatibility", kCVPixelBufferIOSurfaceOpenGLTextureCompatibilityKey: CFString = "IOSurfaceOpenGLTextureCompatibility", kCVPixelBufferIOSurfaceOpenGLESTextureCompatibilityKey: CFString = "IOSurfaceOpenGLESTextureCompatibility", kCVPixelBufferOpenGLTextureCacheCompatibilityKey: CFString = "OpenGLTextureCacheCompatibility"
public let kCVPixelBufferOpenGLESTextureCacheCompatibilityKey: CFString = "OpenGLESTextureCacheCompatibility", kCVPixelBufferIOSurfacePurgeableKey: CFString = "IOSurfacePurgeable", kCVPixelBufferPoolMinimumBufferCountKey: CFString = "MinimumBufferCount", kCVPixelBufferPoolMaximumBufferAgeKey: CFString = "MaximumBufferAge"
public let kCVPixelBufferPoolAllocationThresholdKey: CFString = "AllocationThreshold", kCVPixelBufferPoolFreeBufferNotification: CFString = "CVPixelBufferPoolFreeBufferNotification", kCVPixelFormatComponentRange: CFString = "ComponentRange", kCVPixelFormatComponentRange_FullRange: CFString = "FullRange"
public let kCVPixelFormatComponentRange_VideoRange: CFString = "VideoRange", kCVPixelFormatComponentRange_WideRange: CFString = "WideRange", kCVPixelFormatContainsRGB: CFString = "ContainsRGB", kCVPixelFormatContainsYCbCr: CFString = "ContainsYCbCr"
public let kCVPixelFormatName: CFString = "Name", kCVPixelFormatConstant: CFString = "Constant", kCVPixelFormatCodecType: CFString = "CodecType", kCVPixelFormatFourCC: CFString = "FourCC"
public let kCVPixelFormatContainsAlpha: CFString = "ContainsAlpha", kCVPixelFormatPlanes: CFString = "Planes", kCVPixelFormatBlockWidth: CFString = "BlockWidth", kCVPixelFormatBlockHeight: CFString = "BlockHeight"
public let kCVPixelFormatBitsPerBlock: CFString = "BitsPerBlock", kCVPixelFormatBlockHorizontalAlignment: CFString = "BlockHorizontalAlignment", kCVPixelFormatBlockVerticalAlignment: CFString = "BlockVerticalAlignment", kCVPixelFormatBlackBlock: CFString = "BlackBlock"
public let kCVPixelFormatHorizontalSubsampling: CFString = "HorizontalSubsampling", kCVPixelFormatVerticalSubsampling: CFString = "VerticalSubsampling", kCVPixelFormatOpenGLFormat: CFString = "OpenGLFormat", kCVPixelFormatOpenGLType: CFString = "OpenGLType"
public let kCVPixelFormatOpenGLInternalFormat: CFString = "OpenGLInternalFormat", kCVPixelFormatCGBitmapInfo: CFString = "CGBitmapInfo", kCVPixelFormatQDCompatibility: CFString = "QDCompatibility", kCVPixelFormatCGBitmapContextCompatibility: CFString = "CGBitmapContextCompatibility"
public let kCVPixelFormatCGImageCompatibility: CFString = "CGImageCompatibility", kCVPixelFormatOpenGLCompatibility: CFString = "OpenGLCompatibility", kCVPixelFormatOpenGLESCompatibility: CFString = "OpenGLESCompatibility", kCVPixelFormatFillExtendedPixelsCallback: CFString = "FillExtendedPixelsCallback"
public let kCVPixelFormatBitsPerComponent: CFString = "BitsPerComponent", kCVMetalTextureCacheMaximumTextureAgeKey: CFString = "CVMetalTextureCacheMaximumTextureAge", kCVMetalTextureUsage: CFString = "CVMetalTextureUsage", kCVMetalBufferCacheMaximumBufferAgeKey: CFString = "CVMetalBufferCacheMaximumBufferAge"
public let kCVOpenGLTextureCacheChromaSamplingModeKey: CFString = "CVOpenGLTextureCacheChromaSamplingMode", kCVOpenGLTextureCacheChromaSamplingModeAutomatic: CFString = "CVOpenGLTextureCacheChromaSamplingModeAutomatic", kCVOpenGLTextureCacheChromaSamplingModeHighestQuality: CFString = "CVOpenGLTextureCacheChromaSamplingModeHighestQuality", kCVOpenGLTextureCacheChromaSamplingModeBestPerformance: CFString = "CVOpenGLTextureCacheChromaSamplingModeBestPerformance"
public let kCVOpenGLBufferHeight: CFString = "CVOpenGLBufferHeight", kCVOpenGLBufferInternalFormat: CFString = "CVOpenGLBufferInternalFormat", kCVOpenGLBufferMaximumMipmapLevel: CFString = "CVOpenGLBufferMaximumMipmapLevel", kCVOpenGLBufferTarget: CFString = "CVOpenGLBufferTarget"
public let kCVOpenGLBufferWidth: CFString = "CVOpenGLBufferWidth", kCVOpenGLBufferPoolMaximumBufferAgeKey: CFString = "CVOpenGLBufferPoolMaximumBufferAge", kCVOpenGLBufferPoolMinimumBufferCountKey: CFString = "CVOpenGLBufferPoolMinimumBufferCount", kCVOpenGLESTextureCacheMaximumTextureAgeKey: CFString = "CVOpenGLESTextureCacheMaximumTextureAge"
public let kCVImageBufferAlphaChannelModeKey: CFString = "CVImageBufferAlphaChannelMode", kCVImageBufferAlphaChannelMode_PremultipliedAlpha: CFString = "PremultipliedAlpha", kCVImageBufferAlphaChannelMode_StraightAlpha: CFString = "StraightAlpha", kCVImageBufferAmbientViewingEnvironmentKey: CFString = "CVImageBufferAmbientViewingEnvironment"
public let kCVImageBufferLogTransferFunctionKey: CFString = "CVImageBufferLogTransferFunction", kCVImageBufferLogTransferFunction_AppleLog: CFString = "AppleLog", kCVImageBufferRegionOfInterestKey: CFString = "CVImageBufferRegionOfInterest", kCVImageBufferTransferFunction_Linear: CFString = "Linear"
public let kCVMetalTextureStorageMode: CFString = "CVMetalTextureStorageMode", kCVPixelBufferProResRAWKey_BlackLevel: CFString = "BlackLevel", kCVPixelBufferProResRAWKey_ColorMatrix: CFString = "ColorMatrix", kCVPixelBufferProResRAWKey_GainFactor: CFString = "GainFactor"
public let kCVPixelBufferProResRAWKey_MetadataExtension: CFString = "MetadataExtension", kCVPixelBufferProResRAWKey_RecommendedCrop: CFString = "RecommendedCrop", kCVPixelBufferProResRAWKey_SenselSitingOffsets: CFString = "SenselSitingOffsets", kCVPixelBufferProResRAWKey_WhiteBalanceBlueFactor: CFString = "WhiteBalanceBlueFactor"
public let kCVPixelBufferProResRAWKey_WhiteBalanceCCT: CFString = "WhiteBalanceCCT", kCVPixelBufferProResRAWKey_WhiteBalanceRedFactor: CFString = "WhiteBalanceRedFactor", kCVPixelBufferProResRAWKey_WhiteLevel: CFString = "WhiteLevel", kCVPixelBufferVersatileBayerKey_BayerPattern: CFString = "BayerPattern"
public let kCVPixelFormatContainsGrayscale: CFString = "ContainsGrayscale", kCVPixelFormatContainsSenselArray: CFString = "ContainsSenselArray"
