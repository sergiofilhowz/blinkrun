@_exported import Darwin
import Native

// Queues of blocks. Each block that runs has a stack of its own, and those of a queue that takes one at a time have one between them;
// the main queue's run on the main stack, when its run loop turns.

public struct DispatchQoS: Equatable, Sendable {
    public enum QoSClass: Sendable { case background, utility, `default`, userInitiated, userInteractive, unspecified }
    public let qosClass: QoSClass, relativePriority: Int
    public init(qosClass: QoSClass, relativePriority: Int) { (self.qosClass, self.relativePriority) = (qosClass, relativePriority) }
    public static let background = DispatchQoS(qosClass: .background, relativePriority: 0), utility = DispatchQoS(qosClass: .utility, relativePriority: 0)
    public static let `default` = DispatchQoS(qosClass: .default, relativePriority: 0), userInitiated = DispatchQoS(qosClass: .userInitiated, relativePriority: 0)
    public static let userInteractive = DispatchQoS(qosClass: .userInteractive, relativePriority: 0), unspecified = DispatchQoS(qosClass: .unspecified, relativePriority: 0)
}
extension DispatchQoS.QoSClass: RawRepresentable {
    public init?(rawValue: qos_class_t) {
        switch rawValue.rawValue {
        case 0x21: self = .userInteractive
        case 0x19: self = .userInitiated
        case 0x15: self = .default
        case 0x11: self = .utility
        case 0x09: self = .background
        case 0: self = .unspecified
        default: return nil
        }
    }
    public var rawValue: qos_class_t {
        switch self {
        case .userInteractive: QOS_CLASS_USER_INTERACTIVE
        case .userInitiated: QOS_CLASS_USER_INITIATED
        case .default: QOS_CLASS_DEFAULT
        case .utility: QOS_CLASS_UTILITY
        case .background: QOS_CLASS_BACKGROUND
        case .unspecified: QOS_CLASS_UNSPECIFIED
        }
    }
}
public struct DispatchWorkItemFlags: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let barrier = Self(rawValue: 1), detached = Self(rawValue: 2), assignCurrentContext = Self(rawValue: 4), noQoS = Self(rawValue: 8)
    public static let inheritQoS = Self(rawValue: 16), enforceQoS = Self(rawValue: 32)
}
public final class DispatchSpecificKey<T>: Sendable { public init() {} }

public class DispatchObject: @unchecked Sendable {
    init() {}
    public func activate() {}
    public func resume() {}
    public func suspend() {}
    public func setTarget(queue: DispatchQueue?) {}
}

public final class DispatchQueue: DispatchObject, @unchecked Sendable {
    public struct Attributes: OptionSet, Sendable {
        public let rawValue: UInt64
        public init(rawValue: UInt64) { self.rawValue = rawValue }
        public static let concurrent = Self(rawValue: 1), initiallyInactive = Self(rawValue: 2)
    }
    public enum AutoreleaseFrequency: Sendable { case inherit, workItem, never }
    public enum GlobalQueuePriority: Sendable { case high, `default`, low, background }

    public static let main = DispatchQueue(label: "com.apple.main-thread", isMain: true)
    private static var shared: [[DispatchQoS.QoSClass: DispatchQueue]] = [[:], [:]]
    public class func global(qos: DispatchQoS.QoSClass = .default) -> DispatchQueue { return root(qos, false) }
    /// The queues that all others end in, each class in two kinds: a queue that takes one at a time is in the one that always has
    /// another thread, unless it's told where to be.
    fileprivate static func root(_ qos: DispatchQoS.QoSClass, _ hasMore: Bool) -> DispatchQueue {
        let qos = qos == .unspecified ? .default : qos
        if let one = shared[hasMore ? 1 : 0][qos] { return one }
        let one = DispatchQueue(label: "com.apple.root.\(qos == .userInitiated ? "user-initiated" : qos == .userInteractive ? "user-interactive" : "\(qos)")-qos\(hasMore ? ".overcommit" : "")", root: qos)
        shared[hasMore ? 1 : 0][qos] = one
        return one
    }

    @available(iOS, deprecated: 8.0) public class func global(priority: GlobalQueuePriority) -> DispatchQueue {
        switch priority {
        case .high: global(qos: .userInitiated)
        case .default: global()
        case .low: global(qos: .utility)
        case .background: global(qos: .background)
        }
    }

