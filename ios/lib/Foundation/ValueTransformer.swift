// Something that makes one thing of another, known by a name

@_foreign public struct NSValueTransformerName: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ s: String) { rawValue = s }
    public static let negateBooleanTransformerName = Self("NSNegateBoolean"), isNilTransformerName = Self("NSIsNil"), isNotNilTransformerName = Self("NSIsNotNil"), unarchiveFromDataTransformerName = Self("NSUnarchiveFromData"), keyedUnarchiveFromDataTransformerName = Self("NSKeyedUnarchiveFromData"), secureUnarchiveFromDataTransformerName = Self("NSSecureUnarchiveFromData")
}
open class ValueTransformer: NSObject, @unchecked Sendable {
    nonisolated(unsafe) private static var all: [NSValueTransformerName: ValueTransformer] = [.negateBooleanTransformerName: Simple { NSNumber(value: !(($0 as? NSNumber)?.boolValue ?? false)) }, .isNilTransformerName: Simple { NSNumber(value: $0 == nil) }, .isNotNilTransformerName: Simple { NSNumber(value: $0 != nil) }, .unarchiveFromDataTransformerName: Keyed(), .keyedUnarchiveFromDataTransformerName: Keyed(), .secureUnarchiveFromDataTransformerName: NSSecureUnarchiveFromDataTransformer()]
    /// Who does it for one that was asked for by name
    private var real: ValueTransformer?
    public override init() { super.init() }
    public convenience init?(forName n: NSValueTransformerName) {
        guard let t = Self.named(n) else { return nil }
        self.init()
        real = t
    }
    open class func setValueTransformer(_ t: ValueTransformer?, forName n: NSValueTransformerName) { all[n] = t }
    open class func valueTransformerNames() -> [NSValueTransformerName] { Array(all.keys) }
    /// One that was given this name, or a class that has it
    private class func named(_ n: NSValueTransformerName) -> ValueTransformer? {
        if let t = all[n] { return t }
        guard let c = (NSClassFromString(n.rawValue) ?? _classNamed("." + n.rawValue)) as? ValueTransformer.Type else { return nil }
        let t = c.init()
        all[n] = t
        return t
    }
    open class func transformedValueClass() -> AnyClass { NSObject.self }
    open class func allowsReverseTransformation() -> Bool { false }
    open func transformedValue(_ v: Any?) -> Any? { real.map { $0.transformedValue(v) } ?? v }
    open func reverseTransformedValue(_ v: Any?) -> Any? {
        if let real { return real.reverseTransformedValue(v) }
        if !type(of: self).allowsReverseTransformation() { fatalError("\(self) is not reversible; -reverseTransformedValue: may not be called") }
        return transformedValue(v)
    }
    /// Whether it makes things of bytes, and not bytes of things
    public var _isUnarchiver: Bool { (real ?? self) is Keyed || (real ?? self) is NSSecureUnarchiveFromDataTransformer }

    private final class Simple: ValueTransformer, @unchecked Sendable {
        let f: (Any?) -> Any?
        init(_ f: @escaping (Any?) -> Any?) { self.f = f; super.init() }
        override func transformedValue(_ v: Any?) -> Any? { f(v) }
    }
    private final class Keyed: ValueTransformer, @unchecked Sendable {
        override class func allowsReverseTransformation() -> Bool { true }
        override func transformedValue(_ v: Any?) -> Any? { (v as? Data).flatMap { try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData($0) } }
        override func reverseTransformedValue(_ v: Any?) -> Any? { v.flatMap { try? NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: false) } }
    }
}
open class NSSecureUnarchiveFromDataTransformer: ValueTransformer, @unchecked Sendable {
    open class var allowedTopLevelClasses: [AnyClass] { [NSArray.self, NSDictionary.self, NSSet.self, NSString.self, NSNumber.self, NSDate.self, NSData.self, NSURL.self, NSUUID.self, NSNull.self] }
    open override class func allowsReverseTransformation() -> Bool { true }
    open override class func transformedValueClass() -> AnyClass { allowedTopLevelClasses.first ?? NSObject.self }
    open override func transformedValue(_ v: Any?) -> Any? { (v as? Data).flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClasses: type(of: self).allowedTopLevelClasses, from: $0) } }
    open override func reverseTransformedValue(_ v: Any?) -> Any? { v.flatMap { try? NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: true) } }
}
