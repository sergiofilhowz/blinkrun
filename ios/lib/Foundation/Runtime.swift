// What an app takes from the Objective-C runtime: methods by their names, values by their keys.

public struct Selector: Hashable, ExpressibleByStringLiteral, CustomStringConvertible, Sendable {
    public let name: String
    public init(_ name: String) { self.name = name }
    public init(stringLiteral name: String) { self.name = name }
    public var description: String { name }
    @discardableResult public func send(to target: AnyObject, _ a: Any? = nil, _ b: Any? = nil) -> Any? {
        if let call = _message(target, name, 0) { return call(target, a, b) }
        if let type = target as? AnyClass ?? (target as? ClassObject)?.type, let call = _classMessage(type, name) { return call(type, a, b) }
        // What a class hasn't, another object may have for it.
        if let other = (target as? NSObject)?.forwardingTarget(for: self) as AnyObject?, other !== target { return send(to: other, a, b) }
        unknown(to: target)
    }
    func unknown(to target: AnyObject) -> Never { _raise(.invalidArgumentException, "-[\(className(type(of: target))) \(name)]: unrecognized selector sent to instance \(Unmanaged.passUnretained(target).toOpaque())") }
    public func fits(_ target: AnyObject) -> Bool { _message(target, name, 0) != nil || (target as? AnyClass).map { _classMessage($0, name) != nil } ?? false || (target as? NSObject)?.responds(to: self) == true }
    /// The class that has it, of the target's own and those above it
    public func _holder(in target: AnyObject) -> Any.Type? { _messageHolder(target, name) }
}
/// For a method that a class lets others have: whom it goes to, where the class itself says so. `must`: it has nothing for it.
func _forwardedTo(_ object: AnyObject, _ name: String, _ must: Bool) -> Any? {
    let s = Selector(name)
    if let to = (object as? NSObject)?.forwardingTarget(for: s), to as AnyObject !== object, (to as AnyObject as? NSObject)?.responds(to: s) != false { return to }
    return must ? s.unknown(to: object) : nil
}
/// For a class that says itself what it has
func _respondsTo(_ object: AnyObject, _ name: String) -> Bool { (object as? NSObject)?.responds(to: Selector(name)) ?? false }

public func NSSelectorFromString(_ name: String) -> Selector { Selector(name) }
/// A class is found by the one name that `NSStringFromClass` has for it: `NSBundle` and never `Foundation.Bundle`.
public func NSClassFromString(_ name: String) -> AnyClass? {
    guard !(name.hasPrefix("XC") && isDriven), let found = _classNamed(name) else { return nil }
    return name.hasPrefix("_Tt") || className(found) == name ? found : nil
}
/// An app that tests drive from outside is on an iPhone without them, and some ask for `XCTestCase` by its name to know whether they are
/// tested. Here one program has both.
private let isDriven = getenv("BLINKRUN_STAGE") != nil && getenv("XCTestConfigurationFilePath") == nil
public func NSStringFromSelector(_ selector: Selector) -> String { selector.name }

// ---- methods as values ----

public typealias Method = OpaquePointer
public typealias IMP = OpaquePointer
public func object_getClass(_ object: Any?) -> AnyClass? { object.flatMap { type(of: $0 as AnyObject) } }
public func class_getSuperclass(_ c: AnyClass?) -> AnyClass? { c.flatMap { _native_superclass($0) } }
// A class that is asked for is there with the methods that were declared. What is put in the place of one is what everybody calls from then
// on who goes by the name, as all calls of Apple's classes do (see packages/swift/src/make/exchange.kova).
@_native("rt.method") func _methodNamed(_ type: Int, _ name: String) -> Int
@_native("rt.method_code") func _codeOf(_ method: Int) -> Int
@_native("rt.method_put") func _putCode(_ method: Int, _ code: Int)
@_native("rt.method_add") func _addCode(_ type: Int, _ name: String, _ code: Int, _ replaces: Int) -> Int
@_native("rt.method_word") func _methodWord(_ method: Int, _ letters: Int) -> String
@_native("rt.code_of_block") func _codeOfBlock(_ block: Any) -> Int
private func word(_ c: AnyClass) -> Int { unsafeBitCast(c as Any.Type, to: Int.self) }

