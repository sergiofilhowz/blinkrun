import Foundation
import Dispatch

// What arrives with time, for `for await`; and what an iPhone's system tells an app about itself.

extension NotificationCenter {
    public final class Notifications: AsyncSequence, @unchecked Sendable {
        public typealias Element = Notification
        private let center: NotificationCenter, name: Notification.Name, object: AnyObject?
        init(_ c: NotificationCenter, _ n: Notification.Name, _ o: AnyObject?) { (center, name, object) = (c, n, o) }
        /// It hears from the moment it is made, and no longer than it lives.
        public final class AsyncIterator: AsyncIteratorProtocol {
            private var own: AsyncStream<Notification>.AsyncIterator, center: NotificationCenter, token: any NSObjectProtocol
            init(_ n: Notifications) {
                let (stream, to) = AsyncStream<Notification>.makeStream(bufferingPolicy: .bufferingNewest(7))
                (own, center) = (stream.makeAsyncIterator(), n.center)
                token = n.center.addObserver(forName: n.name, object: n.object, queue: nil) { nonisolated(unsafe) let said = $0; to.yield(said) }
            }
            deinit { center.removeObserver(token) }
            public func next() async -> Notification? { await own.next() }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(self) }
    }
    public func notifications(named n: Notification.Name, object: AnyObject? = nil) -> Notifications { Notifications(self, n, object) }
}
extension FileHandle {
    public struct AsyncBytes: AsyncSequence, @unchecked Sendable {
        public typealias Element = UInt8
        let from: FileHandle
        public struct AsyncIterator: AsyncIteratorProtocol {
            nonisolated(unsafe) let from: FileHandle
            var kept = Data(), at = 0, done = false
            public mutating func next() async throws -> UInt8? {
                if at == kept.count {
                    guard !done else { return nil }
                    try Task.checkCancellation()
                    nonisolated(unsafe) let from = from
                    kept = await withCheckedContinuation { c in DispatchQueue.global().async { c.resume(returning: Data(from.availableData)) } }
                    at = 0
                    if kept.isEmpty { done = true; return nil }
                }
                defer { at += 1 }
                return kept[at]
            }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(from: from) }
    }
    public var bytes: AsyncBytes { AsyncBytes(from: self) }
}

extension DispatchSource {
    public struct MemoryPressureEvent: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let normal = Self(rawValue: 1), warning = Self(rawValue: 2), critical = Self(rawValue: 4), all: Self = [.normal, .warning, .critical] }
    public static func makeMemoryPressureSource(eventMask: MemoryPressureEvent, queue: DispatchQueue? = nil) -> any DispatchSourceMemoryPressure { MemoryPressure(eventMask, queue ?? .global()) }
}
public protocol DispatchSourceMemoryPressure: AnyObject {
    var data: DispatchSource.MemoryPressureEvent { get }
    var mask: DispatchSource.MemoryPressureEvent { get }
    var isCancelled: Bool { get }
    func setEventHandler(handler: (@Sendable () -> Void)?)
    func resume()
    func activate()
    func suspend()
    func cancel()
}
/// How short of memory the phone is. A test says it.
public final class MemoryPressure: DispatchSourceMemoryPressure, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var all: [() -> MemoryPressure?] = []
    public static func say(_ e: DispatchSource.MemoryPressureEvent) { for one in lock.withLock({ all }).compactMap({ $0() }) { one.hear(e) } }
    public private(set) var data: DispatchSource.MemoryPressureEvent = [], isCancelled = false
    public let mask: DispatchSource.MemoryPressureEvent
    private let queue: DispatchQueue
    private var handler: (@Sendable () -> Void)?, running = false
    init(_ m: DispatchSource.MemoryPressureEvent, _ q: DispatchQueue) { (mask, queue) = (m, q); Self.lock.withLock { Self.all = Self.all.filter { $0() != nil } + [{ [weak self] in self }] } }
    private func hear(_ e: DispatchSource.MemoryPressureEvent) { queue.async { [self] in if running, !isCancelled, !mask.isDisjoint(with: e) { data = e; handler?() } } }
    public func setEventHandler(handler h: (@Sendable () -> Void)?) { handler = h }
    public func resume() { running = true }
    public func activate() { running = true }
    public func suspend() { running = false }
    public func cancel() { isCancelled = true }
}

