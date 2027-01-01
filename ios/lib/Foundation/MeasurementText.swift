// A measurement in words: in the unit that people where the phone is use for it, or as it was given. The words are English ones; the
// short signs are about the same everywhere.

/// By a unit's symbol: after a number for short, as short as can be, and written out for one and for many
private let unitWords: [String: (short: String, narrow: String, one: String, many: String)] = {
    var all: [String: (String, String, String, String)] = [:]
    for line in """
        m| m|m|meter|meters
        km| km|km|kilometer|kilometers
        dm| dm|dm|decimeter|decimeters
        cm| cm|cm|centimeter|centimeters
        mm| mm|mm|millimeter|millimeters
        µm| μm|μm|micrometer|micrometers
        nm| nm|nm|nanometer|nanometers
        mi| mi|mi|mile|miles
        yd| yd|yd|yard|yards
        ft| ft|′|foot|feet
        in| in|″|inch|inches
        NM| nmi|nmi|nautical mile|nautical miles
        ly| ly|ly|light year|light years
        smi| smi|smi|mile-scandinavian|miles-scandinavian
        kg| kg|kg|kilogram|kilograms
        g| g|g|gram|grams
        mg| mg|mg|milligram|milligrams
        µg| mcg|mcg|microgram|micrograms
        t| t|t|metric ton|metric tons
        ton| tn|tn|ton|tons
        lb| lb|#|pound|pounds
        oz| oz|oz|ounce|ounces
        st| st|st|stone|stones
        ct| CD|CD|carat|carats
        °C|°C|°C|degree Celsius|degrees Celsius
        °F|°F|°|degree Fahrenheit|degrees Fahrenheit
        K| K|K|kelvin|kelvins
        °| deg|°|degree|degrees
        rad| rad|rad|radian|radians
        rev| rev|rev|revolution|revolutions
        hr| hr|h|hour|hours
        min| min|m|minute|minutes
        s| sec|s|second|seconds
        ms| ms|ms|millisecond|milliseconds
        µs| μs|μs|microsecond|microseconds
        ns| ns|ns|nanosecond|nanoseconds
        m/s| m/s|m/s|meter per second|meters per second
        km/h| km/h|km/h|kilometer per hour|kilometers per hour
        mph| mph|mph|mile per hour|miles per hour
        kn| kn|kn|knot|knots
        m/s²| m/s²|m/s²|meter per second squared|meters per second squared
        hPa| hPa|hPa|hectopascal|hectopascals
        kPa| kPa|kPa|kilopascal|kilopascals
        mbar| mbar|mb|millibar|millibars
        bar| bar|bar|bar|bars
        inHg| inHg|″ Hg|inch of mercury|inches of mercury
        mmHg| mmHg|mmHg|millimeter of mercury|millimeters of mercury
        psi| psi|psi|pound-force per square inch|pounds-force per square inch
        kJ| kJ|kJ|kilojoule|kilojoules
        J| J|J|joule|joules
        kCal| kcal|kcal|kilocalorie|kilocalories
        cal| cal|cal|calorie|calories
        kWh| kWh|kWh|kilowatt hour|kilowatt-hours
        W| W|W|watt|watts
        kW| kW|kW|kilowatt|kilowatts
        MW| MW|MW|megawatt|megawatts
        GW| GW|GW|gigawatt|gigawatts
        mW| mW|mW|milliwatt|milliwatts
        hp| hp|hp|horsepower|horsepower
        Hz| Hz|Hz|hertz|hertz
        kHz| kHz|kHz|kilohertz|kilohertz
        MHz| MHz|MHz|megahertz|megahertz
        GHz| GHz|GHz|gigahertz|gigahertz
        L| L|L|liter|liters
        dL| dL|dL|deciliter|deciliters
        cL| cL|cL|centiliter|centiliters
        mL| mL|mL|milliliter|milliliters
        m³| m³|m³|cubic meter|cubic meters
        cm³| cm³|cm³|cubic centimeter|cubic centimeters
        gal| gal|gal|gallon|gallons
        qt| qt|qt|quart|quarts
        pt| pt|pt|pint|pints
        cup| c|c|cup|cups
        fl oz| fl oz|fl oz|fluid ounce|fluid ounces
        tbsp| tbsp|tbsp|tablespoon|tablespoons
        tsp| tsp|tsp|teaspoon|teaspoons
        km²| km²|km²|square kilometer|square kilometers
        m²| m²|m²|square meter|square meters
        cm²| cm²|cm²|square centimeter|square centimeters
        mi²| sq mi|mi²|square mile|square miles
        ft²| sq ft|ft²|square foot|square feet
        yd²| yd²|yd²|square yard|square yards
        in²| in²|in²|square inch|square inches
        ac| ac|ac|acre|acres
        ha| ha|ha|hectare|hectares
        V| V|V|volt|volts
        A| A|A|ampere|amperes
        mA| mA|mA|milliampere|milliamperes
        Ω| Ω|Ω|ohm|ohms
        lx| lx|lx|lux|lux
        bit| bit|bit|bit|bits
        B| byte|B|byte|bytes
        kB| kB|kB|kilobyte|kilobytes
        MB| MB|MB|megabyte|megabytes
        GB| GB|GB|gigabyte|gigabytes
        TB| TB|TB|terabyte|terabytes
        mg/dL| mg/dL|mg/dL|milligram per deciliter|milligrams per deciliter
        mmol/L| mmol/L|mmol/L|millimole per liter|millimoles per liter
        L/100km| L/100 km|L/100km|liter per 100 kilometers|liters per 100 kilometers
        mpg| mpg|mpg|mile per gallon|miles per gallon
        ppm| ppm|ppm|part per million|parts per million
        """.split(separator: "\n") {
        let w = line.drop { $0 == " " }.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        all[w[0]] = (w[1], w[2], w[3], w[4])
    }
    return all
}()