public func class_getInstanceMethod(_ c: AnyClass?, _ name: Selector) -> Method? { c.flatMap { Method(bitPattern: _methodNamed(word($0), name.name)) } }
public func class_getInstanceSize(_ c: AnyClass?) -> Int { if c == nil { return 0 }; unready("class_getInstanceSize") }
public func class_getClassMethod(_ c: AnyClass?, _ name: Selector) -> Method? { unready("class_getClassMethod") }
/// Where a class has nothing for the name it is what says so once it is called.
public func class_getMethodImplementation(_ c: AnyClass?, _ name: Selector) -> IMP? { c.map { class_getInstanceMethod($0, name).map { method_getImplementation($0) } ?? unsafeBitCast(nobodys, to: IMP.self) } }
private let nobodys: @convention(c) (AnyObject, Selector) -> Void = { o, s in s.unknown(to: o) }
/// Only what the class hasn't itself, for a class above it may have it
@discardableResult public func class_addMethod(_ c: AnyClass?, _ name: Selector, _ with: IMP, _ types: UnsafePointer<CChar>?) -> Bool { c.map { _addCode(word($0), name.name, Int(bitPattern: with), 0) != 0 } ?? false }
/// What the class itself had before, or nil: then it has it from now on.
@discardableResult public func class_replaceMethod(_ c: AnyClass?, _ name: Selector, _ with: IMP, _ types: UnsafePointer<CChar>?) -> IMP? {
    guard let c else { return nil }
    let was = _addCode(word(c), name.name, Int(bitPattern: with), 1)
    return was == 1 ? nil : IMP(bitPattern: was)
}
public func method_getName(_ m: Method) -> Selector { Selector(_methodWord(Int(bitPattern: m), 0)) }
public func method_getImplementation(_ m: Method) -> IMP { IMP(bitPattern: _codeOf(Int(bitPattern: m)))! }
@discardableResult public func method_setImplementation(_ m: Method, _ with: IMP) -> IMP {
    let was = method_getImplementation(m)
    _putCode(Int(bitPattern: m), Int(bitPattern: with))
    return was
}
public func method_getTypeEncoding(_ m: Method) -> UnsafePointer<CChar>? { Letters.kept(_methodWord(Int(bitPattern: m), 1)) }
public func method_exchangeImplementations(_ a: Method, _ b: Method) { _putCode(Int(bitPattern: b), Int(bitPattern: method_setImplementation(a, method_getImplementation(b)))) }
/// A closure that takes the object first, and no selector
public func imp_implementationWithBlock(_ block: Any) -> IMP {
    let block = (block as? __SwiftValue).map(_heldIn) ?? block
    Letters.blocks.append(block)
    return IMP(bitPattern: _codeOfBlock(block)) ?? unready("the implementation of what is no closure that takes an object")
}
private enum Letters {
    nonisolated(unsafe) static var all: [String: UnsafePointer<CChar>] = [:], blocks: [Any] = []
    static func kept(_ s: String) -> UnsafePointer<CChar> {
        if let p = all[s] { return p }
        let p = UnsafePointer(strdup(s)!)
        all[s] = p
        return p
    }
}
/// A class where an object is asked for that has what all objects have
final class ClassObject: NSObject {
    let type: AnyClass
    init(_ t: AnyClass) { type = t }
    override func responds(to s: Selector!) -> Bool { _classMessage(type, s.name) != nil }
    override var description: String { className(type) }
}
func _classObject(_ type: Any.Type) -> any NSObjectProtocol { ClassObject(type as! AnyClass) }

/// A protocol as an object: one of Apple's, or one of the program that says `@objc`.
public final class Protocol: NSObject, @unchecked Sendable {
    let type: Any.Type, name: String
    init?(_ n: String) { guard let t = _protocolNamed(n == "NSObject" ? "NSObjectProtocol" : n) else { return nil }; (type, name) = (t, n) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? Protocol)?.type == type }
    public override var hash: Int { ObjectIdentifier(type).hashValue }
}
public func objc_getProtocol(_ name: UnsafePointer<CChar>) -> Protocol? { Protocol(String(cString: name)) }
public func NSProtocolFromString(_ name: String) -> Protocol? { Protocol(name) }
public func NSStringFromProtocol(_ p: Protocol) -> String { p.name }
@_native("rt.goes") private func _goes(_ type: Int, _ to: Int) -> Int
private nonisolated(unsafe) var added: [ObjectIdentifier: [Protocol]] = [:]
/// What is added counts for who asks by `class_conformsToProtocol`: Swift's `is` goes by what was declared.
@discardableResult public func class_addProtocol(_ c: AnyClass?, _ p: Protocol) -> Bool {
    guard let c, !class_conformsToProtocol(c, p) else { return false }
    added[ObjectIdentifier(c), default: []].append(p)
    return true
}
public func class_conformsToProtocol(_ c: AnyClass?, _ p: Protocol?) -> Bool { c.map { c in p.map { added[ObjectIdentifier(c)]?.contains($0) == true || _goes(word(c), unsafeBitCast($0.type, to: Int.self)) != 0 } ?? false } ?? false }
@discardableResult public func object_setClass(_ object: Any?, _ c: AnyClass) -> AnyClass? { unready("object_setClass") }

