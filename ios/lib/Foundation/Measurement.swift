open class UnitConverter: NSObject, @unchecked Sendable { open func baseUnitValue(fromValue v: Double) -> Double { v }; open func value(fromBaseUnitValue v: Double) -> Double { v } }
open class UnitConverterLinear: UnitConverter, @unchecked Sendable {
    public let coefficient: Double, constant: Double
    public init(coefficient: Double, constant: Double = 0) { (self.coefficient, self.constant) = (coefficient, constant) }
    open override func baseUnitValue(fromValue v: Double) -> Double { v * coefficient + constant }
    open override func value(fromBaseUnitValue v: Double) -> Double { (v - constant) / coefficient }
}
open class Unit: NSObject, NSCopying, @unchecked Sendable {
    public let symbol: String
    public required init(symbol: String) { self.symbol = symbol }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? Unit).map { type(of: $0) == type(of: self) && $0.symbol == symbol } ?? false }
    open override var hash: Int { symbol.hashValue }
}
open class Dimension: Unit, @unchecked Sendable {
    public let converter: UnitConverter
    public required init(symbol: String, converter: UnitConverter) { self.converter = converter; super.init(symbol: symbol) }
    public required init(symbol: String) { converter = UnitConverterLinear(coefficient: 1); super.init(symbol: symbol) }
    open class func baseUnit() -> Self { unready("the base unit of \(self)") }
    static func of(_ s: String, _ k: Double, _ c: Double = 0) -> Self { Self(symbol: s, converter: UnitConverterLinear(coefficient: k, constant: c)) }
}
public final class UnitLength: Dimension, @unchecked Sendable {
    public override class func baseUnit() -> UnitLength { meters }
    public static var kilometers: UnitLength { of("km", 1000) }; public static var meters: UnitLength { of("m", 1) }; public static var centimeters: UnitLength { of("cm", 0.01) }; public static var millimeters: UnitLength { of("mm", 0.001) }
    public static var inches: UnitLength { of("in", 0.0254) }; public static var feet: UnitLength { of("ft", 0.3048) }; public static var yards: UnitLength { of("yd", 0.9144) }; public static var miles: UnitLength { of("mi", 1609.344) }
}
public final class UnitMass: Dimension, @unchecked Sendable {
    public override class func baseUnit() -> UnitMass { kilograms }
    public static var kilograms: UnitMass { of("kg", 1) }; public static var grams: UnitMass { of("g", 0.001) }; public static var milligrams: UnitMass { of("mg", 0.000001) }; public static var pounds: UnitMass { of("lb", 0.453592) }; public static var ounces: UnitMass { of("oz", 0.0283495) }
}
public final class UnitDuration: Dimension, @unchecked Sendable {
    public override class func baseUnit() -> UnitDuration { seconds }
    public static var hours: UnitDuration { of("hr", 3600) }; public static var minutes: UnitDuration { of("min", 60) }; public static var seconds: UnitDuration { of("s", 1) }; public static var milliseconds: UnitDuration { of("ms", 0.001) }
}
public final class UnitTemperature: Dimension, @unchecked Sendable {
    public override class func baseUnit() -> UnitTemperature { kelvin }
    public static var kelvin: UnitTemperature { of("K", 1) }; public static var celsius: UnitTemperature { of("°C", 1, 273.15) }; public static var fahrenheit: UnitTemperature { of("°F", 0.55555555555556, 255.37222222222427) }
}
public final class UnitAngle: Dimension, @unchecked Sendable {
    public override class func baseUnit() -> UnitAngle { degrees }
    public static var degrees: UnitAngle { of("°", 1) }; public static var radians: UnitAngle { of("rad", 180 / .pi) }
}
public final class UnitInformationStorage: Dimension, @unchecked Sendable {
    public override class func baseUnit() -> UnitInformationStorage { bits }
    public static var bits: UnitInformationStorage { of("bit", 1) }; public static var bytes: UnitInformationStorage { of("B", 8) }; public static var kilobytes: UnitInformationStorage { of("kB", 8000) }; public static var megabytes: UnitInformationStorage { of("MB", 8e6) }; public static var gigabytes: UnitInformationStorage { of("GB", 8e9) }
}
public struct Measurement<UnitType: Unit>: Comparable, Hashable, @unchecked Sendable, CustomStringConvertible {
    public let unit: UnitType
    public var value: Double
    public init(value: Double, unit: UnitType) { (self.value, self.unit) = (value, unit) }
    public var description: String { "\(value) \(unit.symbol)" }
    private var base: Double { (unit as? Dimension)?.converter.baseUnitValue(fromValue: value) ?? value }
    public static func == (a: Self, b: Self) -> Bool { a.unit.isEqual(b.unit) ? a.value == b.value : a.unit is Dimension && a.base == b.base }
    public static func < (a: Self, b: Self) -> Bool { a.unit.isEqual(b.unit) ? a.value < b.value : a.base < b.base }
    public func hash(into h: inout Hasher) { h.combine(base) }
    public static func * (a: Self, k: Double) -> Self { Self(value: a.value * k, unit: a.unit) }
    public static func * (k: Double, a: Self) -> Self { a * k }
    public static func / (a: Self, k: Double) -> Self { Self(value: a.value / k, unit: a.unit) }
}
extension Measurement where UnitType: Dimension {
    public func converted(to u: UnitType) -> Self { u.isEqual(unit) ? self : Self(value: u.converter.value(fromBaseUnitValue: unit.converter.baseUnitValue(fromValue: value)), unit: u) }
    public mutating func convert(to u: UnitType) { self = converted(to: u) }
    public static func + (a: Self, b: Self) -> Self { a.unit.isEqual(b.unit) ? Self(value: a.value + b.value, unit: a.unit) : { let u = UnitType.baseUnit(); return Self(value: a.converted(to: u).value + b.converted(to: u).value, unit: u) }() }
    public static func - (a: Self, b: Self) -> Self { a + b * -1 }
}
