import Darwin
import Native

// Times, and what comes with them.

public enum DispatchTimeInterval: Equatable, Sendable {
    case seconds(Int), milliseconds(Int), microseconds(Int), nanoseconds(Int), never
    var whole: Int64 {
        func by(_ n: Int, _ m: Int64) -> Int64 { let (r, over) = Int64(n).multipliedReportingOverflow(by: m); return over ? (n < 0 ? .min : .max) : r }
        switch self {
        case .seconds(let n): return by(n, 1_000_000_000)
        case .milliseconds(let n): return by(n, 1_000_000)
        case .microseconds(let n): return by(n, 1000)
        case .nanoseconds(let n): return Int64(n)
        case .never: return .max
        }
    }
    public static func == (a: DispatchTimeInterval, b: DispatchTimeInterval) -> Bool {
        switch (a, b) {
        case (.never, .never): return true
        case (.never, _), (_, .never): return false
        default: return a.whole == b.whole
        }
    }
}
private func moved(_ from: UInt64, _ by: Int64) -> UInt64 {
    if from == .max || by == .max { return .max }
    if by >= 0 { let (r, over) = from.addingReportingOverflow(UInt64(by)); return over ? .max : r }
    let less = by.magnitude
    return from > less ? from - less : 1
}
private func whole(_ seconds: Double) -> Int64 {
    let n = seconds * 1e9
    return n >= 9e18 || n.isNaN ? .max : n <= -9e18 ? .min : Int64(n)
}

public struct DispatchTime: Comparable, Sendable {
    public let rawValue: UInt64
    init(rawValue: UInt64) { self.rawValue = rawValue }
    public init(uptimeNanoseconds: UInt64) { rawValue = uptimeNanoseconds }
    public static func now() -> DispatchTime { return DispatchTime(rawValue: _now(0)) }
    public static let distantFuture = DispatchTime(rawValue: .max)
    public var uptimeNanoseconds: UInt64 { return rawValue }
    public static func < (a: DispatchTime, b: DispatchTime) -> Bool { return a.rawValue < b.rawValue }
    public static func == (a: DispatchTime, b: DispatchTime) -> Bool { return a.rawValue == b.rawValue }
    public func distance(to other: DispatchTime) -> DispatchTimeInterval { return .nanoseconds(Int(other.rawValue) - Int(rawValue)) }
    public func advanced(by n: DispatchTimeInterval) -> DispatchTime { return self + n }
    public static func + (time: DispatchTime, interval: DispatchTimeInterval) -> DispatchTime { return DispatchTime(rawValue: moved(time.rawValue, interval.whole)) }
    public static func - (time: DispatchTime, interval: DispatchTimeInterval) -> DispatchTime { return DispatchTime(rawValue: moved(time.rawValue, interval.whole == .max ? .max : -interval.whole)) }
    public static func + (time: DispatchTime, seconds: Double) -> DispatchTime { return DispatchTime(rawValue: moved(time.rawValue, whole(seconds))) }
    public static func - (time: DispatchTime, seconds: Double) -> DispatchTime { return DispatchTime(rawValue: moved(time.rawValue, whole(-seconds))) }
}
public struct DispatchWallTime: Comparable, Sendable {
    /// Since 1970
    let since: UInt64
    init(since: UInt64) { self.since = since }
    public init(timespec: timespec) { since = UInt64(timespec.tv_sec) * 1_000_000_000 + UInt64(timespec.tv_nsec) }
    public static func now() -> DispatchWallTime { return DispatchWallTime(since: _now(1)) }
    public static let distantFuture = DispatchWallTime(since: .max)
    public var rawValue: UInt64 { return since }
    /// The same moment by the clock that isn't set
    var uptime: UInt64 {
        if since == .max { return .max }
        return moved(_now(0), Int64(since) - Int64(_now(1)))
    }
    public static func < (a: DispatchWallTime, b: DispatchWallTime) -> Bool { return a.since < b.since }
    public static func == (a: DispatchWallTime, b: DispatchWallTime) -> Bool { return a.since == b.since }
    public static func + (time: DispatchWallTime, interval: DispatchTimeInterval) -> DispatchWallTime { return DispatchWallTime(since: moved(time.since, interval.whole)) }
    public static func - (time: DispatchWallTime, interval: DispatchTimeInterval) -> DispatchWallTime { return DispatchWallTime(since: moved(time.since, interval.whole == .max ? .max : -interval.whole)) }
    public static func + (time: DispatchWallTime, seconds: Double) -> DispatchWallTime { return DispatchWallTime(since: moved(time.since, whole(seconds))) }
    public static func - (time: DispatchWallTime, seconds: Double) -> DispatchWallTime { return DispatchWallTime(since: moved(time.since, whole(-seconds))) }
}
// MARK: Sources

