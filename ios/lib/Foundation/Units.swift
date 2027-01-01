// The units that `Measurement.swift` hasn't: each by what one is in the unit that all of its kind are counted in.

extension UnitLength {
    public static var megameters: UnitLength { of("Mm", 1e6) }; public static var hectometers: UnitLength { of("hm", 100) }; public static var decameters: UnitLength { of("dam", 10) }; public static var decimeters: UnitLength { of("dm", 0.1) }
    public static var micrometers: UnitLength { of("µm", 1e-6) }; public static var nanometers: UnitLength { of("nm", 1e-9) }; public static var picometers: UnitLength { of("pm", 1e-12) }; public static var scandinavianMiles: UnitLength { of("smi", 10000) }
    public static var lightyears: UnitLength { of("ly", 9.461e15) }; public static var nauticalMiles: UnitLength { of("NM", 1852) }; public static var fathoms: UnitLength { of("ftm", 1.8288) }; public static var furlongs: UnitLength { of("fur", 201.168) }
    public static var astronomicalUnits: UnitLength { of("ua", 1.496e11) }; public static var parsecs: UnitLength { of("pc", 3.086e16) }
}
extension UnitMass {
    public static var decigrams: UnitMass { of("dg", 0.0001) }; public static var centigrams: UnitMass { of("cg", 0.00001) }; public static var micrograms: UnitMass { of("µg", 1e-9) }; public static var nanograms: UnitMass { of("ng", 1e-12) }
    public static var picograms: UnitMass { of("pg", 1e-15) }; public static var stones: UnitMass { of("st", 0.157473) }; public static var metricTons: UnitMass { of("t", 1000) }; public static var shortTons: UnitMass { of("ton", 907.185) }
    public static var carats: UnitMass { of("ct", 0.0002) }; public static var ouncesTroy: UnitMass { of("oz t", 0.03110348) }; public static var slugs: UnitMass { of("slug", 14.5939) }
}
extension UnitDuration {
    public static var microseconds: UnitDuration { of("µs", 1e-6) }; public static var nanoseconds: UnitDuration { of("ns", 1e-9) }; public static var picoseconds: UnitDuration { of("ps", 1e-12) }
}
extension UnitAngle {
    public static var arcMinutes: UnitAngle { of("ʹ", 0.016667) }; public static var arcSeconds: UnitAngle { of("ʺ", 0.00027778) }; public static var gradians: UnitAngle { of("grad", 0.9) }; public static var revolutions: UnitAngle { of("rev", 360) }
}
open class UnitSpeed: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("m/s", 1) }
    public static var metersPerSecond: UnitSpeed { of("m/s", 1) }; public static var kilometersPerHour: UnitSpeed { of("km/h", 0.277778) }; public static var milesPerHour: UnitSpeed { of("mph", 0.44704) }; public static var knots: UnitSpeed { of("kn", 0.514444) }
}
open class UnitAcceleration: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("m/s²", 1) }
    public static var metersPerSecondSquared: UnitAcceleration { of("m/s²", 1) }; public static var gravity: UnitAcceleration { of("g", 9.81) }
}
open class UnitPressure: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("N/m²", 1) }
    public static var newtonsPerMetersSquared: UnitPressure { of("N/m²", 1) }; public static var gigapascals: UnitPressure { of("GPa", 1e9) }; public static var megapascals: UnitPressure { of("MPa", 1e6) }; public static var kilopascals: UnitPressure { of("kPa", 1000) }
    public static var hectopascals: UnitPressure { of("hPa", 100) }; public static var inchesOfMercury: UnitPressure { of("inHg", 3386.39) }; public static var bars: UnitPressure { of("bar", 100000) }; public static var millibars: UnitPressure { of("mbar", 100) }
    public static var millimetersOfMercury: UnitPressure { of("mmHg", 133.322) }; public static var poundsForcePerSquareInch: UnitPressure { of("psi", 6894.76) }
}
open class UnitEnergy: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("J", 1) }
    public static var kilojoules: UnitEnergy { of("kJ", 1000) }; public static var joules: UnitEnergy { of("J", 1) }; public static var kilocalories: UnitEnergy { of("kCal", 4184) }; public static var calories: UnitEnergy { of("cal", 4.184) }
    public static var kilowattHours: UnitEnergy { of("kWh", 3600000) }
}
open class UnitPower: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("W", 1) }
    public static var terawatts: UnitPower { of("TW", 1e12) }; public static var gigawatts: UnitPower { of("GW", 1e9) }; public static var megawatts: UnitPower { of("MW", 1e6) }; public static var kilowatts: UnitPower { of("kW", 1000) }
    public static var watts: UnitPower { of("W", 1) }; public static var milliwatts: UnitPower { of("mW", 0.001) }; public static var microwatts: UnitPower { of("µW", 1e-6) }; public static var nanowatts: UnitPower { of("nW", 1e-9) }
    public static var picowatts: UnitPower { of("pW", 1e-12) }; public static var femtowatts: UnitPower { of("fW", 1e-15) }; public static var horsepower: UnitPower { of("hp", 745.7) }
}
open class UnitFrequency: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("Hz", 1) }
    public static var terahertz: UnitFrequency { of("THz", 1e12) }; public static var gigahertz: UnitFrequency { of("GHz", 1e9) }; public static var megahertz: UnitFrequency { of("MHz", 1e6) }; public static var kilohertz: UnitFrequency { of("kHz", 1000) }
    public static var hertz: UnitFrequency { of("Hz", 1) }; public static var millihertz: UnitFrequency { of("mHz", 0.001) }; public static var microhertz: UnitFrequency { of("µHz", 1e-6) }; public static var nanohertz: UnitFrequency { of("nHz", 1e-9) }
    public static var framesPerSecond: UnitFrequency { of("fps", 1) }
}
open class UnitArea: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("m²", 1) }
    public static var squareMegameters: UnitArea { of("Mm²", 1e12) }; public static var squareKilometers: UnitArea { of("km²", 1e6) }; public static var squareMeters: UnitArea { of("m²", 1) }; public static var squareCentimeters: UnitArea { of("cm²", 0.0001) }
    public static var squareMillimeters: UnitArea { of("mm²", 0.000001) }; public static var squareMicrometers: UnitArea { of("µm²", 1e-12) }; public static var squareNanometers: UnitArea { of("nm²", 1e-18) }; public static var squareInches: UnitArea { of("in²", 0.00064516) }
    public static var squareFeet: UnitArea { of("ft²", 0.092903) }; public static var squareYards: UnitArea { of("yd²", 0.836127) }; public static var squareMiles: UnitArea { of("mi²", 2.59e6) }; public static var acres: UnitArea { of("ac", 4046.86) }
    public static var ares: UnitArea { of("a", 100) }; public static var hectares: UnitArea { of("ha", 10000) }
}
open class UnitVolume: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("L", 1) }
    public static var megaliters: UnitVolume { of("ML", 1e6) }; public static var kiloliters: UnitVolume { of("kL", 1000) }; public static var liters: UnitVolume { of("L", 1) }; public static var deciliters: UnitVolume { of("dL", 0.1) }
    public static var centiliters: UnitVolume { of("cL", 0.01) }; public static var milliliters: UnitVolume { of("mL", 0.001) }; public static var cubicKilometers: UnitVolume { of("km³", 1e12) }; public static var cubicMeters: UnitVolume { of("m³", 1000) }
    public static var cubicDecimeters: UnitVolume { of("dm³", 1) }; public static var cubicCentimeters: UnitVolume { of("cm³", 0.001) }; public static var cubicMillimeters: UnitVolume { of("mm³", 0.000001) }; public static var cubicInches: UnitVolume { of("in³", 0.0163871) }
    public static var cubicFeet: UnitVolume { of("ft³", 28.3168) }; public static var cubicYards: UnitVolume { of("yd³", 764.555) }; public static var cubicMiles: UnitVolume { of("mi³", 4.168e12) }; public static var acreFeet: UnitVolume { of("af", 1.233e6) }
    public static var bushels: UnitVolume { of("bsh", 35.2391) }; public static var teaspoons: UnitVolume { of("tsp", 0.00492892) }; public static var tablespoons: UnitVolume { of("tbsp", 0.0147868) }; public static var fluidOunces: UnitVolume { of("fl oz", 0.0295735) }
    public static var cups: UnitVolume { of("cup", 0.24) }; public static var pints: UnitVolume { of("pt", 0.473176) }; public static var quarts: UnitVolume { of("qt", 0.946353) }; public static var gallons: UnitVolume { of("gal", 3.78541) }
    public static var imperialTeaspoons: UnitVolume { of("tsp Imperial", 0.00591939) }; public static var imperialTablespoons: UnitVolume { of("tbsp Imperial", 0.0177582) }; public static var imperialFluidOunces: UnitVolume { of("fl oz Imperial", 0.0284131) }; public static var imperialPints: UnitVolume { of("pt Imperial", 0.568261) }
    public static var imperialQuarts: UnitVolume { of("qt Imperial", 1.13652) }; public static var imperialGallons: UnitVolume { of("gal Imperial", 4.54609) }; public static var metricCups: UnitVolume { of("metric cup", 0.25) }
}
open class UnitConcentrationMass: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("g/L", 1) }
    public static var gramsPerLiter: UnitConcentrationMass { of("g/L", 1) }; public static var milligramsPerDeciliter: UnitConcentrationMass { of("mg/dL", 0.01) }
    public static func millimolesPerLiter(withGramsPerMole g: Double) -> UnitConcentrationMass { of("mmol/L", 0.001 * g) }
}
open class UnitDispersion: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("ppm", 1) }
    public static var partsPerMillion: UnitDispersion { of("ppm", 1) }
}
open class UnitElectricCurrent: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("A", 1) }
    public static var megaamperes: UnitElectricCurrent { of("MA", 1e6) }; public static var kiloamperes: UnitElectricCurrent { of("kA", 1000) }; public static var amperes: UnitElectricCurrent { of("A", 1) }; public static var milliamperes: UnitElectricCurrent { of("mA", 0.001) }
    public static var microamperes: UnitElectricCurrent { of("µA", 1e-6) }
}
open class UnitElectricCharge: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("C", 1) }
    public static var coulombs: UnitElectricCharge { of("C", 1) }; public static var megaampereHours: UnitElectricCharge { of("MAh", 3.6e9) }; public static var kiloampereHours: UnitElectricCharge { of("kAh", 3600000) }; public static var ampereHours: UnitElectricCharge { of("Ah", 3600) }
    public static var milliampereHours: UnitElectricCharge { of("mAh", 3.6) }; public static var microampereHours: UnitElectricCharge { of("µAh", 0.0036) }
}
open class UnitElectricPotentialDifference: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("V", 1) }
    public static var megavolts: UnitElectricPotentialDifference { of("MV", 1e6) }; public static var kilovolts: UnitElectricPotentialDifference { of("kV", 1000) }; public static var volts: UnitElectricPotentialDifference { of("V", 1) }; public static var millivolts: UnitElectricPotentialDifference { of("mV", 0.001) }
    public static var microvolts: UnitElectricPotentialDifference { of("µV", 1e-6) }
}
open class UnitElectricResistance: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("Ω", 1) }
    public static var megaohms: UnitElectricResistance { of("MΩ", 1e6) }; public static var kiloohms: UnitElectricResistance { of("kΩ", 1000) }; public static var ohms: UnitElectricResistance { of("Ω", 1) }; public static var milliohms: UnitElectricResistance { of("mΩ", 0.001) }
    public static var microohms: UnitElectricResistance { of("µΩ", 1e-6) }
}
open class UnitIlluminance: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("lx", 1) }
    public static var lux: UnitIlluminance { of("lx", 1) }
}
/// The more, the less: how far on a gallon is how little for a way.
private final class UnitConverterReciprocal: UnitConverter, @unchecked Sendable { let k: Double; init(_ k: Double) { self.k = k }; override func baseUnitValue(fromValue v: Double) -> Double { k / v }; override func value(fromBaseUnitValue v: Double) -> Double { k / v } }
open class UnitFuelEfficiency: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("L/100km", 1) }
    public static var litersPer100Kilometers: UnitFuelEfficiency { of("L/100km", 1) }; public static var milesPerGallon: UnitFuelEfficiency { UnitFuelEfficiency(symbol: "mpg", converter: UnitConverterReciprocal(235.215)) }; public static var milesPerImperialGallon: UnitFuelEfficiency { UnitFuelEfficiency(symbol: "mpg Imperial", converter: UnitConverterReciprocal(282.481)) }
}

