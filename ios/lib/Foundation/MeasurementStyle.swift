// Measures as people write them: the unit that a place uses for a road, a person or the weather, as precise as it is useful, with the name that a language has for it.

public struct MeasurementFormatUnitUsage<UnitType: Dimension>: Codable, Hashable, Sendable {
    /// As CLDR calls it, or `asProvided` for the unit that the measure came with.
    let usage: String
    init(_ s: String) { usage = s }
    public static var general: Self { Self("default") }
    public static var asProvided: Self { Self("asProvided") }
}
extension MeasurementFormatUnitUsage where UnitType == UnitLength {
    public static var person: Self { Self("person") }
    public static var personHeight: Self { Self("person-height") }
    public static var road: Self { Self("road") }
    public static var focalLength: Self { Self("focal-length") }
    public static var rainfall: Self { Self("rainfall") }
    public static var snowfall: Self { Self("snowfall") }
}
extension MeasurementFormatUnitUsage where UnitType == UnitMass { public static var personWeight: Self { Self("person") } }
extension MeasurementFormatUnitUsage where UnitType == UnitVolume { public static var liquid: Self { Self("fluid") } }
extension MeasurementFormatUnitUsage where UnitType == UnitEnergy {
    public static var food: Self { Self("food") }
    public static var workout: Self { Self("workout") }
}
extension MeasurementFormatUnitUsage where UnitType == UnitTemperature {
    public static var person: Self { Self("person") }
    public static var weather: Self { Self("weather") }
}

/// What a place measures something in: the first of the choices that it is enough for.
struct UnitChoice {
    /// Two or more that are written together, as feet and inches are.
    var units: [String], least = 1.0
    /// Rounded to so many, or to whole ones with two digits at least.
    var step: Double?

    /// `mile>0.5;foot>100.0^precision-increment/50;foot`, which all that don't say other have from the world.
    static func all(_ kind: String, _ usage: String, _ region: String?) -> [UnitChoice] {
        let lines = LocaleText.world("use:\(kind):\(usage)")
        guard let line = region.flatMap({ r in lines.first { $0.hasPrefix(r + "~") } }) ?? lines.first(where: { $0.hasPrefix("001~") }) else { return [] }
        return line.dropFirst(line.utf8.count - line.drop { $0 != "~" }.utf8.count + 1).split(separator: ";").map { one in
            let how = one.split(separator: "^"), at = how[0].split(separator: ">")
            return UnitChoice(units: at[0].components(separatedBy: "-and-"), least: at.count > 1 ? Double(at[1])! : 1, step: how.count > 1 ? how[1].split(separator: "/").last.flatMap { Double($0) } : nil)
        }
    }
    /// How many of its base unit each of these is, as exactly as it is laid down.
    static let size: [String: Double] = [
        "kilometer": 1000, "meter": 1, "centimeter": 0.01, "millimeter": 0.001, "mile": 1609.344, "yard": 0.9144, "foot": 0.3048, "inch": 0.0254, "mile-scandinavian": 10000,
        "tonne": 1000, "kilogram": 1, "gram": 0.001, "milligram": 1e-6, "microgram": 1e-9, "ton": 907.18474, "stone": 6.35029318, "pound": 0.45359237, "ounce": 0.028349523125,
        "kilocalorie": 4184, "foodcalorie": 4184, "kilojoule": 1000, "kilowatt-hour": 3_600_000,
        "square-kilometer": 1e6, "hectare": 10000, "square-meter": 1, "square-centimeter": 0.0001, "square-mile": 2589988.110336, "acre": 4046.8564224, "square-foot": 0.09290304, "square-inch": 0.00064516,
        "cubic-meter": 1000, "cubic-centimeter": 0.001, "liter": 1, "milliliter": 0.001, "cubic-foot": 28.316846592, "cubic-inch": 0.016387064, "gallon": 3.785411784, "quart": 0.946352946, "pint": 0.473176473, "cup": 0.2365882365,
        "fluid-ounce": 0.0295735295625, "tablespoon": 0.01478676478125, "teaspoon": 0.00492892159375, "gallon-imperial": 4.54609, "fluid-ounce-imperial": 0.0284130625,
        "megapascal": 1e6, "pascal": 1, "pound-force-per-square-inch": 6894.757293168361, "kilometer-per-hour": 1 / 3.6, "mile-per-hour": 0.44704, "meter-per-second": 1, "knot": 1852.0 / 3600,
        "gigawatt": 1e9, "megawatt": 1e6, "kilowatt": 1000, "watt": 1, "milliwatt": 0.001, "horsepower": 745.69987158227022, "liter-per-100-kilometer": 1]
}
extension Dimension {
    /// What kind of thing it measures, where places differ in what they measure it in.
    fileprivate var kind: String? {
        switch self {
        case is UnitLength: return "length"
        case is UnitMass: return "mass"
        case is UnitEnergy: return "energy"
        case is UnitArea: return "area"
        case is UnitVolume: return "volume"
        case is UnitPressure: return "pressure"
        case is UnitSpeed: return "speed"
        case is UnitPower: return "power"
        case is UnitFuelEfficiency: return "consumption"
        default: return nil
        }
    }
}
extension LocaleData {
    /// So many of a unit, whose number is written already.
    func measure(_ text: String, _ value: Double, digits: Int, _ unit: String?, _ symbol: String, _ width: Int, marks: Bool = false) -> String {
        let form = unit.flatMap { form(list(["uw", "us", "un"][width] + $0), value, digits: digits) } ?? "{0} " + symbol
        return marks ? form.filled(text) : form.replacingOccurrences(of: "{0}", with: text)
    }
}
/// A measure in the units of a place.
private struct Measured {
    let l: LocaleData, width: Int, style: FloatingPointFormatStyle<Double>, marks: Bool

