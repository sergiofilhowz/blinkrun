// A number of Swift's out of an object, as `NSNumber`'s own properties give it, or only if nothing is lost.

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
