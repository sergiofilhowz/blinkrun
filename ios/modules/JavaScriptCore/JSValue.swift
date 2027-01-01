import Foundation
import Native

/// A value of JavaScript, which the engine keeps for as long as this is there.
open class JSValue: NSObject {
    public private(set) var context: JSContext!
    /// A `Tag`, with the number where it is one or the place where the engine has the rest.
    let kind: UInt8, number: Double, place: UInt32
    /// The place is somebody else's.
    var isLent = false

    init(_ context: JSContext, _ kind: UInt8, number: Double = 0, place: UInt32 = 0) {
        (self.context, self.kind, self.number, self.place) = (context, kind, number, place)
        super.init()
    }
    deinit { if kind >= Tag.held, !isLent { context.virtualMachine.letGo(place) } }

    /// The same value with a place of its own.
    func again() -> JSValue { context.ask(.keep) { $0.held(self, context) } }
    private convenience init(taking other: JSValue) {
        self.init(other.context, other.kind, number: other.number, place: other.place)
        other.isLent = true
    }

    // ---- making ----

    private static func made(_ context: JSContext!, _ what: Ask = .keep, _ fill: (inout Wire) -> Void) -> JSValue {
        (context ?? JSContext()!).ask(what, fill)
    }
    public convenience init!(object value: Any!, in context: JSContext!) { self.init(taking: JSValue.made(context) { $0.value(value, context) }) }
    public convenience init!(bool value: Bool, in context: JSContext!) { self.init(context, value ? Tag.yes : Tag.no) }
    public convenience init!(double value: Double, in context: JSContext!) { self.init(context, Tag.number, number: value) }
    public convenience init!(int32 value: Int32, in context: JSContext!) { self.init(context, Tag.number, number: Double(value)) }
    public convenience init!(uInt32 value: UInt32, in context: JSContext!) { self.init(context, Tag.number, number: Double(value)) }
    public convenience init!(nullIn context: JSContext!) { self.init(context, Tag.null) }
    public convenience init!(undefinedIn context: JSContext!) { self.init(context, Tag.undefined) }
    public convenience init!(newObjectIn context: JSContext!) { self.init(taking: JSValue.made(context) { $0.byte(Tag.record); $0.word(0) }) }
    public convenience init!(newArrayIn context: JSContext!) { self.init(taking: JSValue.made(context) { $0.byte(Tag.list); $0.word(0) }) }
    public convenience init!(newRegularExpressionFromPattern pattern: String!, flags: String!, in context: JSContext!) {
        let context: JSContext = context ?? JSContext()!
        // Nil where it is none, and nobody hears why.
        var wire = context.virtualMachine.begin(.regexp, context.number)
        wire.text(pattern ?? "")
        wire.text(flags ?? "")
        var (kind, reply) = context.virtualMachine.answer(wire)
        let made = reply.value(context)
        if kind == .threw { return nil }
        self.init(taking: made)
    }
    public convenience init!(newErrorFromMessage message: String!, in context: JSContext!) { self.init(taking: JSValue.made(context, .error) { $0.text(message ?? "") }) }
    public convenience init!(newSymbolFromDescription text: String!, in context: JSContext!) { self.init(taking: JSValue.made(context, .symbol) { $0.text(text ?? "") }) }
    public convenience init!(point: CGPoint, in context: JSContext!) { self.init(object: ["x": Double(point.x), "y": Double(point.y)], in: context) }
    public convenience init!(size: CGSize, in context: JSContext!) { self.init(object: ["width": Double(size.width), "height": Double(size.height)], in: context) }
    public convenience init!(range: NSRange, in context: JSContext!) { self.init(object: ["location": range.location, "length": range.length], in: context) }
    public convenience init!(rect: CGRect, in context: JSContext!) {
        self.init(object: ["x": Double(rect.origin.x), "y": Double(rect.origin.y), "width": Double(rect.size.width), "height": Double(rect.size.height)], in: context)
    }

    // A whole number of any size. Nil, with an exception, where the text or the number is none.
    private convenience init?(bigint context: JSContext!, _ fill: (inout Wire) -> Void) {
        guard var reply = (context ?? JSContext()!).data(.bigint, fill) else { return nil }
        self.init(taking: reply.value(context))
    }
    public convenience init?(newBigIntFrom text: String, in context: JSContext) { self.init(bigint: context) { $0.name(text) } }
    public convenience init?(newBigIntFrom value: Int64, in context: JSContext) { self.init(bigint: context) { $0.name(String(value)) } }
    public convenience init?(newBigIntFrom value: UInt64, in context: JSContext) { self.init(bigint: context) { $0.name(String(value)) } }
    public convenience init?(newBigIntFrom value: Double, in context: JSContext) { self.init(bigint: context) { $0.number(value) } }

