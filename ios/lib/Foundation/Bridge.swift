// What `as` does between a Swift value and Apple's object for it. The compiler asks for this by these names.

/// A value that one of the classes stands for.
public protocol ObjectBridged: _ObjectiveCBridgeable where _ObjectiveCType: NSObject {
    static func from(_ object: _ObjectiveCType) -> Self?
}
extension ObjectBridged {
    public static func _forceBridgeFromObjectiveC(_ o: _ObjectiveCType, result: inout Self?) { result = from(o)! }
    public static func _conditionallyBridgeFromObjectiveC(_ o: _ObjectiveCType, result: inout Self?) -> Bool { result = from(o); return result != nil }
    public static func _unconditionallyBridgeFromObjectiveC(_ o: _ObjectiveCType?) -> Self { from(o!)! }
}

/// A value whose class is known by name: `ReferenceType` is what its object is.
public protocol ReferenceConvertible: _ObjectiveCBridgeable, CustomStringConvertible, CustomDebugStringConvertible, Hashable {
    associatedtype ReferenceType: NSObject, NSCopying
}
extension Calendar: ReferenceConvertible { public typealias ReferenceType = NSCalendar }
extension CharacterSet: ReferenceConvertible { public typealias ReferenceType = NSCharacterSet }
extension Data: ReferenceConvertible { public typealias ReferenceType = NSData }
extension Date: ReferenceConvertible { public typealias ReferenceType = NSDate }
extension DateInterval: ReferenceConvertible { public typealias ReferenceType = NSDateInterval }
extension IndexPath: ReferenceConvertible { public typealias ReferenceType = NSIndexPath }
extension Measurement: ReferenceConvertible { public typealias ReferenceType = NSMeasurement }
extension PersonNameComponents: ReferenceConvertible { public typealias ReferenceType = NSPersonNameComponents }
extension URLComponents: ReferenceConvertible { public typealias ReferenceType = NSURLComponents }
extension URLQueryItem: ReferenceConvertible { public typealias ReferenceType = NSURLQueryItem }
extension DateComponents: ReferenceConvertible { public typealias ReferenceType = NSDateComponents }
extension IndexSet: ReferenceConvertible { public typealias ReferenceType = NSIndexSet }
extension Locale: ReferenceConvertible { public typealias ReferenceType = NSLocale }
extension Notification: ReferenceConvertible { public typealias ReferenceType = NSNotification }
extension TimeZone: ReferenceConvertible { public typealias ReferenceType = NSTimeZone }
extension URL: ReferenceConvertible { public typealias ReferenceType = NSURL }
extension URLRequest: ReferenceConvertible { public typealias ReferenceType = NSURLRequest }
extension UUID: ReferenceConvertible { public typealias ReferenceType = NSUUID }

/// A name that is a text and no more, as those of files' attributes: its object is the text's.
public protocol NamedText: ObjectBridged, RawRepresentable, _HashesAsOther where RawValue == String, _ObjectiveCType == NSString {}
extension NamedText {
    /// As a key it is the same as its text.
    public var _plainBox: _HashableBox { _ConcreteHashable(rawValue) }
    public func _bridgeToObjectiveC() -> NSString { NSString(holding: rawValue) }
    public static func from(_ o: NSString) -> Self? { Self(rawValue: o.held) }
}

