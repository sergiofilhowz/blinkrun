@_exported import Native

// What every class of Apple's has in common. There is no Objective-C: an object is a Swift one, and what it bridges to is in Bridge.swift.

public protocol NSObjectProtocol: AnyObject {
    func isEqual(_ object: Any?) -> Bool
    var hash: Int { get }
    func `self`() -> Self
    func isProxy() -> Bool
    func isKind(of type: AnyClass) -> Bool
    func isMember(of type: AnyClass) -> Bool
    func responds(to selector: Selector!) -> Bool
    var description: String { get }
    var debugDescription: String { get }
}
extension NSObjectProtocol {
    public var debugDescription: String { description }
}

public struct NSZone: Sendable { public init() {} }

public protocol NSCopying { func copy(with zone: NSZone?) -> Any }
extension NSCopying { public func copy() -> Any { copy(with: nil) } }
public protocol NSMutableCopying { func mutableCopy(with zone: NSZone?) -> Any }
extension NSMutableCopying { public func mutableCopy() -> Any { mutableCopy(with: nil) } }

/// The name that the runtime of Objective-C has for a class.
func className(_ type: Any.Type) -> String {
    let given = _objcClass(type)
    return given.isEmpty ? _nameInside(String(reflecting: type)) : given
}
public func NSStringFromClass(_ type: AnyClass) -> String { className(type) }

open class NSObject: NSObjectProtocol, Equatable, Hashable, CustomStringConvertible, CustomDebugStringConvertible {
    public init() {}

    open func isEqual(_ object: Any?) -> Bool {
        guard let object = object as? NSObject else { return false }
        return self === object
    }
    open var hash: Int { Int(bitPattern: UInt(bitPattern: ObjectIdentifier(self)) >> 4) }
    open var description: String { "<\(className(type(of: self))): 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))>" }
    open var debugDescription: String { description }

    open func copy() -> Any { (self as? NSCopying)?.copy(with: nil) ?? Selector("copyWithZone:").unknown(to: self) }
    open func mutableCopy() -> Any { (self as? NSMutableCopying)?.mutableCopy(with: nil) ?? Selector("mutableCopyWithZone:").unknown(to: self) }

    public func `self`() -> Self { self }
    open func isProxy() -> Bool { false }
    open func isKind(of type: AnyClass) -> Bool { Self.isSubclass(of: type) }
    open func isMember(of type: AnyClass) -> Bool { Swift.type(of: self) == type }
    open class func isSubclass(of type: AnyClass) -> Bool {
        var at: AnyClass? = self
        while let one = at { if one == type { return true }; at = _native_superclass(one) }
        return false
    }
    open class func superclass() -> AnyClass? { _native_superclass(self) }
    open var superclass: AnyClass? { _native_superclass(Swift.type(of: self)) }
    open class func description() -> String { className(self) }
    open class func initialize() {}

