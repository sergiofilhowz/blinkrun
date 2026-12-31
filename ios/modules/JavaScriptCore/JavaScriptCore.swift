@_exported import BlinkrunFoundation
public final class JSVirtualMachine: NSObject { public override init() { super.init() } }
public final class JSContext: NSObject {
    public var exceptionHandler: ((JSContext?, JSValue?) -> Void)?, exception: JSValue?, name: String?, isInspectable = false
    public let virtualMachine: JSVirtualMachine!
    // Not NSObject's `init()`, which can't fail as this one says it may.
    public convenience init!(nothing: Void = ()) { self.init(virtualMachine: JSVirtualMachine()) }
    public init(virtualMachine v: JSVirtualMachine!) { virtualMachine = v }
    @discardableResult public func evaluateScript(_ s: String!) -> JSValue! { unready("running JavaScript") }
    @discardableResult public func evaluateScript(_ s: String!, withSourceURL: URL!) -> JSValue! { unready("running JavaScript") }
    public func objectForKeyedSubscript(_ k: Any!) -> JSValue! { unready("running JavaScript") }
    public func setObject(_ o: Any!, forKeyedSubscript: (any NSCopying & NSObjectProtocol)!) { unready("running JavaScript") as Void }
    public var globalObject: JSValue! { unready("running JavaScript") }
}
public final class JSValue: NSObject {
    public let context: JSContext!
    init(_ c: JSContext) { context = c }
    public var isString: Bool { false }
    public var isUndefined: Bool { true }
    public var isNull: Bool { false }
    public var isNumber: Bool { false }
    public var isBoolean: Bool { false }
    public var isObject: Bool { false }
    public func toString() -> String! { unready("running JavaScript") }
    public func toBool() -> Bool { unready("running JavaScript") }
    public func toInt32() -> Int32 { unready("running JavaScript") }
    public func toDouble() -> Double { unready("running JavaScript") }
    public func toArray() -> [Any]! { unready("running JavaScript") }
    public func toDictionary() -> [AnyHashable: Any]! { unready("running JavaScript") }
    @discardableResult public func call(withArguments: [Any]!) -> JSValue! { unready("running JavaScript") }
    @discardableResult public func invokeMethod(_ m: String!, withArguments: [Any]!) -> JSValue! { unready("running JavaScript") }
    public func objectForKeyedSubscript(_ k: Any!) -> JSValue! { unready("running JavaScript") }
}
