// NSCoder, and the archive that Apple's systems keep objects in: a property list of all of them, each said by its number.

open class NSCoder: NSObject {
    @_foreign("NSDecodingFailurePolicy") public enum DecodingFailurePolicy: Int, Sendable { case raiseException, setErrorAndReturn }
    open var allowsKeyedCoding: Bool { false }
    open var requiresSecureCoding: Bool { false }
    open var allowedClasses: [AnyClass]? { nil }
    open var error: (any Error)? { nil }
    open var decodingFailurePolicy: DecodingFailurePolicy { .raiseException }
    open var systemVersion: UInt32 { 1000 }
    open func failWithError(_ e: any Error) {}
    private func bare(_ f: String = #function) -> Never { fatalError("*** -\(f): only defined for abstract class.  Define -[\(className(type(of: self))) \(f)]!") }

    open func encode(_ v: Any?, forKey k: String) { bare() }
    open func encode(_ v: Bool, forKey k: String) { encode(NSNumber(value: v) as Any?, forKey: k) }
    open func encode(_ v: Int, forKey k: String) { encode(NSNumber(value: v) as Any?, forKey: k) }
    open func encode(_ v: Int32, forKey k: String) { encode(NSNumber(value: v) as Any?, forKey: k) }
    open func encode(_ v: Int64, forKey k: String) { encode(NSNumber(value: v) as Any?, forKey: k) }
    open func encode(_ v: Double, forKey k: String) { encode(NSNumber(value: v) as Any?, forKey: k) }
    open func encode(_ v: Float, forKey k: String) { encode(NSNumber(value: v) as Any?, forKey: k) }
    open func encodeConditionalObject(_ v: Any?, forKey k: String) { encode(v, forKey: k) }
    private func text(_ a: CGFloat, _ b: CGFloat) -> String { String(format: "{%.17g, %.17g}", a, b) }
    open func encode(_ v: CGPoint, forKey k: String) { encode(text(v.x, v.y) as Any?, forKey: k) }
    open func encode(_ v: CGSize, forKey k: String) { encode(text(v.width, v.height) as Any?, forKey: k) }
    open func encode(_ v: CGRect, forKey k: String) { encode("{\(text(v.origin.x, v.origin.y)), \(text(v.width, v.height))}" as Any?, forKey: k) }
    open func encodeBytes(_ p: UnsafePointer<UInt8>?, length: Int, forKey k: String) { encodeBytes(Data(UnsafeBufferPointer(start: p, count: length)), k) }

    open func containsValue(forKey k: String) -> Bool { false }
    open func decodeObject(forKey k: String) -> Any? { bare() }
    open func decodeBool(forKey k: String) -> Bool { (decodeObject(forKey: k) as? NSNumber)?.boolValue ?? false }
    open func decodeInteger(forKey k: String) -> Int { (decodeObject(forKey: k) as? NSNumber)?.intValue ?? 0 }
    open func decodeCInt(forKey k: String) -> Int32 { Int32(truncatingIfNeeded: decodeInteger(forKey: k)) }
    open func decodeInt32(forKey k: String) -> Int32 { Int32(truncatingIfNeeded: decodeInteger(forKey: k)) }
    open func decodeInt64(forKey k: String) -> Int64 { Int64(decodeInteger(forKey: k)) }
    open func decodeDouble(forKey k: String) -> Double { (decodeObject(forKey: k) as? NSNumber)?.doubleValue ?? 0 }
    open func decodeFloat(forKey k: String) -> Float { Float(decodeDouble(forKey: k)) }
    private func numbers(_ k: String) -> [CGFloat] { ((decodeObject(forKey: k) as? String) ?? "").split { !"0123456789.-+e".contains($0) }.map { CGFloat(Double($0) ?? 0) } }
    open func decodePoint(forKey k: String) -> CGPoint { let n = numbers(k); return n.count == 2 ? CGPoint(x: n[0], y: n[1]) : .zero }
    open func decodeSize(forKey k: String) -> CGSize { let n = numbers(k); return n.count == 2 ? CGSize(width: n[0], height: n[1]) : .zero }
    open func decodeRect(forKey k: String) -> CGRect { let n = numbers(k); return n.count == 4 ? CGRect(x: n[0], y: n[1], width: n[2], height: n[3]) : .zero }
    open func decodeCGPoint(forKey k: String) -> CGPoint { decodePoint(forKey: k) }
    open func decodeCGSize(forKey k: String) -> CGSize { decodeSize(forKey: k) }
    open func decodeCGRect(forKey k: String) -> CGRect { decodeRect(forKey: k) }
    open func decodeObject<T: NSObject & NSCoding>(of type: T.Type, forKey k: String) -> T? { decodeObject(forKey: k) as? T }
    open func decodeObject(of classes: [AnyClass]?, forKey k: String) -> Any? { decodeObject(forKey: k) }
    open func decodeArrayOfObjects<T: NSObject & NSCoding>(ofClass type: T.Type, forKey k: String) -> [T]? { decodeObject(of: [NSArray.self, type], forKey: k) as? [T] }
    open func decodePropertyList(forKey k: String) -> Any? { decodeObject(forKey: k) }
    open func decodeTopLevelObject(forKey k: String) throws -> Any? { let v = decodeObject(forKey: k); if let e = error { throw e }; return v }

    // What Foundation's own classes keep themselves in.
    func encodeObjects(_ all: [Any], _ k: String) { encode(all as Any?, forKey: k) }
    func decodeObjects(_ k: String) -> [Any] {
        if let all = decodeObject(forKey: k) as? [Any] { return all }
        // An archiver that isn't just Foundation's own writes each under a key: `NS.object.0`.
        var out: [Any] = []
        while let o = decodeObject(forKey: "\(k.dropLast()).\(out.count)") { out.append(o) }
        return out
    }
    func decodeText(_ k: String) -> String? { decodeObject(forKey: k) as? String }
    func encodeBytes(_ d: Data, _ k: String) { encode(d as Any?, forKey: k) }
    func decodeBytes(_ k: String) -> Data? { decodeObject(forKey: k) as? Data }

    /// For what goes without a name, each after the last: `$0`, `$1`.
    func nextKey() -> String { bare() }
    /// A name that begins with `$` gets another one before it, and one that there is none of is just that.
    static func written(_ k: String) -> String { k.utf8.first == 0 ? "$" + k.dropFirst() : k.hasPrefix("$") ? "$" + k : k }
    /// What was read as bytes stays while its reader does.
    private var lent: [NSData] = []
    func lend(_ d: Data) -> UnsafeRawPointer { let o = NSData(data: d); lent.append(o); return o.bytes }
}
public let NSKeyedArchiveRootObjectKey = "root"

open class NSKeyedArchiver: NSCoder {
    private var secure = true, objects: [Any] = ["$null"], top: [String: Any] = [:], open: [[String: Any]] = [], done = false
    private var known: [ObjectIdentifier: Int] = [:], texts: [String: Int] = [:], classes: [String: Int] = [:], kept: [NSObject] = [], names: [ObjectIdentifier: String] = [:]
    nonisolated(unsafe) private static var names: [ObjectIdentifier: String] = [:]
    open weak var delegate: (any NSKeyedArchiverDelegate)?
    open var outputFormat = PropertyListSerialization.PropertyListFormat.binary
    open override var allowsKeyedCoding: Bool { true }
    open override var requiresSecureCoding: Bool { get { secure } set { secure = newValue } }
    public init(requiringSecureCoding s: Bool) { secure = s }

