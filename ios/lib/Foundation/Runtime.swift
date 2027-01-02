// What an app takes from the Objective-C runtime: methods by their names, values by their keys.

public struct Selector: Hashable, ExpressibleByStringLiteral, CustomStringConvertible, Sendable {
    public let name: String
    public init(_ name: String) { self.name = name }
    public init(stringLiteral name: String) { self.name = name }
    public var description: String { name }
    @discardableResult public func send(to target: AnyObject, _ a: Any? = nil, _ b: Any? = nil) -> Any? {
        if let call = _message(target, name, 0) { return call(target, a, b) }
        if let type = target as? AnyClass, let call = _classMessage(type, name) { return call(type, a, b) }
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
public func NSClassFromString(_ name: String) -> AnyClass? { _classNamed(name) }
public func NSStringFromSelector(_ selector: Selector) -> String { selector.name }

// ---- methods as values ----

public typealias Method = OpaquePointer
public typealias IMP = OpaquePointer
public func object_getClass(_ object: Any?) -> AnyClass? { object.flatMap { type(of: $0 as AnyObject) } }
public func class_getSuperclass(_ c: AnyClass?) -> AnyClass? { c.flatMap { _native_superclass($0) } }
// A class is made here with the methods that it has: none is put in the place of another.
public func class_getInstanceMethod(_ c: AnyClass?, _ name: Selector) -> Method? { unready("class_getInstanceMethod") }
public func class_getInstanceSize(_ c: AnyClass?) -> Int { if c == nil { return 0 }; unready("class_getInstanceSize") }
public func class_getClassMethod(_ c: AnyClass?, _ name: Selector) -> Method? { unready("class_getClassMethod") }
public func class_getMethodImplementation(_ c: AnyClass?, _ name: Selector) -> IMP? { unready("class_getMethodImplementation") }
@discardableResult public func class_addMethod(_ c: AnyClass?, _ name: Selector, _ with: IMP, _ types: UnsafePointer<CChar>?) -> Bool { unready("class_addMethod") }
@discardableResult public func class_replaceMethod(_ c: AnyClass?, _ name: Selector, _ with: IMP, _ types: UnsafePointer<CChar>?) -> IMP? { unready("class_replaceMethod") }
public func method_getName(_ m: Method) -> Selector { unready("method_getName") }
public func method_getImplementation(_ m: Method) -> IMP { unready("method_getImplementation") }
@discardableResult public func method_setImplementation(_ m: Method, _ with: IMP) -> IMP { unready("method_setImplementation") }
public func method_getTypeEncoding(_ m: Method) -> UnsafePointer<CChar>? { unready("method_getTypeEncoding") }
public func method_exchangeImplementations(_ a: Method, _ b: Method) { unready("method_exchangeImplementations") }
public func imp_implementationWithBlock(_ block: Any) -> IMP { unready("imp_implementationWithBlock") }
@discardableResult public func object_setClass(_ object: Any?, _ c: AnyClass) -> AnyClass? { unready("object_setClass") }

extension NSObjectProtocol {
    @discardableResult public func perform(_ selector: Selector!, with a: Any? = nil, with b: Any? = nil) -> Unmanaged<AnyObject>! {
        guard let object = self as? NSObject else { unready("perform of what isn't an NSObject") }
        return object.perform(selector, with: a, with: b)
    }
}
extension NSObject {
    /// What a class itself has: `sharedApplication` of a `UIApplication` that only an app may ask for
    @discardableResult public class func perform(_ selector: Selector!, with a: Any? = nil, with b: Any? = nil) -> Unmanaged<AnyObject>! {
        guard let call = _classMessage(self, selector.name) else { _raise(.invalidArgumentException, "+[\(className(self)) \(selector.name)]: unrecognized selector sent to class \(Unmanaged.passUnretained(self as AnyObject).toOpaque())") }
        return call(self, a, b).map { let one = $0 as AnyObject; _Lent.add(one); return Unmanaged.passUnretained(one) }
    }
    @discardableResult public func perform(_ selector: Selector!, with a: Any? = nil, with b: Any? = nil) -> Unmanaged<AnyObject>? {
        selector.send(to: self, a, b).map { let one = $0 as AnyObject; _Lent.add(one); return Unmanaged.passUnretained(one) }
    }
    /// What a class itself answers to isn't written down anywhere here: a class says what it is asked for.
    open class func responds(to selector: Selector!) -> Bool { unready("\(self).responds(to: \(selector.name)), which asks the class") }
    @discardableResult open class func perform(_ selector: Selector!, with a: Any? = nil, with b: Any? = nil) -> Unmanaged<AnyObject>! { unready("\(self).perform(\(selector.name)), which asks the class") }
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
    public func performSelector(onMainThread selector: Selector, with a: Any?, waitUntilDone wait: Bool) {
        if Thread.isMainThread && wait { selector.send(to: self, a) } else if wait { DispatchQueue.main.sync { _ = selector.send(to: self, a) } } else { RunLoop.main.perform(inModes: [.common]) { selector.send(to: self, a) } }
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