    // By name: `Runtime.swift` has how.
    open func responds(to selector: Selector!) -> Bool { _message(self, selector.name, 0) != nil }
    /// Who is asked for what this one hasn't
    open func forwardingTarget(for selector: Selector!) -> Any? { nil }
    open class func responds(to selector: Selector!) -> Bool { _classMessage(self, selector.name) != nil }
    /// What a class itself has: `sharedApplication` of a `UIApplication` that only an app may ask for
    @discardableResult open class func perform(_ selector: Selector!, with a: Any? = nil, with b: Any? = nil) -> Unmanaged<AnyObject>! {
        guard let call = _classMessage(self, selector.name) else { _raise(.invalidArgumentException, "+[\(className(self)) \(selector.name)]: unrecognized selector sent to class \(Unmanaged.passUnretained(self as AnyObject).toOpaque())") }
        return call(self, a, b).map { let one = $0 as AnyObject; _Lent.add(one); return Unmanaged.passUnretained(one) }
    }
    open func doesNotRecognizeSelector(_ selector: Selector!) { selector.unknown(to: self) }
    /// The code of a method, or what says that there is none
    open func method(for selector: Selector!) -> IMP! { class_getMethodImplementation(type(of: self), selector) }
    open class func instanceMethod(for selector: Selector!) -> IMP! { class_getMethodImplementation(self, selector) }
    open class func resolveInstanceMethod(_ selector: Selector!) -> Bool { false }
    open class func resolveClassMethod(_ selector: Selector!) -> Bool { false }
    open class func load() {}
    open class func version() -> Int { _versions[ObjectIdentifier(self)] ?? 0 }
    open class func setVersion(_ n: Int) { _versions[ObjectIdentifier(self)] = n }
    open class func debugDescription() -> String { description() }
    open class func hash() -> Int { ObjectIdentifier(self).hashValue }
    /// A class is an object as well: `UIApplication.value(forKeyPath: "sharedApplication.delegate")`.
    open class func value(forKey key: String) -> Any? {
        guard let call = _classMessage(self, key) else { _raise(NSExceptionName("NSUnknownKeyException"), "[<\(className(self)) \(Unmanaged.passUnretained(self as AnyObject).toOpaque())> valueForUndefinedKey:]: this class is not key value coding-compliant for the key \(key).") }
        return call(self, nil, nil).map { $0 as AnyObject }
    }
    open class func value(forKeyPath path: String) -> Any? {
        guard let dot = path.firstIndex(of: ".") else { return value(forKey: path) }
        return (value(forKey: String(path[..<dot])) as? NSObject)?.value(forKeyPath: String(path[path.index(after: dot)...]))
    }
    open class func instancesRespond(to selector: Selector!) -> Bool { _answers(self, selector.name) }
    open func value(forKey key: String) -> Any? {
        if key == "self" { return self }
        guard let read = _reader(key) else { return _counted(key) ?? value(forUndefinedKey: key) }
        return read(self, nil, nil).map { $0 as AnyObject }
    }
    /// Who watches the key hears of it, also if it isn't `dynamic`.
    open func setValue(_ value: Any?, forKey key: String) {
        guard let set = _writer(key) else { return setValue(value, forUndefinedKey: key) }
        if value == nil, _isNumber(key) { return setNilValueForKey(key) }
        let value = (value as? NSNumber).map { Self.fit($0, _message(self, key, 1)?(self, nil, nil)) } ?? value
        if !KeyWatchers.all.isEmpty { KeyWatchers.set(self, key, true); defer { KeyWatchers.set(self, key, false) }; _ = set(self, value, nil) } else { _ = set(self, value, nil) }
    }
    /// A number is cut to the kind that the variable has.
    private static func fit(_ n: NSNumber, _ now: Any?) -> Any {
        if now is NSNumber, type(of: now!) is AnyClass { return n }
        switch now {
        case is CGFloat: return CGFloat(n.doubleValue)
        case is Double: return n.doubleValue
        case is Float: return n.floatValue
        case is Bool: return n.boolValue
        case is Int: return n.intValue
        case is Int32: return n.int32Value
        case is Int64: return n.int64Value
        case is Int16: return n.int16Value
        case is Int8: return n.int8Value
        case is UInt: return n.uintValue
        case is UInt32: return n.uint32Value
        case is UInt64: return n.uint64Value
        case is UInt16: return n.uint16Value
        case is UInt8: return n.uint8Value
        default: return n
        }
    }
    open func value(forKeyPath path: String) -> Any? {
        guard let dot = path.firstIndex(of: ".") else { return value(forKey: path) }
        return (value(forKey: String(path[..<dot])) as? NSObject)?.value(forKeyPath: String(path[path.index(after: dot)...]))
    }
    open func setValue(_ value: Any?, forKeyPath path: String) {
        guard let dot = path.lastIndex(of: ".") else { return setValue(value, forKey: path) }
        (self.value(forKeyPath: String(path[..<dot])) as? NSObject)?.setValue(value, forKey: String(path[path.index(after: dot)...]))
    }
    open func value(forUndefinedKey key: String) -> Any? { _raise(NSExceptionName("NSUnknownKeyException"), "[<\(className(type(of: self))) \(Unmanaged.passUnretained(self).toOpaque())> valueForUndefinedKey:]: this class is not key value coding-compliant for the key \(key).") }
    open func setValue(_ value: Any?, forUndefinedKey key: String) { _raise(NSExceptionName("NSUnknownKeyException"), "[<\(className(type(of: self))) \(Unmanaged.passUnretained(self).toOpaque())> setValue:forUndefinedKey:]: this class is not key value coding-compliant for the key \(key).") }
    /// Who has a number or a structure there may say what nothing is for it.
    open func setNilValueForKey(_ key: String) { _raise(.invalidArgumentException, "[<\(className(type(of: self))) \(Unmanaged.passUnretained(self).toOpaque())> setNilValueForKey]: could not set nil as the value for the key \(key).") }
    /// Asks the object's own `validateKey(_:)`, if it has one, which may put another value in the place or throw.
    open func validateValue(_ value: AutoreleasingUnsafeMutablePointer<AnyObject?>, forKey key: String) throws { _ = try _messageTrying(self, "validate\(_capital(key)):error:")?(self, value, nil) }
    open func validateValue(_ value: AutoreleasingUnsafeMutablePointer<AnyObject?>, forKeyPath path: String) throws {
        guard let dot = path.firstIndex(of: ".") else { return try validateValue(value, forKey: path) }
        try (self.value(forKey: String(path[..<dot])) as? NSObject)?.validateValue(value, forKeyPath: String(path[path.index(after: dot)...]))
    }
    /// Variables of Swift's have no types that Objective-C could read, so nobody finds one that isn't `@objc`, whatever this says.
    open class var accessInstanceVariablesDirectly: Bool { true }
    open func dictionaryWithValues(forKeys keys: [String]) -> [String: Any] { Dictionary(keys.map { ($0, value(forKey: $0) ?? NSNull()) }) { $1 } }
    open func setValuesForKeys(_ all: [String: Any]) { for (k, v) in all { setValue(v is NSNull ? nil : v, forKey: k) } }
    open func mutableArrayValue(forKey key: String) -> NSMutableArray { LiveArray(self, key) }
    open func mutableSetValue(forKey key: String) -> NSMutableSet { LiveSet(self, key) }
    open func mutableOrderedSetValue(forKey key: String) -> NSMutableOrderedSet { LiveOrderedSet(self, key) }
    public final func mutableArrayValue(forKeyPath path: String) -> NSMutableArray { let (o, key) = _last(path); return o.mutableArrayValue(forKey: key) }
    public final func mutableSetValue(forKeyPath path: String) -> NSMutableSet { let (o, key) = _last(path); return o.mutableSetValue(forKey: key) }
    public final func mutableOrderedSetValue(forKeyPath path: String) -> NSMutableOrderedSet { let (o, key) = _last(path); return o.mutableOrderedSetValue(forKey: key) }
    private func _last(_ path: String) -> (NSObject, String) {
        guard let dot = path.lastIndex(of: ".") else { return (self, path) }
        return (value(forKeyPath: String(path[..<dot])) as? NSObject ?? self, String(path[path.index(after: dot)...]))
    }