/// Written as a number and a unit by its symbol and how it is counted.
extension Measurement: Codable {
    private enum Keys: String, CodingKey { case value, unit }
    private enum UnitKeys: String, CodingKey { case symbol, converter }
    private enum ConverterKeys: String, CodingKey { case coefficient, constant }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: Keys.self), u = try c.nestedContainer(keyedBy: UnitKeys.self, forKey: .unit), s = try u.decode(String.self, forKey: .symbol), v = try c.decode(Double.self, forKey: .value)
        if let kind = UnitType.self as? Dimension.Type {
            let k = try u.nestedContainer(keyedBy: ConverterKeys.self, forKey: .converter)
            self.init(value: v, unit: kind.init(symbol: s, converter: UnitConverterLinear(coefficient: try k.decode(Double.self, forKey: .coefficient), constant: try k.decode(Double.self, forKey: .constant))) as! UnitType)
        } else { self.init(value: v, unit: UnitType(symbol: s)) }
    }
    public func encode(to e: any Encoder) throws {
        var c = e.container(keyedBy: Keys.self)
        try c.encode(value, forKey: .value)
        var u = c.nestedContainer(keyedBy: UnitKeys.self, forKey: .unit)
        try u.encode(unit.symbol, forKey: .symbol)
        guard let d = unit as? Dimension else { return }
        guard let l = d.converter as? UnitConverterLinear else { preconditionFailure("Cannot encode the UnitType.converter of type \(type(of: d.converter))") }
        var k = u.nestedContainer(keyedBy: ConverterKeys.self, forKey: .converter)
        try k.encode(l.coefficient, forKey: .coefficient)
        try k.encode(l.constant, forKey: .constant)
    }
}
