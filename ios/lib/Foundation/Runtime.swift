// What an app takes from the Objective-C runtime: methods by their names, values by their keys, and who watches them.

public struct Selector: Hashable, ExpressibleByStringLiteral, CustomStringConvertible, Sendable {
    public let name: String
    public init(_ name: String) { self.name = name }
    public init(stringLiteral name: String) { self.name = name }
    public var description: String { name }
    @discardableResult public func send(to target: AnyObject, _ a: Any? = nil, _ b: Any? = nil) -> Any? {
        guard let call = _message(target, name, 0) else { _raise(.invalidArgumentException, "-[\(className(type(of: target))) \(name)]: unrecognized selector sent to instance \(Unmanaged.passUnretained(target).toOpaque())") }
        return call(target, a, b)
    }
    public func fits(_ target: AnyObject) -> Bool { _message(target, name, 0) != nil }
    /// The class that has it, of the target's own and those above it
    public func _holder(in target: AnyObject) -> Any.Type? { _messageHolder(target, name) }
}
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

// MARK: Watching a key

@_foreign public struct NSKeyValueObservingOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let new = Self(rawValue: 1), old = Self(rawValue: 2), initial = Self(rawValue: 4), prior = Self(rawValue: 8)
}
@_foreign public enum NSKeyValueChange: UInt, Sendable { case setting = 1, insertion, removal, replacement }
@_foreign public struct NSKeyValueChangeKey: Hashable, RawRepresentable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let kindKey = Self(rawValue: "kind"), newKey = Self(rawValue: "new"), oldKey = Self(rawValue: "old"), indexesKey = Self(rawValue: "indexes"), notificationIsPriorKey = Self(rawValue: "notificationIsPrior")
}
public struct NSKeyValueObservedChange<Value> {
    public typealias Kind = NSKeyValueChange
    public let kind: Kind, newValue: Value?, oldValue: Value?, indexes: IndexSet?, isPrior: Bool
}
public final class NSKeyValueObservation: NSObject, @unchecked Sendable {
    private var end: (() -> Void)?
    init(_ end: @escaping () -> Void) { self.end = end }
    public func invalidate() { end?(); end = nil }
    deinit { end?() }
}

/// Who watches keys, of whatever objects: nobody pays for it who isn't watched.
enum KeyWatchers {
    struct One { let id: Int, key: AnyKeyPath?, name: String?, told: (Bool, Any?, Any?) -> Void }
    static var all: [ObjectIdentifier: [One]] = [:]
    static var before: [ObjectIdentifier: [String: Any]] = [:]
    static var last = 0
    static func add(_ object: AnyObject, _ key: AnyKeyPath?, _ name: String?, _ told: @escaping (Bool, Any?, Any?) -> Void) -> Int {
        last += 1
        if _dynamicTold == nil { _dynamicTold = { set($0, $1, $2, $3) } }
        all[ObjectIdentifier(object), default: []].append(One(id: last, key: key, name: name, told: told))
        return last
    }
    static func remove(_ object: ObjectIdentifier, _ id: Int) {
        all[object]?.removeAll { $0.id == id }
        if all[object]?.isEmpty ?? false { all[object] = nil }
    }
    /// A `dynamic` variable has a new value.
    static func set(_ object: AnyObject, _ name: String, _ old: Any, _ new: Any) {
        guard let who = all[ObjectIdentifier(object)] else { return }
        for one in who where one.name == name || one.key?._name == name { one.told(true, old, nil); one.told(false, old, new) }
    }
    static func willChange(_ object: NSObject, _ name: String) {
        guard let who = all[ObjectIdentifier(object)], who.contains(where: { $0.name == name }) else { return }
        let old = object.value(forKey: name)
        before[ObjectIdentifier(object), default: [:]][name] = old
        for one in who where one.name == name { one.told(true, old, nil) }
    }
    static func didChange(_ object: NSObject, _ name: String) {
        guard let who = all[ObjectIdentifier(object)], who.contains(where: { $0.name == name }) else { return }
        let old = before[ObjectIdentifier(object)]?.removeValue(forKey: name), new = object.value(forKey: name)
        for one in who where one.name == name { one.told(false, old, new) }
    }
}
extension NSObjectProtocol where Self: NSObject {
    public func observe<Value>(_ key: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        let me = ObjectIdentifier(self)
        let id = KeyWatchers.add(self, key, nil) { [weak self] prior, old, new in
            guard let self, !prior || options.contains(.prior) else { return }
            changeHandler(self, NSKeyValueObservedChange(kind: .setting, newValue: options.contains(.new) && !prior ? new as? Value : nil, oldValue: options.contains(.old) ? old as? Value : nil, indexes: nil, isPrior: prior))
        }
        if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(kind: .setting, newValue: options.contains(.new) ? self[keyPath: key] : nil, oldValue: nil, indexes: nil, isPrior: false)) }
        return NSKeyValueObservation { KeyWatchers.remove(me, id) }
    }
    public func willChangeValue<Value>(for key: KeyPath<Self, Value>) { _changes(key, self[keyPath: key], true) }
    public func didChangeValue<Value>(for key: KeyPath<Self, Value>) { _changes(key, self[keyPath: key], false) }
    private func _changes<Value>(_ key: KeyPath<Self, Value>, _ value: Value, _ prior: Bool) {
        guard let who = KeyWatchers.all[ObjectIdentifier(self)] else { return }
        for one in who where one.key == key { one.told(prior, prior ? value : nil, prior ? nil : value) }
    }
    /// A class of ours says that a key has a new value.
    public func changed<Root, Value>(_ key: KeyPath<Root, Value>, from old: Value, to new: Value) {
        guard !KeyWatchers.all.isEmpty, let who = KeyWatchers.all[ObjectIdentifier(self)] else { return }
        for one in who where one.key == key { one.told(false, old, new) }
    }
}
extension NSObject {
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        let id = KeyWatchers.add(self, nil, path) { [weak self, weak observer] prior, old, new in
            guard let self, let observer, !prior || options.contains(.prior) else { return }
            var change: [NSKeyValueChangeKey: Any] = [.kindKey: NSKeyValueChange.setting.rawValue]
            if options.contains(.new), !prior { change[.newKey] = new ?? NSNull() }
            if options.contains(.old) { change[.oldKey] = old ?? NSNull() }
            if prior { change[.notificationIsPriorKey] = true }
            observer.observeValue(forKeyPath: path, of: self, change: change, context: context)
        }
        Named.all.append((ObjectIdentifier(self), ObjectIdentifier(observer), path, id))
        if options.contains(.initial) { observer.observeValue(forKeyPath: path, of: self, change: options.contains(.new) ? [.kindKey: NSKeyValueChange.setting.rawValue, .newKey: value(forKeyPath: path) ?? NSNull()] : [.kindKey: NSKeyValueChange.setting.rawValue], context: context) }
    }
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer? = nil) {
        guard let i = Named.all.lastIndex(where: { $0.of == ObjectIdentifier(self) && $0.who == ObjectIdentifier(observer) && $0.path == path }) else { return }
        KeyWatchers.remove(ObjectIdentifier(self), Named.all.remove(at: i).id)
    }
}
private enum Named { static var all: [(of: ObjectIdentifier, who: ObjectIdentifier, path: String, id: Int)] = [] }