    public let label: String, qos: DispatchQoS
    /// The label for who asks in C, kept as long as the queue
    fileprivate lazy var inC: UnsafePointer<CChar> = { let at = UnsafeMutablePointer<CChar>.allocate(capacity: label.utf8.count + 1); for (i, c) in label.utf8CString.enumerated() { at[i] = c }; return UnsafePointer(at) }()
    let isMain: Bool, isConcurrent: Bool
    private let isGlobal: Bool
    /// The one that its blocks run on, and the global one that it ends in where there is none
    private var target: DispatchQueue?, root: DispatchQueue?
    private var held = 0
    private var specific: [ObjectIdentifier: Any] = [:]
    /// What waits for its turn: a block, or somebody who is to go on by themselves.
    private struct Entry {
        let isBarrier: Bool
        let begin: () -> Void
        /// A block runs on the stack of the one before it; who waits has a stack.
        let runs: Bool
    }
    private var entries: [Entry] = []
    private var first = 0
    private var running = 0, inBarrier = false, hasStack = false

    private init(label: String, isMain: Bool) { (self.label, qos, self.isMain, isConcurrent, isGlobal) = (label, .userInteractive, isMain, false, false) }
    private init(label: String, root: DispatchQoS.QoSClass) { (self.label, qos, isMain, isConcurrent, isGlobal) = (label, DispatchQoS(qosClass: root, relativePriority: 0), false, true, true) }
    public init(label: String, qos: DispatchQoS = .unspecified, attributes: Attributes = [], autoreleaseFrequency: AutoreleaseFrequency = .inherit, target: DispatchQueue? = nil) {
        (self.label, self.qos, isMain, isConcurrent, isGlobal) = (label, qos, false, attributes.contains(.concurrent), false)
        super.init()
        if attributes.contains(.initiallyInactive) { held = 1 }
        setTarget(queue: target)
    }
    public convenience init(__label label: UnsafePointer<Int8>?, attr: Int?) { self.init(label: label.map { String(cString: $0) } ?? "") }
    public override func setTarget(queue: DispatchQueue?) {
        target = queue?.isGlobal ?? true ? nil : queue
        root = target != nil ? nil : queue.map { qos.qosClass == .unspecified || $0.qos == qos ? $0 : .root(qos.qosClass, $0.label.hasSuffix("overcommit")) } ?? .root(qos.qosClass, !isConcurrent)
    }
    public override func activate() { if held > 0 { resume() } }
    public override func suspend() { held += 1 }
    public override func resume() {
        held -= 1
        if held > 0 { return }
        if isMain { while first < entries.count { hand(takeFirst()) } } else { pump() }
    }

    // MARK: Whose turn it is

    private var mayBegin: Bool {
        guard first < entries.count, held == 0, !inBarrier else { return false }
        return running == 0 || (isConcurrent && !entries[first].isBarrier)
    }
    private func enqueue(_ entry: Entry) {
        if isMain && held == 0 { return hand(entry) }
        entries.append(entry)
        if !isMain { pump() }
    }
    /// The main queue's blocks stand in one line with what else the main thread is to do.
    private func hand(_ entry: Entry) { _Main.add { self.within(entry.begin) } }
    private func takeFirst() -> Entry {
        let entry = entries[first]
        first += 1
        if first == entries.count { entries.removeAll(keepingCapacity: true); first = 0 } else if first > 64 && first * 2 > entries.count { entries.removeFirst(first); first = 0 }
        return entry
    }
    private func pump() {
        while mayBegin {
            if !isConcurrent && entries[first].runs && target == nil {
                // One stack for all of them, one after the other
                if !hasStack { hasStack = true; _ = _spawn { self.drain() } }
                return
            }
            let entry = takeFirst()
            running += 1
            inBarrier = entry.isBarrier && isConcurrent
            guard entry.runs else { entry.begin(); continue }
            let run = { [self] in
                within(entry.begin)
                ended()
            }
            if let target { target.async(execute: run) } else { _ = _spawn(run) }
        }
    }
    /// Between two of them others have their turn, also where all that is done is the library's own work.
    @_mayTurn private func drain() {
        while mayBegin && entries[first].runs {
            let entry = takeFirst()
            running += 1
            within(entry.begin)
            running -= 1
        }
        hasStack = false
        pump()
    }
    private func ended() {
        running -= 1
        inBarrier = false
        pump()
    }

    // MARK: Which queue it is

