@_exported import Foundation

public struct OSAllocatedUnfairLock<State>: @unchecked Sendable {
    private final class Box {
        private let lock = NSLock()
        /// Who has it, and 0 if nobody does
        private(set) var owner = 0
        var state: State
        init(_ state: State) { self.state = state }
        func take() { lock.lock(); owner = _stackSerial() }
        func tries() -> Bool { if lock.try() { owner = _stackSerial(); return true }; return false }
        func leave() { owner = 0; lock.unlock() }
    }
    private let box: Box
    public init(initialState: State) where State: Sendable { box = Box(initialState) }
    public init(uncheckedState: State) { box = Box(uncheckedState) }
    public func withLock<R: Sendable>(_ body: @Sendable (inout State) throws -> R) rethrows -> R { box.take(); defer { box.leave() }; return try body(&box.state) }
    public func withLockUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R { box.take(); defer { box.leave() }; return try body(&box.state) }
    public func withLockIfAvailable<R: Sendable>(_ body: @Sendable (inout State) throws -> R) rethrows -> R? { guard box.tries() else { return nil }; defer { box.leave() }; return try body(&box.state) }
    public func withLockIfAvailableUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R? { guard box.tries() else { return nil }; defer { box.leave() }; return try body(&box.state) }
    public func withLock<R: Sendable>(flags: OSAllocatedUnfairLockFlags, _ body: @Sendable (inout State) throws -> R) rethrows -> R { try withLock(body) }
    public func withLockUnchecked<R>(flags: OSAllocatedUnfairLockFlags, _ body: (inout State) throws -> R) rethrows -> R { try withLockUnchecked(body) }
    @frozen public enum Ownership: Hashable, Sendable { case owner, notOwner }
    public func precondition(_ c: Ownership) {
        if (box.owner == _stackSerial()) != (c == .owner) { fatalError("BUG IN CLIENT OF LIBPLATFORM: Assertion failed: Lock \(c == .owner ? "not " : "")owned by current thread") }
    }
}
extension OSAllocatedUnfairLock where State == Void {
    public init() { self.init(uncheckedState: ()) }
    @available(*, noasync, message: "Use withLock for scoped locking") public func lock() { box.take() }
    @available(*, noasync, message: "Use withLock for scoped locking") public func lock(flags: OSAllocatedUnfairLockFlags) { box.take() }
    @available(*, noasync, message: "Use withLock for scoped locking") public func unlock() { box.leave() }
    @available(*, noasync, message: "Use withLockIfAvailable for scoped locking") public func lockIfAvailable() -> Bool { box.tries() }
    public func withLock<R: Sendable>(_ body: @Sendable () throws -> R) rethrows -> R { box.take(); defer { box.leave() }; return try body() }
    public func withLock<R: Sendable>(flags: OSAllocatedUnfairLockFlags, _ body: @Sendable () throws -> R) rethrows -> R { try withLock(body) }
    public func withLockUnchecked<R>(_ body: () throws -> R) rethrows -> R { box.take(); defer { box.leave() }; return try body() }
    public func withLockUnchecked<R>(flags: OSAllocatedUnfairLockFlags, _ body: () throws -> R) rethrows -> R { try withLockUnchecked(body) }
    public func withLockIfAvailable<R: Sendable>(_ body: @Sendable () throws -> R) rethrows -> R? { guard box.tries() else { return nil }; defer { box.leave() }; return try body() }
    public func withLockIfAvailableUnchecked<R>(_ body: () throws -> R) rethrows -> R? { guard box.tries() else { return nil }; defer { box.leave() }; return try body() }
}
/// How one waits for it: here there is only one way.
public struct OSAllocatedUnfairLockFlags: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let adaptiveSpin = Self(rawValue: 0x40000)
}

public struct OSLogType: RawRepresentable, Hashable, Sendable {
    public let rawValue: UInt8
    public init(rawValue: UInt8) { self.rawValue = rawValue }
    public init(_ rawValue: UInt8) { self.rawValue = rawValue }
    public static let `default` = Self(rawValue: 0), info = Self(rawValue: 1), debug = Self(rawValue: 2), error = Self(rawValue: 16), fault = Self(rawValue: 17)
}

