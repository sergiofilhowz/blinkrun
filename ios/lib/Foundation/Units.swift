/// The units that are there, each with its symbol, how many of its base unit it is, and what it is called in the lines of a language when that isn't its name.

open class UnitAcceleration: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("m/s²", 1, "meter-per-square-second") }
    public static let metersPerSecondSquared: UnitAcceleration = of("m/s²", 1, "meter-per-square-second")
    public static let gravity: UnitAcceleration = of("g", 9.81, "g-force")
}
open class UnitAngle: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("°", 1, "degree") }
    public static let degrees: UnitAngle = of("°", 1, "degree")
    public static let arcMinutes: UnitAngle = of("ʹ", 0.016667, "arc-minute")
    public static let arcSeconds: UnitAngle = of("ʺ", 0.00027778, "arc-second")
    public static let radians: UnitAngle = of("rad", 57.29577951308232, "radian")
    public static let gradians: UnitAngle = of("grad", 0.9, nil)
    public static let revolutions: UnitAngle = of("rev", 360, "revolution")
}
open class UnitArea: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("m²", 1, "square-meter") }
    public static let squareMegameters: UnitArea = of("Mm²", 1e12, nil)
    public static let squareKilometers: UnitArea = of("km²", 1e6, "square-kilometer")
    public static let squareMeters: UnitArea = of("m²", 1, "square-meter")
    public static let squareCentimeters: UnitArea = of("cm²", 0.0001, "square-centimeter")
    public static let squareMillimeters: UnitArea = of("mm²", 0.000001, nil)
    public static let squareMicrometers: UnitArea = of("µm²", 1e-12, nil)
    public static let squareNanometers: UnitArea = of("nm²", 1e-18, nil)
    public static let squareInches: UnitArea = of("in²", 0.00064516, "square-inch")
    public static let squareFeet: UnitArea = of("ft²", 0.09290304, "square-foot")
    public static let squareYards: UnitArea = of("yd²", 0.83612736, "square-yard")
    public static let squareMiles: UnitArea = of("mi²", 2.589988110336e6, "square-mile")
    public static let acres: UnitArea = of("ac", 4046.8564224, "acre")
    public static let ares: UnitArea = of("a", 100, nil)
    public static let hectares: UnitArea = of("ha", 10000, "hectare")
}
open class UnitConcentrationMass: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("g/L", 1, nil) }
    public static let gramsPerLiter: UnitConcentrationMass = of("g/L", 1, nil)
    public static let milligramsPerDeciliter: UnitConcentrationMass = of("mg/dL", 0.01, "milligram-ofglucose-per-deciliter")
    open class func millimolesPerLiter(withGramsPerMole g: Double) -> UnitConcentrationMass { of("mmol/L", g / 1000, "millimole-per-liter") }
}
open class UnitDispersion: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("ppm", 1, "part-per-1e6") }
    public static let partsPerMillion: UnitDispersion = of("ppm", 1, "part-per-1e6")
}
open class UnitDuration: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("s", 1, "second") }
    public static let hours: UnitDuration = of("hr", 3600, "hour")
    public static let minutes: UnitDuration = of("min", 60, "minute")
    public static let seconds: UnitDuration = of("s", 1, "second")
    public static let milliseconds: UnitDuration = of("ms", 0.001, "millisecond")
    public static let microseconds: UnitDuration = of("µs", 1e-6, "microsecond")
    public static let nanoseconds: UnitDuration = of("ns", 1e-9, "nanosecond")
    public static let picoseconds: UnitDuration = of("ps", 1e-12, nil)
}
open class UnitElectricCharge: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("C", 1, nil) }
    public static let coulombs: UnitElectricCharge = of("C", 1, nil)
    public static let megaampereHours: UnitElectricCharge = of("MAh", 3.6e9, nil)
    public static let kiloampereHours: UnitElectricCharge = of("kAh", 3600000, nil)
    public static let ampereHours: UnitElectricCharge = of("Ah", 3600, nil)
    public static let milliampereHours: UnitElectricCharge = of("mAh", 3.6, nil)
    public static let microampereHours: UnitElectricCharge = of("µAh", 0.0036, nil)
}
open class UnitElectricCurrent: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("A", 1, "ampere") }
    public static let megaamperes: UnitElectricCurrent = of("MA", 1e6, nil)
    public static let kiloamperes: UnitElectricCurrent = of("kA", 1000, nil)
    public static let amperes: UnitElectricCurrent = of("A", 1, "ampere")
    public static let milliamperes: UnitElectricCurrent = of("mA", 0.001, "milliampere")
    public static let microamperes: UnitElectricCurrent = of("µA", 1e-6, nil)
}
open class UnitElectricPotentialDifference: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("V", 1, "volt") }
    public static let megavolts: UnitElectricPotentialDifference = of("MV", 1e6, nil)
    public static let kilovolts: UnitElectricPotentialDifference = of("kV", 1000, nil)
    public static let volts: UnitElectricPotentialDifference = of("V", 1, "volt")
    public static let millivolts: UnitElectricPotentialDifference = of("mV", 0.001, nil)
    public static let microvolts: UnitElectricPotentialDifference = of("µV", 1e-6, nil)
}
open class UnitElectricResistance: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("Ω", 1, "ohm") }
    public static let megaohms: UnitElectricResistance = of("MΩ", 1e6, nil)
    public static let kiloohms: UnitElectricResistance = of("kΩ", 1000, nil)
    public static let ohms: UnitElectricResistance = of("Ω", 1, "ohm")
    public static let milliohms: UnitElectricResistance = of("mΩ", 0.001, nil)
    public static let microohms: UnitElectricResistance = of("µΩ", 1e-6, nil)
}
open class UnitEnergy: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("J", 1, "joule") }
    public static let kilojoules: UnitEnergy = of("kJ", 1000, "kilojoule")
    public static let joules: UnitEnergy = of("J", 1, "joule")
    public static let kilocalories: UnitEnergy = of("kCal", 4184, "kilocalorie")
    public static let calories: UnitEnergy = of("cal", 4.184, "calorie")
    public static let kilowattHours: UnitEnergy = of("kWh", 3600000, "kilowatt-hour")
}
open class UnitFrequency: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("Hz", 1, "hertz") }
    public static let terahertz: UnitFrequency = of("THz", 1e12, nil)
    public static let gigahertz: UnitFrequency = of("GHz", 1e9, "gigahertz")
    public static let megahertz: UnitFrequency = of("MHz", 1e6, "megahertz")
    public static let kilohertz: UnitFrequency = of("kHz", 1000, "kilohertz")
    public static let hertz: UnitFrequency = of("Hz", 1, "hertz")
    public static let millihertz: UnitFrequency = of("mHz", 0.001, nil)
    public static let microhertz: UnitFrequency = of("µHz", 1e-6, nil)
    public static let nanohertz: UnitFrequency = of("nHz", 1e-9, nil)
    public static let framesPerSecond: UnitFrequency = of("fps", 1, nil)
}
open class UnitFuelEfficiency: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("L/100km", 1, "liter-per-100-kilometer") }
    public static let litersPer100Kilometers: UnitFuelEfficiency = of("L/100km", 1, "liter-per-100-kilometer")
    public static let milesPerImperialGallon: UnitFuelEfficiency = turned("mpg", 282.481, "mile-per-gallon-imperial")
    public static let milesPerGallon: UnitFuelEfficiency = turned("mpg", 235.215, "mile-per-gallon")
}
open class UnitIlluminance: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("lx", 1, "lux") }
    public static let lux: UnitIlluminance = of("lx", 1, "lux")
}
open class UnitInformationStorage: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("B", 1, "byte") }
    public static let bytes: UnitInformationStorage = of("B", 1, "byte")
    public static let bits: UnitInformationStorage = of("bit", 0.125, "bit")
    public static let nibbles: UnitInformationStorage = of("nibble", 0.5, nil)
    public static let yottabytes: UnitInformationStorage = of("YB", 1e24, nil)
    public static let zettabytes: UnitInformationStorage = of("ZB", 1e21, nil)
    public static let exabytes: UnitInformationStorage = of("EB", 1e18, nil)
    public static let petabytes: UnitInformationStorage = of("PB", 1e15, "petabyte")
    public static let terabytes: UnitInformationStorage = of("TB", 1e12, "terabyte")
    public static let gigabytes: UnitInformationStorage = of("GB", 1e9, "gigabyte")
    public static let megabytes: UnitInformationStorage = of("MB", 1e6, "megabyte")
    public static let kilobytes: UnitInformationStorage = of("kB", 1000, "kilobyte")
    public static let yottabits: UnitInformationStorage = of("Yb", 1.25e23, nil)
    public static let zettabits: UnitInformationStorage = of("Zb", 1.25e20, nil)
    public static let exabits: UnitInformationStorage = of("Eb", 1.25e17, nil)
    public static let petabits: UnitInformationStorage = of("Pb", 1.25e14, nil)
    public static let terabits: UnitInformationStorage = of("Tb", 1.25e11, "terabit")
    public static let gigabits: UnitInformationStorage = of("Gb", 1.25e8, "gigabit")
    public static let megabits: UnitInformationStorage = of("Mb", 1.25e5, "megabit")
    public static let kilobits: UnitInformationStorage = of("kb", 125, "kilobit")
    public static let yobibytes: UnitInformationStorage = of("YiB", 1.2089258196146292e24, nil)
    public static let zebibytes: UnitInformationStorage = of("ZiB", 1.1805916207174113e21, nil)
    public static let exbibytes: UnitInformationStorage = of("EiB", 1152921504606846976, nil)
    public static let pebibytes: UnitInformationStorage = of("PiB", 1125899906842624, nil)
    public static let tebibytes: UnitInformationStorage = of("TiB", 1099511627776, nil)
    public static let gibibytes: UnitInformationStorage = of("GiB", 1073741824, nil)
    public static let mebibytes: UnitInformationStorage = of("MiB", 1048576, nil)
    public static let kibibytes: UnitInformationStorage = of("KiB", 1024, nil)
    public static let yobibits: UnitInformationStorage = of("Yib", 1.5111572745182865e23, nil)
    public static let zebibits: UnitInformationStorage = of("Zib", 1.4757395258967641e20, nil)
    public static let exbibits: UnitInformationStorage = of("Eib", 144115188075855872, nil)
    public static let pebibits: UnitInformationStorage = of("Pib", 140737488355328, nil)
    public static let tebibits: UnitInformationStorage = of("Tib", 137438953472, nil)
    public static let gibibits: UnitInformationStorage = of("Gib", 134217728, nil)
    public static let mebibits: UnitInformationStorage = of("Mib", 131072, nil)
    public static let kibibits: UnitInformationStorage = of("Kib", 128, nil)
}
open class UnitLength: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("m", 1, "meter") }
    public static let megameters: UnitLength = of("Mm", 1e6, nil)
    public static let kilometers: UnitLength = of("km", 1000, "kilometer")
    public static let hectometers: UnitLength = of("hm", 100, nil)
    public static let decameters: UnitLength = of("dam", 10, nil)
    public static let meters: UnitLength = of("m", 1, "meter")
    public static let decimeters: UnitLength = of("dm", 0.1, "decimeter")
    public static let centimeters: UnitLength = of("cm", 0.01, "centimeter")
    public static let millimeters: UnitLength = of("mm", 0.001, "millimeter")
    public static let micrometers: UnitLength = of("µm", 1e-6, "micrometer")
    public static let nanometers: UnitLength = of("nm", 1e-9, "nanometer")
    public static let picometers: UnitLength = of("pm", 1e-12, "picometer")
    public static let inches: UnitLength = of("in", 0.0254, "inch")
    public static let feet: UnitLength = of("ft", 0.3048, "foot")
    public static let yards: UnitLength = of("yd", 0.9144, "yard")
    public static let miles: UnitLength = of("mi", 1609.344, "mile")
    public static let scandinavianMiles: UnitLength = of("smi", 10000, "mile-scandinavian")
    public static let lightyears: UnitLength = of("ly", 9460730472580800, "light-year")
    public static let nauticalMiles: UnitLength = of("NM", 1852, "nautical-mile")
    public static let fathoms: UnitLength = of("ftm", 1.8288, "fathom")
    public static let furlongs: UnitLength = of("fur", 201.168, "furlong")
    public static let astronomicalUnits: UnitLength = of("ua", 149597870700, "astronomical-unit")
    public static let parsecs: UnitLength = of("pc", 30856775814913672, "parsec")
}
open class UnitMass: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("kg", 1, "kilogram") }
    public static let kilograms: UnitMass = of("kg", 1, "kilogram")
    public static let grams: UnitMass = of("g", 0.001, "gram")
    public static let decigrams: UnitMass = of("dg", 0.0001, nil)
    public static let centigrams: UnitMass = of("cg", 0.00001, nil)
    public static let milligrams: UnitMass = of("mg", 1e-6, "milligram")
    public static let micrograms: UnitMass = of("µg", 1e-9, "microgram")
    public static let nanograms: UnitMass = of("ng", 1e-12, nil)
    public static let picograms: UnitMass = of("pg", 1e-15, nil)
    public static let ounces: UnitMass = of("oz", 0.0283495, "ounce")
    public static let pounds: UnitMass = of("lb", 0.453592, "pound")
    public static let stones: UnitMass = of("st", 6.35029, "stone")
    public static let metricTons: UnitMass = of("t", 1000, "tonne")
    public static let shortTons: UnitMass = of("ton", 907.185, "ton")
    public static let carats: UnitMass = of("ct", 0.0002, "carat")
    public static let ouncesTroy: UnitMass = of("oz t", 0.03110348, "ounce-troy")
    public static let slugs: UnitMass = of("slug", 14.5939, nil)
}
open class UnitPower: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("W", 1, "watt") }
    public static let terawatts: UnitPower = of("TW", 1e12, nil)
    public static let gigawatts: UnitPower = of("GW", 1e9, "gigawatt")
    public static let megawatts: UnitPower = of("MW", 1e6, "megawatt")
    public static let kilowatts: UnitPower = of("kW", 1000, "kilowatt")
    public static let watts: UnitPower = of("W", 1, "watt")
    public static let milliwatts: UnitPower = of("mW", 0.001, "milliwatt")
    public static let microwatts: UnitPower = of("µW", 1e-6, nil)
    public static let nanowatts: UnitPower = of("nW", 1e-9, nil)
    public static let picowatts: UnitPower = of("pW", 1e-12, nil)
    public static let femtowatts: UnitPower = of("fW", 1e-15, nil)
    public static let horsepower: UnitPower = of("hp", 745.7, "horsepower")
}
open class UnitPressure: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("N/m²", 1, nil) }
    public static let newtonsPerMetersSquared: UnitPressure = of("N/m²", 1, nil)
    public static let gigapascals: UnitPressure = of("GPa", 1e9, nil)
    public static let megapascals: UnitPressure = of("MPa", 1e6, "megapascal")
    public static let kilopascals: UnitPressure = of("kPa", 1000, "kilopascal")
    public static let hectopascals: UnitPressure = of("hPa", 100, "hectopascal")
    public static let inchesOfMercury: UnitPressure = of("inHg", 3386.39, "inch-ofhg")
    public static let bars: UnitPressure = of("bar", 100000, "bar")
    public static let millibars: UnitPressure = of("mbar", 100, "millibar")
    public static let millimetersOfMercury: UnitPressure = of("mmHg", 133.322, "millimeter-ofhg")
    public static let poundsForcePerSquareInch: UnitPressure = of("psi", 6894.76, "pound-force-per-square-inch")
}
open class UnitSpeed: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("m/s", 1, "meter-per-second") }
    public static let metersPerSecond: UnitSpeed = of("m/s", 1, "meter-per-second")
    public static let kilometersPerHour: UnitSpeed = of("km/h", 0.277778, "kilometer-per-hour")
    public static let milesPerHour: UnitSpeed = of("mph", 0.44704, "mile-per-hour")
    public static let knots: UnitSpeed = of("kn", 0.514444, "knot")
}
open class UnitTemperature: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("K", 1, "kelvin") }
    public static let kelvin: UnitTemperature = of("K", 1, "kelvin")
    public static let celsius: UnitTemperature = of("°C", 1, "celsius", plus: 273.15)
    public static let fahrenheit: UnitTemperature = of("°F", 0.55555555555556, "fahrenheit", plus: 255.37222222222428)
}
open class UnitVolume: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("L", 1, "liter") }
    public static let megaliters: UnitVolume = of("ML", 1e6, "megaliter")
    public static let kiloliters: UnitVolume = of("kL", 1000, nil)
    public static let liters: UnitVolume = of("L", 1, "liter")
    public static let deciliters: UnitVolume = of("dL", 0.1, "deciliter")
    public static let centiliters: UnitVolume = of("cL", 0.01, "centiliter")
    public static let milliliters: UnitVolume = of("mL", 0.001, "milliliter")
    public static let cubicKilometers: UnitVolume = of("km³", 1e12, "cubic-kilometer")
    public static let cubicMeters: UnitVolume = of("m³", 1000, "cubic-meter")
    public static let cubicDecimeters: UnitVolume = of("dm³", 1, nil)
    public static let cubicCentimeters: UnitVolume = of("cm³", 0.001, "cubic-centimeter")
    public static let cubicMillimeters: UnitVolume = of("mm³", 1e-6, nil)
    public static let cubicInches: UnitVolume = of("in³", 0.0163871, "cubic-inch")
    public static let cubicFeet: UnitVolume = of("ft³", 28.3168, "cubic-foot")
    public static let cubicYards: UnitVolume = of("yd³", 764.555, "cubic-yard")
    public static let cubicMiles: UnitVolume = of("mi³", 4.168e12, "cubic-mile")
    public static let acreFeet: UnitVolume = of("af", 1.233e6, "acre-foot")
    public static let bushels: UnitVolume = of("bsh", 35.2391, "bushel")
    public static let teaspoons: UnitVolume = of("tsp", 0.00492892, "teaspoon")
    public static let tablespoons: UnitVolume = of("tbsp", 0.0147868, "tablespoon")
    public static let fluidOunces: UnitVolume = of("fl oz", 0.0295735, "fluid-ounce")
    public static let cups: UnitVolume = of("cup", 0.24, "cup")
    public static let pints: UnitVolume = of("pt", 0.473176, "pint")
    public static let quarts: UnitVolume = of("qt", 0.946353, "quart")
    public static let gallons: UnitVolume = of("gal", 3.78541, "gallon")
    public static let imperialTeaspoons: UnitVolume = of("tsp", 0.00591939, "teaspoon")
    public static let imperialTablespoons: UnitVolume = of("tbsp", 0.0177582, "tablespoon")
    public static let imperialFluidOunces: UnitVolume = of("fl oz", 0.0284131, "fluid-ounce")
    public static let imperialPints: UnitVolume = of("pt", 0.568261, "pint")
    public static let imperialQuarts: UnitVolume = of("qt", 1.13652, "quart")
    public static let imperialGallons: UnitVolume = of("gal", 4.54609, "gallon-imperial")
    public static let metricCups: UnitVolume = of("metric cup", 0.25, "cup-metric")
}