    private func one(_ v: Double, _ unit: String?, _ symbol: String, _ style: NumberStyling) -> String {
        var value = v, digits = 0
        let text = style.text(NumberDigits(v)) { (value, digits) = ($0, $1) }
        return l.measure(text, value, digits: digits, unit, symbol, width, marks: marks)
    }
    func asGiven(_ v: Double, _ u: Dimension) -> String { one(v, u.name, u.symbol, style.how) }
    func chosen(_ v: Double, _ u: Dimension, _ usage: String) -> String {
        if u is UnitTemperature {
            let hot = UnitChoice.all("temperature", usage == "person" ? "default" : usage, l.measuredIn).first?.units.first == "fahrenheit", to = hot ? UnitTemperature.fahrenheit : .celsius
            // Twelve digits are more than any of these has, and what comes of counting to and fro is behind them.
            let x = u.isEqual(to) ? v : to.converter.value(fromBaseUnitValue: u.converter.baseUnitValue(fromValue: v))
            return one((x * 1e9).rounded() / 1e9, to.name, to.symbol, style.how)
        }
        let all = u.kind.map { UnitChoice.all($0, usage == "workout" ? "food" : usage, l.measuredIn) } ?? []
        let base = u.name.flatMap { UnitChoice.size[$0] }.map { $0 * v } ?? u.converter.baseUnitValue(fromValue: v)
        guard let choice = all.first(where: { c in UnitChoice.size[c.units[0]].map { abs(base) * (1 + .ulpOfOne) / $0 >= c.least } ?? false }) ?? all.last, let first = UnitChoice.size[choice.units[0]] else { return asGiven(v, u) }
        func styled(_ v: Double, last: Bool) -> NumberStyling {
            var s = style.how
            if !last { s.precision = .fractionLength(0); return s }
            guard s.precision == nil else { return s }
            if let step = choice.step { s.round(.toNearestOrEven, step) }
            // Whole ones, but two digits at least.
            s.precision = .fractionLength(0...max(0, v == 0 ? 0 : 1 - Int(log10(abs(v)).rounded(.down))))
            return s
        }
        // So many litres for a hundred kilometres everywhere, in the United States too.
        if u is UnitFuelEfficiency { return one(base, "liter-per-100-kilometer", "", styled(base, last: true)) }
        var left = base / first
        guard choice.units.count > 1 else { return one(left, choice.units[0], "", styled(left, last: true)) }
        var out: [String] = [], counts: [Double] = []
        for (i, name) in choice.units.enumerated() {
            if i == choice.units.count - 1 { counts.append(left); break }
            let whole = (left * (1 + .ulpOfOne)).rounded(.towardZero), next = UnitChoice.size[choice.units[i + 1]]!
            counts.append(whole)
            left = (left - whole) * UnitChoice.size[name]! / next
        }
        // Twelve inches after they are rounded are one foot more.
        var rounded = counts.last!
        _ = styled(rounded, last: true).text(NumberDigits(rounded)) { v, _ in rounded = v }
        let full = (UnitChoice.size[choice.units[counts.count - 2]]! / UnitChoice.size[choice.units[counts.count - 1]]!).rounded()
        if abs(rounded) >= full { counts[counts.count - 1] = 0; counts[counts.count - 2] += rounded < 0 ? -1 : 1 }
        for (i, n) in counts.enumerated() { out.append(one(i == 0 ? n : abs(n), choice.units[i], "", styled(n, last: i == counts.count - 1))) }
        // Of feet and inches only the last number is told as one, and no unit.
        if marks { out = out.enumerated().map { i, s in i == out.count - 1 ? s.unmarked(but: Mark.value) : s.unmarked(but: nil) } }
        // Hebrew's `and` has a dash before figures here, and in lists of texts, but not in lengths of time.
        let joined = l.joined(out, ["luw", "lus", "lun"][width])
        return l.language == "he" && out.count == 2 ? joined.replacingOccurrences(of: " ו" + out[1], with: " ו-" + out[1]) : joined
    }
}
extension LocaleData {
    var hotInFahrenheit: Bool { UnitChoice.all("temperature", "default", measuredIn).first?.units.first == "fahrenheit" }
    /// The place whose way to measure is asked for, which may be said beside the language.
    var measuredIn: String? {
        switch keywords["measure"] { case "ussystem"?: return "US"; case "uksystem"?: return "GB"; case "metric"?: return "001"; default: return place }
    }
}