    open class func archivedData(withRootObject v: Any, requiringSecureCoding s: Bool) throws -> Data {
        let a = NSKeyedArchiver(requiringSecureCoding: s)
        a.encode(v as Any?, forKey: NSKeyedArchiveRootObjectKey)
        if let e = a.failed { throw e }
        return a.encodedData
    }
    open class func archivedData(withRootObject v: Any) -> Data { try! archivedData(withRootObject: v, requiringSecureCoding: false) }
    private var failed: (any Error)?
    open override var error: (any Error)? { failed }
    open override func failWithError(_ e: any Error) { if failed == nil { failed = e } }
    open func setClassName(_ n: String?, for c: AnyClass) { names[ObjectIdentifier(c)] = n }
    open class func setClassName(_ n: String?, for c: AnyClass) { names[ObjectIdentifier(c)] = n }
    open func finishEncoding() { if done { return }; delegate?.archiverWillFinish(self); done = true; delegate?.archiverDidFinish(self) }
    open var encodedData: Data { finishEncoding(); return try! PropertyListSerialization.data(fromPropertyList: ["$version": 100000, "$archiver": "NSKeyedArchiver", "$top": top, "$objects": objects] as [String: Any], format: outputFormat, options: 0) }

    private func put(_ v: Any, _ k: String) { let k = Self.written(k); if open.isEmpty { top[k] = v } else { open[open.count - 1][k] = v } }
    /// How many of each that is open have no name
    private var unnamed = [0]
    /// The name of the next that has none
    override func nextKey() -> String { unnamed[unnamed.count - 1] += 1; return "\0\(unnamed[unnamed.count - 1] - 1)" }
    /// Whom the delegate put in the place of another
    private var instead: [ObjectIdentifier: NSObject] = [:]
    private func replaced(_ o: NSObject) -> NSObject? {
        if let new = instead[ObjectIdentifier(o)] { return new is NSNull && !(o is NSNull) ? nil : new }
        var new: NSObject? = o.replacementObject(for: self) as? NSObject
        if let delegate, let one = new { new = delegate.archiver(self, willEncode: one).flatMap { ($0 as? any OptionalValue)?.inner ?? $0 }.flatMap(boxed) }
        if new !== o { delegate?.archiver(self, willReplace: o, with: new); instead[ObjectIdentifier(o)] = new ?? NSNull(); kept.append(o); if let new { kept.append(new) } }
        return new
    }
    private func className(for c: AnyClass) -> String { names[ObjectIdentifier(c)] ?? NSKeyedArchiver.names[ObjectIdentifier(c)] ?? NSStringFromClass(c) }
    private func classID(_ o: NSObject) -> ArchiveID {
        // What is ours alone goes by the name of what Apple has.
        let own: AnyClass = o.classForKeyedArchiver ?? type(of: o)
        var all: [String] = [], c: AnyClass? = own
        while let k = c { all.append(className(for: k)); c = _native_superclass(k) }
        if let at = classes[all[0]] { return ArchiveID(index: at) }
        classes[all[0]] = objects.count
        // One that was given another name says nothing of those that it comes from.
        let named = names[ObjectIdentifier(own)] ?? NSKeyedArchiver.names[ObjectIdentifier(own)]
        var about = (named == nil ? ["$classname": all[0], "$classes": all] : ["$classname": all[0]]) as [String: Any]
        if let others = (own as? NSObject.Type)?.classFallbacksForKeyedArchiver(), !others.isEmpty { about["$classhints"] = others }
        objects.append(about)
        return ArchiveID(index: objects.count - 1)
    }
    private func add(_ v: Any?) -> ArchiveID {
        guard let v = (v as? any OptionalValue)?.inner ?? v else { return ArchiveID(index: 0) }
        if delegate == nil, let s = v as? String { return text(s) }
        if let a = v as? [Any], !(v is NSArray) { return listed(a, "NS.objects", NSArray()) }
        // Who was asked for once isn't asked again: short texts are one and the same object on a phone.
        if let s = v as? String, let at = asked[s] { return at }
        if let o = v as? NSObject, !(o is NSString), let at = known[ObjectIdentifier(instead[ObjectIdentifier(o)] ?? o)] { return ArchiveID(index: at) }
        guard let given = boxed(v) else { fail(v); return ArchiveID(index: 0) }
        guard let o = replaced(given) else { return ArchiveID(index: 0) }
        defer { delegate?.archiver(self, didEncode: o) }
        if let s = o as? NSString, !(s is NSMutableString) { let at = text(s as String); if let s = v as? String, s.utf16.count < 12 { asked[s] = at }; return at }
        if let at = known[ObjectIdentifier(o)] { return ArchiveID(index: at) }
        if let n = o as? NSNumber, !(n is NSDecimalNumber) { objects.append(n); return ArchiveID(index: objects.count - 1) }
        if let d = o as? NSData, !(d is NSMutableData) { known[ObjectIdentifier(o)] = objects.count; kept.append(o); objects.append(Data(referencing: d)); return ArchiveID(index: objects.count - 1) }
        guard let c = o as? any NSCoding, !secure || o is any NSSecureCoding else { fail(o); return ArchiveID(index: 0) }
        let at = objects.count
        known[ObjectIdentifier(o)] = at; kept.append(o)
        objects.append("")
        open.append([:]); unnamed.append(0)
        c.encode(with: self)
        unnamed.removeLast()
        var fields = open.removeLast()
        fields["$class"] = classID(o)
        objects[at] = fields
        return ArchiveID(index: at)
    }
    private var asked: [String: ArchiveID] = [:]
    private func text(_ s: String) -> ArchiveID { if let at = texts[s] { return ArchiveID(index: at) }; texts[s] = objects.count; objects.append(s); return ArchiveID(index: objects.count - 1) }
    private func listed(_ a: [Any], _ k: String, _ of: NSObject) -> ArchiveID {
        let at = objects.count
        objects.append("")
        let inside = a.map { add($0) as Any }
        objects[at] = [k: inside, "$class": classID(of)] as [String: Any]
        return ArchiveID(index: at)
    }
    private func fail(_ v: Any) { if failed == nil { failed = CocoaError(.coderInvalidValue, userInfo: [NSDebugDescriptionErrorKey: "This decoder will only decode classes that adopt NSSecureCoding. Class '\(Foundation.className(type(of: v)))' does not adopt it."]) } }