    // Who watches a key: `Watching.swift` has how.
    /// Something, as long as somebody watches
    open var observationInfo: UnsafeMutableRawPointer? {
        get { KeyWatchers.all[ObjectIdentifier(self)]?.first { $0.object === self }.map { Unmanaged.passUnretained($0).toOpaque() } }
        set { if newValue != observationInfo { unready("observationInfo that an app keeps itself") } }
    }
    open class func keyPathsForValuesAffectingValue(forKey key: String) -> Set<String> { KeyWatchers.affecting(self, key) }
    open class func automaticallyNotifiesObservers(forKey key: String) -> Bool { KeyWatchers.tells(self, key) }
    open func willChangeValue(forKey key: String) { if !KeyWatchers.all.isEmpty { KeyWatchers.will(self, key) } }
    open func didChangeValue(forKey key: String) { if !KeyWatchers.changing.isEmpty { KeyWatchers.did(self, key) } }
    open func willChange(_ kind: NSKeyValueChange, valuesAt places: IndexSet, forKey key: String) { if !KeyWatchers.all.isEmpty { KeyWatchers.will(self, key, kind, places) } }
    open func didChange(_ kind: NSKeyValueChange, valuesAt places: IndexSet, forKey key: String) { if !KeyWatchers.changing.isEmpty { KeyWatchers.did(self, key) } }
    open func willChangeValue(forKey key: String, withSetMutation m: NSKeyValueSetMutationKind, using objects: Set<AnyHashable>) {
        if !KeyWatchers.all.isEmpty { KeyWatchers.will(self, key, m == .union ? .insertion : m == .set ? .replacement : .removal, nil, (m, objects)) }
    }
    open func didChangeValue(forKey key: String, withSetMutation m: NSKeyValueSetMutationKind, using objects: Set<AnyHashable>) { if !KeyWatchers.changing.isEmpty { KeyWatchers.did(self, key) } }
    open func observeValue(forKeyPath path: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {}

    open var classForCoder: AnyClass { type(of: self) }
    open var classForKeyedArchiver: AnyClass? { classForCoder }
    /// Names of classes to read it as where its own is unknown
    open class func classFallbacksForKeyedArchiver() -> [String] { [] }
    /// The class that is made in its place when one is read
    open class func classForKeyedUnarchiver() -> AnyClass { self }
    open func replacementObject(for coder: NSCoder) -> Any? { self }
    /// What takes its place once it was read
    open func awakeAfter(using coder: NSCoder) -> Any? { self }

    /// What an error gives for its recovery does it (see `_Recovery`); others recover from nothing.
    open func attemptRecovery(fromError error: any Error, optionIndex: Int) -> Bool { false }
    open func attemptRecovery(fromError error: any Error, optionIndex: Int, delegate: Any?, didRecoverSelector: Selector?, contextInfo: UnsafeMutableRawPointer?) {
        let done = attemptRecovery(fromError: error, optionIndex: optionIndex)
        if let delegate, let didRecoverSelector { didRecoverSelector.send(to: delegate as AnyObject, done, contextInfo) }
    }
    /// For what may be thrown away it would hold that while somebody uses it, and hand on all that is asked of it.
    open var autoContentAccessingProxy: Any { self is any NSDiscardableContent ? unready("autoContentAccessingProxy, which hands on messages of Objective-C") : self }

    public static func == (a: NSObject, b: NSObject) -> Bool { a === b || a.isEqual(b) }
    public final func hash(into hasher: inout Hasher) { hasher.combine(hash) }
    public final var hashValue: Int { hash }
}

/// What Apple's Swift gives to an object of a class that isn't below NSObject, for who has it as an `AnyObject`. The compiler puts
/// these in the object's place, so they have nothing but it.
struct _EveryObject {
    let it: AnyObject
    var superclass: AnyClass? { _EveryClass(it: type(of: it)).superclass() }
    func isKind(of type: AnyClass) -> Bool { _EveryClass(it: Swift.type(of: it)).isSubclass(of: type) }
    func isMember(of type: AnyClass) -> Bool { Swift.type(of: it) == type }
    func isProxy() -> Bool { false }
    func isEqual(_ object: Any?) -> Bool {
        guard let object = object as AnyObject? else { return false }
        if it === object { return true }
        // By the `==` of the class that says to have one, of which both have to be
        guard let one = it as? any Equatable else { return false }
        var base: AnyClass = type(of: it)
        while let above = _native_superclass(base), above is any Equatable.Type { base = above }
        func same<T: Equatable>(_ one: T) -> Bool { unsafeBitCast(object, to: T.self) == one }
        return _EveryClass(it: type(of: object)).isSubclass(of: base) && same(one)
    }
    var hash: Int { (it as? any Hashable)?.hashValue ?? (it is any Equatable ? 1 : Int(bitPattern: ObjectIdentifier(it))) }
    var description: String { String(reflecting: it) }
    var debugDescription: String { String(reflecting: it) }
    func responds(to selector: Selector!) -> Bool {
        ["superclass", "isKindOfClass:", "isMemberOfClass:", "isProxy", "isEqual:", "hash", "description", "debugDescription", "respondsToSelector:", "conformsToProtocol:", "self", "class"].contains(selector.name) || _message(it, selector.name, 0) != nil
    }
}
struct _EveryClass {
    let it: AnyClass
    func superclass() -> AnyClass? { _native_superclass(it) ?? (it == _SwiftObject.self ? nil : _SwiftObject.self) }
    func isSubclass(of type: AnyClass) -> Bool {
        var at: AnyClass? = it
        while let one = at { if one == type { return true }; at = _native_superclass(one) }
        return type == _SwiftObject.self
    }
    func description() -> String { className(it) }
    func responds(to selector: Selector!) -> Bool { _classMessage(it, selector.name) != nil }
}
/// What is above every class that has none above it, by the name that it has there
@_foreign("_TtCs12_SwiftObject") final class _SwiftObject {}

public protocol NSCoding {
    func encode(with coder: NSCoder)
    init?(coder: NSCoder)
}
public protocol NSSecureCoding: NSCoding { static var supportsSecureCoding: Bool { get } }

public struct ObjCBool: ExpressibleByBooleanLiteral, CustomStringConvertible, Sendable {
    var held: Bool
    public init(_ value: Bool) { held = value }
    public init(booleanLiteral value: Bool) { held = value }
    public var boolValue: Bool { held }
    public var description: String { held.description }
}
extension ObjCBool: CustomReflectable { public var customMirror: Mirror { Mirror(reflecting: held) } }

@discardableResult public func autoreleasepool<T>(invoking body: () throws -> T) rethrows -> T {
    let n = _Lent.count
    defer { _Lent.keepFirst(n) }
    return try body()
}

open class NSNull: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// There is one only: whoever makes another is given `_nullObject()`.
    public override init() {}
    fileprivate init(only: Void) {}
    public required init?(coder: NSCoder) {}
    public func encode(with coder: NSCoder) {}
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ object: Any?) -> Bool { object is NSNull }
    open override var hash: Int { 0 }
    open override var description: String { "<null>" }
}