/// Writes nothing unless BLINKRUN_IOS_LOG is set: then to the standard error.
public struct Logger: Sendable {
    let subsystem: String, category: String
    var isOff = false
    static let on = ProcessInfo.processInfo.environment["BLINKRUN_IOS_LOG"] != nil
    public init(subsystem: String, category: String) { (self.subsystem, self.category) = (subsystem, category) }
    public init() { self.init(subsystem: "", category: "") }
    public init(_ logObj: OSLog) { self = logObj.to }
    public static var disabled: Logger { Logger(.disabled) }
    public func isEnabled(type: OSLogType) -> Bool { !isOff }
    public func log(level: OSLogType = .default, _ m: OSLogMessage) { write(level, m.parts) }
    public func log(_ m: OSLogMessage) { write(.default, m.parts) }
    /// Every value is asked for, whoever reads it: what an app does on the way is done.
    func write(_ level: OSLogType, _ parts: [_LogPart]) {
        guard !isOff else { return }
        guard Self.on || _LogSaid.isKept else { for p in parts { _ = p.value?() }; return }
        let said = _LogSaid(level: level, subsystem: subsystem, category: category, parts.map { ($0, $0.value?()) })
        if Self.on { FileHandle.standardError.write(Data("[\(subsystem):\(category)] \(said.text)\n".utf8)) }
        _LogSaid.keep(said)
    }
    public func trace(_ m: OSLogMessage) { log(level: .debug, m) }
    public func debug(_ m: OSLogMessage) { log(level: .debug, m) }
    public func info(_ m: OSLogMessage) { log(level: .info, m) }
    public func notice(_ m: OSLogMessage) { log(m) }
    public func warning(_ m: OSLogMessage) { log(level: .error, m) }
    public func error(_ m: OSLogMessage) { log(level: .error, m) }
    public func critical(_ m: OSLogMessage) { log(level: .fault, m) }
    public func fault(_ m: OSLogMessage) { log(level: .fault, m) }
}

