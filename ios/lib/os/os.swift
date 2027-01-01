@_exported import Foundation

public struct OSAllocatedUnfairLock<State>: @unchecked Sendable {
    private final class Box { let lock = NSLock(); var state: State; init(_ state: State) { self.state = state } }
    private let box: Box
    public init(initialState: State) where State: Sendable { box = Box(initialState) }
    public init(uncheckedState: State) { box = Box(uncheckedState) }
    public func withLock<R: Sendable>(_ body: @Sendable (inout State) throws -> R) rethrows -> R { box.lock.lock(); defer { box.lock.unlock() }; return try body(&box.state) }
    public func withLockUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R { box.lock.lock(); defer { box.lock.unlock() }; return try body(&box.state) }
    public func withLockIfAvailable<R: Sendable>(_ body: @Sendable (inout State) throws -> R) rethrows -> R? {
        guard box.lock.try() else { return nil }
        defer { box.lock.unlock() }
        return try body(&box.state)
    }
}
extension OSAllocatedUnfairLock where State == Void {
    public init() { self.init(uncheckedState: ()) }
    public func lock() { box.lock.lock() }
    public func unlock() { box.lock.unlock() }
    public func withLock<R: Sendable>(_ body: @Sendable () throws -> R) rethrows -> R { box.lock.lock(); defer { box.lock.unlock() }; return try body() }
}

public struct OSLogType: Hashable, Sendable {
    public let rawValue: UInt8
    public static let `default` = Self(rawValue: 0), info = Self(rawValue: 1), debug = Self(rawValue: 2), error = Self(rawValue: 16), fault = Self(rawValue: 17)
}
public struct OSLogPrivacy: Sendable {
    public enum Mask: Sendable { case hash, none }
    let hidden: Bool
    public static let `public` = Self(hidden: false), `private` = Self(hidden: true), sensitive = Self(hidden: true), auto = Self(hidden: false)
    public static func `private`(mask: Mask) -> Self { Self(hidden: true) }
    public static func auto(mask: Mask) -> Self { Self(hidden: false) }
}
public struct OSLogMessage: ExpressibleByStringInterpolation, ExpressibleByStringLiteral, Sendable {
    public let text: String
    public init(stringLiteral text: String) { self.text = text }
    public init(stringInterpolation i: StringInterpolation) { text = i.text }
    public struct StringInterpolation: StringInterpolationProtocol {
        var text = ""
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ s: String) { text += s }
        public mutating func appendInterpolation<T>(_ value: @autoclosure () -> T, privacy: OSLogPrivacy = .auto) { text += privacy.hidden ? "<private>" : "\(value())" }
    }
}

/// Writes nothing unless BLINKRUN_IOS_LOG is set: then to the standard error.
public struct Logger: Sendable {
    let subsystem: String, category: String
    static let on = ProcessInfo.processInfo.environment["BLINKRUN_IOS_LOG"] != nil
    public init(subsystem: String, category: String) { (self.subsystem, self.category) = (subsystem, category) }
    public init() { self.init(subsystem: "", category: "") }
    public func log(level: OSLogType = .default, _ m: OSLogMessage) { if Self.on { FileHandle.standardError.write(Data("[\(subsystem):\(category)] \(m.text)\n".utf8)) } }
    public func trace(_ m: OSLogMessage) { log(level: .debug, m) }
    public func debug(_ m: OSLogMessage) { log(level: .debug, m) }
    public func info(_ m: OSLogMessage) { log(level: .info, m) }
    public func notice(_ m: OSLogMessage) { log(m) }
    public func warning(_ m: OSLogMessage) { log(level: .error, m) }
    public func error(_ m: OSLogMessage) { log(level: .error, m) }
    public func critical(_ m: OSLogMessage) { log(level: .fault, m) }
    public func fault(_ m: OSLogMessage) { log(level: .fault, m) }
}

