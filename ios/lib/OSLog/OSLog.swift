@_exported import os

// What this program has logged, read back. Of other programs there is nothing here, and no file of theirs is opened.

open class OSLogEntry: NSObject, NSSecureCoding, @unchecked Sendable {
    public enum StoreCategory: Int, Sendable { case undefined, metadata, shortTerm, longTermAuto, longTerm1, longTerm3, longTerm7, longTerm14, longTerm30 }
    let said: _LogSaid
    init(_ s: _LogSaid) { said = s; composedMessage = s.text }
    public let composedMessage: String
    open var date: Date { said.at }
    open var storeCategory: StoreCategory { .longTermAuto }
    public class var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { unready("OSLogEntry in an archive") }
    public required init?(coder: NSCoder) { unready("OSLogEntry in an archive") }
}
public protocol OSLogEntryFromProcess {
    var activityIdentifier: os_activity_id_t { get }
    var process: String { get }
    var processIdentifier: pid_t { get }
    var sender: String { get }
    var threadIdentifier: UInt64 { get }
}
public protocol OSLogEntryWithPayload {
    var category: String { get }
    var components: [OSLogMessageComponent] { get }
    var formatString: String { get }
    var subsystem: String { get }
}
open class OSLogEntryActivity: OSLogEntry, OSLogEntryFromProcess, @unchecked Sendable { open var parentActivityIdentifier: os_activity_id_t { 0 } }
open class OSLogEntryBoundary: OSLogEntry, @unchecked Sendable {}
open class OSLogEntryLog: OSLogEntry, OSLogEntryFromProcess, OSLogEntryWithPayload, @unchecked Sendable {
    public enum Level: Int, Sendable { case undefined, debug, info, notice, error, fault }
    open var level: Level { switch said.level { case .debug: .debug; case .info: .info; case .default: .notice; case .error: .error; case .fault: .fault; default: .undefined } }
}
open class OSLogEntrySignpost: OSLogEntry, OSLogEntryFromProcess, OSLogEntryWithPayload, @unchecked Sendable {
    public enum SignpostType: Int, Sendable { case undefined, intervalBegin, intervalEnd, event }
    open var signpostIdentifier: os_signpost_id_t { said.post!.id }
    open var signpostName: String { said.post!.name }
    open var signpostType: SignpostType { switch said.post!.type { case .begin: .intervalBegin; case .end: .intervalEnd; default: .event } }
}
extension OSLogEntry {
    public var activityIdentifier: os_activity_id_t { 0 }
    public var process: String { ProcessInfo.processInfo.processName }
    public var processIdentifier: pid_t { ProcessInfo.processInfo.processIdentifier }
    public var sender: String { process }
    public var threadIdentifier: UInt64 { said.thread }
    public var category: String { said.category }
    public var subsystem: String { said.subsystem }
    public var formatString: String { said.parts.map { $0.0.words.replacingOccurrences(of: "%", with: "%%") + $0.0.mark }.joined() }
    public var components: [OSLogMessageComponent] { said.parts.map { OSLogMessageComponent($0.0, $0.1) } }
}

open class OSLogMessageComponent: NSObject, NSSecureCoding, @unchecked Sendable {
    public enum ArgumentCategory: Int, Sendable { case undefined, data, double, int64, string, uInt64 }
    public enum Argument: Sendable { case undefined, data(Data), double(Double), signed(Int64), string(String), unsigned(UInt64) }
    public let formatSubstring: String, placeholder: String, argument: Argument
    init(_ p: _LogPart, _ v: _LogValue?) {
        (formatSubstring, placeholder) = (p.words, p.mark)
        // What is hidden can't be read here either.
        let isHidden = v != nil && _LogSaid.written(v, p.mark) == "<private>"
        argument = switch v { case _ where isHidden || p.mark.isEmpty: .undefined; case .data(let d): .data(d); case .double(let x): .double(x); case .signed(let n): .signed(n); case .unsigned(let n): .unsigned(n); case .string(let s): .string(s); case nil: .undefined }
    }
    open var argumentCategory: ArgumentCategory { switch argument { case .undefined: .undefined; case .data: .data; case .double: .double; case .signed: .int64; case .string: .string; case .unsigned: .uInt64 } }
    open var argumentDataValue: Data? { if case .data(let d) = argument { d } else { nil } }
    open var argumentDoubleValue: Double { if case .double(let x) = argument { x } else { 0 } }
    open var argumentInt64Value: Int64 { if case .signed(let n) = argument { n } else { 0 } }
    open var argumentUInt64Value: UInt64 { if case .unsigned(let n) = argument { n } else { 0 } }
    open var argumentStringValue: String? { if case .string(let s) = argument { s } else { nil } }
    open var argumentNumberValue: NSNumber? { switch argument { case .double(let x): NSNumber(value: x); case .signed(let n): NSNumber(value: n); case .unsigned(let n): NSNumber(value: n); default: nil } }
    public class var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { unready("OSLogMessageComponent in an archive") }
    public required init?(coder: NSCoder) { unready("OSLogMessageComponent in an archive") }
}

