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

/// A name that is a text and no more, as those of files' attributes: its object is the text's.
public protocol NamedText: ObjectBridged, RawRepresentable where RawValue == String, _ObjectiveCType == NSString {}
extension NamedText {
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
private func taken<T>(_ x: Any, as type: T.Type) -> T? { (x as? T) ?? ((x as AnyObject) as? T) }
extension Array: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSArray { NSArray(array: self) }
    public static func from(_ o: NSArray) -> [Element]? {
        if let all = o.held as? [Element] { return all }
        var out = Self(); out.reserveCapacity(o.held.count)
        for x in o.held { guard let x = taken(x, as: Element.self) else { return nil }; out.append(x) }
        return out
    }
}
extension Dictionary: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSDictionary {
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
extension CGPoint: ObjectBridged { public func _bridgeToObjectiveC() -> NSValue { NSValue(holding: self) }; public static func from(_ o: NSValue) -> CGPoint? { o.held as? CGPoint } }
extension CGSize: ObjectBridged { public func _bridgeToObjectiveC() -> NSValue { NSValue(holding: self) }; public static func from(_ o: NSValue) -> CGSize? { o.held as? CGSize } }
extension CGRect: ObjectBridged { public func _bridgeToObjectiveC() -> NSValue { NSValue(holding: self) }; public static func from(_ o: NSValue) -> CGRect? { o.held as? CGRect } }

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
    case let v as CGPoint: return NSValue(holding: v)
    case let v as CGSize: return NSValue(holding: v)
    case let v as CGRect: return NSValue(holding: v)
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

// MARK: Numbers out of an NSNumber

extension Int8 {
    public init(truncating number: NSNumber) { self = number.int8Value }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.int8Value) == number else { return nil }; self = number.int8Value }
}
extension UInt8 {
    public init(truncating number: NSNumber) { self = number.uint8Value }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.uint8Value) == number else { return nil }; self = number.uint8Value }
}
extension Int16 {
    public init(truncating number: NSNumber) { self = number.int16Value }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.int16Value) == number else { return nil }; self = number.int16Value }
}
extension UInt16 {
    public init(truncating number: NSNumber) { self = number.uint16Value }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.uint16Value) == number else { return nil }; self = number.uint16Value }
}
extension Int32 {
    public init(truncating number: NSNumber) { self = number.int32Value }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.int32Value) == number else { return nil }; self = number.int32Value }
}
extension UInt32 {
    public init(truncating number: NSNumber) { self = number.uint32Value }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.uint32Value) == number else { return nil }; self = number.uint32Value }
}
extension Int64 {
    public init(truncating number: NSNumber) { self = number.int64Value }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.int64Value) == number else { return nil }; self = number.int64Value }
}
extension UInt64 {
    public init(truncating number: NSNumber) { self = number.uint64Value }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.uint64Value) == number else { return nil }; self = number.uint64Value }
}
extension Int {
    public init(truncating number: NSNumber) { self = number.intValue }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.intValue) == number else { return nil }; self = number.intValue }
}
extension UInt {
    public init(truncating number: NSNumber) { self = number.uintValue }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.uintValue) == number else { return nil }; self = number.uintValue }
}
extension Bool {
    public init(truncating number: NSNumber) { self = number.boolValue }
    public init?(exactly number: NSNumber) { guard NSNumber(value: number.boolValue) == number else { return nil }; self = number.boolValue }
}
extension Float {
    public init(truncating number: NSNumber) { self = number.floatValue }
    public init?(exactly number: NSNumber) {
        guard let value = number.isReal || number.isDecimal ? Float(exactly: number.doubleValue) : number.kind == 81 ? Float(exactly: number.uint64Value) : Float(exactly: number.int64Value) else { return nil }
        self = value
    }
}
extension Double {
    public init(truncating number: NSNumber) { self = number.doubleValue }
    public init?(exactly number: NSNumber) {
        guard let value = number.isReal || number.isDecimal ? number.doubleValue : number.kind == 81 ? Double(exactly: number.uint64Value) : Double(exactly: number.int64Value) else { return nil }
        self = value
    }
}
extension CGFloat {
    public init(truncating number: NSNumber) { self = CGFloat(number.doubleValue) }
    public init?(exactly number: NSNumber) { guard let value = Double(exactly: number) else { return nil }; self = CGFloat(value) }
}
