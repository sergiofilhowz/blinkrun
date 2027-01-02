open class UnitConverter: NSObject, @unchecked Sendable { open func baseUnitValue(fromValue v: Double) -> Double { v }; open func value(fromBaseUnitValue v: Double) -> Double { v } }
open class UnitConverterLinear: UnitConverter, NSSecureCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("a converter of units from an archive") }
    open func encode(with c: NSCoder) { unready("a converter of units in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    public let coefficient: Double, constant: Double
    public init(coefficient: Double, constant: Double = 0) { (self.coefficient, self.constant) = (coefficient, constant) }
    open override func baseUnitValue(fromValue v: Double) -> Double { v * coefficient + constant }
    open override func value(fromBaseUnitValue v: Double) -> Double { (v - constant) / coefficient }
    open override func isEqual(_ o: Any?) -> Bool { (o as? UnitConverterLinear).map { $0.coefficient == coefficient && $0.constant == constant } ?? false }
    open override var hash: Int { coefficient.hashValue ^ constant.hashValue }
}
/// Miles for a gallon are fewer the more litres it takes.
final class UnitConverterReciprocal: UnitConverter, @unchecked Sendable {
    private let of: Double
    init(_ k: Double) { of = k }
    override func baseUnitValue(fromValue v: Double) -> Double { of / v }
    override func value(fromBaseUnitValue v: Double) -> Double { of / v }
    override func isEqual(_ o: Any?) -> Bool { (o as? UnitConverterReciprocal)?.of == of }
    override var hash: Int { of.hashValue }
}
open class Unit: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("a unit from an archive") }
    open func encode(with c: NSCoder) { unready("a unit in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    public let symbol: String
    public init(symbol: String) { self.symbol = symbol }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? Unit).map { type(of: $0) == type(of: self) && $0.symbol == symbol } ?? false }
    open override var hash: Int { symbol.hashValue }
}
open class Dimension: Unit, @unchecked Sendable {
    public let converter: UnitConverter
    /// What the lines of a language call it.
    private(set) var name: String?
    /// Said of those that Foundation has, whether a language has a word for them or not.
    private(set) var known = false
    public required init?(coder c: NSCoder) { unready("a unit from an archive") }
    public init(symbol: String, converter: UnitConverter) { self.converter = converter; super.init(symbol: symbol) }
    public override init(symbol: String) { converter = UnitConverter(); super.init(symbol: symbol) }
    open class func baseUnit() -> Self { fatalError("*** You must override baseUnit in your class \(self) to define its base unit.") }
    static func of(_ s: String, _ k: Double, _ name: String?, plus c: Double = 0) -> Self { let u = Self(symbol: s, converter: UnitConverterLinear(coefficient: k, constant: c)); u.name = name; u.known = true; return u }
    static func turned(_ s: String, _ k: Double, _ name: String?) -> Self { let u = Self(symbol: s, converter: UnitConverterReciprocal(k)); u.name = name; u.known = true; return u }
    open override func isEqual(_ o: Any?) -> Bool { (o as? Dimension).map { $0 === self || type(of: $0) == type(of: self) && $0.symbol == symbol && $0.converter.isEqual(converter) } ?? false }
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
    public static func / (k: Double, a: Self) -> Self { Self(value: k / a.value, unit: a.unit) }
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
extension Measurement: Codable {
    private enum CodingKeys: Int, CodingKey { case value, unit }
    private enum UnitCodingKeys: Int, CodingKey { case symbol, converter }
    private enum LinearConverterCodingKeys: Int, CodingKey { case coefficient, constant }
    public init(from d: any Decoder) throws {
        let all = try d.container(keyedBy: CodingKeys.self), value = try all.decode(Double.self, forKey: .value), unit = try all.nestedContainer(keyedBy: UnitCodingKeys.self, forKey: .unit), symbol = try unit.decode(String.self, forKey: .symbol)
        if let t = UnitType.self as? Dimension.Type {
            let c = try unit.nestedContainer(keyedBy: LinearConverterCodingKeys.self, forKey: .converter)
            let u = t.init(symbol: symbol, converter: UnitConverterLinear(coefficient: try c.decode(Double.self, forKey: .coefficient), constant: try c.decode(Double.self, forKey: .constant)))
            self.init(value: value, unit: u as! UnitType)
        } else { self.init(value: value, unit: UnitType(symbol: symbol)) }
    }
    public func encode(to e: any Encoder) throws {
        var all = e.container(keyedBy: CodingKeys.self)
        try all.encode(value, forKey: .value)
        var one = all.nestedContainer(keyedBy: UnitCodingKeys.self, forKey: .unit)
        try one.encode(unit.symbol, forKey: .symbol)
        guard let u = unit as? Dimension else { return }
        guard let how = u.converter as? UnitConverterLinear else { preconditionFailure("Cannot encode a Measurement whose UnitType's converter is not linear.") }
        var c = one.nestedContainer(keyedBy: LinearConverterCodingKeys.self, forKey: .converter)
        try c.encode(how.coefficient, forKey: .coefficient)
        try c.encode(how.constant, forKey: .constant)
    }
}
extension Measurement: CustomDebugStringConvertible { public var debugDescription: String { "\(value) \(unit.symbol)" } }
/// A measure as an object, of whichever unit.
open class NSMeasurement: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let unit: Unit, doubleValue: Double
    public init(doubleValue v: Double, unit u: Unit) { (doubleValue, unit) = (v, u) }
    public required init?(coder c: NSCoder) { guard let u = c.decodeObject(forKey: "NS.unit") as? Unit else { return nil }; (doubleValue, unit) = (c.decodeDouble(forKey: "NS.value"), u) }
    open func encode(with c: NSCoder) { c.encode(doubleValue, forKey: "NS.value"); c.encode(unit, forKey: "NS.unit") }
    open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    /// Grams are those of kilograms, and nothing of metres.
    open func canBeConverted(to u: Unit) -> Bool { if u.isEqual(unit) { return true }; guard let a = unit as? Dimension, let b = u as? Dimension else { return false }; return type(of: a).baseUnit().isEqual(type(of: b).baseUnit()) }
    open func converting(to u: Unit) -> Measurement<Unit> {
        if u.isEqual(unit) { return Measurement(value: doubleValue, unit: unit) }
        guard canBeConverted(to: u), let from = unit as? Dimension, let to = u as? Dimension else { fatalError("Cannot convert measurements of differing unit types! self: \(type(of: unit)) unit: \(type(of: u))") }
        return Measurement(value: to.converter.value(fromBaseUnitValue: from.converter.baseUnitValue(fromValue: doubleValue)), unit: u)
    }
    private func with(_ m: Measurement<Unit>, _ sign: Double) -> Measurement<Unit> {
        if m.unit.isEqual(unit) { return Measurement(value: doubleValue + sign * m.value, unit: unit) }
        guard canBeConverted(to: m.unit), let a = unit as? Dimension, let b = m.unit as? Dimension else { fatalError("Cannot convert measurements of differing unit types! self: \(type(of: unit)) unit: \(type(of: m.unit))") }
        return Measurement(value: a.converter.baseUnitValue(fromValue: doubleValue) + sign * b.converter.baseUnitValue(fromValue: m.value), unit: type(of: a).baseUnit())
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
