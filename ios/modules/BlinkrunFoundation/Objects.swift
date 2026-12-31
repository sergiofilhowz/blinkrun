@_exported import Foundation
@_exported import FoundationNetworking
@_exported import Dispatch
@_exported import Observation
@_exported import Darwin

// What an app takes from the Objective-C runtime. There is none here: a selector carries its method, and a key that can
// be observed says itself when it changed.

/// A method by its Objective-C name. `#selector(x)` becomes `Selector("x:", Type.x(_:))`, so it can be called.
public struct Selector: Hashable, ExpressibleByStringLiteral, CustomStringConvertible, @unchecked Sendable {
    public let name: String
    let call: (@MainActor (AnyObject, Any?, Any?) -> Any?)?
    /// Whether an object is of the class that the method is of.
    let of: (AnyObject) -> Bool

    public init(_ name: String) { (self.name, call, of) = (name, nil, { _ in false }) }
    public func fits(_ target: AnyObject) -> Bool { of(target) }
    public init(stringLiteral name: String) { self.init(name) }

    public init<T, R>(_ name: String, _ method: @escaping @MainActor (T) -> @MainActor () -> R) {
        (self.name, call, of) = (name, { on, _, _ in method(on as! T)() }, { $0 is T })
    }
    public init<T, A, R>(_ name: String, _ method: @escaping @MainActor (T) -> @MainActor (A) -> R) {
        (self.name, call, of) = (name, { on, a, _ in method(on as! T)(a as! A) }, { $0 is T })
    }
    public init<T, A, B, R>(_ name: String, _ method: @escaping @MainActor (T) -> @MainActor (A, B) -> R) {
        (self.name, call, of) = (name, { on, a, b in method(on as! T)(a as! A, b as! B) }, { $0 is T })
    }

    public static func == (a: Selector, b: Selector) -> Bool { a.name == b.name }
    public func hash(into h: inout Hasher) { h.combine(name) }
    public var description: String { name }

    @MainActor @discardableResult public func send(to target: AnyObject, _ a: Any? = nil, _ b: Any? = nil) -> Any? {
        if let call { return call(target, a, b) }
        guard let named = (target as? NamedMethods)?.method(named: name) else { unready("\(type(of: target)) \(name)") }
        return named(a)
    }
}

/// An object some of whose methods answer to a name alone, as in `perform(NSSelectorFromString("x:"))`.
@MainActor public protocol NamedMethods: AnyObject {
    func method(named: String) -> ((Any?) -> Any?)?
}

public func NSSelectorFromString(_ name: String) -> Selector { Selector(name) }
public func NSStringFromSelector(_ selector: Selector) -> String { selector.name }

extension NSObject {
    @MainActor @discardableResult public func perform(_ selector: Selector!, with a: Any? = nil, with b: Any? = nil) -> Unmanaged<AnyObject>? {
        selector.send(to: self, a, b).map { Unmanaged.passUnretained($0 as AnyObject) }
    }

    @MainActor public func perform(_ selector: Selector, with a: Any?, afterDelay delay: TimeInterval, inModes modes: [RunLoop.Mode] = [.default]) {
        let timer = Timer(timeInterval: delay, repeats: false) { [self] timer in
            MainActor.assumeIsolated {
                Delayed.waiting.removeAll { $0.timer === timer }
                selector.send(to: self, a)
            }
        }
        Delayed.waiting.append((self, selector, timer))
        for mode in modes { RunLoop.main.add(timer, forMode: mode) }
    }

    @MainActor public class func cancelPreviousPerformRequests(withTarget target: Any, selector: Selector? = nil, object: Any? = nil) {
        Delayed.waiting.removeAll {
            guard $0.target === target as AnyObject, selector == nil || $0.selector == selector else { return false }
            $0.timer.invalidate()
            return true
        }
    }

    @MainActor public func responds(to selector: Selector) -> Bool { selector.call != nil || (self as? NamedMethods)?.method(named: selector.name) != nil }
    public func value(forKey key: String) -> Any? {
        guard let keyed = self as? NamedValues else { unready("\(type(of: self)) value(forKey: \"\(key)\")") }
        return keyed.namedValue(key)
    }
    public func value(forKeyPath path: String) -> Any? {
        if let whole = (self as? NamedPaths)?.namedPath(path) { return whole }
        return path.split(separator: ".").reduce(self as Any?) { ($0 as? NSObject)?.value(forKey: String($1)) }
    }
}