public struct MeasurementFormatUnitUsage<UnitType: Dimension>: Hashable, Codable, Sendable {
    let name: String
    public static var general: Self { Self(name: "general") }
    public static var asProvided: Self { Self(name: "asProvided") }
}
extension MeasurementFormatUnitUsage where UnitType == UnitLength { public static var person: Self { Self(name: "person") }; public static var personHeight: Self { Self(name: "personHeight") }; public static var road: Self { Self(name: "road") }; public static var focalLength: Self { Self(name: "focalLength") }; public static var rainfall: Self { Self(name: "rainfall") }; public static var snowfall: Self { Self(name: "snowfall") }; public static var visibility: Self { Self(name: "visibility") } }
extension MeasurementFormatUnitUsage where UnitType == UnitTemperature { public static var person: Self { Self(name: "person") }; public static var weather: Self { Self(name: "weather") } }
extension MeasurementFormatUnitUsage where UnitType == UnitMass { public static var personWeight: Self { Self(name: "personWeight") } }
extension MeasurementFormatUnitUsage where UnitType == UnitEnergy { public static var food: Self { Self(name: "food") }; public static var workout: Self { Self(name: "workout") } }
extension MeasurementFormatUnitUsage where UnitType == UnitSpeed { public static var wind: Self { Self(name: "wind") } }
extension MeasurementFormatUnitUsage where UnitType == UnitPressure { public static var barometric: Self { Self(name: "barometric") } }
extension MeasurementFormatUnitUsage where UnitType == UnitVolume { public static var liquid: Self { Self(name: "liquid") } }
/// What one counts in here, the largest first: the first that there is one of is taken.
private func countedIn(_ u: Dimension, _ usage: String, _ l: Locale) -> [Dimension] {
    let (us, uk) = (l.measurementSystem == .us, l.measurementSystem == .uk)
    switch u {
    case is UnitTemperature: return [us ? UnitTemperature.fahrenheit : .celsius]
    case is UnitLength:
        switch usage {
        case "person", "personHeight": return us || uk ? [UnitLength.feet, .inches] : [UnitLength.centimeters]
        case "road": return us ? [UnitLength.miles, .feet] : uk ? [UnitLength.miles, .yards] : [UnitLength.kilometers, .meters]
        case "focalLength": return [UnitLength.millimeters]
        case "rainfall": return [us ? UnitLength.inches : .millimeters]
        case "snowfall": return [us ? UnitLength.inches : .centimeters]
        case "visibility": return us || uk ? [UnitLength.miles] : [UnitLength.kilometers, .meters]
        default: return us ? [UnitLength.miles, .feet, .inches] : [UnitLength.kilometers, .meters, .centimeters]
        }
    case is UnitMass: return usage == "personWeight" ? [us ? UnitMass.pounds : .kilograms] : us ? [UnitMass.pounds, .ounces] : [UnitMass.kilograms, .grams]
    case is UnitSpeed: return [us || uk ? UnitSpeed.milesPerHour : .kilometersPerHour]
    default: return [u]
    }
}

