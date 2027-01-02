// Coding without names, bytes that are lent, and who hears of what goes into an archive and comes out of it.

@_foreign public protocol NSKeyedArchiverDelegate: NSObjectProtocol {
    func archiver(_ a: NSKeyedArchiver, willEncode object: Any) -> Any?
    func archiver(_ a: NSKeyedArchiver, didEncode object: Any?)
    func archiver(_ a: NSKeyedArchiver, willReplace object: Any?, with new: Any?)
    func archiverWillFinish(_ a: NSKeyedArchiver)
    func archiverDidFinish(_ a: NSKeyedArchiver)
}
extension NSKeyedArchiverDelegate {
    public func archiver(_ a: NSKeyedArchiver, willEncode object: Any) -> Any? { object }
    public func archiver(_ a: NSKeyedArchiver, didEncode object: Any?) {}
    public func archiver(_ a: NSKeyedArchiver, willReplace object: Any?, with new: Any?) {}
    public func archiverWillFinish(_ a: NSKeyedArchiver) {}
    public func archiverDidFinish(_ a: NSKeyedArchiver) {}
}
@_foreign public protocol NSKeyedUnarchiverDelegate: NSObjectProtocol {
    func unarchiver(_ u: NSKeyedUnarchiver, cannotDecodeObjectOfClassName name: String, originalClasses: [String]) -> AnyClass?
    func unarchiver(_ u: NSKeyedUnarchiver, didDecode object: Any?) -> Any?
    func unarchiver(_ u: NSKeyedUnarchiver, willReplace object: Any, with new: Any)
    func unarchiverWillFinish(_ u: NSKeyedUnarchiver)
    func unarchiverDidFinish(_ u: NSKeyedUnarchiver)
}
extension NSKeyedUnarchiverDelegate {
    public func unarchiver(_ u: NSKeyedUnarchiver, cannotDecodeObjectOfClassName name: String, originalClasses: [String]) -> AnyClass? { nil }
    public func unarchiver(_ u: NSKeyedUnarchiver, didDecode object: Any?) -> Any? { object }
    public func unarchiver(_ u: NSKeyedUnarchiver, willReplace object: Any, with new: Any) {}
    public func unarchiverWillFinish(_ u: NSKeyedUnarchiver) {}
    public func unarchiverDidFinish(_ u: NSKeyedUnarchiver) {}
}

