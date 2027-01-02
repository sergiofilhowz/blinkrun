// Threads and what they wait for each other with. The runtime has one thread of the system's: a `Thread` is a stack of its own, and
// goes on when the others wait. Between two waits nothing else runs, so none of this is guarded.

@_foreign("NSQualityOfService") public enum QualityOfService: Int, Sendable { case userInteractive = 33, userInitiated = 25, utility = 17, background = 9, `default` = -1 }

open class Thread: NSObject, @unchecked Sendable {
    /// Those that run, by their stack
    private static var running: [Int: Thread] = [:]
    private static let first: Thread = { let t = Thread(); t.serial = 1; t.begun = true; return t }()
    private var body: (() -> Void)?
    private var serial = 0, begun = false, ended = false
    public private(set) var isCancelled = false
    private var given: String?
    open var name: String? { get { given ?? (isMain ? "main" : "") } set { given = newValue } }
    open var stackSize = 512 << 10
    open var threadPriority = 0.5
    open var qualityOfService = QualityOfService.default
    public private(set) lazy var threadDictionary = NSMutableDictionary()
    private var isMain: Bool { self === Thread.first }

    public override init() {}
    public convenience init(block: @escaping @Sendable () -> Void) { self.init(); body = block }

    open func main() { body?() }
    open func start() {
        precondition(!begun, "*** -[NSThread start]: attempt to start the thread again")
        begun = true
        _ = _spawn({ [self] in
            serial = _stackSerial()
            Thread.running[serial] = self
            if !isCancelled { main() }
            Thread.end(self)
        }, room: stackSize)
    }
    private static func end(_ t: Thread) {
        t.ended = true
        running[t.serial] = nil
        RunLoop.forget(t)
    }
    open func cancel() { isCancelled = true }
    open var isExecuting: Bool { begun && !ended }
    open var isFinished: Bool { ended }
    open var isMainThread: Bool { isMain }

    @available(*, noasync, message: "Work intended for the main actor should be marked with @MainActor") open class var isMainThread: Bool { _onMain() }
    open class var main: Thread { first }
    @available(*, noasync, message: "Thread.current cannot be used from async contexts.") open class var current: Thread {
        if isMainThread { return first }
        // (What an actor does where its executor has it done is on the executor's thread.)
        let serial = _hostSerial()
        if let one = running[serial] { return one }
        // A queue's or a task's: it is known for as long as somebody asks for it.
        if let one = passing.object(forKey: serial) { return one }
        let one = Thread()
        (one.serial, one.begun) = (serial, true)
        passing.keep(one, serial)
        return one
    }
    /// The few that were asked about last
    private struct Passing {
        var all: [(Int, Thread)] = []
        func object(forKey key: Int) -> Thread? { all.first { $0.0 == key }?.1 }
        mutating func keep(_ t: Thread, _ key: Int) { if all.count == 64 { all.removeFirst() }; all.append((key, t)) }
    }
    private static var passing = Passing()

    open class func isMultiThreaded() -> Bool { true }
    open class func detachNewThread(_ block: @escaping @Sendable () -> Void) { Thread(block: block).start() }
    @available(*, noasync, message: "Use Task.sleep(until:clock:) instead.") open class func sleep(until date: Date) { sleep(forTimeInterval: date.timeIntervalSinceNow) }
    @available(*, noasync, message: "Use Task.sleep(until:clock:) instead.") open class func sleep(forTimeInterval interval: TimeInterval) { if interval > 0 { _rest(until: _uptime(after: interval)) } else { _yieldStack() } }
    /// What the stack holds stays: nothing of it runs again.
    @available(*, noasync, message: "Threads used in asynchronous contexts cannot be explicitly exited.") open class func exit() {
        let t = current
        if t.isMain { _native_exit(0) }
        end(t)
        while true { _park() }
    }
    open class func setThreadPriority(_ p: Double) -> Bool { true }
    @available(*, noasync, message: "Threads used in asynchronous context cannot get priorities.") open class func threadPriority() -> Double { 0.5 }
    /// As `backtrace_symbols` writes them, but with the names as they are in the program and not as a linker has them.
    open class var callStackSymbols: [String] {
        calls().enumerated().map { i, c in
            let image = c.0 == "XCTest" ? "XCTestCore" : c.0, number = "\(i)", address = String(c.2, radix: 16)
            return number + String(repeating: " ", count: max(4 - number.count, 1)) + image + String(repeating: " ", count: max(36 - image.utf8.count, 1)) + "0x" + String(repeating: "0", count: 16 - address.count) + address + " " + c.1 + " + \(c.3)"
        }
    }
    open class var callStackReturnAddresses: [NSNumber] { calls().map { NSNumber(value: $0.2) } }
    private static func calls() -> [(String, String, UInt, Int)] {
        _calls().split(separator: "\n").compactMap { line in
            let parts = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard parts.count == 4, !(parts[0] == "Foundation" && parts[1].contains("calls()")), !parts[1].contains("callStack") else { return nil }
            return (String(parts[0]), String(parts[1]), UInt(parts[2])!, Int(parts[3])!)
        }
    }
    open override var description: String { "<NSThread: \(Unmanaged.passUnretained(self).toOpaque())>{number = \(serial), name = \(isMain ? "main" : given ?? "(null)")}" }
}
/// The runtime's clock so many seconds from now.
func _uptime(after seconds: TimeInterval) -> UInt64 { seconds <= 0 ? _now(0) : seconds >= 1e9 ? .max : _now(0) + UInt64(seconds * 1e9) }

