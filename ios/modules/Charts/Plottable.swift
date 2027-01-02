@_exported import SwiftUI

// What can be drawn: numbers, moments and names, and each type of an app's own that comes down to one of these.

/// A value as a scale has it.
enum Datum: Hashable {
    case number(Double), moment(Date), name(String)
    /// Where it is on an axis that has lengths.
    var along: Double? { switch self { case .number(let n): n; case .moment(let d): d.timeIntervalSinceReferenceDate; case .name: nil } }
}

public protocol Plottable {
    associatedtype PrimitivePlottable: PrimitivePlottableProtocol
    var primitivePlottable: PrimitivePlottable { get }
    init?(primitivePlottable: PrimitivePlottable)
}
public protocol PrimitivePlottableProtocol: Plottable {
    /// As a scale has it, and back.
    var _plotted: _Plotted { get }
    init?(_plotted: _Plotted)
    /// A scale for it has names and no lengths.
    static var _isName: Bool { get }
    static var _isWhole: Bool { get }
}
public struct _Plotted { var own: Datum }
extension PrimitivePlottableProtocol where PrimitivePlottable == Self {
    public var primitivePlottable: Self { self }
    public init?(primitivePlottable: Self) { self = primitivePlottable }
    public static var _isName: Bool { false }
    public static var _isWhole: Bool { false }
}
extension Plottable where Self: RawRepresentable, RawValue: PrimitivePlottableProtocol {
    public var primitivePlottable: RawValue { rawValue }
    public init?(primitivePlottable p: RawValue) { self.init(rawValue: p) }
}
extension Plottable {
    var datum: Datum { primitivePlottable._plotted.own }
    init?(_ d: Datum) { guard let p = PrimitivePlottable(_plotted: _Plotted(own: d)) else { return nil }; self.init(primitivePlottable: p) }
}

extension String: PrimitivePlottableProtocol {
    public typealias PrimitivePlottable = String
    public var _plotted: _Plotted { _Plotted(own: .name(self)) }
    public init?(_plotted p: _Plotted) { guard case .name(let s) = p.own else { return nil }; self = s }
    public static var _isName: Bool { true }
}
extension Date: PrimitivePlottableProtocol {
    public typealias PrimitivePlottable = Date
    public var _plotted: _Plotted { _Plotted(own: .moment(self)) }
    public init?(_plotted p: _Plotted) { guard case .moment(let d) = p.own else { return nil }; self = d }
}
/// Numbers of each kind.
public protocol _PlottedFloat: PrimitivePlottableProtocol, BinaryFloatingPoint where PrimitivePlottable == Self {}
extension _PlottedFloat {
    public var _plotted: _Plotted { _Plotted(own: .number(Double(self))) }
    public init?(_plotted p: _Plotted) { guard case .number(let n) = p.own else { return nil }; self.init(n) }
}
public protocol _PlottedWhole: PrimitivePlottableProtocol, BinaryInteger where PrimitivePlottable == Self {}
extension _PlottedWhole {
    public var _plotted: _Plotted { _Plotted(own: .number(Double(self))) }
    public init?(_plotted p: _Plotted) { guard case .number(let n) = p.own, n.isFinite else { return nil }; self.init(clamping: Int(n.rounded())) }
    public static var _isWhole: Bool { true }
}
extension Double: _PlottedFloat { public typealias PrimitivePlottable = Double }
extension Float: _PlottedFloat { public typealias PrimitivePlottable = Float }
extension CGFloat: _PlottedFloat { public typealias PrimitivePlottable = CGFloat }
extension Int: _PlottedWhole { public typealias PrimitivePlottable = Int }
extension Int8: _PlottedWhole { public typealias PrimitivePlottable = Int8 }
extension Int16: _PlottedWhole { public typealias PrimitivePlottable = Int16 }
extension Int32: _PlottedWhole { public typealias PrimitivePlottable = Int32 }
extension Int64: _PlottedWhole { public typealias PrimitivePlottable = Int64 }
extension UInt: _PlottedWhole { public typealias PrimitivePlottable = UInt }
extension UInt8: _PlottedWhole { public typealias PrimitivePlottable = UInt8 }
extension UInt16: _PlottedWhole { public typealias PrimitivePlottable = UInt16 }
extension UInt32: _PlottedWhole { public typealias PrimitivePlottable = UInt32 }
extension UInt64: _PlottedWhole { public typealias PrimitivePlottable = UInt64 }
extension Decimal: PrimitivePlottableProtocol {
    public typealias PrimitivePlottable = Decimal
    public var _plotted: _Plotted { _Plotted(own: .number(NSDecimalNumber(decimal: self).doubleValue)) }
    public init?(_plotted p: _Plotted) { guard case .number(let n) = p.own else { return nil }; self.init(n) }
}