    open override func encode(_ v: Any?, forKey k: String) { put(add(v), k) }
    open override func encode(_ v: Bool, forKey k: String) { put(NSNumber(value: v), k) }
    open override func encode(_ v: Int, forKey k: String) { put(NSNumber(value: v), k) }
    open override func encode(_ v: Int32, forKey k: String) { put(NSNumber(value: v), k) }
    open override func encode(_ v: Int64, forKey k: String) { put(NSNumber(value: v), k) }
    open override func encode(_ v: Double, forKey k: String) { put(NSNumber(value: v), k) }
    open override func encode(_ v: Float, forKey k: String) { put(NSNumber(value: v), k) }
    override func encodeObjects(_ all: [Any], _ k: String) { put(all.map { add($0) }, k) }
    override func encodeBytes(_ d: Data, _ k: String) { put(d, k) }
    open func encodeEncodable<T: Encodable>(_ v: T, forKey k: String) throws { put(try PropertyListEncoder().encode(v), k) }
}

open class NSKeyedUnarchiver: NSCoder {
    private let objects: [Any], top: [String: Any]
    private var made: [Int: Any] = [:], open: [[String: Any]] = [], secure = true, allowed: [[AnyClass]] = [], named: [String: AnyClass] = [:], failed: (any Error)?
    nonisolated(unsafe) private static var named: [String: AnyClass] = [:]
    /// Who knows better of which class an object is to be, from what is in it: Xcode's editor for scenes keeps the names of an app's own classes there.
    public var _chooses: ((AnyClass, NSCoder) -> AnyClass?)?
    open weak var delegate: (any NSKeyedUnarchiverDelegate)?
    open override var allowsKeyedCoding: Bool { true }
    open override var requiresSecureCoding: Bool { get { secure } set { secure = newValue } }
    open override var error: (any Error)? { failed }
    private var policy = DecodingFailurePolicy.setErrorAndReturn
    open override var decodingFailurePolicy: DecodingFailurePolicy { get { policy } set { policy = newValue } }
    open override var allowedClasses: [AnyClass]? { allowed.last }

