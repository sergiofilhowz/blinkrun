// The features of fonts by the numbers that Apple's older tables have for them, a kind and a choice in it, and what an OpenType font calls the same.

public let kAllTypographicFeaturesType = 0, kLigaturesType = 1, kCursiveConnectionType = 2, kLetterCaseType = 3, kVerticalSubstitutionType = 4, kLinguisticRearrangementType = 5, kNumberSpacingType = 6, kSmartSwashType = 8, kDiacriticsType = 9
public let kVerticalPositionType = 10, kFractionsType = 11, kOverlappingCharactersType = 13, kTypographicExtrasType = 14, kMathematicalExtrasType = 15, kOrnamentSetsType = 16, kCharacterAlternativesType = 17, kDesignComplexityType = 18
public let kStyleOptionsType = 19, kCharacterShapeType = 20, kNumberCaseType = 21, kTextSpacingType = 22, kTransliterationType = 23, kAnnotationType = 24, kKanaSpacingType = 25, kIdeographicSpacingType = 26, kUnicodeDecompositionType = 27
public let kRubyKanaType = 28, kCJKSymbolAlternativesType = 29, kIdeographicAlternativesType = 30, kCJKVerticalRomanPlacementType = 31, kItalicCJKRomanType = 32, kCaseSensitiveLayoutType = 33, kAlternateKanaType = 34, kStylisticAlternativesType = 35
public let kContextualAlternatesType = 36, kLowerCaseType = 37, kUpperCaseType = 38, kLanguageTagType = 39, kCJKRomanSpacingType = 103
public let kAllTypeFeaturesOnSelector = 0, kAllTypeFeaturesOffSelector = 1
public let kRequiredLigaturesOnSelector = 0, kRequiredLigaturesOffSelector = 1, kCommonLigaturesOnSelector = 2, kCommonLigaturesOffSelector = 3, kRareLigaturesOnSelector = 4, kRareLigaturesOffSelector = 5
public let kContextualLigaturesOnSelector = 18, kContextualLigaturesOffSelector = 19, kHistoricalLigaturesOnSelector = 20, kHistoricalLigaturesOffSelector = 21
public let kUpperAndLowerCaseSelector = 0, kAllCapsSelector = 1, kAllLowerCaseSelector = 2, kSmallCapsSelector = 3, kInitialCapsSelector = 4, kInitialCapsAndSmallCapsSelector = 5
public let kSubstituteVerticalFormsOnSelector = 0, kSubstituteVerticalFormsOffSelector = 1
public let kMonospacedNumbersSelector = 0, kProportionalNumbersSelector = 1, kThirdWidthNumbersSelector = 2, kQuarterWidthNumbersSelector = 3
public let kNormalPositionSelector = 0, kSuperiorsSelector = 1, kInferiorsSelector = 2, kOrdinalsSelector = 3, kScientificInferiorsSelector = 4
public let kNoFractionsSelector = 0, kVerticalFractionsSelector = 1, kDiagonalFractionsSelector = 2
public let kSlashedZeroOnSelector = 4, kSlashedZeroOffSelector = 5, kMathematicalGreekOnSelector = 10, kMathematicalGreekOffSelector = 11
public let kNoStyleOptionsSelector = 0, kDisplayTextSelector = 1, kEngravedTextSelector = 2, kIlluminatedCapsSelector = 3, kTitlingCapsSelector = 4, kTallCapsSelector = 5
public let kTraditionalCharactersSelector = 0, kSimplifiedCharactersSelector = 1, kLowerCaseNumbersSelector = 0, kUpperCaseNumbersSelector = 1
public let kProportionalTextSelector = 0, kMonospacedTextSelector = 1, kHalfWidthTextSelector = 2, kThirdWidthTextSelector = 3, kQuarterWidthTextSelector = 4, kAltProportionalTextSelector = 5, kAltHalfWidthTextSelector = 6
public let kCaseSensitiveLayoutOnSelector = 0, kCaseSensitiveLayoutOffSelector = 1, kCaseSensitiveSpacingOnSelector = 2, kCaseSensitiveSpacingOffSelector = 3
public let kNoStylisticAlternatesSelector = 0, kStylisticAltOneOnSelector = 2, kStylisticAltOneOffSelector = 3, kStylisticAltTwoOnSelector = 4, kStylisticAltTwoOffSelector = 5, kStylisticAltThreeOnSelector = 6, kStylisticAltThreeOffSelector = 7
public let kStylisticAltFourOnSelector = 8, kStylisticAltFourOffSelector = 9, kStylisticAltFiveOnSelector = 10, kStylisticAltFiveOffSelector = 11, kStylisticAltSixOnSelector = 12, kStylisticAltSixOffSelector = 13
public let kStylisticAltSevenOnSelector = 14, kStylisticAltSevenOffSelector = 15, kStylisticAltEightOnSelector = 16, kStylisticAltEightOffSelector = 17, kStylisticAltNineOnSelector = 18, kStylisticAltNineOffSelector = 19
public let kStylisticAltTenOnSelector = 20, kStylisticAltTenOffSelector = 21, kStylisticAltElevenOnSelector = 22, kStylisticAltElevenOffSelector = 23, kStylisticAltTwelveOnSelector = 24, kStylisticAltTwelveOffSelector = 25
public let kStylisticAltThirteenOnSelector = 26, kStylisticAltThirteenOffSelector = 27, kStylisticAltFourteenOnSelector = 28, kStylisticAltFourteenOffSelector = 29, kStylisticAltFifteenOnSelector = 30, kStylisticAltFifteenOffSelector = 31
public let kStylisticAltSixteenOnSelector = 32, kStylisticAltSixteenOffSelector = 33, kStylisticAltSeventeenOnSelector = 34, kStylisticAltSeventeenOffSelector = 35, kStylisticAltEighteenOnSelector = 36, kStylisticAltEighteenOffSelector = 37
public let kStylisticAltNineteenOnSelector = 38, kStylisticAltNineteenOffSelector = 39, kStylisticAltTwentyOnSelector = 40, kStylisticAltTwentyOffSelector = 41
public let kContextualAlternatesOnSelector = 0, kContextualAlternatesOffSelector = 1, kSwashAlternatesOnSelector = 2, kSwashAlternatesOffSelector = 3, kContextualSwashAlternatesOnSelector = 4, kContextualSwashAlternatesOffSelector = 5
public let kDefaultLowerCaseSelector = 0, kLowerCaseSmallCapsSelector = 1, kLowerCasePetiteCapsSelector = 2, kDefaultUpperCaseSelector = 0, kUpperCaseSmallCapsSelector = 1, kUpperCasePetiteCapsSelector = 2
public let kHalfWidthCJKRomanSelector = 0, kProportionalCJKRomanSelector = 1, kDefaultCJKRomanSelector = 2, kFullWidthCJKRomanSelector = 3