extension Measurement where UnitType: Dimension {
    public func formatted() -> String { formatted(FormatStyle(width: .abbreviated)) }
    public struct FormatStyle: Foundation.FormatStyle, Sendable {
        public struct UnitWidth: Hashable, Codable, Sendable { let name: String; public static var wide: Self { Self(name: "wide") }; public static var abbreviated: Self { Self(name: "abbreviated") }; public static var narrow: Self { Self(name: "narrow") } }
        public var width: UnitWidth, locale: Locale, usage: MeasurementFormatUnitUsage<UnitType>?, numberFormatStyle: FloatingPointFormatStyle<Double>?
        /// Of a temperature: whether it says by whose scale
        public var hidesScaleName = false
        public init(width: UnitWidth, locale: Locale = .autoupdatingCurrent, usage: MeasurementFormatUnitUsage<UnitType> = .general, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) { (self.width, self.locale, self.usage, self.numberFormatStyle) = (width, locale, usage, numberFormatStyle) }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        public func format(_ m: Measurement<UnitType>) -> String {
            var (v, u) = (m.value, m.unit as Dimension), number = numberFormatStyle
            if let usage, usage.name != "asProvided" {
                let base = m.unit.converter.baseUnitValue(fromValue: m.value), all = countedIn(m.unit, usage.name, locale)
                u = all.first { Swift.abs($0.converter.value(fromBaseUnitValue: base)) >= 1 } ?? all.last!
                v = u.isEqual(m.unit) ? m.value : u.converter.value(fromBaseUnitValue: base)
                // Whole, but two digits at least
                number = number ?? .number.precision(Swift.abs(v) >= 9.95 ? .fractionLength(0) : .fractionLength(0...(Swift.abs(v) >= 0.995 ? 1 : 2)))
            }
            let text = (number ?? .number).locale(locale).format(v), isOne = text == "1"
            if hidesScaleName, u is UnitTemperature, !(u.symbol == "K") { return width == .wide ? text + (isOne ? " degree" : " degrees") : text + "°" }
            guard let w = unitWords[u.symbol] else { return width == .wide ? unready("the words for the unit \(u.symbol)") : text + (width == .narrow ? "" : " ") + u.symbol }
            switch width {
            case .wide: if locale.language.languageCode?.identifier != "en" { unready("the words for units in \(locale.identifier)") as Void }; return text + " " + (isOne ? w.one : w.many)
            case .narrow: return text + w.narrow
            default: return text + (u.symbol == "B" && !isOne ? " byte" : w.short)
            }
        }
    }
    public func formatted<S: Foundation.FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == Measurement<UnitType> { s.format(self) }
}
extension Measurement.FormatStyle where UnitType == UnitTemperature {
    public init(width: UnitWidth, locale: Locale = .autoupdatingCurrent, usage: MeasurementFormatUnitUsage<UnitType> = .general, hidesScaleName: Bool, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) { self.init(width: width, locale: locale, usage: usage, numberFormatStyle: numberFormatStyle); self.hidesScaleName = hidesScaleName }
}
extension FormatStyle {
    public static func measurement<U: Dimension>(width: Measurement<U>.FormatStyle.UnitWidth, usage: MeasurementFormatUnitUsage<U> = .general, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) -> Self where Self == Measurement<U>.FormatStyle { Self(width: width, usage: usage, numberFormatStyle: numberFormatStyle) }
    public static func measurement(width: Measurement<UnitTemperature>.FormatStyle.UnitWidth, usage: MeasurementFormatUnitUsage<UnitTemperature> = .general, hidesScaleName: Bool, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) -> Self where Self == Measurement<UnitTemperature>.FormatStyle { Self(width: width, usage: usage, hidesScaleName: hidesScaleName, numberFormatStyle: numberFormatStyle) }
}