extension String: ObjectBridged { public func _bridgeToObjectiveC() -> NSString { NSString(holding: self) }; public static func from(_ o: NSString) -> String? { o.held } }
extension Substring: ObjectBridged { public func _bridgeToObjectiveC() -> NSString { NSString(holding: String(self)) }; public static func from(_ o: NSString) -> Substring? { o.held[...] } }
extension Data: ObjectBridged { public func _bridgeToObjectiveC() -> NSData { NSData(data: self) }; public static func from(_ o: NSData) -> Data? { Data(referencing: o) } }
extension Date: ObjectBridged { public func _bridgeToObjectiveC() -> NSDate { NSDate(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate) }; public static func from(_ o: NSDate) -> Date? { o.held } }
extension URL: ObjectBridged { public func _bridgeToObjectiveC() -> NSURL { NSURL(self) }; public static func from(_ o: NSURL) -> URL? { o.held } }
extension UUID: ObjectBridged { public func _bridgeToObjectiveC() -> NSUUID { NSUUID(self) }; public static func from(_ o: NSUUID) -> UUID? { o.held } }
extension IndexSet: ObjectBridged { public func _bridgeToObjectiveC() -> NSIndexSet { NSIndexSet(indexSet: self) }; public static func from(_ o: NSIndexSet) -> IndexSet? { o.held } }
extension CharacterSet: ObjectBridged { public func _bridgeToObjectiveC() -> NSCharacterSet { NSCharacterSet(set: self) }; public static func from(_ o: NSCharacterSet) -> CharacterSet? { o.held } }
extension Decimal: ObjectBridged { public func _bridgeToObjectiveC() -> NSDecimalNumber { NSDecimalNumber(decimal: self) }; public static func from(_ o: NSDecimalNumber) -> Decimal? { o.decimalValue } }
/// What a collection of objects has, which may be kept as the value that its object stands for: a text may be wanted as one of `NamedText`.
private func taken<T>(_ x: Any, as type: T.Type) -> T? {
    if let it = x as? T { return it }
    if x is NSNull, let maybe = type as? any MaybeObject.Type { return maybe.missing as? T }
    return (x as AnyObject) as? T
}
/// An optional as a collection of objects has it: without that, or an `NSNull`
private protocol MaybeObject { var solid: Any { get }; static var missing: Any { get } }
extension Optional: MaybeObject {
    fileprivate var solid: Any { if let it = self { (it as? any MaybeObject)?.solid ?? it } else { _nullObject() } }
    fileprivate static var missing: Any { Self.none as Any }
}
func solid(_ x: Any) -> Any { (x as? any MaybeObject)?.solid ?? x }
func solids(_ all: [Any]) -> [Any] { all.contains { $0 is any MaybeObject } ? all.map(solid) : all }
func solids<K>(_ all: [K: Any]) -> [K: Any] { all.values.contains { $0 is any MaybeObject } ? all.mapValues(solid) : all }
extension Array: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSArray { Element.self is any MaybeObject.Type ? NSArray(array: map { ($0 as! any MaybeObject).solid }) : NSArray(array: self) }
    public static func from(_ o: NSArray) -> [Element]? {
        if let all = o.held as? [Element] { return all }
        var out = Self(); out.reserveCapacity(o.held.count)
        for x in o.held { guard let x = taken(x, as: Element.self) else { return nil }; out.append(x) }
        return out
    }
}
extension Dictionary: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSDictionary {
        if Value.self is any MaybeObject.Type { return mapValues { ($0 as! any MaybeObject).solid }._bridgeToObjectiveC() }
        if let plain = self as? [String: Any] { return NSDictionary(plain) }
        return NSDictionary(held: Swift.Dictionary<AnyHashable, Any>(uniqueKeysWithValues: map { (plainKey($0.key), $0.value) }))
    }
    public static func from(_ o: NSDictionary) -> [Key: Value]? {
        if let p = o.plain, let same = p as? [Key: Value] { return same }
        var out = Self(minimumCapacity: o.held.count)
        for (k, v) in o.held { guard let k = taken(k.base, as: Key.self), let v = taken(v, as: Value.self) else { return nil }; out[k] = v }
        return out
    }
}
extension Set: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSSet { NSSet(array: Swift.Array(self)) }
    public static func from(_ o: NSSet) -> Set<Element>? {
        var out = Self(minimumCapacity: o.held.count)
        for x in o.held { guard let x = taken(x.base, as: Element.self) else { return nil }; out.insert(x) }
        return out
    }
}
extension NSRange: ObjectBridged { public func _bridgeToObjectiveC() -> NSValue { NSValue(range: self) }; public static func from(_ o: NSValue) -> NSRange? { o.held as? NSRange } }
/// A structure that an NSValue stands for, and its numbers as that writes them
public protocol _Structure: ObjectBridged where _ObjectiveCType == NSValue { var _numbers: String? { get } }
extension _Structure {
    public func _bridgeToObjectiveC() -> NSValue { NSValue(holding: self) }
    public static func from(_ o: NSValue) -> Self? { o.held as? Self }
    public var _numbers: String? { nil }
}
/// `{1, 2.5}`
public func _written(_ all: CGFloat...) -> String { "{" + all.map { plainNumber(Double($0)) }.joined(separator: ", ") + "}" }
extension CGPoint: _Structure { public var _numbers: String? { _written(x, y) } }
extension CGSize: _Structure { public var _numbers: String? { _written(width, height) } }
extension CGRect: _Structure { public var _numbers: String? { "{\(_written(minX, minY)), \(_written(width, height))}" } }
extension CGVector: _Structure {}
extension CGAffineTransform: _Structure { public var _numbers: String? { "{\(_written(a, b, c, d)), \(_written(tx, ty))}" } }