public struct OSSignpostID: Hashable, Sendable { let id: UInt64; public static let exclusive = Self(id: 0xEEEE_B0B5_B2B2_EEEE), invalid = Self(id: 0) }
public struct OSSignpostIntervalState: Sendable {}
public struct OSSignposter: Sendable {
    public init(subsystem: String, category: String) {}
    public init(logger: Logger) {}
    public init() {}
    public var isEnabled: Bool { false }
    public func makeSignpostID() -> OSSignpostID { .exclusive }
    public func beginInterval(_ name: StaticString, id: OSSignpostID = .exclusive, _ m: OSLogMessage = "") -> OSSignpostIntervalState { OSSignpostIntervalState() }
    public func endInterval(_ name: StaticString, _ state: OSSignpostIntervalState, _ m: OSLogMessage = "") {}
    public func emitEvent(_ name: StaticString, id: OSSignpostID = .exclusive, _ m: OSLogMessage = "") {}
    public func withIntervalSignpost<T>(_ name: StaticString, id: OSSignpostID = .exclusive, around task: () throws -> T) rethrows -> T { try task() }
}

extension OSSignpostID { public init(log: OSLog) { self = .exclusive } }
public final class OSLog: NSObject, @unchecked Sendable { public struct Category: Sendable { public static let pointsOfInterest = Self(), dynamicTracing = Self() }; public static let `default` = OSLog(subsystem: "", category: ""), disabled = OSLog(subsystem: "", category: ""); let to: Logger; public init(subsystem: String, category: String) { to = Logger(subsystem: subsystem, category: category) }; public convenience init(subsystem: String, category: Category) { self.init(subsystem: subsystem, category: "") }; public func isEnabled(type: OSLogType) -> Bool { false }; public var signpostsEnabled: Bool { false } }
public enum OSSignpostType: UInt8, Sendable { case event, begin, end }
public func os_signpost(_ t: OSSignpostType, dso: UnsafeRawPointer? = nil, log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive) {}
public func os_signpost(_ t: OSSignpostType, dso: UnsafeRawPointer? = nil, log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive, _ format: StaticString, _ a: any CVarArg...) {}
public func os_log(_ format: StaticString, dso: UnsafeRawPointer? = nil, log: OSLog = .default, type: OSLogType = .default, _ a: any CVarArg...) { log.to.log(level: type, "\(logged(format, a))") }
public func os_log(_ type: OSLogType, dso: UnsafeRawPointer? = nil, log: OSLog = .default, _ format: StaticString, _ a: any CVarArg...) { log.to.log(level: type, "\(logged(format, a))") }
@_disfavoredOverload public func os_log(_ m: OSLogMessage) { OSLog.default.to.log(m) }
@_disfavoredOverload public func os_log(_ type: OSLogType = .default, log: OSLog = .default, _ m: OSLogMessage) { log.to.log(level: type, m) }
/// `%{public}@` is `%@`, and what is `%{private}@` is hidden as a Logger hides it.
private func logged(_ format: StaticString, _ a: [any CVarArg]) -> String {
    guard Logger.on else { return "" }
    var out = "", rest = format.description[...], given = a[...], shown: [any CVarArg] = []
    while let at = rest.firstIndex(of: "%") {
        out += rest[..<at]
        rest = rest[rest.index(after: at)...]
        if rest.first == "%" { out += "%%"; rest = rest.dropFirst(); continue }
        var hidden = false
        if rest.first == "{", let end = rest.firstIndex(of: "}") {
            hidden = rest[..<end].contains("private") || rest[..<end].contains("sensitive")
            rest = rest[rest.index(after: end)...]
        }
        let letter = rest.firstIndex { $0.isLetter && !"hlqLzjt".contains($0) || $0 == "@" } ?? rest.index(before: rest.endIndex)
        if hidden { out += "<private>" } else { out += "%" + rest[...letter] }
        if let one = given.popFirst(), !hidden { shown.append(one) }
        rest = rest[rest.index(after: letter)...]
    }
    return String(format: out + rest, arguments: shown)
}

public func os_proc_available_memory() -> Int { 2 << 30 }
