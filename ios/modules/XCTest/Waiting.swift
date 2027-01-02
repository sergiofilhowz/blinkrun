import Foundation

// What a test waits for.

open class XCTestExpectation: NSObject, @unchecked Sendable {
    open var expectationDescription: String
    private let lock = NSLock()
    private var said = 0, place = 0
    open var expectedFulfillmentCount = 1 { didSet { if expectedFulfillmentCount < 1 { Going.breaks("API violation - fulfillment count must be greater than 0.") } } }
    open var isInverted = false, assertForOverFulfill = false
    /// Somebody waits for it, or has.
    fileprivate(set) var isAwaited = false
    /// Where it was made
    let made: String
    nonisolated(unsafe) private static var order = 0
    public init(description d: String = "no description provided") { (expectationDescription, made) = (d, _callerLine()) }
    open override var description: String { expectationDescription }
    open override var debugDescription: String { expectationDescription }
    /// Somebody begins to wait.
    func begin() {}
    /// Asked for while somebody waits.
    func look() {}
    /// Nobody waits any longer.
    func end() {}
    open func fulfill() {
        let over = lock.withLock { said += 1; if said == expectedFulfillmentCount { Self.order += 1; place = Self.order }; return said > expectedFulfillmentCount && assertForOverFulfill }
        if over { Going.breaks("API violation - multiple calls made to -[XCTestExpectation fulfill] for \(expectationDescription).") }
    }
    /// `fulfill()` without an end to the test where it is one too many
    func meet() { if !met { fulfill() } }
    var met: Bool { lock.withLock { said >= expectedFulfillmentCount } }
    /// Which one of all that were met it was
    var turn: Int { lock.withLock { place } }
}
/// How an object is written in what an expectation says.
private func words(_ o: Any) -> String { o is NSObject && !(o is NSString) && !(o is NSNumber) ? "\(o)" : "\"\(o)\"" }