/// The signposts that were set up, the last ones of them: a test may measure the time between two (`XCTOSSignpostMetric`).
public enum _Signposts {
    public struct One: Sendable { public let type: OSSignpostType, id: UInt64, at: UInt64; let of: String }
    private static let lock = NSLock(), most = 20_000
    nonisolated(unsafe) private static var all: [One] = [], last: UInt64 = 0
    static func key(_ subsystem: String, _ category: String, _ name: String) -> String { "\(subsystem)\u{1F}\(category)\u{1F}\(name)" }
    static func add(_ t: OSSignpostType, _ to: Logger, _ name: StaticString, _ id: OSSignpostID, _ parts: [_LogPart] = []) {
        if _LogSaid.isKept { _LogSaid.keep(_LogSaid(level: .default, subsystem: to.subsystem, category: to.category, parts.map { ($0, $0.value?()) }, post: ("\(name)", t, id.rawValue))) } else { for p in parts { _ = p.value?() } }
        let one = One(type: t, id: id.rawValue, at: DispatchTime.now().uptimeNanoseconds, of: key(to.subsystem, to.category, "\(name)"))
        lock.withLock { all.append(one); if all.count > most { all.removeFirst(most / 2) } }
    }
    /// What UIKit says of its own: a name that goes on or is over, for that one
    public static func own(_ t: OSSignpostType, _ name: String, _ whose: AnyObject) {
        let one = One(type: t, id: UInt64(UInt(bitPattern: ObjectIdentifier(whose))), at: DispatchTime.now().uptimeNanoseconds, of: key("com.apple.UIKit", "UIKit", name))
        lock.withLock { all.append(one); if all.count > most { all.removeFirst(most / 2) } }
    }
    public static func of(_ subsystem: String, _ category: String, _ name: String) -> [One] { let k = key(subsystem, category, name); return lock.withLock { all.filter { $0.of == k } } }
    /// When each that was begun and ended did so
    public static func intervals(_ subsystem: String, _ category: String, _ name: String) -> [(UInt64, UInt64)] {
        var open: [UInt64: UInt64] = [:], out: [(UInt64, UInt64)] = []
        for one in of(subsystem, category, name) {
            switch one.type { case .begin: open[one.id] = one.at; case .end: if let from = open.removeValue(forKey: one.id) { out.append((from, one.at)) }; case .event: break }
        }
        return out
    }
    static func number() -> UInt64 { lock.withLock { last += 1; return last } }
}
public struct OSSignpostID: Hashable, Comparable, Sendable {
    public let rawValue: UInt64
    public init(_ value: UInt64) { rawValue = value }
    public init(log: OSLog) { self.init(_Signposts.number()) }
    public init(log: OSLog, object: AnyObject) { self.init(UInt64(UInt(bitPattern: ObjectIdentifier(object)))) }
    public static let exclusive = Self(0xEEEE_B0B5_B2B2_EEEE), invalid = Self(0), null = Self(.max)
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}
public final class OSSignpostIntervalState: Codable, @unchecked Sendable {
    let id: OSSignpostID
    init(_ id: OSSignpostID) { self.id = id }
    public init(from d: any Decoder) throws { id = OSSignpostID(try d.singleValueContainer().decode(UInt64.self)) }
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(id.rawValue) }
    public static func beginState(id: OSSignpostID) -> OSSignpostIntervalState { OSSignpostIntervalState(id) }
}
public struct OSSignposter: Sendable {
    private let to: Logger, on: Bool
    public init(subsystem: String, category: String) { (to, on) = (Logger(subsystem: subsystem, category: category), true) }
    public init(subsystem: String, category: OSLog.Category) { self.init(subsystem: subsystem, category: category.name) }
    public init(logger: Logger) { (to, on) = (logger, true) }
    public init(logHandle l: OSLog) { (to, on) = (l.to, l.signpostsEnabled) }
    public init() { (to, on) = (Logger(), true) }
    public static let disabled = Self(logHandle: .disabled)
    public var isEnabled: Bool { on }
    private func add(_ t: OSSignpostType, _ name: StaticString, _ id: OSSignpostID, _ m: OSLogMessage? = nil) { if on { _Signposts.add(t, to, name, id, m?.parts ?? []) } }
    public func makeSignpostID() -> OSSignpostID { OSSignpostID(_Signposts.number()) }
    public func makeSignpostID(from o: AnyObject) -> OSSignpostID { OSSignpostID(UInt64(UInt(bitPattern: ObjectIdentifier(o)))) }
    public func beginInterval(_ name: StaticString, id: OSSignpostID = .exclusive) -> OSSignpostIntervalState { add(.begin, name, id); return OSSignpostIntervalState(id) }
    public func beginInterval(_ name: StaticString, id: OSSignpostID = .exclusive, _ m: OSLogMessage) -> OSSignpostIntervalState { add(.begin, name, id, m); return OSSignpostIntervalState(id) }
    public func beginAnimationInterval(_ name: StaticString, id: OSSignpostID = .exclusive) -> OSSignpostIntervalState { beginInterval(name, id: id) }
    public func beginAnimationInterval(_ name: StaticString, id: OSSignpostID = .exclusive, _ m: OSLogMessage) -> OSSignpostIntervalState { beginInterval(name, id: id, m) }
    public func endInterval(_ name: StaticString, _ state: OSSignpostIntervalState) { add(.end, name, state.id) }
    public func endInterval(_ name: StaticString, _ state: OSSignpostIntervalState, _ m: OSLogMessage) { add(.end, name, state.id, m) }
    public func emitEvent(_ name: StaticString, id: OSSignpostID = .exclusive) { add(.event, name, id) }
    public func emitEvent(_ name: StaticString, id: OSSignpostID = .exclusive, _ m: OSLogMessage) { add(.event, name, id, m) }
    public func withIntervalSignpost<T>(_ name: StaticString, id: OSSignpostID = .exclusive, around task: () throws -> T) rethrows -> T { let s = beginInterval(name, id: id); defer { endInterval(name, s) }; return try task() }
    public func withIntervalSignpost<T>(_ name: StaticString, id: OSSignpostID = .exclusive, _ m: OSLogMessage, around task: () throws -> T) rethrows -> T { let s = beginInterval(name, id: id, m); defer { endInterval(name, s) }; return try task() }
}
public final class OSLog: NSObject, @unchecked Sendable {
    public struct Category: Sendable { let name: String; public static let pointsOfInterest = Self(name: "PointsOfInterest"), dynamicTracing = Self(name: "DynamicTracing"), dynamicStackTracing = Self(name: "DynamicStackTracing") }
    public static let `default` = OSLog(subsystem: "", category: ""), disabled = OSLog(Logger(), on: false)
    let to: Logger
    public let signpostsEnabled: Bool
    private init(_ to: Logger, on: Bool) { var to = to; to.isOff = !on; (self.to, signpostsEnabled) = (to, on) }
    public convenience init(subsystem: String, category: String) { self.init(Logger(subsystem: subsystem, category: category), on: true) }
    public convenience init(subsystem: String, category: Category) { self.init(subsystem: subsystem, category: category.name) }
    public func isEnabled(type: OSLogType) -> Bool { !to.isOff }
}
@_foreign public enum OSSignpostType: UInt8, Sendable { case event, begin, end }
public func os_signpost(_ t: OSSignpostType, dso: UnsafeRawPointer? = nil, log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive) { if log.signpostsEnabled { _Signposts.add(t, log.to, name, signpostID) } }
public func os_signpost(_ t: OSSignpostType, dso: UnsafeRawPointer? = nil, log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive, _ format: StaticString, _ a: any CVarArg...) { if log.signpostsEnabled { _Signposts.add(t, log.to, name, signpostID, _LogPart.all(format, a)) } }
public func os_signpost(_ t: OSSignpostAnimationBegin, dso: UnsafeRawPointer? = nil, log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive) { os_signpost(.begin, log: log, name: name, signpostID: signpostID) }
public enum OSSignpostAnimationBegin: Sendable { case animationBegin }
public typealias SignpostMetadata = OSLogMessage
public typealias os_signpost_id_t = UInt64
public typealias os_activity_id_t = UInt64
public var maxOSLogArgumentCount: UInt8 { 48 }
public func os_log(_ format: StaticString, dso: UnsafeRawPointer? = nil, log: OSLog = .default, type: OSLogType = .default, _ a: any CVarArg...) { log.to.write(type, _LogPart.all(format, a)) }
public func os_log(_ type: OSLogType, dso: UnsafeRawPointer? = nil, log: OSLog = .default, _ format: StaticString, _ a: any CVarArg...) { log.to.write(type, _LogPart.all(format, a)) }
@_disfavoredOverload public func os_log(_ m: OSLogMessage) { OSLog.default.to.log(m) }
@_disfavoredOverload public func os_log(_ type: OSLogType = .default, log: OSLog = .default, _ m: OSLogMessage) { log.to.log(level: type, m) }

public func os_proc_available_memory() -> Int { 2 << 30 }