// MARK: With a name

/// What a mark was given for one of its sides: the name that it is heard by, and the value, or where it begins and ends.
struct Told {
    var label: Text, from: Datum, to: Datum?
    var isWhole = false, isName = false
    /// A moment stands for the whole of its day, month….
    var unit: Unit?
    struct Unit { let part: Calendar.Component, calendar: Calendar }
    /// Where it begins and ends on an axis that has lengths, if it's more than a point of it.
    var span: (Double, Double)? {
        if let to, let a = from.along, let b = to.along { return (a, b) }
        guard let unit, case .moment(let d) = from, let whole = unit.calendar.dateInterval(of: unit.part, for: d) else { return nil }
        return (whole.start.timeIntervalSinceReferenceDate, whole.end.timeIntervalSinceReferenceDate)
    }
    var middle: Double? { span.map { ($0.0 + $0.1) / 2 } ?? from.along }
}

public struct PlottableValue<Value: Plottable> {
    let own: Told
    init(_ label: Text, _ v: Value, _ unit: Told.Unit? = nil) {
        let p = v.primitivePlottable
        var to: Datum?
        var from = p._plotted.own
        if let bin = v as? any Binned { (from, to) = bin.ends }
        own = Told(label: label, from: from, to: to, isWhole: type(of: p)._isWhole, isName: type(of: p)._isName, unit: unit)
    }
    public static func value(_ label: Text, _ v: Value) -> Self { Self(label, v) }
    public static func value(_ label: LocalizedStringKey, _ v: Value) -> Self { Self(Text(label), v) }
    @_disfavoredOverload public static func value(_ label: LocalizedStringResource, _ v: Value) -> Self { Self(Text(label), v) }
    @_disfavoredOverload public static func value<S: StringProtocol>(_ label: S, _ v: Value) -> Self { Self(Text(label), v) }
}
extension PlottableValue where Value == Date {
    public static func value(_ label: Text, _ d: Date, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { Self(label, d, Told.Unit(part: unit, calendar: calendar)) }
    public static func value(_ label: LocalizedStringKey, _ d: Date, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { value(Text(label), d, unit: unit, calendar: calendar) }
    @_disfavoredOverload public static func value(_ label: LocalizedStringResource, _ d: Date, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { value(Text(label), d, unit: unit, calendar: calendar) }
    @_disfavoredOverload public static func value<S: StringProtocol>(_ label: S, _ d: Date, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { value(Text(label), d, unit: unit, calendar: calendar) }
}
/// The value of each of many, for the plots that take them all at once.
public struct PlottableProjection<DataElement, Value: Plottable> {
    let of: (DataElement) -> Told
    init(_ label: Text, _ path: KeyPath<DataElement, Value>, _ unit: Told.Unit? = nil) { of = { PlottableValue(label, $0[keyPath: path], unit).own } }
    public static func value(_ label: Text, _ p: KeyPath<DataElement, Value>) -> Self { Self(label, p) }
    public static func value(_ label: LocalizedStringKey, _ p: KeyPath<DataElement, Value>) -> Self { Self(Text(label), p) }
    @_disfavoredOverload public static func value(_ label: LocalizedStringResource, _ p: KeyPath<DataElement, Value>) -> Self { Self(Text(label), p) }
    @_disfavoredOverload public static func value<S: StringProtocol>(_ label: S, _ p: KeyPath<DataElement, Value>) -> Self { Self(Text(label), p) }
}
/// From one value to another: as wide as a bin is.
extension PlottableProjection where Value: Comparable {
    private init(_ label: Text, _ ends: @escaping (DataElement) -> (Value, Value)) { of = { let (a, b) = ends($0); var t = PlottableValue(label, a).own; t.to = PlottableValue(label, b).own.from; return t } }
    public static func value(_ label: Text, _ start: KeyPath<DataElement, Value>, _ end: KeyPath<DataElement, Value>) -> Self { Self(label) { ($0[keyPath: start], $0[keyPath: end]) } }
    public static func value(_ label: Text, _ start: Value, _ end: Value) -> Self { Self(label) { _ in (start, end) } }
    public static func value(_ label: LocalizedStringKey, _ start: KeyPath<DataElement, Value>, _ end: KeyPath<DataElement, Value>) -> Self { Self(Text(label)) { ($0[keyPath: start], $0[keyPath: end]) } }
    public static func value(_ label: LocalizedStringKey, _ start: Value, _ end: Value) -> Self { Self(Text(label)) { _ in (start, end) } }
    @_disfavoredOverload public static func value(_ label: LocalizedStringResource, _ start: KeyPath<DataElement, Value>, _ end: KeyPath<DataElement, Value>) -> Self { Self(Text(label)) { ($0[keyPath: start], $0[keyPath: end]) } }
    @_disfavoredOverload public static func value(_ label: LocalizedStringResource, _ start: Value, _ end: Value) -> Self { Self(Text(label)) { _ in (start, end) } }
    @_disfavoredOverload public static func value(_ label: some StringProtocol, _ start: KeyPath<DataElement, Value>, _ end: KeyPath<DataElement, Value>) -> Self { Self(Text(label)) { ($0[keyPath: start], $0[keyPath: end]) } }
    @_disfavoredOverload public static func value(_ label: some StringProtocol, _ start: Value, _ end: Value) -> Self { Self(Text(label)) { _ in (start, end) } }
}
extension PlottableProjection where Value == Date {
    public static func value(_ label: Text, _ p: KeyPath<DataElement, Date>, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { Self(label, p, Told.Unit(part: unit, calendar: calendar)) }
    public static func value(_ label: LocalizedStringKey, _ p: KeyPath<DataElement, Date>, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { value(Text(label), p, unit: unit, calendar: calendar) }
    @_disfavoredOverload public static func value<S: StringProtocol>(_ label: S, _ p: KeyPath<DataElement, Date>, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { value(Text(label), p, unit: unit, calendar: calendar) }
}

// MARK: Bins

protocol Binned { var ends: (Datum, Datum) { get } }
/// What lies between two values: the last one isn't part of it, but for the last of several.
public struct ChartBinRange<Bound: Comparable>: RangeExpression {
    public let lowerBound: Bound, upperBound: Bound
    let closed: Bool
    public func contains(_ v: Bound) -> Bool { v >= lowerBound && (closed ? v <= upperBound : v < upperBound) }
    public func relative<C: Collection>(to c: C) -> Range<Bound> where C.Index == Bound { lowerBound..<upperBound }
}
extension ChartBinRange: Equatable {}
extension ChartBinRange: Hashable where Bound: Hashable {}
extension ChartBinRange: Sendable where Bound: Sendable {}
extension ChartBinRange: Plottable where Bound: Plottable {
    public var primitivePlottable: Bound.PrimitivePlottable { lowerBound.primitivePlottable }
    public init?(primitivePlottable: Bound.PrimitivePlottable) { nil }
}
extension ChartBinRange: Binned where Bound: Plottable { var ends: (Datum, Datum) { (lowerBound.datum, upperBound.datum) } }

/// Ranges of the same size that numbers fall into.
public struct NumberBins<Value: Plottable & Comparable & Numeric>: RandomAccessCollection {
    public let thresholds: [Value]
    public init(thresholds: [Value]) { self.thresholds = thresholds }
    public var startIndex: Int { 0 }
    public var endIndex: Int { Swift.max(0, thresholds.count - 1) }
    public subscript(i: Int) -> ChartBinRange<Value> { ChartBinRange(lowerBound: thresholds[i], upperBound: thresholds[i + 1], closed: i == endIndex - 1) }
    public func index(for v: Value) -> Int {
        var i = thresholds.partition { $0 > v } - 1
        if i == endIndex, v == thresholds.last { i -= 1 }
        return i
    }
}
extension Array { fileprivate func partition(_ past: (Element) -> Bool) -> Int { var (a, b) = (0, count); while a < b { let m = (a + b) / 2; if past(self[m]) { b = m } else { a = m + 1 } }; return a } }
extension NumberBins where Value: BinaryFloatingPoint {
    public init(size: Value, range: ClosedRange<Value>) {
        var all: [Value] = [], at = (range.lowerBound / size).rounded(.down)
        while at * size < range.upperBound || all.count < 2 { all.append(at * size); at += 1 }
        if let last = all.last, last < range.upperBound { all.append(at * size) }
        thresholds = all
    }
    public init(range: ClosedRange<Value>, count: Int) { thresholds = (0...Swift.max(1, count)).map { range.lowerBound + (range.upperBound - range.lowerBound) * Value($0) / Value(Swift.max(1, count)) } }
    public init(range: ClosedRange<Value>, desiredCount: Int = 10, minimumStride: Value = 0) {
        thresholds = Ticks.numbers(Double(range.lowerBound), Double(range.upperBound), about: desiredCount, least: Double(minimumStride)).map { Value($0) }
    }
    public init(data: some Sequence<Value>, desiredCount: Int? = nil, minimumStride: Value = 0) {
        let all = Array(data), low = all.min() ?? 0, high = all.max() ?? 1
        self.init(range: low...high, desiredCount: desiredCount ?? Ticks.bins(all.count), minimumStride: minimumStride)
    }
}
extension NumberBins where Value: BinaryInteger {
    public init(size: Value, range: ClosedRange<Value>) {
        var all: [Value] = [], at = range.lowerBound / size * size
        if at > range.lowerBound { at -= size }
        while at <= range.upperBound { all.append(at); at += size }
        all.append(at)
        thresholds = all
    }
    public init(range: ClosedRange<Value>, count: Int) { thresholds = (0...Swift.max(1, count)).map { range.lowerBound + (range.upperBound - range.lowerBound) * Value($0) / Value(Swift.max(1, count)) } }
    public init(range: ClosedRange<Value>, desiredCount: Int = 10, minimumStride: Value = 1) {
        thresholds = Ticks.numbers(Double(range.lowerBound), Double(range.upperBound), about: desiredCount, least: Swift.max(1, Double(minimumStride))).map { Value($0) }
    }
    public init(data: some Sequence<Value>, desiredCount: Int? = nil, minimumStride: Value = 1) {
        let all = Array(data), low = all.min() ?? 0, high = all.max() ?? 1
        self.init(range: low...high, desiredCount: desiredCount ?? Ticks.bins(all.count), minimumStride: minimumStride)
    }
}
/// Hours, days, months… that moments fall into.
public struct DateBins: RandomAccessCollection, Sendable {
    public let thresholds: [Date]
    public init(thresholds: [Date]) { self.thresholds = thresholds }
    public init(unit: Calendar.Component, by count: Int = 1, range: ClosedRange<Date>, calendar: Calendar = .current) {
        var all: [Date] = [], at = calendar.dateInterval(of: unit, for: range.lowerBound)?.start ?? range.lowerBound
        while at <= range.upperBound { all.append(at); at = calendar.date(byAdding: unit, value: count, to: at) ?? .distantFuture }
        all.append(at)
        thresholds = all
    }
    public init(unit: Calendar.Component, by count: Int = 1, data: some Sequence<Date>, calendar: Calendar = .current) {
        let all = Array(data)
        self.init(unit: unit, by: count, range: (all.min() ?? Date())...(all.max() ?? Date()), calendar: calendar)
    }
    public init(timeInterval: TimeInterval, range: ClosedRange<Date>) {
        thresholds = NumberBins(size: timeInterval, range: range.lowerBound.timeIntervalSinceReferenceDate...range.upperBound.timeIntervalSinceReferenceDate).thresholds.map { Date(timeIntervalSinceReferenceDate: $0) }
    }
    public init(range: ClosedRange<Date>, desiredCount: Int = 10, calendar: Calendar = .current) { thresholds = Ticks.moments(range.lowerBound, range.upperBound, about: desiredCount, calendar, outside: true).all }
    public init(data: some Sequence<Date>, desiredCount: Int? = nil, calendar: Calendar = .current) {
        let all = Array(data)
        self.init(range: (all.min() ?? Date())...(all.max() ?? Date()), desiredCount: desiredCount ?? Ticks.bins(all.count), calendar: calendar)
    }
    public var startIndex: Int { 0 }
    public var endIndex: Int { Swift.max(0, thresholds.count - 1) }
    public subscript(i: Int) -> ChartBinRange<Date> { ChartBinRange(lowerBound: thresholds[i], upperBound: thresholds[i + 1], closed: i == endIndex - 1) }
    public func index(for d: Date) -> Int {
        var i = thresholds.partition { $0 > d } - 1
        if i == endIndex, d == thresholds.last { i -= 1 }
        return i
    }
}