/// It is met once the predicate holds.
open class XCTNSPredicateExpectation: XCTestExpectation, @unchecked Sendable {
    public typealias Handler = @Sendable () -> Bool
    public let predicate: NSPredicate, object: Any?
    open var handler: (() -> Bool)?
    /// When it is asked next: a second after somebody began to wait, and each second from there on
    private var next = Double.infinity
    public init(predicate: NSPredicate, object: Any?) { (self.predicate, self.object) = (predicate, object); super.init(description: "Expect predicate `\(predicate.predicateFormat)`\(object.map { " for object \($0)" } ?? "")") }
    override func begin() { next = ProcessInfo.processInfo.systemUptime + 1 }
    override func look() {
        guard !met, ProcessInfo.processInfo.systemUptime >= next else { return }
        next += 1
        if predicate.evaluate(with: object), handler?() ?? true { meet() }
    }
}
/// It is met by a notification.
open class XCTNSNotificationExpectation: XCTestExpectation, @unchecked Sendable {
    public typealias Handler = @Sendable (Notification) -> Bool
    public let notificationName: Notification.Name, observedObject: Any?, notificationCenter: NotificationCenter
    open var handler: ((Notification) -> Bool)?
    private var token: (any NSObjectProtocol)?
    public convenience init(name: Notification.Name) { self.init(name: name, object: nil) }
    public convenience init(name: Notification.Name, object: Any?) { self.init(name: name, object: object, notificationCenter: .default) }
    public init(name: Notification.Name, object: Any?, notificationCenter: NotificationCenter) {
        (notificationName, observedObject, self.notificationCenter) = (name, object, notificationCenter)
        super.init(description: "Expect notification '\(name.rawValue)' from \(object.map { "\($0)" } ?? "any object")")
        token = notificationCenter.addObserver(forName: name, object: object, queue: nil) { [weak self] n in if let self, handler?(n) ?? true { meet() } }
    }
    override func end() { if let token { notificationCenter.removeObserver(token) }; token = nil }
    deinit { if let token { notificationCenter.removeObserver(token) } }
}
/// It is met by one between processes, which has no more than a name.
open class XCTDarwinNotificationExpectation: XCTestExpectation, @unchecked Sendable {
    public typealias Handler = @Sendable () -> Bool
    public let notificationName: String
    open var handler: (() -> Bool)?
    private var seen = 0
    private var all: Int { _DarwinNotes.count(notificationName) }
    public init(notificationName n: String) { notificationName = n; super.init(description: "Expect Darwin notification '\(n)'"); seen = all }
    override func look() { let now = all; while seen < now, !met { seen += 1; if handler?() ?? true { meet() } } }
}
/// It is met by a change of a key.
open class XCTKVOExpectation: XCTestExpectation, @unchecked Sendable {
    public typealias Handler = @Sendable (Any, [AnyHashable: Any]) -> Bool
    private final class Eye: NSObject {
        weak var of: XCTKVOExpectation?
        override func observeValue(forKeyPath k: String?, of o: Any?, change c: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) { of?.seen(c ?? [:]) }
    }
    public let keyPath: String, observedObject: Any, expectedValue: Any?, options: NSKeyValueObservingOptions
    private let eye = Eye(), isPlain: Bool
    open var handler: ((Any, [AnyHashable: Any]) -> Bool)?
    public init(keyPath: String, object: Any, expectedValue: Any?, options: NSKeyValueObservingOptions = []) {
        (self.keyPath, observedObject, self.expectedValue, self.options, isPlain) = (keyPath, object, expectedValue, options, expectedValue == nil)
        super.init(description: "Expect \(expectedValue == nil ? "change to" : "value of") '\(keyPath)' of \(object)\(expectedValue.map { " to be '\($0)'" } ?? "")")
        eye.of = self
        (object as? NSObject)?.addObserver(eye, forKeyPath: keyPath, options: options, context: nil)
        if !isPlain { seen([:]) }
    }
    public convenience init(keyPath: String, object: Any, expectedValue: Any?) { self.init(keyPath: keyPath, object: object, expectedValue: expectedValue, options: []) }
    public convenience init(keyPath: String, object: Any) { self.init(keyPath: keyPath, object: object, expectedValue: nil) }
    private func seen(_ c: [NSKeyValueChangeKey: Any]) {
        if let handler { if handler(observedObject, Dictionary(uniqueKeysWithValues: c.map { (AnyHashable($0.key.rawValue), $0.value) })) { meet() }; return }
        if isPlain { return meet() }
        guard let now = (observedObject as? NSObject)?.value(forKeyPath: keyPath) as? NSObject, let wanted = expectedValue as? NSObject else { return }
        if now.isEqual(wanted) { meet() }
    }
    private var isOver = false
    override func end() { if !isOver { isOver = true; (observedObject as? NSObject)?.removeObserver(eye, forKeyPath: keyPath) } }
    deinit { end() }
}
/// The same, by a key path of Swift.
public final class XCTKeyPathExpectation<T: NSObject, V>: XCTestExpectation, @unchecked Sendable {
    public typealias SynchronousFilter = @Sendable (T, NSKeyValueObservedChange<V>) -> Bool
    public typealias AsynchronousFilter = @Sendable (T, NSKeyValueObservedChange<V>) async -> Bool
    public typealias Predicate = @Sendable (T, NSKeyValueObservedChange<V>) async -> Bool
    public let keyPath: KeyPath<T, V>, observedObject: T, options: NSKeyValueObservingOptions
    public private(set) var expectedValue: V?
    private var eye: NSKeyValueObservation?
    private init(_ k: KeyPath<T, V>, _ o: T, _ w: NSKeyValueObservingOptions, _ value: V?, _ f: @escaping (XCTKeyPathExpectation, T, NSKeyValueObservedChange<V>) -> Void) {
        (keyPath, observedObject, options, expectedValue) = (k, o, w, value)
        super.init(description: "Expect \(value == nil ? "change to" : "value of") '\(k)' of \(o)\(value.map { " to be '\($0)'" } ?? "")")
        eye = o.observe(k, options: w) { [weak self] o, c in if let self { f(self, o, c) } }
    }
    public convenience init(keyPath: KeyPath<T, V>, observedObject: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], expectedValue: V) where V: Equatable {
        self.init(keyPath, observedObject, options, expectedValue) { me, o, _ in if o[keyPath: keyPath] == expectedValue { me.meet() } }
    }
    public convenience init(keyPath: KeyPath<T, V>, observedObject: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], filter: SynchronousFilter? = nil) {
        self.init(keyPath, observedObject, options, nil) { me, o, c in if filter?(o, c) ?? true { me.meet() } }
    }
    @_disfavoredOverload public convenience init(keyPath: KeyPath<T, V>, observedObject: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], filter: AsynchronousFilter?) {
        self.init(keyPath, observedObject, options, nil) { me, o, c in Task { @MainActor in if await filter?(o, c) ?? true { me.meet() } } }
    }
    @_disfavoredOverload public convenience init(keyPath: KeyPath<T, V>, observedObject: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], predicate: Predicate?) {
        self.init(keyPath: keyPath, observedObject: observedObject, options: options, filter: predicate)
    }
    override func end() { eye?.invalidate(); eye = nil }
}

