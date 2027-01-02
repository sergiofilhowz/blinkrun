// Numbers that Core Text has names for, as an iPhone has them: the tags of tables, what features of a font are set to, and what the tables hold.

// MARK: The tables of a font, by their tags

public let kCTFontTableBASE = 1111577413, kCTFontTableCFF = 1128678944, kCTFontTableDSIG = 1146308935, kCTFontTableEBDT = 1161970772
public let kCTFontTableEBLC = 1161972803, kCTFontTableEBSC = 1161974595, kCTFontTableGDEF = 1195656518, kCTFontTableGPOS = 1196445523
public let kCTFontTableGSUB = 1196643650, kCTFontTableJSTF = 1246975046, kCTFontTableLTSH = 1280594760, kCTFontTableOS2 = 1330851634
public let kCTFontTablePCLT = 1346587732, kCTFontTableVDMX = 1447316824, kCTFontTableVORG = 1448038983, kCTFontTableZapf = 1516335206
public let kCTFontTableAcnt = 1633906292, kCTFontTableAvar = 1635148146, kCTFontTableBdat = 1650745716, kCTFontTableBhed = 1651008868
public let kCTFontTableBloc = 1651273571, kCTFontTableBsln = 1651731566, kCTFontTableCmap = 1668112752, kCTFontTableCvar = 1668702578
public let kCTFontTableCvt = 1668707360, kCTFontTableFdsc = 1717859171, kCTFontTableFeat = 1717920116, kCTFontTableFmtx = 1718449272
public let kCTFontTableFpgm = 1718642541, kCTFontTableFvar = 1719034226, kCTFontTableGasp = 1734439792, kCTFontTableGlyf = 1735162214
public let kCTFontTableGvar = 1735811442, kCTFontTableHdmx = 1751412088, kCTFontTableHead = 1751474532, kCTFontTableHhea = 1751672161
public let kCTFontTableHmtx = 1752003704, kCTFontTableHsty = 1752396921, kCTFontTableJust = 1786082164, kCTFontTableKern = 1801810542
public let kCTFontTableKerx = 1801810552, kCTFontTableLcar = 1818452338, kCTFontTableLoca = 1819239265, kCTFontTableMaxp = 1835104368
public let kCTFontTableMort = 1836020340, kCTFontTableMorx = 1836020344, kCTFontTableName = 1851878757, kCTFontTableOpbd = 1869636196
public let kCTFontTablePost = 1886352244, kCTFontTablePrep = 1886545264, kCTFontTableProp = 1886547824, kCTFontTableSbit = 1935829364
public let kCTFontTableSbix = 1935829368, kCTFontTableTrak = 1953653099, kCTFontTableVhea = 1986553185, kCTFontTableVmtx = 1986884728
public let kCTFontTableAnkr = 1634626418, kCTFontTableLtag = 1819566439, kCTFontTableMATH = 1296127048, kCTFontTableCBDT = 1128416340
public let kCTFontTableCBLC = 1128418371, kCTFontTableCFF2 = 1128678962, kCTFontTableCOLR = 1129270354, kCTFontTableCPAL = 1129333068
public let kCTFontTableCidg = 1667851367, kCTFontTableFond = 1718578788, kCTFontTableHVAR = 1213612370, kCTFontTableMERG = 1296388679
public let kCTFontTableMVAR = 1297498450, kCTFontTableMeta = 1835365473, kCTFontTableSTAT = 1398030676, kCTFontTableSVG = 1398163232
public let kCTFontTableVVAR = 1448493394, kCTFontTableXref = 2020762982

// MARK: Who of those that have fonts comes first

public let kCTFontPrioritySystem = 10000, kCTFontPriorityNetwork = 20000, kCTFontPriorityComputer = 30000, kCTFontPriorityUser = 40000
public let kCTFontPriorityDynamic = 50000, kCTFontPriorityProcess = 60000

// MARK: Others of Core Text

public let kCTFontClassMaskShift = 28, kCTWritingDirectionEmbedding = 0, kCTWritingDirectionOverride = 2