// MARK: Locks

public protocol NSLocking {
    @available(*, noasync, message: "Use async-safe scoped locking instead") func lock()
    @available(*, noasync, message: "Use async-safe scoped locking instead") func unlock()
}
extension NSLocking {
    public func withLock<R>(_ body: () throws -> R) rethrows -> R {
        lock()
        defer { unlock() }
        return try body()
    }
}

open class NSLock: NSObject, NSLocking, @unchecked Sendable {
    private var held = false
    private var line: _Line?
    open var name: String?
    public override init() {}
    /// Who has waited gets it from who lets it go.
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock() { if held { wait(.max) } else { held = true } }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func `try`() -> Bool { if held { return false }; held = true; return true }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock(before limit: Date) -> Bool { `try`() || wait(_uptime(after: limit.timeIntervalSinceNow)) }
    @discardableResult private func wait(_ until: UInt64) -> Bool {
        let own = line ?? _Line()
        line = own
        return own.wait(until: until)
    }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func unlock() { if line == nil || !line!.callOne() { held = false } }
}
open class NSRecursiveLock: NSObject, NSLocking, @unchecked Sendable {
    // -1: nobody's but the one's who has waited longest
    private var owner = 0, count = 0
    private let line = _Line()
    open var name: String?
    fileprivate var isMine: Bool { owner == _stackSerial() }
    public override init() {}
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock() {
        let me = _stackSerial()
        if owner != 0 && owner != me { line.wait() }
        owner = me
        count += 1
    }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func `try`() -> Bool {
        let me = _stackSerial()
        if owner != 0 && owner != me { return false }
        owner = me
        count += 1
        return true
    }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock(before limit: Date) -> Bool {
        let until = _uptime(after: limit.timeIntervalSinceNow)
        if `try`() { return true }
        if !line.wait(until: until) { return false }
        (owner, count) = (_stackSerial(), 1)
        return true
    }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func unlock() {
        count -= 1
        if count <= 0 { (owner, count) = (line.callOne() ? -1 : 0, 0) }
    }
}
/// `@synchronized` of Objective-C: one lock for each object, there while somebody has it or waits for it.
nonisolated(unsafe) private var synchronized: [ObjectIdentifier: (lock: NSRecursiveLock, users: Int)] = [:]
@discardableResult public func objc_sync_enter(_ obj: Any) -> Int32 {
    let key = ObjectIdentifier(obj as AnyObject), known = synchronized[key], lock = known?.lock ?? NSRecursiveLock()
    synchronized[key] = (lock, (known?.users ?? 0) + 1)
    lock.lock()
    return 0
}
@discardableResult public func objc_sync_exit(_ obj: Any) -> Int32 {
    let key = ObjectIdentifier(obj as AnyObject)
    guard let (lock, users) = synchronized[key], lock.isMine else { return -1 }
    synchronized[key] = users == 1 ? nil : (lock, users - 1)
    lock.unlock()
    return 0
}
open class NSCondition: NSObject, NSLocking, @unchecked Sendable {
    private let own = NSLock(), line = _Line()
    open var name: String?
    public override init() {}
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock() { own.lock() }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func unlock() { own.unlock() }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func wait() {
        own.unlock()
        line.wait()
        own.lock()
    }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func wait(until limit: Date) -> Bool {
        own.unlock()
        defer { own.lock() }
        return line.wait(until: _uptime(after: limit.timeIntervalSinceNow))
    }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func signal() { line.callOne() }
    open func broadcast() { line.callAll() }
}
open class NSConditionLock: NSObject, NSLocking, @unchecked Sendable {
    private let own = NSCondition()
    private var held = false
    open private(set) var condition: Int
    open var name: String?
    public init(condition: Int) { self.condition = condition }
    public convenience override init() { self.init(condition: 0) }
    private func take(_ wanted: Int?, _ limit: Date) -> Bool {
        while held || wanted != nil && wanted != condition { if !own.wait(until: limit) { return false } }
        held = true
        return true
    }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock() { _ = take(nil, .distantFuture) }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock(whenCondition c: Int) { _ = take(c, .distantFuture) }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func `try`() -> Bool { take(nil, .distantPast) }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func tryLock(whenCondition c: Int) -> Bool { take(c, .distantPast) }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock(before limit: Date) -> Bool { take(nil, limit) }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func lock(whenCondition c: Int, before limit: Date) -> Bool { take(c, limit) }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func unlock() { held = false; own.broadcast() }
    @available(*, noasync, message: "Use async-safe scoped locking instead") open func unlock(withCondition c: Int) { condition = c; unlock() }
}