/// An object whose values can be read by name, as with Objective-C's key-value coding.
public protocol NamedValues: AnyObject {
    func namedValue(_ key: String) -> Any?
}

/// An object that knows some paths as a whole, as a layer's `transform.scale.x`.
public protocol NamedPaths: AnyObject {
    func namedPath(_ path: String) -> Any?
}

@MainActor private enum Delayed {
    static var waiting: [(target: NSObject, selector: Selector, timer: Timer)] = []
}

extension Timer {
    public convenience init(timeInterval: TimeInterval, target: Any, selector: Selector, userInfo: Any?, repeats: Bool) {
        nonisolated(unsafe) let on = target as AnyObject
        self.init(timeInterval: timeInterval, repeats: repeats) { timer in _ = MainActor.assumeIsolated { selector.send(to: on, timer) } }
    }
    public class func scheduledTimer(timeInterval: TimeInterval, target: Any, selector: Selector, userInfo: Any?, repeats: Bool) -> Timer {
        let timer = Timer(timeInterval: timeInterval, target: target, selector: selector, userInfo: userInfo, repeats: repeats)
        RunLoop.current.add(timer, forMode: .default)
        return timer
    }
}

extension NotificationCenter {
    public func addObserver(_ observer: Any, selector: Selector, name: Notification.Name?, object: Any?) {
        nonisolated(unsafe) weak var on = observer as AnyObject
        let token = addObserver(forName: name, object: object, queue: nil) { note in
            nonisolated(unsafe) let note = note
            MainActor.assumeIsolated { if let on { selector.send(to: on, note) } }
        }
        SelectorObservers.lock.withLock { SelectorObservers.all.append((observer as AnyObject, name, token)) }
    }
    /// Ends what `addObserver(_:selector:name:object:)` began for an object.
    public func stopObserving(_ observer: AnyObject, name: Notification.Name? = nil) {
        SelectorObservers.lock.withLock {
            SelectorObservers.all.removeAll {
                guard $0.on === observer, name == nil || $0.name == name else { return false }
                removeObserver($0.token)
                return true
            }
        }
    }
}

private enum SelectorObservers {
    static let lock = NSLock()
    nonisolated(unsafe) static var all: [(on: AnyObject, name: Notification.Name?, token: any NSObjectProtocol)] = []
}

// MARK: Observing a key

public struct NSKeyValueObservingOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let new = Self(rawValue: 1), old = Self(rawValue: 2), initial = Self(rawValue: 4), prior = Self(rawValue: 8)
}

public struct NSKeyValueObservedChange<Value> {
    public let newValue: Value?
    public let oldValue: Value?
    public let isPrior = false
}

public final class NSKeyValueObservation: NSObject, @unchecked Sendable {
    private var end: (() -> Void)?
    init(_ end: @escaping () -> Void) { self.end = end }
    public func invalidate() { end?(); end = nil }
    deinit { end?() }
}

/// Who watches the keys of one object.
public final class KeyWatchers: @unchecked Sendable {
    fileprivate var all: [(id: Int, key: AnyKeyPath, told: (Any?, Any?) -> Void)] = []
    private var last = 0
    public init() {}
    fileprivate func add(_ key: AnyKeyPath, _ told: @escaping (Any?, Any?) -> Void) -> Int { last += 1; all.append((last, key, told)); return last }
    fileprivate func remove(_ id: Int) { all.removeAll { $0.id == id } }
    public var isEmpty: Bool { all.isEmpty }
}

/// An object with keys that can be observed. Its class calls `changed` where a key gets a new value.
public protocol KeyValueObserving: AnyObject {
    var watchers: KeyWatchers { get }
}

extension KeyValueObserving {
    public func observe<Value>(_ key: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        let id = watchers.add(key) { [weak self] old, new in
            guard let self else { return }
            changeHandler(self, NSKeyValueObservedChange(newValue: options.contains(.new) ? new as? Value : nil, oldValue: options.contains(.old) ? old as? Value : nil))
        }
        if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(newValue: options.contains(.new) ? self[keyPath: key] : nil, oldValue: nil)) }
        return NSKeyValueObservation { [weak watchers] in watchers?.remove(id) }
    }
    public func changed<Root, Value>(_ key: KeyPath<Root, Value>, from old: Value, to new: Value) {
        guard !watchers.isEmpty else { return }
        for one in watchers.all where one.key == key { one.told(old, new) }
    }
}

// MARK: Tables of weak references