/// The older way to the same words
open class MeasurementFormatter: Formatter, @unchecked Sendable {
    public struct UnitOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let providedUnit = Self(rawValue: 1), naturalScale = Self(rawValue: 2), temperatureWithoutUnit = Self(rawValue: 4) }
    open var unitOptions: UnitOptions = [], unitStyle = Formatter.UnitStyle.medium, locale: Locale! = .current
    private var own: NumberFormatter?
    open var numberFormatter: NumberFormatter! { get { if own == nil { own = NumberFormatter(); own!.numberStyle = .decimal; own!.locale = locale }; return own } set { own = newValue } }
    open func string<U: Unit>(from m: Measurement<U>) -> String {
        guard let d = m.unit as? Dimension else { return (numberFormatter.string(from: NSNumber(value: m.value)) ?? "") + " " + m.unit.symbol }
        var (v, u) = (m.value, d)
        if !unitOptions.contains(.providedUnit) {
            let base = d.converter.baseUnitValue(fromValue: v), all = countedIn(d, unitOptions.contains(.naturalScale) ? "general" : d is UnitLength ? "road" : "general", locale)
            u = all.first { Swift.abs($0.converter.value(fromBaseUnitValue: base)) >= 1 } ?? all.last!
            if !u.isEqual(d) { v = u.converter.value(fromBaseUnitValue: base) }
        }
        let text = numberFormatter.string(from: NSNumber(value: v)) ?? "", isOne = text == "1"
        if unitOptions.contains(.temperatureWithoutUnit), u is UnitTemperature { return text + "°" }
        guard let w = unitWords[u.symbol] else { return text + " " + u.symbol }
        return text + (unitStyle == .long ? " " + (isOne ? w.one : w.many) : unitStyle == .short ? w.narrow : w.short)
    }
    open func string(from u: Unit) -> String { unitWords[u.symbol].map { unitStyle == .long ? $0.many : unitStyle == .short ? $0.narrow : $0.short.trimmingCharacters(in: .whitespaces) } ?? u.symbol }
    open override func string(for o: Any?) -> String? { nil }
}

