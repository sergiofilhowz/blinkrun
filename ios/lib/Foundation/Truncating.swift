// A number of Swift's out of an object, as `NSNumber`'s own properties give it, or only if nothing is lost.

extension BinaryInteger where Self: FixedWidthInteger {
    init?(whole n: NSNumber) {
        if n.isReal { self.init(exactly: n.doubleValue) } else if n.isDecimal { guard n.decimalValue == Decimal(n.int64Value) else { return nil }; self.init(exactly: n.int64Value) }
        else if n.hasSign { self.init(exactly: n.int64Value) } else { self.init(exactly: n.uint64Value) }
    }
}
extension Int { public init(truncating n: NSNumber) { self = n.intValue }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension Int8 { public init(truncating n: NSNumber) { self = n.int8Value }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension Int16 { public init(truncating n: NSNumber) { self = n.int16Value }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension Int32 { public init(truncating n: NSNumber) { self = n.int32Value }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension Int64 { public init(truncating n: NSNumber) { self = n.int64Value }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension UInt { public init(truncating n: NSNumber) { self = n.uintValue }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension UInt8 { public init(truncating n: NSNumber) { self = n.uint8Value }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension UInt16 { public init(truncating n: NSNumber) { self = n.uint16Value }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension UInt32 { public init(truncating n: NSNumber) { self = n.uint32Value }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension UInt64 { public init(truncating n: NSNumber) { self = n.uint64Value }; public init?(exactly n: NSNumber) { self.init(whole: n) } }
extension Double {
    public init(truncating n: NSNumber) { self = n.doubleValue }
    public init?(exactly n: NSNumber) { let d = n.doubleValue; guard n.isReal || NSNumber(value: d) == n else { return nil }; self = d }
}
extension Float {
    public init(truncating n: NSNumber) { self = n.floatValue }
    public init?(exactly n: NSNumber) { let f = n.floatValue; guard Double(f) == n.doubleValue || n.doubleValue.isNaN else { return nil }; self = f }
}
extension CGFloat { public init(truncating n: NSNumber) { self.init(n.doubleValue) }; public init?(exactly n: NSNumber) { guard let d = Double(exactly: n) else { return nil }; self.init(d) } }
extension Bool {
    public init(truncating n: NSNumber) { self = n.boolValue }
    public init?(exactly n: NSNumber) { if n == 0 { self = false } else if n == 1 { self = true } else { return nil } }
}