extension NSObjectProtocol {
    @discardableResult public func perform(_ selector: Selector!) -> Unmanaged<AnyObject>! { perform(selector, with: nil, with: nil) }
    @discardableResult public func perform(_ selector: Selector!, with a: Any!) -> Unmanaged<AnyObject>! { perform(selector, with: a, with: nil) }
    @discardableResult public func perform(_ selector: Selector!, with a: Any!, with b: Any!) -> Unmanaged<AnyObject>! {
        guard let object = self as? NSObject else { unready("perform of what isn't an NSObject") }
        return object.perform(selector, with: a, with: b)
    }
}
extension NSObject {
    @discardableResult public func perform(_ selector: Selector!) -> Unmanaged<AnyObject>! { perform(selector, with: nil, with: nil) }
    @discardableResult public func perform(_ selector: Selector!, with a: Any!) -> Unmanaged<AnyObject>! { perform(selector, with: a, with: nil) }
    @discardableResult public func perform(_ selector: Selector!, with a: Any!, with b: Any!) -> Unmanaged<AnyObject>! {
        selector.send(to: self, a, b).map { let one = $0 as AnyObject; _Lent.add(one); return Unmanaged.passUnretained(one) }
    }
    public func perform(_ selector: Selector, with a: Any?, afterDelay delay: TimeInterval, inModes modes: [RunLoop.Mode] = [.default]) {
        let timer = Timer(timeInterval: delay, repeats: false) { [self] timer in
            Delayed.waiting.removeAll { $0.timer === timer }
            selector.send(to: self, a)
        }
        Delayed.waiting.append((self, selector, a, timer))
        for mode in modes { RunLoop.current.add(timer, forMode: mode) }
    }
    public class func cancelPreviousPerformRequests(withTarget target: Any, selector: Selector? = nil, object: Any? = nil) {
        let on = target as AnyObject
        for one in Delayed.waiting where one.target === on && (selector == nil || one.selector == selector! && same(one.given as Any, object as Any)) { one.timer.invalidate() }
        Delayed.waiting.removeAll { !$0.timer.isValid }
    }
    /// On a thread of its own, which ends with it.
    public func performSelector(inBackground selector: Selector, with a: Any?) {
        Thread.detachNewThread { [self] in autoreleasepool { _ = selector.send(to: self, a) } }
    }
}
private enum Delayed { static var waiting: [(target: NSObject, selector: Selector, given: Any?, timer: Timer)] = [] }

extension Timer {
    public convenience init(fireAt date: Date, interval: TimeInterval, target: Any, selector: Selector, userInfo: Any?, repeats: Bool) {
        let on = target as AnyObject
        self.init(date, interval, repeats, userInfo) { selector.send(to: on, $0) }
    }
    public convenience init(timeInterval: TimeInterval, target: Any, selector: Selector, userInfo: Any?, repeats: Bool) {
        self.init(fireAt: Date(timeIntervalSinceNow: timeInterval), interval: timeInterval, target: target, selector: selector, userInfo: userInfo, repeats: repeats)
    }
    @discardableResult public class func scheduledTimer(timeInterval: TimeInterval, target: Any, selector: Selector, userInfo: Any?, repeats: Bool) -> Timer {
        let timer = Timer(timeInterval: timeInterval, target: target, selector: selector, userInfo: userInfo, repeats: repeats)
        RunLoop.current.add(timer, forMode: .default)
        return timer
    }
}
extension Thread {
    public convenience init(target: Any, selector: Selector, object: Any?) { let on = target as AnyObject; self.init(block: { selector.send(to: on, object) }) }
    public class func detachNewThreadSelector(_ selector: Selector, toTarget target: Any, with object: Any?) { Thread(target: target, selector: selector, object: object).start() }
}
extension NotificationCenter {
    public func addObserver(_ observer: Any, selector: Selector, name: Notification.Name?, object: Any?) {
        let owner = observer as AnyObject
        observe(name, object, owner: owner) { [weak owner] note in if let owner { selector.send(to: owner, note) } }
    }
}