extension NSCoder {
    /// A coder's own way to keep one value of C's, which is a number in an archive
    public func encodeValue(ofObjCType type: UnsafePointer<CChar>, at p: UnsafeRawPointer) { encode(Self.value(type, p), forKey: nextKey()) }
    public func decodeValue(ofObjCType type: UnsafePointer<CChar>, at p: UnsafeMutableRawPointer, size: Int) { Self.put(decodeObject(forKey: nextKey()), type, p) }
    private static func value(_ type: UnsafePointer<CChar>, _ p: UnsafeRawPointer) -> Any? {
        switch UInt8(bitPattern: type.pointee) {
        case UInt8(ascii: "c"): NSNumber(value: p.load(as: Int8.self))
        case UInt8(ascii: "C"): NSNumber(value: p.load(as: UInt8.self))
        case UInt8(ascii: "B"): NSNumber(value: p.load(as: Bool.self))
        case UInt8(ascii: "s"): NSNumber(value: p.load(as: Int16.self))
        case UInt8(ascii: "S"): NSNumber(value: p.load(as: UInt16.self))
        case UInt8(ascii: "i"): NSNumber(value: p.load(as: Int32.self))
        case UInt8(ascii: "I"): NSNumber(value: p.load(as: UInt32.self))
        case UInt8(ascii: "l"), UInt8(ascii: "q"): NSNumber(value: p.load(as: Int64.self))
        case UInt8(ascii: "L"), UInt8(ascii: "Q"): NSNumber(value: p.load(as: UInt64.self))
        case UInt8(ascii: "f"): NSNumber(value: p.load(as: Float.self))
        case UInt8(ascii: "d"): NSNumber(value: p.load(as: Double.self))
        case UInt8(ascii: "@"): p.load(as: AnyObject?.self)
        default: unready("encodeValue(ofObjCType: \"\(String(cString: type))\")")
        }
    }
    private static func put(_ v: Any?, _ type: UnsafePointer<CChar>, _ p: UnsafeMutableRawPointer) {
        let n = v as? NSNumber ?? 0
        switch UInt8(bitPattern: type.pointee) {
        case UInt8(ascii: "c"): p.storeBytes(of: n.int8Value, as: Int8.self)
        case UInt8(ascii: "C"): p.storeBytes(of: n.uint8Value, as: UInt8.self)
        case UInt8(ascii: "B"): p.storeBytes(of: n.boolValue, as: Bool.self)
        case UInt8(ascii: "s"): p.storeBytes(of: n.int16Value, as: Int16.self)
        case UInt8(ascii: "S"): p.storeBytes(of: n.uint16Value, as: UInt16.self)
        case UInt8(ascii: "i"): p.storeBytes(of: n.int32Value, as: Int32.self)
        case UInt8(ascii: "I"): p.storeBytes(of: n.uint32Value, as: UInt32.self)
        case UInt8(ascii: "l"), UInt8(ascii: "q"): p.storeBytes(of: n.int64Value, as: Int64.self)
        case UInt8(ascii: "L"), UInt8(ascii: "Q"): p.storeBytes(of: n.uint64Value, as: UInt64.self)
        case UInt8(ascii: "f"): p.storeBytes(of: n.floatValue, as: Float.self)
        case UInt8(ascii: "d"): p.storeBytes(of: n.doubleValue, as: Double.self)
        default: unready("decodeValue(ofObjCType: \"\(String(cString: type))\")") as Void
        }
    }
    private static func size(_ type: UnsafePointer<CChar>) -> Int { var n = 0; _ = NSGetSizeAndAlignment(type, &n, nil); return n }
    public func encodeArray(ofObjCType type: UnsafePointer<CChar>, count: Int, at p: UnsafeRawPointer) { let n = Self.size(type); encode((0..<count).map { Self.value(type, p + $0 * n) ?? NSNull() } as Any?, forKey: nextKey()) }
    public func decodeArray(ofObjCType type: UnsafePointer<CChar>, count: Int, at p: UnsafeMutableRawPointer) {
        let n = Self.size(type)
        for (i, v) in (decodeObject(forKey: nextKey()) as? [Any] ?? []).prefix(count).enumerated() { Self.put(v, type, p + i * n) }
    }
    public func encode(_ v: Any?) { encode(v, forKey: nextKey()) }
    public func encodeRootObject(_ v: Any) { encode(v as Any?) }
    public func encodeConditionalObject(_ v: Any?) { encodeConditionalObject(v, forKey: nextKey()) }
    public func encodeBycopyObject(_ v: Any?) { encode(v) }
    public func encodeByrefObject(_ v: Any?) { encode(v) }
    public func encode(_ d: Data) { encodeBytes(d, nextKey()) }
    public func encodeBytes(_ p: UnsafeRawPointer?, length: Int) { encode(Data(UnsafeRawBufferPointer(start: p, count: length))) }
    public func encodePropertyList(_ v: Any) { encode(v as Any?) }
    public func decodeObject() -> Any? { decodeObject(forKey: nextKey()) }
    public func decodePropertyList() -> Any? { decodeObject() }
    public func decodeData() -> Data? { decodeBytes(nextKey()) }
    public func decodeBytes(withReturnedLength n: UnsafeMutablePointer<Int>) -> UnsafeMutableRawPointer? { let d = decodeData(); n.pointee = d?.count ?? 0; return d.map { UnsafeMutableRawPointer(mutating: lend($0)) } }
    public func decodeBytes(withMinimumLength n: Int) -> UnsafeMutableRawPointer? { enough(decodeData(), n).map { UnsafeMutableRawPointer(mutating: $0) } }
    public func decodeBytes(forKey k: String, returnedLength n: UnsafeMutablePointer<Int>?) -> UnsafePointer<UInt8>? { let d = decodeBytes(k); n?.pointee = d?.count ?? 0; return d.map { lend($0).assumingMemoryBound(to: UInt8.self) } }
    public func decodeBytes(forKey k: String, minimumLength n: Int) -> UnsafePointer<UInt8>? { enough(decodeBytes(k), n)?.assumingMemoryBound(to: UInt8.self) }
    private func enough(_ d: Data?, _ n: Int) -> UnsafeRawPointer? {
        guard let d else { return nil }
        if d.count < n { failWithError(CocoaError(.coderReadCorrupt, userInfo: [NSDebugDescriptionErrorKey: "decoded \(d.count) bytes, fewer than the \(n) that were asked for"])); return nil }
        return lend(d)
    }
    public func encodeCInt(_ v: Int32, forKey k: String) { encode(v, forKey: k) }
    public func version(forClassName n: String) -> Int { NSNotFound }
    public func decodeArrayOfObjects(ofClasses all: [AnyClass], forKey k: String) -> [Any]? { decodeObject(of: [NSArray.self] + all, forKey: k) as? [Any] }
    public func decodeDictionary<K: NSObject & NSCoding & NSCopying, V: NSObject & NSCoding>(withKeyClass a: K.Type, objectClass b: V.Type, forKey k: String) -> [K: V]? { decodeObject(of: [NSDictionary.self, a, b], forKey: k) as? [K: V] }
    public func decodeDictionary(withKeysOfClasses a: [AnyClass], objectsOfClasses b: [AnyClass], forKey k: String) -> [AnyHashable: Any]? { decodeObject(of: [NSDictionary.self] + a + b, forKey: k) as? [AnyHashable: Any] }
}
extension NSKeyedUnarchiver {
    public func decodeTopLevelDecodable<T: Decodable>(_ type: T.Type, forKey k: String) throws -> T? { try decodeBytes(k).map { try PropertyListDecoder().decode(type, from: $0) } }
    public static func unarchivedArrayOfObjects(ofClasses all: [AnyClass], from d: Data) throws -> [Any]? { try unarchivedObject(ofClasses: [NSArray.self] + all, from: d) as? [Any] }
    public static func unarchivedDictionary(keysOfClasses a: [AnyClass], objectsOfClasses b: [AnyClass], from d: Data) throws -> [AnyHashable: Any]? { try unarchivedObject(ofClasses: [NSDictionary.self] + a + b, from: d) as? [AnyHashable: Any] }
}

/// How much room a value of C's takes, by the letters that Objective-C has for its type
public func NSGetSizeAndAlignment(_ type: UnsafePointer<CChar>, _ size: UnsafeMutablePointer<Int>?, _ align: UnsafeMutablePointer<Int>?) -> UnsafePointer<CChar> {
    let n: Int
    switch UInt8(bitPattern: type.pointee) {
    case UInt8(ascii: "c"), UInt8(ascii: "C"), UInt8(ascii: "B"): n = 1
    case UInt8(ascii: "s"), UInt8(ascii: "S"): n = 2
    case UInt8(ascii: "i"), UInt8(ascii: "I"), UInt8(ascii: "f"): n = 4
    case UInt8(ascii: "l"), UInt8(ascii: "q"), UInt8(ascii: "L"), UInt8(ascii: "Q"), UInt8(ascii: "d"), UInt8(ascii: "@"), UInt8(ascii: "#"), UInt8(ascii: ":"), UInt8(ascii: "*"): n = 8
    default: unready("NSGetSizeAndAlignment(\"\(String(cString: type))\")")
    }
    size?.pointee = n; align?.pointee = n
    return type + 1
}