extension Measurement where UnitType: Dimension {
    public struct FormatStyle: Foundation.FormatStyle, Sendable {
        public struct UnitWidth: Codable, Hashable, Sendable {
            let option: Int
            public static var wide: Self { Self(option: 0) }
            public static var abbreviated: Self { Self(option: 1) }
            public static var narrow: Self { Self(option: 2) }
        }
        public var width: UnitWidth, locale: Locale
        public var numberFormatStyle: FloatingPointFormatStyle<Double>?
        var usage: MeasurementFormatUnitUsage<UnitType>, _hidesScaleName = false
        public init(width: UnitWidth, locale: Locale = .autoupdatingCurrent, usage: MeasurementFormatUnitUsage<UnitType> = .general, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) {
            (self.width, self.locale, self.usage, self.numberFormatStyle) = (width, locale, usage, numberFormatStyle)
        }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        public func format(_ m: Measurement) -> String { text(m) }
        func text(_ m: Measurement, marks: Bool = false) -> String {
            let l = locale.held, m_ = Measured(l: l, width: width.option, style: (numberFormatStyle ?? .number).locale(locale), marks: marks)
            if _hidesScaleName {
                let to = usage == .asProvided ? nil : UnitChoice.all("temperature", usage.usage == "person" ? "default" : usage.usage, l.measuredIn).first?.units.first == "fahrenheit" ? UnitTemperature.fahrenheit : .celsius
                let bare = Measurement<UnitTemperature>(value: m.value, unit: m.unit as! UnitTemperature), there = to.map { bare.converted(to: $0).value } ?? m.value
                return m_.asGiven((there * 1e9).rounded() / 1e9, UnitTemperature.bare)
            }
            return usage == .asProvided ? m_.asGiven(m.value, m.unit) : m_.chosen(m.value, m.unit, usage.usage)
        }
    }
    public func formatted<S: Foundation.FormatStyle>(_ style: S) -> S.FormatOutput where S.FormatInput == Measurement { style.format(self) }
    public func formatted() -> String { FormatStyle(width: .abbreviated).format(self) }
}
extension UnitTemperature { fileprivate static let bare: UnitTemperature = of("°", 1, "generic") }
extension Measurement.FormatStyle where UnitType == UnitTemperature {
    /// Only a degree sign, without whose degrees they are.
    public var hidesScaleName: Bool { get { _hidesScaleName } set { _hidesScaleName = newValue } }
    public init(width: UnitWidth, locale: Locale = .autoupdatingCurrent, usage: MeasurementFormatUnitUsage<UnitType> = .general, hidesScaleName: Bool = false, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) {
        self.init(width: width, locale: locale, usage: usage, numberFormatStyle: numberFormatStyle)
        _hidesScaleName = hidesScaleName
    }
}
extension FormatStyle {
    public static func measurement<UnitType: Dimension>(width: Measurement<UnitType>.FormatStyle.UnitWidth, usage: MeasurementFormatUnitUsage<UnitType> = .general, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) -> Self where Self == Measurement<UnitType>.FormatStyle {
        Self(width: width, usage: usage, numberFormatStyle: numberFormatStyle)
    }
    public static func measurement(width: Measurement<UnitTemperature>.FormatStyle.UnitWidth, usage: MeasurementFormatUnitUsage<UnitTemperature> = .general, hidesScaleName: Bool = false, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) -> Self where Self == Measurement<UnitTemperature>.FormatStyle {
        Self(width: width, usage: usage, hidesScaleName: hidesScaleName, numberFormatStyle: numberFormatStyle)
    }
}
extension Measurement.FormatStyle where UnitType == UnitInformationStorage {
    public struct ByteCount: Foundation.FormatStyle, Sendable {
        public typealias Style = ByteCountFormatStyle.Style
        public typealias Units = ByteCountFormatStyle.Units
        var held: ByteCountFormatStyle
        public var style: ByteCountFormatStyle.Style { get { held.style } set { held.style = newValue } }
        public var allowedUnits: ByteCountFormatStyle.Units { get { held.allowedUnits } set { held.allowedUnits = newValue } }
        public var spellsOutZero: Bool { get { held.spellsOutZero } set { held.spellsOutZero = newValue } }
        public var includesActualByteCount: Bool { get { held.includesActualByteCount } set { held.includesActualByteCount = newValue } }
        public var locale: Locale { get { held.locale } set { held.locale = newValue } }
        public init(style: ByteCountFormatStyle.Style, allowedUnits: ByteCountFormatStyle.Units, spellsOutZero: Bool, includesActualByteCount: Bool, locale: Locale) {
            held = ByteCountFormatStyle(style: style, allowedUnits: allowedUnits, spellsOutZero: spellsOutZero, includesActualByteCount: includesActualByteCount, locale: locale)
        }
        public func format(_ v: Measurement<UnitInformationStorage>) -> String { held.format(Int64(v.converted(to: .bytes).value)) }
        public func locale(_ l: Locale) -> Self { var s = self; s.held.locale = l; return s }
    }
}
extension FormatStyle where Self == Measurement<UnitInformationStorage>.FormatStyle.ByteCount {
    public static func byteCount(style: ByteCountFormatStyle.Style, allowedUnits: ByteCountFormatStyle.Units = .all, spellsOutZero: Bool = true, includesActualByteCount: Bool = false) -> Self {
        Self(style: style, allowedUnits: allowedUnits, spellsOutZero: spellsOutZero, includesActualByteCount: includesActualByteCount, locale: .autoupdatingCurrent)
    }
}
