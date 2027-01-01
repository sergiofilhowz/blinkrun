import Foundation
@_exported import UniformTypeIdentifiers

// The kinds of things that health is told in. Of an amount: the unit that it's counted in, and whether many make a sum or an average.

public struct HKQuantityTypeIdentifier: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private init(_ n: String) { rawValue = "HKQuantityTypeIdentifier" + n }
    public static let stepCount = Self("StepCount"), flightsClimbed = Self("FlightsClimbed"), nikeFuel = Self("NikeFuel"), pushCount = Self("PushCount"), swimmingStrokeCount = Self("SwimmingStrokeCount")
    public static let numberOfAlcoholicBeverages = Self("NumberOfAlcoholicBeverages"), numberOfTimesFallen = Self("NumberOfTimesFallen"), inhalerUsage = Self("InhalerUsage"), distanceWalkingRunning = Self("DistanceWalkingRunning"), distanceCycling = Self("DistanceCycling")
    public static let distanceWheelchair = Self("DistanceWheelchair"), distanceSwimming = Self("DistanceSwimming"), distanceDownhillSnowSports = Self("DistanceDownhillSnowSports"), distanceCrossCountrySkiing = Self("DistanceCrossCountrySkiing"), distancePaddleSports = Self("DistancePaddleSports")
    public static let distanceRowing = Self("DistanceRowing"), distanceSkatingSports = Self("DistanceSkatingSports"), basalEnergyBurned = Self("BasalEnergyBurned"), activeEnergyBurned = Self("ActiveEnergyBurned"), dietaryEnergyConsumed = Self("DietaryEnergyConsumed")
    public static let appleExerciseTime = Self("AppleExerciseTime"), appleStandTime = Self("AppleStandTime"), appleMoveTime = Self("AppleMoveTime"), timeInDaylight = Self("TimeInDaylight"), insulinDelivery = Self("InsulinDelivery")
    public static let dietaryWater = Self("DietaryWater"), dietaryFatTotal = Self("DietaryFatTotal"), dietaryFatPolyunsaturated = Self("DietaryFatPolyunsaturated"), dietaryFatMonounsaturated = Self("DietaryFatMonounsaturated"), dietaryFatSaturated = Self("DietaryFatSaturated")
    public static let dietaryCholesterol = Self("DietaryCholesterol"), dietarySodium = Self("DietarySodium"), dietaryCarbohydrates = Self("DietaryCarbohydrates"), dietaryFiber = Self("DietaryFiber"), dietarySugar = Self("DietarySugar")
    public static let dietaryProtein = Self("DietaryProtein"), dietaryVitaminA = Self("DietaryVitaminA"), dietaryVitaminB6 = Self("DietaryVitaminB6"), dietaryVitaminB12 = Self("DietaryVitaminB12"), dietaryVitaminC = Self("DietaryVitaminC")
    public static let dietaryVitaminD = Self("DietaryVitaminD"), dietaryVitaminE = Self("DietaryVitaminE"), dietaryVitaminK = Self("DietaryVitaminK"), dietaryCalcium = Self("DietaryCalcium"), dietaryIron = Self("DietaryIron")
    public static let dietaryThiamin = Self("DietaryThiamin"), dietaryRiboflavin = Self("DietaryRiboflavin"), dietaryNiacin = Self("DietaryNiacin"), dietaryFolate = Self("DietaryFolate"), dietaryBiotin = Self("DietaryBiotin")
    public static let dietaryPantothenicAcid = Self("DietaryPantothenicAcid"), dietaryPhosphorus = Self("DietaryPhosphorus"), dietaryIodine = Self("DietaryIodine"), dietaryMagnesium = Self("DietaryMagnesium"), dietaryZinc = Self("DietaryZinc")
    public static let dietarySelenium = Self("DietarySelenium"), dietaryCopper = Self("DietaryCopper"), dietaryManganese = Self("DietaryManganese"), dietaryChromium = Self("DietaryChromium"), dietaryMolybdenum = Self("DietaryMolybdenum")
    public static let dietaryChloride = Self("DietaryChloride"), dietaryPotassium = Self("DietaryPotassium"), dietaryCaffeine = Self("DietaryCaffeine"), bodyMassIndex = Self("BodyMassIndex"), uvExposure = Self("UvExposure")
    public static let appleSleepingBreathingDisturbances = Self("AppleSleepingBreathingDisturbances"), bodyFatPercentage = Self("BodyFatPercentage"), atrialFibrillationBurden = Self("AtrialFibrillationBurden"), oxygenSaturation = Self("OxygenSaturation"), peripheralPerfusionIndex = Self("PeripheralPerfusionIndex")
    public static let bloodAlcoholContent = Self("BloodAlcoholContent"), walkingAsymmetryPercentage = Self("WalkingAsymmetryPercentage"), walkingDoubleSupportPercentage = Self("WalkingDoubleSupportPercentage"), appleWalkingSteadiness = Self("AppleWalkingSteadiness"), height = Self("Height")
    public static let waistCircumference = Self("WaistCircumference"), walkingStepLength = Self("WalkingStepLength"), sixMinuteWalkTestDistance = Self("SixMinuteWalkTestDistance"), runningStrideLength = Self("RunningStrideLength"), underwaterDepth = Self("UnderwaterDepth")
    public static let runningVerticalOscillation = Self("RunningVerticalOscillation"), bodyMass = Self("BodyMass"), leanBodyMass = Self("LeanBodyMass"), heartRate = Self("HeartRate"), restingHeartRate = Self("RestingHeartRate")
    public static let walkingHeartRateAverage = Self("WalkingHeartRateAverage"), heartRateRecoveryOneMinute = Self("HeartRateRecoveryOneMinute"), respiratoryRate = Self("RespiratoryRate"), cyclingCadence = Self("CyclingCadence"), heartRateVariabilitySDNN = Self("HeartRateVariabilitySDNN")
    public static let runningGroundContactTime = Self("RunningGroundContactTime"), bodyTemperature = Self("BodyTemperature"), basalBodyTemperature = Self("BasalBodyTemperature"), appleSleepingWristTemperature = Self("AppleSleepingWristTemperature"), waterTemperature = Self("WaterTemperature")
    public static let bloodPressureSystolic = Self("BloodPressureSystolic"), bloodPressureDiastolic = Self("BloodPressureDiastolic"), bloodGlucose = Self("BloodGlucose"), forcedVitalCapacity = Self("ForcedVitalCapacity"), forcedExpiratoryVolume1 = Self("ForcedExpiratoryVolume1")
    public static let peakExpiratoryFlowRate = Self("PeakExpiratoryFlowRate"), electrodermalActivity = Self("ElectrodermalActivity"), environmentalAudioExposure = Self("EnvironmentalAudioExposure"), headphoneAudioExposure = Self("HeadphoneAudioExposure"), environmentalSoundReduction = Self("EnvironmentalSoundReduction")
    public static let vo2Max = Self("Vo2Max"), walkingSpeed = Self("WalkingSpeed"), stairAscentSpeed = Self("StairAscentSpeed"), stairDescentSpeed = Self("StairDescentSpeed"), runningSpeed = Self("RunningSpeed")
    public static let cyclingSpeed = Self("CyclingSpeed"), crossCountrySkiingSpeed = Self("CrossCountrySkiingSpeed"), paddleSportsSpeed = Self("PaddleSportsSpeed"), rowingSpeed = Self("RowingSpeed"), runningPower = Self("RunningPower")
    public static let cyclingPower = Self("CyclingPower"), cyclingFunctionalThresholdPower = Self("CyclingFunctionalThresholdPower"), physicalEffort = Self("PhysicalEffort"), workoutEffortScore = Self("WorkoutEffortScore"), estimatedWorkoutEffortScore = Self("EstimatedWorkoutEffortScore")
    /// By name: in what, and how many become one
    static let all: [String: (unit: String, style: HKQuantityAggregationStyle)] = {
        var all: [String: (String, HKQuantityAggregationStyle)] = [:]
        for (unit, style, names) in [
            ("count", .cumulative, "StepCount FlightsClimbed NikeFuel PushCount SwimmingStrokeCount NumberOfAlcoholicBeverages NumberOfTimesFallen InhalerUsage"),
            ("m", .cumulative, "DistanceWalkingRunning DistanceCycling DistanceWheelchair DistanceSwimming DistanceDownhillSnowSports DistanceCrossCountrySkiing DistancePaddleSports DistanceRowing DistanceSkatingSports"),
            ("kcal", .cumulative, "BasalEnergyBurned ActiveEnergyBurned DietaryEnergyConsumed"),
            ("min", .cumulative, "AppleExerciseTime AppleStandTime AppleMoveTime TimeInDaylight"),
            ("IU", .cumulative, "InsulinDelivery"),
            ("mL", .cumulative, "DietaryWater"),
            ("g", .cumulative, "DietaryFatTotal DietaryFatPolyunsaturated DietaryFatMonounsaturated DietaryFatSaturated DietaryCholesterol DietarySodium DietaryCarbohydrates DietaryFiber DietarySugar DietaryProtein DietaryVitaminA DietaryVitaminB6 DietaryVitaminB12 DietaryVitaminC DietaryVitaminD DietaryVitaminE DietaryVitaminK DietaryCalcium DietaryIron DietaryThiamin DietaryRiboflavin DietaryNiacin DietaryFolate DietaryBiotin DietaryPantothenicAcid DietaryPhosphorus DietaryIodine DietaryMagnesium DietaryZinc DietarySelenium DietaryCopper DietaryManganese DietaryChromium DietaryMolybdenum DietaryChloride DietaryPotassium DietaryCaffeine"),
            ("count", .discreteArithmetic, "BodyMassIndex UvExposure AppleSleepingBreathingDisturbances"),
            ("%", .discreteArithmetic, "BodyFatPercentage AtrialFibrillationBurden OxygenSaturation PeripheralPerfusionIndex BloodAlcoholContent WalkingAsymmetryPercentage WalkingDoubleSupportPercentage AppleWalkingSteadiness"),
            ("m", .discreteArithmetic, "Height WaistCircumference WalkingStepLength SixMinuteWalkTestDistance RunningStrideLength UnderwaterDepth"),
            ("cm", .discreteArithmetic, "RunningVerticalOscillation"),
            ("kg", .discreteArithmetic, "BodyMass LeanBodyMass"),
            ("count/min", .discreteTemporallyWeighted, "HeartRate"),
            ("count/min", .discreteArithmetic, "RestingHeartRate WalkingHeartRateAverage HeartRateRecoveryOneMinute RespiratoryRate CyclingCadence"),
            ("ms", .discreteArithmetic, "HeartRateVariabilitySDNN RunningGroundContactTime"),
            ("degC", .discreteArithmetic, "BodyTemperature BasalBodyTemperature AppleSleepingWristTemperature WaterTemperature"),
            ("mmHg", .discreteArithmetic, "BloodPressureSystolic BloodPressureDiastolic"),
            ("mg/dL", .discreteArithmetic, "BloodGlucose"),
            ("L", .discreteArithmetic, "ForcedVitalCapacity ForcedExpiratoryVolume1"),
            ("L/min", .discreteArithmetic, "PeakExpiratoryFlowRate"),
            ("S", .discreteArithmetic, "ElectrodermalActivity"),
            ("dBASPL", .discreteEquivalentContinuousLevel, "EnvironmentalAudioExposure HeadphoneAudioExposure"),
            ("dBASPL", .discreteArithmetic, "EnvironmentalSoundReduction"),
            ("mL/kg*min", .discreteArithmetic, "Vo2Max"),
            ("m/s", .discreteArithmetic, "WalkingSpeed StairAscentSpeed StairDescentSpeed RunningSpeed CyclingSpeed CrossCountrySkiingSpeed PaddleSportsSpeed RowingSpeed"),
            ("W", .discreteArithmetic, "RunningPower CyclingPower CyclingFunctionalThresholdPower"),
            ("kcal/hr*kg", .discreteArithmetic, "PhysicalEffort"),
            ("appleEffortScore", .discreteArithmetic, "WorkoutEffortScore EstimatedWorkoutEffortScore"),
        ] as [(String, HKQuantityAggregationStyle, String)] { for n in names.split(separator: " ") { all["HKQuantityTypeIdentifier" + n] = (unit, style) } }
        return all
    }()
}
public struct HKCategoryTypeIdentifier: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private init(_ n: String) { rawValue = "HKCategoryTypeIdentifier" + n }
    public static let sleepAnalysis = Self("SleepAnalysis"), appleStandHour = Self("AppleStandHour"), cervicalMucusQuality = Self("CervicalMucusQuality"), ovulationTestResult = Self("OvulationTestResult"), pregnancyTestResult = Self("PregnancyTestResult")
    public static let progesteroneTestResult = Self("ProgesteroneTestResult"), menstrualFlow = Self("MenstrualFlow"), intermenstrualBleeding = Self("IntermenstrualBleeding"), persistentIntermenstrualBleeding = Self("PersistentIntermenstrualBleeding"), prolongedMenstrualPeriods = Self("ProlongedMenstrualPeriods")
    public static let irregularMenstrualCycles = Self("IrregularMenstrualCycles"), infrequentMenstrualCycles = Self("InfrequentMenstrualCycles"), bleedingDuringPregnancy = Self("BleedingDuringPregnancy"), bleedingAfterPregnancy = Self("BleedingAfterPregnancy"), sexualActivity = Self("SexualActivity")
    public static let contraceptive = Self("Contraceptive"), pregnancy = Self("Pregnancy"), lactation = Self("Lactation"), mindfulSession = Self("MindfulSession"), highHeartRateEvent = Self("HighHeartRateEvent")
    public static let lowHeartRateEvent = Self("LowHeartRateEvent"), irregularHeartRhythmEvent = Self("IrregularHeartRhythmEvent"), environmentalAudioExposureEvent = Self("EnvironmentalAudioExposureEvent"), headphoneAudioExposureEvent = Self("HeadphoneAudioExposureEvent"), toothbrushingEvent = Self("ToothbrushingEvent")
    public static let handwashingEvent = Self("HandwashingEvent"), lowCardioFitnessEvent = Self("LowCardioFitnessEvent"), appleWalkingSteadinessEvent = Self("AppleWalkingSteadinessEvent"), sleepApneaEvent = Self("SleepApneaEvent"), abdominalCramps = Self("AbdominalCramps")
    public static let acne = Self("Acne"), appetiteChanges = Self("AppetiteChanges"), bladderIncontinence = Self("BladderIncontinence"), bloating = Self("Bloating"), breastPain = Self("BreastPain")
    public static let chestTightnessOrPain = Self("ChestTightnessOrPain"), chills = Self("Chills"), constipation = Self("Constipation"), coughing = Self("Coughing"), diarrhea = Self("Diarrhea")
    public static let dizziness = Self("Dizziness"), drySkin = Self("DrySkin"), fainting = Self("Fainting"), fatigue = Self("Fatigue"), fever = Self("Fever")
    public static let generalizedBodyAche = Self("GeneralizedBodyAche"), hairLoss = Self("HairLoss"), headache = Self("Headache"), heartburn = Self("Heartburn"), hotFlashes = Self("HotFlashes")
    public static let lossOfSmell = Self("LossOfSmell"), lossOfTaste = Self("LossOfTaste"), lowerBackPain = Self("LowerBackPain"), memoryLapse = Self("MemoryLapse"), moodChanges = Self("MoodChanges")
    public static let nausea = Self("Nausea"), nightSweats = Self("NightSweats"), pelvicPain = Self("PelvicPain"), rapidPoundingOrFlutteringHeartbeat = Self("RapidPoundingOrFlutteringHeartbeat"), runnyNose = Self("RunnyNose")
    public static let shortnessOfBreath = Self("ShortnessOfBreath"), sinusCongestion = Self("SinusCongestion"), skippedHeartbeat = Self("SkippedHeartbeat"), sleepChanges = Self("SleepChanges"), soreThroat = Self("SoreThroat")
    public static let vaginalDryness = Self("VaginalDryness"), vomiting = Self("Vomiting"), wheezing = Self("Wheezing")
    static let all = Set("SleepAnalysis AppleStandHour CervicalMucusQuality OvulationTestResult PregnancyTestResult ProgesteroneTestResult MenstrualFlow IntermenstrualBleeding PersistentIntermenstrualBleeding ProlongedMenstrualPeriods IrregularMenstrualCycles InfrequentMenstrualCycles BleedingDuringPregnancy BleedingAfterPregnancy SexualActivity Contraceptive Pregnancy Lactation MindfulSession HighHeartRateEvent LowHeartRateEvent IrregularHeartRhythmEvent EnvironmentalAudioExposureEvent HeadphoneAudioExposureEvent ToothbrushingEvent HandwashingEvent LowCardioFitnessEvent AppleWalkingSteadinessEvent SleepApneaEvent AbdominalCramps Acne AppetiteChanges BladderIncontinence Bloating BreastPain ChestTightnessOrPain Chills Constipation Coughing Diarrhea Dizziness DrySkin Fainting Fatigue Fever GeneralizedBodyAche HairLoss Headache Heartburn HotFlashes LossOfSmell LossOfTaste LowerBackPain MemoryLapse MoodChanges Nausea NightSweats PelvicPain RapidPoundingOrFlutteringHeartbeat RunnyNose ShortnessOfBreath SinusCongestion SkippedHeartbeat SleepChanges SoreThroat VaginalDryness Vomiting Wheezing".split(separator: " ").map { "HKCategoryTypeIdentifier" + $0 })
}
public struct HKCharacteristicTypeIdentifier: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private init(_ n: String) { rawValue = "HKCharacteristicTypeIdentifier" + n }
    public static let activityMoveMode = Self("ActivityMoveMode"), biologicalSex = Self("BiologicalSex"), bloodType = Self("BloodType"), dateOfBirth = Self("DateOfBirth"), fitzpatrickSkinType = Self("FitzpatrickSkinType")
    public static let wheelchairUse = Self("WheelchairUse")
}
public struct HKCorrelationTypeIdentifier: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private init(_ n: String) { rawValue = "HKCorrelationTypeIdentifier" + n }
    public static let bloodPressure = Self("BloodPressure"), food = Self("Food")
}
@_foreign("HKQuantityAggregationStyle") public enum HKQuantityAggregationStyle: Int, Sendable { case cumulative, discreteArithmetic, discreteTemporallyWeighted, discreteEquivalentContinuousLevel; public static let discrete = Self.discreteArithmetic }