/// What the three older ones for one kind each have in common: a number and a unit that the caller names.
open class _OneKindFormatter: Formatter, @unchecked Sendable {
    open var unitStyle = Formatter.UnitStyle.medium, numberFormatter: NumberFormatter! = { let f = NumberFormatter(); f.numberStyle = .decimal; return f }()
    func text(_ v: Double, _ symbol: String) -> String {
        let n = numberFormatter.string(from: NSNumber(value: v)) ?? "", w = unitWords[symbol]!
        return n + (unitStyle == .long ? " " + (n == "1" ? w.one : w.many) : unitStyle == .short ? w.narrow : w.short)
    }
    func word(_ v: Double, _ symbol: String) -> String { let w = unitWords[symbol]!; return unitStyle == .long ? (v == 1 ? w.one : w.many) : unitStyle == .short ? w.narrow : w.short.trimmingCharacters(in: .whitespaces) }
    var isMetric: Bool { (numberFormatter.locale ?? .current).measurementSystem != .us }
    open override func string(for o: Any?) -> String? { nil }
}
open class MassFormatter: _OneKindFormatter, @unchecked Sendable {
    public enum Unit: Int, Sendable { case gram = 11, kilogram = 14, ounce = 1537, pound = 1538, stone = 1539; var symbol: String { switch self { case .gram: "g"; case .kilogram: "kg"; case .ounce: "oz"; case .pound: "lb"; case .stone: "st" } } }
    open var isForPersonMassUse = false
    open func string(fromValue v: Double, unit u: Unit) -> String { text(v, u.symbol) }
    open func unitString(fromValue v: Double, unit u: Unit) -> String { word(v, u.symbol) }
    open func string(fromKilograms k: Double) -> String { let (v, u) = own(k); return text(v, u.symbol) }
    open func unitString(fromKilograms k: Double, usedUnit: UnsafeMutablePointer<Unit>?) -> String { let (v, u) = own(k); usedUnit?.pointee = u; return word(v, u.symbol) }
    private func own(_ k: Double) -> (Double, Unit) { isMetric ? (k >= 1 || isForPersonMassUse ? (k, .kilogram) : (k * 1000, .gram)) : k / 0.45359237 >= 1 || isForPersonMassUse ? (k / 0.45359237, .pound) : (k / 0.028349523125, .ounce) }
}
open class LengthFormatter: _OneKindFormatter, @unchecked Sendable {
    public enum Unit: Int, Sendable { case millimeter = 8, centimeter, meter = 11, kilometer = 14, inch = 1281, foot, yard, mile; var symbol: String { switch self { case .millimeter: "mm"; case .centimeter: "cm"; case .meter: "m"; case .kilometer: "km"; case .inch: "in"; case .foot: "ft"; case .yard: "yd"; case .mile: "mi" } } }
    open var isForPersonHeightUse = false
    open func string(fromValue v: Double, unit u: Unit) -> String { text(v, u.symbol) }
    open func unitString(fromValue v: Double, unit u: Unit) -> String { word(v, u.symbol) }
    open func string(fromMeters m: Double) -> String { let (v, u) = own(m); return text(v, u.symbol) }
    open func unitString(fromMeters m: Double, usedUnit: UnsafeMutablePointer<Unit>?) -> String { let (v, u) = own(m); usedUnit?.pointee = u; return word(v, u.symbol) }
    private func own(_ m: Double) -> (Double, Unit) { isMetric ? (isForPersonHeightUse ? (m * 100, .centimeter) : m >= 1000 ? (m / 1000, .kilometer) : m >= 1 ? (m, .meter) : m >= 0.01 ? (m * 100, .centimeter) : (m * 1000, .millimeter)) : m >= 1609.344 ? (m / 1609.344, .mile) : m >= 0.9144 && !isForPersonHeightUse ? (m / 0.9144, .yard) : m >= 0.3048 ? (m / 0.3048, .foot) : (m / 0.0254, .inch) }
}
open class EnergyFormatter: _OneKindFormatter, @unchecked Sendable {
    public enum Unit: Int, Sendable { case joule = 11, kilojoule = 14, calorie = 1793, kilocalorie; var symbol: String { switch self { case .joule: "J"; case .kilojoule: "kJ"; case .calorie: "cal"; case .kilocalorie: "kCal" } } }
    open var isForFoodEnergyUse = false
    open func string(fromValue v: Double, unit u: Unit) -> String { text(v, u.symbol) }
    open func unitString(fromValue v: Double, unit u: Unit) -> String { word(v, u.symbol) }
    open func string(fromJoules j: Double) -> String { let (v, u) = own(j); return text(v, u.symbol) }
    open func unitString(fromJoules j: Double, usedUnit: UnsafeMutablePointer<Unit>?) -> String { let (v, u) = own(j); usedUnit?.pointee = u; return word(v, u.symbol) }
    private func own(_ j: Double) -> (Double, Unit) { isMetric && !isForFoodEnergyUse ? (j >= 1000 ? (j / 1000, .kilojoule) : (j, .joule)) : j >= 4184 ? (j / 4184, .kilocalorie) : (j / 4.184, .calorie) }
}