    private static func bad(_ s: String) -> any Error { CocoaError(.coderReadCorrupt, userInfo: [NSDebugDescriptionErrorKey: s]) }
    public init(forReadingFrom data: Data) throws {
        guard let d = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any], (d["$archiver"] as? String)?.hasSuffix("KeyedArchiver") == true, let o = d["$objects"] as? [Any], let t = d["$top"] as? [String: Any] else {
            let head = (0..<8).map { "0x" + String($0 < data.count ? data[data.startIndex + $0] : 0, radix: 16) }.joined(separator: ", ")
            if data.isEmpty { throw NSKeyedUnarchiver.bad("*** -[NSKeyedUnarchiver _initForReadingFromData:error:throwLegacyExceptions:]: data is empty; did you forget to send -finishEncoding to the NSKeyedArchiver?") }
            throw NSKeyedUnarchiver.bad("*** -[NSKeyedUnarchiver _initForReadingFromData:error:throwLegacyExceptions:]: incomprehensible archive (\(head))")
        }
        (objects, top) = (o, t)
    }
    open func setClass(_ c: AnyClass?, forClassName n: String) { named[n] = c }
    open class func setClass(_ c: AnyClass?, forClassName n: String) { named[n] = c }
    private var done = false
    open func finishDecoding() { if done { return }; delegate?.unarchiverWillFinish(self); done = true; delegate?.unarchiverDidFinish(self) }
    open class func `class`(forClassName n: String) -> AnyClass? { named[n] }
    open func `class`(forClassName n: String) -> AnyClass? { named[n] }