    /// For each stack, the queues whose blocks it is in
    private static var current: [Int: [DispatchQueue]] = [:]
    private func within<T>(_ body: () throws -> T) rethrows -> T {
        let me = _hostSerial()
        DispatchQueue.current[me, default: []].append(self)
        defer {
            if DispatchQueue.current[me]!.count == 1 { DispatchQueue.current[me] = nil } else { DispatchQueue.current[me]!.removeLast() }
        }
        return try body()
    }
    public static var _current: DispatchQueue? { return current[_hostSerial()]?.last ?? (_onMain() ? main : nil) }
    private static func isWithin(_ queue: DispatchQueue) -> Bool {
        if queue.isMain && _onMain() { return true }
        for one in current[_hostSerial()] ?? [] {
            var at: DispatchQueue? = one
            while let queue2 = at { if queue2 === queue { return true }; at = queue2.target ?? queue2.root }
        }
        return false
    }
    static func holds(_ condition: DispatchPredicate) -> Bool {
        switch condition {
        case .onQueue(let queue), .onQueueAsBarrier(let queue): return isWithin(queue)
        case .notOnQueue(let queue): return !isWithin(queue)
        }
    }
    public func setSpecific<T>(key: DispatchSpecificKey<T>, value: T?) { specific[ObjectIdentifier(key)] = value }
    public func getSpecific<T>(key: DispatchSpecificKey<T>) -> T? { return specific[ObjectIdentifier(key)] as? T }
    public class func getSpecific<T>(key: DispatchSpecificKey<T>) -> T? {
        var at = _current
        while let queue = at {
            if let value = queue.specific[ObjectIdentifier(key)] { return value as? T }
            at = queue.target ?? queue.root
        }
        return nil
    }

    // MARK: Blocks

