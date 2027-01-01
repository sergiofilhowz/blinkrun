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
open class UnitLength: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("m", 1) }
    public static var kilometers: UnitLength { of("km", 1000) }; public static var meters: UnitLength { of("m", 1) }; public static var centimeters: UnitLength { of("cm", 0.01) }; public static var millimeters: UnitLength { of("mm", 0.001) }
    public static var inches: UnitLength { of("in", 0.0254) }; public static var feet: UnitLength { of("ft", 0.3048) }; public static var yards: UnitLength { of("yd", 0.9144) }; public static var miles: UnitLength { of("mi", 1609.344) }
}
open class UnitMass: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("kg", 1) }
    public static var kilograms: UnitMass { of("kg", 1) }; public static var grams: UnitMass { of("g", 0.001) }; public static var milligrams: UnitMass { of("mg", 0.000001) }; public static var pounds: UnitMass { of("lb", 0.453592) }; public static var ounces: UnitMass { of("oz", 0.0283495) }
}
open class UnitDuration: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("s", 1) }
    public static var hours: UnitDuration { of("hr", 3600) }; public static var minutes: UnitDuration { of("min", 60) }; public static var seconds: UnitDuration { of("s", 1) }; public static var milliseconds: UnitDuration { of("ms", 0.001) }
}
open class UnitTemperature: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("K", 1) }
    public static var kelvin: UnitTemperature { of("K", 1) }; public static var celsius: UnitTemperature { of("°C", 1, 273.15) }; public static var fahrenheit: UnitTemperature { of("°F", 0.55555555555556, 255.37222222222427) }
}
open class UnitAngle: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("°", 1) }
    public static var degrees: UnitAngle { of("°", 1) }; public static var radians: UnitAngle { of("rad", 180 / .pi) }
}
open class UnitInformationStorage: Dimension, @unchecked Sendable {
    open override class func baseUnit() -> Self { of("bit", 1) }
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
    public static func + (a: Self, b: Self) -> Self {
        guard a.unit.isEqual(b.unit) else { fatalError("Attempt to add measurements with non-equal units") }
        return Self(value: a.value + b.value, unit: a.unit)
    }
    public static func - (a: Self, b: Self) -> Self {
        guard a.unit.isEqual(b.unit) else { fatalError("Attempt to subtract measurements with non-equal units") }
        return Self(value: a.value - b.value, unit: a.unit)
    }
}
extension Measurement where UnitType: Dimension {
    public func converted(to u: UnitType) -> Self { u.isEqual(unit) ? self : Self(value: u.converter.value(fromBaseUnitValue: unit.converter.baseUnitValue(fromValue: value)), unit: u) }
    public mutating func convert(to u: UnitType) { self = converted(to: u) }
    public static func + (a: Self, b: Self) -> Self { a.unit.isEqual(b.unit) ? Self(value: a.value + b.value, unit: a.unit) : { let u = UnitType.baseUnit(); return Self(value: a.converted(to: u).value + b.converted(to: u).value, unit: u) }() }
    public static func - (a: Self, b: Self) -> Self { a + b * -1 }
}

open class NSMeasurement: NSObject, NSCopying, @unchecked Sendable {
    public let unit: Unit, doubleValue: Double
    public init(doubleValue: Double, unit: Unit) { (self.doubleValue, self.unit) = (doubleValue, unit) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    /// Grams are those of kilograms, and nothing of metres.
    private static func base(_ u: Unit) -> Unit? { (u as? Dimension).map { type(of: $0).baseUnit() } }
    open func canBeConverted(to u: Unit) -> Bool { u.isEqual(unit) || NSMeasurement.base(unit).map { a in NSMeasurement.base(u).map { $0.isEqual(a) } ?? false } ?? false }
    private func value(in u: Unit) -> Double {
        if u.isEqual(unit) { return doubleValue }
        guard canBeConverted(to: u), let a = unit as? Dimension, let b = u as? Dimension else { fatalError("Cannot convert measurements of differing unit types! self: \(type(of: unit)) unit: \(type(of: u))") }
        return b.converter.value(fromBaseUnitValue: a.converter.baseUnitValue(fromValue: doubleValue))
    }
    open func converting(to u: Unit) -> Measurement<Unit> { Measurement(value: value(in: u), unit: u) }
    private func with(_ m: Measurement<Unit>, _ sign: Double) -> Measurement<Unit> {
        if m.unit.isEqual(unit) { return Measurement(value: doubleValue + sign * m.value, unit: unit) }
        guard let u = NSMeasurement.base(unit) else { fatalError("Cannot convert measurements of differing unit types! self: \(type(of: unit)) unit: \(type(of: m.unit))") }
        return Measurement(value: value(in: u) + sign * NSMeasurement(doubleValue: m.value, unit: m.unit).value(in: u), unit: u)
    }
    open func adding(_ m: Measurement<Unit>) -> Measurement<Unit> { with(m, 1) }
    open func subtracting(_ m: Measurement<Unit>) -> Measurement<Unit> { with(m, -1) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSMeasurement).map { $0.doubleValue == doubleValue && $0.unit.isEqual(unit) } ?? false }
    open override var hash: Int { doubleValue.hashValue }
}
extension Measurement: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSMeasurement { NSMeasurement(doubleValue: value, unit: unit) }
    public static func from(_ o: NSMeasurement) -> Measurement? { (o.unit as? UnitType).map { Measurement(value: o.doubleValue, unit: $0) } }
}