public typealias dispatch_source_t = any DispatchSourceProtocol
public protocol DispatchSourceProtocol: AnyObject {
    typealias DispatchSourceHandler = @convention(block) () -> Void
    func setEventHandler(qos: DispatchQoS, flags: DispatchWorkItemFlags, handler: DispatchSourceHandler?)
    func setEventHandler(handler: DispatchWorkItem)
    func setCancelHandler(qos: DispatchQoS, flags: DispatchWorkItemFlags, handler: DispatchSourceHandler?)
    func setCancelHandler(handler: DispatchWorkItem)
    func setRegistrationHandler(qos: DispatchQoS, flags: DispatchWorkItemFlags, handler: DispatchSourceHandler?)
    func cancel()
    func resume()
    func suspend()
    func activate()
    var handle: UInt { get }
    var mask: UInt { get }
    var data: UInt { get }
    var isCancelled: Bool { get }
}
extension DispatchSourceProtocol {
    public func setEventHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: DispatchSourceHandler?) { setEventHandler(qos: qos, flags: flags, handler: handler) }
    public func setCancelHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: DispatchSourceHandler?) { setCancelHandler(qos: qos, flags: flags, handler: handler) }
    public func setRegistrationHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: DispatchSourceHandler?) { setRegistrationHandler(qos: qos, flags: flags, handler: handler) }
}
public protocol DispatchSourceTimer: DispatchSourceProtocol {
    func schedule(deadline: DispatchTime, repeating: DispatchTimeInterval, leeway: DispatchTimeInterval)
    func schedule(deadline: DispatchTime, repeating: Double, leeway: DispatchTimeInterval)
    func schedule(wallDeadline: DispatchWallTime, repeating: DispatchTimeInterval, leeway: DispatchTimeInterval)
    func schedule(wallDeadline: DispatchWallTime, repeating: Double, leeway: DispatchTimeInterval)
}
extension DispatchSourceTimer {
    public func schedule(deadline: DispatchTime, repeating: DispatchTimeInterval = .never, leeway: DispatchTimeInterval = .nanoseconds(0)) { schedule(deadline: deadline, repeating: repeating, leeway: leeway) }
    public func schedule(deadline: DispatchTime, repeating: Double, leeway: DispatchTimeInterval = .nanoseconds(0)) { schedule(deadline: deadline, repeating: repeating, leeway: leeway) }
    public func schedule(wallDeadline: DispatchWallTime, repeating: DispatchTimeInterval = .never, leeway: DispatchTimeInterval = .nanoseconds(0)) { schedule(wallDeadline: wallDeadline, repeating: repeating, leeway: leeway) }
    public func schedule(wallDeadline: DispatchWallTime, repeating: Double, leeway: DispatchTimeInterval = .nanoseconds(0)) { schedule(wallDeadline: wallDeadline, repeating: repeating, leeway: leeway) }
}
public protocol DispatchSourceRead: DispatchSourceProtocol {}
public protocol DispatchSourceWrite: DispatchSourceProtocol {}
public protocol DispatchSourceSignal: DispatchSourceProtocol {}
public protocol DispatchSourceFileSystemObject: DispatchSourceProtocol {
    var handle: Int32 { get }
    var data: DispatchSource.FileSystemEvent { get }
    var mask: DispatchSource.FileSystemEvent { get }
}
extension DispatchSourceFileSystemObject {
    public var handle: Int32 { return Int32(truncatingIfNeeded: (self as! DispatchSource).handle) }
    public var data: DispatchSource.FileSystemEvent { return DispatchSource.FileSystemEvent(rawValue: (self as! DispatchSource).data) }
    public var mask: DispatchSource.FileSystemEvent { return DispatchSource.FileSystemEvent(rawValue: (self as! DispatchSource).mask) }
}
public protocol DispatchSourceMemoryPressure: DispatchSourceProtocol {
    var data: DispatchSource.MemoryPressureEvent { get }
    var mask: DispatchSource.MemoryPressureEvent { get }
}
extension DispatchSourceMemoryPressure {
    public var data: DispatchSource.MemoryPressureEvent { return DispatchSource.MemoryPressureEvent(rawValue: (self as! DispatchSource).data) }
    public var mask: DispatchSource.MemoryPressureEvent { return DispatchSource.MemoryPressureEvent(rawValue: (self as! DispatchSource).mask) }
}
public protocol DispatchSourceUserDataAdd: DispatchSourceProtocol { func add(data: UInt) }
public protocol DispatchSourceUserDataOr: DispatchSourceProtocol { func or(data: UInt) }