    /// A promise: `executor` gets what fulfils it and what rejects it. What it leaves in `exception` rejects it too.
    public convenience init!(newPromiseIn context: JSContext!, fromExecutor executor: ((JSValue?, JSValue?) -> Void)!) {
        var reply = context.data(.promise) { _ in }!
        let promise = reply.value(context), resolve = reply.value(context), reject = reply.value(context)
        let before = context.exception
        context.exception = nil
        executor?(resolve, reject)
        if let thrown = context.exception { reject.call(withArguments: [thrown]) }
        context.exception = before
        self.init(taking: promise)
    }
    public convenience init!(newPromiseResolvedWithResult result: Any!, in context: JSContext!) {
        self.init(newPromiseIn: context) { resolve, _ in resolve?.call(withArguments: [result ?? JSValue(undefinedIn: context)!]) }
    }
    public convenience init!(newPromiseRejectedWithReason reason: Any!, in context: JSContext!) {
        self.init(newPromiseIn: context) { _, reject in reject?.call(withArguments: [reason ?? JSValue(undefinedIn: context)!]) }
    }

    // ---- what it is ----

    open var isUndefined: Bool { kind == Tag.undefined }
    open var isNull: Bool { kind == Tag.null }
    open var isBoolean: Bool { kind == Tag.no || kind == Tag.yes }
    open var isNumber: Bool { kind == Tag.number }
    open var isString: Bool { kind == Tag.string }
    open var isSymbol: Bool { kind == Tag.symbol }
    open var isBigInt: Bool { kind == Tag.bigint }
    open var isObject: Bool { kind == Tag.object }
    open var isArray: Bool { kind == Tag.object && bits & 1 != 0 }
    open var isDate: Bool { kind == Tag.object && bits & 2 != 0 }
    private var bits: UInt8 {
        var reply = context.data(.what) { $0.held(self, context) }
        return reply?.byte() ?? 0
    }
    open func isInstance(of value: Any!) -> Bool { compare(2, value) }
    open func isEqual(to value: Any!) -> Bool { compare(0, value) }
    open func isEqualWithTypeCoercion(to value: Any!) -> Bool { compare(1, value) }
    private func compare(_ how: UInt8, _ value: Any!) -> Bool {
        var reply = context.data(.compare) { $0.byte(how); $0.held(self, context); $0.value(value, context) }
        return reply?.byte() == 1
    }
    open func compare(_ other: JSValue) -> JSRelationCondition { order { $0.held(other, self.context) } }
    open func compare(_ other: Int64) -> JSRelationCondition { order(whole: String(other)) }
    open func compare(_ other: UInt64) -> JSRelationCondition { order(whole: String(other)) }
    open func compare(_ other: Double) -> JSRelationCondition { order { $0.number(other) } }
    private func order(whole text: String) -> JSRelationCondition {
        guard var reply = context.data(.bigint, { $0.name(text) }) else { return .undefined }
        return compare(reply.value(context))
    }
    private func order(_ other: (inout Wire) -> Void) -> JSRelationCondition {
        var reply = context.data(.order) { $0.held(self, context); other(&$0) }
        return JSRelationCondition(rawValue: UInt32(reply?.byte() ?? 0))!
    }

    // ---- as a value of Swift ----

    open func toObject() -> Any! { tree(.tree) }
    private func tree(_ what: Ask) -> Any? {
        var reply = context.data(what) { $0.held(self, context) }
        return reply?.tree(context.virtualMachine)
    }
    open func toObjectOf(_ expected: AnyClass!) -> Any! {
        guard let object = toObject(), let expected, let it = object as AnyObject as? NSObject, it.isKind(of: expected) else { return nil }
        return object
    }
    open func toBool() -> Bool {
        switch kind {
        case Tag.undefined, Tag.null, Tag.no: return false
        case Tag.number: return number != 0 && !number.isNaN
        case Tag.string, Tag.bigint: return bits & 4 != 0
        default: return true
        }
    }
    /// A number that isn't there is one that is none.
    open func toDouble() -> Double { real() ?? .nan }
    /// Nil where something was thrown on the way
    private func real() -> Double? {
        switch kind {
        case Tag.undefined: return .nan
        case Tag.null, Tag.no: return 0
        case Tag.yes: return 1
        case Tag.number: return number
        default:
            var reply = context.data(.number) { $0.held(self, context) }
            return reply?.real()
        }
    }
    open func toInt32() -> Int32 { Int32(truncatingIfNeeded: kind == Tag.bigint ? toInt64() : whole(toDouble())) }
    open func toUInt32() -> UInt32 { UInt32(truncatingIfNeeded: kind == Tag.bigint ? toInt64() : whole(toDouble())) }
    open func toInt64() -> Int64 {
        guard var reply = context.data(.whole, { $0.held(self, context) }) else { return 0 }
        if reply.byte() == 1 { return Int64(bitPattern: reply.long()) }
        return whole(reply.real())
    }
    open func toUInt64() -> UInt64 { UInt64(bitPattern: toInt64()) }
    /// What is left of a number modulo 2⁶⁴, as JavaScript makes whole numbers.
    private func whole(_ x: Double) -> Int64 {
        if let plain = Int64(exactly: x.rounded(.towardZero)) { return plain }
        if !x.isFinite { return 0 }
        let rest = fmod(x.rounded(.towardZero), 18446744073709551616)
        return rest < 0 ? -Int64(bitPattern: UInt64(-rest)) : Int64(bitPattern: UInt64(rest))
    }
    open func toNumber() -> NSNumber! { isBoolean ? NSNumber(value: toBool()) : NSNumber(value: toDouble()) }
    open func toString() -> String! {
        var reply = context.data(.text) { $0.held(self, context) }
        return reply?.text()
    }
    open func toDate() -> Date! { real().map { Date(timeIntervalSince1970: $0 / 1000) } }
    open func toArray() -> [Any]! { (tree(.list) as? NSArray) as? [Any] }
    open func toDictionary() -> [AnyHashable: Any]! { (tree(.record) as? NSDictionary) as? [AnyHashable: Any] }
    private func part(_ name: String) -> Double { objectForKeyedSubscript(name).toDouble() }
    open func toPoint() -> CGPoint { CGPoint(x: part("x"), y: part("y")) }
    open func toSize() -> CGSize { CGSize(width: part("width"), height: part("height")) }
    open func toRect() -> CGRect { CGRect(origin: toPoint(), size: toSize()) }
    open func toRange() -> NSRange { NSRange(location: Int(part("location")), length: Int(part("length"))) }
    /// An object of the program says itself what it is.
    open override var description: String {
        if kind == Tag.object, bits & 16 != 0, let it = tree(.tree) {
            if let type = it as? AnyClass { return NSStringFromClass(type) }
            if bits & 8 == 0, let object = it as? NSObject { return object.description }
        }
        return toString() ?? ""
    }
    open override var debugDescription: String { description }

