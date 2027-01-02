import Foundation

// What Core Media calls things. The words are those that Apple's own are worth.

public let kCMSampleAttachmentKey_NotSync: CFString = "NotSync", kCMSampleAttachmentKey_PartialSync: CFString = "PartialSync", kCMSampleAttachmentKey_DependsOnOthers: CFString = "DependsOnOthers", kCMSampleAttachmentKey_IsDependedOnByOthers: CFString = "IsDependedOnByOthers"
public let kCMSampleAttachmentKey_DisplayImmediately: CFString = "DisplayImmediately", kCMSampleAttachmentKey_DoNotDisplay: CFString = "DoNotDisplay", kCMSampleAttachmentKey_EarlierDisplayTimesAllowed: CFString = "EarlierDisplayTimesAllowed", kCMSampleAttachmentKey_HasRedundantCoding: CFString = "HasRedundantCoding"
public let kCMSampleAttachmentKey_PostDecodeProcessingMetadata: CFString = "PostDecodeProcessingMetadata", kCMSampleAttachmentKey_HEVCTemporalLevelInfo: CFString = "HEVCTemporalLevelInfo", kCMSampleAttachmentKey_HEVCTemporalSubLayerAccess: CFString = "HEVCTemporalSubLayerAccess", kCMSampleAttachmentKey_HEVCStepwiseTemporalSubLayerAccess: CFString = "HEVCStepwiseTemporalSubLayerAccess"
public let kCMSampleAttachmentKey_HEVCSyncSampleNALUnitType: CFString = "HEVCSyncSampleNALUnitType", kCMSampleAttachmentKey_CryptorSubsampleAuxiliaryData: CFString = "CryptorSubsampleAuxiliaryData", kCMSampleAttachmentKey_AudioIndependentSampleDecoderRefreshCount: CFString = "AudioIndependentSampleDecoderRefreshCount", kCMSampleAttachmentKey_HDR10PlusPerFrameData: CFString = "HDR10PlusPerFrameData"
public let kCMSampleAttachmentKey_SMPTE_ST_2094_50Data: CFString = "SMPTE_ST_2094_50Data"
public let kCMSampleBufferAttachmentKey_DisplayEmptyMediaImmediately: CFString = "DisplayEmptyMediaImmediately", kCMSampleBufferAttachmentKey_DrainAfterDecoding: CFString = "DrainAfterDecoding", kCMSampleBufferAttachmentKey_DroppedFrameReason: CFString = "DroppedFrameReason", kCMSampleBufferAttachmentKey_DroppedFrameReasonInfo: CFString = "DroppedFrameReasonInfo"
public let kCMSampleBufferAttachmentKey_EmptyMedia: CFString = "EmptyMedia", kCMSampleBufferAttachmentKey_EndsPreviousSampleDuration: CFString = "EndsPreviousSampleDuration", kCMSampleBufferAttachmentKey_FillDiscontinuitiesWithSilence: CFString = "FillDiscontinuitiesWithSilence", kCMSampleBufferAttachmentKey_ForceKeyFrame: CFString = "ForceKeyFrame"
public let kCMSampleBufferAttachmentKey_GradualDecoderRefresh: CFString = "GradualDecoderRefresh", kCMSampleBufferAttachmentKey_PermanentEmptyMedia: CFString = "PermanentEmptyMedia", kCMSampleBufferAttachmentKey_PostNotificationWhenConsumed: CFString = "PostNotificationWhenConsumed", kCMSampleBufferAttachmentKey_ResetDecoderBeforeDecoding: CFString = "ResetDecoderBeforeDecoding"
public let kCMSampleBufferAttachmentKey_ResumeOutput: CFString = "ResumeOutput", kCMSampleBufferAttachmentKey_Reverse: CFString = "Reverse", kCMSampleBufferAttachmentKey_SampleReferenceByteOffset: CFString = "SampleReferenceByteOffset", kCMSampleBufferAttachmentKey_SampleReferenceURL: CFString = "SampleReferenceURL"
public let kCMSampleBufferAttachmentKey_SpeedMultiplier: CFString = "SpeedMultiplier", kCMSampleBufferAttachmentKey_StillImageLensStabilizationInfo: CFString = "StillImageLensStabilizationInfo", kCMSampleBufferAttachmentKey_TransitionID: CFString = "TransitionID", kCMSampleBufferAttachmentKey_TrimDurationAtEnd: CFString = "TrimDurationAtEnd"
public let kCMSampleBufferAttachmentKey_TrimDurationAtStart: CFString = "TrimDurationAtStart", kCMSampleBufferAttachmentKey_CameraIntrinsicMatrix: CFString = "CameraIntrinsicMatrix"
public let kCMSampleBufferDroppedFrameReason_FrameWasLate: CFString = "FrameWasLate", kCMSampleBufferDroppedFrameReason_OutOfBuffers: CFString = "OutOfBuffers", kCMSampleBufferDroppedFrameReason_Discontinuity: CFString = "Discontinuity"
public let kCMSampleBufferDroppedFrameReasonInfo_CameraModeSwitch: CFString = "CameraModeSwitch"
public let kCMSampleBufferLensStabilizationInfo_Active: CFString = "Active", kCMSampleBufferLensStabilizationInfo_OutOfRange: CFString = "OutOfRange", kCMSampleBufferLensStabilizationInfo_Unavailable: CFString = "Unavailable", kCMSampleBufferLensStabilizationInfo_Off: CFString = "Off"
public let kCMSampleBufferNotification_DataBecameReady: CFString = "FigSampleBufferDataBecameReady", kCMSampleBufferNotification_DataFailed: CFString = "CMSampleBufferDataFailed"
public let kCMSampleBufferNotificationParameter_OSStatus: CFString = "OSStatus"
public let kCMSampleBufferConsumerNotification_BufferConsumed: CFString = "BufferConsumed"
public let kCMSampleBufferConduitNotification_ResetOutput: CFString = "ResetOutput", kCMSampleBufferConduitNotification_InhibitOutputUntil: CFString = "InhibitOutputUntil", kCMSampleBufferConduitNotification_UpcomingOutputPTSRangeChanged: CFString = "UpcomingOutputPTSRangeChanged"
public let kCMSampleBufferConduitNotificationParameter_UpcomingOutputPTSRangeMayOverlapQueuedOutputPTSRange: CFString = "UpcomingOutputPTSRangeMayOverlapQueuedOutputPTSRange", kCMSampleBufferConduitNotificationParameter_MinUpcomingOutputPTS: CFString = "MinUpcomingOutputPTS", kCMSampleBufferConduitNotificationParameter_MaxUpcomingOutputPTS: CFString = "MaxUpcomingOutputPTS", kCMSampleBufferConduitNotificationParameter_ResumeTag: CFString = "ResumeTag"
public let kCMFormatDescriptionExtension_ContentColorVolume: CFString = "ContentColorVolume", kCMFormatDescriptionExtension_HasAdditionalViews: CFString = "HasAdditionalViews", kCMFormatDescriptionExtension_HasLeftStereoEyeView: CFString = "HasLeftStereoEyeView", kCMFormatDescriptionExtension_HasRightStereoEyeView: CFString = "HasRightStereoEyeView"
public let kCMFormatDescriptionExtension_HeroEye: CFString = "HeroEye", kCMFormatDescriptionExtension_HorizontalDisparityAdjustment: CFString = "HorizontalDisparityAdjustment", kCMFormatDescriptionExtension_LogTransferFunction: CFString = "LogTransferFunction", kCMFormatDescriptionExtension_StereoCameraBaseline: CFString = "StereoCameraBaseline"
public let kCMFormatDescriptionExtension_AlphaChannelMode: CFString = "AlphaChannelMode", kCMFormatDescriptionExtension_AlternativeTransferCharacteristics: CFString = "AlternativeTransferCharacteristics", kCMFormatDescriptionExtension_AmbientViewingEnvironment: CFString = "AmbientViewingEnvironment", kCMFormatDescriptionExtension_AuxiliaryTypeInfo: CFString = "AuxiliaryTypeInfo"
public let kCMFormatDescriptionExtension_BitsPerComponent: CFString = "BitsPerComponent", kCMFormatDescriptionExtension_BytesPerRow: CFString = "CVBytesPerRow", kCMFormatDescriptionExtension_ChromaLocationBottomField: CFString = "CVImageBufferChromaLocationBottomField", kCMFormatDescriptionExtension_ChromaLocationTopField: CFString = "CVImageBufferChromaLocationTopField"
public let kCMFormatDescriptionExtension_CleanAperture: CFString = "CVCleanAperture", kCMFormatDescriptionExtension_ColorPrimaries: CFString = "CVImageBufferColorPrimaries", kCMFormatDescriptionExtension_ContainsAlphaChannel: CFString = "ContainsAlphaChannel", kCMFormatDescriptionExtension_ContentLightLevelInfo: CFString = "ContentLightLevelInfo"
public let kCMFormatDescriptionExtension_Depth: CFString = "Depth", kCMFormatDescriptionExtension_FieldCount: CFString = "CVFieldCount", kCMFormatDescriptionExtension_FieldDetail: CFString = "CVFieldDetail", kCMFormatDescriptionExtension_FormatName: CFString = "FormatName"
public let kCMFormatDescriptionExtension_FullRangeVideo: CFString = "FullRangeVideo", kCMFormatDescriptionExtension_GammaLevel: CFString = "CVImageBufferGammaLevel", kCMFormatDescriptionExtension_HorizontalFieldOfView: CFString = "HorizontalFieldOfView", kCMFormatDescriptionExtension_ICCProfile: CFString = "CVImageBufferICCProfile"
public let kCMFormatDescriptionExtension_MasteringDisplayColorVolume: CFString = "MasteringDisplayColorVolume", kCMFormatDescriptionExtension_OriginalCompressionSettings: CFString = "com.apple.fig.format_description.original_compression_settings", kCMFormatDescriptionExtension_PixelAspectRatio: CFString = "CVPixelAspectRatio", kCMFormatDescriptionExtension_ProtectedContentOriginalFormat: CFString = "CommonEncryptionOriginalFormat"
public let kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms: CFString = "SampleDescriptionExtensionAtoms", kCMFormatDescriptionExtension_TransferFunction: CFString = "CVImageBufferTransferFunction", kCMFormatDescriptionExtension_VerbatimISOSampleEntry: CFString = "VerbatimISOSampleEntry", kCMFormatDescriptionExtension_VerbatimImageDescription: CFString = "VerbatimSampleDescription"
public let kCMFormatDescriptionExtension_VerbatimSampleDescription: CFString = "VerbatimSampleDescription", kCMFormatDescriptionExtension_YCbCrMatrix: CFString = "CVImageBufferYCbCrMatrix", kCMFormatDescriptionExtension_TemporalQuality: CFString = "TemporalQuality", kCMFormatDescriptionExtension_SpatialQuality: CFString = "SpatialQuality"
public let kCMFormatDescriptionExtension_Version: CFString = "Version", kCMFormatDescriptionExtension_RevisionLevel: CFString = "RevisionLevel", kCMFormatDescriptionExtension_Vendor: CFString = "Vendor", kCMFormatDescriptionExtension_ProjectionKind: CFString = "ProjectionKind"
public let kCMFormatDescriptionExtension_ViewPackingKind: CFString = "ViewPackingKind", kCMFormatDescriptionExtension_ConvertedFromExternalSphericalTags: CFString = "ConvertedFromExternalSphericalTags", kCMFormatDescriptionExtension_CameraCalibrationDataLensCollection: CFString = "CameraCalibrationDataLensCollection"
public let kCMFormatDescriptionHeroEye_Left: CFString = "Left", kCMFormatDescriptionHeroEye_Right: CFString = "Right"
public let kCMFormatDescriptionChromaLocation_Bottom: CFString = "Bottom", kCMFormatDescriptionChromaLocation_BottomLeft: CFString = "BottomLeft", kCMFormatDescriptionChromaLocation_Center: CFString = "Center", kCMFormatDescriptionChromaLocation_DV420: CFString = "DV 4:2:0"
public let kCMFormatDescriptionChromaLocation_Left: CFString = "Left", kCMFormatDescriptionChromaLocation_Top: CFString = "Top", kCMFormatDescriptionChromaLocation_TopLeft: CFString = "TopLeft"
public let kCMFormatDescriptionKey_CleanApertureHeight: CFString = "Height", kCMFormatDescriptionKey_CleanApertureHeightRational: CFString = "HeightAsRational", kCMFormatDescriptionKey_CleanApertureHorizontalOffset: CFString = "HorizontalOffset", kCMFormatDescriptionKey_CleanApertureHorizontalOffsetRational: CFString = "HorizontalOffsetAsRational"
public let kCMFormatDescriptionKey_CleanApertureVerticalOffset: CFString = "VerticalOffset", kCMFormatDescriptionKey_CleanApertureVerticalOffsetRational: CFString = "VerticalOffsetAsRational", kCMFormatDescriptionKey_CleanApertureWidth: CFString = "Width", kCMFormatDescriptionKey_CleanApertureWidthRational: CFString = "WidthAsRational"
public let kCMFormatDescriptionKey_PixelAspectRatioHorizontalSpacing: CFString = "HorizontalSpacing", kCMFormatDescriptionKey_PixelAspectRatioVerticalSpacing: CFString = "VerticalSpacing"
public let kCMFormatDescriptionColorPrimaries_DCI_P3: CFString = "DCI_P3", kCMFormatDescriptionColorPrimaries_EBU_3213: CFString = "EBU_3213", kCMFormatDescriptionColorPrimaries_ITU_R_2020: CFString = "ITU_R_2020", kCMFormatDescriptionColorPrimaries_ITU_R_709_2: CFString = "ITU_R_709_2"
public let kCMFormatDescriptionColorPrimaries_P22: CFString = "P22", kCMFormatDescriptionColorPrimaries_P3_D65: CFString = "P3_D65", kCMFormatDescriptionColorPrimaries_SMPTE_C: CFString = "SMPTE_C"
public let kCMFormatDescriptionFieldDetail_SpatialFirstLineEarly: CFString = "SpatialFirstLineEarly", kCMFormatDescriptionFieldDetail_SpatialFirstLineLate: CFString = "SpatialFirstLineLate", kCMFormatDescriptionFieldDetail_TemporalTopFirst: CFString = "TemporalTopFirst", kCMFormatDescriptionFieldDetail_TemporalBottomFirst: CFString = "TemporalBottomFirst"
public let kCMFormatDescriptionAlphaChannelMode_PremultipliedAlpha: CFString = "PremultipliedAlpha", kCMFormatDescriptionAlphaChannelMode_StraightAlpha: CFString = "StraightAlpha"
public let kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG: CFString = "ITU_R_2100_HLG", kCMFormatDescriptionTransferFunction_Linear: CFString = "Linear", kCMFormatDescriptionTransferFunction_SMPTE_ST_2084_PQ: CFString = "SMPTE_ST_2084_PQ", kCMFormatDescriptionTransferFunction_sRGB: CFString = "IEC_sRGB"
public let kCMFormatDescriptionTransferFunction_ITU_R_2020: CFString = "ITU_R_2020", kCMFormatDescriptionTransferFunction_ITU_R_709_2: CFString = "ITU_R_709_2", kCMFormatDescriptionTransferFunction_SMPTE_240M_1995: CFString = "SMPTE_240M_1995", kCMFormatDescriptionTransferFunction_SMPTE_ST_428_1: CFString = "SMPTE_ST_428_1"
public let kCMFormatDescriptionTransferFunction_UseGamma: CFString = "UseGamma"
public let kCMFormatDescriptionExtensionKey_MetadataKeyTable: CFString = "MetadataKeyTable"
public let kCMHEVCTemporalLevelInfoKey_ConstraintIndicatorFlags: CFString = "ConstraintIndicatorFlags", kCMHEVCTemporalLevelInfoKey_LevelIndex: CFString = "LevelIndex", kCMHEVCTemporalLevelInfoKey_ProfileCompatibilityFlags: CFString = "ProfileCompatibilityFlags", kCMHEVCTemporalLevelInfoKey_ProfileIndex: CFString = "ProfileIndex"
public let kCMHEVCTemporalLevelInfoKey_ProfileSpace: CFString = "ProfileSpace", kCMHEVCTemporalLevelInfoKey_TemporalLevel: CFString = "TemporalLevel", kCMHEVCTemporalLevelInfoKey_TierFlag: CFString = "TierFlag"
public let kCMMetadataBaseDataType_AffineTransformF64: CFString = "com.apple.metadata.affine-transform-float64", kCMMetadataBaseDataType_RawData: CFString = "com.apple.metadata.datatype.raw-data", kCMMetadataBaseDataType_UTF8: CFString = "com.apple.metadata.datatype.UTF-8", kCMMetadataBaseDataType_UTF16: CFString = "com.apple.metadata.datatype.UTF-16"
public let kCMMetadataBaseDataType_GIF: CFString = "com.apple.metadata.datatype.GIF", kCMMetadataBaseDataType_JPEG: CFString = "com.apple.metadata.datatype.JPEG", kCMMetadataBaseDataType_PNG: CFString = "com.apple.metadata.datatype.PNG", kCMMetadataBaseDataType_BMP: CFString = "com.apple.metadata.datatype.BMP"
public let kCMMetadataBaseDataType_Float32: CFString = "com.apple.metadata.datatype.float32", kCMMetadataBaseDataType_Float64: CFString = "com.apple.metadata.datatype.float64", kCMMetadataBaseDataType_SInt8: CFString = "com.apple.metadata.datatype.int8", kCMMetadataBaseDataType_SInt16: CFString = "com.apple.metadata.datatype.int16"
public let kCMMetadataBaseDataType_SInt32: CFString = "com.apple.metadata.datatype.int32", kCMMetadataBaseDataType_SInt64: CFString = "com.apple.metadata.datatype.int64", kCMMetadataBaseDataType_UInt8: CFString = "com.apple.metadata.datatype.uint8", kCMMetadataBaseDataType_UInt16: CFString = "com.apple.metadata.datatype.uint16"
public let kCMMetadataBaseDataType_UInt32: CFString = "com.apple.metadata.datatype.uint32", kCMMetadataBaseDataType_UInt64: CFString = "com.apple.metadata.datatype.uint64", kCMMetadataBaseDataType_PointF32: CFString = "com.apple.metadata.datatype.point-float32", kCMMetadataBaseDataType_DimensionsF32: CFString = "com.apple.metadata.datatype.dimensions-float32"
public let kCMMetadataBaseDataType_RectF32: CFString = "com.apple.metadata.datatype.rectangle-float32", kCMMetadataBaseDataType_PerspectiveTransformF64: CFString = "com.apple.metadata.perspective-transform-float64", kCMMetadataBaseDataType_PolygonF32: CFString = "com.apple.metadata.datatype.polygon-float32", kCMMetadataBaseDataType_PolylineF32: CFString = "com.apple.metadata.datatype.polyline-float32"
public let kCMMetadataBaseDataType_JSON: CFString = "com.apple.metadata.datatype.JSON", kCMMetadataBaseDataType_ExtendedRasterRectangleValue: CFString = "com.apple.metadata.datatype.extended-raster-rectangle-value", kCMMetadataBaseDataType_RasterRectangleValue: CFString = "com.apple.metadata.datatype.raster-rectangle-value", kCMMetadataBaseDataType_ISOLatin1: CFString = "com.apple.metadata.datatype.ISO-8859-1"
public let kCMMetadataBaseDataType_MacRoman: CFString = "com.apple.metadata.datatype.MacRoman"
public let kCMMetadataFormatDescriptionKey_ConformingDataTypes: CFString = "MetadataKeyConformingDataTypes", kCMMetadataFormatDescriptionKey_DataType: CFString = "MetadataKeyDataType", kCMMetadataFormatDescriptionKey_DataTypeNamespace: CFString = "MetadataKeyDataTypeNameSpace", kCMMetadataFormatDescriptionKey_LanguageTag: CFString = "MetadataKeyLanguageTag"
public let kCMMetadataFormatDescriptionKey_LocalID: CFString = "MetadataKeyLocalID", kCMMetadataFormatDescriptionKey_Namespace: CFString = "MetadataKeyNamespace", kCMMetadataFormatDescriptionKey_SetupData: CFString = "MetadataKeySetupData", kCMMetadataFormatDescriptionKey_StructuralDependency: CFString = "MetadataKeyStructuralDependency"
public let kCMMetadataFormatDescriptionKey_Value: CFString = "MetadataKeyValue", kCMMetadataFormatDescriptionKey_HumanReadableString: CFString = "MetadataKeyHumanReadableString"
public let kCMMetadataFormatDescriptionMetadataSpecificationKey_DataType: CFString = "MetadataDataType", kCMMetadataFormatDescriptionMetadataSpecificationKey_ExtendedLanguageTag: CFString = "MetadataExtendedLanguageTag", kCMMetadataFormatDescriptionMetadataSpecificationKey_Identifier: CFString = "MetadataIdentifier", kCMMetadataFormatDescriptionMetadataSpecificationKey_SetupData: CFString = "MetadataKeySetupData"
public let kCMMetadataFormatDescriptionMetadataSpecificationKey_StructuralDependency: CFString = "StructuralDependency", kCMMetadataFormatDescriptionMetadataSpecificationKey_HumanReadableString: CFString = "HumanReadableString"
public let kCMMetadataFormatDescription_StructuralDependencyKey_DependencyIsInvalidFlag: CFString = "StructuralDependencyIsInvalidFlag"
public let kCMFormatDescriptionConformsToMPEG2VideoProfile: CFString = "ConformsToMPEG2VideoProfile"
public let kCMFormatDescriptionVendor_Apple: CFString = "appl"
public let kCMTextFormatDescriptionColor_Red: CFString = "Red", kCMTextFormatDescriptionColor_Green: CFString = "Green", kCMTextFormatDescriptionColor_Blue: CFString = "Blue", kCMTextFormatDescriptionColor_Alpha: CFString = "Alpha"
public let kCMTextFormatDescriptionRect_Top: CFString = "Top", kCMTextFormatDescriptionRect_Left: CFString = "Left", kCMTextFormatDescriptionRect_Bottom: CFString = "Bottom", kCMTextFormatDescriptionRect_Right: CFString = "Right"
public let kCMTextFormatDescriptionStyle_StartChar: CFString = "StartChar", kCMTextFormatDescriptionStyle_Font: CFString = "Font", kCMTextFormatDescriptionStyle_FontFace: CFString = "FontFace", kCMTextFormatDescriptionStyle_ForegroundColor: CFString = "ForegroundColor"
public let kCMTextFormatDescriptionStyle_EndChar: CFString = "EndChar", kCMTextFormatDescriptionStyle_Height: CFString = "Height", kCMTextFormatDescriptionStyle_Ascent: CFString = "Ascent", kCMTextFormatDescriptionStyle_FontSize: CFString = "FontSize"
public let kCMTextFormatDescriptionExtension_DisplayFlags: CFString = "DisplayFlags", kCMTextFormatDescriptionExtension_BackgroundColor: CFString = "BackgroundColor", kCMTextFormatDescriptionExtension_DefaultTextBox: CFString = "DefaultTextBox", kCMTextFormatDescriptionExtension_DefaultStyle: CFString = "DefaultStyle"
public let kCMTextFormatDescriptionExtension_HorizontalJustification: CFString = "HorizontalJustification", kCMTextFormatDescriptionExtension_VerticalJustification: CFString = "VerticalJustification", kCMTextFormatDescriptionExtension_FontTable: CFString = "FontTable", kCMTextFormatDescriptionExtension_TextJustification: CFString = "TextJustification"
public let kCMTextFormatDescriptionExtension_DefaultFontName: CFString = "DefaultFontName"
public let kCMTimeCodeFormatDescriptionKey_LangCode: CFString = "TimeCode_SourceReferenceName_LangCode", kCMTimeCodeFormatDescriptionKey_Value: CFString = "TimeCode_SourceReferenceName_Value"
public let kCMTimeCodeFormatDescriptionExtension_SourceReferenceName: CFString = "TimeCode_SourceReferenceName"
public let kCMFormatDescriptionYCbCrMatrix_ITU_R_2020: CFString = "ITU_R_2020", kCMFormatDescriptionYCbCrMatrix_ITU_R_601_4: CFString = "ITU_R_601_4", kCMFormatDescriptionYCbCrMatrix_ITU_R_709_2: CFString = "ITU_R_709_2", kCMFormatDescriptionYCbCrMatrix_SMPTE_240M_1995: CFString = "SMPTE_240M_1995"
public let kCMTimebaseNotification_EffectiveRateChanged: CFString = "CMTimebaseEffectiveRateChanged", kCMTimebaseNotification_TimeJumped: CFString = "CMTimebaseTimeJumped"
public let kCMTimebaseNotificationKey_EventTime: CFString = "CMTimebaseEventTime"
public let kCMTextMarkupAttribute_FontFamilyName: CFString = "CMFontFamilyName", kCMTextMarkupAttribute_GenericFontFamilyName: CFString = "CMGenericFontFamilyName", kCMTextMarkupAttribute_BaseFontSizePercentageRelativeToVideoHeight: CFString = "CMBaseFontSizePercentage", kCMTextMarkupAttribute_RelativeFontSize: CFString = "CMRelativeFontSize"
public let kCMTextMarkupAttribute_BoldStyle: CFString = "CMBoldStyle", kCMTextMarkupAttribute_ItalicStyle: CFString = "CMItalicStyle", kCMTextMarkupAttribute_UnderlineStyle: CFString = "CMUnderlineStyle", kCMTextMarkupAttribute_CharacterEdgeStyle: CFString = "CMCharacterEdgeStyle"
public let kCMTextMarkupAttribute_ForegroundColorARGB: CFString = "CMForegroundColorARGB", kCMTextMarkupAttribute_BackgroundColorARGB: CFString = "CMBackgroundColorARGB", kCMTextMarkupAttribute_CharacterBackgroundColorARGB: CFString = "CMCharacterBackgroundColorARGB", kCMTextMarkupAttribute_VerticalLayout: CFString = "CMVerticalLayout"
public let kCMTextMarkupAttribute_Alignment: CFString = "CMWritingDirectionAlignment", kCMTextMarkupAttribute_TextPositionPercentageRelativeToWritingDirection: CFString = "CMWritingDirectionTextPositionPercentage", kCMTextMarkupAttribute_OrthogonalLinePositionPercentageRelativeToWritingDirection: CFString = "CMWritingDirectionOrthogonalLinePositionPercentage", kCMTextMarkupAttribute_WritingDirectionSizePercentage: CFString = "CMWritingDirectionSizePercentage"
public let kCMTextMarkupAttribute_FontFamilyNameList: CFString = "CMFontFamilyNameList"
public let kCMTextMarkupGenericFontName_Default: CFString = "CMGenericFontName_Default", kCMTextMarkupGenericFontName_Serif: CFString = "CMGenericFontName_Serif", kCMTextMarkupGenericFontName_SansSerif: CFString = "CMGenericFontName_SansSerif", kCMTextMarkupGenericFontName_Monospace: CFString = "CMGenericFontName_Monospace"
public let kCMTextMarkupGenericFontName_MonospaceSerif: CFString = "CMGenericFontName_MonospaceSerif", kCMTextMarkupGenericFontName_MonospaceSansSerif: CFString = "CMGenericFontName_MonospaceSansSerif", kCMTextMarkupGenericFontName_ProportionalSerif: CFString = "CMGenericFontName_ProportionalSerif", kCMTextMarkupGenericFontName_ProportionalSansSerif: CFString = "CMGenericFontName_ProportionalSansSerif"
public let kCMTextMarkupGenericFontName_SmallCapital: CFString = "CMGenericFontName_SmallCapital", kCMTextMarkupGenericFontName_Casual: CFString = "CMGenericFontName_Casual", kCMTextMarkupGenericFontName_Cursive: CFString = "CMGenericFontName_Cursive", kCMTextMarkupGenericFontName_Fantasy: CFString = "CMGenericFontName_Fantasy"
public let kCMTextMarkupCharacterEdgeStyle_None: CFString = "CMCharacterEdgeStyle_None", kCMTextMarkupCharacterEdgeStyle_Raised: CFString = "CMCharacterEdgeStyle_Raised", kCMTextMarkupCharacterEdgeStyle_Depressed: CFString = "CMCharacterEdgeStyle_Depressed", kCMTextMarkupCharacterEdgeStyle_Uniform: CFString = "CMCharacterEdgeStyle_Uniform"
public let kCMTextMarkupCharacterEdgeStyle_DropShadow: CFString = "CMCharacterEdgeStyle_DropShadow"
public let kCMTextVerticalLayout_LeftToRight: CFString = "CMVerticalLayout_LeftToRight", kCMTextVerticalLayout_RightToLeft: CFString = "CMVerticalLayout_RightToLeft"
public let kCMTextMarkupAlignmentType_Start: CFString = "CMWDA_start", kCMTextMarkupAlignmentType_Middle: CFString = "CMWDA_middle", kCMTextMarkupAlignmentType_End: CFString = "CMWDA_end", kCMTextMarkupAlignmentType_Left: CFString = "CMWDA_left"
public let kCMTextMarkupAlignmentType_Right: CFString = "CMWDA_right"
public let kCMMetadataKeySpace_QuickTimeUserData: CFString = "udta", kCMMetadataKeySpace_ISOUserData: CFString = "uiso", kCMMetadataKeySpace_QuickTimeMetadata: CFString = "mdta", kCMMetadataKeySpace_iTunes: CFString = "itsk"
public let kCMMetadataKeySpace_ID3: CFString = "org.id3", kCMMetadataKeySpace_Icy: CFString = "icy", kCMMetadataKeySpace_HLSDateRange: CFString = "lsdr"
public let kCMMetadataIdentifier_QuickTimeMetadataLocation_ISO6709: CFString = "mdta/com.apple.quicktime.location.ISO6709", kCMMetadataIdentifier_QuickTimeMetadataDirection_Facing: CFString = "mdta/com.apple.quicktime.direction.facing", kCMMetadataIdentifier_QuickTimeMetadataPreferredAffineTransform: CFString = "mdta/com.apple.quicktime.preferred-affine-transform", kCMMetadataIdentifier_QuickTimeMetadataVideoOrientation: CFString = "mdta/com.apple.quicktime.video-orientation"
public let kCMMetadataIdentifier_QuickTimeMetadataLivePhotoStillImageTransformReferenceDimensions: CFString = "mdta/com.apple.quicktime.live-photo-still-image-transform-reference-dimensions", kCMMetadataIdentifier_QuickTimeMetadataLivePhotoStillImageTransform: CFString = "mdta/com.apple.quicktime.live-photo-still-image-transform", kCMMetadataIdentifier_QuickTimeMetadataSceneIlluminance: CFString = "mdta/com.apple.quicktime.scene-illuminance", kCMMetadataIdentifier_QuickTimeMetadataSegmentIdentifier: CFString = "mdta/com.apple.quicktime.segment-identifier"
public let kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleMono: CFString = "mdta/com.apple.quicktime.video.display-mask-rect.mono", kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleStereoLeft: CFString = "mdta/com.apple.quicktime.video.display-mask-rect.stereo-left", kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleStereoRight: CFString = "mdta/com.apple.quicktime.video.display-mask-rect.stereo-right", kCMMetadataIdentifier_QuickTimeMetadataPresentationImmersiveMedia: CFString = "mdta/com.apple.quicktime.video.presentation.immersive-media"
public let kCMMetadataIdentifier_QuickTimeMetadataSpatialAudioMix: CFString = "mdta/com.apple.quicktime.cinematic-audio", kCMMetadataIdentifier_ITUT_T35MetadataSMPTE2094_50: CFString = "it35/B500900001:SMPTE-ST2094-50"
public let kCMMetadataDataType_QuickTimeMetadataLocation_ISO6709: CFString = "com.apple.quicktime.location.ISO6709", kCMMetadataDataType_QuickTimeMetadataDirection: CFString = "com.apple.quicktime.direction", kCMMetadataDataType_QuickTimeMetadataMilliLux: CFString = "com.apple.quicktime.milli-lux", kCMMetadataDataType_QuickTimeMetadataUUID: CFString = "com.apple.quicktime.uuid"
public let kCMMetadataDataType_QuickTimeMetadataSMPTE2094_50: CFString = "com.apple.quicktime.smpte2094-50"
public let kCMMemoryPoolOption_AgeOutPeriod: CFString = "FigMemoryPool_AgeOutPeriod"
public let kCMFormatDescriptionLogTransferFunction_AppleLog: CFString = "com.apple.rec2020.apple-log", kCMFormatDescriptionLogTransferFunction_AppleLog2: CFString = "com.apple.apple-wide-gamut.apple-log"
public let kCMFormatDescriptionProjectionKind_Rectilinear: CFString = "Rectilinear", kCMFormatDescriptionProjectionKind_AppleImmersiveVideo: CFString = "AppleImmersiveVideo", kCMFormatDescriptionProjectionKind_Equirectangular: CFString = "Equirectangular", kCMFormatDescriptionProjectionKind_HalfEquirectangular: CFString = "HalfEquirectangular"
public let kCMFormatDescriptionProjectionKind_ParametricImmersive: CFString = "ParametricImmersive"
public let kCMFormatDescriptionViewPackingKind_OverUnder: CFString = "OverUnder", kCMFormatDescriptionViewPackingKind_SideBySide: CFString = "SideBySide"
public let kCMFormatDescriptionCameraCalibration_ExtrinsicOrientationQuaternion: CFString = "ExtrinsicOrientationQuaternion", kCMFormatDescriptionCameraCalibration_ExtrinsicOriginSource: CFString = "ExtrinsicOriginSource", kCMFormatDescriptionCameraCalibration_IntrinsicMatrix: CFString = "IntrinsicMatrix", kCMFormatDescriptionCameraCalibration_IntrinsicMatrixProjectionOffset: CFString = "IntrinsicMatrixProjectionOffset"
public let kCMFormatDescriptionCameraCalibration_IntrinsicMatrixReferenceDimensions: CFString = "IntrinsicMatrixReferenceDimensions", kCMFormatDescriptionCameraCalibration_LensAlgorithmKind: CFString = "LensAlgorithmKind", kCMFormatDescriptionCameraCalibration_LensDistortions: CFString = "LensDistortions", kCMFormatDescriptionCameraCalibration_LensDomain: CFString = "LensDomain"
public let kCMFormatDescriptionCameraCalibration_LensFrameAdjustmentsPolynomialX: CFString = "LensFrameAdjustmentsPolynomialX", kCMFormatDescriptionCameraCalibration_LensFrameAdjustmentsPolynomialY: CFString = "LensFrameAdjustmentsPolynomialY", kCMFormatDescriptionCameraCalibration_LensIdentifier: CFString = "LensIdentifier", kCMFormatDescriptionCameraCalibration_LensRole: CFString = "LensRole"
public let kCMFormatDescriptionCameraCalibration_RadialAngleLimit: CFString = "RadialAngleLimit"
public let kCMFormatDescriptionCameraCalibrationExtrinsicOriginSource_StereoCameraSystemBaseline: CFString = "StereoCameraSystemBaseline"
public let kCMFormatDescriptionCameraCalibrationLensAlgorithmKind_ParametricLens: CFString = "ParametricLens"
public let kCMFormatDescriptionCameraCalibrationLensDomain_Color: CFString = "Color"
public let kCMFormatDescriptionCameraCalibrationLensRole_Left: CFString = "Left", kCMFormatDescriptionCameraCalibrationLensRole_Mono: CFString = "Mono", kCMFormatDescriptionCameraCalibrationLensRole_Right: CFString = "Right"
public let kCMGenlockClockNotificationPayload_AnyDisplayIsSynchronizedToLockedGenlockSignal: CFString = "AnyDisplayIsSynchronizedToLockedGenlockSignal"
public let kCMGenlockClockNotification_DisplayGenlockModeChanged: CFString = "CMGenlockClockNotification_DisplayGenlockModeChanged"
public var kCMMuxedStreamType_MPEG1System: CMMuxedStreamType { 0x6d703173 } // mp1s
public var kCMMuxedStreamType_MPEG2Transport: CMMuxedStreamType { 0x6d703274 } // mp2t
public var kCMMuxedStreamType_MPEG2Program: CMMuxedStreamType { 0x6d703270 } // mp2p
public var kCMMuxedStreamType_DV: CMMuxedStreamType { 0x64762020 } // dv  
public var kCMMuxedStreamType_EmbeddedDeviceScreenRecording: CMMuxedStreamType { 0x69737220 } // isr 
public var kCMSampleBufferError_AllocationFailed: OSStatus { -12730 }
public var kCMSampleBufferError_AlreadyHasDataBuffer: OSStatus { -12732 }
public var kCMSampleBufferError_ArrayTooSmall: OSStatus { -12737 }
public var kCMSampleBufferError_BufferHasNoSampleSizes: OSStatus { -12735 }
public var kCMSampleBufferError_BufferHasNoSampleTimingInfo: OSStatus { -12736 }
public var kCMSampleBufferError_BufferNotReady: OSStatus { -12733 }
public var kCMSampleBufferError_CannotSubdivide: OSStatus { -12739 }
public var kCMSampleBufferError_DataCanceled: OSStatus { -16751 }
public var kCMSampleBufferError_DataFailed: OSStatus { -16750 }
public var kCMSampleBufferError_InvalidEntryCount: OSStatus { -12738 }
public var kCMSampleBufferError_InvalidMediaFormat: OSStatus { -12743 }
public var kCMSampleBufferError_InvalidMediaTypeForOperation: OSStatus { -12741 }
public var kCMSampleBufferError_InvalidSampleData: OSStatus { -12742 }
public var kCMSampleBufferError_Invalidated: OSStatus { -12744 }
public var kCMSampleBufferError_RequiredParameterMissing: OSStatus { -12731 }
public var kCMSampleBufferError_SampleIndexOutOfRange: OSStatus { -12734 }
public var kCMSampleBufferError_SampleTimingInfoInvalid: OSStatus { -12740 }
public var kCMBlockBufferBadCustomBlockSourceErr: OSStatus { -12702 }
public var kCMBlockBufferBadLengthParameterErr: OSStatus { -12704 }
public var kCMBlockBufferBadOffsetParameterErr: OSStatus { -12703 }
public var kCMBlockBufferBadPointerParameterErr: OSStatus { -12705 }
public var kCMBlockBufferBlockAllocationFailedErr: OSStatus { -12701 }
public var kCMBlockBufferEmptyBBufErr: OSStatus { -12706 }
public var kCMBlockBufferInsufficientSpaceErr: OSStatus { -12708 }
public var kCMBlockBufferStructureAllocationFailedErr: OSStatus { -12700 }
public var kCMBlockBufferUnallocatedBlockErr: OSStatus { -12707 }
public var kCMFormatDescriptionBridgeError_InvalidParameter: OSStatus { -12712 }
public var kCMFormatDescriptionBridgeError_AllocationFailed: OSStatus { -12713 }
public var kCMFormatDescriptionBridgeError_IncompatibleFormatDescription: OSStatus { -12716 }
public var kCMFormatDescriptionBridgeError_InvalidFormatDescription: OSStatus { -12715 }
public var kCMFormatDescriptionBridgeError_InvalidSerializedSampleDescription: OSStatus { -12714 }
public var kCMFormatDescriptionBridgeError_InvalidSlice: OSStatus { -12719 }
public var kCMFormatDescriptionBridgeError_UnsupportedSampleDescriptionFlavor: OSStatus { -12717 }
public var kCMFormatDescriptionError_InvalidParameter: OSStatus { -12710 }
public var kCMFormatDescriptionError_AllocationFailed: OSStatus { -12711 }
public var kCMFormatDescriptionError_ValueNotAvailable: OSStatus { -12718 }
public var kCMClockError_MissingRequiredParameter: OSStatus { -12745 }
public var kCMClockError_InvalidParameter: OSStatus { -12746 }
public var kCMClockError_AllocationFailed: OSStatus { -12747 }
public var kCMClockError_UnsupportedOperation: OSStatus { -12756 }
public var kCMTimebaseError_MissingRequiredParameter: OSStatus { -12748 }
public var kCMTimebaseError_InvalidParameter: OSStatus { -12749 }
public var kCMTimebaseError_AllocationFailed: OSStatus { -12750 }
public var kCMTimebaseError_TimerIntervalTooShort: OSStatus { -12751 }
public var kCMTimebaseError_ReadOnly: OSStatus { -12757 }
public var kCMSyncError_MissingRequiredParameter: OSStatus { -12752 }
public var kCMSyncError_InvalidParameter: OSStatus { -12753 }
public var kCMSyncError_AllocationFailed: OSStatus { -12754 }
public var kCMSyncError_RateMustBeNonZero: OSStatus { -12755 }
public var kCMMetadataIdentifierError_AllocationFailed: OSStatus { -16300 }
public var kCMMetadataIdentifierError_BadIdentifier: OSStatus { -16307 }
public var kCMMetadataIdentifierError_BadKey: OSStatus { -16302 }
public var kCMMetadataIdentifierError_BadKeyLength: OSStatus { -16303 }
public var kCMMetadataIdentifierError_BadKeySpace: OSStatus { -16306 }
public var kCMMetadataIdentifierError_BadKeyType: OSStatus { -16304 }
public var kCMMetadataIdentifierError_BadNumberKey: OSStatus { -16305 }
public var kCMMetadataIdentifierError_NoKeyValueAvailable: OSStatus { -16308 }
public var kCMMetadataIdentifierError_RequiredParameterMissing: OSStatus { -16301 }
public var kCMMetadataDataTypeRegistryError_AllocationFailed: OSStatus { -16310 }
public var kCMMetadataDataTypeRegistryError_BadDataTypeIdentifier: OSStatus { -16312 }
public var kCMMetadataDataTypeRegistryError_DataTypeAlreadyRegistered: OSStatus { -16313 }
public var kCMMetadataDataTypeRegistryError_MultipleConformingBaseTypes: OSStatus { -16315 }
public var kCMMetadataDataTypeRegistryError_RequiredParameterMissing: OSStatus { -16311 }
public var kCMMetadataDataTypeRegistryError_RequiresConformingBaseType: OSStatus { -16314 }
public var kCMSimpleQueueError_AllocationFailed: OSStatus { -12770 }
public var kCMSimpleQueueError_QueueIsFull: OSStatus { -12773 }
public var kCMSimpleQueueError_ParameterOutOfRange: OSStatus { -12772 }
public var kCMSimpleQueueError_RequiredParameterMissing: OSStatus { -12771 }
public var kCMBufferQueueError_AllocationFailed: OSStatus { -12760 }
public var kCMBufferQueueError_RequiredParameterMissing: OSStatus { -12761 }
public var kCMBufferQueueError_InvalidCMBufferCallbacksStruct: OSStatus { -12762 }
public var kCMBufferQueueError_EnqueueAfterEndOfData: OSStatus { -12763 }
public var kCMBufferQueueError_QueueIsFull: OSStatus { -12764 }
public var kCMBufferQueueError_BadTriggerDuration: OSStatus { -12765 }
public var kCMBufferQueueError_CannotModifyQueueFromTriggerCallback: OSStatus { -12766 }
public var kCMBufferQueueError_InvalidTriggerCondition: OSStatus { -12767 }
public var kCMBufferQueueError_InvalidTriggerToken: OSStatus { -12768 }
public var kCMBufferQueueError_InvalidBuffer: OSStatus { -12769 }
public var kCMMemoryPoolError_AllocationFailed: OSStatus { -15490 }
public var kCMMemoryPoolError_InvalidParameter: OSStatus { -15491 }
public var kCMClockError_PreferredStartTimeNotAvailable: OSStatus { -12758 }
public var kCMClosedCaptionFormatType_CEA608: CMClosedCaptionFormatType { 0x63363038 } // c608
public var kCMClosedCaptionFormatType_CEA708: CMClosedCaptionFormatType { 0x63373038 } // c708
public var kCMClosedCaptionFormatType_ATSC: CMClosedCaptionFormatType { 0x61746363 } // atcc
public var kCMMetadataFormatType_ICY: CMMetadataFormatType { 0x69637920 } // icy 
public var kCMMetadataFormatType_ID3: CMMetadataFormatType { 0x69643320 } // id3 
public var kCMMetadataFormatType_Boxed: CMMetadataFormatType { 0x6d656278 } // mebx
public var kCMMetadataFormatType_EMSG: CMMetadataFormatType { 0x656d7367 } // emsg
public var kCMSubtitleFormatType_3GText: CMSubtitleFormatType { 0x74783367 } // tx3g
public var kCMSubtitleFormatType_WebVTT: CMSubtitleFormatType { 0x77767474 } // wvtt
public var kCMTimeCodeFormatType_TimeCode32: CMTimeCodeFormatType { 0x746d6364 } // tmcd
public var kCMTimeCodeFormatType_TimeCode64: CMTimeCodeFormatType { 0x74633634 } // tc64
public var kCMTimeCodeFormatType_Counter32: CMTimeCodeFormatType { 0x636e3332 } // cn32
public var kCMTimeCodeFormatType_Counter64: CMTimeCodeFormatType { 0x636e3634 } // cn64
public var kCMTextFormatType_QTText: CMTextFormatType { 0x74657874 } // text
public var kCMTextFormatType_3GText: CMTextFormatType { 0x74783367 } // tx3g
public var kCMPixelFormat_32ARGB: CMPixelFormatType { 32 }
public var kCMPixelFormat_32BGRA: CMPixelFormatType { 0x42475241 } // BGRA
public var kCMPixelFormat_24RGB: CMPixelFormatType { 24 }
public var kCMPixelFormat_16BE555: CMPixelFormatType { 16 }
public var kCMPixelFormat_16BE565: CMPixelFormatType { 0x42353635 } // B565
public var kCMPixelFormat_16LE555: CMPixelFormatType { 0x4c353535 } // L555
public var kCMPixelFormat_16LE565: CMPixelFormatType { 0x4c353635 } // L565
public var kCMPixelFormat_16LE5551: CMPixelFormatType { 0x35353531 } // 5551
public var kCMPixelFormat_422YpCbCr8: CMPixelFormatType { 0x32767579 } // 2vuy
public var kCMPixelFormat_422YpCbCr8_yuvs: CMPixelFormatType { 0x79757673 } // yuvs
public var kCMPixelFormat_444YpCbCr8: CMPixelFormatType { 0x76333038 } // v308
public var kCMPixelFormat_4444YpCbCrA8: CMPixelFormatType { 0x76343038 } // v408
public var kCMPixelFormat_422YpCbCr16: CMPixelFormatType { 0x76323136 } // v216
public var kCMPixelFormat_422YpCbCr10: CMPixelFormatType { 0x76323130 } // v210
public var kCMPixelFormat_444YpCbCr10: CMPixelFormatType { 0x76343130 } // v410
public var kCMPixelFormat_8IndexedGray_WhiteIsZero: CMPixelFormatType { 40 }
public var kCMMediaType_Audio: CMMediaType { 0x736f756e } // soun
public var kCMMediaType_AuxiliaryPicture: CMMediaType { 0x61757876 } // auxv
public var kCMMediaType_ClosedCaption: CMMediaType { 0x636c6370 } // clcp
public var kCMMediaType_Metadata: CMMediaType { 0x6d657461 } // meta
public var kCMMediaType_Muxed: CMMediaType { 0x6d757878 } // muxx
public var kCMMediaType_Subtitle: CMMediaType { 0x7362746c } // sbtl
public var kCMMediaType_Text: CMMediaType { 0x74657874 } // text
public var kCMMediaType_TimeCode: CMMediaType { 0x746d6364 } // tmcd
public var kCMMediaType_Video: CMMediaType { 0x76696465 } // vide
public var kCMMediaType_TaggedBufferGroup: CMMediaType { 0x74626772 } // tbgr
public var kCMAudioCodecType_AAC_LCProtected: CMAudioCodecType { 0x70616163 } // paac
public var kCMAudioCodecType_AAC_AudibleProtected: CMAudioCodecType { 0x61616163 } // aaac
public var kCMVideoCodecType_422YpCbCr8: CMVideoCodecType { 0x32767579 } // 2vuy
public var kCMVideoCodecType_Animation: CMVideoCodecType { 0x726c6520 } // rle 
public var kCMVideoCodecType_AppleProRes422: CMVideoCodecType { 0x6170636e } // apcn
public var kCMVideoCodecType_AppleProRes422HQ: CMVideoCodecType { 0x61706368 } // apch
public var kCMVideoCodecType_AppleProRes422LT: CMVideoCodecType { 0x61706373 } // apcs
public var kCMVideoCodecType_AppleProRes422Proxy: CMVideoCodecType { 0x6170636f } // apco
public var kCMVideoCodecType_AppleProRes4444: CMVideoCodecType { 0x61703468 } // ap4h
public var kCMVideoCodecType_AppleProRes4444XQ: CMVideoCodecType { 0x61703478 } // ap4x
public var kCMVideoCodecType_AppleProResRAW: CMVideoCodecType { 0x6170726e } // aprn
public var kCMVideoCodecType_AppleProResRAWHQ: CMVideoCodecType { 0x61707268 } // aprh
public var kCMVideoCodecType_AV1: CMVideoCodecType { 0x61763031 } // av01
public var kCMVideoCodecType_Cinepak: CMVideoCodecType { 0x63766964 } // cvid
public var kCMVideoCodecType_DepthHEVC: CMVideoCodecType { 0x64657068 } // deph
public var kCMVideoCodecType_DisparityHEVC: CMVideoCodecType { 0x64697368 } // dish
public var kCMVideoCodecType_DolbyVisionHEVC: CMVideoCodecType { 0x64766831 } // dvh1
public var kCMVideoCodecType_DVCNTSC: CMVideoCodecType { 0x64766320 } // dvc 
public var kCMVideoCodecType_DVCPAL: CMVideoCodecType { 0x64766370 } // dvcp
public var kCMVideoCodecType_DVCPro50NTSC: CMVideoCodecType { 0x6476356e } // dv5n
public var kCMVideoCodecType_DVCPro50PAL: CMVideoCodecType { 0x64763570 } // dv5p
public var kCMVideoCodecType_DVCPROHD1080i50: CMVideoCodecType { 0x64766835 } // dvh5
public var kCMVideoCodecType_DVCPROHD1080i60: CMVideoCodecType { 0x64766836 } // dvh6
public var kCMVideoCodecType_DVCPROHD1080p25: CMVideoCodecType { 0x64766832 } // dvh2
public var kCMVideoCodecType_DVCPROHD1080p30: CMVideoCodecType { 0x64766833 } // dvh3
public var kCMVideoCodecType_DVCPROHD720p50: CMVideoCodecType { 0x64766871 } // dvhq
public var kCMVideoCodecType_DVCPROHD720p60: CMVideoCodecType { 0x64766870 } // dvhp
public var kCMVideoCodecType_DVCProPAL: CMVideoCodecType { 0x64767070 } // dvpp
public var kCMVideoCodecType_H263: CMVideoCodecType { 0x68323633 } // h263
public var kCMVideoCodecType_H264: CMVideoCodecType { 0x61766331 } // avc1
public var kCMVideoCodecType_HEVC: CMVideoCodecType { 0x68766331 } // hvc1
public var kCMVideoCodecType_HEVCWithAlpha: CMVideoCodecType { 0x6d757861 } // muxa
public var kCMVideoCodecType_JPEG_OpenDML: CMVideoCodecType { 0x646d6231 } // dmb1
public var kCMVideoCodecType_JPEG_XL: CMVideoCodecType { 0x6a786c63 } // jxlc
public var kCMVideoCodecType_JPEG: CMVideoCodecType { 0x6a706567 } // jpeg
public var kCMVideoCodecType_MPEG1Video: CMVideoCodecType { 0x6d703176 } // mp1v
public var kCMVideoCodecType_MPEG2Video: CMVideoCodecType { 0x6d703276 } // mp2v
public var kCMVideoCodecType_MPEG4Video: CMVideoCodecType { 0x6d703476 } // mp4v
public var kCMVideoCodecType_SorensonVideo3: CMVideoCodecType { 0x53565133 } // SVQ3
public var kCMVideoCodecType_SorensonVideo: CMVideoCodecType { 0x53565131 } // SVQ1
public var kCMVideoCodecType_VP9: CMVideoCodecType { 0x76703039 } // vp09
public var kCMTextDisplayFlag_scrollIn: CMTextDisplayFlags { 32 }
public var kCMTextDisplayFlag_scrollOut: CMTextDisplayFlags { 64 }
public var kCMTextDisplayFlag_scrollDirectionMask: CMTextDisplayFlags { 384 }
public var kCMTextDisplayFlag_scrollDirection_bottomToTop: CMTextDisplayFlags { 0 }
public var kCMTextDisplayFlag_scrollDirection_rightToLeft: CMTextDisplayFlags { 128 }
public var kCMTextDisplayFlag_scrollDirection_topToBottom: CMTextDisplayFlags { 256 }
public var kCMTextDisplayFlag_scrollDirection_leftToRight: CMTextDisplayFlags { 384 }
public var kCMTextDisplayFlag_continuousKaraoke: CMTextDisplayFlags { 2048 }
public var kCMTextDisplayFlag_writeTextVertically: CMTextDisplayFlags { 131072 }
public var kCMTextDisplayFlag_fillTextRegion: CMTextDisplayFlags { 262144 }
public var kCMTextDisplayFlag_forcedSubtitlesPresent: CMTextDisplayFlags { 1073741824 }
public var kCMTextDisplayFlag_allSubtitlesForced: CMTextDisplayFlags { 2147483648 }
public var kCMTextDisplayFlag_obeySubtitleFormatting: CMTextDisplayFlags { 536870912 }
public var kCMTextJustification_left_top: CMTextJustificationValue { 0 }
public var kCMTextJustification_centered: CMTextJustificationValue { 1 }
public var kCMTextJustification_bottom_right: CMTextJustificationValue { -1 }
public var kCMAudioFormatDescriptionMask_All: CMAudioFormatDescriptionMask { 15 }
public var kCMAudioFormatDescriptionMask_ChannelLayout: CMAudioFormatDescriptionMask { 4 }
public var kCMAudioFormatDescriptionMask_Extensions: CMAudioFormatDescriptionMask { 8 }
public var kCMAudioFormatDescriptionMask_MagicCookie: CMAudioFormatDescriptionMask { 2 }
public var kCMAudioFormatDescriptionMask_StreamBasicDescription: CMAudioFormatDescriptionMask { 1 }
public var kCMTimeCodeFlag_DropFrame: UInt32 { 1 }
public var kCMTimeCodeFlag_24HourMax: UInt32 { 2 }
public var kCMTimeCodeFlag_NegTimesOK: UInt32 { 4 }
public var kCMMPEG2VideoProfile_HDV_720p30: Int32 { 0x68647631 } // hdv1
public var kCMMPEG2VideoProfile_HDV_1080i60: Int32 { 0x68647632 } // hdv2
public var kCMMPEG2VideoProfile_HDV_1080i50: Int32 { 0x68647633 } // hdv3
public var kCMMPEG2VideoProfile_HDV_720p24: Int32 { 0x68647634 } // hdv4
public var kCMMPEG2VideoProfile_HDV_720p25: Int32 { 0x68647635 } // hdv5
public var kCMMPEG2VideoProfile_HDV_1080p24: Int32 { 0x68647636 } // hdv6
public var kCMMPEG2VideoProfile_HDV_1080p25: Int32 { 0x68647637 } // hdv7
public var kCMMPEG2VideoProfile_HDV_1080p30: Int32 { 0x68647638 } // hdv8
public var kCMMPEG2VideoProfile_HDV_720p60: Int32 { 0x68647639 } // hdv9
public var kCMMPEG2VideoProfile_HDV_720p50: Int32 { 0x68647661 } // hdva
public var kCMMPEG2VideoProfile_XDCAM_HD_1080i60_VBR35: Int32 { 0x78647632 } // xdv2
public var kCMMPEG2VideoProfile_XDCAM_HD_1080i50_VBR35: Int32 { 0x78647633 } // xdv3
public var kCMMPEG2VideoProfile_XDCAM_HD_1080p24_VBR35: Int32 { 0x78647636 } // xdv6
public var kCMMPEG2VideoProfile_XDCAM_HD_1080p25_VBR35: Int32 { 0x78647637 } // xdv7
public var kCMMPEG2VideoProfile_XDCAM_HD_1080p30_VBR35: Int32 { 0x78647638 } // xdv8
public var kCMMPEG2VideoProfile_XDCAM_EX_720p24_VBR35: Int32 { 0x78647634 } // xdv4
public var kCMMPEG2VideoProfile_XDCAM_EX_720p25_VBR35: Int32 { 0x78647635 } // xdv5
public var kCMMPEG2VideoProfile_XDCAM_EX_720p30_VBR35: Int32 { 0x78647631 } // xdv1
public var kCMMPEG2VideoProfile_XDCAM_EX_720p50_VBR35: Int32 { 0x78647661 } // xdva
public var kCMMPEG2VideoProfile_XDCAM_EX_720p60_VBR35: Int32 { 0x78647639 } // xdv9
public var kCMMPEG2VideoProfile_XDCAM_EX_1080i60_VBR35: Int32 { 0x78647662 } // xdvb
public var kCMMPEG2VideoProfile_XDCAM_EX_1080i50_VBR35: Int32 { 0x78647663 } // xdvc
public var kCMMPEG2VideoProfile_XDCAM_EX_1080p24_VBR35: Int32 { 0x78647664 } // xdvd
public var kCMMPEG2VideoProfile_XDCAM_EX_1080p25_VBR35: Int32 { 0x78647665 } // xdve
public var kCMMPEG2VideoProfile_XDCAM_EX_1080p30_VBR35: Int32 { 0x78647666 } // xdvf
public var kCMMPEG2VideoProfile_XDCAM_HD422_720p50_CBR50: Int32 { 0x78643561 } // xd5a
public var kCMMPEG2VideoProfile_XDCAM_HD422_720p60_CBR50: Int32 { 0x78643539 } // xd59
public var kCMMPEG2VideoProfile_XDCAM_HD422_1080i60_CBR50: Int32 { 0x78643562 } // xd5b
public var kCMMPEG2VideoProfile_XDCAM_HD422_1080i50_CBR50: Int32 { 0x78643563 } // xd5c
public var kCMMPEG2VideoProfile_XDCAM_HD422_1080p24_CBR50: Int32 { 0x78643564 } // xd5d
public var kCMMPEG2VideoProfile_XDCAM_HD422_1080p25_CBR50: Int32 { 0x78643565 } // xd5e
public var kCMMPEG2VideoProfile_XDCAM_HD422_1080p30_CBR50: Int32 { 0x78643566 } // xd5f
public var kCMMPEG2VideoProfile_XDCAM_HD_540p: Int32 { 0x78646864 } // xdhd
public var kCMMPEG2VideoProfile_XDCAM_HD422_540p: Int32 { 0x78646832 } // xdh2
public var kCMMPEG2VideoProfile_XDCAM_HD422_720p24_CBR50: Int32 { 0x78643534 } // xd54
public var kCMMPEG2VideoProfile_XDCAM_HD422_720p25_CBR50: Int32 { 0x78643535 } // xd55
public var kCMMPEG2VideoProfile_XDCAM_HD422_720p30_CBR50: Int32 { 0x78643531 } // xd51
public var kCMMPEG2VideoProfile_XF: Int32 { 0x78667a31 } // xfz1
public var kCMTimebaseVeryLongCFTimeInterval: CFTimeInterval { 8073216000 }
public var kCMTimebaseFarFutureCFAbsoluteTime: CFAbsoluteTime { 64092211200 }
public var kCMTaggedBufferGroupFormatType_TaggedBufferGroup: CMTaggedBufferGroupFormatType { 0x74626772 } // tbgr