/// What a `nil` is as an object
private let null = NSNull(only: ())
func _nullObject() -> AnyObject { null }

/// Whether the two are one and the same object, of whatever class.
func isOne(_ a: Any, _ b: Any) -> Bool { type(of: a) is AnyClass && type(of: b) is AnyClass && a as AnyObject === b as AnyObject }

/// A Swift value that no class of Apple's stands for, where only an object will do.
final class SwiftValue: NSObject, NSCopying {
    let held: Any
    init(_ value: Any) { held = value }
    func copy(with zone: NSZone?) -> Any { self }
    override func isEqual(_ object: Any?) -> Bool {
        let other = (object as? SwiftValue)?.held ?? object
        guard let a = held as? AnyHashable, let b = other as? AnyHashable else { return self === object as AnyObject? || other.map { isOne(held, $0) } ?? false }
        return a == b
    }
    override var hash: Int { (held as? AnyHashable)?.hashValue ?? (type(of: held) is AnyClass ? ObjectIdentifier(held as AnyObject).hashValue : super.hash) }
    override var description: String { String(reflecting: held) }
}

// MARK: Values in an object

public typealias NSInteger = Int
public typealias NSPoint = CGPoint
public typealias NSSize = CGSize
public typealias NSRect = CGRect
public typealias NSPointPointer = UnsafeMutablePointer<NSPoint>
public typealias NSSizePointer = UnsafeMutablePointer<NSSize>
public typealias NSRectPointer = UnsafeMutablePointer<NSRect>

func cString(_ s: StaticString) -> UnsafePointer<Int8> { UnsafeRawPointer(s.utf8Start).assumingMemoryBound(to: Int8.self) }