// Only a number that says the same comes out: 1.5 isn't an Int, 300 isn't a UInt8, and only 0 and 1 are a Bool.
extension Bool: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }
    public static func from(_ o: NSNumber) -> Bool? { o.isBool ? o.boolValue : o.isEqual(to: 0) ? false : o.isEqual(to: 1) ? true : nil }
}
private func whole<T: FixedWidthInteger>(_ o: NSNumber) -> T? {
    if o.isReal { return T(exactly: o.real) }
    if o.isDecimal { return T(exactly: o.doubleValue) }
    return o.hasSign ? T(exactly: Int64(bitPattern: o.bits)) : T(exactly: o.bits)
}
extension Int: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> Int? { whole(o) } }
extension Int8: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> Int8? { whole(o) } }
extension Int16: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> Int16? { whole(o) } }
extension Int32: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> Int32? { whole(o) } }
extension Int64: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> Int64? { whole(o) } }
extension UInt: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> UInt? { whole(o) } }
extension UInt8: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> UInt8? { whole(o) } }
extension UInt16: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> UInt16? { whole(o) } }
extension UInt32: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> UInt32? { whole(o) } }
extension UInt64: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }; public static func from(_ o: NSNumber) -> UInt64? { whole(o) } }
extension Double: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }
    public static func from(_ o: NSNumber) -> Double? { let v = o.doubleValue; return o.isReal || o.isDecimal || (o.hasSign ? Int64(exactly: v) == Int64(bitPattern: o.bits) : UInt64(exactly: v) == o.bits) ? v : nil }
}
extension Float: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }
    public static func from(_ o: NSNumber) -> Float? { let v = o.doubleValue; return Double.from(o) == nil && !v.isNaN ? nil : v.isNaN ? .nan : Float(exactly: v) }
}
extension CGFloat: ObjectBridged { public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: native) }; public static func from(_ o: NSNumber) -> CGFloat? { Double.from(o).map { CGFloat($0) } } }

/// The object that stands for a value, or none when Apple has no class for it.
func boxed(_ value: Any) -> NSObject? {
    if let o = value as? NSObject { return o }
    switch value {
    case let v as String: return NSString(holding: v)
    case let v as Bool: return NSNumber(value: v)
    case let v as Int: return NSNumber(value: v)
    case let v as Double: return NSNumber(value: v)
    case let v as Float: return NSNumber(value: v)
    case let v as CGFloat: return NSNumber(value: v.native)
    case let v as any FixedWidthInteger: return Int64(exactly: v).map { NSNumber(value: $0) } ?? NSNumber(value: UInt64(truncatingIfNeeded: v))
    case let v as Data: return NSData(data: v)
    case let v as Date: return v._bridgeToObjectiveC()
    case let v as URL: return NSURL(v)
    case let v as UUID: return NSUUID(v)
    case let v as Decimal: return NSDecimalNumber(decimal: v)
    case let v as [Any]: return NSArray(array: v)
    case let v as [String: Any]: return NSDictionary(v)
    case let v as [AnyHashable: Any]: return NSDictionary(dictionary: v)
    case let v as Set<AnyHashable>: return NSSet(set: v)
    case let v as Substring: return NSString(holding: String(v))
    case let v as NSRange: return NSValue(range: v)
    case let v as any _Structure: return v._bridgeToObjectiveC()
    case let v as IndexSet: return NSIndexSet(indexSet: v)
    case let v as CharacterSet: return NSCharacterSet(set: v)
    case let v as any Error: return _convertErrorToNSError(v)
    default: return nil
    }
}
/// The other way.
func unboxed(_ object: NSObject) -> Any {
    switch object {
    case let o as NSString: return o.held
    case let o as NSNumber: return o.value
    case let o as NSData: return Data(referencing: o)
    case let o as NSURL: return o.held
    case let o as NSUUID: return o.held
    case let o as NSDate: return o.held
    case let o as SwiftValue: return o.held
    default: return object
    }
}