extension ProcessInfo { public var isiOSAppOnMac: Bool { false }; public var isMacCatalystApp: Bool { false } }

extension URL {
    /// No file here is under a lock, so none is taken: false, as for any file of the app's own.
    public func startAccessingSecurityScopedResource() -> Bool { false }
    public func stopAccessingSecurityScopedResource() {}
    /// Linux's own, with the keys that it doesn't know read another way.
    public func resourceValues(forKeys keys: Set<URLResourceKey>) throws -> URLResourceValues {
        var v = try self.Foundation::resourceValues(forKeys: keys.contains(.contentTypeKey) ? keys.subtracting([.contentTypeKey]).union([.nameKey, .isDirectoryKey]) : keys)
        guard isFileURL else { return v }
        if keys.contains(.isHiddenKey) { v.isHidden = lastPathComponent.hasPrefix(".") }
        if keys.contains(.isExcludedFromBackupKey) { v.isExcludedFromBackup = withUnsafeFileSystemRepresentation { getxattr($0!, noBackup, nil, 0) } >= 0 }
        return v
    }
    /// What is to stay out of a backup carries a note of it: Linux's own forgets it without a word.
    public mutating func setResourceValues(_ v: URLResourceValues) throws {
        try self.Foundation::setResourceValues(v)
        guard isFileURL, let out = v.isExcludedFromBackup else { return }
        let r = withUnsafeFileSystemRepresentation { out ? setxattr($0!, noBackup, "1", 1, 0) : removexattr($0!, noBackup) }
        if r != 0, errno != ENODATA { throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: path]) }
    }
}
private let noBackup = "user.blinkrun.nobackup"
@_silgen_name("setxattr") private func setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ flags: Int32) -> Int32
@_silgen_name("getxattr") private func getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int) -> Int
@_silgen_name("removexattr") private func removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>) -> Int32
extension FileManager {
    /// What isn't there yet is replaced too, on an iPhone: the new one just takes its place.
    @discardableResult public func replaceItemAt(_ old: URL, withItemAt new: URL, backupItemName: String? = nil, options: ItemReplacementOptions = []) throws -> URL? {
        guard !fileExists(atPath: old.path) else { return try self.Foundation::replaceItemAt(old, withItemAt: new, backupItemName: backupItemName, options: options) }
        try moveItem(at: new, to: old)
        return old
    }
}
extension Thread {
    /// The name that it was given, before it starts as well: Linux's own gives the program's.
    public var name: String? {
        get { threadDictionary["blinkrun.name"] as? String }
        set { threadDictionary["blinkrun.name"] = newValue; self.Foundation::name = newValue }
    }
}
extension StringProtocol {
    /// A line's end is looked for by its own character, "\r\n" or not: Swift takes the two for one, and Apple's Foundation doesn't.
    public func components<T: StringProtocol>(separatedBy s: T) -> [String] {
        guard s.utf8.allSatisfy({ $0 == 10 || $0 == 13 }), !s.isEmpty, utf8.contains(13) else { return self.Foundation::components(separatedBy: s) }
        let end = Array(s.utf8), all = Array(utf8)
        var out: [String] = [], from = 0, at = 0
        while at + end.count <= all.count {
            if all[at] == end[0], all[at..<at + end.count].elementsEqual(end) { out.append(String(decoding: all[from..<at], as: UTF8.self)); at += end.count; from = at } else { at += 1 }
        }
        return out + [String(decoding: all[from...], as: UTF8.self)]
    }
}
extension URLResourceKey { public static let contentTypeKey = Self(rawValue: "NSURLContentTypeKey"), volumeAvailableCapacityForImportantUsageKey = Self(rawValue: "NSURLVolumeAvailableCapacityForImportantUsageKey") }
extension URLResourceValues { public var volumeAvailableCapacityForImportantUsage: Int64? { volumeAvailableCapacity.map(Int64.init) } }