@preconcurrency public protocol XCTWaiterDelegate: NSObjectProtocol {
    func waiter(_ w: XCTWaiter, didTimeoutWithUnfulfilledExpectations all: [XCTestExpectation])
    func waiter(_ w: XCTWaiter, fulfillmentDidViolateOrderingConstraintsFor e: XCTestExpectation, requiredExpectation r: XCTestExpectation)
    func waiter(_ w: XCTWaiter, didFulfillInvertedExpectation e: XCTestExpectation)
    func nestedWaiter(_ w: XCTWaiter, wasInterruptedByTimedOutWaiter outer: XCTWaiter)
}
extension XCTWaiterDelegate {
    public func waiter(_ w: XCTWaiter, didTimeoutWithUnfulfilledExpectations all: [XCTestExpectation]) {}
    public func waiter(_ w: XCTWaiter, fulfillmentDidViolateOrderingConstraintsFor e: XCTestExpectation, requiredExpectation r: XCTestExpectation) {}
    public func waiter(_ w: XCTWaiter, didFulfillInvertedExpectation e: XCTestExpectation) {}
    public func nestedWaiter(_ w: XCTWaiter, wasInterruptedByTimedOutWaiter outer: XCTWaiter) {}
}
/// Waits, and tells its delegate what went wrong.
open class XCTWaiter: NSObject, @unchecked Sendable {
    @_foreign("XCTWaiterResult") public enum Result: Int, Sendable { case completed = 1, timedOut, incorrectOrder, invertedFulfillment, interrupted }
    open private(set) var fulfilledExpectations: [XCTestExpectation] = []
    open weak var delegate: (any XCTWaiterDelegate)?
    /// Where a test waits, when it says so, and for how long
    var place: (String, UInt)?, timeout: TimeInterval = 0
    /// Nobody's stack waits, or somebody has to be told first: what goes wrong is heard as if another thread had found it.
    var isLater = false
    public init(delegate: (any XCTWaiterDelegate)?) { self.delegate = delegate }
    public convenience override init() { self.init(delegate: nil) }