open class NSValue: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// A range, a point, a size, a rectangle or whatever else a module of ours puts there.
    public let held: Any
    public init(holding value: Any) { held = value }
    public required init(bytes p: UnsafeRawPointer, objCType type: UnsafePointer<Int8>) {
        switch String(cString: type) {
        case "{_NSRange=QQ}": held = p.loadUnaligned(as: NSRange.self)
        case "{CGPoint=dd}": held = p.loadUnaligned(as: CGPoint.self)
        case "{CGSize=dd}": held = p.loadUnaligned(as: CGSize.self)
        case "{CGRect={CGPoint=dd}{CGSize=dd}}": held = p.loadUnaligned(as: CGRect.self)
        case let t where t.hasPrefix("^") || t == "*": held = p.loadUnaligned(as: UInt.self)
        case let t where t.count == 1 && "cCsSiIlLqQfdB".contains(t): held = NSNumber(bytes: p, objCType: type)
        case let t: unready("NSValue(bytes:objCType: \"\(t)\")")
        }
    }
    public convenience init(_ p: UnsafeRawPointer, withObjCType type: UnsafePointer<Int8>) { self.init(bytes: p, objCType: type) }
    public required init?(coder: NSCoder) {
        switch coder.decodeInteger(forKey: "NS.special") {
        case 1: held = coder.decodeCGPoint(forKey: "NS.pointval")
        case 2: held = coder.decodeCGSize(forKey: "NS.sizeval")
        case 3: held = coder.decodeCGRect(forKey: "NS.rectval")
        case 4: held = NSRange(location: coder.decodeInteger(forKey: "NS.rangeval.location"), length: coder.decodeInteger(forKey: "NS.rangeval.length"))
        default: unready("an NSValue of this kind from an archive")
        }
    }
    public func encode(with coder: NSCoder) {
        switch held {
        case let p as CGPoint: coder.encode(1, forKey: "NS.special"); coder.encode(p, forKey: "NS.pointval")
        case let s as CGSize: coder.encode(2, forKey: "NS.special"); coder.encode(s, forKey: "NS.sizeval")
        case let r as CGRect: coder.encode(3, forKey: "NS.special"); coder.encode(r, forKey: "NS.rectval")
        case let range as NSRange:
            coder.encode(4, forKey: "NS.special")
            coder.encode(range.location, forKey: "NS.rangeval.location")
            coder.encode(range.length, forKey: "NS.rangeval.length")
        default: unready("an NSValue of this kind in an archive")
        }
    }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }

    public convenience init(range: NSRange) { self.init(holding: range) }
    public convenience init(point: NSPoint) { self.init(holding: point) }
    public convenience init(size: NSSize) { self.init(holding: size) }
    public convenience init(rect: NSRect) { self.init(holding: rect) }
    public convenience init(pointer: UnsafeRawPointer?) { self.init(holding: UInt(bitPattern: pointer)) }
    public convenience init(nonretainedObject object: Any?) { self.init(holding: (object as AnyObject?).map { Unowned($0) } as Any) }

    public var rangeValue: NSRange { held as? NSRange ?? NSRange() }
    public var pointValue: NSPoint { held as? CGPoint ?? .zero }
    public var sizeValue: NSSize { held as? CGSize ?? .zero }
    public var rectValue: NSRect { held as? CGRect ?? .zero }
    public var pointerValue: UnsafeMutableRawPointer? { UnsafeMutableRawPointer(bitPattern: held as? UInt ?? 0) }
    public var nonretainedObjectValue: Any? { (held as? Unowned)?.object }

    struct Unowned: Hashable {
        unowned let object: AnyObject
        init(_ object: AnyObject) { self.object = object }
        static func == (a: Unowned, b: Unowned) -> Bool { a.object === b.object }
        func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(object)) }
    }

    open var objCType: UnsafePointer<Int8> {
        switch held {
        case is NSRange: return cString("{_NSRange=QQ}")
        case is CGPoint: return cString("{CGPoint=dd}")
        case is CGSize: return cString("{CGSize=dd}")
        case is CGRect: return cString("{CGRect={CGPoint=dd}{CGSize=dd}}")
        case let n as NSNumber: return n.objCType
        default: return cString("^v")
        }
    }
    open func getValue(_ to: UnsafeMutableRawPointer) {
        switch held {
        case let v as NSRange: to.storeBytes(of: v, as: NSRange.self)
        case let v as CGPoint: to.storeBytes(of: v, as: CGPoint.self)
        case let v as CGSize: to.storeBytes(of: v, as: CGSize.self)
        case let v as CGRect: to.storeBytes(of: v, as: CGRect.self)
        case let v as UInt: to.storeBytes(of: v, as: UInt.self)
        case let n as NSNumber: n.getValue(to)
        default: unready("getValue of \(type(of: held))")
        }
    }
    open override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? NSValue, other !== self else { return self === object as AnyObject? }
        if let a = held as? AnyHashable, let b = other.held as? AnyHashable { return a == b }
        if type(of: held) is AnyClass { return isOne(held, other.held) }
        return _openExistential(held) { isSame($0, other.held) }
    }
    /// What no `==` is known of is the same where its bytes are.
    private func isSame<T>(_ a: T, _ b: Any) -> Bool {
        guard let b = b as? T else { return false }
        return withUnsafeBytes(of: a) { a in withUnsafeBytes(of: b) { memcmp(a.baseAddress!, $0.baseAddress!, a.count) == 0 } }
    }
    open override var hash: Int { (held as? AnyHashable)?.hashValue ?? 0 }
    open override var description: String {
        switch held {
        case let v as NSRange: return "NSRange: {\(v.location), \(v.length)}"
        case let v as any _Structure:
            guard let all = v._numbers else { return "\(v)" }
            return "\(v is CGPoint ? "NSPoint" : v is CGSize ? "NSSize" : v is CGRect ? "NSRect" : "\(type(of: v))"): \(all)"
        default: return "\(held)"
        }
    }
}