enum Feature {
    /// Those with a choice that turns them off next to the one that turns them on.
    private static let switched: [Int: [Int: [String]]] = [
        1: [0: ["rlig"], 2: ["liga", "clig"], 4: ["dlig"], 18: ["clig"], 20: ["hlig"]], 4: [0: ["vert"]], 14: [4: ["zero"]], 15: [10: ["mgrk"]], 33: [0: ["case"], 2: ["cpsp"]], 36: [0: ["calt"], 2: ["swsh"], 4: ["cswh"]],
    ]
    /// Those of which a font has one at a time
    private static let chosen: [Int: [Int: String]] = [
        3: [3: "smcp"], 6: [0: "tnum", 1: "pnum"], 10: [1: "sups", 2: "subs", 3: "ordn", 4: "sinf"], 11: [1: "afrc", 2: "frac"], 19: [4: "titl"], 20: [0: "trad", 1: "smpl", 2: "jp78", 3: "jp83", 4: "jp90"], 21: [0: "onum", 1: "lnum"],
        22: [0: "pwid", 1: "fwid", 2: "hwid", 3: "twid", 4: "qwid", 5: "palt", 6: "halt"], 37: [1: "smcp", 2: "pcap"], 38: [1: "c2sc", 2: "c2pc"],
    ]
    static func tags(_ kind: Int, _ which: Int) -> [(tag: String, value: UInt32)] {
        if kind == kStylisticAlternativesType { return which > 1 && which < 42 ? [((which < 20 ? "ss0" : "ss") + "\(which / 2)", which % 2 == 0 ? 1 : 0)] : [] }
        if let one = chosen[kind]?[which] { return [(one, 1)] }
        return (switched[kind]?[which & ~1] ?? []).map { ($0, which % 2 == 0 ? 1 : 0) }
    }
}