    // ---- properties ----

    private func key(_ wire: inout Wire, _ key: Any!) { wire.value(key, context) }
    /// Nil when what reads it has thrown, which nobody hears of.
    open func objectForKeyedSubscript(_ key: Any!) -> JSValue! { outcome(.get) { $0.held(self, context); self.key(&$0, key) } }
    open func setObject(_ object: Any!, forKeyedSubscript key: Any!) {
        _ = context.data(.set) { $0.held(self, context); self.key(&$0, key); $0.value(object, context) }
    }
    open func objectAtIndexedSubscript(_ index: Int) -> JSValue! { objectForKeyedSubscript(index) }
    open func setObject(_ object: Any!, atIndexedSubscript index: Int) { setObject(object, forKeyedSubscript: index) }
    open func atIndex(_ index: Int) -> JSValue! { objectForKeyedSubscript(index) }
    open func setValue(_ value: Any!, at index: Int) { setObject(value, forKeyedSubscript: index) }
    open func forProperty(_ property: Any!) -> JSValue! { objectForKeyedSubscript(property) }
    open func setValue(_ value: Any!, forProperty property: Any!) { setObject(value, forKeyedSubscript: property) }
    @discardableResult open func deleteProperty(_ property: Any!) -> Bool { yes(.delete, property) }
    open func hasProperty(_ property: Any!) -> Bool { yes(.has, property) }
    private func yes(_ what: Ask, _ property: Any!) -> Bool {
        var reply = context.data(what) { $0.held(self, context); self.key(&$0, property) }
        return reply?.byte() == 1
    }
    open func defineProperty(_ property: Any!, descriptor: Any!) {
        context.globalObject.forProperty("Object").invokeMethod("defineProperty", withArguments: [self, property ?? NSNull(), descriptor ?? NSNull()])
    }

    // ---- calls ----

    private func arguments(_ wire: inout Wire, _ all: [Any]!) {
        wire.word(UInt32(all?.count ?? 0))
        for one in all ?? [] { wire.value(one, context) }
    }
    /// The result, `undefined` when it threw, or nothing when this can't be called.
    private func outcome(_ what: Ask, _ fill: (inout Wire) -> Void) -> JSValue? {
        var wire = context.virtualMachine.begin(what, context.number)
        fill(&wire)
        var (kind, reply) = context.virtualMachine.answer(wire)
        if kind == .nothing { return nil }
        let value = reply.value(context)
        if kind != .threw { return value }
        context.exceptionHandler(context, value)
        return JSValue(context, Tag.undefined)
    }
    @discardableResult open func call(withArguments all: [Any]!) -> JSValue! {
        outcome(.call) { $0.held(self, context); $0.byte(Tag.undefined); arguments(&$0, all) }
    }
    open func construct(withArguments all: [Any]!) -> JSValue! { outcome(.new) { $0.held(self, context); $0.byte(Tag.undefined); arguments(&$0, all) } }
    @discardableResult open func invokeMethod(_ method: String!, withArguments all: [Any]!) -> JSValue! {
        outcome(.invoke) { $0.held(self, context); $0.text(method ?? ""); arguments(&$0, all) }
    }
}

/// How one value stands to another.
@_foreign public enum JSRelationCondition: UInt32, Sendable { case undefined, equal, greaterThan, lessThan }

public let JSPropertyDescriptorWritableKey: String! = "writable"
public let JSPropertyDescriptorEnumerableKey: String! = "enumerable"
public let JSPropertyDescriptorConfigurableKey: String! = "configurable"
public let JSPropertyDescriptorValueKey: String! = "value"
public let JSPropertyDescriptorGetKey: String! = "get"
public let JSPropertyDescriptorSetKey: String! = "set"
