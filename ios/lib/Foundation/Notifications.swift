open class NSNotification: NSObject, NSCopying, @unchecked Sendable {
    @_foreign("NSNotificationName") public struct Name: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(_ s: String) { rawValue = s }
        public init(rawValue: String) { self.rawValue = rawValue }
        public static func < (a: Name, b: Name) -> Bool { a.rawValue < b.rawValue }
    }
    public let name: Name, object: Any?, userInfo: [AnyHashable: Any]?
    public init(name: Name, object: Any?, userInfo: [AnyHashable: Any]? = nil) { (self.name, self.object, self.userInfo) = (name, object, userInfo) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open override var description: String { "\(className(type(of: self))) \(Unmanaged.passUnretained(self).toOpaque()) {name = \(name.rawValue)\(object.map { "; object = \($0)" } ?? "")\(userInfo.map { "; userInfo = \($0)" } ?? "")}" }
}
public struct Notification: Equatable, Hashable, CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public typealias Name = NSNotification.Name
    public var name: Name, object: Any?, userInfo: [AnyHashable: Any]?
    public init(name: Name, object: Any? = nil, userInfo: [AnyHashable: Any]? = nil) { (self.name, self.object, self.userInfo) = (name, object, userInfo) }
    public func hash(into h: inout Hasher) { h.combine(name) }
    public static func == (a: Notification, b: Notification) -> Bool {
        guard a.name == b.name, (a.object == nil) == (b.object == nil), (a.userInfo == nil) == (b.userInfo == nil) else { return false }
        if let x = a.object, let y = b.object, !same(x, y) { return false }
        if let x = a.userInfo, let y = b.userInfo, !same(x, y) { return false }
        return true
    }
    public var description: String { "name = \(name.rawValue), object = \(object.map { "\(Optional($0) as Any)" } ?? "nil"), userInfo = \(userInfo.map { "\(Optional($0) as Any)" } ?? "nil")" }
    public var debugDescription: String { description }
}
extension Notification: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSNotification { NSNotification(name: name, object: object, userInfo: userInfo) }
    public static func from(_ o: NSNotification) -> Notification? { Notification(name: o.name, object: o.object, userInfo: o.userInfo) }
}

/// Tells who asked, at once and in the order that they asked. The runtime adds what needs a queue, a selector or a task on top of `observe`.
open class NotificationCenter: NSObject, @unchecked Sendable {
    public final class Observer: NSObject, @unchecked Sendable {
        let name: NSNotification.Name?, told: (Notification) -> Void, order: Int
        fileprivate weak var object: AnyObject?
        /// What isn't an object is kept, and told by what it says.
        fileprivate let value: Any?
        fileprivate weak var owner: AnyObject?
        fileprivate let any: Bool, owned: Bool
        fileprivate var gone = false
        /// Who wants a message hears it as it was posted, if it was one.
        fileprivate var heard: ((Notification, Any) -> Void)?
        fileprivate init(_ name: NSNotification.Name?, _ object: Any?, _ owner: AnyObject?, _ order: Int, _ told: @escaping (Notification) -> Void) {
            // Numbers are the same object there where they are as much.
            let real = object.map { Swift.type(of: $0) is AnyClass && !($0 is NSNumber) } ?? false
            (self.name, self.object, value, self.owner, self.order, self.told, any, owned) = (name, real ? object.map { $0 as AnyObject } : nil, real ? nil : object, owner, order, told, object == nil, owner != nil)
        }
    }
    private var named: [NSNotification.Name: [Observer]] = [:], all: [Observer] = [], count = 0
    private static let one = NotificationCenter()
    open class var `default`: NotificationCenter { one }
    public override init() {}

    /// `owner`: whose it is, so that it ends with it and `removeObserver(owner)` finds it.
    @discardableResult public func observe(_ name: NSNotification.Name?, _ object: Any?, owner: AnyObject? = nil, _ told: @escaping (Notification) -> Void) -> Observer {
        count += 1
        let o = Observer(name, object, owner, count, told)
        if let name { named[name, default: []].append(o) } else { all.append(o) }
        return o
    }
    open func post(_ n: Notification) { tell(n, nil) }
    func hear(_ name: NSNotification.Name, _ object: Any?, _ told: @escaping (Notification) -> Void, _ heard: @escaping (Notification, Any) -> Void) -> Observer { let o = observe(name, object, told); o.heard = heard; return o }
    func tell(_ n: Notification, _ message: Any?) {
        var who = named[n.name] ?? []
        if !all.isEmpty { who = (who + all).sorted { $0.order < $1.order } }
        if who.isEmpty { return }
        var stale = false
        for o in who {
            if o.gone { continue }
            if o.owned && o.owner == nil || !o.any && o.object == nil && o.value == nil { stale = true; continue }
            if !o.any { guard let from = n.object, o.value.map({ same($0, from) }) ?? (o.object === from as AnyObject) else { continue } }
            if let message, let heard = o.heard { heard(n, message) } else { o.told(n) }
        }
        if stale { sweep(n.name) }
    }
    private func sweep(_ name: NSNotification.Name) {
        let dead = { (o: Observer) in o.owned && o.owner == nil || !o.any && o.object == nil && o.value == nil }
        named[name]?.removeAll(where: dead)
        if named[name]?.isEmpty ?? false { named[name] = nil }
        all.removeAll(where: dead)
    }
    open func post(name: NSNotification.Name, object: Any?, userInfo: [AnyHashable: Any]? = nil) { if named[name] == nil, all.isEmpty { return }; post(Notification(name: name, object: object, userInfo: userInfo)) }
    open func removeObserver(_ who: Any) { removeObserver(who, name: nil, object: nil) }
    open func removeObserver(_ who: Any, name: NSNotification.Name?, object: Any?) {
        let who = who as AnyObject, from = object.map { $0 as AnyObject }
        func goes(_ o: Observer) -> Bool {
            // What `observe` gave goes whatever else is said.
            guard o === who || o.owned && o.owner === who, o === who || name == nil || o.name == name, o === who || from == nil || o.object === from else { return false }
            o.gone = true
            return true
        }
        if let o = who as? Observer {
            if let n = o.name { named[n]?.removeAll(where: goes); if named[n]?.isEmpty ?? false { named[n] = nil } } else { all.removeAll(where: goes) }
            return
        }
        for n in name.map({ [$0] }) ?? Array(named.keys) { named[n]?.removeAll(where: goes); if named[n]?.isEmpty ?? false { named[n] = nil } }
        all.removeAll(where: goes)
    }
}