open class OSLogPosition: NSObject, @unchecked Sendable {
    let date: Date
    init(_ d: Date) { date = d }
}
open class OSLogEnumerator: NSEnumerator {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let reverse = Self(rawValue: 1)
    }
    private var left: [OSLogEntry]
    init(_ all: [OSLogEntry]) { left = all.reversed() }
    open override func nextObject() -> Any? { left.popLast() }
}

open class OSLogStore: NSObject, @unchecked Sendable {
    public enum Scope: Int, Sendable { case system, currentProcessIdentifier }
    private let until: Int
    /// What is logged later isn't in it.
    public init(scope: Scope) throws {
        if scope == .system { throw NSError(domain: "OSLogErrorDomain", code: 9, userInfo: [NSLocalizedDescriptionKey: "Client lacks entitlement com.apple.logging.local-store"]) }
        until = _LogSaid.all.count
    }
    public init(url: URL) throws { unready("OSLogStore(url:)") }
    public class func local() throws -> Self { unready("OSLogStore.local()") }
    open func position(date: Date) -> OSLogPosition { OSLogPosition(date) }
    open func position(timeIntervalSinceEnd t: TimeInterval) -> OSLogPosition { OSLogPosition((_LogSaid.all.last?.at ?? Date()).addingTimeInterval(t)) }
    open func position(timeIntervalSinceLatestBoot t: TimeInterval) -> OSLogPosition { OSLogPosition(Date().addingTimeInterval(t - ProcessInfo.processInfo.systemUptime)) }
    public func getEntries(with options: OSLogEnumerator.Options = [], at p: OSLogPosition? = nil, matching: NSPredicate? = nil) throws -> AnySequence<OSLogEntry> {
        let back = options.contains(.reverse)
        var all = _LogSaid.all.prefix(until).filter { s in p.map { back ? s.at <= $0.date : s.at >= $0.date } ?? true }.map { $0.post == nil ? OSLogEntryLog($0) : OSLogEntrySignpost($0) }
        if let m = matching { all = all.filter { m.evaluate(with: Looked($0)) } }
        return AnySequence(back ? all.reversed() : all)
    }
}
/// What a predicate asks of an entry: the names that `log show` has, too
private final class Looked: NSObject {
    private let e: OSLogEntry
    init(_ e: OSLogEntry) { self.e = e }
    override func value(forKey k: String) -> Any? {
        switch k {
        case "subsystem": e.subsystem
        case "category": e.category
        case "composedMessage", "eventMessage": e.composedMessage
        case "process": e.process
        case "processIdentifier", "processID": e.processIdentifier
        case "sender": e.sender
        case "threadIdentifier", "threadID": e.threadIdentifier
        case "date", "timestamp": e.date
        case "formatString": e.formatString
        case "level": (e as? OSLogEntryLog)?.level.rawValue
        case "messageType", "logType": e is OSLogEntryLog ? Int(e.said.level.rawValue) : nil
        case "signpostName": (e as? OSLogEntrySignpost)?.signpostName
        case "signpostIdentifier": (e as? OSLogEntrySignpost)?.signpostIdentifier
        default: super.value(forKey: k)
        }
    }
}
