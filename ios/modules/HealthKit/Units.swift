import Foundation

public let HKErrorDomain = "com.apple.healthkit"
public struct HKError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("HKErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = HKError; case unknownError, errorHealthDataUnavailable, errorHealthDataRestricted, errorInvalidArgument, errorAuthorizationDenied, errorAuthorizationNotDetermined, errorDatabaseInaccessible, errorUserCanceled, errorAnotherWorkoutSessionStarted, errorUserExitedWorkoutSession, errorRequiredAuthorizationDenied, errorNoData, errorWorkoutActivityNotAllowed, errorDataSizeExceeded, errorBackgroundWorkoutSessionNotAllowed, errorNotPermissibleForGuestUserMode }
    public static var errorDomain: String { HKErrorDomain }
    public static let unknownError = Code.unknownError, errorHealthDataUnavailable = Code.errorHealthDataUnavailable, errorInvalidArgument = Code.errorInvalidArgument, errorAuthorizationDenied = Code.errorAuthorizationDenied, errorAuthorizationNotDetermined = Code.errorAuthorizationNotDetermined, errorUserCanceled = Code.errorUserCanceled, errorNoData = Code.errorNoData, errorDatabaseInaccessible = Code.errorDatabaseInaccessible
    static func said(_ c: Code, _ words: String) -> HKError { HKError(c, userInfo: [NSLocalizedDescriptionKey: words]) }
}
@_foreign("HKMetricPrefix") public enum HKMetricPrefix: Int, Sendable { case none, pico, nano, micro, milli, centi, deci, deca, hecto, kilo, mega, giga, tera, femto }

