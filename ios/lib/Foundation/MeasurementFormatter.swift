// The formatters of measures that were there before the styles: of any unit, and those of lengths, masses and energies.

open class MeasurementFormatter: Formatter, NSSecureCoding, @unchecked Sendable {
    @_foreign("NSMeasurementFormatterUnitOptions") public struct UnitOptions: OptionSet, Hashable, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let providedUnit = Self(rawValue: 1), naturalScale = Self(rawValue: 2), temperatureWithoutUnit = Self(rawValue: 4)
    }
    open var unitOptions: UnitOptions = []
    open var unitStyle = Formatter.UnitStyle.medium { didSet { used = nil } }
    /// Another language comes with another `numberFormatter`, whatever was said of the one before.
    open var locale: Locale! = .autoupdatingCurrent { didSet { if locale == nil { locale = .autoupdatingCurrent }; given = plain(); given.locale = locale; used = nil; spells = false } }
    private var given = plain(), used: NumberFormatter?, spells = false
    /// A copy of what is set, and what is changed in it after the first text was made is for nothing.
    open var numberFormatter: NumberFormatter! { get { given } set { if newValue === given { return }; given = newValue?.copy() as? NumberFormatter ?? plain(); used = nil; spells = given.numberStyle == .spellOut } }
    private var writer: NumberFormatter {
        if let used { return used }
        given.exact = true
        let n = given.copy() as! NumberFormatter
        n.exact = true
        // Words are for who came with them. Money is of no country, and a percent is no hundredth.
        switch n.numberStyle {
        case .spellOut where !spells: n.numberStyle = .decimal; n.maximumFractionDigits = 3
        case .currency, .currencyAccounting, .currencyISOCode, .currencyPlural: n.currencyCode = "XXX"
        case .percent: n.multiplier = 1
        default: break
        }
        used = n
        return n
    }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open class var supportsSecureCoding: Bool { true }

    private var width: Int { [2, 1, 0][unitStyle.rawValue - 1] }
    open func string<U: Unit>(from m: Measurement<U>) -> String {
        guard let u = m.unit as? Dimension else { return write(m.value, nil, m.unit.symbol) }
        let options = unitOptions
        if u is UnitTemperature, options.contains(.temperatureWithoutUnit) {
            return write(m.value, "generic", "°")
        }
        if options.contains(.providedUnit) {
            guard let to = MeasurementFormatter.others[u.symbol], to.isMember(of: type(of: u)) else { return write(m.value, u.name, u.symbol) }
            return write(to.converter.value(fromBaseUnitValue: u.converter.baseUnitValue(fromValue: m.value)), to.name, to.symbol)
        }
        // Of a unit of an app's own it isn't known what a place has for it.
        if !u.known { return "" }
        guard let own = natural(u) else { return "" }
        let scaled = options.contains(.naturalScale), to = scaled ? fitting(u, m.value) ?? own : own
        let v = u.isEqual(to) ? m.value : to.converter.value(fromBaseUnitValue: u.converter.baseUnitValue(fromValue: m.value))
        // British masses go by the sign of their unit, not by what English calls it: `ton` where elsewhere it says `tn`.
        if u is UnitMass, width == 1, u.isEqual(to), stones { return write(v, nil, to.symbol) }
        return to is UnitEnergy && eaten == "foodcalorie" && !scaled ? write(v, eaten, "Cal") : write(v, to.name, to.symbol)
    }
    /// Apple's writes these as another: so many ounces of the United States where British ones were given.
    private static let others: [String: Dimension] = [
        UnitVolume.imperialTeaspoons.symbol: UnitVolume.teaspoons, UnitVolume.imperialTablespoons.symbol: UnitVolume.tablespoons, UnitVolume.imperialFluidOunces.symbol: UnitVolume.fluidOunces,
        UnitVolume.imperialPints.symbol: UnitVolume.pints, UnitVolume.imperialQuarts.symbol: UnitVolume.quarts, UnitConcentrationMass.milligramsPerDeciliter.symbol: UnitConcentrationMass.gramsPerLiter]
    /// A unit by itself, as `kilometers`.
    open func string(from u: Unit) -> String { (u as? Dimension)?.name.flatMap { locale.held.nameOfUnit($0, width) } ?? u.symbol }
    open override func string(for v: Any?) -> String? {
        guard let m = v as? NSMeasurement else { return nil }
        return string(from: Measurement(value: m.doubleValue, unit: m.unit))
    }
    /// What the place measures it in, whatever it amounts to. Some kinds keep the unit they have when it is one of the usual ones; of charge and a few others Apple's writes nothing.
    private func natural(_ u: Dimension) -> Dimension? {
        let place = locale.held.measuredIn, us = place == "US", miles = us || place == "GB"
        func kept(_ usual: String, _ other: Dimension) -> Dimension { u.name.map(usual.components(separatedBy: " ").contains) == true ? u : other }
        switch u {
        case is UnitLength: return miles ? UnitLength.miles : place == "SE" ? UnitLength.scandinavianMiles : UnitLength.kilometers
        case is UnitMass: return us ? UnitMass.pounds : !stones ? UnitMass.kilograms : kept("gram milligram microgram ounce pound stone tonne ton carat ounce-troy", UnitMass.kilograms)
        case is UnitTemperature: return hot ? UnitTemperature.fahrenheit : UnitTemperature.celsius
        case is UnitVolume: return us ? UnitVolume.gallons : UnitVolume.liters
        case is UnitSpeed: return miles ? UnitSpeed.milesPerHour : UnitSpeed.kilometersPerHour
        case is UnitArea: return kept("square-kilometer square-centimeter square-inch square-foot square-yard square-mile acre hectare", UnitArea.squareMeters)
        case is UnitDuration: return UnitDuration.seconds
        case is UnitEnergy: return eaten == "kilojoule" ? UnitEnergy.kilojoules : UnitEnergy.kilocalories
        case is UnitPower: return kept("gigawatt megawatt kilowatt milliwatt horsepower", UnitPower.watts)
        case is UnitPressure: return u.isEqual(UnitPressure.newtonsPerMetersSquared) || u.isEqual(UnitPressure.gigapascals) ? nil : ["inch-ofhg": UnitPressure.inchesOfMercury, "millimeter-ofhg": .millimetersOfMercury, "millibar": .millibars][UnitChoice.all("pressure", "baromtrc", locale.held.place).first?.units[0] ?? ""] ?? .hectopascals
        case is UnitElectricCurrent: return kept("milliampere", UnitElectricCurrent.amperes)
        case is UnitElectricCharge: return nil
        case is UnitElectricPotentialDifference: return UnitElectricPotentialDifference.volts
        case is UnitElectricResistance: return UnitElectricResistance.ohms
        case is UnitFrequency: return kept("gigahertz megahertz kilohertz", UnitFrequency.hertz)
        case is UnitInformationStorage: return kept("bit kilobyte megabyte gigabyte terabyte petabyte kilobit megabit gigabit terabit", UnitInformationStorage.bytes)
        case is UnitAngle: return u.isEqual(UnitAngle.gradians) ? UnitAngle.degrees : u
        case is UnitConcentrationMass: return u.isEqual(UnitConcentrationMass.gramsPerLiter) ? nil : UnitConcentrationMass.gramsPerLiter
        case is UnitFuelEfficiency: return us ? UnitFuelEfficiency.milesPerGallon : ["GB", "CA"].contains(locale.held.place) ? UnitFuelEfficiency.milesPerImperialGallon : UnitFuelEfficiency.litersPer100Kilometers
        default: return u
        }
    }
    /// The unit of a kind that is as large as what is measured, the smallest for what is nothing or less; none where there is only one. Where each begins was found at an iPhone, to the last bit:
    /// some when there is so much, and some when there is more.
    private func fitting(_ u: Dimension, _ v: Double) -> Dimension? {
        let base = u.converter.baseUnitValue(fromValue: v), place = locale.held.measuredIn
        func many(_ o: Dimension) -> Double { o.isEqual(u) ? v : o.converter.value(fromBaseUnitValue: base) }
        func grows(_ first: Dimension, _ steps: [(to: Dimension, from: Double, of: Dimension, after: Bool)]) -> Dimension { steps.prefix { let n = many($0.of); return $0.after ? n > $0.from : n >= $0.from }.last?.to ?? first }
        func metric(_ a: Dimension, _ b: Dimension, _ c: Dimension) -> Dimension { grows(a, [(b, 0.001, b, true), (c, 1, c, false)]) }
        switch u {
        case is UnitLength:
            if place == "SE" { return nil }
            return place == "US" || place == "GB" ? grows(UnitLength.inches, [(UnitLength.feet, 6.5, UnitLength.feet, true), (UnitLength.yards, 300, UnitLength.yards, true), (UnitLength.miles, 0.5, UnitLength.miles, false)]) : metric(UnitLength.millimeters, UnitLength.meters, UnitLength.kilometers)
        case is UnitMass:
            if stones { return nil }
            return place == "US" ? grows(UnitMass.ounces, [(UnitMass.pounds, 0.9, UnitMass.pounds, true), (UnitMass.shortTons, 1000, UnitMass.pounds, false)]) : grows(UnitMass.grams, [(UnitMass.kilograms, 0.001, UnitMass.kilograms, true)])
        case is UnitVolume:
            return place == "US" ? grows(UnitVolume.fluidOunces, [(UnitVolume.cups, 0.5, UnitVolume.cups, true), (UnitVolume.quarts, 8, UnitVolume.cups, true), (UnitVolume.gallons, 15, UnitVolume.cups, true)]) : metric(UnitVolume.centiliters, UnitVolume.liters, UnitVolume.kiloliters)
        case is UnitArea:
            return ["square-inch", "square-foot", "square-yard", "square-mile", "acre"].contains(u.name) ? grows(UnitArea.squareInches, [(UnitArea.squareFeet, 0.5, UnitArea.squareFeet, true), (UnitArea.squareYards, 100, UnitArea.squareYards, true), (UnitArea.squareMiles, 27_880_000, UnitArea.squareFeet, false)])
                : grows(UnitArea.squareCentimeters, [(UnitArea.squareMeters, 0.001, UnitArea.squareMeters, true), (UnitArea.squareKilometers, 1000, UnitArea.squareMeters, false)])
        case is UnitEnergy: return eaten == "kilojoule" ? grows(UnitEnergy.joules, [(UnitEnergy.kilojoules, 1, UnitEnergy.kilojoules, false)]) : grows(UnitEnergy.calories, [(UnitEnergy.kilocalories, 1, UnitEnergy.kilocalories, false)])
        case is UnitPressure: return ["US", "MX", "RU"].contains(locale.held.place) ? nil : grows(UnitPressure.newtonsPerMetersSquared, [(UnitPressure.kilopascals, 1, UnitPressure.kilopascals, false)])
        case is UnitPower: return u.isEqual(UnitPower.horsepower) ? nil : metric(UnitPower.milliwatts, UnitPower.watts, UnitPower.kilowatts)
        case is UnitElectricCurrent: return metric(UnitElectricCurrent.milliamperes, UnitElectricCurrent.amperes, UnitElectricCurrent.kiloamperes)
        case is UnitElectricPotentialDifference: return metric(UnitElectricPotentialDifference.millivolts, UnitElectricPotentialDifference.volts, UnitElectricPotentialDifference.kilovolts)
        case is UnitElectricResistance: return metric(UnitElectricResistance.milliohms, UnitElectricResistance.ohms, UnitElectricResistance.kiloohms)
        case is UnitFrequency: return metric(UnitFrequency.millihertz, UnitFrequency.hertz, UnitFrequency.kilohertz)
        case is UnitDuration: return grows(UnitDuration.seconds, [(UnitDuration.minutes, 1, UnitDuration.minutes, false), (UnitDuration.hours, 1, UnitDuration.hours, false)])
        case is UnitInformationStorage:
            // Each begins where the one before it, with the digits that a size of a file has, would say a thousand.
            let bytes = many(UnitInformationStorage.bytes)
            if bytes < 1 { return nil }
            var unit = UnitInformationStorage.bytes, of = 1.0
            for (next, parts) in [(UnitInformationStorage.kilobytes, 1.0), (.megabytes, 1), (.gigabytes, 10), (.terabytes, 100), (.petabytes, 100), (.exabytes, 100), (.zettabytes, 100), (.yottabytes, 100)] where (bytes / of * parts).rounded(.toNearestOrEven) >= 1000 * parts { (unit, of) = (next, of * 1000) }
            return unit
        default: return nil
        }
    }
    /// Where masses are in what they were given in, stones among them
    private var stones: Bool { locale.held.measuredIn == "GB" || locale.held.place == "HK" }
    private var eaten: String? { UnitChoice.all("energy", "food", locale.held.place).first?.units[0] }
    /// These five have degrees Fahrenheit here and not in the newer style, as an iPhone has it.
    private var hot: Bool { locale.held.hotInFahrenheit || ["BS", "BZ", "KY", "PR", "PW"].contains(locale.held.measuredIn) }
    private func write(_ v: Double, _ name: String?, _ symbol: String) -> String { writer.measure(v, name, symbol, width, locale.held) }
}
extension NumberFormatter {
    /// So many of a unit, in the words of a language: `nil` for the one that the numbers are in.
    func measure(_ v: Double, _ name: String?, _ symbol: String, _ width: Int, _ l: LocaleData? = nil) -> String {
        let text = v == .infinity ? (l ?? (locale ?? .current).held).symbols[6] : string(from: NSNumber(value: v)) ?? "", (rounded, digits) = shown(v)
        return (l ?? (locale ?? .current).held).measure(text, rounded, digits: digits, name, symbol, width)
    }
    fileprivate func plural(_ v: Double) -> String { let (rounded, digits) = shown(v); return (locale ?? .current).held.plural(rounded, digits: digits) }
    /// A number as it is written, and with how many digits after the point: two of them make another plural than none.
    private func shown(_ v: Double) -> (Double, Int) {
        let most = maximumFractionDigits
        var digits = 0, rounded = v
        if numberStyle != .spellOut, most > 0, most < 16 {
            var ten = 1.0
            for _ in 0..<most { ten *= 10 }
            rounded = (v * ten).rounded(.toNearestOrEven) / ten
            var x = (abs(rounded) * ten).rounded()
            digits = most
            while digits > minimumFractionDigits, x.truncatingRemainder(dividingBy: 10) == 0 { x /= 10; digits -= 1 }
        } else if most == 0 { rounded = v.rounded(.toNearestOrEven) }
        return (rounded, digits)
    }
}
extension LocaleData {
    func nameOfUnit(_ name: String, _ width: Int) -> String? {
        list(["uw", "us", "un"][width] + name).first { $0.hasPrefix("dnam~") }.map { String($0.dropFirst(5)) }
    }
}

