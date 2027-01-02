// What an app takes from the Objective-C runtime: methods by their names, values by their keys, and who watches them.

public struct Selector: Hashable, ExpressibleByStringLiteral, CustomStringConvertible, Sendable {
    public let name: String
    public init(_ name: String) { self.name = name }
    public init(stringLiteral name: String) { self.name = name }
    public var description: String { name }
    @discardableResult public func send(to target: AnyObject, _ a: Any? = nil, _ b: Any? = nil) -> Any? {
        guard let call = _message(target, name, 0) else {
            // What a class hasn't, another object may have for it.
            if let other = (target as? NSObject)?.forwardingTarget(for: self) as AnyObject?, other !== target { return send(to: other, a, b) }
            unknown(to: target)
        }
        return call(target, a, b)
    }
    func unknown(to target: AnyObject) -> Never { _raise(.invalidArgumentException, "-[\(className(type(of: target))) \(name)]: unrecognized selector sent to instance \(Unmanaged.passUnretained(target).toOpaque())") }
    public func fits(_ target: AnyObject) -> Bool { _message(target, name, 0) != nil || (target as? NSObject)?.responds(to: self) == true }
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
        return call(NSNull(), a, b).map { let one = $0 as AnyObject; _Lent.add(one); return Unmanaged.passUnretained(one) }
    }
    @discardableResult public func perform(_ selector: Selector!, with a: Any? = nil, with b: Any? = nil) -> Unmanaged<AnyObject>? {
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
/// Who came last hears first of what has changed, and last of what will.
enum KeyWatchers {
    struct One { let id: Int, key: AnyKeyPath?, name: String?, told: (Told) -> Void }
    /// What one hears: that it will change or has, from what and into what. Of a list only a part may change: which, and how.
    struct Told { let prior: Bool, old: Any?, new: Any?; var kind = NSKeyValueChange.setting, at: IndexSet? }
    static var all: [ObjectIdentifier: [One]] = [:]
    static var before: [ObjectIdentifier: [String: Any]] = [:]
    static var last = 0
    /// A list is being changed in part, and who is told of that isn't told that there is another one.
    static var inPart: (object: ObjectIdentifier, name: String)?
    static func add(_ object: AnyObject, _ key: AnyKeyPath?, _ name: String?, _ told: @escaping (Told) -> Void) -> Int {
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
        guard let who = all[ObjectIdentifier(object)], inPart?.object != ObjectIdentifier(object) || inPart?.name != name else { return }
        let mine = who.filter { $0.name == name || $0.key?._name == name }
        for one in mine { one.told(Told(prior: true, old: old, new: nil)) }
        for one in mine.reversed() { one.told(Told(prior: false, old: old, new: new)) }
    }
    /// Changes a list, or a set where there are no places, in part. `old` and `new` are what goes and what comes.
    static func change(_ object: NSObject, _ name: String, _ kind: NSKeyValueChange, _ at: IndexSet?, old: Any?, new: () -> Any?, by act: () -> Void) {
        let mine = all[ObjectIdentifier(object)]?.filter { $0.name == name || $0.key?._name == name } ?? []
        for one in mine { one.told(Told(prior: true, old: old, new: nil, kind: kind, at: at)) }
        let was = inPart
        inPart = (ObjectIdentifier(object), name)
        act()
        inPart = was
        if mine.isEmpty { return }
        let new = new()
        for one in mine.reversed() { one.told(Told(prior: false, old: old, new: new, kind: kind, at: at)) }
    }
    static func willChange(_ object: NSObject, _ name: String) {
        guard let who = all[ObjectIdentifier(object)], who.contains(where: { $0.name == name }) else { return }
        let old = object.value(forKey: name)
        before[ObjectIdentifier(object), default: [:]][name] = old
        for one in who where one.name == name { one.told(Told(prior: true, old: old, new: nil)) }
    }
    static func didChange(_ object: NSObject, _ name: String) {
        guard let who = all[ObjectIdentifier(object)], who.contains(where: { $0.name == name }) else { return }
        let old = before[ObjectIdentifier(object)]?.removeValue(forKey: name), new = object.value(forKey: name)
        for one in who.reversed() where one.name == name { one.told(Told(prior: false, old: old, new: new)) }
    }
}
extension NSObjectProtocol where Self: NSObject {
    public func observe<Value>(_ key: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        let me = ObjectIdentifier(self)
        let id = KeyWatchers.add(self, key, nil) { [weak self] t in
            guard let self, !t.prior || options.contains(.prior) else { return }
            changeHandler(self, NSKeyValueObservedChange(kind: t.kind, newValue: options.contains(.new) && !t.prior ? t.new as? Value : nil, oldValue: options.contains(.old) ? t.old as? Value : nil, indexes: t.at, isPrior: t.prior))
        }
        if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(kind: .setting, newValue: options.contains(.new) ? self[keyPath: key] : nil, oldValue: nil, indexes: nil, isPrior: false)) }
        return NSKeyValueObservation { KeyWatchers.remove(me, id) }
    }
    public func willChangeValue<Value>(for key: KeyPath<Self, Value>) { _changes(key, self[keyPath: key], true) }
    public func didChangeValue<Value>(for key: KeyPath<Self, Value>) { _changes(key, self[keyPath: key], false) }
    private func _changes<Value>(_ key: KeyPath<Self, Value>, _ value: Value, _ prior: Bool) {
        guard let who = KeyWatchers.all[ObjectIdentifier(self)] else { return }
        for one in prior ? who : who.reversed() where one.key == key { one.told(.init(prior: prior, old: prior ? value : nil, new: prior ? nil : value)) }
    }
    /// A class of ours says that a key has a new value.
    public func changed<Root, Value>(_ key: KeyPath<Root, Value>, from old: Value, to new: Value) {
        guard !KeyWatchers.all.isEmpty, let who = KeyWatchers.all[ObjectIdentifier(self)] else { return }
        for one in who.reversed() where one.key == key || one.name != nil && one.name == key._name { one.told(.init(prior: false, old: old, new: new)) }
    }
}
extension NSObject {
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        let id = KeyWatchers.add(self, nil, path) { [weak self, weak observer] t in
            guard let self, let observer, !t.prior || options.contains(.prior) else { return }
            var change: [NSKeyValueChangeKey: Any] = [.kindKey: t.kind.rawValue]
            if options.contains(.new), !t.prior, t.kind != .removal { change[.newKey] = t.new ?? NSNull() }
            if options.contains(.old), t.kind != .insertion { change[.oldKey] = t.old ?? NSNull() }
            if let at = t.at { change[.indexesKey] = NSIndexSet(indexSet: at) }
            if t.prior { change[.notificationIsPriorKey] = true }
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

// MARK: Lists behind a key

extension NSObject {
    /// The list behind a key as one that may be changed: who watches the key is told which part of it did.
    public func mutableArrayValue(forKey key: String) -> NSMutableArray { KeyedArray(self, key) }
    public func mutableArrayValue(forKeyPath path: String) -> NSMutableArray {
        guard let dot = path.lastIndex(of: "."), let of = value(forKeyPath: String(path[..<dot])) as? NSObject else { return mutableArrayValue(forKey: path) }
        return of.mutableArrayValue(forKey: String(path[path.index(after: dot)...]))
    }
}
/// A list isn't changed where it is: its object is given another one each time.
private final class KeyedArray: NSMutableArray, @unchecked Sendable {
    private let object: NSObject, key: String
    init(_ o: NSObject, _ k: String) { (object, key) = (o, k); super.init() }
    required convenience init?(coder: NSCoder) { nil }
    required convenience init(arrayLiteral all: Any...) { fatalError("the list behind a key isn't made of a literal") }
    private var now: NSArray { let v = object.value(forKey: key); return v as? NSArray ?? NSArray(array: v as? [Any] ?? []) }
    override var count: Int { now.count }
    override func object(at i: Int) -> Any { now.object(at: i) }
    private func change(_ kind: NSKeyValueChange, _ at: IndexSet, _ act: (NSMutableArray) -> Void) {
        KeyWatchers.change(object, key, kind, at, old: kind == .insertion ? nil : now.objects(at: at), new: { kind == .removal ? nil : now.objects(at: at) }) {
            let next = now.mutableCopy() as! NSMutableArray
            act(next)
            object.setValue(next, forKey: key)
        }
    }
    override func insert(_ x: Any, at i: Int) { change(.insertion, [i]) { $0.insert(x, at: i) } }
    override func insert(_ all: [Any], at places: IndexSet) { change(.insertion, places) { $0.insert(all, at: places) } }
    override func removeObject(at i: Int) { change(.removal, [i]) { $0.removeObject(at: i) } }
    override func removeObjects(at i: IndexSet) { change(.removal, i) { $0.removeObjects(at: i) } }
    override func replaceObject(at i: Int, with x: Any) { change(.replacement, [i]) { $0.replaceObject(at: i, with: x) } }
    override func replaceObjects(at i: IndexSet, with all: [Any]) { change(.replacement, i) { $0.replaceObjects(at: i, with: all) } }
}

// MARK: `@synchronized`

private enum Gates {
    final class One: @unchecked Sendable { let lock = NSRecursiveLock(); var users = 0, owner: pthread_t?, deep = 0 }
    static let lock = NSLock()
    nonisolated(unsafe) static var all: [ObjectIdentifier: One] = [:]
}
/// Waits until nobody else is in what this object guards. Who is in it may enter again.
@discardableResult public func objc_sync_enter(_ object: Any) -> Int32 {
    guard type(of: object) is AnyClass else { return 0 }
    let id = ObjectIdentifier(object as AnyObject)
    let one = Gates.lock.withLock { () -> Gates.One in let g = Gates.all[id] ?? Gates.One(); g.users += 1; Gates.all[id] = g; return g }
    one.lock.lock()
    (one.owner, one.deep) = (pthread_self(), one.deep + 1)
    return 0
}
/// -1 from who isn't in it
@discardableResult public func objc_sync_exit(_ object: Any) -> Int32 {
    guard type(of: object) is AnyClass else { return 0 }
    let id = ObjectIdentifier(object as AnyObject)
    guard let one = Gates.lock.withLock({ Gates.all[id] }), let o = one.owner, pthread_equal(o, pthread_self()) != 0 else { return -1 }
    one.deep -= 1
    if one.deep == 0 { one.owner = nil }
    Gates.lock.withLock { one.users -= 1; if one.users == 0 { Gates.all[id] = nil } }
    one.lock.unlock()
    return 0
}
