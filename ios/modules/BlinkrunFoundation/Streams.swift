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

extension NSRegularExpression {
    /// Linux's own copies all that is left of the text at every call: a file of 2 MB read line by line takes half a minute. Asked again
    /// about the same long text, it finds all there is once, and answers from that.
    public func firstMatch(in s: String, options o: MatchingOptions = [], range r: NSRange) -> NSTextCheckingResult? {
        guard r.length > 16_384, o == [.withTransparentBounds, .withoutAnchoringBounds] else { return self.Foundation::firstMatch(in: s, options: o, range: r) }
        let end = NSMaxRange(r)
        Searched.lock.lock()
        defer { Searched.lock.unlock() }
        guard let last = Searched.last, last.by === self, last.end == end, last.from <= r.location, last.text == s else {
            Searched.last = Searched(by: self, text: s, from: r.location, end: end)
            return self.Foundation::firstMatch(in: s, options: o, range: r)
        }
        if last.found == nil { Searched.last!.found = self.Foundation::matches(in: s, options: o, range: r); Searched.last!.from = r.location }
        let all = Searched.last!.found!
        var (low, high) = (0, all.count)
        while low < high { let m = (low + high) / 2; if all[m].range.location < r.location { low = m + 1 } else { high = m } }
        // From within a match another may begin, which wasn't looked for.
        if low > 0, NSMaxRange(all[low - 1].range) > r.location { return self.Foundation::firstMatch(in: s, options: o, range: r) }
        return low < all.count ? all[low] : nil
    }
}
/// The long text that was looked through last, and once it is asked about again, what is in it.
private struct Searched {
    let by: NSRegularExpression, text: String
    var from: Int
    let end: Int
    var found: [NSTextCheckingResult]?
    static let lock = NSLock()
    nonisolated(unsafe) static var last: Searched?
}

extension JSONSerialization {
    /// A number under all of Double's is minus infinity to an iPhone, and one over them an error; to Linux both are errors.
    public class func jsonObject(with d: Data, options: ReadingOptions = []) throws -> Any {
        do { return try self.Foundation::jsonObject(with: d, options: options) } catch {
            let lowest = -Double.greatestFiniteMagnitude
            var out = Data(), b = [UInt8](d)[...], inString = false, found = false
            while let c = b.first {
                if inString { let n = c == 92 ? min(2, b.count) : 1; if c == 34 { inString = false }; out += b.prefix(n); b = b.dropFirst(n); continue }
                if c == 34 { inString = true }
                let word = c == 45 ? b.prefix { [43, 45, 46, 69, 101].contains($0) || (48...57).contains($0) } : b.prefix(1)
                b = b.dropFirst(word.count)
                let said = String(decoding: word, as: UTF8.self)
                if word.count > 1, Double(said) == -.infinity, said.wholeMatch(of: /-(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?/) != nil { found = true; out += Data("\(lowest)".utf8) } else { out += word }
            }
            guard found else { throw error }
            func mended(_ v: Any) -> Any {
                switch v {
                case let a as [Any]: a.map(mended)
                case let o as [String: Any]: o.mapValues(mended)
                case let n as NSNumber where n.doubleValue == lowest: NSNumber(value: -Double.infinity)
                default: v
                }
            }
            return mended(try self.Foundation::jsonObject(with: out, options: options))
        }
    }
}