    open class func unarchivedObject<T: NSObject & NSCoding>(ofClass c: T.Type, from data: Data) throws -> T? { try unarchivedObject(ofClasses: [c], from: data) as? T }
    open class func unarchivedObject(ofClasses all: [AnyClass], from data: Data) throws -> Any? {
        let u = try NSKeyedUnarchiver(forReadingFrom: data)
        let v = u.decodeObject(of: all, forKey: NSKeyedArchiveRootObjectKey)
        if let e = u.failed { throw e }
        return v
    }
    open class func unarchivedArrayOfObjects<T: NSObject & NSCoding>(ofClass c: T.Type, from data: Data) throws -> [T]? { try unarchivedObject(ofClasses: [NSArray.self, c], from: data) as? [T] }
    open class func unarchivedDictionary<K: NSObject & NSCoding & NSCopying, V: NSObject & NSCoding>(ofKeyClass k: K.Type, objectClass v: V.Type, from data: Data) throws -> [K: V]? { try unarchivedObject(ofClasses: [NSDictionary.self, k, v], from: data) as? [K: V] }
    open class func unarchiveTopLevelObjectWithData(_ data: Data) throws -> Any? {
        let u = try NSKeyedUnarchiver(forReadingFrom: data)
        u.secure = false
        let v = u.decodeObject(forKey: NSKeyedArchiveRootObjectKey)
        if let e = u.failed { throw e }
        return v
    }
    open class func unarchiveObject(with data: Data) -> Any? { try? unarchiveTopLevelObjectWithData(data) }