/// As `%.17g` with no more digits than are needed: 1 and not 1.0.
func plainNumber(_ v: Double) -> String {
    if v == v.rounded(), abs(v) < 1e15 { return v == 0 && v.sign == .minus ? "-0" : String(Int64(v)) }
    if v.isNaN { return "nan" }
    if v.isInfinite { return v < 0 ? "-inf" : "inf" }
    return v.description
}

// MARK: Numbers in an object

/// There is one true and one false, and programs ask with `===` whether a number is one of them.
protocol OneOfTwo: AnyObject {}
extension OneOfTwo { init(_ one: Self) { self = one } }

open class NSNumber: NSValue, OneOfTwo, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral, ExpressibleByBooleanLiteral, Comparable, @unchecked Sendable {
    /// Objective-C's letters: B bool, c s i q whole ones, C S I Q those without a sign, f d real ones, D a Decimal.
    let kind: UInt8
    let bits: UInt64

    init(kind: Character, bits: UInt64) {
        (self.kind, self.bits) = (kind.asciiValue!, bits)
        super.init(holding: ())
    }
    init(decimal: Decimal) {
        (kind, bits) = (68, 0)
        super.init(holding: decimal)
    }
    /// Apple's gives no object, where the type says that there is one.
    public convenience init() { unready("NSNumber() without a value") }
    static let (yes, no) = (NSNumber(kind: "B", bits: 1), NSNumber(kind: "B", bits: 0))
    public convenience init(value: Bool) {
        if Self.self == NSNumber.self { self.init(unsafeDowncast(value ? NSNumber.yes : NSNumber.no, to: Self.self)) } else { self.init(kind: "B", bits: value ? 1 : 0) }
    }
    public convenience init(value: Int8) { self.init(kind: "c", bits: UInt64(bitPattern: Int64(value))) }
    public convenience init(value: UInt8) { self.init(kind: "C", bits: UInt64(value)) }
    public convenience init(value: Int16) { self.init(kind: "s", bits: UInt64(bitPattern: Int64(value))) }
    public convenience init(value: UInt16) { self.init(kind: "S", bits: UInt64(value)) }
    public convenience init(value: Int32) { self.init(kind: "i", bits: UInt64(bitPattern: Int64(value))) }
    public convenience init(value: UInt32) { self.init(kind: "I", bits: UInt64(value)) }
    public convenience init(value: Int) { self.init(kind: "q", bits: UInt64(bitPattern: Int64(value))) }
    public convenience init(value: UInt) { self.init(kind: "Q", bits: UInt64(value)) }
    public convenience init(value: Int64) { self.init(kind: "q", bits: UInt64(bitPattern: value)) }
    public convenience init(value: UInt64) { self.init(kind: "Q", bits: value) }
    public convenience init(value: Float) { self.init(kind: "f", bits: Double(value).bitPattern) }
    public convenience init(value: Double) { self.init(kind: "d", bits: value.bitPattern) }
    public convenience init(value: CGFloat) { self.init(value: Double(value)) }
    // (`[1].map(NSNumber.init)` means `init(value:)`.)
    @_disfavoredOverload public required convenience init(integerLiteral value: Int) { self.init(value: value) }
    @_disfavoredOverload public required convenience init(floatLiteral value: Double) { self.init(value: value) }
    @_disfavoredOverload public required convenience init(booleanLiteral value: Bool) { self.init(value: value) }
    public required convenience init(bytes: UnsafeRawPointer, objCType type: UnsafePointer<Int8>) {
        switch UInt8(bitPattern: type.pointee) {
        case 66: self.init(value: bytes.load(as: UInt8.self) != 0)
        case 99: self.init(value: bytes.load(as: Int8.self))
        case 67: self.init(value: bytes.load(as: UInt8.self))
        case 115: self.init(value: bytes.loadUnaligned(as: Int16.self))
        case 83: self.init(value: bytes.loadUnaligned(as: UInt16.self))
        case 105: self.init(value: bytes.loadUnaligned(as: Int32.self))
        case 73: self.init(value: bytes.loadUnaligned(as: UInt32.self))
        case 113, 108: self.init(value: bytes.loadUnaligned(as: Int64.self))
        case 81, 76: self.init(value: bytes.loadUnaligned(as: UInt64.self))
        case 102: self.init(value: bytes.loadUnaligned(as: Float.self))
        case 100: self.init(value: bytes.loadUnaligned(as: Double.self))
        default: unready("a number of this Objective-C type")
        }
    }
    public required convenience init?(coder: NSCoder) {
        if coder.containsValue(forKey: "NS.boolval") { self.init(value: coder.decodeBool(forKey: "NS.boolval")) }
        else if coder.containsValue(forKey: "NS.intval") { self.init(value: coder.decodeInt64(forKey: "NS.intval")) }
        else if coder.containsValue(forKey: "NS.dblval") { self.init(value: coder.decodeDouble(forKey: "NS.dblval")) }
        else { return nil }
    }
    public override func encode(with coder: NSCoder) {
        if isBool { coder.encode(boolValue, forKey: "NS.boolval") } else if isReal { coder.encode(doubleValue, forKey: "NS.dblval") } else { coder.encode(int64Value, forKey: "NS.intval") }
    }