/// What something is measured in: parts with powers, such as `mL/kg*min`.
open class HKUnit: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// Of one part: how many of the first of its kind, which kind in which power, and from where it's counted
    struct Part { let size: Double, kind: [String: Int]; var zero = 0.0, takesPrefix = false }
    private static let parts: [String: Part] = {
        func p(_ k: Double, _ kind: [String: Int], _ zero: Double = 0, prefix: Bool = false) -> Part { Part(size: k, kind: kind, zero: zero, takesPrefix: prefix) }
        let (mass, length, volume, time, energy, pressure, heat) = (["g": 1], ["m": 1], ["L": 1], ["s": 1], ["J": 1], ["Pa": 1], ["K": 1])
        return [
            "g": p(1, mass, prefix: true), "oz": p(28.349523125, mass), "lb": p(453.59237, mass), "st": p(6350.29318, mass), "m": p(1, length, prefix: true), "in": p(0.0254, length), "ft": p(0.3048, length), "yd": p(0.9144, length), "mi": p(1609.344, length),
            "L": p(1, volume, prefix: true), "l": p(1, volume, prefix: true), "fl_oz_us": p(0.0295735295625, volume), "fl_oz_imp": p(0.0284130625, volume), "pt_us": p(0.473176473, volume), "pt_imp": p(0.56826125, volume), "cup_us": p(0.2365882365, volume), "cup_imp": p(0.284130625, volume),
            "s": p(1, time, prefix: true), "min": p(60, time), "hr": p(3600, time), "d": p(86400, time), "J": p(1, energy, prefix: true), "cal": p(4.184, energy), "kcal": p(4184, energy), "Cal": p(4184, energy),
            "Pa": p(1, pressure, prefix: true), "mmHg": p(133.322387415, pressure), "cmAq": p(98.0665, pressure), "atm": p(101325, pressure), "inHg": p(3386.389, pressure), "K": p(1, heat, prefix: true), "degC": p(1, heat, 273.15), "degF": p(5 / 9, heat, 459.67 * 5 / 9),
            "S": p(1, ["S": 1], prefix: true), "Hz": p(1, ["s": -1], prefix: true), "W": p(1, ["J": 1, "s": -1], prefix: true), "V": p(1, ["V": 1], prefix: true), "lx": p(1, ["lx": 1], prefix: true), "count": p(1, [:]), "%": p(1, [:]), "IU": p(1, ["IU": 1]),
            "rad": p(1, ["rad": 1], prefix: true), "deg": p(.pi / 180, ["rad": 1]), "D": p(1, ["D": 1]), "pD": p(1, ["pD": 1]), "dBASPL": p(1, ["dBASPL": 1]), "dBHL": p(1, ["dBHL": 1]), "appleEffortScore": p(1, ["appleEffortScore": 1]),
        ]
    }()
    private static let prefixes: [String: (Double, HKMetricPrefix)] = ["mc": (1e-6, .micro), "da": (10, .deca), "p": (1e-12, .pico), "n": (1e-9, .nano), "m": (1e-3, .milli), "c": (1e-2, .centi), "d": (1e-1, .deci), "h": (1e2, .hecto), "k": (1e3, .kilo), "M": (1e6, .mega), "G": (1e9, .giga), "T": (1e12, .tera), "f": (1e-15, .femto)]
    /// The parts by name, and what they come to together
    private let powers: [(name: String, power: Int)], size: Double, zero: Double, kind: [String: Int]
    private init(_ p: [(String, Int)]) {
        powers = p.filter { $0.1 != 0 }
        var (size, kind) = (1.0, [String: Int]())
        for (n, k) in powers { let u = Self.part(n); size *= pow(u.size, Double(k)); for (d, e) in u.kind { kind[d, default: 0] += e * k } }
        (self.size, self.kind) = (size, kind.filter { $0.value != 0 })
        zero = powers.count == 1 && powers[0].power == 1 ? Self.part(powers[0].name).zero : 0
    }
    private static func part(_ n: String) -> Part {
        if let u = parts[n] { return u }
        if n.hasPrefix("mol<"), let grams = Double(n.dropFirst(4).dropLast()) { return Part(size: grams, kind: ["g": 1]) }
        for long in [2, 1] {
            guard let (k, _) = prefixes[String(n.prefix(long))] else { continue }
            let rest = String(n.dropFirst(long)), u = rest.hasPrefix("mol<") ? part(rest) : parts[rest]
            if let u, u.takesPrefix || rest.hasPrefix("mol<") { return Part(size: u.size * k, kind: u.kind) }
        }
        preconditionFailure("*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Unable to parse factorization string \(n)'")
    }
    /// All after the first `/` is below the line.
    public convenience init(from s: String) {
        var p: [(String, Int)] = [], name = "", sign = 1, inMass = false
        func end() { if !name.isEmpty, name != "1" { let w = name.split(separator: "^"); p.append((String(w[0]), sign * (w.count > 1 ? Int(w[1]) ?? 1 : 1))) }; name = "" }
        for c in s {
            if c == "<" || c == ">" { inMass = c == "<" }
            if inMass || !"*·./()".contains(c) { name.append(c) } else { end(); if c == "/" { sign = -1 } }
        }
        end()
        self.init(p)
    }
    public required convenience init?(coder c: NSCoder) { guard let s = c.decodeObject(of: NSString.self, forKey: "HKUnit") as String? else { return nil }; self.init(from: s) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(unitString as NSString, forKey: "HKUnit") }
    public func copy(with: NSZone? = nil) -> Any { self }
    open var unitString: String {
        func side(_ p: [(name: String, power: Int)]) -> String { p.map { $0.name + (abs($0.power) == 1 ? "" : "^\(abs($0.power))") }.joined(separator: "*") }
        let (over, under) = (powers.filter { $0.power > 0 }, powers.filter { $0.power < 0 })
        return powers.isEmpty ? "()" : (over.isEmpty ? "1" : side(over)) + (under.isEmpty ? "" : "/" + side(under))
    }
    open override var description: String { unitString }
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? HKUnit else { return false }; return Dictionary(uniqueKeysWithValues: o.powers.map { ($0.name, $0.power) }) == Dictionary(uniqueKeysWithValues: powers.map { ($0.name, $0.power) }) }
    open override var hash: Int { powers.reduce(0) { $0 ^ $1.name.hashValue } }
    open func isNull() -> Bool { powers.isEmpty }
    func isLike(_ u: HKUnit) -> Bool { u.kind == kind }
    func base(_ v: Double) -> Double { v * size + zero }
    func own(_ v: Double) -> Double { (v - zero) / size }
    open func unitMultiplied(by u: HKUnit) -> HKUnit { combined(u, 1) }
    open func unitDivided(by u: HKUnit) -> HKUnit { combined(u, -1) }
    open func unitRaised(toPower k: Int) -> HKUnit { HKUnit(powers.map { ($0.name, $0.power * k) }) }
    open func reciprocal() -> HKUnit { unitRaised(toPower: -1) }
    private func combined(_ u: HKUnit, _ sign: Int) -> HKUnit {
        var p = powers.map { ($0.name, $0.power) }
        for (n, k) in u.powers { if let i = p.firstIndex(where: { $0.0 == n }) { p[i].1 += sign * k } else { p.append((n, sign * k)) } }
        return HKUnit(p)
    }
    private static func with(_ p: HKMetricPrefix, _ n: String) -> Self { Self(from: (prefixes.first { $0.value.1 == p }?.key ?? "") + n) }
    open class func gram() -> Self { Self(from: "g") }; open class func gramUnit(with p: HKMetricPrefix) -> Self { with(p, "g") }; open class func ounce() -> Self { Self(from: "oz") }; open class func pound() -> Self { Self(from: "lb") }; open class func stone() -> Self { Self(from: "st") }
    open class func moleUnit(withMolarMass g: Double) -> Self { Self(from: "mol<\(g)>") }; open class func moleUnit(with p: HKMetricPrefix, molarMass g: Double) -> Self { with(p, "mol<\(g)>") }
    open class func meter() -> Self { Self(from: "m") }; open class func meterUnit(with p: HKMetricPrefix) -> Self { with(p, "m") }; open class func inch() -> Self { Self(from: "in") }; open class func foot() -> Self { Self(from: "ft") }; open class func yard() -> Self { Self(from: "yd") }; open class func mile() -> Self { Self(from: "mi") }
    open class func liter() -> Self { Self(from: "L") }; open class func literUnit(with p: HKMetricPrefix) -> Self { with(p, "L") }; open class func fluidOunceUS() -> Self { Self(from: "fl_oz_us") }; open class func fluidOunceImperial() -> Self { Self(from: "fl_oz_imp") }; open class func pintUS() -> Self { Self(from: "pt_us") }; open class func pintImperial() -> Self { Self(from: "pt_imp") }; open class func cupUS() -> Self { Self(from: "cup_us") }; open class func cupImperial() -> Self { Self(from: "cup_imp") }
    open class func second() -> Self { Self(from: "s") }; open class func secondUnit(with p: HKMetricPrefix) -> Self { with(p, "s") }; open class func minute() -> Self { Self(from: "min") }; open class func hour() -> Self { Self(from: "hr") }; open class func day() -> Self { Self(from: "d") }
    open class func joule() -> Self { Self(from: "J") }; open class func jouleUnit(with p: HKMetricPrefix) -> Self { with(p, "J") }; open class func kilocalorie() -> Self { Self(from: "kcal") }; open class func smallCalorie() -> Self { Self(from: "cal") }; open class func largeCalorie() -> Self { Self(from: "Cal") }; open class func calorie() -> Self { Self(from: "cal") }
    open class func pascal() -> Self { Self(from: "Pa") }; open class func pascalUnit(with p: HKMetricPrefix) -> Self { with(p, "Pa") }; open class func millimeterOfMercury() -> Self { Self(from: "mmHg") }; open class func centimeterOfWater() -> Self { Self(from: "cmAq") }; open class func atmosphere() -> Self { Self(from: "atm") }; open class func inchesOfMercury() -> Self { Self(from: "inHg") }
    open class func degreeCelsius() -> Self { Self(from: "degC") }; open class func degreeFahrenheit() -> Self { Self(from: "degF") }; open class func kelvin() -> Self { Self(from: "K") }; open class func siemen() -> Self { Self(from: "S") }; open class func siemenUnit(with p: HKMetricPrefix) -> Self { with(p, "S") }; open class func hertz() -> Self { Self(from: "Hz") }; open class func hertzUnit(with p: HKMetricPrefix) -> Self { with(p, "Hz") }
    open class func count() -> Self { Self(from: "count") }; open class func percent() -> Self { Self(from: "%") }; open class func internationalUnit() -> Self { Self(from: "IU") }; open class func watt() -> Self { Self(from: "W") }; open class func wattUnit(with p: HKMetricPrefix) -> Self { with(p, "W") }; open class func volt() -> Self { Self(from: "V") }; open class func voltUnit(with p: HKMetricPrefix) -> Self { with(p, "V") }
    open class func lux() -> Self { Self(from: "lx") }; open class func luxUnit(with p: HKMetricPrefix) -> Self { with(p, "lx") }; open class func radianAngle() -> Self { Self(from: "rad") }; open class func degreeAngle() -> Self { Self(from: "deg") }; open class func diopter() -> Self { Self(from: "D") }; open class func prismDiopter() -> Self { Self(from: "pD") }; open class func decibelAWeightedSoundPressureLevel() -> Self { Self(from: "dBASPL") }; open class func decibelHearingLevel() -> Self { Self(from: "dBHL") }; open class func appleEffortScore() -> Self { Self(from: "appleEffortScore") }
    public convenience init(from u: MassFormatter.Unit) { self.init(from: [.gram: "g", .kilogram: "kg", .ounce: "oz", .pound: "lb", .stone: "st"][u]!) }
    public convenience init(from u: LengthFormatter.Unit) { self.init(from: [.millimeter: "mm", .centimeter: "cm", .meter: "m", .kilometer: "km", .inch: "in", .foot: "ft", .yard: "yd", .mile: "mi"][u]!) }
    public convenience init(from u: EnergyFormatter.Unit) { self.init(from: [.joule: "J", .kilojoule: "kJ", .calorie: "cal", .kilocalorie: "kcal"][u]!) }
}
public let HKUnitMolarMassBloodGlucose = 180.1558800000541