open class HKObjectType: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let identifier: String
    init(_ i: String) { identifier = i }
    public required init?(coder c: NSCoder) { guard let i = c.decodeObject(of: NSString.self, forKey: "HKIdentifier") as String? else { return nil }; identifier = i }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(identifier as NSString, forKey: "HKIdentifier") }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? HKObjectType)?.identifier == identifier }
    open override var hash: Int { identifier.hashValue }
    open override var description: String { identifier }
    open func requiresPerObjectAuthorization() -> Bool { identifier == "HKVisionPrescriptionTypeIdentifier" }
    public class func quantityType(forIdentifier i: HKQuantityTypeIdentifier) -> HKQuantityType? { HKQuantityTypeIdentifier.all[i.rawValue] == nil ? nil : HKQuantityType(i) }
    public class func categoryType(forIdentifier i: HKCategoryTypeIdentifier) -> HKCategoryType? { HKCategoryTypeIdentifier.all.contains(i.rawValue) ? HKCategoryType(i) : nil }
    public class func characteristicType(forIdentifier i: HKCharacteristicTypeIdentifier) -> HKCharacteristicType? { HKCharacteristicType(i) }
    public class func correlationType(forIdentifier i: HKCorrelationTypeIdentifier) -> HKCorrelationType? { HKCorrelationType(i) }
    public class func workoutType() -> HKWorkoutType { HKWorkoutType("HKWorkoutTypeIdentifier") }
    public class func activitySummaryType() -> HKActivitySummaryType { HKActivitySummaryType("HKActivitySummaryTypeIdentifier") }
    public class func audiogramSampleType() -> HKAudiogramSampleType { HKAudiogramSampleType("HKAudiogramSampleTypeIdentifier") }
    public class func electrocardiogramType() -> HKElectrocardiogramType { HKElectrocardiogramType("HKElectrocardiogramType") }
    public class func stateOfMindType() -> HKStateOfMindType { HKStateOfMindType("HKStateOfMindTypeIdentifier") }
    public class func visionPrescriptionType() -> HKPrescriptionType { HKPrescriptionType("HKVisionPrescriptionTypeIdentifier") }
    public class func seriesType(forIdentifier i: String) -> HKSeriesType? { [HKWorkoutRouteTypeIdentifier, HKDataTypeIdentifierHeartbeatSeries].contains(i) ? HKSeriesType(i) : nil }
}
public let HKWorkoutTypeIdentifier = "HKWorkoutTypeIdentifier", HKWorkoutRouteTypeIdentifier = "HKWorkoutRouteTypeIdentifier", HKDataTypeIdentifierHeartbeatSeries = "HKDataTypeIdentifierHeartbeatSeries"
open class HKCharacteristicType: HKObjectType, @unchecked Sendable { public convenience init(_ i: HKCharacteristicTypeIdentifier) { self.init(i.rawValue) } }
open class HKActivitySummaryType: HKObjectType, @unchecked Sendable {}
open class HKSampleType: HKObjectType, @unchecked Sendable { open var isMinimumDurationRestricted: Bool { false }; open var minimumAllowedDuration: TimeInterval { 0 }; open var isMaximumDurationRestricted: Bool { false }; open var maximumAllowedDuration: TimeInterval { .infinity }; open var allowsRecalibrationForEstimates: Bool { false } }
open class HKQuantityType: HKSampleType, @unchecked Sendable {
    public convenience init(_ i: HKQuantityTypeIdentifier) { precondition(HKQuantityTypeIdentifier.all[i.rawValue] != nil, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Invalid quantity type identifier \(i.rawValue)'"); self.init(i.rawValue) }
    open var aggregationStyle: HKQuantityAggregationStyle { HKQuantityTypeIdentifier.all[identifier]?.style ?? .cumulative }
    var unit: HKUnit { HKUnit(from: HKQuantityTypeIdentifier.all[identifier]?.unit ?? "count") }
    open func `is`(compatibleWith u: HKUnit) -> Bool { unit.isLike(u) }
}
open class HKCategoryType: HKSampleType, @unchecked Sendable { public convenience init(_ i: HKCategoryTypeIdentifier) { precondition(HKCategoryTypeIdentifier.all.contains(i.rawValue), "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Invalid category type identifier \(i.rawValue)'"); self.init(i.rawValue) } }
open class HKCorrelationType: HKSampleType, @unchecked Sendable { public convenience init(_ i: HKCorrelationTypeIdentifier) { self.init(i.rawValue) } }
open class HKWorkoutType: HKSampleType, @unchecked Sendable {}
open class HKAudiogramSampleType: HKSampleType, @unchecked Sendable {}
open class HKElectrocardiogramType: HKSampleType, @unchecked Sendable {}
open class HKStateOfMindType: HKSampleType, @unchecked Sendable {}
open class HKPrescriptionType: HKSampleType, @unchecked Sendable {}
open class HKSeriesType: HKSampleType, @unchecked Sendable { public class func workoutRoute() -> HKSeriesType { HKSeriesType(HKWorkoutRouteTypeIdentifier) }; public class func heartbeat() -> HKSeriesType { HKSeriesType(HKDataTypeIdentifierHeartbeatSeries) } }

// MARK: What a category's number means

@_foreign("HKCategoryValue") public enum HKCategoryValue: Int, Sendable { case notApplicable }
@_foreign("HKCategoryValueSleepAnalysis") public enum HKCategoryValueSleepAnalysis: Int, CaseIterable, Sendable { case inBed, asleepUnspecified, awake, asleepCore, asleepDeep, asleepREM; public static let asleep = Self.asleepUnspecified; public static var allAsleepValues: Set<Self> { [.asleepUnspecified, .asleepCore, .asleepDeep, .asleepREM] } }
@_foreign("HKCategoryValueAppleStandHour") public enum HKCategoryValueAppleStandHour: Int, Sendable { case stood, idle }
@_foreign("HKCategoryValueCervicalMucusQuality") public enum HKCategoryValueCervicalMucusQuality: Int, Sendable { case dry = 1, sticky, creamy, watery, eggWhite }
@_foreign("HKCategoryValueOvulationTestResult") public enum HKCategoryValueOvulationTestResult: Int, Sendable { case negative = 1, luteinizingHormoneSurge, indeterminate, estrogenSurge }
@_foreign("HKCategoryValueMenstrualFlow") public enum HKCategoryValueMenstrualFlow: Int, Sendable { case unspecified = 1, light, medium, heavy, none }
@_foreign("HKCategoryValueVaginalBleeding") public enum HKCategoryValueVaginalBleeding: Int, Sendable { case unspecified = 1, light, medium, heavy, none }
@_foreign("HKCategoryValueContraceptive") public enum HKCategoryValueContraceptive: Int, Sendable { case unspecified = 1, implant, injection, intrauterineDevice, intravaginalRing, oral, patch }
@_foreign("HKCategoryValuePregnancyTestResult") public enum HKCategoryValuePregnancyTestResult: Int, Sendable { case negative = 1, positive, indeterminate }
@_foreign("HKCategoryValueSeverity") public enum HKCategoryValueSeverity: Int, Sendable { case unspecified, notPresent, mild, moderate, severe }
@_foreign("HKCategoryValuePresence") public enum HKCategoryValuePresence: Int, Sendable { case present, notPresent }
@_foreign("HKCategoryValueAppetiteChanges") public enum HKCategoryValueAppetiteChanges: Int, Sendable { case unspecified, noChange, decreased, increased }
@_foreign("HKAuthorizationStatus") public enum HKAuthorizationStatus: Int, Sendable { case notDetermined, sharingDenied, sharingAuthorized }
@_foreign("HKAuthorizationRequestStatus") public enum HKAuthorizationRequestStatus: Int, Sendable { case unknown, shouldRequest, unnecessary }
@_foreign("HKBiologicalSex") public enum HKBiologicalSex: Int, Sendable { case notSet, female, male, other }
@_foreign("HKBloodType") public enum HKBloodType: Int, Sendable { case notSet, aPositive, aNegative, bPositive, bNegative, abPositive, abNegative, oPositive, oNegative }
@_foreign("HKFitzpatrickSkinType") public enum HKFitzpatrickSkinType: Int, Sendable { case notSet, I, II, III, IV, V, VI }
@_foreign("HKWheelchairUse") public enum HKWheelchairUse: Int, Sendable { case notSet, no, yes }
@_foreign("HKActivityMoveMode") public enum HKActivityMoveMode: Int, Sendable { case activeEnergy = 1, appleMoveTime }
@_foreign("HKUpdateFrequency") public enum HKUpdateFrequency: Int, Sendable { case immediate = 1, hourly, daily, weekly }
open class HKBiologicalSexObject: NSObject, @unchecked Sendable { public let biologicalSex: HKBiologicalSex; init(_ v: HKBiologicalSex) { biologicalSex = v } }
open class HKBloodTypeObject: NSObject, @unchecked Sendable { public let bloodType: HKBloodType; init(_ v: HKBloodType) { bloodType = v } }
open class HKFitzpatrickSkinTypeObject: NSObject, @unchecked Sendable { public let skinType: HKFitzpatrickSkinType; init(_ v: HKFitzpatrickSkinType) { skinType = v } }
open class HKWheelchairUseObject: NSObject, @unchecked Sendable { public let wheelchairUse: HKWheelchairUse; init(_ v: HKWheelchairUse) { wheelchairUse = v } }
open class HKActivityMoveModeObject: NSObject, @unchecked Sendable { public let activityMoveMode: HKActivityMoveMode; init(_ v: HKActivityMoveMode) { activityMoveMode = v } }
@_foreign("HKWorkoutActivityType") public enum HKWorkoutActivityType: UInt, CaseIterable, Sendable { case americanFootball = 1, archery, australianFootball, badminton, baseball, basketball, bowling, boxing, climbing, cricket, crossTraining, curling, cycling, dance, danceInspiredTraining, elliptical, equestrianSports, fencing, fishing, functionalStrengthTraining, golf, gymnastics, handball, hiking, hockey, hunting, lacrosse, martialArts, mindAndBody, mixedMetabolicCardioTraining, paddleSports, play, preparationAndRecovery, racquetball, rowing, rugby, running, sailing, skatingSports, snowSports, soccer, softball, squash, stairClimbing, surfingSports, swimming, tableTennis, tennis, trackAndField, traditionalStrengthTraining, volleyball, walking, waterFitness, waterPolo, waterSports, wrestling, yoga, barre, coreTraining, crossCountrySkiing, downhillSkiing, flexibility, highIntensityIntervalTraining, jumpRope, kickboxing, pilates, snowboarding, stairs, stepTraining, wheelchairWalkPace, wheelchairRunPace, taiChi, mixedCardio, handCycling, discSports, fitnessGaming, cardioDance, socialDance, pickleball, cooldown, swimBikeRun = 82, transition, underwaterDiving, other = 3000 }