public struct NSPointerFunctions {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let strongMemory = Self([]), weakMemory = Self(rawValue: 5), objectPersonality = Self([]), objectPointerPersonality = Self(rawValue: 512)
    }
}

public final class NSMapTable<Key: AnyObject, Value: AnyObject>: NSObject, @unchecked Sendable {
    private struct Slot {
        weak var weakKey: Key?
        var key: Key?
        weak var weakValue: Value?
        var value: Value?
    }
    private var slots: [ObjectIdentifier: Slot] = [:]
    private let weakKeys: Bool, weakValues: Bool

    public init(keyOptions: NSPointerFunctions.Options, valueOptions: NSPointerFunctions.Options, capacity: Int = 0) {
        (weakKeys, weakValues) = (keyOptions.contains(.weakMemory), valueOptions.contains(.weakMemory))
    }
    public static func strongToStrongObjects() -> NSMapTable { NSMapTable(keyOptions: .strongMemory, valueOptions: .strongMemory) }
    public static func weakToStrongObjects() -> NSMapTable { NSMapTable(keyOptions: .weakMemory, valueOptions: .strongMemory) }
    public static func strongToWeakObjects() -> NSMapTable { NSMapTable(keyOptions: .strongMemory, valueOptions: .weakMemory) }
    public static func weakToWeakObjects() -> NSMapTable { NSMapTable(keyOptions: .weakMemory, valueOptions: .weakMemory) }

    private func alive(_ slot: Slot) -> (Key, Value)? {
        guard let key = slot.key ?? slot.weakKey, let value = slot.value ?? slot.weakValue else { return nil }
        return (key, value)
    }
    public func object(forKey key: Key?) -> Value? {
        guard let key, let slot = slots[ObjectIdentifier(key)], let (own, value) = alive(slot), own === key else { return nil }
        return value
    }
    public func setObject(_ value: Value?, forKey key: Key?) {
        guard let key else { return }
        slots = slots.filter { alive($0.value) != nil }
        slots[ObjectIdentifier(key)] = value.map { Slot(weakKey: key, key: weakKeys ? nil : key, weakValue: $0, value: weakValues ? nil : $0) }
    }
    public func removeObject(forKey key: Key?) { if let key { slots[ObjectIdentifier(key)] = nil } }
    public func removeAllObjects() { slots = [:] }
    public var count: Int { slots.values.count { alive($0) != nil } }
    public func keyEnumerator() -> NSEnumerator { slots.values.compactMap { alive($0)?.0 as Any? }.nsEnumerator }
    public func objectEnumerator() -> NSEnumerator? { slots.values.compactMap { alive($0)?.1 as Any? }.nsEnumerator }
    public func dictionaryRepresentation() -> [AnyHashable: Any] {
        Dictionary(uniqueKeysWithValues: slots.values.compactMap(alive).compactMap { key, value in (key as? AnyHashable).map { ($0, value as Any) } })
    }
}

extension Array where Element == Any {
    fileprivate var nsEnumerator: NSEnumerator { Listed(self) }
}

private final class Listed: NSEnumerator {
    private var left: ArraySlice<Any>
    init(_ all: [Any]) { left = all[...] }
    override func nextObject() -> Any? { left.popFirst() }
}

public final class NSHashTable<Object: AnyObject>: NSObject, @unchecked Sendable {
    private struct Slot { weak var weakly: Object?; var strongly: Object? }
    private var slots: [ObjectIdentifier: Slot] = [:]
    private let weakly: Bool

    public init(options: NSPointerFunctions.Options, capacity: Int = 0) { weakly = options.contains(.weakMemory) }
    public static func weakObjects() -> NSHashTable { NSHashTable(options: .weakMemory) }

    public func add(_ object: Object?) {
        guard let object else { return }
        slots = slots.filter { $0.value.weakly != nil }
        slots[ObjectIdentifier(object)] = Slot(weakly: object, strongly: weakly ? nil : object)
    }
    public func remove(_ object: Object?) { if let object { slots[ObjectIdentifier(object)] = nil } }
    public func removeAllObjects() { slots = [:] }
    public func contains(_ object: Object?) -> Bool { object.map { slots[ObjectIdentifier($0)]?.weakly === $0 } ?? false }
    public func member(_ object: Object?) -> Object? { contains(object) ? object : nil }
    public var allObjects: [Object] { slots.values.compactMap(\.weakly) }
    public var anyObject: Object? { allObjects.first }
    public var count: Int { allObjects.count }
}