open class HKQuantity: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    private let unit: HKUnit, value: Double
    public init(unit: HKUnit, doubleValue: Double) { (self.unit, value) = (unit, doubleValue) }
    public required init?(coder c: NSCoder) { guard let u = c.decodeObject(of: HKUnit.self, forKey: "UnitKey") else { return nil }; (unit, value) = (u, c.decodeDouble(forKey: "ValueKey")) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(unit, forKey: "UnitKey"); c.encode(value, forKey: "ValueKey") }
    public func copy(with: NSZone? = nil) -> Any { self }
    open func `is`(compatibleWith u: HKUnit) -> Bool { unit.isLike(u) }
    open func doubleValue(for u: HKUnit) -> Double {
        if u.isEqual(unit) { return value }
        precondition(unit.isLike(u), "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Attempt to convert incompatible units: \(unit), \(u)'")
        return u.own(unit.base(value))
    }
    open func compare(_ o: HKQuantity) -> ComparisonResult { let (a, b) = (value, o.doubleValue(for: unit)); return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame }
    open override func isEqual(_ o: Any?) -> Bool { (o as? HKQuantity).map { $0.unit.isLike(unit) && $0.doubleValue(for: unit) == value } ?? false }
    open override var hash: Int { unit.base(value).hashValue }
    open override var description: String { (value == value.rounded() && abs(value) < 1e15 ? String(Int(value)) : "\(value)") + " " + unit.unitString }
}