public class DispatchSource: DispatchObject, DispatchSourceProtocol, @unchecked Sendable {
    let queue: DispatchQueue
    private var onEvent: (() -> Void)?, onCancel: (() -> Void)?, onStart: (() -> Void)?
    private var held = 1, begun = false
    public private(set) var isCancelled = false
    public let handle: UInt, mask: UInt
    fileprivate var kept: UInt = 0
    /// While the handler runs, what it is told of
    private var told: UInt = 0
    private var isComing = false
    public var data: UInt { return told }

    init(_ queue: DispatchQueue?, handle: UInt = 0, mask: UInt = 0) { (self.queue, self.handle, self.mask) = (queue ?? .global(), handle, mask); super.init() }
    public func setEventHandler(qos: DispatchQoS, flags: DispatchWorkItemFlags, handler: DispatchSourceHandler?) { onEvent = handler }
    public func setEventHandler(handler: DispatchWorkItem) { onEvent = { handler.perform() } }
    public func setCancelHandler(qos: DispatchQoS, flags: DispatchWorkItemFlags, handler: DispatchSourceHandler?) { onCancel = handler }
    public func setCancelHandler(handler: DispatchWorkItem) { onCancel = { handler.perform() } }
    public func setRegistrationHandler(qos: DispatchQoS, flags: DispatchWorkItemFlags, handler: DispatchSourceHandler?) { onStart = handler }
    public override func activate() { if held > 0 && !begun { resume() } }
    public override func suspend() { held += 1 }
    public override func resume() {
        held -= 1
        guard held == 0 else { return }
        if !begun {
            begun = true
            if let onStart { queue.async(execute: onStart) }
            if !isCancelled { begin() }
        } else if !isCancelled { again() }
        if kept != 0 { say() }
    }
    var isOn: Bool { return begun && held == 0 && !isCancelled }
    /// Starts to look at what it is of.
    func begin() {}
    func end() {}
    /// Something came: the handler is told as soon as the queue lets it, once for all that comes until then.
    fileprivate func say() {
        guard isOn, !isComing else { return }
        isComing = true
        queue.async { [self] in
            isComing = false
            guard isOn, kept != 0 else { return }
            count()
            told = kept
            kept = 0
            onEvent?()
            heard()
        }
    }
    /// The handler is about to run.
    func count() {}
    /// It has run.
    func heard() {}
    /// Goes on after `suspend`.
    func again() {}
    public func cancel() {
        if isCancelled { return }
        isCancelled = true
        end()
        queue.async { [self] in
            let last = onCancel
            (onEvent, onCancel, onStart) = (nil, nil, nil)
            last?()
        }
    }