    public var isBool: Bool { kind == 66 }
    public var isReal: Bool { kind == 100 || kind == 102 }
    public var isDecimal: Bool { kind == 68 }
    var hasSign: Bool { kind == 99 || kind == 115 || kind == 105 || kind == 113 }
    var real: Double { Double(bitPattern: bits) }
    var decimal: Decimal { held as? Decimal ?? 0 }

    /// The value as Swift has it.
    var value: Any {
        switch kind {
        case 66: return bits != 0
        case 100, 102: return real
        case 68: return decimal
        case 81 where bits > UInt64(Int64.max): return bits
        default: return Int(truncatingIfNeeded: bits)
        }
    }

    public var int64Value: Int64 {
        if isReal { return real.isNaN ? 0 : real >= 0x1p63 ? .max : real <= -0x1p63 ? .min : Int64(real) }
        return isDecimal ? decimal.int64 : Int64(bitPattern: bits)
    }
    public var uint64Value: UInt64 {
        // By way of 128 bits: of what is too large the lower half stays, and below zero all bits are set.
        if isReal { return real.isNaN ? 0 : real <= -1 || real.isInfinite ? .max : real < 0 ? 0 : UInt64(real.truncatingRemainder(dividingBy: 0x1p64)) }
        return isDecimal ? decimal.uint64 : bits
    }
    public var intValue: Int { Int(int64Value) }
    public var uintValue: UInt { UInt(uint64Value) }
    public var int32Value: Int32 { Int32(truncatingIfNeeded: int64Value) }
    public var uint32Value: UInt32 { UInt32(truncatingIfNeeded: int64Value) }
    public var int16Value: Int16 { Int16(truncatingIfNeeded: int64Value) }
    public var uint16Value: UInt16 { UInt16(truncatingIfNeeded: int64Value) }
    public var int8Value: Int8 { Int8(truncatingIfNeeded: int64Value) }
    public var uint8Value: UInt8 { UInt8(truncatingIfNeeded: int64Value) }
    public var doubleValue: Double { isReal ? real : isDecimal ? decimal.doubleValue : hasSign ? Double(Int64(bitPattern: bits)) : Double(bits) }
    public var floatValue: Float { Float(doubleValue) }
    public var boolValue: Bool { isReal ? real != 0 : isDecimal ? decimal != 0 : bits != 0 }
    public var decimalValue: Decimal { isDecimal ? decimal : isReal ? (real.isFinite ? Decimal(string: stringValue) ?? .nan : real < 0 ? 0 : .nan) : hasSign ? Decimal(Int64(bitPattern: bits)) : Decimal(bits) }
    public var stringValue: String { description(withLocale: nil) }

    /// All of the texts that a number can have for its type, one after the other: they are asked for often and nobody lets go of them.
    private static let types = cString("c\0s\0i\0f\0d\0Q\0q")
    open override var objCType: UnsafePointer<Int8> {
        switch kind {
        case 66, 99: return NSNumber.types
        case 67, 115: return NSNumber.types + 2
        case 83, 105: return NSNumber.types + 4
        case 102: return NSNumber.types + 6
        case 100, 68: return NSNumber.types + 8
        case 81 where bits > UInt64(Int64.max): return NSNumber.types + 10
        default: return NSNumber.types + 12
        }
    }
    open override func getValue(_ to: UnsafeMutableRawPointer) {
        switch kind {
        case 66: to.storeBytes(of: boolValue, as: Bool.self)
        case 99, 67: to.storeBytes(of: uint8Value, as: UInt8.self)
        case 115, 83: to.storeBytes(of: uint16Value, as: UInt16.self)
        case 105, 73: to.storeBytes(of: uint32Value, as: UInt32.self)
        case 102: to.storeBytes(of: floatValue, as: Float.self)
        case 100: to.storeBytes(of: real, as: Double.self)
        default: to.storeBytes(of: bits, as: UInt64.self)
        }
    }