    public func async(group: DispatchGroup? = nil, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], @_implicitSelfCapture execute work: @escaping @Sendable @convention(block) () -> Void) {
        guard let group else { return enqueue(Entry(isBarrier: flags.contains(.barrier), begin: work, runs: true)) }
        group.enter()
        enqueue(Entry(isBarrier: flags.contains(.barrier), begin: { work(); group.leave() }, runs: true))
    }
    public func async(execute workItem: DispatchWorkItem) { enqueue(Entry(isBarrier: workItem.flags.contains(.barrier), begin: { workItem.perform() }, runs: true)) }
    public func async(group: DispatchGroup, execute workItem: DispatchWorkItem) { async(group: group, flags: workItem.flags) { workItem.perform() } }

    public func asyncAfter(deadline: DispatchTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], @_implicitSelfCapture execute work: @escaping @Sendable @convention(block) () -> Void) {
        after(deadline.rawValue, Entry(isBarrier: flags.contains(.barrier), begin: work, runs: true))
    }
    public func asyncAfter(wallDeadline: DispatchWallTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], @_implicitSelfCapture execute work: @escaping @Sendable @convention(block) () -> Void) {
        after(wallDeadline.uptime, Entry(isBarrier: flags.contains(.barrier), begin: work, runs: true))
    }
    public func asyncUnsafe(group: DispatchGroup? = nil, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], @_implicitSelfCapture execute work: @escaping @convention(block) () -> Void) {
        nonisolated(unsafe) let work = work
        async(group: group, qos: qos, flags: flags) { work() }
    }
    public func asyncAfterUnsafe(deadline: DispatchTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], @_implicitSelfCapture execute work: @escaping @convention(block) () -> Void) {
        nonisolated(unsafe) let work = work
        asyncAfter(deadline: deadline, qos: qos, flags: flags) { work() }
    }
    public func asyncAfterUnsafe(wallDeadline: DispatchWallTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], @_implicitSelfCapture execute work: @escaping @convention(block) () -> Void) {
        nonisolated(unsafe) let work = work
        asyncAfter(wallDeadline: wallDeadline, qos: qos, flags: flags) { work() }
    }
    public func asyncAfter(deadline: DispatchTime, execute: DispatchWorkItem) { after(deadline.rawValue, Entry(isBarrier: false, begin: { execute.perform() }, runs: true)) }
    public func asyncAfter(wallDeadline: DispatchWallTime, execute: DispatchWorkItem) { after(wallDeadline.uptime, Entry(isBarrier: false, begin: { execute.perform() }, runs: true)) }
    private func after(_ time: UInt64, _ entry: Entry) {
        if time == .max { return }
        if time <= _now(0) { return enqueue(entry) }
        _Clock.at(time) { self.enqueue(entry) }
    }

    /// Runs here, as soon as it is this queue's turn.
    private func turn<T>(_ isBarrier: Bool, _ work: () throws -> T) rethrows -> T {
        if isMain {
            if _onMain() { fatalError("dispatch_sync called on queue already owned by current thread") }
            return try onMain(work)
        }
        if DispatchQueue.isWithin(self) && !isConcurrent { fatalError("dispatch_sync called on queue already owned by current thread") }
        if first == entries.count && held == 0 && !inBarrier && (running == 0 || (isConcurrent && !isBarrier)) {
            running += 1
            inBarrier = isBarrier && isConcurrent
        } else {
            let line = _Line()
            var here = false
            enqueue(Entry(isBarrier: isBarrier, begin: { here = true; line.callOne() }, runs: false))
            if !here { line.wait() }
        }
        defer { ended() }
        guard let target else { return try within(work) }
        return try target.turn(false) { try within(work) }
    }
    private func onMain<T>(_ work: () throws -> T) rethrows -> T {
        let line = _Line()
        var result: Result<T, any Error>?
        try withoutActuallyEscaping(work) { work in
            var done = false
            enqueue(Entry(isBarrier: false, begin: { result = Result { try work() }; done = true; line.callOne() }, runs: true))
            if !done { line.wait() }
        }
        return try told(result!) { throw $0 }
    }
    /// Only what `work` has thrown is thrown here, which who reads `get()` can't know.
    private func told<T>(_ r: Result<T, any Error>, _ failed: (any Error) throws -> T) rethrows -> T {
        switch r { case .success(let v): return v; case .failure(let e): return try failed(e) }
    }

    public func sync(execute block: () -> Void) { turn(false, block) }
    public func sync<T>(execute work: () throws -> T) rethrows -> T { return try turn(false, work) }
    public func sync<T>(flags: DispatchWorkItemFlags, execute work: () throws -> T) rethrows -> T { return try turn(flags.contains(.barrier), work) }
    public func sync(execute workItem: DispatchWorkItem) { turn(workItem.flags.contains(.barrier)) { workItem.perform() } }
    public func asyncAndWait(execute workItem: DispatchWorkItem) { sync(execute: workItem) }
    public func asyncAndWait<T>(execute work: () throws -> T) rethrows -> T { return try turn(false, work) }

    /// The caller does one after the other, and as soon as one waits for something, others take the next ones: as many as there are processors.
    public class func concurrentPerform(iterations: Int, execute work: (Int) -> Void) {
        var next = 0, others = min(iterations, _processors) - 1
        func go() { while next < iterations { next += 1; work(next - 1) } }
        if others < 1 { return go() }
        withoutActuallyEscaping(go) { go in
            let line = _Line(), queue = global()
            for _ in 0..<others { _ = _spawn { queue.within(go); others -= 1; if others == 0 { line.callAll() } } }
            go()
            while others > 0 { line.wait() }
        }
    }
    private static let _processors = max(2, sysconf(Int32(_SC_NPROCESSORS_ONLN)))
}
extension DispatchQueue: CustomStringConvertible, CustomDebugStringConvertible, Hashable {
    public var description: String { return "<OS_dispatch_queue_\(isMain ? "main" : isConcurrent ? "concurrent" : "serial"): \(label)>" }
    public var debugDescription: String { return description }
    public static func == (a: DispatchQueue, b: DispatchQueue) -> Bool { return a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}

public enum DispatchPredicate { case onQueue(DispatchQueue), onQueueAsBarrier(DispatchQueue), notOnQueue(DispatchQueue) }
public func dispatchPrecondition(condition: @autoclosure () -> DispatchPredicate) {
    if !DispatchQueue.holds(condition()) { fatalError("BUG IN CLIENT OF LIBDISPATCH: Assertion failed: Block was expected to execute on another queue") }
}
public func _dispatchPreconditionTest(_ condition: DispatchPredicate) -> Bool { return DispatchQueue.holds(condition) }

/// The main queue goes on for ever.
public func dispatchMain() -> Never {
    while true {
        if _Main.serve() { _yieldStack() } else { _Main.rest() }
    }
}

public final class DispatchWorkItem: @unchecked Sendable {
    let flags: DispatchWorkItemFlags
    private var block: (() -> Void)?
    private var done = false
    private let line = _Line()
    private var told: [(DispatchQueue, () -> Void)] = []
    public private(set) var isCancelled = false
    public init(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], @_implicitSelfCapture block: @escaping @convention(block) () -> Void) { (self.flags, self.block) = (flags, block) }
    public func perform() {
        if !isCancelled { block?() }
        if done { return }
        done = true
        line.callAll()
        let all = told
        told = []
        for (queue, body) in all { queue.async(execute: body) }
    }
    public func cancel() { isCancelled = true }
    public func wait() { if !done { line.wait() } }
    public func wait(timeout: DispatchTime) -> DispatchTimeoutResult { return done || line.wait(until: timeout.rawValue) ? .success : .timedOut }
    public func wait(wallTimeout: DispatchWallTime) -> DispatchTimeoutResult { return done || line.wait(until: wallTimeout.uptime) ? .success : .timedOut }
    public func notify(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], queue: DispatchQueue, execute: @escaping @convention(block) () -> Void) {
        if done { queue.async(execute: execute) } else { told.append((queue, execute)) }
    }
    public func notify(queue: DispatchQueue, execute: DispatchWorkItem) { notify(queue: queue) { execute.perform() } }
}