    private var unnamed = [0]
    override func nextKey() -> String { unnamed[unnamed.count - 1] += 1; return "\0\(unnamed[unnamed.count - 1] - 1)" }
    private func value(_ k: String) -> Any? { let k = Self.written(k); return open.isEmpty ? top[k] : open[open.count - 1][k] }
    private func object(_ n: Int) -> Any? {
        if n == 0 { return nil }
        if let v = made[n] { return v }
        guard n < objects.count else { return nil }
        let v = objects[n]
        guard let d = v as? [String: Any], let id = (d["$class"] as? ArchiveID)?.index, id < objects.count, let of = objects[id] as? [String: Any], let name = of["$classname"] as? String else { let o = delegate == nil ? v : heard(boxed(v)).map(unboxed); made[n] = o; return o }
        let all = [name] + (of["$classhints"] as? [String] ?? []) + (of["$classes"] as? [String] ?? []).dropFirst()
        guard let type = all.lazy.compactMap({ self.type($0) }).first ?? delegate?.unarchiver(self, cannotDecodeObjectOfClassName: name, originalClasses: all) else { fail("cannot decode object of class (\(name)) for key (\(NSKeyedArchiveRootObjectKey)); the class may be defined in source code or a library that is not linked"); return nil }
        if secure, let allowed = allowed.last, !allowed.contains(where: { NSKeyedUnarchiver.isKind(type, of: $0) }), !NSKeyedUnarchiver.plain.contains(where: { $0 == type }) {
            fail("value for key 'root' was of unexpected class '\(name)'. Allowed classes are '{(\n\(allowed.map { "    '\(className($0))'" }.joined(separator: ",\n"))\n)}'."); return nil
        }
        open.append(d); unnamed.append(0)
        defer { open.removeLast(); unnamed.removeLast() }
        guard let coding = (_chooses?(type, self) ?? type) as? any NSCoding.Type else { fail("class '\(name)' does not adopt NSCoding"); return nil }
        var o = coding.init(coder: self) as? NSObject
        if let first = o {
            let new = heard(first.awakeAfter(using: self) as? NSObject)
            if let new, new !== first { delegate?.unarchiver(self, willReplace: first, with: new) }
            o = new
        }
        let plain = o.map(unboxed)
        made[n] = plain
        return plain
    }
    /// What the delegate makes of it
    private func heard(_ o: NSObject?) -> NSObject? { guard let delegate else { return o }; return delegate.unarchiver(self, didDecode: o).flatMap { ($0 as? any OptionalValue)?.inner ?? $0 }.flatMap(boxed) }
    private static let plain: [AnyClass] = [NSString.self, NSNumber.self, NSNull.self]
    static func isKind(_ a: AnyClass, of b: AnyClass) -> Bool { var c: AnyClass? = a; while let k = c { if k == b { return true }; c = _native_superclass(k) }; return false }
    private func type(_ name: String) -> AnyClass? {
        if let c = named[name] ?? NSKeyedUnarchiver.named[name] { return c }
        if let c = NSKeyedUnarchiver.own.first(where: { className($0) == name }) { return c }
        if let c = allowed.last?.first(where: { NSStringFromClass($0) == name }) { return c }
        let c: AnyClass? = _classNamed(name)
        return (c as? NSObject.Type)?.classForKeyedUnarchiver() ?? c
    }
    private static let own: [AnyClass] = [NSString.self, NSMutableString.self, NSArray.self, NSMutableArray.self, NSDictionary.self, NSMutableDictionary.self, NSSet.self, NSMutableSet.self, NSData.self, NSMutableData.self, NSDate.self, NSNumber.self, NSDecimalNumber.self, NSURL.self, NSUUID.self, NSNull.self, NSValue.self, NSError.self]
    private func fail(_ s: String) { if failed == nil { failed = NSKeyedUnarchiver.bad(s) } }
    private func resolved(_ v: Any?) -> Any? {
        if let id = v as? ArchiveID { return object(id.index) }
        if let a = v as? [Any] { return a.map { resolved($0) ?? NSNull() } }
        return v
    }

    open override func containsValue(forKey k: String) -> Bool { value(k) != nil }
    open override func decodeObject(forKey k: String) -> Any? { resolved(value(k)) }
    open override func decodeObject(of all: [AnyClass]?, forKey k: String) -> Any? {
        if let all { allowed.append(all) }
        defer { if all != nil { allowed.removeLast() } }
        return resolved(value(k))
    }
    open override func decodeObject<T: NSObject & NSCoding>(of c: T.Type, forKey k: String) -> T? { decodeObject(of: [c], forKey: k) as? T }
    open override func failWithError(_ e: any Error) { if failed == nil { failed = e } }
    open func decodeDecodable<T: Decodable>(_ type: T.Type, forKey k: String) -> T? { (value(k) as? Data).flatMap { try? PropertyListDecoder().decode(type, from: $0) } }
}