// MARK: Versions of Core Text

public let kCTVersionNumber10_10: Int32 = 458752, kCTVersionNumber10_11: Int32 = 524288, kCTVersionNumber10_12: Int32 = 589824
public let kCTVersionNumber10_13: Int32 = 655360, kCTVersionNumber10_14: Int32 = 720896, kCTVersionNumber10_15: Int32 = 786432
public let kCTVersionNumber10_5_2: Int32 = 131073, kCTVersionNumber10_5_3: Int32 = 131074, kCTVersionNumber10_5_5: Int32 = 131075
public let kCTVersionNumber10_5: Int32 = 131072, kCTVersionNumber10_6: Int32 = 196608, kCTVersionNumber10_7: Int32 = 262144
public let kCTVersionNumber10_8: Int32 = 327680, kCTVersionNumber10_9: Int32 = 393216, kCTVersionNumber11_0: Int32 = 851968

// MARK: What a kind of feature can be set to (SFNTLayoutTypes)

public let kAbbrevSquaredLigaturesOffSelector = 15, kAbbrevSquaredLigaturesOnSelector = 14, kAlternateHorizKanaOffSelector = 1
public let kAlternateHorizKanaOnSelector = 0, kAlternateVertKanaOffSelector = 3, kAlternateVertKanaOnSelector = 2, kAsteriskToMultiplyOffSelector = 3
public let kAsteriskToMultiplyOnSelector = 2, kBoxAnnotationSelector = 1, kCJKItalicRomanOffSelector = 3, kCJKItalicRomanOnSelector = 2
public let kCJKItalicRomanSelector = 1, kCJKSymbolAltFiveSelector = 5, kCJKSymbolAltFourSelector = 4, kCJKSymbolAltOneSelector = 1
public let kCJKSymbolAltThreeSelector = 3, kCJKSymbolAltTwoSelector = 2, kCJKVerticalRomanCenteredSelector = 0, kCJKVerticalRomanHBaselineSelector = 1
public let kCanonicalCompositionOffSelector = 1, kCanonicalCompositionOnSelector = 0, kCircleAnnotationSelector = 3, kCompatibilityCompositionOffSelector = 3
public let kCompatibilityCompositionOnSelector = 2, kCursiveSelector = 2, kDecomposeDiacriticsSelector = 2, kDecorativeBordersSelector = 4
public let kDesignLevel1Selector = 0, kDesignLevel2Selector = 1, kDesignLevel3Selector = 2, kDesignLevel4Selector = 3, kDesignLevel5Selector = 4
public let kDiamondAnnotationSelector = 8, kDingbatsSelector = 1, kDiphthongLigaturesOffSelector = 11, kDiphthongLigaturesOnSelector = 10
public let kExpertCharactersSelector = 10, kExponentsOffSelector = 9, kExponentsOnSelector = 8, kFleuronsSelector = 3, kFormInterrobangOffSelector = 7
public let kFormInterrobangOnSelector = 6, kFullWidthIdeographsSelector = 0, kFullWidthKanaSelector = 0, kHalfWidthIdeographsSelector = 2
public let kHanjaToHangulAltOneSelector = 7, kHanjaToHangulAltThreeSelector = 9, kHanjaToHangulAltTwoSelector = 8, kHanjaToHangulSelector = 1
public let kHideDiacriticsSelector = 1, kHiraganaToKatakanaSelector = 2, kHojoCharactersSelector = 12, kHyphenToEnDashOffSelector = 3
public let kHyphenToEnDashOnSelector = 2, kHyphenToMinusOffSelector = 1, kHyphenToMinusOnSelector = 0, kHyphensToEmDashOffSelector = 1
public let kHyphensToEmDashOnSelector = 0, kIdeographicAltFiveSelector = 5, kIdeographicAltFourSelector = 4, kIdeographicAltOneSelector = 1
public let kIdeographicAltThreeSelector = 3, kIdeographicAltTwoSelector = 2, kInequalityLigaturesOffSelector = 7, kInequalityLigaturesOnSelector = 6
public let kInternationalSymbolsSelector = 5, kInvertedBoxAnnotationSelector = 9, kInvertedCircleAnnotationSelector = 4
public let kInvertedRoundedBoxAnnotationSelector = 10, kJIS1978CharactersSelector = 2, kJIS1983CharactersSelector = 3, kJIS1990CharactersSelector = 4
public let kJIS2004CharactersSelector = 11, kKanaToRomanizationSelector = 4, kKatakanaToHiraganaSelector = 3, kLastFeatureType = -1
public let kLineFinalSwashesOffSelector = 7, kLineFinalSwashesOnSelector = 6, kLineInitialSwashesOffSelector = 5, kLineInitialSwashesOnSelector = 4
public let kLinguisticRearrangementOffSelector = 1, kLinguisticRearrangementOnSelector = 0, kLogosOffSelector = 7, kLogosOnSelector = 6
public let kMathSymbolsSelector = 6, kNLCCharactersSelector = 13, kNoAlternatesSelector = 0, kNoAnnotationSelector = 0, kNoCJKItalicRomanSelector = 0
public let kNoCJKSymbolAlternativesSelector = 0, kNoIdeographicAlternativesSelector = 0, kNoOrnamentsSelector = 0, kNoRubyKanaSelector = 0
public let kNoTransliterationSelector = 0, kNonFinalSwashesOffSelector = 9, kNonFinalSwashesOnSelector = 8, kParenthesisAnnotationSelector = 5
public let kPartiallyConnectedSelector = 1, kPeriodAnnotationSelector = 6, kPeriodsToEllipsisOffSelector = 11, kPeriodsToEllipsisOnSelector = 10
public let kPiCharactersSelector = 2, kPreventOverlapOffSelector = 1, kPreventOverlapOnSelector = 0, kProportionalIdeographsSelector = 1
public let kProportionalKanaSelector = 1, kRebusPicturesOffSelector = 9, kRebusPicturesOnSelector = 8, kRomanNumeralAnnotationSelector = 7
public let kRomanizationToHiraganaSelector = 5, kRomanizationToKatakanaSelector = 6, kRoundedBoxAnnotationSelector = 2, kRubyKanaOffSelector = 3
public let kRubyKanaOnSelector = 2, kRubyKanaSelector = 1, kShowDiacriticsSelector = 0, kSlashToDivideOffSelector = 5, kSlashToDivideOnSelector = 4
public let kSmartQuotesOffSelector = 9, kSmartQuotesOnSelector = 8, kSquaredLigaturesOffSelector = 13, kSquaredLigaturesOnSelector = 12
public let kSymbolLigaturesOffSelector = 17, kSymbolLigaturesOnSelector = 16, kTraditionalAltFiveSelector = 9, kTraditionalAltFourSelector = 8
public let kTraditionalAltOneSelector = 5, kTraditionalAltThreeSelector = 7, kTraditionalAltTwoSelector = 6, kTraditionalNamesCharactersSelector = 14
public let kTranscodingCompositionOffSelector = 5, kTranscodingCompositionOnSelector = 4, kUnconnectedSelector = 0, kWordFinalSwashesOffSelector = 3
public let kWordFinalSwashesOnSelector = 2, kWordInitialSwashesOffSelector = 1, kWordInitialSwashesOnSelector = 0