extension CMSampleBuffer.AttachmentKey {
    public static let cameraIntrinsicMatrix = Self(rawValue: kCMSampleBufferAttachmentKey_CameraIntrinsicMatrix), displayEmptyMediaImmediately = Self(rawValue: kCMSampleBufferAttachmentKey_DisplayEmptyMediaImmediately), drainAfterDecoding = Self(rawValue: kCMSampleBufferAttachmentKey_DrainAfterDecoding)
    public static let droppedFrameReason = Self(rawValue: kCMSampleBufferAttachmentKey_DroppedFrameReason), droppedFrameReasonInfo = Self(rawValue: kCMSampleBufferAttachmentKey_DroppedFrameReasonInfo), emptyMedia = Self(rawValue: kCMSampleBufferAttachmentKey_EmptyMedia)
    public static let endsPreviousSampleDuration = Self(rawValue: kCMSampleBufferAttachmentKey_EndsPreviousSampleDuration), fillDiscontinuitiesWithSilence = Self(rawValue: kCMSampleBufferAttachmentKey_FillDiscontinuitiesWithSilence), forceKeyFrame = Self(rawValue: kCMSampleBufferAttachmentKey_ForceKeyFrame)
    public static let gradualDecoderRefresh = Self(rawValue: kCMSampleBufferAttachmentKey_GradualDecoderRefresh), permanentEmptyMedia = Self(rawValue: kCMSampleBufferAttachmentKey_PermanentEmptyMedia), postNotificationWhenConsumed = Self(rawValue: kCMSampleBufferAttachmentKey_PostNotificationWhenConsumed)
    public static let resetDecoderBeforeDecoding = Self(rawValue: kCMSampleBufferAttachmentKey_ResetDecoderBeforeDecoding), resumeOutput = Self(rawValue: kCMSampleBufferAttachmentKey_ResumeOutput), reverse = Self(rawValue: kCMSampleBufferAttachmentKey_Reverse)
    public static let sampleReferenceByteOffset = Self(rawValue: kCMSampleBufferAttachmentKey_SampleReferenceByteOffset), sampleReferenceURL = Self(rawValue: kCMSampleBufferAttachmentKey_SampleReferenceURL), speedMultiplier = Self(rawValue: kCMSampleBufferAttachmentKey_SpeedMultiplier)
    public static let stillImageLensStabilizationInfo = Self(rawValue: kCMSampleBufferAttachmentKey_StillImageLensStabilizationInfo), transitionID = Self(rawValue: kCMSampleBufferAttachmentKey_TransitionID), trimDurationAtEnd = Self(rawValue: kCMSampleBufferAttachmentKey_TrimDurationAtEnd)
    public static let trimDurationAtStart = Self(rawValue: kCMSampleBufferAttachmentKey_TrimDurationAtStart)
}
extension CMSampleBuffer.PerSampleAttachmentsDictionary.Key {
    public static let audioIndependentSampleDecoderRefreshCount = Self(rawValue: kCMSampleAttachmentKey_AudioIndependentSampleDecoderRefreshCount), dependsOnOthers = Self(rawValue: kCMSampleAttachmentKey_DependsOnOthers), displayImmediately = Self(rawValue: kCMSampleAttachmentKey_DisplayImmediately)
    public static let doNotDisplay = Self(rawValue: kCMSampleAttachmentKey_DoNotDisplay), earlierDisplayTimesAllowed = Self(rawValue: kCMSampleAttachmentKey_EarlierDisplayTimesAllowed), hasRedundantCoding = Self(rawValue: kCMSampleAttachmentKey_HasRedundantCoding)
    public static let hevcStepwiseTemporalSubLayerAccess = Self(rawValue: kCMSampleAttachmentKey_HEVCStepwiseTemporalSubLayerAccess), hevcSyncSampleNALUnitType = Self(rawValue: kCMSampleAttachmentKey_HEVCSyncSampleNALUnitType), hevcTemporalLevelInfo = Self(rawValue: kCMSampleAttachmentKey_HEVCTemporalLevelInfo)
    public static let hevcTemporalSubLayerAccess = Self(rawValue: kCMSampleAttachmentKey_HEVCTemporalSubLayerAccess), isDependedOnByOthers = Self(rawValue: kCMSampleAttachmentKey_IsDependedOnByOthers), notSync = Self(rawValue: kCMSampleAttachmentKey_NotSync)
    public static let partialSync = Self(rawValue: kCMSampleAttachmentKey_PartialSync)
}
extension CMFormatDescription.Extensions.Key {
    public static let alphaChannelMode = Self(rawValue: kCMFormatDescriptionExtension_AlphaChannelMode), alternativeTransferCharacteristics = Self(rawValue: kCMFormatDescriptionExtension_AlternativeTransferCharacteristics), ambientViewingEnvironment = Self(rawValue: kCMFormatDescriptionExtension_AmbientViewingEnvironment)
    public static let auxiliaryTypeInfo = Self(rawValue: kCMFormatDescriptionExtension_AuxiliaryTypeInfo), backgroundColor = Self(rawValue: kCMTextFormatDescriptionExtension_BackgroundColor), bitsPerComponent = Self(rawValue: kCMFormatDescriptionExtension_BitsPerComponent)
    public static let bytesPerRow = Self(rawValue: kCMFormatDescriptionExtension_BytesPerRow), chromaLocationBottomField = Self(rawValue: kCMFormatDescriptionExtension_ChromaLocationBottomField), chromaLocationTopField = Self(rawValue: kCMFormatDescriptionExtension_ChromaLocationTopField)
    public static let cleanAperture = Self(rawValue: kCMFormatDescriptionExtension_CleanAperture), colorPrimaries = Self(rawValue: kCMFormatDescriptionExtension_ColorPrimaries), conformsToMPEG2VideoProfile = Self(rawValue: kCMFormatDescriptionConformsToMPEG2VideoProfile)
    public static let containsAlphaChannel = Self(rawValue: kCMFormatDescriptionExtension_ContainsAlphaChannel), contentLightLevelInfo = Self(rawValue: kCMFormatDescriptionExtension_ContentLightLevelInfo), defaultFontName = Self(rawValue: kCMTextFormatDescriptionExtension_DefaultFontName)
    public static let defaultStyle = Self(rawValue: kCMTextFormatDescriptionExtension_DefaultStyle), defaultTextBox = Self(rawValue: kCMTextFormatDescriptionExtension_DefaultTextBox), depth = Self(rawValue: kCMFormatDescriptionExtension_Depth)
    public static let displayFlags = Self(rawValue: kCMTextFormatDescriptionExtension_DisplayFlags), fieldCount = Self(rawValue: kCMFormatDescriptionExtension_FieldCount), fieldDetail = Self(rawValue: kCMFormatDescriptionExtension_FieldDetail)
    public static let fontTable = Self(rawValue: kCMTextFormatDescriptionExtension_FontTable), formatName = Self(rawValue: kCMFormatDescriptionExtension_FormatName), fullRangeVideo = Self(rawValue: kCMFormatDescriptionExtension_FullRangeVideo)
    public static let gammaLevel = Self(rawValue: kCMFormatDescriptionExtension_GammaLevel), horizontalJustification = Self(rawValue: kCMTextFormatDescriptionExtension_HorizontalJustification), iccProfile = Self(rawValue: kCMFormatDescriptionExtension_ICCProfile)
    public static let masteringDisplayColorVolume = Self(rawValue: kCMFormatDescriptionExtension_MasteringDisplayColorVolume), metadataKeyTable = Self(rawValue: kCMFormatDescriptionExtensionKey_MetadataKeyTable), originalCompressionSettings = Self(rawValue: kCMFormatDescriptionExtension_OriginalCompressionSettings)
    public static let pixelAspectRatio = Self(rawValue: kCMFormatDescriptionExtension_PixelAspectRatio), revisionLevel = Self(rawValue: kCMFormatDescriptionExtension_RevisionLevel), sampleDescriptionExtensionAtoms = Self(rawValue: kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms)
    public static let sourceReferenceName = Self(rawValue: kCMTimeCodeFormatDescriptionExtension_SourceReferenceName), spatialQuality = Self(rawValue: kCMFormatDescriptionExtension_SpatialQuality), temporalQuality = Self(rawValue: kCMFormatDescriptionExtension_TemporalQuality)
    public static let textJustification = Self(rawValue: kCMTextFormatDescriptionExtension_TextJustification), transferFunction = Self(rawValue: kCMFormatDescriptionExtension_TransferFunction), vendor = Self(rawValue: kCMFormatDescriptionExtension_Vendor)
    public static let verbatimISOSampleEntry = Self(rawValue: kCMFormatDescriptionExtension_VerbatimISOSampleEntry), verbatimSampleDescription = Self(rawValue: kCMFormatDescriptionExtension_VerbatimSampleDescription), version = Self(rawValue: kCMFormatDescriptionExtension_Version)
    public static let verticalJustification = Self(rawValue: kCMTextFormatDescriptionExtension_VerticalJustification), yCbCrMatrix = Self(rawValue: kCMFormatDescriptionExtension_YCbCrMatrix), cameraCalibrationDataLensCollection = Self(rawValue: kCMFormatDescriptionExtension_CameraCalibrationDataLensCollection)
    public static let contentColorVolume = Self(rawValue: kCMFormatDescriptionExtension_ContentColorVolume), convertedFromExternalSphericalTags = Self(rawValue: kCMFormatDescriptionExtension_ConvertedFromExternalSphericalTags), hasAdditionalViews = Self(rawValue: kCMFormatDescriptionExtension_HasAdditionalViews)
    public static let hasLeftStereoEyeView = Self(rawValue: kCMFormatDescriptionExtension_HasLeftStereoEyeView), hasRightStereoEyeView = Self(rawValue: kCMFormatDescriptionExtension_HasRightStereoEyeView), heroEye = Self(rawValue: kCMFormatDescriptionExtension_HeroEye)
    public static let horizontalDisparityAdjustment = Self(rawValue: kCMFormatDescriptionExtension_HorizontalDisparityAdjustment), horizontalFieldOfView = Self(rawValue: kCMFormatDescriptionExtension_HorizontalFieldOfView), logTransferFunction = Self(rawValue: kCMFormatDescriptionExtension_LogTransferFunction)
    public static let projectionKind = Self(rawValue: kCMFormatDescriptionExtension_ProjectionKind), protectedContentOriginalFormat = Self(rawValue: kCMFormatDescriptionExtension_ProtectedContentOriginalFormat), stereoCameraBaseline = Self(rawValue: kCMFormatDescriptionExtension_StereoCameraBaseline)
    public static let viewPackingKind = Self(rawValue: kCMFormatDescriptionExtension_ViewPackingKind)
}
extension CMFormatDescription.MediaType {
    public static let audio = Self(rawValue: kCMMediaType_Audio), closedCaption = Self(rawValue: kCMMediaType_ClosedCaption), metadata = Self(rawValue: kCMMediaType_Metadata)
    public static let muxed = Self(rawValue: kCMMediaType_Muxed), subtitle = Self(rawValue: kCMMediaType_Subtitle), text = Self(rawValue: kCMMediaType_Text)
    public static let timeCode = Self(rawValue: kCMMediaType_TimeCode), video = Self(rawValue: kCMMediaType_Video), taggedBufferGroup = Self(rawValue: kCMMediaType_TaggedBufferGroup)
}
extension CMFormatDescription.TimeCode.Flag {
    public static let dropFrame = Self(rawValue: kCMTimeCodeFlag_DropFrame), negTimesOK = Self(rawValue: kCMTimeCodeFlag_NegTimesOK), twentyFourHourMax = Self(rawValue: kCMTimeCodeFlag_24HourMax)
}
extension CMFormatDescription.EqualityMask {
    public static let all = Self(rawValue: kCMAudioFormatDescriptionMask_All), channelLayout = Self(rawValue: kCMAudioFormatDescriptionMask_ChannelLayout), extensions = Self(rawValue: kCMAudioFormatDescriptionMask_Extensions)
    public static let magicCookie = Self(rawValue: kCMAudioFormatDescriptionMask_MagicCookie), streamBasicDescription = Self(rawValue: kCMAudioFormatDescriptionMask_StreamBasicDescription)
}
extension CMFormatDescription.MediaSubType {
    public static let aLaw = Self(rawValue: kAudioFormatALaw), aacAudibleProtected = Self(rawValue: kCMAudioCodecType_AAC_AudibleProtected), aacLCProtected = Self(rawValue: kCMAudioCodecType_AAC_LCProtected)
    public static let ac3 = Self(rawValue: kAudioFormatAC3), aes3 = Self(rawValue: 0x61657333), amr = Self(rawValue: kAudioFormatAMR)
    public static let amr_WB = Self(rawValue: 0x73617762), animation = Self(rawValue: kCMVideoCodecType_Animation), appleIMA4 = Self(rawValue: 0x696d6134)
    public static let appleLossless = Self(rawValue: kAudioFormatAppleLossless), atsc = Self(rawValue: kCMClosedCaptionFormatType_ATSC), audible = Self(rawValue: 0x41554442)
    public static let boxed = Self(rawValue: kCMMetadataFormatType_Boxed), cea608 = Self(rawValue: kCMClosedCaptionFormatType_CEA608), cea708 = Self(rawValue: kCMClosedCaptionFormatType_CEA708)
    public static let cinepak = Self(rawValue: kCMVideoCodecType_Cinepak), counter32 = Self(rawValue: kCMTimeCodeFormatType_Counter32), counter64 = Self(rawValue: kCMTimeCodeFormatType_Counter64)
    public static let dv = Self(rawValue: kCMMuxedStreamType_DV), dvcNTSC = Self(rawValue: kCMVideoCodecType_DVCNTSC), dvcPAL = Self(rawValue: kCMVideoCodecType_DVCPAL)
    public static let dvcPROHD1080i50 = Self(rawValue: kCMVideoCodecType_DVCPROHD1080i50), dvcPROHD1080i60 = Self(rawValue: kCMVideoCodecType_DVCPROHD1080i60), dvcPROHD1080p25 = Self(rawValue: kCMVideoCodecType_DVCPROHD1080p25)
    public static let dvcPROHD1080p30 = Self(rawValue: kCMVideoCodecType_DVCPROHD1080p30), dvcPROHD720p50 = Self(rawValue: kCMVideoCodecType_DVCPROHD720p50), dvcPROHD720p60 = Self(rawValue: kCMVideoCodecType_DVCPROHD720p60)
    public static let dvcPro50NTSC = Self(rawValue: kCMVideoCodecType_DVCPro50NTSC), dvcPro50PAL = Self(rawValue: kCMVideoCodecType_DVCPro50PAL), dvcProPAL = Self(rawValue: kCMVideoCodecType_DVCProPAL)
    public static let dviIntelIMA = Self(rawValue: 0x6d730011), emsg = Self(rawValue: kCMMetadataFormatType_EMSG), enhancedAC3 = Self(rawValue: kAudioFormatEnhancedAC3)
    public static let flac = Self(rawValue: kAudioFormatFLAC), h263 = Self(rawValue: kCMVideoCodecType_H263), h264 = Self(rawValue: kCMVideoCodecType_H264)
    public static let hevc = Self(rawValue: kCMVideoCodecType_HEVC), hevcWithAlpha = Self(rawValue: kCMVideoCodecType_HEVCWithAlpha), iLBC = Self(rawValue: 0x696c6263)
    public static let icy = Self(rawValue: kCMMetadataFormatType_ICY), id3 = Self(rawValue: kCMMetadataFormatType_ID3), iec60958AC3 = Self(rawValue: 0x63616333)
    public static let jpeg = Self(rawValue: kCMVideoCodecType_JPEG), jpeg_OpenDML = Self(rawValue: kCMVideoCodecType_JPEG_OpenDML), linearPCM = Self(rawValue: kAudioFormatLinearPCM)
    public static let mace3 = Self(rawValue: 0x4d414333), mace6 = Self(rawValue: 0x4d414336), microsoftGSM = Self(rawValue: 0x6d730031)
    public static let midiStream = Self(rawValue: 0x6d696469), mobile3GPP = Self(rawValue: 0x74783367), mpeg1System = Self(rawValue: kCMMuxedStreamType_MPEG1System)
    public static let mpeg1Video = Self(rawValue: kCMVideoCodecType_MPEG1Video), mpeg2Program = Self(rawValue: kCMMuxedStreamType_MPEG2Program), mpeg2Transport = Self(rawValue: kCMMuxedStreamType_MPEG2Transport)
    public static let mpeg2Video = Self(rawValue: kCMVideoCodecType_MPEG2Video), mpeg4AAC = Self(rawValue: kAudioFormatMPEG4AAC), mpeg4AAC_ELD = Self(rawValue: 0x61616365)
    public static let mpeg4AAC_ELD_SBR = Self(rawValue: 0x61616366), mpeg4AAC_ELD_V2 = Self(rawValue: 0x61616367), mpeg4AAC_HE = Self(rawValue: kAudioFormatMPEG4AAC_HE)
    public static let mpeg4AAC_HE_V2 = Self(rawValue: kAudioFormatMPEG4AAC_HE_V2), mpeg4AAC_LD = Self(rawValue: 0x6161636c), mpeg4AAC_Spatial = Self(rawValue: 0x61616373)
    public static let mpeg4CELP = Self(rawValue: 0x63656c70), mpeg4HVXC = Self(rawValue: 0x68767863), mpeg4TwinVQ = Self(rawValue: 0x74777671)
    public static let mpeg4Video = Self(rawValue: kCMVideoCodecType_MPEG4Video), mpegD_USAC = Self(rawValue: 0x75736163), mpegLayer1 = Self(rawValue: kAudioFormatMPEGLayer1)
    public static let mpegLayer2 = Self(rawValue: kAudioFormatMPEGLayer2), mpegLayer3 = Self(rawValue: kAudioFormatMPEGLayer3), opus = Self(rawValue: kAudioFormatOpus)
    public static let parameterValueStream = Self(rawValue: 0x61707673), pixelFormat_16BE555 = Self(rawValue: kCMPixelFormat_16BE555), pixelFormat_16BE565 = Self(rawValue: kCMPixelFormat_16BE565)
    public static let pixelFormat_16LE555 = Self(rawValue: kCMPixelFormat_16LE555), pixelFormat_16LE5551 = Self(rawValue: kCMPixelFormat_16LE5551), pixelFormat_16LE565 = Self(rawValue: kCMPixelFormat_16LE565)
    public static let pixelFormat_24RGB = Self(rawValue: kCMPixelFormat_24RGB), pixelFormat_32ARGB = Self(rawValue: kCMPixelFormat_32ARGB), pixelFormat_32BGRA = Self(rawValue: kCMPixelFormat_32BGRA)
    public static let pixelFormat_422YpCbCr10 = Self(rawValue: kCMPixelFormat_422YpCbCr10), pixelFormat_422YpCbCr16 = Self(rawValue: kCMPixelFormat_422YpCbCr16), pixelFormat_422YpCbCr8 = Self(rawValue: kCMVideoCodecType_422YpCbCr8)
    public static let pixelFormat_422YpCbCr8_yuvs = Self(rawValue: kCMPixelFormat_422YpCbCr8_yuvs), pixelFormat_4444YpCbCrA8 = Self(rawValue: kCMPixelFormat_4444YpCbCrA8), pixelFormat_444YpCbCr10 = Self(rawValue: kCMPixelFormat_444YpCbCr10)
    public static let pixelFormat_444YpCbCr8 = Self(rawValue: kCMPixelFormat_444YpCbCr8), pixelFormat_8IndexedGray_WhiteIsZero = Self(rawValue: kCMPixelFormat_8IndexedGray_WhiteIsZero), proRes422 = Self(rawValue: kCMVideoCodecType_AppleProRes422)
    public static let proRes422HQ = Self(rawValue: kCMVideoCodecType_AppleProRes422HQ), proRes422LT = Self(rawValue: kCMVideoCodecType_AppleProRes422LT), proRes422Proxy = Self(rawValue: kCMVideoCodecType_AppleProRes422Proxy)
    public static let proRes4444 = Self(rawValue: kCMVideoCodecType_AppleProRes4444), proRes4444XQ = Self(rawValue: kCMVideoCodecType_AppleProRes4444XQ), proResRAW = Self(rawValue: kCMVideoCodecType_AppleProResRAW)
    public static let proResRAWHQ = Self(rawValue: kCMVideoCodecType_AppleProResRAWHQ), qDesign = Self(rawValue: 0x51444d43), qDesign2 = Self(rawValue: 0x51444d32)
    public static let qt = Self(rawValue: 0x74657874), qualcomm = Self(rawValue: 0x51636c70), sorensonVideo = Self(rawValue: kCMVideoCodecType_SorensonVideo)
    public static let sorensonVideo3 = Self(rawValue: kCMVideoCodecType_SorensonVideo3), timeCode = Self(rawValue: 0x74696d65), timeCode32 = Self(rawValue: kCMTimeCodeFormatType_TimeCode32)
    public static let timeCode64 = Self(rawValue: kCMTimeCodeFormatType_TimeCode64), uLaw = Self(rawValue: kAudioFormatULaw), webVTT = Self(rawValue: kCMSubtitleFormatType_WebVTT)
    public static let embeddedDeviceScreenRecording = Self(rawValue: kCMMuxedStreamType_EmbeddedDeviceScreenRecording), tbgr = Self(rawValue: 0x74626772)
}
extension CMImageDescriptionFlavor {
    public static let isoFamily = Self(rawValue: "ISOFamily"), mobile3GPFamily = Self(rawValue: "3GPFamily"), quickTimeMovie = Self(rawValue: "QuickTimeMovie")
    public static let isoFamilyWithAppleExtensions = Self(rawValue: "ISOFamilyWithAppleExtensions")
}
extension CMSoundDescriptionFlavor {
    public static let isoFamily = Self(rawValue: "ISOFamily"), mobile3GPFamily = Self(rawValue: "3GPFamily"), quickTimeMovie = Self(rawValue: "QuickTimeMovie")
    public static let quickTimeMovieV2 = Self(rawValue: "QuickTimeMovieV2")
}
extension CMFormatDescription.Extensions.Value.AlphaChannelMode {
    public static let premultipliedAlpha = Self(rawValue: kCMFormatDescriptionAlphaChannelMode_PremultipliedAlpha), straightAlpha = Self(rawValue: kCMFormatDescriptionAlphaChannelMode_StraightAlpha)
}
extension CMFormatDescription.Extensions.Value.ChromaLocation {
    public static let bottom = Self(rawValue: kCMFormatDescriptionChromaLocation_Bottom), bottomLeft = Self(rawValue: kCMFormatDescriptionChromaLocation_BottomLeft), center = Self(rawValue: kCMFormatDescriptionChromaLocation_Center)
    public static let dv420 = Self(rawValue: kCMFormatDescriptionChromaLocation_DV420), left = Self(rawValue: kCMFormatDescriptionChromaLocation_Left), top = Self(rawValue: kCMFormatDescriptionChromaLocation_Top)
    public static let topLeft = Self(rawValue: kCMFormatDescriptionChromaLocation_TopLeft)
}
extension CMFormatDescription.Extensions.Value.ColorPrimaries {
    public static let dci_P3 = Self(rawValue: kCMFormatDescriptionColorPrimaries_DCI_P3), ebu_3213 = Self(rawValue: kCMFormatDescriptionColorPrimaries_EBU_3213), itu_R_2020 = Self(rawValue: kCMFormatDescriptionColorPrimaries_ITU_R_2020)
    public static let itu_R_709_2 = Self(rawValue: kCMFormatDescriptionColorPrimaries_ITU_R_709_2), p22 = Self(rawValue: kCMFormatDescriptionColorPrimaries_P22), p3_D65 = Self(rawValue: kCMFormatDescriptionColorPrimaries_P3_D65)
    public static let smpte_C = Self(rawValue: kCMFormatDescriptionColorPrimaries_SMPTE_C)
}
extension CMFormatDescription.Extensions.Value.FieldDetail {
    public static let spatialFirstLineEarly = Self(rawValue: kCMFormatDescriptionFieldDetail_SpatialFirstLineEarly), spatialFirstLineLate = Self(rawValue: kCMFormatDescriptionFieldDetail_SpatialFirstLineLate), temporalBottomFirst = Self(rawValue: kCMFormatDescriptionFieldDetail_TemporalBottomFirst)
    public static let temporalTopFirst = Self(rawValue: kCMFormatDescriptionFieldDetail_TemporalTopFirst)
}
extension CMFormatDescription.Extensions.Value.MPEG2VideoProfile {
    public static let hdv_1080i50 = Self(rawValue: kCMMPEG2VideoProfile_HDV_1080i50), hdv_1080i60 = Self(rawValue: kCMMPEG2VideoProfile_HDV_1080i60), hdv_1080p24 = Self(rawValue: kCMMPEG2VideoProfile_HDV_1080p24)
    public static let hdv_1080p25 = Self(rawValue: kCMMPEG2VideoProfile_HDV_1080p25), hdv_1080p30 = Self(rawValue: kCMMPEG2VideoProfile_HDV_1080p30), hdv_720p24 = Self(rawValue: kCMMPEG2VideoProfile_HDV_720p24)
    public static let hdv_720p25 = Self(rawValue: kCMMPEG2VideoProfile_HDV_720p25), hdv_720p30 = Self(rawValue: kCMMPEG2VideoProfile_HDV_720p30), hdv_720p50 = Self(rawValue: kCMMPEG2VideoProfile_HDV_720p50)
    public static let hdv_720p60 = Self(rawValue: kCMMPEG2VideoProfile_HDV_720p60), xdcam_EX_1080i50_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_1080i50_VBR35), xdcam_EX_1080i60_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_1080i60_VBR35)
    public static let xdcam_EX_1080p24_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_1080p24_VBR35), xdcam_EX_1080p25_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_1080p25_VBR35), xdcam_EX_1080p30_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_1080p30_VBR35)
    public static let xdcam_EX_720p24_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_720p24_VBR35), xdcam_EX_720p25_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_720p25_VBR35), xdcam_EX_720p30_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_720p30_VBR35)
    public static let xdcam_EX_720p50_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_720p50_VBR35), xdcam_EX_720p60_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_EX_720p60_VBR35), xdcam_HD422_1080i50_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_1080i50_CBR50)
    public static let xdcam_HD422_1080i60_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_1080i60_CBR50), xdcam_HD422_1080p24_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_1080p24_CBR50), xdcam_HD422_1080p25_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_1080p25_CBR50)
    public static let xdcam_HD422_1080p30_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_1080p30_CBR50), xdcam_HD422_540p = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_540p), xdcam_HD422_720p24_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_720p24_CBR50)
    public static let xdcam_HD422_720p25_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_720p25_CBR50), xdcam_HD422_720p30_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_720p30_CBR50), xdcam_HD422_720p50_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_720p50_CBR50)
    public static let xdcam_HD422_720p60_CBR50 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD422_720p60_CBR50), xdcam_HD_1080i50_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD_1080i50_VBR35), xdcam_HD_1080i60_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD_1080i60_VBR35)
    public static let xdcam_HD_1080p24_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD_1080p24_VBR35), xdcam_HD_1080p25_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD_1080p25_VBR35), xdcam_HD_1080p30_VBR35 = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD_1080p30_VBR35)
    public static let xdcam_HD_540p = Self(rawValue: kCMMPEG2VideoProfile_XDCAM_HD_540p), xf = Self(rawValue: kCMMPEG2VideoProfile_XF)
}
extension CMFormatDescription.Extensions.Value.ProjectionKind {
    public static let appleImmersiveVideo = Self(rawValue: kCMFormatDescriptionProjectionKind_AppleImmersiveVideo), equirectangular = Self(rawValue: kCMFormatDescriptionProjectionKind_Equirectangular), halfEquirectangular = Self(rawValue: kCMFormatDescriptionProjectionKind_HalfEquirectangular)
    public static let parametricImmersive = Self(rawValue: kCMFormatDescriptionProjectionKind_ParametricImmersive), rectilinear = Self(rawValue: kCMFormatDescriptionProjectionKind_Rectilinear)
}
extension CMFormatDescription.Extensions.Value.TextDisplayFlags {
    public static let allSubtitlesForced = Self(rawValue: kCMTextDisplayFlag_allSubtitlesForced), continuousKaraoke = Self(rawValue: kCMTextDisplayFlag_continuousKaraoke), fillTextRegion = Self(rawValue: kCMTextDisplayFlag_fillTextRegion)
    public static let forcedSubtitlesPresent = Self(rawValue: kCMTextDisplayFlag_forcedSubtitlesPresent), obeySubtitleFormatting = Self(rawValue: kCMTextDisplayFlag_obeySubtitleFormatting), scrollDirectionMask = Self(rawValue: kCMTextDisplayFlag_scrollDirectionMask)
    public static let scrollDirection_bottomToTop = Self(rawValue: kCMTextDisplayFlag_scrollDirection_bottomToTop), scrollDirection_leftToRight = Self(rawValue: kCMTextDisplayFlag_scrollDirection_leftToRight), scrollDirection_rightToLeft = Self(rawValue: kCMTextDisplayFlag_scrollDirection_rightToLeft)
    public static let scrollDirection_topToBottom = Self(rawValue: kCMTextDisplayFlag_scrollDirection_topToBottom), scrollIn = Self(rawValue: kCMTextDisplayFlag_scrollIn), scrollOut = Self(rawValue: kCMTextDisplayFlag_scrollOut)
    public static let writeTextVertically = Self(rawValue: kCMTextDisplayFlag_writeTextVertically)
}
extension CMFormatDescription.Extensions.Value.TextJustification {
    public static let bottom = Self(rawValue: -1), centered = Self(rawValue: 1), left = Self(rawValue: 0)
    public static let right = Self(rawValue: -1), top = Self(rawValue: 0)
}
extension CMFormatDescription.Extensions.Value.TransferFunction {
    public static let itu_R_2020 = Self(rawValue: kCMFormatDescriptionTransferFunction_ITU_R_2020), itu_R_2100_HLG = Self(rawValue: kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG), itu_R_709_2 = Self(rawValue: kCMFormatDescriptionTransferFunction_ITU_R_709_2)
    public static let linear = Self(rawValue: kCMFormatDescriptionTransferFunction_Linear), sRGB = Self(rawValue: kCMFormatDescriptionTransferFunction_sRGB), smpte_240M_1995 = Self(rawValue: kCMFormatDescriptionTransferFunction_SMPTE_240M_1995)
    public static let smpte_ST_2084_PQ = Self(rawValue: kCMFormatDescriptionTransferFunction_SMPTE_ST_2084_PQ), smpte_ST_428_1 = Self(rawValue: kCMFormatDescriptionTransferFunction_SMPTE_ST_428_1), useGamma = Self(rawValue: kCMFormatDescriptionTransferFunction_UseGamma)
}
extension CMFormatDescription.Extensions.Value.Vendor {
    public static let apple = Self(rawValue: kCMFormatDescriptionVendor_Apple)
}
extension CMFormatDescription.Extensions.Value.ViewPackingKind {
    public static let overUnder = Self(rawValue: kCMFormatDescriptionViewPackingKind_OverUnder), sideBySide = Self(rawValue: kCMFormatDescriptionViewPackingKind_SideBySide)
}
extension CMFormatDescription.Extensions.Value.YCbCrMatrix {
    public static let itu_R_2020 = Self(rawValue: kCMFormatDescriptionYCbCrMatrix_ITU_R_2020), itu_R_601_4 = Self(rawValue: kCMFormatDescriptionYCbCrMatrix_ITU_R_601_4), itu_R_709_2 = Self(rawValue: kCMFormatDescriptionYCbCrMatrix_ITU_R_709_2)
    public static let smpted_240M_1995 = Self(rawValue: kCMFormatDescriptionYCbCrMatrix_SMPTE_240M_1995)
}
extension CMFormatDescription.Extensions.Value.HeroEye {
    public static let left = Self(rawValue: kCMFormatDescriptionHeroEye_Left), right = Self(rawValue: kCMFormatDescriptionHeroEye_Right)
}
extension CMFormatDescription.Extensions.Value.LogTransferFunction {
    public static let appleLog = Self(rawValue: kCMFormatDescriptionLogTransferFunction_AppleLog), appleLog2 = Self(rawValue: kCMFormatDescriptionLogTransferFunction_AppleLog2)
}