public final class DispatchGroup: DispatchObject, @unchecked Sendable {
    private var count = 0
    private let line = _Line()
    private var told: [(DispatchQueue, () -> Void)] = []
    public override init() { super.init() }
    public func enter() { count += 1 }
    public func leave() {
        precondition(count > 0, "BUG IN CLIENT OF LIBDISPATCH: Unbalanced call to dispatch_group_leave()")
        count -= 1
        if count > 0 { return }
        line.callAll()
        let all = told
        told = []
        for (queue, body) in all { queue.async(execute: body) }
    }
    @available(*, noasync, message: "Use a TaskGroup instead") public func wait() { if count > 0 { line.wait() } }
    @available(*, noasync, message: "Use a TaskGroup instead") public func wait(timeout: DispatchTime) -> DispatchTimeoutResult { return count == 0 || line.wait(until: timeout.rawValue) ? .success : .timedOut }
    @available(*, noasync, message: "Use a TaskGroup instead") public func wait(wallTimeout: DispatchWallTime) -> DispatchTimeoutResult { return count == 0 || line.wait(until: wallTimeout.uptime) ? .success : .timedOut }
    public func notify(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], queue: DispatchQueue, @_implicitSelfCapture execute work: @escaping @convention(block) () -> Void) {
        if count == 0 { queue.async(execute: work) } else { told.append((queue, work)) }
    }
    public func notify(queue: DispatchQueue, work: DispatchWorkItem) { notify(queue: queue) { work.perform() } }
}

public enum DispatchTimeoutResult: Sendable { case success, timedOut }
public final class DispatchSemaphore: DispatchObject, @unchecked Sendable {
    private var value: Int
    private let line = _Line()
    public init(value: Int) { self.value = value; super.init() }
    @discardableResult public func signal() -> Int {
        if line.callOne() { return 1 }
        value += 1
        return 0
    }
    @available(*, noasync, message: "Await a Task handle instead") public func wait() { if value > 0 { value -= 1 } else { line.wait() } }
    @available(*, noasync, message: "Await a Task handle instead") public func wait(timeout: DispatchTime) -> DispatchTimeoutResult { return wait(until: timeout.rawValue) }
    @available(*, noasync, message: "Await a Task handle instead") public func wait(wallTimeout: DispatchWallTime) -> DispatchTimeoutResult { return wait(until: wallTimeout.uptime) }
    private func wait(until: UInt64) -> DispatchTimeoutResult {
        if value > 0 { value -= 1; return .success }
        return line.wait(until: until) ? .success : .timedOut
    }
}

/// Of the queue that it's called on, where none is given
public func __dispatch_queue_get_label(_ queue: DispatchQueue?) -> UnsafePointer<CChar> { (queue ?? ._current ?? .global()).inC }
/// A class as `qos_class_t` has it, or one of the four numbers that were there before
public func __dispatch_get_global_queue(_ identifier: Int, _ flags: UInt) -> DispatchQueue {
    let more = flags & 2 != 0
    switch identifier {
    case 2: return .root(.userInitiated, more)
    case -2: return .root(.utility, more)
    case Int(Int16.min): return .root(.background, more)
    default: return .root(UInt32(exactly: identifier).flatMap { DispatchQoS.QoSClass(rawValue: qos_class_t($0)) } ?? .default, more)
    }
}