// MARK: Who a name in a font is for: platform, script, language and what it is the name of (SFNTTypes)

public let kFontAlbanianLanguage = 36, kFontAmharicLanguage = 85, kFontAmharicScript = 28, kFontArabicLanguage = 12, kFontArabicScript = 4
public let kFontArmenianLanguage = 51, kFontArmenianScript = 24, kFontAssameseLanguage = 68, kFontAymaraLanguage = 134, kFontAzerbaijanArLanguage = 50
public let kFontAzerbaijaniLanguage = 49, kFontBasqueLanguage = 129, kFontBengaliLanguage = 67, kFontBengaliScript = 13, kFontBulgarianLanguage = 44
public let kFontBurmeseLanguage = 77, kFontBurmeseScript = 19, kFontByelorussianLanguage = 46, kFontCatalanLanguage = 130, kFontChewaLanguage = 92
public let kFontChineseScript = 2, kFontCopyrightName = 0, kFontCroatianLanguage = 18, kFontCustom16BitScript = 2, kFontCustom816BitScript = 1
public let kFontCustom8BitScript = 0, kFontCustomPlatform = 4, kFontCyrillicScript = 7, kFontCzechLanguage = 38, kFontDanishLanguage = 7
public let kFontDescriptionName = 10, kFontDesignerName = 9, kFontDesignerURLName = 12, kFontDevanagariScript = 9, kFontDutchLanguage = 4
public let kFontDzongkhaLanguage = 137, kFontEastEuropeanRomanScript = 29, kFontEnglishLanguage = 0, kFontEsperantoLanguage = 94, kFontEstonianLanguage = 27
public let kFontEthiopicScript = 28, kFontExtendedArabicScript = 31, kFontFaeroeseLanguage = 30, kFontFamilyName = 1, kFontFarsiLanguage = 31
public let kFontFinnishLanguage = 13, kFontFlemishLanguage = 34, kFontFrenchLanguage = 1, kFontFullName = 4, kFontGallaLanguage = 87, kFontGeezScript = 28
public let kFontGeorgianLanguage = 52, kFontGeorgianScript = 23, kFontGermanLanguage = 2, kFontGreekLanguage = 14, kFontGreekScript = 6
public let kFontGuaraniLanguage = 133, kFontGujaratiLanguage = 69, kFontGujaratiScript = 11, kFontGurmukhiScript = 10, kFontHebrewLanguage = 10
public let kFontHebrewScript = 5, kFontHindiLanguage = 21, kFontHungarianLanguage = 26, kFontISO10646_1993Semantics = 2, kFontIcelandicLanguage = 15
public let kFontIndonesianLanguage = 81, kFontIrishLanguage = 35, kFontItalianLanguage = 3, kFontJapaneseLanguage = 11, kFontJapaneseScript = 1
public let kFontJavaneseRomLanguage = 138, kFontKannadaLanguage = 73, kFontKannadaScript = 16, kFontKashmiriLanguage = 61, kFontKazakhLanguage = 48
public let kFontKhmerLanguage = 78, kFontKhmerScript = 20, kFontKirghizLanguage = 54, kFontKoreanLanguage = 23, kFontKoreanScript = 3
public let kFontKurdishLanguage = 60, kFontLaoLanguage = 79, kFontLaotianScript = 22, kFontLappishLanguage = 29, kFontLastReservedName = 255
public let kFontLatinLanguage = 131, kFontLatvianLanguage = 28, kFontLettishLanguage = 28, kFontLicenseDescriptionName = 13, kFontLicenseInfoURLName = 14
public let kFontLithuanianLanguage = 24, kFontMacCompatibleFullName = 18, kFontMacedonianLanguage = 43, kFontMacintoshPlatform = 1, kFontMalagasyLanguage = 93
public let kFontMalayArabicLanguage = 84, kFontMalayRomanLanguage = 83, kFontMalayalamLanguage = 72, kFontMalayalamScript = 17, kFontMalteseLanguage = 16
public let kFontManufacturerName = 8, kFontMarathiLanguage = 66, kFontMicrosoftPlatform = 3, kFontMicrosoftStandardScript = 1, kFontMicrosoftSymbolScript = 0
public let kFontMicrosoftUCS4Script = 10, kFontMoldavianLanguage = 53, kFontMongolianCyrLanguage = 58, kFontMongolianLanguage = 57, kFontMongolianScript = 27
public let kFontNepaliLanguage = 64, kFontNoLanguageCode: UInt32 = 4294967295, kFontNoNameCode: UInt32 = 4294967295, kFontNoPlatformCode: UInt32 = 4294967295
public let kFontNoScriptCode: UInt32 = 4294967295, kFontNorwegianLanguage = 9, kFontOriyaLanguage = 71, kFontOriyaScript = 12, kFontOromoLanguage = 87
public let kFontPashtoLanguage = 59, kFontPersianLanguage = 31, kFontPolishLanguage = 25, kFontPortugueseLanguage = 8, kFontPostScriptCIDName = 20
public let kFontPostscriptName = 6, kFontPreferredFamilyName = 16, kFontPreferredSubfamilyName = 17, kFontPunjabiLanguage = 70, kFontQuechuaLanguage = 132
public let kFontRSymbolScript = 8, kFontReservedPlatform = 2, kFontRomanScript = 0, kFontRomanianLanguage = 37, kFontRuandaLanguage = 90
public let kFontRundiLanguage = 91, kFontRussian = 7, kFontRussianLanguage = 32, kFontSaamiskLanguage = 29, kFontSampleTextName = 19
public let kFontSanskritLanguage = 65, kFontSerbianLanguage = 42, kFontSimpChineseLanguage = 33, kFontSimpleChineseScript = 25, kFontSindhiLanguage = 62
public let kFontSindhiScript = 31, kFontSinhaleseLanguage = 76, kFontSinhaleseScript = 18, kFontSlavicScript = 29, kFontSlovakLanguage = 39
public let kFontSlovenianLanguage = 40, kFontSomaliLanguage = 88, kFontSpanishLanguage = 6, kFontStyleName = 2, kFontSundaneseRomLanguage = 139
public let kFontSwahiliLanguage = 89, kFontSwedishLanguage = 5, kFontTagalogLanguage = 82, kFontTajikiLanguage = 55, kFontTamilLanguage = 74
public let kFontTamilScript = 14, kFontTatarLanguage = 135, kFontTeluguLanguage = 75, kFontTeluguScript = 15, kFontThaiLanguage = 22, kFontThaiScript = 21
public let kFontTibetanLanguage = 63, kFontTibetanScript = 26, kFontTigrinyaLanguage = 86, kFontTradChineseLanguage = 19, kFontTrademarkName = 7
public let kFontTraditionalChineseScript = 2, kFontTurkishLanguage = 17, kFontTurkmenLanguage = 56, kFontUighurLanguage = 136, kFontUkrainianLanguage = 45
public let kFontUnicodeDefaultSemantics = 0, kFontUnicodePlatform = 0, kFontUnicodeV1_1Semantics = 1, kFontUnicodeV2_0BMPOnlySemantics = 3
public let kFontUnicodeV2_0FullCoverageSemantics = 4, kFontUnicodeV4_0VariationSequenceSemantics = 5, kFontUnicode_FullRepertoire = 6
public let kFontUninterpretedScript = 32, kFontUniqueName = 3, kFontUrduLanguage = 20, kFontUzbekLanguage = 47, kFontVendorURLName = 11, kFontVersionName = 5
public let kFontVietnameseLanguage = 80, kFontVietnameseScript = 30, kFontWelshLanguage = 128, kFontYiddishLanguage = 41