    /// What is known by now: how it ended, or nil while it goes on.
    enum State { case met, inverted(XCTestExpectation), order(XCTestExpectation, needed: XCTestExpectation), missing([XCTestExpectation]), cut(by: XCTWaiter) }
    private static func state(_ all: [XCTestExpectation], _ order: Bool, late: Bool) -> State? {
        if Thread.isMainThread { _DarwinNotes.pull?() }
        // What is found only when it is too late doesn't count.
        if !late { for e in all { e.look() } }
        if let e = all.first(where: { $0.isInverted && $0.met }) { return .inverted(e) }
        let wanted = all.filter { !$0.isInverted }
        if order {
            for (i, e) in wanted.enumerated() where e.met { if let needed = wanted[..<i].first(where: { !$0.met || $0.turn > e.turn }) { return .order(e, needed: needed) } }
        }
        // One that isn't to come is waited for until the end.
        if wanted.allSatisfy(\.met), late || wanted.count == all.count { return .met }
        return late ? .missing(wanted.filter { !$0.met }) : nil
    }
    private func begin(_ all: [XCTestExpectation], _ t: TimeInterval) {
        timeout = t
        if Set(all.map(ObjectIdentifier.init)).count < all.count { Going.breaks("API violation - each expectation can appear only once in the 'expectations' parameter.") }
        end = t.isFinite ? ProcessInfo.processInfo.systemUptime + t : .infinity
        for e in all {
            e.begin()
            if e.isAwaited { Going.breaks("API violation - expectations can only be waited on once, `\(e.expectationDescription)` has already been waited on") }
            e.isAwaited = true
        }
    }
    /// When it stops, and those that wait on the main thread, each inside of the one before it
    private var end = TimeInterval.infinity
    nonisolated(unsafe) private static var waiting: [XCTWaiter] = []
    func look(_ all: [XCTestExpectation], _ timeout: TimeInterval, _ order: Bool) -> State {
        _Looks.add()
        begin(all, timeout)
        let main = Thread.isMainThread
        if main { Self.waiting.append(self) }
        defer { if main { Self.waiting.removeLast() }; for e in all { e.end() } }
        while true {
            let now = ProcessInfo.processInfo.systemUptime
            if let s = Self.state(all, order, late: end <= now) { return s }
            if main, let outer = Self.waiting.first(where: { $0 !== self && $0.end <= now }) { return .cut(by: outer) }
            let some = min(end - now, 0.01)
            // Another thread's loop has nothing to wait for of its own.
            if !RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: some)) { Thread.sleep(forTimeInterval: min(some, 0.002)) }
        }
    }
    private func look(_ all: [XCTestExpectation], _ timeout: TimeInterval, _ order: Bool) async -> State {
        _Looks.add()
        isLater = true
        begin(all, timeout)
        defer { for e in all { e.end() } }
        while true {
            if let pull = _DarwinNotes.pull, !Thread.isMainThread { await MainActor.run { pull() } }
            if let s = Self.state(all, order, late: end <= ProcessInfo.processInfo.systemUptime) { return s }
            try? await Task.sleep(for: .milliseconds(2))
        }
    }
    func over(_ s: State) -> Result {
        switch s {
        case .met: return .completed
        case .inverted(let e): delegate?.waiter(self, didFulfillInvertedExpectation: e); return .invertedFulfillment
        case .order(let e, let r): delegate?.waiter(self, fulfillmentDidViolateOrderingConstraintsFor: e, requiredExpectation: r); return .incorrectOrder
        case .missing(let m): delegate?.waiter(self, didTimeoutWithUnfulfilledExpectations: m); return .timedOut
        case .cut(let outer): delegate?.nestedWaiter(self, wasInterruptedByTimedOutWaiter: outer); return .interrupted
        }
    }
    private func over(_ all: [XCTestExpectation], _ s: State) -> Result { fulfilledExpectations += all.filter(\.met).sorted { $0.turn < $1.turn }; return over(s) }
    @discardableResult open func wait(for all: [XCTestExpectation]) -> Result { wait(for: all, timeout: .infinity, enforceOrder: false) }
    @discardableResult open func wait(for all: [XCTestExpectation], timeout: TimeInterval) -> Result { wait(for: all, timeout: timeout, enforceOrder: false) }
    @discardableResult open func wait(for all: [XCTestExpectation], enforceOrder: Bool) -> Result { wait(for: all, timeout: .infinity, enforceOrder: enforceOrder) }
    @discardableResult open func wait(for all: [XCTestExpectation], timeout: TimeInterval, enforceOrder: Bool) -> Result { over(all, look(all, timeout, enforceOrder)) }
    @discardableResult open func fulfillment(of all: [XCTestExpectation], timeout: TimeInterval = .infinity, enforceOrder: Bool = false) async -> Result { over(all, await look(all, timeout, enforceOrder)) }
    @discardableResult open class func wait(for all: [XCTestExpectation]) -> Result { wait(for: all, timeout: .infinity, enforceOrder: false) }
    @discardableResult open class func wait(for all: [XCTestExpectation], timeout: TimeInterval) -> Result { wait(for: all, timeout: timeout, enforceOrder: false) }
    @discardableResult open class func wait(for all: [XCTestExpectation], enforceOrder: Bool) -> Result { wait(for: all, timeout: .infinity, enforceOrder: enforceOrder) }
    @discardableResult open class func wait(for all: [XCTestExpectation], timeout: TimeInterval, enforceOrder: Bool) -> Result { XCTWaiter().wait(for: all, timeout: timeout, enforceOrder: enforceOrder) }
    @discardableResult open class func fulfillment(of all: [XCTestExpectation], timeout: TimeInterval = .infinity, enforceOrder: Bool = false) async -> Result { await XCTWaiter().fulfillment(of: all, timeout: timeout, enforceOrder: enforceOrder) }
}