    open func compare(_ other: NSNumber) -> ComparisonResult {
        if isDecimal || other.isDecimal { return decimalValue < other.decimalValue ? .orderedAscending : decimalValue == other.decimalValue ? .orderedSame : .orderedDescending }
        if isReal || other.isReal {
            let a = doubleValue, b = other.doubleValue
            if a.isNaN || b.isNaN { return a.isNaN && b.isNaN ? .orderedSame : a.isNaN ? (b < 0 ? .orderedDescending : .orderedAscending) : (a < 0 ? .orderedAscending : .orderedDescending) }
            if a != b { return a < b ? .orderedAscending : .orderedDescending }
            // Whole numbers that Double can't tell apart.
            if isReal && other.isReal || abs(a) < 0x1p53 { return .orderedSame }
            return a >= 0x1p63 ? .orderedSame : int64Value < other.int64Value ? .orderedAscending : int64Value == other.int64Value ? .orderedSame : .orderedDescending
        }
        let a = hasSign && Int64(bitPattern: bits) < 0, b = other.hasSign && Int64(bitPattern: other.bits) < 0
        if a != b { return a ? .orderedAscending : .orderedDescending }
        return bits < other.bits ? .orderedAscending : bits == other.bits ? .orderedSame : .orderedDescending
    }
    public static func < (a: NSNumber, b: NSNumber) -> Bool { a.compare(b) == .orderedAscending }
    open func isEqual(to other: NSNumber) -> Bool { compare(other) == .orderedSame }
    open override func isEqual(_ object: Any?) -> Bool {
        guard let object, let other = object as? NSNumber ?? boxed(object) as? NSNumber else { return false }
        return compare(other) == .orderedSame
    }
    open override var hash: Int {
        let v = doubleValue
        return v == v.rounded() && abs(v) < 0x1p62 ? Int(v) : v.hashValue
    }
    open func description(withLocale l: Any?) -> String {
        let locale = l as? Locale
        if isBool { return bits != 0 ? "1" : "0" }
        if isDecimal { return locale?.decimalSeparator.map { decimal.description.replacingOccurrences(of: ".", with: $0) } ?? decimal.description }
        if let locale {
            if isReal { return Formatted.text(kind == 102 ? "%.7g" : "%.16g", [real], locale) }
            return Formatted.text(hasSign ? "%ld" : "%lu", [Int64(bitPattern: bits)], locale)
        }
        if !isReal { return hasSign ? String(Int64(bitPattern: bits)) : String(bits) }
        return realText(real)
    }
    open override var description: String { description(withLocale: nil) }
    private func realText(_ v: Double) -> String {
        if v.isNaN { return "nan" }
        if v.isInfinite { return v < 0 ? "-inf" : "inf" }
        if v == 0 { return v.sign == .minus ? "-0" : "0" }
        if kind == 102 { return String(format: "%.7g", v) }
        // Apple's is `%.16g`. The shortest text is that too if a 16th digit can't tell it from the number: where the number is whole, or what is
        // between two of them is less than half of such a digit (a 1 may be a 9.99… in truth).
        let short = shortestText(v.description, digits: 16)
        let first = short.utf8.first { $0 >= 49 && $0 <= 57 } ?? 57, size = abs(v)
        if size < 0x1p53 && v == v.rounded() || first > 49 && first < 52 && size > 1e-300 && short.utf8.reduce(0, { $1 >= 48 && $1 <= 57 ? $0 + 1 : $0 }) < 16 { return short }
        return String(format: "%.16g", v)
    }
}

/// Lays Swift's shortest digits out as C's `%.*g` does: plain between 1e-4 and 10^digits, with an exponent beyond.
func shortestText(_ said: String, digits: Int) -> String {
    var minus = false, number: [UInt8] = [], point = 0, exponent = 0, seenPoint = false, bytes = Array(said.utf8)[...]
    if bytes.first == 45 { minus = true; bytes = bytes.dropFirst() }
    while let c = bytes.first, c != 101 {
        if c == 46 { seenPoint = true } else { number.append(c); if !seenPoint { point += 1 } }
        bytes = bytes.dropFirst()
    }
    if !bytes.isEmpty { exponent = Int(String(decoding: bytes.dropFirst(), as: UTF8.self)) ?? 0 }
    point += exponent
    while number.first == 48 { number.removeFirst(); point -= 1 }
    while number.last == 48 { number.removeLast() }
    if number.isEmpty { return minus ? "-0" : "0" }
    var out: [UInt8] = minus ? [45] : []
    let e = point - 1
    if e < -4 || e >= digits {
        out.append(number[0])
        if number.count > 1 { out.append(46); out += number[1...] }
        out += [101, e < 0 ? 45 : 43]
        if abs(e) < 10 { out.append(48) }
        out += Array(String(abs(e)).utf8)
    } else if point <= 0 {
        out += [48, 46] + [UInt8](repeating: 48, count: -point) + number
    } else if number.count <= point {
        out += number + [UInt8](repeating: 48, count: point - number.count)
    } else {
        out += number[..<point]; out.append(46); out += number[point...]
    }
    return String(decoding: out, as: UTF8.self)
}
enum ObjectBox { static func at(_ o: AnyObject) -> String { "0x" + String(UInt(bitPattern: ObjectIdentifier(o)), radix: 16) } }