    public struct TimerFlags: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let strict = Self(rawValue: 1) }
    public struct FileSystemEvent: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let delete = Self(rawValue: 1), write = Self(rawValue: 2), extend = Self(rawValue: 4), attrib = Self(rawValue: 8), link = Self(rawValue: 16), rename = Self(rawValue: 32), revoke = Self(rawValue: 64), funlock = Self(rawValue: 256), all = Self(rawValue: 0x17F)
    }
    public class func makeTimerSource(flags: TimerFlags = [], queue: DispatchQueue? = nil) -> any DispatchSourceTimer { return TimerSource(queue) }
    public class func makeReadSource(fileDescriptor: Int32, queue: DispatchQueue? = nil) -> any DispatchSourceRead { return FileSource(queue, fileDescriptor, 1) }
    public class func makeWriteSource(fileDescriptor: Int32, queue: DispatchQueue? = nil) -> any DispatchSourceWrite { return FileSource(queue, fileDescriptor, 4) }
    public class func makeSignalSource(signal: Int32, queue: DispatchQueue? = nil) -> any DispatchSourceSignal { return SignalSource(queue, handle: UInt(signal)) }
    public class func makeFileSystemObjectSource(fileDescriptor: Int32, eventMask: FileSystemEvent, queue: DispatchQueue? = nil) -> any DispatchSourceFileSystemObject { return WatchSource(queue, fileDescriptor, eventMask) }
    public struct MemoryPressureEvent: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let normal = Self(rawValue: 1), warning = Self(rawValue: 2), critical = Self(rawValue: 4), all = Self(rawValue: 7)
    }
    public class func makeMemoryPressureSource(eventMask: MemoryPressureEvent, queue: DispatchQueue? = nil) -> any DispatchSourceMemoryPressure { return MemoryPressure(queue, mask: eventMask.rawValue) }
    public class func makeUserDataAddSource(queue: DispatchQueue? = nil) -> any DispatchSourceUserDataAdd { return UserSource(queue) }
    public class func makeUserDataOrSource(queue: DispatchQueue? = nil) -> any DispatchSourceUserDataOr { return UserSource(queue) }
}
final class TimerSource: DispatchSource, DispatchSourceTimer, @unchecked Sendable {
    private var next: UInt64 = .max, every: Int64 = .max
    private var due: _Due?
    func schedule(deadline: DispatchTime, repeating: DispatchTimeInterval, leeway: DispatchTimeInterval) { set(deadline.rawValue, repeating.whole) }
    func schedule(deadline: DispatchTime, repeating: Double, leeway: DispatchTimeInterval) { set(deadline.rawValue, whole(repeating)) }
    func schedule(wallDeadline: DispatchWallTime, repeating: DispatchTimeInterval, leeway: DispatchTimeInterval) { set(wallDeadline.uptime, repeating.whole) }
    func schedule(wallDeadline: DispatchWallTime, repeating: Double, leeway: DispatchTimeInterval) { set(wallDeadline.uptime, whole(repeating)) }
    private func set(_ at: UInt64, _ interval: Int64) {
        (next, every) = (at, max(1, interval))
        kept = 0
        if isOn { begin() } else { isMoved = true }
    }
    /// Whether it was set while nobody looked at it
    private var isMoved = false
    override func begin() {
        due?.cancel()
        isMoved = false
        if next == .max { return }
        due = _Clock.at(next) { [weak self] in self?.ring() }
    }
    override func again() { if isMoved { begin() } }
    override func end() { due?.cancel(); due = nil }
    /// It isn't looked at again until the handler has run: what comes meanwhile is counted then.
    private func ring() {
        if isCancelled { return }
        pass()
        say()
    }
    private func pass() {
        let now = _now(0)
        if next > now { return }
        if every == .max { kept += 1; next = .max; return }
        let some = (now - next) / UInt64(every) + 1
        kept += UInt(some)
        next = moved(next, Int64(clamping: some).multipliedReportingOverflow(by: every).partialValue)
    }
    override func count() { pass() }
    override func heard() { if isOn { begin() } else { isMoved = true } }
}
final class FileSource: DispatchSource, DispatchSourceRead, DispatchSourceWrite, @unchecked Sendable {
    private let events: UInt16
    private var stack = 0, waits = false
    init(_ queue: DispatchQueue?, _ file: Int32, _ events: UInt16) { self.events = events; super.init(queue, handle: UInt(file)) }
    override func begin() { look() }
    override func heard() { look() }
    override func end() { if waits { _wake(stack) } }
    private func look() {
        if waits || isCancelled { return }
        waits = true
        stack = _spawn { [self] in
            while !isCancelled {
                let came = _waitFiles([(Int32(handle), events)])[0]
                if came == 0 { continue }
                // Who closes the file first hears nothing any more.
                if came & 32 != 0 { break }
                waits = false
                kept = events == 1 ? UInt(max(1, _native_waiting(Int32(handle)))) : 1
                say()
                return
            }
            waits = false
        }
    }
}
final class SignalSource: DispatchSource, DispatchSourceSignal, @unchecked Sendable {}
/// Of what is done to a file or a folder
final class WatchSource: DispatchSource, DispatchSourceFileSystemObject, @unchecked Sendable {
    private var watch: _Watch?
    init(_ queue: DispatchQueue?, _ file: Int32, _ what: FileSystemEvent) { super.init(queue, handle: UInt(bitPattern: Int(file)), mask: what.rawValue) }
    override func begin() {
        watch = _Files.watch(Int32(truncatingIfNeeded: handle)) { [unowned self] in
            let mine = UInt($0) & mask
            if mine != 0 { kept |= mine; say() }
        }
    }
    override func end() { if let watch { _Files.stop(watch) }; watch = nil }
}
final class UserSource: DispatchSource, DispatchSourceUserDataAdd, DispatchSourceUserDataOr, @unchecked Sendable {
    func add(data: UInt) { kept &+= data; if kept != 0 { say() } }
    func or(data: UInt) { kept |= data; if kept != 0 { say() } }
}
/// How short of memory the phone is. It never is by itself: who tests an app says so.
public final class MemoryPressure: DispatchSource, DispatchSourceMemoryPressure, @unchecked Sendable {
    private static var all: [Weak] = []
    private struct Weak { weak var one: MemoryPressure? }
    public static func say(_ event: MemoryPressureEvent) { for one in all { one.one?.hear(event) } }
    override func begin() { Self.all.removeAll { $0.one == nil }; Self.all.append(Weak(one: self)) }
    override func end() { Self.all.removeAll { $0.one == nil || $0.one === self } }
    private func hear(_ event: MemoryPressureEvent) {
        guard mask & event.rawValue != 0 else { return }
        kept = event.rawValue
        say()
    }
}