// MARK: What is in the tables for layout (SFNTLayoutTypes)

public let ATSFONTREF_DEFINED: Int32 = 1, kBSLNIdeographicHighBaseline = 5, kKERXDescending = 268435456, kKERXValuesAreLong = 1, kLTAGCurrentVersion = 1
public let kMORXCoverLogicalOrder = 268435456, kSTKCrossStreamReset = 8192, cmapFontTableTag = 1668112752, descriptorFontTableTag = 1717859171
public let featureFontTableTag = 1717920116, kANKRCurrentVersion = 0, kBSLNControlPointFormatNoMap = 2, kBSLNControlPointFormatWithMap = 3
public let kBSLNCurrentVersion = 65536, kBSLNDistanceFormatNoMap = 0, kBSLNDistanceFormatWithMap = 1, kBSLNHangingBaseline = 3
public let kBSLNIdeographicCenterBaseline = 1, kBSLNIdeographicLowBaseline = 2, kBSLNLastBaseline = 31, kBSLNMathBaseline = 4, kBSLNNoBaseline = 255
public let kBSLNNoBaselineOverride = 255, kBSLNNumBaselineClasses = 32, kBSLNRomanBaseline = 0, kBSLNTag = 1651731566, kJUSTCurrentVersion = 65536
public let kJUSTKashidaPriority = 0, kJUSTLetterPriority = 2, kJUSTNullPriority = 3, kJUSTOverrideLimits = 16384, kJUSTOverridePriority = 32768
public let kJUSTOverrideUnlimited = 8192, kJUSTPriorityCount = 4, kJUSTPriorityMask = 3, kJUSTSpacePriority = 1, kJUSTStandardFormat = 0, kJUSTTag = 1786082164
public let kJUSTUnlimited = 4096, kJUSTnoGlyphcode = 65535, kJUSTpcConditionalAddAction = 2, kJUSTpcDecompositionAction = 0, kJUSTpcDuctilityAction = 4
public let kJUSTpcGlyphRepeatAddAction = 5, kJUSTpcGlyphStretchAction = 3, kJUSTpcUnconditionalAddAction = 1, kKERNCrossStream = 16384
public let kKERNCrossStreamResetNote = 2, kKERNCurrentVersion = 65536, kKERNFormatMask = 255, kKERNIndexArray = 3, kKERNLineEndKerning = 2, kKERNLineStart = 1
public let kKERNNoCrossKerning = 4, kKERNNoStakeNote = 1, kKERNNotApplied = 1, kKERNNotesRequested = 8, kKERNOrderedList = 0, kKERNResetCrossStream = 32768
public let kKERNSimpleArray = 2, kKERNStateTable = 1, kKERNTag = 1801810542, kKERNUnusedBits = 7936, kKERNVariation = 8192, kKERNVertical = 32768
public let kKERXActionOffsetMask: UInt32 = 16777215, kKERXActionTypeAnchorPoints: UInt32 = 1073741824, kKERXActionTypeControlPoints: UInt32 = 0
public let kKERXActionTypeCoordinates: UInt32 = 2147483648, kKERXActionTypeMask: UInt32 = 3221225472, kKERXControlPoint = 4, kKERXCrossStream = 1073741824
public let kKERXCrossStreamResetNote = 2, kKERXCurrentVersion = 131072, kKERXFormatMask = 255, kKERXIndexArray = 6, kKERXLineEndKerning = 2, kKERXLineStart = 1
public let kKERXNoCrossKerning = 4, kKERXNoStakeNote = 1, kKERXNotApplied = 1, kKERXNotesRequested = 8, kKERXOrderedList = 0, kKERXResetCrossStream = 32768
public let kKERXSimpleArray = 2, kKERXStateTable = 1, kKERXTag = 1801810552, kKERXUnusedBits = 268435200, kKERXUnusedFlags: UInt32 = 1056964608
public let kKERXVariation = 536870912, kKERXVertical = -2147483648, kLCARCtlPointFormat = 1, kLCARCurrentVersion = 65536, kLCARLinearFormat = 0
public let kLCARTag = 1818452338, kMORTContextualType = 1, kMORTCoverDescending = 16384, kMORTCoverIgnoreVertical = 8192, kMORTCoverTypeMask = 15
public let kMORTCoverVertical = 32768, kMORTCurrInsertBefore = 2048, kMORTCurrInsertCountMask = 992, kMORTCurrInsertCountShift = 5
public let kMORTCurrInsertKashidaLike = 8192, kMORTCurrJustTableCountMask = 127, kMORTCurrJustTableCountShift = 0, kMORTCurrentVersion = 65536
public let kMORTDoInsertionsBefore = 128, kMORTInsertionType = 5, kMORTInsertionsCountMask = 63, kMORTIsSplitVowelPiece = 64
public let kMORTLigFormOffsetMask = 1073741823, kMORTLigFormOffsetShift = 2, kMORTLigLastAction = -2147483648, kMORTLigStoreLigature = 1073741824
public let kMORTLigatureType = 2, kMORTMarkInsertBefore = 1024, kMORTMarkInsertCountMask = 31, kMORTMarkInsertCountShift = 0, kMORTMarkInsertKashidaLike = 4096
public let kMORTMarkJustTableCountMask = 16256, kMORTMarkJustTableCountShift = 7, kMORTRearrangementType = 0, kMORTSwashType = 4, kMORTTag = 1836020340
public let kMORTraCDx = 6, kMORTraCDxA = 8, kMORTraCDxAB = 12, kMORTraCDxBA = 13, kMORTraDCx = 7, kMORTraDCxA = 9, kMORTraDCxAB = 14, kMORTraDCxBA = 15
public let kMORTraDx = 2, kMORTraDxA = 3, kMORTraDxAB = 10, kMORTraDxBA = 11, kMORTraNoAction = 0, kMORTraxA = 1, kMORTraxAB = 4, kMORTraxBA = 5
public let kMORXCoverDescending = 1073741824, kMORXCoverIgnoreVertical = 536870912, kMORXCoverTypeMask = 255, kMORXCoverVertical = -2147483648
public let kMORXCurrentVersion = 131072, kMORXTag = 1836020344, kOPBDControlPointFormat = 1, kOPBDCurrentVersion = 65536, kOPBDDistanceFormat = 0
public let kOPBDTag = 1869636196, kPROPALDirectionClass = 2, kPROPANDirectionClass = 6, kPROPBNDirectionClass = 19, kPROPCSDirectionClass = 7
public let kPROPCanHangLTMask = 16384, kPROPCanHangRBMask = 8192, kPROPCurrentVersion = 196608, kPROPDirectionMask = 31, kPROPENDirectionClass = 3
public let kPROPESDirectionClass = 4, kPROPETDirectionClass = 5, kPROPIsFloaterMask = 32768, kPROPLDirectionClass = 0, kPROPLREDirectionClass = 13
public let kPROPLRODirectionClass = 14, kPROPNSMDirectionClass = 18, kPROPNumDirectionClasses = 20, kPROPONDirectionClass = 11, kPROPPDFDirectionClass = 17
public let kPROPPSDirectionClass = 8, kPROPPairOffsetMask = 3840, kPROPPairOffsetShift = 8, kPROPPairOffsetSign = 7, kPROPRDirectionClass = 1
public let kPROPRLEDirectionClass = 15, kPROPRLODirectionClass = 16, kPROPRightConnectMask = 128, kPROPSDirectionClass = 9, kPROPSENDirectionClass = 12
public let kPROPTag = 1886547824, kPROPUseRLPairMask = 4096, kPROPWSDirectionClass = 10, kPROPZeroReserved = 96, kSFNTLookupSegmentArray = 4
public let kSFNTLookupSegmentSingle = 2, kSFNTLookupSimpleArray = 0, kSFNTLookupSingleTable = 6, kSFNTLookupTrimmedArray = 8, kSFNTLookupVector = 10
public let kSTClassDeletedGlyph = 2, kSTClassEndOfLine = 3, kSTClassEndOfText = 0, kSTClassOutOfBounds = 1, kSTLigActionMask = 16383, kSTMarkEnd = 8192
public let kSTNoAdvance = 16384, kSTRearrVerbMask = 15, kSTSetMark = 32768, kSTXHasLigAction = 8192, kTRAKCurrentVersion = 65536, kTRAKTag = 1953653099
public let kTRAKUniformFormat = 0, nameFontTableTag = 1851878757, nonGlyphID = 65535, os2FontTableTag = 1330851634, sizeof_sfntCMapEncoding = 8
public let sizeof_sfntCMapExtendedSubHeader = 12, sizeof_sfntCMapHeader = 4, sizeof_sfntCMapSubHeader = 6, sizeof_sfntDescriptorHeader = 8
public let sizeof_sfntDirectory = 12, sizeof_sfntInstance = 4, sizeof_sfntNameHeader = 6, sizeof_sfntNameRecord = 12, sizeof_sfntVariationAxis = 20
public let sizeof_sfntVariationHeader = 16, variationFontTableTag = 1719034226