/// What the three below do alike: a measure in units that grow with it, named as a language does.
open class LengthFormatter: Formatter, @unchecked Sendable {
    /// Reads nothing back.
    open override func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { false }
    @_foreign("NSLengthFormatterUnit") public enum Unit: Int, Sendable { case millimeter = 8, centimeter = 9, meter = 11, kilometer = 14, inch = 1281, foot, yard, mile }
    open var numberFormatter: NumberFormatter! = plain()
    open var unitStyle = Formatter.UnitStyle.medium
    open var isForPersonHeightUse = false
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    private static func said(_ u: Unit) -> (String, String, Double) {
        switch u {
        case .millimeter: return ("millimeter", "mm", 0.001)
        case .centimeter: return ("centimeter", "cm", 0.01)
        case .meter: return ("meter", "m", 1)
        case .kilometer: return ("kilometer", "km", 1000)
        case .inch: return ("inch", "in", 0.0254)
        case .foot: return ("foot", "ft", 0.3048)
        case .yard: return ("yard", "yd", 0.9144)
        case .mile: return ("mile", "mi", 1609.344)
        }
    }
    /// What is exactly one of a unit still has the smaller one, and what is less than nothing has the largest.
    private func fitting(_ m: Double) -> Unit {
        if numberFormatter.countsInPounds { return isForPersonHeightUse ? .foot : m == 0 ? .yard : m < 0 || m > 1609.344 ? .mile : m > 0.9144 ? .yard : m > 12 * 0.0254 ? .foot : .inch }
        return isForPersonHeightUse ? .centimeter : m == 0 ? .millimeter : m < 0 || m > 1000 ? .kilometer : m > 1 ? .meter : m > 0.01 ? .centimeter : .millimeter
    }
    /// So many of a unit are a metre, with as many digits as Apple's has for it.
    private static func counted(_ m: Double, in u: Unit) -> Double {
        switch u {
        case .inch: return m * 39.37
        case .foot: return m * 3.2808
        case .yard: return m * 1.0936
        case .mile: return m * 0.00062137
        default: return m / said(u).2
        }
    }
    open func string(fromValue v: Double, unit: Unit) -> String { let u = LengthFormatter.said(unit); return numberFormatter.measure(v, u.0, u.1, unitStyle.width) }
    open func string(fromMeters m: Double) -> String {
        let unit = fitting(m)
        if isForPersonHeightUse, unit == .foot { let all = m / 0.0254, feet = (all / 12).rounded(.down); return numberFormatter.both(feet, "foot", "ft", all - feet * 12, "inch", "in", unitStyle.width) }
        return string(fromValue: LengthFormatter.counted(m, in: unit), unit: unit)
    }
    open func unitString(fromValue v: Double, unit: Unit) -> String { let u = LengthFormatter.said(unit); return unitAlone(v, u.0, u.1, unitStyle.width, numberFormatter) }
    open func unitString(fromMeters m: Double, usedUnit: UnsafeMutablePointer<Unit>?) -> String {
        // In Great Britain this says feet where the other writes centimetres.
        let u = isForPersonHeightUse && (numberFormatter.locale ?? .current).held.measuredIn == "GB" ? .foot : fitting(m)
        usedUnit?.pointee = u
        return unitString(fromValue: LengthFormatter.counted(m, in: u), unit: u)
    }
    open override func string(for v: Any?) -> String? { (v as? NSNumber).map { string(fromMeters: $0.doubleValue) } }
}
open class MassFormatter: Formatter, @unchecked Sendable {
    /// Reads nothing back.
    open override func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { false }
    @_foreign("NSMassFormatterUnit") public enum Unit: Int, Sendable { case gram = 11, kilogram = 14, ounce = 1537, pound, stone }
    open var numberFormatter: NumberFormatter! = plain()
    open var unitStyle = Formatter.UnitStyle.medium
    open var isForPersonMassUse = false
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    private static func said(_ u: Unit) -> (String, String, Double) {
        switch u {
        case .gram: return ("gram", "g", 0.001)
        case .kilogram: return ("kilogram", "kg", 1)
        case .ounce: return ("ounce", "oz", 0.028349523125)
        case .pound: return ("pound", "lb", 0.45359237)
        case .stone: return ("stone", "st", 6.35029318)
        }
    }
    private func fitting(_ kg: Double) -> Unit {
        let small = kg > 0 && kg <= (numberFormatter.countsInPounds ? 0.45359237 : 1)
        return numberFormatter.countsInPounds ? (small ? .ounce : .pound) : small ? .gram : .kilogram
    }
    open func string(fromValue v: Double, unit: Unit) -> String {
        // Stones are whole, and the rest is in pounds.
        let u = MassFormatter.said(unit), whole = v.rounded(.towardZero)
        if unit == .stone, v != whole { return numberFormatter.both(whole, u.0, u.1, abs(v - whole) * 14, "pound", "lb", unitStyle.width) }
        return numberFormatter.measure(v, u.0, u.1, unitStyle.width)
    }
    open func string(fromKilograms kg: Double) -> String { let u = fitting(kg); return string(fromValue: kg / MassFormatter.said(u).2, unit: u) }
    open func unitString(fromValue v: Double, unit: Unit) -> String { let u = MassFormatter.said(unit); return unit == .pound && unitStyle == .short ? "lb" : unitAlone(unit == .stone ? nil : v, u.0, u.1, unitStyle.width, numberFormatter) }
    open func unitString(fromKilograms kg: Double, usedUnit: UnsafeMutablePointer<Unit>?) -> String {
        let u = fitting(kg)
        usedUnit?.pointee = u
        return unitString(fromValue: kg / MassFormatter.said(u).2, unit: u)
    }
    open override func string(for v: Any?) -> String? { (v as? NSNumber).map { string(fromKilograms: $0.doubleValue) } }
}
open class EnergyFormatter: Formatter, @unchecked Sendable {
    /// Reads nothing back.
    open override func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { false }
    @_foreign("NSEnergyFormatterUnit") public enum Unit: Int, Sendable { case joule = 11, kilojoule = 14, calorie = 1793, kilocalorie }
    open var numberFormatter: NumberFormatter! = plain()
    open var unitStyle = Formatter.UnitStyle.medium
    open var isForFoodEnergyUse = false
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    private func said(_ u: Unit) -> (String, String, Double) {
        switch u {
        case .joule: return ("joule", "J", 1)
        case .kilojoule: return ("kilojoule", "kJ", 1000)
        case .calorie: return ("calorie", "cal", 4.184)
        case .kilocalorie: return isForFoodEnergyUse ? ("foodcalorie", "Cal", 4184) : ("kilocalorie", "kcal", 4184)
        }
    }
    private func fitting(_ j: Double) -> Unit {
        let small = j > 0 && j <= (numberFormatter.countsInPounds ? 4184 : 1000)
        return numberFormatter.countsInPounds ? (small ? .calorie : .kilocalorie) : small ? .joule : .kilojoule
    }
    open func string(fromValue v: Double, unit: Unit) -> String { let u = said(unit); return numberFormatter.measure(v, u.0, u.1, unitStyle.width) }
    open func string(fromJoules j: Double) -> String { let u = fitting(j); return string(fromValue: j / said(u).2, unit: u) }
    open func unitString(fromValue v: Double, unit: Unit) -> String {
        if isForFoodEnergyUse, unit == .kilocalorie { return ["Calories", "Cal", "C"][unitStyle.width] }
        let u = said(unit)
        return unitAlone(v, u.0, u.1, unitStyle.width, numberFormatter)
    }
    open func unitString(fromJoules j: Double, usedUnit: UnsafeMutablePointer<Unit>?) -> String {
        let u = fitting(j)
        usedUnit?.pointee = u
        return unitString(fromValue: j / said(u).2, unit: u)
    }
    open override func string(for v: Any?) -> String? { (v as? NSNumber).map { string(fromJoules: $0.doubleValue) } }
}
extension NumberFormatter {
    /// Two measures that are one: feet and inches, stones and pounds.
    fileprivate func both(_ a: Double, _ one: String, _ symbol: String, _ b: Double, _ other: String, _ symbol2: String, _ width: Int) -> String {
        let plain = plain(); plain.locale = locale
        return (locale ?? .current).held.joined([plain.measure(a, one, symbol, width), measure(b, other, symbol2, width)], ["luw", "lus", "lun"][width])
    }
}
private func plain() -> NumberFormatter { let n = NumberFormatter(); n.numberStyle = .decimal; return n }
/// A unit without its number, in the language that the app is in, but one or more of it as that of the numbers counts: `feet` for one in Thai. Without a number it is one.
private func unitAlone(_ v: Double?, _ name: String, _ symbol: String, _ width: Int, _ numbers: NumberFormatter) -> String {
    let all = Locale.current.held.list(["uw", "us", "un"][width] + name), case_ = (v.map { numbers.plural($0) } ?? "one") + "~"
    guard let form = all.first(where: { $0.hasPrefix(case_) }) ?? all.first(where: { $0.hasPrefix("other~") }) ?? all.first(where: { !$0.hasPrefix("dnam~") }) else { return symbol }
    return (form.hasPrefix("{0}") ? form[...] : form.drop { $0 != "~" }.dropFirst()).replacingOccurrences(of: "{0}", with: "").trimmingCharacters(in: .whitespaces)
}
extension Formatter.UnitStyle { fileprivate var width: Int { [2, 1, 0][rawValue - 1] } }
extension NumberFormatter { fileprivate var countsInPounds: Bool { (locale ?? .current).held.measuredIn == "US" } }
